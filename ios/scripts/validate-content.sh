#!/bin/sh
# Checks every lesson JSON file (schema, answer indexes, 6 questions per lesson, "why" text, unique IDs, ...).
# Runs the ContentValidatorTests unit tests on a simulator. Usage: ios/scripts/validate-content.sh
set -e
cd "$(dirname "$0")/.."
DEVICE="${DEVICE:-iPhone 17}"
xcodebuild -project PencilPath.xcodeproj -scheme PencilPath \
  -destination "platform=iOS Simulator,name=$DEVICE" \
  -only-testing:PencilPathTests/ContentValidatorTests test 2>&1 \
  | grep -E "Content problems|g[0-9]-u[0-9]+\.json|error:|passed|failed|TEST (SUCCEEDED|FAILED)"
