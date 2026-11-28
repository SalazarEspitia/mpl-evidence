# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=guard
TITLE="Blocks aligned to the block size: upstream PR 251 before and after its merge, and main"
AREA="GC, runtime"
CLAIM="with a block size larger than a page, mmap gave page-aligned blocks and blockOf found the wrong block (crashes); since PR 251 blocks start at multiples of the block size, and a block size that isn't a power of two is refused"
UPSTREAM=""
FORK_PR="7 (merged)"
UPSTREAM_PR="251 (merged 2026-11-19, 254325b59)"
BUILDS="up-f541 up-2543 main"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="before: every procs-4 run crashes at 32K, 64K and 128K; after and main: all right, 48K refused as not a power of two"
EXPECTED_MACOS="before: most runs crash; after and main: all right, 48K refused as not a power of two"
MINUTES="1-2"
WATCH_ENV="SIDES=main"   # the watch: main only (a guard is watched by default)

# the fix, as merged and on main: every run right, 48K refused with the new message (deterministic)
EXPECT "block-size *, after, *" 'right=all'
EXPECT "block-size *, main, *" 'right=all'
EXPECT "block-size 48K, after" 'text~^refused as not a power of two'
EXPECT "block-size 48K, main" 'text~^refused as not a power of two'
# before the merge: misaligned blocks crash at procs 4 (Linux x86-64: every run; soft, a record of the bug)
EXPECT --soft --on "linux-x86_64" "block-size *, before, procs 4" 'bad=all'
