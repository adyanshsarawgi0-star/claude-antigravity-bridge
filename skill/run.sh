#!/usr/bin/env bash
# claude-antigravity-bridge: delegate a coding task to Gemini through the
# Antigravity CLI (agy), making it work like Claude: a think-first brief,
# then a second self-review pass. Run it from your project's root folder.
#
# Usage: run.sh <task-file-or-text>
# Env:   AGY_MODEL   model id from `agy models` (default gemini-4-hydrogen-high).
#                    Lighter/faster: gemini-4-hydrogen-medium or -low.
#                    Harder tasks:   gemini-4-hydrogen-xhigh.
#        AGY_TIMEOUT time limit per pass (default 900s)
#        AGY_REVIEW=0 skip the self-review pass (good for tiny edits)
#        AGY_ALLOW   JSON list replacing the command allowlist below
#        AGY_BIN     path to agy if it is not on your PATH
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"
AGY="${AGY_BIN:-$(command -v agy || echo "$HOME/.local/bin/agy")}"
MODEL="${AGY_MODEL:-gemini-4-hydrogen-high}"
TIMEOUT="${AGY_TIMEOUT:-900s}"

# Headless agy can't ask for permission: ANY command not allowed here is auto-denied
# and ends the run with no output. So pre-allow read-only look-around commands
# (ls, cat, grep...) plus build/type-check/lint/test. Build and test commands run
# the project's own code, so use this only on projects you trust. Override with AGY_ALLOW='["command(x)",...]'.
ALLOW="${AGY_ALLOW:-[\"write_file(**)\",\"command(ls)\",\"command(pwd)\",\"command(cat)\",\"command(head)\",\"command(tail)\",\"command(wc)\",\"command(grep)\",\"command(tree)\",\"command(file)\",\"command(git log)\",\"command(git show)\",\"command(git ls-files)\",\"command(python3 -m py_compile)\",\"command(node --check)\",\"command(git diff)\",\"command(git status)\",\"command(node --test)\",\"command(npm test)\",\"command(npm run build)\",\"command(npm run lint)\",\"command(npm run typecheck)\",\"command(npx tsc --noEmit)\",\"command(npx eslint)\",\"command(pnpm test)\",\"command(pnpm build)\",\"command(yarn test)\",\"command(yarn build)\",\"command(pytest)\",\"command(python -m pytest)\",\"command(python3 -m pytest)\",\"command(python3 -m unittest)\",\"command(python -m unittest)\",\"command(ruff check)\",\"command(go build)\",\"command(go test)\",\"command(cargo build)\",\"command(cargo test)\"]}"
SETTINGS="{\"permissions\":{\"allow\":$ALLOW}}"

if [[ $# -ge 1 && -f "$1" ]]; then task="$(cat "$1")"; else task="$*"; fi
[[ -z "${task// }" ]] && { echo "usage: run.sh <task file or text>" >&2; exit 2; }

LIMITS="## TOOL LIMITS (headless run - read first)
Only these shell commands are allowed: ls, pwd, cat, head, tail, wc, grep, tree, file, git diff/status/log/show/ls-files, python3 -m py_compile, node --check, and the project's build/test/lint commands. Any other shell command is blocked and ENDS the whole run, so never use rm, mv, cp, mkdir, touch, echo >, curl, npm install, or run scripts. Prefer your built-in file read/list tools, and always create and edit files with your file-writing tools, never with the shell.
"

prompt="$LIMITS
$(cat "$DIR/think-like-claude.md")
$task"

echo "== Pass 1: implement ($MODEL) ==" >&2
"$AGY" -p "$prompt" --model "$MODEL" --mode accept-edits --settings "$SETTINGS" --print-timeout "$TIMEOUT"

if [[ "${AGY_REVIEW:-1}" != "0" ]]; then
  echo "== Pass 2: self-review ($MODEL) ==" >&2
  "$AGY" -c -p "$LIMITS
$(cat "$DIR/self-review.md")" --model "$MODEL" --mode accept-edits --settings "$SETTINGS" --print-timeout "$TIMEOUT"
fi
