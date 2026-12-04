#!/usr/bin/env python3
"""check.py: explicit-state cross-check of rocq/Protocol.v (same steps, bounded).

The entangled read (assign.c Assignable_readBarrier, decheck.c manage_entangled / make_entangled,
pin.c pinObjectInfo, entanglement-suspects.c ES_add) against the owner's local collection
(hierarchical-heap-collection.c HM_HHC_collectLocal), sequentially consistent, one object o.
Addresses 0..A-1; an address is a chunk with one object (Protocol.v: chunk n, slot 0).

Bounds: A addresses, the reader's counter at most CMAX (CMAX/2 windows).  Everything else is
unbounded in the Rocq model; here it is finite because addresses are reused.

  python3 check.py            both variants, prints state counts, the property and the invariant
Property (Protocol.v A1_add / A1_pin): when the reader is about to add (RAdd p), p is o's current
copy, its chunk is live and the word there is o's header, pinned; when its pin CAS succeeds, it is
on o's current copy.  Expected: holds with PR 52 (fix), fails on main (two runs printed).
"""
import sys
from collections import deque

A = int(sys.argv[1]) if len(sys.argv) > 1 else 3
CMAX = int(sys.argv[2]) if len(sys.argv) > 2 else 6

NONE = ('N',)
def hdr(b, pin): return ('O', b, pin)
def fwd(n): return ('F', n)
def is_fwd(w): return w[0] == 'F'
def is_hdr(w): return w[0] == 'O'
def pinned(w): return w[0] == 'O' and w[2] is not None
def unpinned_hdr(w): return w[0] == 'O' and w[2] is None
def mark(w): return ('O', True, w[2]) if w[0] == 'O' else w
def pinw(w): return ('O', w[1], 1) if w[0] == 'O' else w

# state fields
F = ['live', 'wd', 'fs', 'kept', 'rch', 'ret', 'fld', 'root', 'rem', 'cnt', 'rp', 'gp', 'cur', 'rpost']
IX = {f: i for i, f in enumerate(F)}

def upd(s, **kw):
    l = list(s)
    for k, v in kw.items():
        l[IX[k]] = v
    return tuple(l)
def g(s, f): return s[IX[f]]
def tset(t, i, v):
    l = list(t); l[i] = v; return tuple(l)

def regs(rp):
    k = rp[0]
    if k in ('RLoaded', 'RHdr', 'RFwd', 'RPin', 'RRem', 'RTest', 'RAdd'):
        return [rp[1]]
    if k == 'RRacy':
        return [rp[1], rp[2]]
    if k == 'RCas':
        return [rp[1]]
    return []

def steps(s, fix):
    """All successors of s, with a label."""
    out = []
    live, wd, fs, kept, rch, ret = (g(s, f) for f in ['live', 'wd', 'fs', 'kept', 'rch', 'ret'])
    fld, root, rem, cnt, rp, gp, cur, rpost = (g(s, f) for f in ['fld', 'root', 'rem', 'cnt', 'rp', 'gp', 'cur', 'rpost'])
    k = rp[0]
    # ---- reader
    if k == 'RIdle' and (not fix or cnt + 1 <= CMAX):
        out.append(('enter', upd(s, cnt=cnt + 1 if fix else cnt, rp=('REnter',), rpost=(gp[0] != 'GIdle'))))
    elif k == 'REnter':
        if fld is None:
            out.append(('load-dummy', upd(s, rp=('RLeave',))))
        else:
            out.append(('load', upd(s, rp=('RLoaded', fld))))
    elif k == 'RLoaded':
        out.append(('decheck', upd(s, rp=('RHdr', rp[1]))))
    elif k == 'RHdr':
        p = rp[1]
        out.append(('hdr', upd(s, rp=('RTest', p) if pinned(wd[p]) else ('RRacy', p, p))))
    elif k == 'RRacy':
        p0, p = rp[1], rp[2]
        w = wd[p]
        if is_fwd(w):
            out.append(('racy-follow', upd(s, rp=('RRacy', p0, w[1]))))
        elif pinned(w):
            out.append(('racy-pinned', upd(s, rp=('RFwd', p0))))
        else:
            out.append(('racy-pin', upd(s, rp=('RPin', p0))))
    elif k == 'RFwd':
        p = rp[1]; w = wd[p]
        out.append(('fwd', upd(s, rp=('RFwd', w[1]) if is_fwd(w) else ('RTest', p))))
    elif k == 'RPin':
        p = rp[1]; w = wd[p]
        if is_fwd(w):
            out.append(('pin-follow', upd(s, rp=('RPin', w[1]))))
        elif pinned(w):
            out.append(('pin-already', upd(s, rp=('RTest', p))))
        else:
            out.append(('pin-read', upd(s, rp=('RCas', p, w))))
    elif k == 'RCas':
        p, h = rp[1], rp[2]
        if wd[p] == h:
            out.append(('pin-cas', upd(s, wd=tset(wd, p, pinw(h)), rp=('RRem', p))))
        else:
            out.append(('pin-cas-fail', upd(s, rp=('RPin', p))))
    elif k == 'RRem':
        out.append(('remember', upd(s, rem=rem | {rp[1]}, rp=('RTest', rp[1]))))
    elif k == 'RTest':
        p = rp[1]; w = wd[p]
        out.append(('test', upd(s, rp=('RLeave',) if (is_hdr(w) and w[1]) else ('RAdd', p))))
    elif k == 'RAdd':
        p = rp[1]
        out.append(('add', upd(s, wd=tset(wd, p, mark(wd[p])), rp=('RLeave',))))
    elif k == 'RLeave':
        out.append(('leave', upd(s, cnt=cnt + 1 if fix else cnt, rp=('RIdle',), rpost=False,
                                 ret=tuple(2 if r == 1 else r for r in ret))))
    # ---- owner, between collections
    gk = gp[0]
    if gk == 'GIdle':
        if fld is not None:
            out.append(('own-clear', upd(s, fld=None)))
        if fld != root:
            out.append(('own-store', upd(s, fld=root)))
        if root is not None:
            out.append(('own-drop', upd(s, root=None)))
        fs2 = tuple(live[c] and ret[c] == 0 for c in range(A))
        z = tuple(False for _ in range(A))
        ngp = ('GWait', cnt) if (fix and cnt % 2 == 1) else ('GWalk',)
        out.append(('gc-begin', upd(s, fs=fs2, kept=z, rch=z, gp=ngp)))
    elif gk == 'GWait':
        if cnt != gp[1]:
            out.append(('gc-wait-done', upd(s, gp=('GWalk',))))
    elif gk == 'GWalk':
        kept2 = tuple(kept[c] or (fs[c] and any(y == c and pinned(wd[y]) for y in rem)) for c in range(A))
        out.append(('gc-walk', upd(s, kept=kept2, gp=('GTrace',))))
    elif gk == 'GTrace':
        if fld is not None and fs[fld]:
            p = fld; w = wd[p]
            if is_fwd(w):
                out.append(('gc-trace-fwd', upd(s, gp=('GStoreFld', w[1]))))
            elif pinned(w):
                out.append(('gc-trace-pinned', upd(s, kept=tset(kept, p, True), gp=('GRoots',))))
            elif unpinned_hdr(w):
                out.append(('gc-trace-read', upd(s, gp=('GCCopy', p, w))))
            else:
                out.append(('gc-trace-skip', upd(s, gp=('GRoots',))))
        else:
            out.append(('gc-trace-skip', upd(s, gp=('GRoots',))))
    elif gk == 'GCCopy':
        p, h = gp[1], gp[2]
        for q in range(A):
            if not live[q]:
                out.append(('gc-ccopy', upd(s, live=tset(live, q, True), wd=tset(wd, q, h), fs=tset(fs, q, False),
                                            kept=tset(kept, q, False), rch=tset(rch, q, False), ret=tset(ret, q, 0),
                                            gp=('GCCas', p, h, q))))
    elif gk == 'GCCas':
        p, h, q = gp[1], gp[2], gp[3]
        if wd[p] == h:
            out.append(('gc-ccas', upd(s, wd=tset(wd, p, fwd(q)), rch=tset(rch, p, True), cur=q, gp=('GStoreFld', q))))
        else:
            out.append(('gc-ccas-fail', upd(s, wd=tset(wd, q, NONE), kept=tset(kept, p, True), gp=('GRoots',))))
    elif gk == 'GStoreFld':
        out.append(('gc-storefld', upd(s, fld=gp[1], gp=('GRoots',))))
    elif gk == 'GRoots':
        if root is not None and fs[root]:
            p = root; w = wd[p]
            if is_fwd(w):
                out.append(('gc-root-fwd', upd(s, root=w[1], gp=('GFree',))))
            elif unpinned_hdr(w):
                out.append(('gc-root-read', upd(s, gp=('GRRel', p))))
            else:
                out.append(('gc-root-skip', upd(s, gp=('GFree',))))
        else:
            out.append(('gc-root-skip', upd(s, gp=('GFree',))))
    elif gk == 'GRRel':
        p = gp[1]; w = wd[p]
        if unpinned_hdr(w):
            out.append(('gc-rrel-read', upd(s, gp=('GRCopy', p, w))))
        else:
            out.append(('gc-rrel-norelocate', upd(s, gp=('GFree',))))
    elif gk == 'GRCopy':
        p, h = gp[1], gp[2]
        for q in range(A):
            if not live[q]:
                out.append(('gc-rcopy', upd(s, live=tset(live, q, True), wd=tset(wd, q, h), fs=tset(fs, q, False),
                                            kept=tset(kept, q, False), rch=tset(rch, q, False), ret=tset(ret, q, 0),
                                            gp=('GRStore', p, q))))
    elif gk == 'GRStore':
        p, q = gp[1], gp[2]
        out.append(('gc-rstore', upd(s, wd=tset(wd, p, fwd(q)), cur=q, root=q, gp=('GFree',))))
    elif gk == 'GFree':
        live2, wd2, ret2 = list(live), list(wd), list(ret)
        for c in range(A):
            if fs[c] and not kept[c]:
                if rch[c]:
                    ret2[c] = 2 if rp[0] == 'RIdle' else 1
                else:
                    live2[c] = False; wd2[c] = NONE
        z = tuple(False for _ in range(A))
        out.append(('gc-free', upd(s, live=tuple(live2), wd=tuple(wd2), ret=tuple(ret2), fs=z, kept=z, rch=z,
                                   gp=('GIdle',), rpost=False)))
    # ---- EBR frees a retired chunk once the reader has been idle since the retire
    for c in range(A):
        if ret[c] == 2:
            out.append(('ebr-free', upd(s, live=tset(live, c, False), wd=tset(wd, c, NONE), ret=tset(ret, c, 0))))
    return out

def prop(s):
    """None if the property holds in s, else a description."""
    rp, wd, live, cur = g(s, 'rp'), g(s, 'wd'), g(s, 'live'), g(s, 'cur')
    if rp[0] == 'RAdd':
        p = rp[1]
        if not (p == cur and live[p] and pinned(wd[p])):
            return 'add at %d: word %s, live %s, cur %d' % (p, wd[p], live[p], cur)
    if rp[0] == 'RCas':
        p, h = rp[1], rp[2]
        if wd[p] == h and not (p == cur and live[p]):
            return 'pin CAS enabled at %d: live %s, cur %d' % (p, live[p], cur)
    return None

def inits():
    z = tuple(False for _ in range(A))
    for root in (0, None):
        for fld in (0, None):
            live = tset(z, 0, True)
            wd = tuple([hdr(False, None)] + [NONE] * (A - 1))
            yield (live, wd, z, z, z, tuple(0 for _ in range(A)), fld, root, frozenset(), 0,
                   ('RIdle',), ('GIdle',), 0, False)

def explore(fix):
    seen = {}
    dq = deque()
    for s in inits():
        seen[s] = None; dq.append(s)
    bad = None
    while dq:
        s = dq.popleft()
        e = prop(s)
        if e and bad is None:
            bad = (s, e)
        for lab, t in steps(s, fix):
            if t not in seen:
                seen[t] = (s, lab); dq.append(t)
    return seen, bad

def trace(seen, s):
    out = []
    while seen[s] is not None:
        p, lab = seen[s]; out.append(lab); s = p
    return list(reversed(out))

if __name__ == '__main__':
    for fix in (True, False):
        seen, bad = explore(fix)
        name = 'fix (PR 52)' if fix else 'main'
        print('%-12s A=%d CMAX=%d: %d states; property %s' % (name, A, CMAX, len(seen), 'HOLDS' if bad is None else 'FAILS'))
        if bad:
            print('  first violation:', bad[1])
            print('  run:', ' '.join(trace(seen, bad[0])))
        if not fix:
            # issue 287's shape: an add on a freed chunk; and an add on a forwarded copy
            for want, pred in (('add on a forwarding pointer', lambda s: g(s, 'rp')[0] == 'RAdd' and is_fwd(g(s, 'wd')[g(s, 'rp')[1]])),
                               ('add on a freed chunk', lambda s: g(s, 'rp')[0] == 'RAdd' and not g(s, 'live')[g(s, 'rp')[1]])):
                cands = [s for s in seen if pred(s)]
                if cands:
                    s = min(cands, key=lambda s: len(trace(seen, s)))
                    print('  %s: %s' % (want, ' '.join(trace(seen, s))))
                else:
                    print('  %s: none' % want)

# ---------------------------------------------------------------------------------------------
# The invariant of rocq/Protocol.v (Inv), clause by clause, checked on every reachable state of
# the fix variant (python3 check.py A CMAX inv).
def inv(s):
    live, wd, fs, kept, rch, ret = (g(s, f) for f in ['live', 'wd', 'fs', 'kept', 'rch', 'ret'])
    fld, root, rem, cnt, rp, gp, cur, rpost = (g(s, f) for f in ['fld', 'root', 'rem', 'cnt', 'rp', 'gp', 'cur', 'rpost'])
    gk = gp[0]
    bad = []
    def chk(name, c):
        if not c: bad.append(name)
    after_cas = gk in ('GStoreFld', 'GRoots', 'GRRel', 'GRCopy', 'GRStore', 'GFree')
    traced = gk in ('GRoots', 'GRRel', 'GRCopy', 'GRStore', 'GFree')
    walked = gk in ('GTrace', 'GCCopy', 'GCCas', 'GStoreFld') or traced
    def inflight(y):
        return (gk == 'GCCas' and gp[3] == y) or (gk == 'GRStore' and gp[2] == y)
    chk('I0', (cnt % 2 == 1) == (rp[0] != 'RIdle'))
    for y in range(A):
        if is_hdr(wd[y]):
            chk('I1', (y == cur and live[y]) or inflight(y))
        if not live[y]:
            chk('I9', ret[y] == 0 and not fs[y] and not kept[y] and not rch[y])
        if kept[y] or rch[y]:
            chk('I13', fs[y])
        if fs[y]:
            chk('I13b', live[y])
        if kept[y]:
            chk('I7', pinned(wd[y]))
        if ret[y] != 0:
            chk('I8', live[y] and not fs[y] and ret[y] in (1, 2) and is_fwd(wd[y]))
        if ret[y] == 1:
            chk('I8b', rp[0] != 'RIdle')
        if pinned(wd[y]):
            chk('I6', y in rem or rp == ('RRem', y))
            if walked and fs[y]:
                chk('I6b', kept[y] or (fld == y and gk in ('GTrace', 'GCCopy', 'GCCas')))
    chk('I1b', (not live[cur]) or is_hdr(wd[cur]))
    chk('I1c', ret[cur] == 0 and not rch[cur])
    if gk in ('GCCopy', 'GCCas'):
        p, h = gp[1], gp[2]
        chk('I2a', p == cur and live[p] and fs[p] and not kept[p] and fld == p and unpinned_hdr(h)
            and (wd[p] == h or pinned(wd[p])))
        if gk == 'GCCas':
            q = gp[3]
            chk('I2b', q != p and live[q] and not fs[q] and wd[q] == h and ret[q] == 0 and not rch[q])
    if gk in ('GRRel', 'GRCopy', 'GRStore'):
        p = gp[1]
        chk('I2c', p == cur and root == p and live[p] and fs[p] and not kept[p] and unpinned_hdr(wd[p]))
        if gk == 'GRCopy':
            chk('I2d', wd[p] == gp[2])
        if gk == 'GRStore':
            q = gp[2]
            chk('I2e', q != p and live[q] and not fs[q] and is_hdr(wd[q]) and ret[q] == 0 and not rch[q])
    if gk == 'GStoreFld':
        q = gp[1]
        chk('I2f', q == cur and live[q] and not fs[q] and fld is not None and wd[fld] == fwd(q)
            and live[fld] and fs[fld] and rch[fld] and not kept[fld])
    chk('I3', fld is None or (fld == cur and live[cur]) or (gk == 'GStoreFld' and gp[1] == cur))
    chk('I4', root is None or (root == cur and live[cur]) or
        (gk in ('GStoreFld', 'GRoots') and wd[root] == fwd(cur) and live[root] and fs[root] and rch[root] and not kept[root]
         and not fs[cur] and live[cur]))
    if traced:
        chk('I5', fld is None or (not fs[fld]) or kept[fld])
    if gk == 'GFree':
        chk('I5r', root is None or (not fs[root]) or kept[root])
    if gk == 'GIdle':
        chk('I10a', not rpost)
    elif gk == 'GWait':
        seen = gp[1]
        chk('I10b', seen % 2 == 1 and seen <= cnt and (cnt != seen or not rpost) and (cnt == seen or rpost or rp[0] == 'RIdle'))
    else:
        chk('I10c', rpost or rp[0] == 'RIdle')
    for y in regs(rp):
        chk('I11a', live[y] and (y == cur or (wd[y] == fwd(cur) and live[cur] and
                                              (ret[y] == 1 or (after_cas and fs[y] and rch[y] and not kept[y] and not fs[cur])))))
        if rpost:
            if gk in ('GWait', 'GWalk', 'GTrace'):
                chk('I11b', y == cur and fld == cur)
            elif gk in ('GCCopy', 'GCCas'):
                chk('I11c', y == cur)
            elif gk == 'GStoreFld':
                chk('I11d', y == cur or fld == y)
            elif traced:
                chk('I11e', y != cur or (not fs[cur]) or kept[cur])
    if rp[0] in ('RRem', 'RTest', 'RAdd'):
        y = rp[1]
        chk('I12a', y == cur and live[y] and pinned(wd[y]))
    if rp[0] == 'RCas':
        y, h = rp[1], rp[2]
        chk('I12b', unpinned_hdr(h) and (wd[y] != h or y == cur))
    if rp[0] == 'RFwd':
        chk('I12c', live[cur] and pinned(wd[cur]))
    if rp[0] == 'RAdd':
        chk('I12d', not (is_hdr(wd[rp[1]]) and wd[rp[1]][1]))
    if rp[0] == 'RHdr' or rp[0] == 'RLoaded' or rp[0] == 'RPin' or rp[0] == 'RRacy':
        pass
    return bad

if __name__ == '__main__' and len(sys.argv) > 3 and sys.argv[3] == 'inv':
    seen, bad = explore(True)
    from collections import Counter
    cnt = Counter()
    ex = {}
    for s in seen:
        for b in inv(s):
            cnt[b] += 1
            ex.setdefault(b, s)
    print('invariant on %d fix states: %s' % (len(seen), 'OK' if not cnt else dict(cnt)))
    for b, s in ex.items():
        print(b, s, '\n   run:', ' '.join(trace(seen, s)))
