"""25 eigene Sniper-Skins (Weltraum, Wetter, Natur, Wissenschaft). Gebaut ueber weapon_skins.py.

Muendung bei (0, 0.96, 0.048), Vorderschaft um y = 0.37 (linke Hand), Zielfernrohr um z = 0.15.
"""
import math

from mathutils import Matrix, Vector

from weapon_skins import M

PI = math.pi


# ------------------------------------------------------------ gemeinsame Teile

def grip(w, mat, guard):
    w.sniper_grip(mat)
    w.sniper_trigger(guard)


def bolt(s, rod, knob, mat=None, size=0.015):
    """Kammer mit Stengel nach rechts; knob: "ball", "cube", "spike", "ring", "disc", "drop"."""
    k = s.part("Kammer")
    mat = mat or rod
    k.cyl((0, 0.005, 0.066), 0.016, 0.18, rod, seg=8, axis="Y")
    k.cyl((0, -0.087, 0.066), 0.012, 0.008, mat, seg=8, axis="Y")
    k.beam((0.0, -0.03, 0.066), (0.082, -0.048, 0.04), 0.012, rod)
    p = Vector((0.088, -0.05, 0.037))
    if knob == "ball":
        k.ico(p, size, mat)
    elif knob == "cube":
        k.box(p, (size * 1.8,) * 3, mat, Matrix.Rotation(0.6, 3, "X") @ Matrix.Rotation(0.5, 3, "Z"))
    elif knob == "spike":
        k.spike(p - Vector((0.01, 0, 0)), p + Vector((0.028, -0.008, -0.01)), size, mat)
    elif knob == "ring":
        k.ring(p + Vector((0.008, 0, 0)), size, 0.005, mat, axis="Y", seg=10)
    elif knob == "disc":
        k.cyl(p, size * 1.4, 0.01, mat, seg=10, axis="X")
    else:
        k.ico(p, size * 0.8, mat)
        k.spike(p, p + Vector((0, 0, -0.035)), size * 0.7, mat, seg=6)


def mag(s, body, plate, kind="box"):
    m = s.part("Magazin")
    if kind == "box":
        m.box((0, 0.12, -0.045), (0.038, 0.09, 0.095), body)
        m.box((0, 0.12, -0.096), (0.044, 0.098, 0.012), plate)
    elif kind == "drum":
        m.box((0, 0.12, -0.015), (0.032, 0.07, 0.035), plate)
        m.cyl((0, 0.12, -0.062), 0.047, 0.042, body, seg=12, axis="X")
        m.cyl((0, 0.12, -0.062), 0.018, 0.05, plate, seg=8, axis="X")
    elif kind == "curve":
        m.prism([(0.08, 0.0), (0.165, 0.0), (0.185, -0.055), (0.2, -0.1), (0.125, -0.11), (0.1, -0.055)], 0.034, body)
        m.prism([(0.122, -0.108), (0.204, -0.098), (0.206, -0.112), (0.124, -0.122)], 0.04, plate)
    elif kind == "wedge":
        m.prism([(0.07, 0.0), (0.17, 0.0), (0.135, -0.11), (0.1, -0.11)], 0.038, body)
        m.box((0, 0.118, -0.113), (0.042, 0.042, 0.01), plate)
    elif kind == "canister":
        m.box((0, 0.12, -0.012), (0.03, 0.08, 0.03), plate)
        m.cyl((0, 0.12, -0.062), 0.033, 0.1, body, seg=10, axis="Y")
        for y in (0.066, 0.174):
            m.cyl((0, y, -0.062), 0.037, 0.012, plate, seg=10, axis="Y")
    elif kind == "crystal":
        m.box((0, 0.12, -0.012), (0.036, 0.085, 0.03), plate)
        m.spike((0, 0.12, -0.026), (0, 0.11, -0.13), 0.036, body, seg=6)
        m.spike((0, 0.15, -0.026), (0, 0.175, -0.095), 0.02, body, seg=5)
    elif kind == "orb":
        m.box((0, 0.12, -0.014), (0.03, 0.06, 0.035), plate)
        m.ico((0, 0.12, -0.065), 0.045, body)
        m.ring((0, 0.12, -0.065), 0.047, 0.005, plate, axis="Z")
    elif kind == "stack":
        for i in range(4):
            m.box((0, 0.12, -0.008 - i * 0.027), (0.042 - i * 0.003, 0.095 - i * 0.01, 0.018), body if i % 2 == 0 else plate)


def barrel(w, mat, r=0.015, y0=0.24, y1=0.94, seg=8):
    w.cyl((0, (y0 + y1) / 2, 0.048), r, y1 - y0, mat, seg=seg, axis="Y")


def scope(w, body, lens, y0=-0.07, y1=0.19, r=0.026, front=0.04, back=0.034, z=0.15, seg=10, mount=None):
    w.cyl((0, (y0 + y1) / 2, z), r, y1 - y0, body, seg=seg, axis="Y")
    w.cyl((0, y1 + 0.03, z), r, 0.06, body, seg=seg, top_radius=front, axis="Y")
    w.cyl((0, y0 - 0.025, z), back, 0.05, body, seg=seg, top_radius=r, axis="Y")
    w.cyl((0, y1 + 0.062, z), front * 0.82, 0.006, lens, seg=seg, axis="Y")
    for y in (y0 + 0.05, y1 - 0.05):
        w.box((0, y, (z - r + 0.08) / 2), (0.018, 0.022, max(0.01, z - r - 0.07)), mount or body)


# ------------------------------------------------------------ die 25 Skins

def aurora(s):
    w = s.part("Waffe")
    ice, night, fx = M("1a2440", 0.4, 0.5), M("0d1226", 0.6, 0.2), s.fx("39e8a0", glow=1.2)
    grip(w, night, ice)
    w.prism([(-0.09, 0.0), (0.24, 0.0), (0.3, 0.03), (0.24, 0.085), (-0.09, 0.085)], 0.05, ice)
    w.prism([(-0.44, -0.09), (-0.4, -0.1), (-0.3, -0.02), (-0.09, 0.0), (-0.09, 0.075), (-0.3, 0.06), (-0.43, 0.08)], 0.04, night)
    w.tube([(0, -0.43, -0.085), (0, -0.33, -0.015), (0, -0.2, 0.035), (0, -0.09, 0.04)], 0.014, fx, seg=5)
    w.prism([(0.3, 0.005), (0.5, 0.025), (0.48, 0.05), (0.3, 0.05)], 0.048, night)
    barrel(w, ice)
    # Vorhaenge aus Lamellen ueber dem Lauf, wellenfoermig
    for i in range(11):
        y = 0.34 + i * 0.052
        h = 0.03 + 0.03 * abs(math.sin(i * 1.1))
        w.prism([(y, 0.06), (y + 0.036, 0.06), (y + 0.014, 0.06 + h), (y - 0.02, 0.06 + h * 0.8)], 0.006, fx, x=math.sin(i * 0.9) * 0.012)
    w.ring((0, 0.94, 0.048), 0.028, 0.008, fx)
    scope(w, night, fx, mount=ice)
    bolt(s, ice, "drop", fx)
    mag(s, night, fx, "wedge")


def orbital_rail(s):
    w = s.part("Waffe")
    white, dark, fx = M("dfe4ee", 0.3, 0.6), M("23262f", 0.5, 0.6), s.fx("2fd0ff", glow=1.6)
    grip(w, dark, white)
    w.prism([(-0.09, 0.0), (0.2, -0.01), (0.27, 0.02), (0.27, 0.085), (-0.09, 0.09)], 0.064, white)
    w.box((0, 0.05, 0.04), (0.068, 0.2, 0.02), fx)
    # Skelettschaft aus zwei Holmen
    w.beam((0, -0.09, 0.065), (0, -0.43, 0.065), 0.018, dark)
    w.beam((0, -0.09, 0.01), (0, -0.36, -0.07), 0.016, dark)
    w.box((0, -0.43, -0.005), (0.044, 0.03, 0.17), white)
    w.box((0, -0.36, -0.03), (0.03, 0.02, 0.09), dark)
    for x in (-0.028, 0.028):
        w.box((x, 0.6, 0.048), (0.012, 0.68, 0.028), white)
        w.box((x * 0.72, 0.6, 0.048), (0.004, 0.66, 0.012), fx)
        w.spike((x, 0.93, 0.048), (x * 1.4, 0.985, 0.048), 0.016, dark)
    w.box((0, 0.37, 0.02), (0.05, 0.14, 0.03), dark)
    w.cyl((0, 0.6, 0.048), 0.006, 0.7, dark, seg=6, axis="Y")
    r = s.part("T_rings", parent="Waffe", origin=(0, 0.5, 0.048))
    for y in (0.48, 0.58, 0.68):
        r.ring((0, y, 0.048), 0.05, 0.007, dark, seg=8)
        r.box((0, y, 0.102), (0.016, 0.014, 0.012), fx)
    w.box((0, 0.05, 0.135), (0.046, 0.19, 0.05), dark)
    w.box((0, 0.148, 0.135), (0.036, 0.006, 0.036), fx)
    w.box((0, 0.04, 0.095), (0.02, 0.1, 0.03), white)
    bolt(s, white, "cube", fx, 0.012)
    mag(s, white, dark, "stack")


def event_horizon(s):
    w = s.part("Waffe")
    black, violet, fx = M("08060e", 0.2, 0.7), M("3a2266", 0.3, 0.7), s.fx("ff9a3c", glow=1.6)
    grip(w, black, violet)
    w.prism([(-0.09, 0.0), (0.24, 0.0), (0.24, 0.085), (-0.09, 0.085)], 0.046, black)
    w.ico((0, 0.02, 0.04), 0.052, black)
    w.ring((0, 0.02, 0.04), 0.062, 0.006, fx, axis="Z", seg=16)
    w.tube([(0, -0.08, 0.07), (0, -0.25, 0.1), (0, -0.4, 0.05), (0, -0.42, -0.06), (0, -0.3, -0.075), (0, -0.18, -0.02),
            (0, -0.09, 0.015)], 0.018, violet, seg=6)
    barrel(w, black, 0.013)
    # enger werdende Ringe, als wuerde alles hineingezogen
    for i, y in enumerate((0.3, 0.37, 0.45, 0.54, 0.64)):
        w.ring((0, y, 0.048), 0.038 - i * 0.004, 0.006, violet, seg=12)
    d = s.part("T_disk", parent="Waffe", origin=(0, 0.88, 0.048))
    d.ring((0, 0.88, 0.048), 0.062, 0.008, fx, seg=18)
    d.ring((0, 0.88, 0.048), 0.045, 0.004, violet, seg=14)
    for i in range(3):
        a = i * 2 * PI / 3
        d.ico((math.cos(a) * 0.062, 0.88, 0.048 + math.sin(a) * 0.062), 0.011, fx)
    w.ico((0, 0.945, 0.048), 0.026, black)
    scope(w, violet, black, front=0.046, back=0.026)
    bolt(s, violet, "ball", black, 0.02)
    mag(s, black, violet, "orb")


def comet(s):
    w = s.part("Waffe")
    ice, rock, fx = M("cfefff", 0.15, 0.3), M("4a5566", 0.9, 0.1), s.fx("5fb8ff", glow=1.3)
    grip(w, rock, ice)
    w.prism([(-0.09, 0.0), (0.24, 0.0), (0.34, 0.048), (0.24, 0.085), (-0.09, 0.085)], 0.05, rock)
    # drei nach hinten fliehende Schweifstreifen als Schaft
    w.prism([(-0.09, 0.075), (-0.09, 0.04), (-0.46, 0.085), (-0.46, 0.098)], 0.026, fx)
    w.prism([(-0.09, 0.045), (-0.09, 0.02), (-0.5, -0.005), (-0.5, 0.008)], 0.04, ice)
    w.prism([(-0.09, 0.025), (-0.09, 0.0), (-0.43, -0.095), (-0.43, -0.075)], 0.028, fx)
    w.box((0, -0.3, 0.01), (0.022, 0.02, 0.13), rock)
    w.prism([(0.3, 0.01), (0.46, 0.03), (0.3, 0.06)], 0.044, ice)
    barrel(w, ice, 0.012)
    for x in (-0.028, 0.028):
        w.spike((x, 0.82, 0.048), (x * 1.8, 0.5, 0.048), 0.012, fx)
    w.ico((0, 0.9, 0.048), 0.052, ice, jitter=0.22, seed=4)
    w.ico((0, 0.93, 0.048), 0.038, fx, jitter=0.15, seed=9)
    scope(w, rock, ice, r=0.022)
    w.spike((0, -0.1, 0.15), (0, -0.24, 0.165), 0.018, fx)
    bolt(s, rock, "spike", ice, 0.018)
    mag(s, ice, rock, "crystal")


def thunderhead(s):
    w = s.part("Waffe")
    slate, copper, cloud, fx = M("39414f", 0.5, 0.5), M("c8773a", 0.3, 0.9), M("9aa4b8", 0.9, 0.0), s.fx("ffe85a", glow=1.8)
    grip(w, slate, copper)
    w.prism([(-0.09, 0.0), (0.24, 0.0), (0.24, 0.085), (-0.09, 0.085)], 0.058, slate)
    w.prism([(-0.42, -0.09), (-0.34, -0.09), (-0.24, -0.01), (-0.28, -0.005), (-0.09, 0.0), (-0.09, 0.075),
             (-0.42, 0.075)], 0.046, slate)
    for x in (-0.025, 0.025):
        w.tube([(x, -0.38, 0.05), (x, -0.27, -0.0), (x, -0.25, 0.035), (x, -0.12, 0.018)], 0.005, fx, seg=4)
    barrel(w, copper, 0.012)
    for y, r, z in ((0.3, 0.038, 0.04), (0.36, 0.05, 0.055), (0.43, 0.042, 0.048), (0.49, 0.032, 0.06)):
        w.ico((0, y, z), r, cloud, squash=0.75, jitter=0.1, seed=int(y * 100))
    for y in (0.58, 0.64, 0.7, 0.76):
        w.ring((0, y, 0.048), 0.022, 0.006, copper, seg=10)
    for x in (-0.032, 0.032):
        w.tube([(0, 0.82, 0.048), (x, 0.86, 0.048), (x, 0.97, 0.048)], 0.008, copper, seg=5)
        w.ico((x, 0.975, 0.048), 0.014, fx)
    scope(w, slate, fx, mount=copper)
    w.cyl((0, 0.06, 0.19), 0.008, 0.035, copper, seg=6)
    w.ico((0, 0.06, 0.208), 0.01, fx)
    bolt(s, copper, "ball", fx)
    mag(s, slate, copper, "box")


def anglerfish(s):
    w = s.part("Waffe")
    skin, belly, tooth = M("1f2b33", 0.6, 0.2), M("42313f", 0.7, 0.1), M("e8e2c8", 0.4, 0.0)
    fx = s.fx("49f0d8", glow=1.5)
    grip(w, belly, skin)
    w.prism([(-0.09, -0.005), (0.18, -0.02), (0.3, 0.02), (0.22, 0.095), (0.05, 0.11), (-0.09, 0.085)], 0.064, skin)
    w.prism([(-0.09, 0.0), (-0.09, 0.075), (-0.25, 0.06), (-0.36, 0.035), (-0.44, 0.1), (-0.42, 0.01), (-0.45, -0.09),
             (-0.35, 0.0), (-0.22, -0.03)], 0.03, belly)
    for x in (-0.036, 0.036):
        w.plate([(x * 0.6, 0.1), (x * 2.2, 0.0), (x * 0.6, 0.02)], 0.006, belly, z=0.02)
        w.ico((x * 0.95, 0.17, 0.06), 0.012, fx)
    w.prism([(0.24, 0.02), (0.6, 0.035), (0.6, 0.06), (0.24, 0.07)], 0.04, skin)
    barrel(w, belly, 0.014, 0.55, 0.9)
    # Kiefer mit Zaehnen an der Muendung
    w.prism([(0.82, 0.01), (0.99, -0.02), (0.96, -0.035), (0.82, -0.015)], 0.06, skin)
    w.prism([(0.82, 0.08), (0.97, 0.085), (0.93, 0.105), (0.82, 0.1)], 0.054, skin)
    for i in range(4):
        y = 0.86 + i * 0.032
        for x in (-0.024, 0.024):
            w.spike((x, y, 0.082), (x, y + 0.008, 0.045), 0.007, tooth)
            w.spike((x, y + 0.016, -0.012), (x, y + 0.012, 0.028), 0.007, tooth)
    lure = s.part("T_lure", parent="Waffe", origin=(0, 0.3, 0.09))
    lure.tube([(0, 0.27, 0.08), (0, 0.33, 0.15), (0, 0.42, 0.175), (0, 0.49, 0.155), (0, 0.51, 0.13)], 0.004, skin, seg=4)
    lure.ico((0, 0.515, 0.112), 0.02, fx)
    scope(w, belly, fx, y1=0.14, z=0.15, mount=skin)
    for y in (-0.05, 0.02, 0.09):
        w.spike((0, y, 0.17), (0, y - 0.05, 0.205), 0.012, skin)
    bolt(s, belly, "drop", fx)
    mag(s, belly, skin, "curve")


def blue_whale(s):
    w = s.part("Waffe")
    blue, light, dark = M("2d5f8a", 0.5, 0.2), M("c7dbe6", 0.6, 0.1), M("173048", 0.5, 0.3)
    fx = s.fx("2d6f9e", glow=0.5)
    grip(w, dark, blue)

    def ring(y, rx, top, bottom):
        mid = (top + bottom) / 2
        return [(rx * math.cos(a), y, mid + (top - bottom) / 2 * math.sin(a)) for a in (i * PI / 4 for i in range(8))]

    for a, b, m in (((-0.09, 0.036, 0.09, -0.005), (0.12, 0.048, 0.105, -0.025), fx),
                    ((0.12, 0.048, 0.105, -0.025), (0.36, 0.038, 0.085, -0.008), fx),
                    ((0.36, 0.038, 0.085, -0.008), (0.62, 0.02, 0.066, 0.028), blue),
                    ((-0.34, 0.016, 0.055, 0.02), (-0.09, 0.036, 0.09, -0.005), fx)):
        w.loft(ring(*a), ring(*b), m)
    for x in (-0.024, 0.0, 0.024):
        w.beam((x, 0.02, -0.02), (x * 0.8, 0.34, -0.006), 0.007, light)
    fluke = s.part("T_fluke", parent="Waffe", origin=(0, -0.33, 0.035))
    fluke.plate([(0, -0.32), (0.09, -0.42), (0.085, -0.45), (0, -0.4), (-0.085, -0.45), (-0.09, -0.42)], 0.016, blue, z=0.035)
    for x in (-1, 1):
        w.plate([(x * 0.03, 0.2), (x * 0.11, 0.1), (x * 0.085, 0.09), (x * 0.03, 0.13)], 0.009, dark, z=0.0)
    barrel(w, dark, 0.013, 0.55, 0.94)
    w.cyl((0, 0.94, 0.048), 0.022, 0.05, blue, seg=8, top_radius=0.032, axis="Y")
    w.plate([(0, -0.02), (0.012, -0.08), (-0.012, -0.08)], 0.04, blue, z=0.105)
    scope(w, dark, light, y0=-0.04, y1=0.16, mount=blue)
    bolt(s, light, "ball", dark)
    mag(s, light, dark, "canister")


def caldera(s):
    w = s.part("Waffe")
    basalt, ash, fx = M("2a2422", 0.95, 0.0), M("56483f", 0.95, 0.0), s.fx("ff5a14", glow=1.8)
    grip(w, ash, basalt)
    w.prism([(-0.09, 0.0), (0.24, 0.0), (0.22, 0.09), (0.12, 0.082), (0.02, 0.095), (-0.09, 0.082)], 0.054, fx)
    # Basaltbrocken als Panzer, dazwischen leuchten die Risse
    for i, (y, z) in enumerate(((-0.06, 0.02), (0.04, 0.065), (0.11, 0.015), (0.19, 0.07))):
        for x in (-0.03, 0.03):
            w.box((x, y, z), (0.012, 0.065, 0.045), basalt, Matrix.Rotation(0.3 * ((i % 3) - 1), 3, "X"))
    for i, (y, z, r) in enumerate(((-0.14, 0.035, 0.045), (-0.22, 0.02, 0.055), (-0.31, 0.01, 0.052), (-0.39, -0.005, 0.072))):
        w.ico((0, y, z), r, basalt if i % 2 else ash, squash=0.95, jitter=0.2, seed=i + 3)
    for y in (0.29, 0.37, 0.45):
        w.ico((0, y, 0.035), 0.04, basalt, squash=0.7, jitter=0.22, seed=int(y * 100))
    w.cyl((0, 0.375, 0.048), 0.022, 0.24, fx, seg=7, axis="Y")
    barrel(w, ash, 0.019, 0.49, 0.9, seg=7)
    for y in (0.58, 0.7):
        w.ring((0, y, 0.048), 0.022, 0.008, fx, seg=9)
    w.cyl((0, 0.925, 0.048), 0.048, 0.07, basalt, seg=8, top_radius=0.028, axis="Y")
    w.cyl((0, 0.962, 0.048), 0.022, 0.012, fx, seg=8, axis="Y")
    scope(w, ash, fx, r=0.027, seg=7, mount=basalt)
    bolt(s, ash, "cube", fx)
    mag(s, basalt, fx, "stack")


def crevasse(s):
    w = s.part("Waffe")
    deep, snow, fx = M("1d5a86", 0.15, 0.6), M("f2fbff", 0.8, 0.0), s.fx("9fdcff", rough=0.05, metal=0.5, glow=0.6)
    grip(w, deep, snow)
    w.prism([(-0.09, 0.0), (0.24, 0.0), (0.24, 0.07), (0.1, 0.095), (-0.09, 0.075)], 0.052, deep)
    w.spike((0, -0.08, 0.04), (0, -0.46, 0.085), 0.046, fx, seg=5)
    w.spike((0, -0.1, 0.02), (0, -0.4, -0.1), 0.038, fx, seg=4)
    w.spike((0, -0.15, 0.03), (0, -0.45, -0.01), 0.03, deep, seg=5)
    w.spike((0, 0.23, 0.02), (0, 0.55, 0.035), 0.048, fx, seg=6)
    barrel(w, deep, 0.012)
    for i in range(7):
        y = 0.52 + i * 0.06
        w.spike((0, y, 0.04), (0, y + 0.02, -0.02 - (i % 3) * 0.016), 0.013, fx)
        w.spike((0, y + 0.03, 0.05), (0, y + 0.075, 0.09 - (i % 2) * 0.014), 0.01, snow)
    for x in (-1, 1):
        w.spike((x * 0.01, 0.89, 0.048), (x * 0.05, 1.0, 0.048), 0.018, fx, seg=5)
    w.spike((0, 0.89, 0.058), (0, 0.99, 0.095), 0.016, fx, seg=5)
    w.box((0, 0.04, 0.092), (0.056, 0.2, 0.01), snow)
    scope(w, deep, snow, r=0.022, front=0.038, seg=6)
    bolt(s, deep, "spike", fx, 0.02)
    mag(s, fx, snow, "crystal")


def satellite(s):
    w = s.part("Waffe")
    gold, grey, fx = M("d9a93a", 0.25, 0.9), M("b8bcc6", 0.4, 0.8), s.fx("16307a", rough=0.2, metal=0.6, glow=1.0)
    dark = M("22242c", 0.5, 0.5)
    grip(w, dark, grey)
    w.prism([(-0.09, -0.005), (0.24, -0.005), (0.24, 0.09), (-0.09, 0.09)], 0.06, gold)
    for y in (-0.04, 0.06, 0.16):
        w.box((0, y, 0.042), (0.064, 0.008, 0.099), dark)
    for x in (-0.018, 0.018):
        w.beam((x, -0.09, 0.06), (x, -0.42, 0.06), 0.008, grey)
        w.beam((x, -0.09, 0.005), (x, -0.42, -0.07), 0.008, grey)
    for i in range(5):
        y = -0.14 - i * 0.065
        w.beam((0, y, 0.06), (0, y - 0.065, 0.005 - 0.075 * (i + 1) / 5), 0.006, grey)
    w.box((0, -0.43, -0.005), (0.06, 0.016, 0.16), gold)
    for x in (-1, 1):
        panel = s.part("T_panel" + ("L" if x < 0 else "R"), parent="Waffe", origin=(x * 0.03, -0.25, 0.01))
        panel.beam((x * 0.01, -0.25, 0.01), (x * 0.05, -0.25, 0.01), 0.008, grey)
        for i in range(2):
            panel.box((x * (0.085 + i * 0.075), -0.25, 0.01), (0.068, 0.12, 0.005), fx)
            panel.box((x * (0.085 + i * 0.075), -0.25, 0.006), (0.072, 0.126, 0.003), grey)
    w.cyl((0, 0.37, 0.035), 0.033, 0.2, gold, seg=8, axis="Y")
    barrel(w, grey, 0.012, 0.46, 0.93)
    for y in (0.56, 0.68, 0.8):
        w.cyl((0, y, 0.048), 0.022, 0.03, dark, seg=8, axis="Y")
    w.cyl((0, 0.93, 0.048), 0.014, 0.05, gold, seg=10, top_radius=0.05, axis="Y")
    w.beam((0, 0.93, 0.048), (0, 0.99, 0.048), 0.006, fx)
    scope(w, grey, fx, front=0.046, mount=dark)
    w.beam((0, -0.02, 0.17), (0, -0.02, 0.215), 0.004, dark)
    w.ico((0, -0.02, 0.217), 0.008, gold)
    bolt(s, grey, "disc", gold, 0.012)
    mag(s, gold, dark, "box")


def hourglass(s):
    w = s.part("Waffe")
    wood, brass, fx = M("5a331c", 0.6, 0.1), M("c9a24a", 0.3, 0.9), s.fx("e8bd6c", rough=0.3, metal=0.1, glow=0.5)
    grip(w, wood, brass)
    w.prism([(-0.09, 0.0), (0.24, 0.0), (0.24, 0.085), (-0.09, 0.085)], 0.048, wood)
    for y in (-0.05, 0.2):
        w.box((0, y, 0.042), (0.052, 0.022, 0.09), brass)
    w.box((0, -0.11, 0.03), (0.03, 0.05, 0.05), brass)
    # Schaft als liegendes Stundenglas in einem Messingkaefig
    w.cyl((0, -0.19, 0.01), 0.07, 0.11, fx, seg=10, top_radius=0.012, axis="Y")
    w.cyl((0, -0.19, 0.01), 0.012, 0.001, fx, seg=10, axis="Y")
    w.cyl((0, -0.34, 0.01), 0.012, 0.19, fx, seg=10, top_radius=0.012, axis="Y")
    w.cyl((0, -0.29, 0.01), 0.072, 0.09, fx, seg=10, top_radius=0.012, axis="Y")
    for y in (-0.135, -0.345):
        w.cyl((0, y, 0.01), 0.08, 0.016, brass, seg=10, axis="Y")
    for a in (0.5, 2.6, 3.7, 5.8):
        x, z = math.cos(a) * 0.072, 0.01 + math.sin(a) * 0.072
        w.beam((x, -0.135, z), (x, -0.345, z), 0.009, brass)
    w.box((0, -0.4, 0.01), (0.04, 0.09, 0.05), wood)
    w.box((0, -0.45, 0.0), (0.05, 0.022, 0.15), brass)
    w.prism([(0.24, 0.005), (0.48, 0.028), (0.48, 0.056), (0.24, 0.072)], 0.05, wood)
    barrel(w, brass, 0.013)
    for y in (0.55, 0.68, 0.81):
        w.cyl((0, y, 0.048), 0.028, 0.034, fx, seg=8, top_radius=0.012, axis="Y")
        w.cyl((0, y + 0.034, 0.048), 0.012, 0.034, fx, seg=8, top_radius=0.028, axis="Y")
    w.cyl((0, 0.945, 0.048), 0.015, 0.05, brass, seg=10, top_radius=0.034, axis="Y")
    scope(w, brass, wood, r=0.02, front=0.032, back=0.028, mount=wood)
    bolt(s, brass, "drop", fx)
    mag(s, wood, brass, "wedge")


def cathedral(s):
    w = s.part("Waffe")
    oak, silver, gold = M("3b2014", 0.6, 0.1), M("cdd2da", 0.25, 0.95), M("d6ab45", 0.3, 0.9)
    fx = s.fx("b0342c", glow=1.2)
    grip(w, oak, gold)
    w.box((0, 0.075, 0.042), (0.056, 0.33, 0.085), oak)
    for y in (0.0, 0.08, 0.16):
        for x in (-0.029, 0.029):
            w.box((x, y, 0.038), (0.003, 0.04, 0.04), fx)
            w.spike((x, y, 0.058), (x, y, 0.082), 0.02, fx)
    # Schaft mit Spitzbogenfenster
    w.prism([(-0.09, 0.045), (-0.09, 0.08), (-0.43, 0.085), (-0.43, 0.055)], 0.044, oak)
    w.prism([(-0.09, 0.0), (-0.09, 0.025), (-0.4, -0.07), (-0.43, -0.1), (-0.3, -0.07)], 0.044, oak)
    for y in (-0.2, -0.29, -0.38):
        w.beam((0, y, 0.06), (0, y, -0.03 - (-y - 0.2) * 0.25), 0.014, gold)
    w.box((0, -0.43, -0.01), (0.05, 0.028, 0.19), oak)
    w.spike((0, -0.43, 0.085), (0, -0.43, 0.15), 0.022, gold)
    barrel(w, silver, 0.015)
    w.box((0, 0.37, 0.025), (0.05, 0.18, 0.04), oak)
    for i in range(7):
        y = 0.26 + i * 0.083
        h = [0.07, 0.11, 0.09, 0.14, 0.085, 0.115, 0.065][i]
        for x in (-0.032, 0.032):
            w.cyl((x, y + 0.04, 0.045 - h / 2 + 0.02), 0.012, h, silver, seg=8)
            w.cyl((x, y + 0.04, 0.045 - h / 2 + 0.02 - h / 2 - 0.008), 0.004, 0.016, gold, seg=8, top_radius=0.012)
            w.box((x * 1.35, y + 0.04, 0.047), (0.004, 0.012, 0.008), oak)
    w.cyl((0, 0.93, 0.048), 0.02, 0.07, gold, seg=8, top_radius=0.033, axis="Y")
    scope(w, gold, fx, y0=-0.04, y1=0.15, mount=oak)
    w.ring((0, 0.215, 0.15), 0.044, 0.005, silver, seg=12)
    bolt(s, gold, "ring", silver, 0.02)
    mag(s, oak, gold, "box")


def radio_dish(s):
    w = s.part("Waffe")
    white, red, steel = M("e9e6dc", 0.5, 0.2), M("c23b2e", 0.5, 0.2), M("6c727e", 0.4, 0.8)
    fx = s.fx("7cff5a", glow=1.2)
    grip(w, steel, white)
    w.box((0, 0.075, 0.042), (0.056, 0.33, 0.085), white)
    w.box((0, 0.02, 0.046), (0.06, 0.09, 0.05), fx)
    w.beam((0, -0.09, 0.055), (0, -0.4, 0.055), 0.022, steel)
    for i in range(3):
        y = -0.14 - i * 0.09
        w.beam((0, y, 0.055), (0, y - 0.045, -0.06), 0.008, red)
        w.beam((0, y - 0.045, -0.06), (0, y - 0.09, 0.055), 0.008, red)
    w.beam((0, -0.1, 0.005), (0, -0.4, -0.065), 0.01, steel)
    w.box((0, -0.42, -0.005), (0.042, 0.03, 0.15), red)
    w.box((0, 0.37, 0.03), (0.046, 0.2, 0.038), steel)
    barrel(w, steel, 0.012, 0.24, 0.93)
    for i, y in enumerate((0.55, 0.65, 0.75, 0.85)):
        w.box((0, y, 0.048), (0.11 - i * 0.022, 0.008, 0.008), red if i % 2 else white)
        for x in (-1, 1):
            w.ico((x * (0.055 - i * 0.011), y, 0.048), 0.008, fx)
    w.spike((0, 0.9, 0.048), (0, 0.98, 0.048), 0.022, red, seg=3)
    # Schuessel auf dem Zielfernrohr, dreht sich
    scope(w, steel, fx, y0=-0.05, y1=0.14, r=0.02, front=0.03, mount=white)
    dish = s.part("T_dish", parent="Waffe", origin=(0, -0.13, 0.13))
    dish.beam((0, -0.13, 0.08), (0, -0.13, 0.13), 0.01, steel)
    dish.cyl((0, -0.13, 0.155), 0.014, 0.03, white, seg=12, top_radius=0.075)
    dish.ring((0, -0.13, 0.17), 0.075, 0.004, red, axis="Z", seg=14)
    dish.beam((0, -0.13, 0.16), (0, -0.13, 0.205), 0.005, steel)
    dish.ico((0, -0.13, 0.205), 0.01, fx)
    bolt(s, steel, "disc", red, 0.011)
    mag(s, red, white, "stack")


def desert_rose(s):
    w = s.part("Waffe")
    sand, clay, fx = M("d9b48c", 0.8, 0.1), M("8a4a3a", 0.7, 0.1), s.fx("e8607a", glow=0.6)
    green = M("5c7a52", 0.7, 0.1)
    grip(w, clay, sand)
    w.prism([(-0.09, 0.0), (0.22, 0.0), (0.26, 0.045), (0.2, 0.085), (-0.09, 0.085)], 0.05, sand)
    w.tube([(0, -0.08, 0.05), (0, -0.2, 0.075), (0, -0.33, 0.04), (0, -0.43, 0.06)], 0.022, green, seg=6, taper=0.8)
    w.tube([(0, -0.09, 0.012), (0, -0.22, -0.045), (0, -0.34, -0.085), (0, -0.43, -0.07)], 0.017, green, seg=6)
    w.box((0, -0.43, -0.005), (0.04, 0.03, 0.17), clay)
    for y, z in ((-0.16, 0.085), (-0.27, 0.075), (-0.2, -0.04), (-0.37, -0.092)):
        for x in (-1, 1):
            w.spike((0, y, z), (x * 0.035, y - 0.025, z + 0.012), 0.006, sand)
    # Blueten am Gehaeuse
    for x, y in ((-0.028, 0.06), (0.028, 0.14), (0.028, -0.03)):
        for i in range(5):
            a = i * 2 * PI / 5
            w.spike((x, y, 0.045), (x * 1.25, y + math.cos(a) * 0.035, 0.045 + math.sin(a) * 0.035), 0.012, fx, seg=3)
    w.prism([(0.26, 0.012), (0.46, 0.032), (0.46, 0.056), (0.26, 0.068)], 0.046, clay)
    barrel(w, clay, 0.012)
    for i in range(6):
        y = 0.52 + i * 0.055
        a = i * 2.3
        w.spike((0, y, 0.048), (math.cos(a) * 0.045, y - 0.02, 0.048 + math.sin(a) * 0.045), 0.006, sand, seg=3)
    # grosse Bluete an der Muendung, oeffnet sich beim Schuss
    for name, ang in (("T_petalU", 0.0), ("T_petalR", PI / 2), ("T_petalD", PI), ("T_petalL", 3 * PI / 2)):
        ux, uz = math.sin(ang), math.cos(ang)
        base = (ux * 0.012, 0.88, 0.048 + uz * 0.012)
        p = s.part(name, parent="Waffe", origin=base)
        p.spike(base, (ux * 0.07, 0.975, 0.048 + uz * 0.07), 0.028, fx, seg=3)
        p.spike(base, (math.sin(ang + 0.78) * 0.045, 0.945, 0.048 + math.cos(ang + 0.78) * 0.045), 0.018, sand, seg=3)
    w.cyl((0, 0.93, 0.048), 0.016, 0.06, sand, seg=8, axis="Y")
    scope(w, sand, fx, mount=clay)
    bolt(s, clay, "ball", fx, 0.016)
    mag(s, sand, fx, "orb")


def mycelium(s):
    w = s.part("Waffe")
    bark, cream, fx = M("4a372a", 0.9, 0.0), M("e7dcc0", 0.8, 0.0), s.fx("a46cff", glow=1.3)
    cap = M("b5452f", 0.6, 0.0)
    grip(w, bark, cream)
    w.tube([(0, -0.09, 0.042), (0, 0.06, 0.045), (0, 0.24, 0.042)], 0.043, bark, seg=7, taper=0.85)
    w.tube([(0, -0.09, 0.045), (0, -0.2, 0.02), (0, -0.3, 0.035), (0, -0.43, -0.01)], 0.038, bark, seg=6, taper=1.4)
    for i in range(4):
        y = -0.15 - i * 0.075
        w.tube([(0.028, y, 0.05), (0.045, y - 0.04, 0.015), (0.03, y - 0.09, -0.02)], 0.006, fx, seg=4)
        w.tube([(-0.028, y - 0.03, 0.04), (-0.045, y - 0.05, 0.0), (-0.03, y - 0.1, -0.015)], 0.006, fx, seg=4)
    w.tube([(0, 0.24, 0.035), (0, 0.38, 0.03), (0, 0.5, 0.045)], 0.03, bark, seg=6, taper=0.6)
    barrel(w, bark, 0.014, 0.45, 0.93, seg=6)
    w.tube([(math.cos(i * 0.9) * 0.02, 0.45 + i * 0.033, 0.048 + math.sin(i * 0.9) * 0.02) for i in range(15)],
           0.005, fx, seg=3)

    def shroom(y, z, h, r, x=0.0, up=1):
        w.cyl((x, y, z + up * h / 2), r * 0.3, h, cream, seg=6)
        w.cyl((x, y, z + up * (h + r * 0.25)), r if up > 0 else r * 0.3, r * 0.7, cap, seg=9, top_radius=r * 0.3 if up > 0 else r)

    shroom(0.3, 0.06, 0.04, 0.036)
    shroom(0.4, 0.055, 0.075, 0.044)
    shroom(0.49, 0.055, 0.03, 0.026)
    shroom(0.68, 0.06, 0.025, 0.02)
    shroom(-0.33, 0.06, 0.035, 0.03)
    shroom(0.93, 0.06, 0.03, 0.032)
    for i in range(5):
        w.cyl((0.03, -0.02 + i * 0.05, 0.015 + (i % 2) * 0.02), 0.022, 0.009, cap, seg=7, top_radius=0.01)
    w.cyl((0, 0.93, 0.048), 0.02, 0.06, cream, seg=8, top_radius=0.028, axis="Y")
    scope(w, bark, fx, r=0.028, seg=7, mount=cream)
    w.cyl((0, 0.02, 0.182), 0.022, 0.016, cap, seg=8, top_radius=0.006)
    bolt(s, bark, "disc", cap, 0.016)
    mag(s, cream, cap, "canister")


def coral_reef(s):
    w = s.part("Waffe")
    teal, coral, pink = M("0f6b72", 0.4, 0.3), M("ff6f59", 0.6, 0.0), M("ffa6c0", 0.6, 0.0)
    fx = s.fx("18b6b0", glow=0.7)
    yellow = M("ffd34d", 0.4, 0.2)
    grip(w, teal, coral)
    w.prism([(-0.09, 0.0), (0.24, 0.0), (0.24, 0.085), (-0.09, 0.085)], 0.052, fx)
    w.prism([(-0.4, -0.085), (-0.25, -0.02), (-0.09, 0.0), (-0.09, 0.075), (-0.28, 0.06), (-0.4, 0.075)], 0.042, teal)
    w.ico((0, -0.41, -0.005), 0.058, coral, squash=1.4, jitter=0.18, seed=2)

    def branch(a, d, r):
        a = Vector(a)
        d = Vector(d)
        w.tube([a, a + d * 0.6, a + d], r, coral, seg=4, taper=0.6)
        w.tube([a + d * 0.55, a + d * 0.55 + Vector((d.y * 0.4, -d.z * 0.3, d.y * 0.2 + 0.03))], r * 0.7, pink, seg=4)
        w.ico(a + d, r * 1.3, pink)

    branch((0, -0.33, 0.055), (0.02, -0.03, 0.09), 0.01)
    branch((0, -0.24, -0.02), (-0.02, -0.04, -0.075), 0.009)
    branch((0.02, -0.37, 0.02), (0.06, -0.03, 0.03), 0.009)
    branch((-0.02, -0.18, 0.06), (-0.05, -0.04, 0.05), 0.008)
    w.prism([(0.24, 0.005), (0.5, 0.025), (0.5, 0.058), (0.24, 0.072)], 0.048, teal)
    for x, y in ((0.02, 0.29), (-0.022, 0.34), (0.018, 0.45), (-0.02, 0.48)):
        w.ico((x, y, 0.06), 0.022, pink if y > 0.4 else coral, jitter=0.25, seed=int(y * 90))
    barrel(w, teal, 0.014, 0.49, 0.9)
    branch((0, 0.58, 0.055), (0.015, 0.05, 0.07), 0.008)
    branch((0, 0.68, 0.04), (-0.02, 0.06, -0.06), 0.007)
    for i in range(8):
        a = i * PI / 4
        w.spike((math.cos(a) * 0.016, 0.89, 0.048 + math.sin(a) * 0.016),
                (math.cos(a) * 0.052, 0.975, 0.048 + math.sin(a) * 0.052), 0.008, pink if i % 2 else coral)
    for name, y, z in (("T_fishA", 0.66, 0.048), ("T_fishB", 0.76, 0.048)):
        f = s.part(name, parent="Waffe", origin=(0, y, z))
        f.spike((0.062, y, z), (0.062, y + 0.035, z), 0.014, yellow, seg=4)
        f.spike((0.062, y, z), (0.062, y - 0.025, z), 0.014, yellow, seg=4)
        f.prism([(y - 0.018, z), (y - 0.04, z + 0.018), (y - 0.04, z - 0.018)], 0.004, coral, x=0.062)
    scope(w, teal, yellow, mount=coral)
    bolt(s, coral, "ball", pink, 0.017)
    mag(s, teal, coral, "curve")


def pendulum(s):
    w = s.part("Waffe")
    walnut, brass, steel = M("42261a", 0.5, 0.1), M("c79b3d", 0.25, 0.95), M("5d626c", 0.3, 0.9)
    fx = s.fx("caa04a", rough=0.15, metal=0.9, glow=0.8)
    grip(w, walnut, brass)
    w.box((0, 0.075, 0.042), (0.048, 0.33, 0.085), brass)
    for y, r in ((-0.02, 0.042), (0.09, 0.03), (0.16, 0.038)):
        for x in (-0.028, 0.028):
            w.ring((x, y, 0.04), r, 0.006, steel, axis="X", seg=8, sides=3)
            for i in range(6):
                a = i * PI / 3
                w.box((x, y + math.cos(a) * (r + 0.008), 0.04 + math.sin(a) * (r + 0.008)), (0.006, 0.01, 0.01), steel)
            w.cyl((x, y, 0.04), 0.01, 0.01, fx, seg=8, axis="X")
    # Standuhr-Schaft mit Zifferblatt
    w.prism([(-0.09, 0.0), (-0.09, 0.075), (-0.22, 0.07), (-0.22, 0.0)], 0.04, walnut)
    w.cyl((0, -0.3, 0.015), 0.09, 0.044, walnut, seg=16, axis="X")
    for x in (-0.024, 0.024):
        w.cyl((x, -0.3, 0.015), 0.07, 0.004, fx, seg=16, axis="X")
        w.ring((x, -0.3, 0.015), 0.074, 0.007, brass, axis="X", seg=12, sides=3)
        for i in range(4):
            a = i * PI / 2
            w.box((x * 1.15, -0.3 + math.cos(a) * 0.056, 0.015 + math.sin(a) * 0.056), (0.003, 0.006, 0.006), walnut)
        w.beam((x * 1.2, -0.3, 0.015), (x * 1.2, -0.3, 0.06), 0.005, walnut)
        w.beam((x * 1.2, -0.3, 0.015), (x * 1.2, -0.265, 0.01), 0.005, walnut)
    w.box((0, -0.42, 0.015), (0.04, 0.09, 0.09), walnut)
    w.prism([(0.24, 0.01), (0.46, 0.025), (0.46, 0.06), (0.24, 0.075)], 0.046, walnut)
    barrel(w, steel, 0.014)
    for y in (0.5, 0.74, 0.9):
        w.ring((0, y, 0.048), 0.019, 0.007, brass, seg=10)
    w.box((0, 0.6, 0.033), (0.02, 0.03, 0.012), brass)
    pend = s.part("T_pendulum", parent="Waffe", origin=(0, 0.6, 0.035))
    pend.beam((0, 0.6, 0.035), (0, 0.6, -0.095), 0.006, steel)
    pend.cyl((0, 0.6, -0.11), 0.033, 0.012, fx, seg=12, axis="Y")
    pend.spike((0, 0.6, -0.14), (0, 0.6, -0.17), 0.008, brass)
    w.cyl((0, 0.945, 0.048), 0.022, 0.05, brass, seg=12, axis="Y")
    scope(w, brass, fx, r=0.024, seg=12, mount=steel)
    for y in (-0.03, 0.12):
        w.ring((0, y, 0.15), 0.028, 0.004, walnut, seg=12)
    bolt(s, steel, "ring", brass, 0.019)
    mag(s, brass, walnut, "drum")


def solar_sail(s):
    w = s.part("Waffe")
    carbon, gold, fx = M("191b22", 0.4, 0.5), M("e0b54a", 0.2, 0.95), s.fx("d8d0f0", rough=0.1, metal=0.9, glow=0.5)
    grip(w, carbon, gold)
    w.prism([(-0.09, 0.0), (0.24, 0.02), (0.24, 0.07), (-0.09, 0.085)], 0.042, carbon)
    # Segel als Schaft: grosses Dreieck zwischen zwei Masten
    w.beam((0, -0.09, 0.06), (0, -0.47, 0.11), 0.01, gold)
    w.beam((0, -0.09, 0.02), (0, -0.47, -0.11), 0.01, gold)
    w.beam((0, -0.45, 0.11), (0, -0.45, -0.11), 0.01, gold)
    w.prism([(-0.14, 0.04), (-0.445, 0.1), (-0.41, 0.0), (-0.445, -0.095)], 0.006, fx)
    # Segel unter dem Lauf, vor der linken Hand
    w.beam((0, 0.45, 0.04), (0, 0.82, -0.075), 0.007, gold)
    w.prism([(0.47, 0.035), (0.9, 0.035), (0.8, -0.068)], 0.005, fx)
    w.box((0, 0.37, 0.033), (0.036, 0.16, 0.026), carbon)
    barrel(w, gold, 0.009)
    w.beam((0, 0.24, 0.07), (0, 0.9, 0.055), 0.004, carbon)
    for x in (-1, 1):
        w.beam((x * 0.01, 0.9, 0.048), (x * 0.075, 0.97, 0.048), 0.005, gold)
        w.plate([(x * 0.012, 0.9), (x * 0.072, 0.968), (x * 0.012, 0.955)], 0.004, fx, z=0.048)
    scope(w, carbon, fx, r=0.018, front=0.03, back=0.026, mount=gold)
    bolt(s, gold, "cube", fx, 0.012)
    mag(s, carbon, gold, "wedge")


def prism_spectrum(s):
    w = s.part("Waffe")
    white, black = M("f4f4f8", 0.2, 0.4), M("101014", 0.3, 0.4)
    fx = s.fx("ffffff", rough=0.05, metal=0.3, glow=1.0)
    grip(w, black, white)
    w.prism([(-0.09, 0.0), (0.24, 0.0), (0.24, 0.085), (-0.09, 0.085)], 0.046, white)
    w.box((0, 0.075, 0.042), (0.05, 0.26, 0.012), fx)
    # Schaft als grosses Dreieck
    w.prism([(-0.09, 0.055), (-0.09, 0.08), (-0.45, -0.075), (-0.43, -0.095)], 0.03, white)
    w.prism([(-0.09, 0.0), (-0.09, 0.022), (-0.43, -0.07), (-0.43, -0.095)], 0.03, white)
    w.beam((0, -0.43, -0.095), (0, -0.4, 0.085), 0.02, white)
    w.beam((0, -0.4, 0.085), (0, -0.09, 0.07), 0.016, white)
    w.prism([(-0.13, 0.055), (-0.36, 0.06), (-0.385, -0.05), (-0.22, 0.015)], 0.008, black)
    # dreieckiger Lauf
    w.cyl((0, 0.375, 0.04), 0.036, 0.27, black, seg=3, axis="Y")
    w.cyl((0, 0.72, 0.048), 0.018, 0.44, white, seg=3, axis="Y")
    p = s.part("T_prism", parent="Waffe", origin=(0, 0.6, 0.048))
    p.cyl((0, 0.6, 0.048), 0.048, 0.06, fx, seg=3, axis="Y")
    p.cyl((0, 0.8, 0.048), 0.038, 0.04, fx, seg=3, axis="Y")
    w.cyl((0, 0.945, 0.048), 0.04, 0.05, fx, seg=3, top_radius=0.012, axis="Y")
    w.box((0, 0.06, 0.102), (0.018, 0.14, 0.036), black)
    w.cyl((0, 0.06, 0.15), 0.043, 0.19, black, seg=3, axis="Y")
    w.cyl((0, 0.175, 0.15), 0.048, 0.04, fx, seg=3, axis="Y")
    w.cyl((0, -0.055, 0.15), 0.036, 0.04, white, seg=3, axis="Y")
    bolt(s, white, "cube", fx, 0.014)
    mag(s, black, fx, "wedge")


def bamboo(s):
    w = s.part("Waffe")
    cane, node, leaf = M("a9c158", 0.45, 0.05), M("6f7f2c", 0.6, 0.05), M("3f9140", 0.7, 0.0)
    fx = s.fx("8fae45", glow=0.45)
    rope = M("8a5a34", 0.95, 0.0)
    grip(w, rope, node)

    def culm(a, b, r, joints):
        a, b = Vector(a), Vector(b)
        w.tube([a, b], r, fx, seg=6)
        for i in range(joints + 1):
            p = a.lerp(b, i / joints)
            d = (b - a).normalized() * 0.007
            w.tube([p - d, p + d], r * 1.18, node, seg=6)

    culm((0, -0.09, 0.043), (0, 0.24, 0.043), 0.04, 3)
    culm((0, -0.43, 0.065), (0, -0.09, 0.055), 0.022, 3)
    culm((0, -0.43, -0.075), (0, -0.09, 0.012), 0.018, 3)
    culm((0, -0.43, -0.095), (0, -0.43, 0.09), 0.024, 2)
    culm((0, 0.24, 0.032), (0, 0.53, 0.032), 0.03, 2)
    culm((0, 0.5, 0.048), (0, 0.96, 0.048), 0.018, 4)
    culm((0.03, 0.38, 0.055), (0.03, 0.72, 0.055), 0.008, 3)
    for y, z in ((-0.09, 0.043), (0.22, 0.04), (0.53, 0.035), (-0.3, 0.06)):
        for i in (0, 2):
            w.ring((0, y + i * 0.011, z), 0.042 if y > -0.2 and y < 0.4 else 0.027, 0.005, rope, seg=8, sides=3)
    leaves = s.part("T_leaves", parent="Waffe", origin=(0.03, 0.72, 0.055))
    for dx, dy, dz in ((0.07, 0.06, 0.02), (0.055, -0.01, 0.06), (0.04, 0.09, -0.035)):
        a = Vector((0.03, 0.72, 0.055))
        tip = a + Vector((dx, dy, dz))
        mid = a.lerp(tip, 0.45)
        side = Vector((0, 0.016, 0.006))
        leaves.loft([a, a, a], [mid + side, mid + Vector((0.004, 0, 0.004)), mid - side], leaf)
        leaves.spike(mid, tip, 0.015, leaf, seg=3)
    culm((0, -0.08, 0.15), (0, 0.2, 0.15), 0.028, 3)
    w.cyl((0, 0.2, 0.15), 0.03, 0.006, node, seg=8, axis="Y")
    for y in (-0.03, 0.13):
        w.box((0, y, 0.105), (0.018, 0.022, 0.045), rope)
    bolt(s, node, "disc", rope, 0.012)
    mag(s, cane, rope, "canister")


def windmill(s):
    w = s.part("Waffe")
    stone, roof, wood = M("d8cdb4", 0.9, 0.0), M("9b3c2e", 0.7, 0.0), M("6b4426", 0.8, 0.0)
    cloth = M("f4efe2", 0.9, 0.0)
    fx = s.fx("d9a93c", rough=0.8, metal=0.0, glow=0.5)
    grip(w, wood, roof)
    w.prism([(-0.09, 0.0), (0.24, 0.0), (0.24, 0.07), (0.075, 0.11), (-0.09, 0.07)], 0.05, stone)
    w.prism([(-0.1, 0.066), (0.075, 0.108), (0.25, 0.066), (0.25, 0.078), (0.075, 0.122), (-0.1, 0.078)], 0.066, roof)
    for y in (-0.03, 0.06, 0.15):
        for x in (-0.027, 0.027):
            w.box((x, y, 0.035), (0.004, 0.026, 0.034), wood)
            w.box((x * 1.06, y, 0.035), (0.003, 0.016, 0.022), fx)
    # Schaft aus Brettern mit Getreidegarbe
    for i, z in enumerate((0.058, 0.026, -0.008)):
        w.beam((0, -0.09, z - i * 0.004), (0, -0.42, z - i * 0.028), 0.029, wood)
    w.box((0, -0.43, -0.005), (0.048, 0.032, 0.16), stone)
    for x in (-1, 1):
        for i in range(5):
            w.spike((x * 0.022, -0.2 - i * 0.012, -0.03), (x * 0.03, -0.3 - i * 0.025, 0.09 - i * 0.008), 0.009, fx, seg=3)
        w.box((x * 0.024, -0.215, 0.0), (0.012, 0.014, 0.07), roof)
    w.box((0, 0.37, 0.028), (0.05, 0.22, 0.045), stone)
    barrel(w, wood, 0.016, 0.45, 0.94)
    for y in (0.55, 0.66):
        w.ring((0, y, 0.048), 0.019, 0.006, roof, seg=10)
    hub = (0, 0.8, 0.048)
    sails = s.part("T_sails", parent="Waffe", origin=hub)
    sails.cyl(hub, 0.026, 0.05, roof, seg=8, axis="Y")
    for i in range(4):
        a = i * PI / 2
        d = Vector((math.cos(a), 0, math.sin(a)))
        q = Vector((-d.z, 0, d.x))
        o = Vector(hub)
        sails.beam(o, o + d * 0.14, 0.008, wood)
        rot = Matrix((d, Vector((0, 1, 0)), q)).transposed()
        sails.box(o + d * 0.088 + q * 0.022, (0.092, 0.004, 0.036), cloth, rot)
        for k in range(4):
            sails.box(o + d * (0.05 + k * 0.026) + q * 0.022, (0.004, 0.007, 0.04), wood, rot)
    w.cyl((0, 0.95, 0.048), 0.024, 0.04, stone, seg=8, axis="Y")
    scope(w, wood, fx, y0=-0.05, y1=0.15, mount=roof, z=0.165)
    bolt(s, wood, "ball", roof)
    mag(s, fx, wood, "box")


def submarine(s):
    w = s.part("Waffe")
    hull, rivet, brass = M("46544f", 0.55, 0.5), M("8d9a93", 0.4, 0.8), M("b98a3a", 0.35, 0.9)
    fx = s.fx("0b3d2a", glow=1.2)
    red = M("a8362c", 0.6, 0.1)
    grip(w, hull, brass)
    w.cyl((0, 0.075, 0.04), 0.047, 0.33, hull, seg=10, axis="Y")
    for y in (-0.08, 0.075, 0.23):
        w.ring((0, y, 0.04), 0.049, 0.006, rivet, seg=10)
    for y in (-0.03, 0.03, 0.13):
        for x in (-1, 1):
            w.ring((x * 0.047, y, 0.042), 0.017, 0.005, brass, axis="X", seg=9)
            w.cyl((x * 0.046, y, 0.042), 0.015, 0.006, fx, seg=9, axis="X")
    w.cyl((0, -0.26, 0.025), 0.018, 0.34, hull, seg=10, top_radius=0.047, axis="Y")
    w.cyl((0, -0.44, 0.025), 0.006, 0.02, brass, seg=8, axis="Y")
    for name in (1, -1):
        w.prism([(-0.33, 0.025), (-0.42, 0.025 + name * 0.1), (-0.445, 0.025 + name * 0.1), (-0.41, 0.025)], 0.008, red)
        w.plate([(0.012 * name, -0.33), (0.085 * name, -0.43), (0.015 * name, -0.41)], 0.008, red, z=0.025)
    prop = s.part("T_prop", parent="Waffe", origin=(0, -0.462, 0.025))
    prop.cyl((0, -0.46, 0.025), 0.012, 0.022, brass, seg=8, axis="Y")
    for i in range(3):
        a = i * 2 * PI / 3
        d = Vector((math.cos(a), 0, math.sin(a)))
        rot = Matrix((d, Vector((0, 1, 0)), Vector((-d.z, 0, d.x)))).transposed() @ Matrix.Rotation(0.6, 3, "X")
        prop.box(Vector((0, -0.462, 0.025)) + d * 0.035, (0.05, 0.004, 0.026), brass, rot)
    # Torpedorohr unter dem Vorderschaft und Deck
    w.cyl((0, 0.38, 0.035), 0.033, 0.28, hull, seg=10, axis="Y")
    barrel(w, hull, 0.02, 0.52, 0.91)
    for y in (0.53, 0.66, 0.79):
        w.ring((0, y, 0.048), 0.023, 0.006, rivet, seg=10)
    w.box((0, 0.7, 0.078), (0.008, 0.4, 0.014), rivet)
    w.cyl((0, 0.935, 0.048), 0.034, 0.06, brass, seg=10, axis="Y")
    w.cyl((0, 0.967, 0.048), 0.022, 0.008, red, seg=10, top_radius=0.012, axis="Y")
    # Periskop als Zielfernrohr
    w.box((0, -0.03, 0.12), (0.022, 0.03, 0.07), hull)
    w.cyl((0, 0.05, 0.158), 0.022, 0.19, hull, seg=10, axis="Y")
    w.box((0, 0.165, 0.163), (0.05, 0.05, 0.062), brass)
    w.box((0, 0.192, 0.163), (0.036, 0.006, 0.042), fx)
    w.cyl((0, -0.06, 0.158), 0.031, 0.035, brass, seg=10, axis="Y")
    bolt(s, brass, "ring", red, 0.02)
    mag(s, hull, brass, "drum")


def genome(s):
    w = s.part("Waffe")
    white, grey = M("eef2f6", 0.25, 0.3), M("7b8496", 0.4, 0.6)
    fx = s.fx("2ee6c5", glow=1.4)
    mag_m = s.fx("e0409a", glow=1.4, second=True)
    grip(w, grey, white)
    w.prism([(-0.09, 0.0), (0.2, 0.0), (0.25, 0.042), (0.2, 0.085), (-0.09, 0.085)], 0.046, white)
    w.box((0, 0.05, 0.042), (0.05, 0.2, 0.022), grey)
    for i in range(6):
        w.box((0, -0.03 + i * 0.034, 0.042), (0.054, 0.012, 0.016), fx if i % 2 else mag_m)

    def helix(part, y0, y1, r, z, turns, thick, steps):
        for phase, m in ((0.0, white), (PI, grey)):
            part.tube([(math.cos(phase + turns * 2 * PI * i / steps) * r, y0 + (y1 - y0) * i / steps,
                        z + math.sin(phase + turns * 2 * PI * i / steps) * r) for i in range(steps + 1)], thick, m, seg=3)
        for i in range(1, steps, 2):
            a = turns * 2 * PI * i / steps
            y = y0 + (y1 - y0) * i / steps
            d = Vector((math.cos(a) * r, 0, math.sin(a) * r))
            c = Vector((0, y, z))
            part.beam(c, c + d, thick * 0.9, fx)
            part.beam(c, c - d, thick * 0.9, mag_m)

    helix(w, -0.09, -0.43, 0.06, 0.0, 1.0, 0.012, 16)
    w.box((0, -0.445, 0.0), (0.04, 0.022, 0.155), white)
    w.cyl((0, 0.37, 0.035), 0.022, 0.26, grey, seg=8, axis="Y")
    w.cyl((0, 0.37, 0.025), 0.034, 0.18, white, seg=8, axis="Y")
    barrel(w, grey, 0.008, 0.46, 0.94)
    h = s.part("T_helix", parent="Waffe", origin=(0, 0.7, 0.048))
    helix(h, 0.49, 0.91, 0.043, 0.048, 2.0, 0.008, 22)
    w.cyl((0, 0.93, 0.048), 0.02, 0.045, white, seg=10, axis="Y")
    w.ring((0, 0.96, 0.048), 0.022, 0.006, fx, seg=10)
    # Mikroskop-Optik
    scope(w, white, fx, y0=-0.04, y1=0.14, r=0.022, mount=grey)
    for x in (-1, 1):
        w.cyl((x * 0.032, 0.02, 0.15), 0.012, 0.018, grey, seg=10, axis="X")
    bolt(s, grey, "ball", mag_m, 0.016)
    mag(s, white, fx, "canister")


def fireworks(s):
    w = s.part("Waffe")
    red, blue, gold = M("d62839", 0.45, 0.2), M("1e3a8a", 0.45, 0.2), M("f2c14e", 0.25, 0.9)
    paper, stick = M("f7ead0", 0.9, 0.0), M("b9884f", 0.8, 0.0)
    fx = s.fx("ffcf3a", glow=1.4)
    grip(w, blue, gold)
    w.box((0, 0.075, 0.042), (0.052, 0.33, 0.085), blue)
    for y in (-0.02, 0.09, 0.19):
        w.box((0, y, 0.042), (0.056, 0.032, 0.089), fx)
    # Raketenstab als Schaft, hinten eine Rakete quer
    w.beam((0, -0.09, 0.045), (0, -0.45, 0.03), 0.024, stick)
    w.beam((0, -0.09, 0.008), (0, -0.33, -0.05), 0.016, stick)
    w.cyl((0, -0.36, -0.02), 0.042, 0.15, red, seg=10)
    w.cyl((0, -0.36, 0.085), 0.052, 0.06, gold, seg=10, top_radius=0.001)
    for z in (-0.06, 0.02):
        w.ring((0, -0.36, z), 0.044, 0.006, paper, axis="Z", seg=10)
    w.spike((0, -0.36, -0.095), (0.0, -0.37, -0.135), 0.018, fx, seg=6)
    # Rohrbuendel
    for x, z, y1, m in ((-0.022, 0.03, 0.68, red), (0.022, 0.03, 0.6, gold), (0.0, 0.062, 0.93, blue), (0.0, 0.012, 0.52, paper)):
        w.cyl((x, (0.24 + y1) / 2, z), 0.019, y1 - 0.24, m, seg=8, axis="Y")
        w.spike((x, y1, z), (x, y1 + 0.05, z), 0.024, red if m != red else gold, seg=8)
    for y in (0.3, 0.46):
        w.ring((0, y, 0.035), 0.047, 0.007, paper, seg=12)
    w.cyl((0, 0.945, 0.062), 0.022, 0.05, gold, seg=8, top_radius=0.038, axis="Y")
    fuse = s.part("T_fuse", parent="Waffe", origin=(0, -0.09, 0.085))
    fuse.tube([(0, -0.09, 0.08), (0, -0.14, 0.115), (0.015, -0.17, 0.1), (0.012, -0.2, 0.135)], 0.004, paper, seg=4)
    fuse.ico((0.012, -0.203, 0.14), 0.011, fx)
    scope(w, red, fx, mount=gold)
    for y in (0.0, 0.09):
        w.ring((0, y, 0.15), 0.028, 0.004, gold, seg=10)
    bolt(s, gold, "spike", red, 0.018)
    mag(s, red, gold, "drum")


def monsoon(s):
    w = s.part("Waffe")
    navy, steel, lac = M("18304a", 0.3, 0.5), M("93a6ba", 0.2, 0.85), M("c0303a", 0.25, 0.3)
    fx = s.fx("4d86b8", rough=0.05, metal=0.5, glow=0.7)
    bam = M("8d6b3f", 0.6, 0.1)
    grip(w, bam, steel)
    w.prism([(-0.09, 0.0), (0.24, 0.0), (0.24, 0.085), (-0.09, 0.085)], 0.052, navy)
    w.box((0, 0.075, 0.04), (0.056, 0.27, 0.045), fx)
    # Schirmgriff als Schaft
    w.tube([(0, -0.09, 0.045), (0, -0.2, 0.04), (0, -0.3, 0.035), (0, -0.37, 0.03), (0, -0.42, 0.005), (0, -0.435, -0.045),
            (0, -0.41, -0.085), (0, -0.365, -0.09), (0, -0.34, -0.06)], 0.022, bam, seg=7)
    w.ring((0, -0.12, 0.043), 0.026, 0.007, steel, seg=10)
    w.tube([(0, -0.14, 0.04), (0, -0.25, 0.005), (0, -0.3, -0.01)], 0.006, lac, seg=4)
    # Regenrinne
    for x in (-1, 1):
        w.plate([(x * 0.012, 0.24), (x * 0.04, 0.24), (x * 0.032, 0.56), (x * 0.01, 0.56)], 0.008, steel, z=0.028)
    w.box((0, 0.39, 0.022), (0.03, 0.3, 0.02), navy)
    barrel(w, steel, 0.012)
    # halb offener Schirm vor der Muendung
    n = 8
    for i in range(n):
        a, b = 2 * PI * i / n, 2 * PI * (i + 1) / n
        tip = Vector((0, 0.87, 0.048))
        pa = Vector((math.cos(a) * 0.085, 0.76, 0.048 + math.sin(a) * 0.085))
        pb = Vector((math.cos(b) * 0.085, 0.76, 0.048 + math.sin(b) * 0.085))
        pm = (pa + pb) / 2 * 0.9 + Vector((0, 0.079, 0.0048))
        w.loft([tip, tip, tip], [pa, pm, pb], lac if i % 2 else navy)
        w.beam(tip, pa, 0.004, bam)
    w.cyl((0, 0.93, 0.048), 0.018, 0.07, lac, seg=8, axis="Y")
    scope(w, navy, fx, mount=steel)
    w.cyl((0, 0.2, 0.182), 0.046, 0.03, lac, seg=10, top_radius=0.008, axis="Z")
    bolt(s, steel, "drop", fx)
    mag(s, navy, fx, "box")


SKINS = [aurora, orbital_rail, event_horizon, comet, thunderhead, anglerfish, blue_whale, caldera, crevasse,
         satellite, hourglass, cathedral, radio_dish, desert_rose, mycelium, coral_reef, pendulum, solar_sail,
         prism_spectrum, bamboo, windmill, submarine, genome, fireworks, monsoon]
