# Build and check: make            (Rocq 9.3.0 and its Stdlib only)
# ROCQ="opam exec --switch=SWITCH -- rocq compile" picks a switch.
ROCQ ?= rocq compile
ROCQCHK ?= rocqchk
FLAGS = -Q . F44
VS = MergeDepth.v
NTHM = 9

all: check

%.vo: %.v
	$(ROCQ) $(FLAGS) $<

assumptions.log: Assumptions.v MergeDepth.vo
	$(ROCQ) $(FLAGS) Assumptions.v > assumptions.log 2>&1
	cat assumptions.log

# NTHM theorems are printed: all must be closed under the global context; no source file may contain
# Admitted, admit, Axiom or Parameter; rocqchk rechecks the compiled library.
check: assumptions.log
	@n=$$(grep -c '^Closed under the global context' assumptions.log); \
	 echo "closed under the global context: $$n of $(NTHM) (expected $(NTHM))"; \
	 test "$$n" -eq $(NTHM)
	@grep -n -w -E 'Admitted|admit|Axiom|Parameter' $(VS) Assumptions.v ; test $$? -eq 1
	$(ROCQCHK) $(FLAGS) F44.MergeDepth > rocqchk.log 2>&1; tail -3 rocqchk.log
	@echo "check: OK"

clean:
	rm -f -- *.vo *.vok *.vos *.glob .*.aux assumptions.log rocqchk.log

.PHONY: all check clean
