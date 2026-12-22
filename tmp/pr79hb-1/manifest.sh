# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-pr79hang), not for merging. One of four folders that run the same run.sh (1, 2: heartbeat 5000 us; 3: 250; 4: 100).
KIND=finding
AREA="scheduler heartbeat, debug runtime"
UPSTREAM="issue 281"
FORK_PR="79"
UPSTREAM_PR=""
BUILDS="ring2-main"
PLATFORMS="linux-aarch64 linux-x86_64"
EXPECTED_MACOS="-"
TITLE="Is the same-mode debug hang a heartbeat stall? Debug runtime, the ccjoin probe on, heartbeat-us 5000"
CLAIM="the hang needs a heartbeat that is short for the machine: none at 5000 us, common at 250 and 100 us"
EXPECTED_LINUX="at 5000 us right in every run; at 250 and 100 us stalls"
MINUTES="50-80"

EXPECT --soft "same: debug, probe on, heartbeat 5000 us" 'right=all'
