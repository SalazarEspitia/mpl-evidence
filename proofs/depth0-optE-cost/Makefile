# Build and check: make            (see README.md: toolchain, time)
# The cost layer of the level-1 model: S8 (the work and space bounds).  It uses level 1's sources
# read-only from ../depth0-optE-rocq, which `make` builds there first (its own `make check`).
# Needs Rocq 9.3.0 and its Stdlib only. ROCQ="opam exec --switch=S -- rocq compile" picks a switch.
ROCQ ?= rocq compile
L1 = ../depth0-optE-rocq
FLAGS = -Q $(L1) D0E -Q . D0C
VS = Cost.v Space.v CostSanity.v
NTHM = 14
# The extensions (completeness, the IntInf free, the call structure, the call-labelled lift), counted apart.
VSX = Complete.v IntInf.v Calls.v CallLift.v
NTHMX = 41

all: check

level1:
	$(MAKE) -C $(L1) check

Cost.vo: Cost.v level1
	$(ROCQ) $(FLAGS) Cost.v

Space.vo: Space.v Cost.vo
	$(ROCQ) $(FLAGS) Space.v

CostSanity.vo: CostSanity.v Cost.vo Space.vo
	$(ROCQ) $(FLAGS) CostSanity.v

Complete.vo: Complete.v Cost.vo Space.vo CostSanity.vo
	$(ROCQ) $(FLAGS) Complete.v

IntInf.vo: IntInf.v Complete.vo
	$(ROCQ) $(FLAGS) IntInf.v

Calls.vo: Calls.v IntInf.vo
	$(ROCQ) $(FLAGS) Calls.v

CallLift.vo: CallLift.v Calls.vo
	$(ROCQ) $(FLAGS) CallLift.v

assumptions.log: Assumptions.v Cost.vo Space.vo CostSanity.vo
	$(ROCQ) $(FLAGS) Assumptions.v > assumptions.log 2>&1
	cat assumptions.log

assumptions-ext.log: AssumptionsExt.v Complete.vo IntInf.vo Calls.vo CallLift.vo
	$(ROCQ) $(FLAGS) AssumptionsExt.v > assumptions-ext.log 2>&1
	cat assumptions-ext.log

# $(NTHM) theorems are printed in assumptions.log and $(NTHMX) in assumptions-ext.log: all must be
# closed under the global context, and neither log may name an axiom (level 1's one classical
# lemma, collect_enabled, is used by none of them); no source file may contain Admitted, admit,
# Axiom or Parameter.
check: assumptions.log assumptions-ext.log
	@n=$$(grep -c '^Closed under the global context' assumptions.log); \
	 echo "closed under the global context: $$n of $(NTHM) (expected $(NTHM))"; \
	 test "$$n" -eq $(NTHM)
	@n=$$(grep -c '^Closed under the global context' assumptions-ext.log); \
	 p=$$(grep -c '^Print Assumptions' AssumptionsExt.v); \
	 echo "extensions, closed under the global context: $$n of $$p printed (expected $(NTHMX))"; \
	 test "$$n" -eq $(NTHMX) && test "$$p" -eq $(NTHMX)
	@grep -n -E '^Axioms:|Error' assumptions.log assumptions-ext.log ; test $$? -eq 1
	@grep -n -w -E 'Admitted|admit|Axiom|Parameter' $(VS) $(VSX) Assumptions.v AssumptionsExt.v ; test $$? -eq 1
	@echo "check: OK"

clean:
	rm -f -- *.vo *.vok *.vos *.glob .*.aux assumptions.log assumptions-ext.log

.PHONY: all check clean level1
