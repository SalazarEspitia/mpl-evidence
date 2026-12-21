# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-pr79hang), not for merging. One of four folders that run the same run.sh (1-3 probe on, 4 probe off).
KIND=finding
AREA="hierarchical heap, chunk lists"
UPSTREAM="issue 281"
FORK_PR="79"
UPSTREAM_PR=""
BUILDS="ring-main"
PLATFORMS="linux-aarch64 linux-x86_64"
EXPECTED_MACOS="-"
TITLE="Where the same-mode chunk-list ring comes from (probe off): a ring detector on upstream main d605859d8"
CLAIM="a ring, when one forms, is reported with the splices that made it"
EXPECTED_LINUX="right in every run but a rare ring on aarch64, reported then aborted"
MINUTES="60-80"

EXPECT --soft "same: ring, probe off" 'right=all'
