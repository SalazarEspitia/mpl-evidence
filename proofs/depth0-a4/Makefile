# Build and check: make            (see A4-NOTES.md: toolchain, time)
# Level 1 (Model.v ... Sanity.v, Assumptions.v) is a verbatim copy of mpl-evidence's
# proofs/depth0-optE-rocq at 81e819316; Checker.v, A4.v, A4Sanity.v, AssumptionsA4.v are new.
# Needs Rocq 9.3.0 and its Stdlib only. ROCQ="opam exec --switch=S -- rocq compile" picks a switch.
ROCQ ?= rocq compile
FLAGS = -Q . D0E
VS = Model.v Invariant.v Preserve.v Theorems.v Sanity.v
VSA4 = Checker.v A4.v A4Sanity.v
NTHMA4 = 38

all: check

%.vo: %.v
	$(ROCQ) $(FLAGS) $<

Invariant.vo: Model.vo
Preserve.vo: Invariant.vo
Theorems.vo: Preserve.vo
Sanity.vo: Theorems.vo
Checker.vo: Theorems.vo
A4.vo: Checker.vo
A4Sanity.vo: A4.vo Sanity.vo

# Print Assumptions for the main theorems (Assumptions.v) into assumptions.log.
assumptions.log: Assumptions.v Sanity.vo
	$(ROCQ) $(FLAGS) Assumptions.v > assumptions.log 2>&1
	cat assumptions.log

assumptions-a4.log: AssumptionsA4.v A4Sanity.vo
	$(ROCQ) $(FLAGS) AssumptionsA4.v > assumptions-a4.log 2>&1
	cat assumptions-a4.log

# Level 1, as published: 29 theorems printed, 28 closed under the global context; the one that
# isn't (collect_enabled) may name only ClassicalEpsilon's two axioms.  The A4 layer: every one of
# its NTHMA4 printed theorems closed.  No source file may contain Admitted, admit, Axiom or Parameter.
check: assumptions.log assumptions-a4.log
	@n=$$(grep -c '^Closed under the global context' assumptions.log); \
	 echo "level 1: closed under the global context: $$n of 29 (expected 28)"; \
	 test "$$n" -eq 28
	@grep -A4 '^Axioms:' assumptions.log | grep -v -E '^Axioms:|^--$$|constructive_indefinite_description|classic|^ *:|^ *forall|^ *\{' | grep -E '^[A-Za-z]' ; test $$? -eq 1
	@n=$$(grep -c '^Closed under the global context' assumptions-a4.log); \
	 echo "A4 layer: closed under the global context: $$n of $(NTHMA4)"; \
	 test "$$n" -eq $(NTHMA4)
	@! grep -q '^Axioms:' assumptions-a4.log
	@grep -n -w -E 'Admitted|admit|Axiom|Parameter' $(VS) $(VSA4) Assumptions.v AssumptionsA4.v ; test $$? -eq 1
	@echo "check: OK"

clean:
	rm -f -- *.vo *.vok *.vos *.glob .*.aux assumptions.log assumptions-a4.log

.PHONY: all check clean
