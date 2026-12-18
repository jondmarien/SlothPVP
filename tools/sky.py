"""Draw the per-hour skybox faces from the sky gradient in src/shared/Config/Theme.luau.

Each face pixel is colored by its elevation angle only, so the four side faces are identical and
the faces meet without seams. Writes assets/sky/hourN-side.png and hourN-up.png for each hour,
plus one shared assets/sky/down.png. Re-run after changing the ramp, then re-upload the images.

Usage: python -I tools/sky.py
"""

import math
import random
import re
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SIZE = 512


def ramp() -> list[tuple[tuple[int, ...], tuple[int, ...]]]:
    theme = (ROOT / "src/shared/Config/Theme.luau").read_text(encoding="utf-8")
    pairs = re.findall(r'gradient\("([0-9A-Fa-f]{6})", "([0-9A-Fa-f]{6})"\)', theme)
    assert len(pairs) == 7, f"expected 7 sky gradients in Theme.luau, found {len(pairs)}"
    rgb = lambda h: tuple(int(h[i : i + 2], 16) for i in (0, 2, 4))
    return [(rgb(top), rgb(low)) for top, low in pairs]


def mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))


def shade(top, low, elevation: float):
    """Low color at the horizon, easing to the top color by ~50 degrees; dark below the horizon."""
    if elevation >= 0:
        t = min(elevation / 50.0, 1.0)
        t = t * t * (3 - 2 * t)
        return mix(low, top, t)
    t = min(-elevation / 10.0, 1.0)
    t = t * t * (3 - 2 * t)
    return mix(low, mix(top, (0, 0, 0), 0.85), t)


def face(top, low, kind: str, rng: random.Random) -> Image.Image:
    img = Image.new("RGB", (SIZE, SIZE))
    px = img.load()
    for y in range(SIZE):
        v = 1 - 2 * (y + 0.5) / SIZE  # +1 at the top row
        for x in range(SIZE):
            u = 2 * (x + 0.5) / SIZE - 1
            if kind == "side":
                elevation = math.degrees(math.atan2(v, math.hypot(u, 1)))
            elif kind == "up":
                elevation = math.degrees(math.atan2(1, math.hypot(u, v)))
            else:
                elevation = -math.degrees(math.atan2(1, math.hypot(u, v)))
            c = shade(top, low, elevation)
            # One level of dither so the gradient does not band.
            px[x, y] = tuple(max(0, min(255, round(ch + rng.uniform(-0.6, 0.6)))) for ch in c)
    return img


def main():
    out = ROOT / "assets/sky"
    out.mkdir(parents=True, exist_ok=True)
    rng = random.Random(7)
    hours = ramp()
    for i, (top, low) in enumerate(hours, start=1):
        face(top, low, "side", rng).save(out / f"hour{i}-side.png", optimize=True)
        face(top, low, "up", rng).save(out / f"hour{i}-up.png", optimize=True)
    face(hours[-1][0], hours[-1][1], "down", rng).save(out / "down.png", optimize=True)
    print(f"wrote {len(hours) * 2 + 1} faces to {out}")


if __name__ == "__main__":
    main()
