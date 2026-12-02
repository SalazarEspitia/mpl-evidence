/* checker-litmus.c: the last steps of an early free when the processor that advances the epoch is neither
 * the retirer nor the reader. ebr-model.c has two processors, so there the one that advances is always one
 * of the two; with three processors the full model is too large to explore (README, "Limits and gaps").
 * This is the reduced shape, with ebr.c's accesses in the same orders as ebr-model.c's FIX_ flags.
 *
 * Start: the epoch is 1; the retirer P0 announced 0; the reader P1 announced 1 (with the quiescent bit under
 * -DQBIT: it is inside a concurrent collection); the link X holds the object o.
 *   P0 (retirer): unlinks o (X := 2) and retires it, then leaves twice: reads the epoch, announces it.
 *   P2 (checker): three leaves. The first counts P0 if it announced epoch 1 and then advances the epoch to 2.
 *                 The second, if it reads epoch 2, counts P0 if it announced 2. The third, if the second
 *                 counted P0, counts P1 if it announced 2 or is quiescent, and advances to 3. (Its checks
 *                 of itself, and of P1 in epoch 1, are left out: they pass.)
 *   P1 (reader):  leaves (reads the epoch, announces it without the bit), then loads X.
 * The outcome looked for: the epoch reaches 3, which is what lets P0 free o at its next leave, and P1's load
 * of X returned o. Under sequential consistency it cannot happen: for the epoch to reach 3, P1 was counted in
 * epoch 2, so either it announced 2, and then its load of X is after the unlink, or it was read as quiescent,
 * and then its leave and its load of X are after that read, which is after the unlink.
 *
 * Flags: FIX_EPOCH_ACQ, FIX_ANN_REL, FIX_ANN_ACQ, FIX_FENCE (a seq_cst fence after every announcement store),
 * FIX_FENCE_IF_Q (after P1's store only, and only under QBIT), as in ebr-model.c. */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stddef.h>

typedef size_t word;
#define PACK(epoch, qbit) ((((word)(epoch)) << 1) | ((qbit)&1))
#define UNPACK_EPOCH(a) ((a) >> 1)
#define UNPACK_QBIT(a) ((a)&1)

#ifdef FIX_EPOCH_ACQ
#define EPOCH_LD_MO memory_order_acquire
#else
#define EPOCH_LD_MO memory_order_relaxed
#endif
#ifdef FIX_ANN_REL
#define ANN_ST_MO memory_order_release
#else
#define ANN_ST_MO memory_order_relaxed
#endif
#ifdef FIX_ANN_ACQ
#define ANN_LD_MO memory_order_acquire
#else
#define ANN_LD_MO memory_order_relaxed
#endif
#ifdef QBIT
#define P1_Q 1
#else
#define P1_Q 0
#endif

_Atomic word epoch, announce[2];
_Atomic int X;
int got; /* what P1's load of X returned; read by main after the joins */

static void fence(void) { atomic_thread_fence(memory_order_seq_cst); }

static int advance(word from) /* ebr.c:129 */
{
  word e = from;
  return atomic_compare_exchange_strong_explicit(&epoch, &e, from + 1, memory_order_seq_cst, memory_order_seq_cst);
}

void *retirer(void *a)
{
  (void)a;
  atomic_store_explicit(&X, 2, memory_order_relaxed);                 /* unlink o, then retire it */
  word g = atomic_load_explicit(&epoch, EPOCH_LD_MO);                 /* :108 */
  atomic_store_explicit(&announce[0], PACK(g, 0), ANN_ST_MO);         /* :133 */
#ifdef FIX_FENCE
  fence();
#endif
  g = atomic_load_explicit(&epoch, EPOCH_LD_MO);                      /* the next leave */
  atomic_store_explicit(&announce[0], PACK(g, 0), ANN_ST_MO);
#ifdef FIX_FENCE
  fence();
#endif
  return NULL;
}

void *checker(void *a)
{
  (void)a;
  word g = atomic_load_explicit(&epoch, EPOCH_LD_MO);                 /* :108 (reads 1) */
  word o0 = atomic_load_explicit(&announce[0], ANN_LD_MO);            /* :123 */
  if (g == 1 && UNPACK_EPOCH(o0) == 1)                                /* :124 */
    advance(1);
  g = atomic_load_explicit(&epoch, EPOCH_LD_MO);                      /* the second leave's :108 */
  o0 = atomic_load_explicit(&announce[0], ANN_LD_MO);                 /* :123 */
  if (!(g == 2 && UNPACK_EPOCH(o0) == 2))                             /* :124 */
    return NULL;
  g = atomic_load_explicit(&epoch, EPOCH_LD_MO);                      /* the third leave's :108 */
  word o1 = atomic_load_explicit(&announce[1], ANN_LD_MO);            /* :123 */
  if (g == 2 && (UNPACK_EPOCH(o1) == 2 || UNPACK_QBIT(o1)))           /* :124 */
    advance(2);
  return NULL;
}

void *reader(void *a)
{
  (void)a;
  word g = atomic_load_explicit(&epoch, EPOCH_LD_MO);                 /* :108 */
  atomic_store_explicit(&announce[1], PACK(g, 0), ANN_ST_MO);         /* :133 */
#if defined(FIX_FENCE) || (defined(FIX_FENCE_IF_Q) && defined(QBIT))
  fence();
#endif
  got = atomic_load_explicit(&X, memory_order_relaxed);               /* the critical section's load */
  return NULL;
}

int main(void)
{
  atomic_init(&epoch, 1);
  atomic_init(&announce[0], PACK(0, 0));
  atomic_init(&announce[1], PACK(1, P1_Q));
  atomic_init(&X, 1);
  pthread_t t[3];
  pthread_create(&t[0], NULL, retirer, NULL);
  pthread_create(&t[1], NULL, checker, NULL);
  pthread_create(&t[2], NULL, reader, NULL);
  for (int i = 0; i < 3; i++)
    pthread_join(t[i], NULL);
  word e = atomic_load_explicit(&epoch, memory_order_seq_cst);
#ifdef WITNESS
  assert(e != 3);             /* must fail: the epoch can reach 3 */
#else
  assert(!(e == 3 && got == 1));
#endif
  return 0;
}
