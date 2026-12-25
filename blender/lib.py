"""Gemeinsame Bausteine fuer die Stadtmodelle (Blender-Koordinaten: Z zeigt nach oben)."""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "fonts"))
import make_font

_MATS = {}

PALETTE = {
    # name: (Farbe sRGB, Rauheit, Metall, Leuchten)
    "brick_red": ((0.62, 0.27, 0.20), 0.9, 0.0, 0.0),
    "brick_brown": ((0.45, 0.30, 0.22), 0.9, 0.0, 0.0),
    "brick_sand": ((0.79, 0.63, 0.42), 0.9, 0.0, 0.0),
    "plaster_teal": ((0.27, 0.52, 0.52), 0.85, 0.0, 0.0),
    "plaster_blue": ((0.36, 0.47, 0.62), 0.85, 0.0, 0.0),
    "plaster_cream": ((0.89, 0.83, 0.70), 0.85, 0.0, 0.0),
    "stone": ((0.72, 0.69, 0.63), 0.8, 0.0, 0.0),
    "stone_dark": ((0.40, 0.39, 0.38), 0.8, 0.0, 0.0),
    "trim_white": ((0.91, 0.90, 0.86), 0.6, 0.0, 0.0),
    "trim_dark": ((0.15, 0.16, 0.18), 0.5, 0.4, 0.0),
    "glass": ((0.20, 0.33, 0.44), 0.08, 0.7, 0.0),
    "glass_tower": ((0.29, 0.52, 0.66), 0.05, 0.8, 0.0),
    "glass_lit": ((1.0, 0.80, 0.45), 0.3, 0.0, 1.2),
    "metal": ((0.55, 0.57, 0.60), 0.4, 0.8, 0.0),
    "rust": ((0.48, 0.25, 0.15), 0.8, 0.3, 0.0),
    "wood": ((0.52, 0.34, 0.20), 0.8, 0.0, 0.0),
    "roof": ((0.23, 0.23, 0.25), 0.95, 0.0, 0.0),
    "asphalt": ((0.17, 0.18, 0.20), 0.95, 0.0, 0.0),
    "sidewalk": ((0.58, 0.57, 0.55), 0.9, 0.0, 0.0),
    "paving": ((0.68, 0.56, 0.45), 0.9, 0.0, 0.0),
    "paint_white": ((0.92, 0.92, 0.90), 0.7, 0.0, 0.0),
    "paint_yellow": ((0.96, 0.74, 0.10), 0.6, 0.0, 0.0),
    "paint_red": ((0.80, 0.13, 0.11), 0.45, 0.1, 0.0),
    "paint_blue": ((0.10, 0.33, 0.72), 0.45, 0.1, 0.0),
    "paint_green": ((0.13, 0.45, 0.30), 0.6, 0.1, 0.0),
    "leaves": ((0.25, 0.52, 0.22), 0.95, 0.0, 0.0),
    "leaves_light": ((0.42, 0.65, 0.25), 0.95, 0.0, 0.0),
    "water": ((0.20, 0.62, 0.78), 0.05, 0.3, 0.15),
    "lamp": ((1.0, 0.88, 0.60), 0.4, 0.0, 2.5),
    "neon_pink": ((1.0, 0.18, 0.55), 0.4, 0.0, 2.0),
    "neon_cyan": ((0.10, 0.90, 0.95), 0.4, 0.0, 2.0),
    "tire": ((0.06, 0.06, 0.07), 0.9, 0.0, 0.0),
    "skin": ((0.85, 0.60, 0.45), 0.7, 0.0, 0.0),
}


def _lin(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def mat(name):
    if name in _MATS:
        return _MATS[name]
    color, rough, metal, emit = PALETTE[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    rgba = (*_lin(color), 1.0)
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit:
        bsdf.inputs["Emission Color"].default_value = rgba
        bsdf.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = rgba
    _MATS[name] = m
    return m


def reset_scene():
    _MATS.clear()
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    for coll in (bpy.data.meshes, bpy.data.materials, bpy.data.curves,
                 bpy.data.cameras, bpy.data.lights):
        for item in list(coll):
            if item.users == 0:
                coll.remove(item)


_BOX_FACES = ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4),
              (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7))


class Builder:
    """Sammelt Geometrie und macht daraus am Ende ein einziges Objekt."""

    def __init__(self, name):
        self.name = name
        self.verts = []
        self.faces = []
        self.face_mats = []
        self.mats = []

    def _slot(self, name):
        if name not in self.mats:
            self.mats.append(name)
        return self.mats.index(name)

    def poly(self, verts, faces, material):
        base = len(self.verts)
        slot = self._slot(material)
        self.verts.extend(verts)
        for f in faces:
            self.faces.append([base + i for i in f])
            self.face_mats.append(slot)

    def box(self, center, size, material, rot=None):
        hx, hy, hz = (s / 2 for s in size)
        corners = [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz),
                   (-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]
        c = Vector(center)
        vs = [(rot @ Vector(v) if rot else Vector(v)) + c for v in corners]
        self.poly(vs, _BOX_FACES, material)

    def beam(self, a, b, thick, material):
        a, b = Vector(a), Vector(b)
        d = b - a
        rot = d.to_track_quat("Z", "Y").to_matrix()
        self.box((a + b) / 2, (thick, thick, d.length), material, rot)

    def cyl(self, center, radius, height, material, seg=12, top_radius=None, axis="Z"):
        tr = radius if top_radius is None else top_radius
        rot = {"Z": Matrix.Identity(3),
               "X": Matrix.Rotation(math.pi / 2, 3, "Y"),
               "Y": Matrix.Rotation(-math.pi / 2, 3, "X")}[axis]
        c = Vector(center)
        vs = []
        for r, z in ((radius, -height / 2), (tr, height / 2)):
            for i in range(seg):
                a = 2 * math.pi * i / seg
                vs.append(rot @ Vector((r * math.cos(a), r * math.sin(a), z)) + c)
        fs = [(i, (i + 1) % seg, (i + 1) % seg + seg, i + seg) for i in range(seg)]
        fs.append(tuple(reversed(range(seg))))
        fs.append(tuple(range(seg, 2 * seg)))
        self.poly(vs, fs, material)

    def blob(self, center, radius, material, squash=1.0, jitter=0.12, rng=random):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=2, radius=radius)
        bm.verts.ensure_lookup_table()
        c = Vector(center)
        vs = []
        for v in bm.verts:
            p = v.co * (1 + rng.uniform(-jitter, jitter))
            p.z *= squash
            vs.append(p + c)
        fs = [[v.index for v in f.verts] for f in bm.faces]
        bm.free()
        self.poly(vs, fs, material)

    def text(self, body, center, size, material, facing):
        """Schriftzug in der Pixelschrift des Spiels. facing = (x, y) Richtung, in die die Schrift zeigt."""
        table = make_font.glyphs()
        chars = [table.get(c, (set(), 2)) for c in body]
        px = size * 0.62 / 7                                   # Kantenlaenge eines Schriftpixels
        total = sum(width + 1 for _, width in chars) - 1
        ang = math.atan2(facing[0], -facing[1])
        rot = Matrix.Rotation(ang, 3, "Z") @ Matrix.Rotation(math.pi / 2, 3, "X")
        c = Vector(center)
        left = -total / 2
        for pixels, width in chars:
            for x, y in sorted(pixels, key=lambda p: (p[1], p[0])):
                if (x - 1, y) in pixels:
                    continue
                run = 1                                        # Nachbarpixel einer Zeile zu einem Quader
                while (x + run, y) in pixels:
                    run += 1
                local = Vector(((left + x + run / 2) * px, (y - 3) * px, 0))
                self.box(rot @ local + c, (run * px, px, 0.06), material, rot)
            left += width + 1

    def build(self, parent=None, origin=(0, 0, 0), collection=None):
        if not self.verts:
            return None
        o = Vector(origin)
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata([v - o for v in self.verts], [], self.faces)
        for m in self.mats:
            mesh.materials.append(mat(m))
        mesh.polygons.foreach_set("material_index", self.face_mats)
        mesh.update()
        obj = bpy.data.objects.new(self.name, mesh)
        (collection or bpy.context.scene.collection).objects.link(obj)
        obj.location = o
        if parent:
            obj.parent = parent
            obj.location = o - parent.matrix_world.translation
        bpy.context.view_layer.update()
        return obj
