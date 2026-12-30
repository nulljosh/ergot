"""Cut the ears out of Oliver Prescott's 1813 plate of ergot and plant them as the landing's rye field.

    uv run --no-project --python 3.12 --with pillow --with numpy --with scipy python scripts/rye-art.py <plate.jpg> landing/art

Plate: O. Prescott, A Dissertation on the Natural History and Medicinal Effects of the Secale Cornutum, or Ergot
(1813), figures 1 to 4. Scan: Wellcome Collection L0029722, CC BY 4.0, 1278 x 1648. Changes: ears cut out, recoloured and
repeated; stems and blades below the ears are drawn here. Figure 3's spur is redrawn as the mark's,
and it is the only thing in coral.
"""
import math
import random
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

SHADE, CORAL = (107, 67, 0), (228, 87, 46)
SS = 2  # drawn at twice the size, then reduced

# Outlines in a 960 px wide preview of the plate, and the point where each ear meets its stem.
EARS = {
    1: ([(60, 108), (230, 108), (232, 560), (234, 740), (256, 800), (215, 920), (184, 976), (162, 976), (60, 800)], (172, 972)),
    2: ([(285, 108), (455, 108), (455, 220), (420, 330), (395, 480), (390, 760), (340, 880), (322, 890), (302, 890), (238, 730), (236, 560), (250, 330)], (312, 886)),
    3: ([(500, 108), (620, 108), (640, 160), (755, 160), (755, 215), (660, 300), (680, 560), (695, 650), (680, 740), (640, 890), (622, 908), (604, 908), (510, 740), (500, 300)], (613, 904)),
    4: ([(752, 200), (752, 108), (885, 108), (885, 600), (835, 682), (812, 682), (765, 620), (755, 480), (718, 420), (718, 370), (755, 370)], (818, 680)),
}
# The plate's own spur, cut away: blunt and bent, it did not read as ergot at a glance. The mark's pointed spur goes in its place.
OLD_SPUR = [(574, 330), (574, 285), (580, 262), (592, 243), (601, 226), (612, 218), (632, 203), (655, 185), (680, 172), (705, 166), (732, 163),
            (744, 168), (749, 177), (740, 190), (722, 200), (700, 203), (680, 214), (662, 223), (650, 235), (637, 246), (626, 262), (619, 276),
            (610, 287), (601, 306), (594, 322), (585, 335)]
OUTER = [((0, 0), (6.5, 1), (12.5, -2.6), (17.4, -10.4)), ((17.4, -10.4), (22, -17.8), (25, -26.5), (26, -37))]
INNER = [((0, 0), (-2.4, -.4), (-3, -2.6), (-.6, -5.2)), ((-.6, -5.2), (3, -9), (6, -13.4), (9, -18)), ((9, -18), (13.4, -24.6), (19, -31), (26, -37))]


def plate(path):
    """Ink strength 0 to 1, with the paper's shading and the print on the back divided out."""
    im = Image.open(path).convert('L')
    g = np.asarray(im, float)
    paper = nd.gaussian_filter(nd.percentile_filter(g[::4, ::4], 80, size=15), 4)
    paper = np.asarray(Image.fromarray(paper).resize(im.size, Image.BICUBIC))
    return np.clip((.76 - g / np.maximum(paper, 1)) / .36, 0, 1), im.width / 960


def region(shape, points, k):
    m = Image.new('L', (shape[1], shape[0]))
    ImageDraw.Draw(m).polygon([(x * k, y * k) for x, y in points], fill=255)
    return np.asarray(m) > 0


def disk(r):
    y, x = np.ogrid[-r:r + 1, -r:r + 1]
    return x * x + y * y <= r * r


def edge(curves, n=90):
    """Points along joined cubic curves, evenly spaced from the spur's foot to its tip."""
    t = np.linspace(0, 1, 60)[:, None]
    p = np.concatenate([(1 - t) ** 3 * np.array(a) + 3 * t * (1 - t) ** 2 * np.array(b) + 3 * t * t * (1 - t) * np.array(c) + t ** 3 * np.array(d) for a, b, c, d in curves])
    s = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    return np.stack([np.interp(np.linspace(0, s[-1], n), s, p[:, i]) for i in (0, 1)], 1)


def mark_spur(shape, k):
    """The brand mark's spur at the old one's place: its shape, and engraved lines running to the point."""
    a, b = ((edge(c) * 4.9 + (578, 336)) * k for c in (INNER, OUTER))
    m, v = Image.new('L', shape[::-1]), Image.new('L', shape[::-1])
    ImageDraw.Draw(m).polygon([tuple(q) for q in np.concatenate([a, b[::-1]])], fill=255)
    for f, stop in ((.22, 62), (.4, 76), (.58, 84), (.74, 78), (.88, 66)):
        ImageDraw.Draw(v).line([tuple(q) for q in (a + (b - a) * f)[8:stop]], fill=255, width=2)
    return np.asarray(m) > 0, np.asarray(v) / 255


def cut(ink, k, n):
    """One ear: its ink, its solid body (spikelets without the awns), its spur, and where the stem joins."""
    points, base = EARS[n]
    inside = region(ink.shape, points, k)
    if n == 3:
        ink = np.where(region(ink.shape, OLD_SPUR, k), 0, ink)
    strong = (ink > .35) & inside
    lab, _ = nd.label(nd.binary_dilation(strong, disk(3)))
    size = np.bincount(lab.ravel())
    size[0] = 0
    keep = np.isin(lab, np.flatnonzero(size > 260))  # awns stay, specks go
    dense = nd.gaussian_filter((strong & keep).astype(float), 4) > .36  # awns are sparse lines, grains are not
    body = nd.binary_closing(strong & keep & nd.binary_dilation(dense, disk(3)), disk(3))
    body = nd.binary_opening(nd.binary_fill_holes(body), disk(6))
    lab, _ = nd.label(body)
    size = np.bincount(lab.ravel())
    size[0] = 0
    body = lab == size.argmax()
    spur = np.zeros_like(body)
    if n == 3:
        spur, lines = mark_spur(ink.shape, k)
        ink, body, keep, inside = np.where(spur, lines, ink), body | spur, keep | spur, inside | spur
    ys, xs = np.where(inside)
    box = (slice(ys.min(), ys.max() + 1), slice(xs.min(), xs.max() + 1))
    planes = [np.where(inside & keep, ink, 0), nd.gaussian_filter(body.astype(float), .8), nd.gaussian_filter((spur & body).astype(float), .8)]
    return [Image.fromarray((p[box] * 255).astype('uint8')) for p in planes], (base[0] * k - xs.min(), base[1] * k - ys.min())


def over(dst, rgb, alpha):
    """Composite a flat or per-pixel colour onto a premultiplied float RGBA canvas."""
    a = alpha[..., None]
    dst[..., :3] = np.asarray(rgb, float) * a + dst[..., :3] * (1 - a)
    dst[..., 3:] = a + dst[..., 3:] * (1 - a)


def ribbon(canvas, pts, widths, tone, veins):
    """A stem or blade: a tapering strip in the plant's tone with engraved lines along it."""
    pts = np.array(pts, float)
    pad = max(widths) + 4
    x0, y0 = (int(max(v, 0)) for v in pts.min(0) - pad)
    canvas = canvas[y0:int(max(pts[:, 1].max() + pad, 0)), x0:int(max(pts[:, 0].max() + pad, 0))]
    h, w = canvas.shape[:2]
    if not h or not w:
        return
    pts -= (x0, y0)
    d = np.gradient(pts, axis=0)
    normal = np.stack([-d[:, 1], d[:, 0]], 1) / np.maximum(np.hypot(d[:, 0], d[:, 1]), 1e-6)[:, None]
    half = np.array(widths)[:, None] / 2
    m, v = Image.new('L', (w, h)), Image.new('L', (w, h))
    ImageDraw.Draw(m).polygon([tuple(p) for p in np.concatenate([pts + normal * half, (pts - normal * half)[::-1]])], fill=255)
    for f, t in veins:
        ImageDraw.Draw(v).line([tuple(p) for p in pts + normal * half * f], fill=255, width=max(1, round(t)), joint='curve')
    m, v = np.asarray(m, float) / 255, np.asarray(v, float) / 255
    over(canvas, tone, m)
    over(canvas, SHADE, m * v * .85)


def bezier(a, b, c, n=60):
    t = np.linspace(0, 1, n)[:, None]
    return (1 - t) ** 2 * np.array(a) + 2 * t * (1 - t) * np.array(b) + t ** 2 * np.array(c)


def plant(canvas, ears, n, x, y, scale, lean, tone, flip=False, blades=(), rng=random):
    """Ear n with its foot at (x, y), leaning by `lean` degrees, on a stem that runs off the bottom."""
    (ink, body, spur), (bx, by) = ears[n]
    h, w = canvas.shape[:2]
    rad = math.radians(lean)
    drop = h * 1.04 - y
    foot = (x - math.sin(rad) * drop * .55, h * 1.04)
    bend = (x - math.sin(rad) * drop * .5, y + drop * .5)
    stem = bezier((x, y - 6 * scale), bend, foot)
    for at, side, length in blades:
        i = int(at * 59)
        p = stem[i]
        tip = (p[0] + side * length * .8, p[1] - length * .25)
        curve = bezier(p, (p[0] + side * length * .25, p[1] - length * .75), tip)
        ribbon(canvas, curve, np.interp(np.linspace(0, 1, 60), [0, .25, 1], [9 * scale, 17 * scale, .5]), tone, [(-.45, 1.1 * scale), (0, 1.5 * scale), (.45, 1.1 * scale)])
    ribbon(canvas, stem, np.linspace(10 * scale, 14 * scale, 60), tone, [(.25, 1.3 * scale), (.62, 1.9 * scale)])
    cx, cy = bx, by
    if flip:
        ink, body, spur = (p.transpose(Image.FLIP_LEFT_RIGHT) for p in (ink, body, spur))
        cx = ink.width - bx
    # inverse map: canvas pixel -> plate pixel, rotated about the foot of the ear
    c, s = math.cos(rad) / scale, math.sin(rad) / scale
    reach = math.hypot(*ink.size) * scale
    x0, x1, y0, y1 = (int(min(max(v, 0), lim)) for v, lim in ((x - reach, w), (x + reach, w), (y - reach, h), (y + reach * .1, h)))
    if x1 <= x0 or y1 <= y0:
        return
    m = (c, s, cx + c * (x0 - x) + s * (y0 - y), -s, c, cy - s * (x0 - x) + c * (y0 - y))
    ink, body, spur = (np.asarray(p.transform((x1 - x0, y1 - y0), Image.AFFINE, m, Image.BICUBIC), float) / 255 for p in (ink, body, spur))
    canvas = canvas[y0:y1, x0:x1]
    tones = np.array(tone, float) * (1 - spur[..., None]) + np.array(CORAL, float) * spur[..., None]
    over(canvas, tones, ink * (1 - body))          # the awns, as light lines
    over(canvas, tones, body)                      # the body, lit
    over(canvas, SHADE, body * np.clip(ink * 1.05, 0, 1) * (1 - .25 * spur))  # and its shading, cut in brown


def save(canvas, path, quality=74):
    a = canvas[..., 3:]
    rgb = np.where(a > 0, canvas[..., :3] / np.maximum(a, 1e-6), 0)
    im = Image.fromarray(np.concatenate([np.clip(rgb, 0, 255), np.clip(a, 0, 1) * 255], 2).astype('uint8'), 'RGBA')
    im = im.resize((im.width // SS, im.height // SS), Image.LANCZOS)
    im.save(path, quality=quality, method=6)
    print(path, im.size)


def field(ears, size, rows, seed):
    """Rows of rye seen across a dip in the land: short in the middle, under the words, taller to the sides."""
    w, h = size[0] * SS, size[1] * SS
    canvas, rng = np.zeros((h, w, 4)), random.Random(seed)
    for count, scale, top, dip, tone in rows:
        for i in range(count):
            u = (i + .5 + rng.uniform(-.28, .28)) / count
            y = h * (top + dip * (1 - abs(2 * u - 1) ** 1.6) + rng.uniform(-.035, .035))
            plant(canvas, ears, rng.choice([1, 2, 4, 1, 2]), u * w, y, scale * SS * rng.uniform(.9, 1.1), rng.uniform(-9, 9), tone, rng.random() < .5,
                  [(rng.uniform(.1, .5), rng.choice([-1, 1]), 190 * scale * SS * rng.uniform(.7, 1.2))] if rng.random() < .6 else (), rng)
    return canvas


if __name__ == '__main__':
    ink, k = plate(sys.argv[1])
    ears = {n: cut(ink, k, n) for n in EARS}
    out = sys.argv[2]
    save(field(ears, (2000, 900), [(34, .20, .46, .20, (139, 88, 6)), (22, .30, .60, .24, (170, 112, 8))], 7), out + '/rye-far.webp', 50)
    left = np.zeros((1300 * SS, 760 * SS, 4))
    plant(left, ears, 2, 90 * SS, 1010 * SS, .66 * SS, -5, (184, 124, 8), blades=[(.15, 1, 260 * SS)])
    plant(left, ears, 1, 470 * SS, 1130 * SS, .66 * SS, 9, (184, 124, 8), True, [(.2, 1, 230 * SS)])
    plant(left, ears, 4, 270 * SS, 1060 * SS, .98 * SS, 3, (214, 156, 32), blades=[(.12, -1, 300 * SS), (.4, 1, 330 * SS)])
    save(left, out + '/rye-left.webp')
    right = np.zeros((1300 * SS, 760 * SS, 4))
    plant(right, ears, 1, 660 * SS, 1030 * SS, .68 * SS, 7, (184, 124, 8), blades=[(.15, -1, 250 * SS)])
    plant(right, ears, 2, 250 * SS, 1150 * SS, .62 * SS, -12, (184, 124, 8), True, [(.1, -1, 220 * SS)])
    plant(right, ears, 3, 440 * SS, 1120 * SS, .98 * SS, -2, (214, 156, 32), blades=[(.1, 1, 320 * SS), (.35, -1, 340 * SS)])
    save(right, out + '/rye-right.webp')
