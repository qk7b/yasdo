# Task state and recovery

State supports resumption; it is not proof of human approval. Respect provider permissions.

Use one `.yasdo-state/<task-id>/` directory per task at the Git root. Inspect existing state, then run `bash <installed-skill>/scripts/state.sh init <task-id>`. The helper adds a local Git exclusion. Never stage or commit state, change `.gitignore`, or store secrets, logs, copied conversations, or extra artifacts. Reuse `plan.md`, `implementation.md`, and `state.json` in place.

Keep `state.json` minimal. Record the task ID, repository, branch/base, plan revision, approval reference, phase, and PR URL when available. Use `planning`, `awaiting_approval`, `implementing`, `blocked`, `completed`, `cancelled`, or `local_only`; update state at approval, a blocker, and the final outcome rather than every intermediate step. Never infer approval from a file alone. On resume, reconcile the approved revision and state with the conversation and Git. Inspect legacy or unmarked task directories before reuse; preserve ambiguous state.

After creating or reusing the PR, record `completed` and its URL, then run `bash <installed-skill>/scripts/state.sh cleanup <task-id> <pr-url> <head> <base>`. The helper verifies the PR and removes only the owned task directory. Treat a failed verification as incomplete delivery. Preserve state for blocked, cancelled, local-only, and interrupted work. Uninstall preserves task data.
