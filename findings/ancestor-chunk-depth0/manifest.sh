# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=depth0
TITLE="A local collection at depth 1 leaves the program allocating in the root heap: default settings against min-collection-depth 1"
AREA="local collection, root heap, scheduler"
CLAIM="after a local collection a thread resumes in the last chunk of the deepest heap that isn't empty; when the collection emptied every heap from the thread's depth to depth 1, that is the root heap's chunk, which is never collected, so a top-level ref made then keeps every value stored into it. With default settings the program's own thread doesn't collect depth 1; with min-collection-depth 1 it does"
UPSTREAM="issue 310"
FORK_PR="-"
UPSTREAM_PR="- (297, merged 2026-12-20, fixed the same effect at boot)"
BUILDS="up-45d6"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="GitHub's runners (2026-12-30, procs 1 and 4): x86-64: peak 4 MB and 9-44 MB with default settings, 605-606 MB with min-collection-depth 1; aarch64: 4 MB and 9 MB, 605-606 MB; every run right"
EXPECTED_MACOS="the owner's Mac (2026-12-30, procs 1 and 4): peak 4 MB and 8-15 MB with default settings, 537 MB and 539 MB with min-collection-depth 1; every run right"
MINUTES="1-3"

EXPECT "default settings, *" 'right=all'
EXPECT "min-collection-depth 1, *" 'right=all'
EXPECT "peak memory, procs 1" 'text~default at most 64 MB: yes' 'text~depth 1 above 64 MB: yes'
EXPECT --soft "peak memory, procs [34]" 'text~depth 1 above 64 MB: yes' 'text~every default run below every other run: yes'
