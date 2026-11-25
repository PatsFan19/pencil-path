#!/bin/sh
# Captures App Store screenshots on the two required sizes: a 6.9-inch iPhone and a 13-inch iPad.
# Usage: ios/scripts/store-screenshots.sh [output-folder]   (default: ios/store-screenshots)
set -e
cd "$(dirname "$0")/.."
OUT="$(cd "${1:-store-screenshots}" 2>/dev/null && pwd || (mkdir -p "${1:-store-screenshots}" && cd "${1:-store-screenshots}" && pwd))"
for DEVICE in "iPhone 17 Pro Max" "iPad Pro 13-inch (M5)"; do
  echo "Capturing on $DEVICE..."
  # Clean status bar for the App Store: 9:41, full battery, full signal.
  xcrun simctl boot "$DEVICE" 2>/dev/null || true
  xcrun simctl status_bar "$DEVICE" override --time "9:41" --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 2>/dev/null || true
  TEST_RUNNER_PP_SCREENSHOT_DIR="$OUT" TEST_RUNNER_PP_DEVICE_NAME="$(echo "$DEVICE" | tr -cd '[:alnum:]')" \
    xcodebuild -project PencilPath.xcodeproj -scheme PencilPath \
    -destination "platform=iOS Simulator,name=$DEVICE" \
    -only-testing:PencilPathUITests/StoreScreenshotTests test 2>&1 | grep -E "passed|failed|error:" || true
done
echo "Screenshots saved in $OUT"
