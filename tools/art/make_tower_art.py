"""Start menu box picture for game 5, The Tower.

The play area as it looks in the game: the eight-sided tower with its glowing
core inside the dashed range ring, shapes closing in and one bursting apart.
Everything sits in the top two thirds, because the box's name bar covers the
bottom third. Original art, drawn from simple shapes.

Run from the repository root:
    python3 tools/art/make_tower_art.py
Output: game/assets/images/ui/tower_box.png (608 x 360, twice the box size
so it stays sharp at larger window sizes).
"""
import math
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
from make_art import save  # noqa: E402

S = 3  # supersampling factor, shrunk at the end for smooth edges
W, H = 608, 360
CX, CY = 304, 128
FLOOR = (13, 16, 38)
TOWER = (125, 240, 208)
RING = (90, 104, 184)
DRIFTER, DART, BRUTE = (255, 154, 77), (255, 224, 102), (192, 123, 255)
BOSS, BOLT = (255, 77, 109), (217, 255, 243)


def polygon(cx, cy, r, sides, turn=0.0, inner=None):
    points = []
    for i in range(sides):
        radius = r if inner is None or i % 2 == 0 else inner
        a = turn + math.tau * i / sides
        points.append(((cx + radius * math.cos(a)) * S, (cy + radius * math.sin(a)) * S))
    return points


def main():
    random.seed(5)
    img = Image.new("RGB", (W * S, H * S), FLOOR)
    d = ImageDraw.Draw(img)
    for _ in range(80):
        x, y = random.uniform(0, W) * S, random.uniform(0, H) * S
        d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(66, 72, 118))

    def shape(points, colour, width=4):
        fill = tuple(round(f + (c - f) * 0.2) for f, c in zip(FLOOR, colour))
        d.polygon(points, fill=fill)
        d.line(points + points[:2], fill=colour, width=width * S, joint="curve")

    def dot(x, y, r, colour):
        d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=colour)

    ring = 108
    for i in range(30):
        a = 360 * i / 30
        d.arc([(CX - ring) * S, (CY - ring) * S, (CX + ring) * S, (CY + ring) * S], a, a + 7.5, fill=RING, width=3 * S)

    shape(polygon(CX, CY, 38, 8, math.pi / 8), TOWER, 4)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        shape(polygon(CX + 38 * math.cos(a), CY + 38 * math.sin(a), 8, 16), TOWER, 3)
    dot(CX, CY, 12, (60, 120, 112))
    dot(CX, CY, 7, (235, 255, 250))

    shape(polygon(120, 62, 18, 4, 0.5), DRIFTER)
    shape(polygon(66, 170, 18, 4, 1.0), DRIFTER)
    shape(polygon(480, 200, 26, 6, 0.3), BRUTE)
    shape(polygon(480, 200, 12, 6, 0.3), BRUTE, 3)
    shape(polygon(530, 74, 44, 16, 0.2, 31), BOSS)
    shape(polygon(530, 74, 16, 4, 0.4), BOSS)
    a = math.atan2(CY - 208, CX - 160)
    dart = [(26, 0), (-16, 14), (-6, 0), (-16, -14)]
    shape([((160 + x * math.cos(a) - y * math.sin(a)) * S, (208 + x * math.sin(a) + y * math.cos(a)) * S) for x, y in dart], DART)

    # Bolts on their way out, and a Drifter bursting where one landed.
    for x, y in ((372, 112), (418, 102)):
        dot(x, y, 6, BOLT)
        d.line([((x - 24) * S, (y + 5.5) * S), (x * S, y * S)], fill=(110, 140, 150), width=5 * S)
        dot(x, y, 6, BOLT)
    for i in range(11):
        a = math.tau * i / 11 + 0.2
        r = 16 + 12 * random.random()
        x, y = 218 + r * math.cos(a), 62 + r * math.sin(a)
        d.rectangle([(x - 4) * S, (y - 4) * S, (x + 4) * S, (y + 4) * S], fill=DRIFTER)

    small = img.resize((W, H), Image.LANCZOS)
    glow = small.filter(ImageFilter.GaussianBlur(9)).point(lambda v: round(v * 0.8))
    base = Image.new("RGB", (W, H), tuple(round(c * 0.8) for c in FLOOR))
    save(ImageChops.add(small, ImageChops.subtract(glow, base)).convert("RGBA"), os.path.join("ui", "tower_box.png"))


if __name__ == "__main__":
    main()
