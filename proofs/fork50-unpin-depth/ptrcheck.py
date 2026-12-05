#!/usr/bin/env python3
"""Exhaustive checker for the unpin depth of MaPLe's entanglement barriers (fork PR 50,
upstream PR 293, issue 270), and its interplay with the two holes of ENT.

A small-scope model of the pointer layer (after proofs/weakcells-forward-ent/Ptr.v): task
paths, heaps as nodes of the task tree, chunk labels that outlive their heap level, pins
(unpin depth and type), the suspect bit with its list entry, pointer fields, each thread's
roots.  Steps: forks (stolen or run by the same thread), joins with the clear, allocation,
reads, the five branches of the write barrier, the local collection's unpin.

  python3 ptrcheck.py search --cap none|thr|pr|pr-notlast --fix1 off|on|nodst --fix2 off|on|clear \
      --fix3 off|cap|skip|clear [--len 3] [--objs 3] [--thr 3] [--steal-order] [--max-states N]
  python3 ptrcheck.py replay NAME --cap ... --fix1 ... --fix2 ...
  python3 ptrcheck.py all        (the table of README.md)

Depths: 1 is the root heap; a task of path p has depth len(p)+1.  README.md has the table
of model steps against code lines.
"""
import sys, argparse, time
from collections import deque

# object fields
NODE, LAB, MUT, PT, PUD, ENT, KIDS = range(7)

def lcp(p, q):
    n = 0
    for a, b in zip(p, q):
        if a != b: break
        n += 1
    return n

def lca(p, q):            # lcaHeapDepth, decheck.c:273-291 (equal paths: tree_depth+1)
    return lcp(p, q) + 1

class Chain(Exception):   # HM_HH_getHeapAtDepth with depth > currentDepth
    pass

class Cfg:
    def __init__(s, cap, fix1, fix2, maxlen=3, maxobjs=3, maxthr=3, lfork=True, lfork_r=False,
                 steal_order=False, fix3='off'):
        s.cap, s.fix1, s.fix2, s.fix3 = cap, fix1, fix2, fix3
        s.maxlen, s.maxobjs, s.maxthr, s.lfork = maxlen, maxobjs, maxthr, lfork
        s.lfork_r, s.steal_order = lfork_r, steal_order

def depth(o): return len(o[NODE]) + 1
def ordered(vp, o): return vp.startswith(o[NODE])

def es_add(O, vp, d, x, ev):
    """ES_add at HM_HH_getHeapAtDepth(thread, d): decheck.c:448-451, :515-518; assign.c:208-210."""
    o = O[x]
    if o[MUT] and o[ENT] is None:
        if d > len(vp) + 1:
            raise Chain("ES_add of object %d at depth %d by thread '%s' at depth %d" % (x, d, vp, len(vp) + 1))
        o[ENT] = vp[:d - 1]

def pin_any(O, x, u):     # pinObjectInfo(.., u, PIN_ANY): pin.c:91-103
    o = O[x]
    o[PUD] = u if o[PT] == 'N' else min(o[PUD], u)
    o[PT] = 'A'

def pin_down(cfg, O, x, u):   # pinObject(src, dd, PIN_DOWN): assign.c:190, pin.c:91-103
    o = O[x]
    if o[PT] == 'N':
        o[PUD], o[PT] = u, 'D'
    else:
        lower = u < o[PUD]
        o[PUD] = min(o[PUD], u)
        if lower and cfg.fix2 != 'on':
            o[PT] = 'D'       # pin.c:103: the type asked for when the depth goes down

def mkE(cfg, O, vp, u, x, ev):     # make_entangled, decheck.c:384-458
    o = O[x]
    if u > depth(o): ev.add('walk-deeper-than-object')
    if cfg.fix3 == 'skip' and depth(o) <= u:
        return                # fix 3, form "skip": an object of a common ancestor's heap needs nothing
    if cfg.fix3 == 'cap':
        u = min(u, depth(o))  # fix 3, form "cap": the PR's source cap, for every object of the walk
    if o[PT] != 'A' or o[PUD] > u:
        if o[MUT]:
            pin_any(O, x, u)
        else:
            cu = u if o[PT] == 'N' else min(u, o[PUD])
            for k in o[KIDS]:
                mkE(cfg, O, vp, cu, k, ev)
            pin_any(O, x, u)
    es_add(O, vp, u, x, ev)

def manage(cfg, O, vp, reader, c, ev, dstcap=None, last=False, site='read'):   # manage_entangled, decheck.c:461-534
    o = O[c]
    u0 = lca(reader, o[LAB])
    cur = len(vp) + 1
    u = u0
    if cfg.cap == 'pr' or (cfg.cap == 'pr-notlast' and not last):        # 358949955, decheck.c:485-492
        u = min(u, depth(o), cur)
    elif cfg.cap == 'thr':
        u = min(u, cur)
    if dstcap is not None:
        u = min(u, dstcap)
    if u > depth(o): ev.add('root-deeper-than-source')
    if u > cur: ev.add('root-deeper-than-thread')
    if u0 > u: ev.add('cap-binds-' + site)
    if cfg.fix3 == 'skip' and depth(o) <= u:
        return
    if cfg.cap == 'pr' and min(u0, depth(o)) > cur: ev.add('thread-cap-binds-' + site)
    if o[PT] != 'A' or o[PUD] > u:
        nu = u if o[PT] == 'N' else min(o[PUD], u)
        mkE(cfg, O, vp, nu, c, ev)
    else:
        es_add(O, vp, u, c, ev)

def freeze(T, O):
    return (tuple(sorted((p, tuple(sorted(r))) for p, r in T.items())),
            tuple((o[NODE], o[LAB], o[MUT], o[PT], o[PUD], o[ENT], tuple(o[KIDS])) for o in O))

def thaw(st):
    return {p: set(r) for p, r in st[0]}, [list(o[:KIDS]) + [list(o[KIDS])] for o in st[1]]

def close_roots(T, O):
    """Reads with no barrier (assign.c:47): an immutable holder, or one that is not a suspect."""
    for p, r in T.items():
        work = list(r)
        while work:
            h = work.pop()
            o = O[h]
            if (not o[MUT]) or o[ENT] is None:
                for k in o[KIDS]:
                    if k not in r:
                        r.add(k); work.append(k)

def min_scope(T, tp):
    m = 1
    for x in T:
        if x != tp:
            m = max(m, lcp(tp, x) + 2)
    return m

def in_scope(T, tp, o):
    d = depth(o)
    return tp.startswith(o[NODE]) and min_scope(T, tp) <= d <= len(tp) + 1

def unpinnable(o):        # tryUnpinWithDepth, pin.c:169-184
    return o[PT] == 'N' or o[PUD] >= depth(o)

def check_state(st):
    """BAD: a local collection of T may move an object that another thread holds.
       INVR: a thread holds an object that is not ordered for it and not pinned at or above
       the fork that separates them (Ptr.v's INV_R on roots)."""
    T = dict(st[0]); O = st[1]
    out = []
    for tp in T:
        m = min_scope(T, tp)
        for i, o in enumerate(O):
            d = len(o[NODE]) + 1
            if tp.startswith(o[NODE]) and m <= d <= len(tp) + 1 and unpinnable(o):
                for x, r in T.items():
                    if x != tp and i in r:
                        out.append(('BAD', "collection of '%s' (scope %d..%d) can move object %d held by '%s'"
                                    % (tp, m, len(tp) + 1, i, x)))
    for x, r in T.items():
        for i in r:
            o = O[i]
            if not x.startswith(o[NODE]):
                f = lcp(x, o[NODE]) + 1
                if o[PT] == 'N' or o[PUD] > f:
                    out.append(('INVR', "'%s' holds object %d (heap '%s', pin %s%s), fork depth %d"
                                % (x, i, o[NODE], o[PT], o[PUD] if o[PT] != 'N' else '', f)))
    return out

def do_clear(cfg, O, node):
    """The join's clear of the list at depth len(node)+1: entanglement-suspects.c:59-73, :282-293.
    Fix 3, form "clear": an entry of a list deeper than its object moves to the object's depth."""
    D = len(node) + 1
    for o in O:
        if o[ENT] == node:
            t = D
            if o[PT] == 'A' or (cfg.fix2 == 'clear' and o[PT] == 'D'):
                t = min(t, o[PUD])   # fix 2, form "clear": a pin of either type keeps the entry
            if cfg.fix3 == 'clear': t = min(t, depth(o))
            o[ENT] = node[:t - 1] if t < D else None

def step(cfg, st, act):
    """Apply one action.  Returns (new state, events) or raises Chain / ValueError."""
    T, O = thaw(st)
    ev = set()
    k = act[0]
    if k == 'fork':               # a stolen fork: both sides run
        p = act[1]; r = T.pop(p)
        T[p + 'L'] = set(r); T[p + 'R'] = set(r)
    elif k == 'lfork':            # a fork whose side b the same thread runs
        p, b = act[1], act[2]; r = T.pop(p); T[p + b] = r
    elif k in ('join', 'ljoin'):
        p = act[1]
        if k == 'join':
            r = T.pop(p + 'L') | T.pop(p + 'R'); kids = (p + 'L', p + 'R')
        else:
            b = act[2]; r = T.pop(p + b); kids = (p + b,)
        T[p] = r
        for o in O:               # HM_HH_zip, HM_HH_promoteChunks, ES_move
            if o[NODE] in kids: o[NODE] = p
            if o[ENT] in kids: o[ENT] = p
        do_clear(cfg, O, p)
    elif k == 'alloc':
        p, mut, kid = act[1], act[2], act[3]
        O.append([p, p, mut, 'N', 0, None, [] if kid is None else [kid]])
        T[p].add(len(O) - 1)
    elif k == 'read':             # the read barrier on a suspect holder, assign.c:36-72
        p, h, c = act[1], act[2], act[3]
        if not ordered(p, O[c]):
            manage(cfg, O, p, p, c, ev)
        T[p].add(c)
    elif k == 'write':            # assign.c:98-226
        p, h, c = act[1], act[2], act[3]
        oh, oc = O[h], O[c]
        if oh[NODE] == oc[NODE]:
            pass                                      # :168
        elif ordered(p, oc):
            if ordered(p, oh):
                dd, sd = depth(oh), depth(oc)
                if dd < sd:                           # down pointer, :189-211
                    pin_down(cfg, O, c, dd)
                    es_add(O, p, dd, h, ev)
            else:                                     # entangled branch, :213-220
                ev.add('wb-entangled')
                manage(cfg, O, p, oh[LAB], c, ev, site='wb-entangled')
        else:                                         # last branch, :222-224
            ev.add('wb-last')
            if cfg.fix1 == 'on':
                manage(cfg, O, p, oh[LAB], c, ev, dstcap=depth(oh), last=True, site='wb-last')
            elif cfg.fix1 == 'nodst':
                manage(cfg, O, p, oh[LAB], c, ev, last=True, site='wb-last')
        if c not in oh[KIDS]:
            oh[KIDS].append(c); oh[KIDS].sort()
    elif k == 'lgc':              # the local collection: unpins what it may move
        p = act[1]
        for o in O:
            if in_scope(T, p, o) and o[PT] != 'N' and o[PUD] >= depth(o):
                o[PT], o[PUD] = 'N', 0
    else:
        raise ValueError(act)
    close_roots(T, O)
    return freeze(T, O), ev

def actions(cfg, st):
    T = dict(st[0]); O = st[1]
    paths = sorted(T)
    acts = []
    for p in paths:
        r = T[p]
        if len(p) < cfg.maxlen:
            if len(T) < cfg.maxthr and (not cfg.steal_order or own_forks_stolen(T, p)):
                acts.append(('fork', p))
            if cfg.lfork:
                acts.append(('lfork', p, 'L'))
                if cfg.lfork_r: acts.append(('lfork', p, 'R'))
        if p:
            q, b = p[:-1], p[-1]
            sib = q + ('R' if b == 'L' else 'L')
            if sib in T:
                if b == 'L': acts.append(('join', q))
            elif not any(x != p and x.startswith(q) for x in T):
                acts.append(('ljoin', q, b))
        if len(O) < cfg.maxobjs:
            acts.append(('alloc', p, True, None))    # a ref's first value: a write with no barrier,
            acts.append(('alloc', p, False, None))   # covered by the immutable case and the writes
            for kid in r: acts.append(('alloc', p, False, kid))
        for h in r:
            oh = O[h]
            if oh[MUT]:
                if oh[ENT] is not None:
                    for c in oh[KIDS]: acts.append(('read', p, h, c))
                for c in r:
                    if c != h: acts.append(('write', p, h, c))
        m = min_scope(T, p)
        if any(p.startswith(o[NODE]) and m <= len(o[NODE]) + 1 and o[PT] != 'N' and o[PUD] >= len(o[NODE]) + 1 for o in O):
            acts.append(('lgc', p))
    return acts

def own_forks_stolen(T, p):
    """The steal order (abp-deque.c:110-142: a thief takes a thread's shallowest fork first):
    a fork of the thread at path p can be stolen only if every fork the thread made since it
    started (since its last 'R' step: the right side of a stolen fork is a new thread) is
    stolen.  With --lfork-r off, a fork the thread runs itself is always an 'L' step."""
    i = len(p)
    while i > 0 and p[i - 1] == 'L':
        q = p[:i - 1]
        if not any(x.startswith(q + 'R') for x in T):
            return False
        i -= 1
    return True

S0 = ((('', ()),), ())

def trace_of(par, st, last=None):
    tr = [] if last is None else [last]
    while par[st] is not None:
        st, a = par[st]
        tr.append(a)
    tr.reverse()
    return tr

def search(cfg, max_states=None, quiet=False):
    """Breadth-first over every action.  A state with a violation is recorded and not
    expanded.  With a state limit the search stops early; 'depth' is then the number of
    steps for which every run was covered."""
    par = {S0: None}
    q = deque([(S0, 0)])
    first = {}      # violation kind -> (trace, message)
    evs = {}        # event -> trace of first occurrence
    n = 0
    t0 = time.time()
    complete = True
    done_depth = 0
    while q:
        st, d = q.popleft()
        if max_states and len(par) > max_states:
            complete = False; done_depth = d; break
        n += 1
        for a in actions(cfg, st):
            try:
                ns, ev = step(cfg, st, a)
            except Chain as e:
                if 'CHAIN' not in first:
                    first['CHAIN'] = (trace_of(par, st, a), str(e))
                continue
            for e in ev:
                if e not in evs: evs[e] = trace_of(par, st, a)
            if ns in par: continue
            par[ns] = (st, a)
            viol = check_state(ns)
            if viol:
                for kind, msg in viol:
                    if kind not in first:
                        first[kind] = (trace_of(par, ns), msg)
                continue          # a violating state is not expanded
            q.append((ns, d + 1))
        done_depth = d + 1
    return dict(states=len(par), expanded=n, complete=complete, first=first, events=evs,
                depth=done_depth, secs=time.time() - t0)

def fmt_act(a):
    return a[0] + '(' + ', '.join("'%s'" % x if isinstance(x, str) else str(x) for x in a[1:]) + ')'

def show_state(st):
    T, O = st
    for p, r in T:
        print("    thread '%s' (depth %d) roots %s" % (p, len(p) + 1, list(r)))
    for i, o in enumerate(O):
        print("    obj %d: heap '%s' (depth %d) label '%s' %s pin %s%s entry %s fields %s" % (
            i, o[NODE], len(o[NODE]) + 1, o[LAB], 'mut' if o[MUT] else 'imm', o[PT],
            o[PUD] if o[PT] != 'N' else '', repr(o[ENT]), list(o[KIDS])))

def run_trace(cfg, tr, verbose=True):
    st = S0
    for a in tr:
        try:
            st, ev = step(cfg, st, a)
        except Chain as e:
            if verbose: print("  %-28s -> CHAIN: %s" % (fmt_act(a), e))
            return 'CHAIN', st
        viol = check_state(st)
        if verbose:
            print("  %-28s %s" % (fmt_act(a), ' '.join(sorted(ev))))
            for kmsg in viol: print("      %s: %s" % kmsg)
        if any(k == 'BAD' for k, _ in viol):
            if verbose: show_state(st)
            return 'BAD', st
    if verbose: show_state(st)
    return ('INVR' if check_state(st) else 'ok'), st

# ---- named runs -------------------------------------------------------------------------
RUNS = {
 # issue 270's program wb217 (wb-entangled-unpin-depth.md section 3).  Objects: 0 = r (E's ref),
 # 1 = X, 2 = D.
 'i270': [('fork', ''),
          ('alloc', 'L', True, None),                       # r, E's ref, depth 2
          ('lfork', 'L', 'L'), ('lfork', 'LL', 'L'),
          ('alloc', 'LLL', True, None),                     # X by A, path LLL
          ('ljoin', 'LL', 'L'), ('ljoin', 'L', 'L'),        # X now at depth 2
          ('fork', 'L'), ('lfork', 'LL', 'L'),              # W = 'LR', T = 'LLL'
          ('alloc', 'LLL', True, None),                     # D by T
          ('write', 'LLL', 0, 2),                           # T publishes D in r: down pointer
          ('read', 'LR', 0, 2),                             # W reads D: entangled read
          ('write', 'LR', 2, 1)],                           # W: D[0] := X
 # hole 1 (../weakcells-forward-ent/ENT-NOTES.md).  Objects: 0 = h, 1 = g, 2 = a.
 'hole1': [('alloc', '', True, None), ('fork', ''),
           ('alloc', 'L', True, None), ('fork', 'L'),
           ('alloc', 'LR', True, None), ('write', 'LR', 1, 2),
           ('read', 'LL', 1, 2), ('write', 'LL', 0, 2),
           ('join', 'L')],
 # hole 2 (../weakcells-forward-ent/ENT-NOTES.md).  Objects: 0 = h (depth 1), 1 = h' (depth 2), 2 = g (depth 3),
 # 3 = c, 4 = x = ref c, 5 = t = (x).  Threads: B = 'R', V = 'LR', R = 'LLR', A = 'LLL'.
 'hole2': [('alloc', '', True, None), ('fork', ''),
           ('alloc', 'L', True, None), ('fork', 'L'),
           ('alloc', 'LL', True, None), ('fork', 'LL'),
           ('alloc', 'LLL', True, None), ('alloc', 'LLL', True, 3),
           ('write', 'LLL', 1, 4),                           # x into h': PIN_DOWN at 2
           ('alloc', 'LLL', False, 4), ('write', 'LLL', 2, 5),   # t = (x) into g
           ('read', 'LLR', 2, 5),                            # R reads g: walk pins x PIN_ANY at 2
           ('read', 'LR', 1, 4),                             # V reads h': holds x
           ('write', 'LLL', 0, 4),                           # A: x into h: PIN_DOWN at 1
           ('join', 'LL')],                                  # the clear of depth 3 drops x's bit
 # fix 1 without the destination's cap: the destination's label is longer than its heap is deep.
 # Objects: 0 = h (by an earlier task of path 'LL', then depth 1), 1 = g (depth 2), 2 = a.
 # U = 'R', Z = 'LL', T = 'LR'.
 'fix1-dst': [('lfork', '', 'L'), ('lfork', 'L', 'L'), ('alloc', 'LL', True, None),
              ('ljoin', 'L', 'L'), ('ljoin', '', 'L'),       # h at depth 1, label 'LL'
              ('fork', ''), ('alloc', 'L', True, None), ('fork', 'L'),
              ('alloc', 'LL', True, None), ('write', 'LL', 1, 2),
              ('read', 'LR', 1, 2), ('write', 'LR', 0, 2),
              ('join', 'L')],
 # fix 2 in its form "on" (a PIN_DOWN pin keeps PIN_ANY and lowers the depth) opens this (found by the
 # search): t is PIN_ANY at 1 while what it reaches is pinned at 2, and the next reader skips the walk.
 # Objects: 0 = h (depth 1), 1 = g (depth 2), 2 = t = (g).
 'fix2-hole': [('alloc', '', True, None), ('fork', ''),
               ('alloc', 'L', True, None), ('fork', 'L'),
               ('alloc', 'LL', False, 1),                    # t = (g), immutable, in LL's heap
               ('write', 'LL', 1, 2),                        # g := t: t PIN_DOWN at 2, g a suspect
               ('read', 'LR', 1, 2),                         # LR reads g: t and g PIN_ANY at 2
               ('join', 'L'),
               ('write', 'L', 0, 2),                         # h := t: a PIN_DOWN pin of t at 1
               ('read', 'R', 0, 2)],                         # R reads h: t is PIN_ANY at 1, no walk; R holds g
 # hole 3, by the walk (found by the search).  Objects: 0 = h (depth 1), 1 = g (depth 2), 2 = t = (h).
 # LL = 'LL', LR = 'LR', R = 'R'.
 'hole3': [('alloc', '', True, None), ('fork', ''),
           ('alloc', 'L', True, None), ('fork', 'L'),
           ('alloc', 'LL', False, 0),                        # t, immutable, points up to h
           ('write', 'LL', 1, 2),                            # g := t: down pointer, g a suspect
           ('read', 'LR', 1, 2),                             # LR reads g: the walk lists h at depth 2
           ('write', 'LL', 0, 1),                            # h := g: down pointer; h is a suspect already
           ('join', 'L')],                                   # the clear of depth 2 drops h's bit
 # hole 3 from the write barrier's entangled branch, as main computes its depth: within the thread,
 # deeper than the source.  Objects: 0 = X (by an earlier task of path 'L', then depth 1), 1 = r (depth 1),
 # 2 = D, 3 = k, 4 = g = (k).  T = 'L', W = 'R'.
 'hole3-root': [('lfork', '', 'L'), ('alloc', 'L', True, None), ('ljoin', '', 'L'),
                ('alloc', '', True, None), ('fork', ''),
                ('alloc', 'L', True, None), ('write', 'L', 1, 2),    # T publishes D in r
                ('read', 'R', 1, 2),                                 # W reads D
                ('write', 'R', 2, 0),                                # W: D := X; main: depth 2, X is at 1
                ('alloc', 'L', True, None), ('alloc', 'L', False, 3),
                ('write', 'L', 0, 4),                                # T: X := g, a down pointer
                ('lfork', 'R', 'L'), ('ljoin', 'R', 'L')],           # W forks and joins: the clear of depth 2
}

def cfg_of(a):
    return Cfg(a.cap, a.fix1, a.fix2, a.len, a.objs, a.thr, not a.no_lfork, a.lfork_r, a.steal_order, a.fix3)

def report(cfg, res):
    print("cap=%s fix1=%s fix2=%s fix3=%s len=%d objs=%d thr=%d lfork=%s steal-order=%s: %d states, %s, %.0f s" % (
        cfg.cap, cfg.fix1, cfg.fix2, cfg.fix3, cfg.maxlen, cfg.maxobjs, cfg.maxthr,
        ('L+R' if cfg.lfork_r else 'L') if cfg.lfork else 'none', 'yes' if cfg.steal_order else 'any',
        res['states'], 'complete' if res['complete'] else 'state limit reached: every run of up to %d steps covered' % res['depth'], res['secs']))
    for kind in ('CHAIN', 'BAD', 'INVR'):
        if kind in res['first']:
            tr, msg = res['first'][kind]
            print("  %s after %d steps: %s" % (kind, len(tr), msg))
            print("    " + ' '.join(fmt_act(a) for a in tr))
        else:
            print("  %s: none" % kind)
    for e in sorted(res['events']):
        print("  event %s: first after %d steps" % (e, len(res['events'][e])))

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('cmd', choices=['search', 'replay', 'all'])
    ap.add_argument('name', nargs='?')
    ap.add_argument('--cap', default='pr', choices=['none', 'thr', 'pr', 'pr-notlast'])
    ap.add_argument('--fix1', default='off', choices=['off', 'on', 'nodst'])
    ap.add_argument('--fix2', default='off', choices=['off', 'on', 'clear'])
    ap.add_argument('--fix3', default='off', choices=['off', 'cap', 'skip', 'clear'])
    ap.add_argument('--len', type=int, default=3)
    ap.add_argument('--objs', type=int, default=3)
    ap.add_argument('--thr', type=int, default=3)
    ap.add_argument('--no-lfork', action='store_true', help='no fork run by the same thread')
    ap.add_argument('--lfork-r', action='store_true', help="also 'R' steps by the same thread (not MaPLe's)")
    ap.add_argument('--steal-order', action='store_true', help="only MaPLe's steal order")
    ap.add_argument('--max-states', type=int, default=None)
    a = ap.parse_args()
    cfg = cfg_of(a)
    if a.cmd == 'search':
        report(cfg, search(cfg, a.max_states))
    elif a.cmd == 'replay':
        print("replay %s: cap=%s fix1=%s fix2=%s fix3=%s" % (a.name, a.cap, a.fix1, a.fix2, a.fix3))
        r, _ = run_trace(cfg, RUNS[a.name])
        print("result: %s" % r)
    else:
        print("== replays (result per setting) ==")
        rows = [('i270', [('none', 'off', 'off', 'off'), ('thr', 'off', 'off', 'off'), ('pr', 'off', 'off', 'off')]),
                ('hole1', [('pr', 'off', 'off', 'off'), ('pr', 'on', 'off', 'off'), ('pr', 'nodst', 'off', 'off'),
                           ('none', 'on', 'off', 'off')]),
                ('hole2', [('pr', 'off', 'off', 'off'), ('pr', 'on', 'off', 'off'), ('pr', 'on', 'on', 'off'),
                           ('pr', 'on', 'on', 'cap'), ('pr', 'on', 'clear', 'off'), ('pr', 'on', 'clear', 'cap')]),
                ('fix2-hole', [('pr', 'off', 'off', 'off'), ('pr', 'off', 'on', 'off'), ('none', 'off', 'on', 'off'),
                               ('pr', 'on', 'on', 'cap'), ('pr', 'on', 'clear', 'cap')]),
                ('fix1-dst', [('pr', 'off', 'on', 'off'), ('pr', 'nodst', 'on', 'off'), ('pr', 'on', 'on', 'off'),
                              ('none', 'on', 'on', 'off')]),
                ('hole3', [('none', 'off', 'off', 'off'), ('pr', 'off', 'off', 'off'), ('pr', 'on', 'on', 'off'),
                           ('pr', 'on', 'on', 'cap'), ('pr', 'on', 'on', 'skip'), ('pr', 'on', 'on', 'clear'),
                           ('pr', 'off', 'off', 'cap'), ('pr', 'on', 'clear', 'cap')]),
                ('hole3-root', [('none', 'off', 'off', 'off'), ('thr', 'off', 'off', 'off'),
                                ('pr', 'off', 'off', 'off'), ('none', 'on', 'on', 'off'),
                                ('none', 'off', 'off', 'clear')])]
        for name, sets in rows:
            for cap, f1, f2, f3 in sets:
                r, _ = run_trace(Cfg(cap, f1, f2, fix3=f3), RUNS[name], verbose=False)
                print("  %-12s cap=%-4s fix1=%-5s fix2=%-3s fix3=%-5s : %s" % (name, cap, f1, f2, f3, r))

if __name__ == '__main__':
    main()
