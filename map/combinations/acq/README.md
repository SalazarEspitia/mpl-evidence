# acq: fork PR 52's ordering chain

**Fork PRs:** 51, 52, 54, 57 (with 43), 59 (with 58). Why this set, the predictions and the discussion: [`../../combinations.md`](../../combinations.md).

**How it was run:** upstream `main` ad125186b with the fork PRs' heads merged in a fixed order, on the fork as branch `combo-acq`; run on the temporary mpl-evidence branch `tmp-combo-acq` (not merged), where every finding's fix build whose fork PRs are all in the combination is the combination, against the expectations written for the PR alone. `combo-suite` compares MLton's regression suite and MPL's 13 examples on `main` and the combination. 2026-12-05; 2 to 8 runs per row.

**Runs:** [47555327506](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555327506) (x86-64) / [47555329976](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555329976) (aarch64).

**Result:** As predicted, on both platforms. Issue 287's program is right in 15 of 15 runs in `src-acq`'s group A on each platform and in 8 of 8 at procs 4 and 8 in `rb-fastpath`, where `main` crashed or was wrong in 12 of 15 runs on x86-64 and 10 of 15 on aarch64. The compare-and-swap repair, the lost store, the suite and the examples hold.

**Rows that matched their expectations:** 69 of 75 rows on x86-64, 71 of 76 on aarch64 (6 folders). The others are only (E), fork PR 54's rows that are now right, and (U).

**Files:** `PLATFORM/FOLDER.md` per finding and `PLATFORM/combo-suite.md`, each with its `.results.tsv`, `.runs.tsv`,
`.run.txt` and `.verdict.txt` (see [`../README.md`](../README.md)).

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
