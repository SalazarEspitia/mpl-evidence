# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=standalone
TITLE="refFlatten and compareAndSwap: upstream main against fork PR 37"
AREA="compiler pass"
CLAIM="refFlatten flattens a ref that a CAS compares, and SSA2's type check fails; fork PR 37 ties the CAS's values to the contents and every program prints what it prints with refFlatten off"
UPSTREAM="issue 268 (closed)"
FORK_PR="37 (branch fix-refflatten-cas-unify)"
UPSTREAM_PR="280 (merged 2026-12-01, ad125186b)"
BUILDS="main rf"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="main: the issue's program and 10 of 12 variants fail to compile (TypeError SSA2), 2 right; the fix 12 of 12 and the regression test right"
EXPECTED_MACOS="the same as on Linux"
MINUTES="2-4"
WATCH=yes          # the main rows run on main
WATCH_ENV="SIDES=main"

# compile-time and deterministic, so hard
EXPECT "*, refFlatten off (the reference)" 'right=all'
EXPECT "issue 268's program, main" 'right=0'
EXPECT "variants, main" 'right=2'
EXPECT "regression test ref-flatten-cas, main" 'right=0'
EXPECT "*, fix" 'right=all'
