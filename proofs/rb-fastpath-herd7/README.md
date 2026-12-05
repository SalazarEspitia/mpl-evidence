# `proofs/rb-fastpath-herd7/`: the read barrier fast path's two loads, in herd7's memory models

**Fork PR (SalazarEspitia/mpl):** [PR 58](https://github.com/SalazarEspitia/mpl/pull/58), branch
`fix-rb-fastpath-acquire` at d5ba2d9c3 (the reader's acquire field load); the writer's release store (option B
below) is branch `fix-rb-fastpath-release` at 9b58083d4 on top of it, with no PR yet. Not reported upstream yet.
**The skip in MPL programs, and the scan of compiled fast paths:** [`findings/rb-fastpath/`](../../findings/rb-fastpath/).

The read barrier's inlined fast path loads a field, then tests the suspect bit in the header of the object that
holds it, and skips the barrier when the bit is clear. A writer that stores a down-pointer sets the bit first
(`mark_suspect`'s `__sync_fetch_and_or`, inside the write barrier's call) and then stores the field. The bad
outcome is the reader seeing **the new field with the bit clear**: it would use the new pointer without the
barrier. This folder asks, for each memory model, whether that outcome is allowed, with the instructions MPL emits
on `main` and with the fix.

## The tests and the verdicts

`gen.py` writes 30 litmus tests; `run.sh` runs each under its model with herd7 and writes `out/summary.txt`, one
line per test. herd7 enumerates every candidate execution, so **Never** means no execution the model allows has the
bad outcome. Locations: `h` = the header of the object, `f` = its field; the writer sets the bit, then stores the
new pointer.

| Model | Writer | Reader | Verdict |
|---|---|---|---|
| Arm (aarch64.cat) | `ldsetal` (MPL's runtime on macOS), then `str` | `ldr` field, `ldr` header (`main`: clang, vibe-arm64) | Sometimes |
| | | header first (`main`: GCC's sunk load) | Sometimes |
| | | **`ldar` field, `ldr` header** (the fix: GCC 13, vibe-arm64) | **Never** |
| | | **`ldapr` field, `ldr` header** (the fix: Apple clang, GCC 16) | **Never** |
| | | header first, then `ldar` field (control) | Sometimes |
| Arm | `ldxr`/`orr`/`stlxr`/`dmb ish` (GCC's `__sync` without LSE), then `str` | the same five readers | the same five verdicts |
| Arm | WRC: a third thread sets the bit; the writer sees it (`ldr`, `cbz`: a control dependency), then `str` | `ldr`/`ldr`; `ldar`/`ldr`; `ldapr`/`ldr` | Sometimes; **Never**; **Never** |
| Arm, mixed sizes | `ldsetal` on the 8-byte header | `ldr`, `ldar`, `ldapr` field, then `ldrb` of the header's byte 3 (clang's `ldurb`) | Sometimes; **Never**; **Never** |
| Arm, mixed sizes | header and field adjacent | `ldp` of both (`main`: GCC 13 `-O2`); `ldar` field, then `ldr` header | Sometimes; **Never** |
| x86-TSO | locked read-modify-write, then `mov` | field first (`main`: clang, vibe-amd64; the fix) | **Never** |
| | | header first (`main`: GCC 15 `-O1`) | Sometimes |
| RC11 (C11) | seq_cst `fetch_or`, then a relaxed store (MPL as written, in C11 terms) | relaxed; acquire field | Sometimes; Sometimes |
| RC11 | seq_cst `fetch_or`, then a release store (option B) | relaxed; acquire field | Sometimes; **Never** |
| RC11 | seq_cst `fetch_or`, a release fence, a relaxed store (option C) | relaxed; acquire field | Sometimes; **Never** |
| RC11 | WRC: a third thread marks; the writer tests the bit (relaxed), then a relaxed store | acquire field | Sometimes |
| | the writer tests the bit (relaxed), then a release store (option B as built) | acquire field | **Never** |
| | the writer tests the bit (acquire), then a relaxed store; acquire, then a release store | acquire field | Sometimes; **Never** |

What this shows:

- **On the Arm and x86-TSO hardware models, the fix's reader is enough with the writer exactly as MPL has it**: the
  acquire field load, then the plain header load, rules out the bad outcome for both writer forms and for the
  third-thread (WRC) case. Without it, the outcome is allowed whenever the header is read first, and on Arm also
  when both loads are plain.
- **Under RC11 (C11's model) the reader's acquire is not enough on its own:** the writer must also release, either
  with a release store of the field (option B) or a release fence after the mark (option C). Option B is what
  `fix-rb-fastpath-release` builds: the write barrier does the store itself, as a release store. When another
  thread has already set the bit, the writer's test of it needs only a relaxed atomic load: with the release store,
  read-read coherence then gives the reader the bit, and an acquire test adds nothing.

## How to rerun

```
python3 gen.py      # writes the 30 .litmus files and tests.txt (the copies here are its output)
zsh run.sh          # herd7 on each; out/summary.txt and one output per test in out/
diff out/summary.txt results/summary.txt
```

herd7 from herdtools7 (opam package `herdtools7`); the results here are from herd7 7.58. `HERD=/path/to/herd7`
overrides the one on the PATH. All 30 tests take seconds and little memory.

## What it assumes and leaves out

- **The writer's instructions are modelled from the runtime's code:** the `ldsetal` form from the macOS
  disassembly of `ES_add`, the LL/SC form from GCC's documented expansion of `__sync_fetch_and_or` without LSE; not
  from a Linux disassembly. The x86-64 writer's locked read-modify-write is modelled as `XCHG`.
- **The compiled store is a plain store**, which herd7's RC11 tests read as a relaxed store. In C11 a plain store
  racing with the reader is a data race; option B makes it a release store. Likewise the reader's header test is a
  plain load in the compiled code, modelled here as relaxed: in C11 terms, with option B the pair is still formally
  racy when the reader gets the old field (as the runtime's other tests of the bit are).
- **Small shapes:** one object, one writer and one reader (two writers in WRC). The tests are of the instructions,
  not of MPL's code: that the compilers emit these instructions in this order at every fast path is checked by the
  scan in [`findings/rb-fastpath/`](../../findings/rb-fastpath/).

## Results

`results/summary.txt` (herd7 7.58, 30 tests), and herd7's output for each test in `results/`. 26 tests were made on
2026-12-04 and the four RC11 WRC tests on 2026-12-05.

| Run | Result |
|---|---|
| 2026-12-05, regenerated with `gen.py` (all 30 files identical to the copies) and rerun with `run.sh` from this folder | `out/summary.txt` identical to `results/summary.txt`; every per-test output identical apart from its time line |

## Review status

- **Model-checked exhaustively** within each test's shape, by herd7 under Arm's own model (aarch64.cat), x86-TSO
  and RC11.
- Fork PR 58's code was reviewed independently, and option B's code on 2026-12-05; this folder was rerun from a
  clean copy on 2026-12-05.
- **Not reviewed by the maintainers.**

---

I used AI coding assistants (large language models) to help make these tests and write this text. I've verified them myself and reviewed them.
