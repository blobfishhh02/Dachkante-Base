"""Rechter Arm mit Greifhaken-Werfer fuer die Ego-Ansicht -> models/hand.glb.

Modelliert in Kamerakoordinaten: Kamera im Ursprung, Blick nach +Y, Z nach oben.
"""
import importlib
import os
import sys

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(sys._getframe().f_code.co_filename)))
sys.path.insert(0, os.path.join(ROOT, "blender"))
import lib
importlib.reload(lib)
from lib import Builder

lib.PALETTE.update({
    "arm_sleeve": ((0.80, 0.13, 0.11), 0.6, 0.0, 0.0),
    "arm_cuff": ((0.92, 0.92, 0.90), 0.6, 0.0, 0.0),
    "arm_trim": ((0.80, 0.13, 0.11), 0.6, 0.0, 0.0),
    "arm_glove": ((0.15, 0.16, 0.18), 0.5, 0.2, 0.0),
})
lib.reset_scene()
b = Builder("Arm")

elbow = Vector((0.42, 0.22, -0.46))
wrist = Vector((0.27, 0.58, -0.27))
d = (wrist - elbow).normalized()
rot = d.to_track_quat("Y", "Z").to_matrix()


def at(t, x=0.0, z=0.0):
    """Punkt entlang des Unterarms (t = 0 Ellbogen, 1 Handgelenk)."""
    return elbow.lerp(wrist, t) + rot @ Vector((x, 0, z))


def part(t, size, material, x=0.0, z=0.0):
    b.box(at(t, x, z), size, material, rot)


length = (wrist - elbow).length
part(0.45, (0.115, length * 0.9, 0.11), "arm_sleeve")          # Aermel
part(0.87, (0.13, 0.05, 0.125), "arm_cuff")                # Buendchen
part(1.1, (0.105, 0.11, 0.06), "arm_glove")                   # Handschuh
for i in range(4):
    part(1.29, (0.022, 0.085, 0.03), "arm_glove", x=-0.039 + i * 0.026)
    part(1.21, (0.022, 0.03, 0.012), "arm_trim", x=-0.039 + i * 0.026, z=0.034)
part(1.09, (0.03, 0.08, 0.035), "arm_glove", x=-0.07, z=-0.015)  # Daumen
for t in (0.5, 0.62):                                          # Streifen
    part(t, (0.119, 0.024, 0.114), "arm_trim")
# Werfer auf dem Handgelenk
part(0.72, (0.095, 0.17, 0.045), "metal", z=0.078)
part(0.72, (0.04, 0.19, 0.02), "trim_dark", z=0.108)
part(0.66, (0.006, 0.1, 0.02), "neon_cyan", x=-0.05, z=0.08)
b.cyl(at(0.93, z=0.082), 0.022, 0.09, "trim_dark", seg=10, axis="Y")
b.cyl(at(1.07, z=0.082), 0.012, 0.05, "neon_pink", seg=8, axis="Y")
b.build()

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "models", "hand.glb"),
                          export_format="GLB", use_selection=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "blender", "hand.blend"))
result = {"ok": True}
