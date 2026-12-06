# YASDO

YASDO is an installable skill for Claude Code and Codex. In a Git repository it guides an architectural discussion, waits for approval of a numbered plan, delegates implementation and documentation to native subagents, and asks the Documenter to open a GitHub pull request. It runs inside the provider session you already use. There is no YASDO server or separate model account.

## Install

Prerequisites: macOS or Linux, Bash, common shell utilities (`awk`, `cp`, `diff`, `mktemp`, `mv`), Git, and Claude Code or Codex. Delivery also needs `gh`, GitHub authentication, a remote, and permission to push a feature branch. The installer does not install or configure these tools.

```sh
git clone git@github.com:qk7b/yasdo.git
cd yasdo
./install.sh                 # detect installed provider binaries
./install.sh --provider claude
./install.sh --provider codex
./install.sh --provider all  # prepare both even if one binary is absent
./install.sh --help
```

The installed paths are:

| Provider | Skill | Native agents |
| --- | --- | --- |
| Claude Code | `~/.claude/skills/yasdo/` | `~/.claude/agents/yasdo-developer.md`, `yasdo-documenter.md` |
| Codex | `~/.agents/skills/yasdo/` | `~/.codex/agents/yasdo-developer.toml`, `yasdo-documenter.toml` |

The installer copies the complete skill, generates native agents from the canonical role references, and keeps ownership snapshots under `~/.local/share/yasdo/ownership/`. It does not change global provider configuration, permissions, other agents or skills. It detects modified or unknown destination files and stops before replacing them. To intentionally replace a conflict, run `./install.sh --provider <provider> --replace-modified`; it copies the old path into `~/.local/share/yasdo/backups/` first. Check the printed backup directory. Updates use the same command and preserve local edits unless replacement is requested. Installation with a missing provider binary prepares files but reports runtime verification pending.

```sh
./uninstall.sh --provider all
```

Uninstall removes only installed paths that still match their ownership snapshots. It preserves modified files and all task data. Remove old backups and task directories manually when no longer needed.

## Use

Start a new provider session in the target Git repository, then invoke the skill explicitly:

```text
# Claude Code
/yasdo Add biometric authentication to the mobile app

# Codex CLI or IDE
$yasdo Add biometric authentication to the mobile app
```

The Planner inspects the repository and asks only material questions. It writes a high-level plan with a task ID and revision, then asks for explicit approval of the **whole** revision. It does not begin implementation on silence or approval of a single design choice. After approval it invokes the installed `yasdo-developer` native agent for tests and code, checks the actual result, then invokes `yasdo-documenter` for durable docs, a scoped commit, a push and a PR. It verifies the PR URL before reporting completion. A material plan change requires renewed approval. Native permission prompts still apply.

For example:

```text
You: /yasdo Add biometric login, with PIN fallback.
Planner: Should biometrics unlock an existing local session or initiate server authentication?
You: Unlock an existing session.
Planner: Plan YASDO-2026-001, revision 1: biometric unlock reads the existing
         protected session, preserves PIN fallback, and never sends biometric data
         to the server. Tests cover success, cancellation, unavailable hardware and
         fallback. Approve revision 1?
You: I approve plan YASDO-2026-001 revision 1.
Planner: [invokes Developer, verifies tests and diff, invokes Documenter]
Planner: COMPLETED — PR https://github.com/<owner>/<repo>/pull/<number> ...
```

The sample URL is illustrative; only a verified real URL counts as completion. The user can explicitly opt out of PR creation for a local-only result. YASDO never merges or deploys.

## Configuration and boundaries

The main session uses the model selected in the provider. Generated Claude agents use `model: inherit`; generated Codex agents omit model fields and inherit the parent setting. To choose another model, edit a generated agent file using [Claude's documented `model` field](https://code.claude.com/docs/en/sub-agents#choose-a-model) or [Codex's documented `model` and `model_reasoning_effort` fields](https://learn.chatgpt.com/docs/agent-configuration/subagents#custom-agent-file-schema). The next installer update will detect that edit; preserve it, or use `--replace-modified` to back it up and restore generated defaults. Choose a model available to your provider and account. No cross-provider model routing is supported.

Claude Code supports `disable-model-invocation: true`, so `/yasdo` is user-triggered. Codex does not document an equivalent portable frontmatter setting; use `$yasdo` to invoke explicitly and avoid asking it to apply YASDO to unrelated work. The skill and subagents are instructions, not an enforcement boundary: provider sandbox, approval policy and human oversight remain in effect. Codex custom agents inherit parent permissions; the agent file cannot create a separate sandbox. Do not enable bypass modes for this workflow.

YASDO stores temporary `plan.md`, `implementation.md`, and `state.json` artifacts in one `.yasdo-state/<task-id>/` directory per task. The workflow adds a local Git exclusion in `.git/info/exclude`; state is never staged or committed. It updates the same files through revisions and corrective passes, then removes that task's directory after a verified PR. Interrupted, blocked, failed, cancelled and local-only work retains its state for resumption. Legacy state is inspected before reuse or cleanup, and unrelated task directories are preserved. These files are advisory recovery aids, not permission evidence by themselves; the Planner reconciles them with conversation approval and Git state on resume. Do not store secrets or raw private attachments. Permanent technical knowledge belongs in `docs/`. Uninstall does not remove task artifacts.

External issue, design and Figma references require already authorized tools. If essential content is inaccessible, the Planner reports a blocker. If `gh` auth, a remote, a base branch, or required checks are unavailable, local work is preserved and publication is reported as blocked. Existing unrelated changes are not staged, stashed, reset or overwritten.

## Verification and status

Run the installer scenarios with:

```sh
bash tests/install_test.sh
bash tests/state_test.sh
bash -n install.sh uninstall.sh skills/yasdo/scripts/state.sh tests/*.sh
```

The fixture tests require Python 3.11+ only to parse generated TOML; Python is **not** required for installation. See [behavioral evaluations](docs/behavioral-evaluations.md) for the real-provider release gate and scenario log. Format and install tests were run on macOS with Claude Code 2.1.332, Codex CLI 0.172.0, and `gh` 2.106.0. Native delegation and end-to-end PR creation have **not** been smoke tested for this release; provider compatibility remains unverified until one real disposable-repository PR run succeeds on each provider. No remote is published by this implementation task.

The formats and paths were checked against the [Agent Skills specification](https://agentskills.io/specification), [Claude skills](https://code.claude.com/docs/en/skills) and [subagents](https://code.claude.com/docs/en/sub-agents), [Codex skills](https://learn.chatgpt.com/docs/build-skills) and [subagents](https://learn.chatgpt.com/docs/agent-configuration/subagents), and the [`gh pr create` manual](https://cli.github.com/manual/gh_pr_create).

If a skill or agent is not found, inspect the printed installation paths, confirm the provider's native subagent feature is enabled, and restart the provider session. If an installer update reports a conflict, inspect the destination and ownership snapshot before choosing `--replace-modified`. If `gh` fails, check `gh auth status` and the repository's remote and base branch; YASDO should report `BLOCKED` without claiming a PR.
