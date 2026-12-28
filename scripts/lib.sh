# Shared helpers. Source this file; don't run it.

# Use the full Xcode even when Command Line Tools are selected.
if [[ -z "${DEVELOPER_DIR:-}" && "$(xcode-select -p 2>/dev/null)" == *CommandLineTools* ]]; then
  export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
fi

# Prints the UDIDs of iPhone simulators on the newest installed iOS, numbered models first.
iphone_udids() {
  xcrun simctl list devices available --json | python3 -c '
import json, re, sys
found = []
for runtime, devices in json.load(sys.stdin)["devices"].items():
    match = re.search(r"iOS-(\d+)-(\d+)", runtime)
    if match:
        version = tuple(map(int, match.groups()))
        found += [(version, d["name"], d["udid"]) for d in devices if d["name"].startswith("iPhone")]
if not found:
    sys.exit("No iPhone simulator found. Install one in Xcode > Settings > Components.")
newest = max(f[0] for f in found)
found = [f for f in found if f[0] == newest]
found.sort(key=lambda f: (not re.match(r"iPhone \d+$", f[1]), f[1]))
print("\n".join(f[2] for f in found))'
}
