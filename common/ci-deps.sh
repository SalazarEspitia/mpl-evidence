#!/usr/bin/env bash
# CI only: install what a job needs on a GitHub-hosted runner (with sudo apt-get on Linux, brew on macOS).
# People running ./ev on their own machine install these themselves (README, "Running it yourself").
#
# Usage: common/ci-deps.sh build|run
#   build  what building MPL needs: MLton, GMP, gcc and GNU make. Linux x86-64 as upstream's ci.yml (apt's mlton
#          libgmp-dev gcc make); Linux Arm the same, but MLton from its own release, which Ubuntu doesn't package
#          for arm64 (MLTON_URL; checked against MLTON_SHA256 when that is set); macOS as upstream's README (brew's
#          mlton make gmp).
#   run    what compiling and running the programs needs once the compilers are built: GMP, gcc, make, and on
#          Linux binutils (addr2line, for the crash frames) and GNU time (/usr/bin/time -v, for exact peaks).
set -eu
WHAT=${1:?usage: common/ci-deps.sh build|run}
MLTON_URL=${MLTON_URL:-https://github.com/MLton/mlton/releases/download/on-20241230-release/mlton-20241230-1.arm64-linux.ubuntu-24.04-arm_glibc2.39.tgz}

apt_install() { sudo apt-get update -q; sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -q "$@"; }

mlton_release() {
  local d=${RUNNER_TEMP:-/tmp}/mlton t
  curl -fsSL --retry 3 -o "$d.tgz" "$MLTON_URL"
  if [ -n "${MLTON_SHA256:-}" ]; then echo "$MLTON_SHA256  $d.tgz" | sha256sum -c -; fi
  mkdir -p "$d"
  tar -xzf "$d.tgz" -C "$d" --strip-components=1
  for t in mlton mllex mlyacc; do
    [ -x "$d/bin/$t" ] || { echo "ci-deps.sh: no bin/$t in MLton's release archive; its layout:" >&2; find "$d" -maxdepth 2 | head -40 >&2; exit 1; }
  done
  if [ -n "${GITHUB_PATH:-}" ]; then echo "$d/bin" >> "$GITHUB_PATH"; fi
  echo "MLton: $d/bin ($("$d/bin/mlton" 2>&1 | head -1))"
}

case "$(uname -s)-$(uname -m)-$WHAT" in
  Linux-x86_64-build) apt_install mlton libgmp-dev gcc make binutils time ;;
  Linux-aarch64-build) apt_install libgmp-dev gcc make binutils time; mlton_release ;;
  Linux-*-run) apt_install libgmp-dev gcc make binutils time ;;
  Darwin-*-build) brew install mlton make gmp ;;
  Darwin-*-run) brew install gmp ;;
  *) echo "ci-deps.sh: nothing known for $(uname -s) $(uname -m) ($WHAT)" >&2; exit 2 ;;
esac
