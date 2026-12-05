# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=standalone
TITLE="splitTypes and compareAndSwap: upstream main against fork PR 10"
AREA="compiler pass"
CLAIM="the optional splitTypes passes don't model Ref_cas and Array_cas, so programs with a CAS fail to compile with them on; fork PR 10 models both and every program prints what it prints with the passes off"
UPSTREAM="issue 179 (closed)"
FORK_PR="10 (branch fix-splittypes-cas)"
UPSTREAM_PR=""
BUILDS="main st"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="t1-t5 on earlier mains: main 2 of 5 (t1 an SSA type error, t2 and t3 crash in splitTypes), the fix 5 of 5; the ten other cases not run on Linux yet"
EXPECTED_MACOS="main 3 of 15 with the passes on (t4, t5, cas-int), the fix 15 of 15"
MINUTES="2-4"
WATCH=yes          # the main rows run on main
WATCH_ENV="SIDES=main"

# compile-time and deterministic, so hard
EXPECT "passes off (the reference), *" 'right=all'
EXPECT "splitTypes on, main" 'right=3'
EXPECT "splitTypes on, fix" 'right=all'
