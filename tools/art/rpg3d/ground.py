"""The ground of a whole map, modelled stone by stone and rendered as one
picture, so no pattern repeats and every wall, stall and tree throws a shadow.

The map comes from game/scripts/rpg_maps.gd, so this must be run again after
the ground, walls or props of a map change.
"""
import ast
import math
import os
import re

import numpy as np
from scipy.spatial import Voronoi
from shapely.geometry import Polygon, box as rect

import kit
import buildings  # noqa: F401  (adds its models to the list)
import models
from kit import vary

MAPS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../game/scripts/rpg_maps.gd")
FLAG, COBBLE, PAVER = (124, 115, 91), (134, 121, 84), (113, 106, 87)
WALL, TREAD, KERB = (124, 111, 84), (152, 137, 106), (138, 129, 102)
EARTH = (74, 66, 46)
TERRACE = 3.0  # how much higher the ground is above the first wall


def read_map(name):
    text = open(MAPS).read()
    text = text[text.index("const MAPS := ") + 14:]
    text = text[:text.index("\n}\n") + 2]
    return ast.literal_eval(text)[name]


class Ground:
    def __init__(self, name, view):
        self.info = read_map(name)
        self.w, self.h = self.info["size"]
        self.view = view
        self.m = kit.Model()
        self.rng = np.random.default_rng(77)
        walls = [p for p in self.info["ground"] if p[0] == "wall"]
        self.edge = walls[0][2] if name == "town" else -99  # the row where the terrace ends
        self.names = np.array([p[0] for p in self.info["ground"]])
        self.owner = np.full((self.h * 2, self.w * 2), -1)
        for i, (_, x, y, w, h) in enumerate(self.info["ground"]):
            self.owner[int(y * 2):int((y + h) * 2), int(x * 2):int((x + w) * 2)] = i
        self.stairs = [(i, x, y, w) for i, (n, x, y, w, h) in enumerate(self.info["ground"]) if n == "steps" and y == self.edge]
        for i, x, y, w in self.stairs:  # the flight is cut one square back into the terrace
            self.owner[(y - 1) * 2:y * 2, x * 2:(x + w) * 2] = i

    def level(self, row):
        return TERRACE if row < self.edge else 0.0

    def at(self, x, row, up=0.0):
        """Map square to model space."""
        z = self.level(row)
        return x, -(row + z), z + up

    def inside(self, x0, y0, x1, y1):
        a, b, c, d = self.view
        return x1 > a - 3 and x0 < c + 3 and y1 > b - 3 and y0 < d + 3

    def runs(self, i, x, y, w, h, step=1.0):
        """Rows of a patch, cut where a later patch covers it: [x0, x1, y0, y1]."""
        out, row = [], y
        while row < y + h - 1e-6:
            line = self.owner[int(row * 2), int(x * 2):int((x + w) * 2)] == i
            start = None
            for k, on in enumerate(list(line) + [False]):
                if on and start is None:
                    start = k
                if not on and start is not None:
                    out.append([x + start / 2, x + k / 2, row, min(row + step, y + h)])
                    start = None
            row += step
        return [r for r in out if self.inside(r[0], r[2], r[1], r[3])]

    def slab(self, key, spots, colour, light, high=0.07, cut=0.022, gap=0.022, tilt=0.012):
        """Flat stones: [x0, x1, row0, row1], each at its own slight angle."""
        c, s, spin = [], [], []
        for x0, x1, y0, y1 in spots:
            x, y, z = self.at((x0 + x1) / 2, (y0 + y1) / 2, high / 2 - 0.07 + self.rng.uniform(-0.007, 0.007))
            c.append([x, y, z])
            s.append([x1 - x0 - gap, y1 - y0 - gap, high])
            spin.append(kit.turn(self.rng.normal(0, tilt), self.rng.normal(0, tilt)))
        if c:
            self.m[key].boxes(c, s, vary(self.rng, colour, len(c), light, 0.012), cut, np.array(spin))

    def base(self, i, patch, colour, down):
        for x0, x1, y0, y1 in self.runs(i, *patch, 0.5):
            _, y, z = self.at(0, y0)
            self.m["earth"].box(x0, x1, y - (y1 - y0), y, z - 0.3, z - down, colour, 0)

    # --- one builder for each kind of ground ---

    def flags(self, i, patch):
        self.base(i, patch, EARTH, 0.05)
        spots = []
        for x0, x1, y0, y1 in self.runs(i, *patch):
            x = x0
            while x < x1 - 0.01:
                w = self.rng.choice([0.75, 1.0, 1.0, 1.25, 1.5])
                if x1 - x - w < 0.6:
                    w = x1 - x
                    if w > 1.6:
                        w /= 2
                if self.rng.random() < 0.13:
                    spots += [[x, x + w, y0, y0 + 0.5], [x, x + w, y0 + 0.5, y1]]
                else:
                    spots.append([x, x + w, y0, y1])
                x += w
        self.slab("stone", spots, FLAG, 0.055)

    def pavers(self, i, patch):
        """Two-by-one bricks laid in a zigzag."""
        self.base(i, patch, EARTH, 0.05)
        x0, y0, w, h = patch
        spots = []
        for r in range(-2, int(h * 2) + 2):
            for c in range(-2, int(w * 2) + 2):
                k = (c - r) % 4
                a, b = x0 + c / 2, y0 + r / 2
                p = [a, a + 1, b, b + 0.5] if k == 0 else [a, a + 0.5, b, b + 1] if k == 3 else None
                if not p:
                    continue
                p = [max(p[0], x0), min(p[1], x0 + w), max(p[2], y0), min(p[3], y0 + h)]
                if p[1] - p[0] < 0.1 or p[3] - p[2] < 0.1 or not self.inside(p[0], p[2], p[1], p[3]):
                    continue
                if self.owner[int((p[2] + 0.1) * 2), int((p[0] + 0.1) * 2)] == i:
                    if p[3] - p[2] > 0.6 and self.owner[int((p[2] + 0.6) * 2), int((p[0] + 0.1) * 2)] != i:
                        p[3] = p[2] + 0.5
                    spots.append(p)
        self.slab("stone", spots, PAVER, 0.07)

    def cobble(self, i, patch):
        self.base(i, patch, EARTH, 0.045)
        x, y, w, h = patch
        a, b, c, d = self.view
        x0, y0, x1, y1 = max(x, a - 2), max(y, b - 2), min(x + w, c + 2), min(y + h, d + 2)
        if x1 <= x0 or y1 <= y0:
            return
        pitch = 0.36
        cols, rows = int((x1 - x0) / pitch) + 4, int((y1 - y0) / pitch) + 4
        gx, gy = np.meshgrid(np.arange(cols), np.arange(rows))
        points = np.stack([(gx + 0.5 * (gy % 2)).ravel(), gy.ravel()], 1) * pitch + [x0 - pitch, y0 - pitch]
        points += self.rng.uniform(-0.13, 0.13, points.shape)
        cells = Voronoi(points)
        shape = self.m["cobble"]
        for k in range(len(points)):
            region = cells.regions[cells.point_region[k]]
            if not region or -1 in region:
                continue
            p = Polygon(cells.vertices[region]).intersection(rect(x, y, x + w, y + h))
            if p.is_empty or p.geom_type != "Polygon" or p.area < 0.012:
                continue
            mx, my = p.centroid.x, p.centroid.y
            if not (0 <= my * 2 < self.owner.shape[0] and 0 <= mx * 2 < self.owner.shape[1]) or self.owner[int(my * 2), int(mx * 2)] != i:
                continue
            p = p.buffer(-0.075).buffer(0.058, quad_segs=3)
            if p.is_empty or p.geom_type != "Polygon":
                continue
            ring = np.array(p.exterior.coords)[:-1]
            if not p.exterior.is_ccw:
                ring = ring[::-1]
            n, top = len(ring), self.rng.uniform(-0.012, 0.022)
            mid = np.array([p.centroid.x, p.centroid.y])
            lean = self.rng.normal(0, 0.09, 2)
            levels = []
            for size, up in ((1.0, -0.06), (0.97, -0.02), (0.84, 0.012), (0.5, 0.03)):
                q = mid + (ring - mid) * size
                levels.append(np.stack(self.at(q[:, 0], mid[1])[:1] + (-(q[:, 1] + self.level(mid[1])), np.full(n, self.level(mid[1]) + up + top) + (q - mid) @ lean), 1))
            v = np.concatenate(levels + [np.array([[mid[0], -(mid[1] + self.level(mid[1])), self.level(mid[1]) + 0.034 + top]])])
            faces = []
            for lv in range(3):
                for j in range(n):
                    e = (j + 1) % n
                    faces.append([lv * n + j, (lv + 1) * n + j, (lv + 1) * n + e, lv * n + e])
            faces += [[3 * n + j, 4 * n, 3 * n + (j + 1) % n] for j in range(n)]
            shape.add(v, faces, vary(self.rng, COBBLE, 1, 0.12, 0.02)[0])

    # Grass, earth and water meet in wandering lines, not along the squares.

    def kind(self, x, y):
        """The name of the ground at many points at once."""
        x, y = np.clip(x, 0, self.w - 0.01), np.clip(y, 0, self.h - 0.01)
        return self.names[self.owner[(y * 2).astype(int), (x * 2).astype(int)]]

    def drift(self, x, y):
        """What the ground is a little way off, to a wandering distance."""
        dx = 0.25 * np.sin(y * 1.7 + x * 0.8 + 1) + 0.13 * np.sin(y * 4.1 - x * 2.3) + 0.05 * np.sin(y * 13 + x * 9)
        dy = 0.25 * np.sin(x * 1.6 - y * 0.7 + 2) + 0.13 * np.sin(x * 3.9 + y * 2.6) + 0.05 * np.sin(x * 12 + y * 11)
        return self.kind(x, y), self.kind(x + dx, y + dy)

    def green(self, x, y):
        here, there = self.drift(x, y)
        lawn = np.isin(here, ("grass", "moor"))
        wild = np.isin(here, ("dirt", "water"))
        return (lawn & ~np.isin(there, ("dirt", "water"))) | (wild & np.isin(there, ("grass", "moor")))

    def meadow(self):
        """All the grass on the map, in one go."""
        a, b, c, d = self.view
        x0, y0, x1, y1 = max(0, a - 2), max(0, b - 2), min(self.w, c + 2), min(self.h, d + 2)
        rng, step = self.rng, 0.125
        gx, gy = np.meshgrid(np.arange(x0, x1, step), np.arange(y0, y1, step))
        gx, gy = gx.ravel(), gy.ravel()
        here, there = self.drift(gx + step / 2, gy + step / 2)
        bare = (here == "dirt") | (np.isin(here, ("grass", "moor")) & (there == "dirt"))
        ex, ey = gx[bare], gy[bare]  # the roads, just under the grass
        n, ez = len(ex), np.where(ey < self.edge, TERRACE, 0.0)
        quad = np.stack([np.stack([ex + ox * step, -(ey + oy * step + ez), ez - 0.05], 1) for ox, oy in ((0, 1), (1, 1), (1, 0), (0, 0))], 1)
        self.m["earth"].add(quad, np.arange(n * 4).reshape(n, 4), np.tile(np.array((128, 108, 76)), (n * 4, 1)))
        on = self.green(gx + step / 2, gy + step / 2)
        gx, gy = gx[on], gy[on]
        moor = self.kind(gx, gy) != "grass"
        moor &= "moor" in self.names
        z = np.where(gy < self.edge, TERRACE, 0.0)
        n = len(gx)
        quad = np.stack([np.stack([gx + ox * step, -(gy + oy * step + z), z - 0.03], 1) for ox, oy in ((0, 1), (1, 1), (1, 0), (0, 0))], 1)
        tint = np.where(moor[:, None], (98, 98, 48), (104, 118, 40))
        self.m["earth"].add(quad, np.arange(n * 4).reshape(n, 4), np.repeat(tint, 4, 0))
        n = int((x1 - x0) * (y1 - y0) * 540)
        x, y = rng.uniform(x0, x1, n), rng.uniform(y0, y1, n)
        # A few blades stray over the edge.
        on = self.green(x + rng.normal(0, 0.06, n), y + rng.normal(0, 0.06, n)) & np.isin(self.kind(x, y), ("grass", "moor", "dirt", "water"))
        x, y = x[on], y[on]
        n = len(x)
        z = np.where(y < self.edge, TERRACE, 0.0)
        high = rng.uniform(0.05, 0.13, n)
        tint = vary(rng, (122, 139, 47), n, 0.2, 0.05)
        if "moor" in self.names:  # rougher, browner, and higher in tussocks
            clump = np.sin(x * 1.7 + np.sin(y * 1.3)) + np.sin(y * 2.1 + 1.3 * np.sin(x * 0.9))
            high *= 1.15 + 0.5 * np.clip(clump, 0, 2)
            dry = np.clip(0.5 + 0.35 * np.sin(x * 0.8 + 1) * np.sin(y * 0.7) + 0.15 * clump, 0, 1)[:, None]
            tint = vary(rng, (100, 116, 48), n, 0.2, 0.05) * (1 - dry) + vary(rng, (136, 122, 66), n, 0.2, 0.05) * dry
        self.m["grass"].blades(rng, np.stack([x, -(y + z), z - 0.03], 1), high, tint, 0.4, 0.02)

    def kerbs(self, i):
        """Stones wherever a lawn meets paving."""
        own = np.argwhere(self.owner == i) / 2
        stones, k = [], 0.13
        for cy, cx in own:
            if not self.inside(cx, cy, cx, cy):
                continue
            for dx, dy in ((-0.5, 0), (0.5, 0), (0, -0.5), (0, 0.5)):
                px, py = cx + dx + 0.25, cy + dy + 0.25
                if not (0 <= px < self.w and 0 <= py < self.h) or str(self.kind(np.array(px), np.array(py))) not in ("cobble", "flags", "pavers"):
                    continue
                if dx:
                    e = cx + (0.5 if dx > 0 else 0)
                    stones.append([e - k, e + k, cy, cy + 0.5])
                else:
                    e = cy + (0.5 if dy > 0 else 0)
                    stones.append([cx, cx + 0.5, e - k, e + k])
        self.slab("stone", stones, KERB, 0.1, 0.17, 0.03, 0.02, 0.02)

    def grass(self, i, patch):
        self.kerbs(i)

    def moor(self, i, patch):
        pass

    def rocks(self, x, y, size, colour=(122, 114, 96)):
        for a, b, r in zip(x, y, size):
            z = self.level(b)
            r3 = r * self.rng.uniform(0.75, 1.25, 3) * [1, 0.8, 0.62]
            self.m["cobble"].ball((a, -(b + z), z - 0.02), r3, vary(self.rng, colour, 1, 0.14, 0.03)[0], 9)

    def scatter(self, patch, n, wide=0.45):
        """Points inside a patch, and points near where the grass begins round it."""
        x, y, w, h = patch
        px, py = self.rng.uniform(x - wide, x + w + wide, n), self.rng.uniform(y - wide, y + h + wide, n)
        near = np.zeros(n, bool)
        here = self.green(px, py)
        for a in np.arange(8) * math.pi / 4:
            near |= self.green(px + 0.13 * np.cos(a), py + 0.13 * np.sin(a)) != here
        return px, py, near, ~here

    def dirt(self, i, patch):
        x, y, w, h = patch
        z = self.level(y)
        rng = self.rng
        n = int(w * h * 9)
        px, py, near, bare = self.scatter(patch, n)
        keep = bare & (rng.random(n) < np.where(near, 1, 0.45)) & (self.kind(px, py) == "dirt")
        self.rocks(px[keep], py[keep], rng.uniform(0.02, 0.055, n)[keep] * np.where(near[keep], 1.5, 1), (138, 124, 98))
        # Flat worn stones, where people have mended the road.
        for _ in range(int(w * h * 0.5)):
            a, b = rng.uniform(x + 0.4, x + w - 0.4), rng.uniform(y + 0.4, y + h - 0.4)
            if self.kind(np.array(a), np.array(b)) == "dirt":
                self.m["cobble"].lathe([[0.17, -0.06], [0.15, -0.035], [0, -0.03]], (a, -(b + z), z), vary(rng, (132, 120, 94), 1, 0.1)[0], 9, lambda t, _, o=rng.uniform(0, 6): 1 + 0.22 * np.sin(t * 2 + o) + 0.1 * np.sin(t * 3 + o))

    def water(self, i, patch):
        x, y, w, h = patch
        z = self.level(y)
        rng = self.rng
        self.m["earth"].box(x - 0.7, x + w + 0.7, -(y + h + z) - 0.7, -(y + z) + 0.7, z - 0.6, z - 0.45, EARTH, 0)
        self.m["water"].box(x - 0.7, x + w + 0.7, -(y + h + z) - 0.7, -(y + z) + 0.7, z - 0.4, z - 0.14, (46, 78, 74), 0)
        px, py, near, bare = self.scatter(patch, int(w * h * 26), 0.6)
        pick = np.flatnonzero(near)
        shore = pick[: len(pick) * 2 // 3]
        self.rocks(px[shore], py[shore], rng.uniform(0.05, 0.17, len(shore)))
        for q in pick[len(pick) * 2 // 3:][::4]:  # reeds
            n = 26
            at = np.stack([px[q] + rng.normal(0, 0.09, n), -(py[q] + z) + rng.normal(0, 0.06, n), np.full(n, z - 0.12)], 1)
            self.m["grass"].blades(rng, at, rng.uniform(0.3, 0.65, n), vary(rng, (104, 116, 52), n, 0.2), 0.16, 0.024)
        for _ in range(int(w * h * 0.6)):  # lily pads
            a, b = rng.uniform(x + 0.5, x + w - 0.5), rng.uniform(y + 0.4, y + h - 0.4)
            self.m["leaf"].lathe([[0.12, 0], [0, 0.004]], (a, -(b + z), z - 0.13), vary(rng, (78, 104, 52), 1, 0.15)[0], 9)

    def leaves(self):
        """Fallen leaves under the trees."""
        rng = self.rng
        for name, x, y in self.info["props"]:
            if name in ("tree", "oak") and self.inside(x - 2, y - 2, x + 2, y + 1):
                n = 90
                px, py = x + rng.normal(0, 1.1, n), y - 0.4 + rng.normal(0, 0.6, n)
                keep = np.abs(py - self.edge) > 0.5
                z = np.where(py < self.edge, TERRACE, 0.0)
                at = np.stack([px, -(py + z), z + 0.09], 1)[keep]
                self.m["leaf"].leaves(rng, at, np.tile([0.0, 0, 2.0], (len(at), 1)), 0.05, vary(rng, (138, 116, 46), len(at), 0.25, 0.12))

    def wall(self, i, patch):
        x, y, w, h = patch
        a, _, c, _ = self.view
        x0, x1 = max(x, math.floor(a) - 3), min(x + w, math.ceil(c) + 3)
        for _, sx, sy, sw in self.stairs:
            if sy == y and x0 < sx < x1:
                self.wall(i, [x0, y, sx - x0, h])
                self.wall(i, [sx + sw, y, x1 - sx - sw, h])
                return
        if x1 <= x0:
            return
        # Either the face of the terrace, or a wall standing by itself on the row below.
        terrace = self.edge == y
        top, face = (TERRACE, -(y + TERRACE)) if terrace else (h, -(y + h))
        rng = self.rng
        wall = kit.Model()
        # Long, low, dark courses, so a wall never looks like something to walk on.
        models.masonry(wall["stone"], rng, x0, x1, 0.34, h, 0, WALL, 0.222, (0.55, 1.15), 0.2, 0.1)
        models.masonry(wall["stone"], rng, x0, x1, 0, 0.34, -0.07, np.array(WALL) * 0.92, 0.34, (0.7, 1.3), 0.25, 0.09)
        for key, shape in wall.items():
            self.merge(key, shape, np.concatenate(shape.v) + [0, face, top - h])
        if not terrace:
            self.m["stone"].box(x0, x1, face + 0.1, face + 0.4, 0, h, np.array(WALL) * 0.7, 0)
        # Weeds along the foot.
        n = int((x1 - x0) * 26)
        p = np.stack([rng.uniform(x0, x1, n), face - 0.09 - np.abs(rng.normal(0, 0.04, n)), np.full(n, top - h)], 1)
        p = p[np.sin(p[:, 0] * 2.3) + np.sin(p[:, 0] * 0.9 + 1) > 0.35]
        self.m["grass"].blades(rng, p, rng.uniform(0.08, 0.24, len(p)), vary(rng, (84, 98, 42), len(p), 0.2), 0.4, 0.02)

    def merge(self, key, shape, v):
        into = self.m[key]
        for f, n in zip(shape.f, shape.n):
            into.f.append(f + into.count)
            into.n.append(n)
        into.v.append(v)
        into.c.append(np.concatenate(shape.c))
        into.count += len(v)

    def steps(self, i, patch):
        x, y, w, h = patch
        rng, n = self.rng, 9
        deep, rise = 1.0, TERRACE / n
        back = -(y + TERRACE) + deep
        s = self.m["stone"]
        for k in range(n):
            z, front = TERRACE - (k + 1) * rise + rise, back - k * deep / n
            a = x + 0.2
            while a < x + w - 0.2 - 0.01:
                b = a + rng.uniform(0.7, 1.4)
                b = x + w - 0.2 if x + w - 0.2 - b < 0.5 else b
                col = vary(rng, TREAD, 1, 0.07)[0]
                s.boxes([[(a + b) / 2, front - 0.12, z - 0.05]], [[b - a - 0.015, 0.36, 0.1]], col, 0.02)
                s.boxes([[(a + b) / 2, front - 0.08, z - 0.1 - (rise - 0.1) / 2]], [[b - a - 0.01, 0.24, rise - 0.1]], col * 0.6, 0.01)
                a = b
        for side in (x - 0.3, x + w):  # the cut sides of the terrace
            s.box(side, side + 0.3, back - deep - 0.05, back, 0, TERRACE + 0.01, np.array(WALL) * 0.9, 0)
        for side in (x - 0.02, x + w - 0.2):  # stone strings down each side
            for k in range(n):
                s.box(side, side + 0.22, back - (k + 1) * deep / n - 0.2, back + 0.1, TERRACE - (k + 1) * rise, TERRACE - k * rise + 0.09, vary(rng, KERB, 1, 0.07)[0], 0.025)

    def build(self):
        for i, (name, *patch) in enumerate(self.info["ground"]):
            getattr(self, name)(i, patch)
        self.meadow()
        self.leaves()
        self.m.place()
        made = {}
        rows = [[r[0], x + 0.5, r[3]] for r in self.info["rows"] for x in range(r[1], r[2]) if r[0] != "wall_top"]
        for name, x, y in self.info["props"] + rows:
            if name in models.MODELS and self.inside(x - 5, y - 8, x + 5, y + 2):
                if name not in made:
                    made[name] = models.make(name)
                z = self.level(y - 0.2)  # rails and pillars on the edge belong to the terrace
                made[name].place((x, -(y + z), z), seen=False)


def render(name, path, view=None, samples=64):
    info = read_map(name)
    view = view or [0, 0, *info["size"]]
    scene = kit.fresh(samples)
    Ground(name, view).build()
    kit.shoot(path, view[0], view[2], -view[3], -view[1])
