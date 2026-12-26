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
import hands
import lib
importlib.reload(lib)
importlib.reload(hands)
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


def draw_hand(b, frame, wrist, side="R", fingers=hands.GRIP, thumb=hands.THUMB_GRIP):
    """Handschuh mit einzelnen Fingern (siehe hands.py)."""
    for piece in hands.pieces(frame, wrist, side, fingers, thumb):
        b.box(piece.center, piece.size, "arm_glove", piece.rot)
    for i in range(4):                                                     # Naehte auf dem Handruecken
        b.box(wrist + frame @ Vector((-0.0315 + i * 0.021, 0.066, 0.016)), (0.008, 0.03, 0.004), "arm_cuff", frame)


def forearm(b, frame, wrist, elbow):
    """Buendchen und Aermel vom Handgelenk bis zum Ellbogen."""
    elbow = Vector(elbow)
    d = (elbow - wrist).normalized()
    b.beam(wrist + frame @ Vector((0, 0.03, 0)), wrist + d * 0.02, 0.05, "arm_glove")
    b.beam(wrist + d * 0.005, wrist + d * 0.055, 0.088, "arm_cuff")
    b.beam(wrist + d * 0.045, elbow, 0.082, "arm_sleeve")
    bands(b, elbow, wrist)


def hand(b, center, up, ahead, half_width, half_depth, elbow, **pose):
    """Hand um einen Griff samt Arm. Der Ellbogen liegt weit genug weg, dass man kein Ende sieht."""
    frame, wrist = hands.grip(center, up, ahead, half_width, half_depth, pose.get("side", "R"))
    draw_hand(b, frame, wrist, **pose)
    forearm(b, frame, wrist, wrist + (Vector(elbow) - wrist) * 1.7)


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
    # Zeigefinger am Abzug, die anderen drei um den schraegen Griff, Daumen auf der linken Seite.
    hand(a, (0, -0.026, -0.043), (0, 0.32, 0.95), (0, 1, 0), 0.021, 0.031, (0.16, -0.42, -0.26),
         fingers=hands.TRIGGER)
    a.build()
    left = Builder("Linke")
    # Von unten an den Magazinboden.
    hand(left, (0, -0.043, -0.098), (0, 1, 0), (1, 0, 0), 0.01, 0.022, (-0.3, -0.3, -0.4),
         side="L", fingers=((70, 25),) * 4, thumb=((0.25, 0.3, -0.9), (0.1, 0.35, -0.9)))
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
    hand(a, (0, -0.022, -0.046), (0, 0.28, 0.96), (0, 1, 0), 0.018, 0.027, (0.17, -0.4, -0.28),
         fingers=hands.TRIGGER)
    a.build()
    left = Builder("Linke")
    # Der Vorderschaft liegt in der offenen Hand, die Finger greifen rechts hoch.
    hand(left, (0, 0.37, 0.04), (0, 1, 0), (1, 0, 0), 0.031, 0.03, (-0.3, 0.02, -0.33),
         side="L", fingers=((88, 12),) * 4, thumb=((0.1, -0.25, -0.95), (0.05, 0.2, -0.95)))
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
    frame = ahead.to_track_quat("Y", "Z").to_matrix()
    wrist = frame @ Vector((0, -0.045, 0))
    draw_hand(b, frame, wrist, "L", ((14, 26), (18, 32), (24, 38), (30, 42)), ((-0.75, 0.6, -0.25), (-0.4, 0.85, -0.3)))
    forearm(b, frame, wrist, wrist + Vector((-0.55, -0.6, -0.42)).normalized() * 0.6)


def fist(f, a, elbow):
    """Faust um den Messergriff, Daumenseite zur Klinge; der Handruecken (+X) zeigt zur Kamera."""
    frame, wrist = hands.grip((0, -0.014, 0), (0, 1, 0), (0, 0, -1), 0.016, 0.026)
    draw_hand(f, frame, wrist)
    # Die Faust kippt im Spiel um die Griffachse (KNIFE_TILT in weapons.gd), der Arm nicht. Er setzt
    # deshalb am Handgelenk der gekippten Ruhehaltung an.
    wrist = Matrix.Rotation(0.65, 3, "Y") @ wrist
    d = (elbow - wrist).normalized()
    a.beam(wrist - d * 0.012, wrist + d * 0.03, 0.056, "arm_glove")
    a.beam(wrist + d * 0.012, wrist + d * 0.062, 0.084, "arm_cuff")
    a.beam(wrist + d * 0.05, elbow, 0.078, "arm_sleeve")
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
