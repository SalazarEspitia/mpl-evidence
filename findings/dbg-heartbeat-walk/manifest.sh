# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=standalone
TITLE="The debug runtime hangs with a large live heap at the default heartbeat: upstream main 45d66a4e0 against fork PR 84"
AREA="debug runtime, heartbeat signal handler, assertions"
CLAIM="with assertions on, the heartbeat's signal handler walks every chunk of the interrupted thread's heap; with many chunks the walks take longer than the heartbeat's period and the program hardly advances. With 100 MB live, main doesn't finish and fork PR 84, which leaves those walks out while the handler runs, does. Release builds have no walks"
UPSTREAM="-"
FORK_PR="84 (branch fix-dbg-heartbeat-walk)"
UPSTREAM_PR="-"
BUILDS="up-45d6 dbghb-45d6"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="GitHub's runners (2026-12-27), 100 MB live, 90 s limit: main finished 0 of 3 runs on each architecture, fork PR 84 3 of 3 (median 7 s on x86-64, 9 s on aarch64). This folder (2026-12-28): the same, and with a longer heartbeat (heartbeat-us 5000) main finished 3 of 3 on each"
EXPECTED_MACOS="not on CI here (chunks are 16 KiB there, so it takes a larger heap); the owner's Mac, 300 MB live, 60 s limit: main 0 of 3, fork PR 84 3 of 3 in 7 s each"
MINUTES="8-15"

EXPECT "100 MB live, default heartbeat: 84" 'right=all'
EXPECT "100 MB live, default heartbeat: main" 'bad>=1'
EXPECT "10 MB live, default heartbeat: *" 'right=all'
EXPECT --soft "100 MB live, heartbeat-us 5000: main" 'right=all'
