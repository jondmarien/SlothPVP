"""Mode props: the Greed apple (falling and armed) and Wrath's Oil, Glue and Shocked bolts.

Unlike worn items these keep one mesh object per material zone, so each part can be tinted, hidden or lit on its
own in Studio. Everything is centred on the origin and faces Blender +Y (Roblox -Z): bolts fly toward -Z.

The apple has two skins on the same outline. Apple_Body is the falling apple: waxy crimson. Apple_BodyArmed is
the one you can pick up: gold leaf split by glowing cracks. GreedMode shows one or the other, because scripts
cannot change a SurfaceAppearance's maps at runtime.

Usage: blender --background --python tools/build_modes.py [-- --no-preview]     or     python -I tools/build_modes.py
Writes assets/source/modes/*.fbx, textures/, manifest.json and docs/m4b/models/modes.jpg.
"""

import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from meshkit import Shape, blob, cells, fbm, grid, hexrgb, lathe, plate, run, smooth, tube, zone


def apple_skin():
    """2.25 studs wide and 2.05 tall, the size of the part it replaces, with a dimple and five soft lobes."""
    prof = [(0, -0.8), (0.16, -0.86), (0.36, -0.93), (0.58, -0.86), (0.8, -0.62), (0.97, -0.28), (1.07, 0.1), (1.08, 0.42)]
    prof += [(0.98, 0.72), (0.78, 0.93), (0.52, 0.98), (0.3, 0.88), (0.13, 0.7), (0, 0.62)]
    # Smooth the profile so the silhouette stays round on a phone at 40 studs.
    p = np.array(prof)
    t = np.linspace(0, len(p) - 1, 27)
    i = np.clip(np.floor(t).astype(int), 0, len(p) - 2)
    f = (t - i)[:, None]
    at = lambda k: p[np.clip(k, 0, len(p) - 1)]
    c = 0.5 * (2 * at(i) + f * (at(i + 1) - at(i - 1)) + f**2 * (2 * at(i - 1) - 5 * at(i) + 4 * at(i + 1) - at(i + 2)) + f**3 * (3 * at(i) - at(i - 1) - 3 * at(i + 1) + at(i + 2)))
    c[0], c[-1] = p[0], p[-1]
    c[1:-1, 0] = np.maximum(c[1:-1, 0], 0.03)
    lobes = lambda a, z: 1 + 0.035 * np.cos(5 * a) * (0.35 + abs(z))
    return lathe([tuple(q) for q in c], 40, lobes)


def apple():
    def wax(p, n, rgb, rough, metal, h, glow):
        # Pale speckles, a yellow-green blush in the dimples, darker toward the base.
        a = np.arctan2(p[:, 1], p[:, 0])
        streak = fbm(np.stack([np.cos(a) * 5, np.sin(a) * 5, p[:, 2] * 0.7], 1), 4, 3)
        rgb = rgb * (0.82 + 0.36 * streak[:, None])
        d, _ = cells(p * 6, 5)
        rgb = np.where((d < 0.13)[:, None], rgb * 0.6 + hexrgb("FFD9A0") * 0.4, rgb)
        r = np.hypot(p[:, 0], p[:, 1])
        blush = smooth(0.62, 0.2, r)[:, None] * smooth(0.3, 0.7, streak)[:, None]
        return rgb * (1 - blush) + hexrgb("C9B24A") * blush, rough, metal, h, glow

    def leaf(p, n, rgb, rough, metal, h, glow):
        # A pale midrib with side veins, in the leaf's own frame.
        q = (p - (0.12, 0, 1.12)) @ np.array([[math.cos(0.5), 0, -math.sin(0.5)], [0, 1, 0], [math.sin(0.5), 0, math.cos(0.5)]]).T
        rib = smooth(0.035, 0.012, np.abs(q[:, 1]))
        side = smooth(0.12, 0.04, np.abs((q[:, 0] * 6 - np.abs(q[:, 1]) * 5) % 1 - 0.5)) * 0.5
        vein = np.maximum(rib, side)
        return rgb * (1 - 0.45 * vein[:, None]) + hexrgb("D6E88F") * 0.45 * vein[:, None], rough, metal, h - vein * 0.01, glow

    def molten(p, n, rgb, rough, metal, h, glow):
        d1, d2 = cells(p * 1.7 + (fbm(p * 3, 3, 9)[:, None] - 0.5) * 0.7, 21)
        crack = smooth(0.075, 0.02, d2 - d1)
        rgb = rgb * (1 - crack[:, None]) + hexrgb("FFB43A") * crack[:, None]
        return rgb, rough * (1 - crack) + 0.5 * crack, metal * (1 - crack), h - crack * 0.05, crack

    body = zone("C4182B", "8E0E22", rough=0.3, rough2=0.42, pattern="soft", scale=1.6, bump=0.004, paint=wax)
    armed = zone("E3AE3C", "B47A22", rough=0.22, rough2=0.4, metal=1, pattern="hammered", scale=5, bump=0.012, paint=molten)
    stem = Shape().add(*tube([(0, 0, 0.58), (0.01, 0, 0.85), (0.05, 0.01, 1.08), (0.14, 0.02, 1.3)], [0.075, 0.06, 0.06, 0.09], 10), "stem")
    t = np.linspace(0, 1, 12)
    half = 0.24 * np.sin(math.pi * t**0.8)
    line = np.column_stack([t * 0.92, half])
    outline = np.vstack([line[:-1], np.column_stack([t[::-1] * 0.92, -half[::-1]])[:-1]])

    def curl(p):
        q = p.copy()
        q[:, 2] += 0.55 * p[:, 1] ** 2 - 0.28 * (p[:, 0] - 0.35) ** 2
        c, s_ = math.cos(0.5), math.sin(0.5)
        return np.column_stack([q[:, 0] * c - q[:, 2] * s_ + 0.09, q[:, 1], q[:, 0] * s_ + q[:, 2] * c + 1.06])

    leaf_shape = Shape().add(*plate(outline, 0.06, 0.012), "leaf", warp=curl)
    return [
        dict(name="Apple_Body", shape=Shape().add(*apple_skin(), "wax"), zones=dict(wax=body), res=512, tris=4000),
        dict(name="Apple_BodyArmed", shape=Shape().add(*apple_skin(), "gold"), zones=dict(gold=armed), res=512, tris=4000),
        dict(name="Apple_Stem", shape=stem, zones=dict(stem=zone("5B3A20", "38230F", rough=0.8, pattern="wood", scale=3, bump=0.008)), res=128, tris=1000),
        dict(name="Apple_Leaf", shape=leaf_shape, zones=dict(leaf=zone("5E9E3A", "3B7229", rough=0.5, pattern="soft", scale=4, bump=0.004, paint=leaf)), res=256, tris=1000),
    ]


def teardrop(length, r, seg=24, rows=14, lump=0.0, f=3):
    """Round nose at +Y, tail trailing to -Y."""
    prof = []
    for q in np.linspace(0, math.pi, rows):
        y = math.cos(q)
        prof.append((r * math.sin(q) * (0.5 + 0.5 * y) ** 0.55 * 1.25 if 0 < q < math.pi - 1e-6 else 0, -(y * 0.5 + 0.5) * length + length * 0.62))
    v, faces = lathe(prof, seg, (lambda a, z: 1 + lump * np.sin(f * a + z * 5)) if lump else None)
    return np.column_stack([v[:, 0], -v[:, 2], v[:, 1]]), faces  # spin axis Z -> -Y


def oil_bolt():
    def film(p, n, rgb, rough, metal, h, glow):
        # Thin-film rainbow, strongest at grazing angles: it keeps black oil readable against a dark floor.
        k = fbm(p * 1.5, 3, 4) * 2.4 + p[:, 2] * 0.5
        hue = 0.5 + 0.5 * np.cos(math.tau * (k[:, None] + (0.0, 0.33, 0.67)))
        m = 0.42 * smooth(0.35, 0.75, fbm(p * 2.2, 3, 8))[:, None]
        return rgb * (1 - m) + hue * (0.75, 0.5, 0.95) * m, rough, metal, h, glow

    oil = zone("1B1622", "0C0A12", rough=0.06, rough2=0.14, metal=0.35, pattern="soft", scale=2, bump=0.004, paint=film)
    body = Shape().add(*teardrop(2.7, 0.86, lump=0.05), "oil")
    drips = Shape()
    for x, y, z, r in ((0.55, -0.75, 0.35, 0.3), (-0.5, -0.95, -0.2, 0.26), (0.15, -1.25, -0.5, 0.2), (-0.2, -1.35, 0.45, 0.17), (0.35, -1.6, -0.05, 0.13)):
        drips.add(*blob(r, r * 1.6, r, 1, 12, 8), "oil", at=(x, y, z))
    return [
        dict(name="OilBolt_Body", shape=body, zones=dict(oil=oil), res=256, tris=2000),
        dict(name="OilBolt_Drips", shape=drips, zones=dict(oil=oil), res=128, tris=1500),
    ]


def glue_bolt():
    """A school glue bottle flying nozzle first, squeezed hard enough to trail glue."""

    def label(p, n, rgb, rough, metal, h, glow):
        band = np.abs(p[:, 1] + 0.32) < 0.4
        edge = np.abs(np.abs(p[:, 1] + 0.32) - 0.4) < 0.035
        a = np.arctan2(p[:, 2], p[:, 0])
        # A white drop on each side of the label.
        q = np.minimum(np.abs(a - math.pi / 2), np.abs(a + math.pi / 2)) * 0.68
        y = p[:, 1] + 0.36
        drop = np.hypot(q, y) < np.where(y > 0, 0.2 * np.clip(1 - y / 0.34, 0, 1) ** 0.6 + 0.001, 0.2)
        rgb = np.where(band[:, None], hexrgb("2F6FD0"), rgb)
        rgb = np.where((edge | (band & drop))[:, None], hexrgb("FFF6DF"), rgb)
        return rgb, np.where(band, 0.5, rough), metal, h, glow

    plastic = zone("F7F3E4", "E9E3D0", rough=0.24, rough2=0.32, pattern="soft", scale=2.5, bump=0.002, paint=label)
    glue = zone("FFFDF4", "E6E0CE", rough=0.1, rough2=0.18, pattern="soft", scale=2.5, bump=0.004)
    cap = zone("F27A3E", "D0541E", rough=0.35, pattern="soft", scale=3, bump=0.002)
    ahead = (-math.pi / 2, 0, 0)
    bottle = Shape().add(*lathe([(0, -1.05), (0.5, -1.05), (0.62, -0.96), (0.66, -0.8), (0.66, 0.2), (0.6, 0.42), (0.42, 0.58), (0.34, 0.62), (0, 0.62)], 28), "plastic", rot=ahead)
    ribs = lambda a, z: 1 + 0.05 * (np.sin(14 * a) > 0) * (z < 0.86)
    nose = Shape().add(*lathe([(0, 0.6), (0.4, 0.6), (0.42, 0.66), (0.4, 0.84), (0.3, 0.92), (0.13, 1.42), (0.09, 1.46), (0, 1.46)], 28, ribs), "cap", rot=ahead)
    goo = Shape()
    goo.add(*blob(0.42, 0.3, 0.42, 1, 14, 8), "glue", at=(0, 1.42, 0))
    for a, k in ((0.5, 1.0), (2.4, 0.75), (4.3, 0.9)):
        c, s = math.cos(a), math.sin(a)
        path = [(c * d, y, s * d) for d, y in ((0.12, 1.3), (0.36, 0.95), (0.62, 0.45), (0.76, -0.3 * k), (0.74, -0.95 * k), (0.62, -1.5 * k))]
        goo.add(*tube(path, [0.13, 0.15, 0.14, 0.11, 0.07, 0.04], 10), "glue")
        goo.add(*blob(0.19, 0.3, 0.19, 1, 10, 8), "glue", at=path[-1])
    return [
        dict(name="GlueBolt_Bottle", shape=bottle, zones=dict(plastic=plastic), res=256, tris=2000),
        dict(name="GlueBolt_Cap", shape=nose, zones=dict(cap=cap), res=128, tris=1000),
        dict(name="GlueBolt_Goo", shape=goo, zones=dict(glue=glue), res=128, tris=1500),
    ]


def shocked_bolt():
    def charge(p, n, rgb, rough, metal, h, glow):
        d1, d2 = cells(p * 2.2, 33)
        vein = smooth(0.12, 0.02, d2 - d1)
        return rgb * (1 - vein[:, None]) + hexrgb("FFFBE0") * vein[:, None], rough, metal, h, np.clip(0.25 + vein, 0, 1)

    core = zone("FFC928", "E8871A", rough=0.35, pattern="soft", scale=3, bump=0.004, glow=0.3, paint=charge)
    arc = zone("FFDC41", "FFC21F", rough=0.4, pattern="soft", scale=2, bump=0.001, glow=0.3)
    body = Shape().add(*blob(0.95, 0.95, 0.95, 1, 24, 14), "core")
    bolts = Shape()
    # Three lightning bolts streaming back round the core: flat zigzags with depth, clear from any side.
    zig = np.array([(-0.12, 1.0), (0.24, 1.0), (0.12, 0.28), (0.34, 0.28), (-0.2, -1.25), (-0.02, -0.1), (-0.26, -0.1)])
    for a in range(3):
        t = a * math.tau / 3 + math.pi / 2
        v, f = zigzag(zig, 0.17)
        c, s = math.cos(t), math.sin(t)
        # Stand each bolt off the core, its flat face turned outward.
        out, side = v[:, 2] + 0.66 - 0.12 * v[:, 1], v[:, 0] * 1.35
        bolts.add(np.column_stack([out * c - side * s, v[:, 1] - 0.1, out * s + side * c]), f, "arc")
    return [
        dict(name="ShockedBolt_Core", shape=body, zones=dict(core=core), res=256, tris=2000),
        dict(name="ShockedBolt_Arcs", shape=bolts, zones=dict(arc=arc), res=128, tris=1000),
    ]


def zigzag(o, depth):
    """The bolt outline is not star shaped, so its caps are cut by hand into two arms and a bridge."""
    n = len(o)
    v = np.vstack([np.column_stack([o, np.full(n, -depth / 2)]), np.column_stack([o, np.full(n, depth / 2)])])
    f = [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    for tri in ((0, 6, 1), (1, 6, 2), (2, 6, 5), (2, 5, 3), (3, 5, 4)):
        f.append(tri)
        f.append(tuple(i + n for i in tri[::-1]))
    return v, f


def main():
    models = {"Apple": apple(), "OilBolt": oil_bolt(), "GlueBolt": glue_bolt(), "ShockedBolt": shocked_bolt()}
    run("modes", models, {"modes": [("Apple_Body", "Apple_Stem", "Apple_Leaf"), ("Apple_BodyArmed", "Apple_Stem", "Apple_Leaf"), "OilBolt", "GlueBolt", "ShockedBolt"]}, cell=3.6)


if __name__ == "__main__":
    main()
