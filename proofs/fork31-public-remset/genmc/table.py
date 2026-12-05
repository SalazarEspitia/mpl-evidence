#!/usr/bin/env python3
"""table.py SUMMARY...: the runs of run.sh as a Markdown table, one row per configuration.
A cell is ok (no error), the kind of error, or TIMEOUT, with the number of complete executions; ! marks a result
that was not the expected one."""
import re, sys, os
rows = {}; order = []
here = os.path.dirname(os.path.abspath(__file__))
for path in sys.argv[1:]:
    for line in open(path):
        f = line.split()
        if len(f) < 6:
            continue
        m, name, res, verdict = f[0], f[1], f[3], f[4]
        execs = re.search(r'execs=(\S+)', line).group(1)
        cell = 'ok' if res == 'no-error' else res
        if res == 'ERROR':
            log = os.path.join(here, 'out', '%s-%s.out.txt' % (m, name))
            txt = open(log).read()
            a = re.search(r'Assertion violation: (.*)', txt)
            if 'Non-atomic race' in txt:
                cell = 'race'
            elif a:
                s = a.group(1)
                cell = ('E' if 'fr == BOGUS' in s or 'from == BOGUS' in s else 'R' if 'append-linked' in s
                        else 'Q' if 'p == CAP' in s else 'P' if 'snap' in s else 'G')
            else:
                cell = 'error'
        cell += ' (%s)' % execs
        if verdict != 'as-expected':
            cell += ' !'
        if name not in rows:
            rows[name] = {}; order.append(name)
        rows[name][m] = cell
print('| configuration | rc11 | tso | arm8 | imm |')
print('|---|---|---|---|---|')
for n in order:
    print('| `%s` | %s |' % (n, ' | '.join(rows[n].get(m, '-') for m in ('rc11', 'tso', 'arm8', 'imm'))))
