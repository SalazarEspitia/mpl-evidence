# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=standalone
TITLE="HM_HH_freeAllDependants always retires: upstream main against fork PR 18"
AREA="GC"
CLAIM="the branch that frees a dependant without retiring it can't run on main (both callers pass TRUE), so the PR is a cleanup that makes a latent leak impossible; nothing a program does changes"
UPSTREAM="issue 229"
FORK_PR="18 (branch hh-retire-dependants)"
UPSTREAM_PR=""
BUILDS="main rd"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="merged with the other PRs onto ddb5b5c08: builds, warnings as main's, examples pass; deps not run on Linux yet"
EXPECTED_MACOS="deps: every run right on both builds (25 runs); examples 13 of 13 in each flavour, identical run by run"
MINUTES="3-6"

# no failing case exists: both builds right, and the same
EXPECT "deps *" 'right=all'
EXPECT "examples, main" 'right=all'
EXPECT "examples, fix" 'right=all'
EXPECT "examples, main against the fix*" 'text~^identical'
