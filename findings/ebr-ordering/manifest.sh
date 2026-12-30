# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=ebr
TITLE="EBR memory ordering: a stress test of ebr.c on hardware, upstream main ad125186b against fork PR 51"
AREA="EBR, memory ordering"
CLAIM="ebr.c's plain epoch and announcement accesses let EBR free a retired object while another processor still uses it: shown on hardware with ebr.c alone, on AArch64 (both shapes) and under TSO (the quiescent exit, hhEBR's); not shown in an MPL program; fork PR 51's orders remove it in these runs"
UPSTREAM="issue 274 (a comment)"
FORK_PR="51 (branch fix-ebr-ordering)"
UPSTREAM_PR="298 (merged 2026-12-09, 1928961be)"
# no MPL build: run.sh fetches ebr.c of up:ad125186b and fork:953e54630 and compiles it into harness.c
BUILDS=""
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="GitHub's runners (2026-12-02, 4 cores), 42 runs per build: main failed in 18 of 42 on aarch64 (sb rows; mp only with the delay technique) and 13 of 42 on x86-64 (sb rows only, never mp); the fix 0 of 42 on each; ctl-sc 0 of 27"
EXPECTED_MACOS="Apple M5 Pro (2026-12-02, shared), arm64 and x86-64 under Rosetta 2: main failed in 35 of 108 runs (arm64 24 of 54: sb1, sb3, mp1, mp3, mp3-nolag; Rosetta 11 of 54: sb only, sb0 without the delay technique 5 of 8); the fix 0 of 108; ctl-sc 0 of 78"
MINUTES="10-30"

# The fix and the all-seq_cst control must never fail; the no-protection control must always fail.
EXPECT "*, fix, *" 'right=all'
EXPECT "*, ctl-sc, *" 'right=all'
EXPECT "*, ctl-skipcheck, *" 'crashed=all'
# Main's rows are the finding (a race): soft. Each was seen failing on that platform on 2026-12-02.
EXPECT --soft "*, ctl-twobags, *" 'crashed=all'
EXPECT --soft "sb[13], 1+1, main, *" 'crashed>=1'
EXPECT --soft --on 'linux-*' "sb0*, 1+1, main, *" 'crashed>=1'
EXPECT --soft --on 'darwin-arm64' "mp[13]*, 1+1, main, arm64" 'crashed>=1'
EXPECT --soft --on 'linux-aarch64' "mp3*, 1+1, main, *" 'crashed>=1'
# Under TSO the model allows no early free in the message-passing shape: main's mp rows never failed there.
EXPECT --soft --on 'linux-x86_64' "mp*, main, *" 'right=all'
EXPECT --soft --on 'darwin-arm64' "mp*, main, x86_64" 'right=all'
