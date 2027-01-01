#!/usr/bin/env bash
# TEMPORARY (branch tmp-u32): ../u32-loss/run.sh, which goes by the folder's name.
U32_FOLDER=u32-heartbeat exec "$(cd "$(dirname "$0")" && pwd)/../u32-loss/run.sh"
