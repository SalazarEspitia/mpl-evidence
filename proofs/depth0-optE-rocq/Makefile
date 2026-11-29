# Build and check: make            (see README.md: toolchain, time)
# Needs Rocq 9.3.0 and its Stdlib only. ROCQ="opam exec --switch=S -- rocq compile" picks a switch.
ROCQ ?= rocq compile
FLAGS = -Q . D0E
VS = Model.v Invariant.v Preserve.v Theorems.v Sanity.v

all: check

%.vo: %.v
	$(ROCQ) $(FLAGS) $<

Invariant.vo: Model.vo
Preserve.vo: Invariant.vo
Theorems.vo: Preserve.vo
Sanity.vo: Theorems.vo

# Print Assumptions for the main theorems (Assumptions.v) into assumptions.log.
assumptions.log: Assumptions.v Sanity.vo
	$(ROCQ) $(FLAGS) Assumptions.v > assumptions.log 2>&1
	cat assumptions.log

# 29 theorems are printed: 28 must be closed under the global context; the one that isn't
# (collect_enabled) may name only ClassicalEpsilon's two axioms; no source file may contain
# Admitted, admit, Axiom or Parameter.
check: assumptions.log
	@n=$$(grep -c '^Closed under the global context' assumptions.log); \
	 echo "closed under the global context: $$n of 29 (expected 28)"; \
	 test "$$n" -eq 28
	@grep -A4 '^Axioms:' assumptions.log | grep -v -E '^Axioms:|^--$$|constructive_indefinite_description|classic|^ *:|^ *forall|^ *\{' | grep -E '^[A-Za-z]' ; test $$? -eq 1
	@grep -n -w -E 'Admitted|admit|Axiom|Parameter' $(VS) Assumptions.v ; test $$? -eq 1
	@echo "check: OK"

clean:
	rm -f -- *.vo *.vok *.vos *.glob .*.aux assumptions.log

.PHONY: all check clean
