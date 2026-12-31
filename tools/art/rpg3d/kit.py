"""Building blocks for Lanternmoor's town art: small 3D models, made from
numbers, that Blender lights and turns into flat pictures.

One unit is one map square (48 pixels). The camera looks down at 45 degrees and
the picture is stretched back, so one unit of depth and one unit of height are
both exactly 48 pixels tall on screen, as in classic top-down RPGs.
"""
import math

import bpy
import numpy as np

CELL = 48
SOFTEN = 0.8  # how much of each colour's strength to keep, for a muted town


def linear(c):
    c = np.asarray(c, float) / 255
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def vary(rng, colour, n, light=0.1, hue=0.014):
    """n versions of a colour, each a little lighter, darker, warmer or cooler."""
    c = np.tile(np.asarray(colour, float), (n, 1))
    return np.clip(c * (1 + rng.uniform(-light, light, (n, 1))) * (1 + rng.uniform(-hue, hue, (n, 3))), 0, 255)


def _box_shape():
    """A box with cut edges: 24 corners, listed so every face looks outwards."""
    corner = [(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
    index = {(c, a): i * 3 + a for i, c in enumerate(corner) for a in range(3)}
    signs = np.array([c for c in corner for _ in range(3)], float)
    keep = np.array([[1.0 if k == a else 0.0 for k in range(3)] for _ in corner for a in range(3)])
    faces = []
    for a in range(3):
        b, c = (a + 1) % 3, (a + 2) % 3
        for s in (-1, 1):
            ring = []
            for sb, sc in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                p = [0, 0, 0]
                p[a], p[b], p[c] = s, sb, sc
                ring.append(index[tuple(p), a])
            faces.append(ring)
        for sa in (-1, 1):
            for sb in (-1, 1):
                p, q = [0, 0, 0], [0, 0, 0]
                p[a], p[b], p[c] = sa, sb, -1
                q[a], q[b], q[c] = sa, sb, 1
                faces.append([index[tuple(p), a], index[tuple(q), a], index[tuple(q), b], index[tuple(p), b]])
    faces += [[index[c, 0], index[c, 1], index[c, 2]] for c in corner]
    points = signs * (1 - 0.2 * (1 - keep))
    out = []
    for f in faces:
        n = np.cross(points[f[1]] - points[f[0]], points[f[2]] - points[f[0]])
        out.append(f if n @ points[f].mean(0) > 0 else f[::-1])
    return signs, 1 - keep, out


SIGNS, CUT, BOX_FACES = _box_shape()


def turn(x=0.0, y=0.0, z=0.0):
    """A rotation, in radians, round x, then y, then z."""
    cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    return np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]) @ np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])


class Shape:
    """A pile of faces that share one material."""

    def __init__(self):
        self.v, self.f, self.n, self.c, self.count = [], [], [], [], 0

    def add(self, points, faces, colour):
        """faces: a list of lists, or an array (all the same size)."""
        points = np.asarray(points, float).reshape(-1, 3)
        colour = np.asarray(colour, float)
        if colour.ndim == 1:
            colour = np.tile(colour, (len(points), 1))
        if isinstance(faces, np.ndarray):
            self.f.append(faces.reshape(-1) + self.count)
            self.n.append(np.full(len(faces), faces.shape[1]))
        else:
            self.f.append(np.concatenate([np.asarray(f) for f in faces]) + self.count)
            self.n.append(np.array([len(f) for f in faces]))
        self.v.append(points)
        self.c.append(colour)
        self.count += len(points)

    def boxes(self, centre, size, colour, cut=0.02, spin=None):
        """Many boxes at once. centre, size: n x 3. spin: one 3 x 3 or n of them."""
        centre = np.atleast_2d(np.asarray(centre, float))
        n = len(centre)
        half = np.broadcast_to(np.asarray(size, float) / 2, (n, 3))
        cut = np.minimum(np.broadcast_to(np.asarray(cut, float), (n,)), half.min(1) * 0.8)
        p = SIGNS[None] * (half[:, None] - CUT[None] * cut[:, None, None])
        if spin is not None:
            p = np.einsum("nij,nkj->nki", np.broadcast_to(spin, (n, 3, 3)), p)
        p = p + centre[:, None]
        colour = np.broadcast_to(np.asarray(colour, float), (n, 3))
        step = np.arange(n)[:, None, None] * 24
        flat = np.repeat(colour, 24, 0)
        first = True
        for size_ in (4, 3):
            faces = np.array([f for f in BOX_FACES if len(f) == size_])
            faces = (faces[None] + step).reshape(-1, size_)
            if first:
                base = self.count
                self.add(p, faces, flat)
                first = False
            else:
                self.f.append(faces.reshape(-1) + base)
                self.n.append(np.full(len(faces), size_))

    def box(self, x0, x1, y0, y1, z0, z1, colour, cut=0.02):
        self.boxes([[(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2]], [[x1 - x0, y1 - y0, z1 - z0]], colour, cut)

    def sheet(self, grid, colour):
        """A cloth of points, rows x columns x 3, seen from both sides."""
        h, w = grid.shape[:2]
        i = np.arange((h - 1) * w).reshape(h - 1, w)[:, :-1].reshape(-1)
        self.add(grid, np.stack([i, i + 1, i + w + 1, i + w], 1), np.broadcast_to(colour, (h, w, 3)).reshape(-1, 3))

    def lathe(self, profile, at, colour, sides=20, wobble=None):
        """Spins a [radius, height] outline round an upright axis."""
        profile = np.asarray(profile, float)
        a = np.arange(sides + 1) * math.tau / sides
        r = np.repeat(profile[:, :1], sides + 1, 1)
        if wobble is not None:
            r = r * wobble(a[None], profile[:, 1:])
        grid = np.stack([at[0] + r * np.cos(a), at[1] + r * np.sin(a), at[2] + np.repeat(profile[:, 1:], sides + 1, 1)], 2)
        self.sheet(grid, colour)

    def tube(self, path, radius, colour, sides=8):
        path = np.asarray(path, float)
        radius = np.broadcast_to(np.asarray(radius, float), (len(path),))
        along = np.gradient(path, axis=0)
        along /= np.linalg.norm(along, axis=1, keepdims=True) + 1e-9
        side = np.cross(along, [0.31, 0.87, 0.38])
        side /= np.linalg.norm(side, axis=1, keepdims=True) + 1e-9
        up = np.cross(along, side)
        a = np.arange(sides + 1) * math.tau / sides
        grid = path[:, None] + radius[:, None, None] * (side[:, None] * np.cos(a)[None, :, None] + up[:, None] * np.sin(a)[None, :, None])
        self.sheet(grid, colour)

    def ball(self, at, radius, colour, sides=12):
        t = np.linspace(-math.pi / 2, math.pi / 2, sides // 2 + 2)
        rx, ry, rz = np.broadcast_to(np.asarray(radius, float), (3,))
        a = np.arange(sides + 1) * math.tau / sides
        grid = np.stack([at[0] + rx * np.cos(t)[:, None] * np.cos(a), at[1] + ry * np.cos(t)[:, None] * np.sin(a), np.repeat(at[2] + rz * np.sin(t)[:, None], sides + 1, 1)], 2)
        self.sheet(grid, colour)

    def leaves(self, rng, at, facing, size, colour, thin=0.55):
        """One small pointed leaf at each point, roughly facing outwards."""
        n = len(at)
        facing = facing + rng.normal(0, 0.45, (n, 3))
        facing /= np.linalg.norm(facing, axis=1, keepdims=True) + 1e-9
        a = np.cross(facing, rng.normal(0, 1, (n, 3)))
        a /= np.linalg.norm(a, axis=1, keepdims=True) + 1e-9
        b = np.cross(facing, a)
        size = np.broadcast_to(size, (n,))[:, None]
        p = np.stack([at - a * size, at - b * size * thin, at + a * size, at + b * size * thin], 1)
        self.add(p, np.arange(n * 4).reshape(n, 4), np.repeat(colour, 4, 0))

    def blades(self, rng, at, height, colour, lean=0.35, width=0.022):
        """Blades of grass standing on points, dark at the foot."""
        n = len(at)
        way = rng.uniform(0, math.tau, n)
        side = np.stack([np.cos(way), np.sin(way), np.zeros(n)], 1) * width
        tip = np.stack([rng.normal(0, lean, n), rng.normal(0, lean, n), np.ones(n)], 1) * np.broadcast_to(height, (n,))[:, None]
        p = np.stack([at - side, at + side, at + tip], 1)
        c = np.repeat(colour, 3, 0) * np.tile([[0.72], [0.72], [1.1]], (n, 1))
        self.add(p, np.arange(n * 3).reshape(n, 3), np.clip(c, 0, 255))

    def bounds(self):
        v = np.concatenate(self.v)
        return v

    def build(self, name, material, smooth):
        v, f, n = np.concatenate(self.v), np.concatenate(self.f), np.concatenate(self.n)
        mesh = bpy.data.meshes.new(name)
        mesh.vertices.add(len(v))
        mesh.vertices.foreach_set("co", v.reshape(-1).astype(np.float32))
        mesh.loops.add(len(f))
        mesh.loops.foreach_set("vertex_index", f.astype(np.int32))
        mesh.polygons.add(len(n))
        mesh.polygons.foreach_set("loop_start", (np.cumsum(n) - n).astype(np.int32))
        mesh.polygons.foreach_set("loop_total", n.astype(np.int32))
        tint = np.concatenate(self.c)
        tint = tint.mean(1, keepdims=True) + (tint - tint.mean(1, keepdims=True)) * SOFTEN
        c = np.concatenate([linear(np.clip(tint, 0, 255)), np.ones((len(v), 1))], 1)
        mesh.color_attributes.new("Col", "FLOAT_COLOR", "POINT").data.foreach_set("color", c.reshape(-1).astype(np.float32))
        mesh.update(calc_edges=True)
        mesh.polygons.foreach_set("use_smooth", np.full(len(n), smooth))
        mesh.materials.append(material)
        return mesh


# --- Materials: each takes its colour from the model, then adds dirt and grain ---

LOOK = {
    # name: roughness, [blotch size, strength], [grain size, strength, stretch], bump, moss, metal, smooth
    "stone": (0.92, (0.7, 0.2), (13, 0.24, (1, 1, 1)), 0.35, 0.35, 0, False),
    "cobble": (0.9, (0.5, 0.22), (15, 0.22, (1, 1, 1)), 0.3, 0.3, 0, True),
    "carved": (0.75, (1.6, 0.22), (14, 0.18, (1, 1, 0.5)), 0.2, 0, 0, True),
    "wood_x": (0.8, (0.8, 0.16), (16, 0.42, (0.08, 1, 1)), 0.35, 0, 0, False),
    "wood_z": (0.8, (0.8, 0.16), (16, 0.42, (1, 1, 0.08)), 0.35, 0, 0, False),
    "round": (0.8, (1.2, 0.16), (14, 0.34, (1, 1, 0.12)), 0.35, 0, 0, True),
    "roof": (0.88, (0.9, 0.2), (15, 0.26, (1, 0.5, 0.5)), 0.3, 0.12, 0, False),
    "plaster": (0.95, (0.8, 0.14), (12, 0.1, (1, 1, 1)), 0.15, 0, 0, False),
    "leaf": (0.6, (1.1, 0.2), (5, 0.12, (1, 1, 1)), 0, 0, 0, False),
    "grass": (0.7, (0.5, 0.26), (5, 0.12, (1, 1, 1)), 0, 0, 0, False),
    "earth": (1.0, (0.7, 0.2), (12, 0.35, (1, 1, 1)), 0.5, 0.35, 0, False),
    "cloth": (0.95, (1.3, 0.14), (22, 0.14, (1, 1, 1)), 0.1, 0, 0, True),
    "iron": (0.45, (1.5, 0.2), (14, 0.2, (1, 1, 1)), 0.1, 0, 0.6, True),
    "goods": (0.4, (3, 0.06), (12, 0.1, (1, 1, 1)), 0, 0, 0, True),
    "glass": (0.12, (1.2, 0.2), (8, 0.05, (1, 1, 1)), 0, 0, 0, False),
}
_made = {}


def material(name):
    if name in _made:
        return _made[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    shader = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
    colour = nodes.new("ShaderNodeAttribute")
    colour.attribute_name = "Col"
    if name == "glow":
        shader.inputs["Base Color"].default_value = (0, 0, 0, 1)
        links.new(colour.outputs["Color"], shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = 1.15
        _made[name] = m
        return m
    where = nodes.new("ShaderNodeNewGeometry").outputs["Position"]

    def noise(size, stretch=(1, 1, 1), detail=3.0):
        move = nodes.new("ShaderNodeMapping")
        move.inputs["Scale"].default_value = stretch
        links.new(where, move.inputs["Vector"])
        n = nodes.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = size
        n.inputs["Detail"].default_value = detail
        links.new(move.outputs["Vector"], n.inputs["Vector"])
        return n.outputs[0]

    def spread(value, low, high, a=0.3, b=0.7):
        r = nodes.new("ShaderNodeMapRange")
        for key, v in zip(("From Min", "From Max", "To Min", "To Max"), (a, b, low, high)):
            r.inputs[key].default_value = v
        links.new(value, r.inputs["Value"])
        return r.outputs["Result"]

    def times(vector, value):
        s = nodes.new("ShaderNodeVectorMath")
        s.operation = "SCALE"
        links.new(vector, s.inputs[0])
        links.new(value, s.inputs["Scale"])
        return s.outputs[0]

    if name == "water":
        shader.inputs["Roughness"].default_value = 0.08
        ripple = noise(3.2, (1, 1.6, 1), 2)
        out = times(colour.outputs["Color"], spread(ripple, 0.7, 1.45))
        bump = 0.25
        grain = ripple
    else:
        rough, blotch, fine, bump, moss, metal, _ = LOOK[name]
        shader.inputs["Roughness"].default_value = rough
        shader.inputs["Metallic"].default_value = metal
        shader.inputs["Specular IOR Level"].default_value = 0.3
        grain = noise(fine[0], fine[2])
        out = times(colour.outputs["Color"], spread(noise(blotch[0]), 1 - blotch[1], 1 + blotch[1]))
        out = times(out, spread(grain, 1 - fine[1], 1 + fine[1]))
        if moss:
            mix = nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            links.new(spread(noise(0.9, detail=6), 0, moss, 0.54, 0.72), mix.inputs["Factor"])
            links.new(out, mix.inputs["A"] if mix.inputs["A"].type == "RGBA" else [i for i in mix.inputs if i.name == "A" and i.type == "RGBA"][0])
            [i for i in mix.inputs if i.name == "B" and i.type == "RGBA"][0].default_value = (*linear((84, 92, 44)), 1)
            out = [o for o in mix.outputs if o.type == "RGBA"][0]
    links.new(out, shader.inputs["Base Color"])
    if bump:
        b = nodes.new("ShaderNodeBump")
        b.inputs["Strength"].default_value = bump
        b.inputs["Distance"].default_value = 0.03
        links.new(grain, b.inputs["Height"])
        links.new(b.outputs["Normal"], shader.inputs["Normal"])
    _made[name] = m
    return m


class Model(dict):
    """A thing made of several materials: model["stone"].box(...)."""

    def __missing__(self, key):
        self[key] = Shape()
        return self[key]

    def place(self, at=(0, 0, 0), seen=True):
        """Puts a copy in the scene. seen=False: only its shadow and bounce light show."""
        if not hasattr(self, "meshes"):
            self.meshes = [s.build(k, material(k), LOOK[k][6] if k in LOOK else True) for k, s in self.items() if s.count]
        for mesh in self.meshes:
            thing = bpy.data.objects.new(mesh.name, mesh)
            thing.location = at
            thing.visible_camera = seen
            bpy.context.scene.collection.objects.link(thing)

    def points(self):
        return np.concatenate([np.concatenate(s.v) for s in self.values() if s.count])


# --- Light and camera ---

def fresh(samples):
    """An empty scene with the one light everything shares: high sun from the left."""
    scene = bpy.context.scene
    for thing in list(scene.collection.objects):
        bpy.data.objects.remove(thing)
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 3
    scene.cycles.pixel_filter_type = "BLACKMAN_HARRIS"
    scene.cycles.filter_width = 1.1
    scene.view_settings.view_transform = "Standard"
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.use_persistent_data = False
    if not scene.world:
        scene.world = bpy.data.worlds.new("sky")
    scene.world.use_nodes = True
    sky = next(n for n in scene.world.node_tree.nodes if n.type == "BACKGROUND")
    sky.inputs[0].default_value = (0.72, 0.8, 1.0, 1)
    sky.inputs[1].default_value = 0.78
    light = bpy.data.lights.new("sun", "SUN")
    light.energy, light.angle, light.color = 2.75, math.radians(5), (1.0, 0.92, 0.76)
    sun = bpy.data.objects.new("sun", light)
    from mathutils import Vector
    sun.rotation_euler = Vector((0.62, 0.34, -0.9)).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(sun)
    return scene


def shoot(path, left, right, low, high, bigger=1):
    """Renders from left to right (x) and low to high (depth + height), in squares."""
    scene = bpy.context.scene
    lens = bpy.data.cameras.new("eye")
    lens.type, lens.sensor_fit, lens.ortho_scale, lens.clip_end = "ORTHO", "HORIZONTAL", right - left, 400
    eye = bpy.data.objects.new("eye", lens)
    s = math.sqrt(0.5)
    eye.location = ((left + right) / 2, (low + high) / 2 - 100 * s, 100 * s)
    eye.rotation_euler = (math.radians(45), 0, 0)
    scene.collection.objects.link(eye)
    scene.camera = eye
    r = scene.render
    r.resolution_x, r.resolution_y, r.resolution_percentage = round((right - left) * CELL * bigger), round((high - low) * CELL * bigger), 100
    r.pixel_aspect_x, r.pixel_aspect_y = math.sqrt(2), 1
    r.filepath = path
    bpy.ops.render.render(write_still=True)
