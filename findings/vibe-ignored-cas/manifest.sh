# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=standalone
TITLE="vibe-arm64 leaves out a compare-and-swap whose result is unused: upstream main 45d66a4e0 against fork PR 86"
AREA="vibe-arm64 code generator, ML compare-and-swap"
CLAIM="with -codegen vibe-arm64, a compare-and-swap on a ref or an array element whose result is ignored is dropped as if it had no effect, so it never stores; fork PR 86 keeps it. The C code generator is right on both"
UPSTREAM="-"
FORK_PR="86 (branch fix-vibe-arm64-ignored-cas)"
UPSTREAM_PR="-"
BUILDS="up-45d6 vcas-1989"
PLATFORMS="linux-aarch64 darwin-arm64"
EXPECTED_LINUX="aarch64 only (x86-64 has no vibe-arm64): as on macOS, on GitHub's runner (2026-12-28), in every row"
EXPECTED_MACOS="the owner's Mac (2026-12-27): vibe-arm64 on main wrong in 6 of 6 runs (release and debug runtimes, procs 1, 4 and 8; 91,480 to 142,200 checks wrong a run), with fork PR 86 6 of 6 right; the C code generator 6 of 6 right on both. The five-line example prints 0 0 on main and 1 1 with fork PR 86"
MINUTES="5-15"

EXPECT "example, vibe-arm64: main" 'right=0'
EXPECT "example, vibe-arm64: 86" 'right=all'
EXPECT "example, c: *" 'right=all'
EXPECT "every type, vibe-arm64, *: main" 'right=0'
EXPECT "every type, vibe-arm64, *: 86" 'right=all'
EXPECT "every type, c, *" 'right=all'
