# Build and check: make            (see README.md: toolchain, time)
# Needs Rocq 9.3.0, Iris dev.2026-07-19 (5b67fadf) and gpfsl c9adc160 (README.md). ROCQ="opam exec --switch=S -- rocq compile" picks a switch.
ROCQ ?= rocq compile
FLAGS = -Q . WC -w -notation-overridden -w -redundant-canonical-projection -w -notation-incompatible-prefix -w -notation-for-abbreviation -w -rewrite-rw
VS = Code.v Defs.v Spec.v Closed.v CodeR.v DefsR.v SpecR.v ClosedR.v Join.v Wait.v

all: check

%.vo: %.v
	$(ROCQ) $(FLAGS) $<

Defs.vo: Code.vo
Spec.vo: Defs.vo
Closed.vo: Spec.vo
DefsR.vo: CodeR.vo
SpecR.vo: DefsR.vo
ClosedR.vo: SpecR.vo
Join.vo: SpecR.vo

# Print Assumptions for the main theorems (Assumptions.v) into assumptions.log.
assumptions.log: Assumptions.v Closed.vo
	$(ROCQ) $(FLAGS) Assumptions.v > assumptions.log 2>&1
	cat assumptions.log

# The same for the extension (freed cells, the join, the wait), AssumptionsR.v.
assumptionsR.log: AssumptionsR.v ClosedR.vo Join.vo Wait.vo
	$(ROCQ) $(FLAGS) AssumptionsR.v > assumptionsR.log 2>&1
	cat assumptionsR.log

# 20 theorems are printed for level 2 and 37 for the extension: all must be closed under
# the global context; no source file may contain Admitted, admit, Axiom or Parameter.
check: assumptions.log assumptionsR.log
	@n=$$(grep -c '^Closed under the global context' assumptions.log); \
	 echo "closed under the global context: $$n of 20 (expected 20)"; \
	 test "$$n" -eq 20
	@n=$$(grep -c '^Closed under the global context' assumptionsR.log); \
	 echo "extension, closed under the global context: $$n of 37 (expected 37)"; \
	 test "$$n" -eq 37
	@grep -n -w -E 'Admitted|admit|Axiom|Parameter' $(VS) Assumptions.v AssumptionsR.v ; test $$? -eq 1
	@echo "check: OK"

clean:
	rm -f -- *.vo *.vok *.vos *.glob .*.aux assumptions.log assumptionsR.log

.PHONY: all check clean
