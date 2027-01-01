#!/usr/bin/env bash
# TEMPORARY (branch tmp-mm3305): ../mm-start/suite.sh for this folder.
exec "$(cd "$(dirname "$0")" && pwd)/../mm-start/suite.sh" mm-suite-25 gcs-25 suite
