# cstack adapter: Gemini CLI

Read `AGENTS.md` first. This file maps Cursor words in the skills to the Gemini CLI.
It was written against the Gemini CLI's own docs (version 0.72) and checked on version 0.74. If a tool named here is missing, pick the closest one and say so in one line.

## Install

```
gemini extensions install https://github.com/cullanash/c-stack
```

The extension adds every cstack skill, the `poteto-agent` and `comment-sicko` subagents, and `GEMINI.md`, which imports `AGENTS.md` and this adapter into every session.
Start a new session, then ask the agent to run `setup-cstack`. It maps the tiers to Gemini models and can add the `gemini-4-neon-<level>` aliases.
Run `gemini extensions update cstack` to update. To work from a local clone, run `gemini extensions link <path-to-cstack>` instead of `install`.

The install prompt lists a `SessionStart` hook. That hook is for Claude Code and Codex. The Gemini CLI matches session events by exact name, so it never runs it. `GEMINI.md` loads cstack instead.

### Moving from the manual install

Older cstack versions installed into the Gemini CLI by hand. Remove those copies so that the extension's skills and subagents are the only ones:

- The links in `~/.agents/skills/` that point into a cstack clone.
- `~/.gemini/agents/poteto-agent.md` and `~/.gemini/agents/comment-sicko.md`.
- The `## cstack` block in `~/.gemini/GEMINI.md`.

`setup-cstack` offers to remove them.

## Loading skills

- The CLI lists skills with `/skills list` and loads one with the `activate_skill` tool. The user can also name a skill in the prompt.
- The Gemini CLI ignores `disable-model-invocation`, so every cstack skill is offered to you. Load only `poteto-mode` by yourself. Load another skill when the user names it or a skill you are running tells you to.
- Read any other skill by path: `<cstack root>/skills/<name>/SKILL.md`.

## Tools

| pstack says | Do this in the Gemini CLI |
|---|---|
| `Task` tool, `Task` call | Call `invoke_agent` with the subagent's name, or write `@<agent>` in the prompt. Subagents cannot start subagents, so a subagent does its own sub-steps one at a time and says so. |
| `subagent_type: "poteto-agent"` | The `poteto-agent` subagent. Put the cstack root in its prompt. Its file says `${CLAUDE_PLUGIN_ROOT}`, which the Gemini CLI does not fill in. If it is not installed, use `generalist` and tell it to read `<cstack root>/agents/poteto-agent.md` first. |
| `subagent_type: "comment-sicko"` | The `comment-sicko` subagent. If it is not installed, use `generalist` and pass it `<cstack root>/agents/comment-sicko.md`. |
| `subagent_type: generalPurpose` | The built-in `generalist` subagent. |
| `readonly: true` | The built-in `codebase_investigator` subagent, and tell it not to edit files. |
| `model: <tier> <level>` | A subagent runs on the model in its file, which is the session model by default. When the tier maps to another model, run the job through the relay in `AGENTS.md` ("Cross-vendor entries") with `gemini -m <model>`. |
| Reasoning level, effort | The CLI has no effort flag. Use a `gemini-4-neon-<level>` alias (see "Models"). Otherwise ignore it and say so once. |
| Fast mode, `-fast` slug, `run_in_background`, `readonly: false`, `environment` | Ignore. |
| `environment: "cloud"`, `cloud_base_branch` | Run the worker in its own `git worktree` on that branch. |
| `AskQuestion` | The `ask_user` tool. |
| Todo list | The `write_todos` tool. |
| Cursor plan mode | The `enter_plan_mode` tool, or `/plan`. |
| Cursor `/loop` | Run `gemini -p "<prompt>"` in a shell loop or a scheduled script. |
| Cursor Custom Mode, "Use as Mode" | Not needed. cstack's `GEMINI.md` makes poteto-mode the default. |
| `/visualize` | Draw a Mermaid diagram, or write a small HTML or SVG file and show a screenshot of it. |
| `/create-skill` | The built-in `skill-creator` skill. |
| Cursor built-in `/babysit` | Use the `babysit` playbook in `poteto-mode`. |

## Paths

| pstack path | Gemini CLI path |
|---|---|
| `.cursor/skills/`, `~/.cursor/skills/` | `.agents/skills/`, `~/.agents/skills/` |
| `~/.cursor/plugins/`, `.cursor-plugin/plugin.json` | `<cstack root>` and `<cstack root>/gemini-extension.json` |
| `.cursor/rules/*.mdc` | `GEMINI.md` |
| `docs/guide/` | `<cstack root>/docs/guide/` |
| Transcripts | `~/.gemini/tmp/<project hash>/chats/`. Read only this project's folder. If you cannot tell which folder is this project's, skip the step and say so. |

## Models

| Tier | Gemini CLI model |
|---|---|
| `strong` | The `gemini strong:` line in `~/.cstack/models.md`, else `gemini-4-neon`. |
| `fast` | The `gemini fast:` line, else this session's model. |
| `small` | The `gemini small:` line, else `fast`. |
| `inherit` | This session's model. |

Gemini 4 Neon takes the levels `low`, `medium`, `high` (its default), and `xhigh`.
The CLI picks a level only through a model alias. `setup-cstack` can add one alias per level to `modelConfigs.customAliases` in `~/.gemini/settings.json`:

```json
"gemini-4-neon-xhigh": {
  "extends": "chat-base-3",
  "modelConfig": {
    "model": "gemini-4-neon",
    "generateContentConfig": { "thinkingConfig": { "thinkingLevel": "XHIGH" } }
  }
}
```

Then `gemini -m gemini-4-neon-xhigh` runs Neon at `xhigh`. Setup tests each alias once and drops one the API rejects.

In the Gemini CLI, `strong` and the `gemini` entry are the same vendor. Arena's cross-judge needs `claude` or `codex` in its pool (see "Model families" in `AGENTS.md`).
