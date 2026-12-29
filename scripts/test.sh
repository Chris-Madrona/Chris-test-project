#!/bin/bash
# Usage: scripts/test.sh [unit|ui|all]   (default: all)
#   unit  Unit tests on this Mac, then compiles the app and UI tests for iOS. No simulator.
#   ui    The walkthrough in a simulator. Saves screenshots and a recording to build/media.
#         Set RECORD=0 to skip the recording.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib.sh

suite="${1:-all}"
case "$suite" in unit | ui | all) ;; *) echo "Usage: $0 [unit|ui|all]" >&2; exit 2 ;; esac

xcode() {
  xcodebuild "$@" -project RankerApp.xcodeproj -scheme RankerApp \
    -derivedDataPath build/DerivedData -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO -quiet
}

# xcodebuild -quiet hides why a test failed, so print it.
show_failures() {
  xcrun xcresulttool get test-results summary --path "$1" --compact | python3 -c '
import json, sys
for failure in json.load(sys.stdin).get("testFailures", []):
    print("FAILED", failure.get("testName"), "-", failure.get("failureText"))' || true
}

run_unit() { xcrun swift test --scratch-path build/swiftpm; }

ui_attempt() {
  local status=0 recorder=""
  rm -rf build/ui.xcresult
  xcrun simctl bootstatus "$ui_device" -b
  if [[ "${RECORD:-1}" == 1 ]]; then
    xcrun simctl io "$ui_device" recordVideo --codec h264 --force build/flow-full.mp4 &
    recorder=$!
  fi
  xcode test-without-building -destination "id=$ui_device" \
    -only-testing:RankerAppUITests -resultBundlePath build/ui.xcresult || status=$?
  if [[ -n "$recorder" ]]; then
    kill -INT "$recorder" 2>/dev/null || true
    wait "$recorder" || true
    avconvert --source build/flow-full.mp4 --output build/media/flow.mp4 --preset Preset960x540 --replace ||
      cp build/flow-full.mp4 build/media/flow.mp4
  fi
  [[ "$status" == 0 ]] || show_failures build/ui.xcresult
  python3 scripts/export-screenshots.py build/ui.xcresult build/media || status=1
  return "$status"
}

# Slow CI machines sometimes fail to start the test at all, so try twice. The warning keeps
# retries visible: a test that often needs one should be fixed.
run_ui() {
  ui_attempt && return
  echo "::warning::The UI test failed once and is being retried"
  ui_attempt
}

prepare_ui() {
  local udids
  udids="$(iphone_udids)"
  ui_device="${udids%%$'\n'*}"
  rm -rf build/media
  mkdir -p build/media
  xcode build-for-testing -destination "id=$ui_device"
}

case "$suite" in
  unit)
    run_unit
    xcode build-for-testing -destination "generic/platform=iOS Simulator" ;;
  ui)
    prepare_ui
    run_ui ;;
  all)
    prepare_ui
    run_unit & unit_job=$!
    ui_status=0; run_ui || ui_status=$?
    wait "$unit_job"
    [[ "$ui_status" == 0 ]] ;;
esac
echo "Passed: $suite"
