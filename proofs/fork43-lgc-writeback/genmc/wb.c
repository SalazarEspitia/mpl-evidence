/* wb.c: GenMC model of the local collection's first-phase write-back (markAndAdd) against the stores, the
 * entangled reads and the reader's helping store of other tasks, on main and with fork PR 43
 * (branch lgc-cas-writeback, 6e2b26f9f = upstream PR 291).
 *
 * Code: upstream main ad125186b, files under runtime/gc/ (hhc.c = hierarchical-heap-collection.c).
 *
 * Objects (values of a field): O, O2 from-space objects of the collecting task Y, unpinned at the start;
 * Q, Q2 their to-space copies; X, X2 objects of the storing tasks (outside the collection's scope);
 * VAL a non-pointer. D is Y's entangled (pinned, remembered) object, scanned in place: its fields are fld and
 * fld2. O has one field, of; its copy's field is qf.
 * Headers: H a valid header, H|PIN pinned, FWDV a forwarding pointer, 0 uninitialised memory.
 *
 * Collector (one thread), per field (scan):
 *   f = *opp                                       foreach.c:11 (callIfIsObjptr), a plain load
 *   not O/O2: return                               hhc.c:1242-1255 (out of scope, or in to-space)
 *   h = header                                     :1257 hasFwdPtr, :1059 getHeader (plain loads)
 *   forwarded: write-back (site 1)                 :1264   main: *opp = fop      PR 43: CAS(opp, f, fop)
 *   pinned: keep in place, scan its fields         :1062-1068, :1306-1325
 *   else copy (plain stores), CAS(header, h, FWD)  :1107-1114 (copy), :1138 (__sync CAS)
 *     ok: write-back (site 2), scan the copy       :1302   main: *opp = op_new   PR 43: CAS(opp, f, op_new)
 *     failed: keep in place, scan its fields       :1139-1145, :1306-1325
 * Other tasks:
 *   wstore: the write barrier's load of the field (assign.c:144, acquire), then the ML store (a plain store)
 *   mcas:   the ML compare-and-swap on a pointer field (include/c-chunk.h:104-107 ArrayP_cas, :87-90 RefP_cas):
 *           __sync_val_compare_and_swap(field, old, new), then Assignable_decheckObjptr on the value found
 *           (assign.c:11-35: an entangled value goes through manage_entangled, which follows forwarding
 *           pointers); the ML code takes "result = old" as success (parallel.sig:103-106)
 *   rb:     the read barrier: load the field (assign.c:44, acquire), then the pin loop (pin.c:82-131):
 *           header forwarded: follow; pinned: done; else CAS(header, h, h|PIN)
 *   help:   make_entangled's store of the forwarded address into the field it was read from
 *           (decheck.c:443-446), which happens only for fields of immutable objects (decheck.c:411-423)
 *
 * Plain accesses: relaxed atomics by default (the machine's loads and stores; the asserts on values do the
 * checking); with -DPLAIN_NA they are C non-atomic accesses and GenMC (rc11) reports the data races.
 * The CAS: seq_cst (__sync_bool_compare_and_swap); -DCAS_RLX makes the write-back's CAS relaxed.
 *
 * Scenario flags (one of): SC_STORE, SC_STORE2, SC_ABA, SC_RAWABA, SC_READ, SC_HELP, SC_COPYFIELD, SC_MCAS
 * (with MCAS_HW: assert that a swap the hardware did is not undone; MCAS_SOLE: that the only writer's swap is
 * done; default: that a swap the ML code takes as done is in the field).
 * SC_MCAS options: MCAS_RETRY (finding F1's repair, branch fix-cas-forwarded: when the swap is not done and the
 * value found resolves to old, swap again expecting the value found, while the field holds old or an older copy
 * of it; see the code below), MCAS_W2 (a second task stores X2 into the same field: the swap may then rightly
 * fail; the assert checks the result against the final field).
 * MCAS_FOLD (2026-12-04, after the review of fix-cas-forwarded): the repair as it now is, folded into fork PR 52's
 * Assignable_casObjptr (assign.c on branch fix-cas-forwarded 617a1228c = fork PR 43 + fork PR 52 merged, then two
 * commits): the first swap; on failure the entangled-read window opens (a release store of the odd counter, a
 * seq_cst fence), the field is loaded and the swap retried until the load equals the value found (PR 52's
 * check), the value found goes through the check (pinloop) inside the window, and while it resolves to old, swap
 * again over it; then the window closes (a release store). The collector waits for the window before its scan
 * (Assignable_waitForEntangledReads: a seq_cst fence, then a spin while the counter is odd and unchanged).
 * MCAS_FOLD rows always have the window. MCAS_C2 (with MCAS_FOLD): a swap that was done returns old (the second
 * commit); without it, the check's result (fork PR 52 as pushed). MCAS_RAWREAD: W reads old with a plain load, no
 * barrier (the destination not yet a suspect, or the compiled fast path's skip). MCAS_BOTH: assert done iff
 * reported done (MCAS_RAWREAD and MCAS_BOTH come from an independent review's spot check of the repair,
 * not published).
 * Other flags: FIX (PR 43; otherwise main), TWO (fld2 also holds O: the collector's second visit is site 1),
 * TGT2 (with TWO: the stores go to fld2), RH_ACQ (the reader's header loads are acquire loads: takes the
 * reader's own race, following a forwarding pointer read with a plain load, out of the picture).
 */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>

#define O 1L
#define Q 2L
#define X 3L
#define X2 4L
#define O2 5L
#define Q2 6L
#define VAL 7L
#define H 1L
#define PIN 8L
#define FWDV 2L
#define IS_FWD(h) (((h) & 3L) == 2L)

#ifdef PLAIN_NA
#define NA_LOAD(x) (x)
#define NA_STORE(x, v) ((x) = (v))
#else
#define NA_LOAD(x) __atomic_load_n(&(x), __ATOMIC_RELAXED)
#define NA_STORE(x, v) __atomic_store_n(&(x), (v), __ATOMIC_RELAXED)
#endif
#define CAS(p, e, n) __atomic_compare_exchange_n((p), (e), (n), 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST)
#ifdef CAS_RLX
#define WCAS(p, e, n) __atomic_compare_exchange_n((p), (e), (n), 0, __ATOMIC_RELAXED, __ATOMIC_RELAXED)
#else
#define WCAS(p, e, n) CAS(p, e, n)
#endif

/* the reader's header loads (pin.c:84 getHeader): plain, or acquire with -DRH_ACQ */
#ifdef RH_ACQ
#define RH_LOAD(x) __atomic_load_n(&(x), __ATOMIC_ACQUIRE)
#else
#define RH_LOAD(x) NA_LOAD(x)
#endif

long fld, fld2;                 /* D's fields */
long ohdr, of, qhdr, qf;        /* O and its copy Q */
long o2hdr, q2hdr;              /* O2 and its copy Q2 (no fields) */
long dummyf, dummyc;

#ifdef SC_COPYFIELD
#define OFV O2
#else
#define OFV VAL
#endif

/* the write-back */
static void wb(long *opp, long f, long n)
{
#ifdef FIX
  long e = f;
  (void)WCAS(opp, &e, n);       /* writeBackField */
#else
  (void)f;
  NA_STORE(*opp, n);            /* *opp = fop / *opp = op_new */
#endif
}

/* markAndAdd on one field; returns the object pushed on the worklist (0: none) */
static long scan(long *opp)
{
  long f = NA_LOAD(*opp);
  long *hdr, *fp, *chdr, *cf, cp;
  if (f == O) { hdr = &ohdr; fp = &of; chdr = &qhdr; cf = &qf; cp = Q; }
  else if (f == O2) { hdr = &o2hdr; fp = &dummyf; chdr = &q2hdr; cf = &dummyc; cp = Q2; }
  else return 0;
  long h = NA_LOAD(*hdr);
  if (IS_FWD(h)) { wb(opp, f, cp); return 0; }
  if (h & PIN) return f;
  NA_STORE(*cf, NA_LOAD(*fp));
  NA_STORE(*chdr, h);
  long e = h;
  if (CAS(hdr, &e, FWDV)) { wb(opp, f, cp); return cp; }
  return f;
}

long cnt;                       /* W's entangled-read counter (assign.c entangledReadsCounter) */

static void *collector(void *arg)
{
  (void)arg;
#ifdef MCAS_FOLD
  /* Assignable_waitForEntangledReads, before the walk (HM_HHC_collectLocal) */
  __atomic_thread_fence(__ATOMIC_SEQ_CST);
  long c0 = __atomic_load_n(&cnt, __ATOMIC_ACQUIRE);
  if (c0 & 1)
    while (__atomic_load_n(&cnt, __ATOMIC_ACQUIRE) == c0)
      ;
#endif
  int o_scanned = 0;
  long r = scan(&fld);
  if (r == Q) (void)scan(&qf);
  if (r == O) { o_scanned = 1; (void)scan(&of); }
#ifdef TWO
  r = scan(&fld2);
  if (r == Q) (void)scan(&qf);
  if (r == O && !o_scanned) (void)scan(&of);   /* marked: not rescanned (hhc.c:1267) */
#endif
  (void)o_scanned;
  return 0;
}

static void wstore(long *field, long v)
{
  (void)__atomic_load_n(field, __ATOMIC_ACQUIRE);
  NA_STORE(*field, v);
}

int rb_direct;                  /* the address rb returns is the one it loaded from the field */
static long pinloop(long p)
{
  for (;;) {
    long *hdr = p == O ? &ohdr : p == Q ? &qhdr : p == O2 ? &o2hdr : p == Q2 ? &q2hdr : 0;
    if (!hdr) return p;
    long h = RH_LOAD(*hdr);
    if (h == 0) {               /* an uninitialised header: the copy was published before its contents */
      assert(!rb_direct);       /* (through a forwarding pointer: the reader's side, not checked here) */
      return p;
    }
    if (IS_FWD(h)) { p = (p == O) ? Q : Q2; rb_direct = 0; continue; }
    if (h & PIN) return p;
    long e = h;
    if (CAS(hdr, &e, h | PIN)) return p;
  }
}
static long rb(long *field)
{
  long p = __atomic_load_n(field, __ATOMIC_ACQUIRE);
  rb_direct = 1;
  return pinloop(p);
}

#ifdef TGT2
#define TGT fld2
#else
#define TGT fld
#endif

long w_p;
long *w_tgt;
int w_hw, w_claim, w_retries;
long w_res;

static void *w1(void *arg)
{
  (void)arg;
#if defined(SC_STORE) || defined(SC_STORE2)
  wstore(&TGT, X);
#elif defined(SC_ABA)
  w_p = rb(&fld);
  wstore(&fld, X);
  wstore(&fld, w_p);
#elif defined(SC_RAWABA)
  wstore(&fld, X);
  wstore(&fld, O);
#elif defined(SC_READ)
  w_p = rb(&fld);
  if (w_p == Q && rb_direct)
    assert(NA_LOAD(qf) == OFV);
#elif defined(SC_HELP)
  long p = NA_LOAD(fld);        /* foreach.c:11, from make_entangled's foreachObjptrInObject */
  rb_direct = 0;
  long n = pinloop(p);
  if (n != p) NA_STORE(fld, n); /* decheck.c:445 */
#elif defined(SC_MCAS)
#ifdef MCAS_RAWREAD
  w_p = NA_LOAD(TGT);           /* old, read without the barrier: not managed, not pinned */
#else
  w_p = rb(&TGT);               /* old: the value the ML code read from the field */
#endif
  long e = w_p;
  w_hw = CAS(&TGT, &e, X);      /* c-chunk.h:105 */
  rb_direct = 0;
#if defined(MCAS_FOLD)
  long res;
  if (w_hw) {                           /* the first swap was done */
#ifdef MCAS_C2
    (void)pinloop(w_p); res = w_p;      /* the check for its side effects; the result is old */
#else
    res = pinloop(w_p);                 /* Assignable_decheckObjptr(old) */
#endif
  } else {
    __atomic_store_n(&cnt, 1, __ATOMIC_RELEASE);   /* enterEntangledRead */
    __atomic_thread_fence(__ATOMIC_SEQ_CST);
    long found = e;
    while (__atomic_load_n(&TGT, __ATOMIC_ACQUIRE) != found) {   /* PR 52's check of the value found */
      long e3 = w_p;
      if (CAS(&TGT, &e3, X)) { w_hw = 1; found = w_p; break; }
      found = e3;
    }
    if (w_hw) {                         /* a retry was done */
#ifdef MCAS_C2
      (void)pinloop(w_p); res = w_p;
#else
      res = pinloop(w_p);
#endif
    } else {
      int i = 0;
      res = pinloop(found);             /* decheckInWindow(found) */
      while (res == w_p) {              /* found resolves to old: swap again over found */
        long e2 = found;
        if (CAS(&TGT, &e2, X)) { w_hw = 1; break; }
        found = e2;
        i++;
        res = (found == w_p) ? w_p : pinloop(found);
      }
      assert(i < 3);                    /* at most two more swaps without a second writer */
      w_retries = i;
    }
    __atomic_store_n(&cnt, 2, __ATOMIC_RELEASE);   /* leaveEntangledRead */
  }
#elif !defined(MCAS_RETRY)
  long res = pinloop(w_hw ? w_p : e);   /* c-chunk.h:106 Assignable_decheckObjptr */
#else
  long res;
  if (w_hw) res = pinloop(w_p);         /* done: as before */
  else {                                /* Assignable_casObjptrRetry (assign.c, fix-cas-forwarded) */
    long found = e;
    int i;
    for (i = 0; i < 4; i++) {
      res = (found == w_p) ? w_p : pinloop(found);  /* Assignable_decheckObjptr(found), unless found is old */
      if (res != w_p) break;            /* another object: the swap fails, result res != old */
      long e2 = found;
      if (CAS(&TGT, &e2, X)) { w_hw = 1; break; }   /* done over found (an older copy of old, or old) */
      found = e2;                       /* the field changed: look at the new value */
    }
    assert(i < 3);                      /* at most two more swaps: the value found, then old itself */
    w_retries = i;
  }
#endif
  w_res = res;
  w_claim = (res == w_p);       /* the ML test: result = old */
#elif defined(SC_COPYFIELD)
  w_p = rb(&fld);
  w_tgt = (w_p == Q) ? &qf : &of;
  wstore(w_tgt, X);
#endif
  return 0;
}

static void *w2(void *arg)
{
  (void)arg;
  wstore(&TGT, X2);
  return 0;
}

int main(void)
{
  pthread_t c, a, b;
  fld = O; fld2 = O; ohdr = H; of = OFV; qhdr = 0; qf = 0; o2hdr = H; q2hdr = 0;
  pthread_create(&c, 0, collector, 0);
  pthread_create(&a, 0, w1, 0);
#if defined(SC_STORE2) || defined(MCAS_W2)
  pthread_create(&b, 0, w2, 0);
  pthread_join(b, 0);
#else
  (void)b; (void)w2;
#endif
  pthread_join(c, 0);
  pthread_join(a, 0);
#if defined(SC_STORE)
  assert(TGT == X);                               /* the store is not lost */
#elif defined(SC_STORE2)
  assert(TGT == X || TGT == X2);
#elif defined(SC_ABA)
  assert(!(w_p == O && IS_FWD(ohdr)));            /* pinned by the reader, or forwarded: never both */
  assert(fld == w_p);
#elif defined(SC_RAWABA)
  assert(!(fld == O && IS_FWD(ohdr)));            /* a stale address left in the field */
#elif defined(SC_HELP)
  assert(IS_FWD(ohdr) ? fld == Q : fld == O);
#elif defined(SC_MCAS)
#if defined(MCAS_W2)
  /* linearizable with W2's store: done = X is in the field, or W2's X2 came after it; not done = the
   * result is W2's X2 (the only other object) and the field doesn't hold X */
  assert(w_claim == w_hw);
  assert(w_claim ? (TGT == X || TGT == X2) : (w_res == X2 && TGT == X2));
#elif defined(MCAS_BOTH)
  assert(w_claim == w_hw);                        /* done iff reported done, both ways */
  assert(!w_hw || TGT == X);                      /* and a swap that was done is not undone */
#elif defined(MCAS_HW)
  assert(!w_hw || TGT == X);                      /* a swap that was done is not undone */
#elif defined(MCAS_SOLE)
  assert(w_hw);                                   /* W is the only writer: its swap is done */
#else
  assert(!w_claim || TGT == X);                   /* a swap the ML code takes as done is in the field */
#endif
#elif defined(SC_COPYFIELD)
  assert(!(w_p == O && IS_FWD(ohdr)));
  assert(*w_tgt == X);
  assert(!IS_FWD(ohdr) || fld == Q);              /* D's field was written back */
#endif
  return 0;
}
