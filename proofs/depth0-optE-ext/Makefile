# Build and check: make            (see README.md: toolchain, time)
# Extensions of the level-1 model.  Weak.v uses its sources read-only from ../depth0-optE-rocq,
# which `make` builds there first (its own `make check`); Ebr.v stands alone.
# Needs Rocq 9.3.0 and its Stdlib only. ROCQ="opam exec --switch=S -- rocq compile" picks a switch.
ROCQ ?= rocq compile
L1 = ../depth0-optE-rocq
FLAGS = -Q $(L1) D0E -Q . D0X
VS = Weak.v Ebr.v

all: check

level1:
	$(MAKE) -C $(L1) check

Weak.vo: Weak.v level1
	$(ROCQ) $(FLAGS) Weak.v

Ebr.vo: Ebr.v
	$(ROCQ) $(FLAGS) Ebr.v

assumptions.log: Assumptions.v Weak.vo Ebr.vo
	$(ROCQ) $(FLAGS) Assumptions.v > assumptions.log 2>&1
	cat assumptions.log

# 5 theorems are printed: all must be closed under the global context; no source file may
# contain Admitted, admit, Axiom or Parameter.
check: assumptions.log
	@n=$$(grep -c '^Closed under the global context' assumptions.log); \
	 echo "closed under the global context: $$n of 5 (expected 5)"; \
	 test "$$n" -eq 5
	@grep -n -w -E 'Admitted|admit|Axiom|Parameter' $(VS) Assumptions.v ; test $$? -eq 1
	@echo "check: OK"

clean:
	rm -f -- *.vo *.vok *.vos *.glob .*.aux assumptions.log

.PHONY: all check clean level1
