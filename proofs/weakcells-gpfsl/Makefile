# Build and check: make            (see README.md: toolchain, time)
# Needs Rocq 9.3.0, Iris dev.2026-07-19 (5b67fadf) and gpfsl c9adc160 (README.md). ROCQ="opam exec --switch=S -- rocq compile" picks a switch.
ROCQ ?= rocq compile
FLAGS = -Q . WC -w -notation-overridden -w -redundant-canonical-projection -w -notation-incompatible-prefix -w -notation-for-abbreviation -w -rewrite-rw
VS = Code.v Defs.v Spec.v Closed.v

all: check

%.vo: %.v
	$(ROCQ) $(FLAGS) $<

Defs.vo: Code.vo
Spec.vo: Defs.vo
Closed.vo: Spec.vo

# Print Assumptions for the main theorems (Assumptions.v) into assumptions.log.
assumptions.log: Assumptions.v Closed.vo
	$(ROCQ) $(FLAGS) Assumptions.v > assumptions.log 2>&1
	cat assumptions.log

# 20 theorems are printed: all must be closed under the global context; no source file may
# contain Admitted, admit, Axiom or Parameter.
check: assumptions.log
	@n=$$(grep -c '^Closed under the global context' assumptions.log); \
	 echo "closed under the global context: $$n of 20 (expected 20)"; \
	 test "$$n" -eq 20
	@grep -n -w -E 'Admitted|admit|Axiom|Parameter' $(VS) Assumptions.v ; test $$? -eq 1
	@echo "check: OK"

clean:
	rm -f -- *.vo *.vok *.vos *.glob .*.aux assumptions.log

.PHONY: all check clean
