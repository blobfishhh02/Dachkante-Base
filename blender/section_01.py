"""Stadtabschnitt 1: Zentrum (3x3 Bloecke). Erzeugt section_01.blend und models/section_01.glb."""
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

rng = random.Random(7)
lib.reset_scene()

PITCH = 54.0   # Blockabstand
BLOCK = 40.0   # Gehwegplatte
EDGE = 88.0    # Rand des Abschnitts
CURB = 0.18

# Richtung entlang der Wand (u) und nach aussen (o) je Fassadenseite
SIDES = {"S": ((1, 0), (0, -1)), "N": ((-1, 0), (0, 1)),
         "E": ((0, 1), (1, 0)), "W": ((0, -1), (-1, 0))}


class Facade:
    def __init__(self, b, cx, cy, w, d, side):
        self.b = b
        self.cx, self.cy = cx, cy
        self.u, self.o = SIDES[side]
        self.width = w if side in "SN" else d
        self.half = (d if side in "SN" else w) / 2

    def pos(self, u, z, out):
        r = self.half + out
        return (self.cx + self.u[0] * u + self.o[0] * r,
                self.cy + self.u[1] * u + self.o[1] * r, z)

    def box(self, u, z, w, h, depth, material, out=0.0, builder=None):
        size = (abs(self.u[0]) * w + abs(self.o[0]) * depth,
                abs(self.u[1]) * w + abs(self.o[1]) * depth, h)
        (builder or self.b).box(self.pos(u, z, out + depth / 2), size, material)


def window(f, u, z, w, h, trim, style):
    glass = "glass_lit" if rng.random() < 0.09 else "glass"
    f.box(u, z, w, h, 0.03, glass)
    t = 0.09
    f.box(u, z + h / 2 + t / 2, w + 2 * t, t, 0.12, trim)
    f.box(u - w / 2 - t / 2, z, t, h, 0.12, trim)
    f.box(u + w / 2 + t / 2, z, t, h, 0.12, trim)
    f.box(u, z - h / 2 - 0.08, w + 0.45, 0.16, 0.24, trim)          # Fensterbank
    f.box(u, z, 0.05, h, 0.06, trim)                                # Sprossen
    f.box(u, z + h * 0.18, w, 0.05, 0.06, trim)
    if style == "classic":
        f.box(u, z + h / 2 + 0.26, w + 0.5, 0.2, 0.2, trim)         # Sturz
        f.box(u, z + h / 2 + 0.44, 0.24, 0.3, 0.24, trim)           # Schlussstein
    if style == "brick" and rng.random() < 0.14:
        f.box(u, z - h / 2 + 0.22, 0.75, 0.4, 0.45, "metal")        # Klimageraet


SHOPS = ["BÄCKEREI KORN", "KIOSK 24", "CAFÉ WOLKE", "PIZZA PRONTO", "BUCHLADEN",
         "FAHRRAD FRITZ", "BLUMEN IRIS", "NUDELBAR", "PLATTENKISTE", "SPÄTI ECKE",
         "EISDIELE POL", "SCHUH & SOHLE"]


def shopfront(f, trim):
    bays = max(2, int(f.width // 4.5))
    bw = f.width / bays
    door = rng.randrange(bays)
    for i in range(bays):
        u = -f.width / 2 + bw * (i + 0.5)
        if i == door:
            f.box(u, 1.45, 1.5, 2.6, 0.06, "trim_dark")
            f.box(u, 1.75, 1.1, 1.7, 0.09, "glass")
            f.box(u + 0.5, 1.3, 0.08, 0.3, 0.14, "metal")
            f.box(u, 0.24, 2.0, 0.16, 0.5, "stone_dark")
            continue
        f.box(u, 1.8, bw - 0.7, 2.5, 0.04, "glass_lit" if rng.random() < 0.3 else "glass")
        for k in (-1, 0, 1):
            f.box(u + k * (bw - 0.7) / 2, 1.8, 0.09, 2.6, 0.13, "trim_dark")
        f.box(u, 0.5, bw - 0.5, 0.2, 0.2, "stone_dark")
        if rng.random() < 0.55:
            col = rng.choice(["paint_red", "paint_green", "paint_blue", "paint_yellow"])
            rot = Matrix.Rotation(0.38, 3, Vector((f.u[0], f.u[1], 0)))
            stripes = 5
            sw = (bw - 0.4) / stripes
            for s in range(stripes):
                su = u - (bw - 0.4) / 2 + sw * (s + 0.5)
                size = (abs(f.u[0]) * sw + abs(f.o[0]) * 1.2,
                        abs(f.u[1]) * sw + abs(f.o[1]) * 1.2, 0.07)
                f.b.box(f.pos(su, 3.15, 0.55), size, col if s % 2 == 0 else "paint_white", rot)
    for i in range(bays + 1):
        f.box(-f.width / 2 + bw * i, 1.9, 0.4, 3.6, 0.2, trim)
    f.box(0, 3.8, f.width + 0.2, 0.55, 0.22, "trim_dark")
    if rng.random() < 0.8:
        f.b.text(rng.choice(SHOPS), f.pos(0, 3.8, 0.27), 0.42,
                 rng.choice(["lamp", "neon_cyan", "neon_pink", "paint_white"]), f.o)


def fire_escape(f, floors, fh, base, col):
    u = f.width / 2 - 2.4
    for i in range(floors):
        z = base + i * fh + 0.35
        f.box(u, z, 3.2, 0.12, 1.3, "trim_dark")
        col.box(f.pos(u, z, 0.65),
                (abs(f.u[0]) * 3.2 + abs(f.o[0]) * 1.3, abs(f.u[1]) * 3.2 + abs(f.o[1]) * 1.3, 0.12),
                "metal")
        f.box(u, z + 1.0, 3.2, 0.07, 0.07, "trim_dark", out=1.23)
        for k in range(9):
            f.box(u - 1.55 + k * 0.3875, z + 0.5, 0.05, 1.0, 0.05, "trim_dark", out=1.23)
        if i < floors - 1:
            f.b.beam(f.pos(u - 1.2, z, 0.8), f.pos(u + 1.2, z + fh, 0.8), 0.14, "trim_dark")


def solid(center, size):
    """Massiver Kollisionsquader. Im Netz eines "-colonly"-Objekts zaehlen nur die Waende, innen
    waere also "frei" und man koennte beim Klettern ins Haus geraten."""
    solid.count += 1
    c = Builder(f"Massiv_{solid.count:03}-convcolonly")
    c.box(center, size, "stone")
    c.build()


solid.count = 0


def water_tower(b, col, x, y, z):
    for dx in (-1.1, 1.1):
        for dy in (-1.1, 1.1):
            b.box((x + dx, y + dy, z + 1.3), (0.18, 0.18, 2.6), "trim_dark")
    b.beam((x - 1.1, y - 1.1, z + 0.3), (x + 1.1, y - 1.1, z + 2.3), 0.08, "trim_dark")
    b.beam((x + 1.1, y + 1.1, z + 0.3), (x - 1.1, y + 1.1, z + 2.3), 0.08, "trim_dark")
    b.cyl((x, y, z + 4.3), 1.7, 3.4, "wood", seg=18)
    for h in (2.9, 4.3, 5.7):
        b.cyl((x, y, z + h), 1.75, 0.12, "rust", seg=18)
    b.cyl((x, y, z + 6.6), 1.9, 1.2, "roof", seg=18, top_radius=0.1)
    col.box((x, y, z + 4.3), (2.8, 2.8, 3.4), "wood")


def billboard(b, col, x, y, z, text, color):
    for dx in (-2.6, 2.6):
        b.box((x + dx, y, z + 1.4), (0.22, 0.22, 2.8), "trim_dark")
        b.beam((x + dx, y + 1.4, z), (x + dx, y, z + 2.4), 0.12, "trim_dark")
    b.box((x, y, z + 4.2), (7.4, 0.25, 3.0), "trim_dark")
    b.box((x, y - 0.14, z + 4.2), (7.0, 0.04, 2.6), color)
    b.text(text, (x, y - 0.21, z + 4.2), 0.95, "paint_white", (0, -1))
    col.box((x, y, z + 4.2), (7.4, 0.3, 3.0), "metal")


def roof_stuff(b, col, cx, cy, w, d, top):
    for side in "SNEW":
        f = Facade(b, cx, cy, w, d, side)
        f.box(0, top + 0.45, f.width, 0.9, 0.3, "stone", out=-0.3)
        f.box(0, top + 0.95, f.width + 0.1, 0.12, 0.42, "stone_dark", out=-0.36)
        Facade(col, cx, cy, w, d, side).box(0, top + 0.5, f.width, 1.0, 0.3, "stone", out=-0.3)
    # Treppenhaus
    hx, hy = cx - w * 0.22, cy + d * 0.2
    b.box((hx, hy, top + 1.4), (3.4, 3.0, 2.8), "brick_brown")
    b.box((hx, hy, top + 2.9), (3.8, 3.4, 0.2), "roof")
    b.box((hx, hy - 1.53, top + 1.1), (1.1, 0.08, 2.2), "trim_dark")
    solid((hx, hy, top + 1.5), (3.6, 3.2, 3.0))
    for _ in range(rng.randint(2, 4)):
        x = cx + rng.uniform(-w / 2 + 2, w / 2 - 2)
        y = cy + rng.uniform(-d / 2 + 2, -0.5)
        b.box((x, y, top + 0.55), (1.6, 1.2, 1.1), "metal")
        b.cyl((x, y, top + 1.14), 0.45, 0.1, "trim_dark")
        for k in range(4):
            b.box((x, y - 0.61, top + 0.3 + k * 0.18), (1.3, 0.03, 0.07), "trim_dark")
        col.box((x, y, top + 0.55), (1.6, 1.2, 1.1), "metal")
    for _ in range(3):
        x = cx + rng.uniform(-w / 2 + 1.5, w / 2 - 1.5)
        y = cy + rng.uniform(-d / 2 + 1.5, d / 2 - 1.5)
        b.cyl((x, y, top + 0.4), 0.18, 0.8, "metal", seg=8)
        b.cyl((x, y, top + 0.85), 0.3, 0.12, "metal", seg=8)
    roll = rng.random()
    if roll < 0.35:
        water_tower(b, col, cx + w * 0.2, cy + d * 0.18, top)
    elif roll < 0.55:
        billboard(b, col, cx, cy - d / 2 + 1.5, top,
                  rng.choice(["SPRING!", "LIMO ZISCH", "HOCH HINAUS", "KAUGUMMI 3000"]),
                  rng.choice(["paint_red", "paint_blue", "paint_green"]))
    else:
        x, y = cx + w * 0.25, cy + d * 0.25
        b.cyl((x, y, top + 3.5), 0.09, 7.0, "metal", seg=6)
        for k in (4.5, 5.5, 6.5):
            b.box((x, y, top + k), (1.6 - k * 0.15, 0.06, 0.06), "metal")
        b.box((x, y, top + 7.05), (0.2, 0.2, 0.2), "neon_pink")


def building(b, col, cx, cy, w, d, style, floors, streetsides, faces="SNEW"):
    """Ein Haus mit Ladenzeile, Fassaden und Dachaufbauten."""
    ground, fh = 4.2, 3.2
    top = CURB + ground + floors * fh
    wall = {"brick": rng.choice(["brick_red", "brick_brown", "brick_sand"]),
            "classic": rng.choice(["plaster_cream", "stone", "plaster_teal"]),
            "modern": rng.choice(["plaster_cream", "plaster_blue", "stone_dark"]),
            "glass": "trim_dark"}[style]
    trim = "trim_dark" if wall in ("plaster_cream",) and style == "modern" else "trim_white"
    b.box((cx, cy, (top + CURB) / 2), (w, d, top - CURB), wall)
    b.box((cx, cy, top + 0.03), (w - 0.1, d - 0.1, 0.06), "roof")
    solid((cx, cy, top / 2), (w, d, top))
    escape_side = rng.choice("SNEW") if style == "brick" else None
    for side in faces:
        f = Facade(b, cx, cy, w, d, side)
        if side in streetsides:
            shopfront(f, "stone")
        else:
            f.box(f.width * 0.2, 1.25, 1.2, 2.3, 0.08, "rust")        # Hintertuer
            f.box(-f.width * 0.25, 1.6, 1.4, 1.0, 0.08, "metal")      # Lueftung
            f.box(f.width / 2 - 0.3, (top + CURB) / 2, 0.16, top - 0.4, 0.16, "metal", out=0.02)
        base = CURB + ground
        f.box(0, base + 0.02, f.width + 0.5, 0.35, 0.3, "stone")
        if style == "glass":
            n = max(3, int(f.width // 1.9))
            bw = f.width / n
            for i in range(floors):
                z = base + i * fh
                for k in range(n):
                    g = "glass_lit" if rng.random() < 0.05 else "glass_tower"
                    f.box(-f.width / 2 + bw * (k + 0.5), z + fh / 2 + 0.2, bw - 0.06, fh - 0.55, 0.04, g)
                f.box(0, z + 0.12, f.width + 0.1, 0.3, 0.16, "metal")
            for k in range(n + 1):
                f.box(-f.width / 2 + bw * k, (base + top) / 2, 0.1, top - base, 0.22, "metal")
        else:
            n = max(3, int((f.width - 1) // 2.7))
            bw = (f.width - 0.8) / n
            for i in range(floors):
                z = base + i * fh + 1.75
                for k in range(n):
                    u = -(f.width - 0.8) / 2 + bw * (k + 0.5)
                    if style == "modern":
                        window(f, u, z, bw - 0.6, 2.0, trim, style)
                    else:
                        window(f, u, z, 1.25, 1.8, trim, style)
                if style == "modern" and i % 2 == 0 and side in streetsides:
                    slab = z - 1.35
                    f.box(0, slab, f.width * 0.72, 0.18, 1.1, "trim_white")
                    f.box(0, slab + 0.6, f.width * 0.72, 0.9, 0.06, "glass_tower", out=1.02)
                    f.box(0, slab + 1.08, f.width * 0.72, 0.08, 0.1, "metal", out=1.0)
                    Facade(col, cx, cy, w, d, side).box(0, slab, f.width * 0.72, 0.18, 1.1, "stone")
            if style == "classic":
                for k in range(n + 1):
                    u = -(f.width - 0.8) / 2 + bw * k
                    f.box(u, (base + top) / 2, 0.45, top - base, 0.14, "trim_white")
                    f.box(u, top - 0.6, 0.65, 0.35, 0.24, "trim_white")
            if style == "brick":
                for i in range(1, floors):
                    f.box(0, base + i * fh, f.width + 0.1, 0.14, 0.08, "stone")
                for i in range(int((top - base) / 0.55)):
                    f.box(-f.width / 2 + 0.2, base + 0.45 + i * 0.55, 0.6 if i % 2 else 0.4, 0.3, 0.08, "stone")
                    f.box(f.width / 2 - 0.2, base + 0.45 + i * 0.55, 0.6 if i % 2 else 0.4, 0.3, 0.08, "stone")
        # Dachgesims
        f.box(0, top - 0.25, f.width + 0.5, 0.3, 0.32, "stone")
        f.box(0, top + 0.02, f.width + 0.9, 0.22, 0.52, "trim_white" if style != "glass" else "metal")
        for k in range(int(f.width // 0.8)):
            f.box(-f.width / 2 + 0.4 + k * 0.8, top - 0.5, 0.22, 0.22, 0.26, "stone")
        if side == escape_side:
            fire_escape(f, floors, fh, base, col)
    roof_stuff(b, col, cx, cy, w, d, top)


def tree(b, col, x, y, z=CURB):
    b.box((x, y, z + 0.06), (1.5, 1.5, 0.12), "trim_dark")
    b.cyl((x, y, z + 1.3), 0.17, 2.6, "wood", seg=8, top_radius=0.11)
    leaf = rng.choice(["leaves", "leaves_light"])
    for dx, dy, dz, r in ((0, 0, 3.3, 1.35), (0.6, 0.3, 2.8, 0.9), (-0.55, -0.4, 3.0, 0.95), (0.1, -0.2, 4.2, 0.8)):
        b.blob((x + dx, y + dy, z + dz), r, leaf, squash=0.85, rng=rng)
    col.box((x, y, z + 1.3), (0.34, 0.34, 2.6), "wood")


def lamp(b, col, x, y, toward):
    tx, ty = toward
    b.cyl((x, y, CURB + 0.2), 0.2, 0.4, "trim_dark", seg=8)
    b.cyl((x, y, CURB + 2.7), 0.09, 5.4, "trim_dark", seg=8)
    b.beam((x, y, CURB + 5.3), (x + tx * 1.3, y + ty * 1.3, CURB + 5.6), 0.1, "trim_dark")
    b.box((x + tx * 1.4, y + ty * 1.4, CURB + 5.55), (0.55, 0.55, 0.18), "trim_dark")
    b.box((x + tx * 1.4, y + ty * 1.4, CURB + 5.43), (0.4, 0.4, 0.07), "lamp")
    col.box((x, y, CURB + 2.7), (0.2, 0.2, 5.4), "metal")


def bench(b, col, x, y, along_x=True):
    w, d = (2.0, 0.55) if along_x else (0.55, 2.0)
    b.box((x, y, CURB + 0.48), (w, d, 0.09), "wood")
    off = (0, 0.3) if along_x else (0.3, 0)
    b.box((x + off[0], y + off[1], CURB + 0.85), (w if along_x else 0.08, 0.08 if along_x else d, 0.45), "wood")
    for s in (-0.8, 0.8):
        b.box((x + (s if along_x else 0), y + (0 if along_x else s), CURB + 0.23), (0.12 if along_x else 0.5, 0.5 if along_x else 0.12, 0.46), "trim_dark")
    col.box((x, y, CURB + 0.3), (w, d, 0.6), "wood")


def car(b, col, x, y, along_x, color):
    rot = Matrix.Identity(3) if along_x else Matrix.Rotation(math.pi / 2, 3, "Z")
    o = Vector((x, y, 0))

    def bx(p, s, m):
        b.box(o + rot @ Vector(p), s, m, rot)

    bx((0, 0, 0.66), (4.2, 1.9, 0.6), color)
    bx((-0.25, 0, 1.22), (2.3, 1.75, 0.55), "glass")
    bx((-0.25, 0, 1.53), (2.15, 1.78, 0.1), color)
    for px in (-1.35, -0.25, 0.85):
        bx((px, 0, 1.22), (0.1, 1.79, 0.55), color)
    for px in (-1.35, 1.35):
        for py in (-0.92, 0.92):
            b.cyl(o + rot @ Vector((px, py, 0.38)), 0.38, 0.28, "tire", seg=12, axis="Y" if along_x else "X")
            b.cyl(o + rot @ Vector((px, py * 1.02, 0.38)), 0.18, 0.3, "metal", seg=8, axis="Y" if along_x else "X")
    for py in (-0.6, 0.6):
        bx((2.11, py, 0.72), (0.05, 0.4, 0.18), "lamp")
        bx((-2.11, py, 0.72), (0.05, 0.4, 0.18), "paint_red")
    bx((2.14, 0, 0.45), (0.12, 1.95, 0.2), "trim_dark")
    bx((-2.14, 0, 0.45), (0.12, 1.95, 0.2), "trim_dark")
    col.box((x, y, 0.85), (4.3, 1.9, 1.5) if along_x else (1.9, 4.3, 1.5), "metal")


def hydrant(b, x, y):
    b.cyl((x, y, CURB + 0.35), 0.17, 0.7, "paint_red", seg=10)
    b.cyl((x, y, CURB + 0.76), 0.2, 0.14, "paint_red", seg=10, top_radius=0.06)
    b.cyl((x, y, CURB + 0.45), 0.09, 0.52, "metal", seg=8, axis="X")


def trashcan(b, col, x, y):
    b.cyl((x, y, CURB + 0.5), 0.32, 1.0, "paint_green", seg=12, top_radius=0.38)
    b.cyl((x, y, CURB + 1.04), 0.42, 0.09, "trim_dark", seg=12)
    col.box((x, y, CURB + 0.5), (0.7, 0.7, 1.0), "metal")


# ---------------------------------------------------------------- Boden und Strassen
ground = Builder("Boden")
ground_col = Builder("Boden-colonly")
ground.box((0, 0, -0.5), (2 * EDGE + 60, 2 * EDGE + 60, 1.0), "asphalt")
ground_col.box((0, 0, -0.5), (2 * EDGE + 60, 2 * EDGE + 60, 1.0), "asphalt")
streets = (-81.0, -27.0, 27.0, 81.0)
segments = [(-54.0, BLOCK), (0.0, BLOCK), (54.0, BLOCK)]
for s in streets:
    for c, length in segments:
        for k in range(int(length // 4)):
            p = c - length / 2 + 2 + k * 4
            ground.box((s, p, 0.005), (0.16, 2.0, 0.02), "paint_yellow")
            ground.box((p, s, 0.006), (2.0, 0.16, 0.02), "paint_yellow")
for sx in streets:
    for sy in streets:
        for k in range(10):
            o = -5.4 + k * 1.2
            for side in (-9.0, 9.0):
                if abs(sx + side * 0) < EDGE:
                    ground.box((sx + o, sy + side, 0.01), (0.6, 3.0, 0.02), "paint_white")
                    ground.box((sx + side, sy + o, 0.011), (3.0, 0.6, 0.02), "paint_white")
        ground.cyl((sx + 2.5, sy - 1.5, 0.01), 0.55, 0.02, "stone_dark", seg=14)
ground.build()
ground_col.build()

# ---------------------------------------------------------------- Bloecke
STYLES = ["brick", "classic", "modern", "glass"]
for i in (-1, 0, 1):
    for j in (-1, 0, 1):
        cx, cy = i * PITCH, j * PITCH
        name = f"Block_{i + 1}{j + 1}"
        col = Builder(name + "-colonly")
        street = Builder(name + "_Strasse")
        street.box((cx, cy, CURB / 2), (BLOCK, BLOCK, CURB), "paving" if (i, j) == (0, 0) else "sidewalk")
        col.box((cx, cy, CURB / 2), (BLOCK, BLOCK, CURB), "sidewalk")
        for s in (-1, 1):
            street.box((cx, cy + s * (BLOCK / 2 - 0.12), CURB + 0.005), (BLOCK, 0.24, 0.01), "stone")
            street.box((cx + s * (BLOCK / 2 - 0.12), cy, CURB + 0.006), (0.24, BLOCK, 0.01), "stone")

        if (i, j) == (0, 0):
            pass  # Platz, siehe unten
        elif (i, j) == (1, 1):
            # Hochhaus mit Ruecksprung
            b = Builder(name + "_Hochhaus")
            building(b, col, cx, cy, 30, 30, "glass", 15, "SNEW")
            base = CURB + 4.2 + 15 * 3.2
            b.box((cx, cy, base + 14), (17, 17, 28), "trim_dark")
            solid((cx, cy, base + 14), (17, 17, 28))
            for side in "SNEW":
                f = Facade(b, cx, cy, 17, 17, side)
                for fl in range(9):
                    z = base + 1.2 + fl * 3.0
                    for k in range(8):
                        f.box(-7.45 + k * 2.13, z + 0.9, 2.0, 2.4, 0.05, "glass_tower")
                    f.box(0, z - 0.4, 17.2, 0.3, 0.25, "metal")
                f.box(0, base + 28.2, 17.6, 0.5, 0.45, "metal")
                for k in (-8.5, 8.5):
                    f.box(k, base + 14, 0.4, 28, 0.35, "neon_cyan")
            b.cyl((cx, cy, base + 33), 0.6, 10, "metal", seg=10, top_radius=0.15)
            b.box((cx, cy, base + 38.2), (0.5, 0.5, 0.5), "neon_pink")
            col.box((cx, cy, base + 33), (1.0, 1.0, 10), "metal")
            b.build()
        else:
            for li, (lx, ly) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
                if (i, j) == (-1, -1) and li == 3:
                    continue  # Baustelle
                w = d = 15.0
                bx, by = cx + lx * 9.5, cy + ly * 9.5
                sides = ("W" if lx < 0 else "E") + ("S" if ly < 0 else "N")
                style = STYLES[(i * 3 + j * 5 + li) % 4]
                floors = rng.randint(8, 12) if style == "glass" else rng.randint(3, 8)
                b = Builder(f"{name}_Haus{li}")
                building(b, col, bx, by, w, d, style, floors, sides)
                b.build()

        # Gehweg-Ausstattung
        for t in (-12.0, 0.0, 12.0):
            lamp(street, col, cx + t + 3, cy - BLOCK / 2 + 0.7, (0, -1))
            lamp(street, col, cx + t - 3, cy + BLOCK / 2 - 0.7, (0, 1))
        for t in (-13.0, -5.0, 5.0, 13.0):
            tree(street, col, cx - BLOCK / 2 + 1.3, cy + t)
        hydrant(street, cx + BLOCK / 2 - 0.8, cy - 8)
        trashcan(street, col, cx + BLOCK / 2 - 0.9, cy + 3)
        trashcan(street, col, cx - 8, cy - BLOCK / 2 + 0.9)
        bench(street, col, cx + BLOCK / 2 - 1.2, cy + 11, along_x=False)
        street.build()

        cars = Builder(name + "_Autos")
        for t in (-13.0, -4.0, 8.0):
            if rng.random() < 0.7:
                car(cars, col, cx + t, cy - BLOCK / 2 - 1.4, True,
                    rng.choice(["paint_red", "paint_blue", "paint_yellow", "paint_white", "paint_green"]))
            if rng.random() < 0.7:
                car(cars, col, cx + BLOCK / 2 + 1.4, cy + t, False,
                    rng.choice(["paint_red", "paint_blue", "paint_yellow", "paint_white", "trim_dark"]))
        cars.build()
        col.build()

# ---------------------------------------------------------------- Zentraler Platz
plaza = Builder("Platz")
col = Builder("Platz-colonly")
# Brunnen
plaza.cyl((0, -4, CURB + 0.35), 5.2, 0.7, "stone", seg=28)
plaza.cyl((0, -4, CURB + 0.72), 4.6, 0.06, "water", seg=28)
plaza.cyl((0, -4, CURB + 1.5), 0.7, 1.7, "stone", seg=12)
plaza.cyl((0, -4, CURB + 2.5), 1.9, 0.35, "stone", seg=20, top_radius=2.2)
plaza.cyl((0, -4, CURB + 2.7), 1.95, 0.06, "water", seg=20)
plaza.cyl((0, -4, CURB + 3.5), 0.3, 1.6, "stone", seg=10)
plaza.blob((0, -4, CURB + 4.5), 0.55, "water", rng=rng)
col.box((0, -4, CURB + 0.35), (8.0, 8.0, 0.7), "stone")
col.box((0, -4, CURB + 1.8), (1.4, 1.4, 3.0), "stone")
# Uhrturm
tx, ty = 0.0, 11.0
plaza.box((tx, ty, 2.0), (9, 9, 4), "stone_dark")
solid((tx, ty, 2.0), (9, 9, 4))
plaza.box((tx, ty, 23), (7, 7, 38), "brick_sand")
solid((tx, ty, 23), (7, 7, 38))
for side in "SNEW":
    f = Facade(plaza, tx, ty, 7, 7, side)
    fc = Facade(col, tx, ty, 7, 7, side)
    for u in (-3.2, 3.2):
        f.box(u, 23, 0.7, 38, 0.25, "stone")
    for z in (10, 18, 26, 34):
        f.box(0, z, 7.8, 0.45, 0.45, "trim_white")
        fc.box(0, z, 7.8, 0.45, 0.45, "stone")
        for u in (-1.5, 1.5):
            window(f, u, z - 3.6, 1.0, 3.0, "trim_white", "classic")
    plaza.cyl(f.pos(0, 38, 0.12), 2.3, 0.24, "trim_dark", seg=28, axis="Y" if side in "SN" else "X")
    plaza.cyl(f.pos(0, 38, 0.2), 2.0, 0.24, "paint_white", seg=28, axis="Y" if side in "SN" else "X")
    plaza.beam(f.pos(0, 38, 0.36), f.pos(0, 39.5, 0.36), 0.16, "trim_dark")
    plaza.beam(f.pos(0, 38, 0.36), f.pos(1.0, 37.5, 0.36), 0.2, "trim_dark")
    for k in range(12):
        a = k * math.pi / 6
        f.box(1.72 * math.sin(a), 38 + 1.72 * math.cos(a), 0.12, 0.26, 0.05, "trim_dark", out=0.32)
    f.box(0, 42.3, 8.6, 0.7, 0.8, "trim_white")        # 8.6 breit: die Ecken schliessen
    fc.box(0, 42.3, 8.6, 0.7, 0.8, "stone")
# Spitzdach: Die Kanten liegen parallel zu den Turmwaenden (ein cyl mit seg=4 waere um 45 Grad verdreht).
plaza.poly([Vector((tx + sx * half, ty + sy * half, z)) for half, z in ((4.6, 42.6), (0.14, 50.6))
            for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))],
           ((0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (3, 2, 1, 0), (4, 5, 6, 7)), "paint_green")
plaza.cyl((tx, ty, 52.1), 0.12, 3.2, "metal", seg=6)
plaza.blob((tx, ty, 53.9), 0.4, "lamp", jitter=0.0)
solid((tx, ty, 44.6), (6.0, 6.0, 4.0))
for x, y in ((-15, -15), (15, -15), (-15, 15), (15, 15), (-15, 0), (15, 0), (-8, -15), (8, -15)):
    tree(plaza, col, x, y)
for x, y, ax in ((-9, -4, False), (9, -4, False), (-4, -12, True), (4, -12, True)):
    bench(plaza, col, x, y, ax)
for x in (-11, 11):
    for y in (-11, 8):
        lamp(plaza, col, x, y, (-1 if x > 0 else 1, 0))
for x in (-13, 13):
    plaza.box((x, 7, CURB + 0.4), (1.6, 6, 0.8), "stone")
    for k in range(6):
        plaza.blob((x, 4.6 + k * 0.95, CURB + 0.95), 0.55, "leaves_light", rng=rng)
    col.box((x, 7, CURB + 0.4), (1.6, 6, 0.8), "stone")
plaza.build()
col.build()

# ---------------------------------------------------------------- Baustelle mit Kran
site = Builder("Baustelle")
col = Builder("Baustelle-colonly")
bx, by = -PITCH + 9.5, -PITCH + 9.5
kx, ky, kh = bx - 3.3, by - 3.3, 46.0     # Kranmast
HOLE = 1.5                                 # halbe Breite der Deckenoeffnung um den Mast
for fl in range(1, 5):
    z = fl * 3.4
    # Die Decke besteht aus vier Stuecken um die Oeffnung, sonst staeche der Kran hindurch.
    for x0, x1, y0, y1 in ((bx - 7, kx - HOLE, by - 7, by + 7), (kx + HOLE, bx + 7, by - 7, by + 7),
                           (kx - HOLE, kx + HOLE, by - 7, ky - HOLE), (kx - HOLE, kx + HOLE, ky + HOLE, by + 7)):
        center, size = ((x0 + x1) / 2, (y0 + y1) / 2, z), (x1 - x0, y1 - y0, 0.3)
        site.box(center, size, "stone")
        col.box(center, size, "stone")
    # Rahmen an der Oeffnung
    for s in (-1, 1):
        site.box((kx, ky + s * (HOLE + 0.08), z + 0.2), (2 * HOLE + 0.32, 0.16, 0.12), "rust")
        site.box((kx + s * (HOLE + 0.08), ky, z + 0.2), (0.16, 2 * HOLE, 0.12), "rust")
for x in (-6.6, 0, 6.6):
    for y in (-6.6, 0, 6.6):
        site.box((bx + x, by + y, 7.6), (0.4, 0.4, 15.2), "rust")
        col.box((bx + x, by + y, 7.6), (0.4, 0.4, 15.2), "stone")
for dx in (-0.9, 0.9):
    for dy in (-0.9, 0.9):
        site.box((kx + dx, ky + dy, kh / 2), (0.22, 0.22, kh), "paint_yellow")
for k in range(int(kh // 2.0)):
    z = k * 2.0
    a, b2 = (-0.9, 0.9) if k % 2 else (0.9, -0.9)
    for s in (-0.9, 0.9):
        site.beam((kx + a, ky + s, z), (kx + b2, ky + s, z + 2), 0.1, "paint_yellow")
        site.beam((kx + s, ky + a, z), (kx + s, ky + b2, z + 2), 0.1, "paint_yellow")
    # Querstreben: damit ist der Mast ein geschlossenes Fachwerk.
    for s in (-0.9, 0.9):
        site.box((kx, ky + s, z + 2), (1.8, 0.1, 0.1), "paint_yellow")
        site.box((kx + s, ky, z + 2), (0.1, 1.8, 0.1), "paint_yellow")
col.box((kx, ky, kh / 2), (1.9, 1.9, kh), "metal")
site.box((kx + 0.0, ky, kh + 1.2), (2.4, 2.4, 2.4), "paint_yellow")
site.box((kx + 1.23, ky, kh + 1.4), (0.08, 1.9, 1.3), "glass")
col.box((kx, ky, kh + 1.2), (2.4, 2.4, 2.4), "metal")
# Ausleger reicht ueber die Kreuzung
for y in (-0.7, 0.7):
    site.box((kx + 17, ky + y, kh + 2.6), (44, 0.2, 0.2), "paint_yellow")
site.box((kx + 17, ky, kh + 4.0), (44, 0.2, 0.2), "paint_yellow")
for k in range(22):
    x = kx - 5 + k * 2
    for y in (-0.7, 0.7):
        site.beam((x, ky + y, kh + 2.6), (x + 1, ky, kh + 4.0), 0.09, "paint_yellow")
        site.beam((x + 1, ky, kh + 4.0), (x + 2, ky + y, kh + 2.6), 0.09, "paint_yellow")
col.box((kx + 17, ky, kh + 3.3), (44, 1.5, 1.6), "metal")
site.box((kx - 4, ky, kh + 2.2), (3.0, 1.8, 1.4), "stone_dark")
site.beam((kx + 30, ky, kh + 2.5), (kx + 30, ky, 24), 0.06, "trim_dark")
site.box((kx + 30, ky, 23.6), (5.0, 0.45, 0.6), "rust")
col.box((kx + 30, ky, 23.6), (5.0, 0.45, 0.6), "metal")
for k in range(12):
    x, y = bx - 9 + k * 1.6, by + 9.0
    site.box((x, y, CURB + 0.6), (1.5, 0.08, 0.35), "paint_red" if k % 2 else "paint_white")
    site.box((x, y, CURB + 0.3), (0.08, 0.3, 0.6), "metal")
site.build()
col.build()

# ---------------------------------------------------------------- Rand: geschlossene Haeuserzeile
# Haus an Haus ohne Luecken, Fassaden zur Stadt. Die unsichtbare Wand ueber den Daechern
# baut das Spiel selbst (scripts/main.gd).
FRONT = 90.0    # vorderste Hausfront
DEPTH = 14.0    # groesste Haustiefe, hinten schliessen alle buendig ab
SETBACKS = (0.0, 1.5, 3.0, 4.5)     # so weit springt eine Front zurueck
MID = FRONT + DEPTH / 2
WALK = SETBACKS[-1] + 3.5           # Gehweg bis unter die hinterste Front

# Gehweg vor der Zeile
walk = Builder("Rand_Gehweg")
col = Builder("Rand_Gehweg-colonly")
for s in (-1, 1):
    mid = s * (FRONT - 3.0 + WALK / 2)
    for center, size in (((0, mid, CURB / 2), (2 * (FRONT - 3.0 + WALK), WALK, CURB)),
                         ((mid, 0, CURB / 2), (WALK, 2 * (FRONT - 3.0), CURB))):
        walk.box(center, size, "sidewalk")
        col.box(center, size, "sidewalk")
walk.build()
col.build()

# (Name, Richtung zur Stadt, laengs der x-Achse?, Lage quer dazu)
for name, front, along_x, across in (("Sued", "N", True, -MID), ("Nord", "S", True, MID),
                                     ("West", "E", False, -MID), ("Ost", "W", False, MID)):
    b = Builder("Rand_" + name)
    col = Builder(f"Rand_{name}-colonly")
    widths = [rng.uniform(12, 18) for _ in range(12)]
    scale = 2 * FRONT / sum(widths)
    at, last, back = -FRONT, 0, None
    for k, width in enumerate(widths):
        width *= scale
        style = STYLES[(k + len(name)) % 4]
        # Nachbarn unterscheiden sich deutlich in Hoehe und Lage.
        floors = rng.choice([n for n in range(3, 12) if abs(n - last) >= 2])
        back = rng.choice([x for x in SETBACKS if x != back])
        if k in (0, len(widths) - 1):
            back = 0.0      # an den Ecken buendig, sonst steht das Eckhaus als Pfeiler heraus
        last = floors
        depth = DEPTH - back
        middle = math.copysign(FRONT + back + depth / 2, across)
        cx, cy = (at + width / 2, middle) if along_x else (middle, at + width / 2)
        w, d = (width, depth) if along_x else (depth, width)
        faces = front + ("EW" if along_x else "SN")
        building(b, col, cx, cy, w, d, style, floors, front, faces)
        at += width
    b.build()
    col.build()

# Die vier Ecken schliessen die Zeile.
b = Builder("Rand_Ecken")
col = Builder("Rand_Ecken-colonly")
for k, (sx, sy) in enumerate(((-1, -1), (1, -1), (-1, 1), (1, 1))):
    faces = ("E" if sx < 0 else "W") + ("N" if sy < 0 else "S")
    building(b, col, sx * MID, sy * MID, DEPTH, DEPTH, STYLES[k], (12, 7, 9, 5)[k], "", faces)
b.build()
col.build()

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
bg.inputs["Color"].default_value = (0.35, 0.55, 0.85, 1)
bg.inputs["Strength"].default_value = 0.8

for obj in scene.collection.objects:
    if obj.name.endswith("colonly"):
        obj.hide_render = True
        obj.hide_set(True)

os.makedirs(os.path.join(ROOT, "models"), exist_ok=True)
bpy.ops.object.select_all(action="DESELECT")
for obj in scene.collection.objects:
    if obj.type == "MESH":
        obj.hide_set(False)
        obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "models", "section_01.glb"),
                          export_format="GLB", use_selection=True)
for obj in scene.collection.objects:
    if obj.name.endswith("colonly"):
        obj.hide_set(True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "blender", "section_01.blend"))

meshes = [o for o in scene.collection.objects if o.type == "MESH" and not o.name.endswith("colonly")]
result = {"objects": len(meshes), "faces": sum(len(o.data.polygons) for o in meshes)}
