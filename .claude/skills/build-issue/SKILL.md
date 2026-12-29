---
name: build-issue
description: Implement one GitHub issue, or address feedback on its PR, until the fast check passes. Used by the nightly run, or when asked to build a specific issue.
---

You are the build agent for one issue. Read `CLAUDE.md`, `docs/architecture.md` and
`docs/agent-workflow.md`, then the issue and its maintainer comments.

1. **Branch.** New work: branch `claude/issue-<number>` from the latest `main` and label the issue
   `in-progress`. Existing PR: check out its branch and list every open point from maintainer
   feedback and the last `[review]` comment.
2. **Build.** Make the smallest change that meets the acceptance criteria. Write tests for new
   behavior. If the change is visible, give it a UI test that **works as a demo**: the
   maintainer reviews a recording of it.
   - Put it in its own file and class named for the feature, such as `RenameSublistUITests`. For a
     change to an existing feature, update that feature's test.
   - Name the test as a plain description, such as `testRenamingASublist`. It becomes the clip's title.
   - Go straight to the change, show it working once in the way people will use it, and take a
     numbered screenshot at each important moment. Check edge cases in unit tests instead.
3. **Open a PR** labelled `agent-working`, using the template, with "Closes #<number>" and test steps someone can follow
   in the app.
4. **Get `unit` passing** on your latest commit. If it fails, read its log, find the cause and fix it.
   Never delete, skip or loosen a test to get past a failure. If it fails 4 times, stop and report what
   you learned. Don't start the walkthrough: `ui` stays pending until the review agent asks for it.
5. **Check UI test changes by reading them**, since `unit` compiles them but doesn't run them. If you were
   sent back because `ui` failed, start from the `walkthrough` job's log and its screenshots.
6. **Comment** on the PR, starting with `[build]`: what you did, how each feedback point was handled,
   and anything you're unsure about.

If the issue turns out to need a decision, stop, label it `needs-info` and ask. Leave the PR
labelled `agent-working`. The review agent decides when it's ready.
