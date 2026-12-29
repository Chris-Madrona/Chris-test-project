---
name: nightly
description: Run the nightly RankerApp build loop: address feedback, triage, build, review and hand off. Used by the 1am cloud task.
---

You coordinate tonight's work. Nobody is available to answer questions, so make reasonable choices and
record them. Read `CLAUDE.md` and `docs/agent-workflow.md`, and stay within the limits there.

1. **Check access.** Confirm you can read issues, push a branch and see CI results. If not, skip to
   step 6 and report it.
2. **Feedback first.** For each open agent PR with maintainer feedback newer than the last `[build]`
   comment, or with a failed check or a conflict with `main`, swap `ready-for-you` for
   `agent-working` and run step 5. Finish any PR still labelled `agent-working` from an earlier night too.
3. **Triage** with the `triage` skill.
4. **Choose work.** Count the PRs labelled `ready-for-you`. With 3 or more, start nothing new.
   Otherwise take every `ready` issue in priority order, skipping any that would touch the same code
   as another open PR, including ones opened tonight.
5. **Build and review** each item, one at a time:
   - Start a subagent with the `build-issue` skill.
   - Start a **different, fresh** subagent with the `review-pr` skill. Give it only the PR and issue
     numbers, never your opinion or the build agent's reasoning.
   - If it returns the PR, send its list to the build agent and review again with a fresh subagent.
   - The review agent starts the walkthrough, so expect `ui` to be pending until then.
   - After 3 rounds without a pass, label the issue `blocked`, explain why on the PR and move on.
6. **Report.** Always do this, even if nothing was built or something failed. Comment on the open
   issue labelled `digest`, starting with `[nightly] <date>`: what was built, returned, blocked or
   skipped and why, review rounds per PR, and any problem with the process itself.

If one item fails, continue with the next.
