# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields. TEMPORARY folder (branch tmp-rbacq),
# not for merging.
KIND=finding
TITLE="Read barrier fast path: every fast path's load order in 37 compiled programs, main against the acquire field load"
AREA="entanglement, read barrier, memory ordering, code generation"
CLAIM="with the acquire field load (build acq2), no fast path in the compiled code reads the header first or loads the field with a plain arm64 load, with the platform's C compiler and with the native code generator"
UPSTREAM="-"
FORK_PR="-"
UPSTREAM_PR=""
BUILDS="ad12 acq2"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="main: GCC reads the header first in most fast paths (x86-64) or loads the field plainly (aarch64); acq2: no unordered fast path"
EXPECTED_MACOS="macOS arm64, the owner's machine (2026-12-04): acq2 no unordered fast path with clang, GCC 16 or vibe-arm64"
MINUTES="10-25"

EXPECT "scan: acq2, *, fast paths" 'text~unordered 0 '
EXPECT "scan: *, compile failures" 'text~^0$'
EXPECT --soft "scan: main, c, fast paths" 'text~unordered [1-9]'
