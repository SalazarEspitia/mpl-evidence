# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=standalone
TITLE="restrictAllocInBlock and big static transfers: upstream main against fork PR 21"
AREA="compiler pass"
CLAIM="a constant IntInf shift of 24,192 bits or more doesn't compile on main (restrictAllocInBlock: groups empty); fork PR 21 leaves big static transfers alone and it compiles and runs right"
UPSTREAM=""
FORK_PR="21 (branch fix-groups-empty)"
UPSTREAM_PR="314 (open)"
BUILDS="up-e356 ge"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="main: 24191 bits compiles, 24192, 24223, 25600 and the regression test don't; the fix compiles and prints each"
EXPECTED_MACOS="the same as on Linux"
MINUTES="1-2"
WATCH=yes          # the main rows run on main
WATCH_ENV="SIDES=main MAIN_BUILD=main"

# compile-time and deterministic, so hard
EXPECT "shift 24191 bits, main" 'right=all'
EXPECT "shift 24192 bits, main" 'right=0'
EXPECT "shift 24223 bits, main" 'right=0'
EXPECT "shift 25600 bits, main" 'right=0'
EXPECT "regression test int-inf.const-shift, main" 'right=0'
EXPECT "*, fix" 'right=all'
