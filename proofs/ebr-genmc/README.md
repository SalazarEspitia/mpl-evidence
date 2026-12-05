# `proofs/ebr-genmc/`: EBR's epoch and announcements, model-checked under RC11, TSO and ARMv8

A model of MaPLe's epoch-based reclamation (`runtime/gc/ebr.c`), explored exhaustively within small bounds by
[GenMC](https://plv.mpi-sws.org/genmc/) v0.20.0 under three memory models: RC11 (the C11 model, with a race
detector), TSO (x86-64) and ARMv8 (AArch64). It asks two questions about the plain loads and stores of EBR's shared
words, the epoch and the per-processor announcements:

1. are they data races by C11's rules, and
2. can the reorderings that x86-64 and AArch64 allow for them make EBR free an object that a processor is still
   using?

In short: **yes** to the first, and for the second **yes in the model, and on hardware in a stress test of `ebr.c`
alone ([`findings/ebr-ordering/`](../../findings/ebr-ordering/)); not seen in an MPL program**. The orders that
remove the early free are a few lines in `ebr.c`. This is a bounded model check, not a proof, and its limits are
listed below.

The code modelled is MPLLang/mpl `main` at ad125186b. `ebr.c` there is the same as at 8fc5819248df, where the model
was written. Line numbers are `ebr.c`'s unless a file is named, and paths are under `runtime/gc/`.

## What EBR is in MPL

EBR lets a processor read a shared structure without a lock while another processor unlinks and frees parts of it.
A processor **retires** an object it has unlinked, and the object is freed only after every processor has shown
that it has passed a point where it holds no pointer to it.

- **The epoch and the announcements.** There is one global `epoch` and one announcement per processor: the epoch
  it last saw, with a "quiescent" bit.
- **A leave** (`EBR_leaveQuiescentState`, `:103-134`) reads the epoch (`:108`), looks at one other processor's
  announcement (`:123`), advances the epoch with a CAS once it has seen every processor at the current epoch or
  quiescent (`:124-131`), and announces the epoch it read (`:133`).
- **Retiring and freeing.** Each processor keeps three bags. `EBR_retire` adds to the current one, and a leave
  that sees a new epoch moves to the next bag and frees what is in it (`:51-78`, `:113-120`). A leave moves one
  bag however far the epoch has moved, so an object retired while its processor's announced epoch is E is freed at
  the third epoch change that processor sees after it (E+3, or later after a quiescent period).
- **Protected stretches.** A processor's protected stretch runs from one leave to its next. `enter()` leaves on
  both instances at every runtime entry (`enter_leave.c:25-26`), so the stretch covers the runtime function and
  the mutator code after it, barriers included.

MPL has two instances of this one code:

| | `hhEBR` | `hmEBR` |
|---|---|---|
| retires | union-find nodes of heaps that were merged, each with its heap record (`HM_HH_freeAllDependants`, `hierarchical-heap.c:1487`, from the local collector at `hierarchical-heap-collection.c:749` and the concurrent collector at `concurrent-collection.c:1118`) | from-space heap chunks out of which a local collection relocated an object that another processor may still hold (`retireChunk`, set at `hierarchical-heap-collection.c:1301`, retired at `:739`) |
| read without a lock by | any processor that walks `chunk->levelHead` chains (`HM_getLevelHead`, `chunk.c:509-519`, and `HM_getLevelHeadPathCompress`, to `:557`), from the write barrier among others | an entangled reader on another processor that holds a pointer to the old copy |
| quiescent bit | set by the concurrent collector (CC) at `concurrent-collection.c:850`, cleared by its leave at `:1113` | never set: the calls are commented out (`assign.c:31`, `:68`; `hierarchical-heap-collection.c:757`) |

All of these accesses are plain C: the epoch load, the announcement loads and stores. Only the epoch CAS is atomic
(`__sync_val_compare_and_swap`, `:129`).

## What is modelled, and how

**`exist.c`: the races exist.** Two processors share an `EBR_shared` laid out as `EBR_new` lays it out, and each
makes one access of a pair, as written in `ebr.c`. Under RC11, GenMC reports a race when two conflicting accesses,
at least one of them not atomic, are not ordered by happens-before.

**`ebr-model.c`: can they free too early.** `ebr.c` statement by statement (the comments give each step's line),
with the shared words as atomics whose order is a compile-time choice: relaxed by default, which is what the plain
accesses compile to.

- **Processors.** Two. P0 **retires**: it leaves, unlinks the object `o` from a link `X`, retires `o`, then leaves
  8 more times. P1 **reads**: a critical section, then 3 times a leave and a critical section.
- **A critical section** loads `X`, reads the object's first word through that pointer (an address dependency, as
  in a C dereference) and writes a word of its own in the object.
- **The free** writes `FREED` to every word of the object.
- **The `hhEBR` shape** (`-DQBIT`): P1 starts as the CC's processor. It runs a critical section, sets the quiescent
  bit (`concurrent-collection.c:850`), leaves (`:1113`), runs a critical section, then goes on as above.
- **What is checked:**
  - a reader never reads `FREED`;
  - after both processors end, every reader's word of a freed object holds `FREED`, so no reader's write landed
    after the free;
  - under RC11, where the object's words are plain, no data race on the object: every use happens before the free.
- **Memory models.** RC11 is what a C compiler may assume. TSO and ARMv8 are what the two architectures allow for
  the instructions the accesses compile to. Under TSO and ARMv8 the object's words are relaxed atomics
  (`-DATOMIC_FIELDS`), for the reason in "Calibration".
- **No loops to bound.** Each processor makes a fixed number of leaves, so GenMC explores every execution of the
  model and none is cut short.
- **Witnesses** (assertions that must fail) show that the executions of interest are inside the bounds: with every
  fix, `o` is freed, and freed in an execution where the reader used it in a critical section that began with a
  leave.
- **Controls** (must fail with every fix): count every announcement as current; two bags instead of three; retire
  without unlinking.
- **Variants added in the review** (2026-12-01): the allocator's reuse (`-DREUSE`), a second retirement
  (`-DRETIRE2=1`), and three processors of which the third only enters the runtime (`-DNP=3 -DCHECKER`). See
  "A third processor, more objects, reuse".

**`checker-litmus.c`: a third processor, reduced.** The last steps before an early free when the processor that
advances the epoch is neither the retirer nor the reader, with the same `FIX_` flags.

## Verdicts

**The races exist** (`exist.c`, RC11). Each pair as written is a C11 data race:

| pair | accesses | result |
|---|---|---|
| `exist-epoch` | the plain load of `epoch` (`:108`) and the CAS that advances it (`:129`) | non-atomic race |
| `exist-ann` | the plain store of an announcement (`:133`) and another processor's plain load of it (`:123`) | non-atomic race |
| `exist-qbit` | `EBR_enterQuiescentState`'s plain load and store (`:48`) and that load (`:123`) | non-atomic race |
| `exist-epoch-cas` (control) | two CASes of `epoch` | no error, 2 executions |

Each access is one aligned 8-byte word, and Apple clang -O2 emits each as a single access and loads `epoch` once
per leave (`asm-probe.c`): a `mov`, `ldr` or `str`, except that on x86-64 `EBR_enterQuiescentState` is one unlocked
`orq $1` to the announcement (only its owner writes it), and on arm64 the leave loads `epoch` together with the
`announce` pointer in one `ldp`. So the values aren't torn; the question is the order.

**The early free, for the code as it is** (`ebr-model.c`, two processors):

| | `hmEBR` (`hm-current`) | `hhEBR` (`hh-current`) |
|---|---|---|
| RC11 (C11) | race between a reader's use and the free | race between a reader's use and the free |
| TSO (x86-64) | **no early free** in 29,091 executions | **early free**: the reader's write lands after the free |
| ARMv8 (AArch64) | **early free**: the reader's write lands after the free | **early free**: the reader's write lands after the free |

Read the `hhEBR` cell for TSO with this in mind: the model puts the reader's use right after the collector's
leave. In the code as compiled for x86-64 there is a full barrier in between, which hides this case today (see
"`hhEBR` on x86-64 today").

### The counterexamples

**`hhEBR`, TSO (store buffering).** P1 is the CC's processor and P0 retires a union-find node.
1. P1 sets the quiescent bit (`concurrent-collection.c:850`), and the store reaches memory.
2. P1 leaves (`:1113`): it stores its announcement without the bit, and the store waits in P1's store buffer.
3. P1's critical section loads `X` and gets `o`: under TSO the load goes ahead of the buffered store, before P0
   has unlinked `o` (or while the unlink is still in P0's own buffer). It reads `o` and writes into it; the write
   waits behind the announcement.
4. P0 unlinks `o`, retires it and keeps leaving. Each time it looks at P1 it still reads "quiescent", so it counts
   P1, advances the epoch three times alone and frees `o`.
5. P1's buffer drains: the announcement, then the write into `o`, which is free by now.

**`hmEBR`, ARMv8 (message passing, the reader's loads).**
1. P1 reads epoch 2 in a leave and announces 2.
2. P1's next critical section loads `X`. Nothing orders this load after the epoch load, so it can be satisfied
   first and return `o`, though P0 unlinked `o` before the epoch reached 2. P1 writes into `o` through it.
3. P0 sees P1's announcement of 2, advances to 3 and frees `o`. P1's write lands after the free.

**`hmEBR`, ARMv8, with an acquire load of the epoch only (the reader's stores).** A write P1 made into `o` in an
earlier critical section, before its announcements in program order, becomes visible after them and lands after the
free. A release store of the announcement orders it.

`hhEBR` under ARMv8 fails in both ways.

### `hhEBR` on x86-64 today

The store-buffering counterexample needs the CC's processor to read a node that another processor may retire
while its own announcement store is still in its store buffer. In the code, the leave at
`concurrent-collection.c:1113` is followed by `HM_HH_freeAllDependants` on the collector's own target heap
(`:1118`), statistics, and then, in both callers, a seq_cst store of `CC_DONE` (`:559`, `:594`). x86-64 compilers
emit a seq_cst store as `xchg` (`xchgl` in `asm-probe.c`'s `cc_done`, Apple clang 21), which empties the store
buffer. Between the leave and that store the processor reads only its own target's records, which no other
processor retires (read at ad125186b, for the lines between `:1113` and the two stores; not audited further).

So on x86-64, as compiled today, this early free is not expected to be reachable: an unrelated instruction happens
to stand where the fence belongs. The model's `hh-fenceq` row is that situation (a full barrier after the
collector's leave and nothing else changed), and it passes under TSO. It is still a defect in the source: C11 does
not make a seq_cst store a fence for later loads (`calib-sb-scstore`), nothing in `ebr.c` says the store is needed,
and on AArch64 the same store is an `stlr`, which doesn't order later loads.

## The fixes

Each row is one GenMC run per memory model. "no error, N" means all N complete executions were explored. An error
cell says what GenMC reported first, with the number of executions explored before it: a **race** between a
reader's use of `o` and the free (RC11), or a reader's **write after free** or **read after free** (an assertion).
"reached" means a witness's assertion failed, so the execution it names exists. Flags are `ebr-model.c`'s `FIX_`
macros without the prefix:

- `EPOCH_ACQ`: the epoch load (`:108`) is an acquire load;
- `ANN_REL`: the announcement stores (`:48`, `:133`) are release stores; `ANN_SC`: seq_cst instead;
- `ANN_ACQ`: the announcement loads (`:109`, `:123`) are acquire loads;
- `FENCE`: a seq_cst fence after every announcement store; `FENCE_LEAVE`: after every `:133` store only;
- `FENCE_IF_Q`: a seq_cst fence after `:133` only when the announcement it replaces had the quiescent bit, which
  is the CC's leave;
- `c11` = `EPOCH_ACQ ANN_REL ANN_ACQ`; `all` = `c11 FENCE`; `patch` = `EPOCH_ACQ ANN_REL FENCE_IF_Q`;
- `QBIT` is the `hhEBR` shape; under TSO and ARMv8 every `ebr-model.c` row also has `ATOMIC_FIELDS`.

`results.txt` notes "(warning: unordered writes)" on 29 TSO and ARMv8 rows, most of them "no error" and `main`'s
`tso hm-current` among them. GenMC v0.20.0 prints it when two writes to one location are not ordered by
happens-before (here a free and a reader's write, both relaxed atomics) in a graph it meets while exploring; it is
not a failed check.

| configuration | flags | expected | RC11 | TSO | ARMv8 |
|---|---|---|---|---|---|
| `hm-current` | (none) | ? | **race** (6,217) | no error, 29,091 | **write after free** (6,217) |
| `hm-annrel` | ANN_REL | ? | **race** (6,217) | no error, 29,091 | **write after free** (6,217) |
| `hm-epochacq` | EPOCH_ACQ | ? | **race** (2,466) | no error, 29,091 | **write after free** (2,467) |
| `hm-annrel-epochacq` | ANN_REL EPOCH_ACQ | ? | **race** (2,466) | no error, 29,091 | no error, 20,572 |
| `hm-c11` | c11 | ? | no error, 32,341 | no error, 29,091 | no error, 18,491 |
| `hm-all` | all | ok | no error, 17,457 | no error, 15,869 | no error, 17,457 |
| `hm-all-wit-free` | all WITNESS_FREE | err | reached (728) | reached (713) | reached (728) |
| `hm-all-wit-use-free` | all WITNESS_USE_THEN_FREE | err | reached (728) | reached (713) | reached (728) |
| `hm-all-wit-late-use-free` | all WITNESS_LATE_USE_THEN_FREE | err | reached (728) | reached (713) | reached (728) |
| `hm-all-ctl-skip-check` | all SKIP_CHECK | err | **race** (0) | **write after free** (0) | **write after free** (0) |
| `hm-all-ctl-two-bags` | all TWO_BAGS | err | **race** (298) | **write after free** (290) | **write after free** (298) |
| `hm-all-ctl-no-unlink` | all NO_UNLINK | err | **race** (541) | **write after free** (541) | **write after free** (541) |
| `hh-current` | QBIT | ? | **race** (4,672) | **write after free** (685) | **write after free** (4,672) |
| `hh-fence` | QBIT FENCE | ? | **race** (4) | no error, 123,996 | **write after free** (3,325) |
| `hh-annsc` | QBIT ANN_SC | ? | **race** (4,672) | **write after free** (685) | **write after free** (4,672) |
| `hh-annrel-epochacq` | QBIT ANN_REL EPOCH_ACQ | ? | **race** (2,984) | **write after free** (685) | **write after free** (4) |
| `hh-annrel-epochacq-fence` | QBIT ANN_REL EPOCH_ACQ FENCE | ? | no error, 124,351 | no error, 123,996 | no error, 124,351 |
| `hh-c11` | QBIT c11 | ? | **race** (685) | **write after free** (685) | **write after free** (4) |
| `hh-c11-annsc` | QBIT EPOCH_ACQ ANN_SC ANN_ACQ | ? | **race** (685) | **write after free** (685) | **write after free** (4) |
| `hh-fenceq` | QBIT FENCE_IF_Q | ? | **race** (3,920) | no error, 322,098 | **write after free** (96,106) |
| `hh-annrel-epochacq-fenceq` | QBIT ANN_REL EPOCH_ACQ FENCE_IF_Q | ? | **race** (685) | no error, 322,098 | no error, 141,216 |
| `hh-c11-fenceq` | QBIT c11 FENCE_IF_Q | ? | **race** (685) | no error, 322,098 | no error, 137,577 |
| `hh-all` | QBIT all | ok | no error, 124,351 | no error, 123,996 | no error, 124,351 |
| `hh-all-wit-use-free` | QBIT all WITNESS_USE_THEN_FREE | err | reached (4) | reached (4) | reached (4) |
| `hh-all-wit-late-use-free` | QBIT all WITNESS_LATE_USE_THEN_FREE | err | reached (2,766) | reached (2,557) | reached (2,766) |
| `hh-all-ctl-skip-check` | QBIT all SKIP_CHECK | err | **race** (0) | **write after free** (0) | **write after free** (0) |
| `hm-current-big` | L0=10 L1=4 | ? | **race** (168,850) | no error, 727,464 | **write after free** (168,850) |
| `hm-all-big` | all L0=10 L1=4 | ok | no error, 307,866 | no error, 278,443 | no error, 307,866 |
| `hm-all-big-wit-late-use-free` | all L0=10 L1=4 WITNESS_LATE_USE_THEN_FREE | err | reached (5,807) | reached (5,403) | reached (5,807) |
| `patch-hm` | patch | ? | **race** (2,466) | no error, 29,091 | no error, 20,572 |
| `patch-hm-wit-late-use-free` | patch WITNESS_LATE_USE_THEN_FREE | err | **race** (2,466) | reached (1,794) | reached (1,142) |
| `patch-hm-ctl-two-bags` | patch TWO_BAGS | err | **race** (983) | **write after free** (717) | **write after free** (540) |
| `patch-hh` | QBIT patch | ? | **race** (685) | no error, 322,098 | no error, 141,216 |
| `patch-hh-wit-late-use-free` | QBIT patch WITNESS_LATE_USE_THEN_FREE | err | **race** (685) | reached (9,327) | reached (4,528) |
| `patch-hh-ctl-skip-check` | QBIT patch SKIP_CHECK | err | **race** (0) | **write after free** (0) | **write after free** (0) |
| `patch-hm-big` | patch L0=10 L1=4 | ? | **race** (29,547) | no error, 727,464 | no error, 360,691 |
| `c11clean-hm` | c11 FENCE_LEAVE | ok | no error, 17,457 | no error, 15,869 | no error, 17,457 |
| `c11clean-hh` | QBIT c11 FENCE_LEAVE | ok | no error, 166,440 | no error, 151,847 | no error, 124,351 |
| `c11clean-hh-wit-late-use-free` | QBIT c11 FENCE_LEAVE WITNESS_LATE_USE_THEN_FREE | err | reached (2,815) | reached (2,606) | reached (2,766) |

What the table says:

- **x86-64 (TSO).** `hmEBR` needs nothing. `hhEBR` needs a full barrier after the leave that ends a quiescent
  period (`hh-fenceq`).
- **AArch64 (ARMv8).** Both instances need the acquire load of the epoch and the release store of the
  announcement (`hm-annrel-epochacq`; either one alone still fails). `hhEBR` also needs the fence
  (`hh-annrel-epochacq-fenceq`). On `hhEBR` each piece is needed too: without the release
  (`QBIT EPOCH_ACQ FENCE_IF_Q`) a write after free after 14,512 executions, without the acquire
  (`QBIT ANN_REL FENCE_IF_Q`) after 96,411, and with `patch` but `EBR_enterQuiescentState`'s store (`:48`) relaxed
  after 63,085 (no error under TSO, 322,098), so the release is needed at `:48` as well as at `:133`. (Run in the
  review of 2026-12-03; the first two are flag combinations of `ebr-model.c`, not in `run.sh`; the third needs a
  flag the published model doesn't have.)
- **The hardware-minimal fix** is those three together (`patch-hm`, `patch-hh`): no error under TSO and ARMv8. On
  x86-64 the acquire and the release are the same `mov`s as before, and the fence runs once per concurrent
  collection. On AArch64 they are an acquire load (`ldapr` from Apple clang for its default target, `ldar` for a
  generic armv8-a target) and an `stlr` at each leave. The review of 2026-12-03 also ran `patch-hh` with the longer
  horizon of the `-big` rows (`L0=10 L1=4`): no error under TSO (8,231,543 executions, 4 threads) and ARMv8
  (2,313,008, one thread).
- **C11 (RC11) asks for more,** so the hardware-minimal fix still races there:
  - a relaxed load of an announcement gives no happens-before from the announcing processor, so the announcement
    loads must be acquire loads (`hm-c11` passes, `hm-annrel-epochacq` races);
  - a fence on the quiescent side only isn't enough, because C11 doesn't count the retirer's seq_cst CAS of
    `epoch` as a fence for other locations (`calib-sb-fence-cas`). The fence has to follow every leave's store
    (`hh-c11-fenceq` races; `hh-all` and `c11clean-hh` pass).
- **A C11-clean fix** is `c11` plus a fence after every `:133` store (`c11clean-hm`, `c11clean-hh`, `hm-all`,
  `hh-all`): no race and no error in all three models. It costs a full fence per leave, two per runtime entry.
- **A seq_cst announcement store instead of the fence** (`hh-annsc`) fails in GenMC under all three models. For
  RC11 that is C11's answer. For TSO it isn't x86-64's: see "Calibration".

## A third processor, more objects, reuse

Added in the review of 2026-12-01, to see whether three of the model's limits hide anything.

**A third processor** (`checker-litmus.c`). With two processors, whoever advances the epoch is the retirer or the
reader. With three it can be a processor that is neither, and the order then has to pass through its load of an
announcement and its CAS. The full model with three processors is too large (below), so this is the reduced
shape: the last steps before an early free, with P0 retiring, P1 reading (inside a CC under `QBIT`), and P2 only
checking announcements and advancing the epoch. The outcome looked for is "the epoch reaches 3 and P1's load
returned the retired object", which sequential consistency forbids.

| configuration | flags | expected | RC11 | TSO | ARMv8 |
|---|---|---|---|---|---|
| `lit-hm-wit` | all WITNESS | err | reached (19) | reached (19) | reached (19) |
| `lit-hm-current` | (none) | ? | **early free allowed** (24) | no error, 24 | **early free allowed** (24) |
| `lit-hm-annrel` | ANN_REL | ? | **early free allowed** (24) | no error, 24 | **early free allowed** (24) |
| `lit-hm-epochacq` | EPOCH_ACQ | ? | **early free allowed** (24) | no error, 24 | **early free allowed** (24) |
| `lit-patch-hm` | patch | ? | **early free allowed** (24) | no error, 24 | no error, 24 |
| `lit-hm-c11` | c11 | ? | no error, 24 | no error, 24 | no error, 24 |
| `lit-hh-wit` | QBIT all WITNESS | err | reached (15) | reached (15) | reached (15) |
| `lit-hh-current` | QBIT | ? | **early free allowed** (18) | **early free allowed** (15) | **early free allowed** (18) |
| `lit-hh-fenceq` | QBIT FENCE_IF_Q | ? | **early free allowed** (18) | no error, 24 | **early free allowed** (18) |
| `lit-hh-annrel-epochacq` | QBIT ANN_REL EPOCH_ACQ | ? | **early free allowed** (18) | **early free allowed** (15) | **early free allowed** (15) |
| `lit-patch-hh` | QBIT patch | ? | **early free allowed** (18) | no error, 24 | no error, 24 |
| `lit-hh-c11-fenceq` | QBIT c11 FENCE_IF_Q | ? | **early free allowed** (15) | no error, 24 | no error, 24 |
| `lit-hh-all` | QBIT all | ok | no error, 24 | no error, 24 | no error, 24 |

Every verdict is the two-processor one: the same failures for the current code, the same fixes pass, and the same
fixes are not enough for C11.

**The full model with three processors** (`np3` = `-DNP=3 -DCHECKER -DL0=3 -DL1=2 -DLC=9`): the third processor
only enters the runtime, 9 times, the fewest with which it can advance the epoch three times; the retirer makes 3
leaves after retiring, so it can only watch the epoch; the reader makes 2.

| configuration | flags | expected | RC11 | TSO | ARMv8 |
|---|---|---|---|---|---|
| `np3-hm-current` | np3 (alone) | ? | not finished | no error, 1,621,876 (a) | not finished |
| `np3-hm-all-wit-late-use-free` | np3 all WITNESS_LATE_USE_THEN_FREE | err | reached (482,829) | reached (404,486) | reached (523,217) |
| `np3-patch-hm` | np3 patch | ? | - | no error, 1,621,876 | no error, 973,026 (a) |
| `np3-hh-current` | np3 QBIT | ? | - | not finished | - |
| `np3-patch-hh` | np3 QBIT patch | ? | - | no error, 31,114,543 (b) | - |

(a) Run in the review of 2026-12-03 with this folder's `run.sh` (`results.txt` has the earlier verdict, "not
finished" or no row): `np3-hm-current` under TSO with 4 threads and a 10-minute cap, 110 s; `np3-patch-hm` under
ARMv8, one thread, 682 s. (b) Run on 2026-12-03 with this folder's `run.sh` (`EBR_SLOW=1 EBR_NTHREADS=4
EBR_TIMEOUT=10h zsh run.sh tso '^np3-patch-hh$'`), 2,169 s with 4 threads on a shared machine; its line is at the
end of `results.txt`.

- The witness is reached in all three models, so a free after a late use is inside these bounds, about half a
  million executions in.
- The hardware-minimal fix passes for `hmEBR` under TSO (all 1,621,876 executions, 111 s with 4 threads) and
  under ARMv8 (973,026, one thread): the fix, on the architecture where `hmEBR` fails, with a third processor
  advancing the epoch. Under TSO the current code's `hmEBR` runs are the same executions (acquire and release
  change nothing there), and they pass too. For `hhEBR` the fix passes under TSO (31,114,543 executions), the one
  place where the fence is checked with an independent advancer in the full model.
- Not finished: the current code's `hmEBR` under ARMv8 (no counterexample in 30 minutes, one thread) and under
  RC11 (3 minutes); the current code's `hhEBR` under TSO (no counterexample in 15 minutes with 4 threads). Not
  run: `np3-patch-hh` under ARMv8 (hours on one thread: ARMv8 explored about 1,400 executions per second in the
  review, against 31 million executions for the TSO run), `np3-hm-all` and
  `np3-hh-all`. GenMC v0.20.0 aborts under `-arm8` with `-nthreads=4` on this model, so ARMv8 runs on one thread.
- So for three processors the full model confirms the fix in three cells (`hmEBR` under TSO and ARMv8, `hhEBR`
  under TSO), and the reduced shape covers the rest.

**A second retired object** (`-DRETIRE2=1`) and **the allocator's reuse** (`-DREUSE`):

| configuration | flags | expected | RC11 | TSO | ARMv8 |
|---|---|---|---|---|---|
| `reuse-hm-current` | REUSE | ? | **race** (6,217) | no error, 29,091 | **write after reuse** (6,217) |
| `reuse-hm-all` | all REUSE | ok | no error, 17,457 | no error, 15,869 | no error, 17,457 |
| `reuse-hm-all-wit-reuse` | all REUSE WITNESS_REUSE | err | reached (728) | reached (713) | reached (728) |
| `reuse-hh-current` | QBIT REUSE | ? | **race** (4,672) | **write after reuse** (685) | **write after reuse** (4,672) |
| `reuse-hh-all` | QBIT all REUSE | ok | no error, 124,351 | no error, 123,996 | no error, 124,351 |
| `reuse-patch-hm` | patch REUSE | ? | **race** (2,466) | no error, 29,091 | no error, 20,572 |
| `reuse-patch-hh` | QBIT patch REUSE | ? | **race** (685) | no error, 322,098 | no error, 141,216 |
| `retire2-hm-current` | RETIRE2=1 | ? | **race** (12,641) | no error, 56,590 | **write after free** (12,641) |
| `retire2-hm-all` | all RETIRE2=1 | ok | no error, 31,392 | no error, 23,518 | no error, 31,392 |
| `retire2-hm-all-wit-free2` | all RETIRE2=1 WITNESS_FREE2 | err | reached (1,014) | reached (948) | reached (1,014) |
| `retire2-hh-current` | QBIT RETIRE2=1 | ? | **race** (15,549) | **write after free** (1,374) | **write after free** (15,549) |
| `retire2-hh-all` | QBIT all RETIRE2=1 | ok | no error, 213,852 | no error, 196,862 | no error, 213,852 |
| `retire2-patch-hm` | patch RETIRE2=1 | ? | **race** (5,177) | no error, 56,590 | no error, 51,749 |
| `retire2-patch-hh` | QBIT patch RETIRE2=1 | ? | **race** (2,571) | no error, 655,925 | no error, 327,535 |

The verdicts are the ones with one object and without reuse, for the current code and for both fixes. With reuse,
the failure under TSO and ARMv8 shows as a reader's write landing in the block's next owner's data.

## Calibration

GenMC's memory models are implementations with their own choices, so two small programs check how v0.20.0
treats the shapes the verdicts rest on.

| configuration | what | RC11 | TSO | ARMv8 |
|---|---|---|---|---|
| `calib-sb-rlx` | (none) | outcome found (0) | outcome found (0) | outcome found (0) |
| `calib-sb-scstore` | SC_STORE | outcome found (0) | outcome found (0) | outcome found (0) |
| `calib-sb-fence` | FENCE | no error, 3 | no error, 3 | no error, 3 |
| `calib-sb-fence-cas` | FENCE T0_CAS | outcome found (0) | no error, 3 | no error, 3 |
| `calib-mp-plain` | (none) | **race** (1) | **race** (1) | no error, 2 |
| `calib-mp-atomic` | ATOMIC_DATA | outcome found (1) | no error, 2 | outcome found (1) |
| `calib-mp-wrel-dep` | ATOMIC_DATA W_REL | outcome found (1) | no error, 2 | no error, 2 |
| `calib-mp-wrel-nodep` | ATOMIC_DATA W_REL R_NODEP | outcome found (2) | no error, 3 | outcome found (2) |
| `calib-mp-wrel-nodep-racq` | ATOMIC_DATA W_REL R_NODEP R_ACQ | no error, 3 | no error, 3 | no error, 3 |

- **Store buffering** (`sb-calibration.c`): relaxed stores allow the outcome everywhere, and a seq_cst fence
  forbids it everywhere. **A seq_cst store does not forbid it under GenMC's `-tso`**, though on x86-64 it is an
  `xchg`, which does. So the `annsc` rows under TSO are GenMC's answer, not x86-64's, and a full barrier is
  modelled here with a fence.
- **A CAS in place of one fence** (`calib-sb-fence-cas`): forbidden under TSO and ARMv8, allowed under RC11; so
  C11 doesn't count the CAS as a fence, and the fence on the quiescent side alone isn't enough there. On
  hardware the retirer's side is ordered differently on the two architectures. On x86-64 by its CAS: `lock
  cmpxchg` empties the store buffer, which matters with the fence alone (`hh-fenceq`) when the retirer is also the
  processor that advances the epoch. On AArch64 by the fix's own release store and acquire load, not by the CAS's
  strength: in the review of 2026-12-03 the fix passed under ARMv8 with the CAS made acq_rel or relaxed (`patch-hm`
  20,928 and 25,368 executions, `patch-hh` 144,481 and 168,447; `patch-hh` under TSO 322,098 with either), with a
  copy of `ebr-model.c` whose CAS order is a macro (not kept here). That matters because on Linux aarch64
  `__sync_val_compare_and_swap` need not be a `casal` (an `ldaxr`/`stlxr` loop, or a call to an outline atomic),
  which wasn't probed.
- **Message passing** (`mp-calibration.c`):
  - with **plain** data, GenMC's `-arm8` finds no weak outcome (and reports no race). So under `-arm8` and `-tso`
    the object's words are relaxed atomics (`-DATOMIC_FIELDS`), and their values are checked with assertions;
  - with atomic data, `-arm8` reorders the writer's two relaxed stores, and a release store stops that;
  - it reorders the reader's two loads when the second doesn't depend on the first, and an acquire load, or an
    address dependency, stops that;
  - `-tso` reorders none of these.

## Limits and gaps

The verdicts are for the model, within its bounds. "Kind" says whether a gap can be filled: **deferred** (it can,
at a cost), **outside** (not with this approach), or **filled here** (done in the review of 2026-12-01).

| # | Gap | What it leaves out; could it change a verdict? | How to fill it | Kind |
|---|---|---|---|---|
| 1 | Two processors | A processor that is neither the retirer nor the reader, and that checks announcements and advances the epoch. A failure found with two processors stays a failure with more. A fix that passes with two could fail with a third in between. | `checker-litmus.c`, the reduced shape with a third processor that advances the epoch: the two-processor verdicts in all three models. The full model with three processors (`np3-*`): the fix passes for `hmEBR` under TSO and ARMv8 and for `hhEBR` under TSO (2026-12-03); `hhEBR` under ARMv8 and the current code's cells need many hours of GenMC, or a smaller encoding. | filled here in the reduced shape; the full model in part, the rest deferred |
| 2 | One retired object, one retirement point | Several objects in one bag or in different bags, and retirements at other moments (the epoch ahead of the retirer's announcement, bags already rotated). Bags and `EBR_retire` touch only the retiring processor's own state, and each object's free depends only on its bag and on the epoch protocol, so no change is expected. | `-DRETIRE2=1`: a second object retired one leave later, into the same bag or the next. Same verdicts. More retirement points: more leaves. | filled here for one more object; more is deferred |
| 3 | The allocator's reuse | In the base model the free writes `FREED` to every word, standing for any later write. Not modelled there: a free list, and a next owner that fills the block. Reuse can't remove an error (any access after the free is the error); it changes the symptom (a read of the next owner's data, a write into it). | `-DREUSE`: the free writes only the free list's word, and the retirer takes the block back after the leave and fills it. Same verdicts. | filled here |
| 4 | The code between a leave and the next use | The model's reader uses the object right after its leave. The real path has code in between: a full barrier there hides a store-buffering failure on that path, and on AArch64 a `casal`, a `dmb` or an acquire load between a leave and the next use hides the early load, and an `stlr` or a barrier before the next leave the late store; the runtime has many of them. So "through any runtime entry" holds in the model; which paths keep the window was not read. | Read the paths and the compiled code. Done for the collector's exit on x86-64 ("`hhEBR` on x86-64 today"). Not done on AArch64, for `gcc` on Linux, or for other compilers' choice of `xchg`. | filled here for the collector's exit on x86-64 with clang; the rest deferred |
| 5 | A fixed, short horizon | 9 and 3 leaves (11 and 4 in the `-big` rows): the epoch goes from 0 to 3 or 4, starting from EBR's initial state. Long runs aren't covered, though the protocol repeats with period 3 in the bags. | An inductive proof (a program logic for weak memory, or a transition system with an invariant). GenMC can't give it. | outside |
| 6 | Abstract critical sections | Which MPL paths read a retired object shortly after a runtime entry, and whether every caller unlinks before retiring (`ctl-no-unlink` shows what happens if one doesn't). The model assumes there is such a path. Its reader also takes the pointer anew from the link in every critical section and never keeps one across a leave: that is the protocol's precondition, not something the model checks (a mutator that kept a pointer to an old copy across a runtime entry would be unprotected under any memory order). | An audit of the barriers and collectors, or a model of them. | outside |
| 7 | One quiescent period, one collector | Two processors in a CC at once, repeated quiescent periods, a processor that both retires and reads. No new shape is expected. | More roles per processor in the model; larger runs. | deferred |
| 8 | GenMC's models | The verdicts are GenMC's ARMv8, TSO and RC11, with the choices found in "Calibration". ARMv8 here tracks dependencies; a compiler can remove a control dependency but not, in practice, the address dependency of a dereference. GenMC's acquire load is `ldar`; Apple clang emits `ldapr`, which drops the order from an earlier `stlr` to the load. The argument for the fix doesn't use that order, by hand; not model-checked. | The reduced shapes in another tool (herd7 with the official ARMv8 model). | deferred |
| 9 | The compiler | `asm-probe.c` was compiled with Apple clang at -O2 only. Whether another compiler re-loads `epoch` between `:113` and `:133`, which C allows for a plain variable, wasn't checked. | The same probe with `gcc` on Linux, x86-64 and AArch64. | deferred |
| 10 | Real hardware | Whether a processor ever keeps a store or a load pending that long. A model says what is allowed, not how likely it is. | A stress test of `ebr.c` itself on hardware ([`findings/ebr-ordering/`](../../findings/ebr-ordering/); below, "How likely it is"): done, and it fails on `main`. Whether an MPL program meets the window is still open. | filled for `ebr.c` alone (2026-12-02); MPL programs open |

## How likely it is

**In a stress test, it happens.** A small C program links `ebr.c` unchanged (upstream `main`'s, fork PR 51's, and
controls made from `main`'s): writers publish an object, retire the old one and leave; readers leave, load the link
and use the object; the free poisons the object, so a use after the free is detected. It is
[`findings/ebr-ordering/`](../../findings/ebr-ordering/), with its runs of 2026-12-02 in `records/` there. On `main`
it detects one in both shapes on arm64 (macOS on Apple M5 Pro; Linux aarch64): the store-buffering shape
(`hhEBR`'s) also without help, the message-passing shape (`hmEBR`'s) only when the leave's loads are delayed on
purpose (the reader's `ebr` pointer computed through cache-missing loads, standing for a miss on the epoch's line).
On x86-64 (Linux; and under Rosetta's TSO mode) it detects one in the store-buffering shape, also without the delay,
and never in the message-passing shape, as the model says. `main` failed in 66 of 192 runs on the three platforms
(Linux aarch64 18 of 42, x86-64 13 of 42, the Mac 35 of 108). With fork PR 51's orders no run failed (0 of 192),
nor did a control with every access seq_cst and fenced (0 of 132). The test runs EBR much faster than MPL does (a
retirement at every leave, leaves tens of nanoseconds apart), most of its failing configurations use the delay
technique, and on x86-64 it has no `CC_DONE` store after the leave, so it shows that the window exists on real
processors, not that MPL programs hit it. It compares `main` with the whole fix: that each order is needed is shown
in the model only. (Its `ebr.c` unit is built without auto-vectorization: `EBR_new` allocates the `aligned(128)`
`EBR_local` array with `malloc`, and GCC 15 at `-O2` on x86-64 initializes it with 32-byte aligned stores for the
test's stub layout, which fault; MPL's own build uses 16-byte stores there.)

**In MPL, unlikely.** No crash, wrong result or failed assertion has been tied to this. Every failure in the model needs one processor's
single pending store (TSO), early load or late store (ARMv8) to stay pending while the other processors advance the
epoch two or three times. Each advance needs one processor to look at every processor, one per leave, and every
processor that isn't quiescent to leave in that epoch. In the two-processor counterexamples the retirer makes about
nine leaves while the one access waits. A store buffer drains and a reorder window closes within nanoseconds to a
microsecond, and runtime entries are at least hundreds of instructions apart. For `hhEBR` on x86-64 the code as
compiled also has a full barrier in the way.

So this is a defect of the source, seen in `ebr.c` under stress but not in an MPL program: the code uses plain
accesses where the protocol's argument needs an order, C11 calls that a data race, both architectures allow the
executions that break it, and real processors produce them when the protocol runs fast enough.

## What it led to

- **A correction on upstream issue 274.** That issue's options 3 and 4 retire remembered-set chunks through
  `hmEBR`, and the text called option 3 sound for the use after free. A
  [follow-up comment](https://github.com/MPLLang/mpl/issues/274#issuecomment-7317123341) of 2026-12-01 says that
  this also needs ordering in `ebr.c` on AArch64, with the `hmEBR` result above.
- **The `hhEBR` result** has not been reported upstream as an issue.
- **A fix on the fork, fork PR 51:** one change to `ebr.c`, which both instances share. It is the
  hardware-minimal set (the `patch-*` rows). The C11-clean set is the `c11clean-*` rows.
- **Upstream issue 271** (false sharing of EBR's per-processor data, because of `malloc`'s alignment) is a
  different problem in the same file. Its fix changes how `EBR_new` allocates, not what a leave does. The model has
  no layout, so its verdicts are the same with or without that fix (fork PR 39, branch `gc-ebr-align`). On AArch64
  the ordering fix adds an acquire load (`ldapr` or `ldar`) and an `stlr` per leave, and that issue's program is
  where a leave's cost shows.

## How to run

GenMC v0.20.0 (commit fab5bba, built with LLVM 22.1.8), and zsh.

```
zsh run.sh                      # every configuration under rc11, tso and arm8: about 90 minutes on one core
zsh run.sh arm8 '^hm-'          # some memory models, and the configurations whose name matches
EBR_SLOW=1 EBR_NTHREADS=4 zsh run.sh rc11,tso '^np3-'    # the three-processor rows, 4 GenMC threads
EBR_SLOW=1 EBR_TIMEOUT=30m zsh run.sh arm8 '^np3-'       # under ARMv8: one thread (-nthreads=4 aborts there)
zsh summarize.sh > results.txt  # one line per run, from out/
```

- `GENMC` names the binary (default `genmc`). `EBR_TIMEOUT` caps each run (default `12m`; needs `timeout` or
  `gtimeout`). The caps behind `results.txt`'s three-processor rows are in its header; the slow group has seven
  configurations, of which `np3-hm-all` and `np3-hh-all` were never run, and `np3-patch-hh` under TSO only (it
  takes about 40 minutes with 4 threads; give it `EBR_TIMEOUT=10h` or so).
- Each run is `genmc -MODEL -disable-mm-detector -disable-estimation -- [-DATOMIC_FIELDS] FLAGS FILE`. Its full
  output, with the counterexample's execution graph, goes to `out/MODEL-NAME.out.txt` (not kept in the repository).
- Each run used about 46 MB of memory.
- The asm probe: `clang -O2 -S -target x86_64-apple-macos12 asm-probe.c`, and the same with
  `-target arm64-apple-macos12` (Apple clang 21).

## Files

| File | What |
|---|---|
| `ebr-model.c` | the model of `ebr.c`: the leave, the quiescent bit, the bags, a retirer and readers; the fixes, shapes, controls and witnesses as `-D` flags |
| `exist.c` | the three racy pairs as written, and a control |
| `checker-litmus.c` | the reduced shape with a third processor that advances the epoch |
| `sb-calibration.c`, `mp-calibration.c` | store buffering and message passing, to see what GenMC's models reorder |
| `asm-probe.c` | `EBR_leaveQuiescentState`, `EBR_enterQuiescentState` and the `CC_DONE` store, to see what they compile to |
| `run.sh`, `summarize.sh` | run every configuration; print the table from the logs |
| `results.txt` | the result of every run of the review's pass (2026-12-01), and at its end the `np3-patch-hh` run of 2026-12-03 |

## Review status

Model-checked within the bounds above; not a proof. The model was written on 2026-11-30 and reviewed on 2026-12-01
by a separate pass that had not written it. That review:
- read the model against `ebr.c` and its callers at ad125186b;
- reran every configuration from this folder, with the same verdicts and execution counts as the first pass;
- added the message-passing calibration, the CAS row of the store-buffering calibration, `checker-litmus.c`, and
  the reuse, second-retirement and three-processor variants;
- added the note on the collector's `CC_DONE` store ("`hhEBR` on x86-64 today").

A second independent review (2026-12-03) read the folder from a clean export, checked every cited line at
ad125186b and every table cell against `results.txt`, and reran 106 of the published rows with the same verdicts
and execution counts. Its corrections are in this text: `ldapr` beside `ldar`; the three-processor cells it filled
(`np3-hm-current` under TSO, `np3-patch-hm` under ARMv8); the commands for the three-processor rows; the stress
test's delay technique; what orders the retirer's side (the fix passes under ARMv8 with the CAS weakened); each
order needed on `hhEBR`; the longer `patch-hh` horizon; and smaller ones (the third epoch change, the compiled
accesses, the TSO step, `chunk.c`'s lines, the "unordered writes" warning, the AArch64 path in gap 4, the
reader's precondition in gap 6). `np3-patch-hh` under TSO was run after it.

---

I used AI coding assistants (large language models) to help make the model and write this text, and for both reviews. I've verified it myself and reviewed it.
