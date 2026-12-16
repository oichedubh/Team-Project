"""Steve's art generator for Cape Camp.

Draws every sprite with code (Pillow), in a flat-cartoon style with bold
dark outlines. Each image is drawn 4x bigger and shrunk down, which gives
smooth (anti-aliased) edges.

Run from the repository root:
    python3 tools/art/make_art.py
Output goes to game/assets/images/.
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFilter

OUT_DIR = os.path.join("game", "assets", "images")
S = 4  # supersampling factor

# ---------------------------------------------------------------- palette
OUTLINE = "#2B2340"
WHITE = "#FFFFFF"
SKY_TOP = "#4FA8E8"
SKY_LOW = "#A9DCF7"
GRASS = "#6CC24A"
GRASS_DARK = "#4E9E36"
HILL = "#8FD16A"
TREE = "#3E8E4A"
TRUNK = "#8A5A3B"
RED = "#E8423F"
RED_DARK = "#B8302E"
YELLOW = "#FFC93C"
BLUE = "#3A7BEA"
BLUE_DARK = "#2A5BB8"
LIGHT_BLUE = "#8CC8FF"
GREEN = "#3DBE6B"
GREEN_DARK = "#2C8F50"
ORANGE = "#FF8A3D"
GOLD = "#FFC93C"
GOLD_DARK = "#E09A1E"
GOLD_LIGHT = "#FFE79A"
TIN = "#B4BECC"
TIN_DARK = "#7D8899"
TIN_LIGHT = "#DCE3EC"
VISOR = "#3A3F55"

ROBOT_ACCENTS = {
    "orange": "#FF8A3D",
    "teal": "#2EC4B6",
    "purple": "#9B5DE5",
    "pink": "#F15BB5",
    "yellow": "#FEE440",
    "lime": "#9BE564",
}

CLASSES = {
    "brawler": dict(suit=RED, suit_dark=RED_DARK, cape=YELLOW, cape_dark=GOLD_DARK,
                    skin="#8D5A3B", hair="#2B1D14", mask=YELLOW, width=1.25),
    "speedster": dict(suit=BLUE, suit_dark=BLUE_DARK, cape=LIGHT_BLUE, cape_dark="#5E9FE0",
                      skin="#F2C19E", hair="#E8A33C", mask=BLUE_DARK, width=0.85),
    "gadgeteer": dict(suit=GREEN, suit_dark=GREEN_DARK, cape=ORANGE, cape_dark="#D66A24",
                      skin="#C68A5E", hair="#3B2A20", mask=GREEN_DARK, width=1.0),
}


# ---------------------------------------------------------------- helpers
class Pen:
    """Wraps ImageDraw so coordinates are given in final-size pixels."""

    def __init__(self, w, h):
        self.img = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)
        self.w, self.h = w, h
        self.ox, self.oy, self.k = 0.0, 0.0, 1.0  # offset and scale

    def p(self, x, y):
        return ((self.ox + x * self.k) * S, (self.oy + y * self.k) * S)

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
        self.d.rounded_rectangle(self.box(b), radius=r * self.k * S, fill=fill,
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
    r, g, b, a = img.split()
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


def bolt_shape(cx, cy, s):
    """A lightning bolt polygon centred on cx, cy, size s."""
    raw = [(0.15, -1), (-0.45, 0.1), (-0.02, 0.1), (-0.2, 1), (0.45, -0.15), (0.02, -0.15)]
    return [(cx + x * s, cy + y * s) for x, y in raw]


# ---------------------------------------------------------------- hero
HERO_SIZE = 192


def draw_hero(cls, pose, frame):
    """pose: idle | attack | hurt. frame: 0 or 1. Hero faces right."""
    c = CLASSES[cls]
    pen = Pen(HERO_SIZE, HERO_SIZE)
    wd = c["width"]
    bob = (0, 3)[frame] if pose == "idle" else 0
    lean = 0
    if pose == "attack":
        lean = (-4, 8)[frame]
    if pose == "hurt":
        lean = (-10, -7)[frame]
    cx = 96 + lean
    ground = 178

    # shadow
    pen.ellipse((60, 170, 136, 184), (43, 35, 64, 60), ow=0)

    # body geometry
    bw = 24 * wd  # half body width
    body_top = 94 + bob
    body_bot = 146
    head_cy = 66 + bob + (2 if pose == "hurt" else 0)
    head_cx = cx + 2
    shoulder_y = body_top + 10

    # cape (behind everything), flutters between frames
    flap = (0, 6)[frame]
    if pose == "attack":
        flap = (4, 14)[frame]
    if pose == "hurt":
        flap = 10
    cape = [
        (cx - bw + 4, body_top + 2),
        (cx + bw - 10, body_top + 2),
        (cx - 4, body_bot + 8),
        (cx - bw - 22 - flap, ground - 10 - flap // 2),
        (cx - bw - 30 - flap, ground - 30 - flap),
    ]
    pen.poly(cape, c["cape"])
    pen.poly([(cx - bw + 2, body_top + 8), (cx - bw - 24 - flap, ground - 28 - flap),
              (cx - bw - 18 - flap, ground - 14 - flap // 2)], c["cape_dark"], ow=0)

    # back arm
    if pose == "attack" and frame == 1:
        back_hand = (cx - bw - 4, shoulder_y + 22)
    elif pose == "hurt":
        back_hand = (cx - bw - 14, shoulder_y - 10)
    else:
        back_hand = (cx - bw - 6, shoulder_y + 30)
    pen.limb([(cx - bw + 8, shoulder_y), back_hand], c["suit_dark"], w=12)
    pen.circle(back_hand[0], back_hand[1], 8, c["skin"])

    # legs
    stride = 6 if (pose == "attack" and frame == 1) else 0
    for lx, off in ((cx - 10 * wd, -stride), (cx + 10 * wd, stride)):
        pen.limb([(lx, body_bot - 6), (lx + off, ground - 8)], c["suit_dark"], w=14)
        pen.rrect((lx + off - 10, ground - 14, lx + off + 12, ground), 5, OUTLINE, ow=0)
        pen.rrect((lx + off - 8, ground - 12, lx + off + 10, ground - 2), 4, c["cape"], ow=0)

    # torso
    pen.rrect((cx - bw, body_top, cx + bw, body_bot), 14, c["suit"])
    # belt
    pen.rrect((cx - bw + 1, body_bot - 16, cx + bw - 1, body_bot - 8), 2, c["cape"], ow=2)
    pen.rrect((cx - 5, body_bot - 18, cx + 5, body_bot - 6), 2, GOLD_LIGHT, ow=2)
    # chest emblem
    ey = body_top + 20
    pen.circle(cx + 2, ey, 10, WHITE, ow=2)
    if cls == "brawler":
        pen.circle(cx + 2, ey, 5, RED, ow=2)
    elif cls == "speedster":
        pen.poly(bolt_shape(cx + 2, ey, 8), YELLOW, ow=2)
    else:
        # gear
        pts = []
        for i in range(16):
            r = 8 if i % 2 == 0 else 5.5
            a = math.radians(i * 22.5)
            pts.append((cx + 2 + r * math.cos(a), ey + r * math.sin(a)))
        pen.poly(pts, GREEN, ow=2)
        pen.circle(cx + 2, ey, 2, WHITE, ow=0)
    # speedster lightning streaks on the suit
    if cls == "speedster":
        pen.poly([(cx - bw + 2, body_top + 30), (cx - 2, body_top + 26), (cx - 6, body_top + 34),
                  (cx + bw - 2, body_top + 30), (cx + bw - 2, body_top + 36), (cx - 2, body_top + 40),
                  (cx + 2, body_top + 32), (cx - bw + 2, body_top + 36)], YELLOW, ow=0)

    # head
    r = 30
    pen.circle(head_cx, head_cy, r, c["skin"])
    # hair: a cap on top
    pen.d.chord(pen.box((head_cx - r, head_cy - r, head_cx + r, head_cy + r)), 190, 350,
                fill=c["hair"], outline=OUTLINE, width=pen.lw(3))
    if cls == "speedster":  # spiky fringe
        pen.poly([(head_cx - 26, head_cy - 14), (head_cx - 34, head_cy - 26), (head_cx - 18, head_cy - 24),
                  (head_cx - 20, head_cy - 36), (head_cx - 6, head_cy - 28)], c["hair"])
    # mask band
    my = head_cy - 2
    pen.rrect((head_cx - r + 2, my - 9, head_cx + r - 1, my + 9), 8, c["mask"])
    if cls != "gadgeteer":
        pen.poly([(head_cx - r + 4, my - 4), (head_cx - r - 12, my - 12 + frame * 3),
                  (head_cx - r - 8, my + 2)], c["mask"])
    # eyes (look right)
    if pose == "hurt":
        for ex in (head_cx + 4, head_cx + 20):
            pen.line([(ex - 5, my - 4), (ex + 5, my), (ex - 5, my + 4)], OUTLINE, 3)
    else:
        for ex in (head_cx + 4, head_cx + 20):
            pen.ellipse((ex - 6, my - 6, ex + 6, my + 6), WHITE, ow=2)
            pen.circle(ex + 2, my, 2.6, OUTLINE, ow=0)
    # mouth
    mx, mY = head_cx + 14, head_cy + 16
    if pose == "attack":
        pen.ellipse((mx - 6, mY - 4, mx + 6, mY + 6), "#7A2230", ow=2)
    elif pose == "hurt":
        pen.line([(mx - 8, mY + 2), (mx - 3, mY - 2), (mx + 2, mY + 2), (mx + 7, mY - 2)], OUTLINE, 2.5)
    else:
        pen.d.arc(pen.box((mx - 9, mY - 8, mx + 7, mY + 4)), 20, 160, fill=OUTLINE, width=pen.lw(2.5))
    # gadgeteer goggles on forehead
    if cls == "gadgeteer":
        gy = head_cy - 20
        pen.rrect((head_cx - r + 4, gy - 4, head_cx + r - 4, gy + 4), 3, "#5A4632", ow=2)
        for gx in (head_cx + 2, head_cx + 20):
            pen.circle(gx, gy, 8, "#9FE7FF", ow=3)
            pen.circle(gx - 2, gy - 2, 2.5, WHITE, ow=0)

    # front arm + fist
    if pose == "attack":
        hand = [(cx + bw - 2, shoulder_y + 14), (cx + bw + 54, shoulder_y - 4)][frame]
        if frame == 0:
            hand = (cx + 4, shoulder_y + 20)
    elif pose == "hurt":
        hand = (cx + bw + 14, shoulder_y - 16)
    else:
        hand = (cx + bw + 8, shoulder_y + 26 - bob)
    pen.limb([(cx + bw - 8, shoulder_y), hand], c["suit"], w=13)
    fist_r = 10 if cls == "brawler" else 9
    pen.circle(hand[0], hand[1], fist_r, c["skin"])
    # impact lines on the punch
    if pose == "attack" and frame == 1:
        hx, hy = hand
        for a in (-35, 0, 35):
            ra = math.radians(a)
            pen.line([(hx + 16 * math.cos(ra), hy + 16 * math.sin(ra)),
                      (hx + 28 * math.cos(ra), hy + 28 * math.sin(ra))], OUTLINE, 3)
    if pose == "attack" and cls == "speedster":
        for i, yy in enumerate((shoulder_y - 4, shoulder_y + 14, shoulder_y + 32)):
            pen.line([(cx - bw - 40 - i * 6, yy), (cx - bw - 16 - i * 4, yy)], "#FFFFFFCC", 4)

    # hurt stars
    if pose == "hurt":
        for i, (sx, sy) in enumerate(((head_cx - 26, head_cy - 40), (head_cx + 4, head_cy - 46),
                                      (head_cx + 30, head_cy - 38))):
            pen.poly(star(sx, sy + (frame * 3 if i % 2 else -frame * 3), 7, 3), YELLOW, ow=2)

    # gadgeteer's little drone
    if cls == "gadgeteer":
        dx, dy = 150, 40 + (0, -5)[frame] + bob
        if pose == "attack":
            dx, dy = 160, 50
        pen.line([(dx - 14, dy - 12), (dx + 14, dy - 12)], OUTLINE, 3)
        pen.line([(dx, dy - 12), (dx, dy - 6)], OUTLINE, 3)
        pen.rrect((dx - 13, dy - 7, dx + 13, dy + 7), 6, TIN)
        pen.circle(dx + 4, dy, 3.5, "#9FE7FF", ow=2)
        if pose == "attack" and frame == 1:
            pen.poly(bolt_shape(dx + 8, dy + 20, 12), YELLOW, ow=2)

    img = pen.done()
    if pose == "hurt" and frame == 0:
        img = tint_white(img, 0.45)
    return img


# ---------------------------------------------------------------- robot
def draw_robot(accent, pose, frame=0, boss=False):
    """pose: idle | attack | hurt | broken. Robot faces left."""
    size = 288 if boss else 192
    pen = Pen(size, size)
    pen.k = size / 192  # draw in 192-space and scale up for the boss
    bob = (0, 3)[frame] if pose == "idle" else 0
    lunge = -12 if pose == "attack" else (8 if pose == "hurt" else 0)
    cx = 96 + lunge
    ground = 178

    pen.ellipse((56, 170, 136, 184), (43, 35, 64, 60), ow=0)

    if pose == "broken":
        # body sits on the ground, head pops up on a big spring (jack-in-the-box)
        pen.rrect((52, 128, 140, 176), 12, TIN)
        pen.rrect((52, 142, 140, 152), 2, accent, ow=2)
        for rx in (62, 130):
            pen.circle(rx, 136, 3, TIN_LIGHT, ow=1.5)
        pts = []
        for i in range(13):
            pts.append((96 + (14 if i % 2 else -14), 128 - i * 6))
        pen.line(pts, OUTLINE, 7)
        pen.line(pts, TIN_LIGHT, 3)
        hy = 30
        pen.rrect((66, hy, 126, hy + 44), 12, TIN)
        pen.rrect((72, hy + 10, 120, hy + 30), 8, VISOR)
        for ex in (84, 108):  # dizzy X eyes
            pen.line([(ex - 5, hy + 15), (ex + 5, hy + 25)], accent, 3.5)
            pen.line([(ex + 5, hy + 15), (ex - 5, hy + 25)], accent, 3.5)
        # loose bolts and springs flying
        for (bx, by, a) in ((30, 110, 20), (160, 100, -30), (150, 150, 60), (34, 152, -10)):
            pen.poly([(bx + 6 * math.cos(math.radians(a + i * 60)),
                       by + 6 * math.sin(math.radians(a + i * 60))) for i in range(6)], TIN_DARK, ow=2)
            pen.circle(bx, by, 2, TIN_LIGHT, ow=0)
        sp = [(20 + i * 5, 70 + (5 if i % 2 else -5)) for i in range(6)]
        pen.line(sp, OUTLINE, 5)
        pen.line(sp, TIN_LIGHT, 2)
        sp = [(150 + i * 5, 60 + (5 if i % 2 else -5)) for i in range(6)]
        pen.line(sp, OUTLINE, 5)
        pen.line(sp, TIN_LIGHT, 2)
        if boss:
            for i, bx in enumerate((80, 96, 112)):
                pen.circle(bx + (i - 1) * 14, hy - 8, 5, accent, ow=2)
        return pen.done()

    body_top = 86 + bob
    body_bot = 140 + bob

    # wind-up key on the back (right side, robot faces left)
    kx, ky = cx + 40, body_top + 26
    pen.limb([(kx, ky), (kx + 16, ky)], TIN_DARK, w=5, ow=2.5)
    if frame == 0 or pose != "idle":
        pen.ellipse((kx + 12, ky - 16, kx + 26, ky - 1), GOLD, ow=2.5)
        pen.ellipse((kx + 12, ky + 1, kx + 26, ky + 16), GOLD, ow=2.5)
    else:
        pen.ellipse((kx + 14, ky - 14, kx + 22, ky + 14), GOLD, ow=2.5)

    # spring legs
    for lx in (cx - 18, cx + 18):
        pts = [(lx + (6 if i % 2 else -6), body_bot + i * 5) for i in range(int((ground - 10 - body_bot) / 5) + 1)]
        pen.line(pts, OUTLINE, 6)
        pen.line(pts, TIN_LIGHT, 2.5)
        pen.rrect((lx - 12, ground - 10, lx + 12, ground), 5, TIN_DARK)

    # back arm (right)
    pen.limb([(cx + 30, body_top + 16), (cx + 40, body_top + 44)], TIN_DARK, w=8)

    # body
    pen.rrect((cx - 38, body_top, cx + 38, body_bot), 14, TIN)
    pen.rrect((cx - 37, body_top + 26, cx + 37, body_top + 36), 2, accent, ow=2)
    for rx, ry in ((cx - 30, body_top + 9), (cx + 30, body_top + 9), (cx - 30, body_bot - 9), (cx + 30, body_bot - 9)):
        pen.circle(rx, ry, 3, TIN_LIGHT, ow=1.5)
    if boss:
        pen.poly(star(cx, body_top + 31, 14, 6), GOLD, ow=2.5)
    else:
        pen.circle(cx, body_top + 31, 7, TIN_LIGHT, ow=2)

    # neck + head
    hy = body_top - 48 + (2 if pose == "hurt" else 0)
    hx = cx - 4
    pen.rrect((hx - 8, hy + 40, hx + 8, body_top + 4), 3, TIN_DARK)
    pen.rrect((hx - 30, hy, hx + 30, hy + 44), 12, TIN)
    # antenna
    if boss:
        for ax, ah in ((hx - 16, 14), (hx, 22), (hx + 16, 14)):
            pen.line([(ax, hy), (ax, hy - ah)], OUTLINE, 3)
            pen.circle(ax, hy - ah - 4, 6, accent)
    else:
        pen.line([(hx + 4, hy), (hx + 4, hy - 14)], OUTLINE, 3)
        pen.circle(hx + 4, hy - 18, 6, accent)
    # visor and eyes, looking left
    pen.rrect((hx - 24, hy + 10, hx + 22, hy + 30), 8, VISOR)
    if pose == "hurt":
        for ex in (hx - 14, hx + 8):
            pen.line([(ex - 5, hy + 16), (ex + 5, hy + 20), (ex - 5, hy + 24)], accent, 3)
    else:
        for ex in (hx - 14, hx + 8):
            pen.rrect((ex - 6, hy + 15, ex + 4, hy + 25), 3, accent, ow=0)
            pen.circle(ex - 3, hy + 17, 1.6, WHITE, ow=0)
        if boss:  # cross eyebrows
            pen.line([(hx - 22, hy + 6), (hx - 6, hy + 11)], OUTLINE, 4)
            pen.line([(hx + 2, hy + 11), (hx + 18, hy + 6)], OUTLINE, 4)
    # grille mouth
    for gx in range(-12, 13, 6):
        pen.line([(hx + gx, hy + 34), (hx + gx, hy + 39)], TIN_DARK, 2.5)

    # front arm with a pincer hand (left)
    if pose == "attack":
        hand = (cx - 70, body_top + 20)
    elif pose == "hurt":
        hand = (cx - 44, body_top - 6)
    else:
        hand = (cx - 48, body_top + 40)
    pen.limb([(cx - 30, body_top + 16), hand], TIN_DARK, w=8)
    hxh, hyh = hand
    pen.poly([(hxh, hyh - 2), (hxh - 14, hyh - 10), (hxh - 10, hyh - 2)], TIN, ow=2.5)
    pen.poly([(hxh, hyh + 2), (hxh - 14, hyh + 10), (hxh - 10, hyh + 2)], TIN, ow=2.5)
    pen.circle(hxh, hyh, 6, TIN_DARK, ow=2.5)
    if pose == "attack":
        for a in (150, 180, 210):
            ra = math.radians(a)
            pen.line([(hxh - 8 + 14 * math.cos(ra), hyh + 14 * math.sin(ra)),
                      (hxh - 8 + 24 * math.cos(ra), hyh + 24 * math.sin(ra))], OUTLINE, 3)

    img = pen.done()
    if pose == "hurt":
        img = tint_white(img, 0.45)
    return img


# ---------------------------------------------------------------- coin
def draw_coin(squash=1.0, size=32):
    pen = Pen(size, size)
    k = size / 32
    pen.k = k
    w = 13 * squash
    pen.ellipse((16 - w, 3, 16 + w, 29), GOLD, ow=2.2)
    if squash > 0.5:
        pen.ellipse((16 - w * 0.7, 7, 16 + w * 0.7, 25), GOLD_LIGHT, ow=0)
        pts = [(16 + (x - 16) * squash, y) for x, y in star(16, 16.5, 7, 3)]
        pen.poly(pts, GOLD_DARK, ow=0)
    return pen.done()


# ---------------------------------------------------------------- icons
def icon_base(pen, colour):
    pen.circle(32, 32, 28, colour, ow=3.5)
    pen.circle(32, 32, 22, None, ow=0)


def draw_icon(kind, size=64):
    pen = Pen(size, size)
    pen.k = size / 64
    if kind == "ground_pound":
        pen.circle(32, 32, 28, RED, ow=3.5)
        pen.rrect((14, 46, 50, 52), 2, "#8A5A3B", ow=2.5)
        for x0, x1 in ((8, 14), (50, 56)):
            pen.line([(x0, 44), (x1, 40)], WHITE, 3)
        pen.rrect((20, 18, 44, 44), 8, "#8D5A3B", ow=3)
        for fx in (26, 32, 38):
            pen.line([(fx, 20), (fx, 30)], OUTLINE, 2)
        pen.rrect((22, 8, 42, 20), 3, RED_DARK, ow=3)
    elif kind == "blur_rush":
        pen.circle(32, 32, 28, BLUE, ow=3.5)
        for y, x0 in ((22, 8), (32, 6), (42, 10)):
            pen.line([(x0, y), (x0 + 14, y)], WHITE, 3)
        pen.poly(bolt_shape(36, 32, 20), YELLOW, ow=3)
    elif kind == "zap_drone":
        pen.circle(32, 32, 28, GREEN, ow=3.5)
        pen.line([(16, 16), (48, 16)], OUTLINE, 3.5)
        pen.line([(32, 16), (32, 22)], OUTLINE, 3.5)
        pen.rrect((18, 21, 46, 35), 7, TIN, ow=3)
        pen.circle(37, 28, 4, "#9FE7FF", ow=2)
        pen.poly(bolt_shape(32, 46, 10), YELLOW, ow=2.5)
    elif kind == "bubble_shield":
        pen.circle(32, 32, 28, "#7FD3F5", ow=3.5)
        pen.circle(32, 32, 17, "#CFF2FF", ow=3)
        pen.d.arc(pen.box((20, 20, 44, 44)), 200, 260, fill=WHITE, width=pen.lw(4))
        pen.circle(39, 25, 2.5, WHITE, ow=0)
    elif kind == "magnet_hands":
        pen.circle(32, 32, 28, "#F7D046", ow=3.5)
        pen.d.arc(pen.box((16, 14, 48, 46)), 180, 360, fill=OUTLINE, width=pen.lw(16))
        pen.d.arc(pen.box((18, 16, 46, 44)), 180, 360, fill=RED, width=pen.lw(10))
        pen.rrect((16, 28, 26, 42), 1, RED, ow=2.5)
        pen.rrect((38, 28, 48, 42), 1, RED, ow=2.5)
        pen.rrect((16, 38, 26, 46), 1, TIN_LIGHT, ow=2.5)
        pen.rrect((38, 38, 48, 46), 1, TIN_LIGHT, ow=2.5)
    elif kind == "power":
        pen.circle(32, 32, 28, "#FF9B85", ow=3.5)
        pen.rrect((18, 20, 44, 46), 9, "#F2C19E", ow=3)
        for fx in (25, 31, 37):
            pen.line([(fx, 22), (fx, 32)], OUTLINE, 2)
        pen.rrect((14, 30, 24, 42), 4, "#F2C19E", ow=3)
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
        pen.poly([(18, 44), (18, 26), (30, 26), (34, 36), (48, 40), (48, 46), (18, 46)], RED, ow=3)
        pen.rrect((16, 44, 50, 49), 2, WHITE, ow=2.5)
        for y in (22, 30, 38):
            pen.line([(6, y), (13, y)], WHITE, 3)
    return pen.done()


# ---------------------------------------------------------------- background
def draw_background(w=1280, h=720):
    random.seed(7)
    img = Image.new("RGBA", (w, h))
    top = tuple(int(SKY_TOP[i:i + 2], 16) for i in (1, 3, 5))
    low = tuple(int(SKY_LOW[i:i + 2], 16) for i in (1, 3, 5))
    px = ImageDraw.Draw(img)
    for y in range(h):
        t = y / h
        px.line([(0, y), (w, y)], fill=tuple(int(top[i] + (low[i] - top[i]) * t) for i in range(3)))
    pen = Pen(w, h)
    pen.img.paste(img.resize((w * S, h * S)))
    # sun
    pen.circle(1130, 110, 52, "#FFE066", ow=0)
    pen.circle(1130, 110, 40, "#FFF3B0", ow=0)
    # clouds
    for cx, cy, s in ((180, 110, 1.0), (560, 70, 0.8), (880, 150, 1.1), (1240, 230, 0.7)):
        for dx, dy, r in ((-40, 10, 26), (-10, -8, 34), (28, 4, 28), (56, 14, 20)):
            pen.circle(cx + dx * s, cy + dy * s, r * s, WHITE, ow=0)
    # far hills
    pen.circle(240, 640, 330, HILL, ow=3)
    pen.circle(820, 700, 360, HILL, ow=3)
    pen.circle(1260, 620, 280, "#7CC75B", ow=3)
    # pine trees on the hills
    for tx, ty, s in ((70, 420, 1.0), (130, 400, 1.2), (980, 400, 1.1), (1050, 420, 0.9), (1190, 370, 1.0)):
        pen.rrect((tx - 6 * s, ty, tx + 6 * s, ty + 30 * s), 2, TRUNK)
        for i, (wdt, yy) in enumerate(((40, 10), (32, -20), (22, -46))):
            pen.poly([(tx - wdt * s, ty + yy * s), (tx + wdt * s, ty + yy * s), (tx, ty + (yy - 42) * s)], TREE)
    # ground
    pen.rrect((-20, 560, w + 20, h + 20), 0, GRASS, ow=3)
    pen.rrect((-20, 660, w + 20, h + 20), 0, GRASS_DARK, ow=0)
    for _ in range(70):
        gx, gy = random.uniform(0, w), random.uniform(590, 700)
        pen.line([(gx, gy), (gx - 3, gy - 8)], GRASS_DARK, 2.5)
        pen.line([(gx + 4, gy), (gx + 6, gy - 7)], GRASS_DARK, 2.5)
    # tents
    for tx, ty, col, dark in ((300, 560, ORANGE, "#D66A24"), (470, 566, "#9B5DE5", "#7440B8")):
        pen.poly([(tx - 80, ty), (tx + 80, ty), (tx, ty - 110)], col, ow=3.5)
        pen.poly([(tx - 24, ty), (tx + 24, ty), (tx, ty - 60)], dark, ow=3)
        pen.line([(tx, ty - 110), (tx, ty - 126)], OUTLINE, 3)
    # flag pole with a cape flag
    pen.line([(1100, 560), (1100, 330)], OUTLINE, 7)
    pen.line([(1100, 560), (1100, 330)], TIN_LIGHT, 3)
    pen.circle(1100, 326, 7, GOLD)
    pen.poly([(1103, 340), (1190, 352), (1172, 378), (1196, 402), (1103, 398)], RED, ow=3)
    pen.poly(star(1138, 370, 14, 6), YELLOW, ow=2.5)
    # training dummy and log bench
    pen.rrect((680, 520, 860, 546), 12, TRUNK, ow=3)
    pen.circle(686, 533, 12, "#C49A6C", ow=3)
    pen.rrect((700, 546, 714, 566), 2, TRUNK, ow=3)
    pen.rrect((826, 546, 840, 566), 2, TRUNK, ow=3)
    return pen.done()


# ---------------------------------------------------------------- UI
def draw_button(state, w=96, h=48):
    base = {"normal": "#FFC93C", "hover": "#FFD866", "pressed": "#E8A81F", "disabled": "#C9CED6"}[state]
    shade = {"normal": "#E09A1E", "hover": "#E8A81F", "pressed": "#C9860F", "disabled": "#9AA1AC"}[state]
    pen = Pen(w, h)
    dy = 3 if state == "pressed" else 0
    pen.rrect((2, 5, w - 2, h - 2), 12, shade, ow=3)
    pen.rrect((2, 2 + dy, w - 2, h - 7 + dy), 12, base, ow=3)
    pen.rrect((10, 7 + dy, w - 10, 12 + dy), 3, "#FFFFFF66", ow=0)
    return pen.done()


def draw_panel(w=96, h=96):
    pen = Pen(w, h)
    pen.rrect((3, 3, w - 3, h - 3), 16, "#FFF8E7", ow=4)
    pen.rrect((10, 10, w - 10, h - 10), 10, None, ow=2, outline="#F1E2BE")
    return pen.done()


def draw_bar(kind, w=200, h=24):
    pen = Pen(w, h)
    if kind == "under":
        pen.rrect((1.5, 1.5, w - 1.5, h - 1.5), h / 2 - 1, "#3A3F55", ow=3)
    elif kind == "frame":
        pen.rrect((1.5, 1.5, w - 1.5, h - 1.5), h / 2 - 1, None, ow=3)
        pen.rrect((8, 5, w - 8, 8), 2, "#FFFFFF55", ow=0)
    else:
        col = {"fill_hero": "#3DBE6B", "fill_robot": "#E8423F", "fill_boss": "#9B5DE5"}[kind]
        pen.rrect((1.5, 1.5, w - 1.5, h - 1.5), h / 2 - 1, col, ow=0)
        pen.rrect((6, 4, w - 6, 9), 3, "#FFFFFF55", ow=0)
    return pen.done()


def draw_ring(kind, size=80):
    pen = Pen(size, size)
    if kind == "under":
        pen.d.ellipse(pen.box((4, 4, size - 4, size - 4)), outline="#2B234066", width=pen.lw(8))
    else:
        pen.d.ellipse(pen.box((4, 4, size - 4, size - 4)), outline="#FFE066", width=pen.lw(8))
    return pen.done()


# ---------------------------------------------------------------- run
def main():
    for cls in CLASSES:
        frames = []
        for pose in ("idle", "attack", "hurt"):
            pair = [draw_hero(cls, pose, f) for f in (0, 1)]
            save(sheet(pair), f"heroes/hero_{cls}_{pose}.png")
            frames += pair
        save(sheet(frames), f"heroes/hero_{cls}_sheet.png")

    for name, col in ROBOT_ACCENTS.items():
        for boss in (False, True):
            frames = [draw_robot(col, "idle", 0, boss), draw_robot(col, "idle", 1, boss),
                      draw_robot(col, "attack", 0, boss), draw_robot(col, "hurt", 0, boss),
                      draw_robot(col, "broken", 0, boss)]
            prefix = "boss" if boss else "robot"
            save(sheet(frames), f"robots/{prefix}_{name}_sheet.png")

    save(draw_coin(), "items/coin.png")
    save(sheet([draw_coin(s) for s in (1.0, 0.6, 0.15, 0.6)]), "items/coin_spin_sheet.png")

    for kind in ("ground_pound", "blur_rush", "zap_drone", "bubble_shield", "magnet_hands",
                 "power", "toughness", "speed"):
        save(draw_icon(kind), f"icons/icon_{kind}.png")

    save(draw_background(), "background/camp_background.png")

    for st in ("normal", "hover", "pressed", "disabled"):
        save(draw_button(st), f"ui/button_{st}.png")
    save(draw_panel(), "ui/panel.png")
    for kind in ("under", "frame", "fill_hero", "fill_robot", "fill_boss"):
        save(draw_bar(kind), f"ui/healthbar_{kind}.png")
    save(draw_ring("under"), "ui/cooldown_ring_under.png")
    save(draw_ring("fill"), "ui/cooldown_ring_fill.png")


if __name__ == "__main__":
    main()
