"""The grandfather clock that opens every round: a horned longcase clock with a blood-moon eye over the dial.

Five meshes, so the game can move them: the case, the dial, both hands and the pendulum. The model's origin is the centre
of the dial, which the hands turn about. The pendulum's pivot and the framing are in src/shared/Config/Clock.luau.

Usage: blender --background --python tools/build_clock.py [-- --no-preview]     or     python -I tools/build_clock.py
Writes assets/source/clock/*.fbx, textures/, manifest.json and docs/m4b/models/clock.jpg.
"""

import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from meshkit import Shape, blob, fbm, grid, hexrgb, lathe, marks, plate, ring, run, smooth, star, tube, zone

DIAL = 4.6  # height of the dial's centre above the floor
R = 1.04  # dial radius: big for a real clock, so the hour still reads on a phone
ARCH = 5.93  # centre of the half moon over the hood
FRONT = 0.62  # the hood's front face; +Y is forward
PIVOT = (0, 0.2, 3.22)  # where the pendulum hangs from, before the origin moves to the dial
FACE = (math.pi / 2, 0, 0)  # turns something drawn in XY (thickness along Z) to stand up and face forward
gilt = lambda: zone("FFCB5C", "D0983A", rough=0.24, rough2=0.38, metal=0.85, pattern="hammered", scale=7, bump=0.006)


def block(w, d, layers, corner=0.05):
    """A box with cut corners whose outline steps in or out with height: layers of (outset, z)."""
    rings = []
    for o, z in layers:
        x, y, c = w / 2 + o, d / 2 + o, corner
        rings.append([(x, -y + c, z), (x, y - c, z), (x - c, y, z), (-x + c, y, z), (-x, y - c, z), (-x, -y + c, z), (-x + c, -y, z), (x - c, -y, z)])
    return grid(np.array(rings, float))


def box(w, d, lo, hi, b=0.03):
    return block(w, d, [(-b, lo), (0, lo + b), (0, hi - b), (-b, hi)], b * 0.6)


def moulding(w, d, z, h, out):
    """A classical cornice: fillet, cove, bead."""
    t = [(0, 0), (0.25, 0.12), (0.35, 0.3), (0.75, 0.52), (1, 0.62), (1, 0.86), (0.85, 1)]
    return block(w, d, [(out * a, z + h * k) for a, k in t])


def lunette(r, z0, n=28):
    """A half disc standing on a short straight side."""
    a = np.linspace(0, math.pi, n)
    return np.vstack([[(r, z0)], np.column_stack([np.cos(a) * r, np.sin(a) * r]), [(-r, z0)]])


def case():
    s = Shape()
    # Plinth on four gold paws.
    for x in (-1, 1):
        for y in (-1, 1):
            s.add(*blob(0.42, 0.42, 0.3, 0.8, 14, 8), "gilt", at=(x * 0.93, y * 0.42, 0.14))
    s.add(*block(2.3, 1.2, [(0.06, 0.2), (0.1, 0.26), (0.1, 0.36), (0, 0.44), (0, 1.12), (-0.03, 1.15)]), "wood")
    s.add(*moulding(1.9, 0.95, 1.12, 0.22, 0.2)[0:2], "gilt")
    s.add(*plate([(0.92, -0.26), (0.92, 0.26), (-0.92, 0.26), (-0.92, -0.26)], 0.1, 0.04), "wood", at=(0, 0.6, 0.78), rot=FACE)
    s.add(*plate(star(4, 0.23, 0.1), 0.09, 0.03), "gilt", at=(0, 0.66, 0.78), rot=FACE)
    for x in (-1, 1):
        s.add(*plate(star(4, 0.11, 0.05), 0.08, 0.02), "gilt", at=(x * 0.58, 0.66, 0.78), rot=FACE)
    # Trunk: boards round a window, crimson velvet at the back of it.
    s.add(*box(1.66, 0.12, 1.3, 3.3), "wood", at=(0, -0.42, 0))
    s.add(*box(1.3, 0.05, 1.4, 3.26, 0.01), "velvet", at=(0, -0.33, 0))
    for x in (-1, 1):
        s.add(*box(0.14, 0.94, 1.3, 3.3), "wood", at=(x * 0.76, 0, 0))
        s.add(*box(0.34, 0.12, 1.3, 3.3), "wood", at=(x * 0.68, 0.42, 0))
    s.add(*box(1.1, 0.12, 1.3, 1.66), "wood", at=(0, 0.42, 0))
    s.add(*box(1.1, 0.12, 3.02, 3.3), "wood", at=(0, 0.42, 0))
    w, lo, hi = 0.53, 1.64, 3.04
    for a, b in (((-w, lo), (w, lo)), ((w, lo), (w, hi)), ((w, hi), (-w, hi)), ((-w, hi), (-w, lo))):
        s.add(*tube([(a[0], 0.49, a[1]), (b[0], 0.49, b[1])], 0.035, 10), "gilt")
    for x, z in ((-w, lo), (w, lo), (w, hi), (-w, hi)):
        s.add(*blob(0.13, 0.12, 0.13, 1, 14, 8), "gilt", at=(x, 0.49, z))
    # Hood.
    s.add(*moulding(1.75, 0.98, 3.22, 0.26, 0.48), "gilt")
    s.add(*box(2.6, 1.2, 3.44, 5.8, 0.04), "wood")
    spiral = lambda a, z: 1 + 0.16 * np.cos(3 * a + z * 13)
    for x in (-1, 1):
        s.add(*lathe([(0, 3.6)] + [(0.09, z) for z in np.linspace(3.6, 5.6, 44)] + [(0, 5.6)], 18, spiral), "wood", at=(x * 1.2, FRONT + 0.05, 0))
        for z in (3.56, 5.62):
            s.add(*lathe([(0, z - 0.09), (0.13, z - 0.09), (0.14, z - 0.04), (0.1, z), (0.14, z + 0.04), (0.13, z + 0.09), (0, z + 0.09)], 18), "gilt", at=(x * 1.2, FRONT + 0.05, 0))
    s.add(*moulding(2.64, 1.24, 5.76, 0.2, 0.16), "gilt")
    # The arch, where a real clock shows the moon's phase.
    s.add(*plate(lunette(0.78, -0.2), 1.1, 0.05), "wood", at=(0, 0.05, ARCH), rot=FACE)
    a = np.linspace(-0.06, math.pi + 0.06, 36)
    for r, q, y in ((0.74, 0.06, 0.62), (0.83, 0.055, 0.54)):
        s.add(*tube(np.column_stack([np.cos(a) * r, np.full(36, y), ARCH + np.sin(a) * r]), q, 10), "gilt")
    s.add(*ring(R + 0.05, 0.07, 64, 12), "gilt", at=(0, FRONT + 0.03, DIAL), rot=FACE)
    s.add(*ring(R + 0.13, 0.035, 64, 8), "gilt", at=(0, FRONT + 0.01, DIAL), rot=FACE)
    for x in (-1, 1):
        for z in (-1, 1):
            s.add(*plate(star(4, 0.17, 0.06), 0.07, 0.02), "gilt", at=(x * 0.9, FRONT + 0.03, DIAL + z * 0.92), rot=(math.pi / 2, math.pi / 4, 0))
    # A gold flame on top, and a horn at each corner.
    s.add(*lathe([(0, ARCH + z) if q == 0 else (q, ARCH + z) for q, z in ((0, 0.74), (0.16, 0.76), (0.18, 0.82), (0.09, 0.87), (0.14, 0.95), (0.16, 1.03), (0.11, 1.14), (0.045, 1.28), (0, 1.36))], 20), "gilt", at=(0, 0.1, 0))
    for x in (-1, 1):
        s.add(*lathe([(0, 5.9), (0.28, 5.9), (0.3, 5.98), (0.25, 6.04), (0, 6.04)], 22), "gilt", at=(x * 1.14, 0.08, 0))
        t = np.linspace(0, 1, 34)
        path = np.column_stack([x * (1.14 + 0.38 * np.sin(t * 2.5)), 0.08 + 0.05 * t, 5.98 + 1.1 * t])
        s.add(*tube(path, (0.23 * (1 - t) ** 0.75 + 0.006) * (1 + 0.1 * (1 - t) * ((t * 9) % 1)), 14), "horn")

    def glowing(p, n, rgb, rough, metal, h, glow):
        # Lamplight on the velvet, brightest where the pendulum swings.
        k = np.exp(-(((p[:, 0]) / 0.42) ** 2 + ((p[:, 2] + DIAL - 2.25) / 0.7) ** 2))
        return rgb * (0.55 + 0.9 * k[:, None]), rough, metal, h, 0.5 * k

    wood = zone("5A2A1C", "2E120E", rough=0.3, rough2=0.42, pattern="wood", scale=1.7, bump=0.004)
    velvet = zone("9E1428", "6A0A1C", rough=0.85, pattern="felt", scale=5, bump=0.004, paint=glowing)
    horn = zone("3A3440", "19161E", rough=0.34, pattern="soft", scale=5, bump=0.004)
    return s, dict(wood=wood, gilt=gilt(), velvet=velvet, horn=horn)


def numerals():
    """Roman numerals as strokes in dial units, upright toward the rim: thick stems, thin joins, small serifs."""
    thick, thin = [], []
    glyph = {
        "I": ([(0, -1, 0, 1)], [(-0.16, -1, 0.16, -1), (-0.16, 1, 0.16, 1)], 0.5),
        "V": ([(-0.42, 1, 0, -1)], [(0, -1, 0.42, 1), (-0.58, 1, -0.24, 1), (0.26, 1, 0.58, 1)], 1.1),
        "X": ([(-0.42, 1, 0.42, -1)], [(-0.42, -1, 0.42, 1), (-0.58, 1, -0.24, 1), (0.26, 1, 0.58, 1), (-0.58, -1, -0.24, -1), (0.26, -1, 0.58, -1)], 1.1),
    }
    for i, word in enumerate(("XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI")):
        a = i * math.tau / 12
        size, squeeze = 0.105, 0.86 if len(word) > 3 else 1
        x = -sum(glyph[c][2] for c in word) / 2
        for c in word:
            x += glyph[c][2] / 2
            for src, out in ((glyph[c][0], thick), (glyph[c][1], thin)):
                for q in src:
                    p = []
                    for u, v in ((q[0], q[1]), (q[2], q[3])):
                        lx, ly = (u + x) * size * squeeze, 0.585 + v * size
                        p += [lx * math.cos(a) + ly * math.sin(a), -lx * math.sin(a) + ly * math.cos(a)]
                    out.append(tuple(p))
            x += glyph[c][2] / 2
    return thick, thin


def dial():
    s = Shape()
    s.add(*lathe([(0, -0.03), (R + 0.02, -0.03), (R + 0.02, 0.02), (0.3, 0.028), (0, 0.03)], 72), "face", at=(0, FRONT + 0.02, 0), rot=(-math.pi / 2, 0, 0))
    s.add(*plate(lunette(0.7, -0.08, 40), 0.05, 0.01), "sky", at=(0, FRONT + 0.0, ARCH - DIAL), rot=FACE)
    thick, thin = numerals()

    def paint(p, n, rgb, rough, metal, h, glow):
        # Seen from the front, right is -X.
        x, y = -p[:, 0] * 0.8 / R, p[:, 2] * 0.8 / R
        r, a = np.hypot(x, y), np.arctan2(x, y)
        ink = np.maximum(marks(x, y, thick, 0.0175)[:, 0], marks(x, y, thin, 0.009)[:, 0])
        off = lambda n: np.abs((a / math.tau * n + 0.5) % 1 - 0.5) / n * math.tau * r
        track = (r > 0.725) & (r < 0.775)
        ink = np.maximum(ink, track * smooth(0.0065, 0.004, off(60)))
        ink = np.maximum(ink, track * smooth(0.017, 0.013, off(12)))
        for q in (0.725, 0.775, 0.45):
            ink = np.maximum(ink, smooth(0.006, 0.003, np.abs(r - q)))
        # A sunburst in the middle, and age toward the rim.
        ray = np.cos(a * 12) * 0.5 + 0.5
        burst = smooth(0.02, -0.02, r - (0.2 + 0.2 * ray**3)) * 0.85
        old = smooth(0.35, 0.85, r) * 0.35 + 0.3 * smooth(0.55, 0.75, fbm(p * 4, 4, 3))
        rgb = rgb * (1 - old[:, None]) + hexrgb("D9B98A") * old[:, None]
        rgb = rgb * (1 - burst[:, None]) + hexrgb("D8A23C") * burst[:, None]
        rgb = rgb * (1 - ink[:, None]) + hexrgb("1C1420") * ink[:, None]
        return rgb, rough, metal, h - 0.002 * ink, np.maximum(glow - 0.2 * ink, 0)

    def moon(p, n, rgb, rough, metal, h, glow):
        x, z = -p[:, 0] * 0.58 / 0.7, (p[:, 2] - (ARCH - DIAL)) * 0.58 / 0.7
        k = np.clip(z / 0.56, 0, 1)[:, None]
        # The game's dusk ramp: gold at the horizon, blood red, then night.
        sky = np.where(k < 0.4, hexrgb("FFB43A") * (1 - k / 0.4) + hexrgb("C4182A") * (k / 0.4), hexrgb("C4182A") * (1 - (k - 0.4) / 0.6) + hexrgb("1A0A1E") * ((k - 0.4) / 0.6))
        r = np.hypot(x, z - 0.24)
        halo = np.exp(-((np.maximum(r - 0.19, 0) / 0.07) ** 2)) * 0.6
        rgb = sky * (1 - halo[:, None]) + hexrgb("FF6A3A") * halo[:, None]
        disc = smooth(0.196, 0.188, r)
        t = np.arctan2(z - 0.24, x)
        fibre = fbm(np.column_stack([np.cos(t) * 7, np.sin(t) * 7, r * 9]), 3, 5)
        iris = hexrgb("FFD24A") * (1 - fibre[:, None]) + hexrgb("F0381E") * fibre[:, None]
        iris = iris * (1 - 0.75 * smooth(0.15, 0.19, r))[:, None]
        rgb = rgb * (1 - disc[:, None]) + iris * disc[:, None]
        slit = smooth(1.05, 0.9, np.abs(x) / 0.045 + (np.abs(z - 0.24) / 0.165) ** 2)
        rgb = rgb * (1 - slit[:, None]) + hexrgb("0A0408") * slit[:, None]
        return rgb, rough, metal, h, np.clip(0.18 + 0.7 * disc + 0.4 * halo, 0, 1) * (1 - slit)

    face = zone("FFF3D6", "F6E4BE", rough=0.42, pattern="soft", scale=3, bump=0.001, glow=0.22, paint=paint)
    sky = zone("C4182A", rough=0.3, pattern="flat", bump=0, glow=0.2, paint=moon)
    return s, dict(face=face, sky=sky)


def hand(length, width, y, minute):
    """A blued-steel hand pointing to twelve: a slim stem, a pierced ring, a spade tip and a short tail."""
    s = Shape()
    flat = lambda pts, r: tube(pts, r, 10, 0.35, up=(0, 1, 0))
    knot = length * 0.6
    s.add(*tube([(0, 0, -length * 0.2), (0, 0, 0), (0, 0, knot - 0.05)], [width * 0.9, width, width * 0.7], 8), "steel", at=(0, y, 0), scale=(1, 0.45, 1))
    s.add(*ring(0.075 if minute else 0.1, 0.03, 24, 8), "steel", at=(0, y, knot), rot=FACE)
    tip = [(0, length * 0.68), (0.12 if minute else 0.18, length * 0.77), (0.045, length * 0.88), (0, length), (-0.045, length * 0.88), (-0.12 if minute else -0.18, length * 0.77)]
    s.add(*plate(tip, 0.045, 0.01), "steel", at=(0, y, 0), rot=FACE)
    s.add(*blob(0.13, 0.045, 0.13, 1, 14, 8), "steel", at=(0, y, -length * 0.2))
    s.add(*lathe([(0, -0.03), (0.1, -0.03), (0.1, 0.015), (0.065, 0.035), (0, 0.04)], 24), "gilt" if minute else "steel", at=(0, y, 0), rot=(-math.pi / 2, 0, 0))
    return s, dict(steel=zone("1A1C38", "0E0F22", rough=0.28, metal=0.4, pattern="brushed", scale=6, bump=0.001), gilt=gilt())


def pendulum():
    x, y, z = PIVOT
    s = Shape()
    s.add(*tube([(x, y, z), (x, y, z - 0.8)], 0.032, 10), "gilt")
    s.add(*blob(0.12, 0.1, 0.12, 1, 14, 8), "gilt", at=(x, y, z - 0.62))
    disc = [(0, -0.05), (0.2, -0.05), (0.27, -0.025), (0.285, 0), (0.27, 0.03), (0.23, 0.05), (0.205, 0.04), (0.19, 0.02), (0, 0.02)]
    s.add(*lathe(disc, 48), "gilt", at=(x, y, z - 0.96), rot=(-math.pi / 2, 0, 0))
    s.add(*blob(0.31, 0.12, 0.31, 1, 32, 16), "gem", at=(x, y + 0.02, z - 0.96))
    s.add(*blob(0.07, 0.06, 0.2, 1, 12, 8), "gilt", at=(x, y, z - 1.29))

    def cat(p, n, rgb, rough, metal, h, glow):
        q = p + (0, 0, DIAL - PIVOT[2] + 0.96)
        slit = smooth(1.1, 0.9, np.abs(q[:, 0]) / 0.028 + (np.abs(q[:, 2]) / 0.12) ** 2)[:, None]
        return rgb * (1 - slit) + hexrgb("0A0408") * slit, rough, metal, h, glow * (1 - slit[:, 0])

    gem = zone("FF3A3A", "C80F2A", rough=0.08, pattern="soft", scale=8, bump=0, glow=0.75, paint=cat)
    return s, dict(gilt=gilt(), gem=gem)


def lowered(s):
    """Move a part built up from the floor so the dial's centre is the origin."""
    return s.warp(lambda p: p - (0, 0, DIAL))


def main():
    body, body_zones = case()
    face, face_zones = dial()
    hour, steel = hand(0.6, 0.05, FRONT + 0.09, False)
    minute, _ = hand(0.92, 0.034, FRONT + 0.14, True)
    bob, bob_zones = pendulum()
    parts = [
        dict(name="Clock_Case", shape=lowered(body), zones=body_zones, res=1024, tris=14000),
        dict(name="Clock_Dial", shape=face, zones=face_zones, res=1024, tris=1000, ao=0.2),
        dict(name="Clock_HourHand", shape=hour, zones=steel, res=128, tris=1200, ao=0.2),
        dict(name="Clock_MinuteHand", shape=minute, zones=steel, res=128, tris=1200, ao=0.2),
        dict(name="Clock_Pendulum", shape=lowered(bob), zones=bob_zones, res=256, tris=3000, ao=0.2),
    ]
    run("clock", {"GrandfatherClock": parts}, {"clock": ["GrandfatherClock"]}, cell=3.6, height=7.9, turns=(0.0, 35.0))


if __name__ == "__main__":
    main()
