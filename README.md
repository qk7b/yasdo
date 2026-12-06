# YASDO

YASDO is a software development methodology packaged as one self-contained skill for Claude Code and Codex. In one session, it guides an approved technical plan, a tested implementation, and delivery through documentation, a commit, and a GitHub pull request. It uses the provider's native context management and permissions; it has no state machine, custom agents, or orchestration runtime.

## Install

From this repository, run:

```sh
./install.sh                 # detect available providers
./install.sh --provider claude
./install.sh --provider codex
./install.sh --provider all  # prepare both, even if a binary is absent
```

Claude Code receives `~/.claude/skills/yasdo/SKILL.md`, whose `disable-model-invocation: true` setting requires manual invocation. Codex receives that skill file plus `~/.agents/skills/yasdo/agents/openai.yaml`, whose `allow_implicit_invocation: false` policy also requires manual invocation. The installer replaces an earlier YASDO installation and removes owned legacy YASDO agent files. Ownership snapshots are kept under `~/.local/share/yasdo/ownership/` so updates and uninstall can recognize unmodified files, including the Codex policy. Modified or unowned paths are preserved and reported as conflicts; inspect them manually before retrying. Neither script edits `AGENTS.md`, `CLAUDE.md`, or unfinished project work such as `.yasdo-state/`.

```sh
./uninstall.sh --provider all
```

## Use

Start in the target Git repository and explicitly invoke `/yasdo` in Claude Code or `$yasdo` in Codex. YASDO cannot be invoked implicitly by the model in either provider. For example: `$yasdo Fix the empty-cart total`. The skill first discusses requirements and architectural choices and asks for explicit approval of a concise plan. After approval, it implements with pragmatic TDD and focused tests, groups final checks, self-reviews, updates relevant technical docs in `docs/`, commits, and opens a PR. The plan and checks scale with the task. Material plan changes require renewed approval.

Delivery needs GitHub CLI authentication, a writable branch, and permission to push. If publication is blocked, the local work is preserved and the blocker is reported. The skill does not merge or deploy. For installation verification, run `bash tests/install_test.sh` and `bash -n install.sh uninstall.sh tests/install_test.sh`.
