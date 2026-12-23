"""Optional stage dressing: ARENA table, drape and candelabra, and a sconce for the lobby portals.

Each one is sized to stand in for the parts ArenaStage and Stage already place, and is decor only. The ARENA
candles stay Roblox parts, so the candelabra is just the gilded stand under them. No clock motifs.

Usage: blender --background --python tools/build_props.py [-- --no-preview]     or     python -I tools/build_props.py
Writes assets/source/props/*.fbx, textures/, manifest.json and docs/m4b/models/props-*.jpg.
"""

import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from meshkit import Shape, blob, fbm, grid, hexrgb, lathe, ring, run, smooth, tube, zone

# Theme.luau stages.Arena and lobby
GOLD, DRAPE, CLOTH, TABLE, IRON, EMBER = "C9A24A", "6E0A1E", "EFE8DA", "2A1810", "1A1418", "FF6A1F"
gilt = lambda: zone(GOLD, "8E6A24", rough=0.26, rough2=0.44, metal=1, pattern="hammered", scale=2.5, bump=0.015)


def sheet(cols, rows, front, thick):
    """A closed slab whose front surface is front(u, v) -> (x, y, z), u and v in 0-1; the back is `thick` behind."""
    u, v = np.meshgrid(np.linspace(0, 1, cols), np.linspace(0, 1, rows))
    f = np.stack(front(u, v), 2)
    b = f - (0, thick, 0)
    n = cols * rows
    at = lambda r, c: r * cols + c
    faces = []
    for r in range(rows - 1):
        for c in range(cols - 1):
            q = (at(r, c), at(r, c + 1), at(r + 1, c + 1), at(r + 1, c))
            faces += [q, tuple(n + i for i in q[::-1])]
    edge = [at(0, c) for c in range(cols)] + [at(r, cols - 1) for r in range(1, rows)]
    edge += [at(rows - 1, c) for c in range(cols - 2, -1, -1)] + [at(r, 0) for r in range(rows - 2, 0, -1)]
    faces += [(edge[i], edge[i] + n, edge[(i + 1) % len(edge)] + n, edge[(i + 1) % len(edge)]) for i in range(len(edge))]
    return np.vstack([f.reshape(-1, 3), b.reshape(-1, 3)]), faces


def table():
    """22.6 x 3 x 5.6 studs, standing on z = 0."""
    a = np.arange(96) / 96 * math.tau
    e = lambda x, k: np.sign(x) * np.abs(x) ** k
    # The cloth: a rounded-box outline whose skirt ripples more the lower it hangs.
    rings = []
    for z, grow, wave in ((0.35, 0.28, 0.2), (1.0, 0.2, 0.15), (1.8, 0.1, 0.08), (2.5, 0.0, 0.02), (2.8, -0.04, 0.0), (2.88, -0.16, 0.0)):
        w = wave * np.sin(26 * a + 0.8 * np.sin(3 * a))
        rings.append(np.stack([(11.0 + grow + w) * e(np.cos(a), 0.16), (2.5 + grow + w) * e(np.sin(a), 0.16), np.full(96, z)], 1))
    cloth = Shape().add(*grid(np.array(rings)), "cloth")

    def trim(p, n, rgb, rough, metal, h, glow):
        hem = smooth(0.75, 0.7, p[:, 2]) * smooth(0.5, 0.55, p[:, 2])
        weave = np.sin(p[:, 0] * 40) * np.sin((p[:, 1] + p[:, 2]) * 40)
        g = hem[:, None]
        return rgb * (1 - g) + hexrgb(GOLD) * g, rough - 0.3 * hem, metal + 0.8 * hem, h + weave * 0.004, glow

    runner = Shape().add(*blob(20.6, 1.7, 0.1, 0.1, 32, 6), "runner", at=(0, 0, 2.93))

    def damask(p, n, rgb, rough, metal, h, glow):
        x, y = (p[:, 0] / 1.7) % 1 - 0.5, p[:, 1] / 1.7
        d = np.hypot(x, y)
        t = np.arctan2(y, x)
        motif = smooth(0.03, 0.0, np.abs(d - 0.26 - 0.07 * np.cos(4 * t))) + smooth(0.03, 0.0, np.abs(d - 0.12))
        edge = smooth(0.7, 0.74, np.abs(p[:, 1])) + smooth(10.0, 10.05, np.abs(p[:, 0]))
        g = np.clip(motif + edge, 0, 1)[:, None]
        return rgb * (1 - g) + hexrgb(GOLD) * g, rough - 0.35 * g[:, 0], metal + 0.8 * g[:, 0], h, glow

    legs = Shape()
    for x in (-9.6, -3.2, 3.2, 9.6):
        for y in (-1.8, 1.8):
            legs.add(*lathe([(0, 0), (0.34, 0), (0.4, 0.1), (0.26, 0.3), (0.2, 0.7), (0.34, 1.2), (0.3, 1.8), (0.36, 2.4), (0, 2.5)], 12), "wood", at=(x, y, 0))
    return [
        dict(name="BanquetTable_Cloth", shape=cloth, zones=dict(cloth=zone(CLOTH, "CFC4AE", rough=0.92, pattern="felt", scale=1.2, bump=0.006, paint=trim)), res=512, tris=6000),
        dict(name="BanquetTable_Runner", shape=runner, zones=dict(runner=zone(DRAPE, "4A0614", rough=0.85, pattern="felt", scale=2, bump=0.004, paint=damask)), res=512, tris=1000),
        dict(name="BanquetTable_Legs", shape=legs, zones=dict(wood=zone(TABLE, "180D08", rough=0.45, pattern="wood", scale=1.5, bump=0.01)), res=256, tris=4000),
    ]


def drape():
    """26 x 34 studs, hanging from z = 34, gathered by a tie a third of the way up on each side."""

    def half(side):
        def front(u, v):
            z = 34 * v
            tie = np.exp(-(((v - 0.34) / 0.13) ** 2))
            low = smooth(0.34, 0.0, v)
            inner = 0.2 + 9.2 * tie + 5.0 * low * (1 - tie) + 0.4 * (1 - v)
            x = inner + (13 - inner) * u
            depth = (0.5 + 0.5 * tie) * np.sin(u * math.tau * 6.5 + 1.2 * np.sin(v * 3)) * (0.45 + 0.3 * (1 - v))
            return side * x, depth, z

        return front

    s = Shape()
    for side in (-1, 1):
        s.add(*sheet(53, 19, half(side), 0.18), "velvet")
    # Swag across the top, in three scallops.
    def swag(u, v):
        sag = np.abs(np.sin(u * math.pi * 3))
        return 26 * u - 13, 0.9 + 0.35 * np.sin(v * 14 + sag * 2) * (0.3 + sag), 34 - (1 - v) * (3 + 3.2 * sag)

    s.add(*sheet(49, 9, swag, 0.18), "swag")

    def trim(p, n, rgb, rough, metal, h, glow):
        # Shade the valleys between pleats; a bake cannot, because front and back share UVs.
        deep = smooth(0.35, -0.45, p[:, 1])[:, None]
        rgb = rgb * (1 - 0.6 * deep) * (1 + 0.4 * smooth(0.3, 1.0, np.abs(n[:, 0]))[:, None])
        return fringe(rgb, rough, metal, h, glow, smooth(0.9, 0.75, p[:, 2]))

    def swag_trim(p, n, rgb, rough, metal, h, glow):
        sag = np.abs(np.sin((p[:, 0] / 26 + 0.5) * math.pi * 3))
        rgb = rgb * (1 - 0.45 * smooth(1.0, 0.5, p[:, 1])[:, None])
        return fringe(rgb, rough, metal, h, glow, smooth(0.65, 0.55, p[:, 2] - (31 - 3.2 * sag)))

    def fringe(rgb, rough, metal, h, glow, hem):
        g = hem[:, None]
        return rgb * (1 - g) + hexrgb(GOLD) * g, rough - 0.3 * hem, metal + 0.7 * hem, h, glow

    def flat(p, z):
        """Seen from the front, the swag on its own strip above the curtains. Pleats keep an even texel size."""
        return np.column_stack([p[:, 0] + 13.5, p[:, 2] + (0.5 if z == "velvet" else 7.5)]) / 42

    velvet = lambda paint: zone("8A1028", DRAPE, rough=0.82, pattern="felt", scale=0.8, bump=0.01, paint=paint)
    ties = Shape()
    for side in (-1, 1):
        t = np.linspace(-0.2, math.pi + 0.2, 13)
        ties.add(*tube([(side * (11.2 + 2.1 * math.cos(q)), 0.2 + 1.25 * math.sin(q), 11.4 + 0.5 * math.cos(q) * side) for q in t], 0.28, 8), "gilt")
        ties.add(*lathe([(0, -2.2), (0.42, -2.2), (0.36, -1.0), (0.22, -0.8), (0.34, -0.5), (0.2, -0.2), (0, 0)], 14), "gilt", at=(side * 10.4, 1.35, 11.0))
    return [
        dict(name="ArenaDrape_Velvet", shape=s, zones=dict(velvet=velvet(trim), swag=velvet(swag_trim)), res=1024, tris=12000, ao=0, uvmap=flat),
        dict(name="ArenaDrape_Ties", shape=ties, zones=dict(gilt=gilt()), res=256, tris=2000),
    ]


def candelabra():
    """Stand for the three 0.8 stud candle parts at x = -2, 0 and 2, on z = 0."""
    s = Shape()
    s.add(*lathe([(0, 0), (1.0, 0), (1.05, 0.1), (0.8, 0.22), (0.72, 0.3), (0.72, 0.52), (0, 0.52)], 28), "gilt")
    for x in (-2, 2):
        s.add(*lathe([(0, 0), (0.7, 0), (0.75, 0.08), (0.6, 0.18), (0.68, 0.32), (0.72, 0.42), (0, 0.42)], 24), "gilt", at=(x, 0, 0))
        s.add(*tube([(x * 0.3, 0, 0.3), (x * 0.45, 0, 0.62), (x * 0.65, 0, 0.62), (x * 0.8, 0, 0.3)], 0.13, 10), "gilt")
        s.add(*blob(0.3, 0.3, 0.3, 1, 12, 8), "gilt", at=(x * 0.55, 0, 0.7))
    for x, r in ((-2, 0.68), (0, 0.72), (2, 0.68)):
        s.add(*ring(r, 0.07, 24, 6), "gilt", at=(x, 0, 0.42 if x else 0.52))
        for i in range(8):
            a = math.tau * i / 8
            s.add(*blob(0.16, 0.16, 0.2, 1, 8, 6), "gilt", at=(x + r * math.cos(a), r * math.sin(a), 0.5 if x else 0.6))
    return [dict(name="ArenaCandelabra", shape=s, zones=dict(gilt=gilt()), res=256, tris=5000)]


def sconce():
    """A wrought-iron ember bowl on a bracket; the wall plate is at y = 0 and the bowl hangs toward +Y."""
    s = Shape()
    s.add(*blob(1.0, 0.24, 2.4, 0.4, 20, 10), "iron")
    s.add(*tube([(0, 0.1, -0.8), (0, 0.7, -0.95), (0, 1.25, -0.55), (0, 1.3, -0.1)], 0.13, 10), "iron")
    s.add(*tube([(0, 0.1, 0.7), (0, 0.45, 0.75), (0, 0.62, 0.5), (0, 0.48, 0.32), (0, 0.36, 0.45)], 0.08, 8), "iron")
    s.add(*lathe([(0, -0.15), (0.25, -0.13), (0.6, 0.1), (0.85, 0.5), (0.9, 0.62), (0.8, 0.62), (0.7, 0.42), (0, 0.4)], 24), "iron", at=(0, 1.3, 0))
    s.add(*ring(0.87, 0.07, 28, 8), "gilt", at=(0, 1.3, 0.62))
    for i in range(6):
        a = math.tau * i / 6
        s.add(*tube([(0.85 * math.cos(a), 1.3 + 0.85 * math.sin(a), 0.6), (1.02 * math.cos(a), 1.3 + 1.02 * math.sin(a), 0.95), (0.88 * math.cos(a), 1.3 + 0.88 * math.sin(a), 1.25)], [0.08, 0.06, 0.02], 8), "gilt")

    def coals(p, n, rgb, rough, metal, h, glow):
        k = smooth(0.4, 0.62, fbm(p * 5, 3, 6))
        return rgb * (1 - k[:, None]) + hexrgb("2A1410") * k[:, None], rough, metal, h, 1 - k

    e = Shape()
    rng = np.random.default_rng(3)
    for i in range(14):
        a, r = i * 2.4, 0.16 * math.sqrt(i)
        e.add(*blob(0.34, 0.3, 0.26, 0.7, 10, 6), "ember", at=(r * math.cos(a), 1.3 + r * math.sin(a), 0.48 + 0.1 * rng.random()), rot=(0, 0, a))
    return [
        dict(name="PortalSconce_Iron", shape=s, zones=dict(iron=zone(IRON, "2E2528", rough=0.5, metal=0.85, pattern="hammered", scale=5, bump=0.012), gilt=gilt()), res=256, tris=4000),
        dict(name="PortalSconce_Embers", shape=e, zones=dict(ember=zone(EMBER, "D9400C", rough=0.8, pattern="soft", scale=5, bump=0.01, glow=1.0, paint=coals)), res=128, tris=2000),
    ]


def main():
    run(
        "props",
        {"BanquetTable": table(), "ArenaDrape": drape(), "ArenaCandelabra": candelabra(), "PortalSconce": sconce()},
        {"props-large": ["BanquetTable", "ArenaDrape"], "props-small": ["ArenaCandelabra", "PortalSconce"]},
        cell={"props-large": 28, "props-small": 5.8},
        height={"props-large": 36, "props-small": 3.6},
    )


if __name__ == "__main__":
    main()
