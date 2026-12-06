---
name: setup-cstack
description: Configure which models cstack uses per role, the reasoning budget, the Gemini 4 Neon panel seat, and (in Codex, the Gemini CLI, or other apps) the install steps that make cstack load in every session. Writes ~/.cstack/models.md. Use for /setup-cstack, $setup-cstack, /setup-pstack, "configure cstack models", or changing cstack's model choices.
---

# Setup cstack

Write `~/.cstack/models.md`.
This file sets the model tier for each cstack role, the model for each tier in each app, and the starting effort.
Read `AGENTS.md` ("Models") and your app's adapter before you start.

## Steps

### 1. Name the app

Use the `cstack app` line from the session context: `claude-code`, `codex`, `gemini`, or `generic`.
For `generic`, ask the user for a short app name (for example `opencode`). Use it as `<app>` below.

### 2. Load current state

If `~/.cstack/models.md` exists, read it.
If only `~/.claude/cstack-models.md` exists, read that. Its role values are Claude aliases. Turn `opus` into `strong`, `sonnet` into `fast`, and `haiku` into `small`, and keep any other value.
Treat the `# budget` line, the tier lines, and the role lines as the current choices.
Keep tier lines for other apps exactly as they are.
Drop any role line whose role is not in step 7, such as `hardest tasks`, `how explorer`, `why investigators`, `reflect tooling`, or `architect runners`. pstack retired those roles.

A file without the `# defaults: 3` line comes from an older setup. That setup wrote a line for every role, so some of its values are old defaults, not choices. Replace these:

- A code role (`feature, refactoring`, `bug-fix`, `perf-issue`, `hillclimb`) or `swarm workers` set to `fast` takes its step 7 default. pstack moved that work from Grok to Opus.
- `arena runners` or `interrogate reviewers` set to exactly `strong, fast` takes its step 7 list.
- `arena cross-judge pool` set to exactly `strong, fast` takes its step 7 list.
- The `effort` line becomes the `# budget` line: `max` or `xhigh` is `large`, `high` is `medium`, lower is `small`. Old budget names map the same way: `max` and `balanced` are `large`, `lean` is `medium`.
- In a panel role, a `gemini` entry with no level becomes `gemini xhigh`.

Every other value is the user's choice and stays. Tell the user which lines you dropped and which values you replaced.

### 3. Map the tiers for this app

- `claude-code`: the defaults are `strong: opus`, `fast: sonnet`, `small: haiku`. Ask if the user's plan includes `fable`. If it does, recommend `fast: fable`, which matches pstack's panels (Fable 5.2 is its own family, apart from Opus). Never put `fable` on `strong`.
- `codex`: list the models this session can pass to a subagent, if you can see them. Otherwise ask the user to paste the model names they have. Ask which one is `strong` and which is `fast`. `fast` should differ from `strong`, since it gives the panels a second view. Never write a model name you have not confirmed.
- `gemini`: the default is `strong: gemini-4-neon`. Ask which other Gemini model, if any, should be `fast`.
- `generic`: ask the user which models their app can run, and which is `strong`, `fast`, and (optional) `small`. If one is a small local model (about 30B parameters or under), map it only to `small`, and explain why in one line (see "Small and local models" in `AGENTS.md`).

Ask with the question tool your adapter names. Offer short options and mark your recommendation.

### 4. Check the cross-vendor tools

Run `command -v claude codex gemini` with the shell. Each one found can be a panel entry (see "Cross-vendor entries" in `AGENTS.md`).

If `gemini` is installed, offer to add Gemini 4 Neon level aliases to `~/.gemini/settings.json`. On yes:

1. Read the file. Keep every key in it. Create it as `{}` if it does not exist.
2. Under `modelConfigs.customAliases`, add `gemini-4-neon-low`, `gemini-4-neon-medium`, `gemini-4-neon-high`, and `gemini-4-neon-xhigh`, each shaped like the example in `adapters/gemini-cli.md` with its own `thinkingLevel` (`LOW`, `MEDIUM`, `HIGH`, `XHIGH`). Replace an alias of the same name only if cstack wrote it.
3. Test each alias once: `gemini -m gemini-4-neon-<level> -p "Reply with OK"`. Remove an alias the CLI or the API rejects, and tell the user which ones.

If `gemini` is not installed, say once that the default panels include a Gemini 4 Neon seat, which is skipped until the Gemini CLI is installed and signed in. Offer the install command, `npm install -g @google/gemini-cli`, and do not run it.

### 5. Ask for a budget

Offer these options, and name the current budget when the file records one:

- `large — xhigh reasoning` (the default)
- `medium — high reasoning`
- `small — medium reasoning`

The budget moves every role's level. `large` keeps it, `medium` lowers it one step, and `small` lowers it two, on the ladder `xhigh` > `high` > `medium` > `low`. A level at the bottom stays there. No role runs above `xhigh`.
With `small`, if the app has a `small` tier, offer to set `swarm workers` to `small`.

### 6. Confirm

Show every role with its tier and level, and every tier with its model for this app, in one table.
Ask the user to accept, or to change specific roles.
A role can also name a real model, `inherit` (the parent session's model), or a cross-vendor entry, each with a level after it.
Panel roles take a list. One subagent runs per entry, so the list length sets the count.
Arena's cross-judge runs only on a vendor other than the parent's, trying `arena cross-judge pool` entries in order.
If no entry in the pool is from another vendor, or the only one is a tool that step 4 did not find, say that arena will skip its judge, and offer to add an installed cross-vendor tool to that line (see "Model families" in `AGENTS.md`).

### 7. Write the file

Overwrite the whole file, so re-runs stay idempotent. Keep other apps' tier lines. Shape, with the `large` budget:

```
# cstack model configuration. One line per role.
# Values: a tier (strong, fast, small), a real model, inherit, or claude, codex, gemini,
# each with an optional level (low, medium, high, xhigh).
# "<app> <tier>: <model>" lines map a tier to a model in one app.
# defaults: 3
# budget: large (xhigh)
claude-code strong: opus
claude-code fast: sonnet
claude-code small: haiku
feature, refactoring: strong xhigh
bug-fix: strong xhigh
perf-issue: strong xhigh
hillclimb: strong xhigh
judgment and prose: strong xhigh
swarm workers: strong high
arena runners: fast high, strong high, gemini xhigh
arena cross-judge pool: strong high, gemini xhigh
interrogate reviewers: fast high, strong high, gemini xhigh
```

Write each level after the budget moves it. With `medium`, `strong xhigh` is written `strong high`, and `gemini xhigh` is written `gemini high`.
Create `~/.cstack/` if it does not exist.

### 8. Make cstack load every session (Codex, Gemini CLI, and generic only)

- `codex`: if the session context has no cstack section, the plugin hook is not trusted yet. Tell the user to trust it in `/hooks`. Also offer to add this block to `~/.codex/AGENTS.md` (create the file if needed, and never remove what is there):

  ```
  ## cstack
  cstack is installed at <cstack root>.
  Before engineering work, read <cstack root>/AGENTS.md and <cstack root>/adapters/codex.md.
  ```

  Then offer to run `<cstack root>/scripts/install-codex-agents.sh`, which installs the `poteto-agent` and `comment-sicko` custom agents.
- `gemini`: the extension loads cstack, so there is nothing to install. If the session context has no cstack section, tell the user to run `gemini extensions install https://github.com/cullanash/c-stack` and start a new session. If any copies from the manual install are left (see "Moving from the manual install" in `adapters/gemini-cli.md`), offer to remove them. Remove only links that point into a cstack clone, the two cstack agent files, and the `## cstack` block.
- `generic`: offer to run `<cstack root>/scripts/install.sh <skills-folder>` for the app's skills folder, and to add the block it prints to the app's `AGENTS.md`.

### 9. Tell the user

Say that the file is written and that it applies to new sessions.
Say that they can run setup again in any app. Each app keeps its own tier lines.

### 10. Offer a verification skill (optional)

Check if the project has a way to drive the real app for proof (a `verify-*` skill in the project's skills folder, or a test harness).
If not, offer this one time: "Do you want a project-local verification skill, so agents can drive the app and prove that changes work? I can make one with create-verification-skill."
If the user says yes, run `create-verification-skill`.
If the user says no, continue.

### 11. Offer a formal verification skill (optional)

Check if the project already has a formal verification skill (a project skill that runs a model checker, a proof, or another verifier against the code).
If not, offer this one time: "Do you want a formal verification skill, so agents can prove a key property of your code holds in every case in scope, not only the cases tests reach? I can make one with create-formal-verification-skill."
If the user says yes, run `create-formal-verification-skill`.
If the user says no, continue.
