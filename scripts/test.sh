#!/bin/bash
# Run the unit tests on the simulator. Extra arguments go to xcodebuild.
set -euo pipefail
source "$(dirname "$0")/env.sh"
xcodegen generate --quiet
xcodebuild -project Milestone.xcodeproj -scheme Milestone -destination "$SIM_DEST" \
  -derivedDataPath build -parallel-testing-enabled NO -collect-test-diagnostics never "$@" test | grep -E "error:|✘|✔ Test run|\*\* TEST" || true
