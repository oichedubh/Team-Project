"""Renders Lanternmoor's things and its ground, in Blender, to PNG.

    <python with bpy> tools/art/rpg3d/render.py props <folder> [names...]
    <python with bpy> tools/art/rpg3d/render.py people <folder> [names...]
    <python with bpy> tools/art/rpg3d/render.py monsters <folder> [names...]
    <python with bpy> tools/art/rpg3d/render.py ground <map> <file.webp> [x0 y0 x1 y1]

The game's own files, from the repository root (a map takes about ten minutes):
    render.py props game/assets/images/rpg
    render.py people game/assets/images/rpg
    render.py monsters game/assets/images/rpg
    render.py ground town game/assets/images/rpg/ground_town.webp
    render.py ground moor game/assets/images/rpg/ground_moor.webp

<python with bpy> is a Python that has Blender in it (free, GPL):
    python3 -m venv blender && blender/bin/pip install bpy pillow scipy shapely
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402

import kit  # noqa: E402
import models  # noqa: E402
import buildings  # noqa: E402,F401


def finish(path):
    """A touch of sharpening, as hand-made tiles have, without touching the edges."""
    from PIL import Image, ImageFilter
    img = Image.open(path).convert("RGBA")
    a = img.getchannel("A")
    img = img.convert("RGB").filter(ImageFilter.UnsharpMask(0.8, 70, 0)).convert("RGBA")
    img.putalpha(a)
    img.save(path, optimize=True)
    return img


def prop(name, folder, samples=96):
    m = models.make(name)
    scene = kit.fresh(samples)
    m.place()
    # Unseen ground, so light bounces up and the foot darkens.
    earth = kit.Model()
    earth["earth"].box(-12, 12, -12, 12, -0.1, -0.002, (110, 102, 82), 0)
    earth.place(seen=False)
    p = m.points()
    half = math.ceil(np.abs(p[:, 0]).max() * 48 + 2) / 48
    top = math.ceil((p[:, 1] + p[:, 2]).max() * 48 + 2) / 48
    path = os.path.join(folder, f"prop_{name}.png")
    kit.shoot(path, -half, half, 0, top)
    finish(path)


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if sys.argv[1] == "props":
        os.makedirs(sys.argv[2], exist_ok=True)
        for name in sys.argv[3:] or models.MODELS:
            prop(name, sys.argv[2])
    elif sys.argv[1] == "people":
        import people
        os.makedirs(sys.argv[2], exist_ok=True)
        for name in sys.argv[3:] or people.PEOPLE:
            people.sheet(name, sys.argv[2])
    elif sys.argv[1] == "monsters":
        import monsters
        os.makedirs(sys.argv[2], exist_ok=True)
        for name in sys.argv[3:] or [*monsters.MONSTERS, "backdrop"]:
            if name == "backdrop":
                monsters.backdrop(os.path.join(sys.argv[2], "battle_moor.png"), finish)
            else:
                monsters.monster(name, sys.argv[2], finish)
    else:
        import ground
        box = [float(v) for v in sys.argv[4:8]] or None
        raw = os.path.splitext(sys.argv[3])[0] + ".png"
        ground.render(sys.argv[2], raw, box)
        img = finish(raw)
        if raw != sys.argv[3]:  # a whole map is far smaller as webp
            img.convert("RGB").save(sys.argv[3], quality=92, method=6)
            os.remove(raw)
