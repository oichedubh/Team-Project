"""Start menu box picture for game 3, Brick Smash.

The play area as it looks in the game: rows of coloured bricks with a few
knocked out and shattering, the white ball flying up and the gold paddle below.
Everything sits in the top two thirds, because the box's name bar covers
the bottom third. Original art in the same flat, outlined style as make_art.py.

Run from the repository root:
    python3 tools/art/make_bricks_art.py
Output: game/assets/images/ui/bricks_box.png (608 x 360, twice the box size
so it stays sharp at larger window sizes).
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
from make_art import OUTLINE, save  # noqa: E402

S = 4  # supersampling factor, shrunk at the end for smooth edges
W, H = 608, 360

FLOOR = "#1B1B33"
FLOOR_LINE = "#24244A"
WALL = "#6B5A8E"
WALL_LIGHT = "#9483BD"
ROWS = ["#E5534B", "#F08A3C", "#F2C94C", "#6FCF6A", "#4FB3E8"]
TOUGH_TRIM = "#D8DBE8"
PADDLE = "#F2C94C"
PADDLE_LIGHT = "#FFF1B0"

COLS = 8
BRICK_W, BRICK_H, GAP = 62, 22, 6
LEFT = (W - (COLS * BRICK_W + (COLS - 1) * GAP)) // 2
TOP = 28
# Bricks already broken (row, column), and the one shattering now.
GONE = {(4, 2), (4, 3), (3, 3), (4, 6), (3, 2)}
SHATTER = (2, 3)


def main():
    img = Image.new("RGBA", (W * S, H * S), FLOOR)
    d = ImageDraw.Draw(img)
    for y in range(30, H, 30):
        d.line([p(0, y), p(W, y)], fill=FLOOR_LINE, width=S)
    # Walls on the sides and top.
    d.rectangle([p(0, 0), p(W, 14)], fill=WALL)
    d.rectangle([p(0, 0), p(W, 4)], fill=WALL_LIGHT)
    d.rectangle([p(0, 0), p(14, H)], fill=WALL)
    d.rectangle([p(W - 14, 0), p(W, H)], fill=WALL)
    d.line([p(14, 14), p(W - 14, 14)], fill=OUTLINE, width=3 * S)
    d.line([p(14, 14), p(14, H)], fill=OUTLINE, width=3 * S)
    d.line([p(W - 14, 14), p(W - 14, H)], fill=OUTLINE, width=3 * S)

    for row, colour in enumerate(ROWS):
        for col in range(COLS):
            if (row, col) in GONE or (row, col) == SHATTER:
                continue
            x, y = LEFT + col * (BRICK_W + GAP), TOP + row * (BRICK_H + GAP)
            brick(d, x, y, colour, tough=row == 0)

    # The shattering brick: four pieces flying apart.
    sx = LEFT + SHATTER[1] * (BRICK_W + GAP)
    sy = TOP + SHATTER[0] * (BRICK_H + GAP)
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        cx = sx + BRICK_W / 2 + dx * 22
        cy = sy + BRICK_H / 2 + dy * 10
        d.rounded_rectangle([p(cx - 11, cy - 6), p(cx + 11, cy + 6)], radius=3 * S, fill=ROWS[SHATTER[0]], outline=OUTLINE, width=2 * S)

    # The ball's path: a dotted trail from the paddle up to the gap.
    bx, by = 262, 184
    for i, (tx, ty) in enumerate([(314, 226), (302, 214), (290, 203), (278, 193)]):
        r = 2 + i
        d.ellipse([p(tx - r, ty - r), p(tx + r, ty + r)], fill="#8C8FC8")
    circle(d, bx, by, 13, OUTLINE)
    circle(d, bx, by, 10, "#FFFFFF")
    circle(d, bx - 3, by - 3, 3.5, "#DFE6FF")

    # The paddle.
    px, py, pw, ph = 326, 232, 128, 18
    d.rounded_rectangle([p(px - pw / 2 - 3, py - 3), p(px + pw / 2 + 3, py + ph + 3)], radius=12 * S, fill=OUTLINE)
    d.rounded_rectangle([p(px - pw / 2, py), p(px + pw / 2, py + ph)], radius=10 * S, fill=PADDLE)
    d.rounded_rectangle([p(px - pw / 2 + 10, py + 3), p(px + pw / 2 - 10, py + 7)], radius=2 * S, fill=PADDLE_LIGHT)

    save(img.resize((W, H), Image.LANCZOS), os.path.join("ui", "bricks_box.png"))


def brick(d, x, y, colour, tough=False):
    d.rounded_rectangle([p(x - 2, y - 2), p(x + BRICK_W + 2, y + BRICK_H + 2)], radius=5 * S, fill=OUTLINE)
    d.rounded_rectangle([p(x, y), p(x + BRICK_W, y + BRICK_H)], radius=4 * S, fill=colour)
    d.rectangle([p(x + 4, y + 3), p(x + BRICK_W - 4, y + 7)], fill=lighten(colour, 0.35))
    d.rectangle([p(x + 4, y + BRICK_H - 6), p(x + BRICK_W - 4, y + BRICK_H - 3)], fill=lighten(colour, -0.25))
    if tough:
        d.rounded_rectangle([p(x + 2, y + 2), p(x + BRICK_W - 2, y + BRICK_H - 2)], radius=4 * S, outline=TOUGH_TRIM, width=3 * S)


def lighten(hex_colour, amount):
    r, g, b = (int(hex_colour[i:i + 2], 16) for i in (1, 3, 5))
    if amount >= 0:
        r, g, b = (round(c + (255 - c) * amount) for c in (r, g, b))
    else:
        r, g, b = (round(c * (1 + amount)) for c in (r, g, b))
    return f"#{r:02X}{g:02X}{b:02X}"


def p(x, y):
    return (x * S, y * S)


def circle(d, cx, cy, r, fill):
    d.ellipse([p(cx - r, cy - r), p(cx + r, cy + r)], fill=fill)


if __name__ == "__main__":
    main()
