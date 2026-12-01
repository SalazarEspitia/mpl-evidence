# Read barrier: an entangled read of an object whose chunk was freed

**Upstream (MPLLang/mpl):** [issue 287](https://github.com/MPLLang/mpl/issues/287); upstream PR: none. **Fork PR
(SalazarEspitia/mpl):** none.

**Run:** `./ev run src-acq` (or `./run.sh` here). It builds upstream `main` 8fc581924 (`m8fc`) and runs `srcacq`
(the issue's program) with entanglement detection, release and debug runtime.

**Claim.** An entangled read can return, and pin, an object whose chunk the owner's local collection frees inside
the read barrier's window; the program then crashes, fails (`Fail: Sequence.length`), prints a wrong result, or, in
the debug runtime, stops at an assertion (`CHUNK_MAGIC`, `numSuspects`). The control, with the object in the
parent's heap (a down-pointer), is right.

**Expected** ([records/](records/) has the owner's Linux run of 2026-12-01): Linux x86-64, 32 threads: `main` release
48 of 50 failed at procs 2-32, debug 7 of 12 at assertions, the control 20 of 20 right. macOS arm64: release 7 of 9
failed, debug 6 of 6, the control 6 of 6 right. The failure needs the window's timing, so some runs are right.
