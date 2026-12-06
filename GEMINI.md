# cstack for the Gemini CLI

cstack is installed as a Gemini CLI extension.
The cstack root is the folder that holds this `GEMINI.md`. Its path is in the "Context from" line above.
Use that path wherever a skill or subagent says `<cstack root>` or `${CLAUDE_PLUGIN_ROOT}`.
cstack app: gemini. Its adapter, `adapters/gemini-cli.md`, is imported below.
cstack model configuration: `~/.cstack/models.md`. Read it before you pick a model or effort for a subagent. If it does not exist, use the default tiers in `AGENTS.md`, and tell the user one time that `setup-cstack` can set models.

@AGENTS.md

@adapters/gemini-cli.md
