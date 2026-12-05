/* ccmerge.c: GenMC model of the write barrier's push into a CC root list against the merge that frees it,
 * under weak memory. upstream issue 281 / upstream PR 292 (fork PR 44). Code lines at upstream main ad125186b, runtime/gc/.
 *
 * One heap H (a CC subheap of thread T's leaf, at depth 1), with its ConcurrentPackage:
 *   cc        H's ccstate: UNREG, REG, COLLECTING, DONE              concurrent-collection.h:56
 *   rootList  H's CC_stack*, malloc'ed by CC_initStack               concurrent-collection.c:80-89
 *   xdata     what the CC writes into H before CC_DONE (chunk list, remembered set, counts) and the merge reads
 * The CC_stack has allClosed and one bag (stacks[0]: mutex, isClosed, storage), malloc'ed apart, as in
 * concurrent-stack.c:13-29.
 *
 * T (the parent, and the left side of its par):
 *   registerCont: CC_initStack; cc = REG (seq_cst)                   hierarchical-heap.c:1189, :1250
 *   spawn: bot = 1 (seq_cst: ABP_deque_push_bot); depth = 2          abp-deque.c:25; Scheduler.sml:636-637
 *   GC_collect in the left side, leaf still at depth 1: HM_HH_maybeRequestCC
 *     main: mergeCompletedCCs                                        hierarchical-heap.c:978
 *     FIX:  only if leafDepth == depth                               787f69564
 *   join: wait for joined (the incounter's fetch-and-add and the spin on child->currentProcNum, both seq_cst)
 *                                                                    Scheduler.sml:156, :816-822; thread.c:296-303
 *   depth = 1; GC_collect at the leaf's depth: mergeCompletedCCs (both variants)
 * mergeCompletedCCs: if load(cc, acquire) == DONE: read xdata; CC_freeStack: free(stacks); stacks = NULL;
 *   free(rootList); rootList = NULL                                  :790, :844; concurrent-collection.c:107-113
 * R (the stolen right side): assume bot == 1 (acquire: ABP_deque_try_pop_top); the write barrier
 *   if cc != UNREG: l = rootList; if l: if !l->allClosed: lock bag; if !isClosed: storage++; unlock
 *                                                                    assign.c:149-152; concurrent-stack.c:51-85
 *   joined = 1 (seq_cst)
 * C (the CC): CAS cc REG -> COLLECTING; xdata = 1; close (lock bag, isClosed = 1, allClosed = 1, unlock);
 *   cc = DONE (seq_cst)                                              concurrent-collection.c:507, :559;
 *                                                                    concurrent-stack.c:196-216
 *
 * Errors GenMC reports: an access to freed memory (the use-after-free), a data race on a plain location (rc11),
 * the assert that the merge reads xdata == 1 once it has seen DONE (upstream PR 288's order), or the assert that the
 * barrier's unordered read of ccstate does not see UNREG (a stale read there would skip a push the CC needs).
 *
 * "Plain" accesses are C non-atomic accesses under rc11 (GenMC reports a race when two conflicting ones are not
 * ordered by happens-before). Under tso, arm8 and imm GenMC orders plain stores more than the hardware does
 * (see ../../ebr-genmc/, its calibration), so run.sh passes -DHW there and the plain locations become relaxed atomics.
 * In the code the barrier reads ccstate and allClosed with plain loads while other threads write them (ccstate
 * with atomic stores, allClosed under the bags' locks): formally races, on both builds. The default here models
 * those two loads as relaxed atomic loads, so that the errors reported are the ones the fix is about;
 * -DAC_PLAIN makes allClosed a plain location to show that race.
 *
 * Flags:
 *   FIX         the depth condition (otherwise main)
 *   NOACQ       the merge reads ccstate with a relaxed load (before upstream PR 288, ad125186b^2)
 *   JOIN_RLX    the join's flag is stored and loaded relaxed (what if the join did not synchronise)
 *   NOJOIN      T does not wait for R before going back to depth 1 (what the fix rests on: fork-join)
 *   AC_PLAIN    allClosed is a plain location
 *   OPEN        H is a heap that HM_HH_promoteChunks made DONE at a join with CCs outstanding
 *               (hierarchical-heap.c:470, a plain store): no CC ran on it, so its list is open and the
 *               push goes all the way to the bag's lock; no CC thread
 *   HW          plain locations are relaxed atomics (tso, arm8, imm)
 */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <genmc.h>

#define RLX memory_order_relaxed
#define ACQ memory_order_acquire
#define SC memory_order_seq_cst

#ifdef HW
#define PLAIN(t) _Atomic(t)
#define PRD(x) atomic_load_explicit(&(x), RLX)
#define PWR(x, v) atomic_store_explicit(&(x), v, RLX)
#else
#define PLAIN(t) t
#define PRD(x) (x)
#define PWR(x, v) ((x) = (v))
#endif

#ifdef AC_PLAIN
#define AC(t) PLAIN(t)
#define ACRD(x) PRD(x)
#define ACWR(x, v) PWR(x, v)
#else
#define AC(t) _Atomic(t)
#define ACRD(x) atomic_load_explicit(&(x), RLX)
#define ACWR(x, v) atomic_store_explicit(&(x), v, RLX)
#endif

enum { UNREG, REG, COLLECTING, DONE };

struct bag {
  pthread_mutex_t mutex;
  PLAIN(int) isClosed;
  PLAIN(int) storage;
};
struct cc_stack {
  AC(int) allClosed;
  PLAIN(struct bag *) stacks;
};

_Atomic int cc;
PLAIN(struct cc_stack *) rootList;
PLAIN(int) xdata;
_Atomic int bot;
_Atomic int joined;

#ifdef JOIN_RLX
#define JOIN_MO RLX
#else
#define JOIN_MO SC
#endif

static void merge(void)
{
#ifdef NOACQ
  int st = atomic_load_explicit(&cc, RLX);
#else
  int st = atomic_load_explicit(&cc, ACQ);
#endif
  if (st != DONE)
    return;
  assert(PRD(xdata) == 1);
  struct cc_stack *l = PRD(rootList);
  if (l) {
    struct bag *b = PRD(l->stacks);
    free(b);
    PWR(l->stacks, NULL);
    free(l);
    PWR(rootList, NULL);
  }
}

static void *T(void *a)
{
  (void)a;
  int depth = 1, leafDepth = 1;
  struct cc_stack *l = malloc(sizeof *l);
  struct bag *b = malloc(sizeof *b);
  ACWR(l->allClosed, 0);
  pthread_mutex_init(&b->mutex, NULL);
  PWR(b->isClosed, 0);
  PWR(b->storage, 0);
  PWR(l->stacks, b);
  PWR(rootList, l);
#ifdef OPEN
  PWR(xdata, 1);
  atomic_store_explicit(&cc, DONE, RLX);
#else
  atomic_store_explicit(&cc, REG, SC);
#endif
  atomic_store_explicit(&bot, 1, SC);
  depth = 2;
#ifdef FIX
  if (leafDepth == depth)
#endif
    merge();
#ifndef NOJOIN
  __VERIFIER_assume(atomic_load_explicit(&joined, JOIN_MO) == 1);
#endif
  depth = 1;
  if (leafDepth == depth)
    merge();
  return NULL;
}

static void *R(void *a)
{
  (void)a;
  __VERIFIER_assume(atomic_load_explicit(&bot, ACQ) == 1);
  int st = atomic_load_explicit(&cc, RLX);
  assert(st != UNREG); /* the registration is visible to whoever stole the right side */
  if (st != UNREG) {
    struct cc_stack *l = PRD(rootList);
    if (l) {
      if (!ACRD(l->allClosed)) {
        struct bag *b = PRD(l->stacks);
        pthread_mutex_lock(&b->mutex);
        if (!PRD(b->isClosed))
          PWR(b->storage, PRD(b->storage) + 1);
        pthread_mutex_unlock(&b->mutex);
      }
    }
  }
  atomic_store_explicit(&joined, 1, JOIN_MO);
  return NULL;
}

static void *C(void *a)
{
  (void)a;
  int e = REG;
  if (!atomic_compare_exchange_strong_explicit(&cc, &e, COLLECTING, SC, SC))
    return NULL;
  PWR(xdata, 1);
  struct cc_stack *l = PRD(rootList);
  struct bag *b = PRD(l->stacks);
  pthread_mutex_lock(&b->mutex);
  PWR(b->isClosed, 1);
  ACWR(l->allClosed, 1);
  pthread_mutex_unlock(&b->mutex);
  atomic_store_explicit(&cc, DONE, SC);
  return NULL;
}

int main(void)
{
  pthread_t t, r, c;
  pthread_create(&t, NULL, T, NULL);
  pthread_create(&r, NULL, R, NULL);
#ifndef OPEN
  pthread_create(&c, NULL, C, NULL);
#endif
  pthread_join(t, NULL);
  pthread_join(r, NULL);
#ifndef OPEN
  pthread_join(c, NULL);
#endif
  return 0;
}
