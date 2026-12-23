/* handshake.c: GenMC litmus for the entangled-read window of fix-src-acq-window (fork PR 52), against a local
 * collection. Not MPL code: a model of the two sides.
 *
 * Locations: field (r's field: 1 = the old object o, 2 = the owner's new value), cnt (the reader's counter),
 * pin (the reader's pin and remembered entry for o, as the collector's walk would see them).
 *
 * Owner O (assign.c Assignable_waitForEntangledReads, called by HM_HHC_collectLocal):
 *   field = 2 (the ML store, before the collection); seq_cst fence; c = load_acq(cnt);
 *   if c is odd, spin while load_acq(cnt) == c; then the walk reads pin.
 * Reader R (assign.c enterEntangledRead / Assignable_readBarrier / leaveEntangledRead):
 *   cnt = 1 (relaxed); seq_cst fence; v = load_acq(field); if v == 1, pin = 1; cnt = 2 (release).
 * Bad outcome (the assert): R took the old object (v == 1) and the walk did not see its pin (o would be freed).
 *
 * Variants (-D):
 *   (none)          the PR's protocol                                     expect: no error (rc11, arm8, imm, tso)
 *   NO_RFENCE       reader without the fence                              expect: error everywhere (SB)
 *   NO_CFENCE       collector without the fence                           expect: error everywhere (SB)
 *   LEAVE_RLX       leave as a relaxed store                              expect: error rc11/arm8/imm, ok tso
 *   CAS             the reader is Assignable_casObjptr's failure path: a failed CAS (expected 9) returns the
 *                   field, then window, then re-load and retry until the load equals the CAS's result
 *                                                                         expect: no error
 *   CAS_NOWIN       the same CAS failure without the window (main, and the vibe codegens' gap)
 *                                                                         expect: error everywhere
 *   TWO_WINDOWS     the reader leaves its first window (release 2) and opens a second one (relaxed 3) that it
 *                   never leaves; the collector may stop spinning on reading the relaxed 3. Asks whether the
 *                   first window's pin is then visible (C11/RC11 release sequences include same-thread stores;
 *                   C++20 dropped that). With ENTER_REL the enter store is a release store.
 */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>

_Atomic int field = 1, cnt = 0, pin = 0;
_Atomic int read_v = 0, coll_pin = -1;

#ifdef NO_RFENCE
#define RFENCE() ((void)0)
#else
#define RFENCE() atomic_thread_fence(memory_order_seq_cst)
#endif
#ifdef NO_CFENCE
#define CFENCE() ((void)0)
#else
#define CFENCE() atomic_thread_fence(memory_order_seq_cst)
#endif
#ifdef LEAVE_RLX
#define LEAVE_MO memory_order_relaxed
#else
#define LEAVE_MO memory_order_release
#endif
#ifdef ENTER_REL
#define ENTER_MO memory_order_release
#else
#define ENTER_MO memory_order_relaxed
#endif

void *owner(void *a)
{
  (void)a;
  atomic_store_explicit(&field, 2, memory_order_relaxed);
  CFENCE();
  int c = atomic_load_explicit(&cnt, memory_order_acquire);
  if (c & 1) {
    while (atomic_load_explicit(&cnt, memory_order_acquire) == c)
      ;
  }
  atomic_store_explicit(&coll_pin, atomic_load_explicit(&pin, memory_order_relaxed), memory_order_relaxed);
  return NULL;
}

void *reader(void *a)
{
  (void)a;
#if defined(CAS) || defined(CAS_NOWIN)
  int exp = 9;
  (void)atomic_compare_exchange_strong_explicit(&field, &exp, 5, memory_order_seq_cst, memory_order_seq_cst);
  int res = exp; /* the failed CAS's result */
#ifdef CAS
  atomic_store_explicit(&cnt, 1, ENTER_MO);
  RFENCE();
  while (atomic_load_explicit(&field, memory_order_acquire) != res) {
    exp = 9;
    (void)atomic_compare_exchange_strong_explicit(&field, &exp, 5, memory_order_seq_cst, memory_order_seq_cst);
    res = exp;
  }
#endif
  int v = res;
#else
  atomic_store_explicit(&cnt, 1, ENTER_MO);
  RFENCE();
  int v = atomic_load_explicit(&field, memory_order_acquire);
#endif
  if (v == 1)
    atomic_store_explicit(&pin, 1, memory_order_relaxed);
#ifndef CAS_NOWIN
  atomic_store_explicit(&cnt, 2, LEAVE_MO);
#endif
#ifdef TWO_WINDOWS
  atomic_store_explicit(&cnt, 3, ENTER_MO);
  RFENCE();
  (void)atomic_load_explicit(&field, memory_order_acquire);
#endif
  atomic_store_explicit(&read_v, v, memory_order_relaxed);
  return NULL;
}

int main(void)
{
  pthread_t t1, t2;
  pthread_create(&t1, NULL, owner, NULL);
  pthread_create(&t2, NULL, reader, NULL);
  pthread_join(t1, NULL);
  pthread_join(t2, NULL);
  assert(!(atomic_load_explicit(&read_v, memory_order_relaxed) == 1
           && atomic_load_explicit(&coll_pin, memory_order_relaxed) == 0));
  return 0;
}
