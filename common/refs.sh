# The MPL builds the folders use, by name. Sourced by build.sh and lib.sh (bash 3.2 or later).
#
# A build is a recipe, "BASE [+ REF ...]". Each part is SOURCE:COMMIT, with the full 40-digit commit, and the
# REFs are merged onto BASE in order when the build is made. A recipe with no "+" is that commit alone. SOURCE
# says where the commit is fetched from:
#   up    MPLLang/mpl, for commits that are upstream (merged PRs, upstream main);
#   fork  SalazarEspitia/mpl, for fork branches.
# TREE is the git tree of the result. build.sh checks it after the merge, so a recipe can't drift, and keys
# its cache on it, so a build is found again without fetching anything.
#
#   ev_def NAME TREE "RECIPE" ["LABEL"]  define (or redefine: the last one counts) a build. LABEL says what it
#                                     is, for people: the branch names, a PR. A folder's run.sh can define its
#                                     own builds the same way after sourcing lib.sh. TREE may be "-" while a
#                                     recipe is new: build.sh then prints the tree to record.
#   ref_tree NAME, ref_recipe NAME, ref_label NAME
#   ref_names                         every defined name, in order
#   ref_commit NAME                   the commit of a one-commit recipe (empty for a merge); ref_branch NAME is
#                                     its LABEL. Both are kept for the pack's workflow.
#   ev_parts RECIPE                   one "SOURCE COMMIT" line per part; exit status 1 if RECIPE is malformed
#   ev_source_url SOURCE              the repository URL of up or fork
#
# Settings: MPL_UP_REPO and MPL_FORK_REPO (the two repositories' URLs; MPL_REPO, the pack's setting, still sets
# the fork's).

EV_SRC_UP=${MPL_UP_REPO:-https://github.com/MPLLang/mpl}
EV_SRC_FORK=${MPL_FORK_REPO:-${MPL_REPO:-https://github.com/SalazarEspitia/mpl}}
EV_REPO=$EV_SRC_FORK   # the pack's name for it
EV_REFS=""
EV_TAB=$(printf '\t')

ev_def() {
  [ $# -ge 3 ] || { echo "ev_def: usage: ev_def NAME TREE \"RECIPE\" [\"LABEL\"]" >&2; return 2; }
  EV_REFS="$EV_REFS$1$EV_TAB$2$EV_TAB$3$EV_TAB${4:-}
"
}
ev__field() { printf '%s' "$EV_REFS" | awk -F'\t' -v n="$1" -v f="$2" '$1 == n { v = $f } END { if (v != "") print v }'; }
ref_tree() { ev__field "$1" 2; }
ref_recipe() { ev__field "$1" 3; }
ref_label() { ev__field "$1" 4; }
ref_branch() { ref_label "$1"; }
ref_names() { printf '%s' "$EV_REFS" | awk -F'\t' '$1 != "" && !($1 in s) { s[$1] = 1; print $1 }'; }
ref_commit() {
  local r; r=$(ref_recipe "$1")
  case $r in *+*|"") return 0 ;; esac
  echo "${r#*:}"
}

ev_parts() {
  echo "$1" | tr '+' '\n' | awk '
    { gsub(/^[ \t]+|[ \t]+$/, "") }
    $0 == "" { bad = 1; next }
    {
      n = split($0, a, ":")
      if (n == 1) { s = "any"; c = a[1] } else if (n == 2) { s = a[1]; c = a[2] } else { bad = 1; next }
      if ((s != "up" && s != "fork" && s != "any") || c !~ /^[0-9a-f]+$/ || length(c) != 40) { bad = 1; next }
      print s, c
    }
    END { exit bad }'
}
ev_source_url() {
  case $1 in
    up) echo "$EV_SRC_UP" ;;
    fork) echo "$EV_SRC_FORK" ;;
    *) return 1 ;;
  esac
}

# --- the pack's builds; main and ebr moved to upstream main 5677a3830 and fork PR 39's head (2026-11-28; they
#     were 73b576a61 and fb5828e01, now refs/history/gc-ebr-align-v1 on the fork)
#      name   tree of the result                         recipe                                              label
ev_def main  dcc9ff2ce87e65c6ec762a7a88ad5d5c8b4c1215 "up:5677a3830ffc7fd3ce7cf99750b6a89940fee150"   "upstream main 5677a3830"
ev_def base  59cb3af8e2ad282f9c99325911b4b8bcd4fccd64 "fork:5336a5cc46110cb6523b87bb2c5856fd5165d7cc" "cc261-base"
ev_def weak  e8ed213808db8682c93c56183bbfe762b1f54f6e "fork:c08f29257f96ddf372c922937de3727da9dfad7d" "cc-suspects-weakcells"
ev_def weak0 9dd8bc485f39b7fe17adeac96c0ab21b39d9934e "fork:f57e866d8ae6ab2a5e02ea46c17a2ab25d4adc5e" "cc-suspects-weakcells~1"
ev_def hint  7735f378e8c5d4c36091c7099e42dfb8fecd4343 "fork:757d675aa961e69ae45e163c7ab91a9ecdc3c926" "heapaddr-hint"
ev_def ebr   6f0fe36d120a0ecb57323539453680e7e9e3ab00 "fork:0ef5648c12f055a27adf7f0c2331268ee16b55fd" "gc-ebr-align (fork PR 39)"

# --- upstream main after PR 267, and fork PR 5 (the boot chunk) merged onto it
ev_def up-dc5d fc31b98461886fb65188c70618f067ff483be162 \
  "up:dc5ddf163d19dbf048b6fb3779fd957e9596ef42" \
  "upstream main dc5ddf163 (PR 267's merge)"
ev_def f5-dc5d c50b1aa854853278ab6a5a5ba12b31f5a7e1ea5f \
  "up:dc5ddf163d19dbf048b6fb3779fd957e9596ef42 + fork:28c4bef9bf01ff55d50054d8544ef54634722ab5" \
  "upstream main dc5ddf163 + fix-boot-depth0-chunk (fork PR 5)"

# --- make-entangled-stack/ (issue 269): fork PR 38's head, on upstream main 5677a3830
ev_def mes 25bb1648762e05107490fd98b4849dd6e00df1be \
  "fork:9d284b36d68724d2a603dcc291cbc5d5e1487d14" \
  "fix-make-entangled-worklist (fork PR 38)"

# --- crash-family-2/ (upstream PRs 272, 273; issue 274): fork PRs 30 and 31, each on upstream main dc5ddf163
#     (the pair they were measured on; dc5ddf163's code is 5677a3830's outside docs/), and both merged
ev_def cf2-a a9d695e0920683bed98a01494e45f2325def65f5 \
  "fork:36ce2e291ad9bc91d63c6d9ea165353612377a03" \
  "fix-foreach-public-appended (fork PR 30, upstream PR 272)"
ev_def cf2-b 7f66e4099bac76e33358530a974e4a988184d5ea \
  "fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2" \
  "fix-public-remset-publish (fork PR 31, upstream PR 273)"
ev_def cf2-ab 88d554578659387bb03c202ebf24ee2aaf625409 \
  "up:dc5ddf163d19dbf048b6fb3779fd957e9596ef42 + fork:36ce2e291ad9bc91d63c6d9ea165353612377a03 + fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2" \
  "upstream main dc5ddf163 + fork PRs 30 and 31"

# --- crash-family-2/'s part wcspace: fork PR 19's head (issue 260's fix), on upstream main 5677a3830 (dc5ddf163's
#     code outside docs/), as part D of repro/linux-entangle-wrong.sh ran it
ev_def lgc260 5423440ae212449f3bf8ee401ad104a674a76fa8 \
  "fork:b3a633108b578192fcd696ebb8ea84f8caa7c111" \
  "fix-lgc-stale-suspects (fork PR 19, issue 260's fix)"

# --- refflatten-cas/ (issue 268): fork PR 37's head, on upstream main 5677a3830 (a compiler change)
ev_def rf c9eee3a2267b794c742ea8b91f2a580edd458f3f \
  "fork:4a0c750189d6bf8301ec705dc246c98c8b9de76a" \
  "fix-refflatten-cas-unify (fork PR 37)"

# --- boot-depth0-chunk/: fork PR 5's head, on upstream main 5677a3830
ev_def f5 a2b33dbd9b1f668e2c99fe74a29f41c794c2f928 \
  "fork:a0d46dd851aadc753be2c3f4f5156582930eec5c" \
  "fix-boot-depth0-chunk (fork PR 5)"

# --- depth0-root-heap/ (issue 115): the three designs' heads, each on upstream main 5677a3830
ev_def d0-a 499e0ee2dbdd8e677095060a763cbb7f9ab3a7b5 \
  "fork:a5113860bfb3de1cf3783a97f9d6fd3daf4222fa" \
  "gc-depth0-before-scheduler (fork PR 23, design A)"
ev_def d0-e 9988fe3017caedcf3f3878282b7e1c76675e83b5 \
  "fork:561d10e6955bdc1f0bf18056e604681f4ead419c" \
  "gc-depth0-one-heap (fork PR 34, design E)"
ev_def d0-o1 ef18397ce3c118711f55938770d5d44ed65b430c \
  "fork:3e1420b2adaad7cf0bc6b6334f1012cd0bc0b427" \
  "gc-depth0-callbacks-in-caller (fork PR 35, option 1)"

# --- gc-statistics/ (issue 106): fork PRs 24-29, each as it stands on the fork (24 and 29 on upstream main
#     5677a3830; 25 on 24, 26 on 25, 27 on 26, 28 on 27)
ev_def gcs-24 2251693a6e2e64728a15f1b80992c2d41ec5e3ac "fork:c7c2fab2d5541b2a8944ce69452333ab4aad5d47" "gc-current-heap-size (fork PR 24)"
ev_def gcs-25 f0a748a45bc9549dd45d34cd9b7388f79e8715d3 "fork:7e63fd3556ecc8f3a0b29d373b1b5b8c5d928a48" "gc-max-heap-size (fork PR 25)"
ev_def gcs-26 8eb9cf9254059c6aca3896ae14641574201fc58d "fork:26f5e6b7420f7f9ff8eb94a83c3a88f2596926c0" "gc-summary-heap-size (fork PR 26)"
ev_def gcs-27 dc7c2fecdf940fdd39c46e852421bceeef881696 "fork:1b10d0add357634b9018ec717b243464a57151c0" "gc-cpu-time (fork PR 27)"
ev_def gcs-28 23ad974aa2a4501cd77841fd1d1f20f6e0010a07 "fork:b8aac140ff518ecc79f3a57ebeaea3df15dddddc" "gc-retire-dead-stats (fork PR 28)"
ev_def gcs-29 e55d4ae3595a57e69ff6a12413abf99cad471ce7 "fork:7aafbf3b49759465b0048e9d8fc3780b3971ed4c" "gc-stat-counter-fixes (fork PR 29)"

# --- groups-empty/: fork PR 21's head, on upstream main 5677a3830 (a compiler change)
ev_def ge f92f18121c99f93363bef179773645f6789054a1 \
  "fork:f2a77a3ebc5e0b28a7476b1d65d0deb7c3604f59" \
  "fix-groups-empty (fork PR 21)"

# --- splittypes-cas/: fork PR 10's head, on upstream main 5677a3830 (a compiler change)
ev_def st 1a7d5951d58ed169a97c5d4a0e5ac6b775196bcd \
  "fork:0c0c65234e285edff6cca4f059b3c5644338e56e" \
  "fix-splittypes-cas (fork PR 10)"

# --- retire-dependants/ (issue 229): fork PR 18's head, on upstream main 5677a3830
ev_def rd 274381e1e65d293fef6331688c0143b92b146369 \
  "fork:e93f529c8e1b0e461367a725d76c2c68799bdba7" \
  "hh-retire-dependants (fork PR 18)"

# --- the guards (merged upstream PRs): each pair as merged, upstream main before the PR (the merge's first parent)
#     and the PR's merge commit. Consecutive merges share their builds: 248, 245, 251, 255, 254 and 252 were
#     merged one after another (seven commits), and 259, 246, 247 (four); 263-266 as one span (two)
ev_def up-1943 eb3a2436fb72d56f5205bb2ac82594f8d3691cff "up:194301ef5260b7585e758707e1dec9a2cb865c15" "upstream main 194301ef5 (before PR 248)"
ev_def up-f1d7 6a89bec6a1bff36d0dc83e3adcdcb55ffeb1b909 "up:f1d78f463634d9fe9b0f11e43688e2ed31ccb24e" "upstream main f1d78f463 (PR 248's merge; before PR 245)"
ev_def up-f541 2af54e92063f6432f9d78706d1fa7f790526a698 "up:f541b82d53a2cd498288fcbd0f30a18d6acf3bc5" "upstream main f541b82d5 (PR 245's merge; before PR 251)"
ev_def up-2543 b577879ec9e9bf267f326510eae45e9ca46f63d4 "up:254325b5946f609f76458f0d9509a3206e0521cd" "upstream main 254325b59 (PR 251's merge; before PR 255)"
ev_def up-18ad 05661c3d7ad4b32de688ec7328b9b77551010914 "up:18add3dc562c07cd3eb7fe1e65a45f7c5a4ec79a" "upstream main 18add3dc5 (PR 255's merge; before PR 254)"
ev_def up-73c5 31cb13e2f731a9f03889da7fa5ba2becc5742e25 "up:73c55d1225f1588e5ca9b94db03e2198f1491ba9" "upstream main 73c55d122 (PR 254's merge; before PR 252)"
ev_def up-64a1 170a02969547a67ef92d1a30fd01897c813b919e "up:64a1816ec0e36f19f24261fa45d3ae2d55d575f7" "upstream main 64a1816ec (PR 252's merge)"
ev_def up-a3c3 049f3e4aa89b956a3d09a8ce534a0acd0bb4cbb4 "up:a3c3237c87125e8536f7141bb9550c17591f113c" "upstream main a3c3237c8 (before PR 259)"
ev_def up-ddb5 8653a8057a20aab975943fadb02f13cb7757ee58 "up:ddb5b5c08ec0115eddc66a3bfe202469d19f9a5c" "upstream main ddb5b5c08 (PR 259's merge; before PR 246)"
ev_def up-6384 228ec6b9c441b3a335a64a2fc35934ab8bb12f4f "up:6384f3815806725f8a2683db253dc8264e9a0661" "upstream main 6384f3815 (PR 246's merge; before PR 247)"
ev_def up-9418 1c5f5d54f83b1d05cdfb51ef01c8bacc9a7d4e29 "up:9418c55cef7de2c49b7564070497b65cfc14cf08" "upstream main 9418c55ce (PR 247's merge)"
ev_def up-bd82 81b9bc4d7b02eda6940fd838cc9c9390654d92f1 "up:bd820dc405babd8949b911c43472ab4446ea90ab" "upstream main bd820dc40 (before PRs 263-266)"
ev_def up-73b5 1040ce6d6e26c6646b957ed646e7c5d8ecbb6d56 "up:73b576a619fb7ac725c56622e3b0cb3012a168d2" "upstream main 73b576a61 (PR 264's merge, the last of 263-266)"

# --- lost-store/: upstream main 300aaf276 and fork PR 43's head
ev_def up-300a 13a1215ecea2904dc485f11402b72a774123551a "up:300aaf2762305733959613e1591224802ce81bf7" "upstream main 300aaf276 (PR 277's merge)"
ev_def lcw 40b7f7f6098af120d42e5bc74136d5a58cd6c67d "fork:3c0eb5b9682f15751c5f7420c9f54a04be010a7a" "lgc-cas-writeback (fork PR 43)"

# --- write-barrier-cc-rootlist/ (issue 281): upstream main 300aaf276 with upstream PRs 272 and 273 (so their crashes
#     don't end runs first), and the same with fork PR 44's head (HM_HH_maybeRequestCC merges at the leaf's depth)
ev_def cf2-ab300 3ee1a5524aef77b1defb1118bfd7ba8ccd948c22 \
  "up:300aaf2762305733959613e1591224802ce81bf7 + fork:36ce2e291ad9bc91d63c6d9ea165353612377a03 + fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2" \
  "upstream main 300aaf276 + fork PRs 30 and 31 (upstream PRs 272, 273)"
ev_def bfix-ab300 eb2667500ae8e4c53dda3512575d83adc2ccf478 \
  "up:300aaf2762305733959613e1591224802ce81bf7 + fork:36ce2e291ad9bc91d63c6d9ea165353612377a03 + fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2 + fork:787f695647eb83096a7f75431e68e911e64b8880" \
  "the same + fix-maybe-request-cc-merge-depth (fork PR 44)"

# --- lgc-pin-any/ (issue 282): fork PR 45's head, on upstream main 300aaf276
ev_def pin 2dd9ffb376402ce3f24605c0a7c4e7c51175834b "fork:929cfa14d7560d4c16cb4ea0925774216715244e" "fix-lgc-drop-pin-any (fork PR 45, both commits, on 8fc581924)"

# --- upstream main 8fc581924 (PR 278's merge), the base of fork PRs 45, 46 and 50; write-barrier-depth-fix/,
# write-barrier-null/, src-acq/ and lgc-pin-any/
ev_def m8fc 420e71a5fcea89cc4c8859a04bc4f55e13eeb0e1 "up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3" "upstream main 8fc581924 (PR 278's merge)"
ev_def cap  883fe9e8c8ff09ba39c15f3f6de65aa113abb0af "fork:358949955fd6803c7545e03818239f78e5500224" "fix-entangled-unpin-depth (fork PR 50)"
ev_def w286 f356e4a125bb1423e62e6ed7a686f8779354be36 "fork:e42102522dc5273b472969616f09231d7e68a350" "fix-wb-traverse-null (fork PR 46)"

# --- parallel-clear-nolgc/ (issue 261's parallel join clear): upstream main 8fc581924 + a probe that counts
#     chunks freed while suspect entries point into them, and the same + the maintainer's proposal (no local collection
#     of the clear set's depth during the clear)
ev_def pcmain 5c5117be7c60576719824e02529996cf4fd6f273 "fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd" "probe-parclear-count (main 8fc581924 + probe)"
ev_def pcnolgc 70cec550bc07b3462a7fdde415a2d3384b5d0124 \
  "fork:a4e8dce6586f2fa3c41b67c239ab237e2ee38ff8 + fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd" \
  "try-parclear-no-lgc + probe-parclear-count"

# --- fork PRs 52-57 (findings/src-acq/, realref-cas/, header-atomics/, walk-list-depth/, root-entry-rfixed/,
#     cas-forwarded/): upstream main ad125186b and each fork PR's head, pinned (2026-12-05)
ev_def ad12 967196310853d5c1e1a0c3e31143f5326137f405 "up:ad125186b0d759956577a3525c307dd9509d529d" "upstream main ad125186b (PR 280's merge)"
ev_def p52 944a80b0cfc3f2c89ff57079e334750e9526cac0 "fork:26ac51fac811faf1e46b9169f8401782663e5a44" "fix-src-acq-window (fork PR 52, on ad125186b)"
ev_def rr e6bdc9aea450abb1d5fbb1403e6668538f12cd84 "fork:1c608c49844ff90b69bafe0242eb38afc7a4df5b" "fix-realref-cas (fork PR 53, on ad125186b)"
ev_def rr47 49b136e38ca054018634f8eb2157ca393cd3f67a \
  "fork:1c608c49844ff90b69bafe0242eb38afc7a4df5b + fork:de7013cb7f74e019f1a4194181d15ab57683addd" \
  "fix-realref-cas + fix-refp-cas-gcc14 (fork PRs 53 and 47)"
ev_def hdr f15f152a06320e84c4e2b3836d25fa55fde1a042 "fork:45d94458242f44d9d9625f16500e1cfeaafaab01" "fix-hdr-atomics (fork PR 54, on ad125186b)"
ev_def hdr52 6de328e751eb1425d14a17234b7987de257d8184 \
  "fork:45d94458242f44d9d9625f16500e1cfeaafaab01 + fork:26ac51fac811faf1e46b9169f8401782663e5a44" \
  "fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52)"
ev_def w55 538933301763b212db969ec9ec75ed3e8af4aa65 "fork:c9184d5496f8889047e6013c5db571a90d6981c3" "fix-walk-list-depth (fork PR 55, change (a))"
ev_def r56 acf1789ea7ed6d2f264009ffff3df7401618a760 "fork:076b8f6c2d4d7e6dd0c6d4366edf7198bcb84698" "fix-root-entry-rfixed (fork PR 56, RFixed)"
ev_def f57 8d1c89d4d72b4e58ace249c326f544b8bae472fc "fork:617a1228cfbda809b85cd33dbe40284683186b1c" "fix-cas-forwarded (fork PR 57: PR 43 + PR 52 + the repair)"
ev_def d4352 6418d58961158aa97d556be937dbe06c913e5e89 \
  "fork:d296d45586ae6ab0cee59e28225dd7eb042dc70a + fork:882eaddf80b0312d3584b76a777c78a27aea971f" \
  "PR 43 + PR 52 (no repair) + probe-f1-delay (test only)"
ev_def dfold dd72517fa547c212719acbefdb434a8b77f0e5b4 \
  "fork:617a1228cfbda809b85cd33dbe40284683186b1c + fork:882eaddf80b0312d3584b76a777c78a27aea971f" \
  "fork PR 57 + probe-f1-delay (test only)"

# --- findings/rb-fastpath/: the read barrier fast path's acquire field load (fork PR 58, fix-rb-fastpath-acquire
#     d5ba2d9c3, two commits on ad125186b) against upstream main ad125186b (ad12, above), and fork PR 52 (p52,
#     above) with and without it for issue 287's program, pinned (2026-12-05)
ev_def rbf 85423f2d63417cb95242040af219c47da6bac06e "fork:d5ba2d9c3002ca91ce53480e6d74ba79445de8c4" "fix-rb-fastpath-acquire (fork PR 58, on ad125186b)"
ev_def p52rbf 41f8a13d3d3f2dbd13d8c84705231aa06a2d1f96 \
  "fork:26ac51fac811faf1e46b9169f8401782663e5a44 + fork:d5ba2d9c3002ca91ce53480e6d74ba79445de8c4" \
  "fix-src-acq-window + fix-rb-fastpath-acquire (fork PRs 52 and 58)"

# --- TEMPORARY (branch tmp-onetry, not for merging): fork PRs 52 and 57 after the second outside review of
#     2026-12-13 (52: one CAS try inside the entangled-read window, counters only with detection; 57: that merged
#     in), on upstream main 1928961be; fork branches tmp-onetry-52 and tmp-onetry-57. p52, f57 and dfold are
#     redefined so that src-acq/ and cas-forwarded/ run the new heads.
ev_def m1928 8d4de033b3dbb7b81b9b57afc1307b9e25839b1a "up:1928961be293dae5ab22f3c00dd9f38a3a93d07c" "upstream main 1928961be"
ev_def p52 5d1309b64a011d7e4c81c3bbc4ad55abb8d48367 "fork:8d5d6beb21669003d4a1caa0a7923cba053ebb10" "fix-src-acq-window 8d5d6beb2 (fork PR 52, one try; temporary)"
ev_def f57 570550f2643cc9aaefb3f20ae37705453a8d3df0 "fork:4253ecfdc8c6c58492747448aa353a54992e9266" "fix-cas-forwarded 4253ecfdc (fork PR 57 with PR 52's one try; temporary)"
ev_def dfold c0ae41331854ebd332a022852bf4f438a5d2d6c4 \
  "fork:4253ecfdc8c6c58492747448aa353a54992e9266 + fork:882eaddf80b0312d3584b76a777c78a27aea971f" \
  "fork PR 57 4253ecfdc + probe-f1-delay (test only; temporary)"
EV_COMBO_NOTE="TEMPORARY (branch tmp-onetry): p52, f57 and dfold are fork PR 52 and 57's heads after the second outside review of 2026-12-13 (8d5d6beb2, 4253ecfdc, on upstream main 1928961be), not the commits this folder's other notes describe."

# --- more definitions from a file, sourced last so that they win (./ev watch redefines main as upstream main's
#     head this way, for the folders' run.sh)
if [ -n "${EV_REFS_EXTRA:-}" ]; then . "$EV_REFS_EXTRA"; fi

# --- TEMPORARY (branch tmp-review3, not for merging): fork PRs 70, 71, 67, 72 after the reviews of 2026-12-13, and
# the join probe for fork PR 70 (probe-cc-join f9329f760, test only), on upstream main 10112587c
ev_def up-1011 e23490d0ade3433644177239a55b8b1a6f5fcc64 "up:10112587ce05b4c2d0eeee37ff002a373960927d" "upstream main 10112587c"
ev_def c70 a228716f0894b2f81cfb0a6795d3fa6030d7e5c0 "fork:ade6213b3ff9f9995931b88fa003f04cd32b0f05" \
  "fix-cc-state-atomics ade6213b3 (fork PR 70: the barrier's acquire, the join's release; temporary)"
ev_def h71 6cc78786cd4099b24c68430d0cf256b3fdaab3d3 "fork:a0504130c2d9db39b8e9062ac925690670b0b954" \
  "fix-levelhead-depth-atomics a0504130c (fork PR 71: path compression's CAS; temporary)"
ev_def o67 74ad94dea0d1785a3d9e3c389596170dd78146dd "fork:123aa3e4784338f6f5174783f8589f3ae961b552" \
  "fix-one-use-release 123aa3e47 (fork PR 67: the claim by CAS alone; temporary)"
ev_def w72 a200f0fbbf4384c20d804b122b789d43f62500e3 "fork:7ce611d3fa439918d18056a10bef82fcdc146ac7" \
  "fix-make-entangled-writeback-atomic 7ce611d3f (fork PR 72: the relaxed load only; temporary)"
ev_def pccjd 0b74e2bb54cb7c77ed2712e7a24db63210e70023 "fork:f9329f760a2c6d8e1149a29a30160b38e5ddddd8" \
  "probe-cc-join f9329f760 on d02d6f952 (before fork PR 70's acquire and release; test only)"
ev_def pccj f8dd181bf8836a177cb5609f43cdc1720738a6c3 "fork:ade6213b3ff9f9995931b88fa003f04cd32b0f05 + fork:f9329f760a2c6d8e1149a29a30160b38e5ddddd8" \
  "fix-cc-state-atomics ade6213b3 + probe-cc-join f9329f760 (test only)"
ev_def lhplain 95f5199d8a7cb0459901aa3c30706dd2f63bc3de "fork:fe9104409642f6add51b0c4e1f15c8dc34e1c50b" \
  "probe-lh-race fe9104409 on bb9f43dbe (fork PR 71 before its CAS: plain store; test only)"
ev_def lhcas f1324217414caeb6692ba12eb181241d00104dcc "fork:a0504130c2d9db39b8e9062ac925690670b0b954 + fork:fe9104409642f6add51b0c4e1f15c8dc34e1c50b" \
  "fix-levelhead-depth-atomics a0504130c + probe-lh-race fe9104409 (test only)"
ev_def ccsl 6f0d9aa07ff47d6a001b7e73598c5ae6093024c9 "fork:7f0976470afa09456d42de8cdace312b25474e3a" \
  "fix-cc-stack-lifetime 7f0976470 on 1928961be (the CC root list closed at merge, freed with the heap record; temporary)"
ev_def pccm f397f622b10759ccad2e996b7ea1e5dc3367d2e9 "up:1928961be293dae5ab22f3c00dd9f38a3a93d07c + fork:f9329f760a2c6d8e1149a29a30160b38e5ddddd8" \
  "upstream main 1928961be + probe-cc-join f9329f760 (which brings fork PR 70's d02d6f952; test only)"
ev_def pccsl ecb8d76c912e49bf3b7926afdb997124dff7e23e "fork:7f0976470afa09456d42de8cdace312b25474e3a + fork:f9329f760a2c6d8e1149a29a30160b38e5ddddd8" \
  "fix-cc-stack-lifetime 7f0976470 + probe-cc-join f9329f760 (test only)"
ev_def ccsl d70412ff89ee32a66b58ebe516df1dac6aef94b0 "fork:1085cf5db713aad2ef4df14e4d7135d97c39cccd" \
  "fix-cc-stack-lifetime 1085cf5db on 1928961be (after its review: HM_HH_merge no longer closes the child's list; temporary)"
ev_def pccsl 3a49a01d0eec693b69410f976febed83fd022352 "fork:1085cf5db713aad2ef4df14e4d7135d97c39cccd + fork:f9329f760a2c6d8e1149a29a30160b38e5ddddd8" \
  "fix-cc-stack-lifetime 1085cf5db + probe-cc-join f9329f760 (test only)"
ev_def pctac b8b9463c736245924c0df4087016ea6f954feddc "fork:ecc821d1bcdb07dfffb0119cd7fdb8d98fc04a0a" \
  "fix-cc-stack-lifetime 9fc9e0638 + probe-cc-join f9329f760 + probe-tac 06cdfc58c (merged; test only)"
ev_def ccsl 2f79d22557f44731cde53d79e1508537ecf1917d "fork:9fc9e063889ceee230843c30a14403d3657c7722" \
  "fix-cc-stack-lifetime 9fc9e0638 on 1928961be (the list retired through the heap records' EBR at merge; temporary)"
ev_def pctac 87b5dda38ef636033fe48e746846b7f9c84558ea "fork:dda8a2984822f8dc182f046e1650297ef79d07ec" \
  "fix-cc-stack-lifetime 9fc9e0638 + probe-cc-join f9329f760 + probe-tac (pin and unpin log; merged; test only)"
ev_def ccsl 7ce0c05405d5d6f625d1d7db017cb13cfb337502 "fork:8a3be480f80df83e742d18340bb969fec317211f" \
  "fix-cc-stack-lifetime 8a3be480f on 1928961be (spine heaps free at once; CC_DONE lists retired through EBR; temporary)"
ev_def pctac f1bcc3ad00f8bc39c226ee076de18d38e881924b "fork:47eccb853cf116a1eab39bddcd5d6581f079dbed" \
  "fix-cc-stack-lifetime 8a3be480f + probe-cc-join f9329f760 + probe-tac a312314cb (merged; test only)"
ev_def pctac e36bc759b97682f39b7997aeb06342bab47c57a8 "fork:5f958e5acbdccf0efc5dfcb27d248a25a402343c" \
  "fix-cc-stack-lifetime 8a3be480f + probe-cc-join f9329f760 + probe-tac (barrier backtrace; merged; test only)"
ev_def pctac eb89867d86d79067ea15f6b5171934426aa4bbdf "fork:8d5c6535ba83837f3661cb11a9f9242e638d77ad" \
  "fix-cc-stack-lifetime 8a3be480f + probe-cc-join f9329f760 + probe-tac (depth-0 store log; merged; test only)"
ev_def pctac 13900a652c91b29770a5c8e489241205667a2f1b "fork:10fa014fcff0b0165245d41b8912a4fca97d78a2" \
  "fix-cc-stack-lifetime 8a3be480f + probe-cc-join f9329f760 + probe-tac (read-barrier and suspect log; merged; test only)"
ev_def pctac 31eff2f2c35486feb7f7efbe259d328a98a86913 "fork:207f67df06f6af611708ac6c695673df88fe442c" \
  "fix-cc-stack-lifetime 8a3be480f + probe-cc-join f9329f760 + probe-tac (depth, new-heap and ancestor-store log; merged; test only)"
ev_def m1928f5 7aa6fd84e3a1abc42aba9ecb04623d0552107a4f "up:1928961be293dae5ab22f3c00dd9f38a3a93d07c + fork:2ce57177095ff78a09ea61d8bab865167aa08d3c" \
  "upstream main 1928961be + fix-boot-depth0-chunk (fork PR 5, 2ce571770; temporary)"
ev_def pcp5 cb58270ba21cbccea1df184dd42b1c5c2d5ea4d4 "fork:751db04061fb905ae76478639ef70e7ef58cd152" \
  "fix-cc-stack-lifetime 8a3be480f + probe-cc-join + probe-tac (prints only) + fork PR 5 2ce571770 (merged; test only)"
ev_def pcp5 40fc2840ea818d9c1074b6bb23911042669fad85 "fork:dbabbd2b54589dd969c4f5eaa0fca8fed254723f" \
  "fix-cc-stack-lifetime 8a3be480f + probe-cc-join + probe-tac (prints only) + fork PR 5 2ce571770 + upstream PR 290 24cad887d (merged; test only)"
ev_def m281 161e7bc35b5ba1d200c64d1ca38bbf9a758c79c8 "fork:30bb1b500192775a52e5d57a9d9f0746f85c5cd1" \
  "upstream main 1928961be + upstream PRs 272, 273 (merged; temporary)"
ev_def f281 b76469fcfb0592e9dda766f8302170b652c4fb24 "fork:e3687ac881395308927bc9d3db87e0509d3ecc62" \
  "the same + fix-cc-stack-lifetime 8a3be480f (merged; temporary)"
