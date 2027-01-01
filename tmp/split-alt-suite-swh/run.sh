#!/usr/bin/env bash
# TEMPORARY (branch tmp-st10): ../split-prog/split.sh for this folder.
exec "$(cd "$(dirname "$0")" && pwd)/../split-prog/split.sh" split-alt-suite-swh split-alt-suite-swh suite both swh
