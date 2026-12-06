---
name: yasdo
description: Guide an explicitly requested Git repository change from an approved technical plan through tested implementation, documentation, and a pull request in one session.
disable-model-invocation: true
---

# YASDO

YASDO is a software development methodology. Work in the current Claude Code or Codex session, using the provider's normal context, planning, and recovery capabilities. Follow repository instructions and permissions. Keep the process proportional to the change; a small bug needs a short plan and focused checks. Preserve unrelated work. Do not edit `AGENTS.md` or `CLAUDE.md`.

1. **Planning — Staff Software Engineer.** Inspect the relevant code, tests, documentation, and Git state. Understand the desired behavior and constraints. Challenge assumptions and discuss material product or architectural tradeoffs with the human. Present a concise technical plan with scope, key decisions, and acceptance criteria. Obtain explicit approval of the complete plan before changing production code or tests. If a material decision changes later, discuss and obtain approval for the revised plan.

2. **Development — Senior Software Engineer.** Implement the approved plan with KISS and pragmatic SOLID. Use TDD for changed behavior: establish a meaningful failing test where practical, make it pass with the smallest sound change, and refactor as needed. Run focused tests during development. Then group applicable final checks, such as tests, lint, formatting, analysis, and build. Inspect the diff and self-review for correctness, regressions, scope, and test quality. Resolve failures or clearly report blockers.

3. **Delivery.** Update relevant technical documentation in `docs/` to match the result. Commit only task changes, push the branch, and create a GitHub pull request for human review. Respect repository policies and provider permission prompts. Report the PR link and checks; if publication is blocked, preserve the local work and explain the blocker. Do not merge or deploy.
