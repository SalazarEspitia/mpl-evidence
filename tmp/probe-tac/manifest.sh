# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch
# tmp-review3), not for merging.
KIND=finding
TITLE="the debug write barrier's traverseAndCheck PIN_ANY assertion, with a diagnostic probe (temporary)"
AREA="regression"
CLAIM="diagnostic: the pin state of the object that fails the check"
UPSTREAM=""
FORK_PR=""
UPSTREAM_PR=""
BUILDS="pctac"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="tac-probe lines in the debug runs"
EXPECTED_MACOS="-"
MINUTES="15-30"

