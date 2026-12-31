#!/bin/bash
# Usage: scripts/preview.sh <PR number>
# Builds that PR in a separate folder and opens it in the simulator. Your working copy is untouched.
set -euo pipefail
[[ "${1:-}" =~ ^[0-9]+$ ]] || { echo "Usage: $0 <PR number>" >&2; exit 2; }
cd "$(dirname "$0")/.."
source scripts/lib.sh

folder="$HOME/Library/Caches/RankerApp-previews/pr-$1"
git fetch -q origin "pull/$1/head"
commit="$(git rev-parse FETCH_HEAD)"
if [[ -d "$folder" ]]; then
  git -C "$folder" checkout -q --detach "$commit"
else
  git worktree prune
  git worktree add -q --detach "$folder" "$commit"
fi

device="$(iphone_udids | head -1)"
xcodebuild build -project "$folder/RankerApp.xcodeproj" -scheme RankerApp -destination "id=$device" \
  -derivedDataPath "$folder/build/DerivedData" CODE_SIGNING_ALLOWED=NO -quiet
xcrun simctl bootstatus "$device" -b
# Xcode 27 replaced the Simulator app with Device Hub. Install the app even if neither opens.
device_hub="$(xcode-select -p)/../Applications/DeviceHub.app"
if [[ -d "$device_hub" ]]; then
  open -a "$device_hub" "devices://device/open?id=$device"
else
  open -a "$(xcode-select -p)/Applications/Simulator.app"
fi || echo "Couldn't open the simulator window. Open it from Xcode to see the app." >&2
xcrun simctl install "$device" "$folder/build/DerivedData/Build/Products/Debug-iphonesimulator/RankerApp.app"
xcrun simctl launch --terminate-running-process "$device" app.ranker.RankerApp
echo "PR #$1 is open in the simulator."
