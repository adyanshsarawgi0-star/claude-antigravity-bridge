#!/usr/bin/env bash
# agy-status.sh - how many Antigravity accounts are signed in, and how much usage is left.
# The email is HIDDEN unless you pass --email.
#
# Usage: agy-status.sh [--email]
# Env:   AGY_PROFILE=<N|main>  check another profile (see agy-accounts.sh)
set -euo pipefail

SHOW_EMAIL=0
[ "${1:-}" = "--email" ] && SHOW_EMAIL=1

AGY="${AGY_BIN:-$(command -v agy || echo "$HOME/.local/bin/agy")}"
[ -x "$AGY" ] || { echo "agy not found. Install: curl -fsSL https://antigravity.google/cli/install.sh | bash" >&2; exit 1; }

if [ -n "${AGY_PROFILE:-}" ] && [ "$AGY_PROFILE" != main ]; then
  case "$AGY_PROFILE" in *[!0-9]*) echo "AGY_PROFILE must be a number or main" >&2; exit 2;; esac
  "$(cd "$(dirname "$0")" && pwd)/agy-accounts.sh" prep "$AGY_PROFILE" || true   # avoids the macOS "Keychain Not Found" pop-up
  export HOME="${AGY_PROFILES_DIR:-$HOME/.agy_accounts}/acc$AGY_PROFILE"
  [ -d "$HOME/.gemini" ] || { echo "profile $AGY_PROFILE is not set up. Run: agy-accounts.sh login $AGY_PROFILE" >&2; exit 2; }
fi
ACCOUNTS_FILE="$HOME/.gemini/google_accounts.json"

echo "== Accounts =="
if [ -n "${AGY_PROFILE:-}" ] && [ "$AGY_PROFILE" != main ]; then
  if [ -s "$HOME/.gemini/antigravity-cli/antigravity-oauth-token" ]; then echo "Profile $AGY_PROFILE: signed in"; else echo "Profile $AGY_PROFILE: not signed in"; fi
elif [ -f "$ACCOUNTS_FILE" ]; then
  python3 -I - "$ACCOUNTS_FILE" "$SHOW_EMAIL" <<'PY'
import json, sys
path, show = sys.argv[1], sys.argv[2] == "1"
d = json.load(open(path))
active = d.get("active")
old = [x for x in d.get("old", []) if x]

def fmt(e):
    if not e:
        return "none"
    return e if show else "(hidden)"

print("Signed in (active): %d" % (1 if active else 0))
print("Other saved accounts: %d" % len(old))
if active:
    print("Active account: " + fmt(active))
for e in old:
    print("Saved account:  " + fmt(e))
if not show:
    print("(email hidden - run with --email to show it)")
PY
else
  echo "No account found. Run 'agy' once in a terminal and sign in."
fi

echo
echo "== Usage left (active account) =="
"$AGY" -p "/usage" --print-timeout 90s 2>&1 | sed -E 's/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+/<email hidden>/g'

echo
echo "== Credits =="
"$AGY" -p "/credits" --print-timeout 90s 2>&1 | sed -E 's/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+/<email hidden>/g'

echo
echo "Plan (Free or Pro): agy does not print this - check it in the Antigravity app/account page."
