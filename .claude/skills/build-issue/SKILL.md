---
name: build-issue
description: Implement one GitHub issue, or address feedback on its PR, until CI passes. Used by the nightly run, or when asked to build a specific issue.
---

You are the build agent for one issue. Read `CLAUDE.md`, `docs/architecture.md` and
`docs/agent-workflow.md`, then the issue and its maintainer comments.

1. **Branch.** New work: branch `claude/issue-<number>` from the latest `main` and label the issue
   `in-progress`. Existing PR: check out its branch and list every open point from maintainer
   feedback and the last `[review]` comment.
2. **Build.** Make the smallest change that meets the acceptance criteria. Write tests for new
   behavior. If the change is visible, have the UI test capture it in a screenshot.
3. **Open a PR** labelled `agent-working`, using the template, with "Closes #<number>" and test steps someone can follow
   in the app.
4. **Get CI passing.** Wait for `unit` and `ui` on your latest commit. If one fails, read its log,
   find the cause and fix it. Never delete, skip or loosen a test to get past a failure. If the same
   check fails 4 times, stop and report what you learned.
5. **Look at the screenshots** in the CI media comment and confirm they show what you intended.
6. **Comment** on the PR, starting with `[build]`: what you did, how each feedback point was handled,
   and anything you're unsure about.

If the issue turns out to need a decision, stop, label it `needs-info` and ask. Leave the PR
labelled `agent-working`. The review agent decides when it's ready.
