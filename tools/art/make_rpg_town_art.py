"""Town and moor art for game 7, Lanternmoor: ground textures, buildings and
street furniture, and the little walking people.

Everything is drawn from code (no samples, no copied art). One map square is
48 pixels.

Run from the repository root:
    python3 tools/art/make_rpg_town_art.py
Output, in game/assets/images/rpg/:
    ground_*.png  192 x 192 textures that repeat without a seam (4 x 4 squares)
    prop_*.png    buildings, trees and so on; the bottom middle stands on the map
    walk_*.png    people: 3 steps across, 4 directions down (down, left, right, up)
"""
import math
import os

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

OUT = os.path.join(os.path.dirname(__file__), "../../game/assets/images/rpg")
CELL = 48
TILE = 192
INK = (32, 26, 30)


def save(img, name):
    os.makedirs(OUT, exist_ok=True)
    img.save(os.path.join(OUT, name + ".png"), optimize=True)
    print(name, img.size)


# --- Textures: arrays of floats, height x width x 3, that wrap at the edges ---

def wrap_noise(h, w, scale, seed):
    """Smooth noise from 0 to 1 that repeats at the edges."""
    rng = np.random.default_rng(seed)
    gh, gw = max(1, round(h / scale)), max(1, round(w / scale))
    grid = rng.random((gh, gw))
    y, x = np.arange(h) * gh / h, np.arange(w) * gw / w
    y0, x0 = y.astype(int), x.astype(int)
    fy, fx = (y - y0)[:, None], (x - x0)[None, :]
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    y1, x1 = (y0 + 1) % gh, (x0 + 1) % gw
    top = grid[np.ix_(y0, x0)] * (1 - fx) + grid[np.ix_(y0, x1)] * fx
    low = grid[np.ix_(y1, x0)] * (1 - fx) + grid[np.ix_(y1, x1)] * fx
    return top * (1 - fy) + low * fy


def speckle(h, w, seed):
    return np.random.default_rng(seed).random((h, w))


def paint(shade, colour):
    """A brightness map (1 = the colour itself) times a colour."""
    return np.clip(shade[..., None] * np.array(colour, float), 0, 255)


def picture(array):
    return Image.fromarray(array.astype(np.uint8), "RGB")


def grass(colour=(104, 134, 58), seed=1, blades=2600):
    h = w = TILE
    shade = 0.82 + 0.2 * wrap_noise(h, w, 48, seed) + 0.12 * wrap_noise(h, w, 12, seed + 1) + 0.08 * speckle(h, w, seed + 2)
    rng = np.random.default_rng(seed + 3)
    for _ in range(blades):
        x, y, n = rng.integers(w), rng.integers(h), rng.integers(3, 7)
        lit = rng.uniform(-0.16, 0.2)
        lean = rng.choice([-1, 0, 0, 1])
        for i in range(n):
            shade[(y - i) % h, (x + (lean if i > n / 2 else 0)) % w] += lit * (0.4 + i / n)
    return paint(shade, colour)


def stones_from_points(points, colour, seed, gap=2.2, spread=0.22):
    """Rounded stones: each pixel belongs to the nearest point (wrapping)."""
    h = w = TILE
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    best = np.full((h, w), 1e9)
    second = np.full((h, w), 1e9)
    owner = np.zeros((h, w), int)
    px, py = np.zeros((h, w)), np.zeros((h, w))
    for i, (x, y) in enumerate(points):
        dx = (xx - x + w / 2) % w - w / 2
        dy = (yy - y + h / 2) % h - h / 2
        d = np.hypot(dx, dy)
        near = d < best
        second = np.where(near, best, np.minimum(second, d))
        best = np.where(near, d, best)
        owner = np.where(near, i, owner)
        px, py = np.where(near, dx, px), np.where(near, dy, py)
    edge = second - best
    rng = np.random.default_rng(seed)
    tone = 1 + spread * (rng.random(len(points)) - 0.5) * 2
    shade = tone[owner] * (0.86 + 0.1 * wrap_noise(h, w, 6, seed) + 0.1 * speckle(h, w, seed + 1))
    shade -= 0.012 * (px + py)  # lit from the top left
    shade *= np.clip((edge - gap * 0.3) / (gap * 1.8), 0.42, 1)
    return paint(shade, colour)


def cobble(colour=(150, 141, 112), seed=11):
    rng = np.random.default_rng(seed)
    n, points = 11, []
    for row in range(n):
        for col in range(n):
            points.append(((col + 0.5 * (row % 2) + rng.uniform(-0.3, 0.3)) * TILE / n, (row + rng.uniform(-0.28, 0.28)) * TILE / n))
    return stones_from_points(points, colour, seed)


def slabs(colour, sizes, seed, gap=0.55, bevel=0.1, spread=0.09):
    """Rows of rectangular stones. sizes: [row height, stone width], halves offset."""
    h = w = TILE
    row_h, stone_w = sizes
    rng = np.random.default_rng(seed)
    shade = np.ones((h, w))
    for r in range(h // row_h):
        shift = (r % 2) * stone_w // 2
        for c in range(w // stone_w):
            tone = 1 + rng.uniform(-spread, spread)
            ys = np.arange(r * row_h, (r + 1) * row_h)
            xs = (np.arange(c * stone_w, (c + 1) * stone_w) + shift) % w
            block = np.full((row_h, stone_w), tone)
            block[0, :] = gap
            block[:, 0] = gap
            block[1, 1:] += bevel
            block[1:, 1] += bevel
            block[-1, 1:] -= bevel * 1.3
            block[1:, -1] -= bevel * 1.3
            shade[np.ix_(ys, xs)] = block
    shade *= 0.88 + 0.12 * wrap_noise(h, w, 24, seed + 1) + 0.1 * wrap_noise(h, w, 5, seed + 2) + 0.08 * speckle(h, w, seed + 3)
    return paint(shade, colour)


def herringbone(colour=(139, 134, 118), seed=21):
    """Pavers of 2 x 1 laid in an L pattern. One unit is 12 pixels."""
    u, n = 12, TILE // 12
    owner = -np.ones((n, n), int)
    kinds, count = {}, 0
    for row in range(n):
        for col in range(n):
            k = (col - row) % 4
            if k == 0:  # a lying paver starts here
                cells = [(row, col), (row, (col + 1) % n)]
            elif k == 2:  # a standing one starts here (its lower half is k == 1 below)
                cells = [(row, col), ((row + 1) % n, col)]
            else:
                continue
            for cell in cells:
                owner[cell] = count
            kinds[count] = k
            count += 1
    rng = np.random.default_rng(seed)
    tone = 1 + rng.uniform(-0.1, 0.1, count)
    shade = np.zeros((TILE, TILE))
    for row in range(n):
        for col in range(n):
            me = owner[row, col]
            block = np.full((u, u), tone[me])
            if owner[(row - 1) % n, col] != me:
                block[1, :] += 0.1
                block[0, :] = 0.58
            if owner[(row + 1) % n, col] != me:
                block[-1, :] -= 0.14
            if owner[row, (col - 1) % n] != me:
                block[:, 1] += 0.08
                block[:, 0] = 0.58
            if owner[row, (col + 1) % n] != me:
                block[:, -1] -= 0.12
            shade[row * u:(row + 1) * u, col * u:(col + 1) * u] = block
    shade *= 0.88 + 0.14 * wrap_noise(TILE, TILE, 32, seed + 1) + 0.12 * speckle(TILE, TILE, seed + 2)
    return paint(shade, colour)


def dirt(colour=(156, 128, 84), seed=31):
    shade = 0.8 + 0.2 * wrap_noise(TILE, TILE, 32, seed) + 0.14 * wrap_noise(TILE, TILE, 8, seed + 1) + 0.12 * speckle(TILE, TILE, seed + 2)
    rng = np.random.default_rng(seed + 3)
    for _ in range(90):
        x, y = rng.integers(TILE), rng.integers(TILE)
        for dy in range(2):
            for dx in range(3):
                shade[(y + dy) % TILE, (x + dx) % TILE] = 1.12 if dy == 0 else 0.7
    return paint(shade, colour)


def water(colour=(58, 112, 124), seed=41):
    a = wrap_noise(TILE, TILE, 24, seed)
    b = wrap_noise(TILE, TILE, 10, seed + 1)
    shade = 0.8 + 0.3 * a + 0.12 * b
    ripple = np.abs(np.sin((a * 3 + b * 1.2) * math.pi * 2)) < 0.12
    return paint(shade + ripple * 0.22, colour)


def steps(colour=(158, 146, 118), seed=51):
    """Stairs seen from the front: 16 pixels a step, light top and dark riser."""
    shade = np.zeros((TILE, TILE))
    for y in range(TILE):
        k = y % 16
        shade[y, :] = 1.12 if k == 0 else 1.02 - k * 0.006 if k < 9 else 0.68 if k < 15 else 0.4
    joints = np.arange(TILE)
    for y in range(0, TILE, 16):
        cut = (joints + (y // 16 % 2) * 24) % 48 == 0
        shade[y:y + 15, cut] *= 0.75
    shade *= 0.9 + 0.1 * wrap_noise(TILE, TILE, 12, seed) + 0.1 * speckle(TILE, TILE, seed + 1)
    return paint(shade, colour)


def planks(colour, seed, width=12, upright=True):
    shade = np.ones((TILE, TILE))
    rng = np.random.default_rng(seed)
    for i in range(TILE // width):
        a = i * width
        shade[:, a:a + width] = 1 + rng.uniform(-0.1, 0.1)
        shade[:, a] = 0.55
        shade[:, a + 1] += 0.08
        grain = wrap_noise(TILE, TILE, 3, seed + i)[:, :width]
        shade[:, a:a + width] *= 0.88 + 0.2 * grain.mean(axis=0)[None, :] + 0.08 * grain
    out = paint(shade, colour)
    return out if upright else out.transpose(1, 0, 2)


def shingles(colour, seed, row_h=12, width=12, spread=0.16):
    """Roof tiles: rows with a shadow under each one."""
    shade = np.zeros((TILE, TILE))
    rng = np.random.default_rng(seed)
    for r in range(TILE // row_h):
        for c in range(TILE // width):
            xs = (np.arange(c * width, (c + 1) * width) + (r % 2) * width // 2) % TILE
            block = np.full((row_h, width), 1 + rng.uniform(-spread, spread))
            block *= np.linspace(0.84, 1.12, row_h)[:, None]
            block[:, 0] *= 0.7
            block[0:2, :] *= 0.55
            block[-1, 1:] *= 1.1
            shade[np.ix_(np.arange(r * row_h, (r + 1) * row_h), xs)] = block
    shade *= 0.9 + 0.12 * wrap_noise(TILE, TILE, 30, seed + 1) + 0.08 * speckle(TILE, TILE, seed + 2)
    return paint(shade, colour)


# --- Drawing with textures ---

class Sheet:
    """A see-through picture to draw one prop on."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def fill(self, points, texture, light=1.0, down=0.0, outline=INK, shift=(0, 0)):
        """Fills a shape with a texture. light brightens it, down darkens it towards the bottom."""
        mask = Image.new("L", (self.w * 3, self.h * 3), 0)
        ImageDraw.Draw(mask).polygon([(x * 3, y * 3) for x, y in points], fill=255)
        mask = mask.resize((self.w, self.h), Image.BOX)
        ty = (np.arange(self.h) + shift[1]) % TILE
        tx = (np.arange(self.w) + shift[0]) % TILE
        tex = texture[np.ix_(ty, tx)] * light
        ys = [p[1] for p in points]
        ramp = np.clip((np.arange(self.h) - min(ys)) / max(1, max(ys) - min(ys)), 0, 1)
        tex = np.clip(tex * (1 - down * ramp)[:, None, None], 0, 255)
        layer = picture(tex).convert("RGBA")
        layer.putalpha(mask)
        self.img.alpha_composite(layer)
        if outline:
            self.d.line(list(points) + [points[0]], fill=outline, width=2)

    def box(self, x, y, w, h, texture, **more):
        self.fill([(x, y), (x + w, y), (x + w, y + h), (x, y + h)], texture, **more)

    def rect(self, x, y, w, h, colour, outline=INK, width=1):
        self.d.rectangle([x, y, x + w - 1, y + h - 1], fill=colour, outline=outline, width=width)

    def shade(self, x, y, w, h, strength):
        """A soft dark band, e.g. under the eaves."""
        dark = Image.new("RGBA", (w, h))
        dark.putdata([(10, 6, 16, int(strength * 255 * (1 - row / h))) for row in range(h) for _ in range(w)])
        self.img.alpha_composite(dark, (x, y))

    def shadow(self, x, y, w, h, strength=80):
        blob = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
        ImageDraw.Draw(blob).ellipse([x, y, x + w, y + h], fill=(12, 14, 10, strength))
        self.img = Image.alpha_composite(self.img, blob.filter(ImageFilter.GaussianBlur(3)))
        self.d = ImageDraw.Draw(self.img)

    def smooth(self, draw, scale=4):
        """Calls draw(d, scale) on a bigger picture and shrinks it, for smooth curves."""
        big = Image.new("RGBA", (self.w * scale, self.h * scale), (0, 0, 0, 0))
        draw(ImageDraw.Draw(big), scale)
        self.img.alpha_composite(shrink(big, (self.w, self.h)))


def shrink(big, size):
    """Shrinks with the colour weighted by alpha, so edges get no dark rim."""
    a = np.asarray(big).astype(float)
    k = big.size[0] // size[0]
    h, w = size[1], size[0]
    alpha = a[..., 3:] / 255
    rgb = (a[..., :3] * alpha).reshape(h, k, w, k, 3).sum((1, 3))
    total = alpha.reshape(h, k, w, k, 1).sum((1, 3))
    out = np.dstack([rgb / np.maximum(total, 1e-6), total / (k * k) * 255])
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


STONE = slabs((158, 146, 122), (16, 32), 61)
CHURCH_STONE = slabs((150, 136, 116), (12, 24), 62)
BRICK = slabs((138, 124, 100), (12, 24), 63)
OAK = planks((124, 90, 56), 64)
DARK_OAK = planks((84, 60, 44), 65)
OAK_FLAT = planks((134, 98, 60), 66, upright=False)
PLASTER = paint(0.9 + 0.08 * wrap_noise(TILE, TILE, 20, 67) + 0.06 * speckle(TILE, TILE, 68), (214, 204, 184))
RED_ROOF = shingles((168, 82, 48), 69)
BLUE_ROOF = shingles((58, 104, 122), 70, 12, 16)
BROWN_ROOF = shingles((132, 88, 56), 71)
SLATE = shingles((92, 88, 104), 72)
MOSS_ROOF = shingles((92, 112, 60), 73)
THATCH = planks((184, 150, 84), 74, 4)
METAL = np.full((TILE, TILE, 3), 90.0)


def window(s, x, y, w=30, h=34, lit=True):
    s.rect(x - 4, y - 4, w + 8, h + 8, (92, 64, 42), width=2)
    s.rect(x, y, w, h, (236, 188, 96) if lit else (56, 66, 86))
    if lit:
        s.rect(x + 1, y + h // 2, w - 2, h // 2 - 1, (214, 146, 66), outline=None)
    for i in (1, 2):
        s.d.line([x + w * i // 3, y, x + w * i // 3, y + h - 1], fill=(70, 48, 34), width=2)
    s.d.line([x, y + h // 2, x + w - 1, y + h // 2], fill=(70, 48, 34), width=2)
    s.rect(x - 6, y + h + 3, w + 12, 5, (142, 104, 68))


def door(s, x, y, w=44, h=66, arch=False, colour=(118, 80, 48)):
    wood = planks(colour, 75, 11)
    if arch:
        r = w / 2
        ring = [(x + r - (r + 9) * math.cos(math.pi * i / 16), y + r - (r + 9) * math.sin(math.pi * i / 16)) for i in range(17)]
        s.fill([(x - 9, y + h)] + ring + [(x + w + 9, y + h)], STONE, light=1.12)
        inner = [(x + r - r * math.cos(math.pi * i / 16), y + r - r * math.sin(math.pi * i / 16)) for i in range(17)]
        s.fill([(x, y + h)] + inner + [(x + w, y + h)], wood, shift=(-x, 0))
        s.d.line([x + w // 2, y, x + w // 2, y + h], fill=INK, width=2)
        knobs = [x + w // 2 - 6, x + w // 2 + 4]
    else:
        s.rect(x - 5, y - 5, w + 10, h + 5, (84, 58, 38), width=2)
        s.box(x, y, w, h, wood, shift=(-x, 0))
        knobs = [x + w - 10]
    for yy in (y + h // 3, y + h * 3 // 4):
        s.rect(x + 2, yy, w - 4, 4, (52, 46, 48), outline=None)
    for k in knobs:
        s.rect(k, y + h // 2 + 4, 4, 6, (214, 176, 84))


def timber(s, x, y, w, h, bays):
    """A plaster wall with dark beams."""
    s.box(x, y, w, h, PLASTER, down=0.12)
    beam = (96, 66, 42)
    for i in range(bays + 1):
        s.rect(x + (w - 8) * i // bays, y, 8, h, beam)
    s.rect(x, y, w, 8, beam)
    s.rect(x, y + h - 8, w, 8, beam)
    for i in range(bays):
        a = x + (w - 8) * i // bays + 8
        s.d.line([a, y + 20, a + 12, y + 8], fill=beam, width=4)


def roof(s, x, y, w, h, texture, slope=14):
    s.fill([(x + slope, y), (x + w - slope, y), (x + w, y + h), (x, y + h)], texture, down=0.18)
    s.rect(x + slope - 2, y - 5, w - slope * 2 + 4, 8, (74, 56, 48))
    s.rect(x - 2, y + h - 3, w + 4, 7, (86, 62, 46))


def chimney(s, x, y, w=30, h=40):
    s.box(x, y, w, h, BRICK, light=1.05)
    s.rect(x - 4, y - 6, w + 8, 10, (150, 140, 124))
    s.rect(x + 5, y - 4, w - 10, 5, (30, 26, 28), outline=None)


def hanging_sign(s, x, y, text, colour):
    s.rect(x - 2, y - 7, 56, 4, (48, 44, 50))
    for k in (x + 6, x + 42):
        s.d.line([k, y - 4, k, y + 2], fill=(48, 44, 50), width=2)
    s.box(x, y, 52, 28, DARK_OAK, light=1.15)
    font = ImageFont.load_default(20)
    s.d.text((x + 26, y + 14), text, fill=colour, font=font, anchor="mm", stroke_width=2, stroke_fill=(40, 22, 16))


def church():
    s = Sheet(528, 470)
    base = 462
    # Side wings, then the tall middle with its steep roof.
    for x in (8, 368):
        roof(s, x, 150, 152, 84, SLATE, 8)
        s.box(x + 6, 238, 140, base - 238, CHURCH_STONE, down=0.15)
        s.shade(x + 7, 240, 138, 20, 0.45)
        window(s, x + 58, 286, 36, 70)
        s.box(x - 2 if x < 100 else x + 130, 262, 24, base - 262, STONE, light=1.08)
    s.box(152, 150, 224, base - 150, CHURCH_STONE, light=1.06, down=0.12, shift=(8, 0))
    s.fill([(152, 158), (264, 28), (376, 158)], CHURCH_STONE, light=1.1)
    for side in (-1, 1):
        far = 264 + side * 134
        s.fill([(264, 6), (264, 40), (far - side * 14, 184), (far, 172)], RED_ROOF, light=0.92)
    # The lantern in the gable: this church's sign.
    s.rect(246, 92, 36, 44, (70, 52, 44), width=2)
    s.rect(251, 98, 26, 32, (252, 206, 108))
    s.rect(262, 98, 4, 32, (150, 92, 44), outline=None)
    # Stained glass.
    rng = np.random.default_rng(5)
    glass = [(206, 74, 62), (232, 172, 66), (84, 156, 128), (72, 120, 176), (222, 206, 164), (150, 88, 150)]
    for x in (186, 214, 292, 320):
        s.fill([(x - 3, 306), (x - 3, 206), (x + 10, 186), (x + 23, 206), (x + 23, 306)], METAL, light=0.7)
        for row in range(10):
            for col in range(2):
                s.rect(x + col * 10, 206 + row * 10, 10, 10, glass[rng.integers(len(glass))], outline=(48, 42, 48))
        s.fill([(x, 206), (x + 10, 190), (x + 20, 206)], paint(np.ones((TILE, TILE)), glass[rng.integers(len(glass))]), outline=(48, 42, 48))
    # Porch.
    s.fill([(200, base), (200, 360), (264, 306), (328, 360), (328, base)], STONE, light=1.14)
    s.d.line([(196, 362), (264, 304), (332, 362)], fill=(98, 88, 78), width=7)
    door(s, 222, 372, 84, 90, arch=True)
    return s


def inn():
    s = Sheet(432, 420)
    base = 412
    chimney(s, 312, 26, 34, 70)
    roof(s, 6, 70, 420, 140, BLUE_ROOF)
    timber(s, 20, 214, 392, 92, 6)
    s.shade(20, 216, 392, 22, 0.5)
    for x in (108, 172, 250, 314):
        window(s, x, 240)
    s.box(20, 306, 392, base - 306, BRICK, down=0.12)
    s.box(20, 302, 392, 12, OAK_FLAT)
    door(s, 194, 344, 44, 68)
    s.fill([(170, 336), (186, 312), (246, 312), (262, 336)], THATCH, light=1.05)
    for x in (174, 252):
        s.rect(x, 336, 7, base - 336, (112, 78, 48))
    window(s, 74, 340, 44, 34)
    window(s, 314, 340, 44, 34)
    hanging_sign(s, 34, 214, "INN", (246, 210, 90))
    return s


def bar():
    s = Sheet(432, 400)
    base = 392
    roof(s, 6, 40, 420, 150, RED_ROOF)
    for x in (110, 280):  # attic windows
        s.fill([(x, 150), (x, 116), (x + 24, 84), (x + 48, 116), (x + 48, 150)], OAK)
        s.d.line([(x - 6, 120), (x + 24, 80), (x + 54, 120)], fill=(96, 48, 34), width=6)
        window(s, x + 13, 118, 22, 26)
    timber(s, 20, 194, 392, 84, 7)
    s.shade(20, 196, 392, 20, 0.5)
    for x in (102, 158, 270, 338):
        window(s, x, 214, 28, 32)
    s.box(20, 278, 392, base - 278, STONE, down=0.12)
    s.box(20, 274, 392, 12, OAK_FLAT)
    door(s, 194, 322, 48, 70, colour=(98, 62, 42))
    window(s, 76, 316, 54, 36)
    window(s, 306, 316, 54, 36)
    hanging_sign(s, 34, 200, "BAR", (240, 138, 70))
    return s


def hall():
    """The Wardens' Hall, with the smithy built on its side."""
    s = Sheet(480, 380)
    base = 372
    chimney(s, 400, 60, 40, 92)
    roof(s, 296, 130, 178, 84, BROWN_ROOF, 8)
    s.box(306, 216, 158, base - 216, DARK_OAK, light=1.1)
    s.shade(306, 218, 158, 24, 0.55)
    s.rect(330, 262, 108, base - 262, (34, 26, 30), width=3)  # the open forge
    s.rect(352, 306, 64, 40, (96, 84, 80), width=2)
    s.rect(360, 312, 48, 20, (250, 142, 52), outline=(120, 48, 28))
    s.rect(370, 316, 26, 10, (255, 214, 120), outline=None)
    s.rect(340, 350, 88, 10, (124, 90, 56))
    roof(s, 4, 40, 300, 130, SLATE)
    s.box(16, 174, 276, base - 174, STONE, light=1.04, down=0.14)
    s.shade(16, 176, 276, 24, 0.5)
    window(s, 40, 226, 40, 44)
    window(s, 228, 226, 40, 44)
    door(s, 120, 282, 68, 90, arch=True, colour=(110, 66, 44))
    # Shield over the door.
    s.fill([(134, 200), (174, 200), (174, 228), (154, 250), (134, 228)], paint(np.ones((TILE, TILE)), (70, 104, 92)))
    s.rect(151, 204, 6, 36, (226, 212, 170), outline=None)
    s.rect(138, 214, 32, 6, (226, 212, 170), outline=None)
    for x in (92, 206):  # banners
        s.fill([(x, 196), (x + 20, 196), (x + 20, 262), (x + 10, 250), (x, 262)], paint(np.ones((TILE, TILE)), (150, 58, 44)))
        s.rect(x + 7, 212, 6, 20, (232, 186, 88), outline=None)
    return s


def cottage(roof_texture, seed):
    s = Sheet(288, 270)
    base = 262
    chimney(s, 60 if seed % 2 else 200, 14, 28, 50)
    roof(s, 4, 44, 280, 112, roof_texture)
    timber(s, 16, 160, 256, base - 160, 4)
    s.shade(16, 162, 256, 20, 0.5)
    door(s, 122, 198, 42, 64)
    window(s, 48, 198)
    window(s, 208, 198)
    return s


def store_house():
    s = Sheet(240, 300)
    base = 292
    roof(s, 4, 24, 232, 130, BROWN_ROOF, 6)
    s.box(12, 158, 216, base - 158, OAK, light=1.06)
    s.shade(12, 160, 216, 24, 0.5)
    door(s, 82, 208, 74, 84, colour=(104, 72, 46))
    s.d.line([84, 210, 154, 290], fill=(70, 48, 34), width=6)
    return s


def stall(goods):
    s = Sheet(150, 150)
    s.shadow(8, 128, 134, 18)
    for x in (16, 128):
        s.rect(x, 50, 6, 92, (104, 74, 48))
    s.box(12, 92, 126, 20, OAK_FLAT, light=1.08)
    s.box(14, 112, 122, 28, DARK_OAK)
    rng = np.random.default_rng(len(goods))
    def pile(d, k):
        for i in range(26):
            x, y = 22 + (i % 13) * 8.6 + rng.uniform(-1, 1), 92 - (i // 13) * 7 + rng.uniform(-1, 1)
            colour = goods[(i % 13) * len(goods) // 13]
            if len(goods) == 3:  # bottles
                d.rectangle([(x - 3) * k, (y - 12) * k, (x + 3) * k, (y + 2) * k], fill=colour, outline=INK, width=k // 2)
                d.rectangle([(x - 1.5) * k, (y - 17) * k, (x + 1.5) * k, (y - 11) * k], fill=(196, 160, 110), outline=INK, width=k // 2)
            else:
                d.ellipse([(x - 5.5) * k, (y - 6) * k, (x + 5.5) * k, (y + 4) * k], fill=colour, outline=INK, width=k // 2)
    s.smooth(pile)
    # A striped awning with a scalloped edge.
    for i in range(9):
        a, b = 20 + i * 110 / 9, 20 + (i + 1) * 110 / 9
        c, e = 4 + i * 142 / 9, 4 + (i + 1) * 142 / 9
        colour = (196, 92, 60) if i % 2 == 0 else (232, 214, 180)
        s.fill([(a, 12), (b, 12), (e, 54), (e, 60), ((c + e) / 2, 66), (c, 60), (c, 54)], paint(0.94 + 0.08 * speckle(TILE, TILE, 90), colour), down=0.25, outline=None)
    s.d.line([(20, 12), (130, 12)], fill=INK, width=2)
    s.d.line([(20, 12), (4, 56)], fill=INK, width=2)
    s.d.line([(130, 12), (146, 56)], fill=INK, width=2)
    return s


def fountain():
    """A square pool with a statue of a lamplighter in the middle."""
    s = Sheet(288, 300)
    s.box(2, 60, 284, 236, STONE, light=1.1)
    s.box(38, 92, 212, 168, STONE, light=1.24)
    s.box(50, 104, 188, 144, WATER, outline=INK)
    s.shade(50, 105, 188, 26, 0.5)
    s.box(98, 146, 92, 84, STONE, light=1.18)
    s.box(108, 146, 72, 60, STONE, light=1.32)

    def statue(d, k):
        def shape(points, colour):
            d.polygon([(x * k, y * k) for x, y in points], fill=colour, outline=(52, 54, 62), width=k)
        light, mid, dark = (196, 198, 204), (156, 160, 170), (112, 116, 128)
        shape([(118, 190), (124, 110), (136, 84), (156, 84), (168, 110), (172, 190), (145, 198)], mid)
        shape([(126, 186), (132, 112), (142, 100), (146, 192)], light)
        shape([(158, 186), (156, 108), (166, 112), (170, 186)], dark)
        d.ellipse([132 * k, 56 * k, 158 * k, 86 * k], fill=light, outline=(52, 54, 62), width=k)
        shape([(128, 74), (134, 52), (146, 46), (160, 56), (164, 80), (156, 74), (146, 60), (136, 66)], mid)
        shape([(160, 104), (184, 74), (190, 80), (168, 122)], mid)
        d.line([186 * k, 30 * k, 186 * k, 186 * k], fill=(96, 100, 112), width=4 * k)
        shape([(177, 42), (195, 42), (198, 64), (174, 64)], (250, 212, 120))
        shape([(174, 42), (186, 28), (198, 42)], dark)
    s.smooth(statue)
    return s


def lamp():
    s = Sheet(48, 160)

    def draw(d, k):
        iron = (44, 42, 52)
        d.ellipse([6 * k, 138 * k, 42 * k, 156 * k], fill=(132, 124, 108), outline=INK, width=k)
        d.ellipse([10 * k, 134 * k, 38 * k, 148 * k], fill=(164, 154, 134), outline=INK, width=k)
        d.rectangle([22 * k, 50 * k, 26 * k, 142 * k], fill=iron)
        d.rectangle([20 * k, 116 * k, 28 * k, 142 * k], fill=iron)
        for side in (-1, 1):
            d.arc([(24 + side * 7 - 7) * k, 56 * k, (24 + side * 7 + 7) * k, 72 * k], 0, 360, fill=iron, width=2 * k)
        d.polygon([(p[0] * k, p[1] * k) for p in ((13, 24), (35, 24), (31, 50), (17, 50))], fill=(255, 216, 128), outline=iron, width=2 * k)
        d.polygon([(p[0] * k, p[1] * k) for p in ((20, 30), (28, 30), (26, 46), (22, 46))], fill=(255, 246, 206))
        d.line([24 * k, 24 * k, 24 * k, 50 * k], fill=iron, width=k)
        d.polygon([(p[0] * k, p[1] * k) for p in ((9, 25), (24, 8), (39, 25))], fill=iron)
        d.ellipse([21 * k, 3 * k, 27 * k, 10 * k], fill=iron)
    s.smooth(draw)
    return s


def tree(w, h, colour, seed, trunk=(104, 78, 52)):
    s = Sheet(w, h)
    s.shadow(w * 0.14, h - 34, w * 0.72, 30, 100)
    rng = np.random.default_rng(seed)
    cx, crown = w / 2, h * 0.38

    def wood(d, k):
        t = w * 0.055
        points = [(cx - t, crown + 20), (cx - t * 1.2, h - 28), (cx - t * 2.6, h - 14), (cx, h - 18), (cx + t * 2.6, h - 13), (cx + t * 1.2, h - 28), (cx + t, crown + 20)]
        d.polygon([(x * k, y * k) for x, y in points], fill=trunk, outline=INK, width=k)
        d.polygon([(x * k, y * k) for x, y in [(cx, crown), (cx, h - 19), (cx + t, h - 28), (cx + t, crown)]], fill=tuple(int(c * 0.72) for c in trunk))
    s.smooth(wood)

    def leaves(d, k):
        clumps = []
        for i in range(70):
            a, r = rng.uniform(0, math.tau), math.sqrt(rng.random())
            clumps.append((cx + math.cos(a) * r * w * 0.36, crown + math.sin(a) * r * h * 0.29, w * rng.uniform(0.07, 0.12)))
        for x, y, r in clumps:
            d.ellipse([(x - r - 1.6) * k, (y - r - 1.6) * k, (x + r + 1.6) * k, (y + r + 1.6) * k], fill=tuple(int(c * 0.28) for c in colour))
        for x, y, r in clumps:
            d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=tuple(int(c * 0.55) for c in colour))
        for i in range(int(w * 7)):
            a, r = rng.uniform(0, math.tau), math.sqrt(rng.random())
            x, y = cx + math.cos(a) * r * w * 0.42, crown + math.sin(a) * r * h * 0.34
            # Lit from the top left; each leaf is one small dab.
            lit = 0.95 - 0.38 * ((x - cx) / w + (y - crown) / h * 1.6) + rng.uniform(-0.2, 0.2)
            dab = tuple(int(min(255, c * lit)) for c in colour)
            z = rng.uniform(1.6, 3.2)
            d.ellipse([(x - z) * k, (y - z * 0.7) * k, (x + z) * k, (y + z * 0.7) * k], fill=dab)
    s.smooth(leaves)
    return s


def hedge(cells):
    w = cells * CELL
    s = Sheet(w, 60)
    s.fill([(4, 60), (2, 10), (8, 3), (w - 8, 3), (w - 2, 10), (w - 4, 60)], grass((84, 118, 48), 81, 5000), down=0.45, outline=(34, 48, 22))
    s.fill([(5, 28), (5, 8), (9, 4), (w - 9, 4), (w - 5, 8), (w - 5, 28)], grass((112, 146, 60), 82, 5000), outline=None)
    return s


def long_hedge():
    """A clipped hedge running up the middle of a street, in a stone kerb."""
    s = Sheet(68, 250)
    s.box(2, 6, 64, 242, STONE, light=1.1)
    s.box(8, 4, 52, 236, grass((84, 118, 48), 81, 5000), light=0.62, outline=(34, 48, 22))
    s.box(8, 2, 52, 206, grass((112, 146, 60), 82, 5000), outline=(34, 48, 22))
    return s


def balustrade():
    """One square of carved stone railing."""
    s = Sheet(48, 52)
    s.box(0, 6, 48, 10, STONE, light=1.2)
    s.box(0, 40, 48, 12, STONE, light=1.05)
    for x in (4, 20, 36):
        s.rect(x, 16, 8, 24, (138, 128, 108))
        s.rect(x + 1, 22, 6, 10, (166, 156, 132), outline=None)
    return s


def pillar():
    s = Sheet(32, 72)
    s.box(3, 12, 26, 60, STONE, light=1.1, down=0.2)
    s.box(0, 4, 32, 12, STONE, light=1.3)
    return s


def board():
    s = Sheet(120, 100)
    s.shadow(10, 84, 100, 14)
    for x in (18, 94):
        s.rect(x, 24, 8, 72, (88, 62, 44))
    s.fill([(6, 26), (14, 16), (60, 6), (106, 16), (114, 26), (114, 76), (6, 76)], OAK_FLAT, light=0.8)
    s.rect(14, 28, 92, 42, (190, 168, 132), width=2)
    for x, y, w, h, tone in ((20, 32, 20, 26, 238), (46, 34, 16, 18, 222), (68, 31, 30, 14, 232), (70, 49, 18, 18, 214), (44, 55, 20, 11, 240)):
        s.rect(x, y, w, h, (tone, tone - 10, tone - 40), outline=(96, 78, 60))
        for line in range(y + 5, y + h - 3, 4):
            s.d.line([x + 4, line, x + w - 6, line], fill=(130, 112, 92))
        s.rect(x + w // 2 - 1, y, 3, 3, (190, 60, 48), outline=None)
    return s


def bench():
    s = Sheet(96, 48)
    s.shadow(4, 34, 88, 12)
    for x in (8, 80):
        s.rect(x, 12, 6, 32, (62, 54, 56))
    for y, light in ((6, 1.1), (15, 1.0), (27, 1.25)):
        s.box(2, y, 92, 8, OAK_FLAT, light=light)
    return s


def crates():
    s = Sheet(64, 88)
    s.shadow(2, 70, 60, 16)

    def crate(x, y, z):
        s.box(x, y, z, z * 0.36, OAK_FLAT, light=1.35)
        s.box(x, y + z * 0.36, z, z * 0.72, OAK, light=1.1)
        s.d.line([x + 3, y + z * 0.42, x + z - 4, y + z * 1.02], fill=(84, 58, 40), width=4)
        s.d.line([x + z - 4, y + z * 0.42, x + 3, y + z * 1.02], fill=(84, 58, 40), width=4)
    crate(6, 34, 46)
    crate(12, 2, 36)
    return s


def barrel():
    s = Sheet(44, 60)
    s.shadow(2, 44, 40, 14)
    s.fill([(6, 10), (38, 10), (42, 30), (38, 54), (6, 54), (2, 30)], OAK, light=1.12, shift=(6, 0))
    for y in (16, 42):
        s.rect(3, y, 38, 5, (92, 90, 98))
    s.d.ellipse([6, 3, 38, 16], fill=(150, 112, 72), outline=INK, width=2)
    return s


def well():
    s = Sheet(96, 124)
    s.shadow(4, 102, 88, 20)
    s.box(10, 72, 76, 44, STONE, light=1.1, down=0.25)
    s.d.ellipse([8, 58, 88, 88], fill=(172, 160, 136), outline=INK, width=2)
    s.d.ellipse([19, 63, 77, 82], fill=(26, 40, 52), outline=INK, width=2)
    for x in (14, 76):
        s.rect(x, 26, 7, 50, (98, 70, 46))
    s.fill([(2, 34), (18, 6), (78, 6), (94, 34)], BROWN_ROOF)
    s.d.line([48, 34, 48, 62], fill=(180, 160, 120), width=2)
    s.box(41, 58, 15, 13, OAK)
    return s


def flowers(seed):
    s = Sheet(48, 48)
    rng = np.random.default_rng(seed)

    def draw(d, k):
        for _ in range(9):
            x, y = rng.uniform(6, 42), rng.uniform(10, 40)
            d.line([x * k, y * k, x * k, (y + 7) * k], fill=(66, 98, 44), width=k)
            petal = [(240, 208, 92), (232, 232, 220), (206, 110, 150)][rng.integers(3)]
            for i in range(5):
                a = i * math.tau / 5
                d.ellipse([(x + 2.2 * math.cos(a) - 1.8) * k, (y + 2.2 * math.sin(a) - 1.8) * k, (x + 2.2 * math.cos(a) + 1.8) * k, (y + 2.2 * math.sin(a) + 1.8) * k], fill=petal)
            d.ellipse([(x - 1.3) * k, (y - 1.3) * k, (x + 1.3) * k, (y + 1.3) * k], fill=(178, 110, 40))
    s.smooth(draw)
    return s


def heather(seed):
    s = Sheet(72, 48)
    s.shadow(6, 34, 60, 12, 70)
    rng = np.random.default_rng(seed)

    def draw(d, k):
        for _ in range(60):
            x = rng.normal(36, 13)
            y0, y1 = 42 - abs(x - 36) * 0.15, rng.uniform(10, 26) + abs(x - 36) * 0.5
            d.line([(36 + (x - 36) * 0.6) * k, y0 * k, x * k, y1 * k], fill=(82, 88, 56), width=k)
            tone = rng.uniform(0.75, 1.2)
            for i in range(4):
                d.ellipse([(x - 1.8) * k, (y1 + i * 3 - 1.8) * k, (x + 1.8) * k, (y1 + i * 3 + 1.8) * k], fill=tuple(int(min(255, c * tone)) for c in (166, 98, 152)))
    s.smooth(draw)
    return s


def standing_stone(seed):
    s = Sheet(72, 120)
    s.shadow(4, 98, 64, 20, 100)
    lean = (seed % 3 - 1) * 5
    rock = slabs((128, 128, 132), (96, 96), 91, gap=1.0, bevel=0)
    s.fill([(12, 112), (14 + lean, 40), (24 + lean, 12), (40 + lean, 5), (54 + lean, 18), (60 + lean, 56), (62, 112), (36, 116)], rock, down=0.35)
    s.fill([(14, 110), (17 + lean, 42), (26 + lean, 15), (36 + lean, 12), (30 + lean, 60), (30, 112)], rock, light=1.25, outline=None)
    for r in (10, 5):  # an old spiral mark
        s.d.arc([42 - r + lean, 52 - r, 42 + r + lean, 52 + r], 20, 320, fill=(74, 74, 84), width=2)
    return s


def town_gate():
    """The arch in the south wall."""
    s = Sheet(288, 210)
    for x in (0, 220):
        s.box(x + 4, 30, 60, 180, STONE, light=1.08, down=0.2)
        for k in range(3):
            s.box(x + 2 + k * 23, 8, 18, 26, STONE, light=1.2)
    s.box(62, 40, 164, 44, STONE, light=1.12)
    for k in range(5):
        s.box(68 + k * 32, 22, 22, 22, STONE, light=1.2)
    s.shade(64, 84, 160, 12, 0.5)
    s.rect(132, 48, 24, 30, (252, 206, 108), width=2)
    s.rect(142, 48, 4, 30, (70, 52, 44), outline=None)
    return s


def wall_top():
    """One square of battlements, for the front of a town wall."""
    s = Sheet(48, 34)
    s.box(0, 12, 48, 22, STONE, light=1.15)
    for x in (2, 26):
        s.box(x, 0, 18, 16, STONE, light=1.25)
    return s


def signpost():
    s = Sheet(64, 84)
    s.shadow(12, 70, 40, 12)
    s.rect(28, 12, 8, 68, (98, 70, 46))
    s.fill([(6, 18), (50, 18), (60, 27), (50, 36), (6, 36)], OAK_FLAT, light=1.2)
    s.fill([(58, 42), (16, 42), (6, 50), (16, 58), (58, 58)], OAK_FLAT, light=1.05)
    return s


# --- People ---

PEOPLE = {
    # The hero: long strawberry-blonde hair, a light blue tunic, leather vest, off-white trousers.
    "hero": {"hair": (230, 178, 116), "skin": (240, 198, 166), "top": (146, 96, 62), "legs": (232, 224, 208), "trim": (142, 194, 222), "style": "long", "cloak": (78, 118, 150), "boots": (112, 74, 50), "eyes": (52, 108, 168), "vest": True},
    "merchant": {"hair": (110, 82, 60), "skin": (228, 182, 146), "top": (176, 120, 62), "legs": (96, 80, 66), "trim": (228, 214, 180), "style": "cap", "hat": (150, 74, 56)},
    "innkeeper": {"hair": (86, 58, 46), "skin": (206, 156, 120), "top": (70, 112, 128), "legs": (70, 60, 70), "trim": (232, 226, 210), "style": "bun", "apron": True},
    "barkeep": {"hair": (60, 50, 50), "skin": (176, 122, 88), "top": (134, 60, 52), "legs": (64, 58, 64), "trim": (222, 206, 170), "style": "beard", "apron": True},
    "captain": {"hair": (70, 66, 72), "skin": (160, 108, 78), "top": (120, 128, 142), "legs": (58, 60, 74), "trim": (150, 58, 44), "style": "short", "cloak": (134, 52, 42), "steel": True},
    "smith": {"hair": (196, 132, 62), "skin": (232, 178, 146), "top": (112, 80, 58), "legs": (70, 62, 66), "trim": (70, 52, 42), "style": "beard", "apron": True},
    "keeper": {"hair": (206, 204, 210), "skin": (222, 180, 150), "top": (86, 82, 120), "legs": (76, 72, 106), "trim": (244, 208, 120), "style": "hood", "hat": (74, 70, 106), "robe": True},
    "elder": {"hair": (224, 222, 220), "skin": (230, 190, 162), "top": (108, 104, 84), "legs": (84, 76, 70), "trim": (196, 180, 146), "style": "beard", "hat": (118, 70, 66)},
    "guard": {"hair": (70, 60, 56), "skin": (232, 188, 156), "top": (136, 142, 154), "legs": (74, 76, 92), "trim": (70, 104, 92), "style": "helmet", "steel": True},
    "townswoman": {"hair": (54, 44, 52), "skin": (190, 136, 102), "top": (150, 90, 96), "legs": (120, 72, 80), "trim": (238, 224, 200), "style": "long", "robe": True},
}


def person(look, facing, step):
    """One frame, 48 x 72, feet at y = 68. facing: down, left, right or up."""
    if facing == "right":
        return person(look, "left", step).transpose(Image.FLIP_LEFT_RIGHT)
    s = Sheet(48, 72)
    s.shadow(11, 61, 26, 9, 110)
    side, back = facing == "left", facing == "up"
    swing = [0, 1, -1][step]
    bob = 1 if step else 0
    dark = lambda c, m=0.7: tuple(int(v * m) for v in c)
    light = lambda c, m=1.2: tuple(int(min(255, v * m)) for v in c)
    hair, skin, top, legs, trim = (look[k] for k in ("hair", "skin", "top", "legs", "trim"))
    boots = look.get("boots", (62, 48, 44))

    def draw(d, k):
        def oval(x0, y0, x1, y1, c, line=INK):
            d.ellipse([x0 * k, y0 * k, x1 * k, y1 * k], fill=c, outline=line, width=k)

        def shape(points, c, line=INK):
            d.polygon([(x * k, y * k) for x, y in points], fill=c, outline=line, width=k)

        def bar(x0, y0, x1, y1, c, line=INK, r=2):
            d.rounded_rectangle([x0 * k, y0 * k, x1 * k, y1 * k], r * k, fill=c, outline=line, width=k)
        y = -bob
        # Cloak behind the body when seen from the front or side.
        if "cloak" in look and not back:
            shape([(15, 38 + y), (33 if not side else 36, 38 + y), (36 if not side else 38, 60 + y), (12 if not side else 20, 60 + y)], dark(look["cloak"], 0.8))
        # Legs, or a robe.
        if look.get("robe"):
            shape([(16, 46 + y), (32, 46 + y), (35 + swing, 65), (13 + swing, 65)], legs)
            bar(17, 64, 23, 68, boots)
            bar(25, 64, 31, 68, boots)
        elif side:
            bar(20 - swing * 4, 53 + y, 26 - swing * 4, 65, dark(legs))
            bar(19 - swing * 4, 62, 26 - swing * 4, 68, dark(boots))
            bar(21 + swing * 4, 53 + y, 27 + swing * 4, 65, legs)
            bar(19 + swing * 4, 62, 27 + swing * 4, 68, boots)
        else:
            for x, lift in ((17, max(0, swing) * 3), (25, max(0, -swing) * 3)):
                bar(x, 53 + y, x + 6, 65 - lift, legs)
                bar(x - 0.5, 61 - lift, x + 6.5, 68 - lift, boots)
        # Far arm, body, near arm.
        covered = look.get("steel") or look.get("vest")  # sleeves and gloves in other colours
        sleeve = trim if covered else top
        if side:
            bar(21 - swing * 3, 41 + y, 26 - swing * 3, 54 + y, dark(sleeve))
            bar(17, 38 + y, 31, 57 + y, top, r=4)
        else:
            for x, way in ((11.5, swing), (31, -swing)):
                bar(x, 40 + y + way, x + 5.5, 54 + y + way, sleeve)
                oval(x, 51 + y + way, x + 5.5, 57 + y + way, boots if covered else skin)
            bar(15, 38 + y, 33, 57 + y, top, r=4)
            if look.get("steel") and not back:
                d.line([24 * k, 41 * k + y * k, 24 * k, 50 * k + y * k], fill=light(top, 1.35), width=k * 2)
        if look.get("vest") and not back and not side:
            for i in range(3):
                d.line([22 * k, (43 + i * 3 + y) * k, 26 * k, (45 + i * 3 + y) * k], fill=(244, 234, 210), width=k)
        if covered:
            bar(15.5 if not side else 17.5, 53 + y, 32.5 if not side else 30.5, 60 + y, trim, r=2)
        d.rectangle([(16 if not side else 18) * k, (51 + y) * k, (32 if not side else 30) * k, (53.5 + y) * k], fill=dark(boots, 0.9))
        if look.get("apron") and not back:
            bar(18, 44 + y, 30, 62 + y, trim, dark(trim))
        if not back and not look.get("apron") and not covered:
            shape([(20, 38 + y), (28, 38 + y), (24, 44 + y)], trim, None)
        if look.get("steel"):  # shoulder plates
            for x in ([(20, 29)] if side else [(11, 19), (29, 37)]):
                oval(x[0], 37 + y, x[1], 45 + y, light(top, 1.18))
        if side:
            bar(22 + swing * 3, 42 + y, 27 + swing * 3, 54 + y, sleeve)
            oval(21.5 + swing * 3, 51 + y, 27.5 + swing * 3, 57 + y, boots if covered else skin)
        if "cloak" in look and back:
            shape([(15, 38 + y), (33, 38 + y), (37, 61 + y), (11, 61 + y)], look["cloak"])
            d.line([24 * k, (44 + y) * k, 24 * k, (60 + y) * k], fill=dark(look["cloak"]), width=k)
        # Head: hair behind, face, hair in front.
        style = look["style"]
        if style == "hood" and not back:
            oval(10, 13 + y, 38, 46 + y, look["hat"])
        if style == "long" and not back:
            for x in ((29,) if side else (9.5, 31)):
                bar(x, 22 + y, x + 7.5, 48 + y, hair, r=3)
        oval(11, 12 + y, 37, 40 + y, skin)
        if not back:
            eyes = (17,) if side else (18, 27)
            for x in eyes:
                d.ellipse([x * k, (27 + y) * k, (x + 3.4) * k, (33 + y) * k], fill=look.get("eyes", (44, 34, 40)), outline=(40, 30, 40), width=k // 2)
                d.ellipse([(x + 0.5) * k, (27.8 + y) * k, (x + 1.8) * k, (29.6 + y) * k], fill=(255, 255, 255))
                d.line([(x - 0.8) * k, (25 + y) * k, (x + 4) * k, (25 + y) * k], fill=dark(hair, 0.8), width=k)
            d.line([(22 if not side else 15) * k, (36 + y) * k, (26 if not side else 18) * k, (36 + y) * k], fill=dark(skin, 0.6), width=k)
            if style == "beard":
                shape([(12, 31 + y), (16, 33 + y), (24, 34 + y), (32, 33 + y), (36, 31 + y), (33, 41 + y), (24, 47 + y), (15, 41 + y)] if not side else [(12, 32 + y), (22, 34 + y), (28, 30 + y), (28, 40 + y), (18, 46 + y), (12, 39 + y)], hair)
        cover = look.get("hat") if style in ("hood",) else hair
        if back:
            oval(10, 10 + y, 38, 40 + y, cover)
            if style == "long":
                bar(11, 20 + y, 37, 49 + y, hair, r=7)
                d.rectangle([12 * k, (17 + y) * k, 36 * k, (30 + y) * k], fill=hair)
                for x in (17, 24, 31):
                    d.line([x * k, (30 + y) * k, x * k, (46 + y) * k], fill=dark(hair, 0.8), width=k)
        else:
            if side:
                shape([(11, 27 + y), (12, 17 + y), (20, 10 + y), (31, 11 + y), (38, 20 + y), (37, 34 + y), (31, 39 + y), (27, 30 + y), (26, 22 + y), (17, 22 + y)], cover)
            else:
                shape([(10.5, 32 + y), (10, 20 + y), (16, 11 + y), (24, 9 + y), (32, 11 + y), (38, 20 + y), (37.5, 32 + y), (34, 24 + y), (28, 20 + y), (21, 24 + y), (15, 23 + y)], cover)
            d.arc([15 * k, 13 * k + y * k, 33 * k, 26 * k + y * k], 205, 300, fill=light(cover, 1.35), width=int(k * 1.6))
        if style == "bun":
            oval(18, 4 + y, 30, 14 + y, hair)
        if style == "cap" or (style == "beard" and "hat" in look):
            shape([(9, 21 + y), (11, 13 + y), (19, 8 + y), (31, 8 + y), (38, 14 + y), (39, 21 + y), (24, 18 + y)], look["hat"])
        if style == "helmet":
            shape([(9, 26 + y), (10, 16 + y), (17, 9 + y), (24, 6 + y), (31, 9 + y), (38, 16 + y), (39, 26 + y), (24, 22 + y)], light(top, 1.15))
            bar(8, 23 + y, 40, 27 + y, light(top, 1.35), r=1)
    s.smooth(draw, 6)
    return s.img


def walk_sheet(look):
    sheet = Image.new("RGBA", (48 * 3, 72 * 4))
    for row, facing in enumerate(("down", "left", "right", "up")):
        for step in range(3):
            sheet.paste(person(look, facing, step), (48 * step, 72 * row))
    return sheet


WATER = water()


def main():
    for name, texture in {
        "grass": grass(), "moor": grass((112, 116, 62), 7), "cobble": cobble(), "flags": slabs((146, 140, 122), (24, 24), 12, spread=0.07),
        "pavers": herringbone(), "dirt": dirt(), "water": WATER, "wall": STONE * 0.86, "steps": steps(),
    }.items():
        save(picture(np.clip(texture, 0, 255)), "ground_" + name)
    props = {
        "church": church(), "inn": inn(), "bar": bar(), "hall": hall(), "cottage_moss": cottage(MOSS_ROOF, 1), "cottage_brown": cottage(BROWN_ROOF, 2),
        "store_house": store_house(), "stall_potions": stall([(170, 58, 52), (78, 128, 70), (70, 104, 160)]),
        "stall_food": stall([(214, 118, 46), (104, 140, 62), (190, 60, 48), (222, 190, 120)]), "fountain": fountain(), "lamp": lamp(),
        "oak": tree(190, 230, (146, 160, 48), 3), "tree": tree(140, 170, (86, 138, 66), 4), "pine": tree(130, 190, (62, 104, 72), 6, (86, 66, 52)),
        "hedge": hedge(2), "hedge_long": long_hedge(), "balustrade": balustrade(), "pillar": pillar(), "board": board(), "bench": bench(), "crates": crates(), "barrel": barrel(),
        "well": well(), "flowers": flowers(8), "heather": heather(9), "stone_a": standing_stone(1), "stone_b": standing_stone(2),
        "gate": town_gate(), "wall_top": wall_top(), "signpost": signpost(),
    }
    for name, sheet in props.items():
        save(sheet.img, "prop_" + name)
    for name, look in PEOPLE.items():
        save(walk_sheet(look), "walk_" + name)


if __name__ == "__main__":
    main()
