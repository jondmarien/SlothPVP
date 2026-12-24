"""Shared mesh, PBR texture, export and preview helpers for the tools/build_*.py scripts.

Runs inside Blender 5.3 (`blender --background --python tools/build_styles.py`) or with the `bpy` wheel
(`python -I tools/build_styles.py`). Uses only bpy and numpy, so Blender's own Python is enough.

Conventions
- 1 Blender unit = 1 stud. Blender is Z up; Roblox is Y up. The FBX export maps Blender (x, y, z) to Roblox
  (x, z, -y), so the front of a worn item (Roblox -Z) is modelled toward Blender +Y.
- A Shape is a bag of closed shells. Every shell is watertight on its own, wound outward, and made of quads and
  tris only; shells may overlap. Each face carries a zone name, and each zone is a procedural PBR material.
- All zones of one object share one UV set in 0-1 and are baked into one map set, because a Roblox mesh takes a
  single material. The bake evaluates each zone in 3D object space, so island seams do not show.
"""

from __future__ import annotations

import json
import math
import struct
import sys
import time
import zlib
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets" / "source"
PREVIEWS = ROOT / "docs" / "m4b" / "models"
TAU = math.tau


def hexrgb(h: str) -> np.ndarray:
    """sRGB 0-1 colour from a Theme.luau style hex string."""
    return np.array([int(h[i : i + 2], 16) / 255 for i in (0, 2, 4)])


# --- Shapes ----------------------------------------------------------------------------------------------------


class Shape:
    def __init__(self):
        self.v: list[tuple[float, float, float]] = []
        self.f: list[tuple[int, ...]] = []
        self.z: list[str] = []

    def add(self, verts, faces, zone: str, at=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1), warp=None):
        """Append a closed shell. `rot` is XYZ Euler radians; `warp` maps an (n, 3) array after placement."""
        p = np.asarray(verts, float) * np.asarray(scale, float)
        m = np.array(Matrix.Rotation(rot[2], 3, "Z") @ Matrix.Rotation(rot[1], 3, "Y") @ Matrix.Rotation(rot[0], 3, "X"))
        p = p @ m.T + np.asarray(at, float)
        if warp:
            p = warp(p)
        # Wind outward: a closed shell has positive signed volume when its faces point out.
        vol = 0.0
        for f in faces:
            for i in range(1, len(f) - 1):
                vol += np.dot(p[f[0]], np.cross(p[f[i]], p[f[i + 1]]))
        n = len(self.v)
        self.v.extend(map(tuple, p))
        for f in faces:
            self.f.append(tuple(n + i for i in (f if vol > 0 else f[::-1])))
            self.z.append(zone)
        return self

    def warp(self, fn):
        self.v = list(map(tuple, fn(np.asarray(self.v, float))))
        return self


def grid(rings: np.ndarray, start=None, end=None):
    """Skin a (rings, seg, 3) array into a closed tube. `start`/`end` are pole points (default: ring centres)."""
    r, s, _ = rings.shape
    verts = list(rings.reshape(-1, 3))
    faces = [(i * s + j, i * s + (j + 1) % s, (i + 1) * s + (j + 1) % s, (i + 1) * s + j) for i in range(r - 1) for j in range(s)]
    a = len(verts)
    verts.append(rings[0].mean(0) if start is None else np.asarray(start, float))
    verts.append(rings[-1].mean(0) if end is None else np.asarray(end, float))
    faces += [(a, (j + 1) % s, j) for j in range(s)]
    faces += [(a + 1, (r - 1) * s + j, (r - 1) * s + (j + 1) % s) for j in range(s)]
    return np.array(verts), faces


def lathe(profile, seg=24, wobble=None):
    """Revolve (radius, z) points around Z. Points at radius 0 at either end become poles."""
    pts = list(profile)
    lo = pts.pop(0) if pts[0][0] == 0 else None
    hi = pts.pop() if pts[-1][0] == 0 else None
    a = np.arange(seg) / seg * TAU
    rings = []
    for r, z in pts:
        k = np.ones(seg) * r if wobble is None else r * wobble(a, z)
        rings.append(np.stack([np.cos(a) * k, np.sin(a) * k, np.full(seg, z)], 1))
    return grid(np.array(rings), lo and (0, 0, lo[1]), hi and (0, 0, hi[1]))


def tube(path, radii, seg=10, flat=1.0, up=(0, 0, 1)):
    """Sweep an ellipse along a polyline. `radii` is a number or one per point; `flat` squashes the second axis."""
    p = np.asarray(path, float)
    rr = np.full(len(p), radii, float) if np.isscalar(radii) else np.asarray(radii, float)
    t = np.gradient(p, axis=0)
    t /= np.linalg.norm(t, axis=1, keepdims=True)
    a = np.arange(seg) / seg * TAU
    side = np.cross(t[0], up)
    if np.linalg.norm(side) < 1e-3:
        side = np.cross(t[0], (1, 0, 0))
    rings = []
    for i in range(len(p)):
        side = side - t[i] * np.dot(side, t[i])
        side /= np.linalg.norm(side)
        other = np.cross(t[i], side)
        rings.append(p[i] + rr[i] * (np.cos(a)[:, None] * side + flat * np.sin(a)[:, None] * other))
    return grid(np.array(rings))


def ring(R, r, seg=32, sides=8, flat=1.0):
    """Torus around Z; `flat` scales its height."""
    a = np.arange(seg) / seg * TAU
    b = np.arange(sides) / sides * TAU
    v = [((R + r * math.cos(q)) * math.cos(p), (R + r * math.cos(q)) * math.sin(p), r * flat * math.sin(q)) for p in a for q in b]
    f = [
        (i * sides + j, ((i + 1) % seg) * sides + j, ((i + 1) % seg) * sides + (j + 1) % sides, i * sides + (j + 1) % sides)
        for i in range(seg)
        for j in range(sides)
    ]
    return np.array(v), f


def blob(sx=1.0, sy=1.0, sz=1.0, square=1.0, seg=20, rows=10):
    """Superellipsoid of the given full size. square 1 is an ellipsoid; toward 0 it becomes a rounded box."""
    e = lambda x: np.sign(x) * np.abs(x) ** square
    a = np.arange(seg) / seg * TAU + math.pi / seg
    rings = []
    for i in range(1, rows):
        q = -math.pi / 2 + math.pi * i / rows
        c = e(math.cos(q))
        rings.append(np.stack([c * e(np.cos(a)) * sx / 2, c * e(np.sin(a)) * sy / 2, np.full(seg, e(math.sin(q)) * sz / 2)], 1))
    return grid(np.array(rings), (0, 0, -sz / 2), (0, 0, sz / 2))


def plate(outline, thickness, bevel=0.0):
    """Extrude a star-shaped 2D outline (XY) symmetrically along Z, with an optional chamfer."""
    o = np.asarray(outline, float)
    c = o.mean(0)
    inset = c + (o - c) * (1 - bevel / max(np.linalg.norm(o - c, axis=1).max(), 1e-6))
    h = thickness / 2
    layers = [(inset, -h), (o, -h + bevel), (o, h - bevel), (inset, h)] if bevel else [(o, -h), (o, h)]
    return grid(np.array([np.column_stack([q, np.full(len(q), z)]) for q, z in layers]))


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


def star(points, outer, inner, turn=math.pi / 2):
    a = turn + np.arange(points * 2) / (points * 2) * TAU
    r = np.where(np.arange(points * 2) % 2 == 0, outer, inner)
    return np.stack([np.cos(a) * r, np.sin(a) * r], 1)


# --- Procedural PBR zones --------------------------------------------------------------------------------------


def _hash(ix, iy, iz, seed):
    h = (ix * 374761393 + iy * 668265263 + iz * 2147483647 + seed * 974634777) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFF) / 0xFFFFFF


def noise(p, seed=0):
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = np.abs(1 - dx - f[:, 0]) * np.abs(1 - dy - f[:, 1]) * np.abs(1 - dz - f[:, 2])
                out = out + w * _hash(i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz, seed)
    return out


def fbm(p, octaves=4, seed=0):
    total, amp, norm = 0, 1.0, 0.0
    for o in range(octaves):
        total = total + amp * noise(p * 2.0**o, seed + o)
        norm += amp
        amp *= 0.5
    return total / norm


def cells(p, seed=0):
    """Distance to the nearest and second-nearest random feature point (Worley)."""
    i = np.floor(p).astype(np.int64)
    d1 = np.full(len(p), 9.0)
    d2 = np.full(len(p), 9.0)
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                c = i + (dx, dy, dz)
                q = c + np.stack([_hash(c[:, 0], c[:, 1], c[:, 2], seed + k) for k in (11, 23, 37)], 1)
                d = np.linalg.norm(q - p, axis=1)
                d2 = np.where(d < d1, d1, np.minimum(d2, d))
                d1 = np.minimum(d1, d)
    return d1, d2


def marks(u, v, strokes, width):
    """Painted lettering: how far each point is inside a set of (u0, v0, u1, v1) strokes, 0-1."""
    q = np.column_stack([u, v])
    d = np.full(len(q), 9.0)
    for a0, b0, a1, b1 in strokes:
        a, b = np.array([a0, b0]), np.array([a1, b1])
        t = np.clip(((q - a) @ (b - a)) / max(np.dot(b - a, b - a), 1e-9), 0, 1)
        d = np.minimum(d, np.linalg.norm(q - a - t[:, None] * (b - a), axis=1))
    return smooth(width, width * 0.8, d)[:, None]


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def zone(color, color2=None, rough=0.6, metal=0.0, pattern="soft", scale=6.0, bump=0.004, rough2=None, glow=0.0, paint=None):
    """One PBR material. The pattern gives a 0-1 mask that blends color -> color2 and rough -> rough2, plus a
    height in studs (`bump` is its amplitude). `paint(P, N, rgb, rough, metal, height, glow)` can edit the result."""
    c = hexrgb(color)
    return dict(
        c=c,
        c2=c * 0.72 if color2 is None else hexrgb(color2),
        rough=rough,
        rough2=min(rough + 0.12, 1) if rough2 is None else rough2,
        metal=metal,
        pattern=pattern,
        scale=scale,
        bump=bump,
        glow=glow,
        paint=paint,
    )


def _pattern(kind, p, scale):
    q = p * scale
    if kind == "flat":
        return np.zeros(len(p)), np.zeros(len(p))
    if kind == "felt":
        n = fbm(q * 5, 3, 3)
        return smooth(0.3, 0.75, fbm(q * 0.5, 3)), n
    if kind == "leather":
        d1, d2 = cells(q * 1.6, 5)
        crease = smooth(0.0, 0.18, d2 - d1)
        return 0.7 * (1 - crease) + 0.3 * fbm(q * 0.6, 3), crease
    if kind == "brushed":
        n = fbm(q * (0.6, 0.6, 9), 3, 7)
        return n * 0.6, n * 0.5
    if kind == "hammered":
        d1, _ = cells(q, 9)
        return smooth(0.2, 0.9, d1) * 0.6, np.clip(d1, 0, 1) ** 2
    if kind == "fur":
        warp = np.stack([fbm(q * 0.7, 2, s) for s in (1, 2, 3)], 1) * 1.4
        n = fbm((q + warp) * (2.6, 2.6, 0.55), 4, 13)
        return smooth(0.35, 0.65, n), n
    if kind == "stone":
        n = fbm(q, 5, 17)
        d1, d2 = cells(q * 0.45 + n[:, None] * 0.6, 19)
        crack = smooth(0.0, 0.05, d2 - d1)
        return np.clip(smooth(0.3, 0.75, n) + (1 - crack) * 0.5, 0, 1), n * 0.6 + crack * 0.5
    if kind == "wood":
        n = fbm(q * (3, 3, 0.35), 4, 23)
        g = 0.5 + 0.5 * np.sin(n * 22)
        return 0.7 * g + 0.3 * n, g
    if kind == "folds":
        n = fbm(q * 0.8, 3, 29)
        ridge = 1 - np.abs(2 * noise(q * 1.1 + n[:, None] * 1.2, 31) - 1)
        return smooth(0.55, 1.0, ridge), 1 - smooth(0.6, 1.0, ridge)
    n = fbm(q, 4, 1)  # "soft"
    return smooth(0.35, 0.7, n), n


def shade(z, p, n):
    m, h = _pattern(z["pattern"], p, z["scale"])
    rgb = z["c"] * (1 - m[:, None]) + z["c2"] * m[:, None]
    rough = z["rough"] * (1 - m) + z["rough2"] * m
    metal = np.full(len(p), float(z["metal"]))
    glow = np.full(len(p), float(z["glow"]))
    height = h * z["bump"]
    if z["paint"]:
        rgb, rough, metal, height, glow = z["paint"](p, n, rgb, rough, metal, height, glow)
    return rgb, rough, metal, height, glow


# --- PNG (no Pillow in Blender's Python) -----------------------------------------------------------------------


def write_png(path: Path, img: np.ndarray):
    """8-bit RGB or single-channel greyscale PNG from floats in 0-1 with row 0 at the top."""
    a = np.clip(np.rint(img * 255), 0, 255).astype(np.uint8)
    h, w = a.shape[:2]
    kind = 0 if a.ndim == 2 else 2
    # "Up" filter: compresses smooth maps far better than none.
    rows = a.reshape(h, -1).astype(np.int16)
    up = np.vstack([rows[:1], np.diff(rows, axis=0)]).astype(np.uint8)
    raw = np.hstack([np.full((h, 1), 2, np.uint8), up]).tobytes()
    chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    head = struct.pack(">IIBBBBB", w, h, 8, kind, 0, 0, 0)
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", head) + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))


# --- Objects ---------------------------------------------------------------------------------------------------


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    u = bpy.context.scene.unit_settings
    u.system, u.scale_length = "METRIC", 1.0


def activate(o):
    for x in bpy.context.selected_objects:
        x.select_set(False)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def build(name: str, shape: Shape, unwrap=True, res=512, uvmap=None):
    """Make an object. `uvmap(points, zone)` returns UVs for one face's corners; without it, Smart UV Project."""
    me = bpy.data.meshes.new(name)
    me.from_pydata(shape.v, [], shape.f)
    names = sorted(set(shape.z))
    attr = me.attributes.new("zone", "INT", "FACE")
    attr.data.foreach_set("value", [names.index(z) for z in shape.z])
    me["zones"] = json.dumps(names)
    me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    me.update()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    activate(o)
    # Auto-smooth: hard edges above 40 degrees, stored as sharp edges (exported as split normals).
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40))
    if uvmap:
        layer = me.uv_layers.new(name="UVMap")
        for f, z in zip(me.polygons, shape.z):
            uv = uvmap(np.array([me.vertices[i].co for i in f.vertices]), z)
            for l, q in zip(f.loop_indices, uv):
                layer.data[l].uv = q
    elif unwrap:
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), margin_method="ADD", island_margin=0.001, correct_aspect=True)
        # Repack with a gutter of 2.5 texels. Box packing is instant and beats the unwrap's own packing by half.
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=2.5 / res, shape_method="AABB")
        bpy.ops.object.mode_set(mode="OBJECT")
    return o


def check(o, max_tris: int, bounds=None) -> dict:
    """Fail the build on any mesh-hygiene problem. `bounds` is a Roblox (x, y, z) size limit."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bad = []
    if any(len(e.link_faces) != 2 for e in bm.edges) or any(not v.link_faces for v in bm.verts):
        bad.append("not watertight")
    if any(len(f.verts) > 4 for f in bm.faces):
        bad.append("n-gons")
    if any(f.calc_area() < 1e-9 for f in bm.faces):
        bad.append(f"{sum(f.calc_area() < 1e-9 for f in bm.faces)} degenerate faces")
    if any(not e.is_contiguous for e in bm.edges):
        bad.append("flipped faces")
    # Outward normals: every closed shell must enclose positive volume.
    left = set(bm.faces)
    shells = 0
    while left:
        stack = [left.pop()]
        vol = 0.0
        while stack:
            f = stack.pop()
            co = [v.co for v in f.verts]
            vol += sum(co[0].dot(co[i].cross(co[i + 1])) for i in range(1, len(co) - 1))
            for e in f.edges:
                for g in e.link_faces:
                    if g in left:
                        left.discard(g)
                        stack.append(g)
        shells += 1
        if vol <= 0:
            bad.append("inward shell")
    tris = sum(len(f.verts) - 2 for f in bm.faces)
    if tris > max_tris:
        bad.append(f"{tris} tris > {max_tris}")
    if len(o.data.uv_layers) != 1:
        bad.append(f"{len(o.data.uv_layers)} UV sets")
    else:
        uv = np.empty(len(o.data.loops) * 2)
        o.data.uv_layers[0].data.foreach_get("uv", uv)
        if uv.min() < 0 or uv.max() > 1:
            bad.append("UVs outside 0-1")
    bm.free()
    co = np.array([v.co for v in o.data.vertices])
    lo, hi = co.min(0), co.max(0)
    size = [hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1]]
    mid = (lo + hi) / 2
    if bounds and any(s > b + 1e-4 for s, b in zip(size, bounds)):
        bad.append(f"size {np.round(size, 3)} over {bounds}")
    if bad:
        raise SystemExit(f"{o.name}: " + ", ".join(bad))
    r = lambda xs: [round(float(x), 4) + 0.0 for x in xs]
    # Roblox space: size and the centre of the bounding box relative to the model origin.
    return dict(tris=tris, shells=shells, size=r(size), center=r([mid[0], mid[2], -mid[1]]))


# --- Baking ----------------------------------------------------------------------------------------------------


def _raster(o, res):
    """Per texel: zone index (-1 = empty), object-space position and smooth normal, and studs per UV unit."""
    me = o.data
    me.calc_loop_triangles()
    nt = len(me.loop_triangles)
    get = lambda name, n, k, t: _pull(me.loop_triangles, name, n * k, t)
    loops, polys = get("loops", nt, 3, np.int32).reshape(-1, 3), get("polygon_index", nt, 1, np.int32)
    uv = _pull(me.uv_layers[0].data, "uv", len(me.loops) * 2, np.float32).reshape(-1, 2)
    vi = _pull(me.loops, "vertex_index", len(me.loops), np.int32)
    co = _pull(me.vertices, "co", len(me.vertices) * 3, np.float32).reshape(-1, 3)
    ln = np.array([n.vector for n in me.corner_normals], np.float32)
    zid = _pull(me.attributes["zone"].data, "value", len(me.polygons), np.int32)
    idx = np.full((res, res), -1, np.int32)
    pos = np.zeros((res, res, 3), np.float32)
    nor = np.zeros((res, res, 3), np.float32)
    area3 = area2 = 0.0
    for t in range(nt):
        l = loops[t]
        a, b, c = uv[l] * res - 0.5
        P, N = co[vi[l]], ln[l]
        area3 += np.linalg.norm(np.cross(P[1] - P[0], P[2] - P[0]))
        d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        area2 += abs(d) / res**2
        if abs(d) < 1e-9:
            continue
        x0, y0 = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)).astype(int), 0)
        x1, y1 = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)).astype(int), res - 1)
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        w1 = ((xs - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (ys - a[1])) / d
        w2 = ((b[0] - a[0]) * (ys - a[1]) - (xs - a[0]) * (b[1] - a[1])) / d
        w0 = 1 - w1 - w2
        k = (w0 >= -0.02) & (w1 >= -0.02) & (w2 >= -0.02)
        if not k.any():
            continue
        W = np.stack([w0[k], w1[k], w2[k]], 1)
        yy, xx = ys[k], xs[k]
        idx[yy, xx] = zid[polys[t]]
        pos[yy, xx] = W @ P
        nor[yy, xx] = W @ N
    return idx, pos, nor, math.sqrt(area3 / max(area2, 1e-9))


def _pull(coll, name, n, t):
    a = np.empty(n, t)
    coll.foreach_get(name, a)
    return a


def _bleed(mask, imgs, steps=8):
    """Grow islands outward so mipmaps do not pull in the background."""
    mask = mask.copy()
    for _ in range(steps):
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            near = np.roll(mask, (dy, dx), (0, 1)) & ~mask
            for im in imgs:
                im[near] = np.roll(im, (dy, dx), (0, 1))[near]
            mask |= near
    return mask


def _occlusion(o, res, samples=24):
    """Ambient occlusion from Cycles, baked in the object's UVs (1 = open, 0 = blocked)."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device, sc.cycles.samples = "CPU", samples
    img = bpy.data.images.new("ao", res, res, float_buffer=True)
    mat = bpy.data.materials.new("ao")
    mat.use_nodes = True
    node = mat.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = img
    mat.node_tree.nodes.active = node
    o.data.materials.clear()
    o.data.materials.append(mat)
    if not sc.world:
        sc.world = bpy.data.worlds.new("w")
    sc.world.light_settings.distance = max(o.dimensions) * 0.35
    hidden = [x for x in bpy.data.objects if x is not o and not x.hide_render]
    for x in hidden:
        x.hide_render = True
    activate(o)
    bpy.ops.object.bake(type="AO", margin=8)
    for x in hidden:
        x.hide_render = False
    a = np.empty(res * res * 4, np.float32)
    img.pixels.foreach_get(a)
    o.data.materials.clear()
    bpy.data.images.remove(img)
    bpy.data.materials.remove(mat)
    return a.reshape(res, res, 4)[:, :, 0]


def bake(o, zones: dict, res: int, out: Path, ao=0.55, texname=None):
    """Write <name>_Color/_Normal/_Roughness/_Metalness.png (plus _Emissive when any zone glows) and assign
    them to a Principled material, so the FBX import can pick them up."""
    names = json.loads(o.data["zones"])
    idx, pos, nor, studs = _raster(o, res)
    mask = idx >= 0
    rgb = np.zeros((res, res, 3))
    rough, metal, height, glow = (np.zeros((res, res)) for _ in range(4))
    for i, name in enumerate(names):
        k = idx == i
        if not k.any():
            continue
        n = nor[k] / np.maximum(np.linalg.norm(nor[k], axis=1, keepdims=True), 1e-6)
        rgb[k], rough[k], metal[k], height[k], glow[k] = shade(zones[name], pos[k].astype(float), n)
    if ao:
        occ = _occlusion(o, res)
        shadow = 1 - ao * (1 - np.clip(occ, 0, 1)) * (1 - glow)
        rgb *= shadow[:, :, None]
    nmap = normal_map(height, idx, studs / res)
    _bleed(mask, [rgb, rough, metal, nmap, glow])
    empty = ~_bleed(mask, [])
    rgb[empty] = rgb[mask].mean(0)
    nmap[empty] = (0.5, 0.5, 1)
    rough[empty] = 0.7
    files = write_maps(out, texname or o.name, rgb, nmap, rough, metal, glow)
    assign(o, texname or o.name, files)
    return files


def normal_map(height, idx, step):
    """Tangent-space normals (OpenGL, +V up) from a height field in studs, differenced inside each island only.
    Array row 0 is v = 0; images are flipped when written. `step` is studs per texel."""
    grads = []
    for axis in (1, 0):
        ahead, behind = np.roll(height, -1, axis), np.roll(height, 1, axis)
        a_ok, b_ok = np.roll(idx, -1, axis) == idx, np.roll(idx, 1, axis) == idx
        g = np.where(a_ok, ahead, height) - np.where(b_ok, behind, height)
        grads.append(g / (np.maximum(a_ok.astype(int) + b_ok, 1) * step))
    n = np.stack([-grads[0], -grads[1], np.ones_like(height)], 2)
    return n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5


def write_maps(out, base, rgb, nmap, rough, metal, glow=None):
    """Colour and normal at full size; roughness, metalness and emissive at half, where the eye does not notice."""
    res = len(rgb)
    half = lambda a: a.reshape(res // 2, 2, res // 2, 2).mean((1, 3))
    maps = {"Color": rgb, "Normal": nmap, "Roughness": half(rough), "Metalness": half(metal)}
    if glow is not None and glow.max() > 0:
        maps["Emissive"] = half(glow)
    files = {}
    for kind, img in maps.items():
        files[kind] = out / f"{base}_{kind}.png"
        write_png(files[kind], img[::-1])
    return files


def assign(o, name, files):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")

    def image(kind, data=True):
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = bpy.data.images.load(str(files[kind]), check_existing=True)
        if data:
            node.image.colorspace_settings.name = "Non-Color"
        return node.outputs["Color"]

    nt.links.new(image("Color", False), bsdf.inputs["Base Color"])
    nt.links.new(image("Roughness"), bsdf.inputs["Roughness"])
    nt.links.new(image("Metalness"), bsdf.inputs["Metallic"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(image("Normal"), nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if "Emissive" in files:
        nt.links.new(nt.nodes[bsdf.name].inputs["Base Color"].links[0].from_socket, bsdf.inputs["Emission Color"])
        nt.links.new(image("Emissive"), bsdf.inputs["Emission Strength"])
    o.data.materials.clear()
    o.data.materials.append(mat)


# --- Export and previews ---------------------------------------------------------------------------------------


def export(objs, path: Path):
    """FBX with the settings in Roblox's export guide: FBX Unit Scale, no leaf bones, no baked animation."""
    path.parent.mkdir(parents=True, exist_ok=True)
    for x in bpy.context.selected_objects:
        x.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(
        filepath=str(path),
        use_selection=True,
        object_types={"MESH"},
        apply_scale_options="FBX_SCALE_UNITS",
        axis_forward="-Z",
        axis_up="Y",
        mesh_smooth_type="OFF",
        use_mesh_modifiers=True,
        add_leaf_bones=False,
        bake_anim=False,
        path_mode="COPY",
        embed_textures=True,
    )


def preview(groups, path: Path, cell=2.6, height=None, turns=None, res=300, samples=12):
    """Orthographic contact sheet: one column per group, one row per turn (default front, side, three-quarter)."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device, sc.cycles.samples, sc.cycles.use_denoising = "CPU", samples, True
    height = height or cell
    if not sc.world:
        sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (0.32, 0.29, 0.34, 1)
    bg.inputs["Strength"].default_value = 0.9
    sc.view_settings.view_transform = "Standard"
    lights = []
    for loc, energy, col in (((-6, 9, 9), 3.2, (1, 0.93, 0.82)), ((8, 3, 5), 1.2, (0.8, 0.86, 1)), ((0, -8, 6), 1.6, (1, 0.6, 0.35))):
        l = bpy.data.lights.new("key", "SUN")
        l.energy, l.color, l.angle = energy, col, 0.15
        lo = bpy.data.objects.new("key", l)
        lo.rotation_euler = (-Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        sc.collection.objects.link(lo)
        lights.append(lo)
    copies = []
    turns = [math.radians(t) for t in turns or (0.0, 90.0, 35.0)]
    for col, objs in enumerate(groups):
        co = np.concatenate([np.array([o.matrix_world @ v.co for v in o.data.vertices]) for o in objs])
        mid = Vector((co.min(0) + co.max(0)) / 2)
        for row, turn in enumerate(turns):
            tilt = Matrix.Rotation(math.radians(-20), 4, "X") if row == 2 else Matrix.Identity(4)
            # The camera looks along -Y from +Y, so +X is to the left; lay columns out along -X.
            place = Matrix.Translation((-(col + 0.5) * cell, 0, -(row + 0.5) * height)) @ tilt @ Matrix.Rotation(turn, 4, "Z")
            for o in objs:
                c = o.copy()
                c.matrix_world = place @ Matrix.Translation(-mid) @ o.matrix_world
                sc.collection.objects.link(c)
                copies.append(c)
    originals = [o for o in bpy.data.objects if o.type == "MESH" and o not in copies]
    for o in originals:
        o.hide_render = True
    w, h = cell * len(groups), height * len(turns)
    cam = bpy.data.cameras.new("cam")
    cam.type, cam.ortho_scale = "ORTHO", max(w, h)
    co = bpy.data.objects.new("cam", cam)
    co.location = (-w / 2, 40, -h / 2)
    co.rotation_euler = (math.pi / 2, 0, math.pi)
    sc.collection.objects.link(co)
    sc.camera = co
    k = res / cell
    sc.render.resolution_x, sc.render.resolution_y = round(w * k), round(h * k)
    sc.render.image_settings.file_format = "JPEG"
    sc.render.image_settings.quality = 88
    path.parent.mkdir(parents=True, exist_ok=True)
    sc.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    for o in copies + lights + [co]:
        bpy.data.objects.remove(o)
    for o in originals:
        o.hide_render = False


def options() -> dict:
    """`--check` only validates geometry and writes the manifest; `--no-preview` skips renders; `--only A,B`
    builds just those models and leaves the manifest alone, so several can run side by side."""
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    only = argv[argv.index("--only") + 1].split(",") if "--only" in argv else None
    return dict(check="--check" in argv, preview="--no-preview" not in argv, only=only)


def run(set_name: str, models: dict, sheets: dict, cell=2.6, height=None, turns=None):
    """Build, check, bake and export every model in a set, then write its manifest and preview sheets.

    models: {model: [dict(name, shape, zones, res, tris, bounds?, tex?)]}
    sheets: {file: [model, ...]}; use a tuple of object names in place of a model to show only those parts.
    """
    opt = options()
    reset()
    out = SOURCE / set_name
    built, manifest = {}, {}
    for model, parts in models.items():
        if opt["only"] and model not in opt["only"]:
            continue
        t0 = time.time()
        objs = []
        for p in parts:
            o = build(p["name"], p["shape"], res=p["res"], uvmap=p.get("uvmap"))
            info = check(o, p["tris"], p.get("bounds"))
            if not opt["check"]:
                bake(o, p["zones"], p["res"], out / "textures", p.get("ao", 0.55), p.get("tex"))
            manifest[p["name"]] = dict(model=model, **info)
            objs.append(o)
            print(f"  {p['name']}: {info['tris']} tris, size {info['size']}")
        if not opt["check"]:
            export(objs, out / f"{model}.fbx")
        built[model] = objs
        print(f"{model}: {time.time() - t0:.1f}s")
    if not opt["only"]:
        out.mkdir(parents=True, exist_ok=True)
        (out / "manifest.json").write_text(json.dumps(manifest, indent=1) + "\n", encoding="utf-8", newline="\n")
    if opt["preview"] and not opt["check"]:
        for file, names in sheets.items():
            every = {o.name: o for objs in built.values() for o in objs}
            groups = [[every[p] for p in n if p in every] if isinstance(n, tuple) else built.get(n) for n in names]
            groups = [g for g in groups if g]
            if groups:
                pick = lambda x: x.get(file) if isinstance(x, dict) else x
                preview(groups, PREVIEWS / f"{file}.jpg", pick(cell), pick(height), pick(turns))
