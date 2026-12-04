/* a1word.c: GenMC model of the entangled read against the owner's local collection, at the level of the
 * header word: where does the reader's pin and its ES_add land, and are the header accesses data races?
 * The same protocol as ../rocq/Protocol.v (one reader call, one collection), under weak memory.
 *
 * Code: upstream main ad125186b; PR 52 = fork branch fix-src-acq-window (26ac51fac). Paths under runtime/gc/.
 *
 * Locations.
 *   o.hdr, q.hdr    the header word of o's from-space copy and of its to-space copy (q made by the collection).
 *                   Values: a header is odd (VALID), with PIN and SUSP bits; FWD(k) (= 2 + 4k) a forwarding
 *                   pointer to copy k; FREED the word a free leaves (the chunk went back to the block allocator).
 *   o.meta          the chunk's metadata decheck reads (chunk->decheckState): freed with the chunk.
 *   fld             r's field (r: an entangled object in the owner's heap, pinned and remembered): o, q or DUMMY.
 *   cnt             the reader's counter (PR 52).
 *   rem             the reader's remembered entry for o (HM_HH_rememberAtLevel), as the collection's walk sees it.
 *   copies[k]       the address forwarding pointer k leads to (written before the pointer is published).
 *
 * Reader (assign.c Assignable_readBarrier; decheck.c manage_entangled, make_entangled; pin.c pinObjectInfo;
 * entanglement-suspects.c ES_add), one call:
 *   FIX: cnt = 1 (release); fence (seq_cst)                                   PR 52 enterEntangledRead
 *   p = load_acq(fld); DUMMY: done                                           assign.c:227 (main :44)
 *   decheck reads p's chunk (meta)                                           decheck.c (chunk->decheckState)
 *   h = HLOAD(p); pinned: add on p                                           decheck.c:485, :514-519
 *   else loop: h = HLOAD(p); forwarded: p = copies[k]; pinned: done;         decheck.c:400, :433; pin.c:84-92
 *        CAS(p.hdr, h, h|PIN): remember p (rem = p); done                    pin.c:116; decheck.c:425-430
 *   ES_add: if !(HLOAD(p) & SUSP): fetch_or(p.hdr, SUSP)                     decheck.c:448; es.c:100, :8
 *     assert: the word the fetch_or found is a pinned header (not a forwarding pointer, not FREED)
 *   FIX: cnt = 2 (release)                                                   PR 52 leaveEntangledRead
 * Owner (one thread: its ML store, then a local collection on its processor; hierarchical-heap-collection.c):
 *   CLEAR: fld = DUMMY (the ML store r := dummy)
 *   FIX: fence (seq_cst); c = load_acq(cnt); odd: spin while load_acq(cnt) == c    PR 52 waitForEntangledReads
 *   walk: e = rem; e's header pinned: keep o's chunk                         :410-423, :1558-1600
 *   trace r's field (markAndAdd :1232-1331): f = fld; f == o:
 *     h = CLOAD(o): pinned: keep; else copy to q, CAS(o.hdr, h, FWD(1)):    relocateObject :1059, :1138
 *       ok: moved (retireChunk, :1301); fld = q (FLD_STORE)                  *opp = op_new :1302
 *       failed: delete q, keep                                               :1139-1145
 *   ROOT: the owner's root holds o (forwardHHObjptr :1712-1888): h = CLOAD(o):
 *     forwarded: root = q; pinned: nothing; else h = CLOAD(o) again (:1059): pinned: nothing; else
 *     copy to q2, o.hdr = FWD(2) (a plain store, :1136)
 *   free o's chunk unless kept or moved (moved: retired to EBR, not freed here)        :735-747
 *     the free writes FREED into o.hdr and o.meta
 * After the joins, main checks that no reader write landed on o after its free (o.hdr is FREED if freed).
 *
 * Under rc11, "plain" accesses are C non-atomic accesses: GenMC reports any pair of conflicting accesses not
 * ordered by happens-before (a data race; a use not ordered before the free is one). Under the hardware models
 * (tso, arm8, imm) GenMC orders plain stores more than the hardware does (private notes, not published), so there
 * the plain accesses are relaxed atomics (-DHW, set by run.sh) and the asserts on values do the checking.
 *
 * Flags:
 *   FIX           PR 52's window and wait (otherwise main)
 *   CLEAR         the owner overwrites r's field before collecting (issue 287's shape)
 *   ROOT          the owner's root also holds o (the non-concurrent relocation path)
 *   RH_PLAIN / RH_RLX / (default) RH_ACQ        the reader's header loads (getHeader, getRacyHeader, pin.c:84)
 *   CH_PLAIN / (default) CH_RLX                 the collection's header loads (markAndAdd, relocateObject, ...)
 *   FS_PLAIN / FS_RLX / (default) FS_REL        the collection's store of q into r's field (*opp = op_new)
 *   CP_PLAIN (default) / CP_RLX                 the copy's writes (q.hdr, q.meta) and copies[k]: plain, as memcpy
 */
#include <assert.h>
#include <pthread.h>
#include <stdatomic.h>

#define VALID 1L
#define PIN 8L
#define SUSP 16L
#define FWD(k) (2L + 4L * (k))
#define FREED 0x100L
#define IS_FWD(h) (((h) & 3L) == 2L)
#define FWD_IDX(h) (((h) - 2L) / 4L)

#ifdef HW
#define NA_LOAD(x) __atomic_load_n(&(x), __ATOMIC_RELAXED)
#define NA_STORE(x, v) __atomic_store_n(&(x), (v), __ATOMIC_RELAXED)
#else
#define NA_LOAD(x) (x)
#define NA_STORE(x, v) ((x) = (v))
#endif

#if defined(RH_PLAIN)
#define RHLOAD(x) NA_LOAD(x)
#elif defined(RH_RLX)
#define RHLOAD(x) __atomic_load_n(&(x), __ATOMIC_RELAXED)
#else
#define RHLOAD(x) __atomic_load_n(&(x), __ATOMIC_ACQUIRE)
#endif

#if defined(CH_PLAIN)
#define CHLOAD(x) NA_LOAD(x)
#else
#define CHLOAD(x) __atomic_load_n(&(x), __ATOMIC_RELAXED)
#endif

#if defined(CP_RLX)
#define CP_STORE(x, v) __atomic_store_n(&(x), (v), __ATOMIC_RELAXED)
#define CP_LOAD(x) __atomic_load_n(&(x), __ATOMIC_RELAXED)
#else
#define CP_STORE(x, v) NA_STORE(x, v)
#define CP_LOAD(x) NA_LOAD(x)
#endif

struct obj { long hdr; long meta; };

struct obj objs[3];           /* 0: o (from-space), 1: q (concurrent relocation), 2: q2 (root relocation) */
long copies[3];               /* copies[k]: the index forwarding pointer k leads to */
_Atomic long fld;             /* r's field: an index into objs, or DUMMY */
#define DUMMY (-1L)
_Atomic long cnt;
_Atomic long rem = -1;        /* the reader's remembered entry */
long reader_add_word = -7;    /* what the reader's fetch_or found, for the final check */

static void copy_to(long k, long h)
{
  CP_STORE(objs[k].hdr, h);
  CP_STORE(objs[k].meta, 1);
  CP_STORE(copies[k], k);
}

void *owner(void *arg)
{
  (void)arg;
  int kept = 0, moved = 0;
#ifdef ROOT
  long root = 0;
#endif
#ifdef CLEAR
  atomic_store_explicit(&fld, DUMMY, memory_order_relaxed);
#endif
#ifdef FIX
  atomic_thread_fence(memory_order_seq_cst);
  long c = atomic_load_explicit(&cnt, memory_order_acquire);
  if (c & 1) {
    while (atomic_load_explicit(&cnt, memory_order_acquire) == c)
      ;
  }
#endif
  /* the walk */
  long e = atomic_load_explicit(&rem, memory_order_relaxed);
  if (e == 0 && (CHLOAD(objs[0].hdr) & PIN))
    kept = 1;
  /* markAndAdd on r's field */
  long f = atomic_load_explicit(&fld, memory_order_relaxed);
  if (f == 0) {
    long h = CHLOAD(objs[0].hdr);
    if ((h & VALID) && (h & PIN)) {
      kept = 1;
    } else if (h & VALID) {
      copy_to(1, h);
      if (__sync_bool_compare_and_swap(&objs[0].hdr, h, FWD(1))) {
        moved = 1;
#if defined(FS_PLAIN)
        NA_STORE(*(long *)&fld, 1);
#elif defined(FS_RLX)
        atomic_store_explicit(&fld, 1, memory_order_relaxed);
#else
        atomic_store_explicit(&fld, 1, memory_order_release);
#endif
      } else {
        kept = 1;
      }
    }
  }
#ifdef ROOT
  /* forwardHHObjptr on the root */
  {
    long h = CHLOAD(objs[0].hdr);
    if (IS_FWD(h)) {
      root = FWD_IDX(h);
    } else if ((h & VALID) && !(h & PIN)) {
      long h2 = CHLOAD(objs[0].hdr);              /* relocateObject's own read */
      if ((h2 & VALID) && !(h2 & PIN)) {
        copy_to(2, h2);
        NA_STORE(objs[0].hdr, FWD(2));            /* the plain store, hierarchical-heap-collection.c:1136 */
        root = 2;
      }
    }
    (void)root;
  }
#endif
  if (!kept && !moved) {
    NA_STORE(objs[0].hdr, FREED);
    NA_STORE(objs[0].meta, FREED);
  }
  return NULL;
}

void *reader(void *arg)
{
  (void)arg;
#ifdef FIX
  atomic_store_explicit(&cnt, 1, memory_order_release);
  atomic_thread_fence(memory_order_seq_cst);
#endif
  long p = atomic_load_explicit(&fld, memory_order_acquire);
  if (p != DUMMY) {
    assert(NA_LOAD(objs[p].meta) != FREED);       /* decheck reads the chunk */
    long h = RHLOAD(objs[p].hdr);
    assert(h != FREED);
    int done = ((h & VALID) && (h & PIN));
    for (int i = 0; i < 3 && !done; i++) {
      h = RHLOAD(objs[p].hdr);
      assert(h != FREED);
      if (IS_FWD(h)) {
        p = CP_LOAD(copies[FWD_IDX(h)]);
      } else if (h & PIN) {
        done = 1;
      } else if (__sync_bool_compare_and_swap(&objs[p].hdr, h, h | PIN)) {
        atomic_store_explicit(&rem, p, memory_order_relaxed);
        done = 1;
      }
    }
    if (done) {
      long t = RHLOAD(objs[p].hdr);
      if (!((t & VALID) && (t & SUSP))) {
        long old = __sync_fetch_and_or(&objs[p].hdr, SUSP);
        reader_add_word = old;
        assert((old & VALID) && (old & PIN));    /* the add lands on a pinned header */
      }
    }
  }
#ifdef FIX
  atomic_store_explicit(&cnt, 2, memory_order_release);
#endif
  return NULL;
}

int main(void)
{
  objs[0].hdr = VALID;          /* o: a header, not pinned, not a suspect */
  objs[0].meta = 1;
  copies[0] = 0;
  atomic_store_explicit(&fld, 0, memory_order_relaxed);
  pthread_t t1, t2;
  pthread_create(&t1, NULL, owner, NULL);
  pthread_create(&t2, NULL, reader, NULL);
  pthread_join(t1, NULL);
  pthread_join(t2, NULL);
  long w = NA_LOAD(objs[0].hdr);
  assert(w == FREED || (w & VALID) || IS_FWD(w));   /* no write landed on o's word after its free */
  return 0;
}
