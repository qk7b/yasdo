# YASDO

YASDO is an installable skill for Claude Code and Codex. In a Git repository it guides an architectural discussion, waits for approval of a numbered plan, then implements, validates, documents, and opens a GitHub pull request in the same provider session. There is no YASDO server or separate model account.

## Install

Prerequisites: macOS or Linux, Bash, common shell utilities (`cp`, `diff`, `mktemp`, `mv`), Git, and Claude Code or Codex. Delivery also needs `gh`, GitHub authentication, a remote, and permission to push a feature branch. The installer does not install or configure these tools.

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

| Provider | Skill |
| --- | --- |
| Claude Code | `~/.claude/skills/yasdo/` |
| Codex | `~/.agents/skills/yasdo/` |

The installer copies the skill and keeps ownership snapshots under `~/.local/share/yasdo/ownership/`. An update also removes the two native YASDO agents installed by older versions. It does not change global provider configuration, permissions, or unrelated agents and skills. Modified or unknown YASDO paths cause a conflict. To replace one, use `./install.sh --provider <provider> --replace-modified`; the old path is backed up under `~/.local/share/yasdo/backups/`. Installation with a missing provider binary prepares files but reports runtime verification pending.

```sh
./uninstall.sh --provider all
```

Uninstall removes the installed skill, any owned legacy YASDO agents, and their ownership snapshots. It preserves modified or unowned files, backups, and task data; remove those manually when no longer needed.

## Use

Start a new provider session in the target Git repository, then invoke the skill explicitly:

```text
# Claude Code
/yasdo Add biometric authentication to the mobile app

# Codex CLI or IDE
$yasdo Add biometric authentication to the mobile app
```

YASDO asks material questions and requests approval of the complete, numbered plan revision. After approval, it implements with focused tests, performs one final self-review, documents the result, runs final repository checks, and opens a PR. Material plan changes require renewed approval. A deterministic helper verifies the PR before cleanup. You can explicitly opt out of PR creation for a local-only result. Native permission prompts still apply; YASDO never merges or deploys.

## Configuration and boundaries

The workflow uses the model selected in the provider session. Choose the model in Claude Code or Codex before invoking YASDO. No cross-provider model routing is supported.

Claude Code supports `disable-model-invocation: true`, so `/yasdo` is user-triggered. Codex does not document an equivalent portable frontmatter setting; use `$yasdo` to invoke explicitly. The skill is instructional; provider sandbox, approval policy, and human oversight remain in effect. Do not enable bypass modes for this workflow.

YASDO stores temporary `plan.md`, `implementation.md`, and `state.json` in one `.yasdo-state/<task-id>/` directory per task. A local Git exclusion in `.git/info/exclude` keeps state out of commits. State records approval and final outcome without tracking every phase. The helper removes that task's directory after a verified PR; interrupted, blocked, cancelled, and local-only work retains its state. On resume, YASDO reconciles the files with conversation approval and Git state. Do not store secrets or raw private attachments. Permanent technical knowledge belongs in `docs/`. Uninstall does not remove task artifacts.

External issue, design and Figma references require already authorized tools. If essential content is inaccessible, the Planner reports a blocker. If `gh` auth, a remote, a base branch, or required checks are unavailable, local work is preserved and publication is reported as blocked. Existing unrelated changes are not staged, stashed, reset or overwritten.

## Verification and status

Run the installer scenarios with:

```sh
bash tests/install_test.sh
bash tests/state_test.sh
bash -n install.sh uninstall.sh skills/yasdo/scripts/state.sh tests/*.sh
```

See [behavioral evaluations](docs/behavioral-evaluations.md) for the real-provider release gate. End-to-end PR creation remains unverified until a disposable-repository run succeeds on each provider.

If the skill is not found, inspect the printed installation path and restart the provider session. If an update reports a conflict, inspect the destination and ownership snapshot before choosing `--replace-modified`. If `gh` fails, check `gh auth status` and the repository's remote and base branch; YASDO should report `BLOCKED` without claiming a PR.
