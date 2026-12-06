---
description: Select the next eligible GitHub issue and deliver it end-to-end
agent: orchestrator
subagent: false
---

Load the `issue-delivery` skill, select the next issue, announce it, then run the full flow for it.

Arguments: $ARGUMENTS

Selection:

1. `gh issue list --state open --json number,title,labels,createdAt --limit 100`
2. Exclude issues labeled `wontfix`, `duplicate`, `invalid`, or `question`.
3. Exclude numbers that already have a branch `<n>-*`, locally (`git branch --list '<n>-*'`) or remotely (`git ls-remote --heads origin '<n>-*'`) — work already started.
4. Order by label tier: `priority: high` > `priority: medium` > `priority: low` > unlabeled. Break ties by lowest issue number.
5. `--label <name>`: restrict candidates to that label instead of the priority tiers; keep the exclusions and the lowest-number tiebreak.
6. If nothing qualifies, say so and stop. Do not invent work.

Announce the selected issue (number, title, URL) in one line before starting Phase 0. Pass `--plan` through to the flow unchanged.
