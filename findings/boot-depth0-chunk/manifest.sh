# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=depth0
TITLE="The boot thread's depth-0 chunk: upstream main against fork PR 5"
AREA="GC, scheduler"
CLAIM="after the boot the program keeps allocating in the never-collected root heap's chunk, so a top-level ref keeps every value stored into it; fork PR 5 gives the thread a fresh depth-1 chunk right after the boot's setDepth"
UPSTREAM="issue 115 (related)"
FORK_PR="5 (branch fix-boot-depth0-chunk)"
UPSTREAM_PR="297 (merged 2026-12-20, c19004b8c)"
BUILDS="main f5-2ce5"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="top-ref peak: main 543 MB (procs 1), 558-582 (procs 4); the fix 3-4 MB at procs 1, and at procs 4 below main in every run (7-8 MB on a 16-core machine; on 4-core CI hosts a median of 9 MB since the harness runs nothing beside the program, and before that a median of 14-43 MB on most hosts and, on AWS Intel hosts, 40-60% of the runs at 100-405 MB); 2000 log lines against 0; the stress test as MLton's on both"
EXPECTED_MACOS="main 546 MB (procs 1), 484-494 (procs 4); the fix 4-8 MB; the rest as on Linux"
MINUTES="1-3"
WATCH=yes          # main's rows run on main (the fix is built too: the peak rows compare the two)

# every program prints the right result on both builds
EXPECT "top-ref, *" 'right=all'
EXPECT "stress *" 'right=all'
# main keeps every value, the fix doesn't: not a race, so hard
EXPECT "top-ref peak memory, procs 1" 'text~fix at most 64 MB: yes' 'text~main above 64 MB: yes'
EXPECT "top-ref peak memory, procs [34]" 'text~every fix run below every main run: yes'
EXPECT --soft "top-ref peak memory, procs [34]" 'text~fix median at most 64 MB: yes'
EXPECT "remembered downptr 0->1 lines*" 'text~^main [1-9][0-9]*, fix 0$'
