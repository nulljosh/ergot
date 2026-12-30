# Ergot brand

Every claim, checked. Everything here comes from `tokens.css` and `../scripts/brand.py`. Change it there, rerun, then render the PNG sizes with `../scripts/brand-png.py`.

![Brand sheet](sheet.svg)

## The logo

A little ergot with a face: the dark, horn-shaped spur that takes a grain's place on an ear of rye. The odd one out, which is what the lab looks for.

| File | Use |
|---|---|
| `mark.svg`, `mark-on-navy.svg` | the mascot alone, on any ground |
| `wordmark.svg`, `wordmark-on-navy.svg` | the mascot and the name, outlined, so it needs no font |
| `icon.svg`, `icon-1024.png` | the app icon and README: the mascot by an ear of rye under a blue sky |
| `icon-small.svg` | 32 px and under, and the favicon: no ear, a bigger mascot |
| `mark-mono.svg` | one colour, takes `currentColor`: the flat ear of rye |

- `scripts/brand.py` draws all of them. Change the mascot there.
- Its purple is its own. It is not a claim colour or a button colour.
- Keep an eighth of its width clear on every side. No tilt, stretch or added shadow.

## Colour

Apple's own colours, the ones macOS uses. Light text shades are Apple's higher-contrast versions.

| Role | Hex | Where |
|---|---|---|
| Blue | `#0071e3` buttons, `#0066cc` links, `#2997ff` dark | anything you press, charts, the tick |
| Yellow | `#ffd60a` | the tick or one phrase on blue and dark grounds |
| Orange | `#c93400` light, `#ff9f0a` dark | needs a look, and every second lane card |
| Purple | `#8944ab` light, `#da8fff` dark | matches known work, and every third lane card |
| Green | `#177a2a` light, `#30d158` dark | proved, fixed or accepted, nothing else |
| Teal | `#0071a4` light, `#70d7ff` dark | what was only seen in our checks |
| Sky | `#a6dcff` into `#f5faff` | the hero, daylight over the rye. In the dark the hero is graphite |
| Tile | `#9fe3ff` to `#0a84ff` | behind the mascot in the icon |
| Ink, grey | `#1d1d1f`, `#636366` | text |
| Line, page, card | `#d2d2d7`, `#f5f5f7`, `#ffffff` | silver, the quiet part |

Never dark blue: it was hard to read and sad. Never all grey either. Green only ever means a claim is settled, so it is never a button.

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
