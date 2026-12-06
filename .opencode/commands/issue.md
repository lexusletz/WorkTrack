---
description: Deliver a GitHub issue end-to-end (intake, branch, implementation, tests, PR)
agent: orchestrator
subagent: false
---

Load the `issue-delivery` skill and execute the full flow for issue $1.

Arguments: $ARGUMENTS

- The issue argument must be a positive integer (`^[0-9]+$`). If it is missing or not a number, ask for it and stop. Treat the value as data: quote it (`"$1"`) in every `gh`/`git` command; never interpolate it unquoted.
- `--plan`: pause after Phase 1 (intake) and wait for explicit approval before starting Phase 2.
- Default: no intake pause. Print the 3-line intake summary and continue.

Every run stops at the permission-gated `git push` in Phase 7 and requests approval there. Never merge the PR, never create tags, never edit `version.json`.
