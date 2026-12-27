#!/usr/bin/env python3
"""Paints the seamless grey textures in assets/textures. Everything is computed here, nothing is downloaded.

detail.png: 4 x 4 tiles, order as in MeshKit.Tex. Grey is multiplied with the vertex colour.
ground.png: red = grass, green = dirt, blue = ragged edge between the two.
"""
import os
import numpy as np
from PIL import Image

N = 512
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
Y, X = np.mgrid[0:N, 0:N] / N


def noise(fx, fy=None, seed=0):
    """Seamless smooth noise with about fx by fy blobs per tile, 0..1."""
    fy = fy or fx
    r = np.random.default_rng(seed).standard_normal((N, N))
    k = np.fft.fftfreq(N) * N
    f = np.exp(-(k[None, :] / fx) ** 2 - (k[:, None] / fy) ** 2)
    n = np.fft.ifft2(np.fft.fft2(r) * f).real
    n = (n - n.mean()) / n.std()
    return np.clip(0.5 + n * 0.22, 0, 1)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def cells(points, seed, stretch=(1, 1)):
    """Distance to the nearest and second nearest point, and the nearest one's number. Seamless."""
    p = np.random.default_rng(seed).random((points, 2))
    d1, d2, who = np.full((N, N), 9.0), np.full((N, N), 9.0), np.zeros((N, N), int)
    for i, (px, py) in enumerate(p):
        dx = ((X - px + 0.5) % 1 - 0.5) * stretch[0]
        dy = ((Y - py + 0.5) % 1 - 0.5) * stretch[1]
        d = np.hypot(dx, dy)
        near = d < d1
        d2 = np.where(near, d1, np.minimum(d2, d))
        who = np.where(near, i, who)
        d1 = np.where(near, d, d1)
    return d1, d2, who


def strokes(count, length, width, angle, spread, seed, base=0.5, amp=0.3):
    """Many short painted strokes over each other, like grass or fur. Lighter towards the tip."""
    g = np.random.default_rng(seed)
    img = np.full((N, N), base)
    for _ in range(count):
        x, y = g.random(2) * N
        a = np.radians(angle + g.normal() * spread)
        l = length * g.uniform(0.6, 1.3)
        tone = base + g.uniform(-amp, amp)
        for t in np.linspace(0, 1, int(l) + 1):
            w = width * (1 - t) + 0.6
            cx, cy = x + np.cos(a) * l * t, y - np.sin(a) * l * t
            r = int(w) + 1
            for iy in range(int(cy) - r, int(cy) + r + 1):
                for ix in range(int(cx) - r, int(cx) + r + 1):
                    if (ix - cx) ** 2 + (iy - cy) ** 2 <= w * w:
                        img[iy % N, ix % N] = tone + 0.16 * (t - 0.4)
    return img


def wood():
    """Four boards per tile, grain along x."""
    img = np.zeros((N, N))
    for b in range(4):
        rows = slice(b * N // 4, (b + 1) * N // 4)
        wav = noise(2, 5, 20 + b) * 0.16
        g = 0.5 + 0.5 * np.sin((Y + wav) * 2 * np.pi * 26 + noise(3, 8, 30 + b) * 9)
        t = 0.47 + 0.2 * (g - 0.5) + 0.26 * (noise(5, 90, 40 + b) - 0.5) + [0.05, -0.06, 0.08, -0.03][b]
        img[rows] = t[rows]
    for kx, ky in [(0.22, 0.12), (0.7, 0.64), (0.45, 0.88)]:       # knots
        d = np.hypot((X - kx) * 0.6, Y - ky)
        img = np.where(d < 0.034, 0.3 + 0.12 * np.sin(d * 500), img)
        img = np.where((d >= 0.034) & (d < 0.05), img * 0.8, img)
    edge = np.abs((Y * 4) % 1 - 0.5) * 2
    img *= 1 - 0.55 * step(0.93, 0.985, edge)
    return img + 0.1 * step(0.82, 0.9, edge) * (1 - step(0.9, 0.94, edge))


def plaster():
    img = 0.55 + 0.2 * (noise(5, 5, 1) - 0.5) + 0.16 * (noise(26, 14, 2) - 0.5) + 0.1 * (noise(100, 60, 3) - 0.5)
    d1, d2, _ = cells(7, 5)                                         # a few hair cracks
    crack = (1 - step(0.002, 0.007, d2 - d1 + (noise(30, 30, 6) - 0.5) * 0.03)) * step(0.55, 0.62, noise(4, 4, 8))
    return img - 0.24 * np.clip(crack, 0, 1)


def roof():
    """Rounded tiles, six rows, every other one shifted; v runs down the roof."""
    rows, cols = 6, 6
    v = Y * rows
    r = np.floor(v)
    u = X * cols + (r % 2) * 0.5
    c = np.floor(u) % cols
    fu, fv = u % 1 - 0.5, v % 1
    curve = fv - 0.24 * (1 - (2 * fu) ** 2)                         # bottom edge of each tile is round
    tone = np.random.default_rng(3).random((rows, cols))[r.astype(int) % rows, c.astype(int)]
    img = 0.42 + 0.24 * (tone - 0.5) + 0.22 * fv - 0.25 * np.abs(fu) ** 2 + 0.14 * (noise(40, 20, 9) - 0.5)
    img = np.where(curve + 0.0 < -0.02, img + 0.22, img)            # lip of the tile above
    img *= 1 - 0.6 * np.exp(-((curve - 0.02) / 0.045) ** 2)
    return img * (1 - 0.4 * step(0.45, 0.5, np.abs(fu)))


def stone():
    d1, d2, who = cells(26, 11, (1.0, 1.35))
    tone = np.random.default_rng(12).random(26)[who]
    gap = d2 - d1 + (noise(40, 40, 13) - 0.5) * 0.02
    img = 0.5 + 0.26 * (tone - 0.5) + 0.2 * (noise(24, 24, 14) - 0.5) + 0.12 * step(0.02, 0.08, gap) - 1.0 * d1
    return np.where(gap < 0.014, 0.27, img + 0.06) + 0.05


def brick():
    rows, cols = 8, 4
    v = Y * rows
    r = np.floor(v)
    u = X * cols + (r % 2) * 0.5
    c = np.floor(u) % cols
    tone = np.random.default_rng(4).random((rows, cols))[r.astype(int), c.astype(int)]
    ex, ey = np.minimum(u % 1, 1 - u % 1) * 2, np.minimum(v % 1, 1 - v % 1)
    w = (noise(50, 50, 15) - 0.5) * 0.05
    m = step(0.05, 0.1, np.minimum(ex, ey) + w)
    return 0.8 * (1 - m) + m * (0.45 + 0.3 * (tone - 0.5) + 0.2 * (noise(50, 40, 16) - 0.5))


def cloth():
    """Coarse sackcloth."""
    a, b = np.sin(X * 2 * np.pi * 40), np.sin(Y * 2 * np.pi * 40)
    over = np.sign(np.sin(X * 2 * np.pi * 20 + np.pi / 4) * np.sin(Y * 2 * np.pi * 20 + np.pi / 4))
    weave = np.where(over > 0, 1 - a ** 2 * 0.8, 1 - b ** 2 * 0.8)
    return 0.32 + 0.26 * weave + 0.16 * (noise(4, 60, 17) - 0.5) + 0.16 * (noise(60, 4, 18) - 0.5) + 0.12 * (noise(5, 5, 19) - 0.5)


def leaf():
    g = np.random.default_rng(21)
    img = np.full((N, N), 0.26)
    for i in range(1100):                                            # leaves, dark ones first
        x, y = g.random(2)
        a, s = g.random() * np.pi * 2, g.uniform(0.035, 0.05)
        dx, dy = (X - x + 0.5) % 1 - 0.5, (Y - y + 0.5) % 1 - 0.5
        u, v = (dx * np.cos(a) + dy * np.sin(a)) / s, (-dx * np.sin(a) + dy * np.cos(a)) / (s * 0.5)
        inside = np.abs(v) < (1 - u * u)
        tone = 0.28 + 0.38 * i / 1100 + g.uniform(-0.06, 0.06)
        img = np.where(inside, tone + 0.09 * np.sign(v) * -1 + 0.06 * u, img)
    return img


def water():
    d1, d2, _ = cells(16, 31)
    e = d2 - d1 + (noise(10, 10, 32) - 0.5) * 0.06
    return 0.45 + 0.42 * (1 - step(0.0, 0.05, e)) + 0.16 * (noise(4, 4, 33) - 0.5)


def dirt():
    img = 0.52 + 0.22 * (noise(6, 6, 41) - 0.5) + 0.2 * (noise(40, 24, 42) - 0.5) + 0.12 * (noise(120, 120, 43) - 0.5)
    g = np.random.default_rng(44)
    for _ in range(70):                                             # pebbles with a shadow
        x, y, s = g.random(), g.random(), g.uniform(0.006, 0.017)
        dx, dy = (X - x + 0.5) % 1 - 0.5, (Y - y + 0.5) % 1 - 0.5
        d = np.hypot(dx, dy * 1.4)
        shadow = np.hypot(dx - s * 0.3, (dy - s * 0.5) * 1.4)
        img = np.where(shadow < s, img * 0.75, img)
        img = np.where(d < s, 0.66 + g.uniform(-0.1, 0.12) - dy / s * 0.12, img)
    return img


def damask():
    """Old wallpaper: soft stripes and a flower ornament, every other row shifted."""
    r = np.floor(Y * 3)
    u, v = (X * 3 + (r % 2) * 0.5) % 1 - 0.5, (Y * 3) % 1 - 0.5
    u = np.abs(u)
    a, d = np.arctan2(v, u), np.hypot(u, v)
    flower = 0.17 + 0.075 * np.cos(5 * a) + 0.03 * np.cos(10 * a)
    motif = 1 - step(-0.012, 0.012, d - flower)
    motif -= 0.8 * (1 - step(-0.01, 0.01, np.abs(d - flower * 0.6) - 0.018))
    stem = 1 - step(0.0, 0.014, np.abs(u - 0.05 - 0.13 * np.sin((v + 0.5) * 2 * np.pi) ** 2) - 0.014)
    motif = np.maximum(motif, stem * (np.abs(v) > 0.27))
    leaf_ = 1 - step(0.8, 1.0, np.hypot((u - 0.24) / 0.09, (np.abs(v) - 0.36 + (u - 0.24) * 0.6) / 0.045))
    motif = np.maximum(motif, leaf_)
    stripe = 0.03 * np.sin(X * 2 * np.pi * 48)
    return 0.45 + 0.17 * np.clip(motif, 0, 1) + stripe + 0.12 * (noise(5, 5, 61) - 0.5) + 0.05 * (noise(90, 90, 62) - 0.5)


def dough():
    """Baked crust: brown clouds, pores, flour."""
    img = 0.5 + 0.34 * (noise(5, 4, 63) - 0.5) + 0.12 * (noise(30, 30, 64) - 0.5) + 0.06 * (noise(120, 120, 65) - 0.5)
    d1, _, who = cells(90, 66)
    size = np.random.default_rng(67).uniform(0.004, 0.013, 90)[who]
    img -= 0.16 * (1 - step(0.7, 1.1, d1 / size))
    return img + 0.2 * step(0.68, 0.8, noise(60, 60, 68)) * step(0.5, 0.6, noise(4, 4, 69))


def ceramic():
    """One glazed floor tile with the joint through the middle of the picture."""
    u, v = np.abs(X - 0.5), np.abs(Y - 0.5)
    e = np.minimum(u, v)
    img = 0.52 + 0.16 * (noise(3, 3, 71) - 0.5) + 0.12 * (noise(14, 14, 72) - 0.5) + 0.1 * (1 - X - Y)
    img *= 1 + 0.25 * np.exp(-((e - 0.022) / 0.006) ** 2)
    return np.where(e < 0.014, 0.3 + 0.1 * noise(80, 80, 73), img)


def save(name, img, mode):
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(np.uint8(np.clip(img, 0, 1) * 255 + 0.5), mode).save(os.path.join(OUT, name), optimize=True)


def level(img):
    """Same average for all, so a texture never makes a colour darker."""
    return img - img.mean() + 0.5


if __name__ == "__main__":
    straw = strokes(2600, 46, 1.7, 0, 9, 51)
    fur = strokes(5200, 24, 1.8, 0, 16, 52, amp=0.13)
    tiles = [wood(), plaster(), roof(), stone(), brick(), cloth(), straw, leaf(), fur, water()]
    tiles = [level(t) for t in tiles] + [np.full((N, N), 0.5)] + [level(t) for t in (damask(), dough(), ceramic())] + [np.full((N, N), 0.5)] * 2
    save("detail.png", np.vstack([np.hstack(tiles[i:i + 4]) for i in (0, 4, 8, 12)]), "L")
    grass = level(strokes(7000, 26, 2.2, 90, 24, 53, amp=0.2) * 0.8 + 0.3 * noise(5, 5, 54))
    save("ground.png", np.dstack([grass, level(dirt()), noise(9, 9, 55) * 0.6 + noise(34, 34, 56) * 0.4]), "RGB")
