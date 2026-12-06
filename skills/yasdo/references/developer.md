# Development

Enter this phase only after explicit approval of the current `plan.md` revision. Read that plan and implement its approved scope in the current session. Follow repository instructions. Prefer the smallest secure, maintainable solution; avoid speculative layers, dependencies, and unrelated changes. Resolve ambiguity or a material change through a revised plan and human approval before continuing affected work.

For changed behavior, write and run a failing test first where practical. Cover meaningful behavior and regressions without exhaustive tests of trivial details. Implement and run focused tests to green. Use an appropriate alternative when direct testing is impractical. Reserve full suites, lint, builds, and other global checks for final validation in Delivery. Do not skip, weaken, or remove valid tests to pass.

Perform one final self-review of the relevant diff for correctness, security, regressions, accidental changes, and unnecessary complexity. Fix findings and rerun affected focused tests. Record changed files, behavior or deviations, test commands and results, review findings, and limitations briefly in `implementation.md`.

Resolve acceptance gaps before Delivery. If code or tests change later, revisit affected checks and review findings.
