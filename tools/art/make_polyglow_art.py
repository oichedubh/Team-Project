"""Start menu box picture for game 6, Polyglow.

A corner of the board as it looks in the game: the seven neon shapes on their
dark squares, with a beam going off along the middle row. The board fills the
picture, and the box's name bar covers the bottom third. Original art, drawn
from simple shapes in the same colours as game/scripts/polyglow_board.gd.

Run from the repository root:
    python3 tools/art/make_polyglow_art.py
Output: game/assets/images/ui/polyglow_box.png (608 x 360, twice the box size
so it stays sharp at larger window sizes).
"""
import math
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
from make_art import save  # noqa: E402

S = 3  # supersampling factor, shrunk at the end for smooth edges
W, H = 608, 360
CELL = 84
FLOOR, SQUARE, LINE = (6, 5, 17), (15, 13, 34), (39, 33, 80)
# Circle, lens, triangle, square, pentagon, hexagon, septagon.
COLOURS = [(255, 58, 76), (255, 148, 51), (255, 229, 59), (61, 255, 116), (53, 195, 255), (90, 98, 255), (228, 107, 255)]
ROWS = ["5204613", "1634052", "3140625", "4315260", "2561403"]
BEAM_ROW = 1


def polygon(cx, cy, r, sides, turn=-math.pi / 2):
    return [(cx + r * math.cos(turn + math.tau * i / sides), cy + r * math.sin(turn + math.tau * i / sides)) for i in range(sides)]


def outline(kind, x, y, r):
    if kind == 0:
        return polygon(x, y, r * 0.95, 48)
    if kind == 1:
        half = math.radians(58.3)
        big = r * 1.14 / math.sin(half)
        points = []
        for side in (1, -1):
            for i in range(20):
                a = -half + 2 * half * i / 20 + (0 if side > 0 else math.pi)
                points.append((x - side * big * math.cos(half) + big * math.cos(a), y + big * math.sin(a)))
        return points
    if kind == 2:
        return polygon(x, y + r * 0.18, r * 1.16, 3)
    if kind == 3:
        return polygon(x, y, r * 1.2, 4, math.pi / 4)
    return polygon(x, y, r * 1.04, kind + 1)


def main():
    img = Image.new("RGB", (W * S, H * S), FLOOR)
    d = ImageDraw.Draw(img)

    def up(points):
        return [(x * S, y * S) for x, y in points]

    def loop(points, colour, width):
        d.line(up(points + points[:2]), fill=colour, width=round(width * S), joint="curve")

    left = (W - 7 * CELL) / 2
    for row, kinds in enumerate(ROWS):
        for column, mark in enumerate(kinds):
            kind = int(mark)
            colour = COLOURS[kind]
            x, y = left + (column + 0.5) * CELL, 6 + (row + 0.5) * CELL
            d.rectangle([(x - CELL / 2 + 1) * S, (y - CELL / 2 + 1) * S, (x + CELL / 2 - 1) * S, (y + CELL / 2 - 1) * S], fill=SQUARE, outline=LINE, width=S)
            r = CELL * 0.36
            points = outline(kind, x, y, r)
            d.polygon(up(points), fill=tuple(round(f + (c - f) * 0.3) for f, c in zip(FLOOR, colour)))
            loop(points, colour, 4)

    y = 6 + (BEAM_ROW + 0.5) * CELL
    d.rectangle([0, (y - 5) * S, W * S, (y + 5) * S], fill=(235, 255, 250))

    small = img.resize((W, H), Image.LANCZOS)
    glow = small.filter(ImageFilter.GaussianBlur(8))
    save(ImageChops.add(small, glow.point(lambda v: round(max(0, v - 16) * 0.75))).convert("RGBA"), os.path.join("ui", "polyglow_box.png"))


if __name__ == "__main__":
    main()
