"""The moor's monsters, large for battles and small for the map, and the place
where battles happen.

    <python with bpy> tools/art/rpg3d/render.py monsters <folder> [names...]
"""
import math
import os

import bpy
import numpy as np

import buildings  # noqa: F401
import kit
import models
from kit import Model, vary
from models import rng_of


def lumpy(rng, at, radius, bumps=7, size=0.08, sides=40):
    """A ball with an uneven skin, as a grid of points."""
    t, a = np.linspace(-math.pi / 2, math.pi / 2, sides // 2 + 2)[:, None], np.linspace(0, math.tau, sides + 1)[None]
    d = np.stack([np.cos(t) * np.cos(a), np.cos(t) * np.sin(a), np.sin(t) + 0 * a], 2)
    r = 1.0
    for _ in range(bumps):
        w, o = rng.normal(0, 2.6, 3), rng.uniform(0, 6)
        r = r + size / math.sqrt(bumps) * 1.6 * np.sin(d @ w * 1.6 + o)
    return np.asarray(at) + d * r[..., None] * np.asarray(radius)


def on_grid(rng, grid, n, keep):
    """Points on a lumpy ball's skin where keep(direction) is true, and which way is out."""
    mid = grid.reshape(-1, 3).mean(0)
    i, j = rng.integers(1, grid.shape[0] - 1, n * 4), rng.integers(0, grid.shape[1] - 1, n * 4)
    weight = np.cos(np.linspace(-math.pi / 2, math.pi / 2, grid.shape[0]))[i]
    f, g = rng.random((2, n * 4, 1))
    i2 = np.minimum(i + 1, grid.shape[0] - 1)
    p = (grid[i, j] * (1 - f) + grid[i2, j] * f) * (1 - g) + (grid[i, j + 1] * (1 - f) + grid[i2, j + 1] * f) * g
    out = (p - mid) / (np.ptp(grid.reshape(-1, 3), axis=0) / 2) ** 2
    out /= np.linalg.norm(out, axis=1, keepdims=True)
    ok = (rng.random(n * 4) < weight) & keep(out)
    return p[ok][:n], out[ok][:n]


def hairs(shape, rng, at, way, length, colour, width):
    """Tapering hairs or spines from points."""
    n = len(at)
    side = np.cross(way, rng.normal(0, 1, (n, 3)))
    side /= np.linalg.norm(side, axis=1, keepdims=True) + 1e-9
    length, width = np.broadcast_to(length, (n,))[:, None], np.broadcast_to(width, (n,))[:, None]
    p = np.stack([at - side * width, at + side * width, at + way * length], 1)
    c = np.repeat(colour, 3, 0) * np.tile([[0.6], [0.6], [1.15]], (n, 1))
    shape.add(p, np.arange(n * 3).reshape(n, 3), np.clip(c, 0, 255))


def cones(shape, at, way, length, width, colour):
    for p, d, l, w, c in zip(at, way, length, width, colour):
        t = np.linspace(0, 1, 5)[:, None]
        shape.tube(p + d * l * t + np.array([0, 0.0, -0.08]) * l * t ** 2, w * (1 - t[:, 0] ** 1.2) + 0.002, c, 7)


def eye(m, at, r, colour, lid, tilt):
    """A glowing eye with a dark slit under a heavy lid."""
    x, y, z = at
    m["goods"].ball((x, y + r * 0.35, z), (r * 1.35, r * 0.7, r * 1.25), np.array(lid) * 0.35, 18)
    m["glow"].ball((x, y, z), (r, r * 0.5, r * 0.86), colour, 18)
    m["face"].ball((x, y - r * 0.46, z - r * 0.05), (r * 0.26, r * 0.12, r * 0.52), (24, 14, 14), 12)
    m["glow"].ball((x - r * 0.35, y - r * 0.5, z + r * 0.32), (r * 0.15, r * 0.06, r * 0.15), (255, 250, 230), 8)
    s = 1 if x > 0 else -1
    path = [[x - r * 1.35, y - r * 0.4, z + r * (0.75 + tilt * s * -1)], [x, y - r * 0.72, z + r * 0.92], [x + r * 1.35, y - r * 0.4, z + r * (0.75 + tilt * s)]]
    m["mud"].tube(path, [r * 0.3, r * 0.42, r * 0.3], lid, 10)


def bogling():
    """A lump of living bog with a bad temper."""
    m, rng = Model(), rng_of("bogling")
    mud = (96, 82, 58)
    body = lumpy(rng, (0, 0, 0.62), (0.98, 0.78, 0.66), 9, 0.1, 56)
    body[..., 2] = np.maximum(body[..., 2], 0.02)
    m["mud"].sheet(body, mud)
    foot = lumpy(rng, (0, 0, 0.05), (1.2, 0.92, 0.17), 9, 0.14, 48)
    foot[..., 2] = np.maximum(foot[..., 2], 0)
    m["mud"].sheet(foot, np.array(mud) * 0.8)
    for s in (-1, 1):  # arms of mud, resting on the ground
        m["mud"].tube([[s * 0.8, -0.2, 0.72], [s * 1.08, -0.38, 0.52], [s * 1.08, -0.62, 0.22], [s * 1.0, -0.78, 0.12]], [0.2, 0.19, 0.16, 0.17], mud, 16)
        for k in range(3):
            m["mud"].tube([[s * (0.88 + k * 0.12), -0.8, 0.14], [s * (0.86 + k * 0.14), -0.98, 0.05]], [0.075, 0.045], np.array(mud) * 0.9, 8)
    p, out = on_grid(rng, body, 2600, lambda d: d[:, 2] + 0.2 * np.sin(d[:, 0] * 9) > 0.66)
    hairs(m["grass"], rng, p, out * [1, 1, 0.6] + rng.normal(0, 0.35, (len(p), 3)) + [0, 0, 0.45], rng.uniform(0.06, 0.2, len(p)), vary(rng, (92, 116, 46), len(p), 0.25), 0.016)
    for x, y, h in ((-0.3, 0.1, 0.62), (-0.14, 0.2, 0.8), (0.26, 0.12, 0.56)):  # bulrushes on its head
        m["round"].tube([[x, y, 1.15], [x * 1.1, y, 1.2 + h * 0.6], [x * 1.25, y, 1.2 + h]], 0.016, (104, 116, 56), 6)
        m["round"].ball((x * 1.25, y, 1.22 + h), (0.045, 0.045, 0.12), (94, 62, 40), 10)
    for x in (-0.33, 0.33):
        eye(m, (x, -0.7, 0.86), 0.165, (242, 186, 62), np.array(mud) * 0.8, 0.5)
    a = np.linspace(0, math.tau, 40)
    lips = np.stack([0.46 * np.cos(a), -0.76 + 0.09 * np.cos(a) ** 2, 0.44 + 0.15 * np.sin(a) + 0.12 * np.cos(a) ** 2], 1)
    m["mud"].tube(lips, 0.05, np.array(mud) * 0.75, 8)
    m["face"].ball((0, -0.66, 0.48), (0.45, 0.1, 0.17), (26, 14, 12), 24)
    for x, up in ((-0.3, 1), (-0.1, 1), (0.12, 1), (0.31, 1), (-0.2, -1), (0.02, -1), (0.22, -1)):
        z = 0.44 - up * 0.13 + 0.12 * (x / 0.46) ** 2
        cones(m["goods"], [np.array([x, -0.78, z])], [np.array([0, -0.15, up * 1.0])], [0.17], [0.05], [(206, 192, 150)])
    for _ in range(26):  # wet pebbles caught in it
        q, o = on_grid(rng, body, 1, lambda d: d[:, 2] < 0.4)
        if len(q):
            m["cobble"].ball(q[0], rng.uniform(0.03, 0.075), vary(rng, (118, 110, 94), 1, 0.15)[0], 8)
    return m


def gloomcap():
    """A sorrowful mushroom that shares its sorrow."""
    m, rng = Model(), rng_of("gloomcap")
    pale = (178, 168, 146)
    m["skin2"].lathe([[0.5, 0.05], [0.53, 0.2], [0.46, 0.5], [0.38, 0.85], [0.36, 1.2], [0.4, 1.32]], (0, 0, 0), pale, 40, lambda a, h: 1 + 0.025 * np.sin(a * 9 + h * 3) + 0.03 * np.sin(a * 2 + h * 2))
    for s in (-1, 1):
        m["skin2"].ball((s * 0.27, -0.22, 0.08), (0.24, 0.32, 0.13), np.array(pale) * 0.9, 20)
        m["skin2"].tube([[s * 0.4, -0.1, 0.85], [s * 0.6, -0.22, 0.66], [s * 0.58, -0.38, 0.48]], [0.1, 0.09, 0.1], pale, 14)
        m["skin2"].ball((s * 0.57, -0.41, 0.44), 0.115, pale, 14)
    t = np.linspace(0, 1, 16)
    cap = np.stack([1.12 * np.sin(t * 1.62) ** 0.8, 1.22 + 0.92 * np.cos(t * 1.55)], 1)
    wave = lambda a, h: 1 + 0.035 * np.sin(a * 5 + 1) * np.clip(2.1 - h, 0, 1) + 0.02 * np.sin(a * 11)
    m["cap"].lathe(cap, (0, 0, 0), (62, 66, 118), 72, wave)
    m["skin2"].lathe([[1.09, 1.23], [1.02, 1.16], [0.7, 1.24], [0.36, 1.3]], (0, 0, 0), np.array(pale) * 0.72, 144, lambda a, h: 1 + 0.018 * np.sign(np.sin(a * 72)))
    for _ in range(46):  # pale warts on the cap
        a, u = rng.uniform(0, math.tau), rng.uniform(0.05, 0.92)
        r, z = np.interp(u, t, cap[:, 0]), np.interp(u, t, cap[:, 1])
        size = rng.uniform(0.045, 0.125) * (1.1 - 0.4 * u)
        m["skin2"].ball((r * math.cos(a), r * math.sin(a), z), (size, size, size * 0.6), vary(rng, (178, 172, 160), 1, 0.08)[0], 12)
    m["cloth"].lathe([[0.37, 1.12], [0.5, 0.98], [0.56, 0.93], [0.38, 1.05]], (0, 0, 0), np.array(pale) * 0.95, 48, lambda a, h: 1 + 0.06 * np.sin(a * 12))
    for s in (-1, 1):
        x = s * 0.155
        m["face"].ball((x, -0.375, 0.76), (0.085, 0.045, 0.115), (30, 22, 38), 18)
        m["glow"].ball((x, -0.41, 0.75), (0.05, 0.025, 0.07), (150, 176, 232), 14)
        m["glow"].ball((x - 0.02, -0.435, 0.79), 0.016, (240, 244, 255), 8)
        m["skin2"].tube([[x - 0.1, -0.4, 0.86 - s * 0.045], [x, -0.44, 0.885], [x + 0.1, -0.4, 0.86 + s * 0.045 * -1]], 0.032, np.array(pale) * 0.8, 8)
        m["goods"].lathe([[0, 0.06], [0.018, 0], [0.026, -0.03], [0, -0.055]], (x + s * 0.035, -0.455, 0.6), (124, 158, 206), 10)
    a = np.linspace(0.35, math.pi - 0.35, 12)
    m["face"].tube(np.stack([0.115 * np.cos(a), np.full(12, -0.452), 0.47 + 0.065 * np.sin(a)], 1), 0.017, (52, 34, 38), 8)
    n = 260
    b = rng.uniform(0, math.tau, n)
    at = np.stack([0.62 * np.cos(b) * rng.uniform(0.8, 1.15, n), 0.55 * np.sin(b) * rng.uniform(0.8, 1.15, n), np.zeros(n)], 1)
    m["grass"].blades(rng, at, rng.uniform(0.08, 0.24, n), vary(rng, (84, 100, 48), n, 0.25), 0.4, 0.02)
    return m


def thornhide():
    """Old Thornhide: a boar as big as a cart, with the moor growing on its back."""
    m, rng = Model(), rng_of("thornhide")
    hide = (88, 66, 50)
    # It stands turned a little to its right, head low.
    face = kit.turn(z=-0.72)
    body = lumpy(rng, (0, 0.95, 1.12), (0.78, 1.35, 0.8), 8, 0.05, 60)
    hump = lumpy(rng, (0, 0.18, 1.45), (0.72, 0.78, 0.66), 8, 0.05, 48)
    head = lumpy(rng, (0, -0.72, 1.12), (0.52, 0.66, 0.52), 7, 0.04, 44)
    for g, c in ((body, 1), (hump, 0.95), (head, 1.05)):
        m["mud"].sheet(g, np.array(hide) * c)
    def fur(grid, n, long, keep=lambda d: d[:, 2] > -0.8, tint=hide):
        p, out = on_grid(rng, grid, n, keep)
        way = out * 0.55 + np.array([0, 0.75, -0.18]) + rng.normal(0, 0.16, (len(p), 3))
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        hairs(m["fur"], rng, p, way, long * rng.uniform(0.6, 1.2, len(p)), vary(rng, tint, len(p), 0.3, 0.04), 0.014)
    fur(body, 15000, 0.24)
    fur(hump, 11000, 0.27)
    fur(head, 6500, 0.14, lambda d: d[:, 1] > -0.75, np.array(hide) * 1.08)
    for x, y in ((-0.42, -0.02), (0.42, -0.02), (-0.44, 1.75), (0.44, 1.75)):
        m["mud"].tube([[x * 0.5, y, 1.25], [x * 0.92, y - 0.02, 0.95], [x * 1.08, y - 0.06, 0.62], [x * 1.05, y + 0.02, 0.32], [x * 1.05, y - 0.04, 0.12]], [0.2, 0.33, 0.22, 0.13, 0.13], np.array(hide) * 0.8, 16)
        thigh = lumpy(rng, (x * 0.95, y, 0.88), (0.33, 0.4, 0.46), 6, 0.04, 32)
        m["mud"].sheet(thigh, np.array(hide) * 0.9)
        fur(thigh, 2600, 0.17, lambda d: d[:, 2] > -0.95, np.array(hide) * 0.95)
        for s in (-1, 1):
            m["goods"].ball((x * 1.05 + s * 0.065, y - 0.1, 0.08), (0.08, 0.15, 0.09), (38, 30, 28), 12)
    # Snout, nose and tusks.
    m["mud"].tube([[0, -1.05, 1.02], [0, -1.35, 0.93], [0, -1.58, 0.88]], [0.4, 0.29, 0.25], np.array(hide) * 1.1, 24)
    m["goods"].ball((0, -1.6, 0.89), (0.27, 0.08, 0.215), (130, 88, 78), 22)
    for s in (-1, 1):
        m["face"].ball((s * 0.1, -1.675, 0.9), (0.052, 0.025, 0.075), (32, 18, 18), 12)
        t = np.linspace(0, 1, 10)
        tusk = np.stack([s * (0.22 + 0.27 * np.sin(t * 1.5)), -1.38 - 0.2 * np.sin(t * 2.4), 0.72 + 0.62 * t ** 1.4], 1)
        m["goods"].tube(tusk, 0.085 * (1 - t ** 1.7) + 0.006, (206, 194, 160), 12)
        small = np.stack([s * (0.2 + 0.12 * t), -1.48 - 0.05 * t, 0.74 + 0.26 * t], 1)
        m["goods"].tube(small, 0.05 * (1 - t ** 1.7) + 0.004, (194, 180, 146), 10)
        eye(m, (s * 0.29, -1.13, 1.3), 0.095, (236, 92, 44), np.array(hide) * 0.7, 0.75)
        u = np.linspace(0, 1, 8)[:, None]
        w = np.linspace(-1, 1, 9)[None]
        width = 0.2 * np.sin((u * 0.86 + 0.14) * math.pi) ** 0.7 * (1 - u * 0.55)
        ear = np.stack([s * (0.36 + 0.3 * u) + w * width * 0.6, -0.62 + 0.1 * w ** 2 + 0.1 * u + 0 * w, 1.46 + 0.44 * u + 0 * w - s * w * width * 0.6], 2)
        m["mud"].sheet(ear, np.array(hide) * 0.85)
    m["face"].tube([[-0.24, -1.42, 0.72], [0, -1.6, 0.68], [0.24, -1.42, 0.72]], 0.022, (36, 20, 18), 8)
    # Thorns down its back, longest at the shoulders.
    at, way, long, wide = [], [], [], []
    for grid, n in ((hump, 95), (body, 120)):
        p, out = on_grid(rng, grid, n, lambda d: (d[:, 2] > 0.45) & (np.abs(d[:, 0]) < 0.72))
        for q, o in zip(p, out):
            d = o + np.array([0, 0.55, 0.35]) + rng.normal(0, 0.12, 3)
            at.append(q - o * 0.04)
            way.append(d / np.linalg.norm(d))
            long.append(rng.uniform(0.3, 0.62) * (1.15 if grid is hump else 0.85) * (1.1 - 0.5 * abs(o[0])))
            wide.append(rng.uniform(0.035, 0.055))
    cones(m["round"], at, way, long, wide, vary(rng, (112, 92, 66), len(at), 0.22))
    for grid in (hump, body):  # moss
        p, out = on_grid(rng, grid, 5200, lambda d: (d[:, 2] > 0.1) & (np.sin(d[:, 0] * 7 + 1) + np.sin(d[:, 1] * 8) + d[:, 2] > 1.15))
        m["leaf"].leaves(rng, p + out * 0.09, out, rng.uniform(0.025, 0.05, len(p)), vary(rng, (92, 112, 48), len(p), 0.25))
    t = np.linspace(0, 1, 12)
    m["mud"].tube(np.stack([0.5 * t + 0.1 * np.sin(t * 7), 2.25 + 0.3 * t, 1.35 - 0.1 * t + 0.13 * np.cos(t * 7)], 1), 0.045 * (1 - t * 0.6), hide, 8)
    for shape in m.values():
        shape.v = [v @ face.T for v in shape.v]
    return m


kit.LOOK.update({
    "mud": (0.45, (1.6, 0.24), (9, 0.3, (1, 1, 1)), 0.7, 0.12, 0, True),
    "fur": (0.7, (1.2, 0.2), (6, 0.1, (1, 1, 1)), 0, 0, 0, False),
    "cap": (0.32, (1.4, 0.3), (9, 0.2, (1, 1, 1)), 0.25, 0, 0, True),
    "skin2": (0.7, (1.8, 0.14), (12, 0.14, (1, 1, 0.3)), 0.3, 0, 0, True),
})
kit.LOOK.setdefault("face", (0.4, (3, 0.0), (12, 0.0, (1, 1, 1)), 0, 0, 0, True))
# name: model, battle picture (width, height), squares across, map picture width
MONSTERS = {"bogling": (bogling, (340, 300), 2.75, 68), "gloomcap": (gloomcap, (340, 340), 2.7, 64), "thornhide": (thornhide, (520, 420), 4.3, 150)}


def look(path, eye, at, size, wide=None, lens=None):
    """A camera at eye looking at a point: flat (wide squares across) or with depth (lens)."""
    from mathutils import Vector
    scene = bpy.context.scene
    data = bpy.data.cameras.new("eye")
    data.clip_end = 600
    if wide:
        data.type, data.ortho_scale, data.sensor_fit = "ORTHO", wide, "HORIZONTAL"
    else:
        data.lens = lens
    thing = bpy.data.objects.new("eye", data)
    thing.location = eye
    thing.rotation_euler = (Vector(at) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(thing)
    scene.camera = thing
    r = scene.render
    r.resolution_x, r.resolution_y, r.resolution_percentage = *size, 100
    r.pixel_aspect_x = r.pixel_aspect_y = 1
    r.filepath = path
    bpy.ops.render.render(write_still=True)


def monster(name, folder, finish, samples=96):
    make, (w, h), wide, small = MONSTERS[name]
    m = make()
    scene = kit.fresh(samples)
    m.place()
    earth = Model()
    earth["earth"].box(-12, 12, -12, 12, -0.1, -0.002, (92, 90, 60), 0)
    earth.place(seen=False)
    path = os.path.join(folder, f"monster_{name}.png")
    tall = wide * h / w
    look(path, (0, -20, 6.2), (0, 0, tall * 0.5 - 0.36), (w * 2, h * 2), wide)
    from PIL import Image
    big = finish(path)
    big.convert("RGBa").resize((w, h), Image.LANCZOS).convert("RGBA").save(path, optimize=True)
    box = big.getbbox()
    big = big.crop((0, box[1], big.width, box[3])).convert("RGBa")
    big.resize((small, round(big.height * small / big.width)), Image.LANCZOS).convert("RGBA").save(os.path.join(folder, f"map_{name}.png"), optimize=True)
    return scene


def backdrop(path, finish, samples=96):
    """The moor at dusk: where every battle takes place."""
    from mathutils import Vector
    rng = np.random.default_rng(12)
    scene = kit.fresh(samples)
    scene.render.film_transparent = False
    for thing in [o for o in bpy.data.objects if o.type == "MESH"]:  # Blender's own starting cube
        bpy.data.objects.remove(thing)
    sun = next(o for o in scene.collection.objects if o.type == "LIGHT")
    sun.data.energy, sun.data.color, sun.data.angle = 3.6, (1.0, 0.68, 0.4), math.radians(3)
    sun.rotation_euler = Vector((0.75, 0.25, -0.42)).to_track_quat("-Z", "Y").to_euler()
    # A sky from peach at the ground to dusk blue.
    tree = scene.world.node_tree
    sky = next(n for n in tree.nodes if n.type == "BACKGROUND")
    ramp, split, where = tree.nodes.new("ShaderNodeValToRGB"), tree.nodes.new("ShaderNodeSeparateXYZ"), tree.nodes.new("ShaderNodeTexCoord")
    tree.links.new(where.outputs["Generated"], split.inputs[0])
    tree.links.new(split.outputs["Z"], ramp.inputs["Fac"])
    tree.links.new(ramp.outputs["Color"], sky.inputs[0])
    e = ramp.color_ramp.elements
    e[0].position, e[1].position = 0.0, 0.55
    e[0].color, e[1].color = (*kit.linear((236, 176, 128)), 1), (*kit.linear((66, 74, 112)), 1)
    for at, c in ((0.08, (214, 152, 132)), (0.2, (142, 122, 146))):
        e.new(at).color = (*kit.linear(c), 1)
    sky.inputs[1].default_value = 0.9
    m = Model()
    hill = lambda x, y: 0.5 * np.sin(x * 0.13 + 1) * np.clip((y - 6) / 14, 0, 1) + 0.1 * np.sin(x * 0.7 + y * 0.5) * np.clip((y - 3) / 6, 0, 1) + 0.0 * y
    gx, gy = np.meshgrid(np.linspace(-60, 60, 161), np.linspace(-8, 90, 120))
    m["earth"].sheet(np.stack([gx, gy, hill(gx, gy) - 0.03], 2), (96, 98, 48))
    n = 420000  # grass, thick near us and thinner far away
    y = -7 + 47 * rng.random(n) ** 1.9
    x = rng.uniform(-1, 1, n) * (6 + (y + 9) * 0.75)
    road = np.abs(x - 0.6 - 0.8 * np.sin(y * 0.22)) < 2.3 + 0.35 * np.sin(y * 1.3) + 0.2 * np.sin(y * 3.1 + x * 2)
    keep = ~(road & (y < 14))
    x, y = x[keep], y[keep]
    clump = np.sin(x * 1.1 + np.sin(y * 0.9)) + np.sin(y * 1.4 + 1.3 * np.sin(x * 0.7))
    dry = np.clip(0.5 + 0.3 * clump, 0, 1)[:, None]
    tint = vary(rng, (98, 114, 48), len(x), 0.2) * (1 - dry) + vary(rng, (146, 126, 68), len(x), 0.2) * dry
    far = np.clip((y + 7) / 26, 0, 1)
    m["grass"].blades(rng, np.stack([x, y, hill(x, y) - 0.03], 1), rng.uniform(0.1, 0.26, len(x)) * (1.1 + 0.45 * np.clip(clump, 0, 2)), tint, 0.4, (0.014 + 0.03 * far)[:, None])
    gx, gy = np.meshgrid(np.linspace(-4, 5, 60), np.linspace(-8, 18, 90))
    m["earth"].sheet(np.stack([gx, gy, np.full(gx.shape, -0.015) + hill(gx, gy)], 2), (132, 110, 78))
    for _ in range(420):
        a, b = rng.uniform(-3, 4), -7 + 20 * rng.random() ** 1.5
        m["cobble"].ball((a, b, -0.01), rng.uniform(0.025, 0.085, 3) * [1, 1, 0.6], vary(rng, (134, 120, 96), 1, 0.15)[0], 8)
    for k, (y0, high, c) in enumerate(((46, 5.5, (92, 92, 92)), (62, 9, (112, 104, 118)), (84, 14, (142, 122, 134)))):  # far hills in the haze
        px = np.linspace(-90, 90, 90)
        ridge = high * (0.55 + 0.28 * np.sin(px * 0.06 + k * 2) + 0.13 * np.sin(px * 0.17 + k) + 0.04 * np.sin(px * 0.6 + k * 3))
        m["plaster"].sheet(np.stack([np.stack([px, np.full(90, y0 + 0.0), np.full(90, -2.0)], 1), np.stack([px, np.full(90, y0 + 3.0), ridge], 1)]), c)
    m.place()
    for name, spots in {"stone_a": [(-5.6, 7), (6.6, 10)], "stone_b": [(-3.6, 11.5), (4.7, 13.5)], "pine": [(-11, 12), (-13.5, 17), (-8.6, 20), (11, 15), (14, 19), (9, 24), (-17, 25), (18, 27), (-4, 30), (5, 33)], "heather": [(-4.4, 1.0), (-6.4, 3.4), (5.2, 2.4), (4.4, -1.2), (-3.9, -2.6), (7.4, 5.5), (-8, 7), (3.4, 7.4)], "oak": [(-9.6, 8.6)]}.items():
        thing = models.make(name)
        for a, b in spots:
            thing.place((a, b, float(hill(np.array(a), np.array(b))) - 0.03))
    look(path, (0, -11.5, 3.1), (0, 8, 0.75), (1280, 720), lens=36)
    finish(path)
