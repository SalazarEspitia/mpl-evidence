# `proofs/fork52-read-window/`: the entangled-read window against a collection (fork PR 52)

**Upstream (MPLLang/mpl):** issue 287; no upstream PR yet. **Fork PR (SalazarEspitia/mpl):**
[PR 52](https://github.com/SalazarEspitia/mpl/pull/52), branch `fix-src-acq-window`. **The failure itself, in an MPL
program:** [`findings/src-acq/`](../../findings/src-acq/).

On upstream `main`, an entangled read can return an object whose chunk the owner's collection has just freed: between
the read barrier's load of the object and the moment its pin and remembered entry are visible, nothing keeps the
object alive. Fork PR 52 puts that stretch of the barrier in a window that a collection waits for before it takes
the remembered sets. This folder checks the window's handshake in GenMC, under four memory models.

## What is modelled

Two small C programs, not MPL code. Each has the field the reader loads from (the old object, then the owner's new
value), the reader's window counter, and one location standing for the reader's pin and remembered entry.

- `genmc/handshake.c`: an owner that stores into the field and then runs a **local collection**
  (`Assignable_waitForEntangledReads`, called by `HM_HHC_collectLocal`), against a reader (`enterEntangledRead`, the
  read barrier, `leaveEntangledRead`). With `-DCAS` the reader is the failure path of a pointer compare-and-swap.
- `genmc/handshake-cc.c`: the same against a **concurrent collection**, with the hand-off from the owner to the
  collector's thread and the wait in `CC_collectWithRoots` before `CC_filterPinned`.

The bad outcome (an assertion): the reader took the old object and the collection didn't see its pin.

## How to run

`./run.sh` (GenMC on the `PATH`, or `GENMC=/path/to/genmc`; seconds). It runs the 15 variants under `--rc11`,
`--arm8`, `--imm` and `--tso`, with `--disable-ipr --disable-sr --disable-load-annotation
--disable-assume-propagation`: the models spin with `__VERIFIER_assume` on a loaded value, and with GenMC's defaults
such a spin can hide a violation. It writes `results/summary.txt` and exits 1 if a row isn't as expected.

## Result [V]

GenMC v0.20.0, 2026-12-23: **60 of 60 rows as expected** (`results/summary.txt`). The protocol has no bad outcome,
and each part of it is needed under at least two of the models:

| Variant | RC11 | ARMv8 | IMM | TSO |
|---|---|---|---|---|
| local collection: the protocol | no error | no error | no error | no error |
| the reader without its fence | error | no error | error | error |
| the same, the window entered with a relaxed store | error | error | error | error |
| the collector without its fence | error | error | error | error |
| the window left with a relaxed store | error | error | error | no error |
| a failed compare-and-swap, with the window | no error | no error | no error | no error |
| a failed compare-and-swap, without it (`main`) | error | error | error | error |
| two windows in a row | no error | no error | no error | no error |
| two windows, entered with relaxed stores | error | no error | error | no error |
| concurrent collection: the protocol | no error | no error | no error | no error |
| the collector doesn't wait | error | error | error | error |
| the collector waits without its fence | error | no error | error | no error |
| the hand-off to the collector relaxed | error | error | error | no error |
| two windows in a row | no error | no error | no error | no error |
| two windows, entered with relaxed stores | error | no error | error | no error |

## What this doesn't show

- It is a model of the handshake, not of the C code: two or three threads, one object, one field, and the pin as one
  location. The remembered set here never loses an entry.
- It says nothing about reads that skip the barrier (the compiled fast path; fork PR 58), nor about an entry that the
  running collection drops (fork PR 83).

---

I used AI coding assistants (large language models) to help build these models and write this text. I've verified it myself and reviewed it.
