/* walk.c: GenMC model of the fishy walk of HM_foreachPublic against one writer that fills the list's last
 * chunk and appends a new one, under weak memory. The logic of the walk over all interleavings is ../check.py's
 * subject; this file asks which memory orders the walk needs, on main, with fork PR 30 (upstream PR 272) and
 * with fork PR 31 (PR 273).
 *
 * Code: upstream main ad125186b, runtime/gc/remembered-set.c:101-158 (the walk), concurrent-list.c:8-100 (the
 * writer); PR 272 = 36ce2e291; PR 273 = ecef7ab9c.
 *
 * Locations. Two chunks: Z, the list's only chunk at the start (one complete entry E0, one free slot), and Y,
 * the block the writer's allocateChunkInConcList takes. Before the writer prepares it, Y holds what a reused
 * block holds: a stale frontier (full), stale entries (GARB) and a stale nextChunk (GARBN). An entry is one
 * word (its object); the two-word entry is PR 273's subject.
 *   frontier[c], next[c], retire[c], slot[c][i]; first, last (the list); mtx (the list's mutex).
 *
 * Writer (CC_storeInConcListWithPurpose, twice: E1 goes to Z, E2 finds Z full, appends Y and goes to Y):
 *   c = last                                        concurrent-list.c:74    plain | PR 273 acquire
 *   f = frontier[c]; full: alloc(c), again          :80-85                  plain | PR 273 relaxed
 *   CAS(frontier[c], f, f+1)                        :88                     seq_cst (__sync)
 *   slot[c][f] = e                                  :91                     plain | PR 273 release
 *   alloc: last != c: return                        :16                     plain | PR 273 acquire
 *     Y: frontier = 0, next = NULL, slots = 0       :21 (HM_getFreeChunk), :41 (memset)     plain
 *     last == c: lock; last == c:                   :44-46
 *       first == NULL: first = Y                    :47-49                  plain | PR 273 release
 *       next[c] = Y                                 :50-52                  plain | PR 273 release
 *       last = Y; unlock                            :53-56                  plain | PR 273 release
 * Walker (HM_foreachPublic with trackFishyChunks):
 *   first == NULL: return; chunk = first            remembered-set.c:108, :121   plain | PR 273 acquire
 *   CC_getLastChunk                                 :122                    lock; plain; unlock
 *   scan: f = frontier[chunk]                       :131                    plain | PR 273 relaxed
 *         slot[chunk][p] != 0: visit                :132-136                plain | PR 273 acquire
 *   fishy: retire || next == NULL                   :137                    plain | PR 273 next (acquire), retire
 *                                                                           (relaxed), p < frontier (relaxed)
 *   chunk = next[chunk]                             :144                    plain | PR 273 acquire
 *   checkFishyChunks                                :63-99, :146            as the scan
 *   last = CC_getLastChunk                          :147                    lock; plain; unlock
 *   last != last fishy chunk:                       :148
 *     main: chunk = chunk->nextChunk, chunk NULL    :149-150                the assert below fails
 *     PR 272: chunk = load(next[last fishy])          36ce2e291               acquire | CONT_RLX | CONT_PLAIN
 * Asserts (the walker): the NULL dereference; every chunk reached is Y (not GARBN); every entry visited is E0,
 * E1 or E2 (not GARB) and is visited once; PR 272's load is not NULL; E0, complete before the walk, is visited.
 *
 * "plain": without -DHW (run.sh: the rc11 column) a plain access is a C non-atomic access, and GenMC reports
 * any two conflicting accesses that happens-before does not order (a data race). With -DHW (run.sh: rc11hw,
 * tso, arm8, imm) plain accesses are relaxed atomics: what the hardware does when the compiler emits the plain
 * loads and stores as written; the asserts on values then do the checking (same convention as
 * ../../parclear-route-a1word/genmc).
 *
 * Flags:
 *   FIX272      PR 272's continuation (otherwise main's two lines)
 *   P273        PR 273's atomics and fishy condition
 *   NO_S1       main only: executions that reach the NULL dereference are dropped (to see what else main does)
 *   NO_HOP      executions where the scan's own step (:144) finds a successor are dropped: the walker reaches Y
 *               only through PR 272's continuation
 *   CONT_RLX    PR 272's load relaxed; CONT_PLAIN: a plain load
 *   NOLOCK      CC_getLastChunk at :147 without the mutex (a relaxed load): a control, not a proposal
 */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>

#include <genmc.h>

#define CAP 2
#define NULLC (-1L)
#define Z 0
#define Y 1
#define NCH 2
#define E0 1L
#define E1 2L
#define E2 4L
#define GARB 64L
#define GARBN 7L

long frontier[NCH] = {1, CAP};
long next[NCH] = {NULLC, GARBN};
long retire[NCH] = {0, 0};
long slot[NCH][CAP] = {{E0, 0}, {GARB, GARB}};
long first = Z, last = Z;
pthread_mutex_t mtx;

#define RLX(x) __atomic_load_n(&(x), __ATOMIC_RELAXED)
#define ACQ(x) __atomic_load_n(&(x), __ATOMIC_ACQUIRE)
#define REL(x, v) __atomic_store_n(&(x), (v), __ATOMIC_RELEASE)
#define RLXS(x, v) __atomic_store_n(&(x), (v), __ATOMIC_RELAXED)
#ifdef HW
#define PL(x) RLX(x)
#define PLS(x, v) RLXS(x, v)
#else
#define PL(x) (x)
#define PLS(x, v) ((x) = (v))
#endif

#ifdef P273
#define PTR_LOAD(x) ACQ(x)
#define PTR_STORE(x, v) REL(x, v)
#define FR_LOAD(c) RLX(frontier[c])
#define SLOT_LOAD(c, i) ACQ(slot[c][i])
#define SLOT_STORE(c, i, v) REL(slot[c][i], v)
#define RET_LOAD(c) RLX(retire[c])
#else
#define PTR_LOAD(x) PL(x)
#define PTR_STORE(x, v) PLS(x, v)
#define FR_LOAD(c) PL(frontier[c])
#define SLOT_LOAD(c, i) PL(slot[c][i])
#define SLOT_STORE(c, i, v) PLS(slot[c][i], v)
#define RET_LOAD(c) PL(retire[c])
#endif

#if defined(CONT_RLX)
#define CONT_LOAD(x) RLX(x)
#elif defined(CONT_PLAIN)
#define CONT_LOAD(x) PL(x)
#else
#define CONT_LOAD(x) ACQ(x)
#endif

/* ---- writer ---- */
static void alloc(long lastc) {
  if (PTR_LOAD(last) != lastc) return;
  long n = Y;
  PLS(frontier[n], 0);
  PLS(next[n], NULLC);
  for (int i = 0; i < CAP; i++) PLS(slot[n][i], 0);
  if (PTR_LOAD(last) == lastc) {
    pthread_mutex_lock(&mtx);
    if (last == lastc) {
      if (first == NULLC) PTR_STORE(first, n);
      if (lastc != NULLC) PTR_STORE(next[lastc], n);
      PTR_STORE(last, n);
    }
    pthread_mutex_unlock(&mtx);
  }
}

static void store(long e) {
  for (;;) {
    long c = PTR_LOAD(last);
    if (c == NULLC) { alloc(c); continue; }
    long f = FR_LOAD(c);
    if (CAP - f < 1) { alloc(c); continue; }
    long exp = f;
    if (__atomic_compare_exchange_n(&frontier[c], &exp, f + 1, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST)) {
      SLOT_STORE(c, f, e);
      return;
    }
  }
}

static void *writer(void *arg) {
  (void)arg;
  store(E1);
  store(E2);
  return NULL;
}

/* ---- walker ---- */
static long seen;
static void visit(long v) {
  assert(v == E0 || v == E1 || v == E2); /* not a stale word of a reused block */
  assert(!(seen & v));                   /* once */
  seen |= v;
}

static long getLastChunk(void) {
  long c;
  pthread_mutex_lock(&mtx);
  c = last;
  pthread_mutex_unlock(&mtx);
  return c;
}

static void *walker(void *arg) {
  (void)arg;
  long fchunk[NCH], fscanned[NCH];
  int nf = 0;
  if (PTR_LOAD(first) == NULLC) return NULL;
  long chunk = PTR_LOAD(first);
  long lastc = getLastChunk();
  while (chunk != NULLC) {
    while (chunk != NULLC) {
      assert(chunk == Z || chunk == Y);
      long p = 0;
      long f = FR_LOAD(chunk);
      while (p < f && p < CAP) {
        long v = SLOT_LOAD(chunk, p);
        if (v == 0) break;
        visit(v);
        p++;
      }
#ifdef P273
      if (PTR_LOAD(next[chunk]) == NULLC || RET_LOAD(chunk) || p < FR_LOAD(chunk))
#else
      if (RET_LOAD(chunk) || PTR_LOAD(next[chunk]) == NULLC)
#endif
      {
        assert(nf < NCH);
        fchunk[nf] = chunk;
        fscanned[nf] = p;
        nf++;
      }
      chunk = PTR_LOAD(next[chunk]);
#ifdef NO_HOP
      __VERIFIER_assume(chunk == NULLC);
#endif
    }
    /* checkFishyChunks */
    int changed = 1;
    while (changed) {
      changed = 0;
      for (int i = nf - 1; i >= 0; i--) {
        long c = fchunk[i];
        long p = fscanned[i];
        long f = FR_LOAD(c);
        for (;;) {
          while (p < f && p < CAP) {
            long v = SLOT_LOAD(c, p);
            if (v == 0) break;
            visit(v);
            p++;
          }
          f = FR_LOAD(c);
          if (p >= f) break;
          /* an entry is being written: the code spins here; drop the executions that would spin */
          __VERIFIER_assume(SLOT_LOAD(c, p) != 0);
        }
        if (p != fscanned[i]) {
          fscanned[i] = p;
          changed = 1;
        }
      }
    }
#ifdef NOLOCK
    lastc = RLX(last);
#else
    lastc = getLastChunk();
#endif
    assert(nf >= 1);
    if (lastc != fchunk[nf - 1]) {
#ifdef FIX272
      chunk = CONT_LOAD(next[fchunk[nf - 1]]);
      assert(chunk != NULLC); /* the appender set it before lastChunk, under the mutex */
#else
#ifdef NO_S1
      __VERIFIER_assume(0);
#endif
      assert(chunk != NULLC); /* remembered-set.c:149-150: chunk->nextChunk with chunk NULL */
#endif
    }
  }
  assert(seen & E0);
  (void)lastc;
  return NULL;
}

int main(void) {
  pthread_t tw, tk;
  pthread_mutex_init(&mtx, NULL);
  pthread_create(&tw, NULL, writer, NULL);
  pthread_create(&tk, NULL, walker, NULL);
  pthread_join(tw, NULL);
  pthread_join(tk, NULL);
  return 0;
}
