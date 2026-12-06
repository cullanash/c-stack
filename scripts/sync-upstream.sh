#!/usr/bin/env bash
# Rebuild cstack's skills/ and agents/ from upstream pstack.
#
# Usage:
#   scripts/sync-upstream.sh                 # clone cursor/plugins main
#   scripts/sync-upstream.sh <path-to-pstack> # use a local pstack folder
#   PSTACK_REF=<git-ref> scripts/sync-upstream.sh
#
# The script is idempotent. It overwrites skills/ and agents/ each run.
# Files in overrides/ always win over upstream files.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
ref="${PSTACK_REF:-main}"
tmp=""
cleanup() { [ -n "$tmp" ] && rm -rf "$tmp"; }
trap cleanup EXIT

if [ $# -ge 1 ]; then
	src="$(cd "$1" && pwd)"
	teamkit_src="$(cd "$1/../cursor-team-kit" 2>/dev/null && pwd || true)"
	commit="local"
else
	tmp="$(mktemp -d)"
	git clone --quiet --depth 1 --branch "$ref" https://github.com/cursor/plugins.git "$tmp/plugins"
	src="$tmp/plugins/pstack"
	teamkit_src="$tmp/plugins/cursor-team-kit"
	commit="$(git -C "$tmp/plugins" rev-parse HEAD)"
fi

[ -d "$src/skills" ] || { echo "error: $src/skills not found" >&2; exit 1; }
version="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$src/.cursor-plugin/plugin.json" 2>/dev/null || true)"
teamkit_version=""
[ -n "$teamkit_src" ] && [ -f "$teamkit_src/.cursor-plugin/plugin.json" ] &&
	teamkit_version="$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$teamkit_src/.cursor-plugin/plugin.json")"

# 1. Fresh copy of upstream skills and agents.
rm -rf "$root/skills" "$root/agents"
cp -R "$src/skills" "$root/skills"
mkdir -p "$root/agents"
cp "$src/agents/comment-sicko.md" "$root/agents/comment-sicko.md"

# 1c. Vendor pstack's guide. /poteto-help links into docs/guide/.
rm -rf "$root/docs/guide"
mkdir -p "$root/docs"
[ -d "$src/docs/guide" ] && cp -R "$src/docs/guide" "$root/docs/guide"

# 1a. Vendor control-cli and control-ui from cursor-team-kit (same repo, same
# commit as pstack above). Both are tool-agnostic (tmux, a PTY script,
# Playwright, Node/Bun inspector) and need no Cursor-specific rewrites.
# pstack's own playbooks (bug-fix, perf-issue, runtime-forensics, visual-parity,
# prototype, multi-phase-plan, orchestrate) call these "the control skill" by
# name, so shipping them here makes that upstream text work as written.
if [ -n "$teamkit_src" ] && [ -d "$teamkit_src/skills/control-cli" ]; then
	cp -R "$teamkit_src/skills/control-cli" "$root/skills/control-cli"
	cp -R "$teamkit_src/skills/control-ui" "$root/skills/control-ui"
else
	echo "warn: cursor-team-kit not found next to pstack; control-cli/control-ui not updated" >&2
fi

# 2. Drop upstream parts that cstack replaces.
rm -rf "$root/skills/setup-pstack"

# 3. Mechanical rewrites on text files.
find "$root/skills" "$root/agents" "$root/docs/guide" -type f \
	\( -name '*.md' -o -name '*.sh' -o -name '*.mjs' -o -name '*.ts' -o -name '*.json' \) \
	! -name 'bun.lock' -print0 |
	xargs -0 sed -i.bak -E -f "$root/scripts/rewrite.sed"
find "$root/skills" "$root/agents" "$root/docs/guide" -name '*.bak' -delete

# 3a. Upstream tells Claude Code users to install official pstack from
# cursor/plugins and links its own adapter, which cstack does not ship.
# Point those lines at cstack's adapters instead.
sed -i.bak -E '/\/plugin install pstack@cursor-plugins/c\
pstack is built for Cursor. cstack runs the same skills in Claude Code, Codex, and other apps. Each app has an adapter in `adapters/` (see `AGENTS.md`) that maps the Cursor names, and a step that needs a Cursor-only feature, such as Bugbot or Automations, is skipped with a one-line note. The cstack README has the install steps.' \
	"$root/skills/poteto-help/SKILL.md" "$root/docs/guide/01-setup.md"
rm -f "$root/skills/poteto-help/SKILL.md.bak" "$root/docs/guide/01-setup.md.bak"
if grep -rqE 'pstack@cursor-plugins|harness/claude-code\.md' "$root/skills" "$root/agents" "$root/docs/guide"; then
	echo "warn: upstream Claude Code install text left; check step 3a" >&2
fi

# 4. Claude Code agent names must be kebab-case.
sed -i.bak -E '1,5s/^name: Comment Sicko$/name: comment-sicko/' "$root/agents/comment-sicko.md"
rm -f "$root/agents/comment-sicko.md.bak"

# 5. Transcript layout for the worktree audit script. A bash script can't be
# translated at run time, so it looks in each supported app's folder.
audit="$root/skills/poteto-mode/scripts/worktree-audit.sh"
if [ -f "$audit" ]; then
	python3 - "$audit" <<'PY'
import sys, re
p = sys.argv[1]
s = open(p).read()
old = re.compile(r"# Transcripts dir: ~/\.cursor/projects/.*?\n.*?\ntranscripts=\"\$HOME/\.cursor/projects/\$slug/agent-transcripts\"\n")
new = ('# Transcripts dir: $CSTACK_TRANSCRIPTS if set, else Claude Code\'s\n'
       '# ~/.claude/projects/<slug> (slug = path with "/" and "." as "-"),\n'
       '# else Codex\'s ~/.codex/sessions.\n'
       "slug=$(printf '%s' \"$main_wt\" | sed 's#[/.]#-#g')\n"
       'transcripts="${CSTACK_TRANSCRIPTS:-$HOME/.claude/projects/$slug}"\n'
       '[ -d "$transcripts" ] || transcripts="$HOME/.codex/sessions"\n')
s2, n = old.subn(new, s)
if n != 1:
    sys.exit("warn: worktree-audit.sh transcript block not found; check upstream changes")
open(p, "w").write(s2)
PY
fi

# 5a. Skill names must be kebab-case for Claude Code. Use the folder name.
for f in "$root"/skills/*/SKILL.md; do
	n="$(basename "$(dirname "$f")")"
	sed -i.bak -E "1,10s/^name: .*/name: $n/" "$f" && rm -f "$f.bak"
done

# 5b. Let the agent auto-enter poteto-mode. Upstream marks every skill
# disable-model-invocation. Other skills stay manual; poteto-mode reads them by path.
for name in ${CSTACK_MODEL_INVOCABLE:-poteto-mode}; do
	f="$root/skills/$name/SKILL.md"
	[ -f "$f" ] && sed -i.bak '1,10{/^disable-model-invocation: true$/d;}' "$f" && rm -f "$f.bak"
done

# 6. Overrides win.
cp -R "$root/overrides/skills/." "$root/skills/"
cp -R "$root/overrides/agents/." "$root/agents/"

# 6a. Codex reads invocation policy from agents/openai.yaml, not from
# disable-model-invocation. Mirror the frontmatter for every skill.
for f in "$root"/skills/*/SKILL.md; do
	d="$(dirname "$f")"
	mkdir -p "$d/agents"
	if sed -n '1,10p' "$f" | grep -q '^disable-model-invocation: true$'; then implicit=false; else implicit=true; fi
	printf 'policy:\n  allow_implicit_invocation: %s\n' "$implicit" > "$d/agents/openai.yaml"
done

# 6b. Codex custom agents are TOML. Build templates from agents/*.md.
# scripts/install-codex-agents.sh fills in the plugin root and copies them
# into ~/.codex/agents/.
rm -rf "$root/adapters/codex/agents"
mkdir -p "$root/adapters/codex/agents"
python3 - "$root/agents" "$root/adapters/codex/agents" <<'PY'
import json, os, re, sys
src, dst = sys.argv[1], sys.argv[2]
for fn in sorted(os.listdir(src)):
    if not fn.endswith(".md"):
        continue
    text = open(os.path.join(src, fn)).read()
    m = re.match(r"---\n(.*?)\n---\n(.*)", text, re.S)
    if not m:
        sys.exit(f"error: {fn} has no frontmatter")
    meta = dict(l.split(":", 1) for l in m.group(1).splitlines() if ":" in l)
    name = meta["name"].strip()
    body = m.group(2).strip().replace("${CLAUDE_PLUGIN_ROOT}", "{{CSTACK_ROOT}}")
    with open(os.path.join(dst, name + ".toml"), "w") as out:
        out.write("# Generated by scripts/sync-upstream.sh from agents/%s. Do not edit.\n" % fn)
        out.write("name = %s\n" % json.dumps(name))
        out.write("description = %s\n" % json.dumps(meta["description"].strip()))
        out.write("developer_instructions = %s\n" % json.dumps(body))
PY

# 6c. The Gemini CLI extension loads agents/ as is, and its agent schema is
# strict: one unknown frontmatter key and the agent silently fails to load.
# `gemini extensions validate` does not catch it, so check here.
gemini_keys=" kind name description display_name tools mcp_servers model temperature max_turns timeout_mins "
for f in "$root"/agents/*.md; do
	for key in $(sed -n '2,/^---$/s/^\([A-Za-z_-]*\):.*/\1/p' "$f"); do
		case "$gemini_keys" in *" $key "*) ;; *)
			echo "error: $f has frontmatter key '$key', which the Gemini CLI rejects. Put a copy without it in overrides/agents/." >&2
			exit 1 ;;
		esac
	done
done

# 7. Record the upstream sources. Same repo, same commit for both.
cat > "$root/UPSTREAM" <<EOF
source: https://github.com/cursor/plugins/tree/main/pstack
ref: $ref
commit: $commit
pstack_version: ${version:-unknown}
teamkit_source: https://github.com/cursor/plugins/tree/main/cursor-team-kit
teamkit_version: ${teamkit_version:-unknown}
teamkit_skills_vendored: control-cli, control-ui
synced: $(date -u +%Y-%m-%dT%H:%M:%SZ)
EOF

# 8. Report Cursor references left for the adapters to translate.
left="$(grep -rniE 'cursor|\bTask\b.*(call|tool)|environment: "cloud"|cursor-team-kit' "$root/skills" "$root/agents" | wc -l | tr -d ' ')"
echo "cstack synced from pstack ${version:-?} ($commit)."
echo "Cursor references left for the adapters: $left"
