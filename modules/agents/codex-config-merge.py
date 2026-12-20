"""Write ~/.codex/config.toml from the committed config plus this machine's own entries.

Usage: codex-config-merge.py BASE TARGET

Codex records trusted folders ([projects."<path>"]) and approved hooks
([hooks.state."<id>"]) in its config. Those belong to the machine, not the
repo, so they are read from the existing TARGET and appended to BASE. Every
other setting comes from BASE: change it in the repo, not in Codex.
"""

import os
import sys
import tempfile
import tomllib

import tomli_w

base_path, target = sys.argv[1], sys.argv[2]

with open(base_path, encoding="utf-8") as f:
    base_text = f.read()
base = tomllib.loads(base_text)

local = {}
try:
    with open(target, "rb") as f:
        local = tomllib.load(f)
except FileNotFoundError:
    pass
except tomllib.TOMLDecodeError as e:
    print(f"codex-config-merge: {target} does not parse ({e}); its own entries are dropped", file=sys.stderr)

keep = {}
projects = {
    path: table
    for path, table in local.get("projects", {}).items()
    if path not in base.get("projects", {})
}
if projects:
    keep["projects"] = projects
hook_state = {
    hook: table
    for hook, table in local.get("hooks", {}).get("state", {}).items()
    if hook not in base.get("hooks", {}).get("state", {})
}
if hook_state:
    keep["hooks"] = {"state": hook_state}

out = base_text.rstrip("\n") + "\n"
if keep:
    out += "\n# This machine's own entries, kept across rebuilds (modules/agents/codex.nix).\n"
    out += tomli_w.dumps(keep)
tomllib.loads(out)

directory = os.path.dirname(target)
os.makedirs(directory, exist_ok=True)
fd, tmp = tempfile.mkstemp(dir=directory, prefix=".config.toml.")
with os.fdopen(fd, "w", encoding="utf-8") as f:
    f.write(out)
os.chmod(tmp, 0o600)
os.replace(tmp, target)
