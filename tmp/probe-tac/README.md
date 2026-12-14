# tmp/probe-cc-stack (TEMPORARY, branch tmp-review3)

The CC root-list use after free (an entangled write barrier's push against the merge's free of the list), forced by a test-only runtime probe, on upstream main and with `fix-cc-stack-lifetime`. `test/` is a copy of the private test folder. Deleted with the branch.
