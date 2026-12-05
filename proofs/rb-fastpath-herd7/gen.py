#!/usr/bin/env python3
"""gen.py: writes the litmus tests of the read barrier's inlined fast path (proofs/rb-fastpath-herd7).

Locations: h = the header of r (the object holding the field), f = r's field.
The writer makes the new pointer readable (f = 1) after r's suspect bit is set (h = 1).
The reader is the fast path: it loads f and h; the bad outcome is "f new, bit clear":
the reader would use the new pointer without the read barrier.

Each test is named SHAPE-WRITER-READER. Run with run.sh (herd7, Arm's aarch64.cat, x86tso, rc11).
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))

# ---------------------------------------------------------------- AArch64
# Writers: lines for P0, plus extra conditions on P0's registers.
A64_WRITERS = {
    # MPL's runtime as built on macOS (libmlton-detect.a, _ES_add): ldsetal; then the ML store after the return.
    "lse": (["MOV X5,#1", "LDSETAL X5,X6,[X1]", "MOV X7,#1", "STR X7,[X2]"], []),
    # GCC's __sync_fetch_and_or without LSE: ldxr / orr / stlxr / dmb ish (one successful pass), then str.
    "llsc": (["LDXR X6,[X1]", "ORR X6,X6,#1", "STLXR W8,X6,[X1]", "DMB ISH", "MOV X7,#1", "STR X7,[X2]"],
             ["0:X8=0"]),
}
# Readers: lines for P1. X0 = the field's value, X3 = the header's.
A64_READERS = {
    "ldr-ldr": ["LDR X0,[X2]", "LDR X3,[X1]"],          # main, clang (field first, both plain); main, vibe-arm64
    "hdrfirst": ["LDR X3,[X1]", "LDR X0,[X2]"],         # main, GCC (the field load sunk after the header test)
    "ldar-ldr": ["LDAR X0,[X2]", "LDR X3,[X1]"],        # the fix: GCC 13 on Linux, vibe-arm64 (fork PR 58)
    "ldapr-ldr": ["LDAPR X0,[X2]", "LDR X3,[X1]"],      # the fix: Apple clang, GCC 16 (FEAT_LRCPC)
    "hdrfirst-ldar": ["LDR X3,[X1]", "LDAR X0,[X2]"],   # control: an acquire after the header load is no help
}


def a64_mp(wname, rname):
    w, wcond = A64_WRITERS[wname]
    r = A64_READERS[rname]
    name = f"A64-MP-{wname}-{rname}"
    rows = max(len(w), len(r))
    lines = [f"AArch64 {name}",
             f'"MP: writer {wname} (mark h, then store f); reader {rname}"',
             "{ 0:X1=h; 0:X2=f; 1:X1=h; 1:X2=f; }",
             " P0 | P1 ;"]
    for i in range(rows):
        lines.append(f" {w[i] if i < len(w) else ''} | {r[i] if i < len(r) else ''} ;")
    cond = " /\\ ".join(wcond + ["1:X0=1", "1:X3=0"])
    lines.append(f"exists ({cond})")
    return name, "\n".join(lines) + "\n"


def a64_wrc(rname):
    # the WRC path: r is already suspect (P2 set the bit); the writer reads the header
    # plainly (ES_contains), branches on it (a control dependency to the store), then stores the field.
    r = A64_READERS[rname]
    name = f"A64-WRC-{rname}"
    p0 = ["LDR X0,[X1]", "CBZ X0,LC00", "MOV X7,#1", "STR X7,[X2]", "LC00:"]
    p2 = ["MOV X5,#1", "LDSETAL X5,X6,[X1]"]
    lines = [f"AArch64 {name}",
             f'"WRC: P2 marks h; P0 sees the bit, then stores f (control dependency); reader {rname}"',
             "{ 0:X1=h; 0:X2=f; 1:X1=h; 1:X2=f; 2:X1=h; }",
             " P0 | P1 | P2 ;"]
    for i in range(5):
        cells = [x[i] if i < len(x) else "" for x in (p0, r, p2)]
        lines.append(" " + " | ".join(cells) + " ;")
    lines.append("exists (0:X0=1 /\\ 1:X0=1 /\\ 1:X3=0)")
    return name, "\n".join(lines) + "\n"


def a64_mixed(rfield):
    # clang reads only byte 3 of the 8-byte header (ldurb [p,#-5]; bit 6 of byte 3 = bit 30); the writer's
    # ldsetal is 8 bytes wide. Mixed sizes, little-endian: h is 8 bytes, the bit is 0x40000000.
    name = f"A64-MIXED-{rfield}-ldrb"
    lines = [f"AArch64 {name}",
             f'"mixed sizes: ldsetal of 0x40000000 on the 8-byte header; reader {rfield} f, then ldrb of header byte 3"',
             "{ uint64_t h; uint64_t f; 0:X1=h; 0:X2=f; 0:X5=0x40000000; 1:X1=h; 1:X2=f; }",
             " P0 | P1 ;",
             f" LDSETAL X5,X6,[X1] | {rfield.upper()} X0,[X2] ;",
             " MOV X7,#1 | LDRB W3,[X1,#3] ;",
             " STR X7,[X2] | ;",
             "exists (1:X0=1 /\\ 1:X3=0)"]
    return name, "\n".join(lines) + "\n"


def a64_ldp(rname):
    # GCC 13 -O2 on Linux aarch64 (main): ldp x0, x1, [x26, #-8] loads header and field in one instruction.
    # Model: h and f adjacent 8-byte words of one array z (z[0] = header, z[1] = field).
    name = f"A64-LDP-{rname}"
    if rname == "ldp":
        r = ["LDP X3,X0,[X1]"]
    else:  # the fix's shape: ldar of the field, then the header
        r = ["ADD X2,X1,#8", "LDAR X0,[X2]", "LDR X3,[X1]"]
    w = ["MOV X5,#1", "LDSETAL X5,X6,[X1]", "MOV X7,#1", "STR X7,[X1,#8]"]
    lines = [f"AArch64 {name}",
             f'"header and field adjacent (z[0], z[1]); reader {rname}"',
             "{ uint64_t z[2]; 0:X1=z; 1:X1=z; }",
             " P0 | P1 ;"]
    for i in range(max(len(w), len(r))):
        lines.append(f" {w[i] if i < len(w) else ''} | {r[i] if i < len(r) else ''} ;")
    lines.append("exists (1:X0=1 /\\ 1:X3=0)")
    return name, "\n".join(lines) + "\n"


# ---------------------------------------------------------------- x86 (TSO)
X86_READERS = {
    "field-first": ["MOV EAX,[f]", "MOV EBX,[h]"],   # main, clang; the fix (mov); vibe-amd64 (both)
    "hdrfirst": ["MOV EBX,[h]", "MOV EAX,[f]"],      # main, GCC 15 at -O1 (the sunk load)
}


def x86_mp(rname):
    # The writer's lock or is a locked RMW: modelled as XCHG (a locked RMW in x86-TSO; the value is the bit).
    name = f"X86-MP-{rname}"
    r = X86_READERS[rname]
    w = ["MOV ECX,$1", "XCHG [h],ECX", "MOV [f],$1"]
    lines = [f"X86 {name}",
             f'"MP on x86-TSO: writer locked RMW of h, then mov to f; reader {rname}"',
             "{ }",
             " P0 | P1 ;"]
    for i in range(3):
        lines.append(f" {w[i]} | {r[i] if i < len(r) else ''} ;")
    lines.append("exists (1:EAX=1 /\\ 1:EBX=0)")
    return name, "\n".join(lines) + "\n"


# ---------------------------------------------------------------- C11 (RC11)
C_WRITERS = {
    # as compiled: __sync_fetch_and_or (seq_cst RMW), then the plain store (relaxed, the C11 reading of a racy store)
    "asis": "atomic_fetch_or_explicit(h, 1, memory_order_seq_cst);\n  atomic_store_explicit(f, 1, memory_order_relaxed);",
    # option B: a release store of the field
    "relst": "atomic_fetch_or_explicit(h, 1, memory_order_seq_cst);\n  atomic_store_explicit(f, 1, memory_order_release);",
    # option C: a release fence after the mark
    "relfence": "atomic_fetch_or_explicit(h, 1, memory_order_seq_cst);\n  atomic_thread_fence(memory_order_release);\n  atomic_store_explicit(f, 1, memory_order_relaxed);",
}
C_READERS = {
    "rlx": "int r0 = atomic_load_explicit(f, memory_order_relaxed);\n  int r1 = atomic_load_explicit(h, memory_order_relaxed);",
    "acq": "int r0 = atomic_load_explicit(f, memory_order_acquire);\n  int r1 = atomic_load_explicit(h, memory_order_relaxed);",
}


def c_mp(wname, rname):
    name = f"C-MP-{wname}-{rname}"
    text = (f"C {name}\n"
            f'"RC11: writer {wname}, reader {rname} (field then header)"\n'
            "{ }\n"
            "P0 (atomic_int* h, atomic_int* f) {\n"
            f"  {C_WRITERS[wname]}\n"
            "}\n"
            "P1 (atomic_int* h, atomic_int* f) {\n"
            f"  {C_READERS[rname]}\n"
            "}\n"
            "exists (1:r0=1 /\\ 1:r1=0)\n")
    return name, text


def c_wrc(chk, st):
    # the WRC path in C11 terms: P2 marked h first; the writer tests the bit (ES_contains: plain on main, read
    # here as relaxed; acquire with ES_containsAcquire) and, seeing it, skips the mark and stores f (relaxed as
    # on main, release with option B); the reader takes the acquire field load, then the header
    name = f"C-WRC-{chk}-{st}"
    order = {"rlx": "memory_order_relaxed", "acq": "memory_order_acquire", "rel": "memory_order_release"}
    text = (f"C {name}\n"
            f'"RC11 WRC: P2 marks h; the writer tests it ({chk}), then stores f ({st}); reader acq"\n'
            "{ }\n"
            "P0 (atomic_int* h, atomic_int* f) {\n"
            f"  int r0 = atomic_load_explicit(h, {order[chk]});\n"
            f"  if (r0 == 1) {{ atomic_store_explicit(f, 1, {order[st]}); }}\n"
            "}\n"
            "P1 (atomic_int* h, atomic_int* f) {\n"
            f"  {C_READERS['acq']}\n"
            "}\n"
            "P2 (atomic_int* h) {\n"
            "  atomic_fetch_or_explicit(h, 1, memory_order_seq_cst);\n"
            "}\n"
            "exists (0:r0=1 /\\ 1:r0=1 /\\ 1:r1=0)\n")
    return name, text


def main():
    tests = []
    for w in A64_WRITERS:
        for r in A64_READERS:
            tests.append(("aarch64", *a64_mp(w, r)))
    for r in ("ldr-ldr", "ldar-ldr", "ldapr-ldr"):
        tests.append(("aarch64", *a64_wrc(r)))
    for r in ("ldr", "ldar", "ldapr"):
        tests.append(("aarch64-mixed", *a64_mixed(r)))
    for r in ("ldp", "ldar"):
        tests.append(("aarch64-mixed", *a64_ldp(r)))
    for r in X86_READERS:
        tests.append(("x86", *x86_mp(r)))
    for w in C_WRITERS:
        for r in C_READERS:
            tests.append(("rc11", *c_mp(w, r)))
    for chk in ("rlx", "acq"):
        for st in ("rlx", "rel"):
            tests.append(("rc11", *c_wrc(chk, st)))
    with open(os.path.join(HERE, "tests.txt"), "w") as idx:
        for model, name, text in tests:
            with open(os.path.join(HERE, name + ".litmus"), "w") as fh:
                fh.write(text)
            idx.write(f"{model} {name}\n")
    print(f"{len(tests)} tests written; index: tests.txt")


if __name__ == "__main__":
    main()
