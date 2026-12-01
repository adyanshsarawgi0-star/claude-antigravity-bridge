---
name: antigravity-delegate
description: Offload coding work to Gemini through the Antigravity CLI (`agy`) to save Claude usage, with a "think like Claude" brief and an automatic self-review pass so the output is careful, complete and in the project's style. Use when the user says "use Antigravity", "use agy", "delegate to Gemini", or when the task is straightforward - boilerplate, simple UI components, CSS tweaks, unit tests, renames, or repetitive edits. Not for architecture decisions, tricky debugging, or security-sensitive code.
---

# Antigravity delegation (Claude plans and reviews, Gemini writes)

`agy` must be installed and signed in (`agy --version`, `agy models`). The model comes from `AGY_MODEL` (default `gemini-4-hydrogen-high`); use whatever the user named, or a model listed by `agy models`.

Gemini on its own tends to rush: skips reading the code, leaves placeholders, misses edge cases. This skill fixes that in three layers:
1. **`think-like-claude.md`** - prepended to every task: understand -> investigate conventions -> plan -> edge cases -> write -> run checks -> re-read diff -> report.
2. **`self-review.md`** - a second agy pass in the same conversation where Gemini reviews and fixes its own diff.
3. **Your review** (Claude) - final gate. Never skip it.

## When to delegate
- Delegate: boilerplate, scaffolding, simple components, styling/CSS, unit tests, docstrings, mechanical/repetitive edits, simple scripts.
- Keep for yourself: design decisions, multi-system refactors, subtle bugs, security/auth/payments code, anything needing context that is hard to write down.

## Steps

1. **Snapshot state** - in a git repo `git status --short` (note pre-existing changes); otherwise note the relevant files first.

2. **Write a precise task** (Gemini cannot see this conversation). Save it to a temp file using this shape:
   ```
   GOAL: <one sentence>
   CONTEXT: <what the app is, stack, anything from this conversation it needs>
   FILES TO EDIT/CREATE: <exact paths>
   DO NOT TOUCH: <paths, or "anything else">
   STYLE EXAMPLE: <path of an existing file to copy patterns from>
   REQUIREMENTS:
   - <specific behaviour 1>
   - <edge cases / states to handle>
   ACCEPTANCE: <how to verify, e.g. `npm run build` and `npm test` pass>
   ```
   Be concrete: name functions, props, class names, exact text. Vague tasks get vague code. Never put secrets, API keys or `.env` values in the task.

3. **Run from the project root** (in the background if it may exceed ~2 minutes):
   ```bash
   ~/.claude/skills/antigravity-delegate/run.sh /path/to/task.txt
   ```
   Pass 1 implements with the Claude-style brief, pass 2 self-reviews and fixes; both use `--mode accept-edits`.
   - Skip the review pass for tiny edits: `AGY_REVIEW=0 run.sh ...`
   - Longer timeout: `AGY_TIMEOUT=1800s run.sh ...`
   - Other model: `AGY_MODEL=gemini-4-hydrogen-medium run.sh ...`
   - Never add `--dangerously-skip-permissions` unless the user asks.

4. **Review it yourself** - always:
   - `git diff` (or read the changed files). Only intended files changed?
   - Read Gemini's FINAL REPORT and REVIEW FINDINGS; check any "assumptions".
   - Run the project's build/tests/linter.
   - Small issues: fix them yourself. Bigger misses: send a corrective follow-up in the same conversation:
     `agy -c -p "<what is wrong and exactly how to fix it>" --model "${AGY_MODEL:-gemini-4-hydrogen-high}" --mode accept-edits --print-timeout 900s`

5. **Report** to the user: what was delegated, what changed, what you fixed after review.

## Accounts and usage
When the user asks how many accounts are signed in, how much usage is left, or "5 hour / weekly limit", run:
```bash
~/.claude/skills/antigravity-delegate/agy-status.sh
```
It prints the account count, the weekly and 5-hour limit left, and credits. **Never show the email** unless the user asks for it; then run it with `--email`. It cannot tell Free from Pro: say that, and send the user to the Antigravity account page. Usage is for one account at a time.

### More than one account (profiles)
`agy` keeps one sign-in per home folder, so extra accounts live in profiles: `~/.agy_accounts/acc2`, `acc3`, ... (`main` = the normal sign-in).
- `~/.claude/skills/antigravity-delegate/agy-accounts.sh list` - which profiles have a saved sign-in (never shows emails).
- `agy-accounts.sh status N` or `AGY_PROFILE=N agy-status.sh` - usage left for profile N.
- Run a task as a profile: `AGY_PROFILE=N ~/.claude/skills/antigravity-delegate/run.sh task.txt` (or `agy-accounts.sh run N task.txt`). Use the profile the user names; otherwise `main`.
- **Signing in a profile is the user's job**: tell them to run `agy-accounts.sh login N` in their own terminal (browser step, you can't enter their login). Never read or print anything under `~/.agy_accounts` or the token files.
- Don't rotate accounts to get around usage limits; use the account the user picked.

## Troubleshooting
- `agy: command not found` - it installs to `~/.local/bin/agy`; add that folder to PATH or reinstall: `curl -fsSL https://antigravity.google/cli/install.sh | bash`.
- Sign-in errors - ask the user to run `agy` once in a normal terminal and sign in (for a profile: `agy-accounts.sh login N`).
- `jetski: no output produced — a tool required the "command" permission...` - headless mode auto-denies any shell command not in `run.sh`'s allowlist, and one denial ends the run with nothing done. Find the blocked command with `agy -p "..." --output-format stream-json | grep -o '"CommandLine":"[^"]*"'`, then add a safe read-only/check command to the allowlist in `run.sh`, or pass `AGY_ALLOW` for one run.
- List models: `agy models`.
