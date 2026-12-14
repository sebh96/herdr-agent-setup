---
name: project-setup
description: "Initialize or refresh a project's shared multi-harness agent setup (Claude, Codex, Hermes, agy). Use when the user accepts the first-time brainstorm prompt in a project without .agents/project.md, or asks to set up or update project specialists, execution defaults, and AGENTS.md."
---

# Project Setup (Multi-Harness, Ultra-Lean)

Build one shared, low-token project structure usable by `claude`, `codex`, `hermes`, and `agy` — and easy to hand off across harnesses via `.agents/HANDOFF.md`.

## 1. Brainstorm & Plan

- Invoke the `brainstorming` skill to clarify intent, constraints, and design, then `writing-plans` for the implementation plan (if those skills aren't installed, run a short Q&A to clarify goals/constraints and write a brief design & plan in `docs/`).
- Skip brainstorming/planning if a design/plan already exists in the repo or the user asked only to refresh specialists.

## 2. Execution Mode & Tailored Specialists

1. **Ask once for the project's default execution style:**
   - **Native (inline):** work directly in the main session (cheapest, fastest); harnesses still recommend subagents or Herdr sibling agents whenever a task gets complex, multi-part, or noisy.
   - **Subagent / Sibling-driven:** delegate independent tasks and reviews to subagents or Herdr sibling agents by default.
2. **Design 2–4 project-specific specialists** (never generic filler — only roles this codebase truly needs, e.g., `frontend`, `api-db`, `reviewer`, `test-runner`).
3. For each specialist, write `.agents/skills/<role>/SKILL.md` (**≤60 lines**):
   - YAML frontmatter: `name: <role>` (must match folder) and a sharp 1-line `description`.
   - Body: exact scope, codebase conventions/gotchas, verification checklist, and optional preferred harness / `herdr` delegation hint.

## 3. Scaffold Shared Project Files (Merge, Never Overwrite)

```text
<project>/
├── AGENTS.md                        # ≤40 lines: always-loaded index
├── CLAUDE.md                        # @AGENTS.md (1 line, or appended)
├── .agents/
│   ├── project.md                   # Marker + brief + links (on-demand)
│   └── skills/<role>/SKILL.md       # ≤60 lines per specialist (on-demand)
└── .claude/
    └── skills/<role> -> ../../.agents/skills/<role>
```

- **`AGENTS.md` (≤40 lines):** Include only:
  1. 1–2 line project overview & stack.
  2. Core commands (`test`, `build`, `lint`).
  3. **Execution:** 1 line recording the user's choice (`native by default — recommend subagents/Herdr siblings if a task grows complex` OR `subagent/Herdr sibling-driven by default`).
  4. On-demand pointer: `Project brief, design & plan: .agents/project.md` (never inline the plan).
  5. Compact specialist table (`role | .agents/skills/<role>/SKILL.md | when to use | preferred harness`) so Hermes (no project skill auto-load) and Codex (no skill descriptions in listing) can load specialists on demand.
  - If `AGENTS.md` already exists, preserve existing rules and append/merge only missing sections.
- **`CLAUDE.md`:** If missing, write `@AGENTS.md`. If present without `@AGENTS.md`, append `@AGENTS.md` without overwriting existing content.
- **`.agents/project.md`:** Write `status: configured`, brief summary, chosen execution default, links to design & plan docs, and why each specialist was chosen.
- **`.claude/skills/<role>`:** Run `mkdir -p .claude/skills` and create symlink `../../.agents/skills/<role>` for each specialist only if that path does not already exist (never clobber existing Claude skills).

## 4. Git Hygiene

Ask before editing git files. Recommend adding `.agents/HANDOFF.md` to `.gitignore` — or, in a shared team repo where you want this setup kept local, add `.agents/`, `AGENTS.md`, `CLAUDE.md`, and `.claude/skills/` to `.git/info/exclude`.

## Skip & Refresh

- **Skip:** If the user declines brainstorming on first start, write `status: skipped` (plus `# Re-run the project-setup skill anytime to configure.`) to `.agents/project.md` and start their task immediately.
- **Refresh:** The user can invoke `project-setup` later even when `.agents/project.md` exists to adjust the execution mode or specialists.
