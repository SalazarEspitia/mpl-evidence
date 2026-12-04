#!/usr/bin/env bash
# The checks of the depth-3 extension (DEPTH3-NOTES.md), through runpy.sh. One part per call, so that
# the parts can run side by side; each writes its own table in results/ and the outputs, with the
# traces, in out/py/.
#   ./rund3.sh regress   the 99 published checks again, into results/py-table.regress.txt
#                        (compare with results/py-table.txt; only the times may differ)
#   ./rund3.sh old       the 9 published presets x the 3 variants of the concurrent sweep and A1
#   ./rund3.sh a         d3window d3hb d3thief d3tread x 18 variants
#   ./rund3.sh b         d3deep d3nest d3ccd x 17 variants (all but main-t270)
#   ./rund3.sh big       d3deep d3nest d3ccd x main-t270, stopped at 20 million states (about 9 GB)
# Time and memory: DEPTH3-NOTES.md, "Runs". On the author's machine each part is submitted to the
# machine's queue as one job (1 core; under 16 GB).
set -u
cd "$(dirname "$0")"
old11="base main route route-nokeep route-setafter route-early route-exn route-exnh route-exnr route-noG route-nostop"
new6="route-t270 route-t270-noG route-t1raw route-ccsplit route-noa1 route-ccsplit-noa1"
case "${1:-}" in
  regress) TABLE=results/py-table.regress.txt ./runpy.sh ;;
  old)     TABLE=results/d3-table.old-presets.txt ./runpy.sh "window drift drift2 pinned mixed ccd ccj nest solo" "route-ccsplit route-noa1 route-ccsplit-noa1" ;;
  a)       TABLE=results/d3-table.a.txt ./runpy.sh "d3window d3hb d3thief d3tread" "$old11 main-t270 $new6" ;;
  b)       TABLE=results/d3-table.b.txt ./runpy.sh "d3deep d3nest d3ccd" "$old11 $new6" ;;
  big)     CAP=20000000 TABLE=results/d3-table.big.txt ./runpy.sh "d3deep d3nest d3ccd" "main-t270" ;;
  *)       echo "usage: $0 regress|old|a|b|big" >&2; exit 2 ;;
esac
