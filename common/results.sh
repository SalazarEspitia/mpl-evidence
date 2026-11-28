#!/usr/bin/env bash
# The results branch: what CI's runs gave, kept in git so that it outlives CI's 90-day logs. It holds
#   TOPIC/PLATFORM.md            a folder's table on a platform (./ev collect), with .results.tsv, .runs.tsv,
#                                .verdict.txt and .run.txt beside it; or a page of its own (suite-type-check/)
#   watch.md, watch.tsv          the weekly watch of upstream main's head (./ev watch)
#   README.md                    the index of the above, written by ./ev index --results at each commit
# and starts no workflow (the callers run on pushes to main only).
#
# Usage: common/results.sh commit STAGE [MESSAGE]
#   STAGE is a folder in the branch's shape. One commit puts each of its files at the same path on the branch
#   (replacing what was there; every other file stays), writes README.md again, and moves the branch. Nothing is
#   committed when nothing changed. The working tree, the index and HEAD of this repository are not touched:
#   the commit is made from a temporary folder with a temporary index.
#        common/results.sh show [PATH]
#   print the branch's file PATH (default README.md), as the last commit left it.
#
# Settings:
#   EV_RESULTS_BRANCH   the branch (default results)
#   EV_RESULTS_REMOTE   unset: the local branch refs/heads/BRANCH, made without a parent the first time (for a
#                       scratch run: EV_RESULTS_BRANCH=scratch-results). A remote's name (CI: origin): the
#                       remote branch is fetched, the commit made on its tip and pushed; when the push is
#                       refused because another job pushed first, fetched and made again, up to
#                       EV_RESULTS_TRIES (5) times. On GitHub Actions the push uses the GITHUB_TOKEN that
#                       actions/checkout keeps in the repository's config, and the job needs contents: write.
# The commit's author and committer come from git's configuration (user.name, user.email); CI sets the bot's.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(dirname "$HERE")
BR=${EV_RESULTS_BRANCH:-results}
REMOTE=${EV_RESULTS_REMOTE:-}
TRIES=${EV_RESULTS_TRIES:-5}
say() { echo "results.sh: $*" >&2; }
g() { git -C "$ROOT" "$@"; }
GITDIR=$(cd "$ROOT" && cd "$(git rev-parse --git-dir)" && pwd) || { say "$ROOT is not a git repository"; exit 2; }
git check-ref-format "refs/heads/$BR" || { say "\"$BR\" is not a branch name"; exit 2; }

# tip: the commit to build on (empty for a new branch); exit status 1 if it can't be told
tip() {
  local rc
  if [ -z "$REMOTE" ]; then g rev-parse -q --verify "refs/heads/$BR^{commit}" || true; return 0; fi
  g ls-remote --exit-code --heads "$REMOTE" "refs/heads/$BR" >/dev/null 2>&1; rc=$?
  case $rc in
    0) g fetch -q --no-tags --depth=1 "$REMOTE" "+refs/heads/$BR:refs/remotes/$REMOTE/$BR" || return 1
       g rev-parse "refs/remotes/$REMOTE/$BR" ;;
    2) ;;   # no such branch yet
    *) say "can't reach $REMOTE"; return 1 ;;
  esac
}

# make STAGE PARENT MESSAGE: print the new commit, or nothing when the tree is the parent's
make_commit() {
  local stage=$1 parent=$2 msg=$3 work tree ptree
  work=$(mktemp -d)
  if [ -n "$parent" ]; then g archive "$parent" | tar -x -C "$work" || { rm -rf "$work"; return 1; }; fi
  (cd "$stage" && tar -cf - .) | tar -x -C "$work" || { rm -rf "$work"; return 1; }
  "$ROOT/ev" index --results "$work" > "$work/README.md" || { rm -rf "$work"; return 1; }
  # a fresh index of the folder as it is; no ignore rules of this machine apply
  rm -f "$work.index"
  ( cd "$work" && GIT_INDEX_FILE=$work.index git --git-dir="$GITDIR" --work-tree="$work" \
      -c core.excludesFile=/dev/null add -A . ) || { rm -rf "$work" "$work.index"; return 1; }
  tree=$(GIT_INDEX_FILE=$work.index git --git-dir="$GITDIR" write-tree) || { rm -rf "$work" "$work.index"; return 1; }
  rm -rf "$work" "$work.index"
  if [ -n "$parent" ]; then
    ptree=$(g rev-parse "$parent^{tree}")
    [ "$tree" = "$ptree" ] && return 0
    g commit-tree "$tree" -p "$parent" -m "$msg"
  else
    g commit-tree "$tree" -m "$msg"
  fi
}

cmd_commit() {
  local stage=${1:?usage: common/results.sh commit STAGE [MESSAGE]} msg=${2:-} i parent new
  [ -d "$stage" ] || { say "no folder $stage"; return 2; }
  stage=$(cd "$stage" && pwd)
  [ -n "$(ls -A "$stage")" ] || { say "$stage is empty: nothing to commit"; return 0; }
  [ -e "$stage/README.md" ] && { say "$stage/README.md: the branch's README.md is written by ./ev index --results"; return 2; }
  if [ -z "$msg" ]; then
    msg="results: $(cd "$stage" && find . -type f | sed 's|^\./||' | sed -E 's/\.(md|results\.tsv|runs\.tsv|verdict\.txt|run\.txt|tsv)$//' \
      | sort -u | head -12 | tr '\n' ' ' | sed 's/ $//; s/ /, /g')"
  fi
  msg="$msg

From ${GITHUB_SHA:-$(g rev-parse HEAD 2>/dev/null || echo 'an unknown commit')}$( [ -n "${GITHUB_RUN_ID:-}" ] && echo ", CI run ${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY:-}/actions/runs/$GITHUB_RUN_ID")."
  for i in $(seq 1 "$TRIES"); do
    parent=$(tip) || return 1
    new=$(make_commit "$stage" "$parent" "$msg") || { say "couldn't make the commit"; return 1; }
    if [ -z "$new" ]; then say "nothing changed on $BR"; return 0; fi
    if [ -z "$REMOTE" ]; then
      g update-ref -m "results.sh commit" "refs/heads/$BR" "$new" "$parent" || { say "couldn't move $BR"; return 1; }
      say "$BR is now $(g rev-parse --short "$new") (local branch)"; return 0
    fi
    if g push -q "$REMOTE" "$new:refs/heads/$BR" 2>"$GITDIR/results-push.err"; then
      rm -f "$GITDIR/results-push.err"
      say "$BR on $REMOTE is now $(g rev-parse --short "$new")"; return 0
    fi
    say "push refused (try $i of $TRIES): $(tail -2 "$GITDIR/results-push.err" | tr '\n' ' ')"
    sleep $(( (RANDOM % 8) + 2 * i ))
  done
  say "gave up after $TRIES tries"; return 1
}

cmd_show() {
  local p=${1:-README.md} t
  t=$(tip) || return 1
  [ -n "$t" ] || { say "no branch $BR${REMOTE:+ on $REMOTE}"; return 1; }
  g show "$t:$p"
}

case ${1:-} in
  commit) shift; cmd_commit "$@" ;;
  show) shift; cmd_show "$@" ;;
  *) sed -n '9,16p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2 ;;
esac
