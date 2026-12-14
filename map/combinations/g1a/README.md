# g1a: the map's group 1, with fork PR 58 in place of 59

**Fork PRs:** 38, 43, 45, 46, 50, 52, 54, 55, 56, 57, 58. Why this set, the predictions and the discussion: [`../../combinations.md`](../../combinations.md).

**How it was run:** upstream `main` ad125186b with the fork PRs' heads merged in a fixed order, on the fork as branch `combo-g1a`; run on the temporary mpl-evidence branch `tmp-combo-g1a` (not merged), where every finding's fix build whose fork PRs are all in the combination is the combination, against the expectations written for the PR alone. `combo-suite` compares MLton's regression suite and MPL's 13 examples on `main` and the combination. 2026-12-05; 2 to 8 runs per row.

**Runs:** [47555322989](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555322989) (x86-64) / [47555325272](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555325272) (aarch64).

**Result:** As predicted, and the same as [`../g1b/`](../g1b/) row by row: option A (58) and option B (59) look the same on hardware. All 12 folders hold on both platforms; issue 287's program is right in every run.

**Rows that matched their expectations:** 137 of 143 rows on x86-64, 140 of 144 on aarch64 (12 folders). The others are only (E) and (U), as in `g1b`.

**Files:** `PLATFORM/FOLDER.md` per finding and `PLATFORM/combo-suite.md`, each with its `.results.tsv`, `.runs.tsv`,
`.run.txt` and `.verdict.txt` (see [`../README.md`](../README.md)).

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
