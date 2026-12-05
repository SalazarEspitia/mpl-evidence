# TEMPORARY branch tmp-combo-pins: open fork PRs tested together (not for merging)

The combination **combo-pins**: fork branch `combo-pins`, commit `bbbaabf5f175c4d3bdf3c62f7400cd737447965a` (tree `026366bd1`), made on
2026-12-05 by `repro/combo-merge.py` in the owner's working repository: upstream main `ad125186b`, then each PR's
head merged in a fixed order. Correctness only (no timing): which bugs go away together, which don't, and whether
new or different failures show up.

**Fork PRs merged (7):**

| fork PR | branch |
|---|---|
| 38 | `fix-make-entangled-worklist` |
| 45 | `fix-lgc-drop-pin-any` |
| 46 | `fix-wb-traverse-null` |
| 50 | `fix-entangled-unpin-depth` |
| 52 | `fix-src-acq-window` |
| 55 | `fix-walk-list-depth` |
| 56 | `fix-root-entry-rfixed` |

**Conflicts resolved by hand** (the same way on every combination branch):

- 38 last, `decheck.c` (`make_entangled`): PR 38's worklist replaces the recursion; what PRs 54, 55 and 56 changed in the recursive version is ported onto it, each only if that PR is in the combination

**Builds redefined as the combination** (`common/refs.sh`, the last definition counts), each a finding's fix build
whose fork PRs are all in it: `mes`, `pin`, `cap`, `w286`, `p52`, `w55`, `r56`. Their rows run on the combination against
expectations written for the PR alone, so a mismatch is a difference the combination makes. `common/lib.sh` adds a
note naming the combination to every folder's table.

**Folders to run** (Linux x86-64 and aarch64 only): lgc-pin-any make-entangled-stack rb-fastpath root-entry-rfixed src-acq walk-list-depth write-barrier-depth-fix write-barrier-null combo-suite.
