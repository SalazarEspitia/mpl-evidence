# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-u32), not for merging.
KIND=finding
AREA="concurrent collection, debug runtime"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="up-45d6 dbghb-45d6 up-3305"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_MACOS="-"
TITLE="A large live heap in the debug runtime: main before and after PR 320, and fork PR 84"
CLAIM="the old main hangs; fork PR 84 and the new main finish"
EXPECTED_LINUX="the old main hangs; fork PR 84 and the new main finish"
MINUTES="10-25"
