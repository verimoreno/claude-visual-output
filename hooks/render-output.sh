#!/usr/bin/env bash
# Stop hook: render each Claude session's last message to its own HTML tab.
set -u
LOG=~/.claude/hooks/render.log
OUTDIR=~/claude-output
mkdir -p "$OUTDIR"
exec 2>>"$LOG"
set -x

INPUT="$(cat)"
SID="$(printf '%s' "$INPUT" | jq -r '.session_id // "unknown"')"
CWD="$(printf '%s' "$INPUT" | jq -r '.cwd // ""')"
LABEL="$(basename "${CWD:-session}")"

MD="$OUTDIR/$SID.md"
HTML="$OUTDIR/$SID.html"
BODY="$OUTDIR/$SID.body.html"

printf '%s' "$INPUT" | jq -r '.last_assistant_message // ""' > "$MD"
[ ! -s "$MD" ] && exit 0

pandoc --from=gfm --to=html5 --no-highlight "$MD" -o "$BODY"

python3 - "$BODY" <<'PY'
import sys, re, html
p = sys.argv[1]
s = open(p).read()
def repl(m):
    return f'<pre class="mermaid">{html.unescape(m.group(1))}</pre>'
s = re.sub(r'<pre class="mermaid"><code>(.*?)</code></pre>', repl, s, flags=re.S)
s = re.sub(r'<pre><code class="language-mermaid">(.*?)</code></pre>', repl, s, flags=re.S)
open(p, 'w').write(s)
PY

cat > "$HTML" <<HTML
<!doctype html>
<html><head><meta charset="utf-8">
<meta http-equiv="cache-control" content="no-cache, no-store, must-revalidate">
<title>$LABEL — Claude</title>
<style>
  :root {
    --bg: #002b36; --bg2: #073642; --fg: #eee8d5; --fg2: #fdf6e3;
    --accent: #2aa198; --border: #094351; --muted: #839496;
    --h1: #cb4b16; --h2: #b58900; --h3: #859900;
    --strong: #2aa198; --link: #268bd2;
    --quote-bg: #073642; --quote-border: #b58900;
    --mermaid-bg: #fdf6e3;
    color-scheme: dark;
  }
  [data-theme="light"] {
    --bg: #fdf6e3; --bg2: #eee8d5; --fg: #586e75; --fg2: #002b36;
    --accent: #2aa198; --border: #d1c7a3; --muted: #93a1a1;
    --h1: #cb4b16; --h2: #b58900; --h3: #859900;
    --strong: #2aa198; --link: #268bd2;
    --quote-bg: #eee8d5; --quote-border: #b58900;
    --mermaid-bg: #ffffff;
    color-scheme: light;
  }
  body { max-width: 820px; margin: 40px auto; padding: 0 24px 80px;
         font: 17px/1.65 -apple-system, "Segoe UI", Inter, Roboto, sans-serif;
         color: var(--fg); background: var(--bg); }
  .topbar { position: fixed; top: 12px; right: 16px; z-index: 10; }
  .topbar button { background: var(--bg2); color: var(--fg); border:1px solid var(--border);
         border-radius: 999px; padding: 6px 12px; cursor: pointer; font-size: 16px; }
  .tag { display:inline-block; background:var(--bg2); color:var(--accent);
         padding:4px 10px; border-radius:999px; font-size:13px; margin-bottom:1em; }
  h1,h2,h3,h4 { line-height: 1.25; margin-top: 1.8em; font-weight: 700; letter-spacing: -.01em; }
  h1 { font-size: 2.2em; color: var(--h1);
       border-bottom: 3px solid var(--h1); padding-bottom: .25em; }
  h2 { font-size: 1.65em; color: var(--h2);
       border-bottom: 2px solid var(--h2); padding-bottom: .2em; }
  h3 { font-size: 1.3em; color: var(--h3); }
  h4 { font-size: 1.1em; color: var(--accent); }
  h1::before { content: "▎"; color: var(--h1); margin-right: .25em; }
  h2::before { content: "◆ "; color: var(--h2); }
  h3::before { content: "▸ "; color: var(--h3); }
  p, ul, ol { margin: .9em 0; }
  strong { color: var(--strong); font-weight: 700; }
  em { color: var(--fg2); }
  a { color: var(--link); text-decoration: underline; text-decoration-color: rgba(38,139,210,.4); }
  a:hover { text-decoration-color: var(--link); }
  li { margin: .3em 0; }
  li::marker { color: var(--accent); }
  code { background: var(--bg2); color: var(--strong); padding: .15em .45em; border-radius: 4px;
         font: .92em ui-monospace, SFMono-Regular, Menlo, monospace; border: 1px solid var(--border); }
  pre { background: var(--bg2); padding: 14px 18px; border-radius: 8px; overflow:auto;
        border-left: 3px solid var(--accent); }
  pre code { background: transparent; padding: 0; border: 0; color: var(--fg); }
  pre.mermaid { background: var(--mermaid-bg); text-align: center;
                border: 1px solid var(--border); border-left: 3px solid var(--h2);
                position: relative; padding: 18px; border-radius: 8px; }
  .fs-btn { position: absolute; top: 8px; right: 8px; z-index: 2;
            background: rgba(0,0,0,.55); color: #fff; border: 0;
            border-radius: 6px; padding: 4px 10px; cursor: pointer; font-size: 14px; }
  pre.mermaid:fullscreen { background: var(--mermaid-bg); padding: 0; display: flex;
            align-items: center; justify-content: center; }
  pre.mermaid:fullscreen svg { width: 100vw !important; height: 100vh !important; max-width: none; }
  blockquote { border-left: 4px solid var(--quote-border); background: var(--quote-bg);
               color: var(--fg); margin: 1em 0; padding: .6em 1.2em; border-radius: 0 6px 6px 0; }
  blockquote::before { content: "💡 "; }
  table { border-collapse: collapse; margin: 1em 0; }
  th { background: var(--bg2); color: var(--h2); font-weight: 700; }
  th, td { border: 1px solid var(--border); padding: 8px 14px; }
  tbody tr:nth-child(odd) td { background: rgba(255,255,255,.02); }
  hr { border: 0; border-top: 2px dashed var(--border); margin: 2em 0; }
</style>
<script src="https://cdn.jsdelivr.net/npm/svg-pan-zoom@3.6.1/dist/svg-pan-zoom.min.js"></script>
<script type="module">
  import mermaid from "https://cdn.jsdelivr.net/npm/mermaid@11/dist/mermaid.esm.min.mjs";
  mermaid.initialize({ startOnLoad: false, theme: "default" });
  await mermaid.run();
  document.querySelectorAll("pre.mermaid").forEach(pre => {
    const svg = pre.querySelector("svg");
    if (!svg) return;
    svg.style.maxWidth = "100%";
    svg.style.height = "500px";
    svg.removeAttribute("height");
    const pz = svgPanZoom(svg, {
      zoomEnabled: true, controlIconsEnabled: true,
      fit: true, center: true, minZoom: 0.2, maxZoom: 20
    });
    svg.addEventListener("dblclick", () => pz.reset());
    const btn = document.createElement("button");
    btn.className = "fs-btn";
    btn.textContent = "⛶ Fullscreen";
    btn.addEventListener("click", async () => {
      if (document.fullscreenElement) await document.exitFullscreen();
      else await pre.requestFullscreen();
      setTimeout(() => pz.resize() || pz.fit() || pz.center(), 150);
    });
    document.addEventListener("fullscreenchange", () => {
      setTimeout(() => { pz.resize(); pz.fit(); pz.center(); }, 100);
    });
    pre.appendChild(btn);
  });
</script>
<script>
  // Poll the .ver file; reload only when Claude updates this session.
  const verUrl = "$SID.ver";
  let current = null;
  async function check() {
    try {
      const r = await fetch(verUrl + "?_=" + Date.now(), { cache: "no-store" });
      if (!r.ok) return;
      const v = (await r.text()).trim();
      if (current === null) current = v;
      else if (v !== current) location.reload();
    } catch (e) {}
  }
  setInterval(check, 1000);
</script>
<script>
  (function(){
    const t = localStorage.getItem("claude-theme") || "dark";
    if (t === "light") document.documentElement.setAttribute("data-theme", "light");
  })();
</script>
</head><body>
<div class="topbar"><button id="themeToggle" title="Toggle theme">🌓</button></div>
<script>
  document.getElementById("themeToggle").addEventListener("click", () => {
    const cur = document.documentElement.getAttribute("data-theme") === "light" ? "light" : "dark";
    const next = cur === "light" ? "dark" : "light";
    if (next === "light") document.documentElement.setAttribute("data-theme", "light");
    else document.documentElement.removeAttribute("data-theme");
    localStorage.setItem("claude-theme", next);
  });
</script>
<div class="tag">📁 $LABEL · 🆔 ${SID:0:8}</div>
HTML
cat "$BODY" >> "$HTML"
echo '</body></html>' >> "$HTML"

# Version stamp — JS polls this and reloads only when it changes
date +%s%N > "$OUTDIR/$SID.ver"

# Rebuild index of all live sessions
{
  echo '<!doctype html><html><head><meta charset="utf-8">'
  echo '<title>Claude sessions</title>'
  echo '<script>setInterval(async()=>{const r=await fetch("index.ver?_="+Date.now(),{cache:"no-store"});if(!r.ok)return;const v=(await r.text()).trim();window._v=window._v||v;if(v!==window._v)location.reload()},1500);</script>'
  echo '<style>body{font:16px/1.5 sans-serif;max-width:700px;margin:40px auto;padding:0 20px}'
  echo 'a{display:block;padding:12px 16px;margin:8px 0;background:#f6f8fa;border-radius:8px;text-decoration:none;color:#1f2328;border:1px solid #d1d9e0}'
  echo 'a:hover{background:#ddf4ff}</style></head><body><h1>Claude sessions</h1>'
  for f in "$OUTDIR"/*.html; do
    [ "$(basename "$f")" = "index.html" ] && continue
    name="$(basename "$f" .html)"
    title="$(grep -oP '<title>\K[^<]+' "$f" 2>/dev/null | head -1)"
    mtime="$(stat -c %Y "$f")"
    echo "<a href=\"$(basename "$f")\" data-mtime=\"$mtime\">${title:-$name}</a>"
  done
  echo '</body></html>'
} > "$OUTDIR/index.html"
date +%s%N > "$OUTDIR/index.ver"

# Open a new browser tab the first time this session appears
SENTINEL="$OUTDIR/.opened-$SID"
if [ ! -f "$SENTINEL" ]; then
  setsid -f xdg-open "$HTML" >/dev/null 2>&1 </dev/null &
  touch "$SENTINEL"
fi
exit 0
