# Build and check: make            (Rocq 9.3.0 and its Stdlib only)
# ROCQ="opam exec --switch=S -- rocq compile" picks an opam switch S.
ROCQ ?= rocq compile
FLAGS = -Q . A1W
VS = P2Model.v Protocol.v Inv.v Runs.v Connect.v

all: check

%.vo: %.v
	$(ROCQ) $(FLAGS) $<

Protocol.vo: P2Model.vo
Inv.vo: Protocol.vo
Runs.vo: Protocol.vo
Connect.vo: Inv.vo Runs.vo

assumptions.log: Assumptions.v Inv.vo Runs.vo Connect.vo
	$(ROCQ) $(FLAGS) Assumptions.v > assumptions.log 2>&1
	cat assumptions.log

# P2Model.v must be a verbatim copy of ../../parclear-route-p2/rocq/Model.v (checked when that
# folder is present).  NTHM theorems are printed: all must be closed under the global context;
# no source file may contain Admitted, admit, Axiom or Parameter.
NTHM = 17
check: assumptions.log
	@if [ -f ../../parclear-route-p2/rocq/Model.v ]; then cmp P2Model.v ../../parclear-route-p2/rocq/Model.v && echo "P2Model.v: same as parclear-route-p2/rocq/Model.v"; fi
	@n=$$(grep -c '^Closed under the global context' assumptions.log); \
	 echo "closed under the global context: $$n of $(NTHM) (expected $(NTHM))"; \
	 test "$$n" -eq $(NTHM)
	@grep -n -w -E 'Admitted|admit|Axiom|Parameter' $(VS) Assumptions.v ; test $$? -eq 1
	@echo "check: OK"

clean:
	rm -f -- *.vo *.vok *.vos *.glob .*.aux .lia.cache assumptions.log

.PHONY: all check clean
