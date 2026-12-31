# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=depth0
TITLE="TextIO streams opened and closed by parallel tasks: crashes, lost output and memory on upstream main"
AREA="basis library (TextIO), barriers, root heap"
CLAIM="the basis keeps its list of open streams in a ref in the root heap, whose objects the barriers skip; a task that closes a stream stores a copy of the list that points at other tasks' stream records, their next local collections move those, and the program crashes. The list's updates aren't atomic either, so output left for the exit to flush can be lost, and a closed stream stays in memory until exit. The lists behind addExnMessager and atExit have the same gap"
UPSTREAM="issue 318; issue 115 (related)"
FORK_PR="-"
UPSTREAM_PR="-"
BUILDS="up-45d6"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="GitHub's runners (2026-12-30, procs 4): write, read and lock right in 0 of 10 runs in every row on both; posix and outside 10 of 10; the forced order 4 of 10 on x86-64 and 5 of 10 on aarch64, its control 10 of 10; lost output in 0 of 10 runs on x86-64 and 1 of 10 on aarch64; the addExnMessager and atExit writes lost in 10 of 10; 523 MB after 60,000 output streams. The issue's program before this folder, on main 41dbc1ad9, x86-64: right in 0 of 60 runs"
EXPECTED_MACOS="the owner's Mac (2026-12-30, procs 4 and 8): write, read and lock right in 0 of 10 runs in every row; posix and outside 10 of 10; the forced order 0 of 10, its control 10 of 10; lost output in 3 of 10 runs at procs 4 and 10 of 10 at procs 8; the addExnMessager and atExit writes lost in 10 of 10; 320 MB after 60,000 output streams"
MINUTES="5-20"

EXPECT "posix, *" 'right=all'
EXPECT "outside, *" 'right=all'
EXPECT "write, procs 1" 'right=all'
EXPECT "lost output, procs 1" 'right=all'
EXPECT "forced order, control, *" 'right=all'
EXPECT "write, procs [48]" 'bad>=1'
EXPECT "read, procs [48]" 'bad>=1'
EXPECT "*, debug runtime, *" 'bad>=1'
EXPECT "lock, *" 'bad>=1'
EXPECT "forced order, procs 4" 'bad>=1'
EXPECT --soft "lost output, procs [48]" 'bad>=1'
EXPECT "*'s list, *" 'bad>=1'
EXPECT "memory, out, *" 'text~more than 64 MB: yes'
EXPECT "memory, in, *" 'text~more than 64 MB: yes'
EXPECT "memory, posix, *" 'text~more than 64 MB: no'
