# Project-Specific Multi-Harness Setup — Short Design

## Intent & Why
When starting work in any project with any installed harness (`claude`, `codex`, `hermes`, `agy`), ask once whether to brainstorm. If yes, brainstorm the project, produce a plan, and generate a lean, shared project agent structure (rules + project-tailored specialists) that every harness can use seamlessly—including when handing tasks off mid-stream—without bloating the always-loaded context window.

## Goals, Non-Goals & Anti-Goals
- **Goals:**
  - Every harness asks once per unconfigured project before the first task whether to brainstorm.
  - Brainstorming reuses the existing `brainstorming` + `writing-plans` skills, then generates a tailored project setup (`AGENTS.md`, `CLAUDE.md`, `.agents/project.md`, and project-specific specialist skills).
  - Skipping brainstorming records a marker so no harness asks again in that project.
  - All four harnesses share the same files and specialists with minimal always-loaded tokens.
- **Non-goals:**
  - Generating native per-harness subagent configs (`.claude/agents/`, `.agents/agents/`, etc.).
  - Changing harnesses' auth, themes, MCP configs, or existing global rules beyond adding one trigger line.
  - Auto-running brainstorming without asking first.
- **Anti-goals:**
  - Asking on every turn or after the user already declined.
  - Dumping project plans, long role prompts, or duplicated files into always-loaded context.
  - Overwriting an existing project's `AGENTS.md` or `CLAUDE.md` without preserving user content.

## Constraints
- Installed harnesses: `claude`, `codex`, `hermes`, `agy` inside `herdr`.
- Global always-loaded instructions stay tiny (adding 1 line / ~40 tokens to the 4 files from the herdr setup).
- Project always-loaded `AGENTS.md` stays compact (target ≤40 lines); specialist details and plans load on demand.
- Hermes does not auto-discover project `.agents/skills/`, and Codex omits skill descriptions from its listing, so `AGENTS.md` must include a short specialist index with paths and triggers.

## Approaches Considered

### 1. Specialist Representation
- **Option 1 (Picked): On-demand skill file per role** (`.agents/skills/<role>/SKILL.md`) + a 3–6 line specialist index in `AGENTS.md` (with role, path, trigger, and preferred harness). Works across all 4 harnesses (Claude via `.claude/skills/<role>` symlinks, Codex/agy natively, Hermes via the `AGENTS.md` index) with near-zero idle token cost.
- **Option 2 (Rejected): Native subagents per harness.** Four incompatible formats to generate and keep in sync; Hermes has no native equivalent.
- **Option 3 (Rejected): Role → harness routing only in `AGENTS.md`.** Leanest, but carries no project-specific specialist knowledge.

### 2. Trigger Mechanism (Asking to Brainstorm)
- **Option A (Picked): One global rule line + shared `project-setup` skill.** Adds ~40 tokens globally; the full workflow lives in `~/.agents/skills/project-setup/SKILL.md` and loads only when triggered. Identical behavior across all 4 harnesses, easy to maintain.
- **Option B (Rejected): Startup hooks per harness.** Zero idle tokens, but requires four separate harness-specific hooks/plugins (agy hooks fire every turn; Hermes needs a plugin) that are brittle across harness updates. Can be added later if models ever skip the rule.
- **Option C (Rejected): Shell wrappers around each CLI.** Bypassed whenever `herdr agent start` launches a harness binary directly.

## Design (What Gets Built)

### Global Additions
1. **One line added to the 4 global instruction files** (`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md`, `~/.hermes/SOUL.md`):
   - In a project directory (not `$HOME` or `/tmp`) without `.agents/project.md`, ask once before starting the first task: *"No project agent setup found — want to brainstorm a plan and tailored specialists first, or skip?"*
   - If **yes**: invoke the `project-setup` skill.
   - If **no**: create a 1-line `.agents/project.md` (`status: skipped`) and proceed immediately with the user's task.
2. **Shared skill `~/.agents/skills/project-setup/SKILL.md`** (<100 lines), symlinked into `~/.claude/skills/`, `~/.codex/skills/`, `~/.gemini/config/skills/` (Hermes reads `~/.agents/skills/` via `external_dirs`):
   - **Step 1 — Brainstorm & Plan:** Run the `brainstorming` skill to clarify the project and write the design, then `writing-plans` to produce the implementation plan (skipping if the user already has a spec/plan in the repo).
   - **Step 2 — Execution Mode & Specialists:** Ask the user once to pick the project's default execution mode (**Native/inline** vs **Subagent/sibling-driven**; if native, harnesses still recommend subagents or Herdr sibling agents whenever a task grows complex). Then pick only the 2–4 specialist roles the project actually needs (e.g., `frontend`, `api-db`, `reviewer`, `test-runner`)—never generic boilerplate—and match each to a preferred harness where helpful.
   - **Step 3 — Scaffold Shared Structure** (merging into existing files rather than overwriting):
     ```text
     <project>/
     ├── AGENTS.md                        # ≤40 lines: stack, commands, execution default, plan link, specialist index
     ├── CLAUDE.md                        # 1 line: @AGENTS.md (or appends it if file exists)
     ├── .agents/
     │   ├── project.md                   # Marker + brief summary + execution default + design/plan links (on-demand)
     │   ├── HANDOFF.md                   # Created only on harness switch (ephemeral)
     │   └── skills/
     │       └── <role>/SKILL.md          # ≤60 lines each: scope, rules, checklist, herdr hint
     └── .claude/
         └── skills/<role> -> ../../.agents/skills/<role>
     ```
   - **Step 4 — Git Hygiene (builder call):** Ask/recommend adding `.agents/HANDOFF.md` to `.gitignore` (or `.git/info/exclude` for personal setups in shared repos) so ephemeral handoffs stay untracked.

## Builder Calls (Left to Implementation, Override if Needed)
- **Non-project guard:** Don't prompt in `$HOME`, `/tmp`, or directories with neither a `.git` folder nor project files unless the user explicitly asks to initialize a project (avoids nagging when running quick one-off chats in `~` or `/tmp`).
- **Specialist cap:** Default to 2–4 focused specialists per project (≤60 lines each) so the project stays lean.
- **Re-running setup:** User can invoke `project-setup` explicitly later even if `.agents/project.md` already exists, to refresh specialists as the project evolves.
- **Existing files:** If `AGENTS.md` or `CLAUDE.md` already exist in a repo, append/merge only the missing specialist index or `@AGENTS.md` pointer without clobbering existing project rules.
