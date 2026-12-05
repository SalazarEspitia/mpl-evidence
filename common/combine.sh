#!/usr/bin/env bash
# Put the platforms side by side: one table per folder, one column per platform.
# Usage: common/combine.sh DIR [OUT.md]
#   DIR  holds results tables anywhere below it: each platform's FOLDER/out/results.tsv (a run.sh's own), the
#        CI's downloaded artifacts, or a results branch's FOLDER/PLATFORM.results.tsv (./ev collect). Prints the
#        tables, writes OUT.md (default DIR/combined.md), and appends to $GITHUB_STEP_SUMMARY on CI.
# The folders come from the tables themselves (their first column), each titled from its manifest.sh. A cell is
# the result, the median time when there is one, and, where the manifest has expectations for that row,
# "matches" or "does not match".
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(dirname "$HERE")
DIR=${1:?usage: common/combine.sh DIR [OUT.md]}
OUT=${2:-$DIR/combined.md}
title() {
  local t=""
  local m=$ROOT/findings/$1/manifest.sh
  [ -r "$ROOT/tmp/$1/manifest.sh" ] && m=$ROOT/tmp/$1/manifest.sh
  [ -r "$m" ] && t=$( (EXPECT() { :; }; . "$m"; echo "${TITLE:-}") 2>/dev/null )
  echo "${t:-$1}"
}
ALL=$(mktemp)
find "$DIR" \( -name results.tsv -o -name '*.results.tsv' \) -print0 | xargs -0 cat > "$ALL" 2>/dev/null
FOLDERS=$(awk -F'\t' 'NF >= 6 && !($1 in s) { s[$1] = 1; print $1 }' "$ALL" | sort)
{
  echo "## Results by platform"
  echo
  if [ ! -s "$ALL" ]; then echo "No results found under $DIR."; fi
  for f in $FOLDERS; do
    echo "### $(title "$f")"
    echo
    awk -F'\t' -v f="$f" '
      $1 == f {
        if (!($2 in seenr)) { seenr[$2] = 1; rows[++nr] = $2 }
        if (!($3 in seenp)) { seenp[$3] = 1; plats[++np] = $3 }
        m = ""
        if (NF >= 7 && $7 != "-" && $7 != "") m = ($7 == "yes" ? "; matches" : ($7 == "not run" ? "" : "; does not match"))
        cell[$2, $3] = $4 ($5 != "-" && $5 != "" ? "; median " $5 : "") m
        if ($6 != "") expct[$2] = $6
      }
      END {
        # platforms in a fixed order: Linux x86-64, Linux Arm, macOS, then any other
        n = 0
        split("linux-x86_64 linux-aarch64 darwin-arm64", pref, " ")
        for (i = 1; i <= 3; i++) if (pref[i] in seenp) { ord[++n] = pref[i]; done[pref[i]] = 1 }
        for (i = 1; i <= np; i++) if (!(plats[i] in done)) ord[++n] = plats[i]
        printf "| Run |"; for (i = 1; i <= n; i++) printf " `%s` |", ord[i]; print " Expected |"
        printf "|---|"; for (i = 1; i <= n; i++) printf "---|"; print "---|"
        for (r = 1; r <= nr; r++) {
          printf "| %s |", rows[r]
          for (i = 1; i <= n; i++) printf " %s |", ((rows[r], ord[i]) in cell ? cell[rows[r], ord[i]] : "-")
          printf " %s |\n", expct[rows[r]]
        }
        print ""
      }' "$ALL"
  done
  echo "A \"-\" means that platform did not run that row (the processor counts follow the machine's cores) or its job failed."
} > "$OUT"
rm -f "$ALL"
cat "$OUT"
if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then cat "$OUT" >> "$GITHUB_STEP_SUMMARY"; fi
