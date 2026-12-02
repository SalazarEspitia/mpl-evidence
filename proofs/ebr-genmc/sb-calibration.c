/* sb-calibration.c: store buffering, to see how GenMC v0.20.0's -tso (and -arm8, -rc11) treats a seq_cst
 * store, a seq_cst fence and a seq_cst compare-and-swap. On x86-64 compilers emit a seq_cst store as xchg (or
 * mov; mfence), a seq_cst fence as mfence and a CAS as lock cmpxchg, so each forbids the outcome r0 == r1 == 0
 * on the hardware.
 *   default    relaxed stores, relaxed loads            (the outcome is allowed under TSO)
 *   -DSC_STORE seq_cst stores, relaxed loads
 *   -DFENCE    relaxed stores, seq_cst fence, relaxed loads
 *   -DT0_CAS   with -DFENCE: thread 0 has, in place of its fence, a successful seq_cst CAS of a third word
 *              (the shape of the retirer in ebr-model.c: its unlink, its epoch CAS, its load of an announcement)
 * The assert fails when GenMC finds the outcome. */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>

#ifdef SC_STORE
#define ST(x) atomic_store_explicit(&(x), 1, memory_order_seq_cst)
#else
#define ST(x) atomic_store_explicit(&(x), 1, memory_order_relaxed)
#endif
#ifdef FENCE
#define F() atomic_thread_fence(memory_order_seq_cst)
#else
#define F() ((void)0)
#endif

_Atomic int x, y, z;
int r0, r1;

#ifdef T0_CAS
static void cas0(void)
{
  int e = 0;
  atomic_compare_exchange_strong_explicit(&z, &e, 1, memory_order_seq_cst, memory_order_seq_cst);
}
#define F0() cas0()
#else
#define F0() F()
#endif

void *t0(void *a) { (void)a; ST(x); F0(); r0 = atomic_load_explicit(&y, memory_order_relaxed); return NULL; }
void *t1(void *a) { (void)a; ST(y); F(); r1 = atomic_load_explicit(&x, memory_order_relaxed); return NULL; }

int main(void)
{
  pthread_t a, b;
  pthread_create(&a, NULL, t0, NULL);
  pthread_create(&b, NULL, t1, NULL);
  pthread_join(a, NULL);
  pthread_join(b, NULL);
  assert(!(r0 == 0 && r1 == 0));
  return 0;
}
