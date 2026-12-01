#!/usr/bin/env bash
# claude-antigravity-bridge installer
# - copies the skill to ~/.claude/skills/antigravity-delegate/
# - adds the delegation rule to ~/.claude/CLAUDE.md (only once)
# - installs the Antigravity CLI (agy) automatically if it is missing (skip with AGY_AUTO_INSTALL=0)
# - never overwrites a file without saving a .bak copy first
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
CLAUDE_DIR="$HOME/.claude"
SKILL_DIR="$CLAUDE_DIR/skills/antigravity-delegate"
CLAUDE_MD="$CLAUDE_DIR/CLAUDE.md"
RULE_FILE="$REPO_DIR/CLAUDE_RULE.md"
RULE_MARKER="## Antigravity Delegation Rule"
STAMP="$(date +%Y%m%d-%H%M%S)"

ok()   { printf '  [ok]   %s\n' "$1"; }
warn() { printf '  [warn] %s\n' "$1"; }
fail() { printf '  [fail] %s\n' "$1" >&2; exit 1; }

backup() {
  # backup <file>: copy an existing file to <file>.bak-<timestamp>
  if [ -e "$1" ]; then
    cp -p "$1" "$1.bak-$STAMP"
    ok "backed up $(basename "$1") -> $(basename "$1").bak-$STAMP"
  fi
}

echo "claude-antigravity-bridge installer"
echo

# 1. Check the repo files are here
for f in skill/SKILL.md skill/run.sh skill/agy-status.sh skill/agy-accounts.sh skill/think-like-claude.md skill/self-review.md CLAUDE_RULE.md; do
  [ -f "$REPO_DIR/$f" ] || fail "missing $f - run install.sh from inside the cloned repo"
done

# 2. Check the tools
echo "Checking tools..."
MISSING=0
if command -v claude >/dev/null 2>&1; then
  ok "Claude Code found: $(command -v claude)"
else
  warn "Claude Code ('claude') not found. Install it: https://docs.claude.com/en/docs/claude-code"
  MISSING=1
fi
if command -v agy >/dev/null 2>&1; then
  ok "Antigravity CLI found: $(agy --version 2>/dev/null || echo 'version unknown')"
elif [ -x "$HOME/.local/bin/agy" ]; then
  warn "agy is at ~/.local/bin/agy but that folder is not on your PATH."
  warn "Add this line to ~/.zshrc or ~/.bashrc, then open a new terminal:"
  warn '  export PATH="$HOME/.local/bin:$PATH"'
else
  warn "Antigravity CLI ('agy') not found."
  AGY_URL="https://antigravity.google/cli/install.sh"
  DO_INSTALL=1
  [ "${AGY_AUTO_INSTALL:-1}" = 0 ] && DO_INSTALL=0
  if [ "$DO_INSTALL" = 1 ]; then
    echo "  Installing it for you from $AGY_URL ..."
    echo "  (to skip this, run:  AGY_AUTO_INSTALL=0 ./install.sh)"
  fi
  if [ "$DO_INSTALL" = 1 ]; then
    if curl -fsSL "$AGY_URL" | bash; then
      export PATH="$HOME/.local/bin:$PATH"
      if command -v agy >/dev/null 2>&1; then
        ok "Antigravity CLI installed: $(command -v agy)"
        warn "If 'agy' is not found in a new terminal, add to ~/.zshrc or ~/.bashrc:"
        warn '  export PATH="$HOME/.local/bin:$PATH"'
      else
        warn "agy installer finished but 'agy' is not on PATH yet. Open a new terminal."
        MISSING=1
      fi
    else
      warn "agy install failed. Install it by hand:  curl -fsSL $AGY_URL | bash"
      MISSING=1
    fi
  else
    warn "Skipped. Install it later with:"
    warn "  curl -fsSL $AGY_URL | bash"
    warn "(or re-run without AGY_AUTO_INSTALL=0 to install it automatically)"
    MISSING=1
  fi
fi
echo

# 3. Copy the skill
echo "Installing skill to $SKILL_DIR ..."
mkdir -p "$SKILL_DIR"
for f in SKILL.md run.sh agy-status.sh agy-accounts.sh think-like-claude.md self-review.md; do
  dest="$SKILL_DIR/$f"
  if [ -e "$dest" ] && cmp -s "$REPO_DIR/skill/$f" "$dest"; then
    ok "$f already up to date"
    continue
  fi
  backup "$dest"
  cp "$REPO_DIR/skill/$f" "$dest"
  ok "installed $f"
done
chmod +x "$SKILL_DIR/run.sh" "$SKILL_DIR/agy-status.sh" "$SKILL_DIR/agy-accounts.sh"
echo

# 4. Add the rule to ~/.claude/CLAUDE.md once
echo "Adding the delegation rule to $CLAUDE_MD ..."
mkdir -p "$CLAUDE_DIR"
if [ -f "$CLAUDE_MD" ] && grep -qF "$RULE_MARKER" "$CLAUDE_MD"; then
  ok "rule already present - left CLAUDE.md unchanged"
else
  backup "$CLAUDE_MD"
  {
    if [ -s "$CLAUDE_MD" ]; then printf '\n'; fi
    cat "$RULE_FILE"
  } >> "$CLAUDE_MD"
  ok "rule added"
fi
echo

# 5. Next steps
echo "Done. Next steps:"
step=1
if [ "$MISSING" = 1 ]; then
  echo "  $step. Install the missing tool(s) listed above."; step=$((step+1))
fi
echo "  $step. Sign in to Antigravity once:  agy   (then check: agy models)"; step=$((step+1))
echo "  $step. Open a NEW Claude Code session (the skill loads at session start)."; step=$((step+1))
echo "  $step. In a git project, tell Claude:  use Antigravity to add a hello() function with a test"
