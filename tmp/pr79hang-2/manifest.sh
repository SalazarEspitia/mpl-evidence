# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-pr79hang), not for merging. One of two folders (this is part 2) that run the same run.sh, to fit the 90-minute job limit.
KIND=finding
AREA="write barrier, concurrent collection"
UPSTREAM="issue 281"
FORK_PR="79"
UPSTREAM_PR=""
BUILDS="hng-main hng-pr79"
PLATFORMS="linux-aarch64 linux-x86_64"
EXPECTED_MACOS="-"
TITLE="The rare debug-runtime hang in cc-rootlist-entangled's same mode: upstream main d605859d8 against fork PR 79, 50 runs each, with stack dumps"
CLAIM="the hang is on both builds at about the same rate; a hang's stack dump says where"
EXPECTED_LINUX="right in every run but a few hangs on aarch64, on both builds; no crash, no wrong result"
MINUTES="30-60"

EXPECT "same: pr79" 'crashed=0' 'wrong=0'
EXPECT --soft "same: pr79" 'right=all'
EXPECT --soft "same: main" 'crashed=0' 'wrong=0' 'right=all'
