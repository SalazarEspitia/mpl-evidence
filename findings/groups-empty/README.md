# restrictAllocInBlock and big static transfers (fork PR 21)

**Upstream (MPLLang/mpl):** no issue; upstream PR [314](https://github.com/MPLLang/mpl/pull/314), open. **Fork PR (SalazarEspitia/mpl):** [PR 21](https://github.com/SalazarEspitia/mpl/pull/21) (branch `fix-groups-empty`).

**Run:** `./ev run groups-empty` (or `./run.sh` here). It builds upstream `main` e356252d5 and the fork PR's head (a compiler
change: the first build of the fix makes a full compiler), then compiles and runs each program and prints the
table.

**Claim.** On upstream `main`, a program with a constant IntInf shift of 24,192 bits or more doesn't compile: the
compiler fails with `LimitCheck.restrictAllocInBlock: groups empty`. With the fork PR it compiles and prints the
right value.

**How it happens** (`mlton/backend/insert-checks.fun` on upstream `main` 5677a3830; from the PR's commit message).
An IntInf primitive whose arguments are constants, and whose result is too large to fold, has a constant
`bytesNeeded` argument, so its transfer allocates a `Static` amount. `isolateBigTransfers` puts a static transfer
over 512 bytes in a block of its own, but `restrictAllocInBlock` returns such a block unchanged only for a
`Dynamic` transfer. Over `maxAlloc` (3,072 bytes: `IntInf.<< (1, 0w24192)` on a 64-bit target) it tries to split a
block that has no statements, and fails. Before the upstream merge ab2cedd43 a constant `bytesNeeded` over 512
bytes was `Transfer.Big`, which `restrictAllocInBlock` left alone; MLton's ea4a3206c split `Big` into `Dynamic` and
`isBig`, and the merge mapped `Big` to `Dynamic` only. The fork PR tests `isBig`, as the code did before the merge
(a7548d9d4, four commits on e356252d5: the change to `insert-checks.fun` with a test, `regression/int-inf.const-shift`;
the test cut to one call site, so that it fails without the fix; a wider margin for it, 25,600 bits; shorter comments.
Until 2026-12-22 this folder ran 5677a3830 and the earlier head f2a77a3eb on it, whose test shifted by 24,223 bits).

**The programs.**

- `shift-N.sml` for N = 24191, 24192, 24223, 25600: `print (Int.toString (IntInf.log2 (IntInf.<< (1, 0wN))) ^
  "\n")`, as the owner's `tests/pr-verify/v-fork21.zsh` writes them. Right: it prints N. 24191 bits is the last
  size that compiles on main.
- `int-inf.const-shift.sml` and `.ok`: the fork PR's regression test, from `regression/` at a7548d9d4.

**Expected** (the same on Linux x86-64 and macOS arm64):

| Program | upstream main | the fix |
|---|---|---|
| shift 24191 bits | compiles, prints 24191 | the same |
| shift 24192, 24223, 25600 bits | compile fails: `restrictAllocInBlock: groups empty` | compiles, prints N |
| regression test `int-inf.const-shift` | compile fails | prints its `.ok` (25600) |

On Linux (2026-11-22, main ddb5b5c08 against the fix as it was then) and on macOS (2026-11-27, on 5677a3830,
`tests/pr-verify/out/fork21/`): as in the table. MPL's regression suite with the fix gives main's results plus the
new test passing (macOS, 2026-11-27).

**What EXPECT means here** (`manifest.sh`). Compile-time results, not timing: every expectation is hard (a finding
never fails its CI job either way).

**Records.** [`records/`](records/): two Linux runs (`repro/linux-checks.sh` part 1, 2026-11-19, and
`repro/linux-next.sh` part GE, 2026-11-22), on earlier mains and the fix's first version.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
