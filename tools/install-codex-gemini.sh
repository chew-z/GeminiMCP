#!/bin/sh
set -eu
source_file=$(dirname "$0")/codex-gemini.md
target=${CODEX_HOME:-"$HOME/.codex"}/AGENTS.md
heading='## Gemini MCP for programming projects'
mkdir -p "$(dirname "$target")"
python3 - "$source_file" "$target" "$heading" <<'PYTHON'
from pathlib import Path
import sys

source, destination, heading = sys.argv[1:]
rules = Path(source).read_text()
target = Path(destination)
current = target.read_text() if target.exists() else ""
remote, gemini = rules.split(heading)
if remote.strip() not in current:
    current = remote + current
if heading not in current:
    current += "\n" + heading + gemini
elif heading + gemini not in current:
    old = heading + "\n\nFor code reviews," + gemini.split("for code reviews,", 1)[1]
    if old in current:
        current = current.replace(old, heading + gemini, 1)
    else:
        current = current.replace(heading, heading + "\n\n" + gemini.strip().split("\n")[0], 1)
target.write_text(current)
PYTHON
echo "Installed remote access and Gemini instructions in $target"
