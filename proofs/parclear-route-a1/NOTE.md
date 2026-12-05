# NOTE: `proofs/parclear-route-a1/` (2026-12-03)

A copy of mpl-evidence `proofs/parclear-route/` (origin/main 81e819316) with two variants that drop assumption A1
("an entry is added only for an object whose chunk is live, and stays live during the add"), on the owner's word
("present the cheaper one line variant dropping the A1 assumption").

- `check.py`: E's entangled read may also read an object the program has dropped (reach False), with
  `A1=False`; variants `main-noA1`, `route-noA1`. Run: `./runpy.sh "<9 presets>" "main-noA1
  route-noA1"` (`results/py-table.txt`; the full outputs, in `out/py/`, are not published).
- Result: `route-noA1` holds in all 9 presets; `main-noA1` fails exactly as `main` does (mixed: the same 1,126,454
  states). Reason: in the model E's read pins and adds in one step, and a collection is one step, so the pin and the
  count keep the chunk. The one-line variant is vacuous.
- The independent review of the same day (private notes, not published; finding 3) found the
  meaningful version: the concurrent sweep in two steps, as in the C (count read `concurrent-collection.c:1030`,
  free `:1071`), plus adds on unreachable objects: `FreeLive@CC` and `FreeZero@CC` in 4 steps (`ccd`) and 5
  (`drift`), `P1@parclear` in 8 and 9, with the route. With the split sweep and A1 kept, no `FreeLive`, `FreeZero` or `P1` failure appears, but the harness prints `SplitOdd` on `drift` (6 steps) and `ccd` (5 steps), with the route: the sweep decides to free a block, the thread's last join and a local collection of depth 1 free it first, and the sweep's pending free then finds it gone. The harness drops that free and does not explore further. We read this as an artefact of the model, which has no "collection in progress" state (the runtime keeps a heap under a concurrent collection apart at the join), and not as a double free in the code; no run shows that. Its harness, copied
  here: `review-split/` (`exp.py`, `run1.sh`, `model/check.py`, and its outputs in `results/`).
- Meaning: A1 is what lets the models treat the sweep's read-then-free and the add's mark-count-store as single
  steps. On main it fails in issue 287's pattern; fork PR 52 fixes that on macOS. The route doesn't touch it.
