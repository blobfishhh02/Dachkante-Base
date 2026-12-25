"""Map 2: Himmelsinseln - schwebende Inseln mit Ruinen ueber den Wolken.
Erzeugt section_02.blend und models/section_02.glb. Alle Lagen in Godot-Koordinaten (x, z, Hoehe)."""
import importlib
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(sys._getframe().f_code.co_filename)))
sys.path.insert(0, os.path.join(ROOT, "blender"))
import lib
importlib.reload(lib)
from lib import Builder

rng = random.Random(21)
lib.reset_scene()

lib.PALETTE.update({
    "grass": ((0.42, 0.64, 0.12), 0.95, 0.0, 0.0),
    "grass_dark": ((0.24, 0.44, 0.09), 0.95, 0.0, 0.0),
    "earth": ((0.63, 0.35, 0.21), 0.95, 0.0, 0.0),
    "earth_dark": ((0.40, 0.21, 0.20), 0.95, 0.0, 0.0),
    "frond": ((0.17, 0.50, 0.11), 0.9, 0.0, 0.0),
    "frond_light": ((0.40, 0.66, 0.09), 0.9, 0.0, 0.0),
    "frond_dark": ((0.07, 0.33, 0.15), 0.9, 0.0, 0.0),
    "ruin": ((0.58, 0.57, 0.45), 0.85, 0.0, 0.0),
    "ruin_dark": ((0.41, 0.42, 0.32), 0.85, 0.0, 0.0),
    "cloud": ((0.97, 0.90, 0.91), 1.0, 0.0, 0.07),
})
LEAF_COLORS = ["frond", "frond", "frond_light", "frond_dark"]


def P(gx, gz, h):
    """Godot (x, Hoehe, z) in Blender-Koordinaten."""
    return Vector((gx, -gz, h))


# (x, z, Hoehe der Wiese, Radius, Ausstattung)
ISLANDS = [
    (0, -8, 4, 18, "tor"),          # 0 Mitte mit Torbogen
    (-22, 44, 0, 15, "steine"),     # 1 Start
    (0, 24, 1.5, 9, "busch"),       # 2 zwischen Start und Mitte
    (34, 6, 3, 11, "turm"),         # 3 Ost, Steinsaeule
    (-48, 4, 8, 15, "palmen"),      # 4 West
    (-38, -32, 6, 11, "steine"),    # 5
    (-14, -60, 12, 11, "turm"),     # 6 Norden
    (30, -48, 8, 13, "busch"),      # 7
    (58, -18, 7, 15, "palmen"),     # 8 Ost
    (36, 42, 1, 14, "steine"),      # 9 Sued-Ost
    (11, 50, 0, 7, ""),             # 10
    (64, 24, 2, 7, "busch"),        # 11
]
STONES = [(-36, 26, 3, 4.5), (-24, -20, 5, 4), (17, -30, 6, 4), (49, 14, 5, 4), (-3, -38, 9, 4),
          (47, -38, 8, 3.5), (-58, 28, 5, 4), (20, 26, 3, 3.5)]
BRIDGES = [(1, 2), (2, 0), (0, 3), (10, 9)]
# Schwebende Felsen ohne Wiese: zum Dranhaengen mit dem Haken (x, z, Hoehe, Groesse)
ROCKS = [(-14, 16, 22, 3), (16, 6, 26, 3.5), (-24, -6, 24, 3), (6, -30, 30, 4), (-48, -14, 26, 3),
         (40, -26, 25, 3), (30, 26, 20, 2.8), (-8, 46, 19, 2.5), (-44, 30, 23, 3), (54, 6, 24, 2.8),
         (-28, -48, 27, 3), (14, -56, 28, 3), (-2, -10, 32, 4), (48, 36, 19, 2.5)]


def solid(name, points):
    """Konvexer Kollisionskoerper aus Punkten."""
    solid.count += 1
    c = Builder(f"{name}_{solid.count:03}-convcolonly")
    c.verts = list(points)
    c.faces = []
    mesh = bpy.data.meshes.new(c.name)
    mesh.from_pydata(c.verts, [], [])
    obj = bpy.data.objects.new(c.name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    import bmesh
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    bmesh.ops.convex_hull(bm, input=bm.verts)
    bm.to_mesh(mesh)
    bm.free()


solid.count = 0


def ring(c, radius, z, n, jitter, turn=0.0):
    out = []
    for i in range(n):
        a = 2 * math.pi * i / n + turn
        r = radius * rng.uniform(1 - jitter, 1 + jitter)
        out.append(Vector((c.x + r * math.cos(a), c.y + r * math.sin(a), z)))
    return out


def band(b, upper, lower, materials):
    """Mantel zwischen zwei Ringen, als Dreiecke, damit jede Facette eigen schattiert."""
    n = len(upper)
    for i in range(n):
        j = (i + 1) % n
        for tri in ((upper[i], lower[i], lower[j]), (upper[i], lower[j], upper[j])):
            b.poly(tri, [(0, 1, 2)], rng.choice(materials))


def body(b, c, radius, top, grass=True, depth=1.6):
    """Fels, nach unten spitz; mit Wiese obendrauf. Gibt den Rand der Wiese zurueck."""
    n = 10 if radius > 9 else 8
    turn = rng.uniform(0, 1)
    rim = ring(c, radius, top, n, 0.08, turn)
    if grass:
        lip = ring(c, radius * 1.05, top - min(1.3, radius * 0.16), n, 0.05, turn)
        b.poly(rim, [tuple(range(n))], "grass")
        band(b, rim, lip, ["grass", "grass", "grass_dark"])
        neck = ring(c, radius * 0.9, top - min(1.7, radius * 0.22), n, 0.05, turn)
        band(b, lip, neck, ["grass_dark"])
        for i in range(n):                      # Graszipfel haengen ueber den Fels
            a, c2 = lip[i], lip[(i + 1) % n]
            for k in range(3):
                p, q = a.lerp(c2, k / 3), a.lerp(c2, (k + rng.uniform(0.7, 1.0)) / 3)
                low = p.lerp(q, rng.random())
                low.z -= rng.uniform(0.4, min(2.2, radius * 0.18))
                out = Vector((low.x - c.x, low.y - c.y, 0)).normalized()
                b.poly((p, low + out * 0.12, q), [(0, 1, 2)], rng.choice(["grass", "grass_dark"]))
    else:
        neck = rim
        b.poly(rim, [tuple(range(n))], "earth")
    mid = ring(c, radius * 0.68, top - radius * 0.55, n, 0.16, turn + 0.2)
    low = ring(c, radius * 0.36, top - radius * depth * 0.75, n, 0.22, turn + 0.45)
    tip = Vector((c.x + rng.uniform(-0.1, 0.1) * radius, c.y + rng.uniform(-0.1, 0.1) * radius, top - radius * depth))
    band(b, neck, mid, ["earth", "earth", "earth_dark"])
    band(b, mid, low, ["earth", "earth_dark"])
    for i in range(n):
        b.poly((low[i], tip, low[(i + 1) % n]), [(0, 1, 2)], "earth_dark")
    solid("Fels", rim + mid + low + [tip])
    return rim


def leaf(b, base, azimuth, length, width, lift, droop, material):
    """Ein Blatt als flacher Koerper mit Mittelrippe: steigt an und haengt an der Spitze."""
    rot = Matrix.Rotation(azimuth, 3, "Z")
    pts = [Vector((0, 0, 0))]
    for f, w, h in ((0.34, 0.85, 0.8), (0.7, 0.95, 1.0)):
        x, z = length * f, lift * h
        pts += [Vector((x, -width * w, z)), Vector((x, 0, z + width * 0.35)), Vector((x, width * w, z))]
    pts.append(Vector((length, 0, lift - droop)))
    faces = [(0, 1, 2), (0, 2, 3), (0, 3, 1),
             (1, 4, 5, 2), (2, 5, 6, 3), (3, 6, 4, 1),
             (4, 7, 5), (5, 7, 6), (6, 7, 4)]
    b.poly([rot @ p + base for p in pts], faces, material)


def crown(b, at, count, length, width, lift, droop, color=None):
    """Blaetter rundherum aus einem Punkt."""
    start = rng.uniform(0, 6.3)
    for k in range(count):
        a = start + k * 2 * math.pi / count + rng.uniform(-0.25, 0.25)
        s = rng.uniform(0.8, 1.15)
        leaf(b, at, a, length * s, width * s, lift * rng.uniform(0.8, 1.2), droop * s,
             color or rng.choice(LEAF_COLORS))


def plant(b, at, size):
    """Farnbueschel."""
    color = rng.choice(LEAF_COLORS)
    crown(b, at, 7, size, size * 0.23, size * 0.6, size * 0.45, color)
    crown(b, at, 4, size * 0.6, size * 0.13, size * 0.8, size * 0.1, "frond_light")


def banana(b, at, size):
    """Staude mit grossen, breiten Blaettern."""
    stem = at + Vector((0, 0, size * 0.55))
    b.beam(at, stem, size * 0.14, "frond_dark")
    crown(b, stem, 6, size * 1.35, size * 0.5, size * 0.75, size * 0.55)
    crown(b, stem, 3, size * 0.95, size * 0.38, size * 1.25, size * 0.15, "frond_light")


def thicket(b, at, size):
    banana(b, at, size)
    for _ in range(3):
        offset = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)) * size * 0.9
        plant(b, at + offset, size * rng.uniform(0.6, 1.0))


def tube(b, a, c, r1, r2, material, seg=7):
    d = c - a
    rot = d.to_track_quat("Z", "Y").to_matrix()
    vs = []
    for r, z in ((r1, 0.0), (r2, d.length)):
        for i in range(seg):
            w = 2 * math.pi * i / seg
            vs.append(rot @ Vector((r * math.cos(w), r * math.sin(w), z)) + a)
    fs = [(i, (i + 1) % seg, (i + 1) % seg + seg, i + seg) for i in range(seg)]
    fs.append(tuple(reversed(range(seg))))
    fs.append(tuple(range(seg, 2 * seg)))
    b.poly(vs, fs, material)


def palm(b, at, height, lean):
    way = Vector((math.cos(lean), math.sin(lean), 0))
    last = at.copy()
    for i in range(1, 6):
        t = i / 5
        p = at + way * (height * 0.28 * t * t) + Vector((0, 0, height * t))
        tube(b, last, p, 0.34 - 0.03 * i, 0.31 - 0.03 * i, "wood" if i % 2 else "earth")
        last = p
    crown(b, last, 9, height * 0.56, height * 0.15, height * 0.15, height * 0.32)
    crown(b, last, 5, height * 0.36, height * 0.08, height * 0.22, height * 0.04, "frond_light")
    for k in range(3):
        a = k * 2.1
        b.blob(last + Vector((math.cos(a) * 0.3, math.sin(a) * 0.3, -0.35)), 0.3, "wood", rng=rng)
    mid = at + way * (height * 0.07) + Vector((0, 0, height * 0.45))
    solid("Stamm", [p + Vector((x, y, 0)) for p in (at, mid) for x in (-0.3, 0.3) for y in (-0.3, 0.3)])


def block(b, center, size, turn=0.0, material="ruin", collide=True):
    rot = Matrix.Rotation(turn, 3, "Z")
    b.box(center, size, material, rot)
    if collide:
        half = [s / 2 for s in size]
        solid("Stein", [center + rot @ Vector((x * half[0], y * half[1], z * half[2]))
                        for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)])


def moss(b, center, size):
    b.box(center, (size, size * 0.8, 0.25), "grass_dark", Matrix.Rotation(rng.uniform(0, 3), 3, "Z"))


def pillar(b, at, height, width, cap=True):
    """Gestapelte, leicht verdrehte Quader."""
    height, width = height * 1.25, width * 1.2
    for k in range(3):
        a = rng.uniform(0, 6.3)
        side = at + Vector((math.cos(a), math.sin(a), 0)) * width * 0.6
        moss(b, side + Vector((0, 0, rng.uniform(0.2, height * 0.8))), width * 0.55)
        plant(b, at + Vector((math.cos(a), math.sin(a), 0)) * width * 0.95, rng.uniform(0.8, 1.3))
    z = 0.0
    while z < height - 0.1:
        h = min(rng.uniform(1.1, 1.7), height - z)
        w = width * rng.uniform(0.9, 1.08)
        block(b, at + Vector((0, 0, z + h / 2)), (w, w, h - 0.06), rng.uniform(-0.08, 0.08),
              rng.choice(["ruin", "ruin", "ruin_dark"]), collide=False)
        z += h
    solid("Saeule", [at + Vector((x * width / 2, y * width / 2, zz))
                     for x in (-1, 1) for y in (-1, 1) for zz in (0, height)])
    if cap:
        block(b, at + Vector((0, 0, height + 0.25)), (width * 1.45, width * 1.45, 0.5))
        moss(b, at + Vector((rng.uniform(-0.3, 0.3), 0.2, height + 0.55)), width * 0.8)


def vine(b, at, length):
    z = 0.0
    x = at.copy()
    while z < length:
        step = rng.uniform(0.7, 1.1)
        p = x + Vector((rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15), -step))
        b.beam(x, p, 0.2, "frond_dark")
        for _ in range(2):
            leaf(b, p, rng.uniform(0, 6.3), 0.85, 0.3, 0.1, 0.55, rng.choice(LEAF_COLORS))
        x = p
        z += step


def rubble(b, at):
    for _ in range(3):
        s = rng.uniform(0.6, 1.4)
        offset = Vector((rng.uniform(-1.6, 1.6), rng.uniform(-1.6, 1.6), s * 0.35))
        block(b, at + offset, (s, s * 0.8, s * 0.7), rng.uniform(0, 3), rng.choice(["ruin", "ruin_dark"]))


# Winkel, an denen Bruecken ansetzen: dort bleibt die Insel frei
docks = {}
for i, j in BRIDGES:
    for a, c in ((i, j), (j, i)):
        d = P(ISLANDS[c][0], ISLANDS[c][1], 0) - P(ISLANDS[a][0], ISLANDS[a][1], 0)
        docks.setdefault(a, []).append(math.atan2(d.y, d.x))


def clear(i, angle):
    return all(abs(math.remainder(angle - d, 2 * math.pi)) > 0.5 for d in docks.get(i, []))


def edge(rim, c, way, inset=0.7):
    """Punkt auf der Wiese kurz vor dem Rand, von der Mitte c aus in Richtung way."""
    for k in range(len(rim)):
        a, d = rim[k] - c, rim[(k + 1) % len(rim)] - rim[k]
        det = way.y * d.x - way.x * d.y
        if abs(det) < 1e-9:
            continue
        t = (a.y * d.x - a.x * d.y) / det          # Abstand entlang way
        u = (way.x * a.y - way.y * a.x) / det      # Lage auf der Kante
        if t > 0 and 0 <= u <= 1:
            return c + way * (t - inset)
    raise ValueError("kein Rand")


rims = []
for i, (gx, gz, top, radius, kind) in enumerate(ISLANDS):
    b = Builder(f"Insel_{i:02}")
    c = P(gx, gz, top)
    rim = body(b, c, radius, top)
    rims.append(rim)

    def spot(angle, dist=0.66, i=i, c=c, radius=radius):
        for k in range(12):                    # weg von den Bruecken drehen
            a = angle + (k + 1) // 2 * 0.3 * (1 if k % 2 else -1)
            if clear(i, a):
                break
        return c + Vector((math.cos(a), math.sin(a), 0)) * radius * dist

    north = math.pi / 2
    if kind == "tor":
        gate = c + Vector((0, radius * 0.62, 0))
        for side in (-1, 1):
            pillar(b, gate + Vector((side * 5.0, 0, 0)), 9.0, 2.4, cap=False)
            block(b, gate + Vector((side * 3.4, 0, 9.9)), (3.4, 2.3, 1.6), 0.0)
        block(b, gate + Vector((0, 0, 10.6)), (3.6, 2.5, 1.7), 0.0, "ruin_dark")
        block(b, gate + Vector((-5.0, 0, 9.6)), (2.8, 2.6, 1.2))
        block(b, gate + Vector((5.0, 0, 9.6)), (2.8, 2.6, 1.2))
        for dx in (-5.5, -2.0, 3.0, 5.0):
            moss(b, gate + Vector((dx, 0, 11.6 if abs(dx) < 4 else 10.35)), 1.6)
        for dx in (-4.2, 1.2, 4.6):
            vine(b, gate + Vector((dx, -1.3, 9.4)), rng.uniform(2, 4))
        for k in range(7):                     # Steinplatten zum Tor
            b.box(c + Vector((rng.uniform(-0.4, 0.4), -4.0 + k * 2.3, 0.04)),
                  (rng.uniform(2.0, 2.8), 1.7, 0.08), "ruin", Matrix.Rotation(rng.uniform(-0.15, 0.15), 3, "Z"))
        palm(b, spot(2.7, 0.7), 8.0, 3.0)
        palm(b, spot(0.5, 0.74), 6.5, 0.2)
        rubble(b, spot(-2.4))
        rubble(b, spot(-0.5, 0.72))
    elif kind == "turm":
        pillar(b, spot(north, 0.45), 6.5, 2.0)
        pillar(b, spot(north - 1.2, 0.68), 3.2, 1.3, cap=False)
        pillar(b, spot(north + 1.3, 0.66), 4.4, 1.3, cap=False)
        rubble(b, spot(-2.3))
    elif kind == "steine":
        pillar(b, spot(north + 0.5, 0.6), 4.2, 1.5, cap=False)
        pillar(b, spot(north - 0.3, 0.6), 2.8, 1.8)
        block(b, spot(0.2, 0.55) + Vector((0, 0, 0.55)), (2.6, 1.4, 1.1), 0.5)
        rubble(b, spot(-2.6, 0.7))
    elif kind == "palmen":
        palm(b, spot(north + 0.9), 10.0, 2.4)
        palm(b, spot(north - 1.4, 0.7), 7.5, 0.6)
        pillar(b, spot(north - 0.2, 0.6), 3.4, 1.5)
        rubble(b, spot(3.4))
    elif kind == "busch":
        palm(b, spot(north, 0.68), 5.5, 1.3)
        rubble(b, spot(-2.0))

    # Flache Grasstufen am Rand (zu Fuss begehbar) und dichte Buesche
    for k in range(int(radius / 3)):
        a = rng.uniform(0, 2 * math.pi)
        if not clear(i, a):
            continue
        at = c + Vector((math.cos(a), math.sin(a), 0)) * radius * rng.uniform(0.55, 0.7)
        turn = rng.uniform(0, 1)
        size = rng.uniform(1.6, 3.0)
        lower = ring(at, size, top - 0.05, 6, 0.18, turn)
        upper = [Vector((at.x + (p.x - at.x) * 0.86, at.y + (p.y - at.y) * 0.86, top + 0.24)) for p in lower]
        b.poly(upper, [tuple(range(6))], "grass")
        band(b, upper, lower, ["grass_dark"])
        solid("Stufe", lower + upper)
    # Dickicht am Rand: dichte Stauden, die Mitte bleibt frei
    count = max(3, int(radius * 0.6))
    turn = rng.uniform(0, 6.3)
    for k in range(count):
        a = turn + k * 2 * math.pi / count + rng.uniform(-0.3, 0.3)
        if not clear(i, a):
            continue
        at = c + Vector((math.cos(a), math.sin(a), 0)) * radius * rng.uniform(0.74, 0.84)
        thicket(b, at, rng.uniform(1.4, 2.5) * min(1.0, 0.5 + radius / 24))
    # Niedriges Gruen davor und dazwischen
    for _ in range(int(radius * 2.2)):
        a = rng.uniform(0, 2 * math.pi)
        if clear(i, a):
            plant(b, c + Vector((math.cos(a), math.sin(a), 0)) * radius * rng.uniform(0.55, 0.93), rng.uniform(0.6, 1.4))
    if radius >= 14:
        palm(b, spot(north + rng.uniform(1.6, 2.4), 0.78), rng.uniform(9.0, 11.0), rng.uniform(1.6, 3.2))
    for k in range(len(rim)):
        for _ in range(2):
            if rng.random() < 0.5:
                p = rim[k].lerp(rim[(k + 1) % len(rim)], rng.random())
                out = Vector((p.x - c.x, p.y - c.y, 0)).normalized()
                vine(b, p + out * 0.5 + Vector((0, 0, -0.4)), rng.uniform(2.5, radius * 0.75))
    b.build()

for k, (gx, gz, top, radius) in enumerate(STONES):
    b = Builder(f"Tritt_{k:02}")
    c = P(gx, gz, top)
    body(b, c, radius, top)
    banana(b, c + Vector((radius * 0.35, radius * 0.4, 0)), rng.uniform(1.0, 1.6))
    for _ in range(5):
        a = rng.uniform(0, 6.3)
        plant(b, c + Vector((math.cos(a), math.sin(a), 0)) * radius * 0.72, rng.uniform(0.7, 1.3))
    for k in (1, 4):
        vine(b, c + Vector((math.cos(k), math.sin(k), 0)) * radius * 1.04 + Vector((0, 0, -0.5)), rng.uniform(2, 4))
    b.build()

b = Builder("Felsen")
for gx, gz, h, size in ROCKS:
    body(b, P(gx, gz, h), size * 0.8, h, grass=False, depth=1.7)
for _ in range(26):             # ferne Brocken, nur zum Ansehen
    a, r = rng.uniform(0, 6.3), rng.uniform(80, 130)
    size, h = rng.uniform(1.2, 3.5), rng.uniform(-14, 22)
    c = Vector((r * math.cos(a), r * math.sin(a), h))
    n = 7
    top_ring = ring(c, size, h, n, 0.2)
    b.poly(top_ring, [tuple(range(n))], "grass")
    plant(b, c, size * rng.uniform(0.7, 1.1))
    tip = c + Vector((0, 0, -size * 2.0))
    for i in range(n):
        b.poly((top_ring[i], tip, top_ring[(i + 1) % n]), [(0, 1, 2)], rng.choice(["earth", "earth_dark"]))
b.build()

for k, (i, j) in enumerate(BRIDGES):
    b = Builder(f"Bruecke_{k}")
    ci = P(ISLANDS[i][0], ISLANDS[i][1], ISLANDS[i][2] + 0.1)
    cj = P(ISLANDS[j][0], ISLANDS[j][1], ISLANDS[j][2] + 0.1)
    flat = Vector((cj.x - ci.x, cj.y - ci.y, 0)).normalized()
    lift = Vector((0, 0, 0.1))
    start = edge(rims[i], ci - lift, flat) + lift
    end = edge(rims[j], cj - lift, -flat) + lift
    along = (end - start).normalized()
    across = Vector((-flat.y, flat.x, 0))
    up = along.cross(across)
    rot = Matrix((along, across, up)).transposed()
    length = (end - start).length
    count = int(length / 0.85)
    for n in range(count):
        at = start + along * (length * (n + 0.5) / count)
        b.box(at - up * 0.1, (length / count - 0.14, 3.4 + rng.uniform(-0.2, 0.2), 0.2),
              "wood" if n % 3 else "rust", rot)
    for side in (-1.75, 1.75):
        for at in (start, end):
            b.box(at + across * side + Vector((0, 0, 0.5)), (0.3, 0.3, 1.3), "wood")
        b.beam(start + across * side + Vector((0, 0, 1.0)), end + across * side + Vector((0, 0, 1.0)), 0.09, "earth_dark")
        b.beam(start + across * side * 0.9 - up * 0.3, end + across * side * 0.9 - up * 0.3, 0.14, "earth_dark")
    solid("Steg", [p + across * s + up * z for p in (start, end) for s in (-1.7, 1.7) for z in (-0.35, 0.0)])
    b.build()

# ---------------------------------------------------------------- Wolken (ohne Kollision)
b = Builder("Wolken_Meer")
step = 34
for x in range(-340, 341, step):
    for y in range(-340, 341, step):
        h = -62 + rng.uniform(-7, 7)
        b.blob((x + rng.uniform(-12, 12), y + rng.uniform(-12, 12), h), rng.uniform(20, 30), "cloud",
               squash=0.45, jitter=0.16, rng=rng)
b.build()
b = Builder("Wolken_Ferne")
for k in range(46):
    a = k * 2 * math.pi / 46 + rng.uniform(-0.1, 0.1)
    r = rng.uniform(230, 320)
    c = Vector((r * math.cos(a), r * math.sin(a), rng.uniform(-36, 4) if k % 3 else rng.uniform(5, 28)))
    big = rng.uniform(22, 46)
    for dx, dz, s in ((0, 0, 1.0), (0.85, -0.2, 0.7), (-0.8, -0.25, 0.65), (0.2, 0.65, 0.6)):
        side = Vector((-math.sin(a), math.cos(a), 0))
        b.blob(c + side * dx * big + Vector((0, 0, dz * big)), big * s, "cloud", squash=0.85, jitter=0.13, rng=rng)
b.build()

# ---------------------------------------------------------------- Licht, Himmel, Export
scene = bpy.context.scene
sun = bpy.data.objects.new("Sonne", bpy.data.lights.new("Sonne", "SUN"))
sun.data.energy = 3.5
sun.data.color = (1.0, 0.91, 0.78)
sun.rotation_euler = (math.radians(48), 0, math.radians(32))
scene.collection.objects.link(sun)
world = scene.world or bpy.data.worlds.new("Himmel")
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes["Background"]
bg.inputs["Color"].default_value = (0.35, 0.6, 0.9, 1)
bg.inputs["Strength"].default_value = 0.8

bpy.ops.object.select_all(action="DESELECT")
for obj in scene.collection.objects:
    if obj.type == "MESH":
        obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "models", "section_02.glb"),
                          export_format="GLB", use_selection=True)
for obj in scene.collection.objects:
    if obj.name.endswith("colonly"):
        obj.hide_render = True
        obj.hide_set(True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "blender", "section_02.blend"))

meshes = [o for o in scene.collection.objects if o.type == "MESH" and not o.name.endswith("colonly")]
result = {"objects": len(meshes), "faces": sum(len(o.data.polygons) for o in meshes)}
