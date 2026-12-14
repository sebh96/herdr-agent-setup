---
name: herdr
description: "Keep the main context lean inside Herdr (HERDR_ENV=1). Use when about to run noisy commands (test suites, builds, installs, dev servers, log tails), broad repo searches, or when delegating a sub-task/review to a sibling agent (claude, codex, hermes, agy) or handing work over to another harness. Runs them in background panes and reads back only tails/summaries."
---

# Herdr: offload noise, delegate to siblings

Guard first. If it fails, skip this skill and work normally:

```bash
test "${HERDR_ENV:-}" = 1
```

Control commands return JSON; parse IDs with `jq`, never guess them. Shell variables don't survive between your tool calls, so note returned IDs (`<P>` below, e.g. `w1:p4`) and reuse them literally.
Full upstream reference (edge cases, worktrees, remote machines): `REFERENCE.md` next to this file. Read it only if a command below fails.

## Rules

- Never stream long output into your own context. Run it in a pane, read the tail.
- Always `--no-focus`; never steal the user's focus.
- Only close panes you created. Never `herdr server stop`, never bare `herdr` (launches the TUI).
- One background pane per job; reuse it for reruns instead of splitting again.
- Split `right` for wide panes, `down` for narrow ones (`herdr pane layout --current`).

## 1. Noisy command (tests, build, install, logs)

```bash
herdr pane split --current --direction down --cwd "$PWD" --no-focus | jq -r .result.pane.pane_id   # -> <P>
herdr pane run <P> "npm test > /tmp/herdr-<P>.log 2>&1; echo __DONE__ \$?"
herdr pane wait-output <P> --regex "__DONE__ [0-9]+" --timeout 600000
tail -n 40 /tmp/herdr-<P>.log
```

- The `__DONE__ <exit code>` line tells you pass/fail without reading the log.
- Need more? Filter, don't widen: `grep -nE "FAIL|Error|error:" /tmp/herdr-<P>.log | head -50`.
- No log file (interactive tool)? `herdr pane read <P> --source recent-unwrapped --lines 40`, escalate to 120 only if needed.
- Servers: `herdr pane run <P> "npm run dev"`, then `herdr pane wait-output <P> --regex "listening|ready" --timeout 60000` and leave it running.
- Done with a job pane you created: `herdr pane close <P>`.

## 2. Broad search / exploration

Don't dump `grep -r` / `find` output into context. Either count/limit first (`| wc -l`, `| head -50`, `grep -l`), or delegate the question to a sibling agent (section 3) and take back only its answer.

## 3. Sibling agent (review, exploration, parallel sub-task)

Pick the kind (`claude`, `codex`, `hermes`, `agy`; full list: `herdr agent start --help`):
- diff review / second opinion: a *different* harness than yourself
- broad repo exploration: `codex` or `claude`
- a harness out of tokens/quota: pick another

```bash
herdr agent list                                    # names must be unique; reuse an idle one if it fits
herdr pane split --current --direction right --cwd "$PWD" --no-focus | jq -r .result.pane.pane_id   # -> <P>
herdr agent start reviewer --kind codex --pane <P>
herdr agent prompt reviewer "Review the uncommitted diff (git diff). Reply ONLY with max 10 bullets: file:line - issue - fix. No code dumps, no preamble." --wait --timeout 900000
herdr agent read reviewer --source recent-unwrapped --lines 60
```

- Names: `[a-z][a-z0-9_-]{0,31}`.
- Every prompt must demand a concise bullet summary and forbid raw dumps.
- Answer too long for 120 lines? Ask it to write `/tmp/<name>.md` and reply only with the path; read that file.
- `blocked` = waiting on an approval/question. `herdr agent read` it and tell the user; don't blindly approve.
- A timeout doesn't mean the prompt was lost: `herdr agent get <name>` / `agent read` before re-sending.
- Follow-ups go to the same named agent; don't spawn one per question.
- Agy/Grok can show `idle` while background subagents still run; confirm via `agent read`.

## 4. Handoff to another harness (tokens running out)

1. Write `.agents/HANDOFF.md` in the project root (max 30 lines): goal, done, next steps, open questions, key files. No logs, no diffs.
2. Start the next harness as a sibling and point it at the file:

```bash
herdr pane split --current --direction right --cwd "$PWD" --no-focus | jq -r .result.pane.pane_id   # -> <P>
herdr agent start next --kind claude --pane <P>
herdr agent prompt next "Read .agents/HANDOFF.md and continue the task. Keep that file updated when you stop." --wait --timeout 60000
```

If you can't continue at all (quota hit), just write the file; the user starts any harness and says "continue from .agents/HANDOFF.md".
