"""Lanternmoor's bigger buildings, its gate, and what stands on the moor."""
import math

import numpy as np

import models as k
from kit import Model, turn, vary
from models import DARK, IRON, PALE, STONE, WOOD, rng_of

GLASS = [(150, 58, 48), (176, 136, 58), (70, 116, 92), (62, 92, 132), (170, 158, 124), (112, 72, 112)]


def merge(into, model, move):
    """Adds a model to another, with every point passed through move()."""
    for key, shape in model.items():
        if not shape.count:
            continue
        to = into[key]
        for f, n in zip(shape.f, shape.n):
            to.f.append(f + to.count)
            to.n.append(n)
        to.v.append(move(np.concatenate(shape.v)))
        to.c.append(np.concatenate(shape.c))
        to.count += shape.count


def side_roof(m, rng, half, eave, ridge, y0, y1, colour, **more):
    """A roof whose ridge runs away from us, so we see both slopes."""
    for side in (-1, 1):
        part = Model()
        k.roof(part, rng, y0, y1, 0, eave, half, ridge, colour, bare=True, **more)
        merge(m, part, lambda v, s=side: np.stack([s * (half - np.minimum(v[:, 1], half + 0.12)), v[:, 0], v[:, 2]], 1))


def gable(m, rng, half, z0, z1, y, colour, course=0.2):
    """The pointed top of a front wall."""
    rows = round((z1 - z0) / course)
    for i in range(rows):
        a = half * (1 - (i + 0.35) / rows)
        if a > 0.12:
            k.masonry(m["stone"], rng, -a, a, z0 + i * course, z0 + (i + 1) * course, y, colour, course, (0.3, 0.6))


def arch(m, rng, x, y, w, h, colour=PALE, block=0.2, deep=0.3):
    """Wedge stones round an arched opening w wide whose sides are h tall."""
    r = w / 2 + block / 2
    n = max(7, round(math.pi * r / 0.24)) | 1
    for i in range(n):
        a = math.pi * (i + 0.5) / n
        m["stone"].boxes([[x + r * math.cos(a), y, h + r * math.sin(a)]], [[block, deep, math.pi * r / n * 1.02]], vary(rng, colour, 1, 0.09), 0.025, turn(y=-a))
    c = round(h / 0.27)
    for side in (-1, 1):
        m["stone"].boxes([[x + side * r, y, (i + 0.5) * h / c] for i in range(c)], [block * 1.06, deep * 1.05, h / c - 0.015], vary(rng, colour, c, 0.09), 0.025)


def arched_door(m, rng, x, y, w, h, colour):
    """Two leaves of planks with iron straps, in a stone arch."""
    n = round(w / 0.15)
    for i in range(n):
        a = x - w / 2 + (i + 0.5) * w / n
        top = h + math.sqrt(max(0.0, (w / 2) ** 2 - (a - x) ** 2))
        m["wood_z"].boxes([[a, y + 0.06, top / 2]], [[w / n - 0.014, 0.06, top]], vary(rng, colour, 1, 0.13), 0.012)
    m["iron"].box(x - 0.012, x + 0.012, y + 0.02, y + 0.04, 0, h + w / 2 - 0.02, (24, 20, 20), 0)
    for z in (h * 0.3, h * 0.85):
        for s in (-1, 1):
            m["iron"].box(min(x + s * 0.05, x + s * w * 0.48), max(x + s * 0.05, x + s * w * 0.48), y, y + 0.04, z, z + 0.055, IRON, 0.01)
    for s in (-1, 1):
        m["iron"].ball((x + s * 0.09, y - 0.01, h * 0.62), 0.04, (150, 122, 62))
    arch(m, rng, x, y, w, h)


def stained(m, rng, x, y, z, w, h):
    """A tall pointed window of coloured glass."""
    step = 0.115
    cols = round(w / step)
    for r in range(round((h + w * 0.7) / step)):
        zz = (r + 0.5) * step
        for c in range(cols):
            a = (c + 0.5) * w / cols - w / 2
            if zz > h and abs(a) > (h + w * 0.8 - zz) * 0.62:
                continue
            m["goods"].boxes([[x + a, y, z + zz]], [[w / cols - 0.018, 0.03, step - 0.018]], vary(rng, GLASS[rng.integers(6)], 1, 0.16), 0.004)
    m["iron"].box(x - w / 2, x + w / 2, y + 0.015, y + 0.03, z, z + h, (26, 24, 28), 0)
    for s in (-1, 1):
        c = round(h / 0.24)
        m["stone"].boxes([[x + s * (w / 2 + 0.06), y - 0.03, z + (i + 0.5) * h / c] for i in range(c)], [0.12, 0.16, h / c - 0.012], vary(rng, PALE, c, 0.08), 0.02)
        m["stone"].boxes([[x + s * w * 0.31, y - 0.03, z + h + w * 0.44]], [[0.12, 0.16, w * 1.12]], vary(rng, PALE, 1, 0.08), 0.02, turn(y=-s * 0.6))
    m["stone"].box(x - w / 2 - 0.16, x + w / 2 + 0.16, y - 0.16, y + 0.04, z - 0.13, z, PALE, 0.02)


def church():
    m, rng = Model(), rng_of("church")
    brick = (126, 106, 84)
    slate = (84, 82, 88)
    for side in (-1, 1):  # the wings
        a, b = sorted((side * 2.2, side * 5.2))
        cx = (a + b) / 2
        k.masonry(m["stone"], rng, a, b, 0, 3.3, 0.7, brick, 0.2, (0.3, 0.62), 0.15, holes=[(cx - 0.32, cx + 0.32, 1.0, 2.35)])
        k.masonry(m["stone"], rng, a, b, 0, 0.4, 0.6, STONE, 0.4, (0.5, 0.9), 0.15)
        stained(m, rng, cx, 0.72, 1.0, 0.56, 1.25)
        for x in (side * 5.05, side * 2.62):
            k.masonry(m["stone"], rng, x - 0.2, x + 0.2, 0, 2.5, 0.38, STONE, 0.25, (0.4, 0.5), 0.35)
            m["stone"].boxes([[x, 0.56, 2.58]], [[0.46, 0.46, 0.12]], [PALE], 0.03, turn(0.5))
        m["stone"].box(a, b, 0.9, 5, 0, 3.3, np.array(brick) * 0.5, 0)
        k.roof(m, rng, a - (0.15 if side < 0 else 0), b + (0.15 if side > 0 else 0), 0.45, 3.2, 2.6, 5.2, slate, row=0.19, width=0.24, light=0.13)
    half, eave, top = 2.3, 4.0, 7.1  # the nave
    k.masonry(m["stone"], rng, -half, half, 0, eave, 0.2, np.array(brick) * 1.06, 0.2, (0.3, 0.62), 0.15, holes=[(-0.72, 0.72, 0, 2.2), (-1.76, -1.04, 2.2, 3.75), (1.04, 1.76, 2.2, 3.75)])
    k.masonry(m["stone"], rng, -half, half, 0, 0.42, 0.1, STONE, 0.42, (0.5, 0.9), 0.15, holes=[(-0.8, 0.8, 0, 9)])
    gable(m, rng, half, eave, top, 0.2, np.array(brick) * 1.06)
    m["stone"].box(-half, half, 0.4, 3.4, 0, eave, np.array(brick) * 0.5, 0)
    side_roof(m, rng, half + 0.3, eave - 0.3, top + 0.1, -0.05, 3.3, (134, 78, 54), row=0.2, width=0.27)
    m["roof"].boxes([[0, i * 0.26 + 0.05, top + 0.13] for i in range(13)], [0.24, 0.245, 0.14], vary(rng, (118, 72, 52), 13, 0.1), 0.05)
    for x in (-1.4, 1.4):
        stained(m, rng, x, 0.24, 2.25, 0.6, 1.2)
    # A round window with the lantern of this church in it.
    for i in range(18):
        a = i * math.tau / 18
        m["stone"].boxes([[0.52 * math.cos(a), 0.14, 4.95 + 0.52 * math.sin(a)]], [[0.15, 0.2, 0.18]], vary(rng, PALE, 1, 0.08), 0.02, turn(y=-a))
        m["goods"].boxes([[0.31 * math.cos(a), 0.15, 4.95 + 0.33 * math.sin(a)]], [[0.22, 0.03, 0.1]], vary(rng, GLASS[i % 5], 1, 0.1), 0.005, turn(y=-a))
    for t in (0, 0.785):
        m["iron"].boxes([[0, 0.18, 4.95]], [[0.8, 0.02, 0.8]], [(24, 24, 28)], 0, turn(y=t))
    m["glow"].box(-0.1, 0.1, 0.08, 0.14, 4.83, 5.07, (240, 190, 104), 0.04)
    m["iron"].box(-0.17, 0.17, 0.06, 0.14, 5.07, 5.12, IRON)
    m["iron"].box(-0.17, 0.17, 0.06, 0.14, 4.78, 4.83, IRON)
    arched_door(m, rng, 0, 0.02, 1.3, 1.45, (112, 78, 48))
    for s in (-1, 1):  # the porch gable and its posts
        m["stone"].boxes([[s * 0.62, -0.12, 2.72]], [[1.62, 0.34, 0.2]], [PALE], 0.03, turn(y=s * 0.72))
        k.masonry(m["stone"], rng, s * 1.08 - 0.2, s * 1.08 + 0.2, 0, 2.1, -0.28, STONE, 0.26, (0.4, 0.5), 0.4)
        m["stone"].box(s * 1.08 - 0.26, s * 1.08 + 0.26, -0.34, 0.14, 2.1, 2.24, PALE, 0.03)
    m["stone"].box(-0.85, 0.85, -0.34, 0.1, 0, 0.07, PALE, 0.02)
    m["carved"].lathe([[0.12, 0], [0.12, 0.1], [0.05, 0.16], [0.1, 0.3], [0, 0.5]], (0, 0.0, 7.15), PALE, 10)
    return m


def letters(shape, word, x, y, z, h, colour):
    """Raised letters for signs. Knows I and N."""
    t = h * 0.17
    for c in word:
        if c == "I":
            shape.box(x, x + t, y - 0.03, y, z, z + h, colour, 0.008)
            x += t + h * 0.22
        else:
            w = h * 0.62
            for a in (x, x + w - t):
                shape.box(a, a + t, y - 0.03, y, z, z + h, colour, 0.008)
            shape.boxes([[x + w / 2, y - 0.015, z + h / 2]], [[t, 0.03, h * 1.06]], [colour], 0.008, turn(y=-0.42))
            x += w + h * 0.22


def inn():
    m, rng = Model(), rng_of("inn")
    w = 4.15
    k.masonry(m["stone"], rng, -w, w, 0, 1.5, 0, np.array(STONE) * 0.95, 0.2, (0.3, 0.62), 0.2, holes=[(-0.6, 0.6, 0, 9), (-3.05, -2.05, 0.55, 1.2), (2.05, 3.05, 0.55, 1.2)])
    k.door(m, rng, 0, 0.08, 1.0, 1.36, (112, 78, 50))
    for x in (-2.55, 2.55):
        k.window(m, x, 0.57, 0.08, 0.95, 0.6, 3)
    m["wood_x"].box(-w - 0.08, w + 0.08, -0.12, 0.1, 1.5, 1.66, np.array(DARK) * 1.1)
    k.timbered(m, rng, -w, w, 1.66, 3.3, -0.04, 8)
    for x in (-3.1, -1.05, 1.05, 3.1):
        k.window(m, x, 2.05, -0.06, 0.5, 0.66, 1)
        m["wood_x"].box(x - 0.34, x + 0.34, -0.26, -0.08, 1.8, 1.93, np.array(WOOD) * 0.9)
        n = 40  # a box of flowers under each upstairs window
        at = np.stack([rng.uniform(x - 0.3, x + 0.3, n), rng.uniform(-0.24, -0.1, n), rng.uniform(1.92, 2.03, n)], 1)
        m["leaf"].leaves(rng, at, np.tile([0, -0.4, 0.6], (n, 1)), 0.05, vary(rng, (84, 110, 48), n, 0.25))
        for i in range(8):
            m["goods"].ball((rng.uniform(x - 0.28, x + 0.28), -0.22, rng.uniform(1.96, 2.06)), 0.032, [(170, 70, 62), (196, 170, 120)][i % 2], 6)
    m["wood_z"].box(-w, w, 0.2, 5.6, 0, 3.3, DARK, 0)
    k.roof(m, rng, -w - 0.2, w + 0.2, -0.35, 3.15, 2.8, 5.3, (62, 88, 98), row=0.21, width=0.29, light=0.15)
    k.chimney(m, rng, 2.4, 2.6, 4.5, 5.95, 0.7)
    # A straw roof over the door.
    for i in range(3):
        n = 26
        x = np.linspace(-0.98, 0.98, n)
        z, y = 1.92 - i * 0.12, -0.12 - i * 0.2
        m["round"].boxes(np.stack([x, np.full(n, y), z + rng.uniform(-0.02, 0.02, n)], 1), [0.085, 0.36, 0.07], vary(rng, (158, 130, 78), n, 0.16), 0.03, turn(0.55))
    for x in (-0.88, 0.88):
        m["wood_z"].box(x - 0.055, x + 0.055, -0.6, -0.49, 0, 1.5, WOOD)
    x = -w + 0.72
    m["iron"].box(x - 0.6, x + 0.6, -0.5, -0.46, 1.86, 1.91, IRON, 0.01)
    m["iron"].box(x - 0.55, x - 0.5, -0.5, 0, 1.86, 1.91, IRON, 0.01)
    m["wood_x"].box(x - 0.55, x + 0.55, -0.51, -0.45, 1.2, 1.76, np.array(DARK) * 1.25, 0.03)
    letters(m["goods"], "INN", x - 0.33, -0.51, 1.32, 0.33, (206, 168, 82))
    return m


def hall():
    """The Wardens' Hall, with the smithy built on its side."""
    m, rng = Model(), rng_of("hall")
    a, b, mid = -4.75, 1.05, -1.7
    k.masonry(m["stone"], rng, a, b, 0, 3.0, 0.25, STONE, 0.24, (0.35, 0.75), 0.15, holes=[(mid - 0.75, mid + 0.75, 0, 2.2), (-4.2, -3.4, 1.0, 1.9), (0.0, 0.7, 1.0, 1.9)])
    k.masonry(m["stone"], rng, a, b, 0, 0.45, 0.14, np.array(STONE) * 0.92, 0.45, (0.6, 1), 0.15, holes=[(mid - 0.8, mid + 0.8, 0, 9)])
    for x in (-3.8, 0.35):
        k.window(m, x, 1.03, 0.3, 0.68, 0.84, 2)
    m["stone"].box(a, b, 0.45, 4.5, 0, 3.0, np.array(STONE) * 0.5, 0)
    m["stone"].box(a - 0.06, b + 0.06, 0.1, 0.4, 2.86, 3.02, PALE, 0.03)
    k.roof(m, rng, a - 0.15, b + 0.15, -0.08, 2.95, 2.4, 4.75, (82, 80, 86), row=0.2, width=0.27, light=0.13)
    arched_door(m, rng, mid, 0.1, 1.3, 1.3, (102, 62, 44))
    for i, z in enumerate((0.07, 0.14)):
        m["stone"].box(mid - 1 + i * 0.12, mid + 1 - i * 0.12, -0.45 + i * 0.2, 0.05, 0, z, PALE, 0.02)
    # A shield over the door, and a banner each side.
    m["carved"].ball((mid, 0.12, 2.5), (0.25, 0.07, 0.29), (74, 100, 88), 16)
    m["goods"].box(mid - 0.035, mid + 0.035, 0.03, 0.06, 2.3, 2.7, (190, 170, 118), 0.01)
    m["goods"].box(mid - 0.17, mid + 0.17, 0.03, 0.06, 2.5, 2.57, (190, 170, 118), 0.01)
    for x in (mid - 1.25, mid + 1.2):
        t, u = np.linspace(0, 1, 10)[:, None], np.linspace(-0.22, 0.22, 9)[None]
        fall = 1.35 * t + 0.16 * t * (1 - np.abs(u) / 0.22)
        m["cloth"].sheet(np.stack([x + u + 0 * t, 0.1 - 0.03 * np.sin(u * 20 + t * 3) + 0 * t, 2.72 - fall], 2), (126, 52, 42))
        m["iron"].box(x - 0.29, x + 0.29, 0.07, 0.11, 2.7, 2.75, IRON, 0.01)
        m["goods"].box(x - 0.045, x + 0.045, 0.03, 0.06, 1.85, 2.3, (186, 150, 76), 0.01)
        m["goods"].box(x - 0.12, x + 0.12, 0.03, 0.06, 2.05, 2.12, (186, 150, 76), 0.01)
    # The smithy: open at the front, with the fire lit.
    c, d = 1.35, 4.6
    for x in (c + 0.08, d - 0.08):
        m["wood_z"].box(x - 0.09, x + 0.09, 0.1, 0.28, 0, 2.2, DARK)
    k.planks(m["wood_z"], rng, c, d, 0, 2.3, 1.5, np.array(DARK) * 0.8, 0.2)
    m["stone"].box(c, d, 0.1, 1.5, 0, 0.03, (70, 62, 52), 0)
    m["wood_x"].box(c - 0.05, d + 0.05, 0.08, 0.26, 2.0, 2.2, np.array(DARK) * 1.1)
    k.masonry(m["stone"], rng, 2.75, 4.2, 0, 0.75, 0.8, (118, 100, 84), 0.19, (0.25, 0.45), 0.6)
    m["glow"].box(2.95, 4.0, 0.86, 1.3, 0.74, 0.79, (246, 128, 44), 0.02)
    for i in range(26):
        m["stone"].ball((rng.uniform(2.95, 4.0), rng.uniform(0.86, 1.3), 0.8), rng.uniform(0.03, 0.07), (44, 34, 32) if i % 3 else (190, 84, 40), 7)
    m["iron"].box(1.72, 2.4, 0.42, 0.62, 0.52, 0.68, (84, 84, 92), 0.03)
    m["iron"].box(1.92, 2.2, 0.45, 0.59, 0.36, 0.52, (74, 74, 82), 0.03)
    m["round"].lathe([[0.22, 0], [0.2, 0.36], [0, 0.36]], (2.06, 0.52, 0), (104, 78, 52), 14)
    m["wood_z"].box(c, d, 1.6, 3.6, 0, 2.3, DARK, 0)
    k.roof(m, rng, c - 0.1, d + 0.15, -0.12, 2.2, 1.9, 3.6, (122, 86, 58), row=0.2, width=0.27)
    k.chimney(m, rng, 3.6, 1.7, 2.9, 4.6, 0.75)
    return m


def cottage(name, roof_colour, timber):
    m, rng = Model(), rng_of(name)
    w = 2.72
    k.masonry(m["stone"], rng, -w, w, 0, 0.5, 0, STONE, 0.25, (0.35, 0.7), 0.2, holes=[(-0.55, 0.55, 0, 9)])
    if timber:
        k.timbered(m, rng, -w, w, 0.5, 2.0, 0.02, 5)
    else:
        k.planks(m["wood_z"], rng, -w, w, 0.5, 2.0, 0.06, np.array(WOOD) * 0.92, 0.2)
        m["wood_x"].box(-w, w, 0, 0.1, 0.5, 0.62, np.array(DARK) * 1.1)
    k.door(m, rng, 0, -0.02, 0.86, 1.4, (108, 78, 50))
    for x in (-1.6, 1.6):
        k.window(m, x, 0.95, -0.02, 0.62, 0.6, 2)
    m["wood_z"].box(-w, w, 0.2, 3.8, 0, 2.0, DARK, 0)
    k.roof(m, rng, -w - 0.18, w + 0.18, -0.3, 1.85, 1.95, 3.45, roof_colour, row=0.2, width=0.27)
    k.chimney(m, rng, 1.5 if timber else -1.5, 1.6, 2.6, 3.95, 0.55)
    return m


def well():
    m, rng = Model(), rng_of("well")
    y, r = 0.85, 0.78
    for row in range(3):
        for i in range(14):
            a = (i + 0.5 * (row % 2)) * math.tau / 14
            m["stone"].boxes([[r * math.cos(a), y + r * math.sin(a) * 0.95, 0.13 + row * 0.22]], [[0.24, 0.335, 0.21]], vary(rng, PALE if row == 2 else STONE, 1, 0.1), 0.035, turn(z=a))
    m["water"].lathe([[0, 0.3], [0.68, 0.3]], (0, y, 0), (30, 52, 56), 20)
    for x in (-0.8, 0.8):
        m["wood_z"].box(x - 0.06, x + 0.06, y - 0.06, y + 0.06, 0.3, 1.9, WOOD)
    m["round"].tube([[-0.95, y, 1.42], [0.95, y, 1.42]], 0.055, WOOD)
    k.rope_of(m["cloth"], (0, y, 1.42), 0.07, (150, 126, 88))
    m["cloth"].tube([[0, y, 1.4], [0, y, 0.95]], 0.018, (150, 126, 88), 5)
    m["round"].lathe([[0.1, 0], [0.14, 0.24], [0.12, 0.24], [0.1, 0.05], [0, 0.05]], (0, y, 0.72), (132, 100, 64), 14)
    k.roof(m, rng, -1.0, 1.0, y - 0.62, 1.68, y, 2.2, (122, 82, 56), row=0.17, width=0.2)
    return m


def bench():
    m, rng = Model(), rng_of("bench")
    for x in (-0.78, 0.78):
        m["iron"].box(x - 0.05, x + 0.05, 0.02, 0.42, 0, 0.36, IRON, 0.02)
        m["iron"].boxes([[x, 0.44, 0.52]], [[0.09, 0.07, 0.5]], [IRON], 0.02, turn(-0.15))
    for i in range(3):
        m["wood_x"].box(-0.95, 0.95, 0.02 + i * 0.13, 0.135 + i * 0.13, 0.36, 0.42, vary(rng, WOOD, 1, 0.1)[0] * 1.1)
    for i in range(2):
        m["wood_x"].box(-0.95, 0.95, 0.42, 0.47, 0.5 + i * 0.15, 0.62 + i * 0.15, vary(rng, WOOD, 1, 0.1)[0])
    return m


def board():
    m, rng = Model(), rng_of("board")
    for x in (-0.98, 0.98):
        m["wood_z"].box(x - 0.07, x + 0.07, 0.08, 0.22, 0, 1.72, DARK)
    k.planks(m["wood_z"], rng, -0.95, 0.95, 0.52, 1.55, 0.14, np.array(WOOD) * 1.05, 0.24)
    for z in (0.46, 1.5):
        m["wood_x"].box(-1.02, 1.02, 0.06, 0.18, z, z + 0.1, np.array(DARK) * 1.15)
    for x, z, w, h, t in ((-0.66, 0.95, 0.38, 0.45, 0.04), (-0.2, 1.08, 0.3, 0.34, -0.06), (0.28, 0.98, 0.5, 0.3, 0.03), (0.72, 0.8, 0.28, 0.44, -0.03), (-0.22, 0.64, 0.36, 0.28, 0.05), (0.26, 0.62, 0.32, 0.26, -0.04)):
        m["cloth"].boxes([[x, 0.125, z + h / 2]], [[w, 0.012, h]], vary(rng, (188, 176, 144), 1, 0.08), 0.004, turn(y=t))
        for i in range(int(h / 0.075) - 1):
            m["iron"].box(x - w * 0.36, x + w * rng.uniform(0.1, 0.36), 0.112, 0.117, z + 0.07 + i * 0.075, z + 0.085 + i * 0.075, (104, 90, 72), 0)
        m["goods"].ball((x, 0.1, z + h - 0.05), 0.025, (150, 48, 40), 6)
    k.roof(m, rng, -1.2, 1.2, -0.1, 1.62, 0.16, 1.86, (122, 86, 58), row=0.15, width=0.22)
    return m


def merlons(m, rng, x0, x1, y, z, deep=0.35):
    """The up and down top of a town wall."""
    n = max(1, round((x1 - x0) / 0.5)) | 1
    w = (x1 - x0) / n
    for i in range(n):
        if i % 2 == 0:
            m["stone"].box(x0 + i * w + 0.01, x0 + (i + 1) * w - 0.01, y, y + deep, z, z + 0.36, vary(rng, STONE, 1, 0.07)[0], 0.03)
            m["stone"].box(x0 + i * w - 0.03, x0 + (i + 1) * w + 0.03, y - 0.03, y + deep + 0.03, z + 0.36, z + 0.43, vary(rng, PALE, 1, 0.05)[0], 0.03)


def wall_top():
    """One square of battlements, to stand along the top of the town wall."""
    m, rng = Model(), rng_of("top")
    m["stone"].boxes([[-0.25, 0.14, 0.09], [0.25, 0.14, 0.09]], [0.49, 0.28, 0.18], vary(rng, PALE, 2, 0.06), 0.03)
    m["stone"].box(-0.29, 0.29, 0.0, 0.26, 0.18, 0.46, vary(rng, STONE, 1, 0.05)[0], 0.03)
    m["stone"].box(-0.33, 0.33, -0.03, 0.29, 0.46, 0.54, PALE, 0.03)
    return m


def town_gate():
    m, rng = Model(), rng_of("gate")
    for side in (-1, 1):
        a, b = sorted((side * 1.66, side * 3.0))
        k.masonry(m["stone"], rng, a, b, 0.4, 3.5, 0.06, STONE, 0.27, (0.34, 0.68), 0.2)
        k.masonry(m["stone"], rng, a - 0.05, b + 0.05, 0, 0.42, 0, np.array(STONE) * 0.92, 0.42, (0.5, 0.8), 0.25)
        m["stone"].box(a, b, 0.2, 0.8, 0, 3.5, np.array(STONE) * 0.7, 0)
        m["stone"].box(a - 0.07, b + 0.07, 0, 0.86, 3.5, 3.64, PALE, 0.03)
        merlons(m, rng, a - 0.03, b + 0.03, 0.03, 3.64)
        x = side * 2.33  # a lantern on each tower
        m["iron"].tube([[x, 0.1, 2.5], [x, -0.18, 2.55], [x, -0.18, 2.42]], 0.022, IRON)
        m["glow"].lathe([[0.07, 0], [0.11, 0.24], [0, 0.24]], (x, -0.18, 2.12), (246, 206, 130), 6)
        m["iron"].lathe([[0.17, 0.24], [0.06, 0.34], [0, 0.36]], (x, -0.18, 2.12), IRON, 6)
        m["iron"].lathe([[0.0, -0.05], [0.08, 0]], (x, -0.18, 2.12), IRON, 6)
    n, r, foot = 17, 1.66, 1.5  # the arch, its stones, and the wall above it
    for i in range(n):
        a = math.pi * (i + 0.5) / n
        m["stone"].boxes([[(r - 0.08) * math.cos(a), 0.3, foot + (r - 0.35) * math.sin(a)]], [[0.34, 0.6, 0.31]], vary(rng, PALE, 1, 0.08), 0.03, turn(y=-a))
    course = 0.24
    for i in range(8):
        z = foot + 0.3 + i * course
        inner = math.sqrt(max(0, 1 - ((z + 0.05 - foot) / (r - 0.18)) ** 2)) * (r + 0.08) if z + 0.05 - foot < r - 0.18 else 0
        for s in (-1, 1) if inner > 0.1 else (0,):
            a, b = (inner, 1.7) if s == 1 else (-1.7, -inner) if s == -1 else (-1.7, 1.7)
            if b - a > 0.15:
                k.masonry(m["stone"], rng, a, b, z, z + course, 0.14, STONE, course, (0.34, 0.68), 0.5)
    top = foot + 0.3 + 8 * course
    m["stone"].box(-1.7, 1.7, 0.06, 0.8, top, top + 0.14, PALE, 0.03)
    merlons(m, rng, -1.66, 1.66, 0.09, top + 0.14)
    for x in np.linspace(-1.1, 1.1, 8):  # the raised portcullis
        z = foot + math.sqrt(max(0.05, 1 - (x / 1.5) ** 2)) * (r - 0.5)
        m["iron"].lathe([[0.0, -0.3], [0.045, -0.17], [0.045, 0.25]], (x, 0.45, z), (70, 66, 66), 6)
    return m


def signpost():
    m, rng = Model(), rng_of("sign")
    m["wood_z"].box(-0.06, 0.06, 0.1, 0.22, 0, 1.5, WOOD, 0.03)
    for z, s, t in ((1.15, 1, 0.05), (0.78, -1, -0.06)):
        spin = turn(y=t)
        m["wood_x"].boxes([[s * 0.14, 0.07, z]], [[0.78, 0.05, 0.25]], vary(rng, WOOD, 1, 0.08) * 1.08, 0.015, spin)
        m["wood_x"].boxes([[s * 0.53, 0.07, z - s * t * 0.4]], [[0.18, 0.05, 0.18]], vary(rng, WOOD, 1, 0.08) * 1.08, 0.015, turn(y=math.pi / 4))
        for i in range(4):
            m["iron"].boxes([[s * 0.14 - 0.24 + i * 0.15, 0.04, z]], [[0.09, 0.01, 0.05]], [(62, 48, 36)], 0, spin)
    return m


def standing_stone(name):
    """A mossy old stone, taller than she is."""
    m, rng = Model(), rng_of(name)
    z = np.linspace(0, 1, 14)
    high = rng.uniform(1.75, 2.05)
    lean = rng.uniform(-0.12, 0.12)
    a = np.arange(23) * math.tau / 22
    bumps = [(rng.uniform(1, 5), rng.uniform(2, 7), rng.uniform(0, 6)) for _ in range(5)]
    r = 0.55 * (1 - 0.35 * z ** 2) * np.sqrt(np.clip(1 - z ** 7, 0, 1))
    grid = []
    for i, zz in enumerate(z):
        w = 1 + sum(0.075 * np.sin(np.round(p) * a + q * zz + o) for p, q, o in bumps)
        grid.append(np.stack([r[i] * w * np.cos(a) + lean * zz, 0.4 + r[i] * 0.62 * w * np.sin(a), np.full(23, zz * high)], 1))
    m["stone"].sheet(np.array(grid), (118, 114, 102))
    n = 260
    t, h = rng.uniform(0, math.tau, n), rng.beta(1, 3, n)
    at = np.stack([0.56 * np.cos(t), 0.4 + 0.36 * np.sin(t), h * 0.5], 1)
    m["leaf"].leaves(rng, at, np.stack([np.cos(t), np.sin(t), np.full(n, 0.5)], 1), 0.045, vary(rng, (90, 104, 52), n, 0.25))
    return m


def heather():
    m, rng = Model(), rng_of("heather")
    n = 420
    a, r = rng.uniform(0, math.tau, n), np.sqrt(rng.random(n))
    at = np.stack([0.62 * r * np.cos(a), 0.36 + 0.3 * r * np.sin(a), np.zeros(n)], 1)
    high = 0.36 * (1.1 - 0.7 * r) * rng.uniform(0.7, 1.2, n)
    m["grass"].blades(rng, at, high, vary(rng, (92, 98, 52), n, 0.2), 0.35, 0.02)
    tip = at + np.stack([rng.normal(0, 0.05, n), rng.normal(0, 0.04, n), high * 0.95], 1)
    m["leaf"].leaves(rng, tip, np.tile([0, -0.3, 1.0], (n, 1)), rng.uniform(0.03, 0.055, n), vary(rng, (138, 90, 128), n, 0.22, 0.06))
    return m


def pine():
    m, rng = Model(), rng_of("pine")
    y, high = 0.45, 3.7
    m["round"].tube([[0, y, 0], [0.02, y, 1.2], [0, y, high * 0.9]], [0.15, 0.1, 0.02], (92, 72, 54), 10)
    for i in range(5):
        a = i * math.tau / 5
        m["round"].tube([[0, y, 0.2], [0.2 * math.cos(a), y + 0.15 * math.sin(a), 0.05], [0.33 * math.cos(a), y + 0.25 * math.sin(a), -0.03]], [0.1, 0.06, 0.02], (92, 72, 54), 6)
    rows = 16
    for i in range(rows):
        t = i / (rows - 1)
        z, wide = 0.75 + t * (high - 0.85), 1.05 * (1 - t) ** 0.85 + 0.08
        m["leaf"].lathe([[wide * 0.55, -0.02], [0.05, 0.34]], (0, y, z), (22, 34, 22), 14)
        boughs = max(6, round(wide * 21))
        for b in range(boughs):
            a = (b + rng.uniform(-0.3, 0.3)) * math.tau / boughs + i
            far = wide * rng.uniform(0.82, 1.1)
            n = int(22 + 62 * far)
            s = rng.random(n) ** 0.7
            spread = rng.normal(0, 0.06 + 0.075 * far, n) * (1.15 - s)
            p = np.stack([np.cos(a) * s * far - np.sin(a) * spread, y + (np.sin(a) * s * far + np.cos(a) * spread) * 0.85, z + 0.14 - 0.3 * s * far + rng.normal(0, 0.02, n)], 1)
            face = np.tile([np.cos(a) * 0.5, np.sin(a) * 0.5, 1.0], (n, 1))
            m["leaf"].leaves(rng, p, face, rng.uniform(0.045, 0.075, n), vary(rng, np.array((66, 92, 58)) * rng.uniform(0.88, 1.12), n, 0.2, 0.05), 0.3)
    return m


def hedge():
    m, rng = Model(), rng_of("short hedge")
    k.hedge_box(m, rng, -0.95, 0.95, 0.03, 0.55, 0, 0.62)
    return m


k.MODELS.update({
    "church": church, "inn": inn, "hall": hall, "cottage_moss": lambda: cottage("moss", (84, 88, 56), True), "cottage_brown": lambda: cottage("brown", (126, 84, 58), False),
    "well": well, "bench": bench, "board": board, "gate": town_gate, "wall_top": wall_top, "signpost": signpost, "pine": pine, "hedge": hedge, "heather": heather,
    "stone_a": lambda: standing_stone("stone a"), "stone_b": lambda: standing_stone("stone bb"),
})
