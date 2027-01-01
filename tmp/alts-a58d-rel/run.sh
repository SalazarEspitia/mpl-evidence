#!/usr/bin/env bash
# TEMPORARY (branch tmp-alts).
exec "$(cd "$(dirname "$0")" && pwd)/../mr-base/suite.sh" alts-a58d-rel a58d rel
