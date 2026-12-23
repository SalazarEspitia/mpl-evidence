/* handshake-cc.c (2026-12-01): GenMC model of the entangled-read window against a CONCURRENT collection
 * (fix-src-acq-window after the review: the wait in CC_collectWithRoots before CC_filterPinned). The two-thread
 * model of the local collection is handshake.c; this one adds the hand-off from the
 * owner to the collector. Not MPL code.
 *
 * Locations: field (r's field: 1 = the old object o, 2 = the owner's new value), reg (the CC's registration, as
 * the collector's thread learns of it: HM_HH_registerCont, then the switch to the scheduler thread or a steal),
 * cnt (the reader's counter), pin (the reader's pin and remembered entry for o, as the collection's
 * CC_filterPinned would take them).
 *
 * Owner O:      field = 2 (the overwrite, before the registration, so the write barrier records nothing for the
 *               CC); reg = 1 (release; HANDOFF_RLX: relaxed). The owner then goes on running (not modelled: its
 *               later overwrites are recorded by the write barrier's snapshot step).
 * Collector C:  wait until load_acq(reg) == 1; seq_cst fence; c = load_acq(cnt); if c is odd, spin while
 *               load_acq(cnt) == c; then take the remembered set: read pin.
 * Reader R:     cnt = 1 (release, as after review S1; ENTER_RLX: relaxed); seq_cst fence; v = load_acq(field);
 *               if v == 1, pin = 1; cnt = 2 (release). TWO_WINDOWS: then cnt = 3 (same order), fence, load field.
 * Bad outcome (the assert): R took the old object (v == 1) and the collection's remembered set lacked its pin
 * (o, unreachable from the snapshot, would be freed under R).
 *
 * Variants (-D):
 *   (none)        the protocol                                            expect: no error on all four models
 *   NO_WAIT       the collector doesn't wait (fix-src-acq-window before the review)   expect: error everywhere
 *   NO_CFENCE     the collector waits but without the fence               expect: error rc11/imm; ok arm8/tso
 *                 (there the owner's store reaches the collector by an acquire load, and load-load order holds)
 *   HANDOFF_RLX   the hand-off doesn't synchronize                        expect: error rc11/arm8/imm, ok tso
 *   TWO_WINDOWS   two reads in a row (release enter)                      expect: no error
 *   TWO_WINDOWS + ENTER_RLX                                               expect: error rc11/imm (review S1)
 */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>

_Atomic int field = 1, reg = 0, cnt = 0, pin = 0;
_Atomic int read_v = 0, coll_pin = -1;

#ifdef HANDOFF_RLX
#define HANDOFF_MO memory_order_relaxed
#else
#define HANDOFF_MO memory_order_release
#endif
#ifdef ENTER_RLX
#define ENTER_MO memory_order_relaxed
#else
#define ENTER_MO memory_order_release
#endif

void *owner(void *a)
{
  (void)a;
  atomic_store_explicit(&field, 2, memory_order_relaxed);
  atomic_store_explicit(&reg, 1, HANDOFF_MO);
  return NULL;
}

void *collector(void *a)
{
  (void)a;
  while (atomic_load_explicit(&reg, memory_order_acquire) != 1)
    ;
#ifndef NO_WAIT
#ifndef NO_CFENCE
  atomic_thread_fence(memory_order_seq_cst);
#endif
  int c = atomic_load_explicit(&cnt, memory_order_acquire);
  if (c & 1) {
    while (atomic_load_explicit(&cnt, memory_order_acquire) == c)
      ;
  }
#endif
  atomic_store_explicit(&coll_pin, atomic_load_explicit(&pin, memory_order_relaxed), memory_order_relaxed);
  return NULL;
}

void *reader(void *a)
{
  (void)a;
  atomic_store_explicit(&cnt, 1, ENTER_MO);
  atomic_thread_fence(memory_order_seq_cst);
  int v = atomic_load_explicit(&field, memory_order_acquire);
  if (v == 1)
    atomic_store_explicit(&pin, 1, memory_order_relaxed);
  atomic_store_explicit(&cnt, 2, memory_order_release);
#ifdef TWO_WINDOWS
  atomic_store_explicit(&cnt, 3, ENTER_MO);
  atomic_thread_fence(memory_order_seq_cst);
  (void)atomic_load_explicit(&field, memory_order_acquire);
#endif
  atomic_store_explicit(&read_v, v, memory_order_relaxed);
  return NULL;
}

int main(void)
{
  pthread_t t1, t2, t3;
  pthread_create(&t1, NULL, owner, NULL);
  pthread_create(&t2, NULL, collector, NULL);
  pthread_create(&t3, NULL, reader, NULL);
  pthread_join(t1, NULL);
  pthread_join(t2, NULL);
  pthread_join(t3, NULL);
  assert(!(atomic_load_explicit(&read_v, memory_order_relaxed) == 1
           && atomic_load_explicit(&coll_pin, memory_order_relaxed) == 0));
  return 0;
}
