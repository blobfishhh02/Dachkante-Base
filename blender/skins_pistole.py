"""25 eigene Modelle fuer die Desert Eagle (Aufbau siehe weapon_skins.py).

Masse wie im Original: Schlitten y -0.07..0.245, z 0.035..0.105, Muendung (0, 0.247, 0.072).
"""
import math

from mathutils import Matrix

from weapon_skins import M

BLACK = M("14151a", 0.7)
DARK = M("2a2d35", 0.45, 0.5)
STEEL = M("aeb4c0", 0.3, 0.85)
CHROME = M("e4e8f0", 0.12, 0.95)
BRASS = M("c89b3c", 0.3, 0.85)
COPPER = M("b8663a", 0.35, 0.85)
GOLD = M("f0c040", 0.2, 0.9)
WHITE = M("f2f0e8", 0.55)
RED = M("c8262e", 0.45, 0.1)
WOOD = M("7a4a26", 0.7)


def rx(deg):
    return Matrix.Rotation(math.radians(deg), 3, "X")


def ry(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Y")


def rz(deg):
    return Matrix.Rotation(math.radians(deg), 3, "Z")


def base(s, grip, panel=None, frame=DARK, plate=DARK, guard=DARK, trigger=STEEL):
    """Griff, Abzug, Magazin und Rahmen; gibt (Waffe, Schlitten, Magazin) zurueck."""
    w = s.part("Waffe")
    w.pistol_grip(grip, panel)
    w.pistol_trigger(guard, trigger)
    if frame:
        w.prism([(-0.065, 0.005), (0.2, 0.005), (0.21, 0.034), (-0.065, 0.034)], 0.038, frame)
    m = s.part("Magazin")
    m.prism([(-0.062, -0.094), (-0.022, -0.094), (0.004, 0.0), (-0.036, 0.0)], 0.026, STEEL)
    m.box((0, -0.043, -0.1), (0.04, 0.066, 0.012), plate)
    return w, s.part("Schlitten"), m


def sights(p, mat, z=0.111):
    p.box((0, 0.22, z), (0.008, 0.016, 0.012), mat)
    for x in (-0.012, 0.012):
        p.box((x, -0.055, z + 0.001), (0.009, 0.014, 0.014), mat)


def jukebox(s):
    body, gold = M("8c1f4a", 0.35, 0.2), GOLD
    w, sl, m = base(s, body, gold, plate=gold)
    fx = s.fx("1a0d2e", glow=1.0)
    sl.box((0, 0.085, 0.058), (0.046, 0.31, 0.046), body)
    # Rundbogen ueber dem Heck wie bei einer Musikbox
    for y in (-0.062, -0.042, -0.022):
        sl.ring((0, y, 0.082), 0.036, 0.007, gold if y != -0.042 else fx, axis="Y", arc=180, seg=10, sides=5)
    sl.box((0, -0.042, 0.09), (0.05, 0.04, 0.026), fx)
    for x in (-0.026, 0.026):
        sl.tube([(x, 0.01, 0.045), (x, 0.01, 0.092), (x, 0.03, 0.102), (x, 0.21, 0.102), (x, 0.235, 0.075)],
                0.006, fx, seg=6)
    for i in range(5):
        sl.box((0, 0.08 + i * 0.028, 0.085), (0.03, 0.008, 0.012), gold)
    sl.cyl((0, 0.246, 0.068), 0.019, 0.016, gold, seg=12, axis="Y")
    d = s.part("T_disc", parent="Waffe", origin=(0.031, 0.075, 0.02))
    d.cyl((0.031, 0.075, 0.02), 0.026, 0.004, BLACK, seg=14, axis="X")
    d.cyl((0.034, 0.075, 0.02), 0.009, 0.003, fx, seg=10, axis="X")
    d.box((0.0345, 0.075, 0.037), (0.001, 0.003, 0.012), WHITE)


def toaster(s):
    chrome, knob = CHROME, BLACK
    w, sl, m = base(s, knob, M("d04a3a", 0.5), frame=knob)
    fx = s.fx("ff6a1a", glow=1.5)
    # kurzer, hoher Toaster hinten, Rohr vorne
    sl.prism([(-0.072, 0.035), (0.15, 0.035), (0.162, 0.06), (0.162, 0.11), (0.14, 0.128), (-0.05, 0.128),
              (-0.072, 0.11)], 0.056, chrome)
    for x in (-0.013, 0.013):
        sl.box((x, 0.045, 0.129), (0.012, 0.15, 0.003), BLACK)
    for x in (-0.029, 0.029):
        for i in range(5):
            sl.box((x, 0.0 + i * 0.026, 0.07), (0.003, 0.012, 0.045), fx)
    sl.cyl((0, 0.2, 0.072), 0.018, 0.09, chrome, seg=12, axis="Y")
    sl.cyl((0, 0.245, 0.072), 0.022, 0.012, BLACK, seg=12, axis="Y")
    sl.box((0, -0.077, 0.095), (0.022, 0.012, 0.01), knob)
    sl.box((0, -0.072, 0.075), (0.005, 0.005, 0.055), DARK)
    bread, crust = M("f0c878", 0.9), M("a86828", 0.9)
    for name, x in (("T_toast_a", -0.013), ("T_toast_b", 0.013)):
        t = s.part(name, parent="Schlitten", origin=(x, 0.045, 0.11))
        t.box((x, 0.045, 0.115), (0.009, 0.075, 0.04), bread)
        t.cyl((x, 0.028, 0.135), 0.022, 0.009, bread, seg=10, axis="X")
        t.cyl((x, 0.062, 0.135), 0.022, 0.009, bread, seg=10, axis="X")
        t.box((x, 0.045, 0.158), (0.01, 0.038, 0.005), crust)


def steam(s):
    fx = s.fx("b8663a", rough=0.35, metal=0.8, glow=1.0)
    w, sl, m = base(s, WOOD, BRASS, frame=DARK, plate=BRASS, trigger=BRASS)
    sl.cyl((0, 0.005, 0.078), 0.038, 0.14, fx, seg=12, axis="Y")          # Kessel
    for y in (-0.065, -0.02, 0.035, 0.075):
        sl.ring((0, y, 0.078), 0.039, 0.0045, BRASS, seg=12)
    sl.cyl((0, 0.155, 0.062), 0.019, 0.17, DARK, seg=10, axis="Y")        # Lauf
    sl.cyl((0, 0.245, 0.064), 0.027, 0.02, BRASS, seg=8, axis="Y")
    sl.tube([(0, -0.03, 0.11), (0, -0.03, 0.14), (0, 0.06, 0.14), (0, 0.075, 0.12), (0, 0.11, 0.08)],
            0.008, COPPER, seg=6)
    sl.cyl((0, -0.05, 0.125), 0.009, 0.03, BRASS, seg=8)                  # Schornstein
    sl.cyl((0, -0.05, 0.145), 0.016, 0.012, BRASS, seg=8, top_radius=0.02)
    sl.cyl((-0.041, 0.02, 0.085), 0.024, 0.008, BRASS, seg=14, axis="X")  # Manometer
    sl.cyl((-0.046, 0.02, 0.085), 0.019, 0.003, WHITE, seg=14, axis="X")
    n = s.part("T_needle", parent="Schlitten", origin=(-0.049, 0.02, 0.085))
    n.box((-0.049, 0.02, 0.093), (0.002, 0.003, 0.018), RED)
    for x in (-0.03, 0.03):
        sl.cyl((x, 0.115, 0.098), 0.008, 0.09, COPPER, seg=8, axis="Y")
    p = s.part("T_piston", parent="Schlitten", origin=(0, 0.13, 0.098))
    for x in (-0.03, 0.03):
        p.cyl((x, 0.18, 0.098), 0.0045, 0.06, CHROME, seg=6, axis="Y")
    p.box((0, 0.213, 0.098), (0.075, 0.01, 0.012), BRASS)


def typewriter(s):
    body = M("23443a", 0.4, 0.3)
    w, sl, m = base(s, body, BLACK, frame=body)
    fx = s.fx("2a2420", rough=0.7, glow=0.6)
    sl.prism([(-0.07, 0.035), (0.235, 0.035), (0.245, 0.085), (0.09, 0.09), (0.04, 0.072), (-0.07, 0.07)],
             0.044, body)
    for i in range(6):                                                    # runde Tasten an beiden Seiten
        for row, (z, off) in enumerate(((0.062, 0.0), (0.045, 0.016))):
            y = -0.05 + i * 0.033 + off
            for x in (-0.027, 0.027):
                sl.cyl((x, y, z), 0.008, 0.01, CHROME, seg=6, axis="X")
                sl.cyl((x * 1.22, y, z), 0.0055, 0.003, WHITE, seg=5, axis="X")
    sl.box((0, 0.165, 0.092), (0.03, 0.12, 0.004), fx)                    # Farbband
    for i in range(5):                                                    # Typenhebel
        a = -40 + i * 20
        sl.beam((0, 0.12, 0.085), (math.sin(math.radians(a)) * 0.045, 0.085, 0.108), 0.0035, STEEL)
    sl.cyl((0, 0.247, 0.072), 0.014, 0.012, BLACK, seg=8, axis="Y")
    c = s.part("T_carriage", parent="Schlitten", origin=(0, 0.0, 0.11))
    c.cyl((0, -0.005, 0.116), 0.022, 0.11, BLACK, seg=12, axis="X")
    for x in (-0.063, 0.063):
        c.cyl((x, -0.005, 0.116), 0.016, 0.016, CHROME, seg=10, axis="X")
    c.box((0, -0.02, 0.148), (0.075, 0.003, 0.05), WHITE, rx(14))         # Papier
    for i in range(3):
        c.box((0, -0.0235, 0.14 + i * 0.011), (0.055, 0.002, 0.003), BLACK, rx(14))
    c.beam((0.072, -0.005, 0.116), (0.085, 0.03, 0.13), 0.005, CHROME)    # Zeilenhebel


def koi(s):
    stone, orange = M("4a5560", 0.85), M("ff7a1f", 0.45, 0.1)
    w, sl, m = base(s, stone, M("2f8c6a", 0.6), frame=M("1d3d52", 0.5), plate=stone)
    fx = s.fx("1f8fb0", rough=0.1, glow=0.5)
    # Fischkoerper als Schlitten
    ring = lambda y, rx_, rz_, z: [(rx_ * math.cos(a * math.pi / 4), y, z + rz_ * math.sin(a * math.pi / 4))
                                   for a in range(8)]
    shape = [(-0.075, 0.008, 0.012, 0.072), (-0.03, 0.022, 0.03, 0.072), (0.07, 0.031, 0.042, 0.075),
             (0.18, 0.028, 0.036, 0.072), (0.245, 0.016, 0.022, 0.072)]
    for i in range(len(shape) - 1):
        a, b = shape[i], shape[i + 1]
        sl.loft(ring(*a), ring(*b), orange if i != 1 else WHITE)
    for x, y, z, r in ((0.012, 0.09, 0.108, 0.02), (-0.018, 0.14, 0.098, 0.018), (0.02, 0.03, 0.095, 0.014)):
        sl.ico((x, y, z), r, RED if y > 0.05 else WHITE, squash=0.6)
    for x in (-0.026, 0.026):
        sl.ico((x, 0.2, 0.082), 0.008, WHITE)
        sl.ico((x * 1.22, 0.202, 0.082), 0.0045, BLACK)
        sl.plate([(x * 0.9, 0.08), (x * 2.3, 0.04), (x * 1.0, 0.13)], 0.004, orange, z=0.052)
        sl.beam((x * 0.4, 0.235, 0.062), (x * 1.5, 0.262, 0.04), 0.003, GOLD)   # Barteln
    sl.prism([(0.02, 0.11), (0.12, 0.112), (0.035, 0.145), (0.0, 0.138)], 0.006, orange)
    t = s.part("T_tail", parent="Schlitten", origin=(0, -0.068, 0.072))
    t.prism([(-0.065, 0.072), (-0.125, 0.135), (-0.108, 0.072), (-0.125, 0.012)], 0.006, orange)
    t.prism([(-0.095, 0.072), (-0.12, 0.118), (-0.11, 0.072)], 0.008, WHITE)
    w.plate([(-0.045, 0.1), (-0.04, 0.17), (0.04, 0.17), (0.045, 0.1)], 0.006, fx, z=0.012)   # Teich
    for x, y in ((0.032, 0.12), (-0.03, 0.15)):
        w.cyl((x, y, 0.018), 0.017, 0.003, M("3fae4a", 0.7), seg=8)


def vending(s):
    body = M("d8343c", 0.4, 0.15)
    w, sl, m = base(s, BLACK, body, frame=body)
    fx = s.fx("101828", rough=0.2, glow=1.0)
    sl.box((0, 0.075, 0.075), (0.05, 0.29, 0.02), body)
    sl.box((0, -0.04, 0.095), (0.05, 0.065, 0.07), body)                  # Bedienfeld hinten
    sl.box((0, 0.2, 0.095), (0.05, 0.05, 0.07), body)
    sl.box((0, 0.085, 0.133), (0.052, 0.285, 0.012), WHITE)               # Dach
    sl.box((0, 0.085, 0.048), (0.05, 0.285, 0.026), body)
    for y in (0.022, 0.172):
        for x in (-0.022, 0.022):
            sl.box((x, y, 0.096), (0.004, 0.004, 0.066), CHROME)
    for x in (-0.027, 0.027):
        sl.box((x, 0.2, 0.108), (0.002, 0.036, 0.022), fx)                # Anzeige
        for i in range(3):
            sl.cyl((x, 0.188 + i * 0.013, 0.082), 0.0045, 0.004, GOLD, seg=8, axis="X")
        sl.box((x, -0.04, 0.11), (0.002, 0.008, 0.024), BLACK)            # Muenzschlitz
        sl.box((x, -0.04, 0.074), (0.002, 0.045, 0.016), BLACK)
    sl.cyl((0, 0.246, 0.072), 0.016, 0.026, CHROME, seg=10, axis="Y")
    for i, col in enumerate(("2fb8e8", "ffd23f", "5ad04a", "b04ae8")):
        y = 0.043 + i * 0.037
        c = s.part(f"T_can_{i}", parent="Schlitten", origin=(0, y, 0.103))
        c.cyl((0, y, 0.103), 0.015, 0.036, M(col, 0.3, 0.6), seg=10)
        c.cyl((0, y, 0.123), 0.013, 0.004, CHROME, seg=10)
        c.box((0.015, y, 0.103), (0.002, 0.008, 0.022), WHITE)


def clockwork(s):
    fx = s.fx("c89b3c", rough=0.3, metal=0.85, glow=0.8)
    w, sl, m = base(s, M("3a2418", 0.6), BRASS, frame=BRASS, plate=BRASS, trigger=BRASS)
    # Skelett-Schlitten: nur Streben, dazwischen das Raederwerk
    sl.box((0, 0.085, 0.04), (0.042, 0.31, 0.01), fx)
    sl.box((0, 0.085, 0.103), (0.016, 0.31, 0.01), fx)
    for y in (-0.062, 0.015, 0.155, 0.232):
        for x in (-0.017, 0.017):
            sl.box((x, y, 0.072), (0.006, 0.012, 0.06), BRASS)
        sl.box((0, y, 0.1), (0.04, 0.012, 0.008), BRASS)
    sl.cyl((0, 0.19, 0.072), 0.012, 0.11, STEEL, seg=8, axis="Y")
    sl.ring((0, 0.247, 0.072), 0.016, 0.005, BRASS, seg=12)
    sl.cyl((0, -0.079, 0.08), 0.006, 0.03, STEEL, seg=6, axis="Y")        # Aufzugschluessel
    sl.ring((0, -0.1, 0.092), 0.013, 0.004, BRASS, axis="X", seg=10)
    sl.ring((0, -0.1, 0.068), 0.013, 0.004, BRASS, axis="X", seg=10)

    def gear(name, x, y, z, r, teeth, mat):
        g = s.part(name, parent="Schlitten", origin=(x, y, z))
        g.ring((x, y, z), r, 0.0055, mat, axis="X", seg=14)
        for i in range(teeth):
            a = 2 * math.pi * i / teeth
            g.box((x, y + math.cos(a) * (r + 0.006), z + math.sin(a) * (r + 0.006)), (0.008, 0.008, 0.008), mat,
                  rx(math.degrees(a)))
        for i in range(2):
            g.box((x, y, z), (0.004, 0.006, r * 2), mat, rx(i * 90 + 45))
        g.cyl((x, y, z), 0.006, 0.014, STEEL, seg=8, axis="X")

    gear("T_gear_a", 0.012, 0.062, 0.072, 0.027, 10, BRASS)
    gear("T_gear_b", -0.008, 0.115, 0.082, 0.018, 8, COPPER)
    gear("T_gear_c", 0.014, -0.025, 0.074, 0.02, 9, GOLD)


def tesla(s):
    body = M("31344a", 0.4, 0.6)
    w, sl, m = base(s, M("1c1c24", 0.8), COPPER, frame=body, plate=COPPER)
    fx = s.fx("5a7aff", glow=2.0)
    sl.box((0, 0.04, 0.052), (0.044, 0.23, 0.034), body)
    sl.cyl((0, 0.155, 0.072), 0.011, 0.19, STEEL, seg=8, axis="Y")
    for i in range(7):                                                    # Kupferwicklung am Lauf
        sl.ring((0, 0.085 + i * 0.022, 0.072), 0.02, 0.0045, COPPER, seg=10, sides=3)
    sl.ring((0, 0.245, 0.072), 0.028, 0.008, CHROME, seg=14)
    sl.cyl((0, -0.03, 0.105), 0.016, 0.08, WHITE, seg=10)                 # Turmspule
    for i in range(5):
        sl.ring((0, -0.03, 0.082 + i * 0.014), 0.018, 0.0035, COPPER, axis="Z", seg=10, sides=3)
    sl.ring((0, -0.03, 0.155), 0.028, 0.011, CHROME, axis="Z", seg=14, sides=6)
    sl.ico((0, -0.03, 0.165), 0.017, fx)
    for x in (-0.024, 0.024):
        sl.box((x, 0.03, 0.055), (0.004, 0.13, 0.008), fx)
        sl.spike((x * 0.5, 0.215, 0.09), (x * 1.6, 0.265, 0.108), 0.004, CHROME)


def cactus(s):
    green = M("3f8f4a", 0.75)
    fx = s.fx("4aa050", rough=0.8, glow=1.0)
    w, sl, m = base(s, M("c06a3a", 0.85), M("9a4a28", 0.85), frame=M("c06a3a", 0.85), plate=M("9a4a28", 0.85))
    sl.cyl((0, 0.085, 0.07), 0.033, 0.3, fx, seg=10, axis="Y")
    sl.ico((0, 0.232, 0.07), 0.031, green, squash=1.0)
    sl.ico((0, -0.065, 0.07), 0.032, green)
    sl.cyl((0, 0.262, 0.072), 0.012, 0.012, BLACK, seg=8, axis="Y")
    # Seitenarme wie ein Saguaro
    sl.tube([(0.02, 0.03, 0.078), (0.058, 0.033, 0.085), (0.062, 0.04, 0.135)], 0.015, green, seg=8)
    sl.ico((0.062, 0.04, 0.137), 0.015, green)
    sl.tube([(-0.02, 0.12, 0.06), (-0.05, 0.123, 0.062), (-0.053, 0.13, 0.103)], 0.012, green, seg=8)
    sl.ico((-0.053, 0.13, 0.104), 0.012, green)
    needle = M("f4ecd0", 0.6)
    for i in range(7):
        y = -0.04 + i * 0.042
        for k in range(5):
            a = math.radians(k * 72 + i * 31)
            bx, bz = math.cos(a) * 0.031, math.sin(a) * 0.031
            sl.spike((bx, y, 0.07 + bz), (bx * 1.55, y + 0.006, 0.07 + bz * 1.55), 0.0022, needle, seg=3)
    fl = s.part("T_flower", parent="Schlitten", origin=(0.062, 0.04, 0.152))
    for k in range(6):
        a = math.radians(k * 60)
        fl.spike((0.062, 0.04, 0.152), (0.062 + math.cos(a) * 0.026, 0.04 + math.sin(a) * 0.026, 0.163), 0.009,
                 M("ff4d94", 0.5), seg=4)
    fl.ico((0.062, 0.04, 0.156), 0.008, M("ffd23f", 0.5))


def duck(s):
    yellow, orange = M("ffd21f", 0.3), M("ff7a14", 0.35)
    w, sl, m = base(s, M("2a8fd8", 0.35), WHITE, frame=M("2a8fd8", 0.35), plate=orange, trigger=orange)
    fx = s.fx("bfe8ff", rough=0.05, glow=0.4)
    sl.ico((0, 0.01, 0.075), 0.044, yellow, squash=0.85)                  # Bauch
    sl.ico((0, 0.075, 0.072), 0.037, yellow, squash=0.85)
    sl.spike((0, -0.02, 0.08), (0, -0.095, 0.125), 0.028, yellow, seg=6)  # Buerzel
    sl.cyl((0, 0.155, 0.068), 0.022, 0.12, yellow, seg=10, axis="Y")
    for x in (-0.042, 0.042):
        sl.prism([(-0.045, 0.09), (0.045, 0.092), (0.03, 0.062), (-0.03, 0.058)], 0.008, yellow, x=x)
    sl.ring((0, 0.215, 0.07), 0.026, 0.007, fx, seg=12)
    h = s.part("T_head", parent="Schlitten", origin=(0, 0.09, 0.095))
    h.ico((0, 0.12, 0.125), 0.035, yellow)
    h.cyl((0, 0.098, 0.1), 0.017, 0.03, yellow, seg=8)
    h.prism([(0.145, 0.128), (0.195, 0.12), (0.192, 0.113), (0.145, 0.116)], 0.028, orange)
    h.prism([(0.145, 0.113), (0.184, 0.104), (0.145, 0.103)], 0.022, orange)
    for x in (-0.026, 0.026):
        h.ico((x, 0.138, 0.137), 0.0075, BLACK)
        h.ico((x * 1.18, 0.141, 0.14), 0.0028, WHITE)


def projector(s):
    body = M("5c6068", 0.4, 0.7)
    w, sl, m = base(s, M("3a2a20", 0.7), body, frame=body)
    fx = s.fx("14141a", rough=0.4, glow=1.0)
    sl.box((0, 0.015, 0.068), (0.048, 0.17, 0.064), body)
    sl.cyl((0, 0.145, 0.07), 0.024, 0.09, DARK, seg=12, axis="Y")
    sl.cyl((0, 0.205, 0.07), 0.029, 0.04, BRASS, seg=12, axis="Y")
    sl.cyl((0, 0.24, 0.072), 0.035, 0.03, DARK, seg=12, top_radius=0.04, axis="Y")
    sl.cyl((0, 0.256, 0.072), 0.026, 0.003, M("9ad8ff", 0.05, 0.9, 0.6), seg=12, axis="Y")
    for x in (-0.026, 0.026):
        sl.box((x, 0.015, 0.064), (0.003, 0.15, 0.022), fx)               # Filmstreifen
    for y, z in ((-0.045, 0.158), (0.055, 0.148)):
        sl.beam((0, y * 0.5, 0.095), (0, y, z), 0.008, body)
    sl.beam((0.02, -0.07, 0.07), (0.05, -0.07, 0.045), 0.005, CHROME)     # Kurbel
    for name, y, z, r in (("T_reel_a", -0.045, 0.158, 0.043), ("T_reel_b", 0.055, 0.148, 0.032)):
        reel = s.part(name, parent="Schlitten", origin=(0, y, z))
        for x in (-0.009, 0.009):
            reel.ring((x, y, z), r, 0.0045, CHROME, axis="X", seg=16)
            for i in range(3):
                reel.box((x, y, z), (0.003, 0.008, r * 2), CHROME, rx(i * 60))
        reel.cyl((0, y, z), r * 0.55, 0.014, BLACK, seg=14, axis="X")
        reel.cyl((0, y, z), 0.007, 0.028, BRASS, seg=8, axis="X")


def microscope(s):
    white, black = M("dfe4ea", 0.3, 0.3), M("1a1c22", 0.4, 0.4)
    w, sl, m = base(s, black, white, frame=white, plate=black)
    fx = s.fx("40d890", glow=1.0)
    sl.box((0, 0.0, 0.056), (0.044, 0.14, 0.042), white)
    sl.tube([(0, -0.055, 0.07), (0, -0.07, 0.11), (0, -0.04, 0.14), (0, 0.03, 0.142)], 0.014, white, seg=8)
    sl.cyl((0, 0.075, 0.12), 0.019, 0.1, white, seg=10, axis="Y")         # Tubus
    sl.beam((0, 0.03, 0.135), (0, -0.045, 0.172), 0.024, black)           # Okular
    sl.beam((0, -0.045, 0.172), (0, -0.068, 0.184), 0.032, black)
    for x in (-0.03, 0.03):
        sl.cyl((x, -0.025, 0.07), 0.018, 0.014, black, seg=12, axis="X")  # Stellrad
        sl.cyl((x * 1.35, -0.025, 0.07), 0.009, 0.01, CHROME, seg=8, axis="X")
    sl.box((0, 0.15, 0.045), (0.056, 0.1, 0.008), black)                  # Objekttisch
    sl.cyl((0, 0.15, 0.051), 0.016, 0.004, fx, seg=12)                    # Petrischale
    sl.cyl((0, 0.205, 0.08), 0.009, 0.075, STEEL, seg=8, axis="Y")
    t = s.part("T_turret", parent="Schlitten", origin=(0, 0.135, 0.092))
    t.cyl((0, 0.14, 0.092), 0.026, 0.016, STEEL, seg=12, axis="Y")
    for i, col in enumerate((GOLD, RED, M("3a7ad8", 0.3, 0.6))):
        a = math.radians(90 + i * 120)
        x, z = math.cos(a) * 0.02, 0.092 + math.sin(a) * 0.02
        t.cyl((x, 0.17, z), 0.009, 0.045, CHROME, seg=8, axis="Y")
        t.cyl((x, 0.168, z), 0.0098, 0.008, col, seg=8, axis="Y")
        t.cyl((x, 0.198, z), 0.0055, 0.012, black, seg=8, axis="Y")


def espresso(s):
    cream, steel = M("e8dcc4", 0.3, 0.2), M("c8ccd4", 0.18, 0.95)
    w, sl, m = base(s, M("2a1a10", 0.6), M("5a3418", 0.6), frame=steel, plate=BLACK)
    fx = s.fx("8a4a1e", rough=0.15, glow=0.5)
    sl.box((0, 0.015, 0.072), (0.054, 0.17, 0.066), steel)
    sl.box((0, 0.015, 0.11), (0.06, 0.18, 0.008), cream)
    for x in (-0.028, 0.028):
        sl.box((x, 0.015, 0.072), (0.002, 0.13, 0.042), cream)
    sl.cyl((0, 0.13, 0.072), 0.027, 0.05, steel, seg=12, axis="Y")        # Bruehkopf
    sl.cyl((0, 0.175, 0.072), 0.022, 0.035, BLACK, seg=12, axis="Y")
    sl.cyl((0, 0.22, 0.072), 0.012, 0.055, steel, seg=8, axis="Y")
    sl.cyl((0, 0.248, 0.072), 0.018, 0.01, steel, seg=10, axis="Y")
    sl.tube([(0.02, 0.09, 0.09), (0.055, 0.11, 0.085), (0.06, 0.15, 0.06), (0.055, 0.17, 0.035)], 0.005,
            steel, seg=6)                                                  # Dampfduese
    cup = M("fbfaf6", 0.25)
    sl.cyl((0, 0.055, 0.138), 0.022, 0.046, cup, seg=12, top_radius=0.03)
    sl.cyl((0, 0.055, 0.162), 0.026, 0.002, fx, seg=12)
    sl.ring((0.034, 0.055, 0.142), 0.012, 0.0045, cup, axis="Y", seg=10)
    sl.cyl((0, 0.055, 0.115), 0.036, 0.004, cup, seg=12)
    sl.cyl((-0.032, -0.02, 0.078), 0.019, 0.007, BLACK, seg=12, axis="X")
    sl.cyl((-0.036, -0.02, 0.078), 0.015, 0.002, cream, seg=12, axis="X")
    n = s.part("T_needle", parent="Schlitten", origin=(-0.038, -0.02, 0.078))
    n.box((-0.038, -0.02, 0.084), (0.002, 0.003, 0.013), RED)
    sl.box((0, -0.082, 0.085), (0.016, 0.03, 0.014), BLACK)


def pinball(s):
    side = M("1c2a7a", 0.3, 0.3)
    w, sl, m = base(s, side, M("ffcc22", 0.4), frame=side, plate=M("ffcc22", 0.4))
    fx = s.fx("ff2e6a", glow=1.2)
    sl.prism([(-0.07, 0.035), (0.245, 0.035), (0.245, 0.068), (-0.07, 0.098)], 0.066, side)   # schraeger Tisch
    for i in range(6):
        y = -0.045 + i * 0.048
        sl.box((0, y, 0.0975 - (y + 0.07) * 0.095), (0.022, 0.024, 0.004), fx, rx(-5.4))
    for x in (-0.034, 0.034):
        sl.tube([(x, -0.07, 0.112), (x, 0.19, 0.088), (x * 0.6, 0.238, 0.084), (0, 0.248, 0.086)], 0.0042,
                CHROME, seg=5)
    for x, y in ((0.018, 0.11), (-0.018, 0.145), (0.012, 0.19)):
        z = 0.098 - (y + 0.07) * 0.095
        sl.cyl((x, y, z + 0.008), 0.011, 0.016, WHITE, seg=10)
        sl.cyl((x, y, z + 0.019), 0.015, 0.007, RED, seg=10)
    sl.box((0, -0.082, 0.14), (0.078, 0.014, 0.086), side)                # Rueckwand
    sl.box((0, -0.0745, 0.142), (0.064, 0.002, 0.06), fx)
    for x in (-0.03, 0.0, 0.03):
        sl.ico((x, -0.082, 0.19), 0.01, GOLD)
    sl.cyl((0, 0.247, 0.064), 0.012, 0.01, BLACK, seg=8, axis="Y")
    for name, x, a in (("T_flip_l", -0.026, 34), ("T_flip_r", 0.026, -34)):
        f = s.part(name, parent="Schlitten", origin=(x, 0.0, 0.1))
        d = 1 if x < 0 else -1
        f.beam((x, 0.0, 0.102), (x + d * 0.02, 0.035, 0.099), 0.01, WHITE)
        f.cyl((x, 0.0, 0.103), 0.007, 0.012, RED, seg=8)
    b = s.part("T_ball", parent="Schlitten", origin=(0, 0.062, 0.104))
    b.ico((0, 0.062, 0.104), 0.015, CHROME)


def lavalamp(s):
    alu = M("9aa0b0", 0.22, 0.9)
    w, sl, m = base(s, M("2c1a3a", 0.6), alu, frame=alu, plate=alu)
    fx = s.fx("5a1f8c", rough=0.05, glow=1.3)
    sl.cyl((0, -0.045, 0.074), 0.027, 0.055, alu, seg=12, top_radius=0.04, axis="Y")
    sl.cyl((0, 0.055, 0.074), 0.04, 0.145, fx, seg=14, top_radius=0.022, axis="Y")    # Glaskolben
    sl.cyl((0, 0.145, 0.074), 0.023, 0.035, alu, seg=12, top_radius=0.015, axis="Y")
    sl.cyl((0, 0.2, 0.072), 0.012, 0.08, alu, seg=10, axis="Y")
    sl.cyl((0, 0.245, 0.072), 0.02, 0.016, alu, seg=10, top_radius=0.015, axis="Y")
    sl.box((0, 0.08, 0.04), (0.02, 0.17, 0.012), alu)
    for x in (-0.008, 0.008):
        sl.box((x, -0.05, 0.12), (0.006, 0.012, 0.016), alu)
    sl.box((0, 0.2, 0.09), (0.005, 0.012, 0.014), alu)


def beehive(s):
    straw, dark = M("e0a832", 0.75), M("4a2c10", 0.8)
    fx = s.fx("f0a010", rough=0.15, glow=1.0)
    w, sl, m = base(s, dark, straw, frame=dark, plate=straw)
    for i, (y, r) in enumerate(((-0.062, 0.028), (-0.038, 0.042), (-0.012, 0.052), (0.014, 0.052),
                                (0.04, 0.043), (0.063, 0.031))):
        sl.ring((0, y, 0.088), r * 0.72, r * 0.3, straw, axis="Y", seg=10, sides=4)
    sl.cyl((0, 0.0, 0.088), 0.03, 0.13, dark, seg=10, axis="Y")
    sl.cyl((0, 0.15, 0.066), 0.027, 0.175, fx, seg=6, axis="Y")           # Wabenlauf
    for y in (0.1, 0.17, 0.238):
        sl.cyl((0, y, 0.066), 0.03, 0.01, dark, seg=6, axis="Y")
    for x, y in ((0.012, 0.11), (-0.016, 0.16), (0.008, 0.215)):
        sl.spike((x, y, 0.042), (x, y, 0.012 if y > 0.18 else 0.02), 0.006, fx, seg=6)   # Honigtropfen
    for name, pos in (("T_bee_a", (0.065, 0.0, 0.12)), ("T_bee_b", (-0.06, 0.07, 0.1))):
        b = s.part(name, parent="Schlitten", origin=(0, 0.02, 0.088))
        x, y, z = pos
        b.ico(pos, 0.011, M("ffd21f", 0.6))
        b.ico((x, y - 0.011, z), 0.008, BLACK)
        b.ico((x, y + 0.011, z), 0.0075, BLACK)
        for side in (-1, 1):
            b.plate([(x, y), (x + side * 0.018, y - 0.01), (x + side * 0.016, y + 0.008)], 0.0015, WHITE, z=z + 0.012)


def lighthouse(s):
    white = WHITE
    fx = s.fx("e8e4dc", rough=0.6, glow=1.0)
    rock = M("5a5e66", 0.95)
    w, sl, m = base(s, rock, M("3a3e46", 0.95), frame=rock, plate=rock)
    sl.ico((0, -0.035, 0.066), 0.038, rock, squash=0.75, jitter=0.18, seed=4)
    sl.ico((0, 0.03, 0.058), 0.033, rock, squash=0.7, jitter=0.2, seed=9)
    sl.cyl((0, 0.13, 0.068), 0.03, 0.22, fx, seg=12, top_radius=0.018, axis="Y")   # liegender Turm = Lauf
    sl.ring((0, 0.235, 0.069), 0.022, 0.0055, RED, seg=12)
    sl.cyl((0, 0.248, 0.072), 0.011, 0.008, BLACK, seg=8, axis="Y")
    # Turm mit Laterne
    sl.cyl((0, -0.025, 0.11), 0.024, 0.065, white, seg=10, top_radius=0.018)
    sl.cyl((0, -0.025, 0.105), 0.023, 0.018, RED, seg=10, top_radius=0.0215)
    sl.cyl((0, -0.025, 0.145), 0.028, 0.006, DARK, seg=10)
    for k in range(6):
        a = math.radians(k * 60)
        sl.box((math.cos(a) * 0.018, -0.025 + math.sin(a) * 0.018, 0.162), (0.003, 0.003, 0.03), DARK)
    sl.cyl((0, -0.025, 0.181), 0.027, 0.02, RED, seg=10, top_radius=0.003)
    sl.ico((0, -0.025, 0.196), 0.005, BRASS)
    lamp = s.part("T_lamp", parent="Schlitten", origin=(0, -0.025, 0.162))
    lamp.ico((0, -0.025, 0.162), 0.011, M("ffe27a", 0.2, 0.0, 3.0))
    lamp.box((0, 0.0, 0.162), (0.006, 0.03, 0.012), M("ffe27a", 0.2, 0.0, 2.0))


def radiotube(s):
    bake = M("5a2a18", 0.35, 0.1)
    w, sl, m = base(s, bake, M("d8c090", 0.5), frame=bake, plate=bake)
    fx = s.fx("ff8a2a", rough=0.05, glow=1.6)
    sl.box((0, 0.065, 0.056), (0.052, 0.27, 0.042), bake)
    for i in range(3):
        y = -0.03 + i * 0.062
        sl.cyl((0, y, 0.083), 0.022, 0.012, BRASS, seg=12)
        sl.cyl((0, y, 0.118), 0.018, 0.058, fx, seg=10)
        sl.ico((0, y, 0.147), 0.018, fx, squash=0.8)
        sl.cyl((0, y, 0.166), 0.004, 0.012, STEEL, seg=6)
    for x in (-0.028, 0.028):
        sl.cyl((x, -0.04, 0.058), 0.014, 0.008, M("e8d8a8", 0.5), seg=12, axis="X")
        sl.box((x * 1.2, -0.04, 0.064), (0.002, 0.003, 0.012), BLACK)
        for i in range(8):
            sl.box((x * 0.95, 0.05 + i * 0.012, 0.056), (0.003, 0.005, 0.028), BLACK)
        sl.beam((x, 0.19, 0.076), (x * 2.2, 0.155, 0.165), 0.004, CHROME)     # V-Antenne
        sl.ico((x * 2.2, 0.155, 0.166), 0.006, RED)
    sl.cyl((0, 0.224, 0.062), 0.016, 0.05, STEEL, seg=10, axis="Y")


def origami(s):
    paper, red = M("f4f0e4", 0.9), M("e0483c", 0.85)
    w, sl, m = base(s, red, paper, frame=M("2a3a6a", 0.85), plate=red)
    fx = s.fx("f4f0e4", rough=0.9, glow=0.2)
    tri = lambda y, wd, top, bot: [(-wd, y, 0.065), (0, y, top), (wd, y, 0.065), (0, y, bot)]
    sl.loft(tri(-0.07, 0.012, 0.085, 0.045), tri(0.03, 0.038, 0.11, 0.035), fx)
    sl.loft(tri(0.03, 0.038, 0.11, 0.035), tri(0.17, 0.022, 0.095, 0.042), fx)
    sl.loft(tri(0.17, 0.022, 0.095, 0.042), tri(0.245, 0.01, 0.084, 0.06), fx)
    sl.spike((0, 0.17, 0.085), (0, 0.215, 0.16), 0.014, paper, seg=4)     # Hals
    sl.spike((0, 0.21, 0.155), (0, 0.258, 0.132), 0.011, red, seg=3)      # Kopf
    sl.spike((0, -0.045, 0.075), (0, -0.115, 0.16), 0.018, paper, seg=4)  # Schwanz
    sl.cyl((0, 0.247, 0.072), 0.008, 0.006, BLACK, seg=6, axis="Y")
    for name, side in (("T_wing_l", -1), ("T_wing_r", 1)):
        g = s.part(name, parent="Schlitten", origin=(side * 0.02, 0.04, 0.085))
        a = [(side * 0.018, -0.02, 0.083), (side * 0.018, 0.1, 0.083), (side * 0.105, -0.045, 0.135)]
        b = [(x, y, z - 0.004) for x, y, z in a]
        g.loft(a, b, paper)
        c = [(side * 0.07, -0.032, 0.116), (side * 0.072, 0.004, 0.114), (side * 0.106, -0.046, 0.137)]
        g.loft(c, [(x, y, z - 0.008) for x, y, z in c], red)


def hydrant(s):
    red, dark = M("d8271e", 0.45, 0.15), M("8c1410", 0.5, 0.2)
    w, sl, m = base(s, M("f0c41f", 0.5), dark, frame=dark, plate=M("f0c41f", 0.5))
    fx = s.fx("1a3a5a", rough=0.1, glow=0.8)
    sl.cyl((0, 0.075, 0.072), 0.032, 0.29, red, seg=12, axis="Y")
    for y in (-0.068, -0.052, 0.14, 0.214):
        sl.cyl((0, y, 0.072), 0.04, 0.012, dark, seg=12, axis="Y")
    sl.ico((0, -0.072, 0.072), 0.032, red)
    sl.cyl((0, 0.236, 0.072), 0.038, 0.03, red, seg=8, axis="Y")
    sl.cyl((0, 0.253, 0.072), 0.018, 0.008, BLACK, seg=8, axis="Y")
    for x in (-0.045, 0.045):
        sl.cyl((x * 0.8, 0.165, 0.072), 0.022, 0.028, dark, seg=8, axis="X")
        sl.cyl((x * 1.16, 0.165, 0.072), 0.017, 0.012, M("f0c41f", 0.5), seg=6, axis="X")
        for i in range(5):                                                # Kettchen
            sl.ring((x * 1.05, 0.16 - i * 0.012, 0.047 - math.sin(i / 4 * math.pi) * 0.018), 0.0065, 0.0018,
                    STEEL, axis="X" if i % 2 else "Z", seg=8)
    sl.box((0, 0.035, 0.103), (0.018, 0.09, 0.008), fx)                   # Fuellstand
    sl.cyl((0, -0.035, 0.11), 0.009, 0.025, STEEL, seg=8)
    v = s.part("T_valve", parent="Schlitten", origin=(0, -0.035, 0.126))
    v.ring((0, -0.035, 0.128), 0.03, 0.006, M("f0c41f", 0.5), axis="Z", seg=14)
    for i in range(2):
        v.box((0, -0.035, 0.128), (0.058, 0.007, 0.005), M("f0c41f", 0.5), rz(i * 90))
    v.cyl((0, -0.035, 0.132), 0.008, 0.012, dark, seg=8)


def cassette(s):
    silver, black = M("b8bcc8", 0.3, 0.7), M("202028", 0.5, 0.3)
    w, sl, m = base(s, black, M("e86a28", 0.5), frame=black)
    fx = s.fx("08101c", rough=0.3, glow=1.4)
    sl.box((0, 0.06, 0.072), (0.04, 0.26, 0.068), silver)
    sl.box((0, 0.215, 0.072), (0.03, 0.06, 0.04), black)
    sl.box((0, 0.246, 0.072), (0.036, 0.008, 0.046), silver)
    for x in (-0.021, 0.021):
        sl.box((x, 0.05, 0.08), (0.002, 0.13, 0.044), black)              # Sichtfenster
        sl.box((x, 0.05, 0.047), (0.002, 0.15, 0.012), fx)                # Aussteuerung
        sl.box((x, 0.155, 0.085), (0.002, 0.04, 0.014), M("e86a28", 0.5))
    for i, col in enumerate((RED, silver, silver, silver)):
        sl.box((0, -0.045 + i * 0.024, 0.112), (0.028, 0.018, 0.014), col)
    for y in (0.14, 0.158, 0.176):
        sl.box((0, y, 0.108), (0.03, 0.007, 0.004), black)
    for name, y in (("T_spool_a", 0.015), ("T_spool_b", 0.085)):
        for x, tag in ((0.024, ""), (-0.024, "2")):
            p = s.part(name + tag, parent="Schlitten", origin=(x, y, 0.08))
            p.ring((x, y, 0.08), 0.017, 0.0035, WHITE, axis="X", seg=12)
            for i in range(3):
                p.box((x, y, 0.08), (0.004, 0.004, 0.028), WHITE, rx(i * 60))


def sewing(s):
    black, gold = M("16161c", 0.15, 0.5), GOLD
    w, sl, m = base(s, WOOD, M("5a3018", 0.7), frame=WOOD, plate=gold)
    fx = s.fx("d8405a", rough=0.85, glow=0.7)
    sl.box((0, 0.085, 0.047), (0.044, 0.3, 0.022), black)                 # Grundplatte
    for x in (-0.023, 0.023):
        sl.box((x, 0.085, 0.047), (0.002, 0.27, 0.005), gold)
    sl.prism([(-0.072, 0.05), (-0.03, 0.05), (-0.022, 0.12), (-0.072, 0.13)], 0.04, black)   # Saeule
    sl.tube([(0, -0.048, 0.12), (0, -0.01, 0.152), (0, 0.07, 0.158), (0, 0.15, 0.142), (0, 0.175, 0.12)],
            0.018, black, seg=8)                                           # Bogenarm
    sl.box((0, 0.183, 0.11), (0.036, 0.034, 0.046), black)
    sl.ring((0, -0.078, 0.11), 0.028, 0.007, CHROME, axis="Y", seg=14)    # Handrad
    sl.cyl((0, 0.215, 0.072), 0.012, 0.065, CHROME, seg=8, axis="Y")
    sl.cyl((0, 0.246, 0.072), 0.017, 0.01, gold, seg=8, axis="Y")
    sl.box((0, 0.07, 0.061), (0.04, 0.13, 0.008), fx)                     # Stoffbahn
    for x in (-0.019, 0.019):
        sl.box((x, 0.07, 0.146), (0.002, 0.04, 0.008), gold)
    n = s.part("T_needle", parent="Schlitten", origin=(0, 0.186, 0.088))
    n.cyl((0, 0.186, 0.087), 0.0035, 0.03, CHROME, seg=6)
    n.spike((0, 0.186, 0.073), (0, 0.186, 0.06), 0.0035, CHROME)
    sp = s.part("T_spool", parent="Schlitten", origin=(0, 0.03, 0.195))
    sp.cyl((0, 0.03, 0.198), 0.017, 0.045, M("2fb8c8", 0.8), seg=12)
    for z in (0.174, 0.222):
        sp.cyl((0, 0.03, z), 0.023, 0.006, WOOD, seg=12)
    sp.box((0.0185, 0.03, 0.198), (0.003, 0.006, 0.042), WHITE)


def disco(s):
    purple = M("6a1a8c", 0.2, 0.7)
    w, sl, m = base(s, WHITE, M("ff3aa0", 0.3), frame=purple, plate=GOLD, trigger=GOLD)
    fx = s.fx("301050", rough=0.2, glow=1.3)
    sl.prism([(-0.07, 0.035), (0.245, 0.035), (0.245, 0.072), (0.12, 0.078), (-0.07, 0.092)], 0.044, purple)
    for x in (-0.023, 0.023):
        sl.box((x, 0.085, 0.056), (0.003, 0.28, 0.028), fx)               # Tanzflaeche
    for i in range(5):                                                    # Sternenzacken
        y = 0.1 + i * 0.03
        sl.spike((0, y, 0.074), (0, y - 0.016, 0.098 - i * 0.004), 0.009, GOLD, seg=4)
    sl.ring((0, 0.247, 0.07), 0.02, 0.006, GOLD, seg=8)
    sl.cyl((0, -0.025, 0.11), 0.004, 0.03, CHROME, seg=6)
    b = s.part("T_ball", parent="Schlitten", origin=(0, -0.025, 0.162))
    b.ico((0, -0.025, 0.162), 0.043, CHROME)
    tile = (M("ff6ac0", 0.1, 0.9, 0.6), M("6ae0ff", 0.1, 0.9, 0.6), M("ffffff", 0.05, 1.0, 0.3))
    for i in range(22):                                                   # Spiegelkacheln
        zz = 1 - 2 * (i + 0.5) / 22
        r, a = math.sqrt(1 - zz * zz), i * 2.399963
        b.box((math.cos(a) * r * 0.043, -0.025 + math.sin(a) * r * 0.043, 0.162 + zz * 0.043),
              (0.01, 0.01, 0.01), tile[i % 3], rz(math.degrees(a)) @ rx(zz * 50))


def snowglobe(s):
    wood = M("8c2a2a", 0.6)
    w, sl, m = base(s, wood, GOLD, frame=wood, plate=GOLD, trigger=GOLD)
    fx = s.fx("bfe4ff", rough=0.08, glow=0.7)
    sl.box((0, 0.09, 0.05), (0.04, 0.3, 0.028), fx)                       # Eis
    sl.cyl((0, 0.195, 0.072), 0.015, 0.11, fx, seg=6, axis="Y")
    sl.ring((0, 0.247, 0.072), 0.017, 0.005, GOLD, seg=6)
    for y, side in ((0.09, 1), (0.14, -1), (0.19, 1), (0.23, -1)):        # Eiszapfen
        sl.spike((side * 0.012, y, 0.038), (side * 0.016, y, 0.008), 0.007, fx, seg=5)
    sl.cyl((0, -0.005, 0.075), 0.05, 0.026, wood, seg=14, top_radius=0.043)
    sl.ring((0, -0.005, 0.089), 0.044, 0.004, GOLD, axis="Z", seg=16)
    sl.cyl((0, -0.005, 0.09), 0.04, 0.004, WHITE, seg=14)
    green = M("1f6a3a", 0.8)
    for i in range(3):
        sl.cyl((-0.008, -0.012, 0.105 + i * 0.018), 0.022 - i * 0.005, 0.022, green, seg=7, top_radius=0.001)
    sl.ico((-0.008, -0.012, 0.148), 0.005, M("ffe27a", 0.3, 0.0, 2.0))
    sl.ico((0.018, 0.012, 0.101), 0.01, WHITE)
    sl.ico((0.018, 0.012, 0.115), 0.007, WHITE)
    sl.spike((0.018, 0.018, 0.115), (0.018, 0.03, 0.115), 0.0025, M("ff7a14", 0.6))
    # Glaskuppel nur als Rippen, damit man hineinsieht
    for a in (0, 60, 120):
        u, v = math.cos(math.radians(a)), math.sin(math.radians(a))
        pts = [(u * math.cos(math.radians(t)) * 0.044, -0.005 + v * math.cos(math.radians(t)) * 0.044,
                0.09 + math.sin(math.radians(t)) * 0.085) for t in range(0, 181, 20)]
        sl.tube(pts, 0.0016, CHROME, seg=4)
    sl.ico((0, -0.005, 0.176), 0.006, GOLD)


def dice(s):
    felt, ivory = M("14603a", 0.95), M("f6f1e0", 0.3)
    w, sl, m = base(s, M("101014", 0.3, 0.3), RED, frame=M("101014", 0.3, 0.3), plate=GOLD, trigger=GOLD)
    fx = s.fx("14603a", rough=0.9, glow=0.6)
    sl.prism([(-0.07, 0.035), (0.215, 0.035), (0.245, 0.055), (0.245, 0.09), (0.215, 0.102), (-0.07, 0.102)],
             0.046, fx)
    for x in (-0.025, 0.025):
        sl.box((x, 0.085, 0.102), (0.006, 0.31, 0.008), GOLD)
        sl.box((x, 0.085, 0.037), (0.006, 0.31, 0.006), GOLD)
    for i, y in enumerate((0.08, 0.108, 0.136)):                          # Chipstapel
        for k in range(3 - i):
            sl.cyl((0, y + i * 0.004, 0.109 + k * 0.008), 0.013, 0.0065, (RED, ivory, M("2454c8", 0.4))[(i + k) % 3],
                   seg=10)
    sl.cyl((0, 0.247, 0.072), 0.015, 0.012, GOLD, seg=8, axis="Y")
    for name, y, z, e, ang in (("T_die_a", -0.035, 0.138, 0.052, 25), ("T_die_b", 0.185, 0.128, 0.04, -18)):
        d = s.part(name, parent="Schlitten", origin=(0, y, z))
        rot = rz(ang)
        d.box((0, y, z), (e, e, e), ivory if y < 0 else RED, rot)
        pip = BLACK if y < 0 else ivory
        h, q = e / 2 + 0.0008, e * 0.26
        faces = [((1, 0, 0), [(0, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)]), ((-1, 0, 0), [(1, 1), (-1, -1)]),
                 ((0, 0, 1), [(1, 1), (0, 0), (-1, -1)]), ((0, -1, 0), [(1, 1), (-1, -1), (1, -1), (-1, 1)]),
                 ((0, 1, 0), [(0, 0)])]
        for axis, dots in faces:
            for u, v in dots:
                if axis[0]:
                    local, size = (axis[0] * h, u * q, v * q), (0.0016, e * 0.16, e * 0.16)
                elif axis[1]:
                    local, size = (u * q, axis[1] * h, v * q), (e * 0.16, 0.0016, e * 0.16)
                else:
                    local, size = (u * q, v * q, h), (e * 0.16, e * 0.16, 0.0016)
                p = rot @ __import__("mathutils").Vector(local)
                d.box((p.x, y + p.y, z + p.z), size, pip, rot)


SKINS = [jukebox, toaster, steam, typewriter, koi, vending, clockwork, tesla, cactus, duck, projector, microscope,
         espresso, pinball, lavalamp, beehive, lighthouse, radiotube, origami, hydrant, cassette, sewing, disco,
         snowglobe, dice]
