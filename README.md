# MPL runtime findings: evidence you can run

Small test programs, scripts, proofs and GitHub Actions workflows about MPL's runtime and compiler. Each finding is a
folder: one claim, the program that shows it, and one command that runs it and prints a table. CI runs the same
commands on Linux x86-64, Linux on Arm and macOS. It started as the fork's `linux-evidence` branch, whose history it
keeps.

Everything is built from commits of MPLLang/mpl and of the fork (`SalazarEspitia/mpl`), named in
`common/refs.sh`. Nothing here changes MPL.

**What it is for: checking results, not timing them.** A folder answers "does this bug show on `main`, and does the
fix remove it?" by counting how many runs were right, wrong, crashed or hung, and by measuring peak memory, on each
platform. Anyone can rerun it and should get the same answer, though not the same counts: races show more or less
often from machine to machine. It is not a benchmark. GitHub's runners are shared machines with few cores, so the
times they give are only indications; where a claim is about speed (`findings/ebr-false-sharing/`), the measured
tables were made on quiet machines and are kept as records, with the commands that made them.

## What is where

| Folder | What it holds |
|---|---|
| [`findings/`](findings/) | one folder per finding or guard; its [`README.md`](findings/README.md) lists them all, grouped as they depend on each other: the claim, the issue and PRs, the expected results, the latest CI tables |
| [`proofs/`](proofs/) | mechanized proofs and models of the design (Rocq, GenMC, TLA+, Python); its [`README.md`](proofs/README.md) lists them. Not run by the CI |
| `tmp/` | folders for a CI run on a temporary branch; empty on `main` |
| `common/` | what every folder shares: the builds (`refs.sh`), building, running a program under limits, the results branch |
| [`docs/`](docs/) | [how it works](docs/how-it-works.md): the CI, the builds, `common/`, the manifests and the driver |
| `ev` | the driver; every workflow only calls it |
| the [`results` branch](../../tree/results) | each folder's latest CI table per platform (`FOLDER/PLATFORM.md`), the regression suite's page, the weekly watch; its [`README.md`](../../blob/results/README.md) is an index |

A CI run's full log is in the Actions tab (GitHub keeps logs 90 days; the tables stay on `results`). The discussion of
each finding is in its upstream issue and PRs, and the fork PRs, which `findings/README.md` names.

## Running it yourself

You need what MPL needs (MLton, GMP, gcc, GNU make; `brew install mlton make gmp` on a Mac), `git` 2.40 or later
(for builds that merge), `perl` and bash. Clone this repository, then:

```
./ev list                        # the folders
./ev run stale-suspects          # or findings/stale-suspects/run.sh: builds what it needs, runs, prints the table
./ev regsuite run main out/reg   # MPL's regression suite at a build
./ev help                        # the rest
```

Each `run.sh` builds the compilers it needs first (5-10 minutes for a full build, kept in `.builds/` and reused),
runs the programs one at a time, prints a table, and leaves `out/results.md` and every run's output in the folder's
`out/`. Settings, using compilers you already have, and what right, wrong, crashed and hung mean:
[`docs/how-it-works.md`](docs/how-it-works.md).

---

I used AI coding assistants (large language models) to help investigate these findings, build the reproducers and models, and write these texts. I've verified them myself and reviewed them.
