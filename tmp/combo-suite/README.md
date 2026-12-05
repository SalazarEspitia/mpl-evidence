# TEMPORARY branch tmp-combo-rest: open fork PRs tested together (not for merging)

The combination **combo-rest**: fork branch `combo-rest`, commit `bfaa2be056a2f42ce37a78131db5ade8f0f756ff` (tree `75956e313`), made on
2026-12-05 by `repro/combo-merge.py` in the owner's working repository: upstream main `ad125186b`, then each PR's
head merged in a fixed order. Correctness only (no timing): which bugs go away together, which don't, and whether
new or different failures show up.

**Fork PRs merged (16):**

| fork PR | branch |
|---|---|
| 5 | `fix-boot-depth0-chunk` |
| 10 | `fix-splittypes-cas` |
| 18 | `hh-retire-dependants` |
| 21 | `fix-groups-empty` |
| 23 | `gc-depth0-before-scheduler` |
| 28 | `gc-retire-dead-stats (with 24-27 under it)` |
| 29 | `gc-stat-counter-fixes` |
| 30 | `fix-foreach-public-appended` |
| 31 | `fix-public-remset-publish` |
| 39 | `gc-ebr-align` |
| 40 | `fix-proc-init-release` |
| 44 | `fix-maybe-request-cc-merge-depth` |
| 47 | `fix-refp-cas-gcc14` |
| 48 | `fix-cc-pop-chunklist-size` |
| 51 | `fix-ebr-ordering` |
| 53 | `fix-realref-cas` |

**Conflicts resolved by hand** (the same way on every combination branch):

- none: the PRs merge cleanly

**Builds redefined as the combination** (`common/refs.sh`, the last definition counts), each a finding's fix build
whose fork PRs are all in it: `f5`, `cf2-a`, `cf2-b`, `cf2-ab`, `bfix-ab300`, `d0-a`, `gcs-24`, `gcs-25`, `gcs-26`, `gcs-27`, `gcs-28`, `gcs-29`, `ge`, `st`, `rd`, `rr`, `rr47`, `ebr`. Their rows run on the combination against
expectations written for the PR alone, so a mismatch is a difference the combination makes. `common/lib.sh` adds a
note naming the combination to every folder's table.

**Folders to run** (Linux x86-64 and aarch64 only): boot-depth0-chunk crash-family-2 depth0-root-heap ebr-false-sharing gc-statistics groups-empty realref-cas retire-dependants splittypes-cas write-barrier-cc-rootlist combo-suite.
