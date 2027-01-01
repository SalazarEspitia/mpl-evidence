# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=standalone
TITLE="The real-ref CAS fix (RefR64_cas, RefR32_cas done on the bits) on Linux with the runner's gcc"
AREA="C codegen, compare-and-swap"
CLAIM="upstream main fails to compile a compare-and-swap on a real ref or a Real32.real ref with gcc and clang (RefR64_cas and RefR32_cas call __sync_val_compare_and_swap on a Real64* or a Real32*); with the fix they compile and the programs print their expected output"
UPSTREAM="-"
FORK_PR="53 (branch fix-realref-cas)"
UPSTREAM_PR="295 (merged 2026-12-07, 3c6935eb2)"
BUILDS="ad12 rr rr47"
PLATFORMS="linux-x86_64 linux-aarch64"
EXPECTED_LINUX="CI 2026-12-02 (on the fix's 7c1ac8f8f, the same code; x86-64 GCC 15.2, aarch64 GCC 13.3): main fails to compile the four real-ref programs on both; with the fix they are right (3 of 3 each); realcas (fork PR 47's real-array case) fails to compile on x86-64 without PR 47 and is right on aarch64, right with both; 15 of 15 rows as expected per platform"
EXPECTED_MACOS="not on CI here; the owner's Mac (2026-12-02): main fails to compile the four real-ref programs with Apple clang 21, clang 22 and GCC 16 (18 CAS errors each with GCC 16 and clang 22); the fix and the fix with PR 47: 15 of 15 runs right each"
MINUTES="5-10"

# a type error on the builtin's operand, not a warning: seen with GCC 13, 15 and 16 and clang 21 and 22, but main's
# rows say nothing about the fix, so they stay soft (a runner image with another compiler may differ)
EXPECT --soft "realref, ad12" 'right=0'
EXPECT --soft "realref32, ad12" 'right=0'
EXPECT --soft "real-ref-cas, ad12" 'right=0'
EXPECT --soft "realrefpar, ad12" 'right=0'
# the real-array case (fork PR 47's second commit): an error with GCC 14 and later, a warning with GCC 13
EXPECT --on linux-x86_64 "realcas, ad12" 'right=0'
EXPECT --on linux-x86_64 "realcas, rr" 'right=0'
EXPECT --soft --on linux-aarch64 "realcas, ad12" 'right=all'
EXPECT --soft --on linux-aarch64 "realcas, rr" 'right=all'
EXPECT "realref, rr" 'right=all'
EXPECT "realref32, rr" 'right=all'
EXPECT "real-ref-cas, rr" 'right=all'
EXPECT "realrefpar, rr" 'right=all'
EXPECT "*, rr47" 'right=all'
