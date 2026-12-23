"""Movement Style cosmetics: hats, gear and boots for the six Styles, as rigid R15 accessories.

One mesh and one texture set per item, at most 4,000 triangles; hats stay inside 1.87 x 2.5 x 1.87 studs (Normal
body scale). Hats are modelled around the head's HatAttachment (top centre of a 1.2 stud head), gear around
the point it hangs from, boots around the bottom centre of a 1 x 1 stud foot. src/shared/Config/StyleMeshes.luau
says where each one goes.

Usage: blender --background --python tools/build_styles.py [-- --no-preview] [-- --only Wizard_Hat]
       python -I tools/build_styles.py            (with the bpy wheel)
Writes assets/source/styles/*.fbx, textures/, manifest.json and preview sheets in docs/m4b/models/.
"""

import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from meshkit import Shape, blob, cells, fbm, grid, hexrgb, lathe, plate, ring, run, smooth, star, tube, zone

HAT = (1.87, 2.5, 1.87)
UP, OUT = math.pi / 2, math.pi / 2

# Theme.luau: styles, gold, ink, cream, coral.
ORANGE, BLUE, ICE, VIOLET, LIME, TAN = "FF8752", "439FFF", "E1F4FF", "B679FF", "9CEB63", "EBAA67"
GOLD, INK, CREAM, CORAL = "FFC34C", "15162B", "FFF6DF", "FF565F"


def outward(a):
    """Euler that points a plate's face away from the Z axis at angle `a`, its Y axis up."""
    return (math.pi / 2, 0, a + math.pi / 2)


def cone(length, r, seg=8, tip=0.0):
    return lathe([(0, -r * 0.4), (r * 0.8, -r * 0.2), (r, 0.1 * length), (r * 0.62, 0.55 * length), (r * 0.2 + tip, 0.9 * length), (0, length)], seg)


def aim(d):
    """Euler that turns +Z onto direction d."""
    x, y, z = np.asarray(d, float) / np.linalg.norm(d)
    return (math.acos(z), 0, math.atan2(y, x) + math.pi / 2)


def loft(sections, seg=24):
    """Rings of superellipses: (z, centre x, centre y, half x, half y, squareness)."""
    a = np.arange(seg) / seg * math.tau
    e = lambda v, k: np.sign(v) * np.abs(v) ** k
    return grid(np.array([np.stack([cx + hx * e(np.cos(a), k), cy + hy * e(np.sin(a), k), np.full(seg, z)], 1) for z, cx, cy, hx, hy, k in sections]))


# Shared zones
gold = lambda: zone("D9A53A", "A8741C", rough=0.28, rough2=0.45, metal=1, pattern="hammered", scale=9, bump=0.004)
steel = lambda: zone("B9BEC8", "8E94A2", rough=0.3, rough2=0.42, metal=1, pattern="brushed", scale=8, bump=0.002)
rubber = lambda c="23222C": zone(c, rough=0.82, pattern="soft", scale=9, bump=0.004)
bone = lambda: zone("F1E4C4", "C9AE7C", rough=0.55, pattern="soft", scale=4, bump=0.006)


# --- Hats ------------------------------------------------------------------------------------------------------


def wizard_hat():
    s = Shape()
    prof = [(0, -0.3), (0.6, -0.34), (0.86, -0.42), (0.905, -0.4), (0.885, -0.35), (0.7, -0.26), (0.625, -0.17)]
    prof += [(0.6, 0.0), (0.54, 0.2), (0.455, 0.42), (0.37, 0.64), (0.285, 0.86), (0.205, 1.07), (0.13, 1.27), (0.065, 1.43), (0, 1.5)]
    s.add(*lathe(prof, 32), "felt")
    s.add(*ring(0.622, 0.075, 32, 8, 1.35), "band", at=(0, 0, -0.1))
    s.add(*ring(0.635, 0.03, 32, 6), "gold", at=(0, 0, -0.2))
    s.add(*ring(0.6, 0.026, 32, 6), "gold", at=(0, 0, 0.0))
    s.add(*plate(star(5, 0.2, 0.09), 0.07, 0.015), "gold", at=(0, 0.7, -0.1), rot=outward(UP))
    for a, z, k in ((20, 0.3, 0.1), (75, 0.52, 0.08), (125, 0.26, 0.09), (165, 0.6, 0.065), (215, 0.28, 0.1), (265, 0.5, 0.08), (315, 0.24, 0.09), (345, 0.68, 0.06)):
        a = math.radians(a)
        r = 0.605 - 0.36 * z + 0.004
        s.add(*plate(star(5, k, k * 0.45), 0.05, 0.008), "gold", at=(r * math.cos(a), r * math.sin(a), z), rot=outward(a))

    def slouch(p):
        # The cone folds back and to one side, and the brim dips at the front and back.
        t = np.clip((p[:, 2] - 0.25) / 1.25, 0, None)
        p = p.copy()
        p[:, 1] -= 0.55 * t**2
        p[:, 0] += 0.26 * t**2.2
        p[:, 2] -= 0.18 * t**2.5
        r = np.hypot(p[:, 0], p[:, 1])
        k = np.clip((r - 0.62) / 0.28, 0, 1) * (p[:, 2] < -0.2)
        p[:, 2] += k * (0.07 * np.cos(2 * np.arctan2(p[:, 1], p[:, 0])) + 0.02) + 0.1
        return p

    s.warp(slouch)
    felt = zone("7A45C4", "4F2694", rough=0.88, rough2=0.95, pattern="felt", scale=4, bump=0.012)
    return s, dict(felt=felt, band=zone("2A1B4E", rough=0.6, pattern="leather", scale=8, bump=0.006), gold=gold())


def quills(s, spots, length, r, zone_name="quill"):
    for (x, y, z), d, k in spots:
        s.add(*cone(length * k, r * k, 8), zone_name, at=(x, y, z), rot=aim(d))


def quill_zone(length_axis_tip=True):
    def tips(p, n, rgb, rough, metal, h, glow):
        # Cream tips: far from the hood's core.
        d = np.linalg.norm(p - (0, -0.05, -0.32), axis=1)
        t = smooth(0.86, 1.02, d)[:, None]
        return rgb * (1 - t) + hexrgb("F2DDB4") * t, rough, metal, h, glow

    return zone("6B4128", "3F2416", rough=0.6, pattern="brushed", scale=6, bump=0.006, paint=tips)


def hedgehog_hat():
    s = Shape()
    s.add(*blob(1.46, 1.26, 1.24, 0.8, 24, 12), "fur", at=(0, -0.14, -0.36))
    spots = []
    for row, (el, n, k) in enumerate(((78, 3, 0.9), (52, 5, 1.0), (26, 6, 1.0), (0, 6, 0.95), (-26, 5, 0.8))):
        for i in range(n):
            a = math.radians(-90 + (i - (n - 1) / 2) * (34 if row else 50))
            e = math.radians(el)
            d = np.array([math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)])
            base = np.array([0, -0.14, -0.36]) + d * (0.58, 0.5, 0.52)
            spots.append((tuple(base), d + np.array([0, -0.55, 0.12]), k))
    quills(s, spots, 0.56, 0.13)
    for x in (-1, 1):
        s.add(*blob(0.34, 0.16, 0.36, 1, 14, 8), "fur", at=(x * 0.5, 0.2, 0.2), rot=(0, x * 0.35, 0))
        s.add(*blob(0.2, 0.1, 0.22, 1, 12, 6), "ear", at=(x * 0.5, 0.265, 0.2), rot=(0, x * 0.35, 0))
    s.add(*tube([(0.76 * math.cos(t), 0.66 * math.sin(t) - 0.14, 0.0 + 0.05 * math.sin(t)) for t in np.linspace(math.radians(8), math.radians(172), 15)], 0.075, 8, 0.55), "band")

    def fit(p):  # keep the quill tips inside the hat box
        p = p.copy()
        p[:, 0] *= 0.91
        p[:, 1] = np.where(p[:, 1] < 0, p[:, 1] * 0.96, p[:, 1])
        return p

    s.warp(fit)
    return s, dict(fur=zone("8A5A3A", "5E3822", rough=0.9, pattern="fur", scale=5, bump=0.014), quill=quill_zone(), ear=zone("F2A79B", rough=0.7), band=zone(BLUE, "2C74C9", rough=0.75, pattern="felt", scale=9, bump=0.004))


def astronaut_hat():
    s = Shape()
    R, T = 0.85, 0.075
    e = lambda v: math.copysign(abs(v) ** 0.72, v)
    face = math.radians(47)  # half angle of the opening
    outer = [(R * e(math.cos(q)), R * e(math.sin(q))) for q in np.linspace(-math.pi / 2, math.pi / 2 - face, 13)]
    inner = [((R - T) * e(math.cos(q)), (R - T) * e(math.sin(q))) for q in np.linspace(math.pi / 2 - face, -math.pi / 2, 11)]
    outer[0], inner[-1] = (0, -R), (0, -(R - T))
    squarer = lambda a, z: (np.abs(np.cos(a)) ** 2.5 + np.abs(np.sin(a)) ** 2.5) ** (-1 / 2.5)
    front = (-math.pi / 2, 0, 0)  # +Z to +Y
    s.add(*lathe(outer + inner, 32, squarer), "shell", at=(0, 0, -0.6), rot=front)
    lip_r, lip_z = outer[-1]
    s.add(*ring(lip_r * 1.03, 0.05, 32, 8), "trim", at=(0, lip_z - 0.02, -0.6), rot=front)
    # Gold visor pushed up over the brow.
    arc = [(0.6 * math.sin(t), 0.12 + 0.62 * math.cos(t), 0.06 - 0.12 * abs(math.sin(t))) for t in np.linspace(-1.35, 1.35, 17)]
    s.add(*tube(arc, [0.03] + [0.07] * 15 + [0.03], 10, 3.0), "visor")
    for x in (-1, 1):
        s.add(*lathe([(0, -0.03), (0.23, -0.03), (0.26, 0), (0.24, 0.06), (0.13, 0.08), (0, 0.08)], 20), "trim", at=(x * 0.815, -0.05, -0.55), rot=(0, x * math.pi / 2, 0))
    s.add(*tube([(0.62, -0.2, 0.0), (0.64, -0.24, 0.3), (0.63, -0.3, 0.52)], 0.022, 6), "trim")
    s.add(*blob(0.13, 0.13, 0.13, 1, 12, 8), "lamp", at=(0.63, -0.31, 0.57))
    s.add(*ring(0.6, 0.075, 28, 8, 0.8), "trim", at=(0, -0.02, -1.36))

    def panels(p, n, rgb, rough, metal, h, glow):
        # Orange centre stripe and shallow panel seams.
        stripe = (np.abs(p[:, 0]) < 0.13) & (p[:, 1] < 0.45)
        rgb = np.where(stripe[:, None], hexrgb("F0772F"), rgb)
        seam = np.minimum(np.abs(np.abs(p[:, 0]) - 0.13), np.abs(p[:, 1] + 0.15)) < 0.012
        return np.where(seam[:, None], rgb * 0.55, rgb), rough, metal, h - seam * 0.012, glow

    shell = zone("EEF3F7", "D5DEE6", rough=0.35, rough2=0.5, pattern="soft", scale=3, bump=0.002, paint=panels)
    visor = zone("E0A02C", "B0661A", rough=0.1, rough2=0.2, metal=1, pattern="soft", scale=2, bump=0.001)
    return s, dict(shell=shell, trim=zone("7D8798", "5C6474", rough=0.45, metal=0.6, pattern="brushed", scale=6, bump=0.002), visor=visor, lamp=zone(CORAL, rough=0.3, pattern="flat", glow=1.0))


def zombie_hat():
    s = Shape()
    jag = lambda a, z: 1 + 0.03 * np.sin(5 * a + 1)
    v, f = lathe([(0, -0.32), (0.62, -0.32), (0.69, -0.24), (0.7, -0.1), (0.68, 0.05), (0.6, 0.07), (0.56, 0.0), (0, -0.02)], 36, jag)
    a = np.arctan2(v[:, 1], v[:, 0])
    rim = (v[:, 2] > 0.02)
    v[:, 2] += rim * (0.075 * np.sign(np.sin(9 * a)) * np.abs(np.sin(9 * a)) ** 0.6 + 0.03 * np.sin(4 * a))
    s.add(v, f, "skin")

    def brain(p):
        p = p.copy()
        gap = np.exp(-((p[:, 0] / 0.09) ** 2))
        p[:, 2] -= gap * 0.1 * (p[:, 2] > 0.05)
        q = p * 5.5
        lump = 0.05 * (np.sin(q[:, 0] * 1.7 + 2 * np.sin(q[:, 1])) * np.sin(q[:, 1] * 1.5 + q[:, 2]))
        return p + (p - (0, 0, 0.05)) * lump[:, None]

    s.add(*blob(1.12, 1.12, 0.76, 0.92, 32, 16), "brain", at=(0, 0, 0.14), warp=brain)
    for t in (-0.42, -0.14, 0.14, 0.42):
        a = UP + t
        s.add(*tube([(0.71 * math.cos(a), 0.71 * math.sin(a), -0.24), (0.745 * math.cos(a), 0.745 * math.sin(a), -0.14), (0.71 * math.cos(a), 0.71 * math.sin(a), -0.03)], 0.02, 6), "stitch")
    s.add(*tube([(0.735 * math.cos(a), 0.735 * math.sin(a), -0.14) for a in np.linspace(UP - 0.6, UP + 0.6, 9)], 0.016, 6), "stitch")
    # A bone stuck through one side.
    s.add(*tube([(0.35, -0.1, 0.3), (0.62, -0.12, 0.42), (0.84, -0.14, 0.52)], 0.05, 8), "bone")
    s.add(*blob(0.15, 0.15, 0.15, 1, 10, 6), "bone", at=(0.84, -0.09, 0.57))
    s.add(*blob(0.15, 0.15, 0.15, 1, 10, 6), "bone", at=(0.86, -0.2, 0.5))
    skin = zone("8FCB5F", "6A9A45", rough=0.75, pattern="soft", scale=5, bump=0.01)
    return s, dict(skin=skin, brain=zone("F08FA4", "B2455F", rough=0.38, rough2=0.5, pattern="folds", scale=6, bump=0.03), stitch=zone("2B2030", rough=0.8), bone=bone())


def leopard(p, n, rgb, rough, metal, h, glow):
    d1, d2 = cells(p * 5.2, 41)
    d1 = d1 + 0.12 * (fbm(p * 14, 2, 5) - 0.5)
    rosette = ((d1 > 0.26) & (d1 < 0.42))[:, None]
    core = (d1 <= 0.26)[:, None]
    rgb = np.where(rosette, hexrgb("3B2314"), rgb)
    return np.where(core, rgb * (0.82, 0.74, 0.66), rgb), rough, metal, h, glow


fur = lambda: zone("D9975A", "B87340", rough=0.95, pattern="fur", scale=5, bump=0.016, paint=leopard)


def shaggy(amount, f=9):
    def warp(p):
        a = np.arctan2(p[:, 1], p[:, 0])
        k = 1 + amount * np.sin(f * a + p[:, 2] * 7)
        q = p.copy()
        q[:, :2] *= k[:, None]
        return q

    return warp


def knob_bone(s, path, r, knob):
    s.add(*tube(path, [r * 1.15] + [r] * (len(path) - 2) + [r * 1.15], 10), "bone")
    p = np.asarray(path, float)
    for end, inner in ((p[0], p[1]), (p[-1], p[-2])):
        d = (end - inner) / np.linalg.norm(end - inner)
        side = np.cross(d, (0, 1, 0))
        for k in (-1, 1):
            s.add(*blob(knob, knob, knob, 1, 12, 8), "bone", at=end + side * k * knob * 0.4)


def caveman_hat():
    s = Shape()
    s.add(*lathe([(0, -0.34), (0.62, -0.36), (0.735, -0.33), (0.76, -0.22), (0.73, -0.08), (0.62, 0.08), (0.42, 0.2), (0.2, 0.26), (0, 0.27)], 36), "fur", warp=shaggy(0.025))
    # Tufts hanging over the brow and sides.
    for i in range(14):
        a = math.tau * i / 14
        s.add(*cone(0.3, 0.13, 6), "fur", at=(0.66 * math.cos(a), 0.66 * math.sin(a), -0.24), rot=aim((math.cos(a) * 0.35, math.sin(a) * 0.35, -1)))
    s.add(*lathe([(0, 0.15), (0.17, 0.2), (0.14, 0.34), (0.25, 0.5), (0.27, 0.68), (0.16, 0.9), (0, 1.05)], 14, lambda a, z: 1 + 0.14 * np.sin(5 * a + z * 4)), "hair")
    s.add(*ring(0.155, 0.045, 14, 6), "strap", at=(0, 0, 0.34))
    knob_bone(s, [(-0.72, 0, 0.36), (-0.36, 0.02, 0.33), (0, 0.02, 0.32), (0.36, 0.02, 0.33), (0.72, 0, 0.36)], 0.075, 0.23)
    s.warp(lambda p: p + (0, 0, 0.13))  # clear of the eyes
    hair = zone("5A3A22", "33200F", rough=0.85, pattern="brushed", scale=5, bump=0.02)
    return s, dict(fur=fur(), hair=hair, strap=zone("6E4526", rough=0.8, pattern="leather", scale=8, bump=0.006), bone=bone())


def unicycle_hat():
    s = Shape()
    s.add(*lathe([(0, -0.28), (0.62, -0.28), (0.69, -0.26), (0.69, -0.18), (0.655, 0.0), (0.56, 0.18), (0.38, 0.32), (0.18, 0.39), (0, 0.41)], 36), "cap")
    teeth = lambda a, z: 1 + 0.055 * (np.sin(18 * a) > 0)
    s.add(*lathe([(0, -0.33), (0.72, -0.33), (0.74, -0.3), (0.74, -0.22), (0.72, -0.19), (0, -0.19)], 72, teeth), "gear")
    s.add(*lathe([(0, 0.36), (0.09, 0.37), (0.07, 0.46), (0.045, 0.5), (0.045, 0.62), (0.085, 0.65), (0.085, 0.72), (0, 0.77)], 14), "steel")

    def twist(sign):
        def warp(p):
            q = p.copy()
            q[:, 2] += sign * q[:, 1] * 0.45
            return q

        return warp

    for x in (-1, 1):
        t = np.linspace(0, math.tau, 18, endpoint=False)
        blade = np.stack([0.4 * np.cos(t), 0.15 * np.sin(t) * (1 + 0.35 * x * np.cos(t))], 1)
        s.add(*plate(blade, 0.045, 0.012), "blade", at=(x * 0.46, 0, 0), warp=lambda p, x=x: twist(x)(p) + (0, 0, 0.67))
    # Goggles resting on the front of the cap.
    for x in (-1, 1):
        at = (x * 0.25, 0.63, 0.0)
        r = (-math.pi / 2 + 0.32, 0, -x * 0.32)
        s.add(*lathe([(0, -0.09), (0.19, -0.09), (0.215, -0.05), (0.215, 0.05), (0.19, 0.085), (0.16, 0.05), (0, 0.05)], 20), "steel", at=at, rot=r)
        s.add(*lathe([(0, 0.02), (0.155, 0.03), (0.12, 0.075), (0, 0.095)], 20), "lens", at=at, rot=r)
    s.add(*ring(0.68, 0.045, 36, 6, 1.7), "strap", at=(0, 0, -0.08))

    def stripes(p, n, rgb, rough, metal, h, glow):
        k = np.floor((np.arctan2(p[:, 1], p[:, 0]) / math.tau + 1 / 16) * 8).astype(int) % 2 == 0
        seam = np.abs((np.arctan2(p[:, 1], p[:, 0]) / math.tau * 8 + 0.5 + 0.0) % 1 - 0.0) < 0.03
        rgb = np.where(k[:, None], hexrgb(CREAM) * 0.95, rgb)
        return np.where(seam[:, None], rgb * 0.7, rgb), rough, metal, h - seam * 0.01, glow

    cap = zone("F27A3E", "D45F26", rough=0.85, pattern="felt", scale=8, bump=0.005, paint=stripes)
    lens = zone("49C2E8", "2380B8", rough=0.08, metal=0.2, pattern="flat")
    return s, dict(cap=cap, gear=zone("C08A4A", "8E5F2C", rough=0.36, metal=1, pattern="brushed", scale=7, bump=0.003), steel=steel(), blade=zone(CORAL, "D93C48", rough=0.4, pattern="soft", scale=6, bump=0.002), lens=lens, strap=rubber("3A2C28"))


# --- Gear ------------------------------------------------------------------------------------------------------


def hedgehog_quills():
    s = Shape()
    s.add(*blob(1.3, 0.44, 1.5, 0.7, 24, 12), "fur", at=(0, -0.06, 0))
    spots = []
    for row, z in enumerate((0.55, 0.22, -0.12, -0.45)):
        n = 3 if row % 2 else 4
        for i in range(n):
            x = (i - (n - 1) / 2) * 0.33
            spots.append(((x, -0.16, z), (x * 0.9, -1, 0.75 - row * 0.12), 1.0 - 0.06 * row))
    quills(s, spots, 0.86, 0.17)

    def tips(p, n, rgb, rough, metal, h, glow):
        t = smooth(0.62, 0.8, -p[:, 1])[:, None]
        return rgb * (1 - t) + hexrgb("F2DDB4") * t, rough, metal, h, glow

    return s, dict(fur=zone("8A5A3A", "5E3822", rough=0.9, pattern="fur", scale=4, bump=0.014), quill=zone("6B4128", "3F2416", rough=0.6, pattern="brushed", scale=5, bump=0.006, paint=tips))


def astronaut_pack():
    s = Shape()
    s.add(*blob(1.5, 0.66, 1.55, 0.35, 32, 12), "shell", at=(0, -0.36, 0))
    s.add(*blob(1.1, 0.2, 0.5, 0.3, 24, 8), "trim", at=(0, -0.68, 0.32))
    for x, c in ((-0.32, "lamp"), (0, "lampb"), (0.32, "lamp")):
        s.add(*blob(0.15, 0.1, 0.15, 1, 12, 6), c, at=(x, -0.78, 0.32))
    for x in (-1, 1):
        s.add(*lathe([(0, -0.62), (0.17, -0.62), (0.22, -0.55), (0.22, 0.45), (0.16, 0.58), (0, 0.64)], 20), "tank", at=(x * 0.82, -0.36, 0.05))
        s.add(*ring(0.225, 0.035, 20, 6), "trim", at=(x * 0.82, -0.36, 0.3))
        s.add(*ring(0.225, 0.035, 20, 6), "trim", at=(x * 0.82, -0.36, -0.3))
        s.add(*lathe([(0, 0), (0.1, 0), (0.12, -0.08), (0.2, -0.3), (0.17, -0.3), (0.08, -0.1), (0, -0.09)], 20), "trim", at=(x * 0.82, -0.36, -0.54))
        s.add(*tube([(x * 0.45, -0.3, 0.72), (x * 0.52, -0.3, 0.92), (x * 0.72, -0.34, 0.92), (x * 0.82, -0.36, 0.66)], 0.055, 8), "hose")
    s.add(*blob(0.9, 0.08, 0.3, 0.3, 20, 8), "patch", at=(0, -0.69, -0.32))
    shell = zone("EEF3F7", "D5DEE6", rough=0.4, pattern="soft", scale=3, bump=0.002)
    return s, dict(shell=shell, trim=zone("7D8798", "5C6474", rough=0.45, metal=0.6, pattern="brushed", scale=6, bump=0.002), lamp=zone(CORAL, rough=0.3, pattern="flat", glow=1.0), lampb=zone("51F2CC", rough=0.3, pattern="flat", glow=1.0), tank=zone("F0772F", "C95A1B", rough=0.38, pattern="soft", scale=3, bump=0.002), hose=rubber("39404E"), patch=zone("2F64B8", rough=0.8, pattern="felt", scale=9, bump=0.004))


def zombie_grave():
    s = Shape()
    arch = [(-0.55, -0.8), (0.0, -0.84), (0.55, -0.8), (0.55, -0.2)] + [(0.55 * math.cos(t), 0.2 + 0.55 * math.sin(t)) for t in np.linspace(0, math.pi, 13)] + [(-0.55, -0.2)]
    face = (math.pi / 2, 0, 0)
    tilt = lambda p: np.column_stack([p[:, 0] + 0.1 * p[:, 2], p[:, 1], p[:, 2] - 0.06 * p[:, 0]])
    s.add(*plate(arch, 0.3, 0.05), "stone", at=(0, -0.22, 0), rot=face, warp=tilt)
    s.add(*plate(np.array(arch) * 0.8, 0.08, 0.02), "panel", at=(0, -0.37, 0.0), rot=face, warp=tilt)
    s.add(*blob(0.13, 0.12, 0.62, 0.4, 12, 8), "stone", at=(0, -0.42, 0.16), warp=tilt)
    s.add(*blob(0.42, 0.12, 0.13, 0.4, 12, 8), "stone", at=(0, -0.42, 0.26), warp=tilt)
    for x, y, r in ((-0.42, -0.2, 0.3), (-0.12, -0.3, 0.34), (0.2, -0.26, 0.3), (0.45, -0.2, 0.26)):
        s.add(*blob(r * 1.3, r, r, 0.95, 12, 8), "moss", at=(x, y, -0.8))
    # Straps over the shoulders and one round the waist hold it on.
    for x in (-1, 1):
        s.add(*tube([(x * 0.36, -0.2, 0.55), (x * 0.38, -0.02, 0.78), (x * 0.4, 0.12, 0.8)], 0.06, 8, 0.5), "strap")

    def mossy(p, n, rgb, rough, metal, h, glow):
        t = (smooth(-0.35, -0.8, p[:, 2] + 0.3 * (fbm(p * 6, 3, 2) - 0.5)))[:, None]
        return rgb * (1 - 0.7 * t) + hexrgb("4F7A34") * 0.7 * t, rough, metal, h, glow

    return s, dict(stone=zone("9A98A2", "6C6A76", rough=0.9, pattern="stone", scale=5, bump=0.022, paint=mossy), panel=zone("77747F", "56535F", rough=0.92, pattern="stone", scale=5, bump=0.022, paint=mossy), moss=zone("6E9C45", "3F6428", rough=0.98, pattern="fur", scale=7, bump=0.03), strap=zone("4A3324", rough=0.8, pattern="leather", scale=8, bump=0.006))


def caveman_pauldron():
    s = Shape()
    s.add(*lathe([(0, -0.36), (0.6, -0.38), (0.7, -0.3), (0.7, -0.12), (0.62, 0.06), (0.42, 0.2), (0.2, 0.26), (0, 0.27)], 28), "fur", warp=shaggy(0.03))
    for i in range(12):
        a = math.tau * i / 12
        s.add(*cone(0.3, 0.14, 6), "fur", at=(0.6 * math.cos(a), 0.6 * math.sin(a), -0.24), rot=aim((math.cos(a) * 0.4, math.sin(a) * 0.4, -1)))
    s.add(*tube([(0.68 * math.sin(t), 0, -0.13 + 0.42 * math.cos(t)) for t in np.linspace(-1.5, 1.5, 13)], 0.05, 8, 1.8), "strap")
    for x, k in ((-0.38, 0.8), (0, 1.0), (0.38, 0.8)):
        pts = [(x * (1 + 0.5 * t), 0, 0.12 + 0.62 * k * t) for t in np.linspace(0, 1, 6)]
        s.add(*tube(pts, [0.12 * k, 0.12 * k, 0.1 * k, 0.07 * k, 0.04 * k, 0.012], 10), "bone")
    return s, dict(fur=fur(), strap=zone("6E4526", rough=0.8, pattern="leather", scale=8, bump=0.006), bone=bone())


def unicycle_wheel():
    s = Shape()
    axis = (0, math.pi / 2, 0)

    def tread(a, z):
        return 1 + 0.018 * (np.sin(28 * a) > 0) * (np.abs(z) < 0.1)

    # Tyre as a lathe so the tread blocks can be cut into it.
    ro, rt = 0.87, 0.13
    prof = [(ro + rt * math.cos(q), rt * math.sin(q)) for q in np.linspace(-math.pi, math.pi, 11)[:-1]]
    a = np.arange(56) / 56 * math.tau
    v = np.array([[r * math.cos(t) * k, r * math.sin(t) * k, z] for t in a for r, z in prof for k in [1 + 0.02 * (math.sin(28 * t + 0.4) > 0) * (r > ro + 0.02)]])
    n = len(prof)
    f = [(i * n + j, ((i + 1) % 56) * n + j, ((i + 1) % 56) * n + (j + 1) % n, i * n + (j + 1) % n) for i in range(56) for j in range(n)]
    s.add(v, f, "tyre", rot=axis)
    s.add(*ring(0.745, 0.05, 40, 8, 1.4), "rim", rot=axis)
    s.add(*lathe([(0, -0.2), (0.07, -0.2), (0.09, -0.16), (0.15, -0.14), (0.15, 0.14), (0.09, 0.16), (0.07, 0.2), (0, 0.2)], 16), "hub", rot=axis)
    for i in range(12):
        t = math.tau * i / 12
        x = 0.08 if i % 2 else -0.08
        s.add(*tube([(x, 0.12 * math.cos(t), 0.12 * math.sin(t)), (0, 0.74 * math.cos(t + 0.12), 0.74 * math.sin(t + 0.12))], 0.014, 5), "rim")
    for x in (-1, 1):
        s.add(*tube([(x * 0.2, 0, 0), (x * 0.24, 0, -x * 0.18), (x * 0.25, 0, -x * 0.36)], 0.045, 8, 0.7), "hub")
        s.add(*blob(0.36, 0.28, 0.09, 0.3, 16, 6), "pedal", at=(x * 0.42, 0, -x * 0.38))
    s.warp(lambda p: p * 0.75)
    return s, dict(tyre=rubber("2A2630"), rim=zone("F27A3E", "D45F26", rough=0.35, metal=0.3, pattern="soft", scale=4, bump=0.001), hub=steel(), pedal=rubber("4A3A34"))


def unicycle_frame():
    s = Shape()
    for x in (-1, 1):
        s.add(*tube([(x * 0.19, 0, 0), (x * 0.2, 0, 0.4), (x * 0.2, 0, 0.95), (x * 0.12, 0, 1.12), (0, 0, 1.16)], 0.05, 10), "paint")
        s.add(*lathe([(0, -0.05), (0.085, -0.05), (0.085, 0.05), (0, 0.05)], 14), "steel", at=(x * 0.19, 0, 0), rot=(0, math.pi / 2, 0))
    s.add(*lathe([(0, 1.06), (0.075, 1.07), (0.075, 1.3), (0.095, 1.31), (0.095, 1.37), (0.055, 1.38), (0.055, 1.52), (0, 1.53)], 14), "steel")
    s.add(*loft([(1.47, 0, 0, 0.12, 0.3, 0.9), (1.5, 0, 0, 0.19, 0.42, 0.9), (1.57, 0, 0, 0.22, 0.47, 0.9), (1.64, 0, 0, 0.2, 0.45, 0.9), (1.67, 0, 0, 0.12, 0.36, 0.9)]), "seat", warp=lambda p: p + np.column_stack([0 * p[:, 0], 0 * p[:, 0], 0.35 * p[:, 1] ** 2]))
    s.warp(lambda p: p * 0.75)  # the saddle stops just under the hips
    return s, dict(paint=zone("F27A3E", "D45F26", rough=0.3, metal=0.2, pattern="soft", scale=4, bump=0.001), steel=steel(), seat=zone("4A2F26", "33201A", rough=0.6, pattern="leather", scale=7, bump=0.008))


# --- Boots -----------------------------------------------------------------------------------------------------
# A 1 x 1 stud foot, sole at z = 0. The cuff swallows the ankle so blocky and slim feet both look dressed.


def shoe(sections, seg=32):
    """A loft squared off enough that the corners of a block leg stay inside."""
    return loft([(*q[:5], q[5] * 0.6) for q in sections], seg)


def boot(upper="upper", cuff=0.66, toe=0.2, puff=0.0):
    s = Shape()
    w = 0.545 + puff
    s.add(*shoe([(-0.05, 0, 0.04 + toe / 2, w + 0.0, 0.56 + toe / 2, 0.62), (-0.02, 0, 0.04 + toe / 2, w + 0.04, 0.6 + toe / 2, 0.62), (0.07, 0, 0.04 + toe / 2, w + 0.04, 0.6 + toe / 2, 0.62), (0.1, 0, 0.04 + toe / 2, w, 0.56 + toe / 2, 0.62)], 28), "sole")
    k = cuff / 0.66
    s.add(*shoe([(0.05, 0, toe / 2, w - 0.02, 0.54 + toe / 2, 0.62), (0.2, 0, toe / 2, w + 0.01, 0.56 + toe / 2, 0.64), (0.31, 0, toe / 2 - 0.02, w, 0.52 + toe / 2, 0.66), (0.4 * k, 0, 0.0, w - 0.01, 0.54, 0.68), (0.52 * k, 0, -0.01, w - 0.005, 0.54, 0.68), (cuff, 0, -0.01, w, 0.545, 0.68)], 28), upper)
    return s, w


def wizard_boot():
    s, w = boot("felt", 0.62, 0.16)
    t = np.linspace(0, 1, 9)
    curl = [(0, 0.6 + 0.34 * math.sin(q * 2.7), 0.17 + 0.19 * (1 - math.cos(q * 2.7))) for q in t]
    s.add(*tube(curl, list(0.17 * (1 - t) ** 0.8 + 0.035), 12), "felt")
    s.add(*blob(0.15, 0.15, 0.15, 1, 12, 8), "gold", at=curl[-1])
    s.add(*shoe([(0.54, 0, -0.01, w + 0.01, 0.56, 0.68), (0.56, 0, -0.01, w + 0.05, 0.6, 0.68), (0.64, 0, -0.01, w + 0.06, 0.61, 0.68), (0.66, 0, -0.01, w + 0.02, 0.57, 0.68)], 28), "band")
    for x in (-1, 1):
        s.add(*plate(star(5, 0.17, 0.08), 0.06, 0.012), "gold", at=(x * (w + 0.01), -0.02, 0.34), rot=outward(0 if x > 0 else math.pi))
    return s, dict(sole=rubber("2A1B3A"), felt=zone("7A45C4", "4F2694", rough=0.88, pattern="felt", scale=5, bump=0.01), band=zone("2A1B4E", rough=0.6, pattern="leather", scale=8, bump=0.006), gold=gold())


def hedgehog_boot():
    s, w = boot("shoe", 0.5, 0.2)
    s.add(*shoe([(0.42, 0, -0.01, w + 0.0, 0.55, 0.68), (0.45, 0, -0.01, w + 0.07, 0.62, 0.7), (0.56, 0, -0.01, w + 0.08, 0.63, 0.7), (0.6, 0, -0.01, w + 0.02, 0.57, 0.7)], 28), "cuff")
    s.add(*shoe([(0.06, 0, 0.62, 0.46, 0.2, 0.8), (0.16, 0, 0.62, 0.47, 0.22, 0.8), (0.26, 0, 0.6, 0.4, 0.18, 0.8), (0.31, 0, 0.58, 0.26, 0.1, 0.8)], 20), "cuff")
    around = lambda t: ((w + 0.015) * np.sign(math.cos(t)) * abs(math.cos(t)) ** 0.4, 0.6 * math.sin(t) ** 0.4, 0.2 + 0.17 * math.sin(t))
    s.add(*tube([around(t) for t in np.linspace(0.12, math.pi - 0.12, 19)], 0.05, 8, 1.7), "stripe")
    return s, dict(sole=zone("F4F1EA", "D8D2C6", rough=0.8), shoe=zone(BLUE, "2C74C9", rough=0.42, pattern="soft", scale=4, bump=0.002), cuff=zone("FBF6EA", "E2D9C6", rough=0.85, pattern="felt", scale=7, bump=0.005), stripe=gold())


def astronaut_boot():
    s, w = boot("shell", 0.62, 0.14, 0.03)
    for z in (0.3, 0.42, 0.54):
        s.add(*shoe([(z - 0.05, 0, 0.0, w - 0.02, 0.55, 0.68), (z - 0.02, 0, 0.0, w + 0.045, 0.61, 0.7), (z + 0.02, 0, 0.0, w + 0.045, 0.61, 0.7), (z + 0.05, 0, 0.0, w - 0.02, 0.55, 0.68)], 28), "shell")
    s.add(*shoe([(0.6, 0, 0, w, 0.56, 0.7), (0.62, 0, 0, w + 0.05, 0.61, 0.7), (0.7, 0, 0, w + 0.05, 0.61, 0.7), (0.72, 0, 0, w, 0.56, 0.7)], 28), "trim")
    for x in np.linspace(-0.4, 0.58, 5):
        s.add(*blob(1.08, 0.14, 0.1, 0.3, 12, 6), "sole", at=(0, x, -0.05))
    return s, dict(sole=rubber("4A5262"), shell=zone("EEF3F7", "D5DEE6", rough=0.6, pattern="soft", scale=3, bump=0.004), trim=zone("F0772F", "C95A1B", rough=0.4, pattern="soft", scale=3, bump=0.002))


def zombie_boot():
    s, w = boot("hide", 0.56, 0.02)
    v = np.asarray(s.v)
    top = v[:, 2] > 0.54
    a = np.arctan2(v[:, 1], v[:, 0])
    v[:, 2] += top * 0.09 * np.sign(np.sin(7 * a)) * (np.hypot(v[:, 0], v[:, 1]) > 0.2)
    s.v = list(map(tuple, v))
    for x, r in ((-0.32, 0.27), (-0.06, 0.25), (0.17, 0.22), (0.36, 0.19)):
        s.add(*blob(r, r * 1.5, r, 0.95, 12, 8), "toe", at=(x, 0.63, 0.16))
        s.add(*blob(r * 0.55, r * 0.5, r * 0.3, 0.8, 10, 6), "nail", at=(x, 0.63 + r * 0.55, 0.16 + r * 0.3))
    for z in (0.3, 0.42):
        s.add(*tube([(x, 0.57 - 0.05 * abs(x), z + 0.05 * math.sin(x * 9)) for x in np.linspace(-0.3, 0.3, 7)], 0.022, 6), "lace")
    return s, dict(sole=rubber("2E2622"), hide=zone("5B4636", "3A2B20", rough=0.88, pattern="leather", scale=5, bump=0.012), toe=zone("9CD66B", "6A9A45", rough=0.7, pattern="soft", scale=4, bump=0.006), nail=zone("D9CFA0", rough=0.5), lace=zone("B7A888", rough=0.9))


def caveman_boot():
    s, w = boot("fur", 0.6, 0.12, 0.02)
    s.warp(lambda p: np.where((p[:, 2:3] > 0.15), shaggy(0.018, 11)(p), p))
    for i in range(16):
        a = math.tau * i / 16
        s.add(*cone(0.24, 0.12, 6), "fur", at=(0.56 * math.cos(a), 0.54 * math.sin(a), 0.56), rot=aim((math.cos(a) * 0.45, math.sin(a) * 0.45, 1)))
    for z0, z1 in ((0.26, 0.5), (0.5, 0.26)):
        s.add(*tube([((w + 0.03) * math.cos(t), 0.57 * math.sin(t) + 0.03 + 0.06 * math.sin(t), z0 + (z1 - z0) * (0.5 + 0.5 * math.cos(t))) for t in np.linspace(0.05, math.pi - 0.05, 13)], 0.042, 8, 0.7), "strap")
    s.add(*tube([(-0.16, 0.7, 0.36), (0, 0.72, 0.36), (0.16, 0.7, 0.36)], 0.045, 8), "bone")
    return s, dict(sole=zone("6E4526", rough=0.85, pattern="leather", scale=6, bump=0.008), fur=fur(), strap=zone("6E4526", "4A2C17", rough=0.8, pattern="leather", scale=8, bump=0.006), bone=bone())


def unicycle_boot():
    s, w = boot("hide", 0.6, 0.16)
    s.add(*shoe([(0.05, 0, 0.56, w - 0.04, 0.25, 0.7), (0.18, 0, 0.56, w - 0.02, 0.27, 0.7), (0.28, 0, 0.54, w - 0.1, 0.24, 0.7), (0.34, 0, 0.5, 0.3, 0.14, 0.8)], 24), "steel")
    s.add(*shoe([(0.52, 0, -0.01, w, 0.55, 0.68), (0.54, 0, -0.01, w + 0.04, 0.59, 0.68), (0.62, 0, -0.01, w + 0.04, 0.59, 0.68), (0.64, 0, -0.01, w, 0.55, 0.68)], 28), "cuff")
    for x in (-1, 1):
        teeth = lambda a, z: 1 + 0.16 * (np.sin(8 * a) > 0)
        s.add(*lathe([(0, -0.03), (0.13, -0.03), (0.13, 0.03), (0, 0.03)], 32, teeth), "gear", at=(x * (w + 0.02), -0.05, 0.4), rot=(0, math.pi / 2, 0))
        s.add(*blob(0.1, 0.12, 0.12, 1, 10, 6), "steel", at=(x * (w + 0.03), -0.05, 0.4))
    return s, dict(sole=rubber("2A2630"), hide=zone("8A4B2C", "5E301B", rough=0.6, pattern="leather", scale=6, bump=0.008), steel=steel(), cuff=zone("F27A3E", "D45F26", rough=0.6, pattern="felt", scale=6, bump=0.004), gear=zone("C08A4A", "8E5F2C", rough=0.36, metal=1, pattern="brushed", scale=7, bump=0.003))


STYLES = ["Unicycle", "Hedgehog", "Astronaut", "Wizard", "Zombie", "Caveman"]
GEAR = {
    "Hedgehog_Quills": hedgehog_quills,
    "Astronaut_Pack": astronaut_pack,
    "Zombie_Grave": zombie_grave,
    "Caveman_Pauldron": caveman_pauldron,
    "Unicycle_Wheel": unicycle_wheel,
    "Unicycle_Frame": unicycle_frame,
}


def main():
    items = {f"{s}_Hat": (globals()[f"{s.lower()}_hat"], 512, HAT) for s in STYLES}
    items |= {name: (fn, 512, None) for name, fn in GEAR.items()}
    items |= {f"{s}_Boot": (globals()[f"{s.lower()}_boot"], 256, None) for s in STYLES}
    models = {}
    for name, (fn, res, bounds) in items.items():
        shape, zones = fn()
        models[name] = [dict(name=name, shape=shape, zones=zones, res=res, tris=4000, bounds=bounds)]
    run(
        "styles",
        models,
        {"style-hats": [f"{s}_Hat" for s in STYLES], "style-gear": list(GEAR), "style-boots": [f"{s}_Boot" for s in STYLES]},
        cell=2.5,
        turns={"style-gear": (0.0, 90.0, 180.0 + 35.0)},
    )


if __name__ == "__main__":
    main()
