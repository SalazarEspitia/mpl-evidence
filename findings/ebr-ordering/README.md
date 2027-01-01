# EBR memory ordering: `ebr.c` under stress on hardware

**Upstream (MPLLang/mpl):** no issue; the `hmEBR` part was mentioned in a
[comment on issue 274](https://github.com/MPLLang/mpl/issues/274#issuecomment-7317123341); upstream PR: 298 (merged 2026-12-09, 1928961be).
**Fork PR (SalazarEspitia/mpl):** [PR 51](https://github.com/SalazarEspitia/mpl/pull/51) (branch `fix-ebr-ordering`,
953e54630 on upstream `main` ad125186b; the same tree as its earlier head 852739f23, which the records name). **The
model:** [`proofs/ebr-genmc/`](../../proofs/ebr-genmc/), a GenMC model of the same code under RC11, TSO and ARMv8.

**Run:** `./ev run ebr-ordering` (or `./run.sh` here). No MPL build: it fetches `runtime/gc/ebr.c` and `ebr.h` of the
two commits from GitHub, compiles them with `cc` into a small C harness, runs the matrix (10-30 minutes), prints the
table and writes it to `out/results.md`. Rows are `CONFIG, WRITERS+READERS, BUILD, ARCH`.

**Claim.** `ebr.c` reads and writes the epoch and the per-processor announcements with plain loads and stores, and
nothing orders them against the uses of the objects EBR protects. On real processors, with `ebr.c` compiled
unchanged, that lets EBR free a retired object while another processor is still using it: on AArch64 in both of
MPL's shapes, and under TSO (x86-64, and Apple's TSO mode under Rosetta 2) in the quiescent-exit shape that `hhEBR`
has. With fork PR 51's orders no run detected it. This is a stress test of `ebr.c` alone; it does **not** show that
an MPL program meets the window (see "What this shows, and what it doesn't").

**How it happens** (lines at ad125186b, `runtime/gc/`). A leave (`EBR_leaveQuiescentState`, `ebr.c:103-134`) loads
the epoch with a plain load (`:108`), reads one other processor's announcement (`:123`), advances the epoch with a
CAS once every processor was seen at the current epoch or quiescent (`:129`), and announces the epoch it read with a
plain store (`:133`). An object retired in epoch E is freed when its retirer has seen three epoch changes
(`:51-78`, `:113-120`). Two reorderings break the argument that a reader is done with an object before the epoch
can move past it:
- **message passing** (`hmEBR`'s shape; AArch64): a reader's link load after its leave can be satisfied before the
  leave's epoch load, so it can return an object that was unlinked before the epoch it then announces; and a
  reader's earlier write into the object can become visible after its later announcement;
- **store buffering** (`hhEBR`'s shape: the concurrent collector's quiescent period, set at
  `concurrent-collection.c:850` and ended by its leave at `:1113`): the leave's announcement store waits in the
  store buffer while the reader's later loads go ahead, so the retirer still reads "quiescent", counts the reader
  and frees.

Fork PR 51 makes the epoch load an acquire load, the announcement stores release stores, and puts a seq_cst fence
after the leave that ends a quiescent period. The model's "The counterexamples" section has the two executions step
by step.

## The test

- **`ebr.c` unchanged.** `ebr-tu.c` includes `ebr.h` and `ebr.c` of a commit in their own translation unit, with the
  least of the runtime they need (`stubs.h`: a `GC_state` with `procNumber` and `numberOfProcs`; limbo bags as
  malloc'd chunk lists with `chunk.h`'s signatures at ad125186b; `assert` a no-op, as in the release runtime).
  `harness.c` calls only `EBR_new`, `EBR_leaveQuiescentState`, `EBR_enterQuiescentState` and `EBR_retire`; EBR
  calls back the harness's free function.
- **Processors.** Writers and readers are EBR processors (threads; on macOS at QoS user-interactive; on Linux
  `PIN=1` pins thread i to core i). Each writer owns a link that always points to a live 128-byte object.
- **Writer** (the retirer, as a local collection: `hierarchical-heap-collection.c:739`): leave; spin `-L` steps (the
  collection between its runtime entry and its retirement); take an object, initialize it, publish it in its link
  (a release store: the harness's own publication, so a reader never sees an uninitialized object; it orders
  nothing in EBR's favour), `EBR_retire` the object it replaced; leave `-x` more times (as `:756` does right after
  retiring).
- **Free.** EBR's callback writes a poison word into all 16 words of the object and queues it; objects are reused
  first in, first out, after at least 256 later frees, and at reuse the writer checks that every word still holds
  the poison.
- **Reader** (a processor between two runtime entries):
  - **mp** (`hmEBR`'s shape): `EBR_leaveQuiescentState`; load a link, read the object's generation through it, then
    `-D` steps of use: re-read the generation and write the reader's own word in the object;
  - **sb** (`hhEBR`'s shape): `EBR_enterQuiescentState`; spin; `EBR_leaveQuiescentState`; then the same use.
- **Detections** (exit 1; a run is right when it exits 0 with `detections=0`): **poison**, the first read through a
  just-loaded link is the poison; **changed**, the generation changed during the use (freed, or freed and reused);
  **waf**, at reuse a word of a freed object no longer holds the poison (a reader's write landed after the free).
  Under a correct EBR none can happen: an object a reader reached through a link is freed only after that reader's
  next leave.
- **The delay technique** (`-M m`, in the harness; `ebr.c` is never touched): the `ebr` pointer the reader passes to
  `EBR_leaveQuiescentState` is `ebr + z`, where `z` is 0 computed through `m` dependent loads of a random pointer
  chase over 64 MB (each a cache miss). Every access inside that call waits for `z`; the reader's later link load
  doesn't. It stands for a slow epoch load (a miss on the epoch's line), made long and frequent on purpose. `-M 0`
  is no technique: the code path as MPL has it, at the harness's tempo.

**Builds** (`build.sh`; on macOS the x86-64 builds run under Rosetta 2, on the same cores in Apple's TSO mode):

| build | `ebr.c` | expected |
|---|---|---|
| `main` | upstream `main` ad125186b | may fail: the finding |
| `fix` | fork PR 51, 953e54630 | never fails |
| `ctl-skipcheck` | main's, counting every announcement as current | no protection: fails at once |
| `ctl-twobags` | main's with two limbo bags instead of three | frees one epoch early, the size of the bug's effect: fails, which shows the detector sees it |
| `ctl-sc` | main's with every EBR access seq_cst, a seq_cst fence after every announcement store and before the epoch load | stronger than any fix: never fails; a failure would be a harness bug |

**Configurations** (each with `-w W -r R -s SECS -S RUN`):

| config | arguments | what |
|---|---|---|
| `mp0` | `-p mp -M 0 -D 1000 -L 1000 -x 8` | message passing, no delay technique |
| `mp1`, `mp3` | the same with `-M 1`, `-M 3` | with the technique (1 or 3 misses) |
| `mp3-nolag` | `-p mp -M 3 -D 1000 -L 0 -x 8` | without the writer's lag |
| `sb0` | `-p sb -M 0 -D 300 -x 4` | store buffering, no delay technique |
| `sb1`, `sb3` | the same with `-M 1`, `-M 3` | with the technique |

Parts of `run.sh`: **base** (every config and build, 1 writer and 1 reader, 3 runs of 3 s; the two failing controls
1 run), **threads** (`mp3`, `sb0`, `sb3` with 1+3, 2+6 and 1+14 threads, builds `main`, `fix`, `ctl-sc`, 2 runs of
3 s; a row with more threads than the machine's cores is left out, so GitHub's runners run 1+3 only on Linux and
none on macOS), **long** (`mp0`, `mp1`, `sb0`, builds `main` and `fix`, 5 runs of 10 s, rows `CONFIG 10s`). That
is 42 runs per build for `main` and `fix` on a 4-core machine (21 base, 6 threads, 15 long), 27 for `ctl-sc`.

## Expected

The runs of 2026-12-02 ([records/](records/)). Runs that detected a use after free, out of the runs made:

| | `main` | `fix` | `ctl-sc` | `ctl-skipcheck`, `ctl-twobags` |
|---|---|---|---|---|
| Linux aarch64, GitHub's runner (4 cores, GCC 13.3 -O2) | **18 of 42** | 0 of 42 | 0 of 27 | 7 of 7 each |
| Linux x86-64, GitHub's runner (4 cores, GCC 15.2 -O2) | **13 of 42** | 0 of 42 | 0 of 27 | 7 of 7 each |
| macOS arm64, Apple M5 Pro (15 cores, Apple clang 21 -O2, shared machine) | **24 of 54** | 0 of 54 | 0 of 39 | 7 of 7 each |
| the same machine, x86-64 builds under Rosetta 2 (TSO) | **11 of 54** | 0 of 54 | 0 of 39 | 7 of 7 each |

In all: `main` 66 of 192 runs, `fix` 0 of 192, `ctl-sc` 0 of 132. (The Mac's matrix ran all three thread counts;
GitHub's runners only 1+3.) By configuration, 1 writer and 1 reader, `main` (failed runs of runs; base and long
together for `mp0`, `mp1`, `sb0`):

| config | Linux aarch64 | Linux x86-64 | macOS arm64 | Rosetta 2 (TSO) |
|---|---|---|---|---|
| `mp0` (no technique) | 0 of 8 | 0 of 8 | 0 of 8 | 0 of 8 |
| `mp1` | 0 of 8 | 0 of 8 | **8 of 8** | 0 of 8 |
| `mp3` | **1 of 3** | 0 of 3 | **3 of 3** | 0 of 3 |
| `mp3-nolag` | **2 of 3** | 0 of 3 | **3 of 3** | 0 of 3 |
| `sb0` (no technique) | **7 of 8** | **7 of 8** | 0 of 8 | **5 of 8** |
| `sb1` | **3 of 3** | **3 of 3** | **3 of 3** | **3 of 3** |
| `sb3` | **3 of 3** | **3 of 3** | **3 of 3** | **3 of 3** |

With more threads, `main` failed only in `sb3`: 2 of 2 at 1+3 on Linux aarch64 and on macOS arm64, 2 of 2 at 2+6 on
macOS arm64; never at 1+14 (the Mac's 15 cores were shared with other jobs), never on x86-64 or under Rosetta.

As the model says for TSO, the message-passing shape never failed on x86-64 or under Rosetta (`main`'s `mp` runs:
0 of 24 on Linux x86-64, 0 of 28 under Rosetta). The kinds of detection were "changed" and "waf" in about equal
numbers, and a few "poison" (the `*.detections.tsv` files). The counts depend on the machine and its
load: they show that the window exists, not how often it opens.

## What this shows, and what it doesn't

- **It shows** that on real processors, with `ebr.c` compiled unchanged, the reorderings the model finds happen and
  EBR's free can overtake a use: on AArch64 in both shapes, and under TSO in the quiescent exit's. With fork PR
  51's orders no run failed, in as many runs and seconds as `main`'s; that is evidence that its orders are enough
  on these processors, not a proof (the model checks them within bounds).
- **It doesn't show that MPL programs hit it.** The harness runs EBR at a tempo MPL never does: a writer leaves
  every few tens of nanoseconds and retires at every leave, so the two or three epoch advances a free needs fit
  inside one reordering window. In MPL, runtime entries are at least hundreds of instructions apart and
  retirements are rare. No crash, wrong result or failed assertion of an MPL program has been tied to this.
- **Most failing configurations use the delay technique**, which widens the window on purpose: those failures prove
  the window, not its frequency. The message-passing shape failed only with it (on both arm64 machines). The
  failures without it (`sb0`: on Linux aarch64 and x86-64, and under Rosetta 2; never in the Mac's arm64 matrix) are
  the closest to MPL's instruction sequence, but still at the harness's tempo.
- **On x86-64, MPL as compiled today has a full barrier after the collector's leave** that the harness doesn't: the
  seq_cst store of `CC_DONE` (`concurrent-collection.c:559`, `:594`) is an `xchg`, which empties the store buffer
  (the model's "`hhEBR` on x86-64 today"). So the `sb` failures on x86-64 show the window in `ebr.c`'s own code,
  not one that today's x86-64 build of MPL reaches through the collector.
- **It doesn't show that each of the fix's orders is needed** on hardware: it compares `main` with the whole fix.
  The model shows that per order.

**The harness on x86-64 with GCC 15.** `ebr-tu.c` is built with `-fno-tree-vectorize -fno-tree-slp-vectorize`.
`EBR_new` (`ebr.c:80-101`) allocates the `aligned(128)` `EBR_local` array with `malloc`, which aligns it to 16 bytes
only, and GCC 15 at `-O2` on x86-64 initializes it with 32-byte aligned stores (`vmovdqa ymm`) for the harness's stub
layout, which fault: the first CI run on x86-64 crashed at once in every build. MPL's own runtime, built by the same
compiler, uses 16-byte stores there and doesn't crash; the misalignment is upstream issue 271's (fork PR 39 aligns
the array). The leave and retire code is scalar either way.

**Not here:** the model and its bounds ([`proofs/ebr-genmc/`](../../proofs/ebr-genmc/)); a C11-clean variant of the
fix, whose rows the Mac's records still have (build `c11`, a local probe branch, not public, 0 of 42 runs failed);
the calibration litmus tests and the exploration that led to these configurations (`harness.c`'s `litmus-mp` and
`litmus-sb` modes give the same techniques without EBR); a stress-test control per order of the fix; an MPL program.

**Settings:** `PARTS` (`base threads long`), `RUNS` (3), `SECS` (3), `RUNS_T` (2), `RUNS_L` (5), `SECS_L` (10),
`THREADS` (`1+3 2+6 1+14`), `CONFIGS`, `CONFIGS_T`, `CONFIGS_L`, `ARCHS` (macOS: `arm64 x86_64` when Rosetta 2 is
installed), `BUILDS_ONLY`, `MPL_GIT` (a repository that has both commits, instead of fetching), `PIN=1` (Linux),
`CC`, `CFLAGS` (`-O2`), and those of `common/lib.sh`. One run: `out/bin/ebr-main -p sb -M 3 -D 300 -x 4 -w 1 -r 1
-s 3` (`out/bin` is removed at the end of `run.sh`; `sh build.sh REPO DIR` builds it alone).

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
