---
name: triage
description: Sort open GitHub issues by readiness and priority. Used by the nightly run, or when asked to triage or prioritize the backlog.
---

Read `docs/agent-workflow.md` and `docs/product.md` first. They define eligibility, "ready" and priority.

1. List open issues with their labels, author, body and comments. Keep only eligible ones.
2. Look again at any `needs-info`, `too-big` or `blocked` issue that has maintainer feedback newer
   than the last agent comment. Skip the rest of those.
3. Check for duplicates. Link the two and point it out, but don't close either.
4. For each remaining issue without a status label, choose one:
   - **`ready`**: comment with acceptance criteria and any assumptions.
   - **`needs-info`**: ask the one question that matters most, with a recommended answer, so a
     one-word reply is enough.
   - **`too-big`**: propose 2 to 5 smaller issues in a comment. Create them only once a maintainer
     agrees.
5. Add a priority if there isn't one. Never change one a maintainer set.

Start comments with `[triage]`. Return the `ready` issues in the order they should be built, with one
line of reasoning each.
