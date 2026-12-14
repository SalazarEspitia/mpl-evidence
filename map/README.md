# How the fixes depend on each other

Each fix here comes with an argument that it is right, and each argument rests on premises: things that must be
true of the runtime for it to hold. Several premises are false on upstream `main`, and other fixes are what make
them true. This page maps that: for each fix or design, the premises its proof assumes, what secures each premise,
and what the fix secures for others. The proofs and models are in [`../proofs/`](../proofs/), the reproducers in
[`../findings/`](../findings/).

State as of 2026-12-05. It is a summary of the folders' own notes, not a new result: where a link below and a
folder's README disagree, the README is right.

**Tested together:** [`combinations.md`](combinations.md) runs six combinations of the open fork PRs on Linux CI
and compares what this map predicts with what happened.

**Checks the fork PRs cite:** [`pr-checks/`](pr-checks/) keeps the regression-suite and examples tables that fork PRs
cite from temporary branches, since the CI keeps a run's tables only 7 days.

## How to read it

Each link is marked by how it is established:

| Mark | Meaning |
|---|---|
| [P] | a theorem of a mechanized model (Rocq or Iris) |
| [M] | a bounded check (GenMC, TLA+, an explicit-state Python search, herd7) |
| [T] | a run of a program or a stress test |
| [C] | code reading |
| [I] | inference |
| 🛑&nbsp;**open** | no change or proof covers it yet |

The models are of the design, not of the C, and the model checkers cover small configurations. Two premises that
connect in the graph can sit in different models that are not connected to each other (A4 below is one case).

## The graphs

Fixes on the left, premises in the middle, the designs and results that rest on them on the right. A solid arrow is
a link a model proves or checks ([P] or [M]); a dashed arrow is anything weaker: program runs ([T]), code reading
([C]) or inference ([I]). The table gives each link's marks. A premise drawn in red is false on `main` in a model
run or a test. The Mermaid graphs split the picture in two to stay readable; EBR, ENT and lemma S appear in both,
and each is the same premise in both.

### The whole picture

<p align="center"><img src="deps-graph.svg" width="100%" alt="How the fixes secure the premises of other fixes' proofs"></p>

The blue arrow: design E's model proves A4, in a different model from the walk model that assumes it. The picture
is built from [`deps-graph.tex`](deps-graph.tex) (TikZ: `pdflatex`, then `pdftocairo -svg`). The two graphs below
draw the same links in two halves, as Mermaid.

### Entangled reads, pins and the parallel clear

```mermaid
flowchart LR
  frb["fork PR 58: read barrier fast path"]
  fhdr["fork PR 54: header atomics"]
  f52["fork PR 52: issue 287's window"]
  f51["fork PR 51 / upstream PR 298: EBR ordering"]
  f45["fork PR 45 / upstream PR 296 (issue 282) + RFixed (fork PR 56)"]
  f277["upstream PR 277 (merged)"]
  f293["fork PR 50 / upstream PR 293: unpin-depth cap"]
  fent["ENT fixes 1 and 2 (prototypes; fix 2 to redo)"]
  fa["fork PR 55: walk change (a)"]

  pRB["RB: entangled reads take the slow path"]
  pEBR["EBR: frees only after readers"]
  pA1["A1: adds only on live chunks"]
  pG["G (+RS): keep objects pinned below the collection's depth"]
  pFree["free premise, walked lists"]
  pT1["T1: clear set in the thread's own chain, depth at most d"]
  pC4["C4: only a thread's own collections touch its heaps"]
  pWB["wb_sound (D1)"]
  pENT["ENT: a third thread's objects already pinned"]
  pSF["sched_sf (a theorem of the deque model)"]
  pS["lemma S"]

  rPC(["upstream PR 278 + the route: the parallel clear (issue 261)"])
  rWC(["weak cells (fork PR 36)"])

  frb --> pRB
  fhdr --> pA1
  f52 --> pA1
  f51 -->|"hardware models; C11 needs its variant"| pEBR
  f52 -.-> pG
  f45 --> pG
  f277 --> pFree
  f293 -.->|"depth clause: assumed with the cap"| pT1
  f293 -.-> pC4
  f293 --> pWB
  fent -.-> pENT
  fa --> pS
  pRB -.-> pA1
  pEBR -.-> pA1
  pENT --> pS
  pSF --> pS

  pA1 --> rPC
  pG --> rPC
  pFree --> rPC
  pT1 --> rPC
  pC4 --> rPC
  pS --> rPC
  pA1 -.-> rWC
  pEBR -.-> rWC
  pWB --> rWC
  pS --> rWC

  classDef fix fill:#e8eefc,stroke:#3b5998,color:#111
  classDef prem fill:#f2f2f2,stroke:#666,color:#111
  classDef bad fill:#f2f2f2,stroke:#b22222,stroke-width:3px,color:#111
  classDef res fill:#e6f4e6,stroke:#2e7d32,color:#111
  class frb,fhdr,f52,f51,f45,f277,f293,fent,fa fix
  class pFree,pC4,pWB,pSF,pS prem
  class pRB,pEBR,pA1,pG,pT1,pENT bad
  class rPC,rWC res
```

### The top level and EBR

```mermaid
flowchart LR
  f5["fork PR 5 / upstream PR 297: boot chunk"]
  f40["fork PR 40: start-up flag"]
  f51["fork PR 51 / upstream PR 298: EBR ordering"]

  pBoot["Boot: no user object at depth 0 after it"]
  pFlag["Flag: start-up hand-off visible"]
  pEBR["EBR: frees only after readers"]
  pA4["A4 (+P0): nothing at depth 0 before the boot"]
  pENT["ENT: a third thread's objects already pinned"]
  pS["lemma S"]

  rE(["design E (fork PR 34)"])
  rO1(["Option 1 (fork PR 35)"])

  f5 -.-> pBoot
  f40 -.-> pFlag
  f51 -->|"hardware models; C11 needs its variant"| pEBR
  pBoot -.-> rE
  pFlag --> rE
  pEBR -.-> rE
  pEBR -.-> rO1
  rE ==>|"E's model proves it"| pA4
  pA4 -->|"assumed by the walk model's proof of S, at depth 0"| pS
  pBoot -->|"a joint-model run"| pENT
  pENT --> pS

  classDef fix fill:#e8eefc,stroke:#3b5998,color:#111
  classDef prem fill:#f2f2f2,stroke:#666,color:#111
  classDef bad fill:#f2f2f2,stroke:#b22222,stroke-width:3px,color:#111
  classDef res fill:#e6f4e6,stroke:#2e7d32,color:#111
  class f5,f40,f51 fix
  class pFlag,pA4,pS prem
  class pBoot,pEBR,pENT bad
  class rE,rO1 res
```

Why each red premise is false on `main`:

- **RB**: the inlined fast path can read the header before the field, with GCC and clang on x86-64 and arm64
  ([`../findings/rb-fastpath/`](../findings/rb-fastpath/)).
- **EBR**: in the ARMv8 model, and on hardware in a stress test of `ebr.c`
  ([`../proofs/ebr-genmc/`](../proofs/ebr-genmc/), [`../findings/ebr-ordering/`](../findings/ebr-ordering/)).
- **A1**: through issue 287's window and the root relocation's plain store
  ([`../proofs/parclear-route-a1word/`](../proofs/parclear-route-a1word/)).
- **G**: through issue 282 and walk bug 2.
- **T1**: after an issue 270 write; and its ownership clause fails with `make_entangled`'s walk, in a model of the
  walk, with or without the cap (🛑&nbsp;**open**: no fix covers it yet)
  ([`../proofs/parclear-route-paths/`](../proofs/parclear-route-paths/)).
- **ENT**: through two holes, both also shown in programs.
- **Boot**: through finding 1b ([`../findings/boot-depth0-chunk/`](../findings/boot-depth0-chunk/)).

Not drawn: a joint model of all the fixes together (not published), and the knots its hand-written rules show. The
arrow from Boot to ENT is one of its runs (ENT's fix 1 misses a depth-0 destination). The A4 that design E's model
proves and the A4 that the walk model assumes are in two models that are not connected.

## The premises

- **A1**: An entry is added only for an object whose chunk is live, and stays live during the add (`ES_add`'s `fetch_or`, count and store). In the models it also stands for ``the CC sweep's read-then-free and the add behave as one step'' (`parclear-route-a1/NOTE.md`).
- **T1**: At the take of a parallel clear at depth d, every entry of the clear set points into a chunk of the clearing thread's *own* chain (ownership clause) at depth ≤ d (depth clause).
- **G (+RS)**: A local collection keeps every object pinned below its own depth, whether reached or not; RS is the remembered-set completeness that G needs.
- **S**: Lemma S: an object a collection copies has no entry in a list the collection does not walk.
- **C4**: Only a thread's own collections touch its chain's heaps.
- **wb_sound (D1)**: The write barrier's entangled branch never pins deeper than the source's heap.
- **sched_sf**: Thieves take a thread's shallowest fork first (the steal order).
- **ENT**: An object that a walk reaches in a third thread's heap is already pinned at or below the fork between the walk root's owner and its owner.
- **A4, P0**: Before the boot there is no suspect and no pin at depth 0; an immutable object of depth 0 points only to depth 0.
- **HH-A1**: (gpfsl) Every add to a chunk happens before the chunk's free, in C11's happens-before.
- **EBR**: A retired object is freed only after every processor that could hold it has passed a quiescent point, under the hardware's ordering and C11's.
- **Boot**: After the boot, no user object is allocated in the root heap (fork PR 5's subject).
- **Flag**: The start-up hand-off is visible: a running processor has seen the whole count (E's `view_ok`).
- **RB**: A read that loads an entangled pointer also sees its object's suspect bit, so it takes the read barrier's slow path: the inlined fast path loads the field no later than it tests the header. Every model takes a read as one sequentially consistent step, which includes this.

## Review in groups

Because a fix's argument brings in the premises it rests on, the fixes are easier to review as groups than one at a
time. In the order the graph suggests (each group's premises come from the groups before it):

1. **Entangled reads and pins:** the fast-path fix (fork PR 58), issue 287's window (fork PR 52) and the header
   accesses (fork PR 54) first; then the pinning fixes: the unpin-depth cap (upstream PR 293), the `PIN_ANY` case
   (issue 282, upstream PR 296), the root entry (fork PR 56) and walk change (a) (fork PR 55). The debug write
   barrier (upstream PR 290), the local collector's write-back (upstream PR 291) and the compare-and-swap repair
   (fork PR 57) belong here too; the explicit stack in `make_entangled` (upstream PR 276) touches the same
   function.
2. **Suspect entries and the parallel join clear:** upstream PRs 277 and 278 (merged), and the parallel clear with
   the route. Its argument needs group 1 (A1, G), and T1's ownership clause, which is still 🛑&nbsp;**open**.
3. **EBR:** the false sharing (issue 271) and the memory ordering (upstream PR 298).
4. **Remembered sets and the concurrent collector's lists:** upstream PRs 272 and 273, which go together, and 292,
   which builds on 288 (merged); issue 274 is still open.
5. **The top level (issue 115):** the boot chunk (upstream PR 297) first, then a design for depth 0 before the boot.

The compile fixes (upstream PRs 280, 284, 295) and the statistics and documentation changes share no premise with
the rows below.

## The table

One row per fix or design. "Secured by" names the change that makes the premise true, or says that nothing does
yet.

| Fix or design (state) | Premises its proof assumes | Secured by | Secures for others |
|---|---|---|---|
| upstream PR 277, fork PR 19 (merged 11-29) | Its own argument is code-level [C]; the comment it carries says an entry can still point into a freed chunk through issue 261 and the parallel clear (`hierarchical-heap-collection.c:1173`) | upstream PR 278 for the CC path; the route (or weak cells) for the parallel path | The walked-lists half of the free premise in the parallel-clear models; without it `route-nostop` fails [M] |
| upstream PR 278, maintainer's (merged 11-30) | A1: the keep rule's comment says nothing in a kept chunk is reachable, so no entry can be added for it (`concurrent-collection.c:1021-1026` at `8fc581924`) [C]; with the sweep split as in the C and A1 dropped, a chunk is freed under a live entry in 4 steps [M] | A1: fork PR 52 [P] with atomic header accesses [M], and fork PR 51 for the `hmEBR` case [M] | issue 261's CC path (`cc_free_no_entry` [P]); with the route, the parallel clear |
| The route (the maintainer's proposal on issue 261, with the extension posted there; fork branch `try-parclear-no-lgc`, `a4e8dce65`) | A1, T1, G (with S), C4: the models' premises [P][M] | A1 as above; T1's depth clause: assumed with upstream PR 293's cap [I]; T1's ownership clause: *fails* with the walk [P]; replaceable by T1's chain form (`Window.v`) [P], itself checked only within bounds [M]; G: fork PR 45 with `RFixed` [P], its atomicity premise: fork PR 52 [I]; S [P] with ENT, which needs ENT's fixes (joint model) [P]; C4 from T1's ownership clause [P] plus scope rules [C] | issue 261's third path |
| Weak cells, fork PR 36 (prototype) | HH-A1 (gpfsl); `wb_sound`; lemma S, with `sched_sf` or change (a), and ENT; A4 and P0 at depth 0 | HH-A1: fork PR 52 for entangled reads, the C11 variant of fork PR 51 for EBR frees [I] (the PR's own orders leave RC11's race), and atomic header reads under a lease [I]; `wb_sound`: upstream PR 293 (`Cap.v`) [P]; `sched_sf`: a theorem of a model of spork's deque [P]; ENT: fix 1 and a repaired fix 2, within bounds [M], not proved 🛑&nbsp;**open**; A4: E's model [P], not connected [I] | All three issue 261 paths by construction (an alternative to upstream PR 278 + the route) |
| upstream PR 293, fork PR 50 (open) | The labels and depths it reads (`decheck.c:484-493` at `358949955`) [C]; runs on three platforms [T]; its own proof (25 theorems) [P] | — | `wb_sound` [P]; T1's depth clause (assumed with it) [I]; removes C4's over-deep-heap exception [C]; closes issue 270's second failure [P][T]; the base of ENT's fix 1, which needs a third cap (`fix1_needs_dst`) [P] |
| fork PR 52, issue 287 (fork only) | One reader, one object, one collection at a time; EBR correct; SC steps; under C11, atomic header accesses [M] | EBR: fork PR 51; header accesses: fork PR 54; the reader's load order (RB): the fast-path fix | A1 for entangled reads [P]; G's premise A (no pin races a collection) [I]; through A1, upstream PR 278's keep rule; the window the compare-and-swap repair runs in [C] |
| fork PR 54, header atomics (fork only) | Its audit of 57 header accesses [C]; GenMC 440 runs [M]; Linux CI: suite and examples as `main` [T] | — | A1 at word level under C11, with fork PR 52 [M]; with fork PR 52, issue 287's program right on aarch64 (15 of 15), on x86-64 only with `-fno-tree-sink` (the report) or with the fast-path fix (16 of 16 on fork PR 52) [T] |
| Read barrier fast-path fix, fork PR 58 (`d5ba2d9c3`; tested as `d0eca883a`, the same tree apart from a comment) | The reader's acquire load of the field, then the plain header load, rules out the bad outcome under the Arm and x86-TSO models with `main`'s writer (herd7, [`../proofs/rb-fastpath-herd7/`](../proofs/rb-fastpath-herd7/)) [M]; under RC11 the writer also needs a release store (built: next column); in 37 programs on 11 platform and compiler pairs the checker finds no header load first, and on the six builds whose disassembly is kept each header load pairs with its own acquire or field load [T] | The writer's release store under C11 ("option B", branch `fix-rb-fastpath-release` on the fork): with the acquire load, Never under RC11, also when another thread set the bit (herd7) [M]; tests on macOS and Linux x86-64 (CI on a temporary branch) [T]; not a PR yet 🛑&nbsp;**open** | RB, the reader's half of fork PR 52's SC steps [I]: issue 287's program right in 16 of 16 x86-64 runs on fork PR 52 (4 of 16 wrong without) [T]; fork PR 57's later-round refused swaps (F2) gone [T] |
| fork PR 51, upstream PR 298, EBR ordering (open) | GenMC shapes [M]; a hardware stress test [T] | — | A1's `hmEBR` case [M]; weak cells' HH-A1 only in its C11 variant [I]; E's E-A7 for the waiting processors [C]; option 1's fence [M]; issue 274's options 3 and 4 [I] |
| fork PR 45, upstream PR 296, issue 282 (open) | In the G proof: a root rule other than the code's; premise A (atomic collections and pins); C (the CC frees nothing pinned below its depth); D; ENT; `sched_sf` | Root rule: fork PR 56 (RFixed) [P][T]; A: fork PR 52 [I]; C, D: [I]; ENT: 🛑&nbsp;**open** | G [P] (only with `RFixed` or `RGuard`); with the code's root rule `root_no_entry` fails [P], and a program reaches it: walk bug 2, every run of `main` and of fork PR 45 alone [T] |
| fork PR 56, RFixed (fork only) | Rule `RGuard` of the G model (62 theorems) [P]; walk bug 2's programs [T] | — | G, with fork PR 45 [P]; walk bug 2 gone with or without fork PR 45: 0 of 690 rounds, 0 of 600 with an immutable root [T] |
| ENT fixes 1 and 2 (prototype branches, not pushed) | The pointer layer's steps [C]; the invariant is not proved inductive with both fixes 🛑&nbsp;**open**; fix 2 as first stated breaks the walk's skip rule (13–14 steps) [M] | Fix 1: upstream PR 293's cap plus the destination's depth [P]; at depth 0, fork PR 5 or its own extension [M] | ENT, hence S for a third thread's objects, and G's ENT premise; each closes its hole in a program (200 of 200 rounds lost on `main`, 0 with the fix) [T]; fix 1 is the same branch as upstream PR 290 (`assign.c:222-224`) |
| fork PR 55, walk change (a) (fork only) | — | — | Lemma S without the steal order [P]; walk bug 1 gone in programs (0 of 1,600 and 0 of 1,000 rounds lost) [T] |
| upstream PR 291, fork PR 43 (open) | GenMC, 118 runs [M]; G is unchanged by it (it repairs a lost store, not a free) [C] | — | Correct contents of entangled objects across a collection [M][T]; the compare-and-swap repair's second swap [M]; shares the two stores of `markAndAdd` with fork PR 54 (a textual conflict) [C] |
| fork PR 57, compare-and-swap repair (fork only) | upstream PR 291's CAS write-back (with `main`'s plain store the second swap is undone) [M]; fork PR 52's window [C] | upstream PR 291, fork PR 52 | An ML compare-and-swap returns the expected value exactly when it swapped (GenMC 270 runs) [M]; 0 of 100 rounds wrong with a delay [T]; F2: round 1 by fork PR 5, later x86-64 rounds by the fast-path fix [T] |
| upstream PR 292, fork PR 44 (open) | The depth check that `registerCont` and `promoteChunks` already make [C]; the join's wait and the order of the deque push and `setDepth` [P][C]; upstream PR 288's acquire [M] | upstream PR 288 (merged); upstream PR 272, upstream PR 273 for testing | No push into a freed CC root list by the thread's descendants [P][T]; an entangled writer still crashes (8 steps; `entwr` 10 of 10) 🛑&nbsp;**open** |
| upstream PR 272, upstream PR 273, fork PR 30, fork PR 31 (open) | Each other: the walk visits every entry it must only with both [M]; issue 274 unresolved: a different race on the same lists 🛑&nbsp;**open** | — | upstream PR 290's and upstream PR 292's tests reach their own paths only with upstream PR 272 applied [T] |
| upstream PR 290, fork PR 46 (open) | Debug only | — | Debug runs on entangled programs; ENT's fix 1 would change the same branch's release behaviour [I] |
| upstream PR 276, fork PR 38 (open) | — (changes no premise) [C] | — | Runs on deep structures, which the tests of these paths need |
| Design E, fork PR 34 (prototype) | E-A1 to E-A7; a5; `view_ok`; the boot comment in `GC_HH_setDepth` | A4: its own proof [P]; E-A7: fork PR 51 [C]; `view_ok`: fork PR 40 [C]; the comment: fork PR 5 [C]; space with many deep threads: the stack-count fix (now in fork PR 34) [P][T] | A4 for the walk models, if E lands [P] (another model) |
| fork PR 5, boot chunk (open) | Its own proof (50 theorems) [P]; tests [T] | — | E's comment [C]; no user object in the root heap after the boot (299 runs of 286 programs) [T]; finding 1b's test right [T]; P0 [I]; ENT fix 1 at depth 0 [M]; a depth-0 holder's lost write gone in a quick check (`walkd0`, a candidate) [T] |
| fork PR 40, start-up flag (open) | [C]; a stress test [T] | — | E's `view_ok` [C] |
| Option 1, fork PR 35 (prototype) | Its EBR wait needs a fence [M] | fork PR 51 on ARMv8 [I] | — |
| upstream PR 280, upstream PR 284, upstream PR 295; statistics and documentation PRs | No premise shared with the rows above | — | — |

---

I used AI coding assistants (large language models) to help make this map from my report's dependency section (not published) and the proof folders' notes, and to draw the graphs. I've checked it against the folders myself.
