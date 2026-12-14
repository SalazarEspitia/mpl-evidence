# Fork PR 5's peak memory at procs 4, second run

**Why:** the first run ([`../f5-peak-first/`](../f5-peak-first/)) compared fork PR 5 on its own base (upstream
`main` 5677a3830) with combinations on ad125186b; this run adds fork PR 5 merged onto ad125186b by itself (`fad`).

**How it was run:** temporary branch `tmp-f5-peak`, 2026-12-05, as the first run with `fad` added. Runs
[47565924897](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47565924897) (x86-64) / [47565928043](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47565928043) (aarch64). The x86-64 runner was an AWS host.

**Result:** every run right. Peak memory at procs 4 (median / largest / runs over 64 MB, of 30): x86-64 PR 5 alone 35
/ 338 / 14, `fad` 264 / 394 / 21, `all` 322 / 400 / 27, `rest` 300 / 381 / 20; aarch64 27 / 78 / 1, 17 / 85 / 3,
30 / 142 / 1, 37 / 84 / 3. On the AWS host every build on ad125186b peaked high; later runs found fork PR 5 alone high
on such hosts too, so the host is the main factor, not combining. The cause, CPU contention beside the program, is in
[`../f5-load/`](../f5-load/), [`../f5-late/`](../f5-late/) and [`../f5-harness/`](../f5-harness/).

**Files:** `PLATFORM/boot-depth0-chunk.md` with its `.results.tsv`, `.runs.tsv`, `.run.txt` and `.verdict.txt`. The
rows here are this run's own (`peak4: ...`), without expectations, so the verdict counts none.

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
