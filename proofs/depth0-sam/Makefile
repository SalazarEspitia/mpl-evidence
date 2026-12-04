# Build and check: make            (see SAM-NOTES.md)
# Design S for upstream issue 115, on design E's level-1 model (e/, copied unchanged).
# Needs Rocq 9.3.0 and its Stdlib only. ROCQ="opam exec --switch=S -- rocq compile" picks a switch.
# Every target rebuilds from the sources; the build products (*.vo, *.glob, .*.aux,
# assumptions.log) can be deleted by hand.
ROCQ ?= rocq compile
EFLAGS = -Q . D0E
FLAGS = -Q . D0S -Q e D0E
EVS = Model.v Invariant.v Preserve.v Theorems.v Sanity.v
VS = SamModel.v SamSafety.v SamVsE.v SamCost.v SamSpace.v SamCostSanity.v SamComplete.v
NTHM = 37

all: check

level1:
	cd e && for f in $(EVS); do $(ROCQ) $(EFLAGS) $$f || exit 1; done

build: level1
	for f in $(VS); do $(ROCQ) $(FLAGS) $$f || exit 1; done

assumptions.log: build SamAssumptions.v
	$(ROCQ) $(FLAGS) SamAssumptions.v > assumptions.log 2>&1
	cat assumptions.log

# Every theorem printed must be closed under the global context; no source file of S may
# contain Admitted, admit, Axiom or Parameter.
check: assumptions.log
	@n=$$(grep -c '^Closed under the global context' assumptions.log); \
	 echo "closed under the global context: $$n of $(NTHM) (expected $(NTHM))"; \
	 test "$$n" -eq $(NTHM)
	@grep -c '^Axioms:' assumptions.log ; test $$? -eq 1
	@grep -n -w -E 'Admitted|admit|Axiom|Parameter' $(VS) SamAssumptions.v ; test $$? -eq 1
	@echo "check: OK"

.PHONY: all level1 build check
