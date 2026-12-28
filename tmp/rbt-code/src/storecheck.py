#!/usr/bin/env python3
"""storecheck.py ARCH FILE.dis (objdump -d -r of a program's own objects; ARCH x86_64 or arm64): calls to the write
barrier's two functions, and what follows each call of Assignable_writeBarrier (the store is the compiled code's then).
x86_64: "bad" = an xchg with memory, a locked instruction or an mfence in the 15 instructions after the call, up to the next
call, return or jump (a release store must be a plain mov). arm64: "release" = an stlr or stlur before the next call, through unconditional branches; "bad" = none."""
import re, sys
arch, f = sys.argv[1:3]; ins = []; obj = []; where = {}; nobj = 0   # where: (object file, address) -> index
for l in open(f, errors='replace'):
    if 'file format' in l: nobj += 1
    l = l.strip(); m = re.match(r'([0-9a-f]+):\s+(\S.*)', l)
    if not m: continue
    if re.match(r'(R_|\w+_RELOC)', m[2]):
        if ins: ins[-1] += ' @' + m[2]
    else: where[nobj, m[1]] = len(ins); obj.append(nobj); ins.append(m[2])
call = re.compile(r'(callq?|bl|jmpq?|b)\s'); wb = re.compile(r'Assignable_writeBarrier(?![A-Za-z])'); ws = re.compile(r'Assignable_writeBarrierStore')
W = [i for i, t in enumerate(ins) if call.match(t) and wb.search(t)]; S = sum(1 for t in ins if call.match(t) and ws.search(t)); rel = bad = 0
for i in W:
    if arch == 'x86_64':
        for t in ins[i + 1:i + 16]:
            if re.match(r'(call|ret|jmp)', t): break
            if re.match(r'(lock\b|mfence|xchg\w*\s.*\()', t): bad += 1; break
    else:
        k, n, res = i + 1, 0, None   # follow unconditional branches: clang may share the store's block between calls
        while k is not None and k < len(ins) and n < 60 and res is None:
            t = ins[k]; n += 1
            if re.match(r'stlu?r\s', t): res = True
            elif re.match(r'(blr?|br|ret)\b', t): res = False
            else: j = re.match(r'b\s+(?:0x)?([0-9a-f]+)\b', t); k = where.get((obj[k], j[1])) if j else k + 1
        if res: rel += 1
        else: bad += 1
print(f'writeBarrier calls {len(W)}, writeBarrierStore calls {S}' + (f', release stores after {rel}' if arch != 'x86_64' else '') + f', bad {bad}')
