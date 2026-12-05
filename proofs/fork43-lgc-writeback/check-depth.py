#!/usr/bin/env python3
"""check-depth.py: exhaustive check of the local collection's write-back protocol against one storing/reading task.

Explores every interleaving of one local collection (both phases and the free) of task Y with a task W that
does up to K operations (entangled reads through the read barrier, stores through the write barrier, and with
the argument "cas" the ML compare-and-swap) on the objects it can reach, on three collectors: main (plain
write-back in markAndAdd), fix (fork PR 43, compare-and-swap) and ideal (a field's load, relocation and
write-back are one atomic step), and compares them.   Usage: check-depth.py [K] [cas] Sequentially consistent steps, one shared access per step; weak memory is genmc/wb.c's job.
Code lines: see README.md (upstream main ad125186b).

The search is depth-first: a state's depth is its depth in the search tree, set when it is first found,
which can be more than the length of a shortest run to it. So the "shortest" runs this script prints are the
shortest in that tree: upper bounds on the shortest runs. check-breadth.py searches the same model
breadth-first and gives the shortest runs; the states, their counts and the verdicts are the same.

Objects: D (Y's entangled object: pinned, remembered, two fields), A and B (Y's, unpinned, one field each;
A's field holds B), A' and B' (their copies, made by the collection), X (W's own object, out of scope).
"""
import sys, itertools, collections

D, A, B, A1, B1, X = range(6)
NAMES = ["D", "A", "B", "A'", "B'", "X"]
NONE = -1
NF = [2, 1, 1, 1, 1, 0]
FOFF = [0, 2, 3, 4, 5, 6]          # field index base per object
COPY = {A: A1, B: B1}
FROM = (D, A, B)

def fi(o, i): return FOFF[o] + i

def explore(variant, dinit, root, K, atomic_rb, with_cas=False, midread=False):
    fix = (variant == 'fix')
    ideal = (variant == 'ideal')
    fields0 = [dinit[0], dinit[1], B, NONE, NONE, NONE]
    # midread: issue 287's shape: W has loaded A from D's field (assign.c:44) and not yet pinned it; the field
    # was then overwritten (D holds X)
    hdr0 = ('P', 'U', 'U', 'N', 'N')     # D pinned; copies not allocated
    C0 = ('rem', 0, (), None, None, False, frozenset(), frozenset(), (), root, frozenset(), False)
    #     pc, remidx, worklist, cur, f, site2, marked, keep, p2queue, root, p2copies, freed?
    W0 = ('r_hdr', K, frozenset([D]), A) if midread else ('idle', K, frozenset([D]), None)
    s0 = (tuple(fields0), tuple(fields0), hdr0, (D,), C0, W0, frozenset())
    seen = {s0}
    todo = [s0]
    terminals = set()
    proj_all = set()
    lost_states = 0
    lost_example = None
    parent = {s0: None}

    def freed_set(C, hdr):
        # hhc.c:735-747: a from-space chunk that is not kept is freed, unless a first-phase relocation marked it
        # retireChunk (:1301): then it is retired to EBR and stays readable (its header is a forwarding pointer)
        if not C[11]: return frozenset()
        return frozenset(o for o in FROM if o not in C[7] and not (hdr[o] == 'F' and COPY[o] not in C[10]))

    def resolve(v, hdr):
        while v in COPY and hdr[v] == 'F':
            v = COPY[v]
        return v

    def succ(s):
        fields, ghost, hdr, rem, C, W, flags = s
        out = []
        pc, remidx, wl, cur, f, site2, marked, keep, p2q, rootv, p2c, done = C
        freed = freed_set(C, hdr)
        # ---------------- collector ----------------
        def mk(fields=fields, ghost=ghost, hdr=hdr, rem=rem, flags=flags, **kw):
            c = dict(pc=pc, remidx=remidx, wl=wl, cur=cur, f=f, site2=site2, marked=marked, keep=keep,
                     p2q=p2q, rootv=rootv, p2c=p2c, done=done)
            c.update(kw)
            Cn = (c['pc'], c['remidx'], c['wl'], c['cur'], c['f'], c['site2'], c['marked'], c['keep'],
                  c['p2q'], c['rootv'], c['p2c'], c['done'])
            return (fields, ghost, hdr, rem, Cn, W, flags)
        def sethdr(o, h):
            l = list(hdr); l[o] = h; return tuple(l)
        def setf(t, idx, v):
            l = list(t); l[idx] = v; return tuple(l)
        def docopy(o):
            c = COPY[o]
            fl = setf(fields, fi(c, 0), fields[fi(o, 0)])
            gh = setf(ghost, fi(c, 0), ghost[fi(o, 0)])
            return c, fl, gh
        if not done:
            if pc == 'rem':
                if remidx == len(rem):
                    out.append(('C:phase1-end', mk(pc='p2', p2q=(('root',),))))
                else:
                    e = rem[remidx]
                    if hdr[e] != 'P' or e in (A1, B1):
                        out.append(('C:rem-skip', mk(remidx=remidx + 1)))
                    else:
                        out.append(('C:rem-scan %s' % NAMES[e],
                                    mk(remidx=remidx + 1, marked=marked | {e}, keep=keep | {e},
                                       wl=((e, 0),), pc='pop')))
            elif pc == 'pop':
                if not wl:
                    out.append(('C:wl-empty', mk(pc='rem')))
                else:
                    o, i = wl[-1]
                    if i >= NF[o]:
                        out.append(('C:wl-pop', mk(wl=wl[:-1])))
                    else:
                        v = fields[fi(o, i)]
                        nwl = wl[:-1] + ((o, i + 1),)
                        if v in (NONE, X, A1, B1):
                            out.append(('C:load %s.%d=%s skip' % (NAMES[o], i, v), mk(wl=nwl)))
                        else:
                            out.append(('C:load %s.%d=%s' % (NAMES[o], i, NAMES[v]),
                                        mk(wl=nwl, cur=(o, i), f=v, pc='hdr')))
            elif pc == 'hdr':
                h = hdr[f]
                if h == 'F':
                    out.append(('C:hdr fwd', mk(pc='wb', site2=False)))
                elif f in marked:
                    out.append(('C:hdr marked', mk(pc='pop')))
                elif h == 'P':
                    out.append(('C:hdr pinned keep', mk(pc='pop', marked=marked | {f}, keep=keep | {f},
                                                        wl=wl + ((f, 0),))))
                else:
                    out.append(('C:hdr unpinned', mk(pc='cas')))
            elif pc == 'cas':
                if hdr[f] == 'U':
                    c, fl, gh = docopy(f)
                    h2 = sethdr(f, 'F'); l = list(h2); l[c] = 'U'; h2 = tuple(l)
                    out.append(('C:copy+cas ok', mk(fields=fl, ghost=gh, hdr=h2, pc='wb', site2=True)))
                else:
                    out.append(('C:cas failed keep', mk(pc='pop', marked=marked | {f}, keep=keep | {f},
                                                        wl=wl + ((f, 0),))))
            elif pc == 'wb':
                c = COPY[f]
                idx = fi(*cur)
                if fix and fields[idx] != f:
                    fl = fields; lab = 'C:wb CAS FAILED'
                else:
                    fl = setf(fields, idx, c); lab = 'C:wb %s.%d:=%s' % (NAMES[cur[0]], cur[1], NAMES[c])
                out.append((lab, mk(fields=fl, pc='pop', wl=(wl + ((c, 0),)) if site2 else wl)))
            elif pc == 'p2':
                if not p2q:
                    out.append(('C:free', mk(pc='end', done=True)))
                else:
                    slot = p2q[0]
                    v = rootv if slot == ('root',) else fields[fi(*slot)]
                    if v in (NONE, X, A1, B1):
                        out.append(('C:p2 skip', mk(p2q=p2q[1:])))
                    else:
                        out.append(('C:p2 load %s' % NAMES[v], mk(f=v, pc='p2hdr')))
            elif pc == 'p2hdr':
                h = hdr[f]
                if h == 'F':
                    out.append(('C:p2 fwd', mk(pc='p2wb')))
                elif f in marked:
                    out.append(('C:p2 marked', mk(pc='p2', p2q=p2q[1:])))
                elif h == 'P':
                    fl2 = flags if f in keep else flags | {'pinned_not_kept'}
                    out.append(('C:p2 pinned', mk(flags=fl2, pc='p2', p2q=p2q[1:])))
                else:
                    out.append(('C:p2 unpinned', mk(pc='p2fwd')))
            elif pc == 'p2fwd':
                fl2 = flags if hdr[f] == 'U' else flags | {'pin_overwritten'}
                c, fl, gh = docopy(f)
                h2 = sethdr(f, 'F'); l = list(h2); l[c] = 'U'; h2 = tuple(l)
                out.append(('C:p2 copy+plain fwd', mk(fields=fl, ghost=gh, hdr=h2, flags=fl2, pc='p2wb',
                                                      p2c=p2c | {c}, p2q=p2q + ((c, 0),))))
            elif pc == 'p2wb':
                slot = p2q[0]
                c = COPY[f]
                if slot == ('root',):
                    out.append(('C:p2 wb root', mk(rootv=c, pc='p2', p2q=p2q[1:])))
                else:
                    out.append(('C:p2 wb field', mk(fields=setf(fields, fi(*slot), c), pc='p2', p2q=p2q[1:])))
        if ideal and not done and pc in ('hdr', 'cas', 'wb'):
            return out            # the ideal collector: one field's load, relocation and write-back are one step
        # ---------------- W ----------------
        wpc, left, held, wp = W
        def mkw(Wn, fields=fields, ghost=ghost, hdr=hdr, rem=rem, flags=flags):
            return (fields, ghost, hdr, rem, C, Wn, flags)
        def pin_atomic(p, hdr, rem, flags):
            while True:
                if p in freed:
                    return p, hdr, rem, flags | {'uaf'}
                h = hdr[p]
                if h == 'F': p = COPY[p]; continue
                if h == 'P': return p, hdr, rem, flags
                return p, sethdr(p, 'P'), rem + (p,), flags
        if wpc == 'idle' and left > 0:
            for o in sorted(held):
                for i in range(NF[o]):
                    if o in freed:
                        out.append(('W:access freed', mkw(('idle', left - 1, held, None), flags=flags | {'uaf'})))
                        continue
                    # entangled read o.i
                    v = fields[fi(o, i)]
                    if v in (NONE, X):
                        out.append(('W:read %s.%d=%s' % (NAMES[o], i, v), mkw(('idle', left - 1, held, None))))
                    elif atomic_rb:
                        p, h2, r2, f2 = pin_atomic(v, hdr, rem, flags)
                        out.append(('W:read+pin %s.%d=%s' % (NAMES[o], i, NAMES[p]),
                                    mkw(('idle', left - 1, held | {p}, None), hdr=h2, rem=r2, flags=f2)))
                    else:
                        out.append(('W:load %s.%d=%s' % (NAMES[o], i, NAMES[v]), mkw(('r_hdr', left - 1, held, v))))
                    # ML compare-and-swap o.i: expect e (a value W holds), new X (c-chunk.h:87-107)
                    if with_cas:
                        for e in sorted(held):
                            f2 = flags
                            if fields[fi(o, i)] == e:
                                out.append(('W:cas %s.%d %s->X done' % (NAMES[o], i, NAMES[e]),
                                            mkw(('idle', left - 1, held, None),
                                                fields=setf(fields, fi(o, i), X), ghost=setf(ghost, fi(o, i), X))))
                            else:
                                res = resolve(fields[fi(o, i)], hdr)   # Assignable_decheckObjptr follows forwarding
                                if res == e:
                                    f2 = f2 | {'cas_false_success'}
                                out.append(('W:cas %s.%d %s->X NOT done, result %s' % (NAMES[o], i, NAMES[e], NAMES[res] if res >= 0 else res),
                                            mkw(('idle', left - 1, held, None), flags=f2)))
                    # store o.i := val
                    for val in sorted(held | {X}):
                        f2 = flags
                        if o in p2c and not done:
                            f2 = f2 | {'store_into_phase2_copy'}
                        out.append(('W:store %s.%d:=%s' % (NAMES[o], i, NAMES[val]),
                                    mkw(('idle', left - 1, held, None),
                                        fields=setf(fields, fi(o, i), val), ghost=setf(ghost, fi(o, i), val),
                                        flags=f2)))
        elif wpc == 'r_hdr':
            if wp in freed:
                out.append(('W:hdr of freed', mkw(('idle', left, held | {wp}, None), flags=flags | {'uaf'})))
            else:
                h = hdr[wp]
                if h == 'F':
                    out.append(('W:follow fwd', mkw(('r_hdr', left, held, COPY[wp]))))
                elif h == 'P':
                    out.append(('W:already pinned', mkw(('idle', left, held | {wp}, None))))
                else:
                    out.append(('W:hdr unpinned', mkw(('r_cas', left, held, wp))))
        elif wpc == 'r_cas':
            if wp in freed:
                out.append(('W:cas on freed', mkw(('idle', left, held | {wp}, None), flags=flags | {'uaf'})))
            elif hdr[wp] == 'U':
                out.append(('W:pin %s' % NAMES[wp], mkw(('r_rem', left, held, wp), hdr=sethdr(wp, 'P'))))
            else:
                out.append(('W:pin cas failed', mkw(('r_hdr', left, held, wp))))
        elif wpc == 'r_rem':
            out.append(('W:remember %s' % NAMES[wp], mkw(('idle', left, held | {wp}, None), rem=rem + (wp,))))
        return out

    def lost(s):
        fields, ghost, hdr, rem, C, W, flags = s
        freed = freed_set(C, hdr)
        for o in (D, A, B, A1, B1):
            if hdr[o] in ('F', 'N') or o in freed: continue
            for i in range(NF[o]):
                if resolve(fields[fi(o, i)], hdr) != resolve(ghost[fi(o, i)], hdr):
                    return (o, i)
        return None

    def project(s):
        fields, ghost, hdr, rem, C, W, flags = s
        return (fields, ghost, hdr, rem, W, C[9], freed_set(C, hdr), flags)

    def final_flags(s):
        fields, ghost, hdr, rem, C, W, flags = s
        freed = freed_set(C, hdr)
        fl = set(flags)
        for o in (D, A, B, A1, B1):
            if hdr[o] == 'N' or o in freed or hdr[o] == 'F': continue
            for i in range(NF[o]):
                v = fields[fi(o, i)]
                if v in freed: fl.add('dangling_field')
                elif v in COPY and hdr[v] == 'F': fl.add('stale_field')
        for v in W[2]:
            if v in freed: fl.add('dangling_held')
        if C[9] in freed: fl.add('dangling_root')
        return frozenset(fl)

    nsteps = 0
    while todo:
        s = todo.pop()
        proj_all.add(project(s))
        l = lost(s)
        if l is not None:
            lost_states += 1
            if lost_example is None or depth_of(parent, s) < depth_of(parent, lost_example):
                lost_example = s
        nx = succ(s)
        nsteps += len(nx)
        C, W = s[4], s[5]
        if C[11] and W[0] == 'idle':
            terminals.add((project(s), final_flags(s), l is not None))
        for lab, t in nx:
            if t not in seen:
                seen.add(t); parent[t] = (s, lab); todo.append(t)
    termstate = {}
    for st in seen:
        if st[4][11] and st[5][0] == 'idle':
            termstate.setdefault((project(st), final_flags(st), lost(st) is not None), st)
    return dict(states=len(seen), steps=nsteps, terminals=terminals, proj=proj_all, lost=lost_states, termstate=termstate,
                lost_example=lost_example, parent=parent, project=project, seen=seen)

def depth_of(parent, s):
    d = 0
    while parent[s] is not None:
        s = parent[s][0]; d += 1
    return d

def trace(parent, s):
    t = []
    while parent[s] is not None:
        s, lab = parent[s]; t.append(lab)
    return list(reversed(t))

def main():
    K = int(sys.argv[1]) if len(sys.argv) > 1 else 3
    with_cas = len(sys.argv) > 2 and sys.argv[2] == 'cas'
    ok = True
    tot = collections.Counter()
    HOLE = {'pin_overwritten', 'store_into_phase2_copy', 'uaf', 'pinned_not_kept', 'dangling_held', 'dangling_field'}
    print("K=%d (W's operations)%s. Per exploration: states, terminal states, states with a lost store, and how"
          " many terminal states carry each flag" % (K, ", with the ML compare-and-swap" if with_cas else ""))
    configs = [(arb, dinit, root, False) for arb in (False, True) for dinit in ((A, A), (A, B)) for root in (NONE, A, B)]
    configs += [(False, (X, X), root, True) for root in (NONE, A)]
    if True:
        if True:
            for atomic_rb, dinit, root, midread in configs:
                res = {}
                for variant in ('main', 'fix', 'ideal'):
                    r = explore(variant, dinit, root, K, atomic_rb, with_cas, midread)
                    res[variant] = r
                    flags = collections.Counter()
                    for p, fl, lo in r['terminals']:
                        for x in fl: flags[x] += 1
                        if lo: flags['LOST_STORE'] += 1
                    name = "%-5s rb=%s D=(%s,%s) root=%s%s" % (variant, "atomic" if atomic_rb else "steps ",
                                                           NAMES[dinit[0]], NAMES[dinit[1]], NAMES[root] if root >= 0 else "-",
                                                           " midread" if midread else "")
                    print("%-40s states=%-8d terminals=%-7d lost=%-6d %s" % (
                        name, r['states'], len(r['terminals']), r['lost'], dict(sorted(flags.items()))))
                    tot['states_' + variant] += r['states']
                    tot['runs'] += 1
                m, f, d = res['main'], res['fix'], res['ideal']
                # 1. the bug on main; none with the fix outside issue 287's window
                if m['lost'] == 0: ok = False; print("  UNEXPECTED: main loses no store")
                for nm, r in (('fix', f), ('ideal', d)):
                    if r['lost'] != 0:
                        bad = [t for t in r['terminals'] if t[2] and not (t[1] & HOLE)]
                        if atomic_rb or bad:
                            ok = False; print("  UNEXPECTED: %s loses a store:" % nm, " ; ".join(trace(r['parent'], r['lost_example'])))
                        else:
                            tot['lost_in_window_' + nm] += r['lost']
                            print("  %s: lost-store states only in runs with a late pin (issue 287's window): %s" % (
                                nm, " ; ".join(trace(r['parent'], r['lost_example']))))
                # 2. terminal states: fix = ideal, and fix within main
                a, b, c = f['terminals'] - m['terminals'], f['terminals'] - d['terminals'], d['terminals'] - f['terminals']
                extra_p = f['proj'] - m['proj']
                print("  terminal states: fix within main %s (%d extra); fix within ideal %s (%d extra); ideal within fix %s (%d extra)" % (
                    "yes" if not a else "NO", len(a), "yes" if not b else "NO", len(b), "yes" if not c else "NO", len(c)))
                if a or c or (b and not with_cas): ok = False
                for nm, ex, r in (('fix not in main', a, f), ('fix not in ideal', b, f), ('ideal not in fix', c, d)):
                    if ex:
                        t = min(ex, key=lambda t: depth_of(r['parent'], r['termstate'][t]))
                        print("    %s, first: %s  flags %s" % (nm, " ; ".join(trace(r['parent'], r['termstate'][t])), sorted(t[1])))
                tot['extra_intermediate'] += len(extra_p)
                if extra_p:
                    st = min((st for st in f['seen'] if f['project'](st) in extra_p), key=lambda st: depth_of(f['parent'], st))
                    print("  intermediate states of the fix that main has not: %d; the first: %s" % (
                        len(extra_p), " ; ".join(trace(f['parent'], st))))
                # 3. with the atomic read barrier: no flag with the fix (but the compare-and-swap's)
                if atomic_rb:
                    badf = [t for t in f['terminals'] if (t[1] - {'cas_false_success'}) or t[2]]
                    print("  fix, atomic barrier: terminal states with a hole flag or a lost store: %d" % len(badf))
                    if badf: ok = False
                for nm, r in (('main', m), ('fix', f), ('ideal', d)):
                    ex = [st for st in r['seen'] if 'cas_false_success' in st[6]]
                    if ex and dinit == (A, A) and root == NONE and atomic_rb:
                        st = min(ex, key=lambda st: depth_of(r['parent'], st))
                        print("  %s: shortest false success of the compare-and-swap: %s" % (nm, " ; ".join(trace(r['parent'], st))))
                if midread:
                    for nm, r in (('main', m), ('fix', f)):
                        for flag in ('pin_overwritten', 'pinned_not_kept', 'store_into_phase2_copy'):
                            ex = [st for st in r['seen'] if flag in st[6]]
                            if ex:
                                st = min(ex, key=lambda st: depth_of(r['parent'], st))
                                print("  %s: shortest %s: %s" % (nm, flag, " ; ".join(trace(r['parent'], st))))
                if dinit == (A, A) and root == NONE and not atomic_rb:
                    print("  main's shortest lost store:", " ; ".join(trace(m['parent'], m['lost_example'])))
                    for nm, r in (('main', m), ('fix', f)):
                        ex = [st for st in r['seen'] if 'store_into_phase2_copy' in st[6]]
                        if ex:
                            st = min(ex, key=lambda st: depth_of(r['parent'], st))
                            print("  %s: shortest store into a phase-2 copy: %s" % (nm, " ; ".join(trace(r['parent'], st))))
    print("total: %d explorations; states: main %d, fix %d, ideal %d; intermediate states of the fix that main has not: %d" % (
        tot['runs'], tot['states_main'], tot['states_fix'], tot['states_ideal'], tot['extra_intermediate']))
    print("RESULT:", "all checks passed" if ok else "SOME CHECK FAILED")
    sys.exit(0 if ok else 1)

if __name__ == '__main__':
    main()
