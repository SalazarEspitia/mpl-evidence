# Fork PR 5's peak memory at procs 4, first run

**Why:** in [`../all/`](../all/), one run of three of fork PR 5's procs-4 peak reached 289 MB on x86-64, where fork
PR 5 alone had stayed at or under 44 MB.

**How it was run:** temporary branch `tmp-f5-peak`, 2026-12-05: `top-ref` at procs 4, 30 runs per build, interleaved:
fork PR 5 alone (on upstream `main` 5677a3830), `all` and `rest`. Runs [47565066508](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47565066508) (x86-64) / [47565068624](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47565068624) (aarch64).
The x86-64 runner was an Azure host.

**Result:** every run right. Peak memory at procs 4 (median / largest / runs over 64 MB, of 30): x86-64 PR 5 alone 19
/ 44 / 0, `all` 20 / 73 / 1, `rest` 19 / 59 / 0; aarch64 43 / 82 / 6, 49 / 89 / 11, 51 / 92 / 11. The combinations
peak like fork PR 5 alone.

**Files:** `PLATFORM/boot-depth0-chunk.md` with its `.results.tsv`, `.runs.tsv`, `.run.txt` and `.verdict.txt`. The
rows here are this run's own (`peak4: ...`), without expectations, so the verdict counts none.

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
