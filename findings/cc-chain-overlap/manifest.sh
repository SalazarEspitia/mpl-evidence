# Read by common/lib.sh (ev_init) and by ./ev. See common/lib.sh for the fields.
KIND=finding
GROUP=reads-pins
TITLE="Two overlapping concurrent collections of one chain free reachable objects: default options against max-cc-chain-length 1"
AREA="concurrent collection (the remembered set's filter, chains), entanglement"
CLAIM="when a second concurrent collection of a chain starts while the first is still running, its filter drops remembered entries whose holder is in the heap it collects, or that have no holder; but the first collection's heap, which the second doesn't scan, can also point to the object, which is then freed while reachable. With max-cc-chain-length 1, which rules out the overlap, every run is right"
UPSTREAM="issue 317"
FORK_PR="-"
UPSTREAM_PR="-"
BUILDS="up-45d6"
PLATFORMS="linux-x86_64 linux-aarch64 darwin-arm64"
EXPECTED_LINUX="GitHub's runners (2026-12-30, procs 4): the issue's program right in 20 of 20 runs on x86-64 and 11 of 20 on aarch64, the filter's other case in 0 of 10 on each; with max-cc-chain-length 1 and in the control all right. The issue's program before this folder, procs 4: 15 of 30 runs right on x86-64, 17 of 30 on aarch64; its control 20 of 20 on each"
EXPECTED_MACOS="the owner's Mac (2026-12-30, procs 4): the issue's program right in 3 of 20 runs, the filter's other case in 0 of 10; with max-cc-chain-length 1 all right (20 of 20, 10 of 10); the control 10 of 10"
MINUTES="5-20"

EXPECT "*, chain length 1" 'right=all'
EXPECT "the control, *" 'right=all'
EXPECT "the filter's other case, default" 'bad>=1'
EXPECT --soft "the issue's program, default" 'bad>=1'
