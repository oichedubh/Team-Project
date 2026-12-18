"""Start menu box picture for game 4, Runestack.

A peek into the runestone well, like the one in the game: carved, bevelled
stones in seven gem colours stacked in a dark stone well, one row glowing as
it clears and a stone falling in from above with its ghost outline below.
Original art in the same flat, outlined storybook style as make_art.py, and
the same colours and runes as game/scripts/runestack_board.gd.

Run from the repository root:
    python3 tools/art/make_runestack_art.py
Output: game/assets/images/ui/runestack_box.png (608 x 360, twice the box
size so it stays sharp at larger window sizes).
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
from make_art import OUTLINE, save  # noqa: E402

S = 4  # supersampling factor, shrunk at the end for smooth edges
W, H = 608, 360
CELL = 40

BACK = "#0E0F1C"
WELL = "#15172A"
WELL_LINE = "#1F2340"
FRAME = "#4A4658"
FRAME_LIGHT = "#6B667D"
GLOW = (255, 242, 191)

# Same order as RunestackRules.SHAPES: amber, rose quartz, jade, lapis,
# copper, amethyst, moonstone.
COLOURS = ["#E8A33C", "#D4607E", "#3FAE7F", "#4D6ED6", "#C0612F", "#9560CC", "#B8C4D0"]
RUNES = [
    [((0.5, 0.15), (0.5, 0.85)), ((0.5, 0.35), (0.75, 0.2)), ((0.5, 0.55), (0.75, 0.4))],
    [((0.25, 0.25), (0.75, 0.75)), ((0.75, 0.25), (0.25, 0.75))],
    [((0.25, 0.8), (0.5, 0.2)), ((0.5, 0.2), (0.75, 0.8)), ((0.35, 0.55), (0.65, 0.55))],
    [((0.3, 0.15), (0.3, 0.85)), ((0.3, 0.2), (0.7, 0.45)), ((0.7, 0.45), (0.3, 0.7))],
    [((0.5, 0.15), (0.5, 0.85)), ((0.25, 0.4), (0.5, 0.15)), ((0.75, 0.4), (0.5, 0.15))],
    [((0.5, 0.15), (0.8, 0.5)), ((0.8, 0.5), (0.5, 0.85)), ((0.5, 0.85), (0.2, 0.5)), ((0.2, 0.5), (0.5, 0.15))],
    [((0.35, 0.15), (0.35, 0.85)), ((0.65, 0.15), (0.65, 0.85)), ((0.35, 0.5), (0.65, 0.5))],
]

# The well: 10 columns wide, its left edge at x = 104. The stack sits high so
# the start menu's caption strip (over the bottom third) doesn't hide it.
WELL_X, WELL_Y = 104, 0
COLS, ROWS = 10, 9
# Settled stones, bottom row last: a kind number, or "." for empty.
STACK = [
    "..........",
    ".......2..",
    "5....3322.",
    "55.443300.",
    "0000000000",  # the glowing row, about to clear
    "6611.15544",
    "6611015544",
    "3302211.66",
    "4455066231",
]
GLOW_ROW = 4
FALLING = (2, [(3, -1), (2, 0), (3, 0), (4, 0)])  # an Arch dropping in
GHOST = [(3, 1), (2, 2), (3, 2), (4, 2)]


def main():
    img = Image.new("RGBA", (W * S, H * S), BACK)
    d = ImageDraw.Draw(img)

    # Soft torchlight glows either side of the well.
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    g = ImageDraw.Draw(glow)
    for cx in (52, W - 52):
        g.ellipse([p(cx - 70, 60), p(cx + 70, 240)], fill=(255, 170, 70, 70))
    glow = glow.filter(ImageFilter.GaussianBlur(40 * S))
    img.alpha_composite(glow)
    d = ImageDraw.Draw(img)
    for cx in (52, W - 52):
        torch(d, cx, 150)

    # The well and its stone frame.
    x0, x1 = WELL_X, WELL_X + COLS * CELL
    d.rectangle([p(x0 - 16, -10), p(x1 + 16, H + 10)], fill=OUTLINE)
    d.rectangle([p(x0 - 13, -10), p(x1 + 13, H + 10)], fill=FRAME_LIGHT)
    d.rectangle([p(x0 - 9, -10), p(x1 + 13, H + 10)], fill=FRAME)
    d.rectangle([p(x0 - 3, -10), p(x1 + 3, H + 10)], fill=OUTLINE)
    d.rectangle([p(x0, -10), p(x1, H + 10)], fill=WELL)
    for c in range(1, COLS):
        d.line([p(x0 + c * CELL, 0), p(x0 + c * CELL, H)], fill=WELL_LINE, width=S)
    for r in range(1, ROWS):
        d.line([p(x0, r * CELL), p(x1, r * CELL)], fill=WELL_LINE, width=S)

    for r, row in enumerate(STACK):
        for c, ch in enumerate(row):
            if ch != ".":
                stone(d, c, r, int(ch))

    # The glow on the row about to clear.
    over = Image.new("RGBA", img.size, (0, 0, 0, 0))
    o = ImageDraw.Draw(over)
    o.rectangle([p(x0, GLOW_ROW * CELL), p(x1, (GLOW_ROW + 1) * CELL)], fill=GLOW + (150,))
    for i in range(14):  # little sparkles
        sx = x0 + 14 + i * 28.5
        sy = GLOW_ROW * CELL + (6 if i % 2 else CELL - 8)
        o.ellipse([p(sx - 3, sy - 3), p(sx + 3, sy + 3)], fill=(255, 255, 255, 230))
    img.alpha_composite(over)
    d = ImageDraw.Draw(img)

    # The ghost outline where the falling stone will land.
    kind, cells = FALLING
    for c, r in GHOST:
        d.rectangle(cell_box(c, r, 4), outline=COLOURS[kind], width=2 * S)
    for c, r in cells:
        stone(d, c, r, kind)

    save(img.resize((W, H), Image.LANCZOS), os.path.join("ui", "runestack_box.png"))


def stone(d, c, r, kind):
    """One carved runestone square: bevelled block, outline and rune."""
    colour = COLOURS[kind]
    x, y = WELL_X + c * CELL, WELL_Y + r * CELL
    bevel = CELL * 0.13
    d.rectangle([p(x, y), p(x + CELL, y + CELL)], fill=OUTLINE)
    x, y, s = x + 2, y + 2, CELL - 4
    d.rectangle([p(x, y), p(x + s, y + s)], fill=shade(colour, -0.35))
    d.polygon([p(x, y), p(x + s, y), p(x + s - bevel, y + bevel), p(x + bevel, y + bevel),
               p(x + bevel, y + s - bevel), p(x, y + s)], fill=shade(colour, 0.35))
    fx, fy, fs = x + bevel, y + bevel, s - 2 * bevel
    d.rectangle([p(fx, fy), p(fx + fs, fy + fs)], fill=colour)
    for (ax, ay), (bx, by) in RUNES[kind]:
        a, b = (fx + ax * fs, fy + ay * fs), (fx + bx * fs, fy + by * fs)
        d.line([p(a[0], a[1] + 1), p(b[0], b[1] + 1)], fill=shade(colour, 0.3), width=3 * S)
        d.line([p(*a), p(*b)], fill=shade(colour, -0.45), width=3 * S)


def torch(d, cx, cy):
    """A wall torch: wooden handle, iron cup and a flame."""
    d.rectangle([p(cx - 5, cy), p(cx + 5, cy + 60)], fill=OUTLINE)
    d.rectangle([p(cx - 3, cy + 2), p(cx + 3, cy + 58)], fill="#7A4A2A")
    d.polygon([p(cx - 14, cy - 6), p(cx + 14, cy - 6), p(cx + 8, cy + 8), p(cx - 8, cy + 8)], fill=OUTLINE)
    d.polygon([p(cx - 11, cy - 4), p(cx + 11, cy - 4), p(cx + 6, cy + 6), p(cx - 6, cy + 6)], fill="#75736D")
    d.ellipse([p(cx - 14, cy - 40), p(cx + 14, cy - 2)], fill=OUTLINE)
    d.ellipse([p(cx - 11, cy - 36), p(cx + 11, cy - 4)], fill="#FF8A3D")
    d.ellipse([p(cx - 6, cy - 26), p(cx + 6, cy - 6)], fill="#FFD15C")


def shade(hex_colour, amount):
    """Lighten (amount > 0) or darken (amount < 0) a #RRGGBB colour."""
    rgb = [int(hex_colour[i:i + 2], 16) for i in (1, 3, 5)]
    if amount > 0:
        rgb = [round(v + (255 - v) * amount) for v in rgb]
    else:
        rgb = [round(v * (1 + amount)) for v in rgb]
    return tuple(rgb)


def cell_box(c, r, inset):
    x, y = WELL_X + c * CELL, WELL_Y + r * CELL
    return [p(x + inset, y + inset), p(x + CELL - inset, y + CELL - inset)]


def p(x, y):
    return (x * S, y * S)


if __name__ == "__main__":
    main()
