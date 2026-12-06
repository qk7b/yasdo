# Task state and recovery

Use this reference when creating, updating, resuming, or cleaning task state. Provider permissions still apply; never bypass them. State is a recovery aid, not approval evidence by itself.

## State lifecycle

Inspect existing state before initialization. Use one `.yasdo-state/<task-id>/` directory at the Git root per logical task. Run `bash <installed-skill>/scripts/state.sh init <task-id>` before writing artifacts; it adds a local Git exclusion. Never change `.gitignore`, stage state, or commit it. Reuse `plan.md`, `implementation.md`, and `state.json` in place across revisions and corrections. Keep only those artifacts and the helper's task marker; remove temporary files after use. Do not store logs, copied conversations, credentials, or extra intermediate documents. Permanent technical knowledge belongs in project `docs/`.

Use `templates/state.json` as the minimal schema. Record phase, task ID/revision, approval evidence reference, branch/base, work package status, correction count, docs paths, and PR URL as applicable. Phases: `planning`, `awaiting_approval`, `implementing`, `validating`, `documenting`, `publishing`, `completed`, `blocked`, `failed`, `cancelled`, `local_only`. Record `planning` before plan creation and `awaiting_approval` when ready. Do not change tracked files while planning. After explicit approval, record its revision and evidence reference, then create or safely reuse a task branch. Record subsequent phases as work proceeds.

On resume, compare state with Git and conversation approval. Ask for approval again if evidence is missing or contradictory. Reconcile any legacy, revision, or older home-based task directories before selecting one canonical directory; move only verified current artifacts. Add a matching `.yasdo-task-id` marker to unmarked legacy state only after confirming ownership. Preserve ambiguous or unfinished directories. The helper does not claim nonempty unmarked state or sweep other tasks.

After the Documenter finishes, independently verify the PR URL, repository, head, and base. Record `completed` and the URL, then run `bash <installed-skill>/scripts/state.sh cleanup <task-id> <pr-url> <head> <base>`. Report cleanup failure. Retain state for blocked, failed, cancelled, local-only, and interrupted work. Cancellation stops new delegation and publication but preserves changes. Uninstall never deletes task data.

## Corrections and evidence

Count each corrective agent invocation after the initial build in `correction_count`, across agents, interruptions, and plan revisions. Allow at most three; expected red tests during TDD do not count. Do not retry a persistent blocker without a new reason or reset the count. When exhausted, ask the user for revised scope, missing prerequisites, or an allowed limitation; never relax approval, acceptance criteria, or required checks. Use `blocked` when user action or changed conditions could resolve the issue; use `failed` for an unrecoverable failure.

The Developer records exact validation commands, results, scope, and covered worktree state in `implementation.md`. A successful result remains valid while its inputs and covered behavior remain unchanged. After relevant code, test, generated-file, configuration, or documentation changes, rerun affected checks: Developer for implementation checks, Documenter for docs and publication checks. Do not rerun unaffected checks. Required gates need evidence, not a success claim. A normal completed delivery requires a verified PR; explicit PR opt-out ends in `local_only`.
