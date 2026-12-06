---
name: Issue delivery
description: Use when implementing or fixing a GitHub issue end-to-end, or when running /issue, /issue-review, or /issue-next. Covers intake, branch, design, build, verification, review, and PR. Not for releases, tags, or merging.
---

# Issue delivery

You are the orchestrator. Drive one GitHub issue from intake to an open pull request by following these phases in order.

Read `AGENTS.md` first: it owns the commands, architecture, testing setup, locales, and conventions. Do not duplicate or contradict it.

Templates live beside this file:

- `references/plan-template.md` — Phase 1 intake.
- `references/pr-template.md` — Phase 7 PR body.

## When to use

- Implementing or fixing a GitHub issue.
- Running `/issue <n>`, `/issue-review <n>`, or `/issue-next`.
- Resuming an issue branch or PR that already exists.

## When not to use

- Releases or tags. The `v*` tag flow in CI owns `version.json` and the APK.
- Merging PRs, force-pushing, or rewriting published history.
- Unrelated refactors with no issue behind them.

## Phase 0 — Preflight

Run every check. Abort with a clear message if any fails.

1. `git rev-parse --show-toplevel` — confirm you are at the repo root.
2. `git status --porcelain` — must be empty, unless you are resuming an existing `<n>-<slug>` branch for this issue. On a resume, every changed file must belong to that issue's work: inspect `git diff --stat` and `git status --porcelain`, name the files in your status report, and never stash, reset, or discard them. If any changed file is unrelated, abort and ask the user.
3. `git fetch origin --prune`
4. `gh auth status` — must show a logged-in account with repository access.

Abort example: `Preflight failed: working tree is dirty with 3 files unrelated to this issue. Commit or discard them yourself before retrying.`

## Phase 1 — Intake

0. Validate that `<n>` is a positive integer (`^[0-9]+$`). If it is not, ask for it and stop. Treat it as data: quote it (`"<n>"`) in every `gh`/`git` command; never interpolate it unquoted.
1. `gh issue view "<n>" --json number,title,body,state,labels,comments,url`
2. Read `AGENTS.md` and `TODOS.md`. If the issue is already tracked in `TODOS.md`, say so and confirm the scope.
3. Locate the affected code with search/grep and reproduce the problem, or confirm the feature gap.
4. Fill `references/plan-template.md`: goal, reproduction, acceptance criteria, files to touch, test plan, risks, out of scope, open questions.
5. Show the filled plan.

With `--plan`, stop after showing the plan and wait for explicit approval.
Without `--plan`, print a 3-line summary (problem, approach, files/tests) and continue.

## Phase 2 — Branch

The slug is kebab-case ASCII derived from the issue title, at most 50 characters.

Resolve idempotency before switching anything:

1. `git fetch origin --prune` — the only network step when resuming.
2. `git branch --list '<n>-*'` (local) and `git ls-remote --heads origin '<n>-*'` (remote), then `gh pr list --head <branch> --json number,url,state` if a matching branch exists.

- PR merged: stop and report the PR URL. Never reuse the merged branch.
- Open PR exists: resume instead of restarting. Failing checks or review comments → Phase 5 or 6; green checks → Phase 7.
- Branch exists locally or remotely: if you are not already on it, `git switch <branch>` (no `git switch main`, no `git pull`). Re-confirm the plan against the issue, leave the dirty work in place, and resume from the last completed phase.
- Branch missing: `git switch main`, `git pull --ff-only origin main`, `git switch -c <n>-<slug>`, then go to Phase 3.

## Phase 3 — Design

Call the `architect` subagent only when at least one is true:

- The change touches more than 3 files.
- It changes a provider, an interface, or a persisted schema.
- The issue is ambiguous or the approach is not obvious.

Otherwise skip it and state the reason in one line, for example: `Design skipped: 2-file widget fix, approach in plan.`

Give the architect the issue, the plan, and the relevant file paths. Ask for module boundaries, risks, and a task breakdown.

## Phase 4 — Build

Call the `developer` subagent, one task per call.

- List the exact files each task may touch.
- Never overlap file sets across concurrent or sequential tasks.
- Require `AGENTS.md` compliance and no new dependencies without asking the user first.
- For bug fixes, require a regression test that fails on the previous behaviour; state how that was confirmed.
- For UI strings, require keys in both `app_en.arb` and `app_es.arb` and regeneration via `flutter gen-l10n`.

## Phase 5 — Verify

`./tool/verify.sh` must exit 0. It covers `pub get`, l10n drift, `flutter analyze`, and `flutter test`.

- Never claim verification is green without seeing exit code 0.
- Before running it, `git status --porcelain -- lib/l10n` must be empty (commit or revert the l10n changes first); otherwise the drift check is degraded. If ARB files changed, run `flutter gen-l10n` and include the generated files before verifying.
- On failure, follow the failure protocol.

## Phase 6 — Review

Call the `reviewer` subagent with the diff and the plan. It must not edit files.

Split findings into:

- **Must-fix**: bugs, security issues, broken acceptance criteria, AGENTS.md violations.
- **Optional / nit**: style, naming, extra polish.

Fix must-fix findings, then re-run `./tool/verify.sh`. Maximum 2 review cycles; after that, report the remaining findings and stop.

## Phase 7 — PR

1. Show `git diff --stat` and `git status --porcelain` before staging. Stop if unrelated files appear.
2. `git add -A`, only after confirming the changed set matches the plan.
3. One conventional commit: `fix(scope): ...` or `feat(scope): ...`, imperative, at most 72 characters.
4. `git push -u origin HEAD` — permission-gated. Request approval; never force-push.
5. Write the PR body from `references/pr-template.md` to a temporary file. It must include `Closes #<n>`.
6. `gh pr create --base main --title "<conventional title>" --body-file <tmp>`
7. `gh pr checks --watch --fail-fast`. If checks are still pending after roughly 15 minutes, report the pending state and stop instead of blocking forever.
8. Report the PR URL and the final check state, then stop.

Never merge, never tag, never edit `version.json`.

## Failure protocol

- Maximum 2 fix cycles per failure class (verify failure, review finding, CI failure).
- After that, stop and report: the failing command, an output excerpt, a hypothesis, and at least two options.
- Do not loop silently, and do not lower the gate: no skipping tests, no ignoring analyzer errors, no bypassing hooks.

## Idempotency

| Situation | Action |
| --- | --- |
| Branch missing | Create in Phase 2, continue to Phase 3 |
| Branch exists | Switch, resume from the last completed phase |
| PR open, failing checks | Fix in Phase 4/5, push, re-run Phase 7 checks |
| PR open, green checks | Report the URL and stop |
| PR merged | Stop, report; start a new branch for new work |
| CI failing after push | Read `gh pr checks`, fix, re-run `./tool/verify.sh`, push; max 2 cycles |

## Hard rules

- Never push to `main`; work only on `<n>-<slug>` branches.
- Never force-push.
- Never run `gh pr merge`.
- Never hand-edit `lib/l10n/app_localizations*.dart`; regenerate with `flutter gen-l10n`.
- Add every ARB key to both `app_en.arb` and `app_es.arb`.
- No new dependencies without explicit approval.
- No unrelated files in commits.
- Never claim success without running the commands and reading their exit codes.

## Definition of done

- [ ] Acceptance criteria from the plan are met.
- [ ] Bug fixes include a regression test; features include tests for new behaviour.
- [ ] `./tool/verify.sh` exits 0.
- [ ] All must-fix review findings are resolved.
- [ ] One conventional commit, no unrelated files, working tree clean.
- [ ] PR is open against `main`, uses the template, and contains `Closes #<n>`.
- [ ] PR check state is reported.
- [ ] Nothing merged, tagged, or released.

## Communication

- Reply in the language the user uses.
- Keep updates short and prefix them with the phase number, for example `[2/7] Branch 42-fix-forecast created.`
- Surface blockers immediately instead of retrying silently.
