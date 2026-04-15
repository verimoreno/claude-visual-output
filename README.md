# claude-visual-output

Read Claude Code responses as styled, live-updating HTML documents with inline
mermaid diagrams — one tab per session, with theme toggle, pan/zoom, and
fullscreen diagrams.

Built for people who juggle many Claude Code sessions and want to *read*
the plans, architectures, and walkthroughs — not squint at them in a terminal.

## What you get

- **Per-session browser tab** titled with the project folder — tell tabs apart at a glance
- **Inline mermaid diagrams** rendered as SVG (not terminal text) — pannable, zoomable, fullscreen
- **GFM markdown** rendered with real typography: headings, tables, code blocks, blockquotes
- **Solarized dark by default**, with a toggle button (🌓) for light mode — choice persists via `localStorage`
- **Live updates** — each tab polls a tiny version file and reloads only when Claude writes a new response (no flicker)
- **Session dashboard** — `~/claude-output/index.html` lists every active session

## Architecture

```mermaid
flowchart LR
    S1[Claude session A] -->|Stop hook| H
    S2[Claude session B] -->|Stop hook| H
    S3[Claude session C] -->|Stop hook| H
    H{render-output.sh} --> F1[A.html]
    H --> F2[B.html]
    H --> F3[C.html]
    F1 --> T1[Browser tab A]
    F2 --> T2[Browser tab B]
    F3 --> T3[Browser tab C]
    H --> I[index.html]
    I --> TI[Dashboard tab]
```

## Requirements

- Linux (tested on Ubuntu 23.10+)
- [Claude Code](https://docs.anthropic.com/claude-code) installed
- `jq`, `pandoc`, `python3` (installer adds them if missing)
- Any browser (`xdg-open` is used to launch it)

## Install

```bash
git clone https://github.com/<your-user>/claude-visual-output.git
cd claude-visual-output
./install.sh
```

What `install.sh` does:

1. Installs `jq`, `pandoc`, `python3` via `apt-get` if missing
2. Copies `hooks/render-output.sh` to `~/.claude/hooks/`
3. Merges a `Stop` hook entry into `~/.claude/settings.json` (idempotent — won't duplicate)
4. Creates `~/claude-output/` as the output directory

> **Note:** Restart any running Claude Code sessions after install (or open `/hooks` in them) so they pick up the new hook. New sessions are automatic.

## Usage

1. Start any Claude Code session anywhere on your machine.
2. Ask anything. When Claude finishes responding, a browser tab auto-opens.
3. Keep the tab open — subsequent responses in that session replace the content in place.
4. Open `file://$HOME/claude-output/index.html` once to see a live list of all sessions.

### Diagram controls

- **Drag** to pan
- **Scroll wheel** to zoom
- **Double-click** to reset zoom/position
- **⛶ Fullscreen** button (top-right of each diagram) to expand
- **Esc** to exit fullscreen

### Theme

- Click the **🌓** button in the top-right corner of any tab.
- Choice is saved in `localStorage` — sticks across reloads and sessions.

## How it works

`render-output.sh` is a [Stop hook](https://docs.anthropic.com/claude-code/hooks)
that runs after every Claude response.

```mermaid
flowchart TD
    A[Claude finishes response] --> B[Stop hook fires]
    B --> C[Read last_assistant_message<br/>from hook stdin JSON]
    C --> D[pandoc: markdown → HTML]
    D --> E[Python: swap ```mermaid fences<br/>to &lt;pre class=mermaid&gt;]
    E --> F[Wrap with styled template<br/>+ pan/zoom + theme toggle]
    F --> G[Write SID.html + bump SID.ver]
    G --> H{first response<br/>from this session?}
    H -->|yes| I[xdg-open new tab]
    H -->|no| J[existing tab polls .ver<br/>→ reloads on change]
    G --> K[Regenerate index.html]
```

Mermaid diagrams render client-side via
[`mermaid.js`](https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs),
and pan/zoom uses
[`svg-pan-zoom`](https://cdn.jsdelivr.net/npm/svg-pan-zoom@3.6.1/dist/svg-pan-zoom.min.js).
Both load from jsDelivr — no local install.

## Customization

### Change the default theme

Edit `hooks/render-output.sh`, find the bootstrapping script:

```js
const t = localStorage.getItem("claude-theme") || "dark";
```

Change `"dark"` to `"light"` to default to light.

### Change the palette

All colors are CSS variables at the top of the `<style>` block. The defaults
are [Solarized](https://ethanschoonover.com/solarized/):

```css
--bg, --bg2, --fg, --fg2     /* backgrounds + text */
--h1, --h2, --h3             /* heading colors */
--strong, --link             /* emphasis colors */
--accent, --border, --muted  /* UI chrome */
```

Swap the hex values for your palette of choice (GitHub dark, Nord, Dracula, etc.).

### Change the refresh cadence

In `render-output.sh`, look for `setInterval(check, 1000)` — lower the number
for faster polling, raise it to reduce load.

## Uninstall

```bash
./uninstall.sh
```

Removes the hook script, unregisters it from `settings.json`, and optionally
deletes `~/claude-output/`.

## License

MIT — see [LICENSE](LICENSE).
