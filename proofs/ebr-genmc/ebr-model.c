/* ebr-model.c: can the races in MaPLe's EBR free an object that a processor is still using?
 *
 * A model of runtime/gc/ebr.c at MPLLang/mpl ad125186b (ebr.c is unchanged since 8fc5819248df, where the
 * model was written), statement by statement (line numbers in the comments are ebr.c's unless they name
 * another file), with NP processors:
 *
 *   leave (EBR_leaveQuiescentState, :103-134): read epoch (:108) and the processor's own announcement (:109);
 *     on an epoch change, reset checkNext and rotateAndReclaim (:113-120); read ONE processor's announcement,
 *     the one checkNext names (:122-123); if it shows the current epoch or the quiescent bit, count it, and
 *     once numProcs have been counted, CAS the epoch forward (:124-131); announce (epoch, not quiescent)
 *     (:133).
 *   enterQ (EBR_enterQuiescentState, :45-49): set the quiescent bit of the processor's own announcement.
 *   rotateAndReclaim (:51-78): limboIdx = (limboIdx + 1) % 3; free everything in that bag.
 *   retire (EBR_retire, :136-169): add the object to the bag at limboIdx.
 *
 * What EBR protects in MPL. enter() (enter_leave.c:25-26) calls HH_EBR_ and HM_EBR_leaveQuiescentState at
 * every runtime entry; the LGC calls HM_EBR_leave once more after retiring (hierarchical-heap-collection.c:756);
 * the only enterQuiescentState is the CC's, for hhEBR (concurrent-collection.c:850), which leaves again at
 * :1113. So a processor is never quiescent on hmEBR and is quiescent on hhEBR only inside a CC. Its critical
 * section is the stretch between two consecutive leaves (runtime entries), and it covers the mutator code in
 * between (read and write barriers, remembered-set inserts). The guarantee to check: an object that a
 * processor reached in one critical section, before the object was retired (unlinked first), is not freed
 * before that processor's next leave; i.e. every use happens before the free.
 *
 * The objects. hmEBR: heap chunks from which a local collection relocated an object while another processor
 * may hold the old copy (retireChunk, set at hierarchical-heap-collection.c:1301, retired at :739); their
 * users are other processors that hold a pointer into the chunk (an entangled read). Remembered-set chunks
 * are not retired through EBR. hhEBR: union-find nodes of heaps that were merged,
 * retired by HM_HH_freeAllDependants (hierarchical-heap.c:1487; called with retire = TRUE from the LGC,
 * hierarchical-heap-collection.c:749, and from the CC after its leave, concurrent-collection.c:1118); their
 * users are processors walking chunk->levelHead chains (HM_getLevelHead, chunk.c:509-557).
 *
 * The model. One link X holds object o (1) or o2 (2). P0 is the retirer: leave, unlink o (X := o2), retire o,
 * then L0 more leaves. Every other processor is a reader: in each critical section it reads X and, through
 * that pointer (an address dependency, as a C pointer dereference), reads the object's first word and writes
 * a word of its own (a barrier's header read; a write into the object). The free writes FREED to every
 * word (the block is handed back to the allocator; any later write by its next owner looks the same; REUSE
 * models that next owner).
 * Checked:
 *   - a reader never reads FREED (use after free, read side);
 *   - after the joins, every reader's word of a freed object is FREED (no reader write landed after the free);
 *   - under RC11 with plain object words (-UATOMIC_FIELDS), GenMC's race detector: a race between a use and
 *     the free means the use does not happen before the free, which is the guarantee itself.
 * There are no retry loops: each processor makes a fixed number of leaves, so no execution is cut short; the
 * witnesses (WITNESS_*) show that the free, and a free after a use, are reached within those numbers.
 *
 * Access modes (what the plain accesses compile to is a relaxed atomic access: mov on x86-64, ldr/str on
 * AArch64; the epoch CAS is __sync_val_compare_and_swap, i.e. a seq_cst cmpxchg):
 *   default        epoch load, announcement loads and stores relaxed
 *   FIX_EPOCH_ACQ  :108 acquire
 *   FIX_ANN_REL    :48, :133 release
 *   FIX_ANN_SC     :48, :133 seq_cst (instead of release)
 *   FIX_ANN_ACQ    :109, :123 acquire
 *   FIX_FENCE      a seq_cst fence after the announcement store of :133 (and of :48)
 *   FIX_FENCE_IF_Q a seq_cst fence after :133 only when the announcement it replaces had the quiescent bit
 *                  (the CC's leave at concurrent-collection.c:1113; never on hmEBR)
 *   FIX_FENCE_LEAVE a seq_cst fence after every :133 store, none after :48
 * The hardware-minimal fix is FIX_EPOCH_ACQ FIX_ANN_REL FIX_FENCE_IF_Q (run.sh's patch-* rows); a C11-clean
 * one is FIX_EPOCH_ACQ FIX_ANN_REL FIX_ANN_ACQ FIX_FENCE_LEAVE (c11clean-* rows).
 * Shapes:
 *   QBIT           hhEBR's CC: reader 1 starts inside a CC (enterQ, :48 via concurrent-collection.c:850),
 *                  then leaves (:1113) and uses objects; the other readers are ordinary processors
 *   REUSE          the allocator's reuse: the free writes only the block's first word (the free list's link)
 *                  and puts the block on the retirer's free list; after each leave the retirer takes it
 *                  back and fills every word with NEWV, as the block's next owner. Checked instead: a reader
 *                  reads only VALID (neither the free list's word nor the next owner's), and after the joins
 *                  a reused object holds NEWV in every word (no reader write landed in the next owner's data)
 *   RETIRE2=k      a second retirement: before its (k+1)th leave after the first, the retirer unlinks o2
 *                  (X := o3) and retires it, into the same bag or a later one; both objects are checked
 *   CHECKER        (with NP=3) the last processor only enters the runtime (LC leaves): it checks
 *                  announcements and advances the epoch, and uses nothing
 * Controls (must fail even with every fix):
 *   SKIP_CHECK     count every announcement as current (drop the test at :124)
 *   TWO_BAGS       2 limbo bags instead of 3 (free one epoch earlier)
 *   NO_UNLINK      the retirer does not unlink o before retiring it (a caller error, not EBR's)
 * Witnesses (must fail; they show the checked executions are reached):
 *   WITNESS_FREE          assert o is never freed
 *   WITNESS_USE_THEN_FREE assert no execution both uses o and frees it
 *   WITNESS_LATE_USE_THEN_FREE  the same, counting only uses in a critical section that began with a leave
 *                         (in QBIT, for reader 1: after the CC's leave at concurrent-collection.c:1113)
 *   WITNESS_FREE2         (RETIRE2) assert o and o2 are never both freed
 *   WITNESS_REUSE         (REUSE) assert no execution both reuses o's block and has a late use of o
 */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stddef.h>
#include <stdint.h>

#ifndef NP
#define NP 2
#endif
#ifndef L0 /* leaves of the retirer after it retires (the first is the LGC's, hierarchical-heap-collection.c:756) */
#define L0 8
#endif
#ifndef L1 /* leaves of each reader */
#define L1 3
#endif
#ifndef LC /* CHECKER: leaves of the checker */
#define LC L1
#endif
#ifdef RETIRE2 /* a second retirement, RETIRE2 leaves after the first: objects o (1), o2 (2), o3 (3) */
#define NOBJ 3
#define BAGCAP 2
#else
#define NOBJ 2
#define BAGCAP 1
#endif
#ifdef TWO_BAGS
#define NBAGS 2
#else
#define NBAGS 3
#endif

typedef size_t word;
#define PACK(epoch, qbit) ((((word)(epoch)) << 1) | ((qbit)&1))
#define UNPACK_EPOCH(a) ((a) >> 1)
#define UNPACK_QBIT(a) ((a)&1)
#define SET_Q_TRUE(a) ((a) | (word)1)

#ifdef FIX_EPOCH_ACQ
#define EPOCH_LD_MO memory_order_acquire
#else
#define EPOCH_LD_MO memory_order_relaxed
#endif
#if defined(FIX_ANN_SC)
#define ANN_ST_MO memory_order_seq_cst
#elif defined(FIX_ANN_REL)
#define ANN_ST_MO memory_order_release
#else
#define ANN_ST_MO memory_order_relaxed
#endif
#ifdef FIX_ANN_ACQ
#define ANN_LD_MO memory_order_acquire
#else
#define ANN_LD_MO memory_order_relaxed
#endif

_Atomic word epoch;           /* ebr->epoch */
_Atomic word announce[NP];    /* ebr->announce[16 * pid]; the padding does not matter here */
struct {                      /* ebr->local[pid]: owner-only */
  int limboIdx;
  unsigned checkNext;
  int bag[NBAGS][BAGCAP];     /* the limbo bags: object numbers, 0 = empty slot (one object, or two with RETIRE2) */
} local[NP];

#define LD_EPOCH() atomic_load_explicit(&epoch, EPOCH_LD_MO)
#define LD_ANN(i) atomic_load_explicit(&announce[i], ANN_LD_MO)
#ifdef FIX_FENCE
#define ST_ANN(i, v) (atomic_store_explicit(&announce[i], (v), ANN_ST_MO), \
                      atomic_thread_fence(memory_order_seq_cst))
#else
#define ST_ANN(i, v) atomic_store_explicit(&announce[i], (v), ANN_ST_MO)
#endif

/* The objects: index 1 is o, index 2 is o2 (index 0 unused). */
#define VALID 7
#define FREED 0xdead
#define NEWV 42               /* REUSE: what the block's next owner writes */
#ifdef ATOMIC_FIELDS
_Atomic int objval[NOBJ + 1], objdata[NOBJ + 1][NP]; /* objdata: one word per reader, so readers don't race each other */
#define LDF(x) atomic_load_explicit(&(x), memory_order_relaxed)
#define STF(x, v) atomic_store_explicit(&(x), (v), memory_order_relaxed)
#else
int objval[NOBJ + 1], objdata[NOBJ + 1][NP];
#define LDF(x) (x)
#define STF(x, v) ((x) = (v))
#endif
_Atomic int X;                /* the link the readers follow */
int freed[NOBJ + 1];          /* written by the retirer, read by main after the joins */
int freeList;                 /* REUSE: the allocator's free list (one block; the retirer's own) */
int reused[NOBJ + 1];         /* REUSE: the block was allocated again; written by the retirer */
int used[NP];                 /* reader i used o; owner-only, read by main after the joins */
int usedLate[NP];             /* reader i used o in a critical section that began with a leave */
int nleaves[NP];              /* leaves made by processor i (owner-only) */

static void freeObj(int id)   /* ebr->freeFun: the block goes back to the allocator */
{
#ifdef REUSE
  STF(objval[id], FREED);     /* the allocator links the block into its free list through its first word */
  freeList = id;              /* and writes nothing else; the next owner does (allocAgain) */
#else
  STF(objval[id], FREED);
  for (int i = 0; i < NP; i++)
    STF(objdata[id][i], FREED);
#endif
  freed[id] = 1;
}

#ifdef REUSE
static void allocAgain(void)  /* the retirer takes the block from the free list and fills it as a new object */
{
  int id = freeList;
  if (id == 0)
    return;
  freeList = 0;
  STF(objval[id], NEWV);
  for (int i = 0; i < NP; i++)
    STF(objdata[id][i], NEWV);
  reused[id] = 1;
}
#endif

static void rotateAndReclaim(int me)  /* ebr.c:51-78 */
{
  int idx = (local[me].limboIdx + 1) % NBAGS;
  local[me].limboIdx = idx;
  for (int k = 0; k < BAGCAP; k++)
    if (local[me].bag[idx][k] != 0) {
      freeObj(local[me].bag[idx][k]);
      local[me].bag[idx][k] = 0;
    }
}

static void retire(int me, int id)    /* ebr.c:136-169 */
{
  int k = 0;
#ifdef RETIRE2
  if (local[me].bag[local[me].limboIdx][0] != 0)
    k = 1;
#endif
  assert(local[me].bag[local[me].limboIdx][k] == 0);
  local[me].bag[local[me].limboIdx][k] = id;
}

static void enterQ(int me)            /* ebr.c:45-49 */
{
  ST_ANN(me, SET_Q_TRUE(LD_ANN(me)));
}

static void leave(int me)             /* ebr.c:103-134 */
{
  word globalEpoch = LD_EPOCH();                          /* :108 */
  word myann = LD_ANN(me);                                /* :109 */
  word myEpoch = UNPACK_EPOCH(myann);
  assert(globalEpoch >= myEpoch);                         /* :111 */
  if (myEpoch != globalEpoch) {                           /* :113 */
    local[me].checkNext = 0;                              /* :115 */
    rotateAndReclaim(me);                                 /* :119 */
  }
  unsigned otherpid = local[me].checkNext % NP;           /* :122 */
  word otherann = LD_ANN(otherpid);                       /* :123 */
#ifdef SKIP_CHECK
  (void)otherann;
  if (1)
#else
  if (UNPACK_EPOCH(otherann) == globalEpoch || UNPACK_QBIT(otherann))  /* :124 */
#endif
  {
    unsigned c = ++local[me].checkNext;                   /* :126 */
    if (c >= NP) {                                        /* :127 */
      word expected = globalEpoch;                        /* :129 */
      atomic_compare_exchange_strong_explicit(&epoch, &expected, globalEpoch + 1,
                                              memory_order_seq_cst, memory_order_seq_cst);
    }
  }
  ST_ANN(me, PACK(globalEpoch, 0));                       /* :133 */
  nleaves[me]++;
#ifdef FIX_FENCE_LEAVE
  atomic_thread_fence(memory_order_seq_cst);
#endif
#ifdef FIX_FENCE_IF_Q
  if (UNPACK_QBIT(myann))
    atomic_thread_fence(memory_order_seq_cst);
#endif
}

static void criticalSection(int me)   /* mutator code or runtime work between two leaves */
{
  int x = atomic_load_explicit(&X, memory_order_relaxed); /* e.g. chunk->levelHead, a field holding a pointer */
  int v = LDF(objval[x]);                                 /* through the pointer: address dependency */
#ifdef REUSE
  assert(v == VALID);                                     /* neither the free list's word nor the next owner's */
#else
  assert(v != FREED);
#endif
  STF(objdata[x][me], 100 + me);                              /* a write into the object */
  if (x == 1) {                                           /* uses of o2 (RETIRE2) are checked, not counted here */
    used[me] = 1;
    if (nleaves[me] > 0)
      usedLate[me] = 1;
  }
}

void *retirer(void *arg)              /* P0 */
{
  (void)arg;
  leave(0);                                               /* enter() before the LGC or the join */
#ifndef NO_UNLINK
  atomic_store_explicit(&X, 2, memory_order_relaxed);     /* unlink o */
#endif
  retire(0, 1);                                           /* HM_EBR_retire / HH_EBR_retire */
  for (int i = 0; i < L0; i++) {
#ifdef RETIRE2
    if (i == RETIRE2) {
      atomic_store_explicit(&X, 3, memory_order_relaxed); /* unlink o2 */
      retire(0, 2);
    }
#endif
    leave(0);
#ifdef REUSE
    allocAgain();
#endif
  }
  return NULL;
}

void *reader(void *arg)               /* P1 .. P(NP-1) */
{
  int me = (int)(intptr_t)arg;
#ifdef CHECKER
  if (me == NP - 1) {                                     /* a processor that only enters the runtime: it checks */
    for (int i = 0; i < LC; i++)                          /* announcements and advances the epoch, uses nothing */
      leave(me);
    return NULL;
  }
#endif
  criticalSection(me);                                    /* processors start non-quiescent (ebr.c:93-94) */
#ifdef QBIT
  if (me == 1) {
    enterQ(me);                                           /* concurrent-collection.c:850 */
    leave(me);                                            /* concurrent-collection.c:1113 */
    criticalSection(me);
  }
#endif
  for (int i = 0; i < L1; i++) {
    leave(me);
    criticalSection(me);
  }
  return NULL;
}

int main(void)
{
  for (int i = 0; i < NP; i++)
    atomic_init(&announce[i], PACK(0, 0));                /* ebr.c:93-94 */
  atomic_init(&epoch, 0);
  for (int id = 1; id <= NOBJ; id++) {
    STF(objval[id], VALID);
    for (int i = 0; i < NP; i++)
      STF(objdata[id][i], VALID);
  }
  atomic_init(&X, 1);

  pthread_t t[NP];
  pthread_create(&t[0], NULL, retirer, NULL);
  for (int i = 1; i < NP; i++)
    pthread_create(&t[i], NULL, reader, (void *)(intptr_t)i);
  for (int i = 0; i < NP; i++)
    pthread_join(t[i], NULL);

  int anyUse = 0, anyLateUse = 0;
  for (int i = 1; i < NP; i++) {
    anyUse |= used[i];
    anyLateUse |= usedLate[i];
#ifdef REUSE
    for (int id = 1; id <= NOBJ; id++)
      if (reused[id])
        assert(LDF(objdata[id][i]) == NEWV);              /* no reader write landed in the next owner's object */
#else
    if (freed[1])
      assert(LDF(objdata[1][i]) == FREED);                /* no reader write landed after the free */
#ifdef RETIRE2
    if (freed[2])
      assert(LDF(objdata[2][i]) == FREED);
#endif
#endif
  }
#ifdef WITNESS_FREE2
  assert(!(freed[1] && freed[2]));
#endif
#ifdef WITNESS_REUSE
  assert(!(reused[1] && anyLateUse));
#endif
#ifdef WITNESS_FREE
  assert(!freed[1]);
#endif
#ifdef WITNESS_USE_THEN_FREE
  assert(!(freed[1] && anyUse));
#endif
#ifdef WITNESS_LATE_USE_THEN_FREE
  assert(!(freed[1] && anyLateUse));
#endif
  return 0;
}
