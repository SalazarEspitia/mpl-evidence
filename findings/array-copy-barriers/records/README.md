# array-copy-barriers/records

| File | What |
|---|---|
| `linux-2026-12-08-ci-x86_64.md`, `linux-2026-12-08-ci-aarch64.md` | GitHub's Ubuntu runners (4 cores), 2026-12-08, a temporary branch of this repository (runs 47946198147 and 47946201880): MLton's regression suite (`-type-check true`) and MPL's 13 examples on upstream main 3c6935eb2 against the fix then (be0a84d49; the first version, with the copy code of 5e5780335). One test differs: `array-copy-par`, SIGABRT on main and right with the fix |
| `macos-2026-12-22.md` | this folder's table on macOS arm64 (Apple M5 Max, a shared machine), upstream main e356252d5 against the fork PR's first version 5e5780335 |
| `loop-2026-12-28.md` | the SML loop (5f2400600, the PR's head since 2026-12-29) against upstream main 45d66a4e0 and the first version: right runs on four machines, and the time per element on Linux x86-64 |
| `macos-2026-12-28.md` | this folder's table on macOS arm64 (Apple M5 Max, a shared machine), upstream main 45d66a4e0 against the fork PR's head 5f2400600 |
