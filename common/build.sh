#!/usr/bin/env bash
# Build MPL from a name of common/refs.sh, or from a recipe given directly, the way upstream builds it:
#   Linux  upstream's .github/workflows/ci.yml: apt-get install mlton libgmp-dev gcc make, then `make --silent`;
#   macOS  upstream's README: brew install mlton make gmp, then `gmake WITH_GMP_DIR=$(brew --prefix gmp)`.
#
# Usage: common/build.sh NAME|RECIPE [OUTDIR]
#   NAME     a name defined in common/refs.sh (main, base, f5-dc5d, ...), or one the caller defined with ev_def
#   RECIPE   "SOURCE:COMMIT [+ SOURCE:COMMIT ...]" given directly (no tree to check; the result's is printed)
#   OUTDIR   where the build goes (default: EV_BUILDS/PLATFORM/TREE, PLATFORM as darwin-arm64 or
#            linux-x86_64, TREE the result's tree)
# Prints the build's folder on stdout; OUTDIR/bin/mpl is the compiler, and the folder can be moved. Everything
# else goes to stderr. The make output goes to OUTDIR.build.log.
#
# What it does:
#   1. A finished build of the same tree already in OUTDIR: nothing (no fetch).
#   2. Fetch the recipe's commits into a bare cache repository (EV_BUILDS/git) by hash: up from MPLLang/mpl,
#      fork from SalazarEspitia/mpl. One commit alone is fetched at depth 1; a merge deeper, until the merge
#      bases are there. Each commit gets a ref (refs/ev/COMMIT), so nothing fetched is ever unreachable. The
#      cache is shallow, and git's automatic maintenance (which `git fetch` starts in the background) rewrites
#      a shallow repository's `shallow` file: a fetch running meanwhile then dies with "shallow file has changed
#      since we read it". So build.sh turns automatic maintenance off in the cache, fetches and merges under a
#      lock (EV_BUILDS/git.lock: one build.sh at a time in one cache), and tries a fetch that meets the error
#      (from a maintenance an older build.sh started) again, up to three times.
#   3. Merge the REFs onto BASE in order (git merge-tree, no commit made), and check the result's tree against
#      the one recorded in refs.sh. A mismatch stops the build.
#   4. If a finished build on this platform has a compiler made from the same `mlton/` tree (its .mlton-tree),
#      start from a copy of it and rebuild only the runtime and the basis library (a few minutes), as
#      repro/build-variant.sh does on the owner's machine; otherwise a full make (5-10 minutes, needs MLton).
#   5. Install: bin/ and lib/ as `make` leaves them in build/, plus src/regression and src/examples (the tests
#      of that tree, for regsuite.sh and examples.sh), and the record: .tree, .commit (BASE), .recipe,
#      .mlton-tree, .complete and ev-build.txt.
#
# Settings:
#   EV_BUILDS          where builds and the cache repository go (default: .builds/ at the top of the repo)
#   EV_REUSE           more places to look for a compiler to reuse: build folders, colon-separated, globs
#                      allowed (e.g. "$HOME/Claude/mpl-gc/variants/*/build"); no spaces in the paths
#   NO_REUSE=1         always a full make
#   EV_GIT_ALTERNATES  local clones (or their objects folders), colon-separated, whose objects the cache
#                      repository may read, so that nothing is fetched that is already on the machine
#   EV_FETCH_DEPTH     the first depth for a merge's commits (default 100; then 1000, then the whole history)
#   JOBS               make -j for a full make (default: none, as upstream) and for the runtime (default 4)
#   GMP                GMP's prefix on macOS (default: brew --prefix gmp)
#   KEEP_SRC=1         keep the source tree (OUTDIR.src, a worktree of the cache repository)
#   EV_BUILT_ONLY=1    only find a finished build, never make one: CI's folder and suite jobs, which get their
#                      builds from the build jobs and have no MLton (nor, on macOS, GNU make) to build with
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
. "$HERE/lib.sh"

say() { echo "build.sh: $*" >&2; }
die() { echo "build.sh: $1" >&2; exit "${2:-1}"; }

SPEC=${1:?usage: common/build.sh NAME|RECIPE [OUTDIR]}
OUT=${2:-}
RECIPE=$(ref_recipe "$SPEC")
if [ -n "$RECIPE" ]; then NAME=$SPEC; WANT=$(ref_tree "$SPEC"); LABEL=$(ref_label "$SPEC")
else NAME=""; RECIPE=$SPEC; WANT=-; LABEL=""
fi
PARTS=$(ev_parts "$RECIPE") \
  || die "\"$SPEC\" is not a name in common/refs.sh, nor a recipe (SOURCE:COMMIT [+ SOURCE:COMMIT ...], SOURCE up or fork, 40-digit commits)" 2
NPARTS=$(echo "$PARTS" | grep -c .)
BASE=$(echo "$PARTS" | awk 'NR == 1 { print $2 }')
[ -n "$WANT" ] || WANT=-
PLAT=$(ev_plat)
BDIR=$EV_BUILDS/$PLAT
case $OUT in "") ;; /*) ;; *) OUT=$(pwd)/$OUT ;; esac

# A finished build in OUT: of tree TREE (recorded in .tree), or, for a build made by the pack's build.sh (no
# .tree), of commit COMMIT.
built() {
  local o=$1 t=$2
  [ -x "$o/bin/mpl" ] || return 1
  if [ -e "$o/.tree" ]; then [ -e "$o/.complete" ] && { [ "$t" = - ] || [ "$(cat "$o/.tree")" = "$t" ]; }
  else [ "$NPARTS" = 1 ] && [ "$(cat "$o/.commit" 2>/dev/null)" = "$BASE" ]; fi
}
[ -n "$OUT" ] || [ "$WANT" = - ] || OUT=$BDIR/$WANT
if [ -n "$OUT" ] && built "$OUT" "$WANT"; then
  say "${NAME:-$RECIPE} is already built in $OUT"
  echo "$OUT"; exit 0
fi
if [ "${EV_BUILT_ONLY:-}" = 1 ]; then
  m="${NAME:-$RECIPE} (tree ${WANT:0:9}) is not among this job's builds: its build job failed or was cancelled (a job that never got a runner is cancelled)"
  [ "${GITHUB_ACTIONS:-}" = true ] && echo "::error::$m"
  die "$m; EV_BUILT_ONLY=1, so not building it here" 3
fi

# ---- 2. the commits, in the cache repository
G=$EV_BUILDS/git
mkdir -p "$EV_BUILDS"
# no automatic maintenance in the cache: on every command (-c wins over any configuration) and in its config
gitc() { git -c maintenance.auto=false -c gc.auto=0 -C "$G" "$@"; }

# one build.sh at a time fetches into and merges in the cache (released when the merge is done, or at exit)
GLOCK=$G.lock
glock_release() { [ "$(cat "$GLOCK/pid" 2>/dev/null)" = $$ ] && rm -rf "$GLOCK"; return 0; }
trap glock_release EXIT
until mkdir "$GLOCK" 2>/dev/null; do
  p=$(cat "$GLOCK/pid" 2>/dev/null || true)
  if [ -n "$p" ] && kill -0 "$p" 2>/dev/null; then say "waiting for process $p, which is fetching into $G"; sleep 5
  elif [ -z "$p" ] && [ -n "$(find "$GLOCK" -maxdepth 0 -mmin -1 2>/dev/null)" ]; then sleep 1   # its pid comes next
  else rm -rf "$GLOCK"; fi
done
echo $$ > "$GLOCK/pid"

[ -d "$G/objects" ] || git init -q --bare "$G"
gitc config maintenance.auto false
gitc config gc.auto 0
: > "$G/objects/info/alternates"
if [ -n "${EV_GIT_ALTERNATES:-}" ]; then
  for a in $(echo "$EV_GIT_ALTERNATES" | tr ':' ' '); do
    if [ -d "$a/.git/objects" ]; then echo "$(cd "$a/.git/objects" && pwd)" >> "$G/objects/info/alternates"
    elif [ -d "$a/objects" ]; then echo "$(cd "$a/objects" && pwd)" >> "$G/objects/info/alternates"
    else say "EV_GIT_ALTERNATES: no git objects in $a; ignored"; fi
  done
fi
have() { gitc cat-file -e "$1^{commit}" 2>/dev/null; }

fetch() {  # fetch DEPTH [all]: every part not there yet (all of them when DEPTH deepens an earlier fetch)
  local depth=$1 all=${2:-} s c u ok msg line try
  line=0
  while :; do
    line=$((line + 1))
    s=$(echo "$PARTS" | awk -v n="$line" 'NR == n { print $1 }'); c=$(echo "$PARTS" | awk -v n="$line" 'NR == n { print $2 }')
    [ -n "$c" ] || break
    [ -n "$all" ] || ! have "$c" || continue
    ok=0
    for u in $( [ "$s" = any ] && echo up fork || echo "$s" ); do
      say "fetching ${c:0:12} from $(ev_source_url "$u") (depth $([ "$depth" = 2147483647 ] && echo all || echo "$depth"))"
      for try in 1 2 3 4; do
        if msg=$(gitc fetch -q --no-tags --depth="$depth" "$(ev_source_url "$u")" "+$c:refs/ev/$c" 2>&1) && have "$c"; then ok=1; break; fi
        case $msg in *"shallow file has changed"*) ;; *) break ;; esac
        [ "$try" = 4 ] && break
        say "  the cache's shallow file changed during the fetch (a maintenance started earlier?); again in 5 s"
        sleep 5
      done
      [ "$ok" = 1 ] && break
      [ -z "$msg" ] || echo "$msg" | sed 's/^/  /' >&2
    done
    [ "$ok" = 1 ] || { say "could not fetch $c"; return 1; }
  done
  return 0
}
# merge bases for every step: 0 if each step has one, 1 if one is missing (history not deep enough)
bases_ok() {
  local i c prev="" mb
  i=0
  for c in $(echo "$PARTS" | awk '{ print $2 }'); do
    i=$((i + 1))
    if [ "$i" -gt 1 ]; then
      # shellcheck disable=SC2086
      mb=$(gitc merge-base --all "$c" $prev 2>/dev/null) || mb=""
      [ -n "$mb" ] || return 1
    fi
    prev="$prev $c"
  done
  return 0
}
if [ "$NPARTS" = 1 ]; then
  have "$BASE" || fetch 1 || die "fetch failed"
else
  gv=$(git --version | awk '{ print $3 }')
  printf '%s\n%s\n' 2.40 "$gv" | sort -t. -k1,1n -k2,2n -c 2>/dev/null \
    || die "merging needs git 2.40 or later (git merge-tree --merge-base); this is $gv" 2
  fetch "${EV_FETCH_DEPTH:-100}" || die "fetch failed"
  for d in 1000 2147483647; do
    bases_ok && break
    [ "$(gitc rev-parse --is-shallow-repository)" = true ] || break
    say "a merge base is beyond the fetched history: deepening to $([ $d = 2147483647 ] && echo 'the whole history' || echo "depth $d")"
    fetch "$d" all || die "fetch failed"
  done
  bases_ok || die "no merge base for a step of the recipe: $RECIPE"
fi

# ---- 3. the result's tree
merged_tree() {
  local i=0 c prev="" t out rc mb nmb
  for c in $(echo "$PARTS" | awk '{ print $2 }'); do
    i=$((i + 1))
    if [ "$i" = 1 ]; then t=$(gitc rev-parse "$c^{tree}"); prev=$c; continue; fi
    set +e
    if [ "$i" = 2 ]; then out=$(gitc merge-tree --write-tree --no-messages "$prev" "$c"); rc=$?
    else
      # shellcheck disable=SC2086
      mb=$(gitc merge-base --all "$c" $prev); nmb=$(echo "$mb" | grep -c .)
      [ "$nmb" = 1 ] || { set -e; say "step $i of the recipe has $nmb merge bases (a criss-cross merge), which build.sh can't merge without a commit"; return 1; }
      out=$(gitc merge-tree --write-tree --no-messages --merge-base="$mb" "$t" "$c"); rc=$?
    fi
    set -e
    if [ "$rc" != 0 ]; then
      say "merging ${c:0:12} (step $i of the recipe) conflicts:"
      echo "$out" | sed 1d | sed 's/^/  /' | head -20 >&2
      return 1
    fi
    t=$(echo "$out" | head -1)
    prev="$prev $c"
  done
  echo "$t"
}
TREE=$(merged_tree) || die "the recipe does not merge: $RECIPE"
if [ "$WANT" != - ] && [ "$TREE" != "$WANT" ] && [ "$NPARTS" -gt 1 ] && [ "$(gitc rev-parse --is-shallow-repository)" = true ]; then
  say "tree $TREE is not the recorded $WANT; fetching the whole history and merging again"
  fetch 2147483647 all || die "fetch failed"
  TREE=$(merged_tree) || die "the recipe does not merge: $RECIPE"
fi
if [ "$WANT" != - ] && [ "$TREE" != "$WANT" ]; then
  die "the recipe of ${NAME:-$SPEC} gives tree $TREE, but refs.sh records $WANT; check the recipe (or, if it changed on purpose, record the new tree)"
fi
if [ "$WANT" = - ]; then
  say "the result's tree is $TREE; record it in refs.sh: ev_def ${NAME:-NAME} $TREE \"$RECIPE\""
  [ -n "$OUT" ] || OUT=$BDIR/$TREE
  if built "$OUT" "$TREE"; then say "already built in $OUT"; echo "$OUT"; exit 0; fi
fi
say "${NAME:-recipe} = $RECIPE: tree $TREE"
glock_release   # the commits are in the cache and the tree is known; the worktree below takes git's own lock

# one builder per folder
mkdir -p "$(dirname "$OUT")"
until mkdir "$OUT.building" 2>/dev/null; do
  p=$(cat "$OUT.building/pid" 2>/dev/null || true)
  if [ -n "$p" ] && kill -0 "$p" 2>/dev/null; then say "waiting for process $p, which is building $OUT"; sleep 10
  else rm -rf "$OUT.building"; fi
done
echo $$ > "$OUT.building/pid"
SRC=$OUT.src
cleanup() {
  if [ -z "${KEEP_SRC:-}" ] && [ -d "$SRC" ]; then gitc worktree remove --force "$SRC" 2>/dev/null || rm -rf "$SRC"; fi
  gitc worktree prune 2>/dev/null || true
  rm -rf "$OUT.building" "$OUT.tmp"
  glock_release
}
trap cleanup EXIT
if built "$OUT" "$TREE"; then say "built meanwhile in $OUT"; echo "$OUT"; exit 0; fi

# ---- the source tree: BASE checked out, then the merged tree read over it (the version string says "-dirty")
rm -rf "$SRC"; gitc worktree prune
gitc worktree add -q --detach --no-checkout "$SRC" "$BASE"
git -C "$SRC" read-tree -u --reset "$TREE"
[ "$(git -C "$SRC" write-tree)" = "$TREE" ] || die "the source tree in $SRC is not $TREE"

# ---- 4. reuse a compiler, or a full make
MT=$(gitc rev-parse "$TREE:mlton")
MAKE=make
MAKEVARS=()
if [ "$(uname -s)" = Darwin ]; then
  command -v gmake >/dev/null || die "GNU make (gmake) not found: brew install mlton make gmp" 2
  MAKE=gmake
  MAKEVARS=("WITH_GMP_DIR=${GMP:-$(brew --prefix gmp)}")
fi
FROM=""
if [ -z "${NO_REUSE:-}" ]; then
  # shellcheck disable=SC2086
  for d in "$BDIR"/* $(echo "${EV_REUSE:-}" | tr ':' ' '); do
    d=${d%/}
    [ "$d" != "$OUT" ] && [ -x "$d/bin/mpl" ] && [ -e "$d/.complete" ] || continue
    [ "$(cat "$d/.mlton-tree" 2>/dev/null)" = "$MT" ] || continue
    [ "$(cat "$d/lib/mlton/targets/self/os" 2>/dev/null)" = "$(ev_mlton_os)" ] || continue
    [ "$(cat "$d/lib/mlton/targets/self/arch" 2>/dev/null)" = "$(ev_mlton_arch)" ] || continue
    FROM=$d; break
  done
fi
LOG=$OUT.build.log
t0=$(date +%s)
# The runtime's dependency files (`cc -MM -MG`) are made while its gdtoa.tgz is unpacked and patched. In a
# parallel make the two can overlap: a dependency file made between the unpacking and the patch that makes gdtoa
# include its headers as "gdtoa/..." names a bare `arith.h`, and the make stops with "No rule to make target
# 'arith.h'" (seen once on CI). So a serial make in runtime/ makes the dependency files (and gdtoa) first; it
# builds nothing else. If that target is missing in some tree, the main make goes on as before.
: > "$LOG"
(cd "$SRC/runtime" && "$MAKE" ${MAKEVARS[@]+"${MAKEVARS[@]}"} gdtoa/README) >> "$LOG" 2>&1 \
  || say "the serial make of runtime/'s dependency files failed; going on with the parallel make (log: $LOG)"
if [ -n "$FROM" ]; then
  say "reusing the compiler of $FROM (the same mlton/ tree, ${MT:0:12}); rebuilding the runtime and the basis library (log: $LOG)"
  mkdir -p "$SRC/build"
  cp -R "$FROM/." "$SRC/build/"
  rm -rf "$SRC/build/src" "$SRC/build/.tree" "$SRC/build/.commit" "$SRC/build/.recipe" "$SRC/build/.complete" "$SRC/build/ev-build.txt"
  if ! { (cd "$SRC" && "$MAKE" -j"${JOBS:-4}" ${MAKEVARS[@]+"${MAKEVARS[@]}"} runtime && "$MAKE" basis-no-check) >> "$LOG" 2>&1; }; then
    tail -40 "$LOG" >&2; die "the runtime or basis build failed; the end of $LOG is above"
  fi
  MADE="reused $FROM"
else
  command -v mlton >/dev/null \
    || die "mlton not found, and no build with the same compiler to start from (Linux: apt-get install mlton libgmp-dev gcc make; macOS: brew install mlton make gmp)" 2
  say "full make (no build with compiler tree ${MT:0:12} to start from; log: $LOG)"
  if ! { (cd "$SRC" && "$MAKE" --silent ${JOBS:+-j"$JOBS"} ${MAKEVARS[@]+"${MAKEVARS[@]}"}) >> "$LOG" 2>&1; }; then
    tail -40 "$LOG" >&2; die "the build failed; the end of $LOG is above"
  fi
  MADE=fresh
fi
[ -x "$SRC/build/bin/mpl" ] || die "no build/bin/mpl after make"

# ---- 5. install
rm -rf "$OUT.tmp"; mkdir -p "$OUT.tmp/src"
cp -R "$SRC/build/." "$OUT.tmp/"
for t in regression examples; do [ -d "$SRC/$t" ] && cp -R "$SRC/$t" "$OUT.tmp/src/"; done
echo "$TREE" > "$OUT.tmp/.tree"
echo "$BASE" > "$OUT.tmp/.commit"
echo "$RECIPE" > "$OUT.tmp/.recipe"
echo "$MT" > "$OUT.tmp/.mlton-tree"
secs=$(( $(date +%s) - t0 ))
{
  echo "name: ${NAME:--}"
  echo "label: ${LABEL:--}"
  echo "recipe: $RECIPE"
  echo "tree: $TREE"
  echo "base: $BASE"
  echo "compiler (mlton/ tree): $MT"
  echo "made: $MADE"
  echo "platform: $PLAT ($(uname -srm))"
  echo "date: $(date -u '+%Y-%m-%d %H:%M UTC'), $secs s"
  echo "make: $MAKE ${MAKEVARS[*]:-}"
  command -v mlton >/dev/null && echo "host mlton: $(mlton 2>&1 | head -1)"
} > "$OUT.tmp/ev-build.txt"
echo "$( [ "$MADE" = fresh ] && echo fresh || echo reused ) $(date '+%Y-%m-%d %H:%M') from ${FROM:-full make}" > "$OUT.tmp/.complete"
rm -rf "$OUT"
mv "$OUT.tmp" "$OUT"
say "built ${NAME:-$RECIPE} in $secs s ($([ "$MADE" = fresh ] && echo 'full make' || echo 'compiler reused')): $OUT/bin/mpl"
echo "$OUT"
