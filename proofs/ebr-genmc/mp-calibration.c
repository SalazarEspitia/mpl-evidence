/* mp-calibration.c: message passing, to see what GenMC v0.20.0's -arm8 (and -tso, -rc11) reorders.
 * Writer: data = 1, then flag = 1. Reader: f = flag, then r = data; the outcome looked for is f == 1 with r == 0.
 *   default        data plain, both stores relaxed, the reader's second load through f (an address dependency,
 *                  as a pointer dereference)
 *   -DATOMIC_DATA  data is a relaxed atomic
 *   -DW_REL        the flag store is a release store (orders the writer's two stores)
 *   -DR_NODEP      the reader's second load does not depend on the first
 *   -DR_ACQ        the reader's load of flag is an acquire load
 * What it showed (results.txt): under -arm8 GenMC keeps PLAIN stores in order (no outcome even with every access
 * unordered), so ebr-model.c makes the object words relaxed atomics there (-DATOMIC_FIELDS). With atomic data,
 * -arm8 reorders the writer's two relaxed stores (W_REL stops that) and the reader's two independent loads
 * (R_NODEP; R_ACQ or the address dependency stops that); -tso reorders neither. */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>
#ifdef ATOMIC_DATA
_Atomic int data[2];
#define WD(v) atomic_store_explicit(&data[1], v, memory_order_relaxed)
#define RD(i) atomic_load_explicit(&data[i], memory_order_relaxed)
#else
int data[2];
#define WD(v) (data[1] = (v))
#define RD(i) (data[i])
#endif
#ifdef W_REL
#define W_MO memory_order_release
#else
#define W_MO memory_order_relaxed
#endif
#ifdef R_ACQ
#define R_MO memory_order_acquire
#else
#define R_MO memory_order_relaxed
#endif
_Atomic int flag;

void *w(void *a)
{
  (void)a;
  WD(1);
  atomic_store_explicit(&flag, 1, W_MO);
  return NULL;
}

void *r(void *a)
{
  (void)a;
  int f = atomic_load_explicit(&flag, R_MO);
#ifdef R_NODEP
  int d = RD(1);
  assert(!(f == 1 && d == 0));
#else
  if (f)
    assert(RD(f) == 1);
#endif
  return NULL;
}

int main(void)
{
  pthread_t a, b;
  pthread_create(&a, NULL, w, NULL);
  pthread_create(&b, NULL, r, NULL);
  pthread_join(a, NULL);
  pthread_join(b, NULL);
  return 0;
}
