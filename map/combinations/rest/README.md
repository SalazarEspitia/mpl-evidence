# rest: the 16 open code PRs outside group 1

**Fork PRs:** 5, 10, 18, 21, 23, 28 (with 24-27), 29, 30, 31, 39, 40, 44, 47, 48, 51, 53. Why this set, the predictions and the discussion: [`../../combinations.md`](../../combinations.md).

**How it was run:** upstream `main` ad125186b with the fork PRs' heads merged in a fixed order, on the fork as branch `combo-rest`; run on the temporary mpl-evidence branch `tmp-combo-rest` (not merged), where every finding's fix build whose fork PRs are all in the combination is the combination, against the expectations written for the PR alone. `combo-suite` compares MLton's regression suite and MPL's 13 examples on `main` and the combination. 2026-12-05; 2 to 8 runs per row.

**Runs:** [47555336940](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555336940) (x86-64) / [47555339119](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555339119) (aarch64).

**Result:** As predicted: no interaction found. The statistics PRs (26 of 26 rows), the depth-0 design (fork PR 23, 28 of 28), `groups-empty`, `splittypes-cas`, `retire-dependants`, fork PR 39's EBR alignment and fork PR 44's CC root list hold on both platforms. Issue 274's crash (class C) and `wcspace`'s other crashes remain, as with the PRs alone.

**Rows that matched their expectations:** 120 of 130 rows on x86-64, 124 of 130 on aarch64 (11 folders). The others are (E): fork PR 53's GCC 15 build (fork PR 47 is here), `crash-family-2`'s class A (fork PR 30 is here), three suite tests (two new tests, and `ref-flatten-cas` fixed by fork PR 47); (U); and fork PR 5's own rows (peak memory at procs 4, the debug runtime's stress at 120 s), which fail on CI with fork PR 5 alone too (see `combinations.md`, "Fork PR 5's own rows").

**Files:** `PLATFORM/FOLDER.md` per finding and `PLATFORM/combo-suite.md`, each with its `.results.tsv`, `.runs.tsv`,
`.run.txt` and `.verdict.txt` (see [`../README.md`](../README.md)).

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
