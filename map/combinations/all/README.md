# all: the 27 open code PRs

**Fork PRs:** all 27 of `g1b` and `rest`. Why this set, the predictions and the discussion: [`../../combinations.md`](../../combinations.md).

**How it was run:** upstream `main` ad125186b with the fork PRs' heads merged in a fixed order, on the fork as branch `combo-all`; run on the temporary mpl-evidence branch `tmp-combo-all` (not merged), where every finding's fix build whose fork PRs are all in the combination is the combination, against the expectations written for the PR alone. `combo-suite` compares MLton's regression suite and MPL's 13 examples on `main` and the combination. 2026-12-05; 2 to 8 runs per row.

**Runs:** [47555313561](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555313561) (x86-64) / [47555316283](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555316283) (aarch64).

**Result:** As predicted: every fix row that held for its own combination holds here on both platforms, and issue 287's program is right in every run. One run of fork PR 5's procs-4 peak reached 289 MB on x86-64; [`../f5-peak-first/`](../f5-peak-first/) and [`../f5-peak-second/`](../f5-peak-second/) followed it up.

**Rows that matched their expectations:** 253 of 269 rows on x86-64, 261 of 270 on aarch64 (22 folders). The others are the same (E) and (U) as `g1b` and `rest`, and fork PR 5's own rows.

**Files:** `PLATFORM/FOLDER.md` per finding and `PLATFORM/combo-suite.md`, each with its `.results.tsv`, `.runs.tsv`,
`.run.txt` and `.verdict.txt` (see [`../README.md`](../README.md)).

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
