"""variant.py NAME ORIGINAL OUT: main's runtime/gc/processor.c changed as NAME says. Every NAME puts the flag and the count in two cache lines.
apart: nothing else. apart-pr: fork PR 40. apart-flag: its first commit only (the flag). apart-one: the count starts at 1, both stores plain."""
import sys
name, src, out = sys.argv[1:]
s = open(src).read()


def r(a, b):
    global s
    assert s.count(a) == 1, a
    s = s.replace(a, b)


r("static volatile bool Proc_beginInit = FALSE;", "static volatile bool Proc_beginInit __attribute__ ((aligned (256))) = FALSE;")
start = "1" if name == "apart-one" else "0"
r("static volatile uint32_t Proc_initializedCount = 0;", "static volatile uint32_t Proc_initializedCount __attribute__ ((aligned (256))) = %s;" % start)
if name in ("apart-pr", "apart-flag"):
    r("while (!Proc_beginInit) {", "while (!__atomic_load_n (&Proc_beginInit, __ATOMIC_ACQUIRE)) {")
    r("  Proc_beginInit = TRUE;", "  __atomic_store_n (&Proc_beginInit, TRUE, __ATOMIC_RELEASE);")
if name == "apart-pr":
    r("return Proc_initializedCount == s->numberOfProcs;", "return __atomic_load_n (&Proc_initializedCount, __ATOMIC_ACQUIRE) == s->numberOfProcs;")
if name == "apart-one":
    r("  Proc_initializedCount = 1;\n", "")
open(out, "w").write(s)
