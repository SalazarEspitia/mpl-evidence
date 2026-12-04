#!/usr/bin/env python3
"""Explicit-state model checker: suspect entries, per-chunk counts (upstream
PR 278) and the parallel join clear, with and without the route (branch
try-parclear-no-lgc a4e8dce65: no local collection of the clear set's depth
from ES_takeClearSet until ES_deleteClearSet).

Code at upstream main 8fc581924 unless said otherwise.  Abbreviations:
  es.c  runtime/gc/entanglement-suspects.c     es.h  .../entanglement-suspects.h
  hhc.c runtime/gc/hierarchical-heap-collection.c
  cc.c  runtime/gc/concurrent-collection.c     chunk.c runtime/gc/chunk.c
  S.sml basis-library/schedulers/spork/Scheduler.sml (line numbers at a4e8dce65
        for the route; at 8fc581924 the same code is 988-1024 without the
        two floor lines)

Breadth-first search over every interleaving of the actors T (the thread that
joined and clears), H (a helper: thief of grains, concurrent-collection
sweeper) and E (a thread concurrent with T before T's last join; entangled
reads, its own heap).  States are deduplicated by a 96-bit digest; each
property that fails gets its shortest trace.  Sequentially consistent memory.
Standard library only.  python3 -I check.py --help
"""
import argparse, hashlib, marshal, sys, time

# ------------------------------------------------------------------ shapes
# word  = None | ('H', oid, susp, pin) | ('F', oid, nb, ns, ng, lgcid, b30)
#   pin 0 = not pinned, else PIN_ANY with that unpin depth
#   'F' is a forwarding pointer written by local collection number lgcid over
#   the header of oid; b30 = a clear has cleared bit 30 of it (stray write)
# block = (0, gen) free | (1, heap, gen, cnt, words)
#   heap 'A' ancestor heap at depth 1, 'T' T's heap at depth 2, 'E' E's heap at
#   depth 2, 'J' the joined heap at depth 1 (after T's last join)
#   gen is ghost: it goes up each time the block is made a chunk again
#   cnt is chunk->numSuspects (chunk.h:88), reset to 0 at chunk init
#   (chunk.c:112); an int here, so a value below 0 is the release build's wrap
# entry = (blk, slot, gen, oid): the objptr, with the ghost gen/oid it was made for
# lists: T1 T2 (T's lists at depth 1 and 2), E1 E2 (E's), J (after the join)
LN = ['T1', 'T2', 'E1', 'E2', 'J']
LI = {n: i for i, n in enumerate(LN)}
HD = {'A': 1, 'T': 2, 'E': 2, 'J': 1}
# frame (one call of maybeParClearSuspectsAtDepth that went parallel)
#   = (d, old, pc, cs, out)   cs frozenset of entries, out frozenset of (u, e)
#   pc: 'set'  floor raised, not yet taken          (S.sml:997-998)
#       'take0' not yet taken, floor not raised     (main; S.sml at 8fc581924:993)
#       'needset' taken, floor not yet raised       (mutant setafter)
#       'taken' clear set out of the heap; grains   (S.sml:999-1020)
#       'done'  committed                            (S.sml:1021 / :1027)
#   old: the floor read before the set (S.sml:997), or -1
# held[p] = None | (kind, fi, e, word, d)   kind 'g' grain, 's' serial clear
# state = (phase, blocks, reach, lists, frames, sc, held, floor, ccJ, bud, lgcseq, restored)
PH, BL, RE, LS, FR, SC, HE, FL, CJ, BU, LQ, RS = range(12)
BUDN = ['lgc', 'tadd', 'wbe', 'drop', 'eread', 'ealloc', 'eadd',
        'pclear', 'sclear', 'nest', 'ccj', 'walk', 'walkpin']
BI = {n: i for i, n in enumerate(BUDN)}
PT, PH_ = 0, 1   # processors T, H


def rep(t, i, v):
    return t[:i] + (v,) + t[i + 1:]


def budget(st, n):
    return st[BU][BI[n]]


def spend(st, n):
    b = st[BU]
    return rep(st, BU, rep(b, BI[n], b[BI[n]] - 1))


def tdepth(st):
    return 2 if st[PH] == 0 else 1


def tlist(st, u):
    """T's list at depth u (HM_HH_getHeapAtDepth(thread, u)'s suspects)."""
    if st[PH] == 0:
        return LI['T1'] if u == 1 else LI['T2']
    return LI['J']


def all_entries(st):
    """Every entry the program still holds, wherever it is."""
    out = []
    for s in st[LS]:
        out.extend(s)
    for f in st[FR]:
        out.extend(f[3])
        out.extend(e for (_, e) in f[4])
    if st[SC] is not None:
        out.extend(st[SC][1])
    for h in st[HE]:
        if h is not None:
            out.append(h[2])
    return out


def find_header(blocks, oid):
    for b, bl in enumerate(blocks):
        if bl[0] == 1:
            for s, w in enumerate(bl[4]):
                if w is not None and w[0] == 'H' and w[1] == oid:
                    return b, s
    return None


def word_at(blocks, b, s):
    bl = blocks[b]
    if bl[0] == 0:
        return 'FREE'
    return bl[4][s]


def set_word(blocks, b, s, w):
    bl = blocks[b]
    ws = list(bl[4]); ws[s] = w
    return rep(blocks, b, (bl[0], bl[1], bl[2], bl[3], tuple(ws)))


def add_cnt(blocks, b, k, viols, why):
    """ES_countSuspect / ES_uncountSuspect (es.h:16-26) on blockOf(op)."""
    bl = blocks[b]
    if bl[0] == 0:
        return blocks          # write into a freed block (P1 already reported)
    c = bl[3] + k
    if c < 0:
        viols.append(('CountNeg', '%s: block %d count %d -> %d (wraps to 2^32-%d in release; '
                      'assert(old > 0) es.h:25 in debug)' % (why, b, bl[3], c, -c)))
    return rep(blocks, b, (bl[0], bl[1], bl[2], c, bl[4]))


def live_gen(blocks, b, g):
    bl = blocks[b]
    return bl[0] in (1, 2) and bl[2] == g


def alloc_block(blocks, heap, S):
    for b, bl in enumerate(blocks):
        if bl[0] == 0:
            g = bl[1] + 1
            return rep(blocks, b, (1, heap, g, 0, (None,) * S)), b, g
    return None, None, None


def truly_pinned(w, heap):
    return w[3] > 0 and w[3] < HD[heap]


# ------------------------------------------------------------------ actions
class Model:
    def __init__(self, cfg):
        self.c = cfg
        self.S = cfg['slots']

    # ---- helpers on entries
    def entries_into(self, st, b, g):
        return [e for e in all_entries(st) if e[0] == b and e[2] == g]

    def check_deref(self, st, e, site, viols, expect_hdr=True):
        b, s, g, oid = e
        if not live_gen(st[BL], b, g):
            st_b = st[BL][b]
            viols.append(('P1@' + site, 'entry %r: block %d is %s' % (
                e, b, 'free' if st_b[0] == 0 else 'reused (gen %d, heap %s)' % (st_b[2], st_b[1]))))
            return
        w = word_at(st[BL], b, s)
        if expect_hdr and not (w is not None and w[0] == 'H' and w[1] == oid):
            viols.append(('P2@' + site, 'entry %r: the word is %r, not the header of o%d' % (e, w, oid)))

    def free_block(self, st_blocks, st_for_entries, b, who, viols):
        bl = st_blocks[b]
        if bl[3] != 0:
            viols.append(('FreeZero@' + who, 'block %d freed with count %d (chunk.c:189)' % (b, bl[3])))
        live = [e for e in all_entries(st_for_entries) if e[0] == b and e[2] == bl[2]]
        if live:
            viols.append(('FreeLive@' + who, 'block %d freed while entries point into it: %r' % (b, live)))
        return rep(st_blocks, b, (0, bl[2]))

    # ---- successors
    def succ(self, st):
        c = self.c
        out = []
        ph = st[PH]
        hT, hH = st[HE]
        fr = st[FR]
        d = tdepth(st)

        # ================= T
        if hT is not None:
            out.extend(self.step2(st, PT))
        elif st[SC] is not None:
            sd, sset = st[SC]
            if sset:
                for e in sorted(sset):
                    out.append(self.step1(st, PT, 's', -1, e, sd))
            else:
                out.append(('T: ES_clear ends (es.c:187)', rep(st, SC, None), []))
        else:
            in_frame = len(fr) > 0
            top = fr[-1] if in_frame else None
            # local collection: any time T is between runtime calls
            out.extend(self.lgc(st))
            if in_frame:
                fi = len(fr) - 1
                fd, old, pc, cs, ob = top
                if pc in ('set', 'take0'):
                    if c['exn'] and c['exnset'] and pc == 'set' and st[HE][PH_] is None:
                        # an exception between the floor's set and the take
                        out.append(self.exn(st))
                    lst = st[LS][tlist(st, fd)]
                    npc = 'needset' if pc == 'take0' and c['route'] and c['setafter'] else 'taken'
                    s2 = rep(st, LS, rep(st[LS], tlist(st, fd), frozenset()))
                    s2 = rep(s2, FR, rep(fr, fi, (fd, old, npc, frozenset(lst), ob)))
                    out.append(('T: ES_takeClearSet depth %d (es.c:229-231, S.sml:999), %d entries' % (fd, len(lst)), s2, []))
                elif pc == 'needset':
                    nf = max(st[FL], fd + 1)
                    s2 = rep(st, FL, nf)
                    s2 = rep(s2, FR, rep(fr, fi, (fd, st[FL], 'taken', cs, ob)))
                    out.append(('T: (mutant setafter) floor %d -> %d after the take' % (st[FL], nf), s2, []))
                elif pc == 'taken':
                    for e in sorted(cs):
                        out.append(self.step1(st, PT, 'g', fi, e, fd))
                    busy = any(h is not None and h[0] == 'g' and h[1] == fi for h in st[HE])
                    if not cs and not busy:
                        out.append(self.commit(st, fi))
                        if c['route'] and c['early'] and fi not in st[RS]:
                            s2 = rep(st, FL, old)
                            s2 = rep(s2, RS, st[RS] | {fi})
                            out.append(('T: (mutant early) floor %d -> %d before the commit' % (st[FL], old), s2, []))
                    if budget(st, 'nest') > 0:
                        # the join of a processLoop fork clears depth d again
                        # (simpleParFork S.sml:980 -> syncEndAtomic -> :805/:860)
                        s2 = spend(st, 'nest')
                        out.extend(self.start_clear(s2, fd, nested=True))
                    if c['exn'] and st[HE][PH_] is None:
                        out.append(self.exn(st))
                    if c['addwin']:
                        out.extend(self.tadd(st))
                elif pc == 'done':
                    out.append(self.delete(st, fi))
                    if c['exn'] and st[HE][PH_] is None:
                        out.append(self.exn(st))
            else:
                # T runs the program
                out.extend(self.tadd(st))
                if c['wbe'] and ph == 0 and budget(st, 'wbe') > 0:
                    out.extend(self.wbe(st))
                if c['walk'] and ph == 0:
                    out.extend(self.walk(st))
                out.extend(self.start_clear(st, d, nested=False))
                if ph == 0 and not c['solo']:
                    out.append(self.join(st))
                elif c['ccJ'] and not st[CJ] and budget(st, 'ccj') > 0:
                    out.append(('T: a CC is registered on the joined heap (T forks; the depth-1 heap is the CC target)',
                                spend(rep(st, CJ, True), 'ccj'), []))

        # ================= the program drops a reference (ghost reachability)
        if budget(st, 'drop') > 0:
            for oid, r in enumerate(st[RE]):
                if r:
                    out.append(('o%d becomes unreachable' % oid,
                                spend(rep(st, RE, rep(st[RE], oid, False)), 'drop'), []))

        # ================= H
        if hH is not None:
            out.extend(self.step2(st, PH_))
        else:
            for fi, f in enumerate(fr):
                if f[2] == 'taken':
                    for e in sorted(f[3]):
                        out.append(self.step1(st, PH_, 'g', fi, e, f[0]))
            out.extend(self.cc_sweeps(st))

        # ================= E (concurrent with T until T's last join)
        if ph == 0 and not c['solo']:
            out.extend(self.e_actions(st))
        return out

    # ---- T's adds: the write barrier (assign.c:208-210 -> ES_add es.c:97-108)
    def tadd(self, st):
        out = []
        if budget(st, 'tadd') <= 0:
            return out
        heaps = ('T', 'A') if st[PH] == 0 else ('J',)
        for oid, r in enumerate(st[RE]):
            if not r:
                continue
            loc = find_header(st[BL], oid)
            if loc is None:
                continue
            b, s = loc
            bl = st[BL][b]
            if bl[1] not in heaps:
                continue
            w = bl[4][s]
            if w[2]:
                continue  # mark_suspect lost: already a suspect (es.c:100-104)
            out.append(self.es_add(spend(st, 'tadd'), b, s, oid, tlist(st, HD[bl[1]]),
                                   'T: write barrier adds o%d (assign.c:208-210, es.c:100-107)' % oid))
        return out

    def es_add(self, st, b, s, oid, li, label, pin=None):
        bl = st[BL][b]
        w = bl[4][s]
        nw = ('H', oid, True, w[3] if pin is None else pin)
        blocks = set_word(st[BL], b, s, nw)
        viols = []
        if self.c['keep']:
            blocks = add_cnt(blocks, b, +1, viols, 'ES_add')
        e = (b, s, bl[2], oid)
        s2 = rep(st, BL, blocks)
        s2 = rep(s2, LS, rep(s2[LS], li, s2[LS][li] | {e}))
        return (label, s2, viols)

    def wbe(self, st):
        """assign.c:217 -> manage_entangled's non-managing branch
        (decheck.c:515-518): an ancestor object Y gets an entry in T's list at
        depth u = 2 (above Y, which is at depth 1), Y pinned PIN_ANY at 2."""
        out = []
        for oid, r in enumerate(st[RE]):
            if not r:
                continue
            loc = find_header(st[BL], oid)
            if loc is None:
                continue
            b, s = loc
            bl = st[BL][b]
            if bl[1] != 'A':
                continue
            w = bl[4][s]
            if w[2]:
                continue
            pin = c_pin = self.c['wbepin']
            pin = c_pin if (w[3] == 0 or w[3] > c_pin) else w[3]
            out.append(self.es_add(spend(st, 'wbe'), b, s, oid, LI['T2'],
                                   'T: assign.c:217 entangled write, o%d gets an entry at depth 2 above it (decheck.c:516-517)' % oid,
                                   pin=pin))
        return out

    def walk(self, st):
        """make_entangled's walk (decheck.c:417-421 on fork/fix-entangled-unpin-depth),
        added for WALK-NOTES.md.  T, before the join this model starts after,
        read an immutable object of a stolen sibling at depth 3; the fork that
        separates them is at depth 2, so the capped depth is u = 2.  The walk
        reaches an ancestor object Y at depth 1 through an up pointer:
        'walk': Y not a suspect: pinned PIN_ANY at min(old, 2) (:413), entry in
                T's list at depth 2 (:448-451), deeper than Y.
        'walkpin': a second walk, from a root pinned at 1 (PIN_DOWN from the
                depth-1 heap, :509), reaches Y again: Y is a suspect, so only
                its unpin depth goes down to 1 (:413, pin.c:99-104)."""
        out = []
        for oid, r in enumerate(st[RE]):
            if not r:
                continue
            loc = find_header(st[BL], oid)
            if loc is None:
                continue
            b, s = loc
            bl = st[BL][b]
            if bl[1] != 'A':
                continue
            w = bl[4][s]
            if not w[2] and budget(st, 'walk') > 0:
                pin = 2 if (w[3] == 0 or w[3] > 2) else w[3]
                # FIX-NOTES.md change (a): the entry at min(u, the object's depth)
                ld = min(2, HD[bl[1]]) if self.c['fix'] == 'a' else 2
                out.append(self.es_add(spend(st, 'walk'), b, s, oid, tlist(st, ld),
                                       'T: entangled read, the walk reaches o%d (heap %s): pinned PIN_ANY at %d, entry at depth %d (decheck.c:412, :448-451%s)' % (
                                           oid, bl[1], pin, ld, '; change (a)' if self.c['fix'] == 'a' else ''),
                                       pin=pin))
            if w[2] and (w[3] == 0 or w[3] > 1) and budget(st, 'walkpin') > 0:
                s1 = spend(st, 'walkpin')
                s2 = rep(s1, BL, set_word(s1[BL], b, s, ('H', oid, True, 1)))
                out.append(('T: a second walk (root pinned at 1) reaches o%d, a suspect already: unpin depth -> 1, no new entry (decheck.c:412, :448)' % oid, s2, []))
        return out

    # ---- E
    def e_actions(self, st):
        out = []
        if budget(st, 'eread') > 0:
            for oid, r in enumerate(st[RE]):
                if not r:
                    continue
                loc = find_header(st[BL], oid)
                if loc is None:
                    continue
                b, s = loc
                bl = st[BL][b]
                if bl[1] != 'T':
                    continue
                w = bl[4][s]
                pin = 1 if (w[3] == 0 or w[3] > 1) else w[3]
                s1 = spend(st, 'eread')
                lab = 'E: entangled read of o%d: pinned PIN_ANY at 1 (decheck.c:484-512, pin.c)' % oid
                if w[2]:
                    s2 = rep(s1, BL, set_word(s1[BL], b, s, ('H', oid, True, pin)))
                    out.append((lab + ', already a suspect', s2, []))
                else:
                    out.append(self.es_add(s1, b, s, oid, LI['E1'], lab + ', entry in E\'s list at depth 1 (decheck.c:448-450)', pin=pin))
        if budget(st, 'ealloc') > 0:
            oid = None
            for i, r in enumerate(st[RE]):
                if r is None:
                    oid = i
                    break
            if oid is not None:
                blocks = st[BL]
                tgt = None
                for b, bl in enumerate(blocks):
                    if bl[0] == 1 and bl[1] == 'E' and None in bl[4]:
                        tgt = (b, bl[4].index(None))
                        break
                if tgt is None:
                    blocks, nb, ng = alloc_block(blocks, 'E', self.S)
                    if blocks is not None:
                        tgt = (nb, 0)
                if tgt is not None:
                    blocks = set_word(blocks, tgt[0], tgt[1], ('H', oid, False, 0))
                    s2 = spend(rep(rep(st, BL, blocks), RE, rep(st[RE], oid, True)), 'ealloc')
                    out.append(('E: allocates o%d in block %d' % (oid, tgt[0]), s2, []))
        if budget(st, 'eadd') > 0:
            for oid, r in enumerate(st[RE]):
                if not r:
                    continue
                loc = find_header(st[BL], oid)
                if loc is None:
                    continue
                b, s = loc
                bl = st[BL][b]
                if bl[1] != 'E' or bl[4][s][2]:
                    continue
                out.append(self.es_add(spend(st, 'eadd'), b, s, oid, LI['E2'],
                                       'E: write barrier adds o%d to E\'s list at depth 2' % oid))
        return out

    # ---- the clears
    def start_clear(self, st, d, nested):
        c = self.c
        out = []
        tag = 'nested ' if nested else ''
        li = tlist(st, d)
        if budget(st, 'sclear') > 0:
            s2 = spend(st, 'sclear')
            s2 = rep(s2, SC, (d, st[LS][li]))
            s2 = rep(s2, LS, rep(s2[LS], li, frozenset()))
            out.append(('T: %sserial clear at depth %d, %d entries (S.sml:989-990, ES_clear es.c:160-161)' % (
                tag, d, len(st[LS][li])), s2, []))
        if budget(st, 'pclear') > 0 and (not nested or c['nestpar']):
            s2 = spend(st, 'pclear')
            if c['route'] and not c['setafter']:
                nf = max(st[FL], d + 1)
                s2 = rep(s2, FL, nf)
                s2 = rep(s2, FR, s2[FR] + ((d, st[FL], 'set', frozenset(), frozenset()),))
                lab = 'T: %sparallel clear at depth %d: floor %d -> %d (S.sml:997-998)' % (tag, d, st[FL], nf)
            else:
                s2 = rep(s2, FR, s2[FR] + ((d, -1, 'take0', frozenset(), frozenset()),))
                lab = 'T: %sparallel clear at depth %d (S.sml:988-993)' % (tag, d)
            out.append((lab, s2, []))
        return out

    def step1(self, st, p, kind, fi, e, d):
        """Header read: clear_suspect es.c:56 / clear_suspect_par_safe es.c:278."""
        viols = []
        site = 'parclear' if kind == 'g' else 'clear'
        self.check_deref(st, e, site, viols)
        w = word_at(st[BL], e[0], e[1])
        if kind == 'g':
            f = st[FR][fi]
            s2 = rep(st, FR, rep(st[FR], fi, (f[0], f[1], f[2], f[3] - {e}, f[4])))
        else:
            s2 = rep(st, SC, (st[SC][0], st[SC][1] - {e}))
        s2 = rep(s2, HE, rep(s2[HE], p, (kind, fi, e, w, d)))
        who = 'T' if p == PT else 'H'
        lab = '%s: %s reads the header of o%d at block %d slot %d: %r (%s)' % (
            who, 'grain' if kind == 'g' else 'serial clear', e[3], e[0], e[1], w,
            'es.c:278' if kind == 'g' else 'es.c:56')
        return (lab, s2, viols)

    def step2(self, st, p):
        """Not ready (es.c:59-64 / :282-285), CAS (:68 / :289) + uncount
        (:70 / :291), or a failed CAS (:76 re-store / :277 retry)."""
        c = self.c
        kind, fi, e, rw, d = st[HE][p]
        b, s, g, oid = e
        viols = []
        site = 'parclear' if kind == 'g' else 'clear'
        self.check_deref(st, e, site, viols, expect_hdr=False)
        who = 'T' if p == PT else 'H'
        cur = word_at(st[BL], b, s)
        s2 = rep(st, HE, rep(st[HE], p, None))
        # not ready: PIN_ANY with unpin depth below the clear's depth
        notready = isinstance(rw, tuple) and rw[0] == 'H' and rw[3] > 0 and rw[3] < d
        u = rw[3] if notready else None
        # FIX-NOTES.md change (b), the grain only: compare with the object's own depth
        # (the heap of the block the header is in, read at this step)
        if kind == 'g' and c['fix'] in ('b1', 'b2') and isinstance(rw, tuple) and rw[0] == 'H' \
                and st[BL][b][0] == 1:
            od = HD[st[BL][b][1]]
            if c['fix'] == 'b1':     # not ready only if the pin is also above the object
                notready = notready and rw[3] < od
            else:                    # b2: also hold back an object above the clear; output at min(ud, dX)
                notready = notready or od < d
                if notready:
                    u = min(rw[3], od) if rw[3] > 0 else od
        if notready:
            if kind == 'g':
                f = s2[FR][fi]
                s2 = rep(s2, FR, rep(s2[FR], fi, (f[0], f[1], f[2], f[3], f[4] | {(u, e)})))
                return [('%s: grain: o%d not ready, into output[%d] (es.c:282-285)' % (who, oid, u), s2, viols)]
            li = tlist(s2, u)
            s2 = rep(s2, LS, rep(s2[LS], li, s2[LS][li] | {e}))
            return [('%s: serial clear: o%d not ready, moved to the list at depth %d (es.c:59-64)' % (who, oid, u), s2, viols)]
        if cur == rw and cur != 'FREE':
            blocks = s2[BL]
            if rw is None or rw[0] != 'H':
                viols.append(('StrayWrite', '%s: the clear CASes bit 30 off %r at block %d slot %d (entry %r)' % (
                    who, rw, b, s, e)))
                if rw is not None:
                    blocks = set_word(blocks, b, s, rw[:6] + (True,))
            else:
                blocks = set_word(blocks, b, s, ('H', rw[1], False, rw[3]))
            if c['keep']:
                if not live_gen(blocks, b, g) and blocks[b][0] != 0:
                    viols.append(('Drift', 'uncount through a stale entry %r lands on block %d (gen %d, heap %s, count %d)' % (
                        e, b, blocks[b][2], blocks[b][1], blocks[b][3])))
                blocks = add_cnt(blocks, b, -1, viols, 'uncount at the clear')
            s2 = rep(s2, BL, blocks)
            return [('%s: %s CAS clears o%d\'s suspect bit, uncount block %d (%s)' % (
                who, 'grain' if kind == 'g' else 'serial clear', oid, b,
                'es.c:289-291' if kind == 'g' else 'es.c:68-70'), s2, viols)]
        if cur == 'FREE':
            # the CAS on freed memory: it compares with whatever is there; we
            # take it as succeeding (the write into freed memory is the P1)
            if c['keep']:
                pass
            return [('%s: CAS on a freed block %d (writes into freed memory)' % (who, b), s2, viols)]
        # CAS failed
        if kind == 'g':
            s3 = rep(s2, HE, rep(s2[HE], p, (kind, fi, e, cur, d)))
            v2 = list(viols)
            if not (cur is not None and cur[0] == 'H' and cur[1] == oid) and live_gen(st[BL], b, g):
                v2.append(('P2@parclear', 'retry reads %r for entry %r' % (cur, e)))
            return [('%s: grain CAS failed, reads again (es.c:277-303)' % who, s3, v2)]
        li = tlist(s2, d)
        s2 = rep(s2, LS, rep(s2[LS], li, s2[LS][li] | {e}))
        return [('%s: serial clear CAS failed, entry re-stored (es.c:74-77)' % who, s2, viols)]

    def commit(self, st, fi):
        f = st[FR][fi]
        lists = st[LS]
        for (u, e) in f[4]:
            li = tlist(st, u)
            lists = rep(lists, li, lists[li] | {e})
        s2 = rep(st, LS, lists)
        s2 = rep(s2, FR, rep(st[FR], fi, (f[0], f[1], 'done', f[3], frozenset())))
        return ('T: commitLoop: %d outputs into the lists at their unpin depths (es.c:344-361, S.sml:1027)' % len(f[4]), s2, [])

    def delete(self, st, fi):
        c = self.c
        f = st[FR][fi]
        viols = []
        s2 = rep(st, FR, st[FR][:fi])
        lab = 'T: ES_deleteClearSet (es.c:364-376, S.sml:1028)'
        if c['route'] and fi not in st[RS]:
            setv = max(f[1], f[0] + 1)
            if st[FL] != setv:
                viols.append(('FloorLIFO', 'restore at depth %d finds floor %d, set %d' % (f[0], st[FL], setv)))
            s2 = rep(s2, FL, f[1])
            lab += '; floor %d -> %d (S.sml:1029)' % (st[FL], f[1])
        if fi in st[RS]:
            s2 = rep(s2, RS, st[RS] - {fi})
        return (lab, s2, viols)

    def exn(self, st):
        """An exception out of processLoop / commitLoop / deleteClearSet.
        simpleParFork re-raises it after the join (Result.result,
        S.sml:978-985), so no grain of it is still running; it leaves every
        nested maybeParClearSuspectsAtDepth: no commit, no delete, no restore
        (outputs and unprocessed entries are lost)."""
        c = self.c
        fr = st[FR]
        mode = c['exnmode']
        if mode == 'none':
            s2 = rep(rep(st, FR, ()), RS, frozenset())
            return ('T: (mutant exn) an exception leaves the parallel clear(s), floor stays %d' % st[FL], s2, [])
        viols = []
        top = fr[-1]
        if mode == 'always':
            # every call restores the floor it read, innermost first (rejected design)
            nf = fr[0][1]
            s2 = rep(rep(rep(st, FR, ()), RS, frozenset(x for x in st[RS] if isinstance(x, tuple))), FL, nf)
            return ('T: (variant exnr) an exception leaves the parallel clear(s); each restores, floor %d -> %d' % (
                st[FL], nf), s2, viols)
        # the handler (try-parclear-no-lgc-exn): the innermost call restores and re-raises
        # if its set is not out (before the take, or after the commit); the calls below
        # it are in their processLoop (set out): they re-raise and keep the floor
        assert all(f[2] == 'taken' for f in fr[:-1]), fr
        nf = st[FL]
        kept = [f[0] for f in fr[:-1]]
        if top[2] in ('set', 'done'):
            setv = max(top[1], top[0] + 1)
            if st[FL] != setv:
                viols.append(('FloorLIFO', 'handler restore at depth %d finds floor %d, set %d' % (top[0], st[FL], setv)))
            nf = top[1]
            what = 'innermost restores (set %s)' % ('not taken' if top[2] == 'set' else 'committed')
        else:
            kept.append(top[0])
            what = 'innermost keeps (set out)'
        rs = frozenset(x for x in st[RS] if isinstance(x, tuple)) | frozenset(('kept', d) for d in kept)
        s2 = rep(rep(rep(st, FR, ()), RS, rs), FL, nf)
        return ('T: (variant exnh) an exception leaves the parallel clear(s): %s, %d below keep; floor %d -> %d' % (
            what, len(fr) - 1, st[FL], nf), s2, viols)

    # ---- the join of T with E (T's last join; Scheduler.sml:833, hierarchical-heap.c merges)
    def join(self, st):
        blocks = tuple((1, 'J', bl[2], bl[3], bl[4]) if bl[0] == 1 else bl for bl in st[BL])
        allj = frozenset().union(*st[LS])
        lists = (frozenset(),) * 4 + (allj,)
        s2 = rep(rep(rep(st, BL, blocks), LS, lists), PH, 1)
        return ('T: joins E: heaps A, T, E merge into J at depth 1; lists merge (ES_move); T at depth 1', s2, [])

    # ---- local collection of T (HM_HHC_collectLocal), one atomic step
    def lgc(self, st):
        c = self.c
        if budget(st, 'lgc') <= 0:
            return []
        ph = st[PH]
        if ph == 0:
            if c['ccT']:
                return []   # minDepthWithoutCC: depth 2 is a CC target (hhc.c:175-198, :254)
            # C4: with E stolen at the fork at depth 1, T claims depth 2 only;
            # 'solo' (no E): T may claim depth 1 too
            minlocal, cur = (1 if c['solo'] else 2), 2
        else:
            if st[CJ]:
                return []
            minlocal, cur = 1, 1
        m = max(minlocal, st[FL])                       # hhc.c:255-257
        if m > cur:
            return []                                   # skipped (hhc.c:266-285)
        if ph == 0:
            scope_heaps = tuple(h for h in ('A', 'T') if HD[h] >= m)
            walked = tuple(LI[n] for n in ('T1', 'T2') if int(n[1]) >= m)   # hhc.c:677-680
        else:
            scope_heaps, walked = ('J',), (LI['J'],)
        lid = st[LQ] + 1
        blocks = st[BL]
        frm = [b for b, bl in enumerate(blocks) if bl[0] == 1 and bl[1] in scope_heaps]
        objs = []
        for b in frm:
            for s, w in enumerate(blocks[b][4]):
                if w is not None and w[0] == 'H':
                    objs.append((b, s, w))
        # fates
        choices = [[]]
        for (b, s, w) in objs:
            heap = blocks[b][1]
            oid = w[1]
            tp = truly_pinned(w, heap)
            if st[RE][oid]:
                opts = ['keep'] if tp else ['copy']     # hhc.c:1818-1824 / :1272-1305
            else:
                if tp:
                    opts = ['keep'] if c['G'] else ['keep', 'garbage']
                else:
                    opts = ['garbage']
            choices = [ch + [o] for ch in choices for o in opts]
        res = []
        for ch in choices:
            r = self.lgc_run(st, lid, frm, objs, ch, walked, m, cur, scope_heaps)
            if r is not None:
                res.append(r)
        return res

    def lgc_run(self, st, lid, frm, objs, ch, walked, m, cur, scope_heaps):
        viols = []
        blocks = st[BL]
        kept = set()
        retire = set()
        tosp = {}
        moved = {}
        for (b, s, w), fate in zip(objs, ch):
            heap = blocks[b][1]
            if fate == 'keep':
                kept.add(b)
            elif fate == 'copy':
                t = tosp.get(heap)
                if t is None or None not in blocks[t[0]][4]:
                    blocks, nb, ng = alloc_block(blocks, heap, self.S)
                    if blocks is None:
                        return ('BOUND: out of blocks', st, [('BOUND-blocks', 'no free block for a to-space chunk')])
                    t = (nb, ng)
                    tosp[heap] = t
                nb, ng = t
                ns = blocks[nb][4].index(None)
                blocks = set_word(blocks, nb, ns, ('H', w[1], w[2], 0))
                blocks = set_word(blocks, b, s, ('F', w[1], nb, ns, ng, lid, False))
                moved[w[1]] = (nb, ns)
                if w[3] > 0 and self.c['ebr']:
                    # a PIN_ANY object unpinned and relocated by markAndAdd:
                    # its chunk is retired to EBR, not freed (hhc.c:1272-1301, :738-741)
                    retire.add(b)
        # the suspects pass, hhc.c:677-693, copySuspect hhc.c:1192-1225
        lists = st[LS]
        for li in walked:
            newl = set()
            for e in sorted(lists[li]):
                b, s, g, oid = e
                bl = blocks[b]
                if bl[0] == 0:
                    viols.append(('P1@copySuspect', 'entry %r: block %d is free' % (e, b)))
                    continue
                if bl[2] != g:
                    viols.append(('P1@copySuspect', 'entry %r: block %d reused (gen %d)' % (e, b, bl[2])))
                w = bl[4][s]
                if w is not None and w[0] == 'F':
                    if w[5] != lid:
                        viols.append(('F1', 'entry %r follows a forwarding pointer of collection %d in collection %d' % (e, w[5], lid)))
                    if w[1] != oid:
                        viols.append(('P2@copySuspect', 'entry %r meets the forwarding pointer of o%d' % (e, w[1])))
                    ne = (w[2], w[3], w[4], w[1])
                    if self.c['keep']:
                        blocks = add_cnt(blocks, w[2], +1, viols, 'copySuspect count(new)')
                        blocks = add_cnt(blocks, b, -1, viols, 'copySuspect uncount(old)')
                    newl.add(ne)
                    continue
                if w is None or w[0] != 'H':
                    viols.append(('P2@copySuspect', 'entry %r: word %r' % (e, w)))
                    if self.c['keep']:
                        blocks = add_cnt(blocks, b, -1, viols, 'copySuspect drop')
                    continue
                if w[1] != oid:
                    viols.append(('P2@copySuspect', 'entry %r: the header of o%d' % (e, w[1])))
                pinned = w[3] > 0
                in_freed = (b in frm) and (b not in kept) and self.c['stop']
                if not pinned or in_freed:
                    if self.c['keep']:
                        blocks = add_cnt(blocks, b, -1, viols, 'copySuspect drop')
                    continue
                newl.add(e)
            lists = rep(lists, li, frozenset(newl))
        s_tmp = rep(rep(st, LS, lists), BL, blocks)
        # free the from-space (hhc.c:735-747); kept chunks back (hhc.c:794-805)
        for b in frm:
            if b in kept:
                continue
            if b in retire:
                bl = blocks[b]
                blocks = rep(blocks, b, (2, bl[1], bl[2], bl[3], bl[4]))
                s_tmp = rep(s_tmp, BL, blocks)
                continue
            if self.c['keep']:
                blocks2 = self.free_block(blocks, s_tmp, b, 'LGC', viols)
            else:
                blocks2 = self.free_block_nocount(blocks, s_tmp, b, 'LGC', viols)
            blocks = blocks2
            s_tmp = rep(s_tmp, BL, blocks)
        s2 = spend(rep(rep(rep(st, BL, blocks), LS, lists), LQ, lid), 'lgc')
        desc = ', '.join('o%d %s' % (w[1], f) for (b, s, w), f in zip(objs, ch))
        lab = 'T: local collection %d of depths %d..%d (floor %d): %s; frees %s' % (
            lid, m, cur, st[FL], desc or 'nothing', sorted(set(frm) - kept))
        return (lab, s2, viols)

    def free_block_nocount(self, st_blocks, st_for_entries, b, who, viols):
        bl = st_blocks[b]
        live = [e for e in all_entries(st_for_entries) if e[0] == b and e[2] == bl[2]]
        if live:
            viols.append(('FreeLive@' + who, 'block %d freed while entries point into it: %r' % (b, live)))
        return rep(st_blocks, b, (0, bl[2]))

    # ---- concurrent collection sweeps (cc.c:1027-1033 keep rule; :1071 frees)
    def cc_sweeps(self, st):
        c = self.c
        tg = set()
        if st[PH] == 0:
            if c['ccA']:
                tg.add('A')
            if c['ccE']:
                tg.add('E')
            if c['ccT']:
                tg.add('T')
        elif st[CJ]:
            tg.add('J')
        out = []
        for b, bl in enumerate(st[BL]):
            if bl[0] == 2:
                # EBR frees a retired chunk once no reader is in a read
                # (ebr.c:60-74 -> HM_freeChunkWithInfo, chunk.c:189)
                viols = []
                if c['keep']:
                    blocks = self.free_block(st[BL], st, b, 'EBR', viols)
                else:
                    blocks = self.free_block_nocount(st[BL], st, b, 'EBR', viols)
                out.append(('H: EBR frees retired block %d (count %d)' % (b, bl[3]), rep(st, BL, blocks), viols))
                continue
            if bl[0] != 1 or bl[1] not in tg:
                continue
            dead = True
            for w in bl[4]:
                if w is None or w[0] == 'F':
                    continue
                if st[RE][w[1]] or truly_pinned(w, bl[1]):
                    dead = False
                    break
            if not dead:
                continue
            if c['keep'] and bl[3] != 0:
                continue        # kept: cc.c:1030-1031
            viols = []
            if c['keep']:
                blocks = self.free_block(st[BL], st, b, 'CC', viols)
            else:
                blocks = self.free_block_nocount(st[BL], st, b, 'CC', viols)
            out.append(('H: CC sweep frees block %d (heap %s, count %d) (cc.c:1027-1033, :1071)' % (b, bl[1], bl[3]),
                        rep(st, BL, blocks), viols))
        return out

    # ---- invariants of a state
    def check_state(self, st):
        c = self.c
        viols = []
        ents = all_entries(st)
        if c['keep']:
            n = {}
            for e in ents:
                n[(e[0], e[2])] = n.get((e[0], e[2]), 0) + 1
            for b, bl in enumerate(st[BL]):
                if bl[0] == 0:
                    continue
                k = n.get((b, bl[2]), 0)
                if bl[3] < k:
                    viols.append(('CountLow', 'block %d: count %d < %d entries into it' % (b, bl[3], k)))
                elif bl[3] > k:
                    viols.append(('CountHigh', 'block %d: count %d > %d entries into it' % (b, bl[3], k)))
        for e in ents:
            b, s, g, oid = e
            if not live_gen(st[BL], b, g):
                viols.append(('Stale', 'entry %r: its chunk is freed or reused' % (e,)))
                break
            w = st[BL][b][4][s]
            if not (w is not None and w[0] == 'H' and w[1] == oid):
                viols.append(('Stale', 'entry %r: the word is %r' % (e, w)))
                break
        if c['route']:
            for i, f in enumerate(st[FR]):
                if f[2] in ('taken', 'done') and (f[3] or f[4] or any(h is not None and h[0] == 'g' and h[1] == i for h in st[HE])):
                    if st[FL] < f[0] + 1:
                        viols.append(('WindowFloor', 'clear set of depth %d out, floor %d' % (f[0], st[FL])))
                elif f[2] == 'needset':
                    viols.append(('WindowFloor', 'clear set of depth %d taken before the floor is raised' % f[0]))
            kept = [x[1] for x in st[RS] if isinstance(x, tuple) and x[0] == 'kept']
            for kd in kept:
                if st[FL] < kd + 1:
                    viols.append(('FloorKeptLow', 'a call at depth %d abandoned with its set out, floor %d' % (kd, st[FL])))
            if not st[FR] and st[FL] != c['floor0'] and not kept:
                viols.append(('FloorRestored', 'no clear in progress, floor %d (was %d)' % (st[FL], c['floor0'])))
        return viols

    def is_proper_end(self, st):
        return not st[FR] and st[SC] is None and st[HE] == (None, None)


# ------------------------------------------------------------------ presets
def mk_initial(cfg):
    """Blocks 0..NB-1, S slots each.  Objects:
      o0 in block 0 (heap A, depth 1), a suspect with an entry in T's list at
         depth 1 (written by T earlier, assign.c:208-210)
      o1, o2 in block 1 (heap T, depth 2), suspects with entries in T2
      o3 in block 2 (heap T), not a suspect
      further object ids are free for E's allocations
    T has just joined at depth 2 (Scheduler.sml:833) and will clear depth 2."""
    S = cfg['slots']
    NB = cfg['blocks']
    NO = cfg['objs']
    w = lambda oid, susp, pin=0: ('H', oid, susp, pin)
    blocks = [(0, 0)] * NB
    reach = [None] * NO
    def put(b, heap, words, cnt):
        ws = list(words) + [None] * (S - len(words))
        blocks[b] = (1, heap, 1, cnt if cfg['keep'] else 0, tuple(ws))
    lists = [set() for _ in LN]
    preset = cfg['preset_init']
    if preset == 'std':
        put(0, 'A', [w(0, True)], 1)
        put(1, 'T', [w(1, True), w(2, True)], 2)
        put(2, 'T', [w(3, False)], 0)
        for o in range(4):
            reach[o] = True
        lists[LI['T1']] = {(0, 0, 1, 0)}
        lists[LI['T2']] = {(1, 0, 1, 1), (1, 1, 1, 2)}
    elif preset == 'small':
        put(0, 'T', [w(0, True), w(1, True)], 2)
        reach[0] = reach[1] = True
        lists[LI['T2']] = {(0, 0, 1, 0), (0, 1, 1, 1)}
    elif preset == 'pinned':
        # o1 was read by E earlier: PIN_ANY at 1, its entry in E's list at 1
        put(0, 'A', [w(0, True)], 1)
        put(1, 'T', [w(1, True, 1), w(2, True)], 2)
        for o in range(3):
            reach[o] = True
        lists[LI['T1']] = {(0, 0, 1, 0)}
        lists[LI['T2']] = {(1, 1, 1, 2)}
        lists[LI['E1']] = {(1, 0, 1, 1)}
    elif preset == 'solo':
        # o0 in the ancestor heap, not yet a suspect; o1, o2 suspects of T's heap
        put(0, 'A', [w(0, False)], 0)
        put(1, 'T', [w(1, True), w(2, True)], 2)
        for o in range(3):
            reach[o] = True
        lists[LI['T2']] = {(1, 0, 1, 1), (1, 1, 1, 2)}
    else:
        raise SystemExit('unknown init ' + preset)
    lists = tuple(frozenset(x) for x in lists)
    bud = tuple(cfg['bud'].get(n, 0) for n in BUDN)
    return (0, tuple(blocks), tuple(reach), lists, (), None, (None, None),
            cfg['floor0'], False, bud, 0, frozenset())


BASECFG = dict(slots=2, blocks=5, objs=4, floor0=1, route=False, keep=True, stop=True, ebr=True,
               solo=False, wbepin=2,
               G=True, setafter=False, early=False, exn=False, exnmode='none', exnset=False, addwin=False, nestpar=False,
               ccA=False, ccE=False, ccT=False, ccJ=False, wbe=False, walk=False, fix='none', preset_init='std', bud={})

PRESETS = {
    # the window: T's parallel clear at depth 2, T's collections, a thief
    'window': dict(preset_init='std', bud=dict(lgc=2, pclear=1, sclear=0, drop=1)),
    # the window with T's collection, then block reuse by E and a CC of E's
    # heap: does an uncount through a stale entry make another chunk's count
    # zero while an entry still points into it?
    'drift': dict(preset_init='small', blocks=4, objs=4, ccE=True,
                  bud=dict(lgc=1, pclear=1, ealloc=1, eadd=1, drop=1)),
    # drift on T's own heap: a second collection reuses the freed block
    'drift2': dict(preset_init='small', blocks=4, objs=2,
                   bud=dict(lgc=2, pclear=1, drop=0)),
    # pinned entries, the not-ready path, shallower lists, the last join,
    # the clear at depth 1, collections before and after
    'pinned': dict(preset_init='pinned', blocks=5, objs=3, ccA=True,
                   bud=dict(lgc=2, pclear=2, sclear=1, drop=2, eread=1)),
    # adds, E's read, wbe (assign.c:217), CC of the ancestor, both clears, the join
    'mixed': dict(preset_init='std', blocks=5, objs=4, ccA=True, wbe=True,
                  bud=dict(lgc=2, pclear=2, sclear=1, drop=1, tadd=1, eread=1, wbe=1)),
    # a CC of T's depth-2 heap during the window (the LGC is then off by minNoCC)
    'ccd': dict(preset_init='std', blocks=5, objs=4, ccT=True,
                bud=dict(lgc=1, pclear=1, sclear=1, drop=2, eread=1)),
    # after the join: a CC of the joined heap, collections, the clear at depth 1
    'ccj': dict(preset_init='small', blocks=4, objs=2, ccJ=True,
                bud=dict(lgc=2, pclear=2, drop=2, ccj=1)),
    # no E (T's fork at depth 1 not stolen, so T may collect depth 1 too): an
    # entry at depth 2 above its object at depth 1, pinned at 1 by an earlier
    # read (assign.c:217 non-managing branch); its grain output can be copied
    # before the commit if the floor comes down early
    'solo': dict(preset_init='solo', blocks=5, objs=3, solo=True, wbe=True, wbepin=1,
                 bud=dict(lgc=2, pclear=1, sclear=1, drop=1, wbe=1)),
    # WALK-NOTES.md: solo with the walk in place of assign.c:217 (wbe off)
    'solo-walk': dict(preset_init='solo', blocks=5, objs=3, solo=True, wbe=False, walk=True,
                      bud=dict(lgc=2, pclear=1, sclear=1, drop=1, walk=1, walkpin=1)),
    # the same with E present (T's fork at depth 1 stolen: T cannot collect depth 1)
    'e-walk': dict(preset_init='solo', blocks=8, objs=3, solo=False, wbe=False, walk=True,
                   bud=dict(lgc=2, pclear=1, sclear=1, drop=1, walk=1, walkpin=1, eread=1)),
    # solo with neither source
    'solo-none': dict(preset_init='solo', blocks=5, objs=3, solo=True, wbe=False, walk=False,
                      bud=dict(lgc=2, pclear=1, sclear=1, drop=1)),
    # nesting: the processLoop join clears depth d again, serial or parallel
    'nest': dict(preset_init='small', blocks=4, objs=2, nestpar=True, addwin=True,
                 bud=dict(lgc=2, pclear=2, sclear=1, nest=2, tadd=1, drop=1)),
}

VARIANTS = {
    'base': dict(keep=False, route=False),       # before PR 278 (no counts)
    'main': dict(keep=True, route=False),        # upstream main 8fc581924 (PR 278)
    'route': dict(keep=True, route=True),        # main + a4e8dce65
    'route-nokeep': dict(keep=False, route=True),  # the route without PR 278
    'route-setafter': dict(keep=True, route=True, setafter=True),
    'route-early': dict(keep=True, route=True, early=True),
    'route-exn': dict(keep=True, route=True, exn=True),
    # the handler of try-parclear-no-lgc-exn: restore iff the innermost call's set is not out
    'route-exnh': dict(keep=True, route=True, exn=True, exnmode='handler', exnset=True),
    # restore whatever the phase (rejected)
    'route-exnr': dict(keep=True, route=True, exn=True, exnmode='always', exnset=True),
    'route-noG': dict(keep=True, route=True, G=False),
    'route-nostop': dict(keep=True, route=True, stop=False),
}


def digest(st):
    return hashlib.blake2b(marshal.dumps(st, 2), digest_size=12).digest()


def run(cfg, cap, show, quiet=False):
    m = Model(cfg)
    s0 = mk_initial(cfg)
    d0 = digest(s0)
    parent = {d0: None}
    states = {d0: s0} if show else None
    frontier = [s0]
    first = {}
    depth = 0
    trans = 0
    deadlocks = 0
    t0 = time.time()

    def record(name, detail, path_d, label):
        if name not in first:
            first[name] = (detail, path_d, label)

    for v in m.check_state(s0):
        record(v[0], v[1], d0, None)
    capped = False
    while frontier:
        nxt = []
        for st in frontier:
            dst = digest(st)
            succs = m.succ(st)
            if not succs and not m.is_proper_end(st):
                deadlocks += 1
                record('Deadlock', 'no step from a state with work in progress', dst, None)
            for lab, s2, viols in succs:
                trans += 1
                for v in viols:
                    record(v[0], v[1], dst, lab)
                d2 = digest(s2)
                if d2 in parent:
                    continue
                parent[d2] = (dst, lab)
                for v in m.check_state(s2):
                    record(v[0], v[1], d2, None)
                nxt.append(s2)
                if len(parent) >= cap:
                    capped = True
                    break
            if capped:
                break
        if capped:
            break
        frontier = nxt
        depth += 1
    dt = time.time() - t0

    def trace(dd):
        labs = []
        while parent[dd] is not None:
            pd, lab = parent[dd]
            labs.append(lab)
            dd = pd
        return list(reversed(labs))

    res = dict(states=len(parent), trans=trans, depth=depth, capped=capped, secs=dt,
               deadlocks=deadlocks, viol={})
    for name, (detail, pd, lab) in sorted(first.items()):
        tr = trace(pd)
        if lab is not None:
            tr = tr + [lab]
        res['viol'][name] = (detail, tr)
    return res


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--preset', default='window', choices=sorted(PRESETS))
    ap.add_argument('--variant', default='route', choices=sorted(VARIANTS))
    ap.add_argument('--cap', type=int, default=8000000)
    ap.add_argument('--brief', action='store_true', help='no traces')
    ap.add_argument('--fix', default='none', choices=['none', 'a', 'b1', 'b2'],
                    help='FIX-NOTES.md: a = walk entry at min(u, object depth); b1/b2 = the grain compares with the object depth')
    a = ap.parse_args()
    cfg = dict(BASECFG)
    cfg.update(PRESETS[a.preset])
    cfg['bud'] = dict(PRESETS[a.preset]['bud'])
    cfg.update(VARIANTS[a.variant])
    cfg['fix'] = a.fix
    r = run(cfg, a.cap, False)
    print('== preset %s, variant %s, fix %s: %d states, %d transitions, depth %d, %.1f s%s' % (
        a.preset, a.variant, a.fix, r['states'], r['trans'], r['depth'], r['secs'],
        ', CAPPED (not exhaustive)' if r['capped'] else ', exhaustive'))
    print('   config: ' + ', '.join('%s=%s' % (k, cfg[k]) for k in sorted(cfg) if k != 'bud'))
    print('   budgets: ' + ', '.join('%s=%d' % (k, v) for k, v in sorted(cfg['bud'].items())))
    if not r['viol']:
        print('   every property holds')
    for name, (detail, tr) in sorted(r['viol'].items()):
        print('-- FAILS %s (%d steps): %s' % (name, len(tr), detail))
        if not a.brief:
            for i, lab in enumerate(tr, 1):
                print('     %2d. %s' % (i, lab))
    sys.stdout.flush()


if __name__ == '__main__':
    main()
