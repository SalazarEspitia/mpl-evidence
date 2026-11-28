### MPL's regression suite, with -type-check true

```
build: main
compiler: /home/runner/work/mpl-evidence/mpl-evidence/.builds/linux-aarch64/dcc9ff2ce87e65c6ec762a7a88ad5d5c8b4c1215/bin/mpl
tree: dcc9ff2ce87e65c6ec762a7a88ad5d5c8b4c1215
suite: /home/runner/work/mpl-evidence/mpl-evidence/.builds/linux-aarch64/dcc9ff2ce87e65c6ec762a7a88ad5d5c8b4c1215/src/regression
target: arm64-linux, rep64, align 8; .ok files tried: rep64 rep64a8 linux arm64 arm64-linux
flags: -type-check true; limits: compile 300 s, run 60 s and 4000 MB
platform: linux-aarch64 (Linux 7.0.0-1020-azure aarch64), 2026-11-28 17:55 UTC
main: 253 tests: 209 pass, 6 diff, 0 compile-fail, 31 ran without .ok, 6 nonterm built, 1 skipped, 1049 s
  not passing: filesys real same-fringe thread-switch thread0 thread1 
```

Not passing (43), as `common/regsuite.sh` writes them (`NAME RESULT [STATUS]`):

```
10 RAN(no .ok) exit0
11 RAN(no .ok) exit0
12 RAN(no .ok) exit0
13 RAN(no .ok) exit0
14 RAN(no .ok) exit0
23 BUILT(nonterm)
3 RAN(no .ok) exit0
4 RAN(no .ok) exit0
5 RAN(no .ok) exit0
6 RAN(no .ok) exit0
7 RAN(no .ok) exit0
8 RAN(no .ok) exit0
9 RAN(no .ok) exit0
abcde BUILT(nonterm)
all-overloads RAN(no .ok) exit0
basis-sharing RAN(no .ok) exit0
char0 RAN(no .ok) exit0
cobol RAN(no .ok) exit0
comment-end RAN(no .ok) exit0
cycle BUILT(nonterm)
dead BUILT(nonterm)
default-overloads RAN(no .ok) exit0
eqtype RAN(no .ok) exit0
ex BUILT(nonterm)
exn2 RAN(no .ok) exit0
expansive-valbind RAN(no .ok) exit0
ffi-opaque RAN(no .ok) exit0
filesys DIFF exit0
format RAN(no .ok) exit0
lib RAN(no .ok) exit0
modules RAN(no .ok) exit0
msort RAN(no .ok) exit0
only-one-exception BUILT(nonterm)
posix-procenv RAN(no .ok) exit0
pseudokit RAN(no .ok) exit0
real DIFF exit0
same-fringe DIFF exit1
sigs RAN(no .ok) exit0
taut RAN(no .ok) exit0
thread-switch DIFF exit1
thread0 DIFF exit1
thread1 DIFF exit1
type-check RAN(no .ok) exit0
```
