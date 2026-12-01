## Antigravity Delegation Rule
- When I explicitly say "use Antigravity", or when a task is straightforward (boilerplate code, simple UI components, CSS tweaks, unit tests, or repetitive edits), DO NOT write the code yourself.
- Instead, write a clear, self-contained task and run it through the `antigravity-delegate` skill (`~/.claude/skills/antigravity-delegate/run.sh`) in the current project directory, so Gemini handles the generation with the "think like Claude" brief and a self-review pass.
- Once it completes, review the changed files (`git diff` or read the files), run the project's checks, and only step in if fixes are needed.
- Keep architecture decisions, security, auth, payments and tricky bugs for yourself.
- Accounts: the skill supports several Antigravity accounts as profiles (`agy-accounts.sh list`, `AGY_PROFILE=N run.sh task.txt`, `agy-status.sh` for usage left). Use the profile I name, otherwise `main`. I sign in myself (`agy-accounts.sh login N`); never read or print anything under `~/.agy_accounts`, and never show emails unless I ask.
