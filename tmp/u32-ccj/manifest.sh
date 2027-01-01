# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-u32), not for merging.
KIND=finding
AREA="concurrent collection, debug runtime"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="ccj-main-41db ccj-up313"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_MACOS="-"
TITLE="The forced push into a finished collection's root list: main before and after PR 313"
CLAIM="the old main crashes; the new one is right in every run"
EXPECTED_LINUX="the old main crashes; the new one is right in every run"
MINUTES="15-30"

EXPECT "*: up313" 'right=all'
EXPECT "*: up313-dbg" 'right=all'
EXPECT --soft "uaf: main" 'crashed>=1'
