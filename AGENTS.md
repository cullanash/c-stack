# cstack

cstack is pstack (by Lauren Tan, "poteto") made to run in any coding agent app.
The skills come from upstream pstack.
The skills were written for Cursor.
This file is the shared core. It applies in every app.
Each app also has an adapter in `adapters/` that maps Cursor tools, paths, and models to that app.

## Pick your adapter

| You are running in | Read |
|---|---|
| Claude Code | `adapters/claude-code.md` |
| Codex (CLI or desktop app) | `adapters/codex.md` |
| Gemini CLI | `adapters/gemini-cli.md` |
| Any other app (OpenCode, Cursor, a local-model harness, and so on) | `adapters/generic.md` |

Paths are relative to the cstack root. The session context names the root.
If the session context already includes your adapter, do not read it again.
Apply your adapter every time a cstack skill names a Cursor tool, path, or model.

## Default workflow

- Use `poteto-mode` for all non-trivial engineering work in this session.
- You do not need the user to type `/poteto-mode`.
- If a task needs rigor, load the `poteto-mode` skill and follow it.
- If the task is trivial (a one-line answer, a typo fix), skip the playbook.
- The user can turn this off. Stop when the user says "no poteto-mode" or similar.

## Loading skills

- Upstream marks most skills `disable-model-invocation`. The user can still run them by name.
- Only `poteto-mode` loads by itself.
- When a skill tells you to use another skill or a `principle-*` skill, read it by path.
- The path is `<cstack root>/skills/<name>/SKILL.md`.
- Paths inside a skill (for example `playbooks/bug-fix.md` or `scripts/watch-pr`) are relative to that skill's folder.

## Models

Skills name a model tier and a reasoning level, such as `strong high`, not a model.
Your adapter maps each tier to a real model in your app.

| Tier | Meaning | pstack's original |
|---|---|---|
| `strong` | The main model. Code, prose, judgment, swarm workers, verification. | Opus 5.5 |
| `fast` | A second model with a different view, for panel seats. | Fable 5.2 (Grok before pstack 0.15.42) |
| `small` | Optional. Cheap bulk work, such as a local model. | none |
| `inherit` | The parent session's model. | `inherit-parent`, `auto` |

A role can also name a cross-vendor entry, `claude`, `codex`, or `gemini`. pstack's Gemini 4 Neon seat is the `gemini` entry. See "Cross-vendor entries" below.

Skill text sometimes names pstack's models. Read the names this way:

| Skill text says | Means |
|---|---|
| Opus 5.5 | `strong` |
| Fable 5.2 as a panel seat | `fast` |
| The Fable exception (outside a panel, only when the user names it or two `strong xhigh` runs of the same brief failed) | A model above `strong`. In Claude Code that is `fable`, on plans that include it. Where your app has none, skip the escalation and say so in one line. |
| Gemini 4 Neon, a Gemini seat | The `gemini` entry |
| A `-fast` slug, "Opus 5.5 always runs its `-fast` slug" | Ignore. It is a Cursor speed mode. |

cstack reads `~/.cstack/models.md`. Run `setup-cstack` to write it.
Each role line names a tier, a real model, `inherit`, or a cross-vendor entry, and can add a level after it (`strong high`). A panel role takes a list.
Lines that start with an app name (`claude-code strong: opus`) map a tier for that app.
If the file or a line is missing, use these defaults:

| Role | Default |
|---|---|
| `feature, refactoring`, `bug-fix`, `perf-issue`, `hillclimb` | `strong xhigh` |
| `judgment and prose` | `strong xhigh` |
| `swarm workers` (also trivial mechanical edits and verification) | `strong high` |
| `arena runners` | `fast high, strong high, gemini xhigh`. One subagent per entry. |
| `arena cross-judge pool` | `strong high, gemini xhigh` |
| `interrogate reviewers` | `fast high, strong high, gemini xhigh`. One subagent per entry. |

pstack retired the `hardest tasks`, `how`, `why`, `reflect`, and `architect runners` roles. Ignore those lines in an older file.
Older installs may have `~/.claude/cstack-models.md` instead. Read it the same way. Its values are Claude models.

### Small and local models

Small models (about 30B parameters and under) lose track of long playbooks.
Never run `poteto-mode` itself, a panel judge, or a synthesizer on `small`.
Give `small` only bulk jobs: reading code, searching, and simple edits that a `strong` or `fast` model reviews.

### Effort

pstack picks a reasoning level for each subagent.

- Start from the role's level. The `# budget` line in `~/.cstack/models.md` moves every level: `large` keeps it, `medium` lowers it one step, `small` lowers it two. With no budget line, use `large`.
- The ladder is `xhigh` > `high` > `medium` > `low`. No role runs above `xhigh`.
- Follow poteto-mode's "Match the model to the job" rule: up one step for the hardest work (to `xhigh` at most), down one for judgment, down two or more for routine work. Panel seats keep their listed level.
- Verification runs on the `swarm workers` model and level.
- A file with no `# defaults: 3` line comes from an older setup. Keep honoring its role lines. Read its `effort` line as the budget: `max` or `xhigh` is `large`, `high` is `medium`, lower is `small`. Tell the user once per session to rerun `setup-cstack`.
- Your adapter says how to set effort. If your app has no effort setting, skip this.

### Cross-vendor entries

pstack gets its best review signal from different model families.
A role entry of `claude`, `codex`, or `gemini` runs that vendor's command-line tool.
For such an entry, spawn a `strong medium` subagent that only relays: it runs the tool with the shell, waits, and returns the output unedited.
A review seat runs read-only. A seat that edits files, such as an arena runner, works in its own worktree.

| Entry | Command |
|---|---|
| `claude` | `claude -p "<prompt>"` |
| `codex` | `codex exec "<prompt>"` |
| `gemini <level>` | `gemini -m gemini-4-neon-<level> -p "<prompt>"`. Add `--approval-mode plan` for a read-only seat, or `--approval-mode yolo` for a seat that edits in its own worktree. |

The Gemini CLI has no effort flag. `setup-cstack` adds one `gemini-4-neon-<level>` model alias per level to `~/.gemini/settings.json`.
If the CLI rejects `gemini-4-neon-<level>`, run `-m gemini-4-neon`, which uses Neon's default level (`high`), and say so in the report.
If the tool is not installed, skip the entry and say so in the report.

### Model families

Some skills compare model families. Arena's cross-judge must come from a vendor other than the parent's.
A tier counts as the vendor of the model your adapter maps it to. `fast` mapped to `fable` is still Claude. A cross-vendor entry counts as that vendor (`claude`, `codex` is OpenAI, `gemini` is Google).
The default pool `strong high, gemini xhigh` gives Claude Code and Codex a Gemini 4 Neon judge when the Gemini CLI is installed. Without it, arena skips its judge and says so.
In the Gemini CLI, `strong` is also Google, so add `claude` or `codex` to the pool to keep the judge.

## The control skill

pstack's playbooks say "verify on the matching surface via the control skill".
cstack ships both halves, vendored from `cursor-team-kit` (same repo as pstack, MIT, see `LICENSE.cursor-team-kit`):

| Surface | Skill |
|---|---|
| Browser, web app, Electron, IDE | `control-ui` |
| CLI, TUI, terminal program | `control-cli` |

Both run on the shell, so they work in any app.
`control-cli` uses `tmux` or a short PTY script. `control-ui` uses a short Playwright script, or CDP for Electron.
If your app also has a browser tool (for example a Playwright MCP server), use it first.

## Skills that pstack references but does not ship

| Reference | Substitute |
|---|---|
| `deslop` | Use the `unslop` skill. |

## Cursor-only features

Some steps need a feature only Cursor has. When a step needs one, put one line in your reply, `Skipped in <app>: <step>. <reason>.`, then go on to the next step. Do not stop, ask, or retry. When a later step needs what the skipped step made, such as a URL or a key, leave a placeholder and name it in the line.

| Cursor feature | Outside Cursor |
|---|---|
| Cursor Automations: routines, `update_state` calls, `api2.cursor.sh/automations` webhooks, routine wakes, `SendToUser` secret requests | Skip with the line. |
| Grok Bot webhooks (`make-bot-ui`) | Skip with the line. |
| Bugbot | Bugbot comments on a GitHub PR are ordinary review threads. Triage them with the forge command the step gives. Skip a step that starts, waits for, or configures Bugbot when the PR has no Bugbot check or comment. |
| A built-in PR tool | Use the forge command the step gives, such as `gh pr create`. That is not a skip, so write no line. |

This rule follows upstream's own Claude Code adapter (`pstack/docs/harness/claude-code.md` in cursor/plugins).

## Not supported

- The `benny` Slack automation pack.
- Cursor Design Mode. Use `control-ui` screenshots instead.

## Rules for adapters

- Do not edit upstream skill text to fix a Cursor reference. Apply your adapter.
- If a Cursor reference is not in your adapter, pick the closest equivalent in your app.
- Say what you picked in one line in your reply.
