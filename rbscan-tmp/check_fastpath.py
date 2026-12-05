#!/usr/bin/env python3
"""check_fastpath.py: finds every inlined read-barrier fast path in compiled MPL chunk code and classifies the
order of its two loads (proofs/rb-fastpath-acquire).

The fast path (ssa2-to-rssa.fun) loads a field of an object r, then tests bit 30 (0x40000000, the suspect bit) of
r's header at r-8. Only the read barrier tests that bit in generated code (grep of ssa2-to-rssa.fun: the one
use is the fast path), so every bit-30 test of a header word in a chunk object is one fast path.

Input: disassembly of the program's chunk objects (objdump -d, llvm or GNU syntax; arm64 or x86-64, AT&T).
Do not feed the runtime library: it has its own bit-30 tests (mark_suspect, ES_contains), which are not fast paths.

Classification of each fast path (the header test), within its block: an extended basic block, which ends at an
unconditional branch, a call or a return and starts at any branch target found in the input (a conditional branch
doesn't end it: what follows is reached only by falling through, so every path to the header load passes what
comes before it in the block):
  ACQ_FIELD_FIRST  arm64: an acquire load (ldar, ldapr, ldapur) of the field of the same object comes before
                   the header load: ordered in the processor and was not moved by the compiler.  [the fix]
  FIELD_FIRST      x86-64: a load of the field of the same object comes before the header load (x86-TSO keeps
                   loads in order, so this is ordered).  [the fix on x86-64, and some of main's code]
  PLAIN_FIELD_FIRST arm64: the field load comes first but is a plain ldr: the processor may reorder.  [main]
  LDP              arm64: header and field loaded by one ldp: no order between them.  [main, GCC -O2]
  ACQ_FIRST_UNMATCHED arm64: an acquire load comes before the header load in the block, so the header load is
                   ordered after it, but its address couldn't be tied to the same object (the object pointer came
                   from another block); or the header load starts a block and every path into it (each branch to it, and the
                   fall-through) has an acquire load after its last header test (two fast paths' tails merged by the
                   C compiler). Listed with --list for a look by hand.
  HEADER_FIRST     no load of the object's field before the header load in the block: the field load was
                   sunk after the test (or is elsewhere).  [main with GCC; main with clang in places]
"Field of the same object": the load's address is r itself or computed from r (r + offset, r + index*8), where r is
the header load's base, tracked through register copies, adds and reloads of the same stack slot in the block.

Usage: check_fastpath.py [--arch arm64|x86_64] [--list] FILE.dis...   (prints a count per class; --list prints
each fast path with its address and class). Exit status 0 always; the caller decides what is expected.
"""
import re
import sys
from collections import Counter

# ------------------------------------------------------------------------- parsing

# raw bytes, when shown: one 8-digit arm64 word, or x86 byte pairs ("48 8b 07"); never a mnemonic like "add"
LINE_RE = re.compile(r"^\s*([0-9a-f]+):\s+(?:(?:[0-9a-f]{8}|(?:[0-9a-f]{2} )+[0-9a-f]{2}|[0-9a-f]{2})\s+)?"
                     r"([a-z][\w.]*)\s*(.*?)\s*$")


def num(s):
    s = s.strip().lstrip("#$")
    try:
        return int(s, 0)
    except ValueError:
        return None


def parse_objects(path):
    """Splits a disassembly into its object files (objdump prints "NAME.o:  file format ..." before each; their
    addresses all start at 0, so branch targets and addresses are only meaningful within one object).
    Returns [(object name, instructions)], the instructions as parse() gives them."""
    objs, cur, name = [], [], path
    with open(path, errors="replace") as fh:
        lines = fh.readlines()
    for line in lines:
        m = re.match(r"^(\S.*?):\s+file format", line)
        if m:
            if cur:
                objs.append((name, parse_lines(cur)))
            cur, name = [], m.group(1)
            continue
        cur.append(line)
    if cur:
        objs.append((name, parse_lines(cur)))
    return [(n, i) for n, i in objs if any(i)]


def parse(path):
    with open(path, errors="replace") as fh:
        return parse_lines(fh.readlines())


def parse_lines(lines):
    """Gives (addr, mnemonic, operands) for each instruction line; also function boundaries as None."""
    out = []
    if True:
        for line in lines:
            if re.match(r"^[0-9a-f]+ <.*>:\s*$", line):
                out.append(None)  # function start
                continue
            m = LINE_RE.match(line)
            if not m:
                continue
            addr, mn, ops = int(m.group(1), 16), m.group(2), m.group(3)
            ops = re.sub(r"\s*(//|;|#\s*0x[0-9a-f]+ <).*$", "", ops) if mn not in ("tbz", "tbnz") else ops
            ops = re.sub(r"\s*<[^>]*>\s*$", "", ops)
            ops = re.sub(r"\s*;.*$", "", ops)
            ops = re.sub(r"\s+#\s.*$", "", ops)  # llvm-objdump's x86 "# imm = 0x..." (arm64's #imm has no space)
            out.append((addr, mn, ops))
    return out


def branch_targets(insns, arch):
    t = set()
    for x in insns:
        if x is None:
            continue
        _, mn, ops = x
        if is_branch(mn, arch):
            last = ops.split(",")[-1].strip()
            # a branch target is always hex: "0x30cc" (llvm-objdump) or "30cc" (GNU objdump)
            if re.fullmatch(r"(0x)?[0-9a-f]+", last):
                t.add(int(last, 16))
    return t


def is_branch(mn, arch):
    if arch == "arm64":
        return mn in ("b", "bl", "br", "blr", "ret", "cbz", "cbnz", "tbz", "tbnz") or mn.startswith("b.")
    return mn.startswith("j") or mn in ("call", "callq", "ret", "retq")


# ------------------------------------------------------------------------- arm64

A64_MEM = re.compile(r"\[(\w+)(?:,\s*([^\]]+))?\](!)?")


def a64_reg(r):
    r = r.strip()
    if re.fullmatch(r"[wx]\d+", r):
        return "x" + r[1:]
    return r  # sp, xzr, ...


def a64_blocks(insns, targets):
    block = []
    for x in insns:
        if x is None:
            if block:
                yield block
            block = []
            continue
        addr, mn, ops = x
        if addr in targets and block:
            yield block
            block = []
        block.append(x)
        # An unconditional branch, call or return ends the block. A conditional branch doesn't: the code after it
        # is reached only by falling through, unless it is a branch target (then the block is split above), so
        # every path into the rest of the block passes the instructions before it (an extended basic block).
        if is_branch(mn, "arm64") and mn not in ("tbz", "tbnz", "cbz", "cbnz") and not mn.startswith("b."):
            yield block
            block = []
    if block:
        yield block


def a64_sim(block):
    """One pass over a basic block. Register values are (base, offset): base is a symbol, offset an int or None.
    Symbols: "xN@in" (the register at block entry), "m<i>" (a value loaded at instruction i from memory not
    stored in this block), "idx(B)" (B plus a register index: an array slot address), "op<i>" (anything else).
    Memory: a store to (base, off) records the stored value, and a later load from the same (base, off) gets it
    (a stack slot written then reloaded). Loads from the same address with no store in between get the same symbol.
    Returns, per instruction: dict with 'mn', 'dst' (registers), 'addr' ((base, off) of a load or store),
    'kind' ('acq', 'plain', 'ldp', 'byte', 'store' or None), and 'val' (register values before the instruction)."""
    val, mem, out = {}, {}, []

    def v(r):
        r = a64_reg(r)
        if r in ("xzr", "wzr"):
            return ("zero", 0)
        return val.get(r, (r + "@in", 0))

    def plus(x, k):
        b, o = x
        return (b, None if (o is None or k is None) else o + k)

    for i, (addr, mn, ops) in enumerate(block):
        parts = [p.strip() for p in re.split(r",(?![^\[]*\])", ops)]
        rec = {"mn": mn, "dst": [], "addr": None, "kind": None, "val": dict(val)}
        m = A64_MEM.search(ops)
        if mn == "mov" and len(parts) == 2 and re.fullmatch(r"[wx]\d+|sp", parts[1]):
            val[a64_reg(parts[0])] = v(parts[1])
        elif mn in ("add", "sub") and len(parts) >= 3 and re.fullmatch(r"[wx]\d+|sp", parts[1]):
            k = num(parts[2]) if len(parts) == 3 else None
            if k is not None:
                val[a64_reg(parts[0])] = plus(v(parts[1]), k if mn == "add" else -k)
            elif mn == "add":
                b = v(parts[1])[0]
                val[a64_reg(parts[0])] = (b if b.startswith("idx(") else f"idx({b})", None)
            else:
                val[a64_reg(parts[0])] = (f"op{i}", 0)
        elif m and (mn.startswith("ld") or mn.startswith("st")):
            base = v(m.group(1))
            inner = m.group(2)
            pre = bool(m.group(3))
            post = re.search(r"\],\s*#?(-?(?:0x)?[0-9a-f]+)\s*$", ops)
            if inner and "," in inner:          # [xB, xI, lsl #3]: an array slot
                a = (base[0] if base[0].startswith("idx(") else f"idx({base[0]})", None)
            elif inner and re.fullmatch(r"[wx]\d+(,.*)?", inner):
                a = (base[0] if base[0].startswith("idx(") else f"idx({base[0]})", None)
            else:
                a = plus(base, num(inner) if inner else 0) if not post else base
            rec["addr"] = a
            if mn.startswith("st"):
                rec["kind"] = "store"
                srcs = parts[: (2 if mn.startswith("stp") else 1)]
                for k2, s in enumerate(srcs):
                    key = plus(a, 8 * k2)
                    if key[1] is not None:
                        mem[key] = v(s)
            else:
                rec["kind"] = ("acq" if mn in ("ldar", "ldapr", "ldapur") else "ldp" if mn == "ldp"
                               else "byte" if mn in ("ldrb", "ldurb", "ldrsb", "ldursb") else "plain")
                dsts = [a64_reg(p) for p in parts[: (2 if mn == "ldp" else 1)]]
                rec["dst"] = dsts
                for k2, d in enumerate(dsts):
                    key = plus(a, 8 * k2)
                    if key[1] is not None and key in mem and rec["kind"] != "byte":
                        val[d] = mem[key]
                    else:
                        val[d] = (f"m{i}.{k2}", 0)
                        if key[1] is not None and rec["kind"] != "byte":
                            mem[key] = val[d]
            if pre:
                val[a64_reg(m.group(1))] = a
            elif post:
                val[a64_reg(m.group(1))] = plus(base, num(post.group(1)))
        elif parts and re.fullmatch(r"[wx]\d+", parts[0]) and not is_branch(mn, "arm64") \
                and not mn.startswith(("cmp", "cmn", "tst", "ccmp")):
            val[a64_reg(parts[0])] = (f"op{i}", 0)
            rec["dst"] = [a64_reg(parts[0])]
            if mn == "and" and len(parts) == 3 and num(parts[2]) == 0x40000000:
                rec["mask_of"] = a64_reg(parts[1])
            if mn == "lsr" and len(parts) == 3:
                rec["lsr_of"] = a64_reg(parts[1])
        out.append(rec)
    return out


# Paths into merged header tests beyond the first, summed over everything checked (summarize.py reports it):
# with the fix, header tests found + these = fast paths in the generated C.
MERGED_EXTRA_PATHS = [0]


def a64_preds(blocks):
    """Predecessors of each block start: {start address: [(block index, index of the last instruction run)]}:
    the branches that target it, and the block before it if that one can fall through (it doesn't end in b, br
    or ret; bl returns, so it falls through)."""
    preds = {}
    for bi, block in enumerate(blocks):
        for ii, (addr, mn, ops) in enumerate(block):
            if is_branch(mn, "arm64") and mn not in ("bl", "blr", "br", "ret"):
                last = ops.split(",")[-1].strip()
                if re.fullmatch(r"(0x)?[0-9a-f]+", last):
                    preds.setdefault(int(last, 16), []).append((bi, ii))
        if bi + 1 < len(blocks) and block and block[-1][1] not in ("b", "br", "ret"):
            preds.setdefault(blocks[bi + 1][0][0], []).append((bi, len(block) - 1))
    return preds


def a64_acq_last(block, upto):
    """True if, in block[:upto + 1], an acquire load comes after the last bit-30 header test (so a header load
    right after this path is ordered after an acquire load that no other fast path's test separates from it)."""
    for addr, mn, ops in reversed(block[: upto + 1]):
        if mn in ("ldar", "ldapr", "ldapur"):
            return True
        if (mn in ("tbz", "tbnz") and re.search(r"#(0x1e|30|0x6|6)\b", ops)) or \
           (mn == "tst" and "0x40000000" in ops) or (mn == "and" and "0x40000000" in ops):
            return False
    return False


def a64_check(insns):
    targets = branch_targets(insns, "arm64")
    results = []
    blocks = list(a64_blocks(insns, targets))
    preds = a64_preds(blocks)
    for block in blocks:
        sim = a64_sim(block)
        last_def = {}   # register -> index of the instruction that last wrote it
        masked = {}     # register -> index of the header load whose bit 30 it holds (and #0x40000000, lsr)
        mslot = {}      # stack slot (base, offset) -> that index, when a masked value is spilled there
        for i, rec in enumerate(sim):
            mn, ops = rec["mn"], block[i][2]
            parts = [p.strip() for p in re.split(r",(?![^\[]*\])", ops)]
            hdr_i = None
            if mn in ("tbz", "tbnz") and len(parts) >= 2:
                r, bit = a64_reg(parts[0]), num(parts[1])
                j = last_def.get(r)
                if j is not None and sim[j]["addr"] and sim[j]["addr"][1] is not None:
                    off = sim[j]["addr"][1]
                    if (bit == 30 and off == -8 and sim[j]["kind"] in ("plain", "acq")) or \
                       (bit == 30 and sim[j]["kind"] == "ldp" and sim[j]["dst"][0] == r and off == -8) or \
                       (bit == 6 and off == -5 and sim[j]["kind"] == "byte"):
                        hdr_i = j
            elif mn == "tst" and len(parts) == 2 and num(parts[1]) in (0x40000000, 0x40):
                # GCC: tst xN, #0x40000000 (header word) or tst wN, #0x40 (header byte 3), then b.ne / b.eq
                r = a64_reg(parts[0])
                j = last_def.get(r)
                if j is not None and sim[j]["addr"] and sim[j]["addr"][1] is not None:
                    off = sim[j]["addr"][1]
                    if (num(parts[1]) == 0x40000000 and off == -8 and sim[j]["kind"] in ("plain", "acq", "ldp")) or \
                       (num(parts[1]) == 0x40 and off == -5 and sim[j]["kind"] == "byte"):
                        hdr_i = j
            elif mn in ("cbz", "cbnz") and parts:
                j = masked.get(a64_reg(parts[0]))
                if j is not None and sim[j]["addr"] and sim[j]["addr"][1] == -8:
                    hdr_i = j
            if hdr_i is not None:
                k = a64_classify(sim, hdr_i)
                if k == "HEADER_FIRST" and not any(sim[j]["kind"] in ("acq", "plain", "ldp") and
                                                   sim[j]["addr"] and sim[j]["addr"][1] is not None and
                                                   sim[j]["addr"][1] >= 0 for j in range(hdr_i)):
                    # nothing loaded before the header load in this block: look at every path into the block
                    ps = preds.get(block[0][0], [])
                    if ps and all(a64_acq_last(blocks[bi], ii) for bi, ii in ps):
                        k = "ACQ_FIRST_UNMATCHED"
                        MERGED_EXTRA_PATHS[0] += len(ps) - 1  # fast paths sharing this one header test
                results.append((block[hdr_i][0], k))
            # a masked value spilled to a stack slot and reloaded (vibe-arm64's register allocator) stays masked
            reload = None
            if rec["kind"] == "store" and rec["addr"] and rec["addr"][1] is not None and parts:
                src = a64_reg(parts[0])
                if src in masked:
                    mslot[rec["addr"]] = masked[src]
                else:
                    mslot.pop(rec["addr"], None)
            elif rec["kind"] == "plain" and rec["addr"] in mslot and len(rec["dst"]) == 1:
                reload = mslot[rec["addr"]]
            if "mask_of" in rec:
                if rec["mask_of"] in last_def:
                    masked[rec["dst"][0]] = last_def[rec["mask_of"]]
            elif "lsr_of" in rec and rec["lsr_of"] in masked:
                masked[rec["dst"][0]] = masked[rec["lsr_of"]]
            for d in rec["dst"]:
                if reload is None:
                    last_def[d] = i
                if "mask_of" not in rec and "lsr_of" not in rec and reload is None:
                    masked.pop(d, None)
            if reload is not None:
                masked[rec["dst"][0]] = reload
    return results


def a64_classify(sim, hi):
    h = sim[hi]
    if h["kind"] == "ldp":
        return "LDP"
    hb, hoff = h["addr"]
    obj = hb  # the header is at obj + hoff (-8, or -5 for the byte), so obj's own base symbol is hb
    # (hoff is relative to the object pointer's value (hb, o0); fields are at (hb, o0 + k), k >= 0)
    o0 = hoff + (8 if hoff == -8 else 5)
    for j in range(hi - 1, -1, -1):
        r = sim[j]
        if r["kind"] not in ("acq", "plain", "ldp") or r["addr"] is None:
            continue
        b, o = r["addr"]
        if (b == obj and o is not None and o >= o0) or b == f"idx({obj})":
            return {"acq": "ACQ_FIELD_FIRST", "plain": "PLAIN_FIELD_FIRST", "ldp": "LDP"}[r["kind"]]
    # No load of the same object found. If an acquire load still comes before the header load in the block, the
    # header load is ordered after it, but the object couldn't be matched (it came from another block).
    if any(sim[j]["kind"] == "acq" for j in range(hi)):
        return "ACQ_FIRST_UNMATCHED"
    return "HEADER_FIRST"


# ------------------------------------------------------------------------- x86-64 (AT&T)

X86_MEM = re.compile(r"^(-?0x[0-9a-f]+|-?\d+)?\((%\w+)?(?:,(%\w+)(?:,(\d))?)?\)$")


def x86_reg(r):
    r = r.strip().lstrip("%")
    m = re.fullmatch(r"r(\d+)[dwb]?", r)
    if m:
        return "r" + m.group(1)
    m = re.fullmatch(r"[re]?([abcd])[xlh]", r)
    if m:
        return m.group(1) + "x"
    m = re.fullmatch(r"[re]?(si|di|sp|bp)l?", r)
    if m:
        return m.group(1)
    return r


def x86_split(ops):
    return [p.strip() for p in re.split(r",(?![^(]*\))", ops)] if ops else []


def x86_blocks(insns, targets):
    block = []
    for x in insns:
        if x is None:
            if block:
                yield block
            block = []
            continue
        addr, mn, ops = x
        if addr in targets and block:
            yield block
            block = []
        block.append(x)
        # extended basic blocks, as for arm64: a conditional jump doesn't end the block
        if is_branch(mn, "x86_64") and not (mn.startswith("j") and mn not in ("jmp", "jmpq")):
            yield block
            block = []
    if block:
        yield block


def x86_sim(block):
    """As a64_sim, for AT&T x86-64: values (base, offset), stack-slot forwarding, idx() for indexed addresses."""
    val, mem, out = {}, {}, []

    def v(r):
        r = x86_reg(r)
        return val.get(r, (r + "@in", 0))

    def plus(x, k):
        b, o = x
        return (b, None if (o is None or k is None) else o + k)

    def addr_of(opnd):
        m = X86_MEM.match(opnd)
        if not m:
            return None
        disp = num(m.group(1)) if m.group(1) else 0
        if not m.group(2):
            return (f"abs", disp)
        b = v(m.group(2))
        if m.group(3):
            return (b[0] if b[0].startswith("idx(") else f"idx({b[0]})", None)
        return plus(b, disp)

    for i, (addr, mn, ops) in enumerate(block):
        parts = x86_split(ops)
        rec = {"mn": mn, "dst": [], "addr": None, "kind": None, "test": None}
        if len(parts) == 2:
            src, dst = parts
            srcmem = addr_of(src) if "(" in src else None
            dstmem = addr_of(dst) if "(" in dst else None
            if mn.startswith(("test", "bt")) and srcmem is None and dstmem is not None:
                # testb $0x40,-0x5(%B) / testl $0x40000000,-0x8(%B) / btl $0x1e,-0x8(%B): load and test at once
                rec.update(addr=dstmem, kind="hdrtest", test=num(src))
            elif mn.startswith(("test", "and", "bt")) and src.startswith("$") and dst.startswith("%"):
                rec.update(test=num(src), test_reg=x86_reg(dst))
                if mn.startswith("and"):
                    val[x86_reg(dst)] = (f"op{i}", 0)
            elif mn.startswith("lea") and srcmem is not None:
                val[x86_reg(dst)] = srcmem
                rec["dst"] = [x86_reg(dst)]
            elif mn.startswith("mov") and srcmem is not None and dst.startswith("%"):
                kind = "byte" if mn in ("movzbl", "movzbq", "movsbl", "movsbq", "movb") else "plain"
                rec.update(addr=srcmem, kind=kind, dst=[x86_reg(dst)])
                if srcmem[1] is not None and srcmem in mem and kind == "plain":
                    val[x86_reg(dst)] = mem[srcmem]
                else:
                    val[x86_reg(dst)] = (f"m{i}", 0)
                    if srcmem[1] is not None and kind == "plain":
                        mem[srcmem] = val[x86_reg(dst)]
            elif mn.startswith("mov") and dstmem is not None:
                rec.update(addr=dstmem, kind="store")
                if dstmem[1] is not None:
                    mem[dstmem] = v(src) if src.startswith("%") else (f"imm{i}", 0)
            elif mn.startswith("mov") and src.startswith("%") and dst.startswith("%"):
                val[x86_reg(dst)] = v(src)
                rec["dst"] = [x86_reg(dst)]
            elif mn.startswith(("add", "sub")) and src.startswith("$") and dst.startswith("%"):
                k = num(src)
                val[x86_reg(dst)] = plus(v(dst), k if mn.startswith("add") else -k)
                rec["dst"] = [x86_reg(dst)]
            elif mn.startswith(("cmp", "test", "bt")):
                pass
            elif dst.startswith("%"):
                val[x86_reg(dst)] = (f"op{i}", 0)
                rec["dst"] = [x86_reg(dst)]
            elif dstmem is not None and dstmem[1] is not None:
                mem.pop(dstmem, None)
        elif mn.startswith("call"):
            # System V x86-64: a call clobbers the caller-saved registers and may write any memory; the callee-saved
            # ones (rbx, rbp, rsp, r12-r15) keep their values (x86_path_classify follows paths through slow-path calls)
            for r in ("rax", "rcx", "rdx", "rsi", "rdi", "r8", "r9", "r10", "r11"):
                val[r] = (f"call{i}:{r}", 0)
            mem.clear()
        elif len(parts) == 1 and parts[0].startswith("%") and not is_branch(mn, "x86_64"):
            val[x86_reg(parts[0])] = (f"op{i}", 0)
        out.append(rec)
    return out


def x86_preds(blocks):
    """As a64_preds, for x86-64: the jumps that target each block start, and the block before it if it can fall
    through (it doesn't end in jmp or ret)."""
    preds = {}
    for bi, block in enumerate(blocks):
        for ii, (addr, mn, ops) in enumerate(block):
            if is_branch(mn, "x86_64") and mn.startswith("j") and "*" not in ops:
                t = ops.split()[0]
                if re.fullmatch(r"(0x)?[0-9a-f]+", t):
                    preds.setdefault(int(t, 16), []).append((bi, ii))
        if bi + 1 < len(blocks) and block and not block[-1][1].startswith(("jmp", "ret")):
            preds.setdefault(blocks[bi + 1][0][0], []).append((bi, len(block) - 1))
    return preds


def x86_path_classify(blocks, preds, block, hi, depth=4):
    """A fast path whose field load isn't in the header test's own block: x86-64 has no acquire instruction to mark
    it, so follow every path into the block (up to DEPTH blocks back): the path's instructions followed by the
    block's, simulated as one sequence, so that the object pointer is
    tracked through registers and stack slots across the jump (a call on the path clobbers the caller-saved registers
    and forgets memory, x86_sim). FIELD_FIRST_PATHS if on every path a load of the same object's field comes before
    the header load; else HEADER_FIRST."""
    ps = preds.get(block[0][0], [])
    if not ps or depth == 0:
        return False
    for bi, ii in ps:
        seq = blocks[bi][: ii + 1] + block[: hi + 1]
        if x86_classify(x86_sim(seq), len(seq) - 1) == "FIELD_FIRST":
            continue
        if x86_path_classify(blocks, preds, seq, len(seq) - 1, depth - 1) is True:
            continue
        return False
    return True


def x86_check(insns):
    targets = branch_targets(insns, "x86_64")
    results = []
    blocks = list(x86_blocks(insns, targets))
    preds = x86_preds(blocks)
    for block in blocks:
        sim = x86_sim(block)
        last_def = {}
        for i, rec in enumerate(sim):
            hdr_i = None
            if rec["kind"] == "hdrtest" and rec["addr"][1] is not None:
                off, t = rec["addr"][1], rec["test"]
                if (off == -5 and t == 0x40) or (off == -8 and t in (0x40000000, 30)):
                    hdr_i = i
            elif rec.get("test_reg") and rec["test"] in (0x40000000, 30):
                j = last_def.get(rec["test_reg"])
                if j is not None and sim[j]["addr"] and sim[j]["addr"][1] == -8 and sim[j]["kind"] == "plain":
                    hdr_i = j
            if hdr_i is not None:
                k = x86_classify(sim, hdr_i)
                if k == "HEADER_FIRST" and x86_path_classify(blocks, preds, block, hdr_i):
                    k = "FIELD_FIRST_PATHS"
                results.append((block[hdr_i][0], k))
            for d in rec["dst"]:
                last_def[d] = i
    return results


def x86_classify(sim, hi):
    hb, hoff = sim[hi]["addr"]
    o0 = hoff + (8 if hoff == -8 else 5)
    for j in range(hi - 1, -1, -1):
        r = sim[j]
        if r["kind"] != "plain" or r["addr"] is None:
            continue
        b, o = r["addr"]
        if (b == hb and o is not None and o >= o0) or b == f"idx({hb})":
            return "FIELD_FIRST"
    return "HEADER_FIRST"


# ------------------------------------------------------------------------- main

def main(argv):
    arch, listing, files, context = None, False, [], 0
    it = iter(argv)
    for a in it:
        if a == "--arch":
            arch = next(it)
        elif a == "--list":
            listing = True
        elif a == "--context":
            context = int(next(it))  # with --list: print N instructions before each HEADER_FIRST/UNMATCHED case
            listing = True
        else:
            files.append(a)
    total = Counter()
    for f in files:
        c = Counter()
        out = []
        for oname, insns in parse_objects(f):
            a = arch
            if a is None:
                mns = Counter(x[1] for x in insns if x)
                a = "arm64" if mns["ldr"] + mns["ldur"] > mns["mov"] + mns["movq"] else "x86_64"
            res = a64_check(insns) if a == "arm64" else x86_check(insns)
            c.update(k for _, k in res)
            if listing:
                flat = [x for x in insns if x]
                where = {x[0]: n for n, x in enumerate(flat)}
                for addr, k in res:
                    out.append(f"  {oname.split('/')[-1]} {addr:#x} {k}")
                    if context and k in ("HEADER_FIRST", "ACQ_FIRST_UNMATCHED", "FIELD_FIRST_PATHS"):
                        n = where[addr]
                        for x in flat[max(0, n - context): n + 3]:
                            out.append(f"      {x[0]:x}: {x[1]} {x[2]}")
        total.update(c)
        print(f"{f}: {a} fastpaths {sum(c.values())} " + " ".join(f"{k}={c[k]}" for k in sorted(c)))
        for l in out:
            print(l)
    print("TOTAL fastpaths %d " % sum(total.values()) + " ".join(f"{k}={total[k]}" for k in sorted(total)))


if __name__ == "__main__":
    main(sys.argv[1:])
