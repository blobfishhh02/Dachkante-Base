"""Spieler-Skins -> models/characters/<name>.glb, geriggt und mit den Animationen der NPCs.

Jede Figur ist die NPC-Grundfigur plus Zubehoer und Haenden mit einzelnen Fingern. Am Ende wird
daraus ein einziges Netz an einem Skelett: Hips, Torso, Head, Arm/Forearm/Hand, die Finger
(Thumb, Index, Middle, Ring, Pinky, je zwei Glieder) und Leg/Shin, jeweils mit L oder R.
Aufruf ohne Fenster: blender -b --python blender/characters.py
"""
import math
import os
import sys

import bpy
from mathutils import Euler, Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(sys._getframe().f_code.co_filename)))
npc = {"__name__": "bibliothek"}
_path = os.path.join(ROOT, "blender", "npc.py")
exec(compile(open(_path, encoding="utf-8").read(), _path, "exec"), npc)
lib, Builder, loft = npc["lib"], npc["Builder"], npc["loft"]
import hands

lib.PALETTE.update({
    "suit_white": ((0.93, 0.94, 0.96), 0.55, 0.0, 0.0),
    "visor": ((0.98, 0.66, 0.16), 0.08, 0.9, 0.25),
    "orange": ((0.98, 0.50, 0.08), 0.6, 0.0, 0.0),
    "black": ((0.07, 0.07, 0.09), 0.75, 0.0, 0.0),
    "hood_black": ((0.11, 0.12, 0.14), 0.9, 0.0, 0.0),
    "glow_green": ((0.20, 1.0, 0.35), 0.4, 0.0, 2.2),
    "penguin_white": ((0.95, 0.95, 0.93), 0.8, 0.0, 0.0),
    "robot": ((0.62, 0.66, 0.72), 0.3, 0.9, 0.0),
    "robot_dark": ((0.28, 0.31, 0.36), 0.35, 0.9, 0.0),
    "ninja": ((0.10, 0.11, 0.17), 0.9, 0.0, 0.0),
    "ninja_red": ((0.85, 0.10, 0.12), 0.7, 0.0, 0.0),
    "glove_blue": ((0.22, 0.48, 0.92), 0.5, 0.0, 0.0),
    "leather": ((0.34, 0.22, 0.14), 0.7, 0.0, 0.0),
})


def add(parts, parent, name, make):
    """Zubehoer bauen und an ein Gelenk haengen (Koordinaten wie bei der Figur)."""
    b = Builder(f"{name}_{parent}")
    make(b)
    b.build(parent=parts[parent], origin=tuple(parts[parent].matrix_world.translation))


def hood(b, material, tip=False):
    """Kapuze: oben und hinten geschlossen, vorne offen."""
    loft(b, [(1.79, 0, -0.01, 0.30, 0.30), (1.86, 0, -0.015, 0.28, 0.28), (1.91, 0, -0.03, 0.15, 0.17)], material)
    loft(b, [(1.50, 0, -0.11, 0.27, 0.09), (1.66, 0, -0.11, 0.30, 0.10), (1.80, 0, -0.10, 0.30, 0.12)], material)
    for x in (-0.14, 0.14):
        b.box((x, 0.0, 1.69), (0.03, 0.22, 0.24), material)
    b.box((0, 0.115, 1.815), (0.29, 0.05, 0.04), material)
    if tip:
        b.poly([Vector((-0.07, 0.13, 1.83)), Vector((0.07, 0.13, 1.83)), Vector((0, 0.2, 1.785)), Vector((0, 0.1, 1.87))],
               [(0, 2, 1), (0, 1, 3), (1, 2, 3), (2, 0, 3)], material)


def coat_tails(b, material, low=0.55):
    """Lange Jacke: hinten und an den Seiten, vorne offen, damit die Beine laufen koennen."""
    loft(b, [(low, 0, -0.125, 0.36, 0.035), (1.02, 0, -0.105, 0.33, 0.035)], material)
    for x in (-1, 1):
        loft(b, [(low + 0.05, x * 0.2, -0.04, 0.035, 0.17), (1.02, x * 0.165, -0.02, 0.035, 0.18)], material)


def astronaut(parts):
    def helmet(b):
        loft(b, [(1.50, 0, -0.01, 0.24, 0.24), (1.56, 0, -0.01, 0.36, 0.34), (1.74, 0, -0.01, 0.39, 0.37),
                 (1.88, 0, -0.01, 0.33, 0.31), (1.95, 0, -0.01, 0.17, 0.17)], "suit_white")
        loft(b, [(1.585, 0, 0.14, 0.23, 0.08), (1.68, 0, 0.155, 0.31, 0.09), (1.79, 0, 0.14, 0.27, 0.09),
                 (1.83, 0, 0.12, 0.18, 0.07)], "visor")
        loft(b, [(1.485, 0, -0.01, 0.27, 0.27), (1.525, 0, -0.01, 0.27, 0.27)], "orange")

    def pack(b):
        b.box((0, -0.2, 1.27), (0.34, 0.17, 0.42), "suit_white")
        for x in (-0.09, 0.09):
            b.cyl((x, -0.3, 1.27), 0.06, 0.36, "robot", seg=10)
        b.box((0, 0.128, 1.27), (0.17, 0.035, 0.12), "robot_dark")
        for i, m in enumerate(("ninja_red", "glow_green", "orange")):
            b.box((-0.045 + i * 0.045, 0.15, 1.29), (0.022, 0.012, 0.022), m)

    add(parts, "Head", "helm", helmet)
    add(parts, "Torso", "tornister", pack)
    for side, x in (("L", -1), ("R", 1)):
        add(parts, "Arm" + side, "streifen", lambda b, x=x: loft(
            b, [(1.27, x * 0.272, 0, 0.125, 0.135), (1.32, x * 0.268, 0, 0.128, 0.138)], "orange"))


def hacker(parts):
    def head(b):
        hood(b, "hood_black")
        b.box((0, 0.128, 1.705), (0.19, 0.012, 0.05), "black")            # Brille
        for x in (-0.048, 0.048):
            b.box((x, 0.137, 1.705), (0.055, 0.006, 0.016), "glow_green")
        b.box((0, 0.11, 1.615), (0.2, 0.05, 0.085), "black")              # Maske
        for x in (-0.03, 0.0, 0.03):
            b.box((x, 0.137, 1.615), (0.012, 0.004, 0.04), "glow_green")

    def torso(b):
        for z, w in ((1.33, 0.11), (1.29, 0.07), (1.25, 0.13)):
            b.box((-0.06 + w / 2 - 0.03, 0.127, z), (w, 0.008, 0.016), "glow_green")
        b.box((0, -0.19, 1.24), (0.27, 0.07, 0.34), "black")              # Laptoptasche
        b.box((0, -0.228, 1.31), (0.09, 0.008, 0.03), "glow_green")

    add(parts, "Head", "kapuze", head)
    add(parts, "Torso", "zubehoer", torso)


def penguin(parts):
    def head(b):
        loft(b, [(1.47, 0, -0.01, 0.27, 0.26), (1.60, 0, 0, 0.34, 0.32), (1.76, 0, 0, 0.35, 0.33),
                 (1.88, 0, -0.01, 0.27, 0.26), (1.93, 0, -0.01, 0.13, 0.13)], "black")
        loft(b, [(1.57, 0, 0.14, 0.18, 0.07), (1.68, 0, 0.152, 0.27, 0.08), (1.80, 0, 0.142, 0.22, 0.07)], "penguin_white")
        for x in (-0.06, 0.06):
            b.box((x, 0.198, 1.73), (0.038, 0.012, 0.048), "black")
            b.box((x + 0.008, 0.207, 1.743), (0.012, 0.004, 0.012), "penguin_white")
        loft(b, [(1.615, 0, 0.21, 0.07, 0.06), (1.65, 0, 0.23, 0.12, 0.13), (1.682, 0, 0.21, 0.06, 0.07)], "orange")

    def belly(b):
        loft(b, [(0.99, 0, 0, 0.40, 0.31), (1.18, 0, 0.005, 0.47, 0.36), (1.38, 0, 0, 0.47, 0.32),
                 (1.50, 0, 0, 0.30, 0.22)], "black")
        loft(b, [(1.02, 0, 0.135, 0.22, 0.08), (1.18, 0, 0.155, 0.32, 0.09), (1.34, 0, 0.14, 0.27, 0.08),
                 (1.43, 0, 0.12, 0.14, 0.05)], "penguin_white")

    def bottom(b):
        loft(b, [(0.76, 0, 0, 0.30, 0.24), (0.88, 0, 0, 0.42, 0.32), (1.02, 0, 0, 0.40, 0.31)], "black")
        loft(b, [(0.82, 0, 0.13, 0.15, 0.06), (1.0, 0, 0.135, 0.22, 0.08)], "penguin_white")
        b.box((0, -0.18, 0.86), (0.11, 0.1, 0.05), "black")               # Schwanz

    add(parts, "Head", "kopf", head)
    add(parts, "Torso", "bauch", belly)
    add(parts, "Hips", "po", bottom)
    for side, x in (("L", -1), ("R", 1)):
        add(parts, "Forearm" + side, "flosse", lambda b, x=x: loft(
            b, [(0.90, x * 0.31, 0.0, 0.085, 0.10), (0.98, x * 0.31, 0, 0.085, 0.15), (1.16, x * 0.285, 0, 0.11, 0.13)], "black"))
        add(parts, "Shin" + side, "fuss", lambda b, x=x: b.box((x * 0.1, 0.13, 0.03), (0.19, 0.2, 0.05), "orange"))


def robot(parts):
    def head(b):
        b.box((0, 0.005, 1.71), (0.31, 0.29, 0.27), "robot")
        b.box((0, 0.152, 1.73), (0.24, 0.012, 0.07), "black")
        for x in (-0.055, 0.055):
            b.box((x, 0.16, 1.73), (0.05, 0.008, 0.032), "neon_cyan")
        for i in range(5):
            b.box((-0.05 + i * 0.025, 0.152, 1.635), (0.012, 0.01, 0.035), "robot_dark")
        for x in (-0.168, 0.168):
            b.cyl((x, 0, 1.72), 0.045, 0.035, "robot_dark", seg=10, axis="X")
        b.cyl((0.08, -0.02, 1.9), 0.009, 0.11, "robot_dark", seg=6)
        b.box((0.08, -0.02, 1.965), (0.035, 0.035, 0.035), "neon_pink")

    def chest(b):
        b.box((0, 0.118, 1.3), (0.22, 0.04, 0.17), "robot_dark")
        b.cyl((0, 0.142, 1.31), 0.04, 0.012, "neon_cyan", seg=12, axis="Y")
        for x in (-0.07, 0.07):
            b.box((x, 0.142, 1.245), (0.035, 0.012, 0.02), "orange")
        for z in (1.08, 1.12):
            loft(b, [(z, 0, 0, 0.335, 0.22), (z + 0.022, 0, 0, 0.335, 0.22)], "robot_dark")

    add(parts, "Head", "kopf", head)
    add(parts, "Torso", "brust", chest)
    for side, x in (("L", -1), ("R", 1)):
        for part, z, px in (("Arm", 1.42, 0.27), ("Forearm", 1.15, 0.285), ("Leg", 0.9, 0.09), ("Shin", 0.5, 0.098)):
            add(parts, part + side, "gelenk", lambda b, x=x, z=z, px=px: b.cyl(
                (x * px, 0, z), 0.072, 0.15, "robot_dark", seg=10, axis="X"))


def ninja(parts):
    def head(b):
        loft(b, [(1.54, 0, 0.012, 0.19, 0.22), (1.60, 0, 0.01, 0.245, 0.27), (1.665, 0, 0.005, 0.265, 0.28)], "ninja")
        loft(b, [(1.752, 0, 0, 0.27, 0.285), (1.83, 0, 0, 0.25, 0.26), (1.875, 0, -0.005, 0.16, 0.16)], "ninja")
        loft(b, [(1.665, 0, -0.07, 0.27, 0.14), (1.752, 0, -0.07, 0.27, 0.14)], "ninja")
        loft(b, [(1.762, 0, 0, 0.285, 0.30), (1.80, 0, 0, 0.275, 0.29)], "ninja_red")
        for x in (-0.03, 0.035):
            b.beam((x, -0.155, 1.78), (x * 2.6, -0.26, 1.56), 0.035, "ninja_red")

    def back(b):
        b.beam((-0.2, -0.16, 0.98), (0.17, -0.16, 1.52), 0.045, "black")   # Katana
        b.beam((0.17, -0.16, 1.52), (0.27, -0.16, 1.66), 0.032, "ninja_red")
        b.box((0.175, -0.16, 1.525), (0.07, 0.07, 0.022), "robot")
        b.beam((-0.16, 0.115, 1.45), (0.14, 0.115, 1.1), 0.035, "ninja_red")

    def hips(b):
        loft(b, [(0.99, 0, 0, 0.345, 0.23), (1.06, 0, 0, 0.335, 0.225)], "ninja_red")
        b.beam((0.06, 0.12, 1.02), (0.1, 0.13, 0.82), 0.05, "ninja_red")

    add(parts, "Head", "maske", head)
    add(parts, "Torso", "katana", back)
    add(parts, "Hips", "gurt", hips)
    for side, x in (("L", -1), ("R", 1)):
        add(parts, "Shin" + side, "wickel", lambda b, x=x: [loft(
            b, [(z, x * 0.098, 0, 0.14, 0.15), (z + 0.03, x * 0.098, 0, 0.14, 0.15)], "robot_dark")
            for z in (0.17, 0.23, 0.29)])


def scientist(parts):
    def head(b):
        for x in (-0.056, 0.056):                                          # Schutzbrille
            b.box((x, 0.136, 1.705), (0.085, 0.012, 0.062), "robot_dark")
            b.box((x, 0.145, 1.705), (0.062, 0.008, 0.042), "neon_cyan")
        b.box((0, 0.136, 1.705), (0.03, 0.012, 0.014), "robot_dark")
        for x, z in ((-0.13, 1.83), (-0.05, 1.89), (0.05, 1.875), (0.13, 1.84), (-0.15, 1.75), (0.15, 1.76)):
            b.box((x, -0.02, z), (0.085, 0.11, 0.075), "hair_grey")

    def torso(b):
        b.box((0, 0.118, 1.29), (0.085, 0.016, 0.36), "plaster_teal")      # Hemd
        for x in (-0.06, 0.06):
            b.beam((x, 0.13, 1.47), (x * 0.5, 0.132, 1.22), 0.035, "suit_white")
        b.box((-0.11, 0.128, 1.32), (0.085, 0.014, 0.085), "penguin_white")
        for x, m in ((-0.125, "ninja_red"), (-0.095, "glove_blue")):
            b.box((x, 0.138, 1.37), (0.012, 0.012, 0.06), m)

    add(parts, "Head", "brille", head)
    add(parts, "Torso", "kittel", torso)
    add(parts, "Hips", "schoss", lambda b: coat_tails(b, "suit_white", 0.56))
    for side, x in (("L", -1), ("R", 1)):
        add(parts, "Forearm" + side, "handschuh", lambda b, x=x: loft(
            b, [(0.90, x * 0.306, 0.005, 0.082, 0.092), (0.945, x * 0.304, 0.005, 0.082, 0.092)], "glove_blue"))


def look(**values):
    return {"top": "plain", "hair_style": "buzz", "rigged": True, **values}


# Name: (Grundfigur, Zubehoer)
CHARACTERS = {
    "astronaut": (look(skin="robot_dark", shirt="suit_white", trim="orange", trousers="suit_white",
                       shoes="robot_dark", sole="suit_white"), astronaut),
    "hacker": (look(skin="skin_tan", hair="hair_black", top="hoodie", shirt="hood_black", trim="glow_green",
                    trousers="stone_dark", shoes="black", sole="glow_green"), hacker),
    "pinguin": (look(skin="black", hair="black", shirt="black", trim="penguin_white", trousers="black",
                     shoes="orange", sole="orange"), penguin),
    "roboter": (look(skin="robot_dark", hair="robot_dark", hair_style="bald", shirt="robot", trim="robot_dark",
                     trousers="robot", shoes="robot_dark", sole="black"), robot),
    "ninja": (look(skin="skin", hair="hair_black", shirt="ninja", trim="ninja_red", trousers="ninja",
                   shoes="black", sole="black"), ninja),
    "wissenschaftler": (look(skin="skin_light", hand="glove_blue", hair="hair_grey", hair_style="bald", shirt="suit_white",
                             trim="suit_white", trousers="stone_dark", shoes="leather", sole="black"), scientist),
}


WRIST = (0.306, 0.005, 0.905)


def add_hands(parts, material):
    """Haende in Ruhe: Finger nach unten, Handflaeche zum Koerper, Daumen nach vorne."""
    for side, s in (("L", -1), ("R", 1)):
        frame = Matrix(((0, 0, s), (-s, 0, 0), (0, -1, 0)))      # Spalten: quer, Fingerrichtung, Handruecken
        for piece in hands.pieces(frame, (s * WRIST[0], WRIST[1], WRIST[2]), side, hands.FLAT, hands.THUMB_FLAT):
            b = Builder(piece.name + side)
            b.box(piece.center, piece.size, material, piece.rot)
            parent = parts[(piece.parent or "Forearm") + side]
            parts[piece.name + side] = b.build(parent=parent, origin=piece.base)


def build(name):
    variant, decorate = CHARACTERS[name]
    parts = npc["build"](variant)
    add_hands(parts, variant.get("hand", variant["skin"]))
    bpy.context.view_layer.update()
    decorate(parts)
    bpy.context.view_layer.update()
    return parts


# Wohin ein Knochen ohne Nachfolger zeigt.
TIPS = {"Head": (0, 0, 0.32), "Hips": (0, 0, 0.1), "Torso": (0, 0, 0.45)}
CHAIN = {"Arm": "Forearm", "Forearm": "Hand", "Leg": "Shin"}


def rig(name, parts):
    """Aus den einzelnen Teilen wird ein Netz an einem Skelett. Jedes Teil haengt fest an seinem Knochen."""
    heads = {part: obj.matrix_world.translation.copy() for part, obj in parts.items()}
    parents = {part: next((p for p, o in parts.items() if o == obj.parent), None) for part, obj in parts.items()}
    armature = bpy.data.objects.new(name, bpy.data.armatures.new(name))
    bpy.context.scene.collection.objects.link(armature)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    for part, head in heads.items():
        bone = armature.data.edit_bones.new(part)
        bone.head = head
        base, side = part[:-1], part[-1]
        if part in TIPS:
            tip = head + Vector(TIPS[part])
        elif base in CHAIN:
            tip = heads[CHAIN[base] + side]
        elif base == "Shin":
            tip = head - Vector((0, 0, 0.45))
        elif base == "Hand":
            tip = heads["Middle1" + side]
        elif base.endswith("1"):
            tip = heads[base[:-1] + "2" + side]
        else:                                    # letztes Fingerglied: gerade weiter
            before = heads[base[:-1] + "1" + side]
            tip = head + (head - before).normalized() * 0.04
        bone.tail = tip
    for part, parent in parents.items():
        if parent:
            armature.data.edit_bones[part].parent = armature.data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")

    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.get("fertig")]
    for obj in meshes:
        owner = obj
        while owner not in parts.values():       # Zubehoer gehoert zum Knochen seines Gelenks
            owner = owner.parent
        part = next(p for p, o in parts.items() if o == owner)
        obj.vertex_groups.new(name=part).add(range(len(obj.data.vertices)), 1.0, "REPLACE")
    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        obj.select_set(True)
    body = parts["Hips"]
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    body.name = body.data.name = name + "_Koerper"
    body["fertig"] = True
    body.parent = armature
    body.modifiers.new("Skelett", "ARMATURE").object = armature
    return armature


def animate(armature):
    """Die Bewegungen der NPCs als Aktionen des Skeletts, je eine NLA-Spur."""
    bones = armature.pose.bones
    rest = {b.name: b.bone.matrix_local.to_3x3() for b in bones}
    for b in bones:
        b.rotation_mode = "QUATERNION"
    armature.animation_data_create()
    for name, length in npc["ANIMATIONS"].items():
        action = bpy.data.actions.new(f"{armature.name}_{name}")
        armature.animation_data.action = action
        step = 1 if length <= 45 else 3
        last = {}
        for frame in range(0, length + 1, step):
            rotations, up = npc["pose"](name, frame / length)
            for b in bones:
                base = b.name[:-1]
                if base[:-1] in hands.FINGERS:   # locker gekruemmt
                    side = -1 if b.name.endswith("L") else 1
                    turn = Matrix.Rotation(side * (0.3 if base.endswith("1") else 0.45), 3, "Y")
                else:
                    turn = Euler(rotations.get(b.name, (0, 0, 0))).to_matrix()
                q = (rest[b.name].inverted() @ turn @ rest[b.name]).to_quaternion()
                if b.name in last and q.dot(last[b.name]) < 0:
                    q.negate()
                last[b.name] = b.rotation_quaternion = q
                b.keyframe_insert("rotation_quaternion", frame=frame + 1)
            bones["Hips"].location = rest["Hips"].inverted() @ Vector((0, 0, up))
            bones["Hips"].keyframe_insert("location", frame=frame + 1)
        armature.animation_data.action = None
        track = armature.animation_data.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, 1, action)
        if action.slots and not strip.action_slot:
            strip.action_slot = action.slots[0]
        track.mute = True
    for b in bones:
        b.matrix_basis = Matrix()


def reset():
    npc["reset"]()
    for armature in list(bpy.data.armatures):
        bpy.data.armatures.remove(armature)


def main():
    out = os.path.join(ROOT, "models", "characters")
    os.makedirs(out, exist_ok=True)
    bpy.context.scene.render.fps = 30
    for name in CHARACTERS:
        reset()
        animate(rig(name, build(name)))
        for track in bpy.data.objects[name].animation_data.nla_tracks:
            track.mute = False
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), export_format="GLB",
                                  use_selection=True, export_animation_mode="NLA_TRACKS")

    # Alle nebeneinander zum Ansehen und Animieren.
    reset()
    for i, name in enumerate(CHARACTERS):
        armature = rig(name, build(name))
        animate(armature)
        armature.location = ((i - (len(CHARACTERS) - 1) / 2) * 0.9, 0, 0)
        armature.rotation_euler.z = math.radians(165)
        armature.show_in_front = True
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "blender", "characters.blend"))
    return {"characters": list(CHARACTERS)}


if __name__ != "bibliothek":
    result = main()
