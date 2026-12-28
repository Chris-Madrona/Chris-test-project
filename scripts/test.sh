#!/bin/bash
# Usage: scripts/test.sh [unit|ui|all]   (default: all, which runs both at once)
# UI screenshots and a recording are saved to build/media.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib.sh

suite="${1:-all}"
case "$suite" in unit | ui | all) ;; *) echo "Usage: $0 [unit|ui|all]" >&2; exit 2 ;; esac

udids=($(iphone_udids))
unit_device="${udids[0]}"
ui_device="${udids[1]:-${udids[0]}}"
rm -rf build/unit.xcresult build/ui.xcresult build/media
mkdir -p build/media

xcode() {
  xcodebuild "$@" -project RankerApp.xcodeproj -scheme RankerApp \
    -derivedDataPath build/DerivedData -parallel-testing-enabled NO CODE_SIGNING_ALLOWED=NO -quiet
}

run_unit() {
  xcode test-without-building -destination "id=$unit_device" \
    -only-testing:RankerAppTests -resultBundlePath build/unit.xcresult
}

run_ui() {
  local status=0 recorder
  xcrun simctl bootstatus "$ui_device" -b
  xcrun simctl io "$ui_device" recordVideo --codec h264 --force build/media/flow.mp4 &
  recorder=$!
  xcode test-without-building -destination "id=$ui_device" \
    -only-testing:RankerAppUITests -resultBundlePath build/ui.xcresult || status=$?
  kill -INT "$recorder" 2>/dev/null || true
  wait "$recorder" || true
  python3 scripts/export-screenshots.py build/ui.xcresult build/media || status=1
  return "$status"
}

xcode build-for-testing -destination "id=$unit_device"

case "$suite" in
  unit) run_unit ;;
  ui) run_ui ;;
  all)
    if [[ "$unit_device" == "$ui_device" ]]; then
      run_unit
      run_ui
    else
      run_unit & unit_job=$!
      ui_status=0; run_ui || ui_status=$?
      wait "$unit_job"
      [[ "$ui_status" == 0 ]]
    fi ;;
esac
echo "Passed: $suite"
