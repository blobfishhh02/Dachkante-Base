"""NPC-Figuren mit Varianten und Animationen.

Exportiert jede Figur nach models/npc/<name>.glb und speichert alle nebeneinander in blender/npc.blend.
Ursprung zwischen den Fuessen, Blick nach +Y (in Godot vorwaerts), Hoehe ca. 1,8 m.
"""
import importlib
import math
import os
import sys

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(sys._getframe().f_code.co_filename)))
sys.path.insert(0, os.path.join(ROOT, "blender"))
import lib
importlib.reload(lib)
from lib import Builder

# ---------------------------------------------------------------- Varianten
BASE = {
    "female": False, "skin": "skin", "hair": "brick_brown", "hair_style": "short",
    "top": "shirt", "shirt": "plaster_teal", "trim": "trim_white",
    "bottom": "trousers", "trousers": "plaster_blue", "shoes": "trim_dark", "sole": "paint_white",
    "beard": False, "glasses": False, "extra": None,
}
VARIANTS = {
    "mann_basis": {},
    "frau_jacke": {"female": True, "skin": "skin_light", "hair": "hair_blonde", "hair_style": "ponytail",
                   "top": "jacket", "shirt": "paint_red", "trim": "trim_white", "trousers": "trim_dark",
                   "shoes": "paint_white", "sole": "stone"},
    "frau_kleid": {"female": True, "skin": "skin_dark", "hair": "hair_black", "hair_style": "bun",
                   "top": "tshirt", "shirt": "paint_yellow", "bottom": "skirt", "trousers": "paint_yellow",
                   "trim": "trim_white", "shoes": "rust", "sole": "trim_dark", "extra": "bag"},
    "frau_sport": {"female": True, "skin": "skin_tan", "hair": "hair_red", "hair_style": "long",
                   "top": "tshirt", "shirt": "neon_cyan_matt", "bottom": "shorts", "trousers": "trim_dark",
                   "shoes": "paint_red", "sole": "paint_white", "extra": "cap"},
    "mann_hoodie": {"skin": "skin_brown", "hair": "hair_black", "hair_style": "buzz", "top": "hoodie",
                    "shirt": "paint_green", "trim": "paint_white", "trousers": "stone_dark",
                    "shoes": "paint_white", "sole": "stone", "beard": True, "extra": "backpack"},
    "mann_anzug": {"skin": "skin_tan", "hair": "hair_black", "top": "suit", "shirt": "trim_dark",
                   "trim": "trim_white", "trousers": "trim_dark", "shoes": "tire", "sole": "tire",
                   "glasses": True},
    "mann_bauarbeiter": {"skin": "skin_light", "hair": "hair_red", "hair_style": "buzz", "top": "vest",
                         "shirt": "plaster_blue", "trousers": "brick_brown", "shoes": "wood",
                         "sole": "trim_dark", "beard": True, "extra": "helmet"},
    "senior": {"skin": "skin_brown", "hair": "hair_grey", "hair_style": "bald", "top": "jacket",
               "shirt": "brick_sand", "trim": "plaster_cream", "trousers": "stone_dark",
               "shoes": "rust", "sole": "trim_dark", "glasses": True, "beard": True},
}

lib.PALETTE.update({
    "skin_light": ((0.95, 0.74, 0.62), 0.7, 0.0, 0.0),
    "skin_tan": ((0.72, 0.48, 0.32), 0.7, 0.0, 0.0),
    "skin_brown": ((0.52, 0.33, 0.21), 0.7, 0.0, 0.0),
    "skin_dark": ((0.34, 0.21, 0.15), 0.7, 0.0, 0.0),
    "hair_black": ((0.08, 0.07, 0.07), 0.85, 0.0, 0.0),
    "hair_blonde": ((0.88, 0.70, 0.32), 0.85, 0.0, 0.0),
    "hair_red": ((0.66, 0.26, 0.10), 0.85, 0.0, 0.0),
    "hair_grey": ((0.70, 0.70, 0.72), 0.85, 0.0, 0.0),
    "neon_cyan_matt": ((0.12, 0.68, 0.76), 0.8, 0.0, 0.0),
    "paint_orange": ((0.98, 0.45, 0.06), 0.6, 0.0, 0.0),
})


def loft(b, rings, material, chamfer=0.3):
    """Kantige Rundform aus Achtecken. Ringe von unten nach oben: (z, x, y, breite, tiefe)."""
    verts = []
    for z, cx, cy, w, d in rings:
        hx, hy = w / 2, d / 2
        kx, ky = hx * (1 - chamfer), hy * (1 - chamfer)
        for x, y in ((kx, -hy), (hx, -ky), (hx, ky), (kx, hy), (-kx, hy), (-hx, ky), (-hx, -ky), (-kx, -hy)):
            verts.append(Vector((cx + x, cy + y, z)))
    faces = []
    for r in range(len(rings) - 1):
        a, c = r * 8, (r + 1) * 8
        faces += [(a + i, a + (i + 1) % 8, c + (i + 1) % 8, c + i) for i in range(8)]
    faces.append(tuple(reversed(range(8))))
    faces.append(tuple(range((len(rings) - 1) * 8, len(rings) * 8)))
    b.poly(verts, faces, material)


def build_head(head, v):
    skin, hair, style = v["skin"], v["hair"], v["hair_style"]
    slim = 0.93 if v["female"] else 1.0
    loft(head, [(1.47, 0, 0, 0.11 * slim, 0.11), (1.57, 0, 0, 0.10 * slim, 0.10)], skin)
    loft(head, [(1.55, 0, 0.02, 0.13 * slim, 0.15), (1.60, 0, 0.01, 0.21 * slim, 0.21), (1.70, 0, 0, 0.24 * slim, 0.24),
                (1.79, 0, 0, 0.23 * slim, 0.23), (1.83, 0, 0, 0.17 * slim, 0.17)], skin)
    for s in (-1, 1):
        head.box((s * 0.052, 0.119, 1.705), (0.036, 0.012, 0.040), "paint_white")
        head.box((s * 0.050, 0.127, 1.703), (0.020, 0.008, 0.028), "tire")
        head.box((s * 0.054, 0.122, 1.743), (0.055, 0.012, 0.010 if v["female"] else 0.016),
                 hair if style != "bald" else "hair_grey")
        if v["female"]:
            head.box((s * 0.054, 0.126, 1.727), (0.046, 0.008, 0.008), "tire")          # Wimpern
        loft(head, [(1.66, s * 0.122 * slim, -0.005, 0.035, 0.05), (1.72, s * 0.126 * slim, -0.005, 0.04, 0.06)], skin)
    loft(head, [(1.645, 0, 0.128, 0.042 * slim, 0.04), (1.70, 0, 0.115, 0.022, 0.018)], skin)
    head.box((0, 0.112, 1.615), (0.06 if v["female"] else 0.07, 0.012, 0.018 if v["female"] else 0.014),
             "paint_red" if v["female"] else "rust")

    if style == "bald":
        loft(head, [(1.64, 0, -0.085, 0.2, 0.09), (1.71, 0, -0.09, 0.25, 0.09)], hair)
    elif style == "buzz":
        loft(head, [(1.775, 0, -0.008, 0.238 * slim, 0.236), (1.835, 0, -0.006, 0.185 * slim, 0.183)], hair)
        loft(head, [(1.66, 0, -0.092, 0.2, 0.07), (1.78, 0, -0.085, 0.235, 0.09)], hair)
    else:
        loft(head, [(1.755, 0, -0.012, 0.255 * slim, 0.25), (1.82, 0, -0.012, 0.25 * slim, 0.245),
                    (1.865, 0, -0.01, 0.16, 0.16)], hair)
        loft(head, [(1.63, 0, -0.085, 0.19, 0.09), (1.70, 0, -0.09, 0.245 * slim, 0.1),
                    (1.77, 0, -0.085, 0.255 * slim, 0.11)], hair)
        head.box((0.035, 0.11, 1.785), (0.17, 0.035, 0.035), hair)
    if style == "long":
        loft(head, [(1.40, 0, -0.14, 0.2, 0.05), (1.52, 0, -0.125, 0.27, 0.08), (1.70, 0, -0.095, 0.27, 0.11)], hair)
        for s in (-1, 1):
            loft(head, [(1.50, s * 0.125, -0.035, 0.05, 0.09), (1.76, s * 0.118, -0.02, 0.055, 0.13)], hair)
    elif style == "ponytail":
        loft(head, [(1.50, 0, -0.19, 0.05, 0.05), (1.62, 0, -0.2, 0.11, 0.1), (1.73, 0, -0.155, 0.08, 0.08),
                    (1.78, 0, -0.12, 0.06, 0.06)], hair)
        head.box((0, -0.145, 1.755), (0.085, 0.03, 0.05), v["shirt"])
    elif style == "bun":
        loft(head, [(1.80, 0, -0.11, 0.08, 0.08), (1.86, 0, -0.12, 0.15, 0.14), (1.93, 0, -0.11, 0.08, 0.08)], hair)

    if v["beard"]:
        loft(head, [(1.535, 0, 0.035, 0.10, 0.13), (1.575, 0, 0.038, 0.19, 0.17), (1.605, 0, 0.035, 0.225, 0.178)], hair)
        head.box((0, 0.12, 1.632), (0.095, 0.02, 0.018), hair)
    if v["glasses"]:
        for s in (-1, 1):
            for dz in (-0.028, 0.028):
                head.box((s * 0.056, 0.135, 1.705 + dz), (0.072, 0.008, 0.008), "trim_dark")
            for dx in (-0.036, 0.036):
                head.box((s * 0.056 + dx, 0.135, 1.705), (0.008, 0.008, 0.064), "trim_dark")
            head.box((s * 0.118, 0.065, 1.715), (0.008, 0.14, 0.008), "trim_dark")
        head.box((0, 0.135, 1.715), (0.04, 0.008, 0.008), "trim_dark")
    if v["extra"] == "cap":
        loft(head, [(1.80, 0, -0.005, 0.27, 0.265), (1.86, 0, -0.01, 0.23, 0.23), (1.89, 0, -0.012, 0.11, 0.11)], "paint_white")
        head.box((0, 0.165, 1.81), (0.17, 0.11, 0.018), "paint_white")
    elif v["extra"] == "helmet":
        loft(head, [(1.79, 0, 0, 0.33, 0.33), (1.815, 0, 0, 0.32, 0.32)], "paint_yellow")
        loft(head, [(1.81, 0, -0.005, 0.28, 0.28), (1.875, 0, -0.008, 0.25, 0.25), (1.92, 0, -0.01, 0.13, 0.13)], "paint_yellow")
        head.box((0, 0, 1.915), (0.04, 0.2, 0.025), "paint_yellow")


def build(v):
    """Baut eine Figur und gibt ihre Teile als {Name: Objekt} zurueck."""
    v = {**BASE, **v}
    f = v["female"]
    skin, shirt, trim, trousers = v["skin"], v["shirt"], v["trim"], v["trousers"]
    top, bottom = v["top"], v["bottom"]
    shoulder = 0.255 if f else 0.285         # Abstand der Arme von der Mitte
    leg_x = 0.092 if f else 0.09
    parts = {}

    hips = Builder("Hips")
    hip_w = 0.345 if f else 0.335
    loft(hips, [(0.84, 0, 0, 0.05, 0.14), (0.93, 0, 0, hip_w, 0.198), (1.03, 0, 0, 0.29 if f else 0.31, 0.19)], trousers)
    if bottom == "skirt":
        loft(hips, [(0.60, 0, 0, 0.47, 0.40), (0.93, 0, 0, hip_w + 0.03, 0.235), (1.05, 0, 0, 0.29, 0.20)], trousers)
        loft(hips, [(0.60, 0, 0, 0.485, 0.415), (0.635, 0, 0, 0.475, 0.405)], trim)
    belt = "trim_dark" if bottom == "trousers" else trim
    loft(hips, [(1.005, 0, 0, 0.305 if f else 0.325, 0.21), (1.05, 0, 0, 0.295 if f else 0.32, 0.205)], belt)
    if bottom == "trousers":
        hips.box((0, 0.108, 1.027), (0.055, 0.012, 0.04), "metal")
    parts["Hips"] = hips.build(origin=(0, 0, 0.95))

    torso = Builder("Torso")
    if f:
        rings = [(1.04, 0, 0, 0.27, 0.175), (1.16, 0, 0, 0.275, 0.18), (1.33, 0, 0.008, 0.34, 0.235),
                 (1.45, 0, 0, 0.37, 0.19), (1.50, 0, 0, 0.17, 0.12)]
    else:
        rings = [(1.04, 0, 0, 0.30, 0.19), (1.18, 0, 0, 0.33, 0.21), (1.36, 0, 0, 0.43, 0.24),
                 (1.46, 0, 0, 0.42, 0.21), (1.50, 0, 0, 0.20, 0.14)]
    loft(torso, rings, shirt)
    front = 0.108 if f else 0.112
    loft(torso, [(1.485, 0, 0.005, 0.15 if f else 0.17, 0.14), (1.515, 0, 0.005, 0.125 if f else 0.14, 0.12)],
         trim if top in ("shirt", "suit", "jacket") else shirt)
    if top == "shirt":
        for z in (1.16, 1.25, 1.34):
            torso.box((0, front + (z - 1.16) * 0.07, z), (0.022, 0.012, 0.022), trim)
        torso.box((-0.1, front + 0.012, 1.35), (0.085, 0.012, 0.075), trim)
    elif top == "jacket":
        torso.box((0, front + 0.008, 1.27), (0.085, 0.018, 0.40), trim)
        for s in (-1, 1):
            torso.box((s * 0.052, front + 0.014, 1.27), (0.018, 0.018, 0.40), "trim_dark")
            torso.box((s * 0.1, front - 0.004, 1.13), (0.075, 0.012, 0.014), "trim_dark")
    elif top == "suit":
        torso.beam((-0.085, front + 0.004, 1.47), (0, front + 0.02, 1.22), 0.03, "stone_dark")
        torso.beam((0.085, front + 0.004, 1.47), (0, front + 0.02, 1.22), 0.03, "stone_dark")
        torso.box((0, front + 0.006, 1.38), (0.085, 0.014, 0.17), trim)
        torso.box((0, front + 0.016, 1.35), (0.032, 0.012, 0.2), "paint_red")
        torso.box((0, front + 0.004, 1.16), (0.02, 0.012, 0.02), "metal")
    elif top == "hoodie":
        loft(torso, [(1.36, 0, -0.14, 0.16, 0.08), (1.45, 0, -0.14, 0.27, 0.13), (1.52, 0, -0.09, 0.2, 0.1)], shirt)
        torso.box((0, front + 0.004, 1.14), (0.2, 0.014, 0.095), shirt)
        torso.box((0, front + 0.012, 1.19), (0.205, 0.008, 0.01), "trim_dark")
        for s in (-1, 1):
            torso.box((s * 0.04, front + 0.02, 1.37), (0.012, 0.01, 0.14), trim)
    elif top == "vest":
        loft(torso, [(1.07, 0, 0, 0.335, 0.225), (1.18, 0, 0, 0.355, 0.232), (1.36, 0, 0, 0.445, 0.26),
                     (1.44, 0, 0, 0.36, 0.232)], "paint_orange")
        for z in (1.16, 1.27):
            loft(torso, [(z, 0, 0, 0.355 + (z - 1.16) * 0.45, 0.238 + (z - 1.16) * 0.15),
                         (z + 0.035, 0, 0, 0.372 + (z - 1.16) * 0.45, 0.244 + (z - 1.16) * 0.15)], "stone")
        torso.box((0, 0.131, 1.25), (0.012, 0.012, 0.36), "trim_dark")
    elif top == "tshirt":
        torso.box((0, front + (0.012 if f else 0.006), 1.33), (0.12, 0.012, 0.045), trim)
    if v["extra"] == "backpack":
        loft(torso, [(1.10, 0, -0.18, 0.24, 0.11), (1.20, 0, -0.19, 0.3, 0.15), (1.40, 0, -0.18, 0.27, 0.13)], "paint_blue")
        torso.box((0, -0.27, 1.2), (0.17, 0.02, 0.1), "trim_dark")
        for s in (-1, 1):
            torso.box((s * 0.12, front + 0.012, 1.34), (0.035, 0.014, 0.24), "trim_dark")
    parts["Torso"] = torso.build(parent=parts["Hips"], origin=(0, 0, 1.05))

    head = Builder("Head")
    build_head(head, v)
    parts["Head"] = head.build(parent=parts["Torso"], origin=(0, 0, 1.52))

    long_sleeve = top in ("jacket", "suit", "hoodie", "plain")
    thin = 0.88 if f else 1.0
    for tag, s in (("L", -1), ("R", 1)):
        x = lambda offset: s * (shoulder + offset)
        arm = Builder("Arm" + tag)
        if top == "tshirt":
            loft(arm, [(1.15, x(0), 0, 0.078 * thin, 0.086 * thin), (1.31, x(-0.012), 0, 0.09 * thin, 0.098 * thin)], skin)
            loft(arm, [(1.29, x(-0.012), 0, 0.108 * thin, 0.118 * thin), (1.36, x(-0.02), 0, 0.112 * thin, 0.122 * thin),
                       (1.45, x(-0.048), 0, 0.11 * thin, 0.128 * thin), (1.475, x(-0.068), 0, 0.07, 0.095)], shirt)
        else:
            sleeve = shirt
            loft(arm, [(1.15, x(0), 0, 0.09 * thin, 0.10 * thin), (1.36, x(-0.02), 0, 0.11 * thin, 0.12 * thin),
                       (1.45, x(-0.048), 0, 0.11 * thin, 0.128 * thin), (1.475, x(-0.068), 0, 0.07, 0.095)], sleeve)
        parts["Arm" + tag] = arm.build(parent=parts["Torso"], origin=(x(-0.04), 0, 1.42))

        fore = Builder("Forearm" + tag)
        if long_sleeve:
            loft(fore, [(0.91, x(0.02), 0.005, 0.072 * thin, 0.082 * thin), (1.16, x(0), 0, 0.095 * thin, 0.104 * thin)], shirt)
        else:
            loft(fore, [(0.91, x(0.02), 0.005, 0.062 * thin, 0.07 * thin), (1.15, x(0), 0, 0.083 * thin, 0.092 * thin)], skin)
        if top in ("shirt", "vest"):
            loft(fore, [(1.10, x(0.004), 0, 0.098, 0.108), (1.16, x(-0.001), 0, 0.10, 0.11)],
                 trim if top == "shirt" else shirt)
        if not v.get("rigged"):      # die Spielerfiguren bekommen Haende mit Fingern (characters.py)
            loft(fore, [(0.815, x(0.023), 0.01, 0.042 * thin, 0.072 * thin), (0.87, x(0.023), 0.008, 0.058 * thin, 0.086 * thin),
                        (0.915, x(0.02), 0.005, 0.055 * thin, 0.072 * thin)], skin)
            fore.beam((x(0.01), 0.038, 0.895), (x(-0.015), 0.066, 0.848), 0.025 * thin, skin)
        if v["extra"] == "bag" and tag == "L":
            fore.box((x(0.03), 0.01, 0.74), (0.09, 0.22, 0.17), "rust")
            fore.beam((x(0.03), -0.07, 0.82), (x(0.025), 0.005, 0.87), 0.014, "trim_dark")
            fore.beam((x(0.03), 0.09, 0.82), (x(0.025), 0.015, 0.87), 0.014, "trim_dark")
        parts["Forearm" + tag] = fore.build(parent=parts["Arm" + tag], origin=(x(0), 0, 1.15))

        bare_thigh = bottom in ("skirt", "shorts")
        leg = Builder("Leg" + tag)
        loft(leg, [(0.50, s * (leg_x + 0.005), 0, 0.105 * thin, 0.118 * thin), (0.93, s * leg_x, 0, 0.165, 0.18)],
             skin if bare_thigh else trousers)
        if bottom == "shorts":
            loft(leg, [(0.68, s * (leg_x + 0.002), 0, 0.152, 0.164), (0.935, s * leg_x, 0, 0.17, 0.185)], trousers)
        parts["Leg" + tag] = leg.build(parent=parts["Hips"], origin=(s * leg_x, 0, 0.92))

        shin = Builder("Shin" + tag)
        sx = s * (leg_x + 0.01)
        if bottom == "trousers":
            loft(shin, [(0.11, sx, 0, 0.11 * thin, 0.12 * thin), (0.50, s * (leg_x + 0.005), 0, 0.125 * thin, 0.135 * thin)], trousers)
        else:
            loft(shin, [(0.11, sx, 0, 0.075, 0.085), (0.36, sx, -0.008, 0.11 * thin, 0.12 * thin),
                        (0.50, s * (leg_x + 0.005), 0, 0.10 * thin, 0.115 * thin)], skin)
        size = 0.9 if f else 1.0
        loft(shin, [(0.025, sx, 0.045, 0.14 * size, 0.27 * size), (0.085, sx, 0.04, 0.135 * size, 0.25 * size),
                    (0.135, sx, 0.0, 0.12 * size, 0.15 * size)], v["shoes"])
        loft(shin, [(0.0, sx, 0.045, 0.148 * size, 0.28 * size), (0.028, sx, 0.045, 0.148 * size, 0.28 * size)], v["sole"])
        parts["Shin" + tag] = shin.build(parent=parts["Leg" + tag], origin=(sx, 0, 0.50))
    return parts


# ---------------------------------------------------------------- Animationen
# Laenge in Bildern bei 30 fps. "-loop" sorgt dafuer, dass Godot sie wiederholt.
ANIMATIONS = {"idle-loop": 90, "walk-loop": 30, "run-loop": 18, "wave-loop": 45, "talk-loop": 90}


def pose(name, t, skirt=False):
    """Haltung zum Zeitpunkt t (0..1): {Teil: (rx, ry, rz)} und Versatz der Huefte nach oben.

    rx > 0 schwingt eine Gliedmasse nach vorne, ry < 0 hebt den rechten Arm zur Seite.
    """
    w = math.tau * t
    s, c = math.sin(w), math.cos(w)
    r = {}
    up = 0.0
    if name == "idle-loop":
        r["Torso"] = (0.012 * s, 0, 0)
        r["Head"] = (-0.012 * s, 0, 0.12 * math.sin(w))
        r["ArmL"] = (0.02 * s, 0.03 + 0.012 * s, 0)
        r["ArmR"] = (-0.02 * s, -0.03 - 0.012 * s, 0)
        r["ForearmL"] = r["ForearmR"] = (0.08, 0, 0)
        up = 0.004 * s
    elif name in ("walk-loop", "run-loop"):
        run = name == "run-loop"
        leg = (0.85 if run else 0.48) * (0.7 if skirt else 1.0)
        knee = 1.5 if run else 0.8
        arm = 0.9 if run else 0.42
        r["LegL"] = (leg * s, 0, 0)
        r["LegR"] = (-leg * s, 0, 0)
        r["ShinL"] = (-0.08 - knee * max(0.0, c), 0, 0)      # Knie beugt beim Vorschwingen
        r["ShinR"] = (-0.08 - knee * max(0.0, -c), 0, 0)
        r["ArmL"] = (-arm * s, 0.05, 0)
        r["ArmR"] = (arm * s, -0.05, 0)
        bend = 1.35 if run else 0.25
        r["ForearmL"] = (bend + (0.0 if run else 0.18 * max(0.0, -s)), 0, 0)
        r["ForearmR"] = (bend + (0.0 if run else 0.18 * max(0.0, s)), 0, 0)
        r["Torso"] = (-0.22 if run else -0.05, 0, (0.09 if run else 0.05) * s)
        r["Head"] = (0.14 if run else 0.03, 0, -(0.09 if run else 0.05) * s)
        r["Hips"] = (0, 0, -0.05 * s)
        up = (0.05 if run else 0.022) * (math.cos(2 * w) * -1) - (0.01 if run else 0.012)
    elif name == "wave-loop":
        r["ArmR"] = (0.15, -2.25, 0)
        r["ForearmR"] = (0.1, -0.45 - 0.45 * math.sin(2 * w), 0)
        r["ArmL"] = (0, 0.04, 0)
        r["ForearmL"] = (0.1, 0, 0)
        r["Head"] = (0, -0.08, 0)
        r["Torso"] = (0, -0.03, 0)
    elif name == "talk-loop":
        r["ArmR"] = (0.25 + 0.12 * math.sin(2 * w), -0.1, 0)
        r["ForearmR"] = (1.15 + 0.3 * math.sin(3 * w), 0, 0.2 * s)
        r["ArmL"] = (0.08 * max(0.0, -s), 0.04, 0)
        r["ForearmL"] = (0.25 + 0.75 * max(0.0, -s), 0, 0)
        r["Head"] = (0.07 * math.sin(3 * w), 0.04 * s, 0.1 * math.sin(2 * w))
        r["Torso"] = (0, 0, 0.05 * s)
    return r, up


def apply_pose(parts, name, t, skirt=False, rest_height=None):
    rotations, up = pose(name, t, skirt)
    for part, obj in parts.items():
        obj.rotation_euler = rotations.get(part, (0, 0, 0))
    hips = parts["Hips"]
    hips.location.z = (rest_height if rest_height is not None else 0.95) + up


def animate(parts, skirt, prefix):
    """Legt fuer jede Animation eine NLA-Spur je Koerperteil an."""
    for name, length in ANIMATIONS.items():
        actions = {}
        for part, obj in parts.items():
            obj.animation_data_create()
            actions[part] = bpy.data.actions.new(f"{prefix}{name}_{part}")
            obj.animation_data.action = actions[part]
        step = 1 if length <= 45 else 3
        for frame in range(0, length + 1, step):
            apply_pose(parts, name, frame / length, skirt)
            for part, obj in parts.items():
                obj.keyframe_insert("rotation_euler", frame=frame + 1)
                if part == "Hips":
                    obj.keyframe_insert("location", frame=frame + 1)
        for part, obj in parts.items():
            obj.animation_data.action = None
            track = obj.animation_data.nla_tracks.new()
            track.name = name
            track.strips.new(name, 1, actions[part])
    apply_pose(parts, "none", 0)


def reset():
    lib.reset_scene()
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)


def main():
    scene = bpy.context.scene
    scene.render.fps = 30
    out = os.path.join(ROOT, "models", "npc")
    os.makedirs(out, exist_ok=True)
    for name, variant in VARIANTS.items():
        reset()
        parts = build(variant)
        animate(parts, variant.get("bottom") == "skirt", "")
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), export_format="GLB",
                                  use_selection=True, export_animation_mode="NLA_TRACKS")

    # Alle nebeneinander zum Ansehen: in Blender mit der Leertaste abspielen.
    reset()
    show = ["idle-loop", "walk-loop", "talk-loop", "run-loop", "wave-loop", "idle-loop", "walk-loop", "talk-loop"]
    for i, (name, variant) in enumerate(VARIANTS.items()):
        parts = build(variant)
        animate(parts, variant.get("bottom") == "skirt", name + "_")
        for part, obj in parts.items():
            obj.name = f"{name}_{part}"
            for track in obj.animation_data.nla_tracks:
                track.mute = track.name != show[i]
                for strip in track.strips:
                    strip.repeat = 90 / ANIMATIONS[track.name]
        # Die Figuren schauen zur Vorderansicht (-Y).
        root = bpy.data.objects.new(name, None)
        scene.collection.objects.link(root)
        root.location = ((i - (len(VARIANTS) - 1) / 2) * 0.9, 0, 0)
        root.rotation_euler.z = math.pi
        parts["Hips"].parent = root
    scene.frame_start, scene.frame_end = 1, 90
    scene.frame_set(1)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(ROOT, "blender", "npc.blend"))
    return {"variants": list(VARIANTS)}


if __name__ != "bibliothek":
    result = main()
