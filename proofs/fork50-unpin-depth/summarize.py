#!/usr/bin/env python3
"""summarize.py: one line per search of ptrcheck.py's output files.

  python3 summarize.py FILE...        e.g. python3 summarize.py results/round*.txt

For each search: the setting, the scope, the number of states, whether the search completed or stopped at the
state limit, the run length every run up to which was covered, and the first CHAIN, BAD and INVR (the step count
at which each was first found, or "-"). The search's wall time is left out, and "fix3=off" (which round 1's
recorded output predates) is dropped, so that two runs can be compared with diff.
"""
import re
import sys

HEAD = re.compile(r'^(cap=\S+ .*steal-order=\S+): (\d+) states, (.*?)(?:: every run of up to (\d+) steps covered)?, [\d.]+ s$')
VIOL = re.compile(r'^  (CHAIN|BAD|INVR)(?: after (\d+) steps|: none)')


def searches(path):
    cur = None
    with open(path) as f:
        for line in f:
            line = line.rstrip('\n')
            m = HEAD.match(line)
            if m:
                if cur:
                    yield cur
                setting, states, how, steps = m.groups()
                # round 1 was recorded before ptrcheck.py had --fix3; it now prints "fix3=off" there
                setting = setting.replace(' fix3=off', '')
                cur = {'setting': setting, 'states': int(states), 'how': how,
                       'steps': steps or '-', 'CHAIN': '-', 'BAD': '-', 'INVR': '-'}
                continue
            if cur:
                v = VIOL.match(line)
                if v:
                    cur[v.group(1)] = v.group(2) or '-'
                elif not line.startswith('  '):
                    yield cur
                    cur = None
    if cur:
        yield cur


def main(paths):
    n = 0
    complete = 0
    for p in paths:
        for s in searches(p):
            n += 1
            limit = 'state limit reached' in s['how']
            complete += 0 if limit else 1
            print(f"{p}: {s['setting']}: {s['states']} states, "
                  f"{'stopped at the state limit' if limit else s['how']}, "
                  f"runs up to {s['steps']} steps covered; first CHAIN {s['CHAIN']}, BAD {s['BAD']}, INVR {s['INVR']}")
    print(f"searches: {n}; complete: {complete}; stopped at the state limit: {n - complete}")


if __name__ == '__main__':
    main(sys.argv[1:])
