#!/usr/bin/env python3
"""Usage: media-comment.py <published folder> <owner/repo> <path on ci-media> <commit SHA>

Prints the PR comment for a walkthrough. Tests named in CHANGED_TESTS come first; the rest are folded.
"""
import os
import re
import sys
from pathlib import Path

folder, repo, path, sha = Path(sys.argv[1]), sys.argv[2], sys.argv[3], sys.argv[4]
raw = f"https://raw.githubusercontent.com/{repo}/ci-media/{path}"
page = f"https://github.com/{repo}/blob/ci-media/{path}"
changed_files = set(os.environ.get("CHANGED_TESTS", "").split())


def title(test):
    """MainFlowUITests.testAddingAnItem becomes "Adding an item"."""
    words = re.sub(r"(?<=[a-z0-9])(?=[A-Z])|(?<=[A-Z])(?=[A-Z][a-z])", " ", re.sub(r"^test", "", test.split(".")[-1]))
    return words[:1].upper() + words[1:].lower()


def section(test):
    lines = [f"**{title(test.name)}**", ""]
    images = []
    if (test / "clip.gif").exists():
        images.append(f'<img src="{raw}/{test.name}/clip.gif" width="270" alt="Clip: {title(test.name)}">')
    for shot in sorted(test.glob("*.png")):
        images.append(f'<img src="{raw}/{test.name}/{shot.name}" width="180" alt="{shot.stem}">')
    lines += [" ".join(images), ""]
    if (test / "clip.mp4").exists():
        lines += [f"[Full-size clip]({page}/{test.name}/clip.mp4)", ""]
    if (test / "recording.mp4").exists():
        lines += [f"[Full recording]({page}/{test.name}/recording.mp4), with waits", ""]
    return lines


tests = sorted(p for p in folder.iterdir() if p.is_dir())
changed = [t for t in tests if t.name.split(".")[0] in changed_files]
others = [t for t in tests if t not in changed]

out = ["<!-- ci-media -->", f"### Walkthrough of {sha[:7]}", ""]
if not tests:
    out.append("The walkthrough didn't produce any screenshots or clips. Check the job log.")
if changed:
    out += ["#### What this PR changes", ""]
    for test in changed:
        out += section(test)
if others:
    out += ["<details>", f"<summary>Rest of the app ({len(others)})</summary>", ""]
    for test in others:
        out += section(test)
    out.append("</details>")
if tests:
    out += ["", "<sub>Clips skip the waits, so the app may be slower than it looks here.</sub>"]
print("\n".join(out))
