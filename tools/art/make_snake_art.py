"""Start menu box picture for game 2, Snake.

A little garden board, like the one in the game: a chequered lawn, a green
snake curling round and a red apple. Original art in the same flat,
outlined storybook style as make_art.py.

Run from the repository root:
    python3 tools/art/make_snake_art.py
Output: game/assets/images/ui/snake_box.png (608 x 360, twice the box size
so it stays sharp at larger window sizes).
"""
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(__file__))
from make_art import OUTLINE, save  # noqa: E402

S = 4  # supersampling factor, shrunk at the end for smooth edges
W, H = 608, 360
CELL = 38

GRASS_LIGHT = "#8CCB5E"
GRASS_DARK = "#7AB850"
SNAKE = "#3E9E4A"
SNAKE_LIGHT = "#6CC46A"
SNAKE_BELLY = "#E8D36A"
APPLE = "#D9483B"
APPLE_LIGHT = "#F07A6A"
LEAF = "#3E8E4A"
STEM = "#64402A"

# The snake's cells, head first (columns and rows of the board).
BODY = [(10, 4), (9, 4), (8, 4), (7, 4), (6, 4), (5, 4), (4, 4), (4, 5),
        (4, 6), (5, 6), (6, 6), (7, 6), (8, 6), (9, 6), (10, 6), (11, 6),
        (12, 6), (12, 5)]
APPLE_CELL = (13, 4)


def main():
    img = Image.new("RGBA", (W * S, H * S), GRASS_LIGHT)
    d = ImageDraw.Draw(img)
    cols, rows = W // CELL + 1, H // CELL + 1
    for x in range(cols):
        for y in range(rows):
            if (x + y) % 2:
                d.rectangle(box(x, y, 0), fill=GRASS_DARK)

    # The body: rounded squares joined by bridges, so it reads as one shape.
    for (ax, ay), (bx, by) in zip(BODY, BODY[1:]):
        join = (min(ax, bx), min(ay, by), max(ax, bx), max(ay, by))
        d.rounded_rectangle(span(join, 5), radius=12 * S, fill=OUTLINE)
    for i, (x, y) in enumerate(reversed(BODY)):
        d.rounded_rectangle(box(x, y, 3), radius=12 * S, fill=OUTLINE)
    for (ax, ay), (bx, by) in zip(BODY, BODY[1:]):
        join = (min(ax, bx), min(ay, by), max(ax, bx), max(ay, by))
        d.rounded_rectangle(span(join, 8), radius=10 * S, fill=SNAKE)
    for i, (x, y) in enumerate(BODY):
        colour = SNAKE_LIGHT if i % 2 == 0 else SNAKE
        d.rounded_rectangle(box(x, y, 6), radius=10 * S, fill=colour)
        d.ellipse(box(x, y, 14), fill=SNAKE_BELLY if i % 3 == 0 else colour)

    # The head looks right, towards the apple.
    hx, hy = BODY[0]
    d.rounded_rectangle(box(hx, hy, 2), radius=14 * S, fill=OUTLINE)
    d.rounded_rectangle(box(hx, hy, 5), radius=12 * S, fill=SNAKE_LIGHT)
    for ey in (0.3, 0.7):
        cx, cy = (hx + 0.66) * CELL, (hy + ey) * CELL
        circle(d, cx, cy, 6, "#FFFFFF")
        circle(d, cx + 2, cy, 3, OUTLINE)
    # A little forked tongue.
    tx, ty = (hx + 1) * CELL, (hy + 0.5) * CELL
    d.line([p(tx, ty), p(tx + 9, ty)], fill=APPLE, width=3 * S)
    d.line([p(tx + 9, ty), p(tx + 14, ty - 4)], fill=APPLE, width=2 * S)
    d.line([p(tx + 9, ty), p(tx + 14, ty + 4)], fill=APPLE, width=2 * S)

    # The apple.
    ax, ay = (APPLE_CELL[0] + 0.5) * CELL, (APPLE_CELL[1] + 0.55) * CELL
    circle(d, ax, ay, 15, OUTLINE)
    circle(d, ax, ay, 12, APPLE)
    circle(d, ax - 4, ay - 4, 4, APPLE_LIGHT)
    d.line([p(ax, ay - 12), p(ax + 2, ay - 20)], fill=STEM, width=3 * S)
    d.ellipse([p(ax + 2, ay - 22), p(ax + 13, ay - 15)], fill=LEAF, outline=OUTLINE, width=S)

    save(img.resize((W, H), Image.LANCZOS), os.path.join("ui", "snake_box.png"))


def p(x, y):
    return (x * S, y * S)


def box(x, y, inset):
    return [p(x * CELL + inset, y * CELL + inset), p((x + 1) * CELL - inset, (y + 1) * CELL - inset)]


def span(join, inset):
    x0, y0, x1, y1 = join
    return [p(x0 * CELL + inset, y0 * CELL + inset), p((x1 + 1) * CELL - inset, (y1 + 1) * CELL - inset)]


def circle(d, cx, cy, r, fill):
    d.ellipse([p(cx - r, cy - r), p(cx + r, cy + r)], fill=fill)


if __name__ == "__main__":
    main()
