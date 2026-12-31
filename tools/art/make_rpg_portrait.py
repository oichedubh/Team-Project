"""The painted portrait of the hero of game 7, Lanternmoor: the Lantern warden.

Builds a layered SVG (a text format for drawings): every part has a base
colour, soft shadows and highlights kept inside its outline, and a line that
is thicker on the shadow side. The hair is drawn lock by lock, each made of
many fine strands. One light, from the top left, plus the glow of her lantern.
All original art.

Run from the repository root:
    python3 tools/art/make_rpg_portrait.py
Writes tools/art/rpg/hero_painted.svg.
"""
import math
import os
import random

HERE = os.path.dirname(os.path.abspath(__file__))
W, H = 1000, 1400
LINE = "#3a2028"  # warm dark brown, softer than black
random.seed(12)

defs = []
count = 0


def new_id():
    global count
    count += 1
    return "i%d" % count


# --- Shapes ---

def curve(points, closed=True):
    """A smooth path through points. A third value marks a sharp corner."""
    n = len(points)
    xy = [(p[0], p[1]) for p in points]
    sharp = [len(p) > 2 for p in points]

    def tangent(i):
        if sharp[i] or (not closed and i in (0, n - 1)):
            return (0, 0)
        a, b = xy[(i - 1) % n], xy[(i + 1) % n]
        return ((b[0] - a[0]) / 6, (b[1] - a[1]) / 6)
    out = "M%.1f %.1f" % xy[0]
    for i in range(n if closed else n - 1):
        j = (i + 1) % n
        a, b = xy[i], xy[j]
        ta, tb = tangent(i), tangent(j)
        out += "C%.1f %.1f %.1f %.1f %.1f %.1f" % (a[0] + ta[0], a[1] + ta[1], b[0] - tb[0], b[1] - tb[1], b[0], b[1])
    return out + ("Z" if closed else "")


def flip(points):
    return [(W - p[0],) + tuple(p[1:]) for p in points][::-1]


def linear(stops, x1=0.0, y1=0.0, x2=0.0, y2=1.0):
    i = new_id()
    defs.append('<linearGradient id="%s" x1="%s" y1="%s" x2="%s" y2="%s">%s</linearGradient>' % (
        i, x1, y1, x2, y2, "".join('<stop offset="%s" stop-color="%s"/>' % s for s in stops)))
    return "url(#%s)" % i


def radial(stops, cx=0.5, cy=0.5, r=0.5):
    i = new_id()
    defs.append('<radialGradient id="%s" cx="%s" cy="%s" r="%s">%s</radialGradient>' % (
        i, cx, cy, r, "".join('<stop offset="%s" stop-color="%s" stop-opacity="%s"/>' % (s + (1,))[:3] if len(s) == 2 else '<stop offset="%s" stop-color="%s" stop-opacity="%s"/>' % s for s in stops)))
    return "url(#%s)" % i


for blur in (1, 2, 3, 5, 8, 12, 18, 26, 40):
    defs.append('<filter id="b%d" x="-60%%" y="-60%%" width="220%%" height="220%%"><feGaussianBlur stdDeviation="%d"/></filter>' % (blur, blur))
# Fine grain for leather and cloth.
defs.append('<filter id="leather" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".11 .13" numOctaves="4" seed="3"/><feColorMatrix values="0 0 0 0 .16  0 0 0 0 .07  0 0 0 0 .04  1.5 0 0 0 -.62"/></filter>')
defs.append('<filter id="weave" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".5 .06" numOctaves="2" seed="8"/><feColorMatrix values="0 0 0 0 .1  0 0 0 0 .16  0 0 0 0 .3  .9 0 0 0 -.4"/></filter>')


def soft(path, colour, blur=8, opacity=0.5, stroke=0, blend=""):
    look = 'fill="none" stroke="%s" stroke-width="%s"' % (colour, stroke) if stroke else 'fill="%s"' % colour
    return '<path d="%s" %s filter="url(#b%d)" opacity="%s"%s/>' % (path, look, blur, opacity, ' style="mix-blend-mode:%s"' % blend if blend else "")


def blob(x, y, rx, ry, colour, blur=8, opacity=0.5, turn=0, blend=""):
    return '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="%s" filter="url(#b%d)" opacity="%s" transform="rotate(%s %s %s)"%s/>' % (
        x, y, rx, ry, colour, blur, opacity, turn, x, y, ' style="mix-blend-mode:%s"' % blend if blend else "")


def line(points, width=2.0, colour=LINE, opacity=1.0, taper=True):
    """A pen line that swells in the middle and thins at both ends."""
    if not taper:
        return '<path d="%s" fill="none" stroke="%s" stroke-width="%s" opacity="%s"/>' % (curve(points, False), colour, width, opacity)
    return '<path d="%s" fill="%s" opacity="%s"/>' % (ribbon(points, width, lambda t: math.sin(math.pi * min(1, max(0, t))) ** 0.7), colour, opacity)


def part(path, base, inside=(), width=3.0, texture="", grain=0.5, rim=0.0, colour=LINE):
    """One finished piece: line, base colour, then shading kept inside it."""
    i = new_id()
    defs.append('<clipPath id="%s"><path d="%s"/></clipPath>' % (i, path))
    out = '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" transform="translate(1 1.6)"/>' % (path, colour, colour, width)
    out += '<g clip-path="url(#%s)"><path d="%s" fill="%s"/>' % (i, path, base)
    if texture:
        out += '<path d="%s" fill="#000" filter="url(#%s)" opacity="%s"/>' % (path, texture, grain)
    out += "".join(inside)
    if rim:  # cool light from behind, along the right-hand edge
        out += '<path d="%s" fill="none" stroke="#d6efff" stroke-width="9" filter="url(#b3)" opacity="%s" transform="translate(-2 0)"/>' % (path, rim)
        out += soft(path, "#000", 8, 0, 1)
    out += "</g>"
    return out + '<path d="%s" fill="none" stroke="%s" stroke-width="%s"/>' % (path, colour, width * 0.45)


# --- Hair ---

def sample(points, n=36):
    """Points along a smooth curve, evenly by parameter."""
    p = [points[0]] + list(points) + [points[-1]]
    out = []
    spans = len(points) - 1
    for k in range(n + 1):
        u = k / n * spans
        i = min(int(u), spans - 1)
        t = u - i
        a, b, c, d = p[i], p[i + 1], p[i + 2], p[i + 3]
        out.append(tuple(0.5 * (2 * b[q] + (c[q] - a[q]) * t + (2 * a[q] - 5 * b[q] + 4 * c[q] - d[q]) * t * t + (3 * b[q] - a[q] - 3 * c[q] + d[q]) * t ** 3) for q in (0, 1)))
    return out


def normals(pts):
    out = []
    for i in range(len(pts)):
        a, b = pts[max(0, i - 1)], pts[min(len(pts) - 1, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        size = math.hypot(dx, dy) or 1
        out.append((-dy / size, dx / size))
    return out


def ribbon(points, width, shape, n=30, shift=None, start=0.0, end=1.0):
    pts = sample(points, n)
    nor = normals(pts)
    left, right = [], []
    for k, (p, q) in enumerate(zip(pts, nor)):
        t = k / n
        if t < start - 1e-6 or t > end + 1e-6:
            continue
        local = (t - start) / max(1e-6, end - start)
        w = width * shape(local) / 2
        off = shift(t) if shift else 0
        left.append((p[0] + q[0] * (off + w), p[1] + q[1] * (off + w)))
        right.append((p[0] + q[0] * (off - w), p[1] + q[1] * (off - w)))
    return "M" + "L".join("%.1f %.1f" % p for p in left + right[::-1]) + "Z"


def lock_shape(t):
    return min(1.0, 0.35 + t * 5) * (1 - t ** 2.4) ** 0.8


HAIR = ["#8a4e2e", "#a9663c", "#c98650", "#dfa468", "#eebd82", "#f8d7a2", "#fff0cd"]


def lock(points, width, tone=0, bands=(0.22,), strands=None, line_width=2.6, shade=1.0):
    """A lock of hair: base ribbon, many strands, and shiny bands across it."""
    base = linear([(0, HAIR[max(0, 2 + tone)]), (0.35, HAIR[min(6, 3 + tone)]), (0.75, HAIR[max(0, 2 + tone)]), (1, HAIR[max(0, 1 + tone)])])
    outline = ribbon(points, width, lock_shape, 70)
    out = '<path d="%s" fill="#4a2018" filter="url(#b5)" opacity="%.2f" transform="translate(5 8)"/>' % (outline, 0.42 * shade)
    out += '<path d="%s" fill="%s" stroke="#6b3524" stroke-width="%s" stroke-linejoin="round"/>' % (outline, base, line_width)
    for _ in range(strands or int(width * 0.75)):
        place = random.uniform(-0.46, 0.46)
        a, b = random.uniform(0, 0.4), random.uniform(0.6, 1)
        # Darker towards the right edge, away from the light.
        level = 3 + tone - place * 3.2 + random.uniform(-1.6, 1.4)
        out += '<path d="%s" fill="%s" opacity="%.2f"/>' % (
            ribbon(points, random.uniform(1.0, 3.4), lambda t: math.sin(math.pi * t) ** 0.6, 26, lambda t, q=place: q * width * lock_shape(t), a, b),
            HAIR[max(0, min(6, round(level)))], random.uniform(0.35, 0.8))
    for band in bands:
        for _ in range(int(width * 0.42)):
            place = random.uniform(-0.42, 0.3)
            middle = band + place * 0.06 + random.uniform(-0.03, 0.03)
            size = random.uniform(0.05, 0.11)
            out += '<path d="%s" fill="%s" opacity="%.2f"/>' % (
                ribbon(points, random.uniform(1.6, 4.2), lambda t: math.sin(math.pi * t), 60, lambda t, q=place: q * width * lock_shape(t), max(0, middle - size), min(1, middle + size)),
                random.choice([HAIR[5], HAIR[6], "#fffaf0"]), random.uniform(0.45, 0.9))
    return out


def wavy(points, size, turns=1.6, phase=0.0):
    """The same path with soft waves in it, bigger towards the tips."""
    pts = sample(points, 16)
    nor = normals(pts)
    return [(p[0] + q[0] * size * min(1, k / 9) * math.sin(math.tau * turns * k / 16 + phase), p[1] + q[1] * size * min(1, k / 9) * math.sin(math.tau * turns * k / 16 + phase)) for k, (p, q) in enumerate(zip(pts, nor))]


def wisp(points, width=3.0, tone=4):
    return '<path d="%s" fill="%s" stroke="#7a4028" stroke-width=".8"/>' % (ribbon(points, width, lambda t: (1 - t) ** 0.6 * min(1, 0.3 + 4 * t)), HAIR[tone])


# --- Colours ---

SKY = linear([(0, "#b9dcf0"), (0.5, "#8dbdda"), (1, "#5f93b8")], 0, 0, 0.7, 1)
CLOAK = linear([(0, "#4f7fa6"), (0.5, "#345b80"), (1, "#1f3a58")], 0, 0, 0.5, 1)
CLOAK_BACK = linear([(0, "#2c4d6e"), (1, "#16293f")])
LEATHER = linear([(0, "#a86a43"), (0.45, "#8a5233"), (1, "#5a3220")], 0, 0, 0.8, 1)
DARK_LEATHER = linear([(0, "#7a4a32"), (1, "#42241a")])
CREAM = linear([(0, "#fffaf0"), (0.5, "#efe6d6"), (1, "#cbbda8")], 0, 0, 0.8, 1)
SKIN = linear([(0, "#ffe6d3"), (0.55, "#fbd3b8"), (1, "#eeb496")], 0.1, 0, 0.8, 1)
BRASS = linear([(0, "#fff0b8"), (0.35, "#e2b558"), (0.7, "#a9742c"), (1, "#6f4518")], 0, 0, 0.8, 1)
NAVY = "#1d3550"
UMBER = "#3a1a12"


def brass(path, width=2.4):
    return part(path, BRASS, [], width, colour="#4a2a12")


def circle(x, y, r):
    return "M%s %sA%s %s 0 1 0 %s %sA%s %s 0 1 0 %s %sZ" % (x - r, y, r, r, x + r, y, r, r, x - r, y)


def stitches(points, colour="#e8c08a", width=2.0, dash="7 6"):
    d = curve(points, False)
    return '<path d="%s" fill="none" stroke="#2a120c" stroke-width="%s" stroke-dasharray="%s" opacity=".7" transform="translate(1 1.500)"/><path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-dasharray="%s" stroke-linecap="round"/>' % (d, width, dash, d, colour, width, dash)


# --- The picture, back to front ---

def cloak_back():
    path = curve([(400, 450), (318, 500), (262, 640), (212, 860), (176, 1130), (150, 1400, 1), (850, 1400, 1), (824, 1130), (788, 860), (738, 640), (682, 500), (600, 450)])
    inside = []
    for x, bend in ((222, -26), (268, -20), (742, 24), (786, 30), (830, 26)):
        inside.append(soft(curve([(x, 640, 1), (x + bend * 0.6, 1000), (x + bend * 1.6, 1400, 1), (x + bend * 1.6 + 24, 1400, 1), (x + bend * 0.6 + 22, 1000)]), "#0a1626", 8, 0.75))
        inside.append(soft(curve([(x - 16, 700, 1), (x + bend * 0.6 - 18, 1000), (x + bend * 1.6 - 22, 1400, 1), (x + bend * 1.6 - 12, 1400, 1), (x + bend * 0.6 - 8, 1000)]), "#6f9cc4", 5, 0.5))
    inside.append(blob(500, 900, 230, 520, "#0a1424", 40, 0.75))
    return part(path, CLOAK_BACK, inside, 3.4, "weave", 0.5)


def back_hair():
    out = ""
    for i in range(8):
        k = i / 7
        for side in (-1, 1):
            tip = 955 - 70 * k + 34 * math.sin(i * 2.4 + side)
            points = [(500 + side * (40 + 24 * k), 150), (500 + side * (104 + 22 * k), 270), (500 + side * (126 + 52 * k), 430), (500 + side * (146 + 74 * k), 600), (500 + side * (140 + 96 * k), 780), (500 + side * (150 + 104 * k), tip)]
            guide = (wavy(points, 20 + 8 * k, 1.5, i * 0.55 + (0 if side < 0 else 2.6)), 58 - 8 * k, k)
            out = lock(guide[0], guide[1], -1, (0.36, 0.7), 46, 1.5, 0.8) + out
    # The dark hollow behind her neck.
    return out + soft(curve([(415, 230), (400, 420), (430, 520), (570, 520), (600, 420), (585, 230)]), "#4a2018", 18, 0.85)


def arm(side):
    """Upper arm down, forearm folded away behind her back."""
    f = (lambda p: p) if side < 0 else flip
    lit = side < 0
    # The forearm goes behind her waist, so it sits in shadow, with a laced cuff.
    fore = part(curve(f([(262, 790), (268, 838), (304, 868), (420, 910, 1), (430, 850, 1), (340, 800), (318, 770)])), SKY, [blob(500 + side * 110, 880, 120, 60, "#12283e", 18, 0.85)], 3, "weave", 0.35)
    fore += part(curve(f([(330, 806, 1), (424, 846, 1), (416, 914, 1), (312, 874, 1), (314, 836)])), LEATHER, [blob(500 + side * 100, 890, 90, 40, "#1c0c08", 18, 0.85), soft(curve(f([(330, 814), (424, 854)]), False), "#f0b98a", 3, 0.5, 4)], 2.6, "leather", 0.6)
    sleeve = curve(f([(372, 466), (322, 486), (288, 540), (270, 640), (256, 740), (250, 800), (264, 840), (296, 852), (332, 836), (346, 800), (348, 750), (350, 690), (362, 610)]))
    inside = [
        blob(*((352, 660, 26, 170) if lit else (648, 660, 34, 190)), NAVY, 18, 0.55 if lit else 0.5, 4 if lit else -4),
        blob(*((296, 640, 13, 130) if lit else (706, 640, 8, 120)), "#f2fbff", 8, 0.75 if lit else 0.35, 6 if lit else -6),
        soft(curve(f([(262, 850), (320, 846), (400, 868), (400, 900), (300, 890)])), NAVY, 12, 0.65),
    ]
    # Folds, bunched at the elbow and pulled at the shoulder.
    for pts, w in (([(256, 770), (296, 782), (342, 768)], 9), ([(256, 806), (300, 812), (352, 792)], 11), ([(266, 832), (300, 836), (340, 814)], 7),
                   ([(270, 700), (300, 724), (346, 726)], 7), ([(286, 548), (312, 578), (356, 590)], 8), ([(300, 516), (322, 548), (360, 560)], 6)):
        inside.append(soft(ribbon(f(pts), w * 2, lambda t: math.sin(math.pi * t)), NAVY, 3, 0.55))
        inside.append('<path d="%s" fill="#eef9ff" opacity="%s" filter="url(#b2)"/>' % (ribbon([(x, y - 9) for x, y in f(pts)], w, lambda t: math.sin(math.pi * t)), 0.7 if lit else 0.4))
        inside.append(line([(x, y + 2) for x, y in f(pts)], 2.6, "#274a68", 0.8))
    out = fore + part(sleeve, SKY, inside, 3.2, "weave", 0.35, 0 if lit else 0.5)
    return out


def legs():
    out = ""
    for side in (1, -1):
        f = (lambda p: p) if side < 0 else flip
        path = curve(f([(396, 900), (338, 950), (312, 1050), (314, 1180), (330, 1300), (344, 1400, 1), (488, 1400, 1), (494, 1240), (501, 1080, 1), (501, 900)]))
        c = 500 + side * 98
        inside = [blob(500 + side * 14, 1250, 34, 230, "#8d7660", 18, 0.75), blob(c - 40, 1240, 24, 190, "#ffffff", 18, 0.8, 2),
                  blob(c + 62 if side < 0 else c + 84, 1250, 26, 220, "#97826c", 18, 0.6), blob(500 + side * 80, 1105, 160, 62, "#54464a", 18, 0.8)]
        for y, l in ((1176, 0.9), (1330, 0.6)):
            pts = f([(330, y + 40), (390, y + 22), (450 * l + 440 * (1 - l), y - 4)])
            inside += [soft(ribbon(pts, 16, lambda t: math.sin(math.pi * t)), "#8d7660", 5, 0.5), line(pts, 1.8, "#8d7660", 0.55)]
        out += part(path, CREAM, inside, 3.2, "weave", 0.18, 0.4 if side > 0 else 0)
        seam = f([(328, 1000), (322, 1130), (334, 1270), (350, 1400)])
        out += stitches([(x + 12 * -side, y) for x, y in seam], "#b7a48c", 1.6, "6 6")
    return out


def skirt():
    """The tunic below the belt, split at the front, with a stitched hem."""
    out = ""
    for side in (1, -1):
        f = (lambda p: p) if side < 0 else flip
        path = curve(f([(396, 850, 1), (350, 920), (306, 1010), (286, 1108, 1), (322, 1130), (356, 1122), (394, 1146), (430, 1134), (470, 1150), (492, 1122, 1), (497, 1000), (502, 850, 1)]))
        inside = [blob(500 + side * 20, 1000, 40, 170, NAVY, 26, 0.45), soft(curve([(380, 850), (620, 850), (640, 910), (360, 910)]), "#12283e", 12, 0.75)]
        for top, low, w in (((408, 880), (326, 1130), 22), ((432, 880), (376, 1140), 26), ((458, 880), (430, 1150), 24), ((482, 890), (474, 1150), 16)):
            mid = ((top[0] + low[0]) / 2 - 8, (top[1] + low[1]) / 2)
            wide = lambda t: 0.15 + t
            inside.append(soft(ribbon(f([top, mid, low]), w, wide), NAVY, 5, 0.65 if side > 0 else 0.5))
            a, b, c = f([(top[0] - 9, top[1]), (mid[0] - 15, mid[1]), (low[0] - 24, low[1])]) if side < 0 else [(p[0] - 20 * k, p[1]) for p, k in zip(f([top, mid, low])[::-1], (0.4, 0.8, 1.2))]
            inside.append(soft(ribbon([a, b, c] if a[1] < c[1] else [c, b, a], w * 0.6, wide), "#eefaff", 3, 0.75 if side < 0 else 0.45))
            inside.append(line(f([top, mid, low]), 2.6, "#2c5474", 0.75))
        hem = f([(284, 1098), (322, 1118), (356, 1110), (394, 1133), (430, 1121), (470, 1137), (494, 1110)])
        inside += ['<path d="%s" fill="none" stroke="#f7efdf" stroke-width="13"/>' % curve(hem, False), '<path d="%s" fill="none" stroke="#c39a4c" stroke-width="2.400" transform="translate(0 -9)"/>' % curve(hem, False),
                   soft(curve(hem, False), NAVY, 3, 0.35, 5)]
        for x, y in sample(hem, 9)[1:-1]:  # little stitched lanterns
            inside.append('<path d="M%.1f %.1fl5 7l-5 9l-5 -9Z" fill="#e2b558" stroke="#7a5420" stroke-width="1"/>' % (x, y - 34))
        out += part(path, SKY, inside, 3.2, "weave", 0.35, 0.5 if side > 0 else 0)
    return out


TORSO = [(430, 440), (376, 462), (352, 520), (352, 600), (348, 668), (366, 736), (392, 800), (396, 862), (500, 880), (604, 862), (608, 800), (634, 736), (652, 668), (648, 600), (648, 520), (624, 462), (570, 440)]


def torso():
    shirt = part(curve(TORSO), SKY, [
        blob(500, 505, 90, 40, NAVY, 18, 0.5), blob(410, 520, 24, 50, "#f4fcff", 12, 0.8, 20), blob(606, 540, 30, 70, NAVY, 18, 0.5),
        line([(440, 520), (420, 560), (412, 600)], 3, "#2c5474", 0.6), line([(560, 520), (580, 560), (590, 600)], 3, "#2c5474", 0.6)], 3, "weave", 0.35)
    vest = [(410, 462, 1), (384, 470, 1), (378, 530), (362, 596), (350, 668), (368, 738), (394, 802), (390, 862, 1), (446, 884), (500, 912, 1), (554, 884), (610, 862, 1), (606, 802), (632, 738), (650, 668), (638, 596), (622, 530), (616, 470, 1), (590, 462, 1), (566, 540), (500, 596, 1), (434, 540)]
    inside = [
        # Rounded form, lit from the top left: soft lights, then the shadows that turn it.
        blob(424, 632, 46, 62, "#e9a672", 26, 0.75, 14), blob(556, 632, 40, 56, "#d08b5c", 26, 0.5, -12),
        soft(curve([(352, 690), (400, 724), (470, 720), (500, 700), (540, 722), (606, 724), (650, 680), (636, 760), (590, 780), (500, 770), (410, 780), (364, 760)]), UMBER, 18, 0.6),
        blob(500, 680, 13, 110, UMBER, 12, 0.6), blob(620, 740, 34, 170, UMBER, 18, 0.7, 6), blob(376, 800, 14, 70, UMBER, 12, 0.5),
        blob(440, 800, 20, 60, "#d8935f", 18, 0.6), soft(curve([(380, 850), (500, 900), (620, 850), (620, 930), (380, 930)]), UMBER, 12, 0.7),
    ]
    out = shirt + part(curve(vest), LEATHER, inside, 3.6, "leather", 0.75, 0.0)
    out += soft(curve([(560, 560), (640, 600), (640, 740), (604, 850), (570, 840), (590, 700)]), UMBER, 18, 0.4)
    # Panel seams, with a thin lit edge beside each.
    for pts in ([(394, 510), (404, 600), (414, 690), (432, 790), (436, 876)], [(606, 510), (596, 600), (586, 690), (568, 790), (564, 876)]):
        out += line(pts, 3, UMBER, 0.85) + line([(x - 3, y) for x, y in pts], 1.8, "#f0b98a", 0.6)
        out += stitches([(x + 9, y) for x, y in pts], "#e0b078", 1.7) + stitches([(x - 10, y) for x, y in pts], "#e0b078", 1.7)
    out += stitches([(390, 480), (386, 534), (371, 598), (360, 666), (377, 736), (402, 800), (399, 852)], "#e0b078", 1.7)
    out += stitches([(610, 480), (614, 534), (629, 598), (640, 666), (623, 736), (598, 800), (601, 852)], "#c08a56", 1.7)
    # Tooled vines on the side panels.
    for side in (-1, 1):
        f = (lambda x: x) if side < 0 else (lambda x: W - x)
        stem = [(392, 836), (404, 800), (392, 762), (404, 724)]
        out += line([(f(x), y) for x, y in stem], 3, "#48210f", 0.9) + line([(f(x) - 1.6, y - 1) for x, y in stem], 1.4, "#e2a878", 0.6)
        for x, y, t in ((404, 812, 40), (392, 786, -40), (398, 758, 40), (402, 738, -30)):
            out += '<g transform="translate(%s %s) rotate(%s)"><path d="M0 0q8 -9 17 0q-9 8 -17 0Z" fill="#6a371f" stroke="#3a180c" stroke-width="1.2"/><path d="M2 -1q7 -6 13 0" stroke="#e2a878" fill="none"/></g>' % (f(x), y, t if side < 0 else 180 - t)
    # The front opening: shirt underneath, eyelets and a crossed cord.
    out += part(curve([(484, 582, 1), (500, 596, 1), (516, 582, 1), (510, 720), (507, 890, 1), (493, 890, 1), (490, 720)]), SKY, [blob(500, 700, 5, 190, NAVY, 5, 0.6)], 2.4)
    rows = list(range(612, 868, 32))
    for y in rows:
        for a, b in (((476, y), (524, y + 26)), ((524, y), (476, y + 26))):
            mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 3)
            out += '<path d="%s" fill="none" stroke="#2a120c" stroke-width="7" opacity=".55" transform="translate(1.500 3)"/>' % curve([a, mid, b], False)
            out += '<path d="%s" fill="none" stroke="#7a664c" stroke-width="6"/><path d="%s" fill="none" stroke="#fbf1da" stroke-width="3.800"/><path d="%s" fill="none" stroke="#b39c78" stroke-width="3.800" stroke-dasharray="1.200 4"/>' % ((curve([a, mid, b], False),) * 3)
    for y in rows + [rows[-1] + 26]:
        for x in (474, 526):
            out += '<circle cx="%s" cy="%s" r="5.400" fill="%s" stroke="#4a2a12" stroke-width="1.400"/><circle cx="%s" cy="%s" r="2.200" fill="#2a120c"/>' % (x, y, BRASS, x, y)
    return out


def belt():
    path = curve([(386, 838, 1), (440, 858), (500, 866), (560, 858), (614, 838, 1), (622, 884, 1), (564, 906), (500, 914), (436, 906), (378, 884, 1)])
    out = part(path, DARK_LEATHER, [soft(curve([(384, 846), (440, 866), (500, 873), (560, 866)], False), "#e6a878", 3, 0.8, 5), soft(curve([(378, 890), (500, 916), (622, 890)], False), "#160805", 5, 0.8, 14), blob(596, 880, 40, 40, "#160805", 12, 0.6)], 3.2, "leather", 0.7)
    out += stitches([(390, 850), (440, 868), (500, 875), (560, 868), (610, 850)], "#d9a66c", 1.7) + stitches([(384, 876), (438, 896), (500, 904), (562, 896), (616, 876)], "#d9a66c", 1.7)
    for x, y in ((418, 876), (440, 882), (560, 882), (582, 876)):
        out += brass(circle(x, y, 5), 1.6)
    out += '<g transform="translate(500 889)"><path d="M-34 -30H34V30H-34Z" fill="#160805" filter="url(#b3)" opacity=".7" transform="translate(3 5)"/>' + brass("M-34 -22Q-34 -30 -26 -30H26Q34 -30 34 -22V22Q34 30 26 30H-26Q-34 30 -34 22ZM-22 -18V18H22V-18Z", 2.6).replace('fill="url', 'fill-rule="evenodd" fill="url').replace('fill="#4a2a12"', 'fill="none"') + brass("M-4 -22H4V20H-4Z", 1.6) + '<path d="M-28 -24H24" stroke="#fffbe0" stroke-width="3" stroke-linecap="round" opacity=".9"/></g>'
    return out


def pouch():
    bag = part(curve([(588, 926, 1), (662, 906, 1), (680, 984), (668, 1010), (616, 1022), (600, 1004)]), LEATHER, [blob(660, 980, 24, 60, UMBER, 12, 0.7), blob(612, 960, 10, 36, "#f0b98a", 8, 0.7)], 3, "leather", 0.7)
    flap = part(curve([(582, 920, 1), (664, 896, 1), (672, 940), (636, 968), (598, 958)]), DARK_LEATHER, [soft(curve([(588, 926), (660, 904)], False), "#f0b98a", 3, 0.8, 5)], 3, "leather", 0.6)
    return soft(curve([(590, 930), (670, 910), (690, 1010), (620, 1036)]), "#0c1c2e", 8, 0.6) + bag + flap + stitches([(592, 930), (606, 950), (636, 958), (662, 936), (660, 906)], "#e0b078", 1.7) + brass(circle(634, 952, 6.5), 1.8)


def lantern():
    """Her warden's lantern, hung from the belt on a short chain."""
    out = '<circle cx="352" cy="1032" r="200" fill="%s" style="mix-blend-mode:screen"/>' % radial([(0, "#ffd070", 0.6), (0.35, "#ff9a3c", 0.2), (1, "#ff7a20", 0)])
    out += part(curve([(392, 868, 1), (414, 874, 1), (404, 918, 1), (384, 912, 1)]), DARK_LEATHER, [], 2.4, "leather")
    for i, (x, y) in enumerate(((388, 922), (380, 936), (372, 950))):
        out += '<ellipse cx="%s" cy="%s" rx="%s" ry="8" fill="none" stroke="#4a2a12" stroke-width="5" transform="rotate(30 %s %s)"/><ellipse cx="%s" cy="%s" rx="%s" ry="8" fill="none" stroke="#e8bf66" stroke-width="2.600" transform="rotate(30 %s %s)"/>' % ((x, y, 5 if i % 2 else 3, x, y) * 2)
    out += '<g transform="translate(356 1040) rotate(5)"><path d="M-46 -40H46V62H-46Z" fill="#0c1424" filter="url(#b8)" opacity=".6" transform="translate(8 10)"/>'
    out += '<path d="M-22 -58C-22 -92 22 -92 22 -58" fill="none" stroke="#4a2a12" stroke-width="8"/><path d="M-22 -58C-22 -92 22 -92 22 -58" fill="none" stroke="#e8bf66" stroke-width="4.400"/>'
    glass = curve([(-31, -34, 1), (31, -34, 1), (36, 42, 1), (-36, 42, 1)])
    out += part(glass, radial([(0, "#fffbe2"), (0.45, "#ffd777"), (1, "#e8892c")], 0.5, 0.6, 0.65), ['<path d="M0 -20C18 4 22 18 0 36C-22 18 -18 4 0 -20Z" fill="#fff" filter="url(#b3)"/><path d="M0 -14C12 6 14 18 0 32C-14 18 -12 6 0 -14Z" fill="#fffbe6"/><path d="M-24 -26L-28 34" stroke="#fff" stroke-width="5" opacity=".7" filter="url(#b1)"/>'], 2.4, colour="#4a2a12")
    for x in (-33, -1.5, 30):
        out += '<path d="M%s -34L%s 42" stroke="#4a2a12" stroke-width="6"/><path d="M%s -34L%s 42" stroke="#d9a748" stroke-width="3"/>' % ((x, x * 1.14) * 2)
    out += brass(curve([(0, -72, 1), (20, -58), (44, -38, 1), (-44, -38, 1), (-20, -58)])) + brass("M-42 -40H42V-32H-42Z", 2) + brass("M-44 42H44V52H-44Z", 2) + brass("M-34 52H34L28 60H-28Z", 2)
    out += '<path d="M-24 -52Q-12 -64 -2 -66" stroke="#fffbe0" stroke-width="3" fill="none" stroke-linecap="round" opacity=".9"/></g>'
    return out


def mantle():
    """The cloak where it wraps her shoulders, joined by a clasp and chain."""
    out = ""
    for side in (1, -1):
        f = (lambda p: p) if side < 0 else flip
        path = curve(f([(446, 428, 1), (392, 440), (334, 468), (290, 516), (262, 590), (250, 650, 1), (284, 640), (304, 610), (322, 566), (352, 530), (400, 506), (440, 498, 1), (452, 470)]))
        lit = side < 0
        inside = [blob(*((330, 500, 60, 12) if lit else (650, 498, 34, 8)), "#a9d0ee", 8, 0.85 if lit else 0.6, -38 if lit else 32),
                  soft(curve(f([(250, 656), (300, 616), (330, 566), (400, 512), (440, 502), (440, 540), (330, 620), (260, 690)])), "#0a1828", 12, 0.8)]
        for pts in ([(440, 452), (380, 476), (322, 530), (286, 630)], [(430, 472), (384, 494), (338, 540), (300, 612)], [(420, 442), (350, 474), (300, 530), (266, 620)]):
            inside.append(soft(ribbon(f(pts), 14, lambda t: math.sin(math.pi * t) ** 0.6), "#0f2238", 5, 0.8))
            inside.append(soft(ribbon([(x - 5, y - 8) for x, y in f(pts)], 7, lambda t: math.sin(math.pi * t)), "#9cc8ea", 2, 0.65 if lit else 0.4))
        inside.append('<path d="%s" fill="none" stroke="#e9d9ae" stroke-width="7"/><path d="%s" fill="none" stroke="#a9742c" stroke-width="1.600" stroke-dasharray="5 5"/>' % ((curve(f([(250, 646), (284, 634), (300, 606), (318, 562), (350, 525), (398, 501), (440, 493)]), False),) * 2))
        out += soft(curve(f([(252, 660), (300, 640), (330, 580), (400, 520), (440, 510), (430, 560), (350, 620), (300, 680)])), "#0a1828", 12, 0.5)
        out += part(path, CLOAK, inside, 3.4, "weave", 0.5, 0 if lit else 0.6)
    chain = [(424, 500), (460, 524), (500, 532), (540, 524), (576, 500)]
    out += soft(curve([(x, y + 8) for x, y in chain], False), "#10131f", 3, 0.6, 5)
    for i, (x, y) in enumerate(sample(chain, 20)):
        out += '<ellipse cx="%.1f" cy="%.1f" rx="5.600" ry="%s" fill="none" stroke="#5a3614" stroke-width="3.600"/><ellipse cx="%.1f" cy="%.1f" rx="5.600" ry="%s" fill="none" stroke="#f0ca74" stroke-width="1.900"/>' % ((x, y, 4 if i % 2 else 2) * 2)
    for x in (422, 578):
        out += brass(circle(x, 498, 15), 2.6) + '<circle cx="%s" cy="498" r="8" fill="%s" stroke="#4a2a12" stroke-width="1.600"/><circle cx="%s" cy="495" r="2.600" fill="#fff"/>' % (x, radial([(0, "#d9f4ff"), (0.6, "#5cacdc"), (1, "#1f5688")], 0.4, 0.35, 0.7), x - 3)
    return out


def neck():
    path = curve([(458, 350, 1), (460, 410), (440, 446), (410, 470, 1), (500, 520, 1), (590, 470, 1), (560, 446), (540, 410), (542, 350, 1)])
    out = part(path, SKIN, [
        soft(curve([(440, 350), (470, 396), (506, 414), (548, 384), (570, 340), (580, 440), (540, 450), (500, 436), (468, 428)]), "#b05c48", 8, 0.8),
        blob(550, 420, 18, 60, "#b05c48", 12, 0.6), line([(474, 420), (484, 450), (494, 474)], 3, "#c47a62", 0.6), line([(534, 420), (520, 450), (508, 474)], 3, "#b0654e", 0.6)], 2.6)
    # A soft stand collar with a cream edge and a small blue ribbon.
    for side in (1, -1):
        f = (lambda p: p) if side < 0 else flip
        path = curve(f([(446, 424, 1), (432, 452), (424, 486), (452, 520), (500, 540, 1), (500, 496, 1), (468, 466), (456, 438)]))
        out += part(path, CREAM, [blob(*((486, 510, 24, 24) if side < 0 else (532, 500, 36, 40)), "#8d7660", 12, 0.6), blob(438, 474, 8, 26, "#fff", 5, 0.9)], 2.8, "weave", 0.15)
        out += line([(x + side * -7, y + 4) for x, y in f([(454, 440), (466, 468), (498, 498)])], 2.6, "#7fb0d2", 0.9)
    return out


def ribbon_tie():
    out = ""
    for side in (-1, 1):
        f = (lambda p: p) if side < 0 else flip
        out += part(curve(f([(500, 520), (488, 556), (474, 590, 1), (490, 588), (500, 594, 1), (504, 560)])), SKY, [blob(500, 540, 9, 40, NAVY, 5, 0.6)], 2.2)
        out += part(curve(f([(500, 516), (470, 498), (448, 504), (452, 530), (476, 532)])), SKY, [blob(500 + side * 14, 518, 11, 12, NAVY, 5, 0.75), blob(500 + side * 40 - 4, 508, 9, 5, "#f4fcff", 3, 0.9)], 2.4)
    return out + brass(circle(500, 520, 10), 2.2) + '<circle cx="497" cy="516" r="2.600" fill="#fffbe0"/>'


def eye(side):
    """side -1: the eye on the left of the picture."""
    cx, cy = 500 + side * 44, 268

    def p(points):  # drawn for the left eye, outer corner to the left
        return [(cx + side * -1 * x, cy + y) + tuple(rest) for x, y, *rest in points]
    white = curve(p([(-28, -2, 1), (-18, -12), (-3, -15.5), (13, -11), (24, 6, 1), (12, 12), (-5, 13.5), (-19, 8)]))
    i = new_id()
    defs.append('<clipPath id="%s"><path d="%s"/></clipPath>' % (i, white))
    ix, iy = cx + 1, cy - 1.5
    out = blob(cx - 2, cy - 17, 30, 9, "#b8706e", 5, 0.55) + blob(cx, cy + 18, 22, 4, "#e09a86", 3, 0.45)
    out += '<path d="%s" fill="#fdf3ee"/><g clip-path="url(#%s)">' % (white, i)
    out += '<circle cx="%s" cy="%s" r="15.600" fill="#17335e"/><circle cx="%s" cy="%s" r="14.200" fill="%s"/>' % (ix, iy, ix, iy, linear([(0, "#163c70"), (0.45, "#3a86cc"), (0.8, "#7fcdf5"), (1, "#c4efff")]))
    for k in range(22):  # fine lines in the iris
        a = math.tau * k / 22
        out += '<path d="M%.1f %.1fL%.1f %.1f" stroke="%s" stroke-width=".8" opacity=".4"/>' % (ix + 7 * math.cos(a), iy + 7 * math.sin(a), ix + 13 * math.cos(a), iy + 13 * math.sin(a), "#d9f6ff" if k % 2 else "#17406f")
    out += '<circle cx="%s" cy="%s" r="6.200" fill="#0b1730"/>' % (ix, iy)
    out += '<ellipse cx="%s" cy="%s" rx="8" ry="3.600" fill="#c9f4ff" opacity=".6" filter="url(#b1)"/>' % (ix + 1, iy + 9)
    out += soft(curve(p([(-30, -10), (-10, -22), (14, -18), (28, 4), (12, -4), (-6, -8)])), "#3a2440", 3, 0.7)
    out += '<circle cx="%s" cy="%s" r="4.200" fill="#fff"/><circle cx="%s" cy="%s" r="2" fill="#fff" opacity=".85"/></g>' % (ix - 5, iy - 5, ix + 5.5, iy + 5)
    ink = "#2a121a"
    # Upper lashes: one tapering wing with a few soft points; a finer lower line.
    out += '<path d="%s" fill="%s"/>' % (curve(p([(25, 6, 1), (14, -12.5), (-3, -19), (-19, -16), (-30, -8), (-43, -14, 1), (-36, -4), (-28, 0, 1), (-18, -10), (-3, -13.5), (12, -9)])), ink)
    for x, y, dx, dy in ((-26, -11, -11, -8), (-20, -15, -8, -8), (-12, -17.500, -5, -7)):
        out += '<path d="%s" fill="%s"/>' % (ribbon(p([(x, y), (x + dx * 0.5, y + dy * 0.7), (x + dx, y + dy)]), 4.4, lambda t: 1 - t), ink)
    out += line(p([(-28, 0), (-16, 10), (2, 14), (22, 8)]), 1.7, "#9a5450", 0.85)
    out += line(p([(-30, -19), (-8, -27), (16, -20)]), 2.2, "#b06a5c", 0.75)
    out += '<circle cx="%s" cy="%s" r="2" fill="#f0a798"/>' % p([(22, 6)])[0][:2]
    # Eyebrow: a soft shape, then hairs.
    brow = p([(22, -39), (4, -46), (-16, -46), (-38, -34)])
    out += '<path d="%s" fill="#a8683f" opacity=".9" filter="url(#b1)"/>' % ribbon(brow, 9, lambda t: (0.55 + t * 0.9 if t < 0.5 else 2 * (1 - t)) ** 0.8)
    for k in range(20):
        a = sample(brow, 20)[k]
        out += '<path d="%s" fill="#7d4527" opacity=".6"/>' % ribbon([(a[0], a[1] + 3 - 0.15 * k), (a[0] + side * 9, a[1] - 2 + 0.25 * k)], 1.6, lambda q: 1 - q * 0.8)
    return out


def face():
    outline = [(500, 118), (440, 134), (408, 190), (405, 256), (413, 306), (434, 346), (468, 374), (500, 384), (532, 374), (566, 346), (587, 306), (595, 256), (592, 190), (560, 134)]
    inside = [
        # Turning the form: shade on the far side and under the cheeks, light on the brow, nose and chin.
        soft(curve([(596, 180), (570, 250), (566, 310), (540, 360), (500, 392), (560, 392), (612, 320), (612, 180)]), "#d07f68", 12, 0.65),
        soft(curve([(404, 280), (420, 320), (456, 364), (500, 390), (440, 384), (396, 320)]), "#dd9078", 8, 0.45),
        blob(478, 210, 44, 26, "#fff6ec", 18, 0.8), blob(452, 312, 20, 12, "#fff3e8", 8, 0.6), blob(496, 372, 15, 7, "#fff3e8", 5, 0.65),
        blob(441, 308, 27, 13, "#f0806f", 12, 0.6, -10), blob(560, 306, 25, 13, "#e8705f", 12, 0.6, 10),
        # The shadow her hair throws on her forehead and temples.
        soft(curve([(396, 120), (604, 120), (604, 300), (586, 250), (572, 196), (536, 168), (500, 176), (450, 186), (424, 220), (416, 290), (396, 300)]), "#b5644c", 8, 0.65),
    ]
    out = part(curve(outline), SKIN, inside, 2.6)
    out += eye(-1) + eye(1)
    # Nose: mostly light and shadow.
    out += soft(curve([(508, 270), (514, 306), (512, 326), (500, 330), (506, 306)]), "#c9715c", 3, 0.5) + blob(497, 296, 3.4, 24, "#fffaf2", 3, 0.9) + blob(497, 319, 4.6, 3.6, "#fff", 2, 0.95)
    out += line([(487, 327), (491, 331), (496, 329)], 2.6, "#a8523f", 0.85) + line([(503, 330), (509, 332), (514, 326)], 2.8, "#94442f", 0.9) + blob(500, 335, 11, 3, "#c9715c", 2, 0.45)
    # Mouth: a warm open smile, fuller lower lip with a shine.
    out += '<path d="%s" fill="#7a2a32"/>' % curve([(469, 341, 1), (485, 345), (500, 346.5), (515, 345), (531, 340, 1), (519, 356), (500, 361), (481, 356)])
    out += '<path d="%s" fill="#fffaf4"/>' % curve([(471, 342, 1), (485, 346), (500, 347.5), (515, 346), (529, 341, 1), (518, 352), (500, 356), (482, 352)])
    out += soft(curve([(471, 341), (500, 346), (529, 340), (515, 347), (500, 349), (485, 347)]), "#b58a86", 1, 0.5)
    out += '<path d="%s" fill="%s"/>' % (curve([(466, 339.5, 1), (482, 339), (494, 336.5), (500, 338.5), (506, 336.5), (518, 338.5), (534, 338.5, 1), (516, 344.5), (500, 347), (484, 345)]), linear([(0, "#e2898a"), (1, "#c65d66")]))
    out += '<path d="%s" fill="%s"/>' % (curve([(471, 343, 1), (483, 354), (500, 358.5), (517, 354), (529, 342, 1), (521, 361), (500, 368.5), (479, 361)]), linear([(0, "#d46d74"), (0.5, "#ee9a9b"), (1, "#d0686e")]))
    out += blob(495, 362, 9, 1.8, "#fff", 1, 0.8) + blob(500, 373, 14, 3, "#b5604c", 3, 0.45)
    out += line([(465, 339), (484, 345), (500, 347), (516, 345), (535, 338)], 1.8, "#8a3038", 0.85)
    out += blob(462, 338, 2.5, 4, "#c9715c", 2, 0.4) + blob(538, 337, 2.5, 4, "#c9715c", 2, 0.4)
    for x, y, r in ((452, 298, 1.5), (462, 304, 1.3), (443, 303, 1.2), (471, 299, 1.1), (531, 299, 1.2), (540, 304, 1.4), (550, 298, 1.3), (558, 304, 1.1)):
        out += '<circle cx="%s" cy="%s" r="%s" fill="#c9785c" opacity=".55"/>' % (x, y, r)
    return out


def front_hair():
    """Side-parted, falling in long waves in front of her shoulders."""
    out = ""
    part_at = (524, 92)
    cap = curve([(524, 86), (470, 88), (420, 122), (392, 180), (384, 250), (398, 300), (412, 230), (440, 176), (500, 146), (524, 128, 1), (556, 150), (584, 196), (598, 250), (606, 300), (618, 240), (610, 176), (584, 122)])
    out += soft(cap, "#4a2018", 8, 0.35) + part(cap, linear([(0, HAIR[4]), (0.5, HAIR[2]), (1, HAIR[1])]), [], 2.8, colour="#6b3524")
    left = [
        ([part_at, (440, 118), (388, 214), (376, 350), (346, 470), (352, 600), (318, 720), (338, 850)], 58, (0.16, 0.62)),
        ([part_at, (450, 122), (400, 208), (392, 330), (372, 450), (384, 580), (352, 700), (376, 800)], 50, (0.15, 0.6)),
        ([part_at, (462, 124), (414, 192), (402, 290), (398, 390), (374, 500), (392, 620), (372, 724)], 44, (0.14, 0.66)),
        ([part_at, (476, 122), (430, 172), (406, 246), (408, 326), (392, 404), (408, 480)], 34, (0.17,)),
        ([part_at, (492, 118), (452, 154), (420, 206), (404, 270), (412, 330)], 28, (0.22,)),
    ]
    right = [
        ([part_at, (590, 122), (622, 220), (626, 350), (656, 470), (646, 600), (682, 716), (660, 840)], 56, (0.15, 0.6)),
        ([part_at, (582, 122), (610, 210), (610, 330), (632, 450), (618, 580), (650, 690), (628, 790)], 48, (0.15, 0.58)),
        ([part_at, (572, 124), (600, 200), (600, 300), (606, 400), (630, 500), (612, 610), (632, 700)], 38, (0.16,)),
        ([part_at, (558, 122), (586, 176), (597, 246), (594, 316), (610, 390), (598, 460)], 28, (0.2,)),
    ]
    for n, (points, width, bands) in enumerate(left + right):
        out += lock(wavy(points, 15 if len(points) > 6 else 5, 1.7, 0.7 * n), width, 0, bands, None, 1.9)
    # A fringe swept across her forehead.
    for points, width in (([(530, 96), (520, 150), (476, 192), (426, 226), (402, 282)], 40), ([(528, 94), (504, 138), (452, 176), (414, 220), (398, 290)], 36), ([(532, 96), (546, 146), (578, 188), (598, 250), (602, 310)], 30)):
        out += lock(points, width, 0, (0.3,), None, 1.7, 0.7)
    # Shorter locks over the crown, so it reads as layers.
    for points, width in (([(526, 90), (470, 92), (420, 130), (396, 200), (390, 262)], 34), ([(522, 92), (484, 100), (438, 134), (412, 190), (402, 240)], 26), ([(524, 90), (566, 100), (600, 146), (614, 210), (618, 270)], 30)):
        out += lock(points, width, 1, (0.4,), None, 1.8, 0.5)
    # Loose strands.
    for points in ([(430, 170), (404, 260), (420, 350), (404, 430)], [(388, 240), (356, 360), (366, 470), (330, 560)], [(616, 230), (640, 350), (628, 450), (664, 550)],
                   [(590, 180), (606, 270), (588, 350), (604, 420)], [(348, 640), (316, 760), (330, 880), (304, 940)], [(660, 640), (694, 760), (676, 860), (704, 930)], [(500, 86), (452, 78), (400, 112), (376, 176)], [(552, 84), (598, 96), (630, 150), (640, 210)]):
        out += wisp(points, 3.4, random.choice((3, 4, 5)))
    return out


def plait():
    """One thin plait on the right, with a brass ring."""
    path = sample([(596, 214), (616, 290), (612, 370), (630, 450), (626, 520)], 17)
    out = ""
    for i, (x, y) in enumerate(path[:-1]):
        way = 1 if i % 2 else -1
        size = 1 - i * 0.02
        shape = curve([(x - 9 * way * size, y - 12, 1), (x + 9 * way * size, y - 6), (x + 10 * way * size, y + 9), (x - 3 * way, y + 18, 1), (x - 9 * way * size, y + 4)])
        out += part(shape, linear([(0, HAIR[5]), (0.6, HAIR[3]), (1, HAIR[1])]), [line([(x - 5 * way, y - 7), (x + 4 * way, y), (x, y + 13)], 2, HAIR[1], 0.8), line([(x - 1 * way, y - 7), (x + 7 * way, y + 1)], 2, HAIR[6], 0.9)], 2, colour="#6b3524")
    x, y = path[-1]
    out += lock([(x, y), (x + 4, y + 26), (x - 2, y + 56)], 17, 1, (0.4,), 10, 1.8)
    return out + brass("M%s %sh20v12h-20Z" % (x - 10, y - 5), 2)


def build():
    tilt = '<g transform="rotate(5 500 400)">%s</g>'
    art = tilt % "" + cloak_back() + back_hair() + arm(1) + arm(-1) + legs() + skirt() + torso() + belt() + pouch() + lantern() + neck() + mantle() + ribbon_tie()
    art += soft(curve([(420, 330), (470, 392), (540, 392), (590, 330), (600, 440), (400, 440)]), "#3a1a22", 18, 0.25)
    art += tilt % (face() + front_hair() + plait())
    # Warm light from the lantern, over everything near it.
    art += '<circle cx="352" cy="1036" r="230" fill="%s" style="mix-blend-mode:soft-light"/>' % radial([(0, "#ffd890", 0.5), (0.5, "#ffae54", 0.18), (1, "#ff8a30", 0)])
    svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" width="%d" height="%d"><defs>%s</defs><g stroke-linejoin="round" stroke-linecap="round">%s</g></svg>' % (W, H, W, H, "".join(defs), art)
    with open(os.path.join(HERE, "rpg", "hero_painted.svg"), "w") as f:
        f.write(svg)
    print("hero_painted.svg", len(svg) // 1024, "KB")


if __name__ == "__main__":
    build()
