/* remset.c: GenMC model of MPL's public remembered-set list (runtime/gc/concurrent-list.c and
 * runtime/gc/remembered-set.c): writers, a join's append, and the collector's walk, under weak memory.
 *
 * Code: upstream main ad125186b ("main"; the two files are the same at dc5ddf163, the PR's base) and fork PR 31 =
 * upstream PR 273, branch fix-public-remset-publish at ecef7ab9c ("fix"). Line numbers below are the fix's.
 *
 * Model                                      code
 *   chunk {next, retire, frontier, limit,    HM_chunk (chunk.h); an entry is struct HM_remembered {from, object},
 *          from[CAP], object[CAP]}           16 bytes; frontier and limit are slot indexes here
 *   list {first, last, mutex}                CC_concList
 *   get_free + the plain init stores         HM_getFreeChunkWithPurpose (HM_initializeChunk) and the memset,
 *                                            concurrent-list.c:29-49. A pool chunk starts as GARBAGE (recycled
 *                                            memory), so a reader not ordered after the init sees garbage.
 *   allocate()                               allocateChunkInConcList, concurrent-list.c:16-77
 *   store()                                  CC_storeInConcListWithPurpose, concurrent-list.c:80-118
 *   append()                                 CC_appendConcList, concurrent-list.c:208-235
 *   pop()                                    CC_popAsChunkList, concurrent-list.c:191-198
 *   get_last()                               CC_getLastChunk, concurrent-list.c:200-206
 *   published()                              isPublishedEntry, remembered-set.c:24-26
 *   visit()                                  f->fun: tryUnpinOrKeepPinned reads object and from (plain)
 *   check_fishy()                            checkFishyChunks, remembered-set.c:97-133
 *   walk_tracked()                           HM_foreachPublic with trackFishyChunks, remembered-set.c:155-199
 *   walk_popped()                            the other path, remembered-set.c:146-153 and foreachInPoppedChunks
 *
 * Checks (asserts):
 *   E  a visited entry has from == BOGUS and a real object (the crash of PR 273 is from == 0);
 *   G  nobody uses a chunk's garbage: frontier and limit in range, next not garbage, object 0 or real;
 *   R  (the walk) a chunk with a successor read as not retired was not linked by append;
 *   Q  (-DQCHK) a chunk the walk does not mark fishy was scanned to its limit;
 *   P  (-DOBS) every entry complete before the walk's last pass over the fishy chunks began was visited.
 *      "Complete before" needs an order the memory model knows: the writer sets done[i] (seq_cst) after its
 *      store, the joiner after its append; the walker reads done[] (seq_cst) at the start of each pass.
 *   and no entry is visited twice.
 * Under rc11 the plain accesses are C non-atomic accesses and GenMC reports a data race for any unordered
 * conflicting pair. Under tso, arm8 and imm they are relaxed atomics (-DHW, set by run.sh): GenMC's hardware
 * models keep plain stores more ordered than the hardware does (see ../../ebr-genmc/, its calibration), and the asserts check.
 *
 * Flags.
 *   FIX            the fix's orders and logic; without it, main's
 *   NO_C3          FIX without commit 3's clause (p < reloaded frontier)
 *   COND_RET_FIRST FIX reading retireChunk before nextChunk (main's order of the two loads)
 *   APP_NEXT_FIRST FIX storing nextChunk before retireChunk in append (main's order of the two stores)
 *   site_RLX       one site of the fix weakened to relaxed: ENT_ST ENT_LD FIRST_ST NEXT_ST LAST_ST APP_ST NULL_ST
 *                  W_FIRST_LD W_NEXT1_LD (:181) W_NEXT2_LD (:190) S_LAST_LD (:84) A_LAST_LD (:24, :54)
 *   MEMCPY_REV     main's memcpy writes the object word first
 *   TAIL30         the walk's tail as in fork PR 30 / PR 272 (go on from the last chunk scanned); without it the
 *                  model stops the walk where main dereferences NULL, and checks nothing after
 *   NW, NW2        writers into list 1, into list 2;  CAP slots per chunk;  PRE entries already in list 1's chunk
 *   EMPTY          list 1 starts empty (otherwise one chunk with PRE entries)
 *   JOIN           a joiner appends list 2 to list 1; L2PRE: list 2 starts with one chunk holding one entry
 *   POPWALK        the walker takes the popped path;  NOWALK no walker
 *   NO_156         the tracked walk without its CC_getLastChunk call at :156 (its value is not used; the call
 *                  takes the list's mutex)
 *   LATE           after the tracked walk: its pop (:202-203), then a later collection's HM_foreachPrivate over
 *                  the same chunks (plain loads, :55-72), while a writer that read lastChunk before the pop may
 *                  still be storing (the companion issue 274's window)
 *   QCHK, OBS      checks Q and P
 */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stddef.h>

#include <genmc.h>

#ifndef NW
#define NW 2
#endif
#ifndef NW2
#define NW2 0
#endif
#ifndef CAP
#define CAP 1
#endif
#ifndef PRE
#define PRE 0
#endif
#ifdef L2PRE
#define NL2PRE 1
#else
#define NL2PRE 0
#endif
#define NT (NW + NW2)
#define NENT (NT + PRE + NL2PRE)
#define SPARE (NT + 1)
#define BOGUS 1L
#define OBJ0 0x100L
#define GARB 0x5a5aL

#define RLX __ATOMIC_RELAXED
#define REL __ATOMIC_RELEASE
#define ACQ __ATOMIC_ACQUIRE
#define LD(x, o) __atomic_load_n(&(x), o)
#define ST(x, v, o) __atomic_store_n(&(x), (v), o)
#ifdef HW
#define NA_LOAD(x) LD(x, RLX)
#define NA_STORE(x, v) ST(x, v, RLX)
#else
#define NA_LOAD(x) (x)
#define NA_STORE(x, v) ((x) = (v))
#endif

/* store sites: release in the fix */
#define DEF_ST(site) (defined(FIX) && !defined(site##_RLX))
#if !defined(FIX)
#define ENT_ST(x, v) NA_STORE(x, v)
#define FIRST_ST(x, v) NA_STORE(x, v)
#define NEXT_ST(x, v) NA_STORE(x, v)
#define LAST_ST(x, v) NA_STORE(x, v)
#define APP_ST(x, v) NA_STORE(x, v)
#define NULL_ST(x, v) NA_STORE(x, v)
#define ENT_LD(x) NA_LOAD(x)
#define W_FIRST_LD(x) NA_LOAD(x)
#define W_NEXT1_LD(x) NA_LOAD(x)
#define W_NEXT2_LD(x) NA_LOAD(x)
#define S_LAST_LD(x) NA_LOAD(x)
#define A_LAST_LD(x) NA_LOAD(x)
#define FRONT_LD(x) NA_LOAD(x)
#define RET_ST(x, v) NA_STORE(x, v)
#define RET_LD(x) NA_LOAD(x)
#else
#ifdef ENT_ST_RLX
#define ENT_ST(x, v) ST(x, v, RLX)
#else
#define ENT_ST(x, v) ST(x, v, REL)
#endif
#ifdef FIRST_ST_RLX
#define FIRST_ST(x, v) ST(x, v, RLX)
#else
#define FIRST_ST(x, v) ST(x, v, REL)
#endif
#ifdef NEXT_ST_RLX
#define NEXT_ST(x, v) ST(x, v, RLX)
#else
#define NEXT_ST(x, v) ST(x, v, REL)
#endif
#ifdef LAST_ST_RLX
#define LAST_ST(x, v) ST(x, v, RLX)
#else
#define LAST_ST(x, v) ST(x, v, REL)
#endif
#ifdef APP_ST_RLX
#define APP_ST(x, v) ST(x, v, RLX)
#else
#define APP_ST(x, v) ST(x, v, REL)
#endif
#ifdef NULL_ST_RLX
#define NULL_ST(x, v) ST(x, v, RLX)
#else
#define NULL_ST(x, v) ST(x, v, REL)
#endif
#ifdef ENT_LD_RLX
#define ENT_LD(x) LD(x, RLX)
#else
#define ENT_LD(x) LD(x, ACQ)
#endif
#ifdef W_FIRST_LD_RLX
#define W_FIRST_LD(x) LD(x, RLX)
#else
#define W_FIRST_LD(x) LD(x, ACQ)
#endif
#ifdef W_NEXT1_LD_RLX
#define W_NEXT1_LD(x) LD(x, RLX)
#else
#define W_NEXT1_LD(x) LD(x, ACQ)
#endif
#ifdef W_NEXT2_LD_RLX
#define W_NEXT2_LD(x) LD(x, RLX)
#else
#define W_NEXT2_LD(x) LD(x, ACQ)
#endif
#ifdef S_LAST_LD_RLX
#define S_LAST_LD(x) LD(x, RLX)
#else
#define S_LAST_LD(x) LD(x, ACQ)
#endif
#ifdef A_LAST_LD_RLX
#define A_LAST_LD(x) LD(x, RLX)
#else
#define A_LAST_LD(x) LD(x, ACQ)
#endif
#define FRONT_LD(x) LD(x, RLX)
#define RET_ST(x, v) ST(x, v, RLX)
#define RET_LD(x) LD(x, RLX)
#endif

typedef struct chunk {
  struct chunk *next;
  long retire;
  long frontier;
  long limit;
  long from[CAP];
  long object[CAP];
} chunk;

typedef struct list {
  chunk *first;
  chunk *last;
  pthread_mutex_t mutex;
} list;

static chunk garb;                 /* where a garbage nextChunk points */
static chunk pool[NT + 1][SPARE];  /* each writer's free chunks */
static int npool[NT + 1];
static chunk pre0, pre2;           /* the chunks the lists start with */
static list list1, list2;
#ifdef OBS
static _Atomic long done[NENT];
#endif

static chunk *get_free(int tid)
{
  assert(npool[tid] < SPARE);
  return &pool[tid][npool[tid]++];
}

static void allocate(list *L, chunk *lastc, int tid)
{
  if (A_LAST_LD(L->last) != lastc)                       /* :24 */
    return;
  chunk *c = get_free(tid);                              /* :29 */
  NA_STORE(c->next, NULL);                               /* HM_initializeChunk */
  NA_STORE(c->retire, 0);
  NA_STORE(c->frontier, 0);
  NA_STORE(c->limit, CAP);
  for (int k = 0; k < CAP; k++) {                        /* memset :49 */
    NA_STORE(c->from[k], 0);
    NA_STORE(c->object[k], 0);
  }
  if (A_LAST_LD(L->last) == lastc) {                     /* :54 */
    pthread_mutex_lock(&L->mutex);
    if (NA_LOAD(L->last) == lastc) {                     /* :56 */
      if (NA_LOAD(L->first) == NULL)
        FIRST_ST(L->first, c);                           /* :58 */
      if (lastc != NULL)
        NEXT_ST(lastc->next, c);                         /* :61 */
      LAST_ST(L->last, c);                               /* :63 */
    }
    pthread_mutex_unlock(&L->mutex);
  }
  /* not linked: freed (:69); the model never hands it out again */
}

static void store(list *L, int id, int tid)
{
  while (1) {
    chunk *c = S_LAST_LD(L->last);                       /* :84 */
    if (c == NULL) {
      allocate(L, c, tid);
      continue;
    }
    assert(c != &garb);
    long f = FRONT_LD(c->frontier);                      /* :90 */
    long lim = NA_LOAD(c->limit);                        /* :91 */
    assert(0 <= f && f <= CAP && lim == CAP);            /* G */
    if (lim - f < 1) {
      allocate(L, c, tid);                               /* :93 */
      continue;
    }
    if (__sync_bool_compare_and_swap(&c->frontier, f, f + 1)) {   /* :98 */
#if !defined(FIX) && defined(MEMCPY_REV)
      NA_STORE(c->object[f], OBJ0 + id);
      NA_STORE(c->from[f], BOGUS);
#else
      NA_STORE(c->from[f], BOGUS);                       /* :107 (main: memcpy :91) */
      ENT_ST(c->object[f], OBJ0 + id);                   /* :109 */
#endif
      return;
    }
  }
}

static void pop(list *L, chunk **first, chunk **last)
{
  pthread_mutex_lock(&L->mutex);
  *first = NA_LOAD(L->first);
  NULL_ST(L->first, NULL);                               /* :194 */
  *last = NA_LOAD(L->last);
  NULL_ST(L->last, NULL);                                /* :196 */
  pthread_mutex_unlock(&L->mutex);
}

static chunk *get_last(list *L)
{
  pthread_mutex_lock(&L->mutex);
  chunk *c = NA_LOAD(L->last);
  pthread_mutex_unlock(&L->mutex);
  return c;
}

static void append(list *L1, list *L2)
{
  chunk *f, *l;
  pop(L2, &f, &l);                                       /* :211-216 */
  if (f == NULL || l == NULL)
    return;
  pthread_mutex_lock(&L1->mutex);
  chunk *l1 = NA_LOAD(L1->last);
  if (l1 == NULL) {
    APP_ST(L1->first, f);                                /* :225 */
    APP_ST(L1->last, l);                                 /* :226 */
  } else {
#if !defined(FIX) || defined(APP_NEXT_FIRST)
    APP_ST(l1->next, f);                                 /* main :211 */
    RET_ST(l1->retire, 1);                               /* main :212 */
#else
    RET_ST(l1->retire, 1);                               /* :229 */
    APP_ST(l1->next, f);                                 /* :230 */
#endif
    APP_ST(L1->last, l);                                 /* :232 */
  }
  pthread_mutex_unlock(&L1->mutex);
}

/* ---- the walker (one thread) ---- */
static int visited[NENT];
static long snap[NENT];
static chunk *fc_chunk[4 * (NT + 3)];
static long fc_scanned[4 * (NT + 3)];
static int nfishy;
static int walk_ended;

static bool published(chunk *c, long p)
{
  long o = ENT_LD(c->object[p]);                         /* remembered-set.c:25 */
  assert(o == 0 || (OBJ0 <= o && o < OBJ0 + NENT));      /* G */
  return o != 0;
}

static void visit(chunk *c, long p)
{
  long o = NA_LOAD(c->object[p]);
  long fr = NA_LOAD(c->from[p]);
  assert(fr == BOGUS);                                   /* E */
  assert(OBJ0 <= o && o < OBJ0 + NENT);
  visited[o - OBJ0]++;
  assert(visited[o - OBJ0] == 1);
}

static long front(chunk *c)
{
  long f = FRONT_LD(c->frontier);
  assert(0 <= f && f <= CAP);                            /* G */
  return f;
}

static void check_fishy(void)
{
  bool changed = true;
  while (changed) {
#ifdef OBS
    for (int i = 0; i < NENT; i++)
      snap[i] = atomic_load(&done[i]);
#endif
    changed = false;
    for (int i = nfishy - 1; i >= 0; i--) {
      chunk *c = fc_chunk[i];
      long p = fc_scanned[i];
      long fr = front(c);                                /* :113 */
      while (1) {
        while (p < fr && published(c, p)) {              /* :116 */
          visit(c, p);
          p++;
        }
        fr = front(c);                                   /* :121 */
        if (p >= fr)
          break;
        __VERIFIER_assume(published(c, p));              /* the spin: wait for the writer */
      }
      if (p != fc_scanned[i]) {
        fc_scanned[i] = p;
        changed = true;
      }
    }
  }
}

static void walk_tracked(list *L)
{
  if (W_FIRST_LD(L->first) == NULL)                      /* :142 */
    return;
  chunk *c = W_FIRST_LD(L->first);                       /* :155 */
#ifndef NO_156
  (void)get_last(L);                                     /* :156 */
#endif
  __VERIFIER_assume(c != NULL);                          /* no concurrent pop of this list in the model */
  while (c != NULL) {
    while (c != NULL) {
      assert(c != &garb);                                /* G */
      long p = 0;
      long fr = front(c);                                /* :165 */
      while (p < fr && published(c, p)) {                /* :166 */
        visit(c, p);
        p++;
      }
      bool fishy;
      chunk *nx;
#if !defined(FIX) || defined(COND_RET_FIRST)
      {
        long r = RET_LD(c->retire);                      /* main :137 */
        nx = W_NEXT1_LD(c->next);
        fishy = r || nx == NULL;
      }
#else
      nx = W_NEXT1_LD(c->next);                          /* :181 */
      fishy = nx == NULL || RET_LD(c->retire);           /* :182 */
#endif
#if defined(FIX) && !defined(NO_C3)
      fishy = fishy || p < front(c);                     /* :183 */
#endif
#ifdef JOIN
      /* R: in the model's join scenarios, list 1's first chunk gets a successor from a full-chunk
       * allocation only when it is full; any other successor came from append, and must show as retired */
      if (!fishy && c == &pre0 && nx == &pre2)
        assert(0 && "append-linked chunk read as not retired");
#endif
      if (fishy) {
        fc_chunk[nfishy] = c;
        fc_scanned[nfishy] = p;
        nfishy++;
      }
#ifdef QCHK
      else
        assert(p == CAP);                                /* Q */
#endif
      c = W_NEXT2_LD(c->next);                           /* :190 */
    }
    check_fishy();                                       /* :192 */
    chunk *last = get_last(L);                           /* :193 */
    if (last != fc_chunk[nfishy - 1]) {
#ifdef TAIL30
      c = LD(fc_chunk[nfishy - 1]->next, ACQ);           /* fork PR 30 */
      assert(c != NULL);
#else
      return;                                            /* main: chunk->nextChunk with chunk == NULL (PR 272) */
#endif
    }
  }
  walk_ended = 1;
#ifdef OBS
  for (int i = 0; i < NENT; i++)
    assert(!snap[i] || visited[i] == 1);                 /* P */
#endif
}

static void walk_popped(list *L)
{
  if (W_FIRST_LD(L->first) == NULL)                      /* :142 */
    return;
  chunk *c, *l;
  pop(L, &c, &l);                                        /* :149 */
  while (c != NULL) {
    assert(c != &garb);
    long p = 0;
    long fr = front(c);                                  /* :45 */
    while (p < fr && published(c, p)) {                  /* :46 */
      visit(c, p);
      p++;
    }
    c = NA_LOAD(c->next);                                /* :51 */
  }
}

/* HM_foreachPrivate over the chunks the tracked walk's pop moved to the private list */
static void walk_private_after_pop(list *L)
{
  chunk *c, *l;
  pop(L, &c, &l);                                        /* :202 */
  while (c != NULL) {
    long p = 0;
    long fr = NA_LOAD(c->frontier);                      /* :64 */
    while (p < fr && NA_LOAD(c->object[p]) != 0) {       /* :65 */
      long from = NA_LOAD(c->from[p]);                   /* f->fun */
      assert(from == BOGUS);                             /* E */
      p++;
    }
    c = NA_LOAD(c->next);                                /* :70 */
  }
}

static int ids[NT + 1];

static void *writer1(void *arg)
{
  int id = *(int *)arg;
  store(&list1, id, id);
#ifdef OBS
  atomic_store(&done[id], 1);
#endif
  return NULL;
}

static void *writer2(void *arg)
{
  int id = *(int *)arg;
  store(&list2, id, id);
  return NULL;
}

static void *joiner(void *arg)
{
  (void)arg;
  append(&list1, &list2);
#if defined(OBS) && defined(L2PRE)
  atomic_store(&done[NT + PRE], 1);
#endif
  return NULL;
}

static void *walker(void *arg)
{
  (void)arg;
#ifdef POPWALK
  walk_popped(&list1);
#else
  walk_tracked(&list1);
#ifdef LATE
  walk_private_after_pop(&list1);
#endif
#endif
  return NULL;
}

int main(void)
{
  pthread_t t[NT + 2];
  int n = 0;
  garb.next = &garb;
  for (int i = 0; i <= NT; i++)
    for (int j = 0; j < SPARE; j++) {
      chunk *c = &pool[i][j];
      c->next = &garb;
      c->retire = GARB;
      c->frontier = GARB;
      c->limit = GARB;
      for (int k = 0; k < CAP; k++) {
        c->from[k] = GARB;
        c->object[k] = GARB;
      }
    }
  pthread_mutex_init(&list1.mutex, NULL);
  pthread_mutex_init(&list2.mutex, NULL);
#ifndef EMPTY
  pre0.limit = CAP;
  pre0.frontier = PRE;
  for (int k = 0; k < PRE; k++) {
    pre0.from[k] = BOGUS;
    pre0.object[k] = OBJ0 + NT + k;
#ifdef OBS
    done[NT + k] = 1;
#endif
  }
  list1.first = list1.last = &pre0;
#endif
#ifdef L2PRE
  pre2.limit = CAP;
  pre2.frontier = 1;
  pre2.from[0] = BOGUS;
  pre2.object[0] = OBJ0 + NT + PRE;
  list2.first = list2.last = &pre2;
#endif
  for (int i = 0; i < NT; i++) {
    ids[i] = i;
    pthread_create(&t[n++], NULL, i < NW ? writer1 : writer2, &ids[i]);
  }
#ifdef JOIN
  pthread_create(&t[n++], NULL, joiner, NULL);
#endif
#ifndef NOWALK
  pthread_create(&t[n++], NULL, walker, NULL);
#endif
  for (int i = 0; i < n; i++)
    pthread_join(t[i], NULL);
  return 0;
}
