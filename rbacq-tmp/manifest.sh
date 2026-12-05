# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-rbacq),
# not for merging.
KIND=finding
TITLE="Read barrier fast path: the acquire field load (fix-rb-fastpath-acquire) against upstream main ad125186b"
AREA="entanglement, read barrier, memory ordering, code generation"
CLAIM="with the field loaded by an acquire load, the C compiler keeps the header test after it and the witness sees no skip"
UPSTREAM="-"
FORK_PR="-"
UPSTREAM_PR=""
BUILDS="ad12 acq acq2"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="main: x86-64 GCC 15 header first, 1,128-1,447 skips per 10^6 rounds (2026-12-01); acq: field first, no skip"
EXPECTED_MACOS="macOS arm64 (2026-12-04): see tests/rb-acquire in the owner's notes"
MINUTES="15-30"

EXPECT "witness: acq, *" 'right=all'
EXPECT --soft --on linux-x86_64 "witness: main, *" 'bad>=1'
EXPECT "vibe: acq2, *, rbrepro *" 'right=all'
