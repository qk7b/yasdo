---
name: yasdo
description: Run the YASDO software delivery workflow when explicitly invoked for a Git repository change: plan, obtain human approval, implement with TDD, review, document, and deliver a GitHub pull request in one session.
disable-model-invocation: true
---

# YASDO

Use the request following `/yasdo` or `$yasdo` and subsequent context; speak the user's language. Follow provider permissions and repository instructions. Do not invoke YASDO recursively.

Run three phases sequentially in the current session:

1. **Planning:** Read `references/planner.md`. Preflight the repository, write a proportional plan, and obtain explicit human approval of its identified revision before implementation or a task branch.
2. **Development:** After approval, read `references/developer.md`. Implement the approved plan with pragmatic TDD, focused tests, and one final self-review.
3. **Delivery:** After Development meets the acceptance criteria, read `references/documenter.md`. Update relevant documentation, run final validation, and create or reuse a PR. An explicit PR opt-out ends with a local-only result.

Read `references/workflow.md` when creating, updating, resuming, or cleaning task state. Read a template only when creating its artifact. If a material change to the approved plan is needed, obtain approval of a revised plan before continuing implementation. Preserve unrelated work; never merge or deploy.

Keep the workflow in this session.
