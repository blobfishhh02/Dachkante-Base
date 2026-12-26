"""Gemeinsame Bausteine fuer die Waffen-Skins -> models/weapons/skins/<waffe>_NN.glb.

Die Entwuerfe stehen in skins_pistole.py, skins_sniper.py und skins_messer.py. Jede Datei hat eine
Liste SKINS aus 25 Funktionen, die je einen Skin bauen. Koordinaten wie in weapons.py: Griff im
Ursprung, Muendung nach +Y, Z nach oben.

Bewegliche Teile (gleiche Namen und Drehpunkte wie in den Originalmodellen):
    pistole: "Waffe", "Schlitten", "Magazin"
    sniper:  "Waffe", "Kammer" (Drehpunkt (0, 0, 0.066)), "Magazin"
    messer:  "Waffe"
Zusaetzliche bewegte Teile heissen "T_..." und haengen an einem dieser Teile.
Materialien "fx" und "fx2" bekommen im Spiel den animierten Shader des Skins.

Aufruf in Blender (auch ueber MCP):
    import sys; sys.path.insert(0, r"<projekt>/blender")
    import importlib, weapon_skins; importlib.reload(weapon_skins)
    weapon_skins.build("pistole")          # oder weapon_skins.build("pistole", [3, 4])
"""
import importlib
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import lib
importlib.reload(lib)

PARTS = {"pistole": ("Waffe", "Schlitten", "Magazin"), "sniper": ("Waffe", "Kammer", "Magazin"),
         "messer": ("Waffe",)}
ORIGINS = {"Kammer": (0, 0, 0.066)}


def M(color, rough=0.5, metal=0.0, glow=0.0):
    """Material aus Hexfarbe; gibt den Namen fuer die Builder zurueck."""
    color = color.lstrip("#").lower()
    name = f"c{color}_{int(rough * 100)}_{int(metal * 100)}_{int(glow * 10)}"
    rgb = tuple(int(color[i:i + 2], 16) / 255 for i in (0, 2, 4))
    lib.PALETTE[name] = (rgb, rough, metal, glow)
    return name


class Part(lib.Builder):
    """lib.Builder mit ein paar weiteren Grundformen."""

    def prism(self, profile, width, material, x=0.0):
        """Seitenprofil [(y, z), ...] in der Breite ausgezogen."""
        n = len(profile)
        verts = [Vector((x + dx, y, z)) for dx in (-width / 2, width / 2) for y, z in profile]
        faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
        faces += [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
        self.poly(verts, faces, material)

    def plate(self, outline, height, material, z=0.0):
        """Grundriss [(x, y), ...] nach oben ausgezogen (flache Fluegel, Flossen)."""
        n = len(outline)
        verts = [Vector((x, y, z + dz)) for dz in (-height / 2, height / 2) for x, y in outline]
        faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
        faces += [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
        self.poly(verts, faces, material)

    def loft(self, a, b, material):
        """Verbindet zwei Ringe aus gleich vielen Punkten (x, y, z) und schliesst die Enden."""
        n = len(a)
        verts = [Vector(v) for v in a] + [Vector(v) for v in b]
        faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
        faces += [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
        self.poly(verts, faces, material)

    def spike(self, base, tip, radius, material, seg=4, twist=0.0):
        """Pyramide / Kegel von base nach tip."""
        base, tip = Vector(base), Vector(tip)
        rot = (tip - base).to_track_quat("Z", "Y").to_matrix()
        verts = [base + rot @ Vector((radius * math.cos(2 * math.pi * i / seg + twist),
                                      radius * math.sin(2 * math.pi * i / seg + twist), 0)) for i in range(seg)]
        verts.append(tip)
        faces = [(i, (i + 1) % seg, seg) for i in range(seg)] + [tuple(reversed(range(seg)))]
        self.poly(verts, faces, material)

    def tube(self, points, radius, material, seg=5, taper=1.0, closed=False):
        """Rohr entlang einer Punktfolge; taper = Radius am Ende im Verhaeltnis zum Anfang."""
        pts = [Vector(p) for p in points]
        n = len(pts)
        rings = []
        side = None
        for i, p in enumerate(pts):
            ahead = pts[(i + 1) % n] if closed or i < n - 1 else p
            back = pts[i - 1] if closed or i > 0 else p
            d = (ahead - back).normalized()
            if side is None:
                side = d.orthogonal().normalized()
            side = (side - d * side.dot(d)).normalized()
            up = d.cross(side)
            r = radius * (1 + (taper - 1) * i / max(1, n - 1))
            rings.append([p + (side * math.cos(2 * math.pi * k / seg) + up * math.sin(2 * math.pi * k / seg)) * r
                          for k in range(seg)])
        verts = [v for ring in rings for v in ring]
        faces = []
        for i in range(n if closed else n - 1):
            j = (i + 1) % n
            faces += [(i * seg + k, i * seg + (k + 1) % seg, j * seg + (k + 1) % seg, j * seg + k) for k in range(seg)]
        if not closed:
            faces += [tuple(reversed(range(seg))), tuple(range((n - 1) * seg, n * seg))]
        self.poly(verts, faces, material)

    def ring(self, center, radius, thick, material, axis="Y", seg=14, sides=4, arc=360):
        """Torus (oder Bogen) um eine Achse; axis = Achse, um die er laeuft."""
        c = Vector(center)
        u, v = {"Y": ((1, 0, 0), (0, 0, 1)), "X": ((0, 1, 0), (0, 0, 1)), "Z": ((1, 0, 0), (0, 1, 0))}[axis]
        u, v = Vector(u), Vector(v)
        closed = arc >= 360
        count = seg if closed else seg + 1
        pts = [c + (u * math.cos(math.radians(arc) * i / seg) + v * math.sin(math.radians(arc) * i / seg)) * radius
               for i in range(count)]
        self.tube(pts, thick, material, seg=sides, closed=closed)

    def ico(self, center, radius, material, squash=1.0, jitter=0.0, seed=0):
        self.blob(center, radius, material, squash=squash, jitter=jitter, rng=random.Random(seed))

    # ---- Standardteile, damit Hand und Abzug immer passen

    def pistol_grip(self, material, panel=None):
        self.prism([(-0.072, -0.095), (-0.012, -0.095), (0.022, 0.006), (-0.045, 0.006)], 0.036, material)
        if panel:
            for x in (-0.02, 0.02):
                self.box((x, -0.028, -0.045), (0.004, 0.038, 0.07), panel)

    def pistol_trigger(self, guard, trigger):
        self.beam((0, 0.065, 0.005), (0, 0.06, -0.035), 0.009, guard)
        self.beam((0, 0.06, -0.035), (0, 0.008, -0.035), 0.009, guard)
        self.beam((0, 0.03, 0.004), (0, 0.022, -0.022), 0.008, trigger)

    def sniper_grip(self, material):
        self.prism([(-0.055, -0.105), (-0.01, -0.105), (0.02, 0.002), (-0.04, 0.002)], 0.034, material)

    def sniper_trigger(self, material):
        self.beam((0, 0.075, 0.002), (0, 0.065, -0.035), 0.008, material)
        self.beam((0, 0.065, -0.035), (0, 0.0, -0.035), 0.008, material)


class Skin:
    """Sammelt die Teile eines Skins. part("Waffe"), part("T_rotor", parent="Waffe", origin=...)."""

    def __init__(self, weapon, number):
        self.weapon, self.number = weapon, number
        self.parts = {}

    def fx(self, color, rough=0.3, metal=0.2, glow=1.0, second=False):
        """Material mit animiertem Shader; color kommt im Shader als "base" an."""
        name = "fx2" if second else "fx"
        rgb = tuple(int(color.lstrip("#")[i:i + 2], 16) / 255 for i in (0, 2, 4))
        lib.PALETTE[name] = (rgb, rough, metal, glow)
        return name

    def part(self, name, parent=None, origin=None):
        if name not in self.parts:
            if origin is None:
                origin = ORIGINS.get(name, (0, 0, 0))
            self.parts[name] = (Part(name), parent, origin)
        return self.parts[name][0]

    def finish(self):
        missing = [p for p in PARTS[self.weapon] if p not in self.parts or not self.parts[p][0].verts]
        assert not missing, f"{self.weapon} {self.number}: Teile fehlen: {missing}"
        objects = {}
        for name, (builder, parent, origin) in sorted(self.parts.items(), key=lambda e: e[1][1] is not None):
            assert parent is not None or name in PARTS[self.weapon], f"{name}: Extrateil braucht parent"
            obj = builder.build(parent=objects.get(parent), origin=origin)
            assert obj.name == name, f"Name vergeben: {obj.name}"
            objects[name] = obj
            bm = bmesh.new()                 # alle Flaechen nach aussen, sonst sieht man hindurch
            bm.from_mesh(obj.data)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.to_mesh(obj.data)
            bm.free()
        return objects


def build(weapon, numbers=None, export=True):
    """Baut die Skins einer Waffe (Nummern 1..25) und exportiert sie. Gibt Dreiecke und Groesse zurueck."""
    module = importlib.import_module("skins_" + weapon)
    importlib.reload(module)
    out = os.path.join(ROOT, "models", "weapons", "skins")
    os.makedirs(out, exist_ok=True)
    report = {}
    for number in numbers or range(1, len(module.SKINS) + 1):
        lib.reset_scene()
        for mesh in list(bpy.data.meshes):
            if mesh.users == 0:
                bpy.data.meshes.remove(mesh)
        skin = Skin(weapon, number)
        module.SKINS[number - 1](skin)
        objects = skin.finish()
        tris = sum(len(p.vertices) - 2 for o in objects.values() for p in o.data.polygons)
        size = 0
        if export:
            path = os.path.join(out, f"{weapon}_{number:02d}.glb")
            bpy.ops.object.select_all(action="SELECT")
            bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True)
            size = os.path.getsize(path)
        report[number] = {"tris": tris, "bytes": size}
    lib.reset_scene()
    return report
