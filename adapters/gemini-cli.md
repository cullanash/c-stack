# cstack adapter: Gemini CLI

Read `AGENTS.md` first. This file maps Cursor words in the skills to the Gemini CLI.
It was written against the Gemini CLI's own docs (version 0.72). If a tool named here is missing, pick the closest one and say so in one line.

## Install

1. Clone cstack, for example to `~/cstack`.
2. Run `~/cstack/scripts/install.sh ~/.agents/skills`. The Gemini CLI reads skills from `~/.agents/skills/`.
3. Run `~/cstack/scripts/install-gemini-agents.sh`. It writes the `poteto-agent` and `comment-sicko` subagents to `~/.gemini/agents/`.
4. Make the CLI read `AGENTS.md`. Either add this block to `~/.gemini/GEMINI.md`, or add `"AGENTS.md"` to `context.fileName` in `~/.gemini/settings.json`:

   ```
   ## cstack
   cstack is installed at <cstack root>.
   Before engineering work, read <cstack root>/AGENTS.md and <cstack root>/adapters/gemini-cli.md.
   ```

5. Ask the agent to run `setup-cstack`. It maps the tiers to Gemini models and can add the `gemini-4-neon-<level>` aliases.

## Loading skills

- The CLI lists skills with `/skills list` and loads one with the `activate_skill` tool. The user can also name a skill in the prompt.
- Read any other skill by path: `<cstack root>/skills/<name>/SKILL.md`.

## Tools

| pstack says | Do this in the Gemini CLI |
|---|---|
| `Task` tool, `Task` call | Call the subagent as a tool, or write `@<agent>` in the prompt. Subagents cannot start subagents, so a subagent does its own sub-steps one at a time and says so. |
| `subagent_type: "poteto-agent"` | The `poteto-agent` subagent. If it is not installed, use `generalist` and tell it to read `<cstack root>/agents/poteto-agent.md` first. |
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
| Cursor Custom Mode, "Use as Mode" | Not needed. The `GEMINI.md` block makes poteto-mode the default. |
| `/visualize` | Draw a Mermaid diagram, or write a small HTML or SVG file and show a screenshot of it. |
| `/create-skill` | The built-in `skill-creator` skill. |
| Cursor built-in `/babysit` | Use the `babysit` playbook in `poteto-mode`. |

## Paths

| pstack path | Gemini CLI path |
|---|---|
| `.cursor/skills/`, `~/.cursor/skills/` | `.agents/skills/`, `~/.agents/skills/` |
| `~/.cursor/plugins/`, `.cursor-plugin/plugin.json` | `<cstack root>` and `<cstack root>/plugin.json` |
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
