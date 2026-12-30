# Ergot brand

Every claim, checked. Everything here comes from `tokens.css` and `../scripts/brand.py`. Change it there, rerun, then render the PNG sizes with `../scripts/brand-png.py`.

![Brand sheet](sheet.svg)

## The mark

An ear of rye. One grain has grown into an ergot spur, the odd one out, and with the grain beside it the pair makes a tick. Find the odd grain, check it: that is the whole lab.

| File | Use |
|---|---|
| `mark.svg` | light grounds |
| `mark-on-navy.svg` | green and dark grounds |
| `mark-mono.svg` | one colour, takes `currentColor` |
| `wordmark.svg`, `wordmark-on-navy.svg` | the name, outlined, so it needs no font |
| `icon.svg`, `icon-1024.png` | the app icon and README: a smiling flask on gold. Drawn by hand, every other copy is made from it |
| `icon-small.svg` | 32 px and under, and the favicon |

- Drawn on a 64 grid. Keep 8 units clear on every side.
- The ear and the tick are two colours, or the whole mark is one. Never colour a single grain.
- 16 px is the floor. At 32 px and under use `icon-small.svg`, the same flask.
- No tilt, stretch, outline or shadow.

## Colour

| Role | Hex | Where |
|---|---|---|
| Field | `#0f7a4f` light, `#5fd49a` dark | buttons, links, charts, the tick |
| Gold | `#ffd75e` | the rye, and the tick or one phrase on green |
| Sky | `#9fdcf7` into `#fff3c4` | the hero, daylight over the rye. In the dark the hero is green |
| Coral | `#e4572e`, `#c23b1e` for text | the ergot spur, and every second lane card |
| Deep sky | `#0b6e99` light, `#7fd6f7` dark | what was only seen in our checks, and every third lane card |
| Tile | `#ffe06a` to `#ff9f2e` | behind the flask in the icon |
| Ink, grey | `#1d1d1f`, `#636366` | text |
| Line, page, card | `#d2d2d7`, `#f5f5f7`, `#ffffff` | silver, the quiet part |

Never dark blue: it was hard to read and sad. Never all grey either. Green on a claim means proved, so a claim that was only seen is deep sky, not green.

Dark mode swaps the neutrals for `#161618`, `#1c1c1e` and `#3a3a3c`. Text meets 4.5 to 1 on its ground in both schemes.

## Type

Tree Sans for reading, Tree Sans Display for headings (both cut from Inter, SIL OFL, self-hosted in `landing/fonts`). Headings are 700, sentence case, tracked -3%. Reading text is 17 on 24 or 15 on 20. Labels are 11 px caps at .22em.

## Space and shape

A 4 point grid: 4, 8, 12, 16, 24, 32, 48, 64, 96. Cards have a 14 px radius and a 1 px line. The hero card has 28. Buttons are pills, 46 high.

## Glyphs

One per lane on a 48 grid, one 2.5 stroke, round ends. Each is a picture of what the lane studies. They live in `glyphs/` and tint with CSS masks.

## Engraving and dots

The hero art is a rye field cut from the plate in Oliver Prescott's 1813 dissertation on ergot (scan: Wellcome Collection, CC BY 4.0) by `../scripts/rye-art.py`. One spur is coral; nothing else is. The diagrams use a 4 by 4 ordered dot screen, so the diagrams still look printed.

## Voice

Say what was checked, how far, and what is still open. "Holds to 10^30", never "solved". Short sentences, plain words.

## Diagrams

Every `architecture.svg` in the lab comes from `scripts/brand.py`. Add a lane by adding a row to `DIAGRAMS`.
