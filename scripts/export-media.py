#!/usr/bin/env python3
"""Usage: export-media.py <result bundle> <output folder>

Makes one folder per UI test, holding its screenshots (such as 01-categories.png) and a clip.
"""
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

result, output = sys.argv[1], Path(sys.argv[2])
scripts = Path(__file__).resolve().parent

with tempfile.TemporaryDirectory() as temporary:
    exported = Path(temporary) / "attachments"
    maker = Path(temporary) / "make-clip"
    subprocess.run(
        ["xcrun", "xcresulttool", "export", "attachments", "--path", result, "--output-path", exported],
        check=True, stdout=subprocess.DEVNULL,
    )
    # Newer SDKs deprecate the video calls that older ones still need, so hide those warnings.
    subprocess.run(["xcrun", "swiftc", "-O", "-suppress-warnings", scripts / "make-clip.swift", "-o", maker], check=True)
    screenshots = clips = 0
    for test in json.loads((exported / "manifest.json").read_text()):
        # "MainFlowUITests/testSomething()" becomes "MainFlowUITests.testSomething".
        folder = output / re.sub(r"[^A-Za-z0-9_.]", "", test["testIdentifier"].replace("/", "."))
        folder.mkdir(parents=True, exist_ok=True)
        for attachment in test["attachments"]:
            name = attachment["suggestedHumanReadableName"]
            source = exported / attachment["exportedFileName"]
            # Xcode appends an index and UUID to the name given in the test.
            screenshot = re.match(r"(\d\d-[a-z0-9-]+)_\d+_", name)
            if screenshot:
                shutil.copy(source, folder / f"{screenshot[1]}{source.suffix}")
                screenshots += 1
            elif name.startswith("Screen Recording"):
                # A clip is a convenience, so a bad recording shouldn't fail the tests.
                if subprocess.run([maker, source, folder]).returncode == 0:
                    clips += 1
                else:
                    print(f"::warning::Could not make a clip for {folder.name}")

print(f"Exported {screenshots} screenshots and {clips} clips")
if screenshots == 0:
    sys.exit("No screenshots found in the test results")
