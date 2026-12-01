#!/usr/bin/env bash
# agy-accounts.sh - keep several Antigravity sign-ins side by side.
#
# agy signs in ONE Google account per home folder. So each extra account gets its own
# small home folder (a "profile") under ~/.agy_accounts/accN, and agy is run with
# HOME pointing at it. Nothing gets signed out, and profiles can run at the same time.
#
#   main  = your normal sign-in (the real ~/.gemini)
#   2, 3  = extra profiles, ~/.agy_accounts/acc2, acc3, ...
#
# Usage:
#   agy-accounts.sh login <N>            sign in profile N (YOU do the browser step)
#   agy-accounts.sh list                 which profiles have a saved sign-in
#   agy-accounts.sh status <N|main>      weekly / 5-hour usage left for one profile
#   agy-accounts.sh run <N|main> <task>  run the delegation (run.sh) as that profile
#
# Use accounts you own. Don't rotate accounts just to get around Google's usage limits.
set -euo pipefail

ROOT="${AGY_PROFILES_DIR:-$HOME/.agy_accounts}"
REAL_HOME="$HOME"
AGY="${AGY_BIN:-$(command -v agy || echo "$HOME/.local/bin/agy")}"
HERE="$(cd "$(dirname "$0")" && pwd)"
HIDE_EMAIL='s/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+/<email hidden>/g'

die() { echo "error: $*" >&2; exit 1; }
[ -x "$AGY" ] || die "agy not found. Install: curl -fsSL https://antigravity.google/cli/install.sh | bash"

# profile_home <N|main> -> prints the HOME to use
profile_home() {
  case "${1:-}" in
    main) echo "$REAL_HOME" ;;
    ''|*[!0-9]*) die "profile must be a number (2, 3, ...) or 'main'" ;;
    *) echo "$ROOT/acc$1" ;;
  esac
}

signed_in() { # signed_in <home> -> "yes" or "no". Looks for a saved login (token file, or an item in the profile keychain); never reads the secret.
  local H="$1" KC="$1/Library/Keychains/login.keychain-db"
  if [ -s "$H/.gemini/antigravity-cli/antigravity-oauth-token" ]; then echo yes; return; fi
  if [ "$H" != "$REAL_HOME" ] && [ -e "$KC" ] && HOME="$H" security dump-keychain "$KC" 2>/dev/null | grep -q '"svce"<blob>="gemini"'; then echo yes; return; fi
  echo no
}

# prep_keychain <profile home>: macOS only. agy stores its login in the Keychain, and a profile's
# home folder has none, so macOS shows a "Keychain Not Found" pop-up. Give each profile its own
# small keychain (empty password, never auto-locks). Your real login keychain is not touched.
prep_keychain() {
  [ "$(uname)" = Darwin ] && command -v security >/dev/null 2>&1 || return 0
  local P="$1" KC="$1/Library/Keychains/login.keychain-db"
  [ "$P" = "$REAL_HOME" ] && return 0
  if [ ! -e "$KC" ]; then
    mkdir -p "$P/Library/Keychains"
    HOME="$P" security create-keychain -p "" login.keychain >/dev/null 2>&1 || return 0
    HOME="$P" security default-keychain -s "$KC" >/dev/null 2>&1 || true
    HOME="$P" security set-keychain-settings "$KC" >/dev/null 2>&1 || true
  fi
  HOME="$P" security unlock-keychain -p "" "$KC" >/dev/null 2>&1 || true
}

cmd="${1:-help}"; shift || true
case "$cmd" in
  login)
    P="$(profile_home "${1:-}")"
    [ "$1" = main ] && die "'main' is your normal login: just run 'agy' yourself."
    mkdir -p "$P/.gemini/config"
    prep_keychain "$P"
    # share your MCP servers and skills with this profile
    [ -e "$REAL_HOME/.gemini/config/mcp_config.json" ] && [ ! -e "$P/.gemini/config/mcp_config.json" ] && ln -s "$REAL_HOME/.gemini/config/mcp_config.json" "$P/.gemini/config/mcp_config.json"
    [ -e "$REAL_HOME/.gemini/config/skills" ] && [ ! -e "$P/.gemini/config/skills" ] && ln -s "$REAL_HOME/.gemini/config/skills" "$P/.gemini/config/skills"
    echo "Profile $1 folder: $P"
    echo "A browser opens. Sign in with the Google account for profile $1, click Allow,"
    echo "then paste the code here in the terminal if it asks, and press Enter."
    HOME="$P" "$AGY" -p "Reply with just: LOGGED IN as profile $1" --print-timeout 600s
    ;;
  list)
    echo "profile   signed in"
    printf '%-9s %s\n' main "$(signed_in "$REAL_HOME")"
    for d in $(ls -d "$ROOT"/acc[0-9]* 2>/dev/null | sort -V); do
      printf '%-9s %s\n' "${d##*/acc}" "$(signed_in "$d")"
    done
    echo "(emails are never shown. 'signed in' = a saved login exists; 'status N' proves it works.)"
    ;;
  status)
    P="$(profile_home "${1:-}")"
    [ "$(signed_in "$P")" = yes ] || die "profile $1 is not signed in. Run: agy-accounts.sh login $1"
    prep_keychain "$P"
    echo "== Usage left (profile $1) =="
    HOME="$P" "$AGY" -p "/usage" --print-timeout 90s 2>&1 | sed -E "$HIDE_EMAIL"
    echo; echo "== Credits (profile $1) =="
    HOME="$P" "$AGY" -p "/credits" --print-timeout 90s 2>&1 | sed -E "$HIDE_EMAIL"
    ;;
  prep)  # used by run.sh / agy-status.sh
    prep_keychain "$(profile_home "${1:-}")"
    ;;
  run)
    N="${1:-}"; shift || true
    [ -n "$N" ] && [ $# -ge 1 ] || die "usage: agy-accounts.sh run <N|main> <task file or text>"
    P="$(profile_home "$N")"
    [ "$(signed_in "$P")" = yes ] || die "profile $N is not signed in. Run: agy-accounts.sh login $N"
    prep_keychain "$P"
    AGY_PROFILE="$N" exec "$HERE/run.sh" "$@"
    ;;
  *)
    sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
    ;;
esac
