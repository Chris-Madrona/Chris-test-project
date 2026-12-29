---
name: morning-summary
description: Write the daily RankerApp status summary for the maintainer. Used by the 7am cloud task, or when asked what happened overnight or what needs review.
---

Write for a busy person reading on a phone. Read `docs/agent-workflow.md` first.

**Gather:** the latest `[nightly]` comment on the issue labelled `digest`, all open PRs with their
checks, reviews and media comments, issues labelled `needs-info` or `blocked`, the next `ready`
issues, any open `[reflection]` PR, and PRs merged since the last summary.

If there's no `[nightly]` comment from the last 12 hours, say so first: the build failed or didn't
run. Check facts on GitHub rather than trusting the nightly report. Never call a PR ready unless it's
labelled `ready-for-you` and its checks pass on the latest commit.

**Write**, leaving out empty sections:

1. One sentence: what needs you today, or that nothing does.
2. **Ready to review:** for each PR, the link, what changes for someone using the app, how to test it
   in 1 to 3 steps, the clip and screenshots, any risk, and `scripts/preview.sh <number>`.
3. **Questions for you:** the question, a recommended answer and a link.
4. **Stuck:** what and why.
5. **Next up:** the issues likely to be built tonight.

**Clips and screenshots:** for each PR, copy the images under "What this PR changes" in its media
comment, with the `clip.gif` first and larger so it plays inline, then the screenshots, then the link to
the full-size clip. In the short version, link to the clip next to each PR.

**Deliver:**

- Post the full version, with clips and screenshots inline, on the `digest` issue, starting with
  `[summary] <date>`.
- End this session with the short version as your final message, linking to the full one. The
  maintainer reads this in the Claude app.

- If you have a push notification tool, send one sentence: what needs the maintainer today, or that
  nothing does.

**If the maintainer replies in this session,** record it where tonight's run will find it. Put PR
feedback on that PR and answers on that issue, in their words and without an agent tag, so it counts
as maintainer feedback. Use `file-issue` for new ideas. Merge only if they name the PR and ask.
