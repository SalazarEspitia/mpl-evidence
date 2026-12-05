#!/usr/bin/env python3
"""Exhaustive interleaving check of the fishy walk of HM_foreachPublic against its writers.

Sequentially consistent interleavings, one shared access per step. Code modelled: upstream main ad125186b,
runtime/gc/remembered-set.c:101-158 (the walk), concurrent-list.c:8-100 (the writer), :190-217
(CC_appendConcList), :173-180 (the pop); fork PR 30 = upstream PR 272 (36ce2e291, the continuation);
fork PR 31 = upstream PR 273 (ecef7ab9c: the walk's fishy condition and the appender's order). README.md has the table
of steps against code lines.

Variants (--variant):
  main      ad125186b
  fix       main + PR 272
  p273      main + PR 273's logic, without PR 272
  both      main + PR 272 + PR 273's logic

Properties:
  S1  no NULL dereference at remembered-set.c:149-150 (the walker's `chunk` is NULL there)
  S2  no entry is visited twice (over both walks with --walks 2)
  I1  at remembered-set.c:146 the last fishy chunk is the last chunk scanned (numFishyChunks >= 1)
  C1  at the walk's end, every entry that was complete (written) in a chunk reachable from the list's
      firstChunk when the walk's last pass over the fishy chunks began has been visited
      (--c1 nonfishy: a miss is allowed, and counted, only inside a chunk that the walk scanned and did not
      make fishy: main's own hole, which PR 273 closes; a miss anywhere else stops the run)
  C0  (--c0) every entry complete and reachable when the walk began has been visited
  E   (--dump-ends, compared by run.sh) the states in which PR 272's walks end are states in which main's
      walks end
  D   no deadlock; with --live, from every reachable state the walk can still end
  cost (--cost) passes <= rounds + entries visited in checkFishyChunks; rounds <= chunks; fishy <= chunks

One entry is one word here (its `object`): the two-word entry and its publication are PR 273's subject.
"""
import argparse
import sys
import time
from collections import deque

NULL = -1


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--variant', required=True, choices=['main', 'fix', 'p273', 'both'])
    ap.add_argument('--cap', type=int, default=2, help='entries per chunk')
    ap.add_argument('--writers', type=int, default=2)
    ap.add_argument('--k', type=int, default=2, help='entries each writer stores')
    ap.add_argument('--pre', type=int, default=1, help='complete entries in the list at the start (-1: empty list)')
    ap.add_argument('--appender', type=int, default=-1,
                    help='a CC_appendConcList thread whose list has one chunk with this many entries (-1: none)')
    ap.add_argument('--walks', type=int, default=1, help='2: HM_foreachPublic runs again after its pop')
    ap.add_argument('--c0', action='store_true')
    ap.add_argument('--only-c0', action='store_true', help='check C0 and not C1')
    ap.add_argument('--cost', action='store_true')
    ap.add_argument('--live', action='store_true')
    ap.add_argument('--c1', default='strict', choices=['strict', 'nonfishy', 'count'],
                    help='strict: any C1/C0 failure stops; nonfishy: a failure is counted when every missed '
                         'entry lies in a chunk the walk scanned and did not make fishy, and stops otherwise; '
                         'count: count them all')
    ap.add_argument('--no-s1', action='store_true', help='treat the NULL dereference as the end of the walk')
    ap.add_argument('--dump-ends', help='write the set of states at the walk\'s end (before the pop) to this file')
    ap.add_argument('--max-states', type=int, default=40_000_000)
    a = ap.parse_args()
    if a.only_c0:
        a.c0 = True

    FIX = a.variant in ('fix', 'both')
    P273 = a.variant in ('p273', 'both')
    CAP, NW, K = a.cap, a.writers, a.k
    PRE = max(a.pre, 0)
    APP = a.appender >= 0
    PRE2 = max(a.appender, 0)
    WALKER = NW + 1  # thread ids: writers 0..NW-1, appender NW, walker NW+1

    # entry ids are bits
    def bits(lo, n):
        return tuple(1 << (lo + j) for j in range(n))
    pre_ids = bits(0, PRE)
    pre2_ids = bits(PRE, PRE2)
    base = PRE + PRE2

    def wid(w, k):
        return 1 << (base + w * K + k)

    def mkchunk(ids):
        return (tuple(ids) + (0,) * (CAP - len(ids)), len(ids), NULL, False)

    chunks0 = []
    first = last = NULL
    if a.pre >= 0:
        chunks0.append(mkchunk(pre_ids))
        first = last = 0
    c2 = NULL
    if APP:
        c2 = len(chunks0)
        chunks0.append(mkchunk(pre2_ids))

    # walker: (pc, chunk, p, fr, fishy, i, changed, scanned_last, visited, snap, snap0, walkno, cost)
    #   cost = (rounds, passes, vfishy) or None; nf = the chunks scanned and not made fishy (ghost, a bit each)
    walker0 = ('K0', NULL, 0, 0, (), 0, False, NULL, 0, -1, -1, 1, (0, 0, 0) if a.cost else None, 0)
    writers0 = tuple(('W0', 0, NULL, 0, NULL) for _ in range(NW))
    app0 = 'P0' if APP else 'D'
    init = (tuple(chunks0), first, last, NULL, writers0, app0, walker0)

    def reach_complete(chunks, first):
        m = 0
        c = first
        while c != NULL:
            for v in chunks[c][0]:
                m |= v
            c = chunks[c][2]
        return m

    def setchunk(chunks, c, **kw):
        s, f, n, r = chunks[c]
        ch = (kw.get('slots', s), kw.get('frontier', f), kw.get('next', n), kw.get('retire', r))
        return chunks[:c] + (ch,) + chunks[c + 1:]

    class Violation(Exception):
        pass

    stats = {'c1_fail': 0, 'crash': 0, 'cont_null': 0, 'terminal': 0, 'terminal_unvisited': 0,
             'max_rounds': 0, 'max_fishy': 0, 'max_passes': 0, 'walk_ends': 0, 'end0': 0}

    ends = set() if a.dump_ends else None

    def succ(st):
        chunks, first, last, mtx, writers, app, walker = st
        out = []
        # ---- writers: concurrent-list.c:70-100 and :8-67
        for w in range(NW):
            pc, k, ch, fr, newc = writers[w]

            def put(nw, chunks=chunks, first=first, last=last, mtx=mtx, lab=''):
                out.append((('w%d:%s' % (w, lab or pc)),
                            (chunks, first, last, mtx, writers[:w] + (nw,) + writers[w + 1:], app, walker)))
            if pc == 'D':
                continue
            if pc == 'W0':    # :74 chunk = concList->lastChunk
                put(('W1', k, last, 0, NULL))
            elif pc == 'W1':  # :75-85 NULL, or read the frontier and compare with the limit
                if ch == NULL:
                    put(('A0', k, ch, 0, NULL), lab='W1 chunk NULL')
                else:
                    f = chunks[ch][1]
                    if CAP - f < 1:
                        put(('A0', k, ch, f, NULL), lab='W1 full')
                    else:
                        put(('W2', k, ch, f, NULL))
            elif pc == 'W2':  # :88 CAS on the frontier
                if chunks[ch][1] == fr:
                    put(('W3', k, ch, fr, NULL), chunks=setchunk(chunks, ch, frontier=fr + 1), lab='W2 cas ok')
                else:
                    put(('W0', k, NULL, 0, NULL), lab='W2 cas fails')
            elif pc == 'W3':  # :91 memcpy (one word here)
                s = chunks[ch][0]
                s = s[:fr] + (wid(w, k),) + s[fr + 1:]
                nk = k + 1
                put(('D' if nk == K else 'W0', nk, NULL, 0, NULL), chunks=setchunk(chunks, ch, slots=s))
            elif pc == 'A0':  # :16 and :44, the checks without the mutex
                if last != ch:
                    put(('W0', k, NULL, 0, NULL), lab='A0 lastChunk changed')
                else:
                    put(('A3', k, ch, fr, NULL))
            elif pc == 'A3':  # :45-49 lock, check, firstChunk
                if mtx != NULL:
                    continue
                if last != ch:
                    put(('W0', k, NULL, 0, NULL), lab='A3 locked, lastChunk changed, unlock')
                else:
                    nc = len(chunks)
                    nchunks = chunks + (mkchunk(()),)
                    nfirst = nc if first == NULL else first
                    put(('A4b', k, ch, fr, nc), chunks=nchunks, first=nfirst, mtx=w, lab='A3 lock, new chunk')
            elif pc == 'A4b':  # :50-52 lastChunk->nextChunk = chunk
                nchunks = setchunk(chunks, ch, next=newc) if ch != NULL else chunks
                put(('A4c', k, ch, fr, newc), chunks=nchunks)
            elif pc == 'A4c':  # :53-56 concList->lastChunk = chunk; unlock
                put(('W0', k, NULL, 0, NULL), last=newc, mtx=NULL)
        # ---- appender: concurrent-list.c:205-216 (the list appended is already taken, :193-198)
        if app != 'D':
            def puta(napp, chunks=chunks, first=first, last=last, mtx=mtx):
                out.append(('app:%s' % app, (chunks, first, last, mtx, writers, napp, walker)))
            if app == 'P0':
                if mtx == NULL:
                    if last == NULL:
                        puta('P3', first=c2, mtx=NW)
                    else:
                        puta('P1', mtx=NW)
            elif app == 'P1':  # main: nextChunk then retireChunk; PR 273: retireChunk then nextChunk
                if P273:
                    puta('P2', chunks=setchunk(chunks, last, retire=True))
                else:
                    puta('P2', chunks=setchunk(chunks, last, next=c2))
            elif app == 'P2':
                if P273:
                    puta('P3', chunks=setchunk(chunks, last, next=c2))
                else:
                    puta('P3', chunks=setchunk(chunks, last, retire=True))
            elif app == 'P3':  # lastChunk = the appended list's last chunk; unlock
                puta('D', last=c2, mtx=NULL)
        # ---- walker: remembered-set.c:101-158
        (pc, ch, p, fr, fishy, i, changed, sl, visited, snap, snap0, walkno, cost, nf) = walker
        if pc not in ('END', 'END0', 'CRASH'):
            def putk(npc, ch=ch, p=p, fr=fr, fishy=fishy, i=i, changed=changed, sl=sl, visited=visited,
                     snap=snap, snap0=snap0, walkno=walkno, cost=cost, nf=nf, first=first, last=last, lab=''):
                out.append(('walk:%s' % (lab or pc),
                            (chunks, first, last, mtx, writers, app,
                             (npc, ch, p, fr, fishy, i, changed, sl, visited, snap, snap0, walkno, cost, nf))))

            def visit(v):
                if visited & v:
                    raise Violation('S2: entry visited twice')
                return visited | v

            def begin_pass(nfishy, nvisited, ncost, lab, nsl=sl):
                # checkFishyChunks :72-74: i = numFishyChunks - 1; changed = false
                if not nfishy or nfishy[-1][0] != nsl:
                    raise Violation('I1: the last fishy chunk is not the last chunk scanned')
                if ncost is not None:
                    ncost = (ncost[0], ncost[1] + 1, ncost[2])
                putk('F0', ch=NULL, p=0, fr=0, fishy=nfishy, i=len(nfishy) - 1, changed=False, sl=nsl,
                     visited=nvisited, snap=reach_complete(chunks, first), cost=ncost, lab=lab)

            def add_fishy():
                return fishy + ((ch, p),)

            if pc == 'K0':    # :108
                s0 = reach_complete(chunks, first) if a.c0 else -1
                if first == NULL:
                    putk('END0', snap0=s0, lab='K0 firstChunk NULL: return')
                else:
                    putk('K1', snap0=s0)
            elif pc == 'K1':  # :121
                if first == NULL:
                    putk('P', ch=NULL)
                else:
                    putk('I0', ch=first, fishy=(), sl=NULL)
            elif pc == 'I0':  # :130-131
                f = chunks[ch][1]
                putk('I1' if 0 < f else 'I2', p=0, fr=f)
            elif pc == 'I1':  # :132-136
                v = chunks[ch][0][p]
                if v:
                    nv = visit(v)
                    putk('I1' if p + 1 < fr else 'I2', p=p + 1, visited=nv, lab='I1 visit')
                else:
                    putk('I2', lab='I1 object 0: stop')
            elif pc == 'I2':
                if not P273:  # :137 retireChunk first
                    if chunks[ch][3]:
                        putk('I4', fishy=add_fishy(), lab='I2 retired: fishy')
                    else:
                        putk('I3')
                else:         # PR 273: nextChunk first
                    if chunks[ch][2] == NULL:
                        putk('I4', fishy=add_fishy(), lab='I2 nextChunk NULL: fishy')
                    else:
                        putk('I3')
            elif pc == 'I3':
                if not P273:  # :137 nextChunk == NULL
                    if chunks[ch][2] == NULL:
                        putk('I4', fishy=add_fishy(), lab='I3 nextChunk NULL: fishy')
                    else:
                        putk('I4', nf=nf | (1 << ch), lab='I3 not fishy')
                else:         # PR 273: retireChunk
                    if chunks[ch][3]:
                        putk('I4', fishy=add_fishy(), lab='I3 retired: fishy')
                    else:
                        putk('I3b')
            elif pc == 'I3b':  # PR 273: p < frontier, reloaded
                if p < chunks[ch][1]:
                    putk('I4', fishy=add_fishy(), lab='I3b scan short of the frontier: fishy')
                else:
                    putk('I4', nf=nf | (1 << ch), lab='I3b not fishy')
            elif pc == 'I4':  # :144
                n = chunks[ch][2]
                if n != NULL:
                    putk('I0', ch=n, sl=ch)
                else:
                    begin_pass(fishy, visited, cost, 'I4 nextChunk NULL: checkFishyChunks', nsl=ch)
            elif pc == 'F0':  # :77-79
                c, sc = fishy[i]
                f = chunks[c][1]
                putk('F1' if sc < f else 'F2', ch=c, p=sc, fr=f)
            elif pc == 'F1':  # :82-86
                v = chunks[ch][0][p]
                if v:
                    nv = visit(v)
                    nc = cost
                    if nc is not None:
                        nc = (nc[0], nc[1], nc[2] + 1)
                    putk('F1' if p + 1 < fr else 'F2', p=p + 1, visited=nv, cost=nc, lab='F1 visit')
                else:
                    putk('F2', lab='F1 object 0')
            elif pc == 'F2':  # :87-97
                f = chunks[ch][1]
                if p < f:
                    putk('F1', fr=f, lab='F2 frontier past p: again')
                else:
                    nfishy, nchanged = fishy, changed
                    if p != fishy[i][1]:
                        nfishy = fishy[:i] + ((ch, p),) + fishy[i + 1:]
                        nchanged = True
                    if i > 0:
                        putk('F0', ch=NULL, p=0, fr=0, fishy=nfishy, i=i - 1, changed=nchanged)
                    elif nchanged:
                        # another pass
                        begin_pass(nfishy, visited, cost, 'F2 changed: another pass')
                    else:
                        putk('G', ch=NULL, p=0, fr=0, fishy=nfishy)
            elif pc == 'G':   # :147-148 CC_getLastChunk takes the mutex
                if mtx == NULL:
                    if last != fishy[-1][0]:
                        if FIX:
                            putk('G1', lab='G lastChunk moved: go on (PR 272)')
                        elif a.no_s1:
                            stats['crash'] += 1
                            putk('CRASH', lab='G lastChunk moved: NULL dereference')
                        else:
                            raise Violation('S1: NULL dereference at remembered-set.c:149-150 '
                                            '(a chunk was appended during the walk)')
                    else:
                        putk('P', lab='G lastChunk is the last fishy chunk: the walk ends')
            elif pc == 'G1':  # PR 272: chunk = last fishy chunk's nextChunk
                n = chunks[fishy[-1][0]][2]
                nc = cost
                if nc is not None:
                    nc = (nc[0] + 1, nc[1], nc[2])
                if n == NULL:
                    raise Violation('PR 272: the continuation read nextChunk NULL')
                putk('I0', ch=n, cost=nc)
            elif pc == 'P':   # :153-157 the walk has ended; pop under the mutex
                bad = None
                if snap != -1 and (snap & ~visited) and not a.only_c0:
                    bad = 'C1: an entry complete before the last pass began was not visited'
                if a.c0 and snap0 != -1 and (snap0 & ~visited):
                    bad = 'C0: an entry complete when the walk began was not visited'
                if bad:
                    if a.c1 == 'count':
                        stats['c1_fail'] += 1
                    elif a.c1 == 'nonfishy':
                        # allowed only inside chunks that the walk scanned and did not make fishy
                        missing = (snap if snap != -1 else 0) & ~visited
                        if a.c0 and snap0 != -1:
                            missing |= snap0 & ~visited
                        for c in range(len(chunks)):
                            inc = 0
                            for v in chunks[c][0]:
                                inc |= v
                            if (inc & missing) and not (nf >> c) & 1:
                                raise Violation(bad + ', in chunk %d, which is fishy or was never scanned' % c)
                        stats['c1_fail'] += 1
                    else:
                        raise Violation(bad)
                if cost is not None:
                    r, ps, vf = cost
                    if ps > (r + 1) + vf or r + 1 > len(chunks) or len(fishy) > len(chunks):
                        raise Violation('cost: passes %d rounds %d vfishy %d fishy %d chunks %d'
                                        % (ps, r + 1, vf, len(fishy), len(chunks)))
                    stats['max_rounds'] = max(stats['max_rounds'], r + 1)
                    stats['max_passes'] = max(stats['max_passes'], ps)
                stats['max_fishy'] = max(stats['max_fishy'], len(fishy))
                if mtx == NULL:
                    stats['walk_ends'] += 1
                    if ends is not None:
                        ends.add(repr(st))
                    if walkno < a.walks:
                        putk('K0', ch=NULL, p=0, fr=0, fishy=(), i=0, changed=False, sl=NULL, snap=-1, snap0=-1, nf=0,
                             walkno=walkno + 1, cost=(0, 0, 0) if a.cost else None, first=NULL, last=NULL,
                             lab='P pop; second walk')
                    else:
                        putk('END', ch=NULL, p=0, fr=0, fishy=(), i=0, changed=False, sl=NULL, snap=-1,
                             snap0=-1, cost=None, nf=0, first=NULL, last=NULL, lab='P pop')
        return out

    t0 = time.time()
    parent = {init: None}
    q = deque([init])
    nstates = 0
    live_edges = {} if a.live else None
    terminals = []
    violation = None
    while q:
        st = q.popleft()
        nstates += 1
        if nstates > a.max_states:
            print('TOO MANY STATES'); sys.exit(3)
        try:
            ss = succ(st)
        except Violation as e:
            violation = (str(e), st)
            break
        wpc = st[6][0]
        if not ss:
            done = all(w[0] == 'D' for w in st[4]) and st[5] == 'D'
            if wpc in ('END', 'END0', 'CRASH') and done:
                stats['terminal'] += 1
                if wpc == 'END0':
                    stats['end0'] += 1
                allbits = 0
                for c in st[0]:
                    for v in c[0]:
                        allbits |= v
                if allbits & ~st[6][8]:
                    stats['terminal_unvisited'] += 1
                terminals.append(st)
            else:
                violation = ('D: deadlock', st)
                break
        for lab, s2 in ss:
            if a.live:
                live_edges.setdefault(s2, []).append(st)
            if s2 not in parent:
                parent[s2] = (st, lab)
                q.append(s2)

    cfg = ('variant=%s cap=%d writers=%d k=%d pre=%d appender=%d walks=%d%s%s'
           % (a.variant, CAP, NW, K, a.pre, a.appender, a.walks, ' c0' if a.c0 else '', ' cost' if a.cost else '')
           + (' only-c0' if a.only_c0 else '') + (' c1=%s' % a.c1 if a.c1 != 'strict' else '') + (' no-s1' if a.no_s1 else ''))
    if violation:
        msg, st = violation
        trace = []
        cur = st
        while parent[cur] is not None:
            cur, lab = parent[cur]
            trace.append(lab)
        trace.reverse()
        print('FAIL  %s' % cfg)
        print('  %s' % msg)
        print('  after %d states, %.1f s; shortest run to it, %d steps:' % (nstates, time.time() - t0, len(trace)))
        for n, lab in enumerate(trace, 1):
            print('   %3d %s' % (n, lab))
        print('  state: chunks=%s first=%s last=%s walker=%s' % (st[0], st[1], st[2], st[6][:8]))
        sys.exit(1)
    if ends is not None:
        with open(a.dump_ends, 'w') as f:
            f.write('\n'.join(sorted(ends)) + '\n')
    live = ''
    if a.live:
        # every reachable state can reach a state where the walker has ended
        good = set(s for s in parent if s[6][0] in ('END', 'END0', 'CRASH'))
        dq = deque(good)
        while dq:
            s = dq.popleft()
            for pr in live_edges.get(s, ()):
                if pr not in good:
                    good.add(pr)
                    dq.append(pr)
        if len(good) != len(parent):
            print('FAIL  %s\n  live: %d states cannot reach the walk\'s end' % (cfg, len(parent) - len(good)))
            sys.exit(1)
        live = ' live=ok'
    print('PASS  %s states=%d terminal=%d (unvisited-entries=%d, early-return=%d) walk-ends=%d crashes=%d c1-fail=%d '
          'max-fishy=%d%s%s %.1fs'
          % (cfg, nstates, stats['terminal'], stats['terminal_unvisited'], stats['end0'], stats['walk_ends'],
             stats['crash'], stats['c1_fail'], stats['max_fishy'],
             (' max-rounds=%d max-passes=%d' % (stats['max_rounds'], stats['max_passes'])) if a.cost else '',
             live, time.time() - t0))


if __name__ == '__main__':
    main()
