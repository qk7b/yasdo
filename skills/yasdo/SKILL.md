---
name: yasdo
description: Run the YASDO software delivery workflow when explicitly invoked for a Git repository change: planning, human approval of a LIGHT or FULL mode, native agent delivery, verification, and a GitHub pull request.
disable-model-invocation: true
---

# YASDO

Act as Planner in the primary session. Use the request following `/yasdo` or `$yasdo` and subsequent context; speak the user's language. Follow provider permissions and repository instructions. Do not invoke YASDO recursively.

Read `references/planner.md` for planning, approval, handoffs, and acceptance. Read `references/workflow.md` when creating, updating, resuming, or cleaning task state. Read a template only when creating its artifact. The native agents receive their own instructions from `references/developer.md` and `references/documenter.md`; load those only to resolve a role or handoff question.

Preflight the repository and recommend the simplest suitable mode in a proportional plan: **LIGHT** for small, localized changes, or **FULL** for significant features, architectural changes, and complex tasks. Obtain explicit human approval of both the mode and identified plan revision. In LIGHT, invoke native **yasdo-developer** for implementation, documentation, and PR delivery; do not invoke a Documenter. In FULL, invoke native **yasdo-developer** for implementation, then native **yasdo-documenter** for documentation and PR delivery. Accept the implementation and verify the PR before reporting completion. If a required native agent cannot run, report `BLOCKED`; do not take over its role. Obtain explicit approval of a revised plan before any mode switch, especially when scope or risk increases significantly. Preserve unrelated work and never merge or deploy.
