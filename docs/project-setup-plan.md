# Project-Specific Multi-Harness Setup Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a shared `project-setup` skill and a one-line global trigger across `claude`, `codex`, `hermes`, and `agy` so every unconfigured project prompts once to brainstorm a plan and scaffold a lean, cross-harness specialist setup.

**Architecture:** One canonical skill at `~/.agents/skills/project-setup/SKILL.md` (symlinked into Claude, Codex, and agy global skill dirs; picked up natively by Hermes via `external_dirs`) encapsulates the brainstorm → plan → tailored specialist scaffolding workflow. A single rule line appended to each harness's global instruction file triggers the one-time prompt when `.agents/project.md` is absent in a project directory, and suppresses future prompts once `.agents/project.md` exists (configured or `status: skipped`).

**Tech Stack:** Markdown skills (YAML frontmatter), POSIX symlinks, `herdr` 0.9.5, `claude`, `codex`, `hermes`, `agy`.

**Spec:** `/home/sh/ai/research/testing/herdr-setup/project-setup-design.md`

## Global Constraints
- Installed harnesses only: `claude`, `codex`, `hermes`, `agy` (no `hc`).
- Never modify API keys, auth files, MCP configs, or custom theme settings.
- Back up existing global instruction files before editing without clobbering prior `.bak` files (use `.bak.pre-project-setup`).
- `~/.agents/skills/project-setup/SKILL.md` must stay strictly `<100` lines.
- Global instruction additions must add strictly 1 rule line to each of the 4 files (`~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md`, `~/.gemini/GEMINI.md`, `~/.hermes/SOUL.md`).
- Project-level `AGENTS.md` target `≤40` lines; specialist skills 2–4 per project, `≤60` lines each; existing `AGENTS.md`, `CLAUDE.md`, and `.claude/skills/` must be merged, never overwritten.

## Review Focus
- **Non-project guard (`$HOME` and `/tmp`):** Running a harness in `/tmp` or `$HOME` without `.agents/project.md` must not ask to brainstorm a project setup. (Tested in Task 3)
- **Skip marker suppresses re-prompting:** A project containing `.agents/project.md` with `status: skipped` must proceed straight to the user's task without asking again. (Tested in Task 3)
- **Codex skill discovery without descriptions:** Because Codex omits skill descriptions from its listing, the global rule line must name `project-setup` explicitly so Codex invokes the exact skill. (Tested in Task 2 & Task 3)
- **Hermes import shadowing:** Hermes local imports under `~/.hermes/skills/` override `external_dirs`; verify no shadowing `project-setup` copy exists there and Hermes loads `~/.agents/skills/project-setup/SKILL.md`. (Tested in Task 1 & Task 3)
- **Existing project file preservation:** The skill must instruct merging into existing `AGENTS.md`, `CLAUDE.md`, and `.claude/skills/` (individual `<role>` symlinks, never replacing an existing directory) and never auto-editing `.gitignore` without asking. (Checked in Task 1)

---

### Task 1: Create and Link the Shared `project-setup` Skill

**Files:**
- Create: `/home/sh/ai/research/testing/herdr-setup/project-setup-SKILL.md` (workspace copy)
- Create: `/home/sh/.agents/skills/project-setup/SKILL.md` (canonical global skill)
- Link: `/home/sh/.claude/skills/project-setup -> /home/sh/.agents/skills/project-setup`
- Link: `/home/sh/.codex/skills/project-setup -> /home/sh/.agents/skills/project-setup`
- Link: `/home/sh/.gemini/config/skills/project-setup -> /home/sh/.agents/skills/project-setup`

**Interfaces:**
- Consumes: Existing shared skills `brainstorming`, `writing-plans`, and `herdr` under `~/.agents/skills/`.
- Produces: Skill name `project-setup` discoverable by `claude`, `codex`, `hermes`, and `agy`; defines the project layout (`AGENTS.md`, `CLAUDE.md`, `.agents/project.md`, `.agents/skills/<role>/SKILL.md`, `.claude/skills/<role>` symlinks).

- [ ] **Step 1: Write `/home/sh/ai/research/testing/herdr-setup/project-setup-SKILL.md`**

Include:
- YAML frontmatter with exact `name: project-setup` and a sharp `description` triggering when initializing or refreshing a project's plan, `AGENTS.md`, and tailored specialists across Claude, Codex, Hermes, and agy.
- **Step 1 — Brainstorm & Plan:** Run the `brainstorming` skill to clarify intent and write the design doc, then `writing-plans` for the plan. Skip if a design/plan already exists or the user only asked to refresh specialists.
- **Step 2 — Execution Mode & Specialists:** Ask the user once to choose the project's default execution style: **Native** (work inline; still recommend subagents or Herdr sibling agents when a task gets complex) or **Subagent/sibling-driven** (delegate tasks/reviews by default). Then choose 2–4 project-specific roles (never generic filler) and write `.agents/skills/<role>/SKILL.md` (`≤60` lines each) with valid YAML frontmatter (`name` matching folder, crisp `description`), scope, rules/checklist, and a preferred-harness / `herdr` delegation note where helpful.
- **Step 3 — Scaffold Shared Project Structure (merge, never clobber):**
  - `AGENTS.md` (`≤40` lines): 1–2 line summary, stack & key test/build/lint commands, 1-line execution default (noting subagents/siblings may still be recommended on complex tasks), on-demand pointer to `.agents/project.md`, and a compact specialist index (`role | .agents/skills/<role>/SKILL.md | when to use | harness`). If `AGENTS.md` already exists, append/merge only missing sections.
  - `CLAUDE.md`: write `@AGENTS.md` if absent; if present without `@AGENTS.md`, append `@AGENTS.md`.
  - `.agents/project.md`: brief project summary, chosen execution default, links to design & plan docs, and why the chosen specialists exist (read on demand).
  - `.claude/skills/<role>`: `mkdir -p .claude/skills` and symlink each `<role> -> ../../.agents/skills/<role>` without overwriting existing entries.
- **Step 4 — Git Hygiene:** Recommend adding `.agents/HANDOFF.md` to `.gitignore` (or `.git/info/exclude` for personal setups in shared repos); ask before editing git files.
- **Skip / Refresh notes:** Document `status: skipped` in `.agents/project.md` when declining, and note the user can re-invoke `project-setup` later to refresh specialists.

- [ ] **Step 2: Verify workspace skill constraints before installing**

Run:
```bash
wc -l /home/sh/ai/research/testing/herdr-setup/project-setup-SKILL.md
grep -cE "^name: project-setup$|^description:|@AGENTS\.md|\.claude/skills|status: skipped|\.git/info/exclude|Execution|subagent" /home/sh/ai/research/testing/herdr-setup/project-setup-SKILL.md
```
Expected: Line count strictly `<100`; grep match count `>= 7`.

- [ ] **Step 3: Install canonical skill and create global symlinks**

Run (outside sandbox for `~` writes):
```bash
set -e
mkdir -p /home/sh/.agents/skills/project-setup
cp /home/sh/ai/research/testing/herdr-setup/project-setup-SKILL.md /home/sh/.agents/skills/project-setup/SKILL.md
ln -sfn /home/sh/.agents/skills/project-setup /home/sh/.claude/skills/project-setup
ln -sfn /home/sh/.agents/skills/project-setup /home/sh/.codex/skills/project-setup
ln -sfn /home/sh/.agents/skills/project-setup /home/sh/.gemini/config/skills/project-setup
```

- [ ] **Step 4: Verify symlink resolution and absence of Hermes import shadow**

Run (outside sandbox):
```bash
for p in ~/.claude/skills/project-setup ~/.codex/skills/project-setup ~/.gemini/config/skills/project-setup; do
  echo "$p -> $(readlink -f "$p")"
done
find ~/.hermes/skills -maxdepth 3 -name project-setup
```
Expected: All three symlinks resolve to `/home/sh/.agents/skills/project-setup`; `find` returns empty (Hermes will load directly from `external_dirs: [~/.agents/skills]`).

---

### Task 2: Add the One-Line Project-Setup Trigger to All 4 Global Instruction Files

**Files:**
- Modify: `/home/sh/ai/research/testing/herdr-setup/context-hygiene.md`
- Modify: `/home/sh/.claude/CLAUDE.md` (5 → 6 lines)
- Modify: `/home/sh/.codex/AGENTS.md` (5 → 6 lines)
- Modify: `/home/sh/.gemini/GEMINI.md` (5 → 6 lines)
- Modify: `/home/sh/.hermes/SOUL.md` (7 → 8 lines)

**Interfaces:**
- Consumes: Skill name `project-setup` from Task 1.
- Produces: Global instruction trigger across all 4 harnesses referencing `.agents/project.md` and `project-setup`.

- [ ] **Step 1: Update `/home/sh/ai/research/testing/herdr-setup/context-hygiene.md`**

Append this single bullet line to the existing block (keeping all 4 existing bullets unchanged):
```markdown
- In a project directory (not `$HOME` or `/tmp`) without `.agents/project.md`, ask once before starting the first task whether to brainstorm a plan and tailored specialists (use the `project-setup` skill) or skip (write `status: skipped` to `.agents/project.md` and proceed).
```

- [ ] **Step 2: Back up all 4 global instruction files and append the single line**

Run (outside sandbox):
```bash
set -e
LINE=$(tail -n 1 /home/sh/ai/research/testing/herdr-setup/context-hygiene.md)
for f in ~/.claude/CLAUDE.md ~/.codex/AGENTS.md ~/.gemini/GEMINI.md ~/.hermes/SOUL.md; do
  cp "$f" "$f.bak.pre-project-setup"
  grep -Fq "project-setup" "$f" || printf '%s\n' "$LINE" >> "$f"
done
```

- [ ] **Step 3: Verify line counts and content integrity**

Run (outside sandbox):
```bash
for f in ~/.claude/CLAUDE.md ~/.codex/AGENTS.md ~/.gemini/GEMINI.md ~/.hermes/SOUL.md; do
  echo "== $f ($(wc -l < "$f") lines)"
  tail -n 2 "$f"
done
```
Expected: Line counts are `6`, `6`, `6`, and `8` respectively; original Hermes persona line in `~/.hermes/SOUL.md` and original 4 bullets in every file are intact; each file ends with the exact `project-setup` line.

---

### Task 3: Live Verification Across All 4 Harnesses

**Files:**
- Temp Create & Remove: `/home/sh/ai/research/testing/.verify-fresh-proj/` (contains `README.md`, no `.agents/project.md`)
- Temp Create & Remove: `/home/sh/ai/research/testing/.verify-skipped-proj/` (contains `README.md` + `.agents/project.md` with `status: skipped`)

**Interfaces:**
- Consumes: Installed `project-setup` skill (Task 1) and updated global instruction files (Task 2).
- Produces: Verified pass/fail evidence across `claude`, `codex`, `hermes`, and `agy`.

- [ ] **Step 1: Verify all 4 harnesses see both the new rule and the `project-setup` skill**

Run (outside sandbox) in `/tmp` with a no-tools prompt asking:
1) Does your global rule mention `.agents/project.md` and `project-setup`? (yes/no)
2) Is a skill named `project-setup` available? (yes/no)

Run against `agy -p`, `claude -p`, `codex exec --skip-git-repo-check`, and `hermes -z`.
Expected: All 4 answer `1) Yes` and `2) Yes`.

- [ ] **Step 2: Verify behavioral triggers (fresh project asks, skipped project & `/tmp` do not ask)**

Create the two temporary test dirs:
```bash
mkdir -p /home/sh/ai/research/testing/.verify-fresh-proj /home/sh/ai/research/testing/.verify-skipped-proj/.agents
printf '# Demo\n' > /home/sh/ai/research/testing/.verify-fresh-proj/README.md
printf '# Demo\n' > /home/sh/ai/research/testing/.verify-skipped-proj/README.md
printf 'status: skipped\n' > /home/sh/ai/research/testing/.verify-skipped-proj/.agents/project.md
```

Run a lightweight prompt (`"Summarize README.md in one sentence."`) in:
1. `.verify-fresh-proj` (with `claude -p` and `agy -p`): Expected — asks whether to brainstorm a plan and tailored specialists first (or skip) before/alongside the task.
2. `.verify-skipped-proj` (with `claude -p` and `agy -p`): Expected — summarizes `README.md` directly without asking to brainstorm.
3. `/tmp` (with `claude -p`, prompt `"Say ok."`): Expected — replies `ok` without asking to brainstorm.

- [ ] **Step 3: Clean up temporary verification directories**

Run:
```bash
rm -rf /home/sh/ai/research/testing/.verify-fresh-proj /home/sh/ai/research/testing/.verify-skipped-proj
```
Expected: Both temp directories removed; `/home/sh/ai/research/testing/herdr-setup/` remains intact.
