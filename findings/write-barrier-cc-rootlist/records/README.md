# write-barrier-cc-rootlist/records

| File | What |
|---|---|
| `linux-2026-11-30-0248-summary-B.txt` | Linux x86-64 (WSL2, 16 cores, 32 threads; GCC 13.3), 2026-11-30: part B of the owner's script `linux-fork-281-282.sh`, ccscope with the six options, main 300aaf276 + PRs 272 and 273 against the same with fork PR 44's head 787f69564, alternating, 20 runs per build at procs 8, 16 and 32 for `2 6 200 w`, `2 6 200 ewr` and `2 6 1000 ewr`; each crash classed from the faulting thread's frames (barrier, A, B, C, other) |
| `macos-2026-11-29-crash-classes.txt` | macOS arm64 (Apple M5 Pro), 2026-11-29: the same two builds (the fix as 02a281b39, the same code as 787f69564 without its comment change), procs 8 and 4, 40 runs per build per cell; each failed run matched to its macOS crash report and classed (barrier, issue 274's) |
