#!/usr/bin/env python3
"""table.py OUT...: walk.py's result lines as a Markdown table."""
import re, sys
print('| configuration | expected | result | states | shortest failing schedule |')
print('|---|---|---|---|---|')
for path in sys.argv[1:]:
    lines = open(path).read().split('\n')
    for i, line in enumerate(lines):
        m = re.match(r'(\S+)\s+expect=(\S+)\s+(\S+)\s+(\S+)\s+states=(\d+)\s+final=\d+\s*(.*)', line)
        if not m:
            continue
        name, exp, res, verdict, states, detail = m.groups()
        steps = ''
        if i + 1 < len(lines):
            s = re.search(r'shortest schedule \((\d+) steps\)', lines[i + 1])
            if s:
                steps = s.group(1) + ' steps'
        if res == 'VIOLATION':
            res = 'fails ' + detail.split(':')[0]
        elif res == 'INCOMPLETE':
            res = 'incomplete: no failure in the first %s states' % format(int(states) - 1, ',')
        if verdict == 'UNEXPECTED':
            res += ' !'
        print('| `%s` | %s | %s | %s | %s |' % (name, exp, res, format(int(states), ','), steps))
