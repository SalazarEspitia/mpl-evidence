# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=suspects
TITLE="Stale suspect entries: the base and upstream main against weak cells, the parallel clear, heap placement, and wcspace"
AREA="entanglement, collection, scheduler, memory layout"
CLAIM="suspect entries outlive the chunks they point into (also through the scheduler's parallel clear); a later clear writes into freed or reused memory, and crashes when bit 30 of the heap's addresses is set"
UPSTREAM="issue 260, issue 261"
FORK_PR="36 (weak cells; the hint build is measurement only)"
UPSTREAM_PR="277 (issue 260's local-collection path; merged 2026-11-29, 300aaf276); 278 (the maintainer's, for issue 261's concurrent-collection path; merged 2026-11-30, 8fc581924)"
BUILDS="base up-41db weak-80de hint"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="msvspots: base 32 of 80 right, weak cells 80 of 80; parallel clear: base some crashes, weak cells all right with stale entries dropped; heap placement: bit 30 clear 50 of 50, set 4 of 50, default 24 of 50; wcspace deep: main (dc5ddf163, before 2026-12-21) 18 of 30 right at procs 4, base 3 of 10 at procs 8, weak cells 57 of 60 at procs 4-16"
EXPECTED_MACOS="base mostly right (the heap sits where bit 30 is clear); weak cells all right; heap placement: clear 5 of 5, set 2 of 5, the way to see the bug on a Mac; wcspace: wrong results on every build (a separate finding)"
MINUTES="13-27"

# msvspots: weak cells always right; the base crashes on Linux
EXPECT "msvspots: weak, *" 'right=all'
EXPECT "msvspots: main, *" 'right=all'
EXPECT --soft --on "linux-*" "msvspots: base, *" 'bad>=1'
# the parallel clear: weak cells right, and they met stale entries
EXPECT "parallel clear: weak, *" 'right=all'
EXPECT --soft "parallel clear: stale entries*" 'text~^[1-9]'
# heap placement: bit 30 clear always right; set crashes
EXPECT "heap placement: bit 30 clear*" 'right=all'
EXPECT --soft "heap placement: bit 30 set*" 'bad>=1'
# wcspace: races, so soft, and on Linux only (on macOS the program gives wrong results on every build). Main
# crashes in some runs (in HM_foreachPublic), the base at procs 8 and more (local runs: WC_PROCS="4 8 16"), weak
# cells rarely
EXPECT --soft --on "linux-*" "wcspace: base, deep, procs 8" 'bad>=1'
EXPECT --soft --on "linux-*" "wcspace: base, deep, procs 16" 'bad>=1'
EXPECT --soft --on "linux-*" "wcspace: weak, *" 'bad<=1'
