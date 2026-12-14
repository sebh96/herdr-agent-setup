## Context Hygiene & Herdr Delegation
- Keep context lean: never paste large logs, full test/build output, or broad grep/find results into the thread; tail, filter, or summarize.
- Inside Herdr (`HERDR_ENV=1`), use the `herdr` skill to run noisy tests/builds/searches in background panes and to delegate sub-tasks to sibling agents (claude, codex, hermes, agy) that reply with short bullet summaries.
- When tokens/quota run low or the user asks to switch harness, write `.agents/HANDOFF.md` in the project root (goal, done, next, key files; max 30 lines) so any harness can continue.
- If `.agents/HANDOFF.md` exists when starting work in a project, read it first and keep it updated.
- In a project directory (not `$HOME` or `/tmp`), check if `.agents/project.md` exists (read/stat it directly — don't assume it's missing). If missing, ask once before starting the first task whether to brainstorm a plan and tailored specialists (use the `project-setup` skill) or skip (write `status: skipped` to `.agents/project.md` and proceed).
