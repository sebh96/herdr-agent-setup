# Project-Specific Multi-Harness Setup Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a shared `project-setup` skill, a one-line global trigger across `claude`, `codex`, `hermes`, and `agy`, and an idempotent GitHub-ready installer (`install.sh`) so every unconfigured project prompts once to brainstorm a plan, choose a default execution mode, and scaffold a lean cross-harness specialist setup.

**Architecture:** Canonical skills (`skills/herdr/SKILL.md`, `skills/project-setup/SKILL.md`) and global rule block (`rules/context-hygiene.md`) live in this repository and are installed by `install.sh` into `~/.agents/skills/` (symlinked into Claude, Codex, and agy global skill dirs; picked up natively by Hermes via `external_dirs`). A single rule line appended to each harness's global instruction file triggers a one-time check of `.agents/project.md` in project directories, asking to brainstorm when missing and staying silent once `.agents/project.md` exists (configured or `status: skipped`).

**Tech Stack:** Markdown skills (YAML frontmatter), POSIX shell + `awk`, symlinks, `herdr`, `claude`, `codex`, `hermes`, `agy`.

**Spec:** `docs/project-setup-design.md`

## Global Constraints
- Supported harnesses: `claude`, `codex`, `hermes`, `agy` (optional `herdr` integrations via single-target `herdr integration install <target>`).
- Never modify API keys, auth files, MCP configs, or custom theme settings.
- Back up existing global instruction files before editing without clobbering prior `.bak` files (use `.bak.pre-herdr-setup`).
- `skills/project-setup/SKILL.md` must stay strictly `<100` lines.
- Global rule block (`rules/context-hygiene.md`) stays strictly 6 lines (header + 5 concise bullets).
- Project-level `AGENTS.md` target `≤40` lines; specialist skills 2–4 per project, `≤60` lines each; existing `AGENTS.md`, `CLAUDE.md`, and `.claude/skills/` must be merged, never overwritten.

## Review Focus
- **Non-project guard (`$HOME` and `/tmp`):** Running a harness in `/tmp` or `$HOME` without `.agents/project.md` must not ask to brainstorm a project setup.
- **Skip marker suppresses re-prompting:** Harnesses must directly check `.agents/project.md` (not assume missing); when `status: skipped` is present, proceed straight to the user's task.
- **Codex skill discovery without descriptions:** Global rule names `project-setup` explicitly so Codex invokes the exact skill.
- **Hermes import shadowing:** `install.sh` safely relocates real directories or stale symlinks in `~/.hermes/skills/`, `claude-code-imports/`, and `codex-imports/` to distinct backups under `~/.hermes/backups/`.
- **GitHub portability & installer safety:** Zero hardcoded user paths or secrets; `--home` validated and canonicalized; displaced skill dirs moved out of active `skills/` trees into `~/.agents/backups/`; `herdr integration install` invoked one target at a time with `HOME="$TARGET_HOME"`.

---

### Task 1: Shared `project-setup` Skill and Global Rule Block
- Create `skills/project-setup/SKILL.md` (<100 lines, valid frontmatter, brainstorm/plan with standalone fallback, execution mode choice, 2–4 tailored specialists ≤60 lines, merge-safe `AGENTS.md`/`CLAUDE.md`/`.claude/skills/<role>`, git hygiene, skip & refresh).
- Update `rules/context-hygiene.md` to 6 lines including the explicit `.agents/project.md` direct-check trigger.

### Task 2: Idempotent Installer (`install.sh`), Test Suite (`tests/test_install.sh`), and `README.md`
- Implement `install.sh` (`--home`, `--no-integrations`, safe backups, `awk` section upsert, Hermes shadow cleanup, single-target `herdr integration install`).
- Verify with `./tests/test_install.sh` in isolated temp `HOME`s and isolated `PATH`s (including mock `herdr` and dual Hermes shadows).

### Task 3: Live Verification Across All 4 Harnesses
- Run `./install.sh` against `$HOME`.
- Verify `claude`, `codex`, `hermes`, and `agy` all discover the updated rule and `project-setup` skill.
- Verify live behavioral triggers: fresh project asks, skipped project (`status: skipped`) does not ask, and `/tmp` does not ask.
