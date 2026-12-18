# Slides

Two self-contained HTML decks, built from Markdown. No internet, no build tools,
no dependencies — open the `.html` in any browser and present.

| Source | Output | When |
|---|---|---|
| `slides.md` | `index.html` | The 0:00–0:45 talk |
| `debrief.md` | `debrief.html` | The 2:50 wrap-up |

## Present

Open `index.html` in a browser. Keys:

- `←` / `→` / space — move between slides
- `F` — fullscreen
- `N` — speaker notes for the current slide
- `O` — overview of all slides (click one to jump)

## Edit

`slides.md` and `debrief.md` are the source of truth. Edit them, then rebuild:

```bash
python3 build-deck.py
```

Card format: slides are separated by a line containing only `---`. In a card,
the first all-caps line is the eyebrow, `# ` is the title, `### ` blocks become
cards in a grid, `- ` lines become a list, and `Takeaway:` / `Source:` /
`<!-- Notes: ... -->` are rendered as the callout, the footnote and the speaker
notes.
