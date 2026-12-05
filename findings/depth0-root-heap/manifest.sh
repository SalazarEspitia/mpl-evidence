# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=depth0
TITLE="The root heap at depth 0: upstream main against designs A, E and option 1"
AREA="GC, scheduler"
CLAIM="the root heap is never collected, so a sequential program, or what runs before the scheduler boots, keeps all it allocates; three designs (fork PRs 23, 34, 35) collect it, with MLton's outputs"
UPSTREAM="issue 115"
FORK_PR="23 (design A), 34 (E), 35 (option 1)"
UPSTREAM_PR="250 (closed, an earlier design)"
BUILDS="main d0-a d0-e d0-o1"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="main 1.6 GB to over 4 GB in every case; each design 3-236 MB, its output MLton's (boot: main's)"
EXPECTED_MACOS="main 1.5 GB to past the cap; each design 4-236 MB, outputs as on Linux"
MINUTES="2-4"
WATCH=yes          # main's rows run on main (the designs are built too: the peak rows compare them)

# each design: MLton's output, and small
EXPECT "*, A (PR 23)" 'right=all'
EXPECT "*, E (PR 34)" 'right=all'
EXPECT "*, option 1 (PR 35)" 'right=all'
EXPECT "*, peak memory (MB)" 'text~the designs under 300 MB: yes'
# main keeps everything: not a race, so hard
EXPECT "*, peak memory (MB)" 'text~main above 1000 MB: yes'
