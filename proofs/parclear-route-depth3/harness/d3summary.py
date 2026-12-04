#!/usr/bin/env python3
"""One line per check from out/py/*.txt: states, exhaustive or capped, seconds, peak MB, verdict.
  d3summary.py OUTDIR preset.variant ...   (in the order given)"""
import sys, re, os
d = sys.argv[1]
print('%-30s %9s %-5s %7s %6s  %s' % ('check', 'states', '', 'seconds', 'MB', 'verdict (steps of the shortest trace)'))
tot = [0, 0.0, 0]
for name in sys.argv[2:]:
    t = open(os.path.join(d, name + '.txt')).read()
    m = re.search(r': (\d+) states, (\d+) transitions, depth (\d+), ([0-9.]+) s, (exhaustive|CAPPED)', t)
    mb = re.search(r'peak memory (\d+) MB', t)
    fails = ['%s(%s)' % (a, b) for a, b in re.findall(r'^-- FAILS (\S+) \((\d+) steps', t, re.M)]
    notes = ['%s(%s)' % (a, b) for a, b in re.findall(r'^-- NOTE (\S+) \((\d+) steps', t, re.M)]
    seen = ['%s(%s)' % (a.replace('SEEN-', ''), b) for a, b in re.findall(r'^-- SEEN (\S+) \((\d+) steps', t, re.M)]
    st = re.search(r'steps offered: (.*); peak', t).group(1)
    tot[0] += int(m.group(1)); tot[1] += float(m.group(4)); tot[2] = max(tot[2], int(mb.group(1)))
    print('%-30s %9s %-5s %7s %6s  %s%s%s' % (name, m.group(1), '' if m.group(5) == 'exhaustive' else 'CAP', m.group(4), mb.group(1),
          ' '.join(fails) or 'holds', ('  NOTE ' + ' '.join(notes)) if notes else '', ('  SEEN ' + ' '.join(seen)) if seen else ''))
    print('%-30s   %s' % ('', st))
print('total: %d checks, %d states, %.0f s of search, largest peak %d MB' % (len(sys.argv) - 2, tot[0], tot[1], tot[2]))
