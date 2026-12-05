/* ebr-repro: a hardware stress test of MPL's epoch-based reclamation
 * (runtime/gc/ebr.c), linked against an unchanged ebr.c (ebr-tu.c).
 *
 * Threads ("processors" for EBR): writers and readers, plus optional noise
 * threads that are not EBR processors. One or more independent EBR instances
 * ("worlds"). Each writer owns one link per world, always pointing to a live
 * object.
 *
 * Writer loop, world by world:
 *   EBR_leaveQuiescentState; take a fresh object, initialize it, publish it in
 *   its link (release store: the harness's own publication, so a reader never
 *   sees an uninitialized object), EBR_retire the object it replaced.
 * EBR frees through the free callback (called by the writer in
 * rotateAndReclaim): it poisons every word of the object and queues it in the
 * writer's pool. Reuse is FIFO, after at least POOL_MIN later frees; at reuse
 * the writer checks that every word still holds the poison.
 *
 * Reader loop (one iteration = one critical section, as between two runtime
 * entries in MPL):
 *   pattern mp (hmEBR shape): EBR_leaveQuiescentState, then load a link, read
 *     the object's generation, and use the object for D steps: re-read the
 *     generation and write the reader's own word in it.
 *   pattern sb (hhEBR shape, the concurrent collector's quiescent period):
 *     EBR_enterQuiescentState, spin Q (quiescent: no object is touched), F
 *     filler stores, EBR_leaveQuiescentState (the quiescent exit,
 *     concurrent-collection.c:1113), then the same use as mp.
 *
 * Detections (each is a use after free, i.e. EBR freed an object while a
 * reader still had it in a critical section, or a reader's write in a
 * critical section landed after the free):
 *   poison   the first read of the generation through a just-loaded link is
 *            the poison;
 *   changed  the generation changed during the use (freed: poison; or freed
 *            and reused: another generation);
 *   waf      at reuse, a word of a freed object no longer holds the poison:
 *            a reader's write landed after the free.
 * Under a correct EBR none of these can happen: an object a reader reached
 * through a link is freed only after that reader's next leave, and with
 * the release store of the link and the reader's address dependency the
 * reader never reads an uninitialized object.
 *
 * Techniques to raise the odds (all in the harness, none in ebr.c):
 *   -M m  the ebr pointer the reader passes to EBR_leaveQuiescentState is
 *         computed through m dependent loads that miss in cache (a random
 *         cyclic pointer chase over 64 MB), and -K k dependent multiplies:
 *         every load and store inside that call waits for it, while the
 *         reader's later link load does not. A hardware that may perform
 *         loads out of order (AArch64) can then satisfy the link load long
 *         before the epoch load; one that may not (x86-64, TSO) replays it.
 *   -F f  f stores to lines the noise threads keep writing, just before the
 *         quiescent exit: on a store buffer that drains in order (TSO) the
 *         exit store waits behind them while the reader's loads go ahead.
 *   -W w  w worlds; a reader picks one at random, so the address of the
 *         epoch it loads is not predictable.
 *   -D d  the length of a reader's use: the time a writer has to free the
 *         object while the reader holds it.
 *   -L l  a writer spins l steps between its leave and the unlink and
 *         retirement (as a local collection runs between its runtime entry
 *         and hierarchical-heap-collection.c:739): the global epoch can then
 *         be one ahead of the bag it retires into, which is what lets a
 *         reader announce that epoch before the unlink.
 *   -x x  a writer leaves x more times right after each retirement (as the
 *         collector does at hierarchical-heap-collection.c:756), so the
 *         epoch advances soon after the retirement.
 *
 * Other modes (calibration of the same techniques, no EBR):
 *   litmus-mp  writer: data = i; flag = i (release). reader: f = flag
 *              through the slow pointer; d = data. Counts d < f, i.e. the
 *              reader's loads performed out of order.
 *   litmus-sb  thread 0: x = i; r = y. thread 1: y = i; r = x. Counts
 *              rounds where each read the other's old value (store
 *              buffering); rounds are synchronized loosely, so this is an
 *              indication only.
 *
 * Output: one RESULT line; exit 0 with no detection, 1 with any, 2 on a
 * usage or setup error.
 */
#define _GNU_SOURCE
#include <errno.h>
#include <inttypes.h>
#include <pthread.h>
#include <sched.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#ifdef __APPLE__
#include <pthread/qos.h>
#endif

#include "stubs.h"
#define MLTON_GC_INTERNAL_TYPES
#define MLTON_GC_INTERNAL_FUNCS
#include "ebr.h"

#ifndef VARIANT
#define VARIANT "unknown"
#endif

#define LD(p) __atomic_load_n((p), __ATOMIC_RELAXED)
#define ST(p, v) __atomic_store_n((p), (v), __ATOMIC_RELAXED)
#define ST_REL(p, v) __atomic_store_n((p), (v), __ATOMIC_RELEASE)

#define POISON UINT64_C(0xdeadbeefdeadbeef)
#define OBJ_WORDS 16 /* 128 bytes: one line on Apple cores, two elsewhere */
#define MAX_THREADS 64
#define MAX_WORLDS 64
#define POOL_CAP (1u << 15)
#define POOL_MIN 256
#define FILL_LINES 64

typedef struct obj { uint64_t w[OBJ_WORDS]; } __attribute__((aligned(128))) obj;
typedef struct link { obj *p; char pad[120]; } __attribute__((aligned(128))) link_t;

enum { P_MP, P_SB, P_LIT_MP, P_LIT_SB };
static const char *pattern_names[] = {"mp", "sb", "litmus-mp", "litmus-sb"};

/* settings */
static int pattern = P_MP, nwriters = 1, nreaders = 1, nnoise = 0, nworlds = 1;
static long chase_m = 0, mul_k = 0, use_d = 64, quies_q = 0, fill_f = 0, wextra = 0, wlag = 0;
static double seconds = 5;
static int pin = 0, verbose = 0;
static uint64_t seed = 1;

/* shared state */
static EBR_shared worlds[MAX_WORLDS];
static link_t links[MAX_WORLDS][MAX_THREADS];
static uint64_t *chase; /* random single cycle */
static size_t chase_n;
static uint64_t fill[MAX_THREADS][FILL_LINES][16] __attribute__((aligned(128)));
static int stop_flag;
static int start_count;

#define MAX_REPORTS 8
typedef struct thr {
  struct GC_state s;
  int id, role; /* 0 writer, 1 reader, 2 noise */
  pthread_t th;
  uint64_t rng, pos;
  /* writer */
  obj *pool[POOL_CAP];
  uint32_t pool_head, pool_len;
  uint64_t gen, allocated;
  /* counters */
  uint64_t iters, retires, frees, skipped, uses;
  uint64_t det_poison, det_changed, det_waf;
  uint64_t lit_hits;
  char reports[MAX_REPORTS][160];
  int nrep;
} __attribute__((aligned(128))) thr;

static thr *threads[MAX_THREADS];

static inline uint64_t xs(uint64_t *r)
{
  uint64_t x = *r;
  x ^= x << 13; x ^= x >> 7; x ^= x << 17;
  return *r = x;
}

static void report(thr *t, const char *fmt, ...) __attribute__((format(printf, 2, 3)));
#include <stdarg.h>
static void report(thr *t, const char *fmt, ...)
{
  if (t->nrep >= MAX_REPORTS) return;
  va_list ap;
  va_start(ap, fmt);
  vsnprintf(t->reports[t->nrep++], sizeof t->reports[0], fmt, ap);
  va_end(ap);
}

/* A zero that arrives late: m dependent cache-missing loads, then k
 * dependent multiplies. The chase values are indices < 2^23, so >> 40 is 0;
 * the compiler can't know that. */
static inline uintptr_t slow_zero(thr *t)
{
  uint64_t p = t->pos;
  for (long i = 0; i < chase_m; i++) p = LD(&chase[p]);
  t->pos = p;
  uint64_t z = p >> 40;
  for (long i = 0; i < mul_k; i++) {
    z = z * 3;
    __asm__ volatile("" : "+r"(z));
  }
  return (uintptr_t)z;
}

static inline void spin(long n)
{
  for (long i = 0; i < n; i++) __asm__ volatile("");
}

/* ---- the free callback and the writer's pool */
static void free_obj(GC_state s, void *ptr)
{
  thr *t = threads[s->procNumber];
  obj *o = ptr;
  for (int i = 0; i < OBJ_WORDS; i++) ST(&o->w[i], POISON);
  if (t->pool_len >= POOL_CAP) { fprintf(stderr, "pool overflow\n"); exit(2); }
  t->pool[(t->pool_head + t->pool_len) % POOL_CAP] = o;
  t->pool_len++;
  t->frees++;
}

static obj *take_obj(thr *t)
{
  obj *o = NULL;
  if (t->pool_len > POOL_MIN || (t->allocated >= POOL_CAP - 64 && t->pool_len > 0)) {
    o = t->pool[t->pool_head];
    t->pool_head = (t->pool_head + 1) % POOL_CAP;
    t->pool_len--;
    for (int i = 0; i < OBJ_WORDS; i++) {
      uint64_t v = LD(&o->w[i]);
      if (v != POISON) {
        t->det_waf++;
        report(t, "waf: writer %d: freed object %p word %d = 0x%" PRIx64 " at reuse (a write landed after the free)", t->id, (void *)o, i, v);
        break;
      }
    }
  } else if (t->allocated < POOL_CAP - 64) {
    o = aligned_alloc(128, sizeof(obj));
    if (!o) { perror("aligned_alloc"); exit(2); }
    t->allocated++;
  }
  return o;
}

static void init_obj(thr *t, obj *o, int world)
{
  uint64_t g = ((uint64_t)(t->id + 1) << 48) | (++t->gen);
  ST(&o->w[0], g);
  ST(&o->w[1], (uint64_t)world);
  for (int i = 2; i < OBJ_WORDS; i++) ST(&o->w[i], 0);
}

static void start_barrier(void)
{
  int total = nwriters + nreaders + nnoise;
  __atomic_fetch_add(&start_count, 1, __ATOMIC_SEQ_CST);
  while (__atomic_load_n(&start_count, __ATOMIC_SEQ_CST) < total) { }
}

static void place(thr *t)
{
#ifdef __APPLE__
  pthread_set_qos_class_self_np(QOS_CLASS_USER_INTERACTIVE, 0);
  (void)t;
#elif defined(__linux__)
  if (pin) {
    cpu_set_t set;
    CPU_ZERO(&set);
    long n = sysconf(_SC_NPROCESSORS_ONLN);
    CPU_SET(t->id % (n > 0 ? n : 1), &set);
    pthread_setaffinity_np(pthread_self(), sizeof set, &set);
  }
#else
  (void)t;
#endif
}

/* ---- EBR threads */
static void *writer_main(void *arg)
{
  thr *t = arg;
  place(t);
  start_barrier();
  int w = 0;
  for (;;) {
    EBR_shared e = worlds[w];
    EBR_leaveQuiescentState(&t->s, e);
    /* a lag between the runtime entry and the retirement (in MPL a local
     * collection runs here): meanwhile the global epoch can move one ahead
     * of the epoch this processor last saw, the bag it retires into */
    spin(wlag);
    obj *n = take_obj(t);
    if (n) {
      init_obj(t, n, w);
      obj *old = LD(&links[w][t->id].p);
      ST_REL(&links[w][t->id].p, n);
      EBR_retire(&t->s, e, old);
      t->retires++;
    } else {
      t->skipped++;
    }
    for (long i = 0; i < wextra; i++) EBR_leaveQuiescentState(&t->s, e);
    t->iters++;
    if (++w == nworlds) w = 0;
    if ((t->iters & 63) == 0 && LD(&stop_flag)) break;
  }
  return NULL;
}

static void *reader_main(void *arg)
{
  thr *t = arg;
  place(t);
  int slot = 2 + (t->id % (OBJ_WORDS - 2));
  start_barrier();
  for (;;) {
    uint64_t r = xs(&t->rng);
    int w = nworlds > 1 ? (int)(r % (uint64_t)nworlds) : 0;
    int j = nwriters > 1 ? (int)((r >> 20) % (uint64_t)nwriters) : 0;
    EBR_shared e = worlds[w];
    if (pattern == P_SB) {
      EBR_enterQuiescentState(&t->s, e);
      spin(quies_q);
      for (long f = 0; f < fill_f; f++) ST(&fill[t->id][f % FILL_LINES][0], t->iters);
    }
    EBR_shared es = (EBR_shared)((uintptr_t)e + slow_zero(t));
    EBR_leaveQuiescentState(&t->s, es);
    /* the critical section */
    obj *p = LD(&links[w][j].p);
    uint64_t g = LD(&p->w[0]);
    if (g == POISON) {
      t->det_poison++;
      report(t, "poison: reader %d iter %" PRIu64 ": world %d link %d -> %p read the poison at first touch", t->id, t->iters, w, j, (void *)p);
    } else {
      for (long d = 0; d < use_d; d++) {
        uint64_t x = LD(&p->w[0]);
        if (x != g) {
          t->det_changed++;
          report(t, "changed: reader %d iter %" PRIu64 ": world %d link %d -> %p gen 0x%" PRIx64 " became 0x%" PRIx64 " after %ld steps of use", t->id, t->iters, w, j, (void *)p, g, x, d);
          break;
        }
        ST(&p->w[slot], g);
      }
      t->uses++;
    }
    t->iters++;
    if (LD(&stop_flag)) break;
  }
  return NULL;
}

static void *noise_main(void *arg)
{
  thr *t = arg;
  place(t);
  start_barrier();
  uint64_t i = 0;
  for (;;) {
    for (int r = 0; r < MAX_THREADS; r++)
      for (int l = 0; l < FILL_LINES; l++) ST(&fill[r][l][1], i);
    i++;
    if (LD(&stop_flag)) break;
  }
  t->iters = i;
  return NULL;
}

/* ---- calibration litmus tests */
static uint64_t lit_x __attribute__((aligned(128)));
static uint64_t lit_y __attribute__((aligned(128)));
static uint64_t lit_r[2][1] __attribute__((aligned(128)));

static void *lit_mp_writer(void *arg)
{
  thr *t = arg;
  place(t);
  start_barrier();
  uint64_t i = 0;
  while (!LD(&stop_flag)) {
    i++;
    ST(&lit_x, i);       /* data */
    ST_REL(&lit_y, i);   /* flag */
    spin(use_d);
  }
  t->iters = i;
  return NULL;
}

static void *lit_mp_reader(void *arg)
{
  thr *t = arg;
  place(t);
  start_barrier();
  while (!LD(&stop_flag)) {
    uint64_t *fy = (uint64_t *)((uintptr_t)&lit_y + slow_zero(t));
    uint64_t f = LD(fy);
    uint64_t d = LD(&lit_x);
    if (d < f) {
      if (t->lit_hits++ < 3) report(t, "litmus-mp: reader %d saw flag %" PRIu64 " then data %" PRIu64, t->id, f, d);
    }
    t->iters++;
  }
  return NULL;
}

/* store buffering, loosely synchronized rounds */
static uint64_t sb_round[2] __attribute__((aligned(128)));
static void *lit_sb_thread(void *arg)
{
  thr *t = arg;
  int me = t->id & 1;
  uint64_t *mine = me ? &lit_y : &lit_x, *other = me ? &lit_x : &lit_y;
  place(t);
  start_barrier();
  for (uint64_t i = 1; !LD(&stop_flag); i++) {
    while (LD(&sb_round[1 - me]) + 1 < i && !LD(&stop_flag)) { }
    for (long f = 0; f < fill_f; f++) ST(&fill[t->id][f % FILL_LINES][0], i);
    ST(mine, i);
    uint64_t r = LD(other);
    ST(&lit_r[me][0], r);
    ST(&sb_round[me], i);
    if (r < i) {
      /* the other thread had started round i (it waits for us), so if it
       * also read a value < i, both read old values; checked by thread 0 */
      if (me == 0) {
        while (LD(&sb_round[1]) < i && !LD(&stop_flag)) { }
        uint64_t r1 = LD(&lit_r[1][0]);
        if (LD(&sb_round[1]) == i && r1 < i) t->lit_hits++;
      }
    }
    t->iters = i;
  }
  return NULL;
}

static void usage(void)
{
  fprintf(stderr,
          "usage: ebr-VARIANT [-p mp|sb|litmus-mp|litmus-sb] [-w writers] [-r readers] [-n noise]\n"
          "       [-W worlds] [-M chase-misses] [-K multiplies] [-D use-steps] [-Q quiescent-spin]\n"
          "       [-F filler-stores] [-x writer-extra-leaves] [-L writer-lag] [-s seconds] [-S seed] [-a (pin, Linux)] [-v]\n");
  exit(2);
}

int main(int argc, char **argv)
{
  int c;
  while ((c = getopt(argc, argv, "p:w:r:n:W:M:K:D:Q:F:x:L:s:S:av")) != -1) {
    switch (c) {
    case 'p':
      if (!strcmp(optarg, "mp")) pattern = P_MP;
      else if (!strcmp(optarg, "sb")) pattern = P_SB;
      else if (!strcmp(optarg, "litmus-mp")) pattern = P_LIT_MP;
      else if (!strcmp(optarg, "litmus-sb")) pattern = P_LIT_SB;
      else usage();
      break;
    case 'w': nwriters = atoi(optarg); break;
    case 'r': nreaders = atoi(optarg); break;
    case 'n': nnoise = atoi(optarg); break;
    case 'W': nworlds = atoi(optarg); break;
    case 'M': chase_m = atol(optarg); break;
    case 'K': mul_k = atol(optarg); break;
    case 'D': use_d = atol(optarg); break;
    case 'Q': quies_q = atol(optarg); break;
    case 'F': fill_f = atol(optarg); break;
    case 'x': wextra = atol(optarg); break;
    case 'L': wlag = atol(optarg); break;
    case 's': seconds = atof(optarg); break;
    case 'S': seed = strtoull(optarg, NULL, 0); break;
    case 'a': pin = 1; break;
    case 'v': verbose = 1; break;
    default: usage();
    }
  }
  if (pattern == P_LIT_MP) { nwriters = 1; nreaders = 1; }
  if (pattern == P_LIT_SB) { nwriters = 0; nreaders = 2; }
  int nprocs = nwriters + nreaders;
  if (nwriters < 0 || nreaders < 0 || nnoise < 0 || nprocs + nnoise > MAX_THREADS || nprocs < 1
      || nworlds < 1 || nworlds > MAX_WORLDS || seconds <= 0)
    usage();
  if (pattern <= P_SB && nwriters < 1) usage();

  /* the pointer chase: one random cycle over 2^23 words (64 MB) */
  if (chase_m > 0) {
    chase_n = (size_t)1 << 23;
    chase = malloc(chase_n * sizeof(uint64_t));
    if (!chase) { perror("malloc"); return 2; }
    for (size_t i = 0; i < chase_n; i++) chase[i] = i;
    uint64_t r = seed * 0x9E3779B97F4A7C15ull + 1;
    for (size_t i = chase_n - 1; i > 0; i--) { /* Sattolo: a single cycle */
      size_t k = (size_t)(xs(&r) % i);
      uint64_t tmp = chase[i]; chase[i] = chase[k]; chase[k] = tmp;
    }
  }

  struct GC_state s0 = {0, (uint32_t)nprocs};
  if (pattern <= P_SB) {
    for (int w = 0; w < nworlds; w++) worlds[w] = EBR_new(&s0, free_obj);
  }

  int total = nprocs + nnoise;
  for (int i = 0; i < total; i++) {
    thr *t = aligned_alloc(128, sizeof(thr));
    if (!t) { perror("aligned_alloc"); return 2; }
    memset(t, 0, sizeof *t);
    t->id = i;
    t->s.procNumber = (uint32_t)i;
    t->s.numberOfProcs = (uint32_t)nprocs;
    t->role = i < nwriters ? 0 : i < nprocs ? 1 : 2;
    t->rng = seed * 0x2545F4914F6CDD1Dull + (uint64_t)i * 0x9E3779B97F4A7C15ull + 7;
    t->pos = chase_n ? (size_t)(xs(&t->rng) % chase_n) : 0;
    threads[i] = t;
  }
  if (pattern <= P_SB) {
    for (int w = 0; w < nworlds; w++)
      for (int j = 0; j < nwriters; j++) {
        obj *o = take_obj(threads[j]);
        init_obj(threads[j], o, w);
        links[w][j].p = o;
      }
  }

  for (int i = 0; i < total; i++) {
    thr *t = threads[i];
    void *(*fn)(void *);
    if (pattern == P_LIT_MP) fn = t->role == 0 ? lit_mp_writer : t->role == 1 ? lit_mp_reader : noise_main;
    else if (pattern == P_LIT_SB) fn = t->role == 1 ? lit_sb_thread : noise_main;
    else fn = t->role == 0 ? writer_main : t->role == 1 ? reader_main : noise_main;
    if (pthread_create(&t->th, NULL, fn, t)) { perror("pthread_create"); return 2; }
  }
  struct timespec ts;
  ts.tv_sec = (time_t)seconds;
  ts.tv_nsec = (long)((seconds - (double)ts.tv_sec) * 1e9);
  while (nanosleep(&ts, &ts) == -1 && errno == EINTR) { }
  __atomic_store_n(&stop_flag, 1, __ATOMIC_SEQ_CST);
  for (int i = 0; i < total; i++) pthread_join(threads[i]->th, NULL);

  uint64_t witers = 0, riters = 0, retires = 0, frees = 0, skipped = 0, uses = 0;
  uint64_t dp = 0, dc = 0, dw = 0, lit = 0;
  for (int i = 0; i < total; i++) {
    thr *t = threads[i];
    if (t->role == 0) witers += t->iters; else if (t->role == 1) riters += t->iters;
    retires += t->retires; frees += t->frees; skipped += t->skipped; uses += t->uses;
    dp += t->det_poison; dc += t->det_changed; dw += t->det_waf; lit += t->lit_hits;
  }
  uint64_t ep_min = UINT64_MAX, ep_max = 0;
  if (pattern <= P_SB)
    for (int w = 0; w < nworlds; w++) {
      uint64_t e = LD(&worlds[w]->epoch);
      if (e < ep_min) ep_min = e;
      if (e > ep_max) ep_max = e;
    }
  else ep_min = 0;
  uint64_t det = dp + dc + dw;
  printf("RESULT variant=%s pattern=%s writers=%d readers=%d noise=%d worlds=%d M=%ld K=%ld D=%ld Q=%ld F=%ld x=%ld L=%ld s=%g seed=%" PRIu64
         " | detections=%" PRIu64 " poison=%" PRIu64 " changed=%" PRIu64 " waf=%" PRIu64
         " | reader_iters=%" PRIu64 " uses=%" PRIu64 " writer_iters=%" PRIu64 " retires=%" PRIu64 " frees=%" PRIu64 " skipped=%" PRIu64
         " epochs=%" PRIu64 "..%" PRIu64 " litmus_hits=%" PRIu64 "\n",
         VARIANT, pattern_names[pattern], nwriters, nreaders, nnoise, nworlds, chase_m, mul_k, use_d, quies_q, fill_f, wextra, wlag, seconds, seed,
         det, dp, dc, dw, riters, uses, witers, retires, frees, skipped, ep_min, ep_max, lit);
  for (int i = 0; i < total; i++)
    for (int k = 0; k < threads[i]->nrep; k++) printf("  %s\n", threads[i]->reports[k]);
  if (pattern <= P_SB && frees == 0) {
    printf("WARNING: nothing was freed; the run tests nothing\n");
    return 2;
  }
  return det ? 1 : 0;
}
