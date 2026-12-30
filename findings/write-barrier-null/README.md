# Debug write barrier: NULL passed to traverseAndCheck

**Upstream (MPLLang/mpl):** [issue 286](https://github.com/MPLLang/mpl/issues/286); upstream PR
[290](https://github.com/MPLLang/mpl/pull/290) (merged 2026-12-20, 8dc850396). **Fork PR (SalazarEspitia/mpl):**
[PR 46](https://github.com/SalazarEspitia/mpl/pull/46) (branch `fix-wb-traverse-null`).

**Run:** `./ev run write-barrier-null` (or `./run.sh` here). It builds upstream `main` 8fc581924 (`m8fc`) and fork PR
46's head (`w286`), then runs `wnull2` and the link check on both.

**Claim.** In the debug runtime with entanglement detection, the write barrier's last branch calls
`traverseAndCheck(s, &src, src, NULL)` (`assign.c:223`), and `traverseAndCheck` reads its last argument as the
required unpin depth: a debug run that stores an entangled value crashes. Without detection the debug runtime
doesn't link (`traverseAndCheck` undefined). The fix passes the LCA depth of the thread and `src`'s allocator.

**Expected:** with the debug runtime, `main` SIGSEGV in every run, the fix right (macOS arm64, Linux x86-64 and
aarch64); release right on both (the call is debug-only); `-debug true -detect-entanglement false`: `main` fails to
link, the fix links.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
