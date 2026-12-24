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
from meshkit import Shape, blob, cells, fbm, grid, hexrgb, lathe, marks, plate, run, smooth, tube, zone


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
    """A squeeze bottle of school glue flying nozzle first, with GLUE on both broad faces and a drip at the tip."""
    word = {
        "G": [(0.11, 0.15), (0.03, 0.23), (-0.06, 0.21), (-0.12, 0.1), (-0.12, -0.1), (-0.06, -0.21), (0.04, -0.23), (0.12, -0.15), (0.12, -0.01), (0.02, -0.01)],
        "L": [(-0.1, 0.23), (-0.1, -0.23), (0.11, -0.23)],
        "U": [(-0.11, 0.23), (-0.11, -0.1), (-0.05, -0.22), (0.05, -0.22), (0.11, -0.1), (0.11, 0.23)],
        "E": [(0.1, 0.23), (-0.1, 0.23), (-0.1, -0.23), (0.1, -0.23)],
    }
    strokes = []
    for i, c in enumerate("GLUE"):
        x = (i - 1.5) * 0.35
        strokes += [(a[0] + x, a[1], b[0] + x, b[1]) for a, b in zip(word[c], word[c][1:])]
    strokes.append((0.425, 0, 0.6, 0))  # the E's middle bar

    def label(p, n, rgb, rough, metal, h, glow):
        y = p[:, 1] + 0.72
        band = np.abs(y) < 0.52
        trim = band & (np.abs(y) > 0.43)
        rgb = np.where(band[:, None], hexrgb("2467D6"), rgb)
        rgb = np.where(trim[:, None], hexrgb("F27A3E"), rgb)
        ink = marks(p[:, 0] * np.sign(p[:, 2]), y, strokes, 0.052) * (np.abs(p[:, 2]) > 0.3)[:, None]
        return rgb * (1 - ink) + hexrgb("FFFDF4") * ink, np.where(band, 0.42, rough), metal, h, glow

    plastic = zone("FBF8EE", "EFEADB", rough=0.24, rough2=0.3, pattern="soft", scale=2.5, bump=0.002, paint=label)
    glue = zone("FFFEFA", "E4EEF4", rough=0.06, rough2=0.12, pattern="soft", scale=2.5, bump=0.002)
    cap = zone("F5762F", "DE5A1C", rough=0.34, pattern="soft", scale=3, bump=0.002)
    ahead = (-math.pi / 2, 0, 0)

    def oval(a, z):
        # Wide and flat at the body, round by the neck.
        b = 0.66 + 0.34 * smooth(0.0, 0.48, np.float64(z))
        return (np.abs(np.cos(a)) ** 2.5 + np.abs(np.sin(a) / b) ** 2.5) ** (-1 / 2.5)

    side = [(0, -1.5), (0.66, -1.5), (0.78, -1.44), (0.84, -1.3), (0.84, -0.2), (0.82, -0.02), (0.75, 0.16), (0.62, 0.32), (0.47, 0.43), (0.38, 0.5), (0.36, 0.6), (0, 0.6)]
    bottle = Shape().add(*lathe(side, 40, oval), "plastic", rot=ahead)
    ribs = lambda a, z: 1 + (0.07 * (np.arange(len(a)) % 4 < 2) if 0.56 < z < 0.84 else 0)
    nose = Shape().add(*lathe([(0, 0.5), (0.44, 0.5), (0.45, 0.57), (0.45, 0.83), (0.43, 0.9), (0.33, 0.93), (0, 0.93)], 64, ribs), "cap", rot=ahead)
    nose.add(*lathe([(0, 0.9), (0.31, 0.9), (0.27, 1.02), (0.14, 1.56), (0.15, 1.6), (0.15, 1.67), (0.11, 1.7), (0, 1.7)], 24), "cap", rot=ahead)
    # A bead of glue swelling over the nozzle and sagging into a heavy drop, with a few drops thrown clear.
    goo = Shape().add(*blob(0.44, 0.5, 0.46, 1, 18, 12), "glue", at=(0, 1.76, 0))
    t = np.linspace(0, 1, 16)
    path = np.column_stack([0 * t, 1.84 - 0.22 * t**2, -0.02 - 0.88 * t])
    bead = np.interp(t, [0, 0.2, 0.35, 0.5, 0.62, 0.75, 0.86, 0.94, 1], [0.2, 0.2, 0.14, 0.095, 0.1, 0.15, 0.165, 0.12, 0.03])
    goo.add(*tube(path, bead, 14), "glue")
    for x, y, z, r in ((0.36, 1.66, 0.2, 0.17), (-0.34, 1.86, 0.12, 0.13), (-0.42, 1.5, -0.24, 0.1)):
        goo.add(*blob(r, r * 1.3, r, 1, 12, 8), "glue", at=(x, y, z))
    return [
        dict(name="GlueBolt_Bottle", shape=bottle, zones=dict(plastic=plastic), res=512, tris=2000),
        dict(name="GlueBolt_Cap", shape=nose, zones=dict(cap=cap), res=128, tris=2000),
        dict(name="GlueBolt_Goo", shape=goo, zones=dict(glue=glue), res=128, tris=1500, ao=0),
    ]


# A lightning bolt with two kinks, heavy at the tail and point toward +Y, counterclockwise. It is balanced on the Y axis,
# which it spins round in flight.
BOLT = np.array([(-0.74, -1.7), (0.16, -1.7), (0.84, -0.5), (0.36, -0.42), (0.86, 0.6), (0.38, 0.68), (0, 2.25), (-0.56, 0.48), (-0.14, 0.4), (-0.84, -0.66), (-0.36, -0.74)])
# Its flat faces, cut by hand because the outline is not star shaped.
BOLT_CAP = ((0, 1, 10), (1, 2, 10), (2, 3, 10), (3, 9, 10), (3, 8, 9), (3, 4, 8), (4, 5, 8), (5, 7, 8), (5, 6, 7))


def inset(o, d):
    """Move every edge of a counterclockwise outline inward by d."""
    e = np.roll(o, -1, 0) - o
    n = np.column_stack([-e[:, 1], e[:, 0]]) / np.linalg.norm(e, axis=1, keepdims=True)
    before = np.roll(n, 1, 0)
    return o + d * (n + before) / (1 + (n * before).sum(1, keepdims=True))


def lightning():
    """A solid bolt, thinning to both points: vertices, faces, and a zone per face (edge, face, core)."""
    # Half the profile: a chamfered edge, a flat border, then a raised core.
    half = [(0, 0.15, "edge"), (0.08, 0.26, "face"), (0.17, 0.26, "face"), (0.2, 0.33, "core")]
    n = len(BOLT)
    layers = [(d, -h) for d, h, _ in half[::-1]] + [(d, h) for d, h, _ in half]
    zones = [z for _, _, z in half[:-1]]
    zones = zones[::-1] + ["edge"] + zones
    v = np.vstack([np.column_stack([inset(BOLT, d), np.full(n, z)]) for d, z in layers])
    v[:, 2] *= 1 - 0.8 * np.clip((v[:, 1] - 0.6) / 1.65, 0, 1)
    f, z = [], []
    for r, name in enumerate(zones):
        f += [(r * n + a, r * n + (a + 1) % n, (r + 1) * n + (a + 1) % n, (r + 1) * n + a) for a in range(n)]
        z += [name] * n
    top = (len(layers) - 1) * n
    for t in BOLT_CAP:
        f += [tuple(top + k for k in t), t[::-1]]
        z += ["core"] * 2
    return v, f, z


def shocked_bolt():
    """One big lightning bolt. WrathMode spins it round its flight line, and Vfx adds the sparks."""

    def heat(p, n, rgb, rough, metal, h, glow):
        # Hotter toward the point.
        k = 0.75 * smooth(-0.6, 2.1, p[:, 1])[:, None]
        return rgb * (1 - k) + hexrgb("FFFDE8") * k, rough, metal, h, glow

    core = zone("FFE23A", "FFD61F", rough=0.3, pattern="soft", scale=1.5, bump=0, glow=0.5, paint=heat)
    face = zone("FFC52B", "FFB81C", rough=0.3, pattern="soft", scale=1.5, bump=0, glow=0.2)
    edge = zone("FFA624", "F79516", rough=0.35, pattern="soft", scale=1.5, bump=0, glow=0.08)
    v, f, z = lightning()
    bolt = Shape().add(v, f, "edge", rot=(0, math.radians(50), 0))
    bolt.z = z
    return [dict(name="ShockedBolt_Core", shape=bolt, zones=dict(core=core, face=face, edge=edge), res=256, tris=1000)]


def main():
    models = {"Apple": apple(), "OilBolt": oil_bolt(), "GlueBolt": glue_bolt(), "ShockedBolt": shocked_bolt()}
    run("modes", models, {"modes": [("Apple_Body", "Apple_Stem", "Apple_Leaf"), ("Apple_BodyArmed", "Apple_Stem", "Apple_Leaf"), "OilBolt", "GlueBolt", "ShockedBolt"]}, cell=4.2)


if __name__ == "__main__":
    main()
