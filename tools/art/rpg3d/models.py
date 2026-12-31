"""The things that stand in Lanternmoor's streets. Every model stands on z = 0
with its front at y = 0 and its middle at x = 0; depth goes to +y.
"""
import math

import numpy as np

from kit import Model, turn, vary

STONE = (134, 124, 99)
PALE = (156, 146, 119)
WOOD = (126, 96, 62)
DARK = (84, 62, 44)
IRON = (46, 45, 52)
LEAD = (38, 45, 56)


def rng_of(name):
    return np.random.default_rng(sum(ord(c) * (i + 7) for i, c in enumerate(name)))


def masonry(shape, rng, x0, x1, z0, z1, y, colour, course=0.25, length=(0.4, 0.8), thick=0.12, light=0.13, holes=()):
    """A wall of real stones facing the camera, its face at y. holes: [x0, x1, z0, z1]."""
    c, s = [], []
    z = z0
    while z < z1 - 0.03:
        h = min(course, z1 - z)
        x = x0 - rng.uniform(0, length[0] * 0.5)
        while x < x1:
            w = rng.uniform(*length)
            a, b = max(x, x0), min(x + w, x1)
            if x1 - b < length[0] * 0.4:
                b = x1
            if b - a > 0.05:
                runs = [(a, b)]
                for hx0, hx1, hz0, hz1 in holes:
                    if hz0 < z + h / 2 < hz1:
                        runs = [r for p, q in runs for r in ((p, min(q, hx0)), (max(p, hx1), q)) if r[1] - r[0] > 0.04]
                for p, q in runs:
                    c.append([(p + q) / 2, y + thick / 2 + rng.uniform(-0.015, 0.015), z + h / 2])
                    s.append([q - p - 0.018, thick, h - 0.018])
            x = b if b == x1 else x + w
            if b == x1:
                break
        z += h
    shape.boxes(c, s, vary(rng, colour, len(c), light), 0.022)
    shape.box(x0, x1, y + 0.045, y + thick, z0, z1, np.array(colour) * 0.42, 0)


def planks(shape, rng, x0, x1, z0, z1, y, colour, width=0.19, thick=0.06, light=0.12):
    n = max(1, round((x1 - x0) / width))
    w = (x1 - x0) / n
    c = [[x0 + (i + 0.5) * w, y + thick / 2, (z0 + z1) / 2] for i in range(n)]
    shape.boxes(c, [w - 0.012, thick, z1 - z0], vary(rng, colour, n, light), 0.014)


def roof(m, rng, x0, x1, y0, z0, y1, z1, colour, key="roof", row=0.2, width=0.3, light=0.17, bare=False):
    """The slope we see: overlapping tiles from the eave (y0, z0) to the ridge (y1, z1)."""
    length, slope = math.hypot(y1 - y0, z1 - z0), math.atan2(z1 - z0, y1 - y0)
    rows, cols = round(length / row), round((x1 - x0) / width)
    row, width = length / rows, (x1 - x0) / cols
    c, s, tint = [], [], []
    for r in range(rows):
        far = (r + 0.42) * row
        cut = [x0] + [x0 + (i + (0.5 if r % 2 else 0)) * width for i in range(0 if r % 2 else 1, cols)] + [x1]
        for a, b in zip(cut, cut[1:]):
            slip = rng.uniform(-0.02, 0.02)
            c.append([(a + b) / 2, y0 + math.cos(slope) * (far + slip), z0 + math.sin(slope) * (far + slip) + 0.05])
            s.append([b - a - 0.016, row * 1.45, 0.055])
    m[key].boxes(c, s, vary(rng, colour, len(c), light, 0.05), 0.016, turn(slope - 0.16))
    middle = [[(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2 - 0.02]]
    m[key].boxes(middle, [[x1 - x0 - 0.02, length, 0.05]], np.array(colour) * 0.35, 0, turn(slope))
    if not bare:  # the slope behind, mostly hidden, so the roof throws the right shadow
        m[key].boxes([[(x0 + x1) / 2, y1 + (y1 - y0) / 2, (z0 + z1) / 2]], [[x1 - x0, length, 0.06]], np.array(colour) * 0.8, 0, turn(-slope))
    n = round((x1 - x0) / 0.34)
    w = (x1 - x0) / n
    if not bare:
        m[key].boxes([[x0 + (i + 0.5) * w, y1, z1 + 0.07] for i in range(n)], [w - 0.015, 0.2, 0.13], vary(rng, np.array(colour) * 0.92, n, 0.1), 0.05)
    for x in (x0, x1):  # barge boards at the ends
        m["wood_x"].boxes([[x, (y0 + y1) / 2, (z0 + z1) / 2 + 0.05]], [[0.1, length + 0.08, 0.17]], np.array(DARK) * 1.1, 0.02, turn(slope))
    m["wood_x"].box(x0, x1, y0 - 0.05, y0 + 0.03, z0 - 0.1, z0 + 0.03, np.array(DARK) * 1.15)


def window(m, x, z, y, w=0.55, h=0.62, bars=2, sill=True):
    m["glass"].box(x - w / 2, x + w / 2, y - 0.01, y + 0.02, z, z + h, LEAD, 0)
    f = 0.075
    for a, b, c, d in ((x - w / 2 - f, x - w / 2, z - f, z + h + f), (x + w / 2, x + w / 2 + f, z - f, z + h + f)):
        m["wood_z"].box(a, b, y - 0.07, y + 0.03, c, d, DARK)
    for a, b in ((z - f, z), (z + h, z + h + f)):
        m["wood_x"].box(x - w / 2, x + w / 2, y - 0.07, y + 0.03, a, b, DARK)
    for i in range(1, bars + 1):
        k = x - w / 2 + w * i / (bars + 1)
        m["wood_z"].box(k - 0.018, k + 0.018, y - 0.04, y, z, z + h, np.array(DARK) * 0.9, 0.005)
    m["wood_x"].box(x - w / 2, x + w / 2, y - 0.045, y, z + h * 0.52, z + h * 0.52 + 0.04, np.array(DARK) * 0.9, 0.005)
    if sill:
        m["wood_x"].box(x - w / 2 - 0.13, x + w / 2 + 0.13, y - 0.16, y, z - f - 0.06, z - f, np.array(WOOD) * 1.1)


def door(m, rng, x, y, w=0.95, h=1.45, colour=WOOD):
    planks(m["wood_z"], rng, x - w / 2, x + w / 2, 0.03, h, y, colour, 0.17)
    for a in (x - w / 2 - 0.12, x + w / 2):
        m["wood_z"].box(a, a + 0.12, y - 0.1, y + 0.05, 0, h + 0.12, np.array(DARK) * 0.95)
    m["wood_x"].box(x - w / 2 - 0.12, x + w / 2 + 0.12, y - 0.1, y + 0.05, h, h + 0.13, DARK)
    for z in (h * 0.24, h * 0.76):
        m["iron"].box(x - w / 2, x + w / 2 - 0.12, y - 0.03, y, z, z + 0.06, IRON, 0.01)
    m["iron"].ball((x + w * 0.36, y - 0.05, h * 0.5), 0.045, (150, 122, 62))
    m["stone"].box(x - w / 2 - 0.2, x + w / 2 + 0.2, y - 0.26, y, 0, 0.07, PALE, 0.02)


def timbered(m, rng, x0, x1, z0, z1, y, bays, braces=True):
    """Plaster between dark oak beams, standing a little proud of it."""
    m["plaster"].box(x0, x1, y, y + 0.1, z0, z1, (190, 180, 156), 0)
    b = 0.13
    for i in range(bays + 1):
        x = x0 + b / 2 + (x1 - x0 - b) * i / bays
        m["wood_z"].boxes([[x, y, (z0 + z1) / 2]], [[b, 0.1, z1 - z0]], vary(rng, DARK, 1, 0.1), 0.02)
    for z in (z0 + b / 2, z1 - b / 2):
        m["wood_x"].boxes([[(x0 + x1) / 2, y - 0.02, z]], [[x1 - x0, 0.12, b]], np.array(DARK) * 1.08, 0.02)
    if braces:
        step = (x1 - x0 - b) / bays
        for i in range(bays):
            left = i % 2 == 0
            x = x0 + b / 2 + step * (i + (0.16 if left else 0.84))
            m["wood_z"].boxes([[x, y + 0.005, z1 - 0.32]], [[0.09, 0.08, 0.5]], np.array(DARK) * 1.05, 0.015, turn(y=0.55 if left else -0.55))


def chimney(m, rng, x, y, z0, z1, w=0.6):
    masonry(m["stone"], rng, x - w / 2, x + w / 2, z0, z1, y, (142, 120, 98), 0.15, (0.2, 0.34), 0.5)
    m["stone"].box(x - w / 2 - 0.07, x + w / 2 + 0.07, y - 0.07, y + 0.57, z1, z1 + 0.12, PALE)
    m["stone"].box(x - w / 2 + 0.1, x + w / 2 - 0.1, y + 0.08, y + 0.42, z1 + 0.1, z1 + 0.13, (24, 22, 24), 0)


def rope_of(shape, at, r, colour):
    a = np.linspace(0, math.tau, 13)
    shape.tube(np.stack([at[0] + r * np.cos(a), at[1] + r * np.sin(a), np.full(13, at[2])], 1), 0.025, colour, 5)


# --- Street furniture ---

def lamp():
    m, rng = Model(), rng_of("lamp")
    y = 0.36
    for r, z0, z1, k in ((0.36, 0, 0.12, 0.95), (0.27, 0.12, 0.24, 1.05), (0.15, 0.24, 0.32, 1.1)):
        m["stone"].lathe([[r, z0], [r, z1 - 0.03], [r - 0.03, z1], [0, z1]], (0, y, 0), np.array(PALE) * k, 8)
    iron = m["iron"]
    iron.lathe([[0.1, 0.3], [0.1, 0.36], [0.06, 0.4], [0.055, 0.75], [0.08, 0.78], [0.05, 0.83], [0.032, 0.9], [0.028, 1.95], [0.06, 1.98], [0.06, 2.02], [0.03, 2.06], [0.03, 2.2], [0.1, 2.26]], (0, y, 0), IRON, 10)
    t = np.linspace(0, 1, 12)
    for side in (-1, 1):  # the curled brackets under the lantern
        a = t * 4.6
        r = 0.115 * (1 - 0.62 * t)
        iron.tube(np.stack([side * (0.13 + r * -np.cos(a)), np.full(12, y - 0.01), 1.88 + r * np.sin(a) * 1.25], 1), 0.02, IRON, 6)
        iron.tube([[side * 0.03, y, 1.72], [side * 0.12, y, 1.78], [side * 0.2, y, 1.9]], 0.018, IRON, 6)
    m["glow"].lathe([[0.075, 2.29], [0.115, 2.56], [0, 2.56]], (0, y, 0), (255, 214, 138), 6)
    for i in range(6):
        a = (i + 0) * math.tau / 6
        iron.tube([[0.1 * math.cos(a), y + 0.1 * math.sin(a), 2.26], [0.145 * math.cos(a), y + 0.145 * math.sin(a), 2.58]], 0.014, IRON, 5)
    iron.lathe([[0.19, 2.57], [0.17, 2.61], [0.07, 2.74], [0.03, 2.77], [0.05, 2.8], [0.0, 2.9]], (0, y, 0), IRON, 6)
    return m


def crate(m, rng, x, y, z, w, turned=0.0):
    """A slatted box with a frame, w squares wide."""
    spin = turn(z=turned)
    def put(cx, cy, cz, sx, sy, sz, colour, key="wood_x"):
        p = spin @ np.array([cx, cy, 0])
        m[key].boxes([[x + p[0], y + w / 2 + p[1], z + cz]], [[sx, sy, sz]], colour, 0.012, spin)
    put(0, 0, w / 2, w * 0.92, w * 0.92, w * 0.94, np.array(WOOD) * 0.4)
    for i in range(4):
        k = (i + 0.5) / 4
        tint = vary(rng, WOOD, 3, 0.14)
        put(0, -w * 0.46, w * k, w * 0.94, 0.04, w / 4 - 0.015, tint[0])
        put(0, w * (k - 0.5), w * 0.965, w * 0.94, w / 4 - 0.015, 0.04, tint[1])
    b = w * 0.14
    for s in (-1, 1):
        put(s * (w - b) / 2, -w * 0.48, w / 2, b, 0.06, w, np.array(WOOD) * 0.86, "wood_z")
        put(0, -w * 0.485, w / 2 + s * (w - b) / 2, w, 0.05, b, np.array(WOOD) * 0.92)
        put(s * (w - b) / 2, 0, w, b, w, 0.05, np.array(WOOD) * 0.95)
        put(0, s * (w - b) / 2, w + 0.005, w, b, 0.05, np.array(WOOD) * 0.95)
    p = spin @ np.array([0, -w * 0.485, 0])
    m["wood_x"].boxes([[x + p[0], y + w / 2 + p[1], z + w / 2]], [[w * 1.08, 0.045, b * 0.9]], np.array(WOOD) * 0.8, 0.012, spin @ turn(y=0.78))


def sack(m, x, y, z, r=0.2):
    m["cloth"].lathe([[0, 0], [r * 0.95, 0.01], [r * 1.05, r * 0.6], [r * 0.9, r * 1.4], [r * 0.4, r * 1.85], [r * 0.28, r * 1.95], [r * 0.45, r * 2.25], [0, r * 2.15]], (x, y + r, z), (158, 134, 96), 14, lambda a, h: 1 + 0.06 * np.sin(a * 5 + h * 9))
    rope_of(m["cloth"], (x, y + r, z + r * 1.95), r * 0.31, (104, 80, 50))


def crates():
    m, rng = Model(), rng_of("crates")
    crate(m, rng, -0.12, 0.05, 0, 0.84)
    crate(m, rng, -0.18, 0.14, 0.87, 0.62, 0.16)
    sack(m, 0.47, 0.02, 0, 0.19)
    return m


def barrel():
    m, rng = Model(), rng_of("barrel")
    y = 0.38
    z = np.linspace(0, 0.92, 9)
    r = 0.29 + 0.085 * np.sin(np.pi * z / 0.92)
    n = 13
    for i in range(n):  # one stave at a time, so each has its own colour
        a = np.linspace((i + 0.04) / n, (i + 0.96) / n, 4) * math.tau
        k = np.array([0.975, 1, 1, 0.975])
        m["round"].sheet(np.stack([r[:, None] * k * np.cos(a), y + r[:, None] * k * np.sin(a), np.repeat(z[:, None], 4, 1)], 2), vary(rng, (132, 98, 62), 1, 0.13)[0])
    m["iron"].lathe([[0.27, 0], [0.27, 0.9]], (0, y, 0), (30, 22, 18), n * 2)
    for h in (0.1, 0.3, 0.62, 0.82):
        k = 0.303 + 0.085 * math.sin(math.pi * h / 0.92)
        m["iron"].lathe([[k - 0.02, h - 0.035], [k, h - 0.03], [k, h + 0.03], [k - 0.02, h + 0.035]], (0, y, 0), (92, 90, 94), 26)
    m["round"].lathe([[0.29, 0.92], [0.265, 0.93], [0.25, 0.87], [0, 0.87]], (0, y, 0), (150, 114, 74), 26)
    return m


def stall(kind):
    """A market stall: a counter of goods under a sagging striped awning."""
    m, rng = Model(), rng_of(kind)
    w = 1.32
    planks(m["wood_z"], rng, -w, w, 0.04, 0.66, 0.04, np.array(WOOD) * 0.72, 0.21)
    for z in (0.12, 0.52):
        m["wood_x"].box(-w, w, 0, 0.06, z, z + 0.09, np.array(WOOD) * 0.88)
    for i in range(4):
        y = 0.02 + i * 0.2
        m["wood_x"].box(-w - 0.06, w + 0.06, y, y + 0.19, 0.66, 0.73, vary(rng, WOOD, 1, 0.12)[0] * 1.08)
    for x in (-w - 0.02, w + 0.02):
        m["wood_z"].box(x - 0.05, x + 0.05, 0.02, 0.12, 0, 1.72, np.array(WOOD) * 0.85)
        m["wood_z"].box(x - 0.05, x + 0.05, 0.85, 0.95, 0, 2.12, np.array(WOOD) * 0.7)
    m["wood_z"].box(-w, w, 0.9, 0.95, 0.7, 2.1, np.array(DARK) * 0.6)  # the dark at the back
    top = 0.73
    # A sloping tray, split in five, tipped so the goods can be seen.
    for i in range(6):
        x = -w + 0.06 + i * (2 * w - 0.12) / 5
        m["wood_x"].boxes([[x, 0.42, top + 0.15]], [[0.035, 0.66, 0.16]], np.array(WOOD) * 0.9, 0.01, turn(0.32))
    m["wood_x"].box(-w + 0.04, w - 0.04, 0.06, 0.1, top, top + 0.13, np.array(WOOD) * 1.12)
    step = (2 * w - 0.12) / 5
    food = [("ball", (178, 92, 40), 0.085), ("leafy", (92, 124, 52), 0.12), ("ball", (158, 48, 38), 0.08), ("long", (186, 152, 92), 0.07), ("ball", (150, 142, 62), 0.08)]
    potion = [(124, 44, 48), (72, 104, 70), (58, 84, 120), (150, 116, 58), (104, 68, 112)]
    for i in range(5):
        x0 = -w + 0.06 + i * step
        rows, cols = (4, 4) if kind == "food" else (3, 4)
        for r in range(rows):
            for c in range(cols):
                x = x0 + step * (c + 0.5 + 0.25 * (r % 2) - 0.12) / cols
                y = 0.15 + r * 0.52 / rows + rng.uniform(-0.015, 0.015)
                z = top + 0.06 + (y - 0.1) * 0.36
                if kind == "food":
                    what, colour, size = food[i]
                    tint = vary(rng, colour, 1, 0.16, 0.06)[0]
                    if what == "ball":
                        m["goods"].ball((x, y, z + 0.05), size * rng.uniform(0.88, 1.08), tint, 10)
                    elif what == "long":
                        if c % 2 == 0:
                            m["round"].ball((x + 0.05, y, z + 0.05), (0.13, 0.07, 0.065), tint, 10)
                    elif c % 2 == 0:
                        d = rng.normal(0, 1, (46, 3))
                        d /= np.linalg.norm(d, axis=1, keepdims=True)
                        d[:, 2] = abs(d[:, 2])
                        m["leaf"].leaves(rng, np.array([x + 0.05, y, z]) + d * size, d, 0.06, vary(rng, colour, 46, 0.25))
                else:
                    tint = vary(rng, potion[i], 1, 0.1)[0]
                    s = rng.uniform(0.9, 1.1)
                    m["goods"].lathe([[0, 0], [0.055, 0], [0.062, 0.03], [0.062, 0.14 * s], [0.025, 0.19 * s], [0.024, 0.25 * s], [0, 0.25 * s]], (x, y, z), tint, 10)
                    m["round"].lathe([[0.024, 0.25 * s], [0.028, 0.3 * s], [0, 0.3 * s]], (x, y, z), (168, 134, 88), 8)
    # The awning: cloth that sags between its ribs, with a scalloped edge.
    stripes, per = 11, 6
    cols = stripes * per + 1
    x = np.linspace(-1.5, 1.5, cols)
    t = np.linspace(0, 1, 12)
    sag = 0.05 * np.sin(np.pi * t)[:, None] * (1 + 0.5 * np.cos(x * math.tau / 1.5))[None]
    folds = 0.016 * np.cos(np.arange(cols) * math.tau / per)
    cloth = np.stack([np.repeat((x * 1)[None], 12, 0) * (0.93 + 0.07 * t[:, None]), 0.95 - 1.1 * np.repeat(t[:, None], cols, 1), 2.16 - 0.5 * np.repeat(t[:, None], cols, 1) - sag + folds], 2)
    edge = 0.13 + 0.06 * np.abs(np.sin(np.arange(cols) * math.pi / per))
    k = np.linspace(0, 1, 4)[:, None]
    drop = np.stack([np.repeat(x[None], 4, 0), -0.15 - 0.02 * np.repeat(k, cols, 1), cloth[-1, :, 2] - k * edge], 2)
    for i in range(stripes):
        colour = (136, 76, 54) if i % 2 == 0 else (176, 158, 122)
        part = slice(i * per, (i + 1) * per + 1)
        m["cloth"].sheet(cloth[:, part], colour)
        m["cloth"].sheet(drop[:, part], np.array(colour) * 0.93)
    m["wood_x"].box(-1.42, 1.42, 0.9, 0.98, 2.14, 2.22, np.array(WOOD) * 0.9)
    return m


def balustrade():
    """One square of turned stone railing, on the terrace edge."""
    m, rng = Model(), rng_of("rail")
    m["stone"].boxes([[-0.25, 0.16, 0.07], [0.25, 0.16, 0.07]], [0.49, 0.32, 0.14], vary(rng, STONE, 2, 0.07), 0.025)
    m["stone"].boxes([[-0.25, 0.16, 0.77], [0.25, 0.16, 0.77]], [0.495, 0.34, 0.13], vary(rng, PALE, 2, 0.06), 0.035)
    for x in (-1 / 3, 0, 1 / 3):
        m["carved"].lathe([[0.09, 0.14], [0.09, 0.19], [0.05, 0.22], [0.095, 0.34], [0.1, 0.4], [0.055, 0.54], [0.045, 0.6], [0.085, 0.65], [0.085, 0.71]], (x, 0.16, 0), np.array(STONE) * 1.06, 12)
    return m


def pillar():
    m, rng = Model(), rng_of("pillar")
    masonry(m["stone"], rng, -0.29, 0.29, 0.14, 1.1, 0.05, STONE, 0.24, (0.3, 0.58), 0.5)
    m["stone"].box(-0.34, 0.34, 0, 0.62, 0, 0.16, STONE, 0.03)
    m["stone"].box(-0.36, 0.36, -0.02, 0.64, 1.1, 1.23, PALE, 0.04)
    m["stone"].box(-0.27, 0.27, 0.06, 0.55, 1.23, 1.31, PALE, 0.04)
    m["carved"].ball((0, 0.3, 1.47), 0.19, PALE, 18)
    return m


def hedge_box(m, rng, x0, x1, y0, y1, z0, z1, density=950):
    """A clipped hedge: thousands of small leaves over a dark core."""
    m["leaf"].box(x0 + 0.05, x1 - 0.05, y0 + 0.05, y1 - 0.05, z0, z1 - 0.05, (26, 34, 14), 0.08)
    w, d, h = x1 - x0, y1 - y0, z1 - z0
    for area, axis, side in ((w * d, 2, 1), (w * h, 1, -1), (d * h, 0, -1), (d * h, 0, 1)):
        n = int(area * density)
        p = np.stack([rng.uniform(x0, x1, n), rng.uniform(y0, y1, n), rng.uniform(z0, z1, n)], 1)
        face = np.zeros((n, 3))
        face[:, axis] = side
        p[:, axis] = [x1, y1, z1][axis] if side > 0 else [x0, y0, z0][axis]
        p += rng.normal(0, 0.025, (n, 3)) - face * 0.02
        p[:, 1] = np.maximum(p[:, 1], y0 - 0.03)
        m["leaf"].leaves(rng, p, face + [0, 0, 0.25], rng.uniform(0.028, 0.05, n), vary(rng, (86, 112, 46), n, 0.3, 0.08))


def hedge_long():
    m, rng = Model(), rng_of("hedge")
    for y0, y1, x0, x1 in ((0, 0.16, -0.6, 0.6), (4.44, 4.6, -0.6, 0.6)):
        m["stone"].boxes([[x0 + 0.3, (y0 + y1) / 2, 0.09], [x0 + 0.9, (y0 + y1) / 2, 0.09]], [0.585, 0.16, 0.18], vary(rng, PALE, 2, 0.08), 0.025)
    for side in (-1, 1):
        n = 6
        m["stone"].boxes([[side * 0.52, 0.16 + 4.28 * (i + 0.5) / n, 0.09] for i in range(n)], [0.16, 4.28 / n - 0.015, 0.18], vary(rng, PALE, n, 0.1), 0.025)
    hedge_box(m, rng, -0.43, 0.43, 0.2, 4.42, 0.05, 0.52)
    return m


def flowers():
    m, rng = Model(), rng_of("flowers")
    n = 90
    at = np.stack([rng.normal(0, 0.24, n), 0.3 + rng.normal(0, 0.12, n), np.zeros(n)], 1)
    at[:, 1] = np.maximum(at[:, 1], 0.05)
    m["grass"].blades(rng, at, rng.uniform(0.12, 0.26, n), vary(rng, (88, 108, 44), n, 0.2), 0.3, 0.02)
    for i in range(17):
        x, y, z = rng.normal(0, 0.24), max(0.08, 0.3 + rng.normal(0, 0.12)), rng.uniform(0.16, 0.28)
        colour = [(214, 206, 184), (196, 158, 62), (168, 96, 104)][i % 3]
        for k in range(5):
            a = k * math.tau / 5 + i
            m["goods"].ball((x + 0.035 * math.cos(a), y + 0.035 * math.sin(a), z), (0.028, 0.028, 0.015), colour, 6)
        m["goods"].ball((x, y, z + 0.015), 0.018, (176, 126, 44), 6)
    return m


def fountain():
    """A square pool on a stone platform, with the town's lamplighter in stone."""
    m, rng = Model(), rng_of("fountain")
    s = m["stone"]
    w, d = 2.95, 4.9
    # Platform: rings of slabs, each its own size.
    def ring(x0, x1, y0, y1, wide, z, h, colour, long=0.62, cut=0.03):
        for y, fy in ((y0, 1), (y1 - wide, 1)):
            n = round((x1 - x0) / long)
            k = (x1 - x0) / n
            s.boxes([[x0 + (i + 0.5) * k, y + wide / 2, z + h / 2] for i in range(n)], [k - 0.02, wide - 0.015, h], vary(rng, colour, n, 0.09), cut)
        n = round((y1 - y0 - 2 * wide) / long)
        k = (y1 - y0 - 2 * wide) / n
        for x in (x0, x1 - wide):
            s.boxes([[x + wide / 2, y0 + wide + (i + 0.5) * k, z + h / 2] for i in range(n)], [wide - 0.015, k - 0.02, h], vary(rng, colour, n, 0.09), cut)
    s.box(-w + 0.02, w - 0.02, 0.02, d - 0.02, 0, 0.13, (62, 57, 46), 0)
    ring(-w, w, 0, d, 0.5, 0, 0.17, STONE)
    ring(-w + 0.5, w - 0.5, 0.5, d - 0.5, 0.5, 0.0, 0.17, np.array(STONE) * 0.94, 0.5)
    ring(-w + 0.95, w - 0.95, 0.95, d - 0.95, 0.27, 0.1, 0.42, PALE, 0.7, 0.045)
    ring(-w + 1.0, w - 1.0, 1.0, d - 1.0, 0.24, 0.05, 0.3, np.array(STONE) * 0.8, 0.5)
    m["water"].box(-w + 1.1, w - 1.1, 1.1, d - 1.1, 0.1, 0.3, (44, 82, 84), 0)
    y = d / 2
    s.box(-0.78, 0.78, y - 0.78, y + 0.78, 0.1, 0.4, STONE, 0.04)
    s.box(-0.6, 0.6, y - 0.6, y + 0.6, 0.4, 0.58, PALE, 0.04)
    s.box(-0.46, 0.46, y - 0.46, y + 0.46, 0.58, 0.95, np.array(STONE) * 1.05, 0.05)
    s.box(-0.52, 0.52, y - 0.52, y + 0.52, 0.95, 1.04, PALE, 0.035)
    grey, c, z = (164, 164, 158), m["carved"], 1.04
    folds = lambda a, h: 1 + (0.1 * np.sin(a * 9 + h * 1.5) + 0.05 * np.sin(a * 4 + 2)) * np.clip(1.15 - h, 0, 1)
    c.lathe([[0.34, 0], [0.33, 0.1], [0.27, 0.45], [0.2, 0.78], [0.175, 0.92], [0.2, 1.05], [0.235, 1.2], [0.21, 1.3], [0.1, 1.38], [0.075, 1.44]], (0, y, z), grey, 44, folds)
    # The cape, open at the front, and the hood.
    a = np.linspace(-0.62, math.pi + 0.62, 30)
    h = np.linspace(0, 1, 12)[:, None]
    r = 0.27 + 0.2 * (1 - h) ** 0.8 + 0.03 * np.sin(a * 11) * (1 - h)
    c.sheet(np.stack([r * np.cos(a), y + r * np.sin(a) * 0.9 + 0.02, z + 0.1 + h * 1.2 + 0 * a], 2), np.array(grey) * 0.92)
    c.ball((0, y - 0.03, z + 1.52), (0.105, 0.115, 0.14), np.array(grey) * 1.08, 14)
    a = np.linspace(-0.75, math.pi + 0.75, 20)
    t = np.linspace(0, 1, 8)[:, None]
    r = 0.17 * np.sqrt(np.clip(1 - (t * 1.0) ** 3, 0, 1)) + 0.006
    c.sheet(np.stack([r * np.cos(a), y + 0.0 + r * np.sin(a) * 1.05 + 0.04 * t, z + 1.33 + t * 0.4 + 0 * a], 2), np.array(grey) * 0.97)
    # Arms: one hand on the staff, the other held out.
    c.tube([[0.2, y - 0.02, z + 1.22], [0.36, y - 0.1, z + 1.06], [0.42, y - 0.2, z + 1.22]], [0.085, 0.08, 0.05], grey, 10)
    c.tube([[-0.2, y - 0.02, z + 1.22], [-0.3, y - 0.12, z + 0.98], [-0.17, y - 0.3, z + 0.96]], [0.085, 0.085, 0.05], grey, 10)
    m["iron"].tube([[0.42, y - 0.22, z], [0.42, y - 0.22, z + 1.8]], 0.022, (74, 74, 78), 8)
    m["glow"].lathe([[0.055, 0], [0.085, 0.2], [0, 0.2]], (0.42, y - 0.22, z + 1.84), (255, 210, 130), 6)
    m["iron"].lathe([[0.07, 1.8], [0.075, 1.84], [0, 1.84]], (0.42, y - 0.22, z), (74, 74, 78), 6)
    m["iron"].lathe([[0.135, 2.03], [0.12, 2.06], [0.03, 2.17], [0, 2.24]], (0.42, y - 0.22, z), (74, 74, 78), 6)
    return m


# --- Buildings ---

def store_house():
    m, rng = Model(), rng_of("store")
    w = 2.25
    masonry(m["stone"], rng, -w, w, 0, 0.42, 0.0, STONE, 0.21, (0.35, 0.7), 0.2, holes=[(-0.62, 0.62, 0, 9)])
    planks(m["wood_z"], rng, -w, w, 0.4, 2.3, 0.1, np.array(WOOD) * 0.9, 0.2)
    for x in (-w + 0.07, -0.9, 0.9, w - 0.07):
        m["wood_z"].box(x - 0.08, x + 0.08, 0.02, 0.14, 0.4, 2.3, DARK)
    for z in (0.42, 2.12):
        m["wood_x"].box(-w, w, 0.0, 0.12, z, z + 0.14, np.array(DARK) * 1.1)
    door(m, rng, 0, 0.06, 1.2, 1.55, np.array(WOOD) * 0.78)
    window(m, -1.55, 1.05, 0.08, 0.5, 0.55)
    window(m, 1.55, 1.05, 0.08, 0.5, 0.55)
    m["wood_z"].box(-w, w, 0.16, 3.9, 0, 2.3, np.array(DARK), 0)
    roof(m, rng, -w - 0.18, w + 0.18, -0.25, 2.12, 2.0, 3.7, (122, 96, 60), row=0.2, width=0.26, light=0.2)
    return m


def bar():
    m, rng = Model(), rng_of("bar")
    w = 4.15
    masonry(m["stone"], rng, -w, w, 0, 1.55, 0.0, np.array(STONE) * 0.95, 0.2, (0.3, 0.62), 0.2, holes=[(-0.6, 0.6, 0, 9), (-2.9, -1.9, 0.6, 1.25), (1.9, 2.9, 0.6, 1.25)])
    door(m, rng, 0, 0.08, 1.0, 1.42, np.array(WOOD) * 0.75)
    for x in (-2.4, 2.4):
        window(m, x, 0.62, 0.08, 0.95, 0.62, 3)
    m["wood_x"].box(-w - 0.08, w + 0.08, -0.12, 0.1, 1.55, 1.72, np.array(DARK) * 1.1)
    timbered(m, rng, -w, w, 1.72, 3.2, -0.04, 8)
    for x in (-2.6, -1.55, 1.55, 2.6):
        window(m, x, 2.12, -0.06, 0.5, 0.62, 1)
    m["wood_z"].box(-w, w, 0.2, 5.4, 0, 3.2, DARK, 0)
    roof(m, rng, -w - 0.2, w + 0.2, -0.35, 3.05, 2.7, 5.2, (128, 72, 48), row=0.21, width=0.29)
    for x in (-2.1, 2.1):  # attic windows, each with its own little gable
        y, z = 0.55, 3.62
        planks(m["wood_z"], rng, x - 0.45, x + 0.45, z, z + 0.62, y, np.array(WOOD) * 0.85, 0.15)
        window(m, x, z + 0.13, y - 0.02, 0.42, 0.44, 1, False)
        m["wood_z"].box(x - 0.42, x + 0.42, y + 0.05, y + 1.5, z - 0.4, z + 0.6, DARK, 0)
        for side in (-1, 1):
            lean = turn(y=side * 0.86)
            for k in range(5):
                m["roof"].boxes([[x + side * 0.32, y - 0.1 + k * 0.28, z + 0.86 - 0.035 * (k % 2)]], [[0.95, 0.27, 0.06]], vary(rng, (124, 69, 46), 1, 0.12), 0.015, lean)
            m["wood_x"].boxes([[x + side * 0.31, y - 0.24, z + 0.84]], [[0.97, 0.07, 0.11]], np.array(DARK) * 1.1, 0.015, lean)
        m["wood_z"].boxes([[x, y + 0.02, z + 0.68]], [[0.5, 0.05, 0.5]], np.array(WOOD) * 0.8, 0.01, turn(y=math.pi / 4))
    chimney(m, rng, 3.1, 2.5, 4.4, 5.75)
    # The hanging sign: a mug, so nobody needs to read it.
    x = -w + 0.55
    m["iron"].box(x - 0.55, x + 0.55, -0.5, -0.46, 1.86, 1.91, IRON, 0.01)
    m["iron"].box(x - 0.5, x - 0.45, -0.5, 0, 1.86, 1.91, IRON, 0.01)
    m["wood_x"].box(x - 0.48, x + 0.48, -0.51, -0.45, 1.12, 1.76, np.array(DARK) * 1.25, 0.03)
    m["goods"].lathe([[0.13, 0], [0.14, 0.3], [0, 0.3]], (x - 0.03, -0.5, 1.26), (196, 140, 58), 12)
    m["goods"].ball((x - 0.03, -0.52, 1.57), (0.16, 0.14, 0.06), (214, 204, 178), 10)
    m["goods"].tube([[x + 0.1, -0.56, 1.5], [x + 0.24, -0.56, 1.47], [x + 0.24, -0.56, 1.34], [x + 0.1, -0.56, 1.32]], 0.022, (196, 140, 58), 6)
    return m


# --- Trees ---

def tree(name, high, wide, colour, clumps=26, leaf=0.075):
    m, rng = Model(), rng_of(name)
    y = 0.45
    bark = (98, 76, 54)
    crown = high * 0.62
    lean = rng.uniform(-0.12, 0.12)
    t = np.linspace(0, 1, 7)
    trunk = np.stack([lean * np.sin(t * 3), np.full(7, y), t * crown], 1)
    thick = wide * 0.062
    m["round"].tube(trunk, thick * (1.25 - 0.75 * t + 0.7 * (1 - t) ** 8), bark, 12)
    for i in range(7):  # roots
        a = i * math.tau / 7 + rng.uniform(-0.3, 0.3)
        far = rng.uniform(1.9, 2.7) * thick
        m["round"].tube([[0, y, 0.3], [math.cos(a) * far * 0.6, y + math.sin(a) * far * 0.5, 0.1], [math.cos(a) * far * 1.3, y + math.sin(a) * far, -0.03]], [thick * 0.75, thick * 0.4, 0.02], bark, 7)
    centres = []
    for i in range(clumps):
        a, h = rng.uniform(0, math.tau), rng.uniform(-1, 1)
        r = math.sqrt(1 - h * h) * rng.uniform(0.5, 1)
        centres.append([math.cos(a) * r * wide * 0.34 + lean, y + math.sin(a) * r * wide * 0.3, crown + h * high * 0.25])
    centres = np.array(centres)
    for c in centres[:9]:  # boughs
        m["round"].tube([trunk[4], (trunk[5] + c) / 2 + [0, 0, -0.08], c], [thick * 0.5, thick * 0.3, 0.02], bark, 6)
    for c in centres:
        r = wide * rng.uniform(0.12, 0.185)
        n = int(520 * (r / 0.4) ** 2 * (0.075 / leaf) ** 1.5)
        d = rng.normal(0, 1, (n, 3))
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        p = c + d * r * rng.uniform(0.7, 1.08, (n, 1)) * [1, 1, 0.8]
        tint = vary(rng, np.array(colour) * rng.uniform(0.86, 1.14), n, 0.2, 0.07)
        m["leaf"].leaves(rng, p, d + [0, 0, 0.35], leaf * rng.uniform(0.7, 1.15, n), tint)
        m["leaf"].ball(c, r * 0.72, np.array(colour) * 0.3, 10)
    return m


MODELS = {
    "lamp": lamp, "crates": crates, "barrel": barrel, "balustrade": balustrade, "pillar": pillar, "hedge_long": hedge_long,
    "stall_potions": lambda: stall("potions"), "stall_food": lambda: stall("food"), "flowers": flowers, "fountain": fountain,
    "store_house": store_house, "bar": bar,
    "tree": lambda: tree("tree", 3.4, 2.9, (92, 116, 46)), "oak": lambda: tree("oak", 4.3, 3.9, (118, 122, 44), 38, 0.085),
}


def make(name):
    """A model, moved back so its lowest point on screen sits on its foot line."""
    m = MODELS[name]()
    low = (m.points()[:, 1] + m.points()[:, 2]).min()
    for shape in m.values():
        shape.v = [v - [0, low, 0] for v in shape.v]
    return m
