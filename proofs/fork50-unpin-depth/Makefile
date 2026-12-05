# Build and check the Rocq part: make   (Rocq 9.3.0, Stdlib only; see README.md)
# ROCQ="opam exec --switch=S -- rocq compile" and ROCQCHK="opam exec --switch=S -- rocqchk" pick a switch.
# The model checker is run.sh, run2.sh and run3.sh.
ROCQ ?= rocq compile
ROCQCHK ?= rocqchk
FLAGS = -Q . F50
VS = Depth.v

all: check

%.vo: %.v
	$(ROCQ) $(FLAGS) $<

assumptions.log: Assumptions.v Depth.vo
	$(ROCQ) $(FLAGS) Assumptions.v > assumptions.log 2>&1
	cat assumptions.log

# NTHM theorems are printed: all must be closed under the global context; no source file may
# contain Admitted, admit, Axiom or Parameter.
NTHM = 25
check: assumptions.log
	@n=$$(grep -c '^Closed under the global context' assumptions.log); \
	 echo "closed under the global context: $$n of $(NTHM) (expected $(NTHM))"; \
	 test "$$n" -eq $(NTHM)
	@grep -n -w -E 'Admitted|admit|Axiom|Parameter' $(VS) Assumptions.v ; test $$? -eq 1
	@echo "check: OK"

# rocqchk re-checks the compiled modules (and the Stdlib modules they use); it must list no axiom.
rocqchk.log: assumptions.log
	$(ROCQCHK) -silent -o $(FLAGS) F50.Depth F50.Assumptions > rocqchk.log 2>&1
	cat rocqchk.log
	@grep -q 'Axioms: <none>' rocqchk.log && echo "rocqchk: no axioms"

rocqchk: rocqchk.log

clean:
	rm -f Depth.vo Depth.vok Depth.vos Depth.glob Assumptions.vo Assumptions.vok Assumptions.vos Assumptions.glob .Depth.aux .Assumptions.aux .lia.cache assumptions.log rocqchk.log

.PHONY: all check rocqchk clean
