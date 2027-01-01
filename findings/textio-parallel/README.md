# TextIO streams opened and closed by parallel tasks: crashes, lost output, memory

**Upstream (MPLLang/mpl):** [issue 318](https://github.com/MPLLang/mpl/issues/318). No PR yet. Related:
[a comment on issue 115](https://github.com/MPLLang/mpl/issues/115#issuecomment-7264217545), and the same gap reached through a program's own
objects, in [`global-entangle`](../global-entangle/).

**Run:** `./ev run textio-parallel` (or `./run.sh` here). It builds upstream main 45d66a4e0 if it isn't built yet, then prints the table and
writes it to `out/results.md`.

**Claim.** A program whose parallel tasks each open, use and close a TextIO stream of their own crashes. Output that is left for the exit to
flush can be lost, with exit code 0. A closed stream stays in memory until the program ends.

**How it happens** (lines at 45d66a4e0). The basis keeps a list of the open streams in a ref made at start-up, so the ref is in the root
heap, and the barriers skip objects there ([`assign.c:47`](https://github.com/MPLLang/mpl/blob/45d66a4e02212a4f142479490f28f71154cbd059/runtime/gc/assign.c#L47), [`:208`](https://github.com/MPLLang/mpl/blob/45d66a4e02212a4f142479490f28f71154cbd059/runtime/gc/assign.c#L208)). Closing a
stream stores a filtered copy of the list ([`stream-io.fun:896-903`](https://github.com/MPLLang/mpl/blob/45d66a4e02212a4f142479490f28f71154cbd059/basis-library/io/stream-io.fun#L896-L903)). If another task has a
stream open then, the copy points at that task's record, and nothing pins it: that task's next local collection moves it, and the list is
left with a pointer to the old place. The updates aren't atomic either, so an entry can be lost. This is from reading the code; no run here
traces a stale entry.

**The programs.**

- `streams-par.sml`: the issue's program. 64 tasks, each with a file and a stream of its own. `write`, `read`, and the control `posix`, which
  writes with `Posix.IO` and no stream.
- `streams-opt.sml`: two changes to the writing program: a `lock` around each open and close, which doesn't help, and all opens and closes
  `outside` the parallel part, which does.
- `forced.sml`: the order described above, set with flags; the control closes the other stream before this one is opened.
- `lostopen.sml`: 200 tasks each write a line and leave the stream open.
- `messager.sml`, `atexit.sml`: the same gap in the lists behind `MLton.Exn.addExnMessager` and `OS.Process.atExit`. A write is lost.
- `leak.sml`: a sequential program that opens and closes N streams, one at a time; the control uses `Posix.IO`.
- `check.sh` runs a stream program in a new folder and checks every file.

**Expected** (right runs, the owner's Mac, 2026-12-30):

| | procs 1 | procs 4 | procs 8 |
|---|---|---|---|
| `write` | 10 of 10 | 0 of 10 | 0 of 10 |
| `read` | not run | 0 of 10 | 0 of 10 |
| `write`, `read`, debug runtime | not run | 0 of 3 each | not run |
| `posix`, the control | not run | 10 of 10 | 10 of 10 |
| `lock` | not run | 0 of 10 | 0 of 10 |
| `outside` | not run | 10 of 10 | 10 of 10 |
| `forced`, and its control | not run | 0 of 10, 10 of 10 | not run |
| `lostopen` | 10 of 10 | 7 of 10 | 0 of 10 |
| `messager`, `atexit` | not run | 0 of 10 each | not run |

Peak memory of `leak`, after 1,000 and after 60,000 opens:

| | 1,000 | 60,000 |
|---|---|---|
| output streams | 8 MB | 320 MB |
| input streams | 13 MB | 634 MB |
| `Posix.IO`, the control | 3 MB | 4 MB |

GitHub's Linux runners (2026-12-30, procs 4; right runs):

| | x86-64 | aarch64 |
|---|---|---|
| `write`, `read` | 0 of 10 each | 0 of 10 each |
| `write`, `read`, debug runtime | 0 of 3 each | 0 of 3 each |
| `posix`, `outside` | 10 of 10 each | 10 of 10 each |
| `lock` | 0 of 10 | 0 of 10 |
| `forced`, and its control | 4 of 10, 10 of 10 | 5 of 10, 10 of 10 |
| `lostopen` | 10 of 10 | 9 of 10 |
| `messager`, `atexit` | 0 of 10 each | 0 of 10 each |
| `write`, `lostopen`, procs 1 | 10 of 10 each | 10 of 10 each |
| peak memory of `leak`, 60,000 output streams | 523 MB | 523 MB |
| the same, input streams | 647 MB | 646 MB |
| the same, `Posix.IO` | 4 MB | 4 MB |

Lost output depends on timing: it was common on the Mac and rare on these runners. The forced order fixes the order of the steps, but doesn't
crash in every run on Linux.

**Not here:** the fixes that issue 318 compares.

**Settings:** `RUNS` (10), `DRUNS` (3: the debug runtime), `PROCS` ("4 8"; 4 on a machine with fewer than 8 cores), and those of
`common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the programs and write this text. I've verified it myself and reviewed it.
