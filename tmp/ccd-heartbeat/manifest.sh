# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-ccd), not for merging.
KIND=finding
AREA="concurrent collection"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="up-45d6 ccd-p84"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_MACOS="-"
TITLE="Fork PR 84: 100 MB live in the debug runtime at the default heartbeat"
CLAIM="main hangs on 4 KiB chunks; fork PR 84 finishes"
EXPECTED_LINUX="main hangs on 4 KiB chunks; fork PR 84 finishes"
MINUTES="5-10"
