"""Render every Movement Style worn on a blocky R15 dummy, to check fit before importing anything.

Loads the exported FBX files, so it shows exactly what Studio will get. Placement follows
src/shared/Config/StyleMeshes.luau. Run tools/build_styles.py first.

Usage: blender --background --python tools/preview_fit.py     or     python -I tools/preview_fit.py
"""

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy
from mathutils import Matrix
from meshkit import PREVIEWS, SOURCE, Shape, bake, blob, build, preview, reset, zone

# Classic R15 parts: name, size (x, depth, height), centre with the feet at z = 0 and +Y forward.
BODY = [
    ("Head", (1.2, 1.2, 1.2), (0, 0, 4.6), 0.55),
    ("Torso", (2, 1, 2), (0, 0, 3), 0.2),
    ("LArm", (0.95, 0.95, 2), (-1.5, 0, 3), 0.2),
    ("RArm", (0.95, 0.95, 2), (1.5, 0, 3), 0.2),
    ("LLeg", (0.96, 0.96, 2), (-0.5, 0, 1), 0.2),
    ("RLeg", (0.96, 0.96, 2), (0.5, 0, 1), 0.2),
]
HAT, BACK = (0, 0, 5.2), (0, -0.5, 3.2)
GEAR = {
    "Hedgehog": [("Hedgehog_Quills", BACK)],
    "Astronaut": [("Astronaut_Pack", BACK)],
    "Zombie": [("Zombie_Grave", BACK)],
    "Wizard": [("Wizard_Grimoire", BACK)],
    "Caveman": [("Caveman_Cape", BACK)] + [("Caveman_Pauldron", (x * 1.5, 0, 3.95)) for x in (-1, 1)],
    "Robot": [("Robot_Batteries", BACK)],
}


def load(name, at):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(SOURCE / "styles" / f"{name}.fbx"), axis_forward="-Z", axis_up="Y")
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        o.matrix_world = Matrix.Translation(at) @ o.matrix_world
    bpy.context.view_layer.update()
    return new


def main():
    reset()
    dummy = []
    skin = dict(skin=zone("C9B7A6", "BBA692", rough=0.7, pattern="flat"), eye=zone("1A1722", pattern="flat"))
    for name, size, at, square in BODY:
        s = Shape().add(*blob(*size, square, 24, 14), "skin", at=at)
        if name == "Head":
            for x in (-1, 1):
                s.add(*blob(0.14, 0.08, 0.24, 1, 12, 8), "eye", at=(x * 0.2, 0.59, 4.65))
        o = build("Dummy" + name, s)
        bake(o, skin, 64, Path(bpy.app.tempdir), ao=0)
        dummy.append(o)
    groups = []
    for style in ("Robot", "Hedgehog", "Astronaut", "Wizard", "Zombie", "Caveman"):
        worn = load(f"{style}_Hat", HAT)
        for name, at in GEAR.get(style, []):
            worn += load(name, at)
        for x in (-0.5, 0.5):
            worn += load(f"{style}_Boot", (x, 0, 0.0))
        groups.append(dummy + worn)
    preview(groups, PREVIEWS / "style-fit.jpg", 4.4, 7.4, (25.0, 200.0), res=330)


if __name__ == "__main__":
    main()
