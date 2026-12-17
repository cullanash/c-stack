# cstack

cstack is [pstack](https://github.com/cursor/plugins/tree/main/pstack) by Lauren Tan (poteto), made to run in any coding agent app.
The skills are upstream pstack skills, plus two skills vendored from [cursor-team-kit](https://github.com/cursor/plugins/tree/main/cursor-team-kit) by Eric Zakariasson.

One shared core, one small adapter per app:

| Part | What it is |
|---|---|
| `skills/` | pstack's skills and playbooks, the same for every app. |
| `AGENTS.md` | The shared core: default workflow, model tiers, effort, and rules. |
| `adapters/claude-code.md` | Maps Cursor tools, paths, and models to Claude Code. |
| `adapters/codex.md` | The same for Codex (CLI and desktop app). |
| `adapters/gemini-cli.md` | The same for the Gemini CLI. |
| `adapters/generic.md` | The same for any other app that reads `AGENTS.md`: OpenCode, a local-model harness, and so on. |

Adding an app means adding one adapter file.

## What you get

- `poteto-mode` with 22 playbooks. The agent enters it by itself for non-trivial engineering work.
- All pstack skills: `how`, `why`, `interrogate`, `arena`, `swarm`, `tdd`, `create-verification-skill`, `correct`, `ketchup`, `in-your-own-words`, `poteto-help`, `sharpen`, `reframe`, `no-prose`, `statechart`, and others.
- Formal verification: `create-formal-verification-skill` makes a project skill that proves a key property of your code holds in every case, not only the cases tests reach. `maintain-formal-verification-skill` keeps it in step after the code changes.
- 24 principle skills.
- `grill-me`, Matt Pocock's interview skill. It questions you in rounds, with a recommended answer for each question, until every decision in your plan is settled. cstack owns this skill, so upstream syncs keep it.
- pstack's own guide in `docs/guide/`, which `poteto-help` links to.
- `control-cli` and `control-ui`, the "verify on the real app" skills pstack's playbooks call for.
- Two subagents: `poteto-agent` and `comment-sicko`.
- `setup-cstack` to pick models per role and the default reasoning effort, in any app.
- A session hook that loads cstack into every Claude Code and Codex session, and a `GEMINI.md` that does the same in the Gemini CLI.

## Install

Install once per computer. The plugin, the hook, and `~/.cstack/models.md` apply to every project on that computer.
A new project needs only the per-project steps at the end of this section.

### Claude Code

```
/plugin marketplace add cullanash/c-stack
/plugin install cstack@cstack
```

Start a new session, then run `/setup-cstack` one time.
To test without install, run `claude --plugin-dir <path-to-cstack>`.
To give everyone who clones a project the plugin too, install with `claude plugin install cstack@cstack --scope project`. This writes it into that project's `.claude/settings.json`.

### Codex

```
codex plugin marketplace add cullanash/c-stack
```

Then install `cstack` from `/plugins`, start a new session, and trust the cstack hook in `/hooks`.
Run `$setup-cstack` one time. It sets your Codex models, and can install the two custom agents and add a fallback line to `~/.codex/AGENTS.md`.

### Gemini CLI

```
gemini extensions install https://github.com/cullanash/c-stack
```

Start a new session, then ask the agent to run `setup-cstack`.
The install prompt also lists the Claude Code and Codex session hook. The Gemini CLI never runs it. See `adapters/gemini-cli.md`, which also says how to move from the older manual install.

### Any other app

```
git clone https://github.com/cullanash/c-stack ~/cstack
~/cstack/scripts/install.sh <your app's skills folder>
```

Add the block the script prints to your app's `AGENTS.md`. Then ask the agent to run `setup-cstack`.

### Browser tool (once per computer, optional)

The playbooks verify web apps in a real browser. Add the Playwright MCP server:

```
claude mcp add --scope user playwright -- npx @playwright/mcp@latest
codex mcp add playwright -- npx @playwright/mcp@latest
```

In Claude Code, `claude mcp add` defaults to the current project only. `--scope user` makes it apply to every project.
In the Codex desktop app, the built-in browser and the Computer Use plugin also work. See `adapters/codex.md`.
Without any of these, the `control-ui` skill drives a browser with a short script.

### Each new project

1. Open a new session in the project folder. If the folder is empty, run `git init` first (or ask the agent to). The playbooks commit and open PRs.
2. Run `/create-verification-skill` (`$create-verification-skill` in Codex) once the app runs. In an empty project, wait until the first version runs.

## Use it

- Give the agent a task. It uses `poteto-mode` when the task needs rigor.
- To force it, start the prompt with `/poteto-mode` (Claude Code) or `$poteto-mode` (Codex), or name `poteto-mode` in the prompt (Gemini CLI).
- To stop it for a session, say "no poteto-mode".

## Models

Skills name a tier and a reasoning level, not a model. `setup-cstack` writes `~/.cstack/models.md`, which maps each tier to a model per app.

| Tier | Used for | Claude Code default |
|---|---|---|
| `strong` | Code, prose, judgment, swarm workers | `opus` |
| `fast` | A second view on review panels | `sonnet` (`fable` if your plan has it) |
| `small` | Optional bulk work, such as a local model | `haiku` |

This follows pstack 0.15.51: Opus does the code at `xhigh` and routine work at `high`, and no role runs above `xhigh`.
Panels (arena, interrogate) default to `fast high, strong high, gemini xhigh`. The `gemini` seat runs Gemini 4 Neon through the Gemini CLI, and also serves as arena's cross-vendor judge. Without the Gemini CLI, that seat is skipped. See `AGENTS.md`.
Small local models (about 30B and under) are fine for bulk work but should not run `poteto-mode` itself. See `AGENTS.md`.

## Update from upstream

Run this from the cstack folder:

```
scripts/sync-upstream.sh
```

The script does these steps:

1. Clones `cursor/plugins` and copies `pstack/skills`, `pstack/agents`, and `pstack/docs/guide`.
2. Copies `control-cli` and `control-ui` from `cursor-team-kit` in the same clone.
3. Applies the app-neutral rewrites in `scripts/rewrite.sed`: model file path, setup skill name, and model slugs to tiers. Then points upstream's "install pstack in Claude Code" lines at cstack's adapters.
4. Sets each skill `name` to its folder name.
5. Lets the agent auto-invoke `poteto-mode`. Other skills stay user-invoked.
6. Copies `overrides/` on top.
7. Writes Codex files: `agents/openai.yaml` in each skill, and custom agent templates in `adapters/codex/agents/`.
8. Stops if an agent's frontmatter has a key the Gemini CLI rejects. The Gemini CLI would skip that agent without an error.
9. Writes both upstream commits to `UPSTREAM`.

Then bump `version` in `plugin.json`, `.claude-plugin/plugin.json`, and `gemini-extension.json`, and push.

To pin an upstream version, set `PSTACK_REF=<git-ref>`.
To use a local pstack folder, pass its path as the first argument.

## Files

| Path | Purpose | Edit? |
|---|---|---|
| `AGENTS.md` | Shared core | Yes |
| `adapters/*.md` | One adapter per app | Yes |
| `overrides/` | cstack-owned skills and agents, copied over upstream | Yes |
| `scripts/rewrite.sed` | App-neutral rewrites | Yes |
| `scripts/sync-upstream.sh` | Rebuild from upstream | Yes |
| `scripts/session-start.sh` | Session hook for Claude Code and Codex | Yes |
| `scripts/install.sh` | Links skills into another app's skills folder | Yes |
| `scripts/install-codex-agents.sh` | Installs the Codex custom agents | Yes |
| `plugin.json`, `.agents/plugins/` | Codex and portable plugin manifests | Yes |
| `gemini-extension.json`, `GEMINI.md` | Gemini CLI extension manifest and the context it loads | Yes |
| `.claude-plugin/` | Claude Code plugin manifests | Yes |
| `skills/`, `agents/`, `docs/guide/`, `adapters/codex/agents/` | Generated by the sync script | No. Changes are lost on the next sync. |
| `UPSTREAM` | Upstream commit and version | No |

## Limits

- The `benny` Slack automation is not included.
- The other `cursor-team-kit` skills (`deslop`, CI helpers, PR review) are not vendored, only `control-cli` and `control-ui`.
- Upstream text still says "Cursor". Each adapter tells the agent how to read it.
- In an app that cannot start subagents, panels and swarms run one seat at a time, so their views are not independent.

## License

pstack is MIT licensed by Lauren Tan. See `LICENSE.pstack`.
`control-cli` and `control-ui` are MIT licensed as part of cursor-team-kit. See `LICENSE.cursor-team-kit`.
`grill-me` is MIT licensed by Matt Pocock, from [mattpocock/skills](https://github.com/mattpocock/skills). See `LICENSE.mattpocock-skills`.
