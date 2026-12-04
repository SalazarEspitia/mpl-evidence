#!/usr/bin/env python3
"""Review experiments on a copy of check.py (unchanged); patches are applied here at run time.
  exp.py e1            LGC steps offered while a clear set is out, per preset, variant route
  exp.py noa1          adds allowed for unreachable objects (A1 dropped, adds still atomic)
  exp.py split         the CC sweep in two steps: read count (cc.c:1030), then free (cc.c:1071)
  exp.py split-noa1    both
optional 2nd arg: presets (space separated); 3rd: variant (default route)
"""
import sys
sys.path.insert(0, sys.argv[1])
import check as C
mode = sys.argv[2]
presets = sys.argv[3].split() if len(sys.argv) > 3 else sorted(C.PRESETS)
variant = sys.argv[4] if len(sys.argv) > 4 else 'route'
CAP = 3000000
rep = C.rep
RE, BL, FR, HE = C.RE, C.BL, C.FR, C.HE
CDI = 12

stats = {}
orig_lgc = C.Model.lgc
def lgc_count(self, st):
    res = orig_lgc(self, st)
    out = False
    for i, f in enumerate(st[FR]):
        if f[2] in ('taken', 'done', 'needset') :
            out = True
    k = 'lgc_in_window' if out else ('lgc_frame_set' if st[FR] else 'lgc_outside')
    real = [r for r in res if not r[0].startswith('BOUND')]
    stats[k] = stats.get(k, 0) + len(real)
    return res

def mk_noa1(orig):
    def f(self, st):
        out = list(orig(self, st))
        for oid, r in enumerate(st[RE]):
            if r is False:
                st2 = rep(st, RE, rep(st[RE], oid, True))
                for lab, s2, v in orig(self, st2):
                    if ('o%d' % oid) not in lab:
                        continue
                    s2 = rep(s2, RE, rep(s2[RE], oid, False))
                    stats['noa1_steps'] = stats.get('noa1_steps', 0) + 1
                    out.append(('[A1 dropped: o%d is unreachable] %s' % (oid, lab), s2, v))
        return out
    return f

orig_cc = C.Model.cc_sweeps
def cc_split(self, st):
    out = []
    CD = st[CDI]
    for lab, s2, v in orig_cc(self, st):
        if lab.startswith('H: EBR'):
            out.append((lab, s2, v))
        elif lab.startswith('H: CC sweep frees block'):
            b = int(lab.split('block ')[1].split()[0])
            key = (b, st[BL][b][2])
            if key not in CD:
                out.append(('H: CC: block %d has nothing marked and its count reads 0 (cc.c:1030)' % b,
                            rep(st, CDI, CD | {key}), []))
    for (b, g) in sorted(CD):
        bl = st[BL][b]
        if bl[0] != 1 or bl[2] != g:
            out.append(('H: CC: block %d already gone' % b, rep(st, CDI, CD - {(b, g)}), [('SplitOdd', 'decided block freed by another collector')]))
            continue
        viols = []
        if self.c['keep']:
            blocks = self.free_block(st[BL], st, b, 'CC', viols)
        else:
            blocks = self.free_block_nocount(st[BL], st, b, 'CC', viols)
        out.append(('H: CC frees block %d, decided earlier (cc.c:1071)' % b,
                    rep(rep(st, BL, blocks), CDI, CD - {(b, g)}), viols))
    return out

orig_init = C.mk_initial
def init13(cfg):
    return orig_init(cfg) + (frozenset(),)

if mode == 'e1':
    C.Model.lgc = lgc_count
if mode in ('noa1', 'split-noa1'):
    C.Model.tadd = mk_noa1(C.Model.tadd)
    C.Model.e_actions = mk_noa1(C.Model.e_actions)
    C.Model.wbe = mk_noa1(C.Model.wbe)
if mode in ('split', 'split-noa1'):
    C.Model.cc_sweeps = cc_split
    C.mk_initial = init13

for p in presets:
    stats.clear()
    cfg = dict(C.BASECFG); cfg.update(C.PRESETS[p]); cfg['bud'] = dict(C.PRESETS[p]['bud']); cfg.update(C.VARIANTS[variant])
    r = C.run(cfg, CAP, False)
    print('== %s %s.%s: %d states, %d transitions, %.1f s, %s; %s' % (
        mode, p, variant, r['states'], r['trans'], r['secs'], 'CAPPED' if r['capped'] else 'exhaustive',
        ', '.join('%s=%d' % kv for kv in sorted(stats.items()))))
    if not r['viol']:
        print('   every property holds')
    for name, (detail, tr) in sorted(r['viol'].items()):
        print('-- FAILS %s (%d steps): %s' % (name, len(tr), detail))
        for i, lab in enumerate(tr, 1):
            print('     %2d. %s' % (i, lab))
    sys.stdout.flush()
