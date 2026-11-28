# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=guard
TITLE="A concurrent collection unmarks exactly what it marked: upstream PR 246 before and after its merge, and main"
AREA="GC (concurrent collection)"
CLAIM="a concurrent collection unmarked by tracing from the roots again, which misses objects the mutator moved out of reach of the scope; one left marked let the next collection free live children (wrong results, crashes on PR 258's spannable revival); since PR 246 it unmarks the objects it recorded when marking"
UPSTREAM="PR 258 (comment: wrong results on its head)"
FORK_PR="2 (merged)"
UPSTREAM_PR="246 (merged 2026-11-24, 6384f3815)"
BUILDS="up-ddb5 up-6384 main"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="before: mutate wrong or crashed in every run (PR 258's heads, 0 of 8); after and main: right in every run"
EXPECTED_MACOS="before: mutate wrong or crashed in most runs (2 of 14 right), cgc-stale-marks crashes; after and main: right in every run"
MINUTES="1-3"
WATCH_ENV="SIDES=main"   # the watch: main only (a guard is watched by default)

# the fix, as merged and on main: the failure before is a race with the mutator, so the guard asks only that the
# fixed builds never show it, in RUNS (5) and CRUNS (10) runs
EXPECT "mutate, after, *" 'right=all'
EXPECT "mutate, main, *" 'right=all'
EXPECT "cgc-stale-marks, after, *" 'right=all'
EXPECT "cgc-stale-marks, main, *" 'right=all'
# before the merge (soft: a record of the bug)
EXPECT --soft "mutate, before, *" 'bad>=1'
EXPECT --soft "cgc-stale-marks, before, *" 'bad>=1'
