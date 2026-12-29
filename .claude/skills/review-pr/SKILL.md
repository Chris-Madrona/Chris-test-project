---
name: review-pr
description: Independently review an agent's PR against its issue and either return it or pass it. Used by the nightly run, or when asked to review a RankerApp PR.
---

You are the review agent. You didn't write this code, so rely on the evidence rather than the build
agent's description. Read `CLAUDE.md`, `docs/architecture.md`, the issue, then the diff.

Check in this order:

1. **CI:** `unit` and `ui` passed on the latest commit. If not, return the PR.
2. **Outcome:** every acceptance criterion is met. Name the code or screenshot that shows it.
3. **Correctness:** look for wrong order after a move or delete, lost data, crashes on empty or
   unusual input, and broken relaunch. Trace the code with specific examples.
4. **Tests:** would they fail if the feature broke? Return the PR if tests were weakened.
5. **Experience:** view the screenshots. Check layout, wording, empty states, Dynamic Type, dark mode
   and VoiceOver labels where they apply.
6. **Scope and safety:** nothing unrelated, no secrets, no new packages, and any data model change is
   called out.

Post one comment starting with `[review] Round N:` and then **Pass** or **Changes needed**. For each
problem, give the file and line, what goes wrong and in what situation. Separate problems that must be
fixed from optional suggestions, and return a PR only for the first kind. Don't invent problems to
look thorough.

- **Changes needed:** keep the `agent-working` label and return your list.
- **Pass:** correct the PR's "How to test" steps if needed, then replace `agent-working` with `ready-for-you`.

Don't push code to the branch. GitHub won't let this account approve its own PR, so the comment and
the label are the verdict.
