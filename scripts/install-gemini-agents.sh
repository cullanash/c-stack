#!/usr/bin/env bash
# Install cstack's subagents (poteto-agent, comment-sicko) for the Gemini CLI.
#
# Usage: scripts/install-gemini-agents.sh [agents-folder]
#   Default folder: ~/.gemini/agents. The Gemini CLI rejects frontmatter keys
#   it does not know, so each file keeps only name and description, and runs
#   on the session model. ${CLAUDE_PLUGIN_ROOT} in the body becomes the cstack
#   root.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
dest="${1:-$HOME/.gemini/agents}"
mkdir -p "$dest"
python3 - "$root" "$dest" <<'PY'
import json, os, re, sys
root, dest = sys.argv[1], sys.argv[2]
src = os.path.join(root, "agents")
for fn in sorted(os.listdir(src)):
    if not fn.endswith(".md"):
        continue
    text = open(os.path.join(src, fn)).read()
    m = re.match(r"---\n(.*?)\n---\n(.*)", text, re.S)
    if not m:
        sys.exit(f"error: {fn} has no frontmatter")
    meta = dict(l.split(":", 1) for l in m.group(1).splitlines() if ":" in l)
    name = meta["name"].strip()
    desc = meta["description"].strip()
    body = m.group(2).replace("${CLAUDE_PLUGIN_ROOT}", root)
    out = os.path.join(dest, name + ".md")
    with open(out, "w") as f:
        f.write("---\nname: %s\ndescription: %s\n---\n%s" % (name, json.dumps(desc), body))
    print("Wrote " + out)
PY
