#!/usr/bin/env python3
"""Witness harness on the unchanged check.py (imported from argv[1]): the shortest trace to a
collection of T that runs below a clear's depth and claims that depth, with entries out.
  wit.py DIR preset variant"""
import sys
sys.path.insert(0, sys.argv[1])
import check as C
orig = C.Model.lgc
def lgc(self, st, thief=False):
    res = orig(self, st, thief)
    if not thief and res:
        cur = C.tdepth(st)
        for f in st[C.FR]:
            if f[2] in ('taken', 'done') and (f[3] or f[4]) and cur > f[0]:
                for r in res:
                    if ('depths %d..' % f[0]) in r[0] or any(('depths %d..' % k) in r[0] for k in range(1, f[0])):
                        r[2].append(('SEEN-lgc-from-below-claims-clear-depth',
                                     'T at depth %d collects the clear\'s depth %d with entries out' % (cur, f[0])))
    return res
C.Model.lgc = lgc
p, v = sys.argv[2], sys.argv[3]
cfg = dict(C.BASECFG); cfg.update(C.PRESETS[p]); cfg['bud'] = dict(C.PRESETS[p]['bud']); cfg.update(C.VARIANTS[v])
r = C.run(cfg, 8000000, False)
print('== %s.%s: %d states, %s' % (p, v, r['states'], 'CAPPED' if r['capped'] else 'exhaustive'))
for name in ('SEEN-lgc-from-below-claims-clear-depth',):
    if name in r['viol']:
        detail, tr = r['viol'][name]
        print('-- SEEN %s (%d steps): %s' % (name, len(tr), detail))
        for i, lab in enumerate(tr, 1):
            print('     %2d. %s' % (i, lab))
    else:
        print('-- never: ' + name)
