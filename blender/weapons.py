"""Pistole, Scharfschuetzengewehr und Messer mit Haenden -> models/weapons/*.glb.

Griff im Ursprung, Muendung nach +Y (in Godot vorwaerts). Objekt "Waffe" und Objekt "Arm".
Die Materialien "w_main" und "w_accent" werden im Spiel durch den gewaehlten Skin ersetzt.
"""
import importlib
import os
import sys

import bpy
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(sys._getframe().f_code.co_filename)))
sys.path.insert(0, os.path.join(ROOT, "blender"))
import lib
importlib.reload(lib)
from lib import Builder

lib.PALETTE.update({
    "w_main": ((0.62, 0.64, 0.68), 0.35, 0.8, 0.0),
    "w_accent": ((0.20, 0.21, 0.24), 0.5, 0.5, 0.0),
    "blade_edge": ((0.86, 0.88, 0.92), 0.15, 0.9, 0.0),
    "arm_sleeve": ((0.80, 0.13, 0.11), 0.6, 0.0, 0.0),
    "arm_cuff": ((0.92, 0.92, 0.90), 0.6, 0.0, 0.0),
    "arm_trim": ((0.80, 0.13, 0.11), 0.6, 0.0, 0.0),
    "arm_glove": ((0.15, 0.16, 0.18), 0.5, 0.2, 0.0),
})


def prism(b, profile, width, material):
    """Seitenprofil [(y, z), ...] in der Breite (x) ausgezogen."""
    n = len(profile)
    verts = [Vector((x, y, z)) for x in (-width / 2, width / 2) for y, z in profile]
    faces = [tuple(reversed(range(n))), tuple(range(n, 2 * n))]
    faces += [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]
    # Alle Flaechen muessen nach aussen zeigen, sonst sieht man im Spiel hindurch.
    area = sum(profile[i][0] * profile[(i + 1) % n][1] - profile[(i + 1) % n][0] * profile[i][1] for i in range(n))
    if area < 0:
        faces = [tuple(reversed(f)) for f in faces]
    b.poly(verts, faces, material)


def hand(b, grip, elbow):
    """Handschuh um den Griff, Unterarm mit Aermel bis zum Ellbogen."""
    grip, elbow = Vector(grip), Vector(elbow)
    elbow = grip + (elbow - grip) * 1.7          # lang genug, damit man beim Ansehen kein Ende sieht
    d = (grip - elbow).normalized()
    rot = d.to_track_quat("Y", "Z").to_matrix()
    wrist = grip - d * 0.075
    b.box(grip - d * 0.015, (0.07, 0.1, 0.075), "arm_glove", rot)
    # Breiter als der Aermel (0.082): deckungsgleiche Flaechen flimmern im Spiel.
    b.box(wrist - d * 0.02, (0.088, 0.05, 0.088), "arm_cuff", rot)
    b.beam(elbow, wrist - d * 0.03, 0.082, "arm_sleeve")
    bands(b, elbow, wrist)
    for i in range(3):                                                     # Finger vorne um den Griff
        b.box(grip + Vector((0, 0.035, 0.022 - i * 0.026)), (0.085, 0.03, 0.022), "arm_glove")
    b.box(grip + Vector((-0.045, 0.005, 0.03)), (0.025, 0.075, 0.028), "arm_glove")


def bands(b, elbow, wrist):
    """Zwei Streifen um den Aermel."""
    for t in (0.66, 0.8):
        p = elbow.lerp(wrist, t)
        d = (wrist - elbow).normalized()
        b.beam(p, p + d * 0.022, 0.087, "arm_trim")


def deagle():
    w = Builder("Waffe")
    prism(w, [(-0.065, 0.005), (0.2, 0.005), (0.21, 0.034), (-0.065, 0.034)], 0.038, "w_accent")   # Rahmen
    prism(w, [(-0.072, -0.095), (-0.012, -0.095), (0.022, 0.006), (-0.045, 0.006)], 0.036, "w_accent")  # Griff
    for x in (-0.02, 0.02):
        w.box((x, -0.028, -0.045), (0.004, 0.038, 0.07), "tire")           # Griffschale
    w.beam((0, 0.065, 0.005), (0, 0.06, -0.035), 0.009, "trim_dark")       # Abzugsbuegel
    w.beam((0, 0.06, -0.035), (0, 0.008, -0.035), 0.009, "trim_dark")
    w.beam((0, 0.03, 0.004), (0, 0.022, -0.022), 0.008, "metal")           # Abzug
    w.build()
    s = Builder("Schlitten")
    prism(s, [(-0.07, 0.035), (0.235, 0.035), (0.245, 0.05), (0.245, 0.092), (0.225, 0.105), (-0.07, 0.105)], 0.042, "w_main")
    s.box((0, 0.22, 0.111), (0.008, 0.016, 0.012), "trim_dark")            # Korn
    for x in (-0.012, 0.012):
        s.box((x, -0.055, 0.112), (0.009, 0.014, 0.014), "trim_dark")      # Kimme
    s.cyl((0, 0.247, 0.072), 0.013, 0.006, "tire", seg=8, axis="Y")        # Muendung
    for i in range(5):
        for x in (-0.022, 0.022):
            s.box((x, -0.05 + i * 0.012, 0.072), (0.002, 0.005, 0.05), "trim_dark")
    s.build()
    m = Builder("Magazin")
    prism(m, [(-0.062, -0.094), (-0.022, -0.094), (0.004, 0.0), (-0.036, 0.0)], 0.026, "metal")
    m.box((0, -0.043, -0.1), (0.04, 0.066, 0.012), "trim_dark")            # Magazinboden
    m.build()
    a = Builder("Arm")
    hand(a, (0, -0.035, -0.045), (0.16, -0.42, -0.26))
    a.build()
    left = Builder("Linke")
    hand(left, (0, -0.05, -0.135), (-0.3, -0.3, -0.4))
    left.build()


def sniper():
    w = Builder("Waffe")
    prism(w, [(-0.09, 0.0), (0.24, 0.0), (0.24, 0.085), (-0.09, 0.085)], 0.052, "w_main")          # Gehaeuse
    prism(w, [(0.24, 0.005), (0.52, 0.02), (0.52, 0.06), (0.24, 0.075)], 0.058, "w_main")          # Vorderschaft
    prism(w, [(-0.42, -0.075), (-0.33, -0.075), (-0.2, -0.015), (-0.09, 0.0), (-0.09, 0.075),
              (-0.42, 0.075)], 0.046, "w_main")                            # Schaft
    w.box((0, -0.43, 0.0), (0.052, 0.025, 0.16), "tire")                   # Schaftkappe
    w.box((0, -0.27, 0.088), (0.04, 0.17, 0.028), "w_accent")              # Wangenauflage
    prism(w, [(-0.055, -0.105), (-0.01, -0.105), (0.02, 0.002), (-0.04, 0.002)], 0.034, "w_accent")  # Griff
    w.cyl((0, 0.7, 0.048), 0.015, 0.4, "trim_dark", seg=10, axis="Y")      # Lauf
    w.cyl((0, 0.92, 0.048), 0.026, 0.08, "w_accent", seg=8, axis="Y")      # Muendungsbremse
    w.cyl((0, 0.962, 0.048), 0.012, 0.006, "tire", seg=8, axis="Y")
    w.cyl((0, 0.06, 0.15), 0.028, 0.26, "w_accent", seg=12, axis="Y")      # Zielfernrohr
    w.cyl((0, 0.21, 0.15), 0.042, 0.07, "w_accent", seg=12, axis="Y")
    w.cyl((0, -0.09, 0.15), 0.036, 0.06, "w_accent", seg=12, axis="Y")
    w.cyl((0, 0.247, 0.15), 0.034, 0.006, "neon_cyan", seg=12, axis="Y")
    w.cyl((0, 0.06, 0.188), 0.012, 0.022, "trim_dark", seg=8)
    for y in (-0.02, 0.14):
        w.box((0, y, 0.105), (0.02, 0.022, 0.045), "trim_dark")
    w.beam((0, 0.075, 0.002), (0, 0.065, -0.035), 0.008, "trim_dark")
    w.beam((0, 0.065, -0.035), (0, 0.0, -0.035), 0.008, "trim_dark")
    for y in (0.33, 0.39, 0.45):
        for x in (-0.03, 0.03):
            w.box((x, y, 0.042), (0.002, 0.032, 0.012), "tire")
    w.build()
    k = Builder("Kammer")
    # Verschlussstange: steckt im Gehaeuse und bleibt beim Zurueckziehen darin stecken. Der Stengel
    # beginnt in ihrer Mitte, so haengt er nie in der Luft.
    k.cyl((0, 0.005, 0.066), 0.016, 0.18, "metal", seg=10, axis="Y")
    k.cyl((0, -0.087, 0.066), 0.012, 0.008, "trim_dark", seg=10, axis="Y")
    k.beam((0.0, -0.03, 0.066), (0.082, -0.048, 0.04), 0.013, "metal")     # Kammerstengel
    k.box((0.088, -0.05, 0.037), (0.027, 0.027, 0.027), "metal")
    k.build(origin=(0, 0, 0.066))            # Drehachse = Mitte der Stange
    m = Builder("Magazin")
    m.box((0, 0.12, -0.045), (0.038, 0.09, 0.095), "w_accent")
    m.box((0, 0.12, -0.096), (0.044, 0.098, 0.012), "trim_dark")
    m.build()
    a = Builder("Arm")
    hand(a, (0, -0.03, -0.05), (0.17, -0.4, -0.28))
    a.build()
    left = Builder("Linke")
    hand(left, (0, 0.37, -0.005), (-0.3, 0.02, -0.33))
    left.build()


def knife():
    w = Builder("Waffe")
    prism(w, [(0.055, -0.022), (0.25, -0.029), (0.33, -0.006), (0.375, 0.036), (0.285, 0.029),
              (0.055, 0.028)], 0.011, "w_main")                            # Klinge
    prism(w, [(0.055, -0.023), (0.25, -0.03), (0.33, -0.007), (0.375, 0.035), (0.32, 0.003),
              (0.245, -0.016), (0.055, -0.01)], 0.013, "blade_edge")       # Schliff
    w.box((0, 0.052, 0.002), (0.03, 0.014, 0.078), "metal")                # Parierstange
    prism(w, [(-0.07, -0.028), (0.046, -0.022), (0.046, 0.026), (-0.07, 0.02)], 0.028, "w_accent")   # Griff
    for y in (-0.045, -0.01, 0.025):
        w.box((0, y, 0.0), (0.032, 0.009, 0.052), "trim_dark")
    w.cyl((0, -0.084, -0.004), 0.027, 0.012, "metal", seg=10, axis="X")    # Ring
    for i in range(4):
        w.box((0, 0.08 + i * 0.016, 0.031), (0.012, 0.007, 0.007), "trim_dark")
    w.build()
    # Ruhehaltung im Spiel (KNIFE_IDLE in weapons.gd): Klinge nach links, leicht hoch und vor,
    # Saegeruecken unten, Unterarm nach rechts unten.
    forward = Vector((-0.94, 0.24, 0.24)).normalized()
    spine = Vector((-0.23, 0.0, -0.97))
    spine = (spine - forward * spine.dot(forward)).normalized()
    turn = Matrix((forward.cross(spine), forward, spine)).transposed()
    elbow = turn.inverted() @ (Vector((0.35, -0.65, -0.65)).normalized() * 0.75)
    hand_part, a = Builder("Faust"), Builder("Arm")       # die Faust kippt im Spiel mit der Klinge
    fist(hand_part, a, elbow)
    hand_part.build()
    a.build()
    left = Builder("Linke")
    open_hand(left)
    left.build()


def open_hand(b):
    """Lockere linke Hand (Ursprung in der Handflaeche), Finger nach vorne rechts."""
    ahead = Vector((0.72, 0.68, 0.12)).normalized()
    rot = ahead.to_track_quat("Y", "Z").to_matrix()

    def box(center, size, material, bend=0.0):
        b.box(rot @ Vector(center), size, material, rot @ Matrix.Rotation(bend, 3, "X"))

    box((0, 0, 0), (0.082, 0.08, 0.032), "arm_glove")                      # Handflaeche
    for i in range(4):
        x = -0.03 + i * 0.021
        box((x, 0.055, -0.004), (0.018, 0.042, 0.024), "arm_glove", -0.25)
        box((x, 0.086, -0.022), (0.017, 0.034, 0.021), "arm_glove", -0.75)
        box((x, 0.036, 0.017), (0.012, 0.016, 0.008), "arm_cuff")          # Knoechel
    b.beam(rot @ Vector((0.035, -0.015, -0.004)), rot @ Vector((0.07, 0.04, -0.022)), 0.022, "arm_glove")   # Daumen
    wrist = rot @ Vector((0, -0.055, 0))
    elbow = wrist + Vector((-0.55, -0.6, -0.42)).normalized() * 0.6
    d = (elbow - wrist).normalized()
    b.beam(rot @ Vector((0, -0.03, 0)), wrist, 0.058, "arm_glove")
    b.beam(wrist, wrist + d * 0.05, 0.078, "arm_cuff")
    b.beam(wrist + d * 0.04, elbow, 0.082, "arm_sleeve")
    bands(b, elbow, wrist)


def fist(f, a, elbow):
    """Geschlossene Faust um den Messergriff, der Handruecken (+X) zeigt zur Kamera."""
    f.box((0, -0.018, 0.0), (0.054, 0.084, 0.064), "arm_glove")            # Handflaeche um den Griff
    for i in range(4):
        y = 0.014 - i * 0.022
        f.box((0, y, -0.037), (0.062, 0.019, 0.02), "arm_glove")           # Finger um die Schneide
        f.box((0.033, y, -0.022), (0.014, 0.019, 0.034), "arm_glove")      # Knoechel
        f.box((0.041, y, 0.004), (0.005, 0.007, 0.038), "arm_cuff")        # Naehte auf dem Handruecken
    f.box((0.031, -0.018, 0.004), (0.01, 0.086, 0.05), "arm_glove")
    f.box((0.036, -0.02, 0.029), (0.008, 0.07, 0.007), "arm_trim")
    f.box((-0.012, 0.012, 0.038), (0.028, 0.054, 0.02), "arm_glove")       # Daumen
    d = elbow.normalized()
    # Der Aermel faengt erst hinter der ganzen Faust an, auch wenn sie im Spiel gekippt ist
    # (KNIFE_TILT in weapons.gd), sonst stecken Hand und Buendchen ineinander.
    reach = max((Matrix.Rotation(roll, 3, "Y") @ v).dot(d) for v in f.verts for roll in (0.0, 0.325, 0.65))
    wrist = d * (reach + 0.008)
    a.beam((0.004, -0.022, 0), wrist, 0.05, "arm_glove")
    a.beam(wrist, wrist + d * 0.05, 0.078, "arm_cuff")
    a.beam(wrist + d * 0.04, elbow, 0.082, "arm_sleeve")
    bands(a, elbow, wrist)


def main():
    out = os.path.join(ROOT, "models", "weapons")
    os.makedirs(out, exist_ok=True)
    for name, make in (("pistole", deagle), ("sniper", sniper), ("messer", knife)):
        lib.reset_scene()
        make()
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), export_format="GLB",
                                  use_selection=True)
    lib.reset_scene()
    for i, make in enumerate((deagle, sniper, knife)):
        make()
        for obj in bpy.context.scene.collection.objects:
            if "_" not in obj.name:
                obj.location.z -= i * 0.45
                obj.name = f"{make.__name__}_{obj.name}"
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "blender", "weapons.blend"))
    return {"objects": len(bpy.data.objects)}


result = main()
