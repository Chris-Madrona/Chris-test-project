#!/usr/bin/env python3
"""Usage: export-media.py [--failed <attempt>] <result bundle> <output folder>

Makes one folder per UI test, holding its screenshots (such as 01-categories.png) and a clip.

With --failed, it only makes a "<test>-<attempt>" folder for each test that failed. That holds the uncut
recording and the time of each step (activities.json), because clips cut out the waits.
"""
import json
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

arguments = sys.argv[1:]
failed_attempt = arguments[1] if arguments[0] == "--failed" else None
result, output = arguments[-2], Path(arguments[-1])
scripts = Path(__file__).resolve().parent
# These files are pushed to a branch, and GitHub rejects files over 100 MB.
max_recording_bytes = 50_000_000


def test_results(*command):
    return subprocess.run(["xcrun", "xcresulttool", "get", "test-results", *command, "--path", result, "--compact"],
                          check=True, capture_output=True, text=True).stdout


def keep_failed_attempt(test, exported, folder):
    folder.mkdir(parents=True, exist_ok=True)
    for attachment in test["attachments"]:
        name = attachment["suggestedHumanReadableName"]
        source = exported / attachment["exportedFileName"]
        screenshot = re.match(r"(\d\d-[a-z0-9-]+)_\d+_", name)
        if screenshot:
            shutil.copy(source, folder / f"{screenshot[1]}{source.suffix}")
        elif name.startswith("Screen Recording"):
            size = source.stat().st_size
            print(f"{folder.name}: {size / 1_000_000:.1f} MB recording")
            if size <= max_recording_bytes:
                shutil.copy(source, folder / f"recording{source.suffix}")
            else:
                print(f"::warning::The recording of {folder.name} is too big to keep")
    (folder / "activities.json").write_text(test_results("activities", "--test-id", test["testIdentifier"]))


with tempfile.TemporaryDirectory() as temporary:
    exported = Path(temporary) / "attachments"
    maker = Path(temporary) / "make-clip"
    subprocess.run(
        ["xcrun", "xcresulttool", "export", "attachments", "--path", result, "--output-path", exported],
        check=True, stdout=subprocess.DEVNULL,
    )
    if failed_attempt:
        failed = [failure["testName"] for failure in json.loads(test_results("summary"))["testFailures"]]
        for test in json.loads((exported / "manifest.json").read_text()):
            if test["testIdentifier"].split("/")[-1] in failed:
                name = re.sub(r"[^A-Za-z0-9_.]", "", test["testIdentifier"].replace("/", "."))
                keep_failed_attempt(test, exported, output / f"{name}-{failed_attempt}")
        sys.exit()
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
