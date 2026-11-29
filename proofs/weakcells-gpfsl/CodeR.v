(** * The weak-cell protocol of fork PR 36 in lambda-RC11, with cells that are freed.

    The same model as Code.v (read its header), with one change: [free_cell], ES_freeCell
    on a published cell, is a real deallocation of the cell's block, where Code.v made it
    a no-op.  The C at fork branch cc-suspects-weakcells a10b92dc1 (the rebase of c08f29257
    onto main 300aaf276) has the same weak-cell code as c08f29257 apart from the added
    [GC_state s] arguments (entanglement-suspects.c:74, :302, :317, :346, :547).  The
    line numbers of entanglement-suspects.c and chunk.c are the same at both commits;
    copySuspect (hierarchical-heap-collection.c:1194-1279 at c08f29257) is at :1195-1281
    at a10b92dc1 (its lease :1207, header read :1214, retarget :1252).

    ES_freeCell (entanglement-suspects.c:61-66) gives the cell back to the processor's
    fixed-size allocator ([freeFixedSize], fixed-size-allocator.c), which hands it to the
    next [allocateFixedSize] on that processor: the cell is recycled.  lambda-RC11 never
    reuses a location, but an access to a freed location is stuck in ORC11 (a use after
    free, or a race with the free), so proving that no thread is stuck proves that no
    access through a stale cell pointer ever happens; then none can reach a recycled cell
    either (NOTE.md, "Addresses are never reused"). *)

From gpfsl.lang Require Export notation.
From gpfsl.logic Require Export atomic_exchange.

Require Import iris.prelude.options.

Definition DEAD  : Z := 1.            (* ES_CELL_DEAD *)
Definition LEASE : Z := 2.            (* ES_CELL_LEASE *)
Definition REF   : Z := 16777216.     (* ES_CELL_REF = 2^24 *)

(** [w & ES_CELL_DEAD]: odd. *)
Notation is_dead w := (w `mod` #2 = #1)%E.
(** [w & ES_CELL_LEASE_MASK] (bits 1-23) is not zero. *)
Notation is_leased w := (#2 ≤ w `mod` #REF)%E.
(** [0 == (w & ~ES_CELL_DEAD)]: no lease and no reference (the word is 0 or 1). *)
Notation is_empty w := (w ≤ #1)%E.

(** ES_freeCell (entanglement-suspects.c:61-66): the cell's block is freed.  The debug
    load of its assertion (:63) is left out, with the statistics.  It is called at the
    three places where an RMW left the word at "dead, no lease, no reference"
    (:105-106 in ES_newEntry's dead branch, :122-123 in ES_lease, :208-209 in
    ES_chunkDying), and on the unpublished cell of a lost install race (:83-84, [cell_of],
    which frees it directly). *)
Definition free_cell : val := λ: ["c"], Free #1 "c".

(** ES_cellOf (entanglement-suspects.c:68-87).
    The relaxed store of the fresh cell's first word (:75) is a non-atomic store here:
    the cell is private until the CAS publishes it, so the two have the same executions,
    and the non-atomic one has the stricter race condition.  A failed CAS returns the
    word it read in C (:77, acquire on failure); lambda-RC11's CAS returns a boolean, so
    the model reads the field again with an acquire load. *)
Definition cell_of : val :=
  λ: ["ch"],
    let: "c" := !ᵃᶜ "ch" in
    if: "c" = #0 then
      let: "fresh" := Alloc #1 in
      "fresh" <- #REF ;;
      if: CAS "ch" #0 "fresh" AcqRel Relaxed AcqRel then "fresh"
      else (Free #1 "fresh" ;; !ᵃᶜ "ch")
    else "c".

(** ES_newEntry (entanglement-suspects.c:89-112): the cell of the chunk with one more
    reference, or #0 if the cell was found dead (the branch at :92-108). *)
Definition new_entry : val :=
  λ: ["ch"],
    let: "c" := cell_of ["ch"] in
    let: "old" := FAAʳᵃ("c", #REF) in
    if: is_dead "old" then
      let: "now" := FAAʳᵃ("c", #(-REF)) - #REF in
      (if: is_empty "now" then free_cell ["c"] else #☠) ;;
      #0
    else "c".

(** mark_suspect (entanglement-suspects.c:223-252): [__sync_fetch_and_or] of the suspect
    bit (bit 30) on the object's header, as a CAS loop (lambda-RC11 has no fetch_or; the
    loop's successful CAS is the RMW).  Returns the old header. *)
Definition SUSPECT : Z := 1073741824.  (* SUSPECT_MASK = 2^30 *)
Notation has_suspect v := (#SUSPECT ≤ v `mod` #(2 * SUSPECT))%E.
Definition mark : val :=
  rec: "mark" ["ch"] :=
    let: "vo" := !ʳˡˣ ("ch" +ₗ #1) in
    let: "vn" := (if: has_suspect "vo" then "vo" else "vo" + #SUSPECT) in
    if: CAS ("ch" +ₗ #1) "vo" "vn" Relaxed AcqRel AcqRel then "vo" else "mark" ["ch"].

(** ES_add (entanglement-suspects.c:334-348): mark; if this call set the bit, make an
    entry.  Returns the entry's cell, or #0 when no entry is made. *)
Definition es_add : val :=
  λ: ["ch"],
    let: "old" := mark ["ch"] in
    if: has_suspect "old" then #0 else new_entry ["ch"].

(** ES_lease (entanglement-suspects.c:114-133), without the debug assertions. *)
Definition lease : val :=
  λ: ["c"],
    let: "old" := FAAʳᵃ("c", #LEASE) in
    if: is_dead "old" then
      let: "now" := FAAʳᵃ("c", #(-(LEASE + REF))) - #(LEASE + REF) in
      (if: is_empty "now" then free_cell ["c"] else #☠) ;;
      #false
    else #true.

(** ES_release (entanglement-suspects.c:170-177), without the debug assertions. *)
Definition release : val :=
  λ: ["c"; "drop"],
    FAAʳᵃ("c", if: "drop" then #(-(LEASE + REF)) else #(-LEASE)) ;; #☠.

(** One use of an entry: what clear_suspect (entanglement-suspects.c:265-323),
    clear_suspect_par_safe (:514-569) and copySuspect (hierarchical-heap-collection.c:
    1194-1279) do with it.  Take a lease; if it fails the entry is gone (#0).  Under the
    lease: any number of reads of the object's header and of CASes on it, with any new
    value; then the release, dropping the entry's reference or keeping it.  Returns 1
    if the entry is kept, 0 if it is dropped.  The decisions (which branch, which value)
    are nondeterministic here, so the model covers every branch of the three functions.
    The header read is a plain load in C (getHeader); it is a relaxed atomic load here
    (the C load races with the header CASes of other threads already on the base, a
    data race that C11 would call undefined; ORC11 would too, so the model reads
    atomically).  copySuspect's new entry on the copy ([ES_newEntry], :1251) is an add
    on another chunk, made by [new_entry]. *)
Definition use_loop : val :=
  rec: "loop" ["op"] :=
    if: NdBool then
      let: "h" := !ʳˡˣ ("op" +ₗ #1) in
      (if: NdBool then CAS ("op" +ₗ #1) "h" NdInt AcqRel AcqRel AcqRel else #false) ;;
      "loop" ["op"]
    else #☠.
Definition use_entry : val :=
  λ: ["op"; "c"],
    if: lease ["c"] then
      use_loop ["op"] ;;
      let: "drop" := NdBool in
      release ["c"; "drop"] ;;
      (if: "drop" then #0 else #1)
    else #0.

(** ES_chunkDying (entanglement-suspects.c:179-215), statistics left out.  As in C, it
    loads the field again (:180).  The failed CAS's reload of [state] (:200) is an
    acquire load (see [cell_of]). *)
Definition dying_loop : val :=
  rec: "loop" ["c"; "st"] :=
    if: is_leased "st" then "loop" ["c"; !ᵃᶜ "c"]
    else
      let: "dead" := "st" + #DEAD - #REF in
      if: CAS "c" "st" "dead" AcqRel AcqRel AcqRel then
        (if: #REF ≤ "dead" then #☠ else free_cell ["c"])
      else "loop" ["c"; !ᵃᶜ "c"].

Definition chunk_dying : val :=
  λ: ["ch"],
    let: "c" := !ᵃᶜ "ch" in
    if: "c" = #0 then #☠
    else
      dying_loop ["c"; !ᵃᶜ "c"] ;;
      "ch" <-ʳᵉˡ #0.

(** HM_freeChunkWithInfo (chunk.c:180-219): the acquire load of [suspectCell] (:191),
    ES_chunkDying if it is set (:192), then the chunk's memory goes back to the block
    allocator (:205-218), modelled as the deallocation of the chunk's block. *)
Definition free_chunk : val :=
  λ: ["ch"],
    (if: !ᵃᶜ "ch" = #0 then #☠ else chunk_dying ["ch"]) ;;
    Free #2 "ch".

(** HM_initializeChunk (chunk.c:90-120): [suspectCell = NULL] (:112), a plain store on
    blocks no other thread has; and the object's header. *)
Definition HDR0 : Z := 1.
Definition new_chunk : val :=
  λ: [],
    let: "ch" := Alloc #2 in
    "ch" <- #0 ;;
    ("ch" +ₗ #1) <- #HDR0 ;;
    "ch".

(** Any other atomic write to the object's header by a thread that holds the chunk
    (a pin or unpin CAS, the concurrent collector's mark, a local collection's
    forwarding store): a relaxed store of any value. *)
Definition chunk_write : val :=
  λ: ["ch"; "v"], ("ch" +ₗ #1) <-ʳˡˣ "v".
