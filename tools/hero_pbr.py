"""PBR texture sets for the four locked hero meshes, and a script that puts matching UVs on them.

The hero meshes live in assets/models/HeroMeshes as Roblox mesh ids, so their geometry is not in this repository.
Their sizes are, though, and that is enough: every UV here is a fixed projection of the mesh's bounding box, so
the maps can be painted without the mesh and still line up with it.

  box    front/back, sides and top/bottom each get a region of the sheet, at one scale (portal frames)
  disc   seen from above, plus a strip for the rim walls (dinner plate)
  tile   seamless map, any unwrap works (chandelier gold and candle wax)

1. Paint the maps (no mesh needed):
     python -I tools/hero_pbr.py            or   blender --background --python tools/hero_pbr.py
   Writes assets/source/hero/textures/<Mesh>_Color/_Normal/_Roughness/_Metalness.png
2. Apply the UVs to your Blender source of a hero mesh (.blend or .fbx, 1 unit = 1 stud, Z up):
     blender --background --python tools/hero_pbr.py -- --apply path\\to\\IgnorancePortalFrame.blend
   Writes assets/source/hero/<file>.fbx with the maps assigned. It stops if a mesh's size differs from the
   locked one, and it never moves a vertex.
"""

import math
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy
from meshkit import SOURCE, activate, assign, cells, export, fbm, hexrgb, noise, normal_map, reset, shade, smooth, write_maps, zone

TEX = SOURCE / "hero" / "textures"
GAP = 0.01


def courses(p, first, pitch, count):
    """The grooves carved round both piers, `count` of them, `pitch` studs apart from height `first`: distance to the
    nearest, plus a random tone per block. Only these are painted: any other joint would cut across the mouldings."""
    at = (p[:, 2] - first) / pitch
    d = np.abs(at - np.clip(np.round(at), 0, count - 1)) * pitch
    row = np.clip(np.floor(at) + 1, 0, count)
    tone = noise(np.column_stack([row * 7.3, np.sign(p[:, 0]) * 3.7, row]) + 0.5, 77)
    return d, tone

def limestone(p, n, rgb, rough, metal, h, glow):
    d, tone = courses(p, 2.6, 1.45, 9)
    wear = fbm(p * 0.9, 4, 12)
    joint = smooth(0.12, 0.03, d + 0.05 * (wear - 0.5))
    rgb = rgb * (0.86 + 0.28 * tone[:, None])
    grime = smooth(3.5, -0.5, p[:, 2] + 2.5 * (wear - 0.5))[:, None]
    rgb = rgb * (1 - 0.4 * grime) + hexrgb("4B4F3E") * 0.25 * grime
    rgb = rgb * (1 - 0.5 * joint[:, None])
    return rgb, np.clip(rough + 0.08 * joint, 0, 1), metal, h - 0.02 * joint, glow


def royal_marble(p, n, rgb, rough, metal, h, glow):
    d, tone = courses(p, 2.8, 1.5, 11)
    q = p * 0.32
    warp = np.column_stack([fbm(q + k * 9, 4, 40 + k) for k in range(3)]) * 2.2
    vein = smooth(0.022, 0.0, np.abs(fbm(q + warp, 4, 50) - 0.5))
    fine = smooth(0.012, 0.0, np.abs(fbm(q * 2.6 + warp, 4, 60) - 0.5)) * 0.4
    gold = np.maximum(vein, fine) * smooth(0.42, 0.62, fbm(q * 0.8, 2, 70)) * 0.6
    rgb = rgb * (0.85 + 0.3 * tone[:, None])
    rgb = rgb * (1 - gold[:, None]) + hexrgb("B98F45") * gold[:, None]
    joint = smooth(0.09, 0.03, d)
    rgb = rgb * (1 - 0.6 * joint[:, None])
    return rgb, rough * (1 - 0.3 * gold) + 0.3 * joint, np.clip(gold * 0.9, 0, 1), h - 0.02 * joint + 0.004 * gold, glow


def porcelain(p, n, rgb, rough, metal, h, glow):
    r, a = np.hypot(p[:, 0], p[:, 1]), np.arctan2(p[:, 1], p[:, 0])
    # Fine crackle in the glaze, warm toning toward the rim.
    d1, d2 = cells(p * (0.9, 0.9, 0.0) + fbm(p * 0.6, 3, 5)[:, None] * 0.8, 15)
    crackle = smooth(0.035, 0.0, d2 - d1) * smooth(0.35, 0.65, fbm(p * 0.12, 3, 8))
    rgb = rgb * (1 - 0.16 * crackle[:, None])
    rgb = rgb * (1 - 0.1 * smooth(20, 36, r)[:, None] * (0.0, 0.35, 1.0))
    # A quiet wine-red garland between the two gold rings: a stem wave, leaves and berries.
    k = 24
    wave = 26.0 + 0.9 * np.sin(k / 2 * a)
    stem = smooth(0.16, 0.06, np.abs(r - wave))
    cell = (a / math.tau * k * 2) % 1 - 0.5
    side = np.where(np.floor(a / math.tau * k * 2) % 2 == 0, 1, -1)
    u, v = cell * math.tau * 26 / (k * 2), r - wave - side * 1.05
    leaf = smooth(1.0, 0.82, (np.abs(u) / 0.95) ** 1.5 + (np.abs(v) / 0.62) ** 1.5) * (1 - 0.6 * smooth(0.07, 0.02, np.abs(v)))
    berry = smooth(0.3, 0.2, np.hypot(np.abs(cell) * math.tau * 26 / (k * 2) - 1.7, r - wave + side * 0.7))
    lines = np.maximum(smooth(0.1, 0.05, np.abs(r - 23.4)), smooth(0.1, 0.05, np.abs(r - 28.6)))
    ink = np.maximum.reduce([stem, leaf, berry, lines])[:, None] * 0.8
    rgb = rgb * (1 - ink) + hexrgb("7A1226") * ink
    return rgb, rough + 0.12 * crackle, metal, h - 0.01 * crackle, glow


# Roblox sizes (x, y, z) are read from the .rbxm files; colours follow Theme.luau.
MESHES = {
    "IgnorancePortalFrame": dict(size=(18.6, 20.5, 4.6), uv="box", res=1024, base=0.0, zone=zone("8C8A92", "6E6B74", rough=0.88, rough2=0.95, pattern="stone", scale=0.8, bump=0.05, paint=limestone)),
    "HUBRISPortalFrame": dict(size=(23.6, 25.0, 5.6), uv="box", res=1024, base=0.0, zone=zone("5E471C", "33260F", rough=0.26, rough2=0.38, pattern="soft", scale=0.35, bump=0.006, paint=royal_marble)),
    "DinnerPlateTrapDoor": dict(size=(72.0, 1.4, 72.0), uv="disc", res=2048, zone=zone("F4EEE2", "E7DECD", rough=0.14, rough2=0.2, pattern="soft", scale=0.08, bump=0.004, paint=porcelain)),
    "DinnerPlateTrapDoor_Gold": dict(size=(71.9, 1.142, 71.9), uv="disc", res=1024, zone=zone("C9A24A", "9C7428", rough=0.26, rough2=0.42, metal=1, pattern="hammered", scale=1.2, bump=0.02)),
    "ArenaChandelier": dict(size=(11.0, 11.453, 10.951), uv="tile", res=512, tile=4.0, zone=zone("C9A24A", "8E6A24", rough=0.24, rough2=0.42, metal=1, pattern="hammered", scale=3.0, bump=0.012)),
    "ArenaChandelier_Candle": dict(size=(10.56, 1.16, 10.56), uv="tile", res=256, tile=2.0, zone=zone("FFF6DF", "E8D5A8", rough=0.5, rough2=0.62, pattern="soft", scale=3.0, bump=0.01)),
}


def regions(size):
    """Box layout in studs: front W x H at the origin, sides D x H to its right, top W x D above it."""
    w, h, d = size
    total = max(w + d, h + d) * (1 + 2 * GAP)
    g = total * GAP
    return total, dict(front=(0, 0, w, h), side=(w + g, 0, d, h), top=(0, h + g, w, d))


def paint(name, m):
    res, size = m["res"], m["size"]
    w, h, d = size
    idx = np.zeros((res, res), int)
    c = (np.arange(res) + 0.5) / res
    U, V = np.meshgrid(c, c)
    P = np.zeros((res, res, 3))
    if m["uv"] == "box":
        total, reg = regions(size)
        step = total / res
        x, y = U * total, V * total
        # Spare space continues the front face, so mipmaps never pull in a foreign colour.
        P[:] = np.stack([x - w / 2, np.full_like(x, d / 2), y], 2)
        x0, y0, rw, rh = reg["side"]
        k = (x > x0 - step * 4) & (y <= y0 + rh)
        P[k] = np.stack([np.full_like(x, w / 2), x - x0 - d / 2, y], 2)[k]
        idx[k] = 1
        x0, y0, rw, rh = reg["top"]
        k = y > y0 - step * 4
        P[k] = np.stack([x - w / 2, y - y0 - d / 2, np.full_like(x, h)], 2)[k]
        idx[k] = 2
    elif m["uv"] == "disc":
        step = w / 0.95 / res
        P[:, :, 0], P[:, :, 1] = (U - 0.5) * w / 0.95, (V - 0.525) * w / 0.95
        k = V < 0.045
        a = (U[k] - 0.5) * math.tau
        P[k] = np.stack([np.cos(a) * w / 2, np.sin(a) * w / 2, V[k] / 0.04 * h], 1)
        idx[k] = 1
    else:
        # A torus walk through 3D noise repeats exactly at the edges.
        t = m["tile"]
        step = t / res
        a, b, r = U * math.tau, V * math.tau, t / math.tau
        R = r * 2.2
        P = np.stack([(R + r * np.cos(b)) * np.cos(a) / 1.6, (R + r * np.cos(b)) * np.sin(a) / 1.6, r * np.sin(b)], 2)
    rgb, rough, metal, height, _ = shade(m["zone"], P.reshape(-1, 3), np.zeros((res * res, 3)))
    f = lambda a: a.reshape(res, res)
    if m["uv"] == "tile":
        idx[:] = 0  # np.roll wraps, which is exactly right for a seamless map
    write_maps(TEX, name, rgb.reshape(res, res, 3), normal_map(f(height), idx, step), f(rough), f(metal))
    print(f"painted {name} at {res}")


def unwrap(o, m):
    me = o.data
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    lo, hi = co.min(0), co.max(0)
    got = (hi - lo)[[0, 2, 1]]
    if np.abs(got - m["size"]).max() > 0.02 * max(m["size"]):
        raise SystemExit(f"{o.name}: size {np.round(got, 2)} is not the locked {m['size']}. Apply scale and rotation, or check units.")
    while me.uv_layers:
        me.uv_layers.remove(me.uv_layers[0])
    uv = me.uv_layers.new(name="UVMap")
    if m["uv"] == "tile":
        activate(o)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.004)
        bpy.ops.object.mode_set(mode="OBJECT")
        return
    p = co - ((lo + hi) / 2 * (1, 1, 0) + lo * (0, 0, 1))
    w, h, d = m["size"]
    for f in me.polygons:
        n = np.abs(np.array(f.normal))
        q = p[list(f.vertices)]
        if m["uv"] == "box":
            total, reg = regions(m["size"])
            if n[2] > max(n[0], n[1]):
                x0, y0, _, _ = reg["top"]
                st = np.column_stack([x0 + q[:, 0] + w / 2, y0 + q[:, 1] + d / 2]) / total
            elif n[0] > n[1]:
                x0, y0, _, _ = reg["side"]
                st = np.column_stack([x0 + q[:, 1] + d / 2, y0 + q[:, 2]]) / total
            else:
                st = np.column_stack([q[:, 0] + w / 2, q[:, 2]]) / total
        elif n[2] > 0.3:
            st = np.column_stack([q[:, 0] / w * 0.95 + 0.5, q[:, 1] / w * 0.95 + 0.525])
        else:
            a = np.arctan2(q[:, 1], q[:, 0]) / math.tau
            if a.max() - a.min() > 0.5:  # the face crosses the seam: pin it to the near edge
                a = np.where(a < 0, 0.5, a)
            st = np.column_stack([a + 0.5, np.clip(q[:, 2] / h, 0, 1) * 0.04])
        for i, l in enumerate(f.loop_indices):
            uv.data[l].uv = np.clip(st[i], 0, 1)


def apply(path: Path):
    reset()
    if path.suffix.lower() == ".blend":
        bpy.ops.wm.open_mainfile(filepath=str(path))
    else:
        bpy.ops.import_scene.fbx(filepath=str(path))
    objs = []
    for o in [x for x in bpy.data.objects if x.type == "MESH" and x.name in MESHES]:
        activate(o)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        before = [tuple(v.co) for v in o.data.vertices]
        unwrap(o, MESHES[o.name])
        assert before == [tuple(v.co) for v in o.data.vertices], "geometry is locked"
        kinds = ("Color", "Normal", "Roughness", "Metalness")
        assign(o, o.name, {k: TEX / f"{o.name}_{k}.png" for k in kinds})
        objs.append(o)
        print(f"{o.name}: UVs applied, {sum(len(f.vertices) - 2 for f in o.data.polygons)} tris unchanged")
    if not objs:
        raise SystemExit(f"no hero mesh in {path.name}; expected objects named {', '.join(MESHES)}")
    # Untextured companions (the neon flames) ride along unchanged.
    objs += [x for x in bpy.data.objects if x.type == "MESH" and x.name.endswith("_Flame")]
    export(objs, SOURCE / "hero" / f"{path.stem}.fbx")


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else sys.argv[1:]
    if "--apply" in argv:
        return apply(Path(argv[argv.index("--apply") + 1]).resolve())
    for name, m in MESHES.items():
        if not argv or name in argv:
            paint(name, m)


if __name__ == "__main__":
    main()
