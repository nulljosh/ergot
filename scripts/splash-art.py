"""The app's splash objects: small lit shapes broken into an ordered (Bayer) dot screen, one per beat.

    uv run --no-project --python 3.12 --with pillow --with numpy python scripts/splash-art.py macos/Ergot/Assets.xcassets

Each is a template image (dots only, no colour) at 144 px, shown enlarged without smoothing so the dots stay square.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

N = 144
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16 + 1 / 32
LIGHT = np.array([-.55, -.62, .56]) / np.linalg.norm([-.55, -.62, .56])


def turn(p, x=0., y=0., z=0.):
    for a, (i, j) in ((x, (1, 2)), (y, (0, 2)), (z, (0, 1))):
        p = p.copy()
        p[:, i], p[:, j] = p[:, i] * np.cos(a) - p[:, j] * np.sin(a), p[:, i] * np.sin(a) + p[:, j] * np.cos(a)
    return p


def draw(parts, **spin):
    """Points and normals to brightness, nearest point winning, seen straight on."""
    p, n = (turn(np.concatenate([q[k] for q in parts]), **spin) for k in (0, 1))
    xy = np.round(p[:, :2] * N / 2 * .9 + N / 2).astype(int)
    ok = ((xy >= 0) & (xy < N)).all(1)
    p, n, xy = p[ok], n[ok], xy[ok]
    order = np.argsort(p[:, 2])
    lit = np.clip(n @ LIGHT, 0, 1) * .95 + np.clip(n[:, 2], 0, 1) ** 24 * .2 + .05
    img = np.zeros((N, N))
    img[xy[order, 1], xy[order, 0]] = lit[order]
    return img


def ball(c, r, m=420):
    u, v = np.meshgrid(np.linspace(0, 2 * np.pi, m), np.linspace(0, np.pi, m // 2))
    n = np.stack([np.sin(v) * np.cos(u), np.cos(v), np.sin(v) * np.sin(u)], -1).reshape(-1, 3)
    return n * r + np.array(c), n


def tube(path, r, m=60):
    """A round tube along a path of points."""
    path = np.asarray(path, float)
    d = np.gradient(path, axis=0)
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    up = np.where(np.abs(d[:, 2:3]) < .9, [[0, 0, 1.]], [[1., 0, 0]])
    a = np.cross(d, up)
    a /= np.linalg.norm(a, axis=1, keepdims=True)
    b = np.cross(d, a)
    t = np.linspace(0, 2 * np.pi, m)[None, :, None]
    n = (a[:, None] * np.cos(t) + b[:, None] * np.sin(t)).reshape(-1, 3)
    return np.repeat(path, m, 0) + n * r, n


def line(a, b, m=200):
    return np.linspace(a, b, m)


def planet():
    t, r = np.meshgrid(np.linspace(0, 2 * np.pi, 1600), np.concatenate([np.linspace(.76, .86, 24), np.linspace(.9, 1.05, 36)]))
    ring = np.stack([r * np.cos(t), 0 * t, r * np.sin(t)], -1).reshape(-1, 3)
    return draw([ball((0, 0, 0), .56), (ring, np.tile([-.2, -.75, .5], (len(ring), 1)))], x=-.36, z=-.32)


def helix():
    y = np.linspace(-1.02, 1.02, 900)
    a = y * 4.4
    parts = [tube(np.stack([np.cos(a + s) * .42, y, np.sin(a + s) * .42], 1), .105) for s in (0, np.pi)]
    for k in np.linspace(40, 860, 12).astype(int):
        e = np.array([np.cos(a[k]) * .42, y[k], np.sin(a[k]) * .42])
        parts.append(tube(line(e, e * [-1, 1, -1]), .035, 24))
    return draw(parts, z=.3)


def molecule():
    c = np.array([[0, 0, 0], [.62, .36, .3], [-.64, .34, .2], [.02, -.74, .1], [.05, .25, -.75]])
    return draw([ball(c[0], .33)] + [ball(q, .22, 300) for q in c[1:]] + [tube(line(c[0], q), .07, 30) for q in c[1:]], y=.4, x=.2)


def knot():
    t = np.linspace(0, 2 * np.pi, 2200)
    return draw([tube(np.stack([np.sin(t) + 2 * np.sin(2 * t), np.cos(t) - 2 * np.cos(2 * t), -np.sin(3 * t)], 1) * .29, .15, 80)])


def rye():
    im = Image.open('landing/art/rye-right.webp').convert('RGBA')
    im = im.crop(im.getbbox())
    w = im.width
    im = im.crop((int(w * .36), 0, int(w * .86), int(w * .5)))  # the ear with the aqua spur
    a = np.asarray(im.resize((N, N), Image.LANCZOS), float) / 255
    return np.clip(a[..., :3].max(-1) * a[..., 3] * 1.15, 0, 1)


def main(out):
    tile = np.tile(BAYER, (N // 4, N // 4))
    sheet = Image.new('L', (N * 5, N))
    for i, f in enumerate((planet, helix, molecule, knot, rye)):
        dots = (f() > tile).astype('uint8') * 255
        sheet.paste(Image.fromarray(dots), (i * N, 0))
        name = 'Flash' + f.__name__.capitalize()
        d = '%s/%s.imageset' % (out, name)
        os.makedirs(d, exist_ok=True)
        im = Image.new('LA', (N, N), 255)
        im.putalpha(Image.fromarray(dots))
        im.save(d + '/dots.png', optimize=True)
        json.dump({'images': [{'idiom': 'universal', 'filename': 'dots.png'}], 'info': {'author': 'xcode', 'version': 1},
                   'properties': {'template-rendering-intent': 'template'}}, open(d + '/Contents.json', 'w'), indent=2)
    return sheet


if __name__ == '__main__':
    sheet = main(sys.argv[1])
    if sys.argv[2:]:
        sheet.resize((sheet.width * 2, sheet.height * 2), Image.NEAREST).save(sys.argv[2])
