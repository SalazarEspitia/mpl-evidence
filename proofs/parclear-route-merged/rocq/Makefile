# Build and check: make            (see ../README.md: toolchain, time)
# Needs Rocq 9.3.0 and its Stdlib only. ROCQ="opam exec --switch=S -- rocq compile" picks a switch.
ROCQ ?= rocq compile
FLAGS = -Q . PCR
VS = Model.v Invariant.v Theorems.v Words.v Runs.v Exn.v Suspects.v WordRuns.v

all: check

%.vo: %.v
	$(ROCQ) $(FLAGS) $<

Invariant.vo: Model.vo
Theorems.vo: Invariant.vo
Words.vo: Theorems.vo
Runs.vo: Theorems.vo
Exn.vo: Runs.vo Words.vo
Suspects.vo: Words.vo Runs.vo
WordRuns.vo: Exn.vo Suspects.vo

assumptions.log: Assumptions.v Exn.vo WordRuns.vo
	$(ROCQ) $(FLAGS) Assumptions.v > assumptions.log 2>&1
	cat assumptions.log

# NTHM theorems are printed: all must be closed under the global context; no source file may
# contain Admitted, admit, Axiom or Parameter.
NTHM = 92
check: assumptions.log
	@n=$$(grep -c '^Closed under the global context' assumptions.log); \
	 echo "closed under the global context: $$n of $(NTHM) (expected $(NTHM))"; \
	 test "$$n" -eq $(NTHM)
	@grep -n -w -E 'Admitted|admit|Axiom|Parameter' $(VS) Assumptions.v ; test $$? -eq 1
	@echo "check: OK"

clean:
	rm -f -- *.vo *.vok *.vos *.glob .*.aux .lia.cache assumptions.log

.PHONY: all check clean
