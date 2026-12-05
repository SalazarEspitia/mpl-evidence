# Build and check: make            (see README.md)
# Fork PR 5 (the boot thread's depth-0 chunk) and the other designs, one Rocq model.
# Toolchain: Rocq 9.3.0 and its Stdlib only.
# ROCQ="opam exec --switch=S -- rocq compile" and ROCQCHK="opam exec --switch=S -- rocqchk" pick a switch.
# Every target rebuilds from the sources; make clean deletes the build products.
ROCQ ?= rocq compile
ROCQCHK ?= rocqchk
FLAGS = -Q . F5
VS = Model.v Safety.v Objects.v Pr5.v Cost.v Designs.v Sanity.v
MODS = F5.Model F5.Safety F5.Objects F5.Pr5 F5.Cost F5.Designs F5.Sanity F5.Assumptions
NTHM = 50

all: check

build:
	for f in $(VS); do $(ROCQ) $(FLAGS) $$f || exit 1; done

assumptions.log: build Assumptions.v
	$(ROCQ) $(FLAGS) Assumptions.v > assumptions.log 2>&1
	cat assumptions.log

rocqchk.log: assumptions.log
	$(ROCQCHK) -silent -o $(FLAGS) $(MODS) > rocqchk.log 2>&1
	cat rocqchk.log

# Every theorem printed must be closed under the global context; no source file may contain
# Admitted, admit, Axiom or Parameter; rocqchk re-checks every compiled module and must list
# no axiom.
check: assumptions.log rocqchk.log
	@n=$$(grep -c '^Closed under the global context' assumptions.log); \
	 echo "closed under the global context: $$n of $(NTHM) (expected $(NTHM))"; \
	 test "$$n" -eq $(NTHM)
	@grep -c '^Axioms:' assumptions.log ; test $$? -eq 1
	@grep -n -w -E 'Admitted|admit|Axiom|Parameter' $(VS) Assumptions.v ; test $$? -eq 1
	@grep -q 'Axioms: <none>' rocqchk.log
	@echo "check: OK"

clean:
	rm -f -- *.vo *.vok *.vos *.glob .*.aux .lia.cache assumptions.log rocqchk.log

.PHONY: all build check clean
