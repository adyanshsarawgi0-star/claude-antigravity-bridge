# claude-antigravity-bridge

Claude Code plans the work and reviews the result. Antigravity (Gemini, through the `agy` CLI) writes the boring code.
You get Claude's judgement where it matters, and your Claude usage lasts much longer.
One install script, one skill, one rule in your `CLAUDE.md`.

## What you need

- **Claude Code** (`claude` on your PATH)
- **Antigravity CLI** (`agy`), installed and signed in once
- **macOS or Linux** (bash)
- Recommended: your project in a **git** repo, so every change can be reviewed and undone

Install `agy` if you don't have it:

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```

Then run `agy` once in a terminal to sign in, and check it with `agy models`.

## Install

```bash
git clone https://github.com/YOUR-USERNAME/claude-antigravity-bridge.git
```

```bash
cd claude-antigravity-bridge
```

```bash
./install.sh
```

The installer copies the skill to `~/.claude/skills/antigravity-delegate/` and adds the rule from [CLAUDE_RULE.md](CLAUDE_RULE.md) to `~/.claude/CLAUDE.md`. Before it changes any existing file, it saves a `.bak-<timestamp>` copy. If the rule is already there, it leaves `CLAUDE.md` alone.

### Test it with one tiny task

Open a **new** Claude Code session inside any git project and say:

> use Antigravity to add a `hello()` function that returns "hi", with a unit test

Claude writes a task, runs it through Gemini, then shows you the diff and runs the test.

You can also run the bridge by hand, without Claude, from your project root:

```bash
~/.claude/skills/antigravity-delegate/run.sh examples/task-template.txt
```

## How it works

```
 You ──"use Antigravity"──> Claude Code
                              │  writes a precise task (GOAL / FILES / REQUIREMENTS / ACCEPTANCE)
                              ▼
                           run.sh ── adds the "think like Claude" brief + command allowlist
                              │
                              ▼
                     agy -p  (Gemini)  pass 1: read code, plan, write, run checks
                              │        pass 2: review own diff, fix problems
                              ▼
                        files in your project
                              │
                              ▼
                     Claude reviews the git diff, runs tests, fixes what's left
```

| File | What it does |
|---|---|
| `skill/SKILL.md` | Tells Claude when to delegate and the exact steps |
| `skill/run.sh` | Runs `agy` headless: pass 1 (implement), pass 2 (self-review) |
| `skill/think-like-claude.md` | Brief prepended to every task so Gemini works carefully |
| `skill/self-review.md` | Second-pass prompt: Gemini reviews and fixes its own change |
| `CLAUDE_RULE.md` | The rule block for your `~/.claude/CLAUDE.md` |
| `examples/task-template.txt` | The task shape Claude fills in |

### Settings (environment variables for `run.sh`)

| Variable | Default | Use it to |
|---|---|---|
| `AGY_MODEL` | `gemini-4-hydrogen-high` | Pick another model from `agy models` |
| `AGY_TIMEOUT` | `900s` | Give each pass more or less time |
| `AGY_REVIEW` | `1` | `0` skips the self-review pass (tiny edits) |
| `AGY_ALLOW` | built-in list | Replace the command allowlist (see below) |
| `AGY_BIN` | `agy` on PATH | Point at `agy` if it isn't on your PATH |

## Free vs Pro accounts

Model list below is what `agy models` showed on the author's account with `agy` 1.5.21. Run `agy models` yourself to see yours.

| | Free account | Pro account |
|---|---|---|
| This bridge (skill, `run.sh`, review loop) | Works | Works |
| Models `gemini-4-hydrogen-low / medium / high / xhigh` | [VERIFY] | Listed on the author's account [VERIFY: confirm the author's account tier] |
| Usage limits (requests per day / hour) | [VERIFY] | [VERIFY] |
| Speed / queueing | [VERIFY] | [VERIFY] |
| Antigravity Pro through the Jio offer | n/a | [VERIFY: offer terms and who qualifies] |

If a model isn't available on your account, set a lighter one, for example:

```bash
AGY_MODEL=gemini-4-hydrogen-medium ~/.claude/skills/antigravity-delegate/run.sh task.txt
```

## What to delegate (and what not to)

| Delegate to Antigravity | Keep with Claude |
|---|---|
| Boilerplate and scaffolding | Architecture and design decisions |
| Simple UI components | Security, auth, secrets |
| CSS and styling tweaks | Payments and money logic |
| Unit tests | Tricky or subtle bugs |
| Repetitive edits, renames, docstrings | Big refactors across many systems |
| Small scripts | Anything that needs context that's hard to write down |

## Known problems and fixes

### Run ends with "no output produced" (command auto-denied)

```
jetski: no output produced — a tool required the "command" permission that headless mode cannot prompt for, so it was auto-denied.
```

In headless mode (`agy -p`), nobody is there to approve a shell command. Any command that isn't on the allowlist is denied, **and that one denial ends the whole run** with nothing done.

`run.sh` pre-allows only safe commands: look-around commands (`ls`, `cat`, `grep`, `find`, `head`, `tail`, `git diff/status/log/show`) and common build / lint / test commands (`npm test`, `npm run build`, `pytest`, `python3 -m unittest`, `go test`, `cargo test`, ...). It also tells Gemini which commands it may use.

To see which command was blocked:

```bash
agy -p "your task" --output-format stream-json | grep -o '"CommandLine":"[^"]*"'
```

Then either add it to the `ALLOW` list in `skill/run.sh` (and reinstall), or pass your own list for one run:

```bash
AGY_ALLOW='["write_file(**)","command(ls)","command(cat)","command(make test)"]' ~/.claude/skills/antigravity-delegate/run.sh task.txt
```

Only add commands that are safe to run without asking you (read, build, test). Don't add `rm`, `curl`, `npm install` or similar.

### `--dangerously-skip-permissions`

This `agy` flag approves **every** action without asking: deleting files, installing packages, network calls, anything. It's **off** in this bridge. Only turn it on in a throw-away folder you don't care about, never in a real project or your home folder.

### Timeouts and the review pass

- Big task timing out? `AGY_TIMEOUT=1800s run.sh task.txt`
- Tiny edit and you want it faster? `AGY_REVIEW=0 run.sh task.txt` skips pass 2.

### `agy: command not found`

`agy` installs to `~/.local/bin`. Add it to your PATH (in `~/.zshrc` or `~/.bashrc`), then open a new terminal:

```bash
export PATH="$HOME/.local/bin:$PATH"
```

### Sign-in errors

Run `agy` once in a normal terminal and finish signing in. Then `agy models` should list models.

## Safety

- **Never give `agy` secrets.** Don't put API keys, passwords or `.env` values in a task.
- **Review every diff.** Claude does this by default; when you run `run.sh` by hand, check `git diff` yourself.
- **Work in a git repo**, commit before delegating, so you can undo with `git restore .` / `git stash`.
- Keep `--dangerously-skip-permissions` off.

## Assumptions

- The `agy` flags used here (`-p`, `-c`, `--model`, `--mode accept-edits`, `--settings`, `--print-timeout`, `--output-format stream-json`) come from `agy --help` on version 1.5.21. Newer versions may change them.
- Allowlist rules use the `command(<prefix>)` and `write_file(**)` format that `agy` accepts in `--settings`; a rule like `command(ls)` was tested to allow `ls -la`.
- The default model `gemini-4-hydrogen-high` is the one listed by `agy models` on the author's account. Free accounts may see different models.
- Skills load when a Claude Code session starts, so a new session is needed after installing.
- Tested on macOS. Linux should work (plain bash, no macOS-only commands), but wasn't tested.

## License

MIT
