/* dep-calibration.c: message passing through an address dependency, the shape of the reader's
 * follow of a forwarding pointer. Writer: d[1] = 1 (relaxed; the copy), then a seq_cst CAS of f
 * from 0 to 1 (the forwarding pointer's CAS). Reader: r = load(f) (relaxed, or acquire with -DACQ);
 * then v = d[r] (an address dependency on r). Bad: r == 1 and v == 0 (the copy read before its write).
 * -DSTORE: the writer publishes with a
 * relaxed store after the CAS instead (the "*opp = op_new" shape), and the reader reads that. */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>
_Atomic long d[2];
_Atomic long f;
_Atomic long g;
void *w(void *a) { (void)a;
  atomic_store_explicit(&d[1], 1, memory_order_relaxed);
  long e = 0;
  atomic_compare_exchange_strong_explicit(&f, &e, 1, memory_order_seq_cst, memory_order_seq_cst);
#ifdef STORE
  atomic_store_explicit(&g, 1, memory_order_relaxed);
#endif
  return 0; }
void *r(void *a) { (void)a;
#ifdef STORE
  _Atomic long *src = &g;
#else
  _Atomic long *src = &f;
#endif
#ifdef ACQ
  long x = atomic_load_explicit(src, memory_order_acquire);
#else
  long x = atomic_load_explicit(src, memory_order_relaxed);
#endif
  long v = atomic_load_explicit(&d[x], memory_order_relaxed);
  assert(!(x == 1 && v == 0));
  return 0; }
int main(void) { pthread_t a, b; pthread_create(&a, 0, w, 0); pthread_create(&b, 0, r, 0);
  pthread_join(a, 0); pthread_join(b, 0); return 0; }
