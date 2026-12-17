"""Item, bag and inventory-button icons for Gatewarden's equipment screen.

Same storybook style as make_art.py (and it reuses its drawing helpers), but
kept in its own file so these can be rebuilt without redrawing everything.

Run from the repository root:
    python3 tools/art/make_item_icons.py
Output: game/assets/images/items/gear_<type>.png (64 x 64 each),
game/assets/images/items/bag.png and game/assets/images/icons/inv_<action>.png.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from make_art import (Pen, save, star, rot_pts, sword, GOLD, GOLD_DARK, GOLD_LIGHT,  # noqa: E402
                      STEEL, STEEL_DARK, STEEL_LIGHT, ROYAL, ROYAL_DARK, LEATHER,
                      LEATHER_DARK, RED, PURPLE, PURPLE_DARK, WHITE, FOREST, WOOD_LIGHT)

CAPE_RED = "#B8383C"
GEM_BLUE = "#59C7F2"


def gear(kind):
    pen = Pen(64, 64)
    if kind == "main_weapon":
        sword(pen, 16, 48, -45, 50)
    elif kind == "offhand":
        pts = [(14, 10), (50, 10), (50, 32), (32, 56), (14, 32)]
        pen.poly(pts, ROYAL, ow=3.5)
        pen.poly([(19, 15), (45, 15), (45, 31), (32, 49), (19, 31)], ROYAL_DARK, ow=0)
        pen.poly(star(32, 29, 10, 4), GOLD, ow=2)
    elif kind == "helm":
        pen.chord((12, 10, 52, 58), 180, 360, STEEL, ow=3.5)
        pen.rrect((12, 32, 52, 46), 3, STEEL, ow=3)
        pen.rrect((18, 36, 46, 41), 2, "#2B2340", ow=0)
        pen.line([(32, 10), (32, 32)], STEEL_DARK, 2.5)
        pen.poly([(30, 10), (34, 10), (40, 2), (28, 4)], RED, ow=2)
    elif kind == "shoulder":
        pen.chord((6, 14, 58, 62), 180, 360, STEEL, ow=3.5)
        pen.chord((12, 26, 52, 62), 180, 360, STEEL_LIGHT, ow=3)
        pen.chord((20, 38, 44, 62), 180, 360, STEEL, ow=2.5)
        for x in (16, 32, 48):
            pen.circle(x, 34 if x == 32 else 38, 2.5, GOLD, ow=1.5)
    elif kind == "chest":
        pts = [(14, 10), (24, 14), (40, 14), (50, 10), (54, 24), (48, 28), (46, 56), (18, 56), (16, 28), (10, 24)]
        pen.poly(pts, STEEL, ow=3.5)
        pen.line([(32, 18), (32, 52)], STEEL_DARK, 2)
        pen.arc((20, 18, 44, 40), 20, 160, STEEL_DARK, 2)
        pen.poly(star(32, 30, 6, 2.5), GOLD, ow=1.5)
    elif kind == "bracers":
        for x in (10, 34):
            pen.rrect((x, 12, x + 20, 52), 5, LEATHER, ow=3)
            pen.rrect((x, 20, x + 20, 26), 2, GOLD, ow=2)
            pen.rrect((x, 38, x + 20, 44), 2, GOLD, ow=2)
    elif kind == "gloves":
        pen.rrect((18, 28, 46, 58), 6, LEATHER, ow=3)
        for i, x in enumerate((18, 25, 32, 39)):
            pen.rrect((x, 8 + (i % 3) * 2, x + 7, 34), 3.5, LEATHER, ow=2.5)
        pen.rrect((40, 26, 54, 34), 3.5, LEATHER, ow=2.5)
        pen.rrect((16, 50, 48, 58), 2, LEATHER_DARK, ow=2.5)
    elif kind == "belt":
        pen.rrect((4, 24, 60, 40), 3, LEATHER, ow=3)
        pen.rrect((22, 18, 42, 46), 3, GOLD, ow=3)
        pen.rrect((27, 24, 37, 40), 2, LEATHER_DARK, ow=2)
        pen.line([(32, 32), (44, 32)], STEEL_DARK, 2.5)
    elif kind == "pants":
        pts = [(14, 8), (50, 8), (54, 58), (36, 58), (32, 26), (28, 58), (10, 58)]
        pen.poly(pts, ROYAL_DARK, ow=3.5)
        pen.rrect((13, 8, 51, 15), 2, LEATHER, ow=2.5)
    elif kind == "boots":
        pen.poly([(14, 52), (14, 10), (34, 10), (34, 38), (54, 44), (54, 54), (14, 54)], LEATHER, ow=3)
        pen.rrect((12, 50, 56, 58), 2, LEATHER_DARK, ow=2.5)
        pen.rrect((12, 8, 36, 16), 2, WOOD_LIGHT, ow=2.5)
    elif kind == "cape":
        pen.poly([(22, 8), (42, 8), (56, 56), (32, 50), (8, 56)], CAPE_RED, ow=3.5)
        pen.line([(32, 14), (32, 48)], "#8E2A2E", 2)
        pen.line([(24, 14), (18, 50)], "#8E2A2E", 2)
        pen.line([(40, 14), (46, 50)], "#8E2A2E", 2)
        pen.circle(32, 10, 5, GOLD, ow=2)
    elif kind == "ring":
        pen.circle(32, 38, 18, GOLD, ow=3.5)
        pen.circle(32, 38, 11, None, ow=3)
        pen.poly([(24, 20), (32, 8), (40, 20), (32, 26)], GEM_BLUE, ow=2.5)
        pen.circle(30, 15, 1.8, WHITE, ow=0)
    elif kind == "amulet":
        pen.arc((10, 2, 54, 46), 200, 340, GOLD_DARK, 3)
        pen.line([(14, 18), (32, 34), (50, 18)], GOLD_DARK, 3)
        pen.circle(32, 44, 13, GOLD, ow=3)
        pen.circle(32, 44, 7, RED, ow=2)
        pen.circle(30, 42, 2, WHITE, ow=0)
    elif kind == "trinket":
        pts = [(32, 6), (46, 22), (40, 56), (24, 56), (18, 22)]
        pen.poly(pts, PURPLE, ow=3.5)
        pen.poly([(32, 6), (38, 24), (32, 56), (26, 24)], PURPLE_DARK, ow=0)
        pen.line([(32, 6), (32, 56)], "#2B2340", 1.5)
        pen.circle(26, 20, 2.5, WHITE, ow=0)
    return pen.done()


def bag():
    pen = Pen(64, 64)
    pen.arc((20, 2, 44, 26), 180, 360, LEATHER_DARK, 4)
    pen.rrect((10, 14, 54, 58), 10, LEATHER, ow=3.5)
    pen.rrect((10, 14, 54, 32), 8, WOOD_LIGHT, ow=3)
    pen.rrect((28, 26, 36, 38), 2, GOLD, ow=2)
    pen.rrect((16, 40, 48, 54), 4, LEATHER_DARK, ow=2.5)
    return pen.done()


def action(kind):
    pen = Pen(64, 64)
    if kind == "sort":
        for i, w in enumerate((40, 30, 20)):
            pen.rrect((8, 10 + i * 16, 8 + w, 20 + i * 16), 3, STEEL_LIGHT, ow=2.5)
        pen.line([(52, 10), (52, 50)], GOLD, 4)
        pen.poly([(44, 44), (60, 44), (52, 56)], GOLD, ow=2)
    elif kind == "equip_best":
        pts = [(14, 16), (24, 20), (40, 20), (50, 16), (54, 28), (46, 30), (44, 58), (20, 58), (18, 30), (10, 28)]
        pen.poly(pts, STEEL, ow=3)
        pen.poly([(32, 4), (46, 20), (38, 20), (38, 40), (26, 40), (26, 20), (18, 20)], "#5FD068", ow=2.5)
    elif kind == "sell":
        for i, (x, y) in enumerate(((22, 46), (40, 46), (31, 30))):
            pen.circle(x, y, 13, GOLD, ow=2.5)
            pen.poly(star(x, y, 6, 2.5), GOLD_DARK, ow=0)
    return pen.done()


def main():
    for kind in ("main_weapon", "offhand", "helm", "shoulder", "chest", "bracers", "gloves",
                 "belt", "pants", "boots", "cape", "ring", "amulet", "trinket"):
        save(gear(kind), f"items/gear_{kind}.png")
    save(bag(), "items/bag.png")
    for kind in ("sort", "equip_best", "sell"):
        save(action(kind), f"icons/inv_{kind}.png")


if __name__ == "__main__":
    main()
