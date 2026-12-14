# g1b: the map's group 1, with fork PR 59

**Fork PRs:** 38, 43, 45, 46, 50, 52, 54, 55, 56, 57, 59. Why this set, the predictions and the discussion: [`../../combinations.md`](../../combinations.md).

**How it was run:** upstream `main` ad125186b with the fork PRs' heads merged in a fixed order, on the fork as branch `combo-g1b`; run on the temporary mpl-evidence branch `tmp-combo-g1b` (not merged), where every finding's fix build whose fork PRs are all in the combination is the combination, against the expectations written for the PR alone. `combo-suite` compares MLton's regression suite and MPL's 13 examples on `main` and the combination. 2026-12-05; 2 to 8 runs per row.

**Runs:** [47555318404](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555318404) (x86-64) / [47555320578](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555320578) (aarch64).

**Result:** As predicted. All 12 folders hold on both platforms; the suite and examples are the same as `main`'s. Issue 287's program is right in every run (15 of 15 and 8 of 8 per row), on x86-64 too. [`../g1a/`](../g1a/) gave the same results row by row.

**Rows that matched their expectations:** 136 of 143 rows on x86-64, 141 of 144 on aarch64 (12 folders). The others are only (E), fork PR 54's and fork PR 52's rows that the group now makes right, and (U).

**Files:** `PLATFORM/FOLDER.md` per finding and `PLATFORM/combo-suite.md`, each with its `.results.tsv`, `.runs.tsv`,
`.run.txt` and `.verdict.txt` (see [`../README.md`](../README.md)).

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
