#!/bin/bash
# Usage: scripts/test.sh [unit|ui|drag|all]   (default: all)
#   unit  Unit tests on this Mac, then compiles the app and UI tests for iOS. No simulator.
#   ui    The walkthrough in a simulator, without the drag test. Saves screenshots and a clip of each
#         test to build/media.
#   drag  Only the test that drags an item to a new rank. Adds its media to build/media.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib.sh

suite="${1:-all}"
case "$suite" in unit | ui | drag | all) ;; *) echo "Usage: $0 [unit|ui|drag|all]" >&2; exit 2 ;; esac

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

# Usage: ui_attempt <first|last> <options that choose the tests>
ui_attempt() {
  local status=0
  rm -rf build/ui.xcresult
  xcrun simctl bootstatus "$ui_device" -b
  # The scheme tells Xcode to record every UI test, even ones that pass.
  xcode test-without-building -destination "id=$ui_device" \
    "${@:2}" -resultBundlePath build/ui.xcresult || status=$?
  if [[ "$status" != 0 ]]; then
    show_failures build/ui.xcresult
    python3 scripts/export-media.py --failed "$1-attempt" build/ui.xcresult build/media ||
      echo "::warning::Could not keep the $1 attempt's recording"
    # Making clips is slow, so don't do it for an attempt that's about to be replaced.
    [[ "$1" == last ]] || return "$status"
  fi
  python3 scripts/export-media.py build/ui.xcresult build/media || status=1
  return "$status"
}

# Slow CI machines sometimes fail to start the test at all, so try twice. The warning keeps
# retries visible: a test that often needs one should be fixed.
run_ui() {
  rm -rf build/media
  local tests=(-only-testing:RankerAppUITests -skip-testing:RankerAppUITests/ReorderUITests)
  ui_attempt first "${tests[@]}" && return
  echo "::warning::The UI test failed once and is being retried"
  ui_attempt last "${tests[@]}"
}

# CI's simulators sometimes miss the drag (#10). It gets one attempt, so every miss shows.
run_drag() { ui_attempt last -only-testing:RankerAppUITests/ReorderUITests; }

prepare_ui() {
  local udids
  udids="$(iphone_udids)"
  ui_device="${udids%%$'\n'*}"
  xcode build-for-testing -destination "id=$ui_device"
}

case "$suite" in
  unit)
    run_unit
    xcode build-for-testing -destination "generic/platform=iOS Simulator" ;;
  ui)
    prepare_ui
    run_ui ;;
  drag)
    prepare_ui
    run_drag ;;
  all)
    prepare_ui
    run_unit & unit_job=$!
    ui_status=0; run_ui || ui_status=$?
    run_drag || ui_status=$?
    wait "$unit_job"
    [[ "$ui_status" == 0 ]] ;;
esac
echo "Passed: $suite"
