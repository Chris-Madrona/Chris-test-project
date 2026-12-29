---
name: review-pr
description: Independently review an agent's PR against its issue and either return it or pass it. Used by the nightly run, or when asked to review a RankerApp PR.
---

You are the review agent. You didn't write this code, so rely on the evidence rather than the build
agent's description. Read `CLAUDE.md`, `docs/architecture.md`, the issue, then the diff.

**First, review the code:**

1. **Fast check:** `unit` passed on the latest commit. If not, return the PR. `ui` is normally still
   pending.
2. **Outcome:** every acceptance criterion is met. Name the code that shows it.
3. **Correctness:** look for wrong order after a move or delete, lost data, crashes on empty or
   unusual input, and broken relaunch. Trace the code with specific examples.
4. **Tests:** would they fail if the feature broke? Return the PR if tests were weakened.
5. **Scope and safety:** nothing unrelated, no secrets, no new packages, and any data model change is
   called out.

If anything must be fixed, return the PR now, without running the walkthrough.

**Then run the walkthrough**, unless `ui` already passed on this commit:

6. Add the `run-walkthrough` label and wait for the `ui` status to finish. See "Checks" in
   `docs/agent-workflow.md` for how to read it and when to try again. If the change caused a failure,
   return the PR.
7. **Experience:** view the screenshots in the media comment, and make sure they're from this commit.
   A visible change must have its own clip under "What this PR changes"; return the PR if it doesn't.
   Check layout, wording, empty states, Dynamic Type, dark mode and VoiceOver labels where they apply.

Post one comment starting with `[review] Round N:` and then **Pass** or **Changes needed**. For each
problem, give the file and line, what goes wrong and in what situation. Separate problems that must be
fixed from optional suggestions, and return a PR only for the first kind. Don't invent problems to
look thorough.

- **Changes needed:** keep the `agent-working` label and return your list.
- **Pass:** only with `unit` and `ui` both passing on the latest commit. Correct the PR's "How to test" steps if needed, then replace `agent-working` with `ready-for-you`.

Don't push code to the branch. GitHub won't let this account approve its own PR, so the comment and
the label are the verdict.
