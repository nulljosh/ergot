"""Write the Ergot brand kit: the mark, the icon tile, the wordmark, lane glyphs, the brand sheet and every
architecture diagram, from one place. scripts/brand-png.py then renders the PNG sizes.

    python3 scripts/brand.py

Colours and type come from brand/tokens.css; keep the two in step. Diagrams use the hub's look: a navy page, a blue
band dithered with an ordered (Bayer) pattern, sentence-case titles, soft boxes, blue wires.
"""
import os
from xml.sax.saxutils import escape

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BG, SURFACE, LINE, TEXT, SUB = '#000f1e', '#04192e', '#12304d', '#f2f6fa', '#9db0c4'
BLUE, BAND, ART, LINK = '#0074D9', '#0059a8', '#3d9ae8', '#7FDBFF'  # clrs.cc blue and aqua
FONT = "'Tree Sans', -apple-system, 'Inter', 'Helvetica Neue', Helvetica, Arial, sans-serif"

# 48-unit glyphs, drawn with one stroke weight; each is one picture of what the lane studies
GLYPHS = {
    'math': '<path d="M6 30 13 12l6 14 7-18 6 22 5-6 5 14"/><circle cx="42" cy="38" r="2.5" fill="currentColor"/>',  # a Collatz path falling home
    'cs': '<rect x="5" y="28" width="12" height="12"/><rect x="18" y="28" width="12" height="12"/><rect x="31" y="28" width="12" height="12"/><path d="M24 22 18 12h12z"/>',  # a tape and its head
    'physics': '<path d="M22 13.5 9 36h30L26 13.5"/><circle cx="9" cy="36" r="4" fill="currentColor"/><circle cx="39" cy="36" r="4" fill="currentColor"/><circle cx="24" cy="10" r="4"/>',  # a frustrated triangle: two spins agree, the third cannot
    'chemistry': '<path d="M8 32 18 24l10 6 10-8M18 24V12M28 30v10M38 22l4-10"/><circle cx="18" cy="24" r="2.5" fill="currentColor"/><circle cx="28" cy="30" r="2.5" fill="currentColor"/><circle cx="38" cy="22" r="2.5" fill="currentColor"/>',  # a branched carbon tree
    'biology': '<path d="M14 4c0 10 20 10 20 20S14 34 14 44M34 4c0 10-20 10-20 20s20 10 20 20"/><path d="M17 10h14M17 38h14M21 17h6M21 31h6"/>',  # the double helix
    'medicine': '<path d="M24 6v36" stroke-dasharray="2 4"/><path d="M8 16h22M14 28h28"/><path d="M19 12l4 4-4 4-4-4zM29 24l4 4-4 4-4-4z" fill="currentColor"/>',  # a forest plot
    'statistics': '<path d="M4 40h40"/><path d="M5 39c8 0 10-30 19-30s11 30 19 30"/><path d="M24 9v31" stroke-dasharray="2 4"/>',  # the bell curve and its mean
    'astronomy': '<g transform="rotate(-20 24 24)"><ellipse cx="24" cy="24" rx="20" ry="9"/><circle cx="6" cy="24" r="3" fill="currentColor"/><circle cx="44" cy="24" r="2.5" fill="currentColor"/></g>',  # a star at one focus, a planet on the orbit
    'earth': '<path d="M4 24h10l3-13 3 24 3-17 3 11 3-5h14"/>',  # a seismogram trace
    'philosophy': '<circle cx="18" cy="19" r="11"/><circle cx="30" cy="19" r="11"/><circle cx="24" cy="30" r="11"/>',  # three groups, overlapping: the diagram that decides a syllogism
    'ai': '<path d="M10 12 24 24 10 36M38 12 24 24 38 36M10 12v24M38 12v24"/><circle cx="10" cy="12" r="3" fill="currentColor"/><circle cx="10" cy="36" r="3" fill="currentColor"/><circle cx="24" cy="24" r="3" fill="currentColor"/><circle cx="38" cy="12" r="3" fill="currentColor"/><circle cx="38" cy="36" r="3" fill="currentColor"/>',  # a small network
    'information': '<rect x="8" y="14" width="22" height="22"/><rect x="18" y="8" width="22" height="22"/><path d="M8 14 18 8M30 14 40 8M8 36 18 30M30 36 40 30"/><circle cx="8" cy="36" r="3" fill="currentColor"/><circle cx="40" cy="8" r="3" fill="currentColor"/>',  # two codewords at opposite corners of a cube
}


NAVY, AQUA = '#04264a', '#7FDBFF'
INK = '#12161c'


def grain(x, y, angle, length=21, w=6.2):
    """One grain of rye: round where it meets the stem, sharp at the tip."""
    c = lambda *v: ' '.join('%.2f' % n for n in v)
    return ('<path transform="translate(%g %g) rotate(%g)" d="M0 0C%s %s %sC%s %s %sC%s %s %sC%s %s 0 0Z"/>' % (
        x, y, angle, c(w * .75, 0), c(w, -.22 * length), c(w, -.42 * length),
        c(w, -.68 * length), c(w * .45, -.88 * length), c(0, -length),
        c(-w * .45, -.88 * length), c(-w, -.68 * length), c(-w, -.42 * length), c(-w, -.22 * length), c(-w * .75, 0)))


# The mark, on a 64 grid: an ear of rye. One grain has grown into an ergot spur, and with its neighbour it makes a tick.
EAR = ('<path d="M30 62V54" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round"/>'
       + grain(28.4, 56.2, -42) + grain(31.6, 56.2, 42) + grain(30, 23.4, 0))
TICK = (grain(28.4, 38.8, -42)
        + '<path transform="translate(31.2 39.2)" d="M0 0C6.5 1 12.5 -2.6 17.4 -10.4C22 -17.8 25 -26.5 26 -37C19 -31 13.4 -24.6 9 -18C6 -13.4 3 -9 -.6 -5.2C-3 -2.6 -2.4 -.4 0 0Z"/>')
# "ergot" outlined from Tree Sans Display Bold (Inter, SIL OFL), 44 units, so the wordmark needs no font
WORD = 'M12.59 0.52Q9.15 0.52 6.61 -1Q4.06 -2.51 2.65 -5.2Q1.25 -7.88 1.25 -11.32Q1.25 -14.8 2.67 -17.48Q4.1 -20.15 6.62 -21.68Q9.13 -23.2 12.38 -23.2Q14.89 -23.2 16.93 -22.35Q18.97 -21.51 20.45 -19.93Q21.94 -18.35 22.74 -16.2Q23.55 -14.05 23.55 -11.45V-9.75H3.5V-13.79H20.5L17.64 -12.83Q17.64 -14.54 17.02 -15.79Q16.39 -17.04 15.24 -17.71Q14.09 -18.39 12.5 -18.39Q10.94 -18.39 9.8 -17.71Q8.66 -17.04 8.04 -15.79Q7.41 -14.54 7.41 -12.83V-10.08Q7.41 -8.31 8.05 -6.99Q8.68 -5.67 9.88 -4.95Q11.09 -4.23 12.78 -4.23Q14.03 -4.23 14.99 -4.59Q15.94 -4.94 16.6 -5.6Q17.25 -6.25 17.53 -7.13H23.31Q22.9 -4.88 21.4 -3.16Q19.89 -1.44 17.62 -0.46Q15.34 0.52 12.59 0.52ZM25.64 0V-22.69H31.74V-18.82H31.81Q32.43 -20.86 33.76 -21.85Q35.09 -22.84 37.35 -22.84Q37.91 -22.84 38.37 -22.83Q38.83 -22.82 39.22 -22.79V-17.4Q38.88 -17.42 38.09 -17.47Q37.31 -17.51 36.49 -17.51Q35.2 -17.51 34.17 -16.92Q33.14 -16.33 32.56 -15.17Q31.98 -14.01 31.98 -12.29V0ZM51.48 9.28Q48.25 9.28 46.01 8.37Q43.76 7.46 42.48 5.8Q41.21 4.15 40.88 1.93H46.99Q47.22 2.79 47.83 3.39Q48.45 4 49.37 4.31Q50.29 4.62 51.48 4.62Q53.8 4.62 55.05 3.35Q56.31 2.08 56.31 -0.37V-3.85H56.29Q55.62 -2.51 54.62 -1.65Q53.62 -0.79 52.35 -0.39Q51.07 0.02 49.59 0.02Q46.62 0.02 44.41 -1.46Q42.19 -2.94 40.98 -5.54Q39.77 -8.14 39.77 -11.52Q39.77 -14.93 41 -17.56Q42.24 -20.2 44.44 -21.68Q46.64 -23.16 49.54 -23.16Q51.02 -23.16 52.28 -22.75Q53.54 -22.34 54.56 -21.51Q55.58 -20.67 56.29 -19.4H56.31V-22.69H62.56V-0.88Q62.56 2.71 61.17 4.95Q59.77 7.2 57.27 8.24Q54.76 9.28 51.48 9.28ZM51.22 -5.05Q52.83 -5.05 54.02 -5.85Q55.21 -6.66 55.88 -8.14Q56.55 -9.62 56.55 -11.6Q56.55 -13.58 55.88 -15.05Q55.21 -16.52 54.02 -17.33Q52.83 -18.13 51.22 -18.13Q49.69 -18.13 48.55 -17.37Q47.42 -16.61 46.78 -15.15Q46.15 -13.69 46.15 -11.6Q46.15 -9.52 46.78 -8.06Q47.42 -6.6 48.55 -5.82Q49.69 -5.05 51.22 -5.05ZM76.28 0.52Q72.86 0.52 70.26 -0.97Q67.66 -2.45 66.21 -5.11Q64.76 -7.78 64.76 -11.32Q64.76 -14.89 66.21 -17.55Q67.66 -20.22 70.26 -21.71Q72.86 -23.2 76.28 -23.2Q79.74 -23.2 82.33 -21.71Q84.92 -20.22 86.37 -17.55Q87.82 -14.89 87.82 -11.32Q87.82 -7.78 86.37 -5.11Q84.92 -2.45 82.33 -0.97Q79.74 0.52 76.28 0.52ZM76.28 -4.62Q77.83 -4.62 78.99 -5.42Q80.15 -6.23 80.79 -7.73Q81.44 -9.24 81.44 -11.32Q81.44 -13.45 80.79 -14.95Q80.15 -16.46 78.99 -17.26Q77.83 -18.07 76.28 -18.07Q74.75 -18.07 73.59 -17.26Q72.43 -16.46 71.79 -14.95Q71.14 -13.45 71.14 -11.32Q71.14 -9.22 71.79 -7.72Q72.43 -6.23 73.59 -5.42Q74.75 -4.62 76.28 -4.62ZM103.04 -22.69V-17.72H88.15V-22.69ZM92.06 -28.88H98.38V-7Q98.38 -5.87 98.85 -5.41Q99.32 -4.96 100.61 -4.96Q101.15 -4.96 101.89 -4.96Q102.63 -4.96 103.04 -4.96V0Q102.46 0 101.43 0Q100.4 0 99.34 0Q95.6 0 93.83 -1.46Q92.06 -2.92 92.06 -6.02Z'


def mark(ear, tick):
    return '<g fill="%s" color="%s">%s</g><g fill="%s">%s</g>' % (ear, ear, EAR, tick, TICK)


def svg(box, body, extra=''):
    return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="%s"%s>%s</svg>\n' % (box, extra, body)


def tile(radius, inset=0):
    """The app icon: the mark on navy, with the landing's blue dots rising from the bottom edge."""
    n, size = 1024 - 2 * inset, 1024 - 2 * inset
    order = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
    rows, cell, dots = 26, size / 64, []
    for r in range(rows):
        level = (1 - r / rows) ** 1.5 * 13
        for c in range(64):
            if order[(r % 4) * 4 + c % 4] < level:
                dots.append('M%g %gh%gv%gh-%gz' % (round(inset + c * cell, 2), round(inset + size - (r + 1) * cell, 2), round(cell * .62, 2), round(cell * .62, 2), round(cell * .62, 2)))
    k = size / 64 * .70
    return svg('0 0 1024 1024',
               '<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#063463"/><stop offset="1" stop-color="#001426"/></linearGradient>'
               '<linearGradient id="t" x1="0" y1="1" x2="1" y2="0"><stop offset="0" stop-color="#3d9ae8"/><stop offset=".55" stop-color="#7FDBFF"/></linearGradient>'
               '<clipPath id="c"><rect x="%g" y="%g" width="%g" height="%g" rx="%g"/></clipPath></defs>'
               '<g clip-path="url(#c)"><rect width="1024" height="1024" fill="url(#g)"/><path d="%s" fill="#1d7fd6" opacity=".55"/></g>'
               '<g transform="translate(512 512) scale(%g) translate(-34 -32)">%s</g>' % (inset, inset, size, size, radius, ''.join(dots), k, mark('#ffffff', AQUA)))


def small_tile():
    """The same tile for 16 to 32 px: no dots, a bigger mark."""
    return svg('0 0 64 64', '<rect width="64" height="64" rx="14" fill="%s"/><g transform="translate(32 32) scale(.84) translate(-34 -32)">%s</g>' % (NAVY, mark('#ffffff', AQUA)))


def wordmark(ear, tick, ink):
    return svg('0 0 178 64', '<g transform="translate(0 0)">%s</g><path transform="translate(70 46)" fill="%s" d="%s"/>' % (mark(ear, tick), ink, WORD),
               ' role="img" aria-label="ergot"')


def write(path, text):
    full = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    open(full, 'w').write(text)


def marks():
    light, dark = mark(INK, '#0062cc'), mark('#ffffff', AQUA)
    box = '0 0 64 64'
    write('brand/mark.svg', svg(box, light)); write('brand/mark-on-navy.svg', svg(box, dark))
    write('brand/mark-mono.svg', svg(box, mark('currentColor', 'currentColor')))
    write('brand/wordmark.svg', wordmark(INK, '#0062cc', INK)); write('brand/wordmark-on-navy.svg', wordmark('#ffffff', AQUA, '#ffffff'))
    write('brand/icon.svg', tile(228)); write('brand/icon-small.svg', small_tile())
    # the landing's mark follows the page's light or dark scheme; the hero card is always navy
    css = '<style>.e{fill:%s;color:%s}.t{fill:#0062cc}@media(prefers-color-scheme:dark){.e{fill:#fff;color:#fff}.t{fill:%s}}</style>' % (INK, INK, AQUA)
    adaptive = svg(box, css + '<g class="e">%s</g><g class="t">%s</g>' % (EAR, TICK))
    for path in ('landing/logo.svg', 'math/landing/logo.svg'):
        write(path, adaptive)
    write('landing/logo-on-navy.svg', svg(box, dark)); write('landing/favicon.svg', small_tile())
    write('macos/icon.svg', tile(185, 100)); write('macos/icon-ios.svg', tile(0))
    write('macos/Ergot/Assets.xcassets/Mark.imageset/logo.svg', svg(box, mark('#000000', '#000000')))



def glyph(name, x=0, y=0, size=48, color='currentColor', width=2.5):
    k = size / 48
    return ('<g transform="translate(%g %g) scale(%g)" fill="none" stroke="%s" stroke-width="%g" '
            'stroke-linecap="round" stroke-linejoin="round" color="%s">%s</g>' % (x, y, k, color, width, color, GLYPHS[name]))


def bayer_defs():
    """Eight 4x4 ordered-dither tiles, from sparse to dense, as reusable patterns."""
    order = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
    out = []
    for level, keep in enumerate((1, 2, 4, 6, 8, 10, 12, 14)):
        dots = ''.join('<rect x="%d" y="%d" width="1.6" height="1.6"/>' % (i % 4 * 2, i // 4 * 2) for i in range(16) if order[i] < keep)
        out.append('<pattern id="d%d" width="8" height="8" patternUnits="userSpaceOnUse"><g fill="%s">%s</g></pattern>' % (level, ART, dots))
    return '<defs>%s</defs>' % ''.join(out)


def band(x, y, w, h):
    """A band that fades left to right in eight dithered steps."""
    s = w / 8
    return '<rect x="%g" y="%g" width="%g" height="%g" fill="%s"/>' % (x, y, w, h, BAND) + ''.join(
        '<rect x="%g" y="%g" width="%g" height="%g" fill="url(#d%d)"/>' % (x + i * s, y, s + .5, h, 7 - i) for i in range(8))


def text(x, y, s, size=15, color=TEXT, weight=400, anchor='start', caps=False, spacing=0):
    return ('<text x="%g" y="%g" font-family="%s" font-size="%g" font-weight="%d" fill="%s" text-anchor="%s"%s>%s</text>'
            % (x, y, FONT, size, weight, color, anchor,
               ' letter-spacing="%g"' % spacing if spacing else '', escape(s.upper() if caps else s)))


def diagram(path, lane, title, rows, label, lanes=False):
    W, BW, BH, G, X0 = 760, 162, 72, 24, 20
    H = 132 + len(rows) * 124 + (104 if lanes else 0)
    out = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" role="img" aria-label="%s">' % (W, H, escape(label)),
           bayer_defs(), '<rect width="%d" height="%d" fill="%s"/>' % (W, H, BG), band(0, 0, W, 96),
           glyph(lane, X0, 24, 48, '#ffffff', 2.5), text(X0 + 64, 60, title, 34, '#ffffff', 700, spacing=-1),
           text(W - X0, 64, 'Ergot', 11, '#cfe6ff', 600, 'end', True, 1.5)]
    n = 0
    for r, (name, boxes) in enumerate(rows):
        y = 140 + r * 124
        out.append(text(X0, y - 14, name, 11, SUB, 600, caps=True, spacing=1.3))
        for i, b in enumerate(boxes):
            n += 1
            x = X0 + i * (BW + G)
            if i:
                out.append('<path d="M%d %dh%d" stroke="%s" stroke-width="2"/>' % (x - G, y + BH // 2, G, BLUE))
                out.append('<rect x="%d" y="%d" width="6" height="6" fill="%s"/>' % (x - 3, y + BH // 2 - 3, BLUE))
            out.append('<rect x="%d" y="%d" width="%d" height="%d" rx="8" fill="%s" stroke="%s"/>' % (x, y, BW, BH, SURFACE, LINE))
            out.append(text(x + 12, y + 18, '%02d' % n, 10, LINK, 600, spacing=1))
            lines = b.split('|')
            for j, t in enumerate(lines):
                out.append(text(x + 12, y + 42 + j * 18 - (len(lines) - 1) * 4, t, 14))
    if lanes:  # the hub diagram ends with every live lane's glyph
        y = 140 + len(rows) * 124
        out.append(text(X0, y - 14, 'The lanes', 11, SUB, 600, caps=True, spacing=1.3))
        for i, name in enumerate(GLYPHS):
            x = X0 + i * 67
            out.append(glyph(name, x, y, 36, TEXT, 2.2))
            out.append(text(x + 18, y + 54, name, 8, SUB, 600, 'middle', True, .6))
    out.append('</svg>')
    open(os.path.join(ROOT, path), 'w').write(''.join(out) + '\n')


DIAGRAMS = [
    ('docs/architecture.svg', 'math', 'Show your work',
     [('Every lane', ['Precise claim', 'Reproduce a|published result', 'Second, independent|check', 'Ledger row with|its claim level']),
      ('Out to people', ['ledger/|one row a result', 'Lane README|and roadmap', './deploy.sh|tests every lane', 'ergot.jaybulb.com'])],
     'Claim, reproduction, independent check and ledger row, then README, deploy and site, over every lane', True),
    ('cs/architecture.svg', 'cs', 'Busy Beaver',
     [('Deciding', ['busy.py grows|only reached rules', 'Deciders: cycles,|shifts, n-grams', 'FAR certificates|for the rest', 'Lean 4 kernel|checks each leaf']),
      ('Counting halters', ['halters.c|weighted tree walk', 'Step cap set|to the proved BB', 'Long halters|rerun alone', 'Counts, step sums,|runtime spectrum']),
      ('Placid Platypus', ['Every ones count|5 states can print', 'Add a sixth state|to a 5-state base', 'Walk and neighbour|search for the rest', 'Rerun from blank|before it counts'])],
     'Busy Beaver tree to deciders to FAR certificates to Lean, halters.c counting, and the Placid Platypus search'),
    ('medicine/architecture.svg', 'medicine', 'Trials, redone',
     [('Registry', ['ClinicalTrials.gov|API, 1 per second', 'Baseline tables,|outcome analyses', 'Checks against|themselves', 'Flags, judged|by the p-value']),
      ('Papers', ['PubMed abstracts|and PMC full text', 'Printed numbers|recomputed', 'Every flag|read by hand', 'Ledger: clear|mismatch or open'])],
     'Registry rows and papers checked against themselves, flags read by hand, then the ledger'),
    ('physics/architecture.svg', 'physics', 'Tiny magnets',
     [('Ising', ['Count one row|at a time', 'Exact counts on|wrapped grids', 'Beale and|Onsager values', 'Triangle grid|cold states']),
      ('Nuclear data', ['NUBASE2020 against|ENSDF ground states', 'Half-lives that|disagree', 'Ground and isomer|order reversed', 'One decay mode|named twice'])],
     'Exact Ising counts checked against Beale and Onsager, and NUBASE2020 read against the ENSDF ground states'),
    ('chemistry/architecture.svg', 'chemistry', 'Counting molecules',
     [('Alkanes', ['Polya cycle|index count', 'Brute-force|tree growth', 'Both agree with|OEIS A000602', 'Alkane isomer|counts'])],
     'Two independent alkane counts checked against OEIS A000602'),
    ('statistics/architecture.svg', 'statistics', 'Chance, exactly',
     [('Chance', ['Exact rational|arithmetic', 'Birthday and|coupon collector', 'Checked by|simulation', 'Exact values'])],
     'Exact arithmetic for classic probability problems, checked against closed forms'),
    ('biology/architecture.svg', 'biology', 'One base at a time',
     [('HBB', ['Annotated coding|sequence', 'Every one-base|substitution', 'Protein checked|against UniProt', 'Held-out ClinVar|benchmark'])],
     'Every single-base change in HBB, checked against UniProt, scored on a held-out ClinVar set'),
    ('astronomy/architecture.svg', 'astronomy', 'Orbits, checked',
     [('Kepler', ['NASA archive|composite table', 'Third law from|mass and period', 'Flag a miss past|a factor of two', 'Read the paper|before any claim'])],
     'Kepler third law on the NASA composite table, outliers read against their own papers'),
    ('earth/architecture.svg', 'earth', 'Ground shaking',
     [('Quakes', ['USGS catalog,|one magnitude type', 'Aki maximum|likelihood b', 'Completeness cut|quoted with it', 'b per type,|never mixed'])],
     'USGS catalog to an Aki maximum-likelihood b-value, quoted per magnitude type above a completeness cut'),
    ('information/architecture.svg', 'information', 'Best codes',
     [('A(n, d)', ['Words as a graph|at distance d', 'Exhaustive maximum|clique search', 'Distance rechecked|pair by pair', 'Exact value|and one code'])],
     'Largest binary codes by exhaustive clique search, distances rechecked pair by pair'),
]


def sheet():
    """One page that shows the whole kit: the mark, its tile and wordmark, colours, type, spacing and glyphs."""
    W, H = 960, 1180
    cap = lambda x, y, s: text(x, y, s, 11, SUB, 600, caps=True, spacing=1.6)
    def rect(x, y, w, h, fill, r=14, line=LINE):
        return '<rect x="%g" y="%g" width="%g" height="%g" rx="%g" fill="%s" stroke="%s"/>' % (x, y, w, h, r, fill, line)
    def put(x, y, size, body, unit=64):
        return '<g transform="translate(%g %g) scale(%g)">%s</g>' % (x, y, size / unit, body)
    white, light = mark('#ffffff', AQUA), mark(INK, '#0062cc')
    icon = lambda x, y, s: ('<g transform="translate(%g %g) scale(%g)">' % (x, y, s / 64)
                            + '<rect width="64" height="64" rx="14" fill="%s"/><g transform="translate(32 32) scale(.8) translate(-34 -32)">%s</g></g>' % (NAVY, white))
    out = ['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" role="img" aria-label="Ergot brand kit: the mark, icon, wordmark, colours, type, spacing and lane glyphs">' % (W, H),
           bayer_defs(), '<rect width="%d" height="%d" fill="%s"/>' % (W, H, BG), band(0, 0, W, 220),
           put(40, 62, 96, white), text(156, 112, 'Every claim, checked.', 52, '#ffffff', 700, spacing=-1.8),
           text(158, 146, 'The Ergot brand kit', 17, '#dcecff', 500)]
    out += [cap(40, 268, 'The mark'), rect(40, 284, 280, 280, SURFACE), put(84, 328, 192, white)]
    for a in (84, 276):  # the 64 grid's edges
        out.append('<path d="M%d 284v280M40 %dh280" stroke="%s" stroke-dasharray="2 4"/>' % (a, a + 244, LINE))
    out += [rect(340, 284, 280, 132, '#ffffff'), put(380, 318, 64, light), put(456, 318, 64, '<path transform="translate(0 46)" fill="%s" d="%s"/>' % (INK, WORD)),
            rect(340, 432, 280, 132, SURFACE), put(380, 466, 64, white), put(456, 466, 64, '<path transform="translate(0 46)" fill="#ffffff" d="%s"/>' % WORD)]
    out += [cap(340, 268, 'Wordmark'), cap(640, 268, 'Icon, at every size'), rect(640, 284, 280, 280, SURFACE), icon(668, 312, 128)]
    for x, y, s in ((820, 312, 64), (820, 392, 32), (868, 392, 24), (820, 440, 16)):
        out.append(icon(x, y, s))
    out += [text(668, 500, 'An ear of rye. One grain has', 13, SUB), text(668, 518, 'grown into an ergot spur, and', 13, SUB), text(668, 536, 'with its neighbour it is a tick.', 13, SUB)]
    out.append(cap(40, 612, 'Colour'))
    for i, (c, n, use) in enumerate(((BG, 'Navy', 'hero, diagrams'), (NAVY, 'Tile', 'the icon'), ('#0062cc', 'Blue', 'links, the tick'), (ART, 'Dots', 'engraving'), (AQUA, 'Aqua', 'the tick on navy'),
                                      ('#12161c', 'Ink', 'text'), ('#f5f7fa', 'Page', 'light ground'), ('#ffffff', 'Card', 'surfaces'))):
        x = 40 + i * 111
        out += [rect(x, 628, 103, 72, c, 10), text(x, 722, n, 14, TEXT, 600), text(x, 740, c, 12, SUB), text(x, 757, use, 11, SUB)]
    out += [cap(40, 806, 'Type'), text(40, 862, 'Show your work.', 48, TEXT, 700, spacing=-1.4), text(40, 892, 'Tree Sans Display, 700, -3% tracking, sentence case.', 13, SUB),
            text(40, 926, 'One exact question, a fixed bound, a second check.', 17, TEXT), text(40, 948, 'Tree Sans, 400, 17 on 24 for reading.', 13, SUB),
            cap(560, 806, 'Space, a 4 point grid')]
    x = 560
    for s in (4, 8, 12, 16, 24, 32, 48, 64):
        out += ['<rect x="%d" y="%d" width="%d" height="%d" rx="2" fill="%s"/>' % (x, 890 - s, s, s, BLUE), text(x + s / 2, 910, str(s), 11, SUB, 400, 'middle')]
        x += s + 16
    out.append(cap(40, 1004, 'Lane glyphs'))
    for i, name in enumerate(GLYPHS):
        x = 40 + i * (960 - 80 - 74) / (len(GLYPHS) - 1)
        out += [rect(x, 1020, 74, 96, SURFACE, 10), glyph(name, x + 19, 1034, 36, TEXT, 2.5), text(x + 37, 1100, {'information': 'info', 'statistics': 'stats', 'astronomy': 'astro', 'chemistry': 'chem'}.get(name, name), 11, SUB, 500, 'middle')]
    out.append('</svg>')
    open(os.path.join(ROOT, 'brand/sheet.svg'), 'w').write(''.join(out) + '\n')


if __name__ == '__main__':
    os.makedirs(os.path.join(ROOT, 'brand/glyphs'), exist_ok=True)
    for name in GLYPHS:
        open(os.path.join(ROOT, 'brand/glyphs/%s.svg' % name), 'w').write(
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" width="48" height="48">%s</svg>\n' % glyph(name))
    marks()
    for d in DIAGRAMS:
        diagram(*d)
    sheet()
