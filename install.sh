#!/usr/bin/env bash
# Install claude-visual-output: Stop hook that renders each Claude Code
# session's responses as a styled, live-updating HTML page with inline
# mermaid diagrams, per-session tabs, dark/light toggle, and fullscreen.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
HOOK_SRC="$REPO_DIR/hooks/render-output.sh"
HOOK_DST="$HOME/.claude/hooks/render-output.sh"
SETTINGS="$HOME/.claude/settings.json"
OUTDIR="$HOME/claude-output"

say() { printf "\033[1;36m==>\033[0m %s\n" "$*"; }
warn() { printf "\033[1;33m!!\033[0m %s\n" "$*"; }
die() { printf "\033[1;31m!!\033[0m %s\n" "$*" >&2; exit 1; }

# ---- Check OS ----
[[ "$(uname -s)" == "Linux" ]] || die "Only Linux is supported (Ubuntu/Debian recommended)."

# ---- Install deps ----
need_install=()
for cmd in jq pandoc python3; do
  command -v "$cmd" >/dev/null || need_install+=("$cmd")
done

if [[ ${#need_install[@]} -gt 0 ]]; then
  say "Installing system deps: ${need_install[*]}"
  if command -v apt-get >/dev/null; then
    sudo apt-get update -qq
    sudo apt-get install -y "${need_install[@]}"
  else
    die "Please install manually: ${need_install[*]}"
  fi
fi

command -v xdg-open >/dev/null || warn "xdg-open not found — browser won't auto-open. Install xdg-utils."

# ---- Copy hook ----
say "Installing hook to $HOOK_DST"
mkdir -p "$(dirname "$HOOK_DST")"
cp "$HOOK_SRC" "$HOOK_DST"
chmod +x "$HOOK_DST"

# ---- Merge Stop hook into settings.json ----
say "Registering Stop hook in $SETTINGS"
mkdir -p "$(dirname "$SETTINGS")"
[[ -f "$SETTINGS" ]] || echo "{}" > "$SETTINGS"

tmp="$(mktemp)"
jq '
  .hooks = (.hooks // {}) |
  .hooks.Stop = (.hooks.Stop // []) |
  if (.hooks.Stop | map(.hooks[]?.command // "") | any(. == "~/.claude/hooks/render-output.sh"))
  then .
  else .hooks.Stop += [{
    "hooks": [{"type":"command","command":"~/.claude/hooks/render-output.sh","async":true}]
  }] end
' "$SETTINGS" > "$tmp" && mv "$tmp" "$SETTINGS"

# ---- Output dir ----
mkdir -p "$OUTDIR"

# ---- Done ----
cat <<EOF

$(printf "\033[1;32m✓ Installed.\033[0m")

Next:
  1. Restart any running Claude Code sessions (or open /hooks in them).
  2. Start a Claude session and ask anything — a browser tab will auto-open.
  3. Bookmark the index: file://$OUTDIR/index.html  (dashboard of all sessions)

Files:
  hook     $HOOK_DST
  settings $SETTINGS  (Stop hook registered)
  output   $OUTDIR/    (one HTML per session + index.html)

Uninstall: $REPO_DIR/uninstall.sh
EOF
