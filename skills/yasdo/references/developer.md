# Development

Enter this phase only after explicit approval of the current `plan.md` revision. Read that plan and implement its approved scope in the current session. Follow repository instructions. Prefer the smallest secure, maintainable solution; avoid speculative layers, dependencies, and unrelated changes. Resolve ambiguity or a material change through a revised plan and human approval before continuing affected work.

For changed behavior, write and run a failing test or regression test first where practical. Implement, run focused tests to green, and cover meaningful success, failure, edge, and regression paths. Use an appropriate alternative when direct testing is impractical and explain it. Run applicable project checks, such as tests, formatting, lint, type checks, analysis, and builds. Do not skip, weaken, or remove valid tests to pass. Distinguish existing failures from regressions; record blocked required checks with evidence.

Review the relevant diff for correctness, security, regressions, accidental changes, and unnecessary complexity. Fix findings and rerun affected checks. Reuse a successful check only while its inputs and covered behavior still match the worktree. Record changed files, red and green test evidence, exact check commands and outcomes, deviations, self-review, and limitations in a proportional `implementation.md` at the task state path.

Compare the final implementation and check evidence with every acceptance criterion. Resolve gaps before entering Delivery. If code or tests change during Delivery, return to Development, update the evidence, and repeat this acceptance check before publication.
