"""Fahrende Autos mit Insassen -> models/cars/<name>.glb und blender/cars.blend.

Front nach +Y (in Godot vorwaerts). Die Raeder sind eigene Objekte, damit sie sich drehen koennen.
Die Scheiben sind das Objekt "Scheiben"; im Spiel werden sie durchsichtig gemacht.
"""
import os
import sys

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(sys._getframe().f_code.co_filename)))
npc = {"__name__": "bibliothek"}
_path = os.path.join(ROOT, "blender", "npc.py")
exec(compile(open(_path, encoding="utf-8").read(), _path, "exec"), npc)
lib, Builder = npc["lib"], npc["Builder"]

# Sitze: D Fahrer, B Beifahrer, HL/HR hinten.
CARS = {
    "limousine_rot": {"color": "paint_red", "people": {"D": "mann_basis", "B": "frau_jacke"}},
    "kombi_blau": {"color": "paint_blue", "people": {"D": "frau_sport"}, "kind": "estate"},
    "taxi": {"color": "paint_yellow", "people": {"D": "mann_hoodie", "HR": "frau_kleid"}, "taxi": True},
    "transporter": {"color": "paint_white", "people": {"D": "mann_bauarbeiter", "B": "mann_basis"}, "kind": "van"},
    "familie_gruen": {"color": "paint_green", "people": {"D": "senior", "B": "frau_kleid", "HL": "frau_sport"}, "kind": "estate"},
    "limousine_schwarz": {"color": "trim_dark", "people": {"D": "mann_anzug"}},
}
FRONT, REAR = 0.93, -1.45      # Innenraum von der Spritzwand bis zur Rueckwand
SEATS = {"D": (-0.43, 0.02), "B": (0.43, 0.02), "HL": (-0.43, -0.9), "HR": (0.43, -0.9)}


def body(spec):
    """Hohle Karosserie: Boden, Tueren, Motorhaube und Heck, dazwischen der Innenraum."""
    color, kind = spec["color"], spec.get("kind", "sedan")
    roof = 2.0 if kind == "van" else 1.76
    roof_back = {"sedan": -1.3, "estate": -1.85, "van": -2.02}[kind]
    foot_back = {"sedan": -1.65, "estate": -2.05, "van": -2.08}[kind]

    b = Builder("Karosserie")
    b.box((0, (FRONT + 2.1) / 2, 0.66), (1.9, 2.1 - FRONT, 0.6), color)    # Motorraum
    b.box((0, (REAR - 2.1) / 2, 0.66), (1.9, REAR + 2.1, 0.6), color)      # Kofferraum
    middle, inside = (FRONT + REAR) / 2, FRONT - REAR
    b.box((0, middle, 0.4), (1.9, inside, 0.08), "trim_dark")              # Boden
    for x in (-0.9, 0.9):
        b.box((x, middle, 0.66), (0.1, inside, 0.6), color)                # Tueren
        b.box((x * 0.9, REAR + 0.25, 0.6), (0.11, 0.5, 0.36), "trim_dark")  # Radkasten
    b.box((0, (0.55 + roof_back) / 2, roof), (1.82, 0.55 - roof_back + 0.1, 0.1), color)
    for x in (-0.9, 0.9):
        b.beam((x, 0.98, 0.94), (x, 0.58, roof), 0.09, color)              # A-Saeule
        b.beam((x, -0.42, 0.94), (x, -0.42, roof), 0.09, color)            # B-Saeule
        b.beam((x, foot_back, 0.94), (x, roof_back, roof), 0.11, color)    # hinten
        b.box((x * 1.08, 0.88, 1.04), (0.14, 0.09, 0.11), color)           # Spiegel
        b.box((x * 1.062, 0.0, 0.82), (0.02, 0.18, 0.045), "metal")        # Griff
    if kind == "van":
        b.box((0, -1.55, 1.45), (1.86, 1.0, 1.0), color)
    for x in (-0.6, 0.6):
        b.box((x, 2.11, 0.72), (0.4, 0.05, 0.18), "lamp")
        b.box((x, -2.11, 0.72), (0.4, 0.05, 0.18), "paint_red")
    b.box((0, 2.14, 0.45), (1.95, 0.12, 0.2), "trim_dark")
    b.box((0, -2.14, 0.45), (1.95, 0.12, 0.2), "trim_dark")
    b.box((0, 2.115, 0.6), (0.7, 0.04, 0.16), "stone_dark")                # Kuehlergrill
    b.box((0, -2.215, 0.46), (0.5, 0.02, 0.11), "paint_white")             # Kennzeichen
    b.box((0, 2.215, 0.46), (0.5, 0.02, 0.11), "paint_white")
    b.box((0, FRONT - 0.09, 0.96), (1.72, 0.18, 0.12), "trim_dark")        # Armaturenbrett
    b.beam((-0.43, FRONT - 0.15, 0.96), (-0.43, 0.47, 1.07), 0.05, "tire")  # Lenksaeule
    for x in (-0.22, 0.22):                                                # Lenkrad
        b.box((-0.43 + x, 0.47, 1.08), (0.04, 0.04, 0.22), "tire")
    for z in (-0.1, 0.1):
        b.box((-0.43, 0.47, 1.08 + z), (0.48, 0.04, 0.035), "tire")
    for seat, (x, y) in SEATS.items():
        if kind == "van" and seat[0] == "H":
            continue
        b.box((x, y - 0.01, 0.49), (0.3, 0.26, 0.1), "trim_dark")          # Sitzfuss
        b.box((x, y - 0.02, 0.615), (0.52, 0.42, 0.15), "stone_dark")      # Sitzflaeche
        b.box((x, y - 0.21, 0.96), (0.52, 0.12, 0.62), "stone_dark")       # Lehne
    if spec.get("taxi"):
        b.box((0, -0.25, roof + 0.15), (0.62, 0.26, 0.2), "lamp")
        b.box((0, -0.25, roof + 0.15), (0.64, 0.1, 0.09), "trim_dark")
    b.build()

    glass = Builder("Scheiben")
    top, bottom = roof - 0.05, 0.96

    def pane(*corners):
        glass.poly([Vector(c) for c in corners], [(0, 1, 2, 3)], "glass")

    for x in (-0.89, 0.89):
        pane((x, foot_back, bottom), (x, 0.95, bottom), (x, 0.59, top), (x, roof_back, top))
    pane((-0.87, 0.97, bottom), (0.87, 0.97, bottom), (0.87, 0.59, top), (-0.87, 0.59, top))
    pane((-0.87, foot_back, bottom), (0.87, foot_back, bottom), (0.87, roof_back, top), (-0.87, roof_back, top))
    glass.build()

    for tag, x, y in (("VL", -0.93, 1.35), ("VR", 0.93, 1.35), ("HL", -0.93, -1.35), ("HR", 0.93, -1.35)):
        wheel = Builder("Rad_" + tag)
        wheel.cyl((x, y, 0.38), 0.38, 0.28, "tire", seg=12, axis="X")
        wheel.cyl((x * 1.02, y, 0.38), 0.19, 0.3, "metal", seg=6, axis="X")
        wheel.build(origin=(x, y, 0.38))


def people(seats):
    """Setzt Figuren aus npc.py auf die Sitze und fasst sie zu einem Objekt zusammen."""
    meshes = []
    for seat, name in seats.items():
        variant = dict(npc["VARIANTS"][name])
        if variant.get("extra") in ("backpack", "bag"):
            variant["extra"] = None                          # liegt beim Fahren nicht an
        if variant.get("bottom") == "skirt":
            variant["bottom"] = "shorts"                     # ein Glockenrock ginge durch den Sitz
        parts = npc["build"](variant)
        driver = seat == "D"
        for side in ("L", "R"):
            parts["Leg" + side].rotation_euler = (1.75, 0, 0)
            parts["Shin" + side].rotation_euler = (-1.2, 0, 0)
            parts["Arm" + side].rotation_euler = (0.8 if driver else 0.25, 0, 0)
            parts["Forearm" + side].rotation_euler = (0.85 if driver else 1.15, 0, 0)
        if not driver:
            parts["Head"].rotation_euler = (0, 0, 0.35 if SEATS[seat][0] > 0 else -0.35)
        hips = parts["Hips"]
        x, y = SEATS[seat]
        hips.location = (x, y, 0.8)
        hips.scale = (0.92, 0.92, 0.92)
        meshes += list(parts.values())
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    meshes[0].name = "Insassen"


def build(spec):
    body(spec)
    people(spec["people"])


def main():
    out = os.path.join(ROOT, "models", "cars")
    os.makedirs(out, exist_ok=True)
    for name, spec in CARS.items():
        npc["reset"]()
        build(spec)
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), export_format="GLB",
                                  use_selection=True, export_animations=False)

    npc["reset"]()
    scene = bpy.context.scene
    for i, (name, spec) in enumerate(CARS.items()):
        before = set(scene.collection.all_objects)
        build(spec)
        root = bpy.data.objects.new(name, None)
        scene.collection.objects.link(root)
        for obj in set(scene.collection.all_objects) - before - {root}:
            obj.parent = root
            obj.name = f"{name}_{obj.name.split('.')[0]}"
        root.location = ((i - (len(CARS) - 1) / 2) * 3.2, 0, 0)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "blender", "cars.blend"))
    return {"cars": list(CARS), "objects": len(bpy.data.objects)}


if __name__ != "bibliothek":
    result = main()
