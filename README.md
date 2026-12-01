# claude-antigravity-bridge

Claude Code plans the work and reviews the result. Antigravity (Gemini, through the `agy` CLI) writes the boring code.
You get Claude's judgement where it matters, and your Claude usage lasts much longer.
One install script, one skill, one rule in your `CLAUDE.md`.

## What you need

- **Claude Code** (`claude` on your PATH)
- **Antigravity CLI** (`agy`), installed and signed in once
- **macOS or Linux** (bash)
- Recommended: your project in a **git** repo, so every change can be reviewed and undone

`install.sh` installs `agy` for you if it is missing (it runs Google's official installer). To skip that, run `AGY_AUTO_INSTALL=0 ./install.sh` and install `agy` yourself:

```bash
curl -fsSL https://antigravity.google/cli/install.sh | bash
```

After the install, run `agy` once in a terminal to sign in, and check it with `agy models`.

## Install

```bash
git clone https://github.com/adyanshsarawgi0-star/claude-antigravity-bridge.git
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

You can also run the bridge by hand, without Claude, on the demo project. From the cloned repo folder:

```bash
cp -R examples/demo ~/bridge-demo && cp examples/task-template.txt ~/bridge-demo/task.txt
```

```bash
cd ~/bridge-demo && git init -q && ~/.claude/skills/antigravity-delegate/run.sh task.txt
```

## Set it up with Claude (easiest way)

1. **Paste the repo into Claude Code** and say:
   > Install this repo for me: https://github.com/YOUR-USERNAME/claude-antigravity-bridge
   > Clone it, run `./install.sh`, and tell me what's left.

   Claude clones it and installs the skill and rule. It will also install `agy` if it's missing.
2. **Sign in to Antigravity yourself, once.** Claude can't do this part: it needs your Google login, and Claude never enters passwords for you. Open a terminal and run:
   ```bash
   agy
   ```
   A browser window opens. Sign in with your Google account, then type `/exit`.
3. **Ask Claude to check it works:**
   > Check my Antigravity setup: how many accounts are signed in, and how much usage is left?

   Claude runs `agy-status.sh` and answers.
4. **Start a new Claude Code session** and say `use Antigravity ...` on any simple task.

### Check accounts and usage

```bash
~/.claude/skills/antigravity-delegate/agy-status.sh          # email hidden
~/.claude/skills/antigravity-delegate/agy-status.sh --email  # show the email
```

Example output (numbers change):

```
== Accounts ==
Signed in (active): 1
Other saved accounts: 0
Active account: (hidden)

== Usage left (active account) ==
Gemini Models   Weekly Limit Remaining      97%   <reset time>
Gemini Models   Five Hour Limit Remaining   97%   <reset time>

== Credits ==
Remaining credits   0
```

- **Weekly limit** and **5-hour limit** are the two limits `agy` reports through its `/usage` command. The percentage is what is left.
- The reset times are shown in UTC.
- Usage is for **one** account at a time. For another profile, use `AGY_PROFILE=3 agy-status.sh` or `agy-accounts.sh status 3`.
- `agy` does **not** say whether an account is Free or Pro. Check that on your Antigravity account page. For what Free and Pro get, see [Free vs Pro accounts](#free-vs-pro-accounts).
- Claude shows your email only if you ask for it.

### Using more than one account (profiles)

`agy` signs in **one Google account per home folder**. Signing in again in the same folder replaces the old account. The fix is to give each extra account its **own small home folder** (a *profile*). The profiles don't affect each other: nothing gets signed out, and they can run at the same time.

```
~/.gemini                 <- "main": your normal sign-in
~/.agy_accounts/acc2/     <- profile 2: its own sign-in
~/.agy_accounts/acc3/     <- profile 3: its own sign-in
```

`agy` looks for its sign-in inside `HOME`. Running it as `HOME=~/.agy_accounts/acc3 agy ...` makes it use profile 3. The helper script does that for you:

```bash
~/.claude/skills/antigravity-delegate/agy-accounts.sh login 2     # sign in profile 2 (you do the browser step)
~/.claude/skills/antigravity-delegate/agy-accounts.sh login 3     # then 3, 4, ... one per account
~/.claude/skills/antigravity-delegate/agy-accounts.sh list        # which profiles are signed in (emails never shown)
~/.claude/skills/antigravity-delegate/agy-accounts.sh status 3    # weekly and 5-hour usage left for profile 3
~/.claude/skills/antigravity-delegate/agy-accounts.sh run 3 task.txt   # run the bridge as profile 3
```

How to sign in a profile: run `agy-accounts.sh login N` in your own terminal. A browser opens, you pick the Google account and click Allow, and if it shows a code you paste it back into the terminal. Claude can't do this step, because it needs your Google login.

Using it with Claude: tell Claude which profile to use, for example "use Antigravity with account 3". Claude then runs `AGY_PROFILE=3 run.sh task.txt`. If you say nothing, it uses `main`.

Good to know:
- On macOS, each profile gets its own small keychain in its folder, so you don't get the "Keychain Not Found" pop-up. It has an empty password and holds only that profile's Antigravity sign-in. Your real login keychain is not touched. If you ran `HOME=... agy` by hand before and saw the pop-up, click **Cancel**, then use the helper script instead.
- Profile folders hold your sign-in tokens. Never share or commit `~/.agy_accounts`.
- A profile runs with a different `HOME`, so tools that read `~/.gitconfig`, `~/.npmrc` or a Node version manager from your real home won't see them while it runs. Project-local config still works.
- A profile can be signed in but still blocked by Google (for example an account that fails an age check). `status N` shows whether it really works.
- Use accounts you own. Rotating accounts just to get around Google's usage limits can break Google's terms and get accounts flagged, so don't.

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
| `skill/agy-accounts.sh` | Sign in and use several accounts side by side (profiles) |
| `skill/agy-status.sh` | Shows accounts signed in and usage left |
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
| `AGY_PROFILE` | `main` | Run as another signed-in account, e.g. `3` (see [profiles](#using-more-than-one-account-profiles)) |

## Free vs Pro accounts

Model list below is what `agy models` showed on the author's account with `agy` 1.5.21. Run `agy models` yourself to see yours.

The skill, `run.sh` and the review loop are plain scripts around `agy`, so they work on every plan. What differs is the quota. This table follows [Google's Antigravity plans page](https://antigravity.google/docs/plans) (checked 2 Dec 2026). Google gives no exact numbers, and says limits can change.

| | Free / Google AI Plus | Google AI Pro | Google AI Ultra |
|---|---|---|---|
| Quota | "A meaningful quota", refreshed **weekly** | A high quota, refreshed **every 5 hours** until the weekly limit is reached | The highest quota, refreshed every 5 hours |
| Weekly limit | Yes | Higher | Highest |
| 5-hour refresh | No | Yes | Yes |
| Models | Gemini 4 Hydrogen | Gemini 4 Neon, Carbon and Hydrogen, plus partner models | Full access |
| Extra usage with AI credits | No | Yes | Yes |

- Pro **trial** accounts get a lower quota and fewer models than paid Pro.
- Bigger tasks use more quota than small ones, which is one more reason to delegate only simple work.
- The `/usage` numbers (weekly and 5-hour) in `agy-status.sh` are what you actually have left. A Free account may show no 5-hour line.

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

`run.sh` pre-allows a limited list: look-around commands (`ls`, `cat`, `grep`, `head`, `tail`, `git diff/status/log/show`) and common build / lint / test commands (`npm test`, `npm run build`, `pytest`, `python3 -m unittest`, `go test`, `cargo test`, ...). It also tells Gemini which commands it may use.

**This is not a sandbox.** Build and test commands run the project's own code, and Gemini can write files (`write_file(**)`), including the files those commands run. Use the bridge only on projects you trust.

To see which command was blocked:

```bash
agy -p "your task" --output-format stream-json | grep -o '"CommandLine":"[^"]*"'
```

Then either add it to the `ALLOW` list in `skill/run.sh` (and reinstall), or pass your own list for one run:

```bash
AGY_ALLOW='["write_file(**)","command(ls)","command(cat)","command(make test)"]' ~/.claude/skills/antigravity-delegate/run.sh task.txt
```

Only add commands you are happy to run without being asked. Don't add `rm`, `find`, `curl`, `npm install` or similar.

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
