"""The little people who walk round Lanternmoor, modelled like everything else.

    <python with bpy> tools/art/rpg3d/render.py people <folder> [names...]

Each comes out as walk_<name>.png: 3 steps across and 4 directions down
(down, left, right, up), 48 x 72 pixels each, feet at y = 68.
"""
import math

import numpy as np

import kit
from kit import Model

STEEL = (140, 144, 152)
PEOPLE = {
    "hero": {"hair": (226, 214, 184), "skin": (222, 176, 144), "top": (222, 176, 144), "vest": (108, 74, 50), "legs": (206, 194, 170), "skirt": (70, 54, 50), "boots": (92, 64, 46), "gloves": (222, 176, 144), "style": "long", "cloak": (44, 62, 98), "eyes": (52, 96, 150), "sword": True},
    "merchant": {"hair": (96, 70, 50), "skin": (212, 166, 130), "top": (150, 102, 56), "legs": (84, 70, 58), "style": "short", "hat": (128, 62, 48), "sash": (190, 172, 132)},
    "innkeeper": {"hair": (82, 54, 42), "skin": (192, 142, 108), "top": (66, 98, 112), "legs": (62, 54, 60), "style": "bun", "apron": (196, 188, 166), "robe": True},
    "barkeep": {"hair": (52, 44, 42), "skin": (158, 108, 78), "top": (120, 56, 48), "legs": (60, 54, 56), "style": "short", "beard": True, "apron": (178, 160, 128)},
    "captain": {"hair": (56, 52, 56), "skin": (142, 96, 70), "top": STEEL, "legs": (56, 58, 70), "style": "short", "cloak": (118, 46, 40), "steel": True, "skirt": (110, 46, 40), "gloves": (74, 72, 78), "sword": True},
    "smith": {"hair": (170, 104, 52), "skin": (212, 158, 124), "top": (102, 76, 58), "legs": (66, 58, 58), "style": "short", "beard": True, "apron": (72, 54, 42)},
    "keeper": {"hair": (184, 182, 184), "skin": (206, 164, 134), "top": (82, 78, 108), "legs": (72, 68, 96), "style": "hood", "hat": (72, 68, 98), "robe": True, "sash": (192, 158, 88)},
    "elder": {"hair": (196, 192, 184), "skin": (212, 172, 144), "top": (100, 96, 78), "legs": (78, 70, 64), "style": "short", "beard": True, "hat": (104, 62, 56), "robe": True},
    "guard": {"hair": (66, 56, 50), "skin": (212, 168, 136), "top": STEEL, "legs": (66, 68, 82), "style": "short", "steel": True, "helmet": True, "skirt": (62, 92, 82), "gloves": (74, 72, 78), "sword": True},
    "townswoman": {"hair": (50, 40, 44), "skin": (174, 122, 90), "top": (132, 80, 82), "legs": (108, 64, 70), "style": "long", "robe": True, "sash": (190, 174, 146)},
}
FLAT = 0.52  # seen from above, depth would stretch people, so they are made thinner


def cap(shape, centre, radius, colour, low, rows=9, sides=40, lumps=0.0):
    """Hair or a hat: the top of a ball, cut off at low(angle). Angle 0 is the front."""
    a = np.linspace(-math.pi, math.pi, sides + 1)
    end = low(a)
    t = np.linspace(0, 1, rows)[:, None]
    up = math.pi / 2 * (1 - t) + end[None] * t
    r = 1 + lumps * np.sin(a * 13)[None] * t
    x = centre[0] + radius[0] * r * np.cos(up) * np.sin(a)
    y = centre[1] - radius[1] * r * np.cos(up) * np.cos(a)
    z = centre[2] + radius[2] * np.sin(up)
    shape.sheet(np.stack([x, y, z], 2), colour)


def person(look, step, stride=1.0):
    """One figure facing us, a little over one square tall."""
    m = Model()
    swing = (0, 1, -1)[step] * stride
    cloth, skin = m["cloth"], m["skin"]
    up = 0.02 if step else 0.0
    boots, legs, top = look.get("boots", (58, 46, 40)), look["legs"], look["top"]
    for s in (-1, 1):
        way = s * swing * 0.13
        lift = 0.05 if s * swing < 0 else 0.0
        cloth.tube([[s * 0.075, 0, 0.36 + up], [s * 0.08, -way * 0.5, 0.2 + lift], [s * 0.08, -way, 0.07 + lift]], [0.07, 0.062, 0.055], legs, 12)
        cloth.tube([[s * 0.08, -way, 0.17 + lift], [s * 0.08, -way, 0.05 + lift]], [0.068, 0.068], boots, 12)
        cloth.ball((s * 0.083, -way - 0.035, 0.045 + lift), (0.068, 0.1, 0.05), boots)
    z = 0.32 + up
    main = look.get("vest", top)
    cloth.lathe([[0.135, 0.0], [0.13, 0.08], [0.118, 0.13], [0.15, 0.27], [0.14, 0.34], [0.06, 0.39], [0, 0.39]], (0, 0, z), main, 24)
    if look.get("robe"):
        cloth.lathe([[0.21, -0.23], [0.19, -0.12], [0.145, 0.04], [0.122, 0.13]], (0, 0, z), legs if "apron" in look else top, 30, lambda a, h: 1 + 0.05 * np.sin(a * 8) * np.clip(-h * 5, 0, 1))
    if "skirt" in look:
        cloth.lathe([[0.215, -0.1], [0.18, 0.0], [0.13, 0.11]], (0, 0, z), look["skirt"], 40, lambda a, h: 1 + 0.06 * np.sin(a * 13) * np.clip(1 - h * 6, 0, 1))
    m["cloth"].lathe([[0.137, 0.09], [0.14, 0.11], [0.134, 0.145]], (0, 0, z), look.get("sash", (62, 46, 36)), 24)
    m["goods"].box(-0.03, 0.03, -0.155, -0.13, z + 0.09, z + 0.145, (178, 146, 74), 0.01)
    if "vest" in look:
        cloth.lathe([[0.1, 0.33], [0.075, 0.42], [0.07, 0.42]], (0, 0, z), top, 16)
        for i in range(3):
            m["goods"].box(-0.022, 0.022, -0.158, -0.14, z + 0.18 + i * 0.045, z + 0.195 + i * 0.045, (190, 176, 142), 0)
    if look.get("steel"):
        m["iron"].lathe([[0.137, 0.14], [0.165, 0.27], [0.15, 0.345], [0.07, 0.38]], (0, 0, z), STEEL, 24)
    if "apron" in look:
        a = np.linspace(-1.05, 1.05, 12)
        rows = np.array([[0.158, 0.3], [0.14, 0.13], [0.165, 0.0], [0.2, -0.13]])
        cloth.sheet(np.stack([(rows[:, :1] + 0.014) * np.sin(a), -(rows[:, :1] + 0.014) * np.cos(a), z + np.repeat(rows[:, 1:], 12, 1)], 2), look["apron"])
    for s in (-1, 1):  # arms swing against the legs
        way = -s * swing * 0.1
        cloth.tube([[s * 0.135, 0, z + 0.32], [s * 0.19, -way * 0.4, z + 0.2], [s * 0.2, -way - 0.02, z + 0.08]], [0.058, 0.052, 0.045], top if not look.get("steel") else (86, 84, 90), 12)
        glove = look.get("gloves")
        if glove:
            cloth.tube([[s * 0.196, -way * 0.6, z + 0.15], [s * 0.2, -way - 0.02, z + 0.06]], [0.053, 0.05], glove, 10)
        (cloth if glove else skin).ball((s * 0.202, -way - 0.025, z + 0.035), (0.045, 0.05, 0.05), glove or look["skin"], 10)
        if look.get("steel") or ("vest" in look and s == 1):
            m["iron"].ball((s * 0.155, 0, z + 0.32), (0.08, 0.09, 0.065), STEEL, 14)
    if "cloak" in look:
        a = np.linspace(-1.75, 1.75, 26)
        t = np.linspace(0, 1, 9)[:, None]
        r = 0.15 + 0.12 * t + 0.014 * np.sin(a * 9) * t
        cloth.sheet(np.stack([r * np.sin(a), 0.02 + r * np.cos(a) + 0.05 * t * (1 + 0.6 * abs(swing)), z + 0.36 - 0.5 * t + 0 * a], 2), look["cloak"])
        for s in (-1, 1):
            m["goods"].ball((s * 0.1, -0.12, z + 0.35), 0.022, (184, 150, 78), 8)
    if look.get("sword"):
        m["iron"].tube([[0.17, 0.0, z + 0.12], [0.25, 0.16, z - 0.2]], [0.02, 0.014], (70, 52, 40), 8)
        m["iron"].box(0.11, 0.21, -0.05, -0.02, z + 0.12, z + 0.145, (172, 172, 176), 0.008)
        m["cloth"].tube([[0.16, -0.035, z + 0.13], [0.135, -0.07, z + 0.23]], 0.016, (84, 60, 42), 8)
    # The head is large, so the face can be read at this size.
    h = z + 0.58
    skin.lathe([[0.05, 0], [0.05, 0.12]], (0, 0, z + 0.34), look["skin"], 12)
    skin.ball((0, 0, h), (0.212, 0.2, 0.208), look["skin"], 26)
    eyes = look.get("eyes", (52, 38, 34))
    dark = np.array(look["hair"]) * 0.45
    for s in (-1, 1):
        x = s * 0.082
        front = lambda up_, out=0.0: -0.2 * math.sqrt(max(0, 1 - (x / 0.212) ** 2 - (up_ / 0.208) ** 2)) - out
        m["face"].ball((x, front(-0.035, 0.0), h - 0.035), (0.036, 0.014, 0.053), (34, 26, 28), 14)
        m["face"].ball((x, front(-0.045, 0.01), h - 0.045), (0.025, 0.012, 0.034), eyes, 12)
        m["face"].ball((x - 0.012, front(-0.02, 0.024), h - 0.018), (0.012, 0.008, 0.014), (236, 236, 236), 8)
        m["face"].tube([[x - 0.035, front(0.045, 0.004), h + 0.042], [x + s * 0.004, front(0.055, 0.005), h + 0.055], [x + 0.035, front(0.045, 0.004), h + 0.042]], 0.0085, dark, 6)
        m["face"].ball((s * 0.125, -0.145, h - 0.092), (0.03, 0.008, 0.016), np.array(look["skin"]) * [0.97, 0.78, 0.74], 8)
    if not look.get("beard"):
        m["face"].tube([[-0.028, -0.183, h - 0.108], [0, -0.184, h - 0.116], [0.028, -0.183, h - 0.108]], 0.0075, (138, 72, 64), 6)
    hair = m["hair"]
    front = lambda a: np.cos(a)
    long_ = look["style"] == "long"
    colour = look["hat"] if look["style"] == "hood" else look["hair"]
    cap(hair, (0, 0.012, h + 0.012), (0.236, 0.226, 0.232), colour, lambda a: np.interp(np.abs(a), [0, 1.3, 1.5, 1.72, 1.9], [0.42, 0.3, 0.1, -0.35, -0.62]) + 0.07 * np.sin(a * 7 + 1) * (np.abs(a) < 1.3), lumps=0.012)
    if long_ or look["style"] == "hood":
        a = np.linspace(1.62, math.tau - 1.62, 40)
        t = np.linspace(0, 1, 9)[:, None]
        fall = 0.5 if long_ else 0.34
        r = 0.236 + 0.012 * np.sin(a * 11) - 0.05 * t ** 2 * (1 if long_ else 1.6)
        z1 = h + 0.02 - fall * t * (1 + 0.1 * np.sin(a * 7))
        hair.sheet(np.stack([r * np.sin(a), 0.012 - r * 0.95 * np.cos(a), z1 + 0 * a], 2), colour)
        if long_:  # a lock over each shoulder
            for s in (-1, 1):
                hair.tube([[s * 0.215, 0.02, h + 0.02], [s * 0.225, -0.0, h - 0.18], [s * 0.175, -0.09, h - 0.32], [s * 0.155, -0.12, h - 0.43]], [0.045, 0.05, 0.04, 0.008], colour, 10)
    if look["style"] == "bun":
        hair.ball((0, 0.1, h + 0.25), (0.1, 0.1, 0.09), look["hair"], 14)
    if look.get("beard"):
        a = np.linspace(-1.25, 1.25, 18)
        t = np.linspace(0, 1, 7)[:, None]
        r = 0.214 - 0.07 * t ** 2
        drop = 0.1 + 0.16 * np.cos(a) ** 2
        hair.sheet(np.stack([r * np.sin(a) * (1 - 0.35 * t), -r * np.cos(a) * 0.98 - 0.02 * np.sin(math.pi * t), h - 0.075 - drop * t + 0.02 * np.cos(a * 3) * (1 - t)], 2), look["hair"])
        for s in (-1, 1):
            hair.ball((s * 0.045, -0.2, h - 0.085), (0.052, 0.02, 0.022), look["hair"], 10)
    if "hat" in look and look["style"] != "hood":
        cap(cloth, (0, 0.02, h + 0.05), (0.262, 0.252, 0.225), look["hat"], lambda a: 0.16 + 0.05 * np.cos(a))
        cloth.lathe([[0.25, 0.0], [0.268, 0.02], [0.262, 0.06]], (0, 0.02, h + 0.07), np.array(look["hat"]) * 0.8, 28)
    if look.get("helmet"):
        cap(m["iron"], (0, 0.015, h + 0.03), (0.258, 0.248, 0.25), STEEL, lambda a: np.interp(np.abs(a), [0, 1.5, 1.75], [0.24, 0.24, -0.45]))
        m["iron"].lathe([[0.255, 0.0], [0.3, 0.012], [0.25, 0.05]], (0, 0.015, h + 0.075), np.array(STEEL) * 0.95, 28)
        m["iron"].box(-0.015, 0.015, -0.27, -0.24, h - 0.02, h + 0.12, STEEL, 0.005)
    return m


kit.LOOK.update({
    "skin": (0.6, (3, 0.03), (12, 0.02, (1, 1, 1)), 0, 0, 0, True),
    "face": (0.5, (3, 0.0), (12, 0.0, (1, 1, 1)), 0, 0, 0, True),
    "hair": (0.5, (6, 0.1), (22, 0.2, (1, 1, 0.12)), 0.15, 0, 0, True),
})


def rim(img):
    """A thin dark edge, so people stand out from the paving."""
    from PIL import Image, ImageFilter
    a = img.getchannel("A")
    wide = a.filter(ImageFilter.MaxFilter(3))
    edge = Image.new("RGBA", img.size, (30, 22, 24, 0))
    edge.putalpha(wide.point(lambda v: int(v * 0.72)))
    return Image.alpha_composite(edge, img)


def sheet(name, folder, samples=48):
    import os

    from PIL import Image, ImageFilter
    out = Image.new("RGBA", (144, 288))
    for step in range(3):
        for row, angle in enumerate((0, -0.92, 0.92, math.pi)):
            m = person(PEOPLE[name], step, 1.0 if row in (1, 2) else 0.55)
            spin = kit.turn(z=angle)
            for shape in m.values():
                shape.v = [(v @ spin.T) * [1, FLAT, 1] for v in shape.v]
            scene = kit.fresh(samples)
            sun = next(o for o in scene.collection.objects if o.type == "LIGHT")
            sun.data.energy = 2.3  # softer than on stone, so faces keep their colour
            m.place()
            path = os.path.join(folder, "_frame.png")
            kit.shoot(path, -0.5, 0.5, -4 / 48, 68 / 48, 3)
            big = Image.open(path).convert("RGBa").resize((48, 72), Image.LANCZOS).convert("RGBA")
            a = big.getchannel("A")
            big = big.convert("RGB").filter(ImageFilter.UnsharpMask(0.7, 60, 0)).convert("RGBA")
            big.putalpha(a)
            out.paste(rim(big), (48 * step, 72 * row))
    os.remove(path)
    out.save(os.path.join(folder, f"walk_{name}.png"), optimize=True)
