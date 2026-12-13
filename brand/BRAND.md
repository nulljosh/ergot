# Ergot brand

Every claim, checked. Everything here comes from `tokens.css` and `../scripts/brand.py`. Change it there, rerun, then render the PNG sizes with `../scripts/brand-png.py`.

![Brand sheet](sheet.svg)

## The mark

An ear of rye. One grain has grown into an ergot spur, the odd one out, and with the grain beside it the pair makes a tick. Find the odd grain, check it: that is the whole lab.

| File | Use |
|---|---|
| `mark.svg` | light grounds |
| `mark-on-navy.svg` | navy and dark grounds |
| `mark-mono.svg` | one colour, takes `currentColor` |
| `wordmark.svg`, `wordmark-on-navy.svg` | the name, outlined, so it needs no font |
| `icon.svg`, `icon-1024.png` | the app icon and README |
| `icon-small.svg` | 32 px and under, and the favicon |

- Drawn on a 64 grid. Keep 8 units clear on every side.
- The ear and the tick are two colours, or the whole mark is one. Never colour a single grain.
- 16 px is the floor. At 32 px and under use `icon-small.svg`, which drops the dots and enlarges the mark.
- No tilt, stretch, outline or shadow.

## Colour

| Role | Hex | Where |
|---|---|---|
| Navy | `#000f1e` | the hero card and every diagram, in both schemes |
| Tile | `#04264a` | behind the mark in the small icon |
| Blue | `#0062cc` light, `#4da3ff` dark | links, charts, the tick |
| Dots | `#3d9ae8` | the engraving |
| Aqua | `#7fdbff` | the tick and one phrase on navy, never on white |
| Ink | `#12161c` | text, solid buttons |
| Grey | `#5a6470` | secondary text |
| Line, page, card | `#dde2e8`, `#f5f7fa`, `#ffffff` | cool greys, never warm paper |

Dark mode swaps the neutrals for `#0b0f14`, `#131920` and `#262e38`. Text meets 4.5 to 1 on its ground in both schemes.

## Type

Tree Sans for reading, Tree Sans Display for headings (both cut from Inter, SIL OFL, self-hosted in `landing/fonts`). Headings are 700, sentence case, tracked -3%. Reading text is 17 on 24 or 15 on 20. Labels are 11 px caps at .22em.

## Space and shape

A 4 point grid: 4, 8, 12, 16, 24, 32, 48, 64, 96. Cards have a 14 px radius and a 1 px line. The hero card has 28. Buttons are pills, 46 high.

## Glyphs

One per lane on a 48 grid, one 2.5 stroke, round ends. Each is a picture of what the lane studies. They live in `glyphs/` and tint with CSS masks.

## Engraving and dots

The hero art is a rye field cut from the plate in Oliver Prescott's 1813 dissertation on ergot (scan: Wellcome Collection, CC BY 4.0) by `../scripts/rye-art.py`. One spur is aqua; nothing else is. The icon and the diagrams use a 4 by 4 ordered dot screen, so the diagrams still look printed.

## Voice

Say what was checked, how far, and what is still open. "Holds to 10^30", never "solved". Short sentences, plain words.

## Diagrams

Every `architecture.svg` in the lab comes from `scripts/brand.py`. Add a lane by adding a row to `DIAGRAMS`.
