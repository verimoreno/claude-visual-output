#!/usr/bin/env bash
# Remove claude-visual-output from this machine.
set -euo pipefail

HOOK_DST="$HOME/.claude/hooks/render-output.sh"
SETTINGS="$HOME/.claude/settings.json"
OUTDIR="$HOME/claude-output"

say() { printf "\033[1;36m==>\033[0m %s\n" "$*"; }

if [[ -f "$HOOK_DST" ]]; then
  say "Removing hook script"
  rm -f "$HOOK_DST"
fi

if [[ -f "$SETTINGS" ]]; then
  say "Removing Stop hook entry from settings.json"
  tmp="$(mktemp)"
  jq '
    if .hooks.Stop then
      .hooks.Stop |= map(
        .hooks |= map(select((.command // "") != "~/.claude/hooks/render-output.sh"))
      ) |
      .hooks.Stop |= map(select((.hooks // []) | length > 0))
    else . end
  ' "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"
fi

if [[ -d "$OUTDIR" ]]; then
  read -r -p "Delete output directory $OUTDIR? [y/N] " ans
  [[ "$ans" =~ ^[Yy]$ ]] && rm -rf "$OUTDIR"
fi

printf "\033[1;32m✓ Uninstalled.\033[0m\n"
