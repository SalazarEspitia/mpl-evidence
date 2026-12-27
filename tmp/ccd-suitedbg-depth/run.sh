#!/usr/bin/env bash
# TEMPORARY (branch tmp-ccd): ../ccd-loss/run.sh, which goes by the folder's name.
CCD_FOLDER=ccd-suitedbg-depth exec "$(cd "$(dirname "$0")" && pwd)/../ccd-loss/run.sh"
