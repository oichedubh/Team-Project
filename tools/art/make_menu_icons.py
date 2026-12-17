"""Icons for Gatewarden's side menu, the lock badge and the Default attack skill.

Same storybook style as make_art.py (and it reuses its drawing helpers).

Run from the repository root:
    python3 tools/art/make_menu_icons.py
Output: game/assets/images/icons/menu_<id>.png, menu_lock.png and
skill_default_attack.png (64 x 64 each).
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from make_art import (Pen, save, star, sword, GOLD, GOLD_DARK, GOLD_LIGHT,  # noqa: E402
                      STEEL, STEEL_DARK, STEEL_LIGHT, ROYAL, ROYAL_DARK, LEATHER,
                      LEATHER_DARK, RED, WHITE, WOOD, WOOD_DARK, WOOD_LIGHT,
                      PARCHMENT, PARCHMENT_DARK, STONE_DARK, FIRE, FIRE_LIGHT, OUTLINE)

BOOK_RED = "#B8383C"
BOOK_RED_DARK = "#8A2A2E"
SKIN = "#F2C19E"


def icon(kind):
    pen = Pen(64, 64)
    if kind == "combat":
        # Two crossed swords.
        sword(pen, 14, 50, -45, 50)
        sword(pen, 50, 50, -135, 50)
    elif kind == "character":
        # A hero's head and shoulders.
        pen.chord((10, 40, 54, 80), 180, 360, ROYAL, ow=3)
        pen.circle(32, 28, 14, SKIN, ow=3)
        pen.chord((16, 10, 48, 40), 180, 360, STEEL, ow=3)
        pen.circle(27, 30, 2, OUTLINE, ow=0)
        pen.circle(37, 30, 2, OUTLINE, ow=0)
        pen.poly(star(32, 50, 6, 2.5), GOLD, ow=1.5)
    elif kind == "equipment":
        pen.chord((12, 10, 52, 58), 180, 360, STEEL, ow=3.5)
        pen.rrect((12, 32, 52, 46), 3, STEEL, ow=3)
        pen.rrect((18, 36, 46, 41), 2, OUTLINE, ow=0)
        pen.line([(32, 10), (32, 32)], STEEL_DARK, 2.5)
        pen.poly([(30, 10), (34, 10), (40, 2), (28, 4)], RED, ow=2)
    elif kind == "class":
        # Three little banners, one per class colour.
        for x, colour in ((8, STEEL), (24, "#3E8E4A"), (40, "#7A4CC2")):
            pen.line([(x + 1, 6), (x + 1, 58)], WOOD_DARK, 3)
            pen.poly([(x + 2, 8), (x + 16, 8), (x + 16, 34), (x + 9, 29), (x + 2, 34)], colour, ow=2.5)
    elif kind == "mission":
        # A rolled scroll with a red seal.
        pen.rrect((14, 12, 50, 52), 3, PARCHMENT, ow=3)
        pen.ellipse((8, 6, 56, 16), PARCHMENT_DARK, ow=3)
        pen.ellipse((8, 48, 56, 58), PARCHMENT_DARK, ow=3)
        for y in (22, 29, 36):
            pen.line([(20, y), (44, y)], STONE_DARK, 2)
        pen.circle(40, 44, 6, RED, ow=2)
    elif kind == "blacksmith":
        # Anvil and hammer.
        pen.poly([(8, 26), (52, 26), (56, 22), (56, 34), (44, 36), (40, 44), (24, 44), (20, 36), (8, 32)], STEEL_DARK, ow=3)
        pen.rrect((18, 44, 46, 56), 2, STONE_DARK, ow=3)
        pen.line([(30, 6), (46, 22)], WOOD, 5)
        pen.rrect((20, 2, 34, 14), 2, STEEL, ow=2.5)
    elif kind == "professions":
        # A sheaf of wheat.
        for deg in (-22, 0, 22):
            rad = math.radians(deg)
            tx, ty = 32 + math.sin(rad) * 22, 34 - math.cos(rad) * 22
            pen.line([(32, 58), (tx, ty)], GOLD_DARK, 3)
            for i in range(4):
                t = 0.35 + i * 0.18
                cx, cy = 32 + (tx - 32) * (t + 0.35), 58 + (ty - 58) * (t + 0.35)
                pen.ellipse((cx - 4, cy - 6, cx + 4, cy + 6), GOLD, ow=1.5)
        pen.rrect((24, 42, 40, 48), 2, LEATHER, ow=2)
    elif kind == "achievements":
        # A treasure chest.
        pen.rrect((8, 28, 56, 56), 4, WOOD, ow=3)
        pen.chord((8, 10, 56, 46), 180, 360, WOOD_LIGHT, ow=3)
        pen.line([(8, 28), (56, 28)], OUTLINE, 3)
        for x in (18, 46):
            pen.line([(x, 14), (x, 56)], GOLD_DARK, 3)
        pen.rrect((27, 24, 37, 36), 2, GOLD, ow=2)
    elif kind == "glossary":
        # A red book.
        pen.rrect((12, 8, 50, 54), 3, BOOK_RED, ow=3)
        pen.rrect((14, 48, 52, 58), 2, PARCHMENT, ow=2.5)
        pen.line([(18, 8), (18, 50)], BOOK_RED_DARK, 3)
        pen.rrect((24, 18, 44, 26), 2, GOLD, ow=2)
    elif kind == "settings":
        # A cog.
        for i in range(8):
            a = math.radians(i * 45)
            cx, cy = 32 + math.cos(a) * 21, 32 + math.sin(a) * 21
            pen.circle(cx, cy, 6, STEEL, ow=2.5)
        pen.circle(32, 32, 20, STEEL, ow=3)
        pen.circle(32, 32, 8, STEEL_DARK, ow=2.5)
    elif kind == "lock":
        pen.arc((18, 6, 46, 36), 180, 360, STEEL_DARK, 6)
        pen.line([(18, 21), (18, 30)], STEEL_DARK, 6)
        pen.line([(46, 21), (46, 30)], STEEL_DARK, 6)
        pen.rrect((12, 28, 52, 58), 5, GOLD, ow=3)
        pen.circle(32, 40, 4, OUTLINE, ow=0)
        pen.line([(32, 42), (32, 50)], OUTLINE, 3)
    elif kind == "default_attack":
        # A sword swing: blade with a bright slash arc.
        pen.arc((6, 6, 58, 58), 200, 330, FIRE_LIGHT, 7)
        pen.arc((6, 6, 58, 58), 205, 325, WHITE, 3)
        sword(pen, 18, 50, -45, 46)
    return pen.done()


def main():
    for kind in ("combat", "character", "equipment", "class", "mission", "blacksmith",
                 "professions", "achievements", "glossary", "settings", "lock"):
        save(icon(kind), f"icons/menu_{kind}.png")
    save(icon("default_attack"), "icons/skill_default_attack.png")


if __name__ == "__main__":
    main()
