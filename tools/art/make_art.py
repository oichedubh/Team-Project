"""Steve's art generator for Gatewarden.

Draws every sprite with code (Pillow) in a flat storybook-cartoon style:
simple shapes, bold dark outlines, warm medieval-fantasy colours. Each image
is drawn 4x bigger and shrunk down, which gives smooth (anti-aliased) edges.

Run from the repository root:
    python3 tools/art/make_art.py
Output goes to game/assets/images/. Nothing is copied from anywhere: every
shape is described in this file.
"""
import math
import os
import random

from PIL import Image, ImageDraw

OUT_DIR = os.path.join("game", "assets", "images")
S = 4  # supersampling factor

# ---------------------------------------------------------------- palette
OUTLINE = "#2B2340"
WHITE = "#FFFFFF"
SHADOW = (43, 35, 64, 60)

STEEL = "#B9C3CF"
STEEL_DARK = "#7F8A99"
STEEL_LIGHT = "#E4EAF1"
ROYAL = "#2F5BC9"
ROYAL_DARK = "#203F94"
FOREST = "#3E8E4A"
FOREST_DARK = "#2B6635"
LEATHER = "#8A5A3B"
LEATHER_DARK = "#64402A"
PURPLE = "#7A4CC2"
PURPLE_DARK = "#56338F"
GOLD = "#FFC93C"
GOLD_DARK = "#D99A1E"
GOLD_LIGHT = "#FFE79A"
FIRE = "#FF8A3D"
FIRE_LIGHT = "#FFD15C"
RED = "#D9483B"
WOOD = "#A56B3F"
WOOD_DARK = "#7A4A2A"
WOOD_LIGHT = "#C8895A"
PARCHMENT = "#F7E9C8"
PARCHMENT_DARK = "#E3CB98"
STONE = "#A3A19A"
STONE_DARK = "#75736D"
STONE_LIGHT = "#C9C6BD"
MOSS = "#6E9E3C"

SKIN = {"knight": "#8D5A3B", "ranger": "#F2C19E", "alchemist": "#C68A5E"}
HAIR = {"knight": "#2B1D14", "ranger": "#C9792E", "alchemist": "#3B2A20"}


# ---------------------------------------------------------------- helpers
class Pen:
    """Wraps ImageDraw so coordinates are given in final-size pixels.

    Drawing coordinates can be scaled with k (used to draw bosses at 1.5x
    with the same code) and mirrored with flip.
    """

    def __init__(self, w, h, k=1.0):
        self.img = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)
        self.w, self.h = w, h
        self.k = k

    def p(self, x, y):
        return (x * self.k * S, y * self.k * S)

    def box(self, b):
        x0, y0 = self.p(b[0], b[1])
        x1, y1 = self.p(b[2], b[3])
        return [min(x0, x1), min(y0, y1), max(x0, x1), max(y0, y1)]

    def lw(self, w):
        return max(1, int(round(w * self.k * S)))

    def ellipse(self, b, fill, ow=3, outline=OUTLINE):
        self.d.ellipse(self.box(b), fill=fill, outline=outline if ow else None,
                       width=self.lw(ow) if ow else 0)

    def circle(self, cx, cy, r, fill, ow=3, outline=OUTLINE):
        self.ellipse((cx - r, cy - r, cx + r, cy + r), fill, ow, outline)

    def rrect(self, b, r, fill, ow=3, outline=OUTLINE):
        bb = self.box(b)
        rr = min(r * self.k * S, (bb[2] - bb[0]) / 2, (bb[3] - bb[1]) / 2)
        self.d.rounded_rectangle(bb, radius=rr, fill=fill,
                                 outline=outline if ow else None,
                                 width=self.lw(ow) if ow else 0)

    def poly(self, pts, fill, ow=3, outline=OUTLINE):
        q = [self.p(*pt) for pt in pts]
        if fill:
            self.d.polygon(q, fill=fill)
        if ow:
            self.d.line(q + [q[0], q[1]], fill=outline, width=self.lw(ow), joint="curve")

    def line(self, pts, fill=OUTLINE, w=3):
        q = [self.p(*pt) for pt in pts]
        self.d.line(q, fill=fill, width=self.lw(w), joint="curve")
        r = w * self.k * S / 2
        for x, y in (q[0], q[-1]):
            self.d.ellipse([x - r, y - r, x + r, y + r], fill=fill)

    def limb(self, pts, colour, w=10, ow=3):
        """A thick rounded limb with an outline."""
        self.line(pts, OUTLINE, w + 2 * ow)
        self.line(pts, colour, w)

    def arc(self, b, a0, a1, fill=OUTLINE, w=3):
        self.d.arc(self.box(b), a0, a1, fill=fill, width=self.lw(w))

    def chord(self, b, a0, a1, fill, ow=3):
        self.d.chord(self.box(b), a0, a1, fill=fill, outline=OUTLINE, width=self.lw(ow))

    def done(self):
        return self.img.resize((self.w, self.h), Image.LANCZOS)


def save(img, name):
    path = os.path.join(OUT_DIR, name)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)
    print(f"{path}  {img.size[0]}x{img.size[1]}")


def sheet(frames):
    w, h = frames[0].size
    out = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.paste(f, (i * w, 0))
    return out


def tint_white(img, amount):
    """Flash an image towards white (used for 'hurt' frames)."""
    a = img.split()[3]
    white = Image.new("RGBA", img.size, (255, 255, 255, 255))
    mixed = Image.blend(img, white, amount)
    mixed.putalpha(a)
    return mixed


def star(cx, cy, r_out, r_in, points=5, rot=-90):
    pts = []
    for i in range(points * 2):
        r = r_out if i % 2 == 0 else r_in
        a = math.radians(rot + i * 180 / points)
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def rot_pts(pts, cx, cy, deg):
    a = math.radians(deg)
    ca, sa = math.cos(a), math.sin(a)
    return [(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in pts]


def crown(pen, cx, top, w, colour=GOLD, gem=RED):
    """A simple storybook crown sitting with its base at y = top + 16."""
    pts = [(cx - w, top + 16), (cx - w, top), (cx - w / 2, top + 8), (cx, top - 4),
           (cx + w / 2, top + 8), (cx + w, top), (cx + w, top + 16)]
    pen.poly(pts, colour, ow=2.5)
    pen.circle(cx, top + 10, 3, gem, ow=1.5)
    for x in (cx - w, cx, cx + w):
        pen.circle(x, top - (4 if x == cx else 0), 2.5, GOLD_LIGHT, ow=1.5)


def sword(pen, hx, hy, deg, length=58, blade=STEEL):
    """A sword held at (hx, hy) pointing at angle deg (0 = right, -90 = up)."""
    blade_pts = [(4, -4), (length - 8, -4), (length, 0), (length - 8, 4), (4, 4)]
    pen.poly(rot_pts(blade_pts, hx, hy, deg), blade, ow=2.5)
    pen.line(rot_pts([(10, 0), (length - 10, 0)], hx, hy, deg), STEEL_DARK, 1.5)
    guard = [(4, -11), (8, -11), (8, 11), (4, 11)]
    pen.poly(rot_pts(guard, hx, hy, deg), GOLD, ow=2.5)
    pen.line(rot_pts([(-10, 0), (2, 0)], hx, hy, deg), LEATHER_DARK, 5)
    px, py = rot_pts([(-12, 0)], hx, hy, deg)[0]
    pen.circle(px, py, 4, GOLD, ow=2)


def flask(pen, x, y, liquid=FIRE, r=9):
    """A round-bottomed glass flask, centred on its bulb."""
    pen.rrect((x - 3.5, y - r - 9, x + 3.5, y - r + 3), 1.5, "#DDF3FF", ow=2)
    pen.circle(x, y, r, "#DDF3FF", ow=2.5)
    pen.chord((x - r + 2, y - r + 2, x + r - 2, y + r - 2), 0, 180, liquid, ow=0)
    pen.rrect((x - 4.5, y - r - 12, x + 4.5, y - r - 8), 1, LEATHER, ow=2)
    pen.circle(x - r / 3, y - r / 3, r / 5, WHITE, ow=0)


def puff(pen, cx, cy, s, colour="#ECE8F2", sparkle=True):
    """A cartoon smoke cloud of scale s."""
    for dx, dy, r in ((-22, 6, 16), (0, -10, 20), (22, 4, 17), (-10, 16, 14), (12, 16, 15), (0, 4, 18)):
        pen.circle(cx + dx * s, cy + dy * s, r * s, colour, ow=3)
    for dx, dy, r in ((-22, 6, 16), (0, -10, 20), (22, 4, 17), (-10, 16, 14), (12, 16, 15), (0, 4, 18)):
        pen.circle(cx + dx * s, cy + dy * s, max(r * s - 3, 1), colour, ow=0)
    if sparkle:
        for sx, sy in ((-34, -20), (30, -24), (36, 22)):
            pen.poly(star(cx + sx * s, cy + sy * s, 6 * s, 2.5 * s, 4), GOLD_LIGHT, ow=2)


# ---------------------------------------------------------------- heroes
HERO_SIZE = 192


def draw_hero(cls, pose, frame):
    """pose: idle | attack | hurt; frame: 0 or 1. The hero faces right."""
    pen = Pen(HERO_SIZE, HERO_SIZE)
    skin, hair = SKIN[cls], HAIR[cls]
    bob = (0, 3)[frame] if pose == "idle" else 0
    lean = {"idle": 0, "attack": (-4, 6)[frame], "hurt": (-10, -7)[frame]}[pose]
    cx = 80 + lean
    ground = 178
    wd = {"knight": 25, "ranger": 21, "alchemist": 23}[cls]
    body_top, body_bot = 94 + bob, 146
    shoulder_y = body_top + 10
    hx_, hy_ = cx + 2, 66 + bob + (2 if pose == "hurt" else 0)

    pen.ellipse((cx - 36, 170, cx + 40, 184), SHADOW, ow=0)

    # ---- things behind the body
    if cls == "knight":
        flap = {"idle": (0, 5)[frame], "attack": (4, 12)[frame], "hurt": 10}[pose]
        cape = [(cx - wd + 4, body_top + 2), (cx + wd - 10, body_top + 2), (cx - 4, body_bot + 8),
                (cx - wd - 18 - flap, ground - 8 - flap // 2), (cx - wd - 26 - flap, ground - 28 - flap)]
        pen.poly(cape, ROYAL)
        pen.poly([(cx - wd + 2, body_top + 8), (cx - wd - 20 - flap, ground - 26 - flap),
                  (cx - wd - 14 - flap, ground - 12 - flap // 2)], ROYAL_DARK, ow=0)
    if cls == "ranger":
        # quiver on the back with fletchings
        q = rot_pts([(-7, -30), (7, -30), (7, 22), (-7, 22)], cx - wd + 2, body_top + 22, -20)
        for i, (fx, fy) in enumerate(rot_pts([(-4, -36), (0, -40), (4, -36)], cx - wd + 2, body_top + 22, -20)):
            pen.poly([(fx - 3, fy + 6), (fx, fy - 4), (fx + 3, fy + 6)], (RED, WHITE, RED)[i], ow=1.5)
        pen.poly(q, LEATHER)
        # short hooded cloak behind
        flap = (0, 4)[frame] if pose == "idle" else 8
        pen.poly([(cx - wd + 2, body_top), (cx + wd - 8, body_top), (cx - 6, body_bot - 4),
                  (cx - wd - 14 - flap, body_bot + 6), (cx - wd - 16 - flap, body_top + 30)], FOREST_DARK)

    # ---- back arm
    if cls == "knight":
        back_hand = (cx - wd - 2, shoulder_y + 22) if pose != "hurt" else (cx - wd - 8, shoulder_y + 6)
    elif cls == "ranger":
        if pose == "attack":
            back_hand = [(cx - 2, shoulder_y + 2), (cx + 6, shoulder_y - 6)][frame]
        elif pose == "hurt":
            back_hand = (cx - wd - 14, shoulder_y - 10)
        else:
            back_hand = (cx - wd - 4, shoulder_y + 28)
    else:
        back_hand = (cx - wd - 6, shoulder_y + 28) if pose != "hurt" else (cx - wd - 14, shoulder_y - 10)
    arm_col = {"knight": STEEL_DARK, "ranger": FOREST_DARK, "alchemist": PURPLE_DARK}[cls]
    pen.limb([(cx - wd + 8, shoulder_y), back_hand], arm_col, w=12)
    pen.circle(back_hand[0], back_hand[1], 7.5, skin if cls != "knight" else STEEL)

    # ---- legs (the alchemist's robe hides them)
    stride = 6 if (pose == "attack" and frame == 1) else 0
    if cls != "alchemist":
        leg_col = STEEL if cls == "knight" else LEATHER_DARK
        boot = STEEL_DARK if cls == "knight" else LEATHER
        for lx, off in ((cx - 10, -stride), (cx + 10, stride)):
            pen.limb([(lx, body_bot - 6), (lx + off, ground - 8)], leg_col, w=14)
            pen.rrect((lx + off - 10, ground - 14, lx + off + 12, ground), 5, boot)
    else:
        for lx in (cx - 12, cx + 12):
            pen.rrect((lx - 9, ground - 10, lx + 12, ground), 5, LEATHER_DARK)

    # ---- torso
    if cls == "knight":
        pen.rrect((cx - wd, body_top, cx + wd, body_bot), 14, STEEL)
        pen.rrect((cx - 12, body_top + 4, cx + 12, body_bot + 4), 4, ROYAL, ow=2.5)
        pen.poly(star(cx, body_top + 24, 8, 3.5), GOLD, ow=2)
        pen.rrect((cx - wd + 1, body_bot - 16, cx + wd - 1, body_bot - 9), 2, LEATHER, ow=2)
        pen.rrect((cx - 4, body_bot - 18, cx + 4, body_bot - 7), 2, GOLD, ow=2)
        for sx in (cx - wd + 2, cx + wd - 2):  # pauldrons
            pen.circle(sx, body_top + 6, 10, STEEL_LIGHT, ow=2.5)
    elif cls == "ranger":
        pen.rrect((cx - wd, body_top, cx + wd, body_bot), 12, LEATHER)
        pen.poly([(cx - wd, body_bot - 12), (cx + wd, body_bot - 12), (cx + wd, body_bot + 2),
                  (cx + 10, body_bot - 4), (cx, body_bot + 4), (cx - 10, body_bot - 4), (cx - wd, body_bot + 2)], FOREST)
        pen.line([(cx - wd + 4, body_top + 4), (cx + wd - 4, body_bot - 16)], LEATHER_DARK, 5)
        pen.rrect((cx - wd + 1, body_bot - 18, cx + wd - 1, body_bot - 12), 2, LEATHER_DARK, ow=2)
    else:
        robe = [(cx - wd + 2, body_top), (cx + wd - 2, body_top), (cx + wd + 14, ground - 8), (cx - wd - 14, ground - 8)]
        pen.poly(robe, PURPLE)
        pen.poly([(cx - wd - 11, ground - 18), (cx + wd + 11, ground - 18), (cx + wd + 14, ground - 8),
                  (cx - wd - 14, ground - 8)], GOLD, ow=2.5)
        pen.line([(cx + 4, body_top + 4), (cx + 6, ground - 18)], PURPLE_DARK, 3)
        pen.rrect((cx - wd + 1, body_top + 34, cx + wd + 2, body_top + 40), 2, GOLD_DARK, ow=2)
        # satchel with two flasks poking out
        pen.line([(cx + wd - 6, body_top + 2), (cx - wd + 2, body_top + 44)], LEATHER_DARK, 5)
        flask(pen, cx - wd + 2, body_top + 40, "#6BD96B", r=6)
        flask(pen, cx - wd + 12, body_top + 42, "#FF6FA3", r=6)
        pen.rrect((cx - wd - 10, body_top + 40, cx - wd + 20, body_top + 62), 6, LEATHER)
        pen.rrect((cx - wd - 10, body_top + 40, cx - wd + 20, body_top + 48), 4, LEATHER_DARK, ow=2.5)

    # ---- head
    r = 28
    if cls == "ranger":
        # hood: a bigger rounded shape behind the face with a point at the back
        pen.poly([(hx_ - 22, hy_ - 22), (hx_ - 44, hy_ - 4), (hx_ - 26, hy_ + 18)], FOREST)
        pen.circle(hx_ - 2, hy_, r + 6, FOREST)
        pen.circle(hx_ + 4, hy_ + 3, r - 4, FOREST_DARK, ow=0)
        pen.circle(hx_ + 6, hy_ + 4, r - 6, skin)
        pen.chord((hx_ - 18, hy_ - 22, hx_ + 30, hy_ + 10), 200, 340, hair, ow=0)
        fx, fy = hx_ + 6, hy_ + 4
    else:
        pen.circle(hx_, hy_, r, skin)
        fx, fy = hx_, hy_
        if cls == "alchemist":
            pen.chord((hx_ - r, hy_ - r, hx_ + r, hy_ + r), 190, 350, hair)
    eye_y = fy - 2
    if pose == "hurt":
        for ex in (fx + 4, fx + 18):
            pen.line([(ex - 5, eye_y - 4), (ex + 5, eye_y), (ex - 5, eye_y + 4)], OUTLINE, 3)
    else:
        for ex in (fx + 4, fx + 18):
            pen.ellipse((ex - 5, eye_y - 6, ex + 5, eye_y + 6), WHITE, ow=2)
            pen.circle(ex + 1.5, eye_y + 1, 2.6, OUTLINE, ow=0)
        pen.line([(fx, eye_y - 11), (fx + 9, eye_y - 12)], hair, 2.5)
        pen.line([(fx + 14, eye_y - 12), (fx + 23, eye_y - 11)], hair, 2.5)
    mx, my = fx + 12, fy + 15
    if pose == "attack":
        pen.ellipse((mx - 5, my - 3, mx + 6, my + 6), "#7A2230", ow=2)
    elif pose == "hurt":
        pen.line([(mx - 7, my + 2), (mx - 3, my - 2), (mx + 1, my + 2), (mx + 5, my - 2)], OUTLINE, 2.5)
    else:
        pen.arc((mx - 8, my - 8, mx + 6, my + 4), 20, 160, OUTLINE, 2.5)
    if cls == "knight":
        # open-faced helmet with a nose guard and a blue plume
        pen.chord((hx_ - r - 3, hy_ - r - 3, hx_ + r + 3, hy_ + r + 3), 180, 360, STEEL)
        pen.rrect((hx_ - r - 3, hy_ - 9, hx_ + r + 3, hy_ - 2), 2, STEEL_DARK, ow=2.5)
        pen.rrect((hx_ - r - 3, hy_ - 4, hx_ - r + 10, hy_ + 18), 4, STEEL, ow=2.5)
        pen.rrect((hx_ + 9, hy_ - 6, hx_ + 13, hy_ + 6), 2, STEEL_DARK, ow=1.5)
        sway = (0, 3)[frame]
        pen.poly([(hx_ - 4, hy_ - r - 2), (hx_ - 20 - sway, hy_ - r - 22), (hx_ - 34 - sway, hy_ - r - 8),
                  (hx_ - 16, hy_ - r + 4)], ROYAL)
    if cls == "alchemist":
        # soft cap and brass goggles
        pen.chord((hx_ - r - 2, hy_ - r - 8, hx_ + r + 2, hy_ + r - 14), 180, 360, PURPLE)
        pen.rrect((hx_ - r - 2, hy_ - 18, hx_ + r + 2, hy_ - 12), 2, GOLD_DARK, ow=2)
        for gx in (hx_ + 2, hx_ + 18):
            pen.circle(gx, hy_ - 17, 7, "#9FE7FF", ow=3, outline=OUTLINE)
            pen.circle(gx, hy_ - 17, 7, None, ow=2, outline=GOLD_DARK)
            pen.circle(gx - 2, hy_ - 19, 2, WHITE, ow=0)

    # ---- knight's shield on the near-side forearm (drawn over the body)
    if cls == "knight":
        sx, sy = cx - wd + 8, shoulder_y + 14
        if pose == "hurt":
            sx, sy = cx + wd - 4, shoulder_y - 2
        shield = [(sx - 15, sy - 18), (sx + 15, sy - 18), (sx + 15, sy + 4), (sx, sy + 22), (sx - 15, sy + 4)]
        pen.poly(shield, ROYAL)
        pen.poly([(sx - 10, sy - 13), (sx + 10, sy - 13), (sx + 10, sy + 2), (sx, sy + 15), (sx - 10, sy + 2)],
                 None, ow=2, outline=GOLD)
        pen.poly(star(sx, sy - 2, 7, 3), GOLD, ow=2)

    # ---- front arm and what it holds
    if cls == "knight":
        if pose == "attack":
            hand, deg = [((cx + 4, shoulder_y - 22), -120), ((cx + wd + 22, shoulder_y + 6), 10)][frame]
        elif pose == "hurt":
            hand, deg = (cx + wd + 6, shoulder_y + 26), 70
        else:
            hand, deg = (cx + wd + 6, shoulder_y + 24 - bob), -60
        pen.limb([(cx + wd - 8, shoulder_y), hand], STEEL_DARK, w=12)
        if pose == "attack" and frame == 1:
            pen.arc((cx - 10, shoulder_y - 70, cx + 110, shoulder_y + 50), -80, 20, "#FFFFFFDD", 8)
            pen.arc((cx - 10, shoulder_y - 70, cx + 110, shoulder_y + 50), -80, 20, "#BFE3FF", 3)
        sword(pen, hand[0], hand[1], deg)
        pen.circle(hand[0], hand[1], 8, STEEL)
    elif cls == "ranger":
        if pose == "attack":
            hand = (cx + wd + 26, shoulder_y + 2)
        elif pose == "hurt":
            hand = (cx + wd + 10, shoulder_y + 20)
        else:
            hand = (cx + wd + 12, shoulder_y + 20 - bob)
        bx, by = hand
        top, bot = (bx - 8, by - 40), (bx - 8, by + 40)
        bow = [(bx - 8 + 14 * math.cos(math.radians(a)), by + 40 * math.sin(math.radians(a))) for a in range(-90, 91, 10)]
        string_mid = back_hand if (pose == "attack" and frame == 0) else (bx - 8, by)
        pen.line([top, string_mid, bot], "#F7F2E0", 1.6)
        pen.limb([(cx + wd - 8, shoulder_y), hand], FOREST_DARK, w=12)
        pen.line(bow, OUTLINE, 8)
        pen.line(bow, WOOD, 4)
        pen.circle(bx, by, 7.5, skin)
        if pose == "attack" and frame == 0:
            ax0 = back_hand
            pen.line([ax0, (bx + 14, by)], WOOD_DARK, 2.5)
            pen.poly([(bx + 14, by - 4), (bx + 22, by), (bx + 14, by + 4)], STEEL, ow=1.5)
        if pose == "attack" and frame == 1:
            ay = by - 2
            pen.line([(150, ay), (182, ay)], WOOD_DARK, 2.5)
            pen.poly([(182, ay - 4), (190, ay), (182, ay + 4)], STEEL, ow=1.5)
            pen.poly([(150, ay), (144, ay - 5), (156, ay)], RED, ow=1.2)
            for yy in (ay - 8, ay + 8):
                pen.line([(130, yy), (144, yy)], "#FFFFFFCC", 2.5)
    else:
        if pose == "attack":
            hand = [(cx + wd + 6, shoulder_y - 34), (cx + wd + 22, shoulder_y - 6)][frame]
        elif pose == "hurt":
            hand = (cx + wd + 10, shoulder_y - 12)
        else:
            hand = (cx + wd + 8, shoulder_y + 22 - bob)
        pen.limb([(cx + wd - 8, shoulder_y), hand], PURPLE, w=13)
        if not (pose == "attack" and frame == 1):
            flask(pen, hand[0] + 2, hand[1] - 12, FIRE, r=9)
        pen.circle(hand[0], hand[1], 8, skin)
        if pose == "attack" and frame == 1:
            fx2, fy2 = 160, 64
            for i in range(3):
                pen.line([(fx2 - 40 + i * 4, fy2 + 6 + i * 6), (fx2 - 22 + i * 4, fy2 + 2 + i * 6)], "#FFFFFFCC", 2.5)
            flask(pen, fx2, fy2, FIRE, r=10)
            pen.poly([(fx2 - 4, fy2 - 24), (fx2, fy2 - 36), (fx2 + 5, fy2 - 24)], FIRE_LIGHT, ow=2)

    if pose == "hurt":
        for i, (sx, sy) in enumerate(((hx_ - 26, hy_ - 42), (hx_ + 4, hy_ - 48), (hx_ + 30, hy_ - 40))):
            pen.poly(star(sx, sy + (frame * 3 if i % 2 else -frame * 3), 7, 3), GOLD, ow=2)

    img = pen.done()
    if pose == "hurt" and frame == 0:
        img = tint_white(img, 0.45)
    return img


# ---------------------------------------------------------------- monsters
MONSTERS = {
    "goblin": dict(boss="goblin_chief"),
    "wolf": dict(boss="alpha_wolf"),
    "bog_troll": dict(boss="troll_king"),
    "stone_golem": dict(boss="golem_lord"),
}


def club(pen, hx, hy, deg, length=46, colour=WOOD, spikes=False):
    pts = [(0, -4), (length - 14, -8), (length, -6), (length + 2, 0), (length, 7), (length - 14, 8), (0, 4)]
    pen.poly(rot_pts(pts, hx, hy, deg), colour, ow=2.5)
    if spikes:
        for d in (length - 18, length - 6):
            for side in (-1, 1):
                tip = rot_pts([(d, side * 15)], hx, hy, deg)[0]
                b1 = rot_pts([(d - 4, side * 7)], hx, hy, deg)[0]
                b2 = rot_pts([(d + 4, side * 7)], hx, hy, deg)[0]
                pen.poly([b1, tip, b2], STEEL_LIGHT, ow=2)


def draw_goblin(pen, pose, frame, boss):
    bob = (0, 3)[frame] if pose == "idle" else 0
    cx = 104 + (-12 if pose == "attack" else 8 if pose == "hurt" else 0)
    g, gd = ("#7BB662", "#5A8F45") if not boss else ("#5E9E4A", "#467836")
    ground = 178
    pen.ellipse((cx - 36, 170, cx + 36, 184), SHADOW, ow=0)
    if boss:  # red cape behind
        pen.poly([(cx - 16, 108 + bob), (cx + 20, 108 + bob), (cx + 40, 172), (cx - 6, 172)], RED)
    # legs
    for lx in (cx - 10, cx + 10):
        pen.limb([(lx, 140), (lx, ground - 6)], gd, w=10)
        pen.rrect((lx - 12, ground - 10, lx + 6, ground), 4, LEATHER_DARK)
    # back arm
    pen.limb([(cx + 16, 116 + bob), (cx + 24, 140 + bob)], gd, w=9)
    # body: ragged tunic
    pen.rrect((cx - 22, 104 + bob, cx + 22, 148), 12, LEATHER)
    pen.poly([(cx - 22, 138), (cx + 22, 138), (cx + 22, 150), (cx + 12, 144), (cx + 4, 152), (cx - 6, 144),
              (cx - 14, 152), (cx - 22, 146)], LEATHER_DARK)
    pen.line([(cx - 20, 124 + bob), (cx + 20, 124 + bob)], LEATHER_DARK, 3)
    # head with big ears, looking left
    hx, hy = cx - 2, 80 + bob + (3 if pose == "hurt" else 0)
    ear_droop = 8 if pose == "hurt" else 0
    pen.poly([(hx - 18, hy - 6), (hx - 50, hy - 18 + ear_droop), (hx - 20, hy + 8)], g)
    pen.poly([(hx + 18, hy - 6), (hx + 48, hy - 20 + ear_droop), (hx + 20, hy + 8)], g)
    pen.poly([(hx - 22, hy - 2), (hx - 40, hy - 12 + ear_droop), (hx - 22, hy + 4)], "#E89A9A", ow=0)
    pen.circle(hx, hy, 26, g)
    if boss:
        crown(pen, hx, hy - 40, 18)
    # eyes (yellow, pupils left)
    if pose == "hurt":
        for ex in (hx - 14, hx + 4):
            pen.line([(ex + 4, hy - 8), (ex - 4, hy - 4), (ex + 4, hy)], OUTLINE, 3)
    else:
        for ex in (hx - 14, hx + 4):
            pen.ellipse((ex - 6, hy - 11, ex + 6, hy + 1), "#FFF07A", ow=2)
            pen.circle(ex - 2, hy - 5, 2.8, OUTLINE, ow=0)
        pen.line([(hx - 22, hy - 16), (hx - 8, hy - 12)], OUTLINE, 3)
        pen.line([(hx + 0, hy - 12), (hx + 12, hy - 16)], OUTLINE, 3)
    # long nose
    pen.poly([(hx - 6, hy - 2), (hx - 26, hy + 6), (hx - 4, hy + 8)], g, ow=2.5)
    # grin with one tooth
    pen.arc((hx - 18, hy + 2, hx + 10, hy + 18), 20, 160, OUTLINE, 3)
    pen.poly([(hx - 8, hy + 16), (hx - 4, hy + 22), (hx - 1, hy + 16)], WHITE, ow=1.5)
    # front arm with a club
    if pose == "attack":
        hand, deg = (cx - 40, 120), 200
    elif pose == "hurt":
        hand, deg = (cx - 30, 100), -110
    else:
        hand, deg = (cx - 28, 132 + bob), -120
    pen.limb([(cx - 16, 114 + bob), hand], gd, w=9)
    club(pen, hand[0], hand[1], deg, 42 if not boss else 46, spikes=boss)
    pen.circle(hand[0], hand[1], 7, g)
    if pose == "attack":
        for a in (160, 190, 220):
            ra = math.radians(a)
            pen.line([(hand[0] - 30 + 10 * math.cos(ra), 150 + 10 * math.sin(ra)),
                      (hand[0] - 30 + 20 * math.cos(ra), 150 + 20 * math.sin(ra))], OUTLINE, 3)


def draw_wolf(pen, pose, frame, boss):
    bob = (0, 2)[frame] if pose == "idle" else 0
    shift = -16 if pose == "attack" else 8 if pose == "hurt" else 0
    fur, fur_d, belly = ("#8C8E9E", "#686A7C", "#C9CAD6") if not boss else ("#5B5C70", "#424356", "#9EA0B2")
    pen.ellipse((40 + shift, 170, 160 + shift, 184), SHADOW, ow=0)
    bx = 104 + shift
    # tail
    pen.poly([(bx + 40, 112 + bob), (bx + 66, 86 + bob), (bx + 72, 100 + bob), (bx + 46, 126 + bob)], fur)
    pen.poly([(bx + 62, 88 + bob), (bx + 66, 86 + bob), (bx + 72, 100 + bob), (bx + 68, 102 + bob)], belly, ow=0)
    # far legs
    for lx in (bx - 20, bx + 30):
        pen.limb([(lx + 4, 130), (lx + 6, 174)], fur_d, w=10)
    # body
    pen.ellipse((bx - 44, 98 + bob, bx + 50, 148 + bob), fur)
    pen.chord((bx - 36, 118 + bob, bx + 40, 150 + bob), 10, 170, belly, ow=0)
    # near legs
    for lx in (bx - 26, bx + 24):
        pen.limb([(lx, 132), (lx - 2, 174)], fur, w=11)
        pen.ellipse((lx - 12, 168, lx + 6, 178), fur_d, ow=2.5)
    if boss:  # golden armoured collar
        pen.poly([(bx - 40, 98 + bob), (bx - 24, 94 + bob), (bx - 22, 132 + bob), (bx - 38, 134 + bob)], GOLD, ow=2.5)
        for yy in (104, 116, 126):
            pen.circle(bx - 31, yy + bob, 2.5, GOLD_LIGHT, ow=1.5)
    # head
    hx, hy = bx - 52, 94 + bob + (4 if pose == "hurt" else 0)
    ear_back = 10 if pose == "hurt" else 0
    pen.poly([(hx + 2, hy - 16), (hx + 6 + ear_back, hy - 42), (hx + 18, hy - 14)], fur)
    pen.poly([(hx + 14, hy - 16), (hx + 22 + ear_back, hy - 40), (hx + 28, hy - 12)], fur_d)
    pen.circle(hx + 10, hy, 22, fur)
    open_mouth = pose == "attack"
    if open_mouth:
        pen.poly([(hx - 4, hy + 2), (hx - 38, hy + 6), (hx - 34, hy + 12), (hx - 6, hy + 10)], fur, ow=2.5)
        pen.poly([(hx - 4, hy + 12), (hx - 32, hy + 22), (hx - 28, hy + 28), (hx - 2, hy + 20)], fur, ow=2.5)
        pen.poly([(hx - 6, hy + 10), (hx - 32, hy + 12), (hx - 30, hy + 20), (hx - 6, hy + 14)], "#B23A48", ow=0)
        for tx in (hx - 28, hx - 18):
            pen.poly([(tx, hy + 10), (tx + 3, hy + 15), (tx + 6, hy + 10)], WHITE, ow=1.2)
        nose = (hx - 38, hy + 4)
    else:
        pen.poly([(hx - 2, hy - 2), (hx - 32, hy + 6), (hx - 30, hy + 16), (hx - 2, hy + 16)], fur, ow=2.5)
        pen.chord((hx - 30, hy + 6, hx - 2, hy + 18), 0, 180, belly, ow=0)
        nose = (hx - 32, hy + 6)
    pen.circle(nose[0], nose[1], 4, OUTLINE, ow=0)
    if pose == "hurt":
        pen.line([(hx + 2, hy - 8), (hx + 10, hy - 4), (hx + 2, hy)], OUTLINE, 3)
    else:
        pen.ellipse((hx - 2, hy - 10, hx + 10, hy), "#FFD34E", ow=2)
        pen.circle(hx + 1, hy - 5, 2.5, OUTLINE, ow=0)
        pen.line([(hx - 6, hy - 14), (hx + 10, hy - 10)], OUTLINE, 3)
    if boss:
        crown(pen, hx + 12, hy - 40, 14)
    if pose == "attack":
        for yy in (110, 124, 138):
            pen.line([(bx + 60, yy), (bx + 80, yy)], "#FFFFFFCC", 3)


def draw_troll(pen, pose, frame, boss):
    bob = (0, 3)[frame] if pose == "idle" else 0
    cx = 104 + (-10 if pose == "attack" else 8 if pose == "hurt" else 0)
    skin, skin_d = ("#8FA05A", "#6C7C3E") if not boss else ("#7A8A48", "#5A6832")
    pen.ellipse((cx - 50, 168, cx + 50, 184), SHADOW, ow=0)
    if boss:  # fur cape
        pen.poly([(cx - 30, 70 + bob), (cx + 34, 70 + bob), (cx + 56, 172), (cx - 10, 172)], "#7A3E8F")
        for fx in range(-28, 36, 10):
            pen.circle(cx + fx, 72 + bob, 7, "#F4EFE6", ow=2)
    # legs
    for lx in (cx - 18, cx + 18):
        pen.rrect((lx - 12, 146, lx + 12, 178), 8, skin_d)
    # back arm
    pen.limb([(cx + 32, 90 + bob), (cx + 42, 140 + bob)], skin_d, w=16)
    # belly body with loincloth
    pen.ellipse((cx - 44, 70 + bob, cx + 44, 162), skin)
    pen.ellipse((cx - 26, 96 + bob, cx + 24, 150), "#B3BE7A", ow=0)
    pen.poly([(cx - 34, 140), (cx + 34, 140), (cx + 28, 162), (cx + 6, 154), (cx - 10, 164), (cx - 30, 156)], LEATHER)
    # moss patches
    for mx, my, r in ((cx + 28, 86 + bob, 7), (cx - 34, 118 + bob, 6)):
        pen.circle(mx, my, r, MOSS, ow=2)
    # small head
    hx, hy = cx - 8, 60 + bob + (3 if pose == "hurt" else 0)
    pen.circle(hx, hy, 24, skin)
    pen.chord((hx - 22, hy - 26, hx + 22, hy + 4), 190, 350, MOSS, ow=2.5)
    if boss:
        crown(pen, hx, hy - 42, 18)
    if pose == "hurt":
        for ex in (hx - 12, hx + 2):
            pen.line([(ex + 4, hy - 6), (ex - 4, hy - 2), (ex + 4, hy + 2)], OUTLINE, 3)
    else:
        for ex in (hx - 12, hx + 2):
            pen.circle(ex, hy - 2, 4.5, "#FFF6C2", ow=2)
            pen.circle(ex - 1.5, hy - 2, 2, OUTLINE, ow=0)
    pen.ellipse((hx - 18, hy + 2, hx - 4, hy + 12), skin_d, ow=2)  # nose
    pen.line([(hx - 16, hy + 14), (hx + 10, hy + 14)], OUTLINE, 3)
    for tx in (hx - 12, hx + 6):  # tusks
        pen.poly([(tx - 3, hy + 14), (tx, hy + 4), (tx + 3, hy + 14)], WHITE, ow=1.8)
    # front arm with a log club
    if pose == "attack":
        hand, deg = (cx - 50, 100), 190
    elif pose == "hurt":
        hand, deg = (cx - 40, 76), -100
    else:
        hand, deg = (cx - 44, 128 + bob), -115
    pen.limb([(cx - 30, 90 + bob), hand], skin, w=16)
    club(pen, hand[0], hand[1], deg, 60, WOOD_DARK, spikes=boss)
    pen.circle(hand[0], hand[1], 10, skin)


def draw_golem(pen, pose, frame, boss):
    bob = (0, 2)[frame] if pose == "idle" else 0
    cx = 104 + (-12 if pose == "attack" else 8 if pose == "hurt" else 0)
    st, sd, sl = (STONE, STONE_DARK, STONE_LIGHT) if not boss else ("#8E8A9E", "#66627A", "#B5B1C6")
    glow = "#FFB347" if not boss else "#C58CFF"
    pen.ellipse((cx - 48, 168, cx + 48, 184), SHADOW, ow=0)
    # legs (blocks)
    for lx in (cx - 20, cx + 20):
        pen.rrect((lx - 14, 140, lx + 14, 178), 6, sd)
    # back arm boulder
    pen.circle(cx + 46, 104 + bob, 14, sd)
    pen.rrect((cx + 34, 110 + bob, cx + 60, 140 + bob), 8, sd)
    # body
    pen.rrect((cx - 40, 78 + bob, cx + 40, 148), 14, st)
    pen.line([(cx - 10, 84 + bob), (cx - 2, 100 + bob), (cx - 12, 112 + bob)], sd, 2.5)
    pen.line([(cx + 20, 120), (cx + 30, 134)], sd, 2.5)
    for mx, my, r in ((cx - 30, 86 + bob, 8), (cx + 30, 140, 7)):
        pen.circle(mx, my, r, MOSS, ow=2)
    # glowing rune on chest
    pen.poly(star(cx, 112 + bob, 10, 4, 4), glow, ow=2)
    # head block
    hx, hy = cx - 6, 56 + bob + (3 if pose == "hurt" else 0)
    pen.rrect((hx - 24, hy - 22, hx + 24, hy + 20), 8, st)
    pen.rrect((hx - 20, hy - 6, hx + 16, hy + 4), 3, sd, ow=2)
    if pose == "hurt":
        for ex in (hx - 12, hx + 6):
            pen.line([(ex - 4, hy - 4), (ex + 4, hy + 2)], glow, 3)
            pen.line([(ex + 4, hy - 4), (ex - 4, hy + 2)], glow, 3)
    else:
        for ex in (hx - 12, hx + 6):
            pen.rrect((ex - 5, hy - 4, ex + 5, hy + 2), 2, glow, ow=0)
    pen.line([(hx - 10, hy + 12), (hx + 6, hy + 12)], sd, 3)
    if boss:  # crown of crystals
        for i, (x, h) in enumerate(((hx - 16, 16), (hx - 5, 26), (hx + 6, 20), (hx + 16, 14))):
            pen.poly([(x - 5, hy - 22), (x, hy - 22 - h), (x + 5, hy - 22)], "#C58CFF" if i % 2 else "#8FE3FF", ow=2)
    # front arm: big boulder fist
    if pose == "attack":
        fist = (cx - 70, 110)
    elif pose == "hurt":
        fist = (cx - 48, 72)
    else:
        fist = (cx - 50, 128 + bob)
    pen.limb([(cx - 34, 92 + bob), fist], sd, w=16)
    pen.circle(fist[0], fist[1], 16, st)
    pen.line([(fist[0] - 6, fist[1] - 8), (fist[0] + 2, fist[1])], sd, 2)
    if pose == "attack":
        for a in (150, 180, 210):
            ra = math.radians(a)
            pen.line([(fist[0] + 22 * math.cos(ra), fist[1] + 22 * math.sin(ra)),
                      (fist[0] + 32 * math.cos(ra), fist[1] + 32 * math.sin(ra))], OUTLINE, 3)


MONSTER_DRAW = {"goblin": draw_goblin, "wolf": draw_wolf, "bog_troll": draw_troll, "stone_golem": draw_golem}


def draw_monster(kind, pose, frame=0, boss=False):
    """pose: idle | attack | hurt | beaten. Monsters face left."""
    size = 288 if boss else 192
    pen = Pen(size, size, k=size / 192)
    if pose == "beaten":
        puff(pen, 96, 120, 1.5)
        return pen.done()
    MONSTER_DRAW[kind](pen, pose, frame, boss)
    img = pen.done()
    if pose == "hurt":
        img = tint_white(img, 0.45)
    return img


def draw_smoke(frame):
    pen = Pen(192, 192)
    s = (0.6, 1.1, 1.5, 1.6)[frame]
    col = ("#FFFFFF", "#F2EFF7", "#ECE8F2", "#ECE8F2AA")[frame]
    puff(pen, 96, 120 - frame * 6, s, col, sparkle=frame in (1, 2))
    img = pen.done()
    if frame == 3:
        img.putalpha(img.split()[3].point(lambda a: a // 2))
    return img


# ---------------------------------------------------------------- coin
def draw_coin(squash=1.0, size=32):
    pen = Pen(size, size, k=size / 32)
    w = 13 * squash
    pen.ellipse((16 - w, 3, 16 + w, 29), GOLD, ow=2.2)
    if squash > 0.5:
        pen.ellipse((16 - w * 0.7, 7, 16 + w * 0.7, 25), GOLD_LIGHT, ow=0)
        pts = [(16 + (x - 16) * squash, y) for x, y in star(16, 16.5, 7, 3)]
        pen.poly(pts, GOLD_DARK, ow=0)
    return pen.done()


# ---------------------------------------------------------------- icons
def draw_icon(kind, size=64):
    pen = Pen(size, size, k=size / 64)
    if kind == "mighty_swing":
        pen.circle(32, 32, 28, ROYAL, ow=3.5)
        pen.arc((10, 10, 54, 54), 200, 330, "#FFFFFFDD", 5)
        sword(pen, 20, 46, -45, 40)
    elif kind == "hunters_focus":
        pen.circle(32, 32, 28, FOREST, ow=3.5)
        pen.circle(32, 32, 17, "#F7F2E0", ow=3)
        pen.circle(32, 32, 10, RED, ow=2.5)
        pen.circle(32, 32, 4, "#F7F2E0", ow=2)
        pen.line([(10, 54), (31, 33)], WOOD_DARK, 3)
        pen.poly(rot_pts([(-2, -5), (8, 0), (-2, 5)], 31, 33, -45), STEEL, ow=1.8)
        pen.poly(rot_pts([(-6, 0), (-12, -6), (-2, 0), (-12, 6)], 12, 52, -45), RED, ow=1.5)
    elif kind == "fire_flask":
        pen.circle(32, 32, 28, PURPLE, ow=3.5)
        pen.poly([(24, 24), (28, 8), (32, 18), (36, 6), (40, 24)], FIRE_LIGHT, ow=2.5)
        flask(pen, 32, 38, FIRE, r=12)
    elif kind == "stone_ward":
        pen.circle(32, 32, 28, "#9FB8C9", ow=3.5)
        pts = [(16, 14), (48, 14), (48, 32), (32, 52), (16, 32)]
        pen.poly(pts, STONE)
        pen.line([(22, 22), (26, 28), (22, 34)], STONE_DARK, 2)
        pen.poly(star(33, 30, 8, 3, 4), "#8FE3FF", ow=2)
    elif kind == "lucky_charm":
        pen.circle(32, 32, 28, GOLD, ow=3.5)
        for a in (0, 90, 180, 270):
            ox, oy = 9 * math.cos(math.radians(a - 45)), 9 * math.sin(math.radians(a - 45))
            pen.circle(32 + ox, 30 + oy, 9, "#4FBF5A", ow=2.5)
        pen.line([(32, 30), (38, 50)], FOREST_DARK, 3)
        pen.circle(32, 30, 3, "#8BE08F", ow=0)
    elif kind == "power":
        pen.circle(32, 32, 28, "#FF9B85", ow=3.5)
        sword(pen, 18, 46, -45, 40)
    elif kind == "toughness":
        pen.circle(32, 32, 28, "#FFB3C7", ow=3.5)
        pts = []
        for i in range(60):
            t = i / 60 * 2 * math.pi
            x = 16 * math.sin(t) ** 3
            y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
            pts.append((32 + x * 1.05, 33 + y * 1.05))
        pen.poly(pts, RED, ow=3)
        pen.circle(25, 26, 3, "#FF9B98", ow=0)
    elif kind == "speed":
        pen.circle(32, 32, 28, "#A7E3FF", ow=3.5)
        pen.poly([(20, 46), (20, 22), (32, 22), (32, 36), (48, 40), (48, 48), (20, 48)], LEATHER, ow=3)
        pen.rrect((18, 46, 50, 51), 2, LEATHER_DARK, ow=2.5)
        pen.poly([(20, 26), (8, 18), (10, 26), (4, 28), (12, 32), (20, 32)], WHITE, ow=2.5)
    return pen.done()


# ---------------------------------------------------------------- background
def lerp_col(a, b, t):
    a = tuple(int(a[i:i + 2], 16) for i in (1, 3, 5))
    b = tuple(int(b[i:i + 2], 16) for i in (1, 3, 5))
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def pine(pen, x, base, s, col, dark):
    pen.rrect((x - 5 * s, base - 14 * s, x + 5 * s, base), 2, WOOD_DARK)
    for wdt, yy in ((34, -10), (27, -36), (19, -58)):
        pen.poly([(x - wdt * s, base + yy * s), (x + wdt * s, base + yy * s), (x, base + (yy - 40) * s)], col)
        pen.poly([(x, base + (yy - 38) * s), (x + wdt * s, base + yy * s), (x, base + yy * s)], dark, ow=0)


def draw_background(w=1280, h=720):
    """Village gate on the left, dark forest on the right (monsters come from there)."""
    random.seed(11)
    pen = Pen(w, h)
    sky = Image.new("RGB", (w * S, h * S))
    sd = ImageDraw.Draw(sky)
    for y in range(h * S):
        sd.line([(0, y), (w * S, y)], fill=lerp_col("#6FB7E8", "#FBE3B5", y / (h * S * 0.8)))
    pen.img.paste(sky)
    # sun and clouds
    pen.circle(640, 120, 46, "#FFE9A0", ow=0)
    pen.circle(640, 120, 34, "#FFF6D0", ow=0)
    for cx, cy, s in ((150, 90, 0.9), (470, 60, 0.7), (820, 110, 1.0), (1150, 70, 0.8)):
        for dx, dy, r in ((-40, 10, 24), (-10, -8, 32), (26, 4, 26), (52, 14, 18)):
            pen.circle(cx + dx * s, cy + dy * s, r * s, WHITE, ow=0)
    # distant hills and a little castle on the hill
    pen.circle(300, 760, 420, "#9FCB7A", ow=3)
    pen.circle(1000, 820, 520, "#8CBF6C", ow=3)
    for bx, by, bw, bh in ((180, 300, 40, 60), (220, 320, 70, 40), (290, 300, 40, 60)):
        pen.rrect((bx, by, bx + bw, by + bh), 0, "#B9C0CC", ow=2.5)
    for bx in (180, 290):
        pen.poly([(bx - 4, 300), (bx + 44, 300), (bx + 20, 270)], "#5C7FD6", ow=2.5)
    # dark forest on the right: three layers of pines
    for layer, (col, dark, s, base) in enumerate((("#3E7A4A", "#336640", 1.1, 470),
                                                   ("#2F6339", "#27532F", 1.4, 520),
                                                   ("#244F2C", "#1D4224", 1.7, 575))):
        x = 520 + layer * 20
        while x < w + 60:
            pine(pen, x + random.uniform(-10, 10), base + random.uniform(-8, 8), s * random.uniform(0.9, 1.1), col, dark)
            x += random.uniform(55, 85) * s * 0.8
    # glowing eyes in the forest shadows (friendly-spooky)
    for ex, ey in ((900, 500), (1060, 470), (1200, 520)):
        for d in (-7, 7):
            pen.ellipse((ex + d - 4, ey - 2, ex + d + 4, ey + 3), "#FFE066", ow=0)
    # ground
    pen.rrect((-20, 560, w + 20, h + 20), 0, "#7CB85A", ow=3)
    pen.rrect((-20, 650, w + 20, h + 20), 0, "#64A048", ow=0)
    # dirt path from gate to forest
    pen.poly([(150, 560), (330, 560), (w + 20, 640), (w + 20, 700), (100, 700)], "#C9A574", ow=0)
    for _ in range(26):
        px, py = random.uniform(120, w), random.uniform(600, 690)
        pen.ellipse((px - 6, py - 3, px + 6, py + 3), "#A8875A", ow=0)
    for _ in range(60):
        gx, gy = random.uniform(0, w), random.uniform(570, 715)
        pen.line([(gx, gy), (gx - 3, gy - 8)], "#4F8A3A", 2.5)
        pen.line([(gx + 4, gy), (gx + 6, gy - 7)], "#4F8A3A", 2.5)
    # wooden palisade
    for i, x in enumerate(range(-10, 420, 28)):
        top = 400 + (i % 2) * 8
        pen.poly([(x, 566), (x, top + 12), (x + 13, top), (x + 26, top + 12), (x + 26, 566)], WOOD if i % 2 else WOOD_LIGHT)
    pen.rrect((-10, 450, 420, 462), 2, WOOD_DARK, ow=2.5)
    pen.rrect((-10, 520, 420, 532), 2, WOOD_DARK, ow=2.5)
    # stone gatehouse with two towers and an arched wooden gate
    for tx in (90, 290):
        pen.rrect((tx - 50, 300, tx + 50, 566), 0, STONE)
        for row in range(320, 560, 28):
            off = 0 if (row // 28) % 2 else 22
            for col in range(tx - 50 + off, tx + 50 - 20, 44):
                pen.rrect((col, row, min(col + 40, tx + 50), row + 24), 3, STONE_LIGHT if (col + row) % 3 else STONE, ow=1.5,
                          outline=STONE_DARK)
        for mx in range(tx - 50, tx + 50, 25):
            pen.rrect((mx, 282, mx + 18, 306), 0, STONE)
        pen.rrect((tx - 10, 340, tx + 10, 380), 10, "#3A3550")  # arrow-slit window
    pen.rrect((140, 360, 240, 566), 0, STONE)
    pen.chord((140, 360, 240, 440), 180, 360, STONE)
    pen.rrect((150, 420, 230, 566), 0, WOOD)
    pen.chord((150, 380, 230, 460), 180, 360, WOOD)
    for x in (170, 190, 210):
        pen.line([(x, 400), (x, 566)], WOOD_DARK, 3)
    for y in (450, 520):
        pen.rrect((152, y, 228, y + 10), 1, "#5A5A66", ow=2)
        pen.circle(160, y + 5, 3, STEEL_LIGHT, ow=1)
        pen.circle(220, y + 5, 3, STEEL_LIGHT, ow=1)
    # banners on the towers
    for tx, col in ((90, ROYAL), (290, RED)):
        pen.poly([(tx - 20, 390), (tx + 20, 390), (tx + 20, 460), (tx, 448), (tx - 20, 460)], col, ow=3)
        pen.poly(star(tx, 418, 10, 4), GOLD, ow=2)
    # torches either side of the gate with a warm glow
    for tx in (128, 252):
        glow = Image.new("RGBA", pen.img.size, (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        for r, a in ((70, 25), (48, 40), (30, 60)):
            gd.ellipse([(tx - r) * S, (452 - r) * S, (tx + r) * S, (452 + r) * S], fill=(255, 170, 80, a))
        pen.img.alpha_composite(glow)
        pen.rrect((tx - 4, 460, tx + 4, 500), 2, WOOD_DARK, ow=2)
        pen.poly([(tx - 10, 462), (tx - 6, 444), (tx - 2, 452), (tx, 436), (tx + 4, 450), (tx + 7, 442), (tx + 10, 462)],
                 FIRE, ow=2.5)
        pen.poly([(tx - 5, 462), (tx - 2, 452), (tx + 1, 457), (tx + 4, 452), (tx + 6, 462)], FIRE_LIGHT, ow=0)
    # signpost
    pen.rrect((470, 500, 478, 568), 2, WOOD_DARK)
    pen.poly([(440, 506), (500, 506), (512, 518), (500, 530), (440, 530)], WOOD_LIGHT)
    return pen.done()


# ---------------------------------------------------------------- UI
def draw_button(state, w=96, h=48):
    base = {"normal": WOOD_LIGHT, "hover": "#D99C6B", "pressed": WOOD, "disabled": "#B5ADA5"}[state]
    shade = {"normal": WOOD_DARK, "hover": WOOD, "pressed": "#5E3820", "disabled": "#857D76"}[state]
    pen = Pen(w, h)
    dy = 3 if state == "pressed" else 0
    pen.rrect((2, 5, w - 2, h - 2), 10, shade, ow=3)
    pen.rrect((2, 2 + dy, w - 2, h - 7 + dy), 10, base, ow=3)
    for y in (14, 26):  # plank lines
        pen.line([(8, y + dy), (w - 8, y + dy)], shade, 1.5)
    for x, y in ((9, 9), (w - 9, 9), (9, h - 14), (w - 9, h - 14)):  # nail heads
        pen.circle(x, y + dy, 2.2, "#6E6A75", ow=1)
    return pen.done()


def draw_panel(w=96, h=96):
    """Parchment panel for a 9-slice (NinePatchRect, margins 24)."""
    pen = Pen(w, h)
    pen.rrect((3, 3, w - 3, h - 3), 14, PARCHMENT, ow=4, outline=WOOD_DARK)
    pen.rrect((9, 9, w - 9, h - 9), 9, None, ow=2, outline=PARCHMENT_DARK)
    return pen.done()


def draw_bar(kind, w=200, h=24):
    pen = Pen(w, h)
    if kind == "under":
        pen.rrect((1.5, 1.5, w - 1.5, h - 1.5), 8, "#3A2C24", ow=3)
    elif kind == "frame":
        pen.rrect((1.5, 1.5, w - 1.5, h - 1.5), 8, None, ow=3.5, outline=WOOD_DARK)
        pen.rrect((3.5, 3.5, w - 3.5, h - 3.5), 6, None, ow=1.2, outline=WOOD_LIGHT)
        for x in (5, w - 5):
            pen.circle(x, h / 2, 2, GOLD, ow=1)
    else:
        col = {"fill_hero": "#4FBF5A", "fill_monster": "#D9483B", "fill_boss": "#9B5DE5"}[kind]
        pen.rrect((1.5, 1.5, w - 1.5, h - 1.5), 8, col, ow=0)
        pen.rrect((6, 4, w - 6, 9), 3, "#FFFFFF55", ow=0)
    return pen.done()


def draw_ring(kind, size=80):
    pen = Pen(size, size)
    col = "#2B234066" if kind == "under" else GOLD
    pen.d.ellipse(pen.box((4, 4, size - 4, size - 4)), outline=col, width=pen.lw(8))
    return pen.done()


# ---------------------------------------------------------------- preview
def preview(path):
    """One picture showing a bit of everything, for reviewing the style."""
    bg = Image.open(os.path.join(OUT_DIR, "background", "gate_background.png")).convert("RGBA")
    img = bg.copy()
    for i, cls in enumerate(("knight", "ranger", "alchemist")):
        img.alpha_composite(draw_hero(cls, "idle", 0), (30 + i * 150, 400))
    img.alpha_composite(draw_hero("knight", "attack", 1), (500, 230))
    img.alpha_composite(draw_monster("goblin", "idle"), (650, 230))
    for i, kind in enumerate(("wolf", "bog_troll", "stone_golem")):
        img.alpha_composite(draw_monster(kind, "idle"), (680 + i * 190, 430))
    img.alpha_composite(draw_monster("bog_troll", "idle", boss=True), (980, 150))
    for i, kind in enumerate(("mighty_swing", "hunters_focus", "fire_flask", "stone_ward", "lucky_charm")):
        img.alpha_composite(draw_icon(kind), (20 + i * 72, 20))
    img.alpha_composite(draw_button("normal"), (400, 28))
    img.alpha_composite(draw_coin(), (510, 36))
    bar = draw_bar("under")
    bar.alpha_composite(draw_bar("fill_hero").crop((0, 0, 140, 24)), (0, 0))
    bar.alpha_composite(draw_bar("frame"))
    img.alpha_composite(bar, (560, 34))
    img.convert("RGB").save(path)
    print(path)


# ---------------------------------------------------------------- run
def main():
    for cls in ("knight", "ranger", "alchemist"):
        frames = [draw_hero(cls, pose, f) for pose in ("idle", "attack", "hurt") for f in (0, 1)]
        save(sheet(frames), f"heroes/hero_{cls}_sheet.png")

    for kind, info in MONSTERS.items():
        for boss in (False, True):
            frames = [draw_monster(kind, "idle", 0, boss), draw_monster(kind, "idle", 1, boss),
                      draw_monster(kind, "attack", 0, boss), draw_monster(kind, "hurt", 0, boss),
                      draw_monster(kind, "beaten", 0, boss)]
            name = info["boss"] if boss else kind
            save(sheet(frames), f"monsters/{'boss_' if boss else ''}{name}_sheet.png")

    save(sheet([draw_smoke(f) for f in range(4)]), "fx/smoke_puff_sheet.png")
    save(draw_coin(), "items/coin.png")
    save(sheet([draw_coin(s) for s in (1.0, 0.6, 0.15, 0.6)]), "items/coin_spin_sheet.png")

    for kind in ("mighty_swing", "hunters_focus", "fire_flask", "stone_ward", "lucky_charm",
                 "power", "toughness", "speed"):
        save(draw_icon(kind), f"icons/icon_{kind}.png")

    save(draw_background(), "background/gate_background.png")

    for st in ("normal", "hover", "pressed", "disabled"):
        save(draw_button(st), f"ui/button_{st}.png")
    save(draw_panel(), "ui/panel_parchment.png")
    for kind in ("under", "frame", "fill_hero", "fill_monster", "fill_boss"):
        save(draw_bar(kind), f"ui/healthbar_{kind}.png")
    save(draw_ring("under"), "ui/cooldown_ring_under.png")
    save(draw_ring("fill"), "ui/cooldown_ring_fill.png")


if __name__ == "__main__":
    import sys
    main()
    if len(sys.argv) > 1:
        preview(sys.argv[1])
