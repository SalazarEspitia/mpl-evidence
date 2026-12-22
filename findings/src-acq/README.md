# Read barrier: an entangled read of an object whose chunk was freed

**Upstream (MPLLang/mpl):** [issue 287](https://github.com/MPLLang/mpl/issues/287); upstream PR: none. **Fork PR
(SalazarEspitia/mpl):** [PR 52](https://github.com/SalazarEspitia/mpl/pull/52) (branch `fix-src-acq-window`).

**Run:** `./ev run src-acq` (or `./run.sh` here). It builds upstream `main` 41dbc1ad9 and fork PR 52's head a925ba3fe (that
`main` merged in) if they aren't built yet, and runs `srcacq` (the issue's program) with entanglement detection,
release and debug runtime, the builds alternating. Until 2026-12-21 it ran `main` 8fc581924, where the issue was
reported, and the earlier head 26ac51fac on ad125186b: the results below are theirs unless they say otherwise.

**Claim.** An entangled read can return, and pin, an object whose chunk the owner's local collection frees inside
the read barrier's window; the program then crashes, fails (`Fail: Sequence.length`), prints a wrong result, or, in
the debug runtime, stops at an assertion (`CHUNK_MAGIC`, `numSuspects`). The control, with the object in the
parent's heap (a down-pointer), is right.

**Expected** ([records/](records/) has the owner's Linux run of 2026-12-01): Linux x86-64, 32 threads: `main` release
48 of 50 failed at procs 2-32, debug 7 of 12 at assertions, the control 20 of 20 right. macOS arm64: release 7 of 9
failed, debug 6 of 6, the control 6 of 6 right. The failure needs the window's timing, so some runs are right.

**The fix** (fork PR 52). The read barrier checks the container first, then opens a window (a per-processor counter
made odd, with a full fence) before its own load of the field, and closes it once the object is pinned and
remembered; a local collection waits for the reads in progress before its remembered-set walk, and a concurrent
collection before it takes the heap's remembered set. On Linux
the folder also builds the fix with `-cc-opt -fno-tree-sink` (`p52nts`).

**Expected for the fix:** GitHub's Linux runners (2026-12-02, 4 cores): aarch64 (GCC 13.3) right everywhere; x86-64
(GCC 15.2) right at procs 2 and 4, but WRONG at procs 8 in 3 of 4 runs in one CI run and 7 of 15 in another, each
with one round of bad reads, no crash; with `-fno-tree-sink`, 0 of 15. The owner's Mac (2026-12-01): 20 of 20 release
and 9 of 9 debug runs right.

The x86-64 failures are not a gap in this window: GCC's `-ftree-sink` moves the read barrier's inlined header test
ahead of the field's load in the program's generated C (172 of 181 fast paths header first with GCC 15.2's default
flags, none with `-fno-tree-sink`; GCC 13.3 on aarch64 keeps the field first), so a read whose object becomes a
suspect between the two loads skips the barrier and holds an object nothing pins. Every WRONG run has exactly one
round in which the reader's barrier saw no entanglement. That is the read barrier's fast-path order, a separate
finding with its own fix (not in this folder). So `p52` is held to "all right" on aarch64 Linux and in the
`-fno-tree-sink` build, and softly on x86-64 and macOS (Apple clang also compiles most fast paths header first).

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
