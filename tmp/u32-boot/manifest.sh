# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-u32), not for merging.
KIND=finding
AREA="concurrent collection, debug runtime"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="up-45d6 up-3305"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_MACOS="-"
TITLE="Programs without the scheduler, or with work before it: main before and after PR 321"
CLAIM="the old main never collects them; the new one does"
EXPECTED_LINUX="the old main never collects them; the new one does"
MINUTES="5-15"
