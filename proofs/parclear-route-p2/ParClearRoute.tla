--------------------------- MODULE ParClearRoute ---------------------------
(***************************************************************************)
(* A second, more abstract model of the parallel join clear's window, the  *)
(* per-chunk suspect counts of upstream PR 278 (main 8fc581924) and the    *)
(* route (try-parclear-no-lgc a4e8dce65), written apart from check.py      *)
(* (chunks, not words; one object per chunk; a local collection is one     *)
(* chunk at a time) to cross-check check.py's verdicts with TLC.           *)
(*                                                                         *)
(* T: the thread that joined at depth 2 and clears depth 2 in parallel;    *)
(*    its local collections (LGC) of depth 2.                              *)
(* H: a thief that runs the grains: header read, then CAS + uncount.       *)
(* X: another heap (another thread's) that allocates, adds suspects and    *)
(*    is swept by a concurrent collection (CC) with PR 278's keep rule.    *)
(*                                                                         *)
(* es.c = runtime/gc/entanglement-suspects.c, hhc.c = .../hierarchical-    *)
(* heap-collection.c, cc.c = .../concurrent-collection.c, S.sml =          *)
(* basis-library/schedulers/spork/Scheduler.sml (a4e8dce65).               *)
(* viol collects the names of the step properties broken so far; each     *)
(* invariant below checks one of them.  Sequentially consistent.           *)
(***************************************************************************)
EXTENDS Integers, FiniteSets, TLC

CONSTANTS NC,          \* chunks (blocks) in the pool
          TObjs,       \* T's objects at the start, each in its own chunk, each a suspect
          XObjs,       \* objects X may allocate
          Route,       \* the floor of a4e8dce65 (S.sml:997-998, :1029)
          SetAfter,    \* mutant: the floor is raised after the take
          Keep,        \* PR 278: counts and the CC's keep rule (cc.c:1027-1033)
          MaxLgc, MaxDrop

Chunks == 1..NC
Objs == TObjs \cup XObjs
None == [o |-> 0, c |-> 0, g |-> 0, w |-> "none"]

VARIABLES cst, gen, cnt, cheap,   \* per chunk: "free"/"live", generation (ghost), numSuspects, heap
          at, reach, susp,        \* per object: its chunk (0: none), reachable (ghost), suspect bit
          ents,                   \* entries: [o, c, g, w] with w in {"T2","CS","X2"}
          held,                   \* the grain's entry between its read and its CAS
          floor, pc, nlgc, ndrop, viol
vars == <<cst, gen, cnt, cheap, at, reach, susp, ents, held, floor, pc, nlgc, ndrop, viol>>

Valid(e) == cst[e.c] = "live" /\ gen[e.c] = e.g /\ at[e.o] = e.c
EntriesInto(c) == {e \in ents : e.c = c /\ e.g = gen[c]} \cup
                  (IF held # None /\ held.c = c /\ held.g = gen[c] THEN {held} ELSE {})
FreeChunks == {c \in Chunks : cst[c] = "free"}
Lowest(S) == CHOOSE c \in S : \A d \in S : c <= d

Init ==
  /\ cst   = [c \in Chunks |-> IF c \in TObjs THEN "live" ELSE "free"]
  /\ gen   = [c \in Chunks |-> IF c \in TObjs THEN 1 ELSE 0]
  /\ cnt   = [c \in Chunks |-> IF c \in TObjs /\ Keep THEN 1 ELSE 0]
  /\ cheap = [c \in Chunks |-> IF c \in TObjs THEN "T" ELSE "none"]
  /\ at    = [o \in Objs |-> IF o \in TObjs THEN o ELSE 0]
  /\ reach = [o \in Objs |-> o \in TObjs]
  /\ susp  = [o \in Objs |-> o \in TObjs]
  /\ ents  = {[o |-> o, c |-> o, g |-> 1, w |-> "T2"] : o \in TObjs}
  /\ held  = None
  /\ floor = 1
  /\ pc    = "idle"
  /\ nlgc  = 0
  /\ ndrop = 0
  /\ viol  = {}

\* maybeParClearSuspectsAtDepth (S.sml:988-1031)
Start ==
  /\ pc = "idle"
  /\ IF Route /\ ~SetAfter THEN floor' = 3 /\ pc' = "set"       \* S.sml:997-998
                           ELSE UNCHANGED floor /\ pc' = "take0"
  /\ UNCHANGED <<cst, gen, cnt, cheap, at, reach, susp, ents, held, nlgc, ndrop, viol>>

Take ==                                                          \* ES_takeClearSet es.c:229-231
  /\ pc \in {"set", "take0"}
  /\ ents' = {IF e.w = "T2" THEN [e EXCEPT !.w = "CS"] ELSE e : e \in ents}
  /\ pc' = IF Route /\ SetAfter THEN "needset" ELSE "taken"
  /\ UNCHANGED <<cst, gen, cnt, cheap, at, reach, susp, held, floor, nlgc, ndrop, viol>>

NeedSet ==
  /\ pc = "needset" /\ floor' = 3 /\ pc' = "taken"
  /\ UNCHANGED <<cst, gen, cnt, cheap, at, reach, susp, ents, held, nlgc, ndrop, viol>>

GrainRead(e) ==                                                  \* es.c:278
  /\ pc = "taken" /\ held = None /\ e \in ents /\ e.w = "CS"
  /\ held' = e
  /\ ents' = ents \ {e}
  /\ viol' = IF Valid(e) THEN viol ELSE viol \cup {"P1@parclear"}
  /\ UNCHANGED <<cst, gen, cnt, cheap, at, reach, susp, floor, pc, nlgc, ndrop>>

GrainCas ==                                                      \* es.c:289-291
  /\ held # None
  /\ LET e == held IN
     /\ viol' = viol \cup (IF Valid(e) THEN {} ELSE {"P1@parclear"})
                     \cup (IF Keep /\ cst[e.c] = "live" /\ cnt[e.c] = 0 THEN {"CountNeg"} ELSE {})
                     \cup (IF Keep /\ cst[e.c] = "live" /\ gen[e.c] # e.g THEN {"Drift"} ELSE {})
     /\ cnt' = IF Keep /\ cst[e.c] = "live" THEN [cnt EXCEPT ![e.c] = @ - 1] ELSE cnt
     /\ susp' = IF Valid(e) THEN [susp EXCEPT ![e.o] = FALSE] ELSE susp
  /\ held' = None
  /\ UNCHANGED <<cst, gen, cheap, at, reach, ents, floor, pc, nlgc, ndrop>>

Commit ==                                                        \* commitLoop, deleteClearSet, restore
  /\ pc = "taken" /\ held = None /\ ~\E e \in ents : e.w = "CS"
  /\ pc' = "idle"
  /\ floor' = IF Route THEN 1 ELSE floor                         \* S.sml:1029
  /\ UNCHANGED <<cst, gen, cnt, cheap, at, reach, susp, ents, held, nlgc, ndrop, viol>>

\* A local collection of T at depth 2 whose from-space is chunk c
\* (hhc.c:254-285 scope with the floor at :256; copy; copySuspect :1192-1225
\* over the depth-2 list; free :735-747 through chunk.c:189).
Lgc(c) ==
  /\ nlgc < MaxLgc
  /\ floor <= 2
  /\ cst[c] = "live" /\ cheap[c] = "T"
  /\ \E o \in TObjs : at[o] = c
  /\ LET o == CHOOSE x \in TObjs : at[x] = c
         copy == reach[o]
     IN \/ /\ copy /\ FreeChunks # {}
           /\ LET n == Lowest(FreeChunks)
                  walked == {e \in ents : e.w = "T2"}
                  moved == {e \in walked : e.o = o /\ e.c = c /\ e.g = gen[c]}
                  stay == ents \ moved
                  newents == stay \cup {[e EXCEPT !.c = n, !.g = gen[n] + 1] : e \in moved}
                  k == Cardinality(moved)
                  left == {e \in newents : e.c = c /\ e.g = gen[c]} \cup
                          (IF held # None /\ held.c = c /\ held.g = gen[c] THEN {held} ELSE {})
              IN /\ cst' = [cst EXCEPT ![n] = "live", ![c] = "free"]
                 /\ gen' = [gen EXCEPT ![n] = @ + 1]
                 /\ cheap' = [cheap EXCEPT ![n] = "T", ![c] = "none"]
                 /\ cnt' = IF Keep THEN [cnt EXCEPT ![n] = k, ![c] = 0] ELSE cnt
                 /\ at' = [at EXCEPT ![o] = n]
                 /\ ents' = newents
                 /\ viol' = viol \cup (IF Keep /\ cnt[c] - k # 0 THEN {"FreeZero@LGC"} ELSE {})
                                 \cup (IF left # {} THEN {"FreeLive@LGC"} ELSE {})
        \/ /\ ~copy
           /\ LET walked == {e \in ents : e.w = "T2"}
                  dropped == {e \in walked : e.c = c /\ e.g = gen[c]}
                  k == Cardinality(dropped)
                  left == {e \in ents \ dropped : e.c = c /\ e.g = gen[c]} \cup
                          (IF held # None /\ held.c = c /\ held.g = gen[c] THEN {held} ELSE {})
              IN /\ cst' = [cst EXCEPT ![c] = "free"]
                 /\ UNCHANGED gen
                 /\ cheap' = [cheap EXCEPT ![c] = "none"]
                 /\ cnt' = IF Keep THEN [cnt EXCEPT ![c] = 0] ELSE cnt
                 /\ at' = [at EXCEPT ![o] = 0]
                 /\ ents' = ents \ dropped
                 /\ viol' = viol \cup (IF Keep /\ cnt[c] - k # 0 THEN {"FreeZero@LGC"} ELSE {})
                                 \cup (IF left # {} THEN {"FreeLive@LGC"} ELSE {})
  /\ nlgc' = nlgc + 1
  /\ UNCHANGED <<reach, susp, held, floor, pc, ndrop>>

XAlloc(o) ==
  /\ o \in XObjs /\ at[o] = 0 /\ ~reach[o] /\ susp[o] = FALSE /\ FreeChunks # {}
  /\ \A x \in XObjs : at[x] = 0                                  \* one allocation by X
  /\ LET n == Lowest(FreeChunks) IN
     /\ cst' = [cst EXCEPT ![n] = "live"]
     /\ gen' = [gen EXCEPT ![n] = @ + 1]
     /\ cnt' = [cnt EXCEPT ![n] = 0]                              \* chunk.c:112
     /\ cheap' = [cheap EXCEPT ![n] = "X"]
     /\ at' = [at EXCEPT ![o] = n]
  /\ reach' = [reach EXCEPT ![o] = TRUE]
  /\ UNCHANGED <<susp, ents, held, floor, pc, nlgc, ndrop, viol>>

XAdd(o) ==                                                       \* ES_add es.c:97-108
  /\ o \in XObjs /\ at[o] # 0 /\ reach[o] /\ ~susp[o]
  /\ susp' = [susp EXCEPT ![o] = TRUE]
  /\ cnt' = IF Keep THEN [cnt EXCEPT ![at[o]] = @ + 1] ELSE cnt
  /\ ents' = ents \cup {[o |-> o, c |-> at[o], g |-> gen[at[o]], w |-> "X2"]}
  /\ UNCHANGED <<cst, gen, cheap, at, reach, held, floor, pc, nlgc, ndrop, viol>>

Drop(o) ==
  /\ reach[o] /\ ndrop < MaxDrop
  /\ reach' = [reach EXCEPT ![o] = FALSE]
  /\ ndrop' = ndrop + 1
  /\ UNCHANGED <<cst, gen, cnt, cheap, at, susp, ents, held, floor, pc, nlgc, viol>>

CcSweep(c) ==                                                    \* cc.c:1027-1033, :1071
  /\ cst[c] = "live" /\ cheap[c] = "X"
  /\ \A o \in Objs : at[o] = c => ~reach[o]
  /\ Keep => cnt[c] = 0
  /\ cst' = [cst EXCEPT ![c] = "free"]
  /\ cheap' = [cheap EXCEPT ![c] = "none"]
  /\ at' = [o \in Objs |-> IF at[o] = c THEN 0 ELSE at[o]]
  /\ viol' = viol \cup (IF EntriesInto(c) # {} THEN {"FreeLive@CC"} ELSE {})
  /\ UNCHANGED <<gen, cnt, reach, susp, ents, held, floor, pc, nlgc, ndrop>>

Next ==
  \/ Start \/ Take \/ NeedSet \/ GrainCas \/ Commit
  \/ \E e \in ents : GrainRead(e)
  \/ \E c \in Chunks : Lgc(c) \/ CcSweep(c)
  \/ \E o \in Objs : XAlloc(o) \/ XAdd(o) \/ Drop(o)

Spec == Init /\ [][Next]_vars

\* ---- invariants
NoP1        == "P1@parclear" \notin viol
NoFreeZero  == "FreeZero@LGC" \notin viol
NoFreeLiveLGC == "FreeLive@LGC" \notin viol
NoFreeLiveCC  == "FreeLive@CC" \notin viol
NoCountNeg  == "CountNeg" \notin viol
NoDrift     == "Drift" \notin viol
NoStale     == \A e \in ents : Valid(e)
CountExact  == Keep => \A c \in Chunks : cst[c] = "live" => cnt[c] = Cardinality(EntriesInto(c))
WindowFloor == Route => (pc \in {"taken", "needset"} => floor >= 3)
FloorRestored == Route => (pc = "idle" => floor = 1)
TypeOK == /\ pc \in {"idle", "set", "take0", "needset", "taken"}
          /\ floor \in {1, 3}
=============================================================================
