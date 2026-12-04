#!/usr/bin/env python3
"""Coverage harness on the unchanged check.py: the shortest trace to a step whose label contains a given text.
  cover.py DIR preset variant [budget=N ...] TEXT...   (budget=N changes one budget of the preset)"""
import sys
sys.path.insert(0, sys.argv[1])
import check as C
over = dict((a.split('=')[0], int(a.split('=')[1])) for a in sys.argv[4:] if a.split('=')[0] in C.BUDN and '=' in a)
texts = [a for a in sys.argv[4:] if not (a.split('=')[0] in C.BUDN and '=' in a)]
orig = C.Model.succ
def succ(self, st):
    out = orig(self, st)
    res = []
    for lab, s2, v in out:
        add = [('SEEN-%d' % i, t) for i, t in enumerate(texts) if t in lab]
        res.append((lab, s2, v + add) if add else (lab, s2, v))
    return res
C.Model.succ = succ
p, v = sys.argv[2], sys.argv[3]
cfg = dict(C.BASECFG); cfg.update(C.PRESETS[p]); cfg['bud'] = dict(C.PRESETS[p]['bud']); cfg.update(C.VARIANTS[v])
cfg['bud'].update(over)
if over:
    print('budgets changed: %r' % over)
r = C.run(cfg, 8000000, False)
fails = [k for k in r['viol'] if not k.startswith('SEEN') and k not in ('T1', 'SplitOdd')]
print('== %s.%s: %d states, %s, %s' % (p, v, r['states'], 'CAPPED' if r['capped'] else 'exhaustive', 'FAILS ' + ' '.join(fails) if fails else 'every property holds'))
for i, t in enumerate(texts):
    k = 'SEEN-%d' % i
    if k in r['viol']:
        print('-- reached in %d steps: %r' % (len(r['viol'][k][1]), t))
        print('      last step: ' + r['viol'][k][1][-1][:230])
    else:
        print('-- NEVER: %r' % t)
