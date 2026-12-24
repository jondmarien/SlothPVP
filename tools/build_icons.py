"""Game mode icons: an eye in a frame for each Sin, sculpted and rendered as transparent PNGs.

Base games (Greed, Wrath, Lust) and Sloth get a glossy frame. Their Demon Time versions (Gluttony, Pride, Envy, and
SlothMidnight) get cracked, horned stone. Every Sin has its own symbol and its colour from Theme.games. The apple and the
lightning bolt are the game's own models from assets/source/modes, so run tools/build_modes.py first.

Usage: python -I tools/build_icons.py [--only Greed,Envy] [--size 1024] [--samples 96] [--out folder]
Needs numpy, scipy and Pillow beside bpy. Writes assets/icons/<name>.png.
"""

import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy
from mathutils import Matrix, Vector
from meshkit import SOURCE, blob, cells, fbm, grid, hexrgb, lathe, reset, smooth, tube

ROOT = Path(__file__).resolve().parent.parent
VIEW = 2.84  # studs across the picture; the frame is 2 wide
TAU = math.tau


# --- Scene -----------------------------------------------------------------------------------------------------


def linear(c):
    c = np.clip(np.asarray(c, float), 0, 1)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def material(name, rough, metal, coat, glow):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]
    c = n.new("ShaderNodeAttribute")
    c.attribute_name = "paint"
    l.new(c.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Coat Roughness"].default_value = 0.08
    if glow:
        e = n.new("ShaderNodeAttribute")
        e.attribute_name = "heat"
        l.new(e.outputs["Color"], b.inputs["Emission Color"])
        b.inputs["Emission Strength"].default_value = 1.0
    return m


def add(name, v, f, color, rough=0.4, metal=0.0, coat=0.0, glow=None, flat=False):
    """A mesh painted per vertex. `color` is sRGB, one or one per vertex; `glow` is emitted light in the same form."""
    v = np.asarray(v, float)
    me = bpy.data.meshes.new(name)
    me.from_pydata(v.tolist(), [], [tuple(map(int, q)) for q in f])
    me.update()

    def attribute(key, c, gain=1.0):
        c = np.broadcast_to(np.asarray(c, float), (len(v), 3))
        a = me.color_attributes.new(key, "FLOAT_COLOR", "POINT")
        a.data.foreach_set("color", np.column_stack([linear(c) * gain, np.ones(len(v))]).astype("f").ravel())

    attribute("paint", color)
    if glow is not None:
        c, k = glow
        a = me.color_attributes.new("heat", "FLOAT_COLOR", "POINT")
        k = np.broadcast_to(np.asarray(k, float), (len(v),))[:, None]
        c = linear(np.broadcast_to(np.asarray(c, float), (len(v), 3)))
        a.data.foreach_set("color", np.column_stack([c * k, np.ones(len(v))]).astype("f").ravel())
    me.polygons.foreach_set("use_smooth", [not flat] * len(me.polygons))
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    me.materials.append(material(name, rough, metal, coat, glow is not None))
    return o


def area(name, at, size, watts, color=(1, 1, 1), to=(0, 0, 0)):
    d = bpy.data.lights.new(name, "AREA")
    d.shape = "DISK"
    d.size, d.energy, d.color = size, watts, color
    o = bpy.data.objects.new(name, d)
    o.location = at
    o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)


def stage(tint, dark):
    """Camera straight down the Z axis, a big soft key from the top left, and a coloured rim from below."""
    sc = bpy.context.scene
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.type, cam.data.ortho_scale = "ORTHO", VIEW
    cam.location = (0, 0, 10)
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.world = sc.world or bpy.data.worlds.new("World")
    sc.world.use_nodes = True
    bg = sc.world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (*linear((0.62, 0.6, 0.72)), 1)
    bg.inputs[1].default_value = 0.32 if dark else 0.85
    area("Key", (-2.6, 3.4, 4.2), 2.2, 210 if dark else 270)
    area("Top", (0.6, 4.2, 1.6), 1.6, 90)
    area("Rim", (2.8, -2.6, 1.7), 1.8, 150 if dark else 70, tuple(linear(tint)))


# --- Shapes ----------------------------------------------------------------------------------------------------


def rounded(half, r, n=60):
    """A rounded square, counterclockwise, n points to a corner."""
    pts = []
    for k, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        a = k * TAU / 4 + np.linspace(0, TAU / 4, n)
        pts.append(np.column_stack([sx * (half - r) + r * np.cos(a), sy * (half - r) + r * np.sin(a)]))
        # Points along the straight edge too, so painting and denting have something to hold on to.
        nxt = ((-1, 1), (-1, -1), (1, -1), (1, 1))[k]
        b = a[-1]
        end = np.array([nxt[0] * (half - r) + r * np.cos(b), nxt[1] * (half - r) + r * np.sin(b)])
        t = np.linspace(0, 1, n * 2 + 2)[1:-1, None]
        pts.append(pts[-1][-1] * (1 - t) + end * t)
    return np.vstack(pts)


def sweep(half, r, profile, n=60):
    """A frame: the profile (inset, height) carried round a rounded square."""
    rings = [np.column_stack([rounded(half - o, max(r - o, 0.03), n), np.full(n * 12, z)]) for o, z in profile]
    m = len(rings[0])
    v = np.vstack(rings)
    f = [(i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j) for i in range(len(rings) - 1) for j in range(m)]
    return v, f


def lattice(xs, ys, z, keep=None):
    """A height field over a grid. `keep` drops the cells whose corners are not all wanted."""
    X, Y = np.meshgrid(xs, ys)
    n, m = X.shape
    i = np.arange(n * m).reshape(n, m)
    q = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
    v = np.column_stack([X.ravel(), Y.ravel(), z.ravel()])
    if keep is None:
        return v, q
    q = q[keep.ravel()[q].all(1)]
    used, back = np.unique(q, return_inverse=True)
    return v[used], back.reshape(-1, 4), used


def drawn(paint, span, res=420, over=3):
    """Rasterise paint(draw, to_pixels) over a square `span` wide. Returns the axes and the distance inside the shape."""
    big = res * over
    im = Image.new("L", (big, big), 0)
    px = lambda p: [((x / span + 0.5) * big, (0.5 - y / span) * big) for x, y in p]
    paint(ImageDraw.Draw(im), px, big / span)
    a = np.asarray(im)[::-1] > 127
    d = ndimage.gaussian_filter(ndimage.distance_transform_edt(a) - ndimage.distance_transform_edt(~a), over * 0.8)
    d = d[over // 2 :: over, over // 2 :: over] * span / big
    axis = ((np.arange(res) * over + over // 2 + 0.5) / big - 0.5) * span
    return axis, d


def puffy(name, paint, span, at, height, width, color, spin=0.0, lift=0.0, **look):
    """Inflate a drawn shape. `color` and glow may be functions of (x, y, d), d the distance in from its edge."""
    axis, d = drawn(paint, span)
    k = np.clip(d / width, 0, 1)
    z = height * np.sqrt(1 - (1 - k) ** 2) + lift
    v, f, used = lattice(axis, axis, z, d > 0)
    x, y, e = v[:, 0], v[:, 1], d.ravel()[used]
    if callable(color):
        color = color(x, y, e)
    if callable(look.get("glow")):
        look["glow"] = look["glow"](x, y, e)
    m = np.array(Matrix.Rotation(spin, 3, "Z"))
    return add(name, v @ m.T + np.asarray(at, float), f, color, **look)


def curve(points, n):
    """A smooth line through the points (Catmull-Rom)."""
    p = np.asarray(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    t = np.linspace(0, len(p) - 3 - 1e-9, n)
    i = np.floor(t).astype(int)
    f = (t - i)[:, None]
    a, b, c, d = p[i], p[i + 1], p[i + 2], p[i + 3]
    return 0.5 * (2 * b + f * (c - a) + f**2 * (2 * a - 5 * b + 4 * c - d) + f**3 * (3 * b - a - 3 * c + d))


def mix(a, b, t):
    t = np.clip(np.asarray(t, float), 0, 1)[..., None]
    return np.asarray(a) * (1 - t) + np.asarray(b) * t


# --- The eye ---------------------------------------------------------------------------------------------------

INNER, OUTER = np.array([-0.69, -0.12]), np.array([0.69, 0.05])
_u = np.linspace(0, 1, 160)
_base = INNER + (OUTER - INNER) * _u[:, None]
UPPER = _base + np.column_stack([0 * _u, 0.47 * np.sin(np.pi * _u**0.9) ** 0.82])
LOWER = _base - np.column_stack([0 * _u, 0.31 * np.sin(np.pi * _u**1.12) ** 0.9])
N = 460
AXIS = np.linspace(-0.87, 0.87, N)


def lids():
    """Distance outside the eye opening (negative inside) and how much each point belongs to the upper lid."""
    axis, d = drawn(lambda dr, px, k: dr.polygon(px(np.vstack([UPPER, LOWER[::-1]])), fill=255), 1.76, 880, 2)
    X, Y = np.meshgrid(AXIS, AXIS)
    at = lambda q: (q / 1.76 + 0.5) * 880 - 0.5
    out = -ndimage.map_coordinates(d, [at(Y), at(X)], order=1, mode="nearest")
    middle = np.interp(X, _base[:, 0], _base[:, 1])
    return X, Y, out, smooth(-0.08, 0.08, Y - middle)


def skin(dark):
    """The panel's relief: rolled lids round the opening, a crease above, a soft bag below and a brow."""
    X, Y, out, up = lids()
    e = np.clip(out, 0, None)
    roll = lambda w, h: h * np.sqrt(1 - (1 - np.clip(e / w, 0, 1)) ** 2)
    crease = np.exp(-(((e - 0.17) / 0.028) ** 2))
    upper = roll(0.08, 0.2) - 0.1 * crease + 0.07 * np.exp(-(((e - 0.29) / 0.1) ** 2)) - 0.16 * smooth(0.3, 0.6, e)
    lower = roll(0.07, 0.15) - 0.05 * np.exp(-(((e - 0.14) / 0.03) ** 2)) - 0.12 * smooth(0.12, 0.45, e)
    z = lower * (1 - up) + upper * up - 0.03
    # Sink toward the frame, which must sit proud of the skin all the way round.
    edge = np.maximum(np.abs(X), np.abs(Y))
    z = np.where(edge > 0.68, z * smooth(0.83, 0.7, edge) - 0.06 * smooth(0.7, 0.83, edge), z)
    return X, Y, out, up, np.where(out < 0, -0.03 + np.clip(out * 9, -0.6, 0), z)


def eyeball(white, shade, vein, dark):
    v, f = blob(1.72, 1.36, 1.3, 1, 180, 90)
    v = np.asarray(v) + (0, 0, -0.6)
    x, y = v[:, 0], v[:, 1]
    p = np.column_stack([x * 4.2, y * 7.5, np.zeros(len(x))])
    line = np.abs(fbm(p, 4, 7) - 0.5)
    reach = smooth(0.3, 0.62, np.abs(x))
    k = smooth(0.03, 0.004, line) * reach * smooth(0.45, 0.6, fbm(p * 0.6, 2, 17))
    c = mix(hexrgb(white), hexrgb(shade), smooth(0.2, 0.75, np.abs(x)) * 0.8 + smooth(0.0, 0.4, y) * 0.5)
    c = mix(c, hexrgb(vein), k * (1.0 if dark else 0.55))
    add("Eyeball", v, f, c, rough=0.12, coat=0.6, glow=(hexrgb(vein), k * 0.9) if dark else (c, 0.34))
    # Tear duct.
    dv, df = blob(0.15, 0.1, 0.1, 1, 24, 14)
    add("Duct", np.asarray(dv) + (*(INNER + (0.075, 0.0)), -0.1), df, hexrgb("3A1512" if dark else "D9796F"), rough=0.2, coat=0.6)


def iris(inner, outer, rim, r=0.33, glow=0.0, at=(0.0, 0.015)):
    """A dished disc of fibres with a dark ring round it."""
    rr = np.linspace(0, 1, 60)
    a = np.linspace(0, TAU, 300, endpoint=False)
    v, f = grid(np.array([np.column_stack([np.cos(a) * r * q, np.sin(a) * r * q, np.full(300, 0.065 - 0.02 * q * q)]) for q in rr[1:]]), (0, 0, 0.066), None)
    v = np.asarray(v)
    q, t = np.hypot(v[:, 0], v[:, 1]) / r, np.arctan2(v[:, 1], v[:, 0])
    fibre = fbm(np.column_stack([np.cos(t) * 9, np.sin(t) * 9, q * 1.4]), 3, 5)
    c = mix(hexrgb(inner), hexrgb(outer), np.clip(q * 0.9 + (fibre - 0.5) * 1.3, 0, 1))
    c = mix(c, hexrgb(rim), smooth(0.84, 0.97, q))
    v += (*at, 0)
    add("Iris", v, f, c, rough=0.18, coat=0.8, glow=(c, glow * (1 - smooth(0.8, 0.96, q))) if glow else None)


def glint(x, y, w, h, z=0.34, tilt=0.5, k=5.0):
    v, f = blob(w, h, 0.01, 1, 24, 8)
    m = np.array(Matrix.Rotation(tilt, 3, "Z"))
    add("Glint", np.asarray(v) @ m.T + (x, y, z), f, (1, 1, 1), glow=((1, 1, 1), k))


def lashes(color, upper, lower=0, length=0.24, seed=3):
    rng = np.random.default_rng(seed)
    for line, n, sign, size in ((UPPER, upper, 1, 1.0), (LOWER, lower, -1, 0.5)):
        for i in range(n):
            u = 0.12 + 0.84 * (i + 0.5) / n + rng.uniform(-0.01, 0.01)
            k = int(u * (len(line) - 1))
            p = line[k]
            # Fan out from the middle and sweep toward the outer corner, longest there.
            d = np.array([(u - 0.42) * 1.5 + 0.12, sign * 0.95])
            d /= np.linalg.norm(d)
            s = length * size * (0.62 + 0.62 * u) * rng.uniform(0.9, 1.1)
            bend = np.array([0.35 * s, 0.05 * s * sign])
            path = [(*(p - d * 0.02), 0.13), (*(p + d * s * 0.5), 0.27), (*(p + d * s + bend), 0.3)]
            q = curve(path, 14)
            add("Lash", *tube(q, 0.017 * (1 - np.linspace(0, 1, 14) ** 1.4 * 0.95), 8), hexrgb(color), rough=0.35)


# --- Panels and frames -----------------------------------------------------------------------------------------


def glossy(face, shade, light, frame, rimlight):
    """Standard tier: satin skin in a polished frame."""
    X, Y, out, up, z = skin(False)
    v, f = lattice(AXIS, AXIS, z)
    e, uu, x, y = out.ravel(), up.ravel(), X.ravel(), Y.ravel()
    t = smooth(0.25, 0.95, np.hypot(x * 0.8, y)) * 0.55 + 0.75 * np.exp(-(((e - 0.17) / 0.04) ** 2)) * uu
    c = mix(hexrgb(face), hexrgb(shade), t)
    c = mix(c, hexrgb(light), 0.6 * np.exp(-(((e - 0.09) / 0.045) ** 2)) + 0.3 * np.exp(-(((e - 0.32) / 0.09) ** 2)) * uu)
    c = mix(c, hexrgb(shade) * 0.35, smooth(0.028, 0.004, e))
    add("Skin", v, f, c, rough=0.36, coat=0.3)
    ring = [(0, -0.3), (0, 0.06), (0.012, 0.13), (0.035, 0.175), (0.07, 0.19), (0.1, 0.185), (0.112, 0.16), (0.122, 0.16), (0.134, 0.18), (0.16, 0.17), (0.182, 0.12), (0.19, -0.12)]
    v, f = sweep(1.0, 0.36, ring)
    k = smooth(-1, 1, (v[:, 1] - v[:, 0]) / 1.6)
    c = mix(hexrgb(frame), hexrgb(rimlight), k * 0.7)
    o = np.repeat([q[0] for q in ring], len(v) // len(ring))
    c = mix(c, hexrgb(frame) * 0.55, smooth(0.012, 0.0, np.abs(o - 0.117)) * 0.8)
    add("Frame", v, f, c, rough=0.2, metal=0.25, coat=0.9)


def cracks(p, scale, width, seed, gate=0.48):
    """How deep in a glowing crack each point is, 0-1, and the raw plate pattern."""
    q = p + 0.09 * np.column_stack([fbm(p * 5, 3, seed + 1), fbm(p * 5, 3, seed + 2), 0 * p[:, 0]])
    d1, d2 = cells(q * scale, seed)
    open_ = smooth(gate, gate + 0.12, fbm(p * 1.7, 3, seed + 9))
    return smooth(width, width * 0.25, d2 - d1) * open_, d2 - d1


def stone(accent, hot, face="34323A", low="17161B", scales=False, seed=11):
    """Demon Time tier: split rock with light in the cracks, claws round the frame and a horn at each corner."""
    X, Y, out, up, z = skin(True)
    e = out.ravel()
    p = np.column_stack([X.ravel(), Y.ravel(), np.zeros(X.size)])
    k, plate = cracks(p, 3.1, 0.05, seed)
    k *= smooth(0.1, 0.2, e)
    z = z.ravel() + (0.022 * smooth(0.0, 0.12, plate) - 0.05 * k + 0.02 * (fbm(p * 7, 4, seed) - 0.5)) * smooth(0.07, 0.2, e)
    tone = np.clip(fbm(p * 4, 4, seed + 3) * 0.9 + 0.35 * np.exp(-(((e - 0.1) / 0.05) ** 2)), 0, 1)
    c = mix(hexrgb(low), hexrgb(face), tone)
    if scales:
        # Overlapping serpent scales, fading in away from the lids.
        gx, gy = p[:, 0] * 9.5, p[:, 1] * 8.5
        row = np.floor(gy)
        cx = np.floor(gx + 0.5 * (row % 2)) + 0.5 - 0.5 * (row % 2)
        s = np.hypot(gx - cx, (gy - row - 0.72) * 0.95)
        s = np.clip(s / 0.62, 0, 1)
        m = smooth(0.09, 0.2, e)
        z += m * 0.035 * (1 - s**2)
        c = mix(c, mix(hexrgb("3D5A2C"), hexrgb("10170D"), smooth(0.45, 1.0, s)), m * 0.85)
    c = mix(c, hexrgb(accent) * 0.6, k)
    # Heat leaks out of the eye onto its lids.
    warm = smooth(0.075, 0.0, e) * 0.5
    v, f = lattice(AXIS, AXIS, z.reshape(X.shape))
    add("Rock", v, f, c, rough=0.46, coat=0.15, glow=(mix(hexrgb(accent), hexrgb(hot), smooth(0.8, 1.0, k) * 0.7), k * 1.5 + warm * 0.6))
    ring = [(0, -0.3)] + [(o, h) for o, h in zip(np.linspace(0, 0.2, 26), np.interp(np.linspace(0, 0.2, 26), [0, 0.03, 0.075, 0.09, 0.105, 0.17, 0.2], [0.02, 0.17, 0.2, 0.15, 0.19, 0.17, 0.0]))]
    v, f = sweep(1.0, 0.3, ring, 90)
    k, plate = cracks(v * (1, 1, 0.4), 2.7, 0.045, seed + 20, 0.44)
    n = np.column_stack([v[:, 0], v[:, 1], 0 * v[:, 0]])
    chip = smooth(0.55, 0.75, fbm(v * 3.2, 3, seed + 30))
    v = v - n * (0.02 * chip + 0.012 * k)[:, None]
    v[:, 2] += 0.03 * smooth(0, 0.15, plate) - 0.045 * k - 0.05 * chip + 0.02 * (fbm(v * 9, 3, 4) - 0.5)
    c = mix(mix(hexrgb("1B1A20"), hexrgb("4A4852"), fbm(v * 4, 4, seed + 5)), hexrgb(accent) * 0.6, k)
    add("StoneFrame", v, f, c, rough=0.42, coat=0.2, glow=(mix(hexrgb(accent), hexrgb(hot), smooth(0.8, 1.0, k) * 0.7), k * 1.5))
    # Claws gripping the frame, each round a lit gem.
    for side in range(4):
        turn = Matrix.Rotation(side * TAU / 4, 3, "Z")
        for t in (-0.36, 0.36):
            m = np.array(turn).T
            for s in (-1, 1):
                q = curve([(t + s * 0.17, 1.03, 0.05), (t + s * 0.1, 0.99, 0.26), (t + s * 0.03, 0.9, 0.29), (t, 0.76, 0.17)], 18)
                add("Claw", np.asarray(tube(q, np.linspace(0.05, 0.006, 18), 10)[0]) @ m, tube(q, np.linspace(0.05, 0.006, 18), 10)[1], hexrgb("2A2930"), rough=0.32, coat=0.4)
            gem = np.array([(0, 0.075, 0), (-0.055, 0, 0), (0, -0.075, 0), (0.055, 0, 0), (0, 0, 0.06), (0, 0, -0.06)]) + (t, 0.945, 0.25)
            add("Gem", gem @ m, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5)], hexrgb(accent), rough=0.15, coat=1, glow=(hexrgb(accent), 1.6), flat=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            horn(sx, sy, accent)


def horn(sx, sy, accent):
    n = 90
    t = np.linspace(0, 1, n)
    q = curve([(0.7, 0.72, -0.12), (0.9, 0.82, 0.24), (1.1, 0.97, 0.36), (1.12, 1.16, 0.32), (1.0, 1.33, 0.26)], n)
    r = 0.175 * (1 - t) ** 0.8 + 0.004
    r *= 1 + 0.075 * (1 - t) * ((t * 13) % 1)
    v, f = tube(q, r, 28)
    v = np.asarray(v) * (sx, sy, 1)
    if sx * sy < 0:
        f = [g[::-1] for g in f]
    along = np.repeat(t, 28)[: len(v)]
    along = np.concatenate([along, np.ones(len(v) - len(along))])
    c = mix(hexrgb("26242B"), hexrgb("7D7885"), smooth(0.3, 1.0, along) * 0.8 + 0.25 * ((along * 13) % 1))
    warm = smooth(0.2, 0.08, along) * (0.4 + 0.6 * smooth(0.5, 0.0, (along * 13) % 1))
    add("Horn", v, f, c, rough=0.36, coat=0.35, glow=(hexrgb(accent), warm * 0.3))
    # A collar of broken rock round each base.
    rng = np.random.default_rng(int(sx * 2 + sy + 5))
    for i in range(9):
        a = i / 9 * TAU + rng.uniform(-0.2, 0.2)
        w = rng.uniform(0.09, 0.14)
        cv, cf = blob(w, w * rng.uniform(0.7, 1), w * 0.9, 0.5, 8, 6)
        m = np.array(Matrix.Rotation(rng.uniform(0, 3), 3, "Z") @ Matrix.Rotation(rng.uniform(0, 3), 3, "X"))
        at = (0.85 * sx + 0.18 * math.cos(a), 0.79 * sy + 0.17 * math.sin(a), 0.17)
        add("Rubble", np.asarray(cv) @ m.T + at, cf, hexrgb("35333B"), rough=0.5, coat=0.15, flat=True)


def fur(night):
    """A sloth's face: a dark mask sweeping back from the eye, and thousands of combed hairs."""
    X, Y, out, up, z = skin(night)
    e = out.ravel()
    x, y = X.ravel(), Y.ravel()
    tan, brown, deep = ("A08C78", "3E3029", "1A1316") if night else ("DDB27A", "5E3519", "2E180F")

    def tone(x, y, e):
        stripe = np.exp(-(((y + 0.02 - 0.16 * x) / 0.36) ** 4)) * smooth(-0.75, 0.1, x)
        around = smooth(0.3, 0.08, e)
        # The dark streak running back from the eye.
        stripe = np.maximum(stripe, smooth(0.15, 0.75, x * 0.95 - y * 0.55))
        n = fbm(np.column_stack([x * 3, y * 3, 0 * x]), 3, 2)
        return np.clip(np.maximum(stripe * 1.15, around) + (n - 0.5) * 0.5, 0, 1)

    c = mix(mix(hexrgb(tan), hexrgb(brown), tone(x, y, e)), hexrgb(deep), smooth(0.17, 0.03, e))
    c = mix(c, hexrgb(brown) * 1.25, 0.5 * np.exp(-(((e - 0.09) / 0.03) ** 2)))
    v, f = lattice(AXIS, AXIS, z)
    add("Hide", v, f, c, rough=0.5, coat=0.12)
    rng = np.random.default_rng(5)
    m = 34000
    px, py = rng.uniform(-0.84, 0.84, (2, m))
    at = lambda g, a, b: ndimage.map_coordinates(g, [(b + 0.87) / 1.74 * (N - 1), (a + 0.87) / 1.74 * (N - 1)], order=1, mode="nearest")
    e = at(out, px, py)
    keep = e > 0.12
    px, py, e = px[keep], py[keep], e[keep]
    # Combed away from the eye, then down and back over the cheek.
    dx, dy = px * 0.9 + 0.35, py * 1.5 - 0.1 + 0.25 * np.sin(px * 3)
    a = np.arctan2(dy, dx) + rng.normal(0, 0.2, len(px)) + 0.6 * (fbm(np.column_stack([px * 2, py * 2, 0 * px]), 2, 8) - 0.5)
    s = rng.uniform(0.09, 0.17, len(px)) * smooth(0.1, 0.25, e) + 0.03
    bend = rng.normal(0.25, 0.25, len(px))
    d = np.column_stack([np.cos(a), np.sin(a)])
    side = np.column_stack([-d[:, 1], d[:, 0]])
    rows, w = [], rng.uniform(0.0045, 0.009, len(px))
    ends = np.column_stack([px, py]) + d * s[:, None]
    ok = np.abs(ends).max(1) < 0.86
    for t, lift, wide in ((0, 0.0, 1.0), (0.4, 0.028, 1.0), (0.75, 0.04, 0.7), (1.0, 0.03, 0.08)):
        q = np.column_stack([px, py]) + d * (s * t)[:, None] + side * (bend * s * t * t)[:, None]
        h = at(z, q[:, 0], q[:, 1]) + lift + 0.004
        rows += [np.column_stack([q - side * (w * wide)[:, None], h]), np.column_stack([q + side * (w * wide)[:, None], h])]
    v = np.stack(rows, 1)[ok]
    n = len(v)
    i = np.arange(n)[:, None] * 8
    f = np.vstack([i + (0, 1, 3, 2), i + (2, 3, 5, 4), i + (4, 5, 7, 6)])
    c = mix(hexrgb(tan), hexrgb(brown), tone(px[ok], py[ok], e[ok])) * rng.uniform(0.72, 1.2, (n, 1))
    c = np.repeat(np.clip(c, 0, 1)[:, None], 8, 1) * np.array([0.7, 0.7, 0.95, 0.95, 1.08, 1.08, 1.15, 1.15])[None, :, None]
    add("Fur", v.reshape(-1, 3), f, np.clip(c, 0, 1).reshape(-1, 3), rough=0.55)


# --- Symbols ---------------------------------------------------------------------------------------------------


def coin(at, r, tilt=(0, 0, 0)):
    """A struck coin with a reeded edge and a raised dollar sign."""
    a = np.linspace(0, TAU, 480, endpoint=False)
    prof = [(1.0, -0.06), (1.0, 0.03), (0.97, 0.075), (0.9, 0.085), (0.84, 0.07), (0.8, 0.03), (0.72, 0.03), (0.7, 0.042), (0.67, 0.03), (0.02, 0.03)]
    reed = lambda q, h: q * (1 + (0.012 * np.sign(np.sin(a * 60)) if q > 0.99 else 0))
    v, f = grid(np.array([np.column_stack([np.cos(a) * r * reed(q, h), np.sin(a) * r * reed(q, h), np.full(480, h * r * 2.4)]) for q, h in prof]), None, None)
    parts = [(np.asarray(v), f, "FFC93A")]
    m = np.array(Matrix.Rotation(tilt[2], 3, "Z") @ Matrix.Rotation(tilt[1], 3, "Y") @ Matrix.Rotation(tilt[0], 3, "X"))
    for v, f, c in parts:
        add("Coin", v @ m.T + at, f, hexrgb(c), rough=0.24, metal=0.85, coat=0.5, glow=(hexrgb("E08A00"), 0.16))
    from PIL import ImageFont

    face = str(bpy.utils.system_resource("DATAFILES", path="fonts")) + "/Inter.woff2"
    names = ["/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf", "C:/Windows/Fonts/arialbd.ttf", face]
    font = next(ImageFont.truetype(n, 1000) for n in names if Path(n).exists())
    span = r * 1.7

    def dollar(d, px, k):
        d.text(px([(0, 0)])[0], "$", fill=255, font=font.font_variant(size=int(r * 1.18 * k)), anchor="mm")

    o = puffy("Dollar", dollar, span, (0, 0, 0), 0.05 * r / 0.3, 0.03 * r / 0.3, hexrgb("FFE07A"), lift=0.07 * r, rough=0.2, metal=0.8, coat=0.6, glow=(hexrgb("F0A010"), 0.3))
    o.matrix_world = Matrix.Translation(at) @ Matrix(m.tolist()).to_4x4()


def flame_outline(s=1.0, lean=0.0):
    left = [(0, -0.5), (-0.26, -0.46), (-0.4, -0.24), (-0.39, 0.02), (-0.27, 0.24), (-0.25, 0.1), (-0.17, 0.02), (-0.13, 0.26), (-0.02, 0.5), (0.03, 0.8)]
    right = [(0.07, 0.56), (0.19, 0.32), (0.2, 0.12), (0.27, 0.2), (0.33, 0.36), (0.41, 0.06), (0.38, -0.24), (0.24, -0.46), (0, -0.5)]
    p = np.vstack([curve(left, 120), curve(right, 120)]) * s
    p[:, 0] += lean * (p[:, 1] + 0.5 * s) ** 2
    return p


def flame(at, s, name="Flame", k=1.0, lean=0.0):
    """Three nested tongues, hot at the heart."""
    for i, (size, c0, c1, lift, power) in enumerate(((1.0, "FF3A0A", "D01205", 0.0, 1.0), (0.74, "FF9A12", "FF5208", 0.055, 1.5), (0.46, "FFF3A8", "FFC02A", 0.1, 2.0))):
        shape = flame_outline(s * size, lean)
        shape[:, 1] -= s * 0.5 * (1 - size) * 0.92
        col = lambda x, y, d, c0=c0, c1=c1, q=s * size: mix(hexrgb(c0), hexrgb(c1), smooth(-0.35 * q, 0.7 * q, y))
        puffy(name, lambda d, px, _, p=shape: d.polygon(px(p), fill=255), s * 1.75, np.add(at, (0, 0, lift * s)), 0.13 * s * size, 0.12 * s * size, col, rough=0.35, coat=0.5, glow=lambda x, y, d, col=col, w=power * k: (col(x, y, d), w * 0.75))


def heart(at, s, spin=0.0, c="FF2F73", hi="FF86B4"):
    t = np.linspace(0, TAU, 400)
    p = np.column_stack([16 * np.sin(t) ** 3, 13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t) + 2.5]) / 17 * s * 0.5
    puffy("Heart", lambda d, px, _: d.polygon(px(p), fill=255), s * 1.15, at, 0.2 * s, 0.24 * s, lambda x, y, d: mix(hexrgb(c), hexrgb(hi), smooth(0.0, 0.5 * s, y) * 0.55), spin, rough=0.14, coat=1.0, glow=(hexrgb(c), 0.35))


def zed(at, s, spin, glow):
    p = [(-0.36, 0.42), (0.36, 0.42), (-0.36, -0.42), (0.36, -0.42)]

    def letter(w):
        def go(d, px, k):
            q = px([(x * s, y * s) for x, y in p])
            d.line(q, fill=255, width=int(w * s * k), joint="curve")
            for x, y in q:
                h = w * s * k / 2
                d.ellipse((x - h, y - h, x + h, y + h), fill=255)

        return go

    puffy("ZedBack", letter(0.52), s * 1.6, np.subtract(at, (0, 0, 0.02)), 0.07 * s, 0.09 * s, hexrgb("4B2FA8" if not glow else "5A16C8"), spin, rough=0.3, coat=0.8, glow=(hexrgb("8A3CFF"), 1.3) if glow else None)
    puffy("Zed", letter(0.27), s * 1.6, np.add(at, (0, 0, 0.05 * s)), 0.13 * s, 0.11 * s, hexrgb("F3E6FF" if glow else "FFF3D4"), spin, rough=0.22, coat=0.8, glow=(hexrgb("E2C8FF"), 1.5) if glow else (hexrgb("FFE9B8"), 0.25))


def bitten(at, s):
    """An apple with a bite out of it, stem and leaf, lit from inside."""
    body = [((-0.21, 0.06), 0.31), ((0.21, 0.06), 0.31), ((-0.13, -0.17), 0.27), ((0.13, -0.17), 0.27), ((0, -0.02), 0.32)]
    bite = [((0.5, 0.2), 0.15), ((0.47, 0.0), 0.15), ((0.45, -0.17), 0.12)]

    def disc(d, px, k, items, grow, fill):
        for (x, y), r in items:
            a, b = px([(x * s, y * s)])[0]
            h = (r + grow) * s * k
            d.ellipse((a - h, b - h, a + h, b + h), fill=fill)

    def flesh(d, px, k):
        disc(d, px, k, body, 0, 255)
        disc(d, px, k, bite, -0.025, 0)

    def peel(d, px, k):
        disc(d, px, k, body, 0.012, 255)
        disc(d, px, k, bite, 0.045, 0)

    puffy("Flesh", flesh, s * 1.3, at, 0.15 * s, 0.2 * s, hexrgb("FFF0C4"), rough=0.4, coat=0.4, glow=(hexrgb("FFD070"), 0.5))
    puffy("Peel", peel, s * 1.3, np.add(at, (0, 0, 0.012)), 0.27 * s, 0.3 * s, lambda x, y, d: mix(mix(hexrgb("FF8A1C"), hexrgb("D81E08"), smooth(0.28 * s, -0.3 * s, y)), hexrgb("6A0A04"), smooth(0.07 * s, 0.0, d) * 0.7), rough=0.12, coat=1.0, glow=(hexrgb("FF4A08"), 0.22))
    add("Stem", *tube(curve([(at[0], at[1] + 0.27 * s, at[2] + 0.12), (at[0] + 0.02 * s, at[1] + 0.4 * s, at[2] + 0.18), (at[0] + 0.08 * s, at[1] + 0.52 * s, at[2] + 0.2)], 12), np.linspace(0.035, 0.028, 12) * s, 10), hexrgb("5A2E12"), rough=0.5)
    leaf = curve([(0, 0), (0.12, 0.09), (0.29, 0.1), (0.4, 0.02), (0.26, -0.05), (0.1, -0.05), (0, 0)], 80) * s
    puffy("Leaf", lambda d, px, _: d.polygon(px(leaf), fill=255), s, (at[0] + 0.04 * s, at[1] + 0.4 * s, at[2] + 0.14), 0.05 * s, 0.06 * s, hexrgb("8BD42E"), 0.35, rough=0.25, coat=0.8, glow=(hexrgb("5BA010"), 0.3))


def crown(at, s, tilt):
    """A five-point crown seen a little from above, with pearls and gems."""
    n, m = 400, 40
    a = np.linspace(0, TAU, n, endpoint=False)
    # Points sit on the front and back alike.
    peak = np.abs(((a / TAU * 8 + 0.0) % 1) - 0.5) * 2
    top = 0.2 + 0.34 * peak**1.25
    rows = []
    for shell, flip in ((0.0, False), (0.05, True)):
        for t in np.linspace(0, 1, m)[:: -1 if flip else 1]:
            r = (0.5 + 0.1 * t**1.5 - shell) * s
            rows.append(np.column_stack([np.cos(a) * r, np.sin(a) * r, top * t * s]))
    rows.append(rows[0])
    v = np.vstack(rows)
    f = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(rows) - 1) for j in range(n)]
    turn = Matrix.Translation(at) @ Matrix.Rotation(tilt, 4, "Z") @ Matrix.Rotation(math.radians(-68), 4, "X")
    gold = dict(rough=0.2, metal=0.9, coat=0.6, glow=(hexrgb("D08A10"), 0.14))
    things = [add("Crown", v, f, hexrgb("FFCB45"), **gold)]
    for z, r in ((0.02, 0.05), (0.17, 0.028)):
        ring = np.column_stack([np.cos(a) * 0.515 * s, np.sin(a) * 0.515 * s, np.full(n, z * s)])
        q = np.vstack([ring, ring[:2]])
        things.append(add("Band", *tube(q, r * s, 12), hexrgb("FFDA6A"), **gold))
    for i in range(8):
        b = (i + 0.0) / 8 * TAU
        x, y = math.cos(b), math.sin(b)
        bv, bf = blob(0.13 * s, 0.13 * s, 0.13 * s, 1, 24, 14)
        things.append(add("Pearl", np.asarray(bv) + (x * 0.6 * s, y * 0.6 * s, 0.57 * s), bf, hexrgb("F2E6FF"), rough=0.12, coat=1, glow=(hexrgb("B494FF"), 0.35)))
        b += TAU / 16
        x, y = math.cos(b), math.sin(b)
        gv, gf = blob(0.12 * s, 0.12 * s, 0.1 * s, 1, 16, 10)
        things.append(add("Jewel", np.asarray(gv) + (x * 0.515 * s, y * 0.515 * s, 0.095 * s), gf, hexrgb("9A4BFF" if i % 2 else "FF3E6E"), rough=0.08, coat=1, glow=(hexrgb("8A3CFF" if i % 2 else "FF2A50"), 0.7)))
    for o in things:
        o.matrix_world = turn


def snake():
    """Coils in over the bottom of the frame, up its right side, and leans in to stare at the eye."""
    n, m = 420, 28
    q = curve([(-1.22, -0.9, 0.1), (-0.95, -1.08, 0.3), (-0.6, -0.96, 0.42), (-0.2, -1.12, 0.42), (0.25, -0.98, 0.44), (0.68, -1.1, 0.46), (1.02, -0.9, 0.5), (1.02, -0.5, 0.46), (1.14, -0.1, 0.42), (0.98, 0.3, 0.46), (1.12, 0.68, 0.5), (0.98, 1.02, 0.56), (0.66, 1.08, 0.62)], n)
    t = np.linspace(0, 1, n)
    r = 0.115 * smooth(-0.05, 0.4, t) * (1 - 0.35 * smooth(0.86, 1.0, t)) + 0.012
    v, f = tube(q, r, m)
    v = np.asarray(v)
    ring = np.repeat(t, m)
    a = np.tile(np.arange(m) / m, n)
    ring, a = (np.concatenate([w, np.zeros(len(v) - len(w))]) for w in (ring, a))
    gx, gy = a * 9, ring * 62
    row = np.floor(gy)
    s = np.hypot((gx + 0.5 * (row % 2)) % 1 - 0.5, gy - row - 0.5)
    band = smooth(0.35, 0.65, 0.5 + 0.5 * np.sin(ring * 95))
    c = mix(mix(hexrgb("A6F05E"), hexrgb("2F8A2A"), band), hexrgb("0F2A10"), smooth(0.42, 0.66, s) * 0.6)
    add("Snake", v, f, c, rough=0.24, coat=0.8, glow=(hexrgb("6BE02A"), 0.16))
    hv, hf = blob(0.44, 0.27, 0.24, 1, 60, 36)
    hv = np.asarray(hv)
    hv[:, 1] *= 1 - 0.45 * smooth(0.0, -0.22, hv[:, 0]) + 0.1 * smooth(0.0, 0.2, hv[:, 0])
    turn = np.array(Matrix.Rotation(0.42, 3, "Z"))
    at = np.array([0.52, 1.02, 0.68])
    c = mix(hexrgb("A6F05E"), hexrgb("3C9A30"), smooth(-0.05, 0.12, hv[:, 2]) * 0.6 + 0.3 * fbm(hv * 14, 2, 3))
    add("Head", hv @ turn.T + at, hf, c, rough=0.2, coat=0.9, glow=(hexrgb("6BE02A"), 0.18))
    for sy in (-1, 1):
        for size, z, col, k in ((0.085, 0.085, "FFE23A", 1.6), (0.045, 0.122, "120A06", 0)):
            ev, ef = blob(size, size * (1 if k else 0.5), size, 1, 20, 12)
            p = np.array([-0.055, sy * 0.082, z]) @ turn.T + at
            add("SnakeEye", np.asarray(ev) + p, ef, hexrgb(col), rough=0.1, coat=1, glow=(hexrgb(col), k) if k else None)
        p = [np.array(w) @ turn.T + at for w in ((-0.2, 0, 0.0), (-0.33, 0, 0.02), (-0.42, sy * 0.05, 0.03))]
        add("Tongue", *tube(curve(p, 14), np.linspace(0.014, 0.006, 14), 8), hexrgb("FF3050"), rough=0.3, glow=(hexrgb("FF2040"), 0.8))


def model(name, only, move):
    """Bring in one of the game's own meshes, with its textures."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(SOURCE / "modes" / f"{name}.fbx"), axis_forward="-Z", axis_up="Y")
    for o in [o for o in bpy.data.objects if o not in before]:
        if only and o.name.split(".")[0] not in only:
            bpy.data.objects.remove(o)
        else:
            o.matrix_world = move @ o.matrix_world


def place(at, scale, x=0, y=0, z=0):
    r = Matrix.Rotation(math.radians(z), 4, "Z") @ Matrix.Rotation(math.radians(y), 4, "Y") @ Matrix.Rotation(math.radians(x), 4, "X")
    return Matrix.Translation(at) @ r @ Matrix.Scale(scale, 4)


def twinkle(x, y, s, c="FFFFFF", z=0.8, k=4.0):
    t = np.linspace(0, TAU, 160, endpoint=False)
    r = s * (np.abs(np.cos(t)) ** 0.62 + np.abs(np.sin(t)) ** 0.62) ** (-1 / 0.62 * 1.0) * 1.0
    p = np.column_stack([np.cos(t) * r, np.sin(t) * r])
    puffy("Twinkle", lambda d, px, _: d.polygon(px(p), fill=255), s * 2.2, (x, y, z), 0.02 * s, 0.1 * s, hexrgb(c), glow=(hexrgb(c), k))


# --- The eight icons -------------------------------------------------------------------------------------------


def greed():
    glossy("FFC02E", "A8660A", "FFE88A", "FFBE22", "FFF0A8")
    eyeball("FFF4DC", "D9B98A", "D08A3A", False)
    coin((0.0, 0.02, 0.09), 0.335)
    model("Apple", {"Apple_Body", "Apple_Stem", "Apple_Leaf"}, place((0.83, -0.83, 0.75), 0.37, x=-58, z=-14))
    coin((-0.88, -0.93, 0.5), 0.23, (0.35, 0.4, 0.3))
    coin((-0.6, -1.06, 0.62), 0.2, (-0.3, -0.35, -0.4))
    twinkle(0.6, 0.63, 0.17)
    twinkle(-0.13, 0.22, 0.1)
    twinkle(-0.62, 0.55, 0.08)


def wrath():
    glossy("8E1A12", "2E0606", "E0442A", "EE3B22", "FF9A6A")
    eyeball("FFE6CC", "D08A6A", "C02010", False)
    lashes("1A0504", 13, 0, 0.2)
    iris("FF7A14", "A01206", "2A0502", 0.335, 0.5)
    flame((0.0, 0.0, 0.12), 0.56, lean=0.0)
    # Fire climbing up from behind the bottom of the frame.
    for x, s, lean in ((-0.62, 0.52, 0.2), (-0.3, 0.4, -0.15), (0.02, 0.5, 0.15), (0.32, 0.4, -0.1)):
        flame((x, -0.86 + s * 0.42, 0.15 + 0.05 * (s > 0.45)), s, "Lick", 0.7, lean)
    model("ShockedBolt", None, place((0.78, -0.62, 0.95), 0.36, y=-50, z=-152))
    model("ShockedBolt", None, place((-0.86, 0.86, 0.85), 0.26, y=-38, z=28))


def lust():
    glossy("D65AA6", "7C2064", "FFA6D8", "E055AE", "FFB9E2")
    eyeball("FFF1F6", "E3A9C6", "E0709A", False)
    lashes("2A0A20", 17, 11, 0.27)
    iris("FF7FC4", "B01A7A", "4A0636", 0.335, 0.25)
    heart((0.0, 0.0, 0.1), 0.43)
    glint(-0.17, 0.19, 0.09, 0.055)
    heart((0.86, -0.84, 0.62), 0.6, -0.28)
    heart((0.55, -1.02, 0.78), 0.33, 0.25, "FF5FA0", "FFC0DA")
    heart((-0.92, 0.9, 0.62), 0.36, 0.3, "FF5FA0", "FFC0DA")
    twinkle(0.62, 0.62, 0.15)
    twinkle(-0.63, -0.56, 0.09)


def sleepy(night):
    fur(night)
    eyeball(*(("2A2438", "0D0A14", "8A4AFF", True) if night else ("FFF4E0", "D5B79A", "D59A80", False)))
    lashes("0C0710" if night else "24130C", 13, 8, 0.17)
    zed((-0.2, -0.03, 0.12), 0.36, 0.06, night)
    zed((0.13, 0.03, 0.14), 0.25, -0.08, night)
    zed((0.36, 0.09, 0.14), 0.17, 0.08, night)
    # And on up out of the frame.
    zed((0.55, 0.77, 0.62), 0.25, 0.12, night)
    zed((0.97, 1.03, 0.66), 0.44, -0.1, night)


def sloth():
    ring = [(0, -0.3), (0, 0.06), (0.012, 0.13), (0.035, 0.175), (0.07, 0.19), (0.1, 0.185), (0.112, 0.16), (0.122, 0.16), (0.134, 0.18), (0.16, 0.17), (0.182, 0.12), (0.19, -0.12)]
    v, f = sweep(1.0, 0.36, ring)
    add("Frame", v, f, mix(hexrgb("6474EA"), hexrgb("B9C4FF"), smooth(-1, 1, (v[:, 1] - v[:, 0]) / 1.6) * 0.7), rough=0.2, metal=0.25, coat=0.9)
    sleepy(False)
    twinkle(-0.62, 0.62, 0.12, "DDE4FF")


def gluttony():
    stone("FF9A1E", "FFE08A", seed=11)
    eyeball("2A1808", "0E0804", "FF9A1E", True)
    iris("7A3204", "2A0F02", "0E0502", 0.36, 0.25)
    bitten((0.0, -0.02, 0.13), 0.7)
    glint(-0.13, 0.12, 0.09, 0.05, 0.42, 0.6, 3)
    # The apple from the game, as it looks once it can be picked up.
    model("Apple", {"Apple_BodyArmed", "Apple_Stem", "Apple_Leaf"}, place((0.82, -0.86, 0.85), 0.34, x=-58, z=12))


def envy():
    stone("8CF04A", "E6FFB0", "2C3428", "10150E", scales=True, seed=23)
    eyeball("22300F", "0A0F06", "8CF04A", True)
    iris("D8FF5A", "2E9A1A", "0A1E06", 0.37, 0.75)
    slit = np.column_stack([0.07 * np.sin(np.linspace(0, TAU, 200)) ** 1 * np.abs(np.sin(np.linspace(0, TAU, 200))) ** 0.6, 0.335 * np.cos(np.linspace(0, TAU, 200))])
    puffy("Slit", lambda d, px, _: d.polygon(px(slit), fill=255), 0.8, (0, 0.015, 0.075), 0.01, 0.02, hexrgb("050803"), rough=0.1, coat=1)
    glint(-0.16, 0.18, 0.1, 0.055, k=3)
    snake()


def pride():
    stone("A97BFF", "F0E4FF", seed=37)
    eyeball("1E1730", "0A0812", "A97BFF", True)
    iris("E6D2FF", "6A2AE0", "160830", 0.37, 0.75)
    pv, pf = blob(0.3, 0.3, 0.05, 1, 40, 12)
    add("Pupil", np.asarray(pv) + (0, 0.015, 0.075), pf, hexrgb("0A0414"), rough=0.08, coat=1)
    twinkle(0.0, 0.015, 0.2, "FFF3C8", 0.13, 3.0)
    crown((0.0, 0.86, 0.75), 0.62, math.radians(6))


ICONS = {
    "Greed": (greed, "FFC34C", False),
    "Wrath": (wrath, "FF565F", False),
    "Lust": (lust, "FF78BE", False),
    "Sloth": (sloth, "8C9AFF", False),
    "Gluttony": (gluttony, "FF972B", True),
    "Pride": (pride, "B494FF", True),
    "Envy": (envy, "9CEB63", True),
    "SlothMidnight": (lambda: (stone("A050FF", "E8C8FF", seed=51), clear("Rock"), sleepy(True)), "A050FF", True),
}


def clear(name):
    for o in [o for o in bpy.data.objects if o.name.split(".")[0] == name]:
        bpy.data.objects.remove(o)


# --- Finishing -------------------------------------------------------------------------------------------------


def finish(path, accent, demon, seed):
    """Bloom on the lit parts, and behind the frame a soft halo; Demon Time also gets smoke and embers."""
    im = np.asarray(Image.open(path).convert("RGBA")).astype(float) / 255
    size = len(im)
    u = size / 1024
    rgb, a = im[..., :3], im[..., 3:]
    c = np.asarray(hexrgb(accent))
    soft = lambda x, s: ndimage.gaussian_filter(x, (s * u, s * u, 0) if x.ndim == 3 else s * u)
    hot = rgb * a * smooth(0.72, 1.0, rgb.max(-1))[..., None] * smooth(0.12, 0.45, rgb.max(-1) - rgb.min(-1))[..., None]
    bloom = soft(hot, 5) * 0.25 + soft(hot, 18) * (0.5 if demon else 0.22)
    lit = 1 - (1 - np.clip(rgb * a, 0, 1)) * (1 - np.clip(bloom, 0, 1))
    y, x = np.mgrid[0:size, 0:size] / size - 0.5
    halo = soft(a[..., 0], 24) * (0.6 if demon else 0.45) + soft(a[..., 0], 8) * 0.25
    back, cover = np.broadcast_to(c, rgb.shape).copy(), halo
    if demon:
        p = np.column_stack([x.ravel() * 5, y.ravel() * 3.2 + 9, np.full(x.size, seed)])
        w = np.column_stack([fbm(p, 3, seed), fbm(p + 4, 3, seed), 0 * p[:, 0]])
        n = fbm(p * (1.5, 1.0, 1) + w * 2.6, 5, seed + 1).reshape(x.shape)
        smoke = smooth(0.5, 0.74, n) * smooth(0.02, 0.4, soft(a[..., 0], 44))
        smoke = soft(smoke, 1.5)
        back = back * (1 - 0.55 * smoke[..., None]) + np.array([0.16, 0.13, 0.19]) * 0.55 * smoke[..., None]
        cover = 1 - (1 - halo) * (1 - 0.8 * smoke)
    # Fade by a rounded distance, so no square edge shows.
    cover = cover * smooth(0.5, 0.36, (np.abs(x) ** 4 + np.abs(y) ** 4) ** 0.25)
    alpha = a[..., 0] + cover * (1 - a[..., 0])
    out = lit + back * (cover * (1 - a[..., 0]))[..., None]
    if demon:
        rng = np.random.default_rng(seed)
        spark = np.zeros((size, size))
        for _ in range(34):
            t = rng.uniform(0, TAU)
            r = rng.uniform(0.39, 0.465)
            q = np.array([np.cos(t), np.sin(t)])
            q = q / max(np.abs(q)) * r
            i, j = ((q + 0.5) * size).astype(int)
            h = rng.uniform(1.6, 4.2) * u
            spark = np.maximum(spark, np.exp(-(((np.arange(size)[:, None] - j) / h) ** 2 + ((np.arange(size)[None] - i) / (h * 0.7)) ** 2)))
        s = np.clip(spark + soft(spark, 5) * 2.2, 0, 1)
        out = out * (1 - s[..., None]) + mix(c, (1, 1, 0.9), smooth(0.75, 1.0, spark)) * s[..., None]
        alpha = 1 - (1 - alpha) * (1 - s)
    straight = np.where(alpha[..., None] > 1e-4, out / np.maximum(alpha[..., None], 1e-4), c)
    img = Image.fromarray((np.dstack([np.clip(straight, 0, 1), alpha]) * 255 + 0.5).astype("uint8"), "RGBA")
    img.save(path, optimize=True)


def render(name, folder, size, samples):
    reset()
    make, accent, demon = ICONS[name]
    stage(hexrgb(accent), demon)
    make()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device, sc.cycles.samples, sc.cycles.use_denoising = "CPU", samples, True
    sc.cycles.max_bounces = 5
    sc.render.resolution_x = sc.render.resolution_y = size
    sc.render.film_transparent = True
    sc.view_settings.view_transform = "Standard"
    sc.render.image_settings.file_format, sc.render.image_settings.color_mode = "PNG", "RGBA"
    path = folder / f"{name}.png"
    sc.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    finish(path, accent, demon, list(ICONS).index(name) + 1)
    print("icon", path)


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    opt = lambda k, d: argv[argv.index(k) + 1] if k in argv else d
    folder = Path(opt("--out", ROOT / "assets" / "icons"))
    folder.mkdir(parents=True, exist_ok=True)
    for name in opt("--only", ",".join(ICONS)).split(","):
        render(name, folder, int(opt("--size", 1024)), int(opt("--samples", 96)))


if __name__ == "__main__":
    main()
