"""The start menu picture for game 7, Lanternmoor: the hero in front of the town.

Run from the repository root, after tools/art/rpg3d/render.py:
    python3 tools/art/make_rpg_box.py
Output: game/assets/images/ui/rpg_box.png (608 x 360)
"""
import os

from PIL import Image

IMAGES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/images")
CELL = 48
LEFT, TOP = 13.1, 4.1  # the corner of the map that shows, in squares
PROPS = [("church", 20, 10.2), ("lamp", 16.4, 11.55), ("lamp", 23.6, 11.55)]


def main():
    rpg = os.path.join(IMAGES, "rpg")
    x, y = round(LEFT * CELL), round(TOP * CELL)
    view = Image.open(os.path.join(rpg, "ground_town.webp")).convert("RGBA").crop((x, y, x + 608, y + 360))
    for name, px, py in PROPS:
        prop = Image.open(os.path.join(rpg, f"prop_{name}.png")).convert("RGBA")
        layer = Image.new("RGBA", view.size)
        layer.paste(prop, (round(px * CELL - prop.width / 2) - x, round(py * CELL) - prop.height - y))
        view = Image.alpha_composite(view, layer)
    hero = Image.open(os.path.join(rpg, "portrait_hero.png")).convert("RGBa")
    hero = hero.resize((330, round(hero.height * 330 / hero.width)), Image.LANCZOS).convert("RGBA")
    layer = Image.new("RGBA", view.size)
    layer.paste(hero, (282, 8))
    Image.alpha_composite(view, layer).convert("RGB").save(os.path.join(IMAGES, "ui/rpg_box.png"), optimize=True)


if __name__ == "__main__":
    main()
