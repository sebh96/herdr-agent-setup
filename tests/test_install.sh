#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
INSTALL="$REPO_DIR/install.sh"
TMP_ROOT="$(mktemp -d)"
trap 'rm -rf "$TMP_ROOT"' EXIT

PASS=0
FAIL=0

assert_eq() {
  local desc="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    PASS=$((PASS + 1))
  else
    echo "FAIL: $desc (expected='$expected', actual='$actual')" >&2
    FAIL=$((FAIL + 1))
  fi
}

assert_file_contains() {
  local desc="$1" file="$2" needle="$3"
  if grep -Fq "$needle" "$file"; then
    PASS=$((PASS + 1))
  else
    echo "FAIL: $desc (missing '$needle' in $file)" >&2
    FAIL=$((FAIL + 1))
  fi
}

assert_symlink_to() {
  local desc="$1" link="$2" target="$3"
  if [ -L "$link" ] && [ "$(readlink -f "$link")" = "$(readlink -f "$target")" ]; then
    PASS=$((PASS + 1))
  else
    echo "FAIL: $desc ($link does not resolve to $target)" >&2
    FAIL=$((FAIL + 1))
  fi
}

# --- Test 1: Fresh install across all 4 harnesses + preserves auth/keys ---
H1="$TMP_ROOT/home1"
mkdir -p "$H1/.claude" "$H1/.codex" "$H1/.hermes" "$H1/.gemini/config"
printf '{"token":"secret1"}\n' > "$H1/.claude/.credentials.json"
printf '{"theme":"dark"}\n' > "$H1/.claude/settings.json"
printf '{"api_key":"secret2"}\n' > "$H1/.codex/auth.json"
printf 'API_KEY=secret3\n' > "$H1/.hermes/.env"

"$INSTALL" --home "$H1" --no-integrations >/dev/null

assert_file_contains "installs herdr skill" "$H1/.agents/skills/herdr/SKILL.md" "name: herdr"
assert_file_contains "installs project-setup skill" "$H1/.agents/skills/project-setup/SKILL.md" "name: project-setup"

for dir in "$H1/.claude/skills" "$H1/.codex/skills" "$H1/.gemini/config/skills"; do
  assert_symlink_to "herdr symlink in $dir" "$dir/herdr" "$H1/.agents/skills/herdr"
  assert_symlink_to "project-setup symlink in $dir" "$dir/project-setup" "$H1/.agents/skills/project-setup"
done

for f in "$H1/.claude/CLAUDE.md" "$H1/.codex/AGENTS.md" "$H1/.gemini/GEMINI.md" "$H1/.hermes/SOUL.md"; do
  assert_eq "6 lines in $f" "6" "$(wc -l < "$f")"
  assert_file_contains "project-setup trigger in $f" "$f" "project-setup"
done

assert_eq "credentials untouched" '{"token":"secret1"}' "$(cat "$H1/.claude/.credentials.json")"
assert_eq "settings untouched" '{"theme":"dark"}' "$(cat "$H1/.claude/settings.json")"
assert_eq "codex auth untouched" '{"api_key":"secret2"}' "$(cat "$H1/.codex/auth.json")"
assert_eq "hermes env untouched" 'API_KEY=secret3' "$(cat "$H1/.hermes/.env")"

# --- Test 2: Upgrade existing section, preserve persona + footer + prior .bak ---
H2="$TMP_ROOT/home2"
mkdir -p "$H2/.hermes/skills/claude-code-imports/herdr" "$H2/.agents/skills/herdr"
printf 'ORIGINAL BACKUP\n' > "$H2/.hermes/SOUL.md.bak"
cat > "$H2/.hermes/SOUL.md" <<'EOF'
You are Hermes Persona.

## Context Hygiene & Herdr Delegation
- Old line 1
- Old line 2

## Custom User Section
- Keep this custom rule.
EOF
printf 'upstream 214 lines\n' > "$H2/.agents/skills/herdr/SKILL.md"
printf 'stale import copy\n' > "$H2/.hermes/skills/claude-code-imports/herdr/SKILL.md"

"$INSTALL" --home "$H2" --no-integrations >/dev/null

assert_eq "prior .bak preserved" "ORIGINAL BACKUP" "$(cat "$H2/.hermes/SOUL.md.bak")"
assert_file_contains "new backup created" "$H2/.hermes/SOUL.md.bak.pre-herdr-setup" "Old line 1"
assert_file_contains "persona preserved" "$H2/.hermes/SOUL.md" "You are Hermes Persona."
assert_file_contains "custom footer preserved" "$H2/.hermes/SOUL.md" "Keep this custom rule."
assert_file_contains "new rule merged" "$H2/.hermes/SOUL.md" "project-setup"
assert_eq "heading appears once" "1" "$(grep -c '^## Context Hygiene & Herdr Delegation$' "$H2/.hermes/SOUL.md")"
if grep -Fq "Old line 1" "$H2/.hermes/SOUL.md"; then
  echo "FAIL: old section line was not replaced" >&2
  FAIL=$((FAIL + 1))
else
  PASS=$((PASS + 1))
fi
assert_file_contains "upstream skill archived to REFERENCE.md" "$H2/.agents/skills/herdr/REFERENCE.md" "upstream 214 lines"
assert_symlink_to "hermes stale import replaced by symlink" "$H2/.hermes/skills/claude-code-imports/herdr" "$H2/.agents/skills/herdr"

# --- Test 3: Idempotency on second run ---
cp "$H2/.hermes/SOUL.md" "$TMP_ROOT/soul_after_run1"
"$INSTALL" --home "$H2" --no-integrations >/dev/null
if diff -q "$TMP_ROOT/soul_after_run1" "$H2/.hermes/SOUL.md" >/dev/null; then
  PASS=$((PASS + 1))
else
  echo "FAIL: second run mutated SOUL.md (not idempotent)" >&2
  FAIL=$((FAIL + 1))
fi

# --- Test 4: Subset harness detection (only Claude present) ---
H3="$TMP_ROOT/home3"
mkdir -p "$H3/.claude"
EMPTY_BIN="$TMP_ROOT/empty_bin"
mkdir -p "$EMPTY_BIN"
for cmd in bash dirname mkdir cp mv ln rm cat grep wc awk readlink date cmp; do
  ln -sf "$(command -v "$cmd")" "$EMPTY_BIN/$cmd"
done
PATH="$EMPTY_BIN" "$INSTALL" --home "$H3" --no-integrations >/dev/null

assert_file_contains "claude configured" "$H3/.claude/CLAUDE.md" "project-setup"
for absent in "$H3/.codex" "$H3/.hermes" "$H3/.gemini"; do
  if [ -e "$absent" ]; then
    echo "FAIL: created unrequested dir $absent" >&2
    FAIL=$((FAIL + 1))
  else
    PASS=$((PASS + 1))
  fi
done

# --- Test 5: Real directory at ~/.claude/skills/herdr + 0-byte SOUL.md + missing --home arg ---
H4="$TMP_ROOT/home4"
mkdir -p "$H4/.claude/skills/herdr" "$H4/.hermes"
printf 'manual skill\n' > "$H4/.claude/skills/herdr/SKILL.md"
: > "$H4/.hermes/SOUL.md"

"$INSTALL" --home "$H4" --no-integrations >/dev/null
assert_symlink_to "real claude skill dir replaced by symlink" "$H4/.claude/skills/herdr" "$H4/.agents/skills/herdr"
assert_eq "empty SOUL.md populated with 6 lines" "6" "$(wc -l < "$H4/.hermes/SOUL.md")"

if "$INSTALL" --home 2>/dev/null; then
  echo "FAIL: missing --home arg should fail" >&2
  FAIL=$((FAIL + 1))
else
  rc=$?
  assert_eq "missing --home arg exits 2" "2" "$rc"
fi

echo "Results: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
