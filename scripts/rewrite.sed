# Mechanical rewrites for upstream pstack files.
#
# The skills are shared by every app cstack supports, so these rewrites stay
# app-neutral. They only rename the model file, the setup skill, and model
# slugs. Tool names, folder paths, and subagent types keep upstream's words;
# each app's adapter (adapters/<app>.md) translates them at run time.
# Order matters: specific patterns first.

# Model config file
s#~/\.cursor/rules/pstack-models\.mdc#~/.cstack/models.md#g
s#the `pstack-models\.mdc` rule#`~/.cstack/models.md`#g
s#pstack-models\.mdc#~/.cstack/models.md#g

# Setup skill is replaced by setup-cstack
s#setup-pstack#setup-cstack#g

# Model slugs become model tiers. AGENTS.md defines the tiers, and each
# adapter maps them to that app's models. A slug's effort token stays as a
# level after the tier (`strong high`), because upstream sets a level per
# role. `-fast` is dropped: it is a Cursor speed mode, not a model.
# - Opus 5.5 is pstack's main model: `strong`.
# - Fable 5.2 is pstack's second Claude family, used as a panel seat: `fast`.
# - Gemini 4 Neon is the other-vendor panel seat: the `gemini` entry, which
#   AGENTS.md runs through the Gemini CLI.
# Order matters: specific patterns first.
s#claude-opus-5-5-(low|medium|high|xhigh|max)(-fast)?#strong \1#g
s#claude-fable-5-2-(low|medium|high|xhigh|max)#fast \1#g
s#gemini-4-neon-(low|medium|high|xhigh)#gemini \1#g

# Grok, an older upstream default, for a sync from an older ref.
s#grok-4\.7-(xhigh|medium)-fast#fast \1#g
