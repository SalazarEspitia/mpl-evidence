#!/usr/bin/env python3
"""Bounded exhaustive checker: barriers, pins, suspects and local collections on a
fork-join heap tree, with the special cases of MPL main (ad125186b) as flags.

Heaps are paths (tuples of 0/1); () is the root heap (MPL depth 0); the boot makes
the single child (0,) (MPL depth 1, the main task); a fork of leaf t makes t+(0,)
and t+(1,).  Objects have one pointer field.  A local collection of leaf t may move
or free every object of heap t that is not pinned below its depth; the checker asks
in every reachable state whether such an object is held by another task or pointed
to from another heap ("violation").  See README.md for the table of flags against
code lines.

A trimmed copy (2026-12-04) of the checker made for a later study of the pin rules:
the scenarios of ENT-NOTES.md (hole1, hole2) and the counterexample to fix 2 as first
stated (fix2), with main's rules only.  Left out of the copy: that study's other
scenarios and its unified write rule.  Added: the column fix-lb-walk.
"""
import sys, itertools, collections

DOWN, ANY = 1, 2

class Cfg:
    def __init__(s, name, d0skip, pin0ret, lastnoop, downgrade, d0collect=False):
        s.name=name; s.d0skip=d0skip; s.pin0ret=pin0ret; s.lastnoop=lastnoop
        s.downgrade=downgrade; s.d0collect=d0collect

CFGS = {c.name: c for c in [
    Cfg('main',        1,1,1,'main'),
    Cfg('fix-lb',      1,1,0,'main'),     # ENT fix 1 only
    Cfg('fix-lb-pk',   1,1,0,'keep'),     # ENT fixes 1 and 2 (fix 2 as ENT-NOTES first stated it)
    Cfg('fix-lb-walk', 1,1,0,'walk'),     # ENT fix 1 and fix 2 revised (a walk at the lower depth)
    Cfg('all-keep',    0,0,0,'keep', d0collect=True),   # main's structure, every special case off, fix 2 as stated
    Cfg('all-fixes',   0,0,0,'walk', d0collect=True),   # the same with fix 2 revised (a walk at the lower depth)
]}

def prefix(p, q): return q[:len(p)] == p
def cpl(p, q):
    n = 0
    for a, b in zip(p, q):
        if a != b: break
        n += 1
    return n

# object: (hp, mut, f, pin, su, lst)   pin = None | (kind, u)   lst = None | path
HP, MUT, F, PIN, SU, LST = range(6)

class St:
    __slots__ = ('tasks', 'objs', 'roots', 'booted', 'forks')
    def __init__(s, tasks, objs, roots, booted, forks):
        s.tasks=tasks; s.objs=objs; s.roots=roots; s.booted=booted; s.forks=forks
    def key(s):
        return (s.tasks, s.objs, tuple(sorted(s.roots.items())), s.booted, s.forks)
    def copy(s):
        return St(s.tasks, s.objs, dict(s.roots), s.booted, s.forks)

def init():
    return St(frozenset([()]), (), {(): frozenset()}, False, 0)

def leaves(st):
    return [t for t in st.tasks if not any(t != v and prefix(t, v) for v in st.tasks)]

def setobj(st, i, **kw):
    o = list(st.objs[i])
    for k, v in kw.items(): o[{'hp':HP,'mut':MUT,'f':F,'pin':PIN,'su':SU,'lst':LST}[k]] = v
    st.objs = st.objs[:i] + (tuple(o),) + st.objs[i+1:]

def anc(t, u): return t[:u]

def pin(cfg, st, i, u, k):
    o = st.objs[i]
    if o[PIN] is None:
        setobj(st, i, pin=(k, u)); return
    ok, ou = o[PIN]
    nu = min(ou, u)
    if cfg.downgrade == 'main':
        nk = k if nu < ou else max(k, ok)          # pin.c:103
    else:
        nk = max(k, ok)
    setobj(st, i, pin=(nk, nu))

def pin_down(cfg, st, t, i, u):
    """A PIN_DOWN request.  'walk': on a PIN_ANY object whose depth it would lower, it is a
    PIN_ANY request at the lower depth (the closure is walked again)."""
    o = st.objs[i]
    if cfg.downgrade == 'walk' and o[PIN] is not None and o[PIN][0] == ANY and u < o[PIN][1]:
        walk(cfg, st, t, i, u)
    else:
        pin(cfg, st, i, u, DOWN)

def es_add(st, i, lst):
    o = st.objs[i]
    if o[MUT] and not o[SU]:
        setobj(st, i, su=True, lst=lst)

def is_any_le(o, u): return o[PIN] is not None and o[PIN][0] == ANY and o[PIN][1] <= u

def walk(cfg, st, t, i, u):                         # make_entangled, decheck.c:384-458
    o = st.objs[i]
    if not is_any_le(o, u):
        if o[MUT]:
            pin(cfg, st, i, u, ANY)
        else:
            d = u if o[PIN] is None else min(u, o[PIN][1])     # :420
            if o[F] is not None: walk(cfg, st, t, o[F], d)
            pin(cfg, st, i, u, ANY)
    es_add(st, i, anc(t, u))                        # :448-452

def manage(cfg, st, t, i, u):                       # manage_entangled, decheck.c:461-534
    o = st.objs[i]
    if cfg.pin0ret and o[PIN] is not None and o[PIN][1] == 0:   # :494-497
        return
    if is_any_le(o, u):
        es_add(st, i, anc(t, u))                    # :515-519
    else:
        nu = u if o[PIN] is None else min(o[PIN][1], u)         # :500
        walk(cfg, st, t, i, nu)

def read(cfg, st, t, h):
    o = st.objs[h]; y = o[F]
    if y is None: return None
    st = st.copy()
    fires = o[MUT] and o[SU] and not (cfg.d0skip and len(o[HP]) == 0)   # assign.c:47
    if fires:
        yo = st.objs[y]
        if not prefix(yo[HP], t):                   # decheck fails: entangled
            manage(cfg, st, t, y, cpl(t, yo[HP]))
    st.roots[t] = st.roots[t] | {y}
    return st

def write(cfg, st, t, h, c):
    st = st.copy()
    ho, co = st.objs[h], st.objs[c]
    a, b = ho[HP], co[HP]
    if a != b:                                    # assign.c:168
        src_de = len(b) <= 1 or prefix(b, t)        # :94, :174
        if src_de:
            dst_de = len(a) <= 1 or prefix(a, t)    # :176
            if dst_de:
                if not len(a) > len(b):             # :182 (down pointer)
                    pin_down(cfg, st, t, c, len(a))   # :189-190
                    if not (cfg.d0skip and len(a) == 0):        # :208
                        es_add(st, h, a)
            elif not (cfg.d0skip and len(a) == 0):  # :213
                manage(cfg, st, t, c, cpl(a, b))    # :217
        elif not cfg.lastnoop:                      # :222-224; ENT fix 1
            manage(cfg, st, t, c, cpl(a, b))
            es_add(st, h, a)
    setobj(st, h, f=c)
    return st

def join(cfg, st, t):
    st = st.copy()
    kids = (t + (0,), t + (1,))
    jm = lambda p: t if p in kids else p
    st.tasks = st.tasks - set(kids)
    st.roots[t] = st.roots[t] | st.roots[kids[0]] | st.roots[kids[1]]
    del st.roots[kids[0]]; del st.roots[kids[1]]
    for i, o in enumerate(st.objs):
        setobj(st, i, hp=jm(o[HP]), lst=(None if o[LST] is None else jm(o[LST])))
    d = len(t)
    for i, o in enumerate(st.objs):
        if not o[SU]: continue
        pa = o[PIN] is not None and o[PIN][0] == ANY and o[PIN][1] < d
        if o[LST] == t:                           # entanglement-suspects.c:59-73
            if pa: setobj(st, i, lst=anc(t, o[PIN][1]))
            else:  setobj(st, i, su=False, lst=None)
    return st

def violation(cfg, st):
    """A local collection of leaf t moves or frees o while someone else refers to it."""
    for t in leaves(st):
        if len(t) == 0 and not cfg.d0collect: continue   # hhc.c:266 (main); E collects before the boot
        for i, o in enumerate(st.objs):
            if o[HP] != t: continue
            if o[PIN] is not None and o[PIN][1] < len(t): continue      # pinned below its depth: kept
            for v, r in st.roots.items():
                if v != t and i in r: return ('root', t, i, v)
            for j, x in enumerate(st.objs):
                if x[HP] != t and x[F] == i: return ('field', t, i, j)
    return None

def succ(cfg, st, N, D, FK):
    for t in leaves(st):
        r = st.roots[t]
        if len(st.objs) < N:
            for mut in (False, True):
                for f in [None] + sorted(r):
                    n = st.copy(); i = len(n.objs)
                    n.objs = n.objs + ((t, mut, f, None, False, None),)
                    n.roots[t] = n.roots[t] | {i}
                    yield ('alloc', t, i, mut, f), n
        for h in sorted(r):
            n = read(cfg, st, t, h)
            if n is not None and n.key() != st.key(): yield ('read', t, h), n
            if st.objs[h][MUT]:
                for c in sorted(r):
                    if c != st.objs[h][F]:
                        yield ('write', t, h, c), write(cfg, st, t, h, c)
        if t == () and not st.booted:
            n = st.copy(); n.tasks = n.tasks | {(0,)}; n.roots[(0,)] = r; n.booted = True
            yield ('boot',), n
        elif len(t) >= 1 and len(t) < D and st.forks < FK:
            n = st.copy(); k0, k1 = t + (0,), t + (1,)
            n.tasks = n.tasks | {k0, k1}; n.roots[k0] = r; n.roots[k1] = r; n.forks += 1
            yield ('fork', t), n
    lv = set(leaves(st))
    for t in st.tasks:
        if len(t) >= 1 and t + (0,) in lv and t + (1,) in lv:
            yield ('join', t), join(cfg, st, t)

def search(cfg, N, D, FK, maxdepth):
    s0 = init(); seen = {s0.key(): None}; q = collections.deque([(s0, 0)]); nst = 0
    while q:
        st, d = q.popleft(); nst += 1
        v = violation(cfg, st)
        if v:
            tr = []; k = st.key()
            while seen[k] is not None:
                k, lab = seen[k]; tr.append(lab)
            return ('VIOLATION', v, list(reversed(tr)), nst)
        if d >= maxdepth: continue
        for lab, n in succ(cfg, st, N, D, FK):
            k = n.key()
            if k not in seen:
                seen[k] = (st.key(), lab); q.append((n, d + 1))
    return ('ok', None, None, nst)

def replay(cfg, steps):
    """Run a scripted scenario; report the first state with a violation."""
    st = init()
    for n, lab in enumerate(steps):
        k = lab[0]
        if k == 'alloc':
            _, t, i, mut, f = lab; st = st.copy(); assert i == len(st.objs)
            st.objs = st.objs + ((t, mut, f, None, False, None),); st.roots[t] = st.roots[t] | {i}
        elif k == 'read':  st = read(cfg, st, lab[1], lab[2]); assert st is not None, lab
        elif k == 'write': st = write(cfg, st, lab[1], lab[2], lab[3])
        elif k == 'boot':
            st = st.copy(); st.tasks = st.tasks | {(0,)}; st.roots[(0,)] = st.roots[()]; st.booted = True
        elif k == 'fork':
            t = lab[1]; st = st.copy(); k0, k1 = t + (0,), t + (1,)
            st.tasks = st.tasks | {k0, k1}; st.roots[k0] = st.roots[t]; st.roots[k1] = st.roots[t]
        elif k == 'join':  st = join(cfg, st, lab[1])
        v = violation(cfg, st)
        if v: return ('VIOLATION', n + 1, v)
    return ('ok', len(steps), None)

M, A, B = (0,), (0, 0), (0, 1)
SCEN = {
 # ENT hole 1 (the write barrier's last branch); tasks U=(0,1), T=(0,0,0), Z=(0,0,1)
 'hole1': [('boot',), ('alloc', M, 0, True, None), ('fork', M), ('alloc', A, 1, True, None),
           ('fork', A), ('alloc', (0,0,1), 2, True, None), ('write', (0,0,1), 1, 2),
           ('read', (0,0,0), 1), ('write', (0,0,0), 0, 2), ('read', B, 0), ('join', A)],
 # ENT hole 2 (the pin downgrade and the clear); B'=(0,1), V=(0,0,1), R=(0,0,0,1), A'=(0,0,0,0)
 'hole2': [('boot',), ('alloc', M, 0, True, None), ('fork', M), ('alloc', A, 1, True, None), ('fork', A),
           ('alloc', (0,0,0), 2, True, None), ('fork', (0,0,0)),
           ('alloc', (0,0,0,0), 3, False, None), ('alloc', (0,0,0,0), 4, True, 3),
           ('write', (0,0,0,0), 1, 4), ('alloc', (0,0,0,0), 5, False, 4), ('write', (0,0,0,0), 2, 5),
           ('read', (0,0,0,1), 2), ('read', (0,0,1), 1), ('write', (0,0,0,0), 0, 4),
           ('join', (0,0,0)), ('read', (0,0,1), 4)],
 # ENT fix 2 as first stated ("a PIN_DOWN request on a PIN_ANY object keeps PIN_ANY and lowers
 # the depth").  Objects: 0 = r (a ref, depth 1), 1 = h (a ref, depth 2), 2 = y, 3 = c = (y)
 # (depth 3).  Tasks: M=(0,); A=(0,0), B=(0,1); T=(0,0,0), Z=(0,0,1).  After Z's read c is
 # PIN_ANY at 2 with its field y; T's store of c into r (depth 1) makes c PIN_ANY at 1 with no
 # walk; B reads r, finds c "PIN_ANY at 1", skips the walk, and reads y (PIN_ANY at 2); after
 # T and Z join, y is in A's heap at depth 2, pinned at 2: A's collection may move it, B holds it
 'fix2': [('boot',), ('alloc', M, 0, True, None), ('fork', M), ('alloc', A, 1, True, None), ('fork', A),
          ('alloc', (0,0,0), 2, False, None), ('alloc', (0,0,0), 3, False, 2),
          ('write', (0,0,0), 1, 3), ('read', (0,0,1), 1), ('write', (0,0,0), 0, 3),
          ('read', B, 0), ('read', B, 3), ('join', A)],
}

if __name__ == '__main__':
    mode = sys.argv[1]
    if mode == 'replay':
        print('| scenario | ' + ' | '.join(CFGS) + ' |'); print('|---|' + '---|' * len(CFGS))
        for sn, steps in SCEN.items():
            row = []
            for cn, cfg in CFGS.items():
                r = replay(cfg, steps)
                row.append('ok' if r[0] == 'ok' else 'FAIL@%d' % r[1])
            print('| %s | %s |' % (sn, ' | '.join(row)))
    else:
        N, D, FK, MD = map(int, sys.argv[2:6])
        names = sys.argv[6:] or list(CFGS)
        for cn in names:
            r = search(CFGS[cn], N, D, FK, MD)
            if r[0] == 'ok': print('%-11s ok          states %d' % (cn, r[3]))
            else: print('%-11s %s %s after %d states\n            trace: %s' % (cn, r[0], r[1], r[3], r[2]))
        sys.stdout.flush()
