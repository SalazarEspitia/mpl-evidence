# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=guard
TITLE="The GC_state passed, not looked up: upstream PRs 263-266 before and after their merges, and main"
AREA="runtime (refactoring)"
CLAIM="the runtime functions issue 256 lists take the GC_state from their caller instead of a thread-local lookup; no behaviour changes: the parallel lock test, the examples and the suite run as before"
UPSTREAM="issue 256 (comment)"
FORK_PR="14, 15, 16, 17 (merged)"
UPSTREAM_PR="263, 264, 265, 266 (merged 2026-11-25; 265 5d04f4f8f, 266 b15d33857, 263 1db6cf8d8, 264 73b576a61)"
BUILDS="up-bd82 up-73b5 main"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="every build: the lock test right, the examples 13 of 13 in each flavour, before and after identical run by run"
EXPECTED_MACOS="the same as on Linux"
MINUTES="5-10"
WATCH_ENV="SIDES=main"   # the watch: main only (a guard is watched by default)

# no behaviour change: after and main right everywhere, and the same as before (deterministic outputs)
EXPECT "parallel lock, after, *" 'right=all'
EXPECT "parallel lock, main, *" 'right=all'
EXPECT "examples, after" 'right=all'
EXPECT "examples, main" 'right=all'
EXPECT "examples, before against after*" 'text~^identical'
EXPECT "regression suite, before against after" 'text~^identical'
# before the merges: the same results (soft: it is the reference, not what the guard guards)
EXPECT --soft "parallel lock, before, *" 'right=all'
EXPECT --soft "examples, before" 'right=all'
