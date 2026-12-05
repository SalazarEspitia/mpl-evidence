#!/usr/bin/env python3
"""walk.py: exhaustive check, under sequential consistency, of the public remembered-set walk's logic.

Every interleaving of the writers (CC_storeInConcListWithPurpose), a join (CC_appendConcList) and one tracked
walk (HM_foreachPublic with trackFishyChunks, with checkFishyChunks), one shared access per step, breadth first,
so a failure comes with a shortest schedule. Code: upstream main ad125186b and fork PR 31 (PR 273) at ecef7ab9c;
the step labels carry the fix's line numbers (S: concurrent-list.c store, A: allocate, J: append; W:
remembered-set.c HM_foreachPublic, F: checkFishyChunks). ../genmc/remset.c is the same code under weak memory.

Properties, checked when the walk returns:
  P  every entry that was published in a chunk reachable from the list's first chunk when the walk's last pass
     over the fishy chunks began (checkFishyChunks's last `while (changed)` round) was visited;
  Q  a chunk the walk did not mark fishy was scanned to its limit;
  R  a chunk linked by append is marked fishy;
  no entry is visited twice; no thread is left waiting for ever.

Variants: main; fix; fix-no-c3 (without commit 3's clause); fix-ret-first (retireChunk read before nextChunk);
fix-next-first (append stores nextChunk before retireChunk). tail30: the walk's tail as in fork PR 30 (PR 272);
without it the walk stops where main dereferences NULL and nothing is checked after.
start_after_claim: the walk begins only once a slot is claimed and not yet published.
WALK_MAXSTATES (default 3,000,000): a configuration with more states is reported INCOMPLETE, not as a pass.
"""
import hashlib, os, sys
from collections import deque

MAXSTATES = int(os.environ.get('WALK_MAXSTATES', '3000000'))   # per configuration; beyond it: INCOMPLETE

class Violation(Exception):
    pass

class Chunk:
    def __init__(self, cap):
        self.next = None; self.retire = False; self.frontier = 0; self.obj = [0] * cap
        self.by_append = False            # ghost: got its successor from append
    def key(self):
        return (self.next, self.retire, self.frontier, tuple(self.obj), self.by_append)

class World:
    def __init__(self, cfg):
        self.cfg = cfg
        self.cap = cfg['cap']
        self.ch = {}
        self.first = {1: None, 2: None}; self.last = {1: None, 2: None}; self.locked = {1: False, 2: False}
        self.nalloc = {}
        self.stored = 0                   # ghost: stores finished
    def new_chunk(self, tid):
        n = self.nalloc.get(tid, 0); self.nalloc[tid] = n + 1
        cid = (tid, n); self.ch[cid] = Chunk(self.cap); return cid
    def key(self):
        return (tuple(sorted((k, c.key()) for k, c in self.ch.items())),
                tuple(sorted(self.first.items())), tuple(sorted(self.last.items())),
                tuple(sorted(self.locked.items())), self.stored)
    def reachable_published(self):
        out = set(); c = self.first[1]
        while c is not None:
            out.update(o for o in self.ch[c].obj if o)
            c = self.ch[c].next
        return frozenset(out)

def allocate(w, L, lastc, tid):
    yield ('A24 load list.last', None)
    if w.last[L] != lastc:
        return
    c = w.new_chunk(tid)                                   # zeroed, private until linked
    yield ('A54 load list.last', None)
    if w.last[L] != lastc:
        return
    yield ('A55 lock', lambda: not w.locked[L])
    w.locked[L] = True
    yield ('A56 read list.last, list.first', None)
    ok = w.last[L] == lastc
    setfirst = w.first[L] is None
    if ok:
        if setfirst:
            yield ('A58 store list.first', None)
            w.first[L] = c
        if lastc is not None:
            yield ('A61 store last.next', None)
            w.ch[lastc].next = c
        yield ('A63 store list.last', None)
        w.last[L] = c
    yield ('A66 unlock', None)
    w.locked[L] = False

def store(w, L, eid, tid):
    while True:
        yield ('S84 load list.last', None)
        c = w.last[L]
        if c is None:
            yield from allocate(w, L, None, tid)
            continue
        yield ('S90 load frontier', None)
        f = w.ch[c].frontier
        if w.cap - f < 1:
            yield from allocate(w, L, c, tid)
            continue
        yield ('S98 CAS frontier', None)
        if w.ch[c].frontier == f:
            w.ch[c].frontier = f + 1
            yield ('S109 store object (publish)', None)
            w.ch[c].obj[f] = eid
            w.stored += 1
            return

def append(w):
    cfg = w.cfg
    yield ('J211 lock list2', lambda: not w.locked[2])
    w.locked[2] = True
    yield ('J212-215 take list2', None)
    f, l = w.first[2], w.last[2]
    w.first[2] = None; w.last[2] = None
    yield ('J216 unlock list2', None)
    w.locked[2] = False
    if f is None or l is None:
        return
    yield ('J223 lock list1', lambda: not w.locked[1])
    w.locked[1] = True
    yield ('J224 read list1.last', None)
    l1 = w.last[1]
    if l1 is None:
        yield ('J225 store list1.first', None)
        w.first[1] = f
        yield ('J226 store list1.last', None)
        w.last[1] = l
    else:
        if cfg['variant'] in ('main', 'fix-next-first'):
            yield ('J store l1.next (main :211)', None)
            w.ch[l1].next = f; w.ch[l1].by_append = True
            yield ('J store l1.retire (main :212)', None)
            w.ch[l1].retire = True
        else:
            yield ('J229 store l1.retire', None)
            w.ch[l1].retire = True
            yield ('J230 store l1.next', None)
            w.ch[l1].next = f; w.ch[l1].by_append = True
        yield ('J232 store list1.last', None)
        w.last[1] = l
    yield ('J234 unlock list1', None)
    w.locked[1] = False

def walk(w):
    cfg = w.cfg
    v = cfg['variant']
    visited = []
    snap = frozenset()
    fishy = []                                             # [chunk, scanned]
    def visit(c, p):
        o = w.ch[c].obj[p]
        if o in visited:
            raise Violation('entry %d visited twice' % o)
        visited.append(o)
    if cfg.get('start_after_claim'):
        # the walk begins only once some slot is claimed and not yet published (case 2 of main's hole)
        # (or, so that no run is left waiting, once every writer is done: then there is no walk)
        claimed = lambda: any(any(o == 0 for o in ch.obj[:ch.frontier]) for ch in w.ch.values())
        yield ('W142 load list.first', lambda: claimed() or w.stored == cfg.get('nw', 0) + cfg.get('nw2', 0))
        if not claimed():
            return
    else:
        yield ('W142 load list.first', None)
    if w.first[1] is None:
        return
    yield ('W155 load list.first', None)
    c = w.first[1]
    while c is not None:
        while c is not None:
            p = 0
            yield ('W165 load frontier of %s' % (c,), None)
            fr = w.ch[c].frontier
            while p < fr:
                yield ('W166 load object %s[%d]' % (c, p), None)
                if not w.ch[c].obj[p]:
                    break
                visit(c, p); p += 1
            if v in ('main', 'fix-ret-first'):
                yield ('W load retire of %s (main :137)' % (c,), None)
                isf = w.ch[c].retire
                if not isf:
                    yield ('W load next of %s (main :137)' % (c,), None)
                    isf = w.ch[c].next is None
            else:
                yield ('W181 load next of %s' % (c,), None)
                isf = w.ch[c].next is None
                if not isf:
                    yield ('W182 load retire of %s' % (c,), None)
                    isf = w.ch[c].retire
            if not isf and v not in ('main', 'fix-no-c3'):
                yield ('W183 load frontier of %s' % (c,), None)
                isf = p < w.ch[c].frontier
            if isf:
                fishy.append([c, p])
            else:
                if cfg.get('q', True) and p != w.cap:
                    raise Violation('Q: chunk %s not fishy, scanned to %d of %d' % (c, p, w.cap))
                if cfg.get('r', True) and w.ch[c].by_append:
                    raise Violation('R: chunk %s linked by append, not fishy' % (c,))
            yield ('W190 load next of %s' % (c,), None)
            c = w.ch[c].next
        changed = True
        while changed:
            yield ('F pass begins', None)
            snap = w.reachable_published()
            changed = False
            for i in range(len(fishy) - 1, -1, -1):
                fcn, p = fishy[i]
                yield ('F113 load frontier of %s' % (fcn,), None)
                fr = w.ch[fcn].frontier
                while True:
                    while p < fr:
                        yield ('F116 load object %s[%d]' % (fcn, p), None)
                        if not w.ch[fcn].obj[p]:
                            break
                        visit(fcn, p); p += 1
                    yield ('F121 load frontier of %s' % (fcn,), None)
                    fr = w.ch[fcn].frontier
                    if p >= fr:
                        break
                    yield ('F116 wait for object %s[%d]' % (fcn, p), (lambda fcn=fcn, p=p: w.ch[fcn].obj[p] != 0))
                if p != fishy[i][1]:
                    fishy[i][1] = p
                    changed = True
        yield ('W193 CC_getLastChunk', lambda: not w.locked[1])
        last = w.last[1]
        if last != fishy[-1][0]:
            if not cfg['tail30']:
                return                                     # main: NULL dereference (PR 272)
            yield ('W196 (PR 30) load next of %s' % (fishy[-1][0],), None)
            c = w.ch[fishy[-1][0]].next
            if c is None:
                raise Violation('tail: last differs but no successor')
    missed = sorted(snap - set(visited))
    if missed:
        raise Violation('P: entries %s were published and reachable when the last pass began, not visited' % missed)

def build(cfg):
    w = World(cfg)
    gens = []; names = []
    eid = 1
    if not cfg.get('empty'):
        c = w.new_chunk('pre1')
        for k in range(cfg.get('pre', 0)):
            w.ch[c].obj[k] = eid; eid += 1
        w.ch[c].frontier = cfg.get('pre', 0)
        w.first[1] = w.last[1] = c
    if cfg.get('l2pre'):
        c = w.new_chunk('pre2')
        w.ch[c].obj[0] = eid; eid += 1
        w.ch[c].frontier = 1
        w.first[2] = w.last[2] = c
    for i in range(cfg.get('nw', 0)):
        gens.append(store(w, 1, eid, 'w%d' % i)); names.append('writer%d(e%d)' % (i, eid)); eid += 1
    for i in range(cfg.get('nw2', 0)):
        gens.append(store(w, 2, eid, 'x%d' % i)); names.append('writer2_%d(e%d)' % (i, eid)); eid += 1
    if cfg.get('join'):
        gens.append(append(w)); names.append('joiner')
    gens.append(walk(w)); names.append('walker')
    return w, gens, names

def gen_key(g):
    out = []
    while g is not None:
        fr = g.gi_frame
        if fr is None:
            out.append('done'); break
        loc = []
        for k, val in sorted(fr.f_locals.items()):
            if k in ('w', 'cfg') or callable(val) or hasattr(val, 'gi_frame'):
                continue
            if isinstance(val, (set, frozenset)):
                val = tuple(sorted(val))
            loc.append((k, repr(val)))
        out.append((fr.f_lasti, tuple(loc)))
        g = g.gi_yieldfrom
    return tuple(out)

class Run:
    def __init__(self, cfg, schedule):
        self.w, self.gens, self.names = build(cfg)
        self.pending = [None] * len(self.gens); self.fin = [False] * len(self.gens)
        self.trace = []
        for i in range(len(self.gens)):
            self.advance(i, first=True)
        for t in schedule:
            self.advance(t)
    def advance(self, i, first=False):
        if not first:
            self.trace.append('%-14s %s' % (self.names[i], self.pending[i][0]))
        try:
            self.pending[i] = next(self.gens[i])
        except StopIteration:
            self.fin[i] = True; self.pending[i] = None
    def enabled(self):
        return [i for i in range(len(self.gens))
                if not self.fin[i] and (self.pending[i][1] is None or self.pending[i][1]())]
    def key(self):
        return (self.w.key(), tuple(gen_key(g) for g in self.gens), tuple(self.fin))

def check(name, cfg, expect):
    # seen: a 12-byte digest per state; the queue: one byte per step of a schedule (memory: the first version
    # kept whole keys and tuples, and passed 20 GB on a 3-writer configuration)
    seen = set(); q = deque([b'']); states = 0; ends = 0
    result = 'ok'; detail = ''
    while q:
        sched = q.popleft()
        try:
            r = Run(cfg, sched)
        except Violation as e:
            result = 'VIOLATION'; detail = str(e)
            # replay for the trace
            pre = Run(cfg, sched[:-1])
            tr = pre.trace + ['%-14s %s' % (pre.names[sched[-1]], pre.pending[sched[-1]][0])]
            detail += '\n      shortest schedule (%d steps):\n' % len(sched) + '\n'.join('        ' + t for t in tr)
            break
        k = hashlib.blake2b(repr(r.key()).encode(), digest_size=12).digest()
        if k in seen:
            continue
        seen.add(k); states += 1
        if states > MAXSTATES:
            result = 'INCOMPLETE'; detail = 'stopped at %d states (WALK_MAXSTATES); no violation up to depth %d' % (MAXSTATES, len(sched))
            break
        en = r.enabled()
        if not en:
            if not all(r.fin):
                result = 'VIOLATION'; detail = 'deadlock after %d steps' % len(sched)
                break
            ends += 1
        for i in en:
            q.append(sched + bytes((i,)))
    verdict = ('incomplete' if result == 'INCOMPLETE'
               else 'as-expected' if (result == 'ok') == (expect == 'ok') else 'UNEXPECTED')
    print('%-28s expect=%-3s %-9s %-11s states=%-8d final=%-6d %s' % (name, expect, result, verdict, states, ends, detail))
    sys.stdout.flush()
    return verdict

def cfgs():
    W = dict(cap=1, nw=2)                       # one chunk with one free slot, two writers
    J = dict(cap=2, pre=1, nw=1, join=True, l2pre=True)
    out = []
    def add(name, expect, variant, base, tail30=True, **kw):
        c = dict(base); c.update(kw); c['variant'] = variant; c['tail30'] = tail30
        out.append((name, c, expect))
    add('w-main', 'err', 'main', W)
    add('w-main-noq', 'err', 'main', W, q=False)
    add('w-main-claimed-noq', 'err', 'main', W, q=False, start_after_claim=True)
    add('w-fix-no-c3', 'err', 'fix-no-c3', W)
    add('w-fix-no-c3-noq', 'err', 'fix-no-c3', W, q=False)
    add('w-fix', 'ok', 'fix', W)
    add('w-fix-notail', 'ok', 'fix', W, tail30=False)
    add('w-fix-empty', 'ok', 'fix', dict(cap=1, nw=2, empty=True))
    add('w-fix-pre1-cap2', 'ok', 'fix', dict(cap=2, pre=1, nw=2))
    add('w-fix-nw3', 'ok', 'fix', dict(cap=1, nw=3))
    add('w-fix-nw3-cap2', 'ok', 'fix', dict(cap=2, nw=3))
    add('w-fix-empty-nw3', 'ok', 'fix', dict(cap=1, nw=3, empty=True))
    add('w-fix-pre1-cap2-nw3', 'ok', 'fix', dict(cap=2, pre=1, nw=3))
    add('j-main', 'err', 'main', J)
    add('j-main-noqr', 'err', 'main', J, q=False, r=False)
    add('j-main-nowriter-noqr', 'ok', 'main', dict(J, nw=0), q=False, r=False)
    add('j-fix', 'ok', 'fix', J)
    add('j-fix-notail', 'ok', 'fix', J, tail30=False)
    add('j-fix-ret-first', 'err', 'fix-ret-first', J)
    add('j-fix-ret-first-noqr', 'err', 'fix-ret-first', J, q=False, r=False)
    add('j-fix-next-first', 'err', 'fix-next-first', J)
    add('j-fix-next-first-noqr', 'err', 'fix-next-first', J, q=False, r=False)
    add('j-fix-nw2', 'ok', 'fix', dict(J, nw=2))
    add('j-fix-cap1', 'ok', 'fix', dict(J, cap=1, pre=1, nw=2))
    add('j-fix-empty1', 'ok', 'fix', dict(cap=1, nw=1, join=True, l2pre=True, empty=True))
    add('j-fix-l2writer', 'ok', 'fix', dict(cap=2, pre=1, nw=1, nw2=1, join=True, l2pre=True))
    return out

if __name__ == '__main__':
    only = sys.argv[1] if len(sys.argv) > 1 else ''
    count = {'as-expected': 0, 'incomplete': 0, 'UNEXPECTED': 0}
    for name, cfg, expect in cfgs():
        if only and only not in name:
            continue
        count[check(name, cfg, expect)] += 1
    print('configurations: %d; as expected: %d; incomplete: %d; unexpected: %d'
          % (sum(count.values()), count['as-expected'], count['incomplete'], count['UNEXPECTED']))
    sys.exit(1 if count['UNEXPECTED'] else 0)
