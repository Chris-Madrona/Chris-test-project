---
name: weekly-reflection
description: Review the past week of RankerApp work and propose improvements to the process. Used by the Sunday cloud task, or when asked for a retro.
---

Improve how agents work, based on evidence from the past 7 days. Read `CLAUDE.md`,
`docs/agent-workflow.md` and every skill in `.claude/skills/` first.

**Gather:** merged, closed and open PRs, maintainer feedback, `[review]` rounds, CI failures,
`blocked` and `needs-info` issues, `[nightly]` reports, and last week's reflection PR.

**Look for:**

- Feedback given more than once, or that a rule would have prevented
- Problems the maintainer found that review missed
- Review comments that wasted a round
- Questions an agent could have answered, or guesses it should have asked about
- Repeated CI failures and flaky tests
- Nights that produced little, and why
- Whether last week's changes helped. If one didn't, propose removing it.

**Propose at most 3 changes** to skills, docs or CI, in one PR on `claude/reflection-<date>` titled
`[reflection] Week of <date>`. For each: the evidence with links, the change, and how we'll know it
worked. Prefer editing or deleting instructions to adding them. Never loosen the safety rules, limits
or who agents listen to; describe that in the PR as a suggestion instead.

Start the PR description with a short scorecard: issues finished, PRs merged, average review rounds,
share of PRs needing maintainer changes, and items blocked.

File app improvements as issues labelled `agent-proposed`, at most 3. If there's too little evidence,
don't open a PR. Post a `[reflection]` comment saying so on the `digest` issue.
