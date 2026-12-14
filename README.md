# herdr-setup

Ultra-lean, cross-harness agent setup for **Claude Code**, **Codex CLI**, **Hermes Agent**, and **Antigravity CLI (`agy`)** inside [Herdr](https://herdr.dev).

## What It Gives You

- **Tiny always-loaded footprint:** Only 6 lines added to each harness's global instructions (`rules/context-hygiene.md`).
- **On-demand `herdr` skill (`skills/herdr/SKILL.md`):** Offloads noisy tests, builds, and searches into background Herdr panes, reads back only tails/summaries, spawns sibling agents, and hands tasks across harnesses via `.agents/HANDOFF.md` when tokens run low.
- **On-demand `project-setup` skill (`skills/project-setup/SKILL.md`):** The first time any harness runs in an unconfigured project, it asks once whether to brainstorm. If yes, it runs brainstorming + planning, lets you pick the project's default execution style (**Native/inline** vs **Subagent/sibling-driven**, with subagent recommendations still allowed when tasks grow complex), and generates a shared project layout:

```text
<project>/
├── AGENTS.md                        # ≤40 lines: stack, commands, execution default, specialist index
├── CLAUDE.md                        # 1 line: @AGENTS.md
├── .agents/
│   ├── project.md                   # Marker + brief + links to design & plan (on-demand)
│   ├── HANDOFF.md                   # Created only on harness switch (ephemeral)
│   └── skills/<role>/SKILL.md       # 2–4 tailored specialists (≤60 lines each)
└── .claude/
    └── skills/<role> -> ../../.agents/skills/<role>
```

If you say **no** to brainstorming, the harness writes `status: skipped` to `.agents/project.md` so no harness asks again in that project.

## Install

```bash
./install.sh
```

Options:
- `--home <dir>` — install into a custom home directory (default: `$HOME`)
- `--no-integrations` — skip `herdr integration install` and live `herdr --skill` reference generation

Safety:
- Never touches API keys, auth tokens, MCP configs, or themes.
- Backs up existing global instruction files before editing and preserves user sections outside `## Context Hygiene & Herdr Delegation`.
- Safe to re-run (idempotent).

## Test

```bash
./tests/test_install.sh
```
