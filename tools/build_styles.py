"""Movement Style cosmetics: hats, back items and boots for the six Styles, as rigid R15 accessories.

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
from meshkit import Shape, blob, cells, fbm, grid, hexrgb, lathe, plate, ring, run, sheet, smooth, star, tube, zone

HAT = (1.87, 2.5, 1.87)
UP, OUT = math.pi / 2, math.pi / 2

# Theme.luau: styles, gold, ink, cream, coral.
SLATE, BLUE, ICE, VIOLET, LIME, TAN = "8C9CB4", "439FFF", "E1F4FF", "B679FF", "9CEB63", "EBAA67"
CYAN, AMBER = "5CD6FF", "FFA63D"  # Theme.robot: eye lenses and thruster core, thruster flame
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
gunmetal = lambda: zone("343945", "23262F", rough=0.4, rough2=0.52, metal=0.5, pattern="brushed", scale=7, bump=0.003)
slate = lambda paint=None: zone("9AA8BC", "76849A", rough=0.36, rough2=0.46, metal=0.35, pattern="brushed", scale=4, bump=0.001, paint=paint)
amber = lambda: zone("FFA63D", "E07F1E", rough=0.35, pattern="soft", scale=4, bump=0.001)
rubber = lambda c="23222C": zone(c, rough=0.82, pattern="soft", scale=9, bump=0.004)
undead = lambda: zone("8FCB5F", "6A9A45", rough=0.75, pattern="soft", scale=5, bump=0.01)  # one green for the hat and boots
thread = lambda: zone("2B2030", rough=0.8)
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
    def fit(p):  # keep the quill tips inside the hat box
        p = p.copy()
        p[:, 0] *= 0.91
        p[:, 1] = np.where(p[:, 1] < 0, p[:, 1] * 0.96, p[:, 1])
        return p

    s.warp(fit)
    return s, dict(fur=zone("8A5A3A", "5E3822", rough=0.9, pattern="fur", scale=5, bump=0.014), quill=quill_zone(), ear=zone("F2A79B", rough=0.7))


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
    return s, dict(shell=shell, trim=zone("7D8798", "5C6474", rough=0.45, metal=0.6, pattern="brushed", scale=6, bump=0.002), lamp=zone(CORAL, rough=0.3, pattern="flat", glow=1.0))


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
    return s, dict(skin=undead(), brain=zone("F08FA4", "B2455F", rough=0.38, rough2=0.5, pattern="folds", scale=6, bump=0.03), stitch=thread())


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


def robot_hat():
    """A boxy helmet with two big camera eyes under a brow hood. It covers the whole head."""
    s = Shape()
    mid = -0.58
    ahead = (-math.pi / 2, 0, 0)  # +Z to +Y
    s.add(*blob(1.6, 1.42, 1.36, 0.26, 24, 10), "shell", at=(0, -0.02, mid))
    s.add(*blob(1.46, 0.24, 1.0, 0.3, 16, 6), "face", at=(0, 0.64, mid - 0.02))
    # The hood runs over the brow and down both cheeks, framing the face.
    s.add(*blob(1.68, 0.56, 0.2, 0.32, 16, 6), "shell", at=(0, 0.72, mid + 0.58))
    for x in (-1, 1):
        s.add(*blob(0.16, 0.42, 1.12, 0.35, 12, 6), "shell", at=(x * 0.755, 0.66, mid + 0.02))
        at = (x * 0.36, 0.74, mid - 0.0)
        s.add(*lathe([(0, -0.06), (0.34, -0.06), (0.36, -0.02), (0.36, 0.08), (0.32, 0.115), (0.285, 0.08), (0, 0.06)], 24), "bezel", at=at, rot=ahead)
        s.add(*lathe([(0, 0.0), (0.285, 0.03), (0.27, 0.085), (0.2, 0.15), (0.1, 0.182), (0, 0.19)], 24), "lens", at=at, rot=ahead)
        # Catchlights make the eyes look alive from across the arena.
        s.add(*blob(0.15, 0.05, 0.15, 1, 8, 4), "glint", at=(x * 0.36 - 0.09, 0.885, mid + 0.1), rot=(0.5, 0, 0.35))
        s.add(*blob(0.07, 0.04, 0.07, 1, 8, 4), "glint", at=(x * 0.36 + 0.03, 0.915, mid + 0.075), rot=(0.4, 0, 0))
        # Ear dials
        side = (0, x * math.pi / 2, 0)
        s.add(*lathe([(0, -0.05), (0.27, -0.05), (0.29, 0.0), (0.27, 0.06), (0.2, 0.06), (0.17, 0.03), (0, 0.03)], 18), "bezel", at=(x * 0.82, -0.08, mid + 0.02), rot=side)
        s.add(*lathe([(0, 0.0), (0.13, 0.0), (0.13, 0.06), (0.08, 0.08), (0, 0.08)], 14), "accent", at=(x * 0.82, -0.08, mid + 0.02), rot=side)
    for i in range(4):
        s.add(*blob(0.8, 0.06, 0.075, 0.35, 8, 4), "bezel", at=(0, -0.72, mid + 0.22 - i * 0.15))
    s.add(*ring(0.52, 0.075, 20, 6, 0.9), "bezel", at=(0, 0, -1.27))

    def panels(p, n, rgb, rough, metal, h, glow):
        # An amber crown stripe, and panel seams.
        stripe = (np.abs(p[:, 0]) < 0.17) & (p[:, 2] > mid + 0.3) & (p[:, 1] < 0.95)
        rgb = np.where(stripe[:, None], hexrgb(AMBER), rgb)
        seam = np.minimum.reduce([np.abs(np.abs(p[:, 0]) - 0.17) + 9 * (p[:, 2] < mid + 0.3), np.abs(p[:, 1] - 0.42), np.abs(p[:, 2] - mid + 0.42)]) < 0.011
        return np.where(seam[:, None], rgb * 0.5, rgb), rough, metal, h - seam * 0.012, glow

    def iris(p, n, rgb, rough, metal, h, glow):
        # A cyan focus ring glows inside each dark lens.
        r = np.hypot(np.abs(p[:, 0]) - 0.36, p[:, 2] - mid)
        lit = smooth(0.12, 0.14, r) * smooth(0.2, 0.18, r)
        return rgb * (1 - lit[:, None]) + hexrgb(CYAN) * lit[:, None], rough, metal, h, lit

    shell = slate(panels)
    return s, dict(shell=shell, face=zone("1D2029", "14161D", rough=0.5, pattern="soft", scale=5, bump=0.002), bezel=gunmetal(), lens=zone("0A0C14", "141824", rough=0.05, pattern="flat", paint=iris), glint=zone("FFFFFF", rough=0.2, pattern="flat", glow=0.8), accent=amber())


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


def marks(u, v, strokes, width):
    """Painted lettering: how far each point is inside a set of (u0, v0, u1, v1) strokes, 0-1."""
    q = np.column_stack([u, v])
    d = np.full(len(q), 9.0)
    for a0, b0, a1, b1 in strokes:
        a, b = np.array([a0, b0]), np.array([a1, b1])
        t = np.clip(((q - a) @ (b - a)) / max(np.dot(b - a, b - a), 1e-9), 0, 1)
        d = np.minimum(d, np.linalg.norm(q - a - t[:, None] * (b - a), axis=1))
    return smooth(width, width * 0.8, d)[:, None]


def straps(s, x=0.42, top=0.8):
    """Two shoulder straps: up the back, over the shoulders and down the chest."""
    for k in (-1, 1):
        path = [(k * x, -0.12, top - 0.3), (k * x, -0.03, top - 0.02), (k * x, 0.12, top + 0.05), (k * x, 0.88, top + 0.05), (k * x, 1.03, top - 0.05), (k * x * 0.96, 1.04, top - 0.55)]
        s.add(*tube(path, 0.075, 8, 0.42, up=(1, 0, 0)), "strap")


def robot_batteries():
    """Two AA cells, terminals up, held together with duct tape."""
    s = Shape()
    r_, cy, cx = 0.37, -0.42, 0.375
    for x in (-1, 1):
        s.add(*lathe([(0, -0.82), (0.3, -0.82), (0.345, -0.8), (r_, -0.76), (r_, 0.66), (0.35, 0.7), (0.31, 0.71), (0.29, 0.69), (0, 0.69)], 30), "cell", at=(x * cx, cy, 0))
        s.add(*lathe([(0, 0.66), (0.13, 0.67), (0.13, 0.79), (0.11, 0.82), (0, 0.83)], 18), "steel", at=(x * cx, cy, 0))
    # Tape: a loop round both cells, twice, with a torn end lifting off.
    a = np.arange(40) / 40 * math.tau
    loop = np.column_stack([np.cos(a) * (r_ + 0.022) + np.sign(np.cos(a)) * cx, np.sin(a) * (r_ + 0.022) + cy])
    for z, h, k in ((0.3, 0.15, 1.0), (-0.47, 0.17, 1.012)):
        c = np.array([0, cy])
        q = c + (loop - c) * k
        s.add(*grid(np.array([np.column_stack([q * (1, 1) if j else q, np.full(40, z + dz + 0.012 * np.sin(5 * a + z))]) for j, dz in enumerate((-h, h))])), "tape")
    s.add(*blob(0.3, 0.035, 0.27, 0.3, 14, 6), "tape", at=(0.12, cy - r_ - 0.07, -0.47), rot=(0.0, 0.08, -0.32))
    straps(s)
    # A flat 'AA' and a plus, on the side that faces away from the back.
    letter = lambda c: [(c - 0.11, -0.12, c, 0.13), (c, 0.13, c + 0.11, -0.12), (c - 0.065, -0.045, c + 0.065, -0.045)]

    def label(p, n, rgb, rough, metal, h, glow):
        side = np.where(p[:, 0] > 0, 1, -1)
        u = np.arctan2(p[:, 0] - side * cx, -(p[:, 1] - cy)) * r_
        z = p[:, 2]
        body = np.hypot(p[:, 0] - side * cx, p[:, 1] - cy) > r_ - 0.01
        blue = (body & (z > -0.28) & (z < 0.12))[:, None]
        t = smooth(-0.28, 0.12, z)[:, None]
        rgb = np.where(blue, hexrgb("1C6FC4") * (1 - t) + hexrgb("39A9EE") * t, rgb)
        edge = (body & (np.minimum(np.abs(z - 0.12), np.abs(z + 0.28)) < 0.014))[:, None]
        rgb = np.where(edge, hexrgb("F4F6F8"), rgb)
        aa = marks(u, z + 0.09, letter(-0.13) + letter(0.13), 0.036) * body[:, None]
        rgb = rgb * (1 - aa) + aa
        plus = marks(u, z - 0.55, [(-0.07, 0, 0.07, 0), (0, -0.07, 0, 0.07)], 0.022) * body[:, None]
        rgb = rgb * (1 - plus) + hexrgb("17171C") * plus
        ink = np.where(blue[:, 0], 0.35, metal) * (1 - aa[:, 0]) * (1 - plus[:, 0])
        return rgb, rough, ink, h, glow

    cell = zone("C9CDD4", "A4A9B2", rough=0.3, rough2=0.38, metal=0.9, pattern="brushed", scale=6, bump=0.001, paint=label)
    return s, dict(cell=cell, steel=steel(), tape=zone("8B8F96", "6C7077", rough=0.55, rough2=0.7, metal=0.25, pattern="felt", scale=9, bump=0.01), strap=rubber("2B2B33"))


def wizard_grimoire():
    """A heavy spellbook strapped to the back, cover outward, spine to the left as you look at it."""
    s = Shape()
    book = Shape()
    book.add(*blob(1.12, 0.32, 1.44, 0.07, 16, 6), "pages", at=(0.03, -0.27, 0))
    for y in (-0.47, -0.08):
        book.add(*blob(1.26, 0.09, 1.6, 0.1, 16, 6), "leather", at=(0.03, y, 0))
    book.add(*blob(0.24, 0.48, 1.6, 0.45, 16, 8), "leather", at=(-0.57, -0.275, 0))
    for z in (-0.52, -0.18, 0.18, 0.52):
        book.add(*blob(0.27, 0.51, 0.09, 0.5, 12, 6), "gold", at=(-0.57, -0.275, z))
    back = outward(-math.pi / 2)
    for x, z in ((0.53, 0.67), (0.53, -0.67), (-0.33, 0.67), (-0.33, -0.67)):
        book.add(*blob(0.26, 0.13, 0.26, 0.2, 10, 6), "gold", at=(x, -0.47, z))
    book.add(*ring(0.37, 0.032, 28, 6), "gold", at=(0.1, -0.52, 0), rot=(math.pi / 2, 0, 0))
    book.add(*plate(star(5, 0.33, 0.145), 0.07, 0.015), "gold", at=(0.1, -0.52, 0), rot=back)
    book.add(*blob(0.2, 0.12, 0.2, 1, 12, 8), "gem", at=(0.1, -0.56, 0))
    for z in (-0.4, 0.4):
        book.add(*blob(0.09, 0.5, 0.15, 0.3, 10, 6), "gold", at=(0.665, -0.275, z))
    # Ribbon bookmark
    book.add(*tube([(0.2, -0.27, -0.6), (0.21, -0.28, -0.82), (0.17, -0.31, -1.0), (0.22, -0.3, -1.14)], [0.07, 0.07, 0.07, 0.06], 8, 0.25, up=(0, 1, 0)), "ribbon")
    book.warp(lambda p: np.column_stack([p[:, 0] + 0.09 * p[:, 2], p[:, 1] - 0.03, p[:, 2] - 0.09 * p[:, 0]]))
    s.v, s.f, s.z = book.v, book.f, book.z
    straps(s)

    def paper(p, n, rgb, rough, metal, h, glow):
        line = 0.5 + 0.5 * np.sin(p[:, 1] * 150)
        return rgb * (0.82 + 0.18 * line[:, None]), rough, metal, h + 0.006 * line, glow

    leather = zone("4A2370", "34174F", rough=0.6, pattern="leather", scale=15, bump=0.004)
    return s, dict(pages=zone("F2E4C0", "DCC691", rough=0.9, pattern="soft", scale=3, bump=0.002, paint=paper), leather=leather, gold=gold(), gem=zone("C78BFF", "8E4DE0", rough=0.12, pattern="soft", scale=6, bump=0.001, glow=0.7), ribbon=zone("B3122A", rough=0.7, pattern="felt", scale=8, bump=0.003), strap=zone("3A2216", rough=0.8, pattern="leather", scale=8, bump=0.006))


def caveman_cape():
    """A short deer-pelt cape: spotted back, pale edges, forelegs hanging over the shoulders."""

    def pelt(u, v):
        k = 2 * u - 1
        wide = 0.98 + 0.1 * np.sin(v * math.pi) - 0.04 * (1 - v)
        hem = -0.72 - 0.26 * np.exp(-(((np.abs(k) - 0.84) / 0.15) ** 2)) - 0.1 * np.exp(-((k / 0.2) ** 2)) + 0.025 * np.sin(k * 21)
        over = smooth(0.84, 1.0, v)
        z = hem + (0.88 - hem) * np.minimum(v / 0.88, 1) + 0.03 * over
        drop = (1 - v) ** 0.8
        y = -0.05 - 0.24 * drop + 0.05 * np.sin(k * 9.5) * drop + 0.42 * over
        return k * wide, y, z

    s = Shape().add(*sheet(33, 21, pelt, 0.085), "pelt")
    collar = [(x, 0.05 + 0.1 * abs(x), 0.92 - 0.05 * x * x) for x in np.linspace(-0.98, 0.98, 15)]
    s.add(*tube(collar, [0.1] + [0.15] * 13 + [0.1], 12, 0.8), "ruff", warp=lambda p: p + 0.022 * np.sin(p[:, [1, 2, 0]] * 31))
    for x in (-1, 1):
        leg = [(x * 0.62, 0.2, 0.93), (x * 0.62, 0.7, 0.93), (x * 0.6, 1.02, 0.84), (x * 0.55, 1.1, 0.55), (x * 0.5, 1.1, 0.24)]
        s.add(*tube(leg, [0.15, 0.13, 0.115, 0.095, 0.085], 12), "pelt")
        s.add(*blob(0.19, 0.2, 0.2, 0.7, 12, 8), "hoof", at=(x * 0.49, 1.1, 0.16))
    s.add(*blob(0.24, 0.16, 0.4, 0.95, 14, 8), "ruff", at=(0, -0.4, -0.84), rot=(0.3, 0, 0))

    def fawn(p, n, rgb, rough, metal, h, glow):
        onback = p[:, 1] < 0.25
        d, _ = cells(p * (3.6, 0.6, 3.6), 61)
        spot = smooth(0.25, 0.2, d) * smooth(0.82, 0.7, np.abs(p[:, 0])) * (np.abs(p[:, 0]) > 0.1) * onback
        spine = smooth(0.1, 0.04, np.abs(p[:, 0]) + 0.05 * (fbm(p * 5, 2, 4) - 0.5)) * onback
        rgb = rgb * (1 - 0.45 * spine[:, None])
        pale = np.maximum(spot, smooth(0.86, 1.0, np.abs(p[:, 0])) * onback * 0.8)[:, None]
        return rgb * (1 - pale) + hexrgb("F3E3C3") * pale, rough, metal, h, glow

    pelt_zone = zone("A66A38", "7E4B25", rough=0.95, pattern="fur", scale=5, bump=0.016, paint=fawn)
    return s, dict(pelt=pelt_zone, ruff=zone("EBD9B6", "C9AE80", rough=0.97, pattern="fur", scale=6, bump=0.02), hoof=zone("2E211C", rough=0.45, pattern="soft", scale=5, bump=0.003))


# --- Boots -----------------------------------------------------------------------------------------------------
# A 1 x 1 stud foot, sole at z = 0. The cuff swallows the ankle so blocky and slim feet both look dressed.


def shoe(sections, seg=32):
    """A loft squared off enough that the corners of a block leg stay inside."""
    return loft([(*q[:5], q[5] * 0.6) for q in sections], seg)


def upper(w, toe, cuff):
    k = cuff / 0.66
    return [(0.05, 0, toe / 2, w - 0.02, 0.54 + toe / 2, 0.62), (0.2, 0, toe / 2, w + 0.01, 0.56 + toe / 2, 0.64), (0.31, 0, toe / 2 - 0.02, w, 0.52 + toe / 2, 0.66), (0.4 * k, 0, 0.0, w - 0.01, 0.54, 0.68), (0.52 * k, 0, -0.01, w - 0.005, 0.54, 0.68), (cuff, 0, -0.01, w, 0.545, 0.68)]


def boot(zone_name="upper", cuff=0.66, toe=0.2, puff=0.0):
    s = Shape()
    w = 0.545 + puff
    s.add(*shoe([(-0.05, 0, 0.04 + toe / 2, w + 0.0, 0.56 + toe / 2, 0.62), (-0.02, 0, 0.04 + toe / 2, w + 0.04, 0.6 + toe / 2, 0.62), (0.07, 0, 0.04 + toe / 2, w + 0.04, 0.6 + toe / 2, 0.62), (0.1, 0, 0.04 + toe / 2, w, 0.56 + toe / 2, 0.62)], 28), "sole")
    s.add(*shoe(upper(w, toe, cuff), 28), zone_name)
    return s, w


def on_boot(sections, i, z, lift):
    """A point `lift` studs off the boot's side at height z, by the ring vertex `i` of 28. Laces and stitches laid through
    these run parallel to the faces, so they cannot cut in at the corners."""
    rows = np.array(sections)
    _, cy, hx, hy, k = (np.interp(z, rows[:, 0], rows[:, c]) for c in range(1, 6))
    e = lambda v: np.sign(v) * abs(v) ** (k * 0.6)
    a = i / 28 * math.tau
    return ((hx + lift) * e(math.cos(a)), cy + (hy + lift) * e(math.sin(a)), z)


def wizard_boot():
    s, w = boot("felt", 0.62, 0.16)
    # The toe runs forward, sweeps up and hooks back over itself. The bend stays wider than the felt is thick.
    keys = np.array([(0.42, 0.2), (0.72, 0.17), (1.0, 0.2), (1.2, 0.36), (1.24, 0.6), (1.1, 0.79), (0.92, 0.78)])
    t = np.linspace(0, len(keys) - 1, 25)
    path = []
    for q in t:
        i = min(int(q), len(keys) - 2)
        f = q - i
        a, b, c, d = (keys[np.clip(i + o, 0, len(keys) - 1)] for o in (-1, 0, 1, 2))
        y, z = 0.5 * (2 * b + f * (c - a) + f**2 * (2 * a - 5 * b + 4 * c - d) + f**3 * (3 * b - a - 3 * c + d))
        path.append((0, y, z))
    s.add(*tube(path, list(0.19 * (1 - t / t[-1]) ** 0.75 + 0.032), 14), "felt")
    # The charm hangs from the tip on a small loop, clear of the shoe below it.
    s.add(*ring(0.05, 0.016, 14, 6), "gold", at=(0, 0.915, 0.71), rot=(0, math.pi / 2, 0))
    s.add(*plate(star(5, 0.13, 0.06), 0.055, 0.012), "gold", at=(0, 0.915, 0.545), rot=outward(0))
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
    # The hat's stitches, across the instep.
    row = np.array(upper(w, 0.2, 0.56))

    def front(x, z, lift=0.008):  # on the boot's rounded-square front, wherever it is at that height
        cy, hx, hy = (np.interp(z, row[:, 0], row[:, c]) for c in (2, 3, 4))
        return (x, cy + hy * (1 - (abs(x) / hx) ** 5) ** 0.2 + lift, z)

    s.add(*tube([front(x, 0.42) for x in np.linspace(-0.36, 0.36, 7)], 0.018, 6), "stitch")
    for x in (-0.27, -0.09, 0.09, 0.27):
        s.add(*tube([front(x, 0.34), front(x, 0.42, 0.022), front(x, 0.5)], 0.022, 6), "stitch")
    return s, dict(sole=rubber("23222C"), hide=undead(), toe=undead(), nail=zone("D9CFA0", rough=0.5), stitch=thread())


def caveman_boot():
    s, w = boot("fur", 0.6, 0.12, 0.02)
    s.warp(lambda p: np.where((p[:, 2:3] > 0.15), shaggy(0.018, 11)(p), p))
    for i in range(16):
        a = math.tau * i / 16
        s.add(*cone(0.24, 0.12, 6), "fur", at=(0.56 * math.cos(a), 0.54 * math.sin(a), 0.56), rot=aim((math.cos(a) * 0.45, math.sin(a) * 0.45, 1)))
    # Two thongs wound right round the boot, crossing on the instep and at the heel, tied with a bone toggle.
    side = upper(w, 0.12, 0.6)
    for k in (-1, 1):
        wind = [on_boot(side, i, 0.4 + k * 0.085 * math.cos(i / 28 * math.tau), 0.045) for i in range(29)]
        s.add(*tube(wind, 0.036, 8), "strap")
    s.add(*tube([(-0.15, 0.625, 0.4), (0, 0.635, 0.4), (0.15, 0.625, 0.4)], 0.05, 8), "bone")
    for x in (-0.16, 0.16):
        s.add(*blob(0.13, 0.12, 0.14, 1, 10, 6), "bone", at=(x, 0.625, 0.4))
    return s, dict(sole=zone("6E4526", rough=0.85, pattern="leather", scale=6, bump=0.008), fur=fur(), strap=zone("6E4526", "4A2C17", rough=0.8, pattern="leather", scale=8, bump=0.006), bone=bone())


def robot_boot():
    """A running-blade prosthetic foot: metal ankle housing, split carbon toe, and a rocket on each side of the heel."""
    s = Shape()
    w = 0.56
    s.add(*shoe([(0.0, 0, -0.02, w - 0.04, 0.5, 0.6), (0.05, 0, -0.02, w, 0.545, 0.6), (0.34, 0, -0.02, w, 0.545, 0.6), (0.46, 0, -0.02, w - 0.015, 0.525, 0.65), (0.56, 0, -0.01, w - 0.015, 0.525, 0.65)], 28), "metal")
    s.add(*shoe([(0.53, 0, -0.01, w - 0.01, 0.53, 0.65), (0.56, 0, -0.01, w + 0.03, 0.57, 0.65), (0.67, 0, -0.01, w + 0.03, 0.57, 0.65), (0.7, 0, -0.01, w - 0.01, 0.53, 0.65)], 28), "dark")
    s.add(*shoe([(0.6, 0, -0.01, w + 0.0, 0.54, 0.65), (0.605, 0, -0.01, w + 0.042, 0.582, 0.65), (0.635, 0, -0.01, w + 0.042, 0.582, 0.65), (0.64, 0, -0.01, w, 0.54, 0.65)], 28), "accent")
    forward = (-math.pi / 2, 0, 0)  # loft axis Z to +Y, ring Y to -Z
    for x in (-1, 1):
        # Split toe: two sprung carbon blades that dip to the ground and lift at the tip.
        blade = [(0.3, x * 0.27, -0.2, 0.24, 0.1, 0.6), (0.5, x * 0.27, -0.16, 0.245, 0.085, 0.6), (0.72, x * 0.265, -0.09, 0.235, 0.07, 0.6), (0.92, x * 0.255, -0.075, 0.2, 0.06, 0.7), (1.06, x * 0.24, -0.11, 0.13, 0.045, 0.8), (1.12, x * 0.235, -0.13, 0.06, 0.03, 0.9)]
        s.add(*loft(blade, 12), "carbon", rot=forward)
        s.add(*lathe([(0, 0), (0.095, 0), (0.095, 0.025), (0, 0.025)], 12), "metal", at=(x * 0.265, 0.7, 0.15), rot=(-0.3, 0, 0))
        s.add(*lathe([(0, 0), (0.062, 0), (0.062, 0.07), (0.045, 0.08), (0, 0.08)], 6), "metal", at=(x * 0.265, 0.7, 0.16), rot=(-0.3, 0, 0))
        for y in (0.68, 0.8, 0.92):
            s.add(*blob(0.4, 0.07, 0.07, 0.35, 8, 4), "sole", at=(x * 0.26, y, 0.0))
        # Ankle actuator
        side = (0, x * math.pi / 2, 0)
        s.add(*lathe([(0, -0.05), (0.21, -0.05), (0.22, 0.0), (0.2, 0.035), (0.13, 0.035), (0, 0.035)], 16), "metal", at=(x * w, 0.08, 0.3), rot=side)
        s.add(*lathe([(0, 0.0), (0.115, 0.0), (0.115, 0.055), (0.09, 0.065), (0, 0.065)], 12), "dark", at=(x * w, 0.08, 0.3), rot=side)
        # Rockets sit at the two heel corners, so a pair of feet side by side never collide.
        at = (x * 0.37, -0.68, 0.0)
        s.add(*lathe([(0, 0.24), (0.12, 0.24), (0.15, 0.3), (0.15, 0.74), (0.13, 0.78), (0, 0.78)], 14), "white", at=at)
        s.add(*lathe([(0, 0.76), (0.15, 0.76), (0.13, 0.88), (0.075, 1.0), (0, 1.06)], 14), "accent", at=at)
        s.add(*ring(0.15, 0.022, 14, 4), "accent", at=(at[0], at[1], 0.42))
        s.add(*lathe([(0, 0.27), (0.075, 0.27), (0.085, 0.2), (0.15, 0.04), (0.125, 0.04), (0.06, 0.17), (0, 0.17)], 14), "dark", at=at)
        s.add(*blob(0.15, 0.15, 0.06, 1, 10, 4), "burner", at=(at[0], at[1], 0.15))
        s.add(*blob(0.16, 0.24, 0.16, 0.4, 8, 4), "dark", at=(x * 0.36, -0.55, 0.5))
        s.add(*plate([(0, -0.14), (0.15, -0.2), (0.15, -0.06), (0, 0.14)], 0.035, 0.006), "accent", at=(at[0], at[1] - 0.14, 0.42), rot=(math.pi / 2, 0, -math.pi / 2))
    s.add(*blob(0.9, 0.5, 0.09, 0.35, 16, 6), "sole", at=(0, -0.25, 0.0))
    metal = zone("AEB8C6", "8490A2", rough=0.3, rough2=0.42, metal=0.7, pattern="brushed", scale=7, bump=0.002)

    def weave(p, n, rgb, rough, metal_, h, glow):
        k = ((np.floor(p[:, 0] * 26) + np.floor(p[:, 1] * 26)) % 2)[:, None]
        streak = smooth(0.03, 0.02, np.abs(np.abs(p[:, 0]) - 0.36 + 0.12 * (p[:, 1] - 0.6)))[:, None] * (p[:, 1:2] > 0.62)
        return rgb * (0.85 + 0.35 * k) * (1 - streak) + hexrgb("D7DADF") * streak, rough, metal_, h, glow

    return s, dict(metal=metal, dark=gunmetal(), carbon=zone("23242A", "191A1F", rough=0.32, pattern="soft", scale=4, bump=0.001, paint=weave), accent=amber(), white=slate(), burner=zone(CYAN, "D9F6FF", rough=0.6, pattern="soft", scale=8, bump=0.001, glow=1.0), sole=rubber("22222A"))


STYLES = ["Robot", "Hedgehog", "Astronaut", "Wizard", "Zombie", "Caveman"]
GEAR = {
    "Robot_Batteries": robot_batteries,
    "Hedgehog_Quills": hedgehog_quills,
    "Astronaut_Pack": astronaut_pack,
    "Wizard_Grimoire": wizard_grimoire,
    "Zombie_Grave": zombie_grave,
    "Caveman_Cape": caveman_cape,
    "Caveman_Pauldron": caveman_pauldron,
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
