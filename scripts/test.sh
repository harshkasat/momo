#!/bin/bash
# Runs the unit tests. With Command Line Tools only (no Xcode), Swift Testing lives outside the
# default search path, so point the compiler and the linker at it.
set -euo pipefail
cd "$(dirname "$0")/.."

FW=/Library/Developer/CommandLineTools/Library/Developer/Frameworks
# The Testing + Foundation cross-import overlay is missing from Command Line Tools, so turn overlays off.
swift test \
  -Xswiftc -F -Xswiftc "$FW" \
  -Xswiftc -Xfrontend -Xswiftc -disable-cross-import-overlays \
  -Xlinker -F -Xlinker "$FW" \
  -Xlinker -rpath -Xlinker "$FW" \
  "$@"
