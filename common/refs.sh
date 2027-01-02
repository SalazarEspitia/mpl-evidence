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
# fork PR 39's head since 2026-12-23, three commits on upstream main 1928961be, the last two only comments (before:
# a1021df8c, the same code; 0ef5648c1 on 5677a3830)
ev_def ebr   68259975863288cc66ac821eebbef2d05d141fee "fork:227c5c596fb4b64c67efc1852200c76812cb766f" "gc-ebr-align 227c5c596 (fork PR 39)"

# --- upstream main after PR 267, and fork PR 5 (the boot chunk) merged onto it
ev_def up-dc5d fc31b98461886fb65188c70618f067ff483be162 \
  "up:dc5ddf163d19dbf048b6fb3779fd957e9596ef42" \
  "upstream main dc5ddf163 (PR 267's merge)"
ev_def f5-dc5d c50b1aa854853278ab6a5a5ba12b31f5a7e1ea5f \
  "up:dc5ddf163d19dbf048b6fb3779fd957e9596ef42 + fork:28c4bef9bf01ff55d50054d8544ef54634722ab5" \
  "upstream main dc5ddf163 + fix-boot-depth0-chunk (fork PR 5)"

# --- make-entangled-stack/ (issue 269): fork PR 38's head (upstream PR 276's), on upstream main 5677a3830; until
#     2026-12-21 its earlier head 9d284b36d
ev_def mes 6b67030dcc59669eb48007b97cc0237aeeb913ab \
  "fork:367c00db7622a481c2f4081289d17946e9697993" \
  "fix-make-entangled-worklist 367c00db7 (fork PR 38)"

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

# --- boot-depth0-chunk/: fork PR 5 on upstream main 5677a3830. f5 is its earlier head a0d46dd85 (the move in the
#     runtime; map/combinations/main-seq-deep/probe/ still builds it); f5-2ce5 is its head 2ce571770 (the move in
#     the scheduler, after the upstream reviews), which boot-depth0-chunk/ runs
ev_def f5 a2b33dbd9b1f668e2c99fe74a29f41c794c2f928 \
  "fork:a0d46dd851aadc753be2c3f4f5156582930eec5c" \
  "fix-boot-depth0-chunk a0d46dd85 (fork PR 5, earlier head)"
ev_def f5-2ce5 7a8cbe0faebead70f86f7854663c17cd03f297ed \
  "fork:2ce57177095ff78a09ea61d8bab865167aa08d3c" \
  "fix-boot-depth0-chunk 2ce571770 (fork PR 5's head, on upstream main 5677a3830)"

# --- global-entangle/ (the depth-0 hole: entanglement through a ref in the root heap): upstream main 1928961be, and
#     the same with fork PR 5's head (fix-boot-depth0-chunk: the boot thread off its depth-0 chunk)
ev_def up-1928 8d4de033b3dbb7b81b9b57afc1307b9e25839b1a "up:1928961be293dae5ab22f3c00dd9f38a3a93d07c" "upstream main 1928961be"
ev_def f5-1928 7aa6fd84e3a1abc42aba9ecb04623d0552107a4f \
  "up:1928961be293dae5ab22f3c00dd9f38a3a93d07c + fork:2ce57177095ff78a09ea61d8bab865167aa08d3c" \
  "upstream main 1928961be + fix-boot-depth0-chunk (fork PR 5)"
# fork PR 57's compare-and-swap test in findings/global-entangle: fork PRs 43 and 57 with and without fork PR 5
ev_def p43-1928 b5734f57408179a25d85ec9c9f730616f78de8a9 \
  "up:1928961be293dae5ab22f3c00dd9f38a3a93d07c + fork:660467b59bd2f468e959162186fc511b012771c9" \
  "upstream main 1928961be + lgc-cas-writeback 660467b59 (fork PR 43)"
ev_def p43f5-1928 c2f9e8ecf4e8a20404052883ddfaf97a2edb82cd \
  "up:1928961be293dae5ab22f3c00dd9f38a3a93d07c + fork:660467b59bd2f468e959162186fc511b012771c9 + fork:2ce57177095ff78a09ea61d8bab865167aa08d3c" \
  "upstream main 1928961be + fork PR 43 + fix-boot-depth0-chunk 2ce571770 (fork PR 5)"
ev_def f57-4253 570550f2643cc9aaefb3f20ae37705453a8d3df0 "fork:4253ecfdc8c6c58492747448aa353a54992e9266" \
  "fix-cas-forwarded 4253ecfdc (fork PR 57, on upstream main 1928961be)"
ev_def f57f5-4253 6d01f20148d12704c94afb2e01a31944db144d94 \
  "fork:4253ecfdc8c6c58492747448aa353a54992e9266 + fork:2ce57177095ff78a09ea61d8bab865167aa08d3c" \
  "fork PR 57 4253ecfdc + fix-boot-depth0-chunk 2ce571770 (fork PR 5)"

# --- depth0-root-heap/ (issue 115): the three designs' heads, each on upstream main 5677a3830 (E until 2026-12-21
#     at 561d10e69, before a grown stack's chunk counted towards the next collection; option 1 at 3e1420b2a, the
#     same code)
ev_def d0-a 499e0ee2dbdd8e677095060a763cbb7f9ab3a7b5 \
  "fork:a5113860bfb3de1cf3783a97f9d6fd3daf4222fa" \
  "gc-depth0-before-scheduler (fork PR 23, design A)"
ev_def d0-e 4d3b976143151563bc4951978ebf4988c42cd959 \
  "fork:21f18616466fafe0a290d978c6c0c16e165ded60" \
  "gc-depth0-one-heap 21f186164 (fork PR 34, design E)"
ev_def d0-o1 b407a493fc158fb3d9b00442b45bde4c4e10ea5d \
  "fork:dcb5323d6baebe7bbf23da0b0f90ee9ded433299" \
  "gc-depth0-callbacks-in-caller dcb5323d6 (fork PR 35, option 1)"

# --- gc-statistics/ (issue 106): fork PRs 24-29, each as it stands on the fork (24 and 29 on upstream main
#     5677a3830; 25 on 24, 26 on 25, 27 on 26, 28 on 27)
ev_def gcs-24 a901a7fbaad43c184a58062dce28df4b1479abda "fork:6f729043693dfb1e4f7e5b15b300acf496866ec4" "gc-current-heap-size 6f7290436 (fork PR 24)"
ev_def gcs-25 b3ed6df550f5b4f9d8fdaf61da963f6cc5425dc7 "fork:daf0b4f033115b6981888bd6eadd6161c8b8800c" "gc-max-heap-size daf0b4f03 (fork PR 25)"
ev_def gcs-26 75d9979ad6119e678fc4bb079fcbdfe0f7a127b5 "fork:b5935445ca4f8c120e672fe4f1669a8a7b1a9835" "gc-summary-heap-size b5935445c (fork PR 26)"
ev_def gcs-27 d0fe4ee1267965046900a6c5b149f41c4ce589de "fork:35f7db4577efdf2d961f62f1786a2ec0f3155d80" "gc-cpu-time 35f7db457 (fork PR 27)"
ev_def gcs-28 0a277a63ca5c910c864bf000afa533f98965ad7c "fork:3aee0f618cdcc3585e4f56aab21928ab6b57bc1d" "gc-retire-dead-stats 3aee0f618 (fork PR 28)"
ev_def gcs-29 e55d4ae3595a57e69ff6a12413abf99cad471ce7 "fork:7aafbf3b49759465b0048e9d8fc3780b3971ed4c" "gc-stat-counter-fixes (fork PR 29)"

# --- groups-empty/ (upstream PR 314) and array-copy-barriers/ (upstream PR 315): upstream main e356252d5 and, on it,
#     the heads of fork PRs 21 (a compiler change; until 2026-12-21 f2a77a3eb on 5677a3830) and 60 (seqcopy: its first
#     version, in the runtime; its head since 2026-12-29 is seqloop, below)
ev_def up-e356 4b562d689ea6e3a556492f718da770141a6489fc "up:e356252d528992b0f170fd05dd09487fa7ac805e" "upstream main e356252d5"
ev_def ge 99f591b82dbec64a4008abd52323bc3162a9214b \
  "fork:a7548d9d40b4d417e56892f87d8d4db0e97bb3cf" \
  "fix-groups-empty a7548d9d4 (fork PR 21)"
ev_def seqcopy 27f98558692258cf8eedb030f9c39e597130c6a4 \
  "fork:5e5780335f90b315bf5676ae43e7ede799b4ed86" \
  "fix-seqcopy-barrier 5e5780335 (fork PR 60, its first version)"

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

# --- write-barrier-cc-rootlist/ (issue 281), second pair: upstream main 1928961be with upstream PRs 272 and 273
#     (fork branches fix-foreach-public-appended, fix-public-remset-publish), and the same with fork PR 79
#     (fix-cc-stack-lifetime: a finished CC's root list closed under its locks and freed through EBR)
ev_def m1928-ab 161e7bc35b5ba1d200c64d1ca38bbf9a758c79c8 \
  "up:1928961be293dae5ab22f3c00dd9f38a3a93d07c + fork:402c25392c9103765f193be5323bac07615c919d + fork:4c992a018b82254691c143fd32b56e6f615f69aa" \
  "upstream main 1928961be + upstream PRs 272, 273"
ev_def ccsl-ab eb49eaff1b179825f1d4502c04506874cccc5f39 \
  "up:1928961be293dae5ab22f3c00dd9f38a3a93d07c + fork:402c25392c9103765f193be5323bac07615c919d + fork:4c992a018b82254691c143fd32b56e6f615f69aa + fork:ae01cd0c9a34bcb88f1c71df421ed1e0f96caebf" \
  "the same + fix-cc-stack-lifetime (fork PR 79)"

# --- cc-rootlist-entangled/: the probe probe-cc-join (test only; forces a finished CC's root list on a joined
#     parent and an entangled sibling's push against its free) on upstream main 1928961be, and merged with fork PR 79;
#     each also with fork PR 5 (the boot thread off its depth-0 chunk) and upstream PR 290 (the debug barrier's
#     traverseAndCheck argument), which the debug runtime needs to reach the push
ev_def ccj-main f01e9e0e41bf2e2dd295cd626a5eeba800687d6d "fork:2956b8626e7588a839531b46aab30a04288c88a6" \
  "probe-cc-join on upstream main 1928961be"
ev_def ccj-pr79 493cda86d6a37fd1f4eab1efd39563b25c5934f0 "fork:ba233082d975254eae3ccb98299c0db33b6efe39" \
  "probe-cc-join-pr79: the probe merged with fix-cc-stack-lifetime (fork PR 79)"
ev_def ccj-main-5w 2979f95ff349f069f5f0b27ba6f2131ecbb6dd4b \
  "fork:2956b8626e7588a839531b46aab30a04288c88a6 + fork:2ce57177095ff78a09ea61d8bab865167aa08d3c + fork:24cad887d94ee47a06453ab735598d7731e453f5" \
  "probe-cc-join + fix-boot-depth0-chunk (fork PR 5) + fix-wb-traverse-null (upstream PR 290)"
ev_def ccj-pr79-5w 9ed1f4db1d89e5b3b594db3f35b2bc28653a57b3 \
  "fork:ba233082d975254eae3ccb98299c0db33b6efe39 + fork:2ce57177095ff78a09ea61d8bab865167aa08d3c + fork:24cad887d94ee47a06453ab735598d7731e453f5" \
  "probe-cc-join-pr79 + fork PR 5 + upstream PR 290"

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
# cas-forwarded/ runs fork PR 57's head 4253ecfdc (f57-4253, above; on upstream main 1928961be, with fork PR 52's one
# try in the window) since 2026-12-16; f57 and dfold above are its earlier head 617a1228c
ev_def dfold-4253 c0ae41331854ebd332a022852bf4f438a5d2d6c4 \
  "fork:4253ecfdc8c6c58492747448aa353a54992e9266 + fork:882eaddf80b0312d3584b76a777c78a27aea971f" \
  "fork PR 57 4253ecfdc + probe-f1-delay (test only)"

# --- levelhead-race/: path compression's stale store (fork PR 71's last commit), forced by the test-only probe
#     probe-lh-race (fe9104409, on bb9f43dbe: fork PR 71 before that commit, a plain store); and fork PR 71's head
#     (a0504130c: a CAS from the value the walk started from) with the probe merged
ev_def lh-plain 95f5199d8a7cb0459901aa3c30706dd2f63bc3de "fork:fe9104409642f6add51b0c4e1f15c8dc34e1c50b" \
  "probe-lh-race on bb9f43dbe (fork PR 71 before its CAS; test only)"
ev_def lh-cas f1324217414caeb6692ba12eb181241d00104dcc \
  "fork:a0504130c2d9db39b8e9062ac925690670b0b954 + fork:fe9104409642f6add51b0c4e1f15c8dc34e1c50b" \
  "fix-levelhead-depth-atomics (fork PR 71) + probe-lh-race (test only)"

# --- findings/rb-fastpath/: the read barrier fast path's acquire field load (fork PR 58, fix-rb-fastpath-acquire
#     d5ba2d9c3, two commits on ad125186b) against upstream main ad125186b (ad12, above), and fork PR 52 (p52,
#     above) with and without it for issue 287's program, pinned (2026-12-05)
ev_def rbf 85423f2d63417cb95242040af219c47da6bac06e "fork:d5ba2d9c3002ca91ce53480e6d74ba79445de8c4" "fix-rb-fastpath-acquire (fork PR 58, on ad125186b)"
ev_def p52rbf 41f8a13d3d3f2dbd13d8c84705231aa06a2d1f96 \
  "fork:26ac51fac811faf1e46b9169f8401782663e5a44 + fork:d5ba2d9c3002ca91ce53480e6d74ba79445de8c4" \
  "fix-src-acq-window + fix-rb-fastpath-acquire (fork PRs 52 and 58)"

# --- the fork branches moved onto upstream main 41dbc1ad9 on 2026-12-21 (fork PRs 52, 55, 56, 58 and 79: main merged
#     in; 54 and 36 rebased; 57 rebuilt on 52), as findings/src-acq/, cas-forwarded/, header-atomics/,
#     walk-list-depth/, root-entry-rfixed/, rb-fastpath/, cc-rootlist-entangled/, write-barrier-cc-rootlist/ and
#     stale-suspects/ run them since then. Main has upstream PRs 272, 273, 278, 290-293 and 297 by now, so none of them
#     is merged in separately any more. The definitions above stay for the results made with them.
ev_def up-41db 36c0dfdb76bed52e363d310f06530d98f73eb333 "up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202" "upstream main 41dbc1ad9 (PR 292's merge)"
ev_def p52-a925 0c5785df794b49a594b48192b4e9d4144b58037d "fork:a925ba3fe24d1aea7a699d293d681a1b4a5da251" \
  "fix-src-acq-window a925ba3fe (fork PR 52, main 41dbc1ad9 merged in)"
ev_def f57-bec5 e197f4c095ee69e87a140af4590880b12d4f3f86 "fork:bec5c25b393bb824bc2c49e2ade9af66fad94a7a" \
  "fix-cas-forwarded bec5c25b3 (fork PR 57: two commits on fork PR 52 a925ba3fe)"
ev_def d52-a925 123176307abd44794a2b9c1922ea87358e24298d "fork:39f5190216cc57837184eb8d21dd69c9a6c8f65f" \
  "fork PR 52 a925ba3fe + a delay before each write-back of a moved address (probe41-delay-52, test only)"
ev_def dfold-bec5 da79bc1c2f0ceb90286029030c2b98d821b68922 "fork:50ff9c540e9603d9042c2aa422a506b07aa27bf6" \
  "fork PR 57 bec5c25b3 + the same delay (probe41-delay-57, test only)"
ev_def hdr-74b8 2362126c5ecb0008defa0263d2554e2bf8eaafcf "fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87" \
  "fix-hdr-atomics 74b860c55 (fork PR 54, rebased onto main 41dbc1ad9)"
ev_def hdr52-74b8 f94ee8440510d595d4b04673501ad04d709dc926 \
  "fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87 + fork:a925ba3fe24d1aea7a699d293d681a1b4a5da251" \
  "fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52, on main 41dbc1ad9)"
ev_def w55-8575 e8beb605868b865b36ccaf531567e285d1d740c0 "fork:8575f56d75987cd5d44c2d21f7e0ea072f75250f" \
  "fix-walk-list-depth 8575f56d7 (fork PR 55, main 41dbc1ad9 merged in)"
ev_def r56-b9ba d7dddef4e1593096804b247bb83bea9d93b25c8b "fork:b9baf1ff80edbd74af6aa072bb764bbeb95d0c98" \
  "fix-root-entry-rfixed b9baf1ff8 (fork PR 56, main 41dbc1ad9 merged in)"
ev_def rbf-1ee3 281a03d1fbb0ce0e97115571e99b90737334d038 "fork:1ee3820eca890ca9fbb75bf0afae60cdeada4250" \
  "fix-rb-fastpath-acquire 1ee3820ec (fork PR 58, main 41dbc1ad9 merged in)"
ev_def p52rbf-1ee3 651c9c68a712a04fe9f8d24100ada19b106da7a8 \
  "fork:a925ba3fe24d1aea7a699d293d681a1b4a5da251 + fork:1ee3820eca890ca9fbb75bf0afae60cdeada4250" \
  "fix-src-acq-window + fix-rb-fastpath-acquire (fork PRs 52 and 58, on main 41dbc1ad9)"
ev_def p79-78a3 4adab76d3d4d93a098115ec8f34c12af559c33c7 "fork:78a3ff44a8603af47d87ad5615a1fe4ec46b7e27" \
  "fix-cc-stack-lifetime 78a3ff44a (fork PR 79, main 41dbc1ad9 merged in)"
ev_def ccj-main-41db 2c93ba6b0518c3a9708a63ceeab0e7d8470ec1c7 \
  "up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202 + fork:2956b8626e7588a839531b46aab30a04288c88a6" \
  "upstream main 41dbc1ad9 + probe-cc-join (test only)"
ev_def ccj-pr79-41db a376dcf7a37fee4e6dfb8ab67b5f42aa4a254b95 \
  "fork:78a3ff44a8603af47d87ad5615a1fe4ec46b7e27 + fork:ba233082d975254eae3ccb98299c0db33b6efe39" \
  "fix-cc-stack-lifetime 78a3ff44a (fork PR 79) + probe-cc-join-pr79 (test only)"
ev_def weak-80de 71eca3e95e1fd1762c30ae4181ee59c9a9b580dd "fork:80de01a21e7fd34f84167fb049615f20640034eb" \
  "cc-suspects-weakcells 80de01a21 (fork PR 36, rebased onto main 41dbc1ad9)"

# --- lgc-tospace-entry/: fork PRs 83 and 82 at their heads (each with upstream main 41dbc1ad9 merged in), and the two
#     merged, for the stress test of cross-task reads during the owner's collections
ev_def t83-e56d 38d978e26c1412df214c957bb9d44b04c96bea3f "fork:e56dced85e8d37065569eae71733de101f4a9327" \
  "fix-lgc-tospace-entry e56dced85 (fork PR 83, main 41dbc1ad9 merged in)"
ev_def s82-83fb e6ff5f679c38a770b63e0512030c5d6bdf6d0966 "fork:83fbbe534f5019a2fbf7f9197feef79c7eaf958d" \
  "fix-cc-chain-suspect 83fbbe534 (fork PR 82, main 41dbc1ad9 merged in)"
ev_def s82t83-41db 0c500d0ce2f64b569804885069c14346e7815342 \
  "fork:83fbbe534f5019a2fbf7f9197feef79c7eaf958d + fork:e56dced85e8d37065569eae71733de101f4a9327" \
  "fix-cc-chain-suspect + fix-lgc-tospace-entry (fork PRs 82 and 83, on main 41dbc1ad9)"

# --- fork heads that moved after the block above, and new fork PRs (2026-12-28). Fork PRs 52 and 57 since 2026-12-24:
#     the read barrier's slow path loads the field before it tests the suspect bit (57 rebuilt on the new 52); fork PRs
#     83 to 87. findings/src-acq/, cas-forwarded/, header-atomics/, rb-fastpath/, lgc-tospace-entry/, cc-filter-depth/,
#     dbg-heartbeat-walk/, vibe-ignored-cas/ and parallel-clear-nolgc/ run these. The definitions above stay for the
#     results made with them.
ev_def up-45d6 9daa86063da3469cd6a67fef81d324036a39f9c7 "up:45d66a4e02212a4f142479490f28f71154cbd059" "upstream main 45d66a4e0 (PR 296's merge)"
ev_def p52-1603 83838025b0003e74dc4d29cbdc688ceebf9af0d2 "fork:16033e4205be0d3e269068fa00f3031da5c55451" \
  "fix-src-acq-window 16033e420 (fork PR 52, on main 41dbc1ad9)"
ev_def f57-b964 63f70afdd4f92d98e52876c905e96e72da9485b3 "fork:b964d1d1183a6f731968762bf2491ded233aec05" \
  "fix-cas-forwarded b964d1d11 (fork PR 57: two commits on fork PR 52 16033e420)"
ev_def d52-1603 6156d712dc65c49de2692abb1883fce59956a24a \
  "fork:16033e4205be0d3e269068fa00f3031da5c55451 + fork:39f5190216cc57837184eb8d21dd69c9a6c8f65f" \
  "fork PR 52 16033e420 + a delay before each write-back of a moved address (probe41-delay-52, test only)"
ev_def dfold-b964 edc5344744ef54ad576b016ef70066fff2d68f60 \
  "fork:b964d1d1183a6f731968762bf2491ded233aec05 + fork:50ff9c540e9603d9042c2aa422a506b07aa27bf6" \
  "fork PR 57 b964d1d11 + the same delay (probe41-delay-57, test only)"
ev_def hdr52-1603 b31a24e4922c77c3fe0d0484a2e4b3229470957e \
  "fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87 + fork:16033e4205be0d3e269068fa00f3031da5c55451" \
  "fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52, on main 41dbc1ad9)"
ev_def p52rbf-1603 71c0c712e0904845f6f73e907f3726514e0de44e \
  "fork:16033e4205be0d3e269068fa00f3031da5c55451 + fork:1ee3820eca890ca9fbb75bf0afae60cdeada4250" \
  "fix-src-acq-window + fix-rb-fastpath-acquire (fork PRs 52 and 58, on main 41dbc1ad9)"
ev_def t83-c259 bf58f72afcc7d885b4bdcf8b54a986eeae13aa6a "fork:c259c8eb999975cc63914a699e87de2c24351cb8" \
  "fix-lgc-tospace-entry c259c8eb9 (fork PR 83, one commit on main 45d66a4e0)"
ev_def t83p52-45d6 3756db015f83c772443a823d47977c1328e9a2b5 \
  "fork:c259c8eb999975cc63914a699e87de2c24351cb8 + fork:16033e4205be0d3e269068fa00f3031da5c55451" \
  "fix-lgc-tospace-entry + fix-src-acq-window (fork PRs 83 and 52, on main 45d66a4e0)"
ev_def t83v1-45d6 b7a77e2f0ad366cedb1ac4bbc5df73d6949e52c4 \
  "up:45d66a4e02212a4f142479490f28f71154cbd059 + fork:e56dced85e8d37065569eae71733de101f4a9327" \
  "upstream main 45d66a4e0 + fork PR 83's first version e56dced85"
ev_def s82-45d6 5410c1214b6055764f26152d8792cb26e2941309 \
  "up:45d66a4e02212a4f142479490f28f71154cbd059 + fork:83fbbe534f5019a2fbf7f9197feef79c7eaf958d" \
  "upstream main 45d66a4e0 + fix-cc-chain-suspect 83fbbe534 (fork PR 82)"
ev_def s82t83-45d6 f5d36008b47cd3994a146307fcfff615b8dac2d3 \
  "fork:c259c8eb999975cc63914a699e87de2c24351cb8 + fork:83fbbe534f5019a2fbf7f9197feef79c7eaf958d" \
  "fix-lgc-tospace-entry + fix-cc-chain-suspect (fork PRs 83 and 82, on main 45d66a4e0)"
ev_def dbghb-45d6 35f560af481f6ba6fb6a4da38b63fbd8cd6f08eb \
  "up:45d66a4e02212a4f142479490f28f71154cbd059 + fork:80954c8309fd40b28725988efa688af473f752fe" \
  "upstream main 45d66a4e0 + fix-dbg-heartbeat-walk 80954c830 (fork PR 84)"
ev_def ccfd-45d6 9fa3c72a246549ed87c308aa81e9f7fe72ec17d7 \
  "up:45d66a4e02212a4f142479490f28f71154cbd059 + fork:2b94ac9dedd3d99e745643c108b244dd2aca0d5f" \
  "upstream main 45d66a4e0 + fix-cc-filter-depth 2b94ac9de (fork PR 85)"
ev_def vcas-1989 4a9a562eacb3d0a750cc836176cdd0c9e6ff98f8 "fork:198904085fc069bb0337cf26d614e30c16827579" \
  "fix-vibe-arm64-ignored-cas 198904085 (fork PR 86, one commit on main 45d66a4e0)"
ev_def pcl-e882 c58b7ead5ea750400f02fdd300d23476b08f8017 "fork:e8823b2b6e1787e0ec152a4481843911950d10bd" \
  "fix-parclear-no-lgc e8823b2b6 (fork PR 87, one commit on main 45d66a4e0)"
ev_def pcl-2129 a2708579606435f73f947a83d2bd398bbd5cb4e7 "fork:2129a7cbfb0240054f172dcf17827141e598b6ad" \
  "fix-parclear-runtime 2129a7cbf (fork PR 88, the same fix in the runtime, one commit on main 45d66a4e0)"
ev_def seqloop 55aca6e7e1f0e2fd45abfd92ccca23d60019995e "fork:5f2400600d8257251535b1129f8d9f0fbae07f18" \
  "fix-seqcopy-barrier 5f2400600 (fork PR 60, one commit on main 45d66a4e0)"

# --- more definitions from a file, sourced last so that they win (./ev watch redefines main as upstream main's
#     head this way, for the folders' run.sh)
if [ -n "${EV_REFS_EXTRA:-}" ]; then . "$EV_REFS_EXTRA"; fi

# --- TEMPORARY (branch tmp-rest3305, not for merging): the folders' names, on upstream main 330541cb9 (the last definition counts)
ev_def up-1928 7c61b88073334cbef83245a64e9f3ca370147099 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1" "upstream main 330541cb9"
ev_def up-41db 7c61b88073334cbef83245a64e9f3ca370147099 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1" "upstream main 330541cb9"
ev_def up-45d6 7c61b88073334cbef83245a64e9f3ca370147099 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1" "upstream main 330541cb9"
ev_def ebr 86068484feefaf665ef3e27535a81b52c5c52ec3 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:227c5c596fb4b64c67efc1852200c76812cb766f" "upstream main 330541cb9 + fork PR 39"
ev_def p52-1603 9faff38a3d8ddf5b450fe8c4b7068e1eaff92e03 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:16033e4205be0d3e269068fa00f3031da5c55451" "upstream main 330541cb9 + fork PR 52"
ev_def f57-b964 f3fbf9093e2e4170c70d9045ec26d82d6e72acec "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:b964d1d1183a6f731968762bf2491ded233aec05" "upstream main 330541cb9 + fork PR 57"
ev_def d52-1603 5c2f0f81ff7d195a485fb21b22b0319ba7c99f33 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:16033e4205be0d3e269068fa00f3031da5c55451 + fork:39f5190216cc57837184eb8d21dd69c9a6c8f65f" "upstream main 330541cb9 + fork PR 52 + delay"
ev_def dfold-b964 acb04b2a42bf709bf6b94488c6fb057436a5a780 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:b964d1d1183a6f731968762bf2491ded233aec05 + fork:50ff9c540e9603d9042c2aa422a506b07aa27bf6" "upstream main 330541cb9 + fork PR 57 + delay"
ev_def rbf-1ee3 d7562dab479539be194bdc645469dd33e6dc5ad9 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:1ee3820eca890ca9fbb75bf0afae60cdeada4250" "upstream main 330541cb9 + fork PR 58"
ev_def p52rbf-1603 6a4ad46848e5cb175ee6f5638dfc8053d0b7eeb3 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:16033e4205be0d3e269068fa00f3031da5c55451 + fork:1ee3820eca890ca9fbb75bf0afae60cdeada4250" "upstream main 330541cb9 + fork PRs 52 and 58"
ev_def hdr-74b8 d7faf3fe6527f3cb7c94646ca278326ac7e8a3fd "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87" "upstream main 330541cb9 + fork PR 54"
ev_def hdr52-1603 faf653055e68184ed2bf50973a171fbd45f8cdd9 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87 + fork:16033e4205be0d3e269068fa00f3031da5c55451" "upstream main 330541cb9 + fork PRs 54 and 52"
ev_def w55-8575 fb5e58cbb3f41b191b29a4c7b2ede6475d65342d "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:8575f56d75987cd5d44c2d21f7e0ea072f75250f" "upstream main 330541cb9 + fork PR 55"
ev_def r56-b9ba 65bc21c0a0e6320d6eb32f5a7037b2f1cc7d76b3 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:b9baf1ff80edbd74af6aa072bb764bbeb95d0c98" "upstream main 330541cb9 + fork PR 56"
ev_def t83-c259 05ded75f95f8dab943b4ae12c4db39470bd9339a "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:c259c8eb999975cc63914a699e87de2c24351cb8" "upstream main 330541cb9 + fork PR 83"
ev_def s82-45d6 814dbb7ab40f130ae315e9843c1980a9ceec1305 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:83fbbe534f5019a2fbf7f9197feef79c7eaf958d" "upstream main 330541cb9 + fork PR 82"
ev_def s82t83-45d6 1338094ec8e19a890a4189e6a4ba1f3592bc1f12 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:c259c8eb999975cc63914a699e87de2c24351cb8 + fork:83fbbe534f5019a2fbf7f9197feef79c7eaf958d" "upstream main 330541cb9 + fork PRs 83 and 82"
ev_def t83p52-45d6 1806a597d237e5b692fb59aca0c7ba2f3cad53fe "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:c259c8eb999975cc63914a699e87de2c24351cb8 + fork:16033e4205be0d3e269068fa00f3031da5c55451" "upstream main 330541cb9 + fork PRs 83 and 52"
ev_def t83v1-45d6 647cde05c3287610d866aea8be7734b00785b8da "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:e56dced85e8d37065569eae71733de101f4a9327" "upstream main 330541cb9 + fork PR 83's first version"
ev_def vcas-1989 064408d04f7455984355794ae437a23b4e2ed022 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:198904085fc069bb0337cf26d614e30c16827579" "upstream main 330541cb9 + fork PR 86"
ev_def pcl-e882 d49a4db7a547708165141598ea0db55a751281f1 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:e8823b2b6e1787e0ec152a4481843911950d10bd" "upstream main 330541cb9 + fork PR 87"
ev_def pcl-2129 cc456d7b2beb2e0d5c5c0cb3ce48f3dd1d311554 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:2129a7cbfb0240054f172dcf17827141e598b6ad" "upstream main 330541cb9 + fork PR 88"
ev_def lh-plain f8fc6d0f55edcd4bb85bb38649b36b53d21c261d "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:fe9104409642f6add51b0c4e1f15c8dc34e1c50b" "upstream main 330541cb9 + PR 71's probe, before its CAS"
ev_def lh-cas c35ac1db2c7dde6413d6b96d43e44b83fcc4e666 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:a0504130c2d9db39b8e9062ac925690670b0b954 + fork:fe9104409642f6add51b0c4e1f15c8dc34e1c50b" "upstream main 330541cb9 + fork PR 71 + its probe"
ev_def p59 da64c8e546f80f441eb0e92a24dcf38f277a61a3 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:1ee3820eca890ca9fbb75bf0afae60cdeada4250 + fork:6e7b6072aad54df341b6f5e011ab07a13da2e436" "upstream main 330541cb9 + fork PRs 58 and 59"
ev_def p71 0ea0154e8478005767a4df28c1100d7b638a86e8 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:a0504130c2d9db39b8e9062ac925690670b0b954" "upstream main 330541cb9 + fork PR 71"
ev_def c11 c9cb30956d076ee3b6fe39ef70ac9a1a4c838f8e "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:6d6bce308545066b5691708ef5761d6b63faf048 + fork:123aa3e4784338f6f5174783f8589f3ae961b552 + fork:f99df0145d54e2075079906f8166fa6284d2e55d + fork:efca52cf1f543b86553147963e2dafa105d8c15c + fork:ade6213b3ff9f9995931b88fa003f04cd32b0f05 + fork:7ce611d3fa439918d18056a10bef82fcdc146ac7 + fork:04b367cf26886d771dccfce9364fe7b30a95e364" "upstream main 330541cb9 + fork PRs 48, 67-70, 72, 73 together"

# --- TEMPORARY (branch tmp-alts, not for merging): approaches the fork PRs reject, built for comparison, on upstream main 330541cb9
ev_def a52r 681835c6bcdb820736df25dac409ae3a7181a0b7 "fork:9673348095c57e41c4ac1613d5aac4d86e8b6ee7" "PR 52 alternative: retire every from-space chunk"
ev_def a52v 6a2e658319ec3042a1729ba047da2ec410828423 "fork:c3e782cf1f5dba236acaf6bd7d9e0a68d8aecdfd" "PR 52 alternative: check the field again after pinning"
ev_def a52b bda30cae10634690385690b5d4de0b7dbc04e251 "fork:ef7dfd8234a345be60c0f4c2637620ec3aa91886" "PR 52 alternative: both of these"
ev_def a52d 1c94ec954bd28bc766f46394594357e6fdff9b5a "fork:b1d9b2d3a023f457235bd348b9f5286730fb5f0b" "PR 52 alternative: deletion barrier"
ev_def a18 ebe06b1d0b0d309e135a785f4591f2cb37b7c946 "fork:7e4c26e2030d4dcceaf2079c11ec4661e9b29746" "PR 18 alternative: free at once"
ev_def a56 5617dfb92a7fae687b9ac0369ed3870934485a53 "fork:e7991935f2d54be72df3267cb0e3faac5f380def" "PR 56 alternative: entry on any header change"
ev_def a58m 7685159503e1f2ed7c0cb2515b5d7f8a66d4fd2c "fork:f3dd56bf47765f9c9085865b1d61af452f8a9544" "PR 58 alternative: membarrier in the writer"
ev_def a59p 25b9367b8423bae00e7c58d7647c369dcce21a52 "fork:867d380652f7a280e6256c90d1d6bb0a7688c3f3" "PR 59 as a compiler primitive"
ev_def a59f 99175206c7f5a9b9b0b7c1192f6ab85e0b779d58 "fork:c4e1932a3752f97ee838d11954c7df056680994a" "PR 59 alternative: release fence and relaxed store"
ev_def a67 ce043c7e0c4ea34419548b13af47ed87af26b6a2 "fork:bce2e57b5c8a998a018c5b352916fe5387009381" "PR 67 alternative: release store"
ev_def a69 3ad2a49ffab7fab1f871e097c02a210d37b1c399 "fork:e9020fc507f309155c77c7950ae044cc1e843d3c" "PR 69 + acquire load in HM_getLevelHead"
ev_def p67 aa57a26348d30d4a6a0fcae26a557f69f7aa486f "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:123aa3e4784338f6f5174783f8589f3ae961b552" "upstream main 330541cb9 + fork PR 67"
ev_def p69 7d47d50522c32aebe11a65e7de6daa4013d0b8a6 "up:330541cb91e1e3aed2499f6619ac0942d126f7b1 + fork:efca52cf1f543b86553147963e2dafa105d8c15c" "upstream main 330541cb9 + fork PR 69"
# issue 310's options
ev_def a310s 48760843b5c62ef56ab5d4995a8643eba83d9647 "fork:919aab829fe27cb874186f8bf91f899f7f092341" "issue 310: runtime version of PR 297"
ev_def a310k fc34845f146772f8f6434ce03188ae1f62ab8360 "fork:a71ef96aa41b11b37f016490eafe9e75e027a186" "issue 310: the depth-0 check"
ev_def a310n 721c15e5051c86f9a2b3f8b6266b0fa63d846685 "fork:b38f20ba1d9076f3d252dd35db53cea0a7374d80" "issue 310: never resume in a shallower chunk"
ev_def a310e b41eb1d37b97a70f60779f31665678c8fc297ef8 "fork:dc8087efeff67d9f008ec453f51c23c4c6bf9388" "issue 310: a fresh chunk at every fork"
ev_def a58d 01000640668ccf40e4edcaf432eda6ef46bf942d "fork:3f636520527a4c8652db5c66667df55f27ee65f9" "PR 58 alternative: an address dependency in vibe-arm64"
ev_def pr10 61ebca4e2e26d979bf1c0a8d702ecd9d240b45a1 "fork:a7d5f24a8ae2ddec4f130b12b263fbc0e46b8e7e" "fork PR 10's head"
# older mains under names of their own (up-41db and up-45d6 above are redefined as 330541cb9)
ev_def old41 36c0dfdb76bed52e363d310f06530d98f73eb333 "up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202" "upstream main 41dbc1ad9"
ev_def old45 9daa86063da3469cd6a67fef81d324036a39f9c7 "up:45d66a4e02212a4f142479490f28f71154cbd059" "upstream main 45d66a4e0"
ev_def old78 45c8de2e57481fcca47800921a25874e7457645f "up:78177114ad3defe38188999c3ab511a945822421" "upstream main 78177114a"

# --- TEMPORARY (branch tmp-276, not for merging): upstream PR 276 on PO_workList, and the upstream main it is merged with
ev_def up-cb1d b348d7c53b253291a4c6bd5e628e055d6d215b61 "up:cb1dd50de67891c284026e98b85c77c8dedb4025" "upstream main cb1dd50de (PR 323's merge)"
ev_def p276 b81c309e1b54a6ad8d40a1369d6f2ca2c44ff18e "fork:27fbb9fde9d47d1182576d2b8fbb02f8fc5cff43" "upstream PR 276 on PO_workList"
