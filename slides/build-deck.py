#!/usr/bin/env python3
"""
build-deck.py — turn the Markdown slide sources into self-contained HTML decks.

  python3 build-deck.py

Reads  slides.md   -> writes  index.html    (the 0:00-0:45 talk)
Reads  debrief.md  -> writes  debrief.html  (the 2:50 wrap-up, if present)

Each output is ONE file: no internet, no build tools, no dependencies. Open it
in any browser and present. Keys: arrows / space to move, F fullscreen,
N speaker notes, O overview. slides.md stays the source of truth — edit it and
re-run this script.
"""
import html
import pathlib
import re

HERE = pathlib.Path(__file__).resolve().parent


def esc(s: str) -> str:
    return html.escape(s, quote=False)


def parse_card(card: str):
    # Pull speaker notes out first.
    notes = ""
    m = re.search(r"<!--\s*Notes:\s*(.*?)-->", card, re.DOTALL)
    if m:
        notes = m.group(1).strip()
        card = card[: m.start()] + card[m.end():]

    lines = card.split("\n")
    eyebrow = title = takeaway = source = None
    blocks = []          # ('col', header, body) | ('ul', [items]) | ('p', text)
    buf = []             # pending plain-paragraph lines
    active_col = None

    def flush():
        nonlocal buf
        text = " ".join(x.strip() for x in buf).strip()
        if text:
            blocks.append(["p", text])
        buf = []

    # Eyebrow = first non-empty line with no lowercase letters, not a heading.
    i = 0
    while i < len(lines) and lines[i].strip() == "":
        i += 1
    if i < len(lines):
        first = lines[i].strip()
        if first and not first.startswith("#") and not any(c.islower() for c in first):
            eyebrow = first
            i += 1

    for line in lines[i:]:
        s = line.strip()
        if s == "":
            flush()
            active_col = None
            continue
        if s.startswith("# ") and title is None:
            title = s[2:].strip()
            continue
        if s.startswith("### "):
            flush()
            col = ["col", s[4:].strip(), ""]
            blocks.append(col)
            active_col = col
            continue
        if s.startswith("- "):
            flush()
            if not blocks or blocks[-1][0] != "ul":
                blocks.append(["ul", []])
            blocks[-1][1].append(s[2:].strip())
            active_col = None
            continue
        if s.startswith("Takeaway:"):
            flush()
            takeaway = s.split(":", 1)[1].strip()
            active_col = None
            continue
        if s.startswith("Source"):
            flush()
            source = s.split(":", 1)[1].strip() if ":" in s else s
            active_col = None
            continue
        if active_col is not None:
            active_col[2] = (active_col[2] + " " + s).strip()
        else:
            buf.append(s)
    flush()

    return {
        "eyebrow": eyebrow,
        "title": title or eyebrow or "",
        "blocks": blocks,
        "takeaway": takeaway,
        "source": source,
        "notes": notes,
    }


def render_blocks(blocks) -> str:
    out, i, n = [], 0, len(blocks)
    while i < n:
        kind = blocks[i][0]
        if kind == "col":
            out.append('<div class="cols">')
            while i < n and blocks[i][0] == "col":
                _, h, body = blocks[i]
                flag = " flag" if h.lower().startswith("flag") else ""
                inner = f"<h3>{esc(h)}</h3>"
                if body:
                    inner += f"<p>{esc(body)}</p>"
                out.append(f'<div class="col{flag}">{inner}</div>')
                i += 1
            out.append("</div>")
        elif kind == "ul":
            items = "".join(f"<li>{esc(x)}</li>" for x in blocks[i][1])
            out.append(f"<ul>{items}</ul>")
            i += 1
        else:
            out.append(f"<p>{esc(blocks[i][1])}</p>")
            i += 1
    return "\n".join(out)


def render_slide(card, index) -> str:
    cls = "slide" + (" title-slide" if index == 0 else "")
    parts = [f'<section class="{cls}"><div class="inner">']
    if card["eyebrow"]:
        parts.append(f'<div class="eyebrow">{esc(card["eyebrow"])}</div>')
    parts.append(f'<h1>{esc(card["title"])}</h1>')
    body = render_blocks(card["blocks"])
    if body:
        parts.append(f'<div class="content">{body}</div>')
    if card["takeaway"]:
        parts.append(f'<div class="takeaway"><span>Takeaway</span>{esc(card["takeaway"])}</div>')
    if card["source"]:
        parts.append(f'<div class="source">{esc(card["source"])}</div>')
    parts.append("</div>")
    if card["notes"]:
        parts.append(f'<aside class="notes">{esc(card["notes"])}</aside>')
    parts.append("</section>")
    return "\n".join(parts)


TEMPLATE = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>__TITLE__</title>
<style>
  :root{
    --bg:#0a0e14; --bg2:#0f1620; --panel:#131b27; --panel2:#18222f;
    --ink:#eef3f8; --muted:#8aa0b4; --line:#243243;
    --accent:#35e0a1; --accent2:#4db5ff; --flag:#ffcf4d; --danger:#ff6b6b;
    --maxw:1120px;
  }
  *{box-sizing:border-box}
  html,body{margin:0;height:100%}
  body{
    background:radial-gradient(1200px 700px at 80% -10%, #16314a33, transparent 60%),
               radial-gradient(900px 600px at -10% 110%, #103a2d33, transparent 60%),
               var(--bg);
    color:var(--ink);
    font:400 clamp(16px,1.7vw,21px)/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;
    -webkit-font-smoothing:antialiased; overflow:hidden;
  }
  .deck{position:fixed;inset:0;display:flex;align-items:center;justify-content:center}
  .slide{
    position:absolute;inset:0;display:none;align-items:center;justify-content:center;
    padding:5.5vmin 7vmin 8vmin;
  }
  .slide.active{display:flex;animation:fade .4s ease}
  @keyframes fade{from{opacity:0;transform:translateY(10px)}to{opacity:1;transform:none}}
  .inner{width:100%;max-width:var(--maxw)}
  .eyebrow{
    font:600 clamp(11px,1.1vw,14px)/1.3 ui-monospace,SFMono-Regular,Menlo,Consolas,monospace;
    letter-spacing:.22em;text-transform:uppercase;color:var(--accent);margin:0 0 .9rem;
  }
  h1{
    font-size:clamp(28px,4.6vw,56px);line-height:1.08;letter-spacing:-.02em;
    margin:0 0 1.1rem;font-weight:800;
  }
  .content>p{color:#d6e2ee;max-width:48ch;margin:.5rem 0}
  .cols{
    display:grid;gap:1rem;margin:1.2rem 0 .4rem;
    grid-template-columns:repeat(auto-fit,minmax(210px,1fr));
  }
  .col{
    background:linear-gradient(180deg,var(--panel),var(--panel2));
    border:1px solid var(--line);border-radius:14px;padding:1rem 1.1rem;
  }
  .col h3{
    margin:0 0 .4rem;font-size:clamp(15px,1.5vw,19px);color:#fff;font-weight:700;
    display:flex;align-items:center;gap:.5rem;
  }
  .col p{margin:0;color:var(--muted);font-size:clamp(13px,1.25vw,16px);line-height:1.45}
  .col.flag{border-color:#4a3c12;background:linear-gradient(180deg,#1b1708,#17130a)}
  .col.flag h3{color:var(--flag)}
  .col.flag h3::before{content:"\\1F6A9"}
  ul{margin:1rem 0;padding:0;list-style:none;display:grid;gap:.55rem;max-width:60ch}
  li{
    position:relative;padding-left:1.4rem;color:#d6e2ee;
    font-size:clamp(14px,1.35vw,18px);
  }
  li::before{content:"";position:absolute;left:0;top:.62em;width:.5rem;height:.5rem;
    border-radius:2px;background:var(--accent);transform:rotate(45deg)}
  .takeaway{
    margin:1.3rem 0 0;padding:.75rem 1rem .75rem 1.1rem;border-left:3px solid var(--accent);
    background:#35e0a111;border-radius:0 10px 10px 0;color:#eafff6;font-weight:500;
    font-size:clamp(14px,1.4vw,18px);
  }
  .takeaway span{
    display:block;font:600 11px/1 ui-monospace,monospace;letter-spacing:.2em;
    text-transform:uppercase;color:var(--accent);margin-bottom:.35rem;
  }
  .source{margin-top:1.1rem;color:#5f7489;font-size:clamp(11px,1vw,13px);font-style:italic}
  /* title slide */
  .title-slide .inner{text-align:center}
  .title-slide h1{font-size:clamp(34px,6.5vw,76px);margin-bottom:1.3rem}
  .title-slide .content>p{margin-left:auto;margin-right:auto;max-width:60ch;color:#c6d4e2}
  .title-slide .eyebrow{color:var(--accent2)}
  /* chrome */
  .bar{position:fixed;left:0;bottom:0;height:3px;background:var(--accent);width:0;
    transition:width .3s ease;z-index:5;box-shadow:0 0 12px var(--accent)}
  .hud{position:fixed;right:18px;bottom:14px;z-index:6;display:flex;gap:10px;align-items:center;
    color:var(--muted);font:600 13px/1 ui-monospace,monospace}
  .hud button{
    background:var(--panel);color:var(--ink);border:1px solid var(--line);border-radius:9px;
    width:34px;height:34px;font-size:16px;cursor:pointer}
  .hud button:hover{border-color:var(--accent);color:var(--accent)}
  .count{min-width:58px;text-align:center}
  .brand{position:fixed;left:18px;bottom:13px;z-index:6;color:#4a5e72;
    font:600 11px/1 ui-monospace,monospace;letter-spacing:.14em;text-transform:uppercase}
  .notes{
    position:fixed;left:0;right:0;bottom:0;max-height:38vh;overflow:auto;z-index:8;
    background:#060a10f2;border-top:1px solid var(--line);padding:1rem 1.3rem 3.2rem;
    color:#b9c8d6;font-size:15px;line-height:1.5;display:none;
  }
  .notes.show{display:block}
  .notes::before{content:"SPEAKER NOTES";display:block;font:600 10px/1 ui-monospace,monospace;
    letter-spacing:.2em;color:var(--accent);margin-bottom:.5rem}
  /* overview */
  body.overview{overflow:auto}
  body.overview .deck{position:static;display:block;padding:20px}
  body.overview .slide{position:relative;inset:auto;display:flex;transform:scale(1);
    border:1px solid var(--line);border-radius:14px;margin:0 0 16px;min-height:44vh;cursor:pointer;
    animation:none}
  body.overview .hud,body.overview .bar,body.overview .notes{display:none}
  .help{position:fixed;left:50%;top:14px;transform:translateX(-50%);z-index:7;
    font:600 11px/1 ui-monospace,monospace;letter-spacing:.12em;color:#4a5e72;opacity:.8}
  @media (max-width:640px){.help{display:none}}
</style>
</head>
<body>
<div class="bar" id="bar"></div>
<div class="help">← → move · F full · N notes · O overview</div>
<div class="deck" id="deck">
__SLIDES__
</div>
<div class="brand">Cybersteps GmbH</div>
<div class="hud">
  <button id="prev" title="Previous (left arrow)">‹</button>
  <span class="count" id="count">1 / 1</span>
  <button id="next" title="Next (right arrow)">›</button>
</div>
<script>
(function(){
  var slides=[].slice.call(document.querySelectorAll('.slide'));
  var i=0, bar=document.getElementById('bar'), count=document.getElementById('count');
  function show(n){
    i=Math.max(0,Math.min(slides.length-1,n));
    slides.forEach(function(s,k){s.classList.toggle('active',k===i)});
    bar.style.width=((i+1)/slides.length*100)+'%';
    count.textContent=(i+1)+' / '+slides.length;
    if(location.hash!=='#'+(i+1)) history.replaceState(null,'','#'+(i+1));
  }
  function next(){show(i+1)} function prev(){show(i-1)}
  document.getElementById('next').onclick=next;
  document.getElementById('prev').onclick=prev;
  document.addEventListener('keydown',function(e){
    if(document.body.classList.contains('overview')){
      if(e.key==='o'||e.key==='O'||e.key==='Escape'){document.body.classList.remove('overview');show(i)}
      return;
    }
    switch(e.key){
      case 'ArrowRight': case ' ': case 'PageDown': next(); e.preventDefault(); break;
      case 'ArrowLeft': case 'PageUp': prev(); e.preventDefault(); break;
      case 'Home': show(0); break;
      case 'End': show(slides.length-1); break;
      case 'f': case 'F':
        if(!document.fullscreenElement){document.documentElement.requestFullscreen&&document.documentElement.requestFullscreen()}
        else{document.exitFullscreen&&document.exitFullscreen()} break;
      case 'n': case 'N':
        var a=slides[i].querySelector('.notes'); if(a)a.classList.toggle('show'); break;
      case 'o': case 'O': document.body.classList.add('overview'); break;
    }
  });
  slides.forEach(function(s,k){s.addEventListener('click',function(){
    if(document.body.classList.contains('overview')){document.body.classList.remove('overview');show(k)}
  })});
  var start=parseInt((location.hash||'').slice(1),10);
  show(isNaN(start)?0:start-1);
})();
</script>
</body>
</html>
"""


def build(src_name: str, out_name: str):
    src = HERE / src_name
    if not src.exists():
        print(f"skip {src_name} (not found)")
        return
    text = src.read_text(encoding="utf-8")
    cards = [c for c in re.split(r"(?m)^---\s*$", text) if c.strip()]
    slides = "\n".join(render_slide(parse_card(c), k) for k, c in enumerate(cards))
    # Deck title = first card's H1.
    first = parse_card(cards[0])
    title = first["title"] or "Workshop"
    out = TEMPLATE.replace("__SLIDES__", slides).replace("__TITLE__", esc(title))
    (HERE / out_name).write_text(out, encoding="utf-8")
    print(f"{src_name} -> {out_name}  ({len(cards)} slides)")


if __name__ == "__main__":
    build("slides.md", "index.html")
    build("debrief.md", "debrief.html")
