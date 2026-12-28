#!/usr/bin/env python3
"""Copies the named screenshots (such as 01-categories) out of a test result bundle."""
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

result, output = sys.argv[1], Path(sys.argv[2])
output.mkdir(parents=True, exist_ok=True)
with tempfile.TemporaryDirectory() as folder:
    subprocess.run(
        ["xcrun", "xcresulttool", "export", "attachments", "--path", result, "--output-path", folder],
        check=True, stdout=subprocess.DEVNULL,
    )
    count = 0
    for test in json.loads((Path(folder) / "manifest.json").read_text()):
        for attachment in test["attachments"]:
            # Xcode appends an index and UUID to the name given in the test.
            name = re.match(r"(\d\d-[a-z0-9-]+)_\d+_", attachment["suggestedHumanReadableName"])
            if name:
                source = Path(folder) / attachment["exportedFileName"]
                shutil.copy(source, output / f"{name[1]}{source.suffix}")
                count += 1
print(f"Exported {count} screenshots")
if count == 0:
    sys.exit("No screenshots found in the test results")
