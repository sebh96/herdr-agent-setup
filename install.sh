#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
TARGET_HOME="${HOME}"
SKIP_INTEGRATIONS=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [--home <dir>] [--no-integrations]

Installs lean multi-harness skills (herdr, project-setup) and the global
Context Hygiene & Herdr Delegation rule block for detected harnesses
(claude, codex, hermes, agy). Never touches API keys, auth, or themes.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --home)
      if [ "$#" -lt 2 ] || [ -z "$2" ]; then
        echo "--home requires a non-empty directory" >&2
        exit 2
      fi
      TARGET_HOME="$2"
      shift 2
      ;;
    --no-integrations)
      SKIP_INTEGRATIONS=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

mkdir -p "$TARGET_HOME"
TARGET_HOME="$(cd "$TARGET_HOME" && pwd)"

AGENTS_SKILLS="$TARGET_HOME/.agents/skills"
RULE_FILE="$REPO_DIR/rules/context-hygiene.md"
SKILLS=(herdr project-setup)

install_skill() {
  local name="$1"
  local src="$REPO_DIR/skills/$name/SKILL.md"
  local dst_dir="$AGENTS_SKILLS/$name"
  local dst="$dst_dir/SKILL.md"

  mkdir -p "$dst_dir"
  if [ "$name" = "herdr" ] && [ -f "$dst" ] && [ ! -f "$dst_dir/REFERENCE.md" ]; then
    if ! cmp -s "$src" "$dst" && ! grep -Fq "REFERENCE.md next to this file" "$dst"; then
      [ -f "$dst.bak" ] || cp "$dst" "$dst.bak"
      cp "$dst" "$dst_dir/REFERENCE.md"
    fi
  fi
  cp "$src" "$dst"

  if [ "$name" = "herdr" ] && [ "$SKIP_INTEGRATIONS" -eq 0 ] && [ ! -f "$dst_dir/REFERENCE.md" ] && command -v herdr >/dev/null 2>&1; then
    local ref_tmp="$dst_dir/REFERENCE.md.tmp"
    if HOME="$TARGET_HOME" herdr --skill > "$ref_tmp" 2>/dev/null && [ -s "$ref_tmp" ]; then
      mv "$ref_tmp" "$dst_dir/REFERENCE.md"
    else
      rm -f "$ref_tmp"
    fi
  fi
}

link_skill() {
  local skills_dir="$1"
  local name="$2"
  local link="$skills_dir/$name"
  mkdir -p "$skills_dir"
  if [ -d "$link" ] && [ ! -L "$link" ]; then
    local owner ts
    owner="$(basename "$(dirname "$skills_dir")")"
    ts="$(date +%Y%m%d%H%M%S)"
    mkdir -p "$TARGET_HOME/.agents/backups"
    mv "$link" "$TARGET_HOME/.agents/backups/${owner}-${name}-${ts}.bak"
  fi
  ln -sfn "$AGENTS_SKILLS/$name" "$link"
}

fix_hermes_shadow() {
  local import_dir="$1"
  local name="$2"
  local path="$import_dir/$name"
  local expected="$AGENTS_SKILLS/$name"
  if [ -d "$path" ] && [ ! -L "$path" ]; then
    local label ts
    label="$(basename "$import_dir")"
    ts="$(date +%Y%m%d%H%M%S)"
    mkdir -p "$TARGET_HOME/.hermes/backups"
    mv "$path" "$TARGET_HOME/.hermes/backups/${label}-${name}-${ts}.bak"
    ln -sfn "$expected" "$path"
  elif [ -L "$path" ]; then
    if [ ! -e "$path" ] || [ "$(readlink -f "$path")" != "$(readlink -f "$expected")" ]; then
      ln -sfn "$expected" "$path"
    fi
  fi
}

upsert_rule_block() {
  local target="$1"
  local tmp="${target}.herdr-tmp"
  mkdir -p "$(dirname "$target")"

  if [ -f "$target" ]; then
    awk -v rule_file="$RULE_FILE" '
      BEGIN {
        n = 0
        while ((getline line < rule_file) > 0) {
          block[++n] = line
        }
        close(rule_file)
        skip = 0
        replaced = 0
        last_line = ""
      }
      function print_block(   i) {
        for (i = 1; i <= n; i++) print block[i]
      }
      /^## Context Hygiene & Herdr Delegation$/ {
        print_block()
        skip = 1
        replaced = 1
        next
      }
      skip == 1 {
        if (/^## /) {
          print ""
          skip = 0
          print
          last_line = $0
        }
        next
      }
      {
        print
        last_line = $0
      }
      END {
        if (!replaced) {
          if (NR > 0 && last_line != "") print ""
          print_block()
        }
      }
    ' "$target" > "$tmp"

    if cmp -s "$target" "$tmp"; then
      rm -f "$tmp"
      return 0
    fi

    if [ ! -f "${target}.bak" ]; then
      cp "$target" "${target}.bak"
    elif [ ! -f "${target}.bak.pre-herdr-setup" ]; then
      cp "$target" "${target}.bak.pre-herdr-setup"
    fi
    mv "$tmp" "$target"
  else
    cp "$RULE_FILE" "$target"
  fi
}

has_claude=0; has_codex=0; has_hermes=0; has_agy=0
([ -d "$TARGET_HOME/.claude" ] || command -v claude >/dev/null 2>&1) && has_claude=1
([ -d "$TARGET_HOME/.codex" ] || command -v codex >/dev/null 2>&1) && has_codex=1
([ -d "$TARGET_HOME/.hermes" ] || command -v hermes >/dev/null 2>&1) && has_hermes=1
([ -d "$TARGET_HOME/.gemini" ] || command -v agy >/dev/null 2>&1) && has_agy=1

for s in "${SKILLS[@]}"; do
  install_skill "$s"
done

if [ "$has_claude" -eq 1 ]; then
  for s in "${SKILLS[@]}"; do link_skill "$TARGET_HOME/.claude/skills" "$s"; done
  upsert_rule_block "$TARGET_HOME/.claude/CLAUDE.md"
  echo "configured: claude"
fi

if [ "$has_codex" -eq 1 ]; then
  for s in "${SKILLS[@]}"; do link_skill "$TARGET_HOME/.codex/skills" "$s"; done
  upsert_rule_block "$TARGET_HOME/.codex/AGENTS.md"
  echo "configured: codex"
fi

if [ "$has_agy" -eq 1 ]; then
  for s in "${SKILLS[@]}"; do link_skill "$TARGET_HOME/.gemini/config/skills" "$s"; done
  upsert_rule_block "$TARGET_HOME/.gemini/GEMINI.md"
  echo "configured: agy"
fi

if [ "$has_hermes" -eq 1 ]; then
  for s in "${SKILLS[@]}"; do
    fix_hermes_shadow "$TARGET_HOME/.hermes/skills" "$s"
    fix_hermes_shadow "$TARGET_HOME/.hermes/skills/claude-code-imports" "$s"
    fix_hermes_shadow "$TARGET_HOME/.hermes/skills/codex-imports" "$s"
  done
  upsert_rule_block "$TARGET_HOME/.hermes/SOUL.md"
  if [ -f "$TARGET_HOME/.hermes/config.yaml" ] && ! grep -Fq ".agents/skills" "$TARGET_HOME/.hermes/config.yaml"; then
    echo "note: add '~/.agents/skills' under skills.external_dirs in $TARGET_HOME/.hermes/config.yaml"
  fi
  echo "configured: hermes"
fi

if [ "$SKIP_INTEGRATIONS" -eq 0 ] && command -v herdr >/dev/null 2>&1; then
  status="$(HOME="$TARGET_HOME" herdr integration status 2>/dev/null || true)"
  missing=()
  [ "$has_claude" -eq 1 ] && echo "$status" | grep -q "^claude: not installed" && missing+=(claude)
  [ "$has_codex" -eq 1 ] && echo "$status" | grep -q "^codex: not installed" && missing+=(codex)
  [ "$has_hermes" -eq 1 ] && echo "$status" | grep -q "^hermes: not installed" && missing+=(hermes)
  [ "$has_agy" -eq 1 ] && echo "$status" | grep -q "^antigravity-cli: not installed" && missing+=(antigravity-cli)
  for target in "${missing[@]}"; do
    HOME="$TARGET_HOME" herdr integration install "$target"
  done
fi
