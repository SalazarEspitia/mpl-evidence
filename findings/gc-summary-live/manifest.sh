# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=guard
TITLE="gc-summary's live statistics and its JSON: upstream PR 255 before and after its merge, and main"
AREA="GC statistics"
CLAIM="gc-summary printed MLton counters MPL never updates (always 0) and none of MPL's, and its JSON form ended with \", }\"; since PR 255 it prints the local and concurrent collection counters, and the JSON parses"
UPSTREAM="issue 106 (part)"
FORK_PR="9 (merged)"
UPSTREAM_PR="255 (merged 2026-11-20, 18add3dc5)"
BUILDS="up-2543 up-18ad main"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="before: 0 live counter lines, 6 always-0 ones, the JSON doesn't parse; after and main: 4 live lines, none always 0, the JSON parses"
EXPECTED_MACOS="the same as on Linux"
MINUTES="1"
WATCH_ENV="SIDES=main"   # the watch: main only (a guard is watched by default)

# the fix, as merged and on main (deterministic: the summary's format)
EXPECT "gc-summary text, after" 'right=all'
EXPECT "gc-summary text, main" 'right=all'
EXPECT "gc-summary json, after" 'right=all'
EXPECT "gc-summary json, main" 'right=all'
EXPECT "gc-summary text, after: counter lines" 'text~live counters per run:( [1-9][0-9]*)+; of always-0 counters:( 0)+$'
EXPECT "gc-summary text, main: counter lines" 'text~live counters per run:( [1-9][0-9]*)+; of always-0 counters:( 0)+$'
EXPECT "gc-summary json, after: the JSON file" 'text~^per run: parses(; parses)*$'
EXPECT "gc-summary json, main: the JSON file" 'text~^per run: parses(; parses)*$'
# before the merge (soft: a record of the bug)
EXPECT --soft "gc-summary text, before: counter lines" 'text~live counters per run:( 0)+;'
EXPECT --soft "gc-summary json, before: the JSON file" "text~doesn't parse"
