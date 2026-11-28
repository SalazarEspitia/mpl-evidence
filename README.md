# Results

The results branch of this repository: what CI's last run of each folder gave on each platform. Each
commit here is made by `common/results.sh` (`./ev results`), which writes this page with `./ev index --results`;
nothing here is edited by hand. A folder's page on a platform is `FOLDER/PLATFORM.md`, with its tables beside it
(`.results.tsv`, `.runs.tsv`, `.verdict.txt`, and `.run.txt`: the commit and the CI run it came from).
A finding's cell counts the rows that matched its manifest's expectations; only a guard can fail.

| Folder | Kind | `linux-aarch64` |
|---|---|---|
| [`boot-depth0-chunk`](boot-depth0-chunk/) The boot thread's depth-0 chunk: upstream main against fork PR 5 | finding | [11 of 13 rows as expected](boot-depth0-chunk/linux-aarch64.md) (2026-11-28, 3846a7dd1, [run](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46171869314/attempts/1)) |
| [`crash-family-2`](crash-family-2/) Crash family 2: the public remembered sets, upstream main dc5ddf163 against fork PRs 30, 31 and both | finding | [6 of 6 rows as expected](crash-family-2/linux-aarch64.md) (2026-11-28, 3846a7dd1, [run](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46171869314/attempts/1)) |
| [`depth0-root-heap`](depth0-root-heap/) The root heap at depth 0: upstream main against designs A, E and option 1 | finding | [28 of 28 rows as expected](depth0-root-heap/linux-aarch64.md) (2026-11-28, 3846a7dd1, [run](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46171869314/attempts/1)) |
| [`ebr-false-sharing`](ebr-false-sharing/) EBR false sharing: EBR's blocks from malloc against 128-byte aligned | finding | [3 of 3 rows as expected](ebr-false-sharing/linux-aarch64.md) (2026-11-28, 3846a7dd1, [run](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46171869314/attempts/1)) |
| [`gc-statistics`](gc-statistics/) The GC statistics of issue 106: fork PRs 24-29, each against upstream main | finding | [26 of 26 rows as expected](gc-statistics/linux-aarch64.md) (2026-11-28, 3846a7dd1, [run](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46171869314/attempts/1)) |
| [`groups-empty`](groups-empty/) restrictAllocInBlock and big static transfers: upstream main against fork PR 21 | finding | [10 of 10 rows as expected](groups-empty/linux-aarch64.md) (2026-11-28, 3846a7dd1, [run](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46171869314/attempts/1)) |
| [`make-entangled-stack`](make-entangled-stack/) make_entangled's recursion and the C stack: upstream main against fork PR 38 | finding | [7 of 8 rows as expected](make-entangled-stack/linux-aarch64.md) (2026-11-28, 3846a7dd1, [run](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46171869314/attempts/1)) |
| [`refflatten-cas`](refflatten-cas/) refFlatten and compareAndSwap: upstream main against fork PR 37 | finding | [8 of 8 rows as expected](refflatten-cas/linux-aarch64.md) (2026-11-28, 3846a7dd1, [run](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46171869314/attempts/1)) |
| [`retire-dependants`](retire-dependants/) HM_HH_freeAllDependants always retires: upstream main against fork PR 18 | finding | [15 of 15 rows as expected](retire-dependants/linux-aarch64.md) (2026-11-28, 3846a7dd1, [run](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46171869314/attempts/1)) |
| [`splittypes-cas`](splittypes-cas/) splitTypes and compareAndSwap: upstream main against fork PR 10 | finding | [4 of 4 rows as expected](splittypes-cas/linux-aarch64.md) (2026-11-28, 3846a7dd1, [run](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46171869314/attempts/1)) |
| [`stale-suspects`](stale-suspects/) Stale suspect entries: the base against weak cells, the parallel clear, heap placement, and wcspace | finding | [18 of 18 rows as expected](stale-suspects/linux-aarch64.md) (2026-11-28, 3846a7dd1, [run](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46171869314/attempts/1)) |
| [`suite-type-check`](suite-type-check/) | page | [page](suite-type-check/linux-aarch64.md) (2026-11-28, 3846a7dd1, [run](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46171869314/attempts/1)) |
| [`write-barrier-depth`](write-barrier-depth/) Write barrier: an unpin depth deeper than the writing thread (upstream main) | finding | [6 of 6 rows as expected](write-barrier-depth/linux-aarch64.md) (2026-11-28, 3846a7dd1, [run](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46171869314/attempts/1)) |
