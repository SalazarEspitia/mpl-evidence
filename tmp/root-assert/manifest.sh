# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-rootassert), not for merging.
KIND=finding
AREA="debug runtime, entanglement"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="up-3305 up-45d6"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_MACOS="as on Linux"
TITLE="An entangled write of an object in the root heap stops the debug runtime (decheck.c:429)"
CLAIM="debug builds stop at the assertion when a task stores a root-heap object in a concurrent task's object; release builds are right"
EXPECTED_LINUX="as the claim"
MINUTES="3-8"
