"""Renders Lanternmoor's things and its ground, in Blender, to PNG.

    <python with bpy> tools/art/rpg3d/render.py props <folder> [names...]
    <python with bpy> tools/art/rpg3d/render.py ground <map> <file.png> [x0 y0 x1 y1]
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402

import kit  # noqa: E402
import models  # noqa: E402


def finish(path):
    """A touch of sharpening, as hand-made tiles have, without touching the edges."""
    from PIL import Image, ImageFilter
    img = Image.open(path).convert("RGBA")
    a = img.getchannel("A")
    img = img.convert("RGB").filter(ImageFilter.UnsharpMask(0.8, 70, 0)).convert("RGBA")
    img.putalpha(a)
    img.save(path, optimize=True)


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
    else:
        import ground
        box = [float(v) for v in sys.argv[4:8]] or None
        ground.render(sys.argv[2], sys.argv[3], box)
        finish(sys.argv[3])
