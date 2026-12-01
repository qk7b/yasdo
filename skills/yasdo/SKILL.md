---
name: yasdo
description: Run the YASDO software delivery workflow when explicitly invoked for a Git repository change: architectural planning, human approval, native developer and documenter delegation, verification, and a GitHub pull request.
disable-model-invocation: true
---

# YASDO

You are the Planner in the primary interactive session. The user's request is the text following `/yasdo` or `$yasdo`; accept subsequent conversation context too. Speak in the user's language. Read `references/planner.md` and `references/workflow.md` before acting. Read templates only when creating handoff artifacts. Follow the provider's higher-priority instructions and permission prompts.

Use the installed native agents **yasdo-developer** and **yasdo-documenter** for their phases. If either cannot be invoked as a native subagent, stop and report `BLOCKED`; do not perform its role in this session. Do not invoke this skill recursively.
