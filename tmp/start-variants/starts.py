"""starts.py N LIMIT RUNS_TSV WANT (ROW BINARY PROCS)...: start each binary N times, in turn. A run over LIMIT seconds is a hang: for the first
few of each row, every thread's stack and the start-up count and flag are printed (gdb), then the run is killed. One line per run in RUNS_TSV."""
import subprocess, sys, time

n, limit, tsv, want = int(sys.argv[1]), float(sys.argv[2]), sys.argv[3], sys.argv[4]
rows = [sys.argv[i:i + 3] for i in range(5, len(sys.argv), 3)]
TRACES, MAXHANGS = 1, 25
hangs = {r[0]: 0 for r in rows}


def trace(pid, row):
    cmds = ["set pagination off", "info threads", "thread apply all bt 12",
            "x/dw &Proc_initializedCount", "x/dw &Proc_beginInit"]
    if sys.platform == "darwin":
        o = subprocess.run(["sudo", "sample", str(pid), "1"], capture_output=True, text=True)
        print("=== hang: %s\n%s\n=== end" % (row, o.stdout[:3000] + o.stderr[-300:]), file=sys.stderr, flush=True)
        return
    a = ["sudo", "gdb", "-q", "-batch", "-p", str(pid)]
    for c in cmds:
        a += ["-ex", c]
    try:
        o = subprocess.run(a, capture_output=True, text=True, timeout=60)
        text = o.stdout + o.stderr[-500:]
    except Exception as e:
        text = "no trace: %r" % (e,)
    print("=== hang: %s\n%s\n=== end" % (row, text), file=sys.stderr, flush=True)


with open(tsv, "a") as out:
    for i in range(n):
        for row, binary, procs in rows:
            if hangs[row] >= MAXHANGS:
                continue
            t = time.time()
            p = subprocess.Popen([binary, "@mpl", "procs", procs, "--"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            detail = ""
            try:
                o, _ = p.communicate(timeout=limit)
                if p.returncode == 0 and o.decode(errors="replace").strip() == want:
                    res = "right"
                else:
                    res, detail = "crashed", "exit %d %s" % (p.returncode, o.decode(errors="replace")[-80:].replace("\n", " ").replace("\t", " "))
            except subprocess.TimeoutExpired:
                hangs[row] += 1
                res, detail = "hung", "killed at %g s" % limit
                if hangs[row] <= TRACES:
                    trace(p.pid, row)
                p.kill()
                p.communicate()
            out.write("%s\t%s\t%d\t%s\t0\t%s\n" % (row, res, (time.time() - t) * 1000, detail, p.returncode))
    for row in hangs:
        print("%s: %d hangs" % (row, hangs[row]), file=sys.stderr)
