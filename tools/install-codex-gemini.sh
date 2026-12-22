#!/bin/sh
set -eu
source_file=$(dirname "$0")/codex-gemini.md
target=${CODEX_HOME:-"$HOME/.codex"}/AGENTS.md
heading='## Gemini MCP for programming projects'
if grep -Fqx "$heading" "$target" 2>/dev/null; then
    echo "Gemini instructions already present in $target"
    exit 0
fi
grep -Fqx "$heading" "$source_file"
mkdir -p "$(dirname "$target")"
{
    printf '\n'
    cat "$source_file"
} >> "$target"
echo "Added Gemini instructions to $target"
