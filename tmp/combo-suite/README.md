# TEMPORARY branch tmp-combo-all: open fork PRs tested together (not for merging)

The combination **combo-all**: fork branch `combo-all`, commit `2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf` (tree `14876ebb3`), made on
2026-12-05 by `repro/combo-merge.py` in the owner's working repository: upstream main `ad125186b`, then each PR's
head merged in a fixed order. Correctness only (no timing): which bugs go away together, which don't, and whether
new or different failures show up.

**Fork PRs merged (27):**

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
| 38 | `fix-make-entangled-worklist` |
| 39 | `gc-ebr-align` |
| 40 | `fix-proc-init-release` |
| 43 | `lgc-cas-writeback` |
| 44 | `fix-maybe-request-cc-merge-depth` |
| 45 | `fix-lgc-drop-pin-any` |
| 46 | `fix-wb-traverse-null` |
| 47 | `fix-refp-cas-gcc14` |
| 48 | `fix-cc-pop-chunklist-size` |
| 50 | `fix-entangled-unpin-depth` |
| 51 | `fix-ebr-ordering` |
| 52 | `fix-src-acq-window` |
| 53 | `fix-realref-cas` |
| 54 | `fix-hdr-atomics` |
| 55 | `fix-walk-list-depth` |
| 56 | `fix-root-entry-rfixed` |
| 57 | `fix-cas-forwarded` (contains 43 and 52) |
| 59 | `fix-rb-fastpath-release` (contains 58) |

**Conflicts resolved by hand** (the same way on every combination branch):

- 54 after 57, `hierarchical-heap-collection.c` (`markAndAdd`'s two write-backs): PR 57's CAS write-back stays; a full barrier, it also gives PR 54's release
- 47 after 52, `c-chunk.h` (`RefP_cas`, `ArrayP_cas`): PR 47's `Objptr` parameter with PR 52's `Assignable_casObjptr`
- 50 after 54, `decheck.c` (`manage_entangled`): PR 50's two caps, then PR 54's relaxed header load
- 38 last, `decheck.c` (`make_entangled`): PR 38's worklist replaces the recursion; what PRs 54, 55 and 56 changed in the recursive version is ported onto it, each only if that PR is in the combination

**Builds redefined as the combination** (`common/refs.sh`, the last definition counts), each a finding's fix build
whose fork PRs are all in it: `f5`, `mes`, `cf2-a`, `cf2-b`, `cf2-ab`, `bfix-ab300`, `d0-a`, `gcs-24`, `gcs-25`, `gcs-26`, `gcs-27`, `gcs-28`, `gcs-29`, `ge`, `st`, `rd`, `lcw`, `pin`, `cap`, `w286`, `p52`, `rr`, `rr47`, `hdr`, `hdr52`, `w55`, `r56`, `f57`, `rbf`, `p52rbf`, `ebr`. Their rows run on the combination against
expectations written for the PR alone, so a mismatch is a difference the combination makes. `common/lib.sh` adds a
note naming the combination to every folder's table.

**Folders to run** (Linux x86-64 and aarch64 only): boot-depth0-chunk cas-forwarded crash-family-2 depth0-root-heap ebr-false-sharing gc-statistics groups-empty header-atomics lgc-pin-any lost-store make-entangled-stack rb-fastpath realref-cas retire-dependants root-entry-rfixed splittypes-cas src-acq walk-list-depth write-barrier-cc-rootlist write-barrier-depth-fix write-barrier-null combo-suite.
