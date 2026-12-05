#!/usr/bin/env python3
"""Exhaustive model of the merge of finished concurrent collections (CCs) against the write barrier's push.

upstream issue 281 / upstream PR 292 (fork PR 44). Code lines are at upstream main ad125186b; see README.md for the table of
model steps against code lines.

One thread T (the parent, which is also the left side of each of its pars), up to K children (the right sides,
which may be stolen), CC workers, and optionally an entangled writer E. Every runtime call of T is one atomic
step; the write barrier of a child (or of E) is four steps, so that T's merges can fall between them:

  b0 -> b1   currHH = level head of the old value's chunk; read ccstate != CC_UNREG        assign.c:146-150
  b1 -> b2   read cp->rootList (NULL: return)                             concurrent-collection.c:90-98
  b2 -> b3   read stack->allClosed (TRUE: return)                               concurrent-stack.c:82-83
  b3 -> b0   lock stack->stacks[p].mutex, isClosed?, store, unlock              concurrent-stack.c:51-80

A step b2->b3 or b3->b0 on a root list that CC_freeStack has freed is the use-after-free of issue 281.

Usage: model.py VARIANT [options]
  VARIANT   main  HM_HH_maybeRequestCC merges whatever the depths              hierarchical-heap.c:978
            fix   ... only when the leaf is at the thread's current depth      (787f69564)
  --ent     add the entangled writer E (may write an object of any of T's heaps at any time)
  --gap     split the spawn in two steps (deque push, then setDepth) with a GC_collect allowed between
  --depth D --kids K --ccs N    bounds (defaults 3, 2, 2)
  --reach FILE   write the set of reachable heap configurations (barriers projected away) to FILE
  --continue     do not stop at a use-after-free: count them, let the barrier return, and go on (for --reach)
  --inv          also check, in every reachable state, the invariant the fix rests on (see below)
Exit status 0: no use-after-free in any reachable state; 1: one found (the shortest trace is printed);
3: the invariant fails.

The invariant (--inv): for every child that is pushed or running, every heap it could reach when it was forked
is now at a depth <= its fork depth < T's currentDepth (a CC subheap's depth being that of the heap it hangs off). With the fix every root list is freed by a merge at T's
currentDepth (mergeCompletedCCs' three callers) or is the list of an UNREG heap (promoteChunks :403), so no list
a live child's barrier can hold is freed.
"""
import sys
from collections import deque

U, R, C, D = "U", "R", "C", "D"          # ccstate: UNREG, REG, COLLECTING, DONE
N, O, X, F = "N", "O", "X", "F"          # root list: none (NULL), open, closed, freed


def arg(name, default):
    if name in sys.argv:
        return int(sys.argv[sys.argv.index(name) + 1])
    return default


VARIANT = sys.argv[1]
ENT = "--ent" in sys.argv
GAP = "--gap" in sys.argv
MAXDEPTH = arg("--depth", 3)
MAXKIDS = arg("--kids", 2)
MAXCCS = arg("--ccs", 2)
MAXCCDEPTH = MAXDEPTH
REACH = sys.argv[sys.argv.index("--reach") + 1] if "--reach" in sys.argv else None
CONT = "--continue" in sys.argv
INV = "--inv" in sys.argv

# State (all tuples):
#   heaps[i] = (depth, cc, lst, rep)   rep == i while the heap is a level head, else the heap it was linked into
#   forcc[i], comp[i]                  the subHeapForCC / subHeapCompletedCC chains hanging off heap i
#   chain                              T's heaps, leaf first
#   cur                                T's currentDepth
#   forks                              stack of T's open pars: child ids
#   pend                               --gap only: the child was pushed, setDepth not done yet
#   kids[k] = (st, vis, ph, bh, fd)    st: P pushed, S running (stolen), Z finished, J joined
#                                      fd: T's depth at the fork
#                                      vis: heaps the child could reach when it was forked
#                                      ph, bh: barrier phase 0..3 and the heap whose pack/list it holds
#   ent = (ph, bh)                     the entangled writer's barrier
#   nccs                               CCs registered so far


def init():
    heaps = ((1, U, N, 0),)
    return (heaps, ((),), ((),), (0,), 1, (), False, (), (0, -1), 0)


def find(heaps, i):
    while heaps[i][3] != i:
        i = heaps[i][3]
    return i


class St:
    def __init__(self, s):
        (heaps, forcc, comp, self.chain, self.cur, self.forks, self.pend, kids, self.ent, self.nccs) = s
        self.heaps = [list(h) for h in heaps]
        self.forcc = [list(x) for x in forcc]
        self.comp = [list(x) for x in comp]
        self.kids = [list(k) for k in kids]
        self.chain = list(self.chain)
        self.forks = list(self.forks)

    def freeze(self):
        return (tuple(tuple(h) for h in self.heaps), tuple(tuple(x) for x in self.forcc),
                tuple(tuple(x) for x in self.comp), tuple(self.chain), self.cur, tuple(self.forks), self.pend,
                tuple(tuple(k) for k in self.kids), tuple(self.ent), self.nccs)

    def new_heap(self, depth, cc, lst):
        self.heaps.append([depth, cc, lst, len(self.heaps)])
        self.forcc.append([])
        self.comp.append([])
        return len(self.heaps) - 1

    def free_list(self, i):                       # CC_freeStack, concurrent-collection.c:107-113
        if self.heaps[i][2] in (O, X):
            self.heaps[i][2] = F

    def merge_completed(self, h):                 # mergeCompletedCCs, hierarchical-heap.c:768-852
        done = [s for s in self.forcc[h] if self.heaps[s][1] == D]      # :790 (acquire load of ccstate)
        self.forcc[h] = [s for s in self.forcc[h] if self.heaps[s][1] != D]
        self.comp[h] = done[::-1] + self.comp[h]                         # :802-807
        if not self.forcc[h] and self.comp[h]:                           # :828
            for c in self.comp[h]:
                self.free_list(c)                                        # :844
                self.heaps[c][3] = h                                     # linkInto :845
            self.comp[h] = []                                            # :851

    def extend(self):                             # HM_HH_extend, :616-630: create the current level
        leaf = self.chain[0]
        if self.heaps[leaf][0] < self.cur:
            self.chain.insert(0, self.new_heap(self.cur, U, N))

    def promote(self):                            # HM_HH_promoteChunks, :364-513
        leaf = self.chain[0]
        if self.heaps[leaf][0] < self.cur:        # :370
            return
        if len(self.chain) == 1 or self.heaps[self.chain[1]][0] < self.cur - 1:     # :380-387
            for i in [leaf] + self.forcc[leaf] + self.comp[leaf]:
                self.heaps[i][0] -= 1
            return
        parent = self.chain[1]
        self.merge_completed(leaf)                # :397
        if not self.forcc[leaf]:                  # :400-411
            assert not self.comp[leaf]
            self.free_list(leaf)                  # :403
            self.heaps[leaf][3] = parent
            self.chain.pop(0)
        else:                                     # :413-480: the parent goes into the completed chain
            self.forcc[leaf] = self.forcc[leaf] + self.forcc[parent]
            self.comp[leaf] = [parent] + self.comp[leaf] + self.comp[parent]
            self.forcc[parent] = []
            self.comp[parent] = []
            self.heaps[parent][1] = D             # :470
            self.heaps[leaf][0] -= 1              # :476
            self.chain.pop(1)

    def visible(self):
        v = []
        for h in self.chain:
            v += [h] + self.forcc[h] + self.comp[h]
        return tuple(sorted(v))


def successors(s):
    """Yield (label, state or None, error or None)."""
    st0 = St(s)
    out = []

    def emit(label, st):
        out.append((label, st.freeze(), None))

    leaf = st0.chain[0]
    leafd = st0.heaps[leaf][0]
    cur = st0.cur

    # ---- T ----
    # GC_collect: HM_HH_maybeRequestCC (garbage-collection.c:157), then possibly a chunk at the current level
    for ext in (False, True):
        st = St(s)
        cond = bool(st.forcc[leaf])                                   # hierarchical-heap.c:978
        if VARIANT == "fix":
            cond = cond and leafd == cur                              # 787f69564
        if cond:
            st.merge_completed(leaf)
        if ext:
            st.extend()
        t = st.freeze()
        if t != s:
            emit("T GC_collect%s%s" % (" merge" if cond else "", " extend" if ext else ""), st)

    if not st0.pend:
        # trySpawnGC -> HM_HH_getRoot (ensures the level) -> HM_HH_registerCont, :1166-1262
        if cur <= MAXCCDEPTH and st0.nccs < MAXCCS:
            for policy in (False, True):
                st = St(s)
                st.extend()                                               # getRoot, :1084
                hh = st.chain[0]
                assert st.heaps[hh][0] == st.cur                          # :1187
                if st.heaps[hh][2] == N:
                    st.heaps[hh][2] = O                                   # CC_initStack :1189
                st.merge_completed(hh)                                    # :1191
                if policy:
                    st.heaps[hh][1] = R                                   # :1250
                    if not st.comp[hh]:                                   # splitHeapForCC :734-740
                        st.comp[hh] = [st.new_heap(st.cur, D, N)]
                    new = st.new_heap(st.cur, U, O)                       # :742, CC_initStack :1254
                    st.forcc[new] = [hh] + st.forcc[hh]
                    st.comp[new] = st.comp[hh]
                    st.forcc[hh] = []
                    st.comp[hh] = []
                    st.chain[0] = new
                    st.nccs += 1
                t = st.freeze()
                if t != s:
                    emit("T registerCont%s" % (" (CC registered)" if policy else " (policy: no)"), st)

        # spawn: Scheduler.sml:636-637 (push, then setDepth)
        if cur < MAXDEPTH and len(st0.kids) < MAXKIDS:
            st = St(s)
            st.kids.append(["P", st.visible(), 0, -1, st.cur])
            st.forks.append(len(st.kids) - 1)
            if GAP:
                st.pend = True
                emit("T push right side", st)
            else:
                st.cur += 1
                emit("T spawn", st)

        # join: Scheduler.sml:772-860, thread.c:250-345
        if st0.forks:
            k = st0.forks[-1]
            kst = st0.kids[k][0]
            if kst in ("P", "Z"):
                st = St(s)
                st.kids[k][0] = "J"
                st.forks.pop()
                st.promote()                                              # thread.c:265 / :340
                st.cur -= 1
                emit("T join (%s)" % ("popDiscard" if kst == "P" else "right side finished"), st)
    else:
        st = St(s)
        st.pend = False
        st.cur += 1
        emit("T setDepth", st)

    # ---- CC workers: CC_collectAtRoot, concurrent-collection.c:515-562 ----
    for i, h in enumerate(st0.heaps):
        if h[1] == R:
            st = St(s); st.heaps[i][1] = C; emit("CC claim h%d" % i, st)                 # :507
        elif h[1] == C and h[2] == O:
            st = St(s); st.heaps[i][2] = X; emit("CC close list h%d" % i, st)            # CC_closeStack
        elif h[1] == C and h[2] == X:
            st = St(s); st.heaps[i][1] = D; emit("CC done h%d" % i, st)                  # :559

    # ---- barriers ----
    def barrier(who, ph, bh, targets, setter):
        if ph == 0:
            for o in targets:
                h = find(st0.heaps, o)
                if st0.heaps[h][1] != U:                                  # assign.c:149
                    st = St(s); setter(st, 1, h); emit("%s barrier: ccstate(h%d) != UNREG" % (who, h), st)
        elif ph == 1:                                                     # CC_addToStack
            st = St(s)
            if st0.heaps[bh][2] in (O, X):
                setter(st, 2, bh); emit("%s barrier: read rootList(h%d)" % (who, bh), st)
            else:
                setter(st, 0, -1); emit("%s barrier: rootList(h%d) NULL" % (who, bh), st)
        elif ph == 2:                                                     # CC_stack_push: allClosed
            lst = st0.heaps[bh][2]
            if lst == F:
                out.append(("%s barrier: read allClosed of h%d's FREED list" % (who, bh), None, "use-after-free"))
                if CONT:
                    st = St(s); setter(st, 0, -1); emit("%s barrier: (after the use-after-free)" % who, st)
            else:
                st = St(s)
                if lst == X:
                    setter(st, 0, -1); emit("%s barrier: list(h%d) closed, push refused" % (who, bh), st)
                else:
                    setter(st, 3, bh); emit("%s barrier: list(h%d) open" % (who, bh), st)
        elif ph == 3:                                                     # CC_stack_data_push
            if st0.heaps[bh][2] == F:
                out.append(("%s barrier: lock a bag of h%d's FREED list" % (who, bh), None, "use-after-free"))
                if CONT:
                    st = St(s); setter(st, 0, -1); emit("%s barrier: (after the use-after-free)" % who, st)
            else:
                st = St(s); setter(st, 0, -1); emit("%s barrier: push into h%d done" % (who, bh), st)

    for k, (kst, vis, ph, bh, fd) in enumerate(st0.kids):
        if kst == "P":
            st = St(s); st.kids[k][0] = "S"; emit("R%d stolen" % k, st)
        elif kst == "S":
            def setter(st, p, h, k=k):
                st.kids[k][2] = p; st.kids[k][3] = h
            barrier("R%d" % k, ph, bh, vis, setter)
            if ph == 0:
                st = St(s); st.kids[k][0] = "Z"; emit("R%d finishes" % k, st)
    if ENT:
        ph, bh = st0.ent
        def setter(st, p, h):
            st.ent = [p, h]
        barrier("E", ph, bh, [i for i, h in enumerate(st0.heaps) if h[3] == i], setter)
    return out


def project(s):
    (heaps, forcc, comp, chain, cur, forks, pend, kids, ent, nccs) = s
    return (heaps, forcc, comp, chain, cur, tuple(k[0] for k in kids), nccs)


def invariant(s):
    (heaps, forcc, comp, chain, cur, forks, pend, kids, ent, nccs) = s
    # The depth of a heap here is the depth of the chain heap it hangs off: after a promotion with CCs
    # outstanding the leaf's own CC subheaps keep their old depth field (hierarchical-heap.c:476 lowers only
    # the leaf's), and the model mirrors that.
    owner = {}
    for c in chain:
        owner[c] = heaps[c][0]
        for x in forcc[c] + comp[c]:
            owner[x] = heaps[c][0]
    for (kst, vis, ph, bh, fd) in kids:
        if kst in ("P", "S"):
            if not fd < cur:
                return False
            for v in vis:
                if owner[find(heaps, v)] > fd:
                    return False
    return True


def trace_of(parent, s, last=None):
    trace = [last] if last else []
    x = s
    while parent[x] is not None:
        x, lab = parent[x]
        trace.append(lab)
    return list(reversed(trace))


def main():
    s0 = init()
    parent = {s0: None}
    q = deque([s0])
    ntrans = 0
    nerr = 0
    while q:
        s = q.popleft()
        if INV and not invariant(s):
            tr = trace_of(parent, s)
            print("%s%s%s: the invariant fails after %d steps" % (VARIANT, " --ent" if ENT else "", " --gap" if GAP else "", len(tr)))
            for i, lab in enumerate(tr, 1):
                print("  %2d. %s" % (i, lab))
            return 3
        for label, t, err in successors(s):
            ntrans += 1
            if err and CONT:
                nerr += 1
                continue
            if err:
                trace = [label]
                x = s
                while parent[x] is not None:
                    x, lab = parent[x]
                    trace.append(lab)
                print("%s%s%s: %s after %d steps (%d states explored)"
                      % (VARIANT, " --ent" if ENT else "", " --gap" if GAP else "", err, len(trace), len(parent)))
                for i, lab in enumerate(reversed(trace), 1):
                    print("  %2d. %s" % (i, lab))
                return 1
            if t not in parent:
                parent[t] = (s, label)
                q.append(t)
    print("%s%s%s depth<=%d kids<=%d ccs<=%d: %s; %s%d states, %d transitions"
          % (VARIANT, " --ent" if ENT else "", " --gap" if GAP else "", MAXDEPTH, MAXKIDS, MAXCCS,
             ("%d use-after-free transitions (--continue)" % nerr) if CONT else "no use-after-free",
             "invariant holds in every state; " if INV else "", len(parent), ntrans))
    if REACH:
        with open(REACH, "w") as f:
            for p in sorted(set(repr(project(s)) for s in parent)):
                f.write(p + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
