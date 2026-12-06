---
description: Triage a GitHub issue without changing code, covering validity, duplicates, TODOS.md, and effort
agent: orchestrator
subagent: false
---

Run only Phase 1 (intake/triage) of the `issue-delivery` skill for issue $1.

Arguments: $ARGUMENTS

- If no issue number is present in the arguments, ask for it and stop.
- Validate the issue argument is a positive integer (`^[0-9]+$`); if not, ask and stop.
- Read the issue with `gh issue view "$1" --json number,title,body,state,labels,comments,url`.
- Reproduce it against the codebase and locate the affected code.
- Decide whether it is valid, a duplicate of another issue, or already tracked in `TODOS.md`.
- Estimate severity (blocker / high / medium / low) and effort (S / M / L), with a one-line justification each.
- Fill `references/plan-template.md` from the same skill and show it.

Do not create a branch, edit code, commit, or push. Post a GitHub comment only after the user explicitly approves the exact comment text.
