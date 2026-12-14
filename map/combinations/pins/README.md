# pins: the pinning fixes

**Fork PRs:** 38, 45, 46, 50, 52, 55, 56. Why this set, the predictions and the discussion: [`../../combinations.md`](../../combinations.md).

**How it was run:** upstream `main` ad125186b with the fork PRs' heads merged in a fixed order, on the fork as branch `combo-pins`; run on the temporary mpl-evidence branch `tmp-combo-pins` (not merged), where every finding's fix build whose fork PRs are all in the combination is the combination, against the expectations written for the PR alone. `combo-suite` compares MLton's regression suite and MPL's 13 examples on `main` and the combination. 2026-12-05; 2 to 8 runs per row.

**Runs:** [47555332448](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555332448) (x86-64) / [47555334592](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555334592) (aarch64).

**Result:** As predicted. The pinning folders (PIN_ANY, the root entry, walk change (a), the cap, the debug write barrier, fork PR 38's worklist) hold on both platforms, and so do the suite and examples. Without the fast-path fix (58/59), issue 287's program is still wrong on x86-64 in 5 of 15 runs in `src-acq` and 1 of 8 per procs count in `rb-fastpath`; `-fno-tree-sink` (15 of 15 right) and fork PR 52 with 58 (16 of 16) rule out a different bug. Right everywhere on aarch64.

**Rows that matched their expectations:** 108 of 113 rows on x86-64, 111 of 112 on aarch64 (9 folders). The others are (E), (U), and one small (D): fork PR 52 alone failed only at procs 8 on x86-64, and with the pinning PRs also at procs 2 (1 of 5) and 4 (2 of 5), the same wrong result that `-fno-tree-sink` removes; 5 runs per row can't tell chance from a shift in timing.

**Files:** `PLATFORM/FOLDER.md` per finding and `PLATFORM/combo-suite.md`, each with its `.results.tsv`, `.runs.tsv`,
`.run.txt` and `.verdict.txt` (see [`../README.md`](../README.md)).

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
