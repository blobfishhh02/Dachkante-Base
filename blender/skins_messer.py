"""25 eigene Messer -> models/weapons/skins/messer_NN.glb (siehe weapon_skins.py).

Koordinaten: +y Klingenrichtung, +z Ruecken, -z Schneide, x Dicke. Die Faust sitzt um y -0.07..0.046.
"""
import math

from mathutils import Matrix, Vector

from weapon_skins import M

GRIP = [(-0.07, -0.027), (0.048, -0.022), (0.048, 0.025), (-0.07, 0.02)]


def handle(b, material, width=0.027, profile=None):
    b.prism(profile or GRIP, width, material)


def bands(b, material, ys=(-0.045, -0.012, 0.022), size=0.008):
    for y in ys:
        b.box((0, y, -0.001), (0.0295, size, 0.051), material)


def blade(b, stations, material, edge, thick=0.011, bevel=0.009, x=0.0):
    """Klinge aus Querschnitten [(y, oben, unten)]: flacher Ruecken, angeschliffene Schneide unten."""
    h = thick / 2
    rings = []
    for y, top, bottom in stations:
        b0 = min(bevel, (top - bottom) * 0.6)
        rings.append([Vector((x - h, y, top)), Vector((x + h, y, top)), Vector((x + h, y, bottom + b0)),
                      Vector((x, y, bottom)), Vector((x - h, y, bottom + b0))])
    verts = [v for r in rings for v in r]
    main_faces, edge_faces = [(4, 3, 2, 1, 0)], []
    for i in range(len(rings) - 1):
        a, c = i * 5, (i + 1) * 5
        for k in range(5):
            face = (a + k, a + (k + 1) % 5, c + (k + 1) % 5, c + k)
            (edge_faces if k in (2, 3) else main_faces).append(face)
    end = (len(rings) - 1) * 5
    main_faces.append(tuple(end + k for k in range(5)))
    b.poly(verts, main_faces, material)
    b.poly(verts, edge_faces, edge)


def arc(cy, cz, r, a0, a1, n):
    """Punkte (y, z) auf einem Kreisbogen, Winkel in Grad (0 = +y, 90 = +z)."""
    return [(cy + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)),
             cz + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


# 1 Phoenix Quill: Federklinge mit gezackter Fahne, Kiel und Flammenfedern am Knauf
def phoenix(s):
    w = s.part("Waffe")
    fire = s.fx("#ff6a1a", glow=1.2)
    gold, dark = M("#ffc23c", 0.25, 0.9), M("#5a1a10", 0.6)
    handle(w, dark)
    bands(w, gold)
    top = [(0.06, 0.012), (0.10, 0.052), (0.115, 0.038), (0.165, 0.068), (0.18, 0.047), (0.24, 0.066),
           (0.255, 0.044), (0.32, 0.052), (0.39, 0.030)]
    low = [(0.34, 0.002), (0.29, -0.03), (0.28, -0.016), (0.21, -0.045), (0.20, -0.026), (0.13, -0.042),
           (0.12, -0.022), (0.06, -0.012)]
    w.prism(top + low, 0.008, fire)
    w.tube([(0, 0.045, 0), (0, 0.18, 0.008), (0, 0.30, 0.014), (0, 0.40, 0.033)], 0.008, gold, taper=0.2)
    w.ico((0, 0.052, 0.0), 0.022, gold, squash=1.3)
    for z, y in ((0.028, -0.125), (0.0, -0.14), (-0.028, -0.12)):
        w.spike((0, -0.068, z * 0.3), (0, y, z), 0.011, fire)


# 2 Kraken Hook: eingerollter Tentakel mit Saugnaepfen
def kraken(s):
    w = s.part("Waffe")
    skin_ = s.fx("#7a2f8f", rough=0.35, glow=0.0)
    belly, shell = M("#e7a0c8", 0.4), M("#1f5663", 0.4, 0.4)
    handle(w, shell)
    bands(w, belly, size=0.006)
    pts = [(0, 0.045, 0), (0, 0.12, -0.006), (0, 0.19, -0.008), (0, 0.255, 0.004), (0, 0.30, 0.032)]
    w.tube(pts, 0.022, skin_, seg=7, taper=0.55)
    curl = s.part("T_curl", parent="Waffe", origin=(0, 0.30, 0.032))
    ring = [(0, y, z) for y, z in arc(0.29, 0.075, 0.044, -77, 190, 11)]
    curl.tube(ring, 0.0122, skin_, seg=6, taper=0.2)
    for i, (y, z) in enumerate([(0.075, -0.022), (0.115, -0.026), (0.155, -0.027), (0.195, -0.026),
                                (0.232, -0.019), (0.265, -0.006)]):
        w.ring((0, y, z), 0.010 - i * 0.0008, 0.0035, belly, axis="Z", seg=6, sides=3)
    for x in (-1, 1):                                  # Muschel als Parier
        w.ico((x * 0.01, 0.05, 0.0), 0.024, shell, squash=1.2, jitter=0.15, seed=4 + x)
    w.ico((0, -0.087, -0.003), 0.022, skin_, squash=0.9)
    for x in (-0.018, 0.018):
        w.ico((x, -0.09, 0.006), 0.007, M("#ffe14a", 0.2, 0.0, 1.0))


# 3 Frost Fang: Eiszapfen mit Kristallkragen
def frost(s):
    w = s.part("Waffe")
    ice = s.fx("#8fd8ff", rough=0.08, metal=0.4, glow=0.6)
    silver, leather = M("#cfe0ee", 0.2, 0.9), M("#24384f", 0.7)
    handle(w, leather)
    bands(w, silver, ys=(-0.055, 0.03), size=0.012)
    w.spike((0, 0.048, 0), (0, 0.405, 0.012), 0.033, ice, seg=5, twist=0.4)
    for base, tip, r in (((0, 0.07, 0.012), (0, 0.185, 0.07), 0.015), ((0, 0.10, -0.012), (0, 0.19, -0.055), 0.012),
                         ((0, 0.055, 0.0), (0.0, 0.10, 0.075), 0.012), ((0, 0.055, 0), (0, 0.095, -0.062), 0.012),
                         ((0, 0.05, 0), (0.03, 0.12, 0.01), 0.01), ((0, 0.05, 0), (-0.03, 0.11, -0.01), 0.01)):
        w.spike(base, tip, r, ice, seg=4)
    w.ring((0, 0.052, 0), 0.028, 0.006, silver, axis="Y", seg=8)
    for k in range(3):
        a = math.radians(90 + k * 120)
        w.spike((0, -0.07, 0), (0.02 * math.cos(a), -0.13, 0.026 * math.sin(a)), 0.01, ice)


# 4 Marrow Fang: Knochenklinge mit Gelenkknauf
def bone(s):
    w = s.part("Waffe")
    marrow = s.fx("#e9dfc4", rough=0.7, metal=0.0, glow=0.5)
    ivory, cord = M("#d8ccae", 0.8), M("#4a2f22", 0.9)
    handle(w, ivory)
    for i in range(7):
        w.box((0, -0.05 + i * 0.014, 0), (0.0295, 0.006, 0.052), cord, Matrix.Rotation(0.25 * (-1) ** i, 3, "X"))
    prof = [(0.045, 0.022), (0.10, 0.034), (0.20, 0.024), (0.29, 0.03), (0.37, 0.058), (0.355, 0.022),
            (0.30, -0.006), (0.265, -0.034), (0.245, -0.012), (0.205, -0.04), (0.185, -0.016), (0.14, -0.042),
            (0.12, -0.018), (0.045, -0.02)]
    w.prism(prof, 0.012, marrow)
    w.tube([(0, 0.05, 0.012), (0, 0.19, 0.012), (0, 0.29, 0.016), (0, 0.355, 0.045)], 0.0085, ivory, taper=0.4)
    for z in (0.03, -0.028):
        w.ico((0, 0.05, z), 0.019, ivory)
    for z in (0.02, -0.02):
        w.ico((0, -0.093, z), 0.024, ivory)
    w.spike((0, -0.07, 0), (0, -0.1, 0), 0.014, ivory)


# 5 Hive Stinger: Wabenklinge mit Stachel und schwirrenden Fluegeln
def hive(s):
    w = s.part("Waffe")
    honey = s.fx("#ffb21f", rough=0.2, metal=0.3, glow=0.7)
    black, yellow = M("#16130f", 0.5), M("#ffd023", 0.4)
    handle(w, black)
    bands(w, yellow, ys=(-0.05, -0.02, 0.01, 0.038), size=0.012)
    r = 0.031
    for i, (y, z) in enumerate([(0.08, 0.0), (0.127, 0.022), (0.174, 0.0), (0.221, 0.022)]):
        hexa = [(y + r * math.cos(math.radians(60 * k)), z + r * math.sin(math.radians(60 * k))) for k in range(6)]
        w.prism(hexa, 0.012 - i * 0.001, honey)
        w.tube([(0, a, b) for a, b in hexa], 0.0035, black, seg=4, closed=True)
    w.spike((0, 0.245, 0.012), (0, 0.40, 0.0), 0.017, black, seg=6)
    w.ring((0, 0.265, 0.011), 0.017, 0.004, yellow, axis="Y", seg=8)
    w.ico((0, 0.052, 0.0), 0.024, black, squash=0.9)
    w.ico((0, -0.094, 0.0), 0.025, yellow)
    w.spike((0, -0.11, 0), (0, -0.145, 0), 0.011, black)
    wing = M("#cfeeff", 0.1, 0.3, 0.4)
    for name, x in (("T_wing_l", -1), ("T_wing_r", 1)):
        p = s.part(name, parent="Waffe", origin=(x * 0.012, 0.055, 0.015))
        p.plate([(x * 0.012, 0.055), (x * 0.05, 0.035), (x * 0.072, -0.005), (x * 0.052, -0.012),
                 (x * 0.018, 0.035)], 0.002, wing, z=0.018)


# 6 Mantis Reaper: Fangbein mit Dornenreihe
def mantis(s):
    w = s.part("Waffe")
    chitin = s.fx("#3fae4a", rough=0.15, metal=0.6, glow=0.3)
    dark, lime = M("#163d1f", 0.4, 0.3), M("#c6ff5a", 0.3, 0.2, 0.6)
    handle(w, dark)
    for y in (-0.048, -0.016, 0.016):
        w.ring((0, y, -0.001), 0.022, 0.0045, chitin, axis="Y", seg=8)
    w.ico((0, 0.056, 0.008), 0.024, dark, squash=1.1)
    w.tube([(0, 0.05, 0.005), (0, 0.13, 0.058), (0, 0.19, 0.076)], 0.015, chitin, seg=6, taper=0.8)
    w.ico((0, 0.195, 0.076), 0.018, dark)
    prof = [(0.19, 0.088), (0.27, 0.088), (0.33, 0.062), (0.375, 0.018), (0.395, -0.045), (0.355, 0.005),
            (0.30, 0.042), (0.245, 0.056), (0.19, 0.062)]
    w.prism(prof, 0.011, chitin)
    for y, z in ((0.225, 0.058), (0.265, 0.053), (0.303, 0.04), (0.335, 0.02)):
        w.spike((0, y, z + 0.004), (0, y - 0.004, z - 0.028), 0.006, lime)
    for y, z in ((0.09, 0.032), (0.125, 0.052)):
        w.spike((0, y, z), (0, y + 0.012, z - 0.028), 0.006, lime)
    for x in (-1, 1):
        w.ico((x * 0.016, 0.066, 0.022), 0.009, lime)
        w.tube([(x * 0.008, -0.068, 0.005), (x * 0.02, -0.11, 0.022), (x * 0.03, -0.125, 0.05)], 0.0035, dark, taper=0.4)


# 7 Monarch Waltz: schmale Nadel mit schlagenden Schmetterlingsfluegeln
def butterfly(s):
    w = s.part("Waffe")
    wingm = s.fx("#ff7a1c", rough=0.4, glow=0.5)
    black, pearl = M("#1b1220", 0.4, 0.3), M("#f2e8ff", 0.15, 0.5)
    handle(w, pearl)
    bands(w, black, ys=(-0.052, 0.034), size=0.01)
    blade(w, [(0.048, 0.012, -0.012), (0.20, 0.010, -0.01), (0.33, 0.008, -0.008), (0.41, 0.001, -0.001)],
          pearl, pearl, thick=0.009, bevel=0.008)
    w.ico((0, 0.062, 0), 0.016, black, squash=1.0)
    for x in (-1, 1):
        w.tube([(x * 0.005, 0.07, 0.008), (x * 0.016, 0.10, 0.035), (x * 0.02, 0.115, 0.038)], 0.0025, black)
        w.ico((x * 0.02, 0.117, 0.039), 0.005, black)
    for name, up in (("T_wing_up", 1), ("T_wing_down", -1)):
        p = s.part(name, parent="Waffe", origin=(0, 0.075, up * 0.008))
        big = 1.0 if up > 0 else 0.72
        outline = [(0.07, 0.008), (0.095, 0.05), (0.14, 0.085), (0.175, 0.088), (0.178, 0.062), (0.15, 0.048),
                   (0.16, 0.026), (0.11, 0.01)]
        p.prism([(y, up * z * big) for y, z in outline], 0.0045, wingm)
        p.tube([(0, 0.07, up * 0.008), (0, 0.095, up * 0.05 * big), (0, 0.14, up * 0.085 * big),
                (0, 0.175, up * 0.088 * big), (0, 0.178, up * 0.062 * big), (0, 0.11, up * 0.01)],
               0.004, black)
    w.ico((0, -0.088, 0), 0.018, wingm)


# 8 Scorpion Sting: Schwanzsegmente mit Giftstachel und Scheren als Parier
def scorpion(s):
    w = s.part("Waffe")
    venom = s.fx("#9dff2e", rough=0.25, glow=1.2)
    shell, edge = M("#8a4a1c", 0.35, 0.4), M("#2e1608", 0.4, 0.3)
    handle(w, edge)
    bands(w, shell, ys=(-0.048, -0.022, 0.004, 0.03), size=0.015)
    for i, (y, z) in enumerate([(0.072, -0.004), (0.112, -0.022), (0.155, -0.03), (0.198, -0.022), (0.237, 0.002)]):
        w.ico((0, y, z), 0.025 - i * 0.0022, shell, squash=0.95)
        w.spike((0, y, z + 0.015), (0, y - 0.008, z + 0.04 - i * 0.002), 0.006, edge)
    w.tube([(0, 0.05, 0), (0, 0.072, -0.004), (0, 0.112, -0.022), (0, 0.155, -0.03), (0, 0.198, -0.022),
            (0, 0.237, 0.002), (0, 0.268, 0.038)], 0.0125, edge, seg=5)
    w.ico((0, 0.262, 0.031), 0.017, shell)
    sting = s.part("T_sting", parent="Waffe", origin=(0, 0.265, 0.035))
    sting.ico((0, 0.278, 0.052), 0.022, venom)
    sting.tube([(0, 0.29, 0.066), (0, 0.325, 0.072), (0, 0.362, 0.055), (0, 0.385, 0.022), (0, 0.392, -0.012)],
               0.0115, edge, seg=6, taper=0.08)
    for x in (-1, 1):
        w.tube([(x * 0.008, 0.05, 0.015), (x * 0.012, 0.062, 0.05)], 0.008, edge)
        w.spike((x * 0.012, 0.055, 0.047), (x * 0.012, 0.115, 0.06), 0.012, shell)
        w.spike((x * 0.012, 0.06, 0.055), (x * 0.012, 0.085, 0.092), 0.009, shell)
        w.tube([(x * 0.008, 0.048, -0.012), (x * 0.012, 0.055, -0.045), (x * 0.012, 0.08, -0.06)], 0.006, edge, taper=0.3)


# 9 Slice of Life: Pizzaschneider mit drehendem Rad
def pizza(s):
    w = s.part("Waffe")
    cheese = s.fx("#ffcf3d", rough=0.6, metal=0.0, glow=0.25)
    wood, steel, crust = M("#b3361f", 0.5), M("#d5dae0", 0.2, 0.95), M("#c57b2e", 0.8)
    handle(w, wood)
    bands(w, steel, ys=(-0.058, 0.036), size=0.011)
    for x in (-1, 1):
        w.tube([(x * 0.008, 0.045, 0), (x * 0.016, 0.12, 0.004), (x * 0.014, 0.245, 0.01)], 0.0065, steel)
    w.ico((0, 0.062, 0), 0.022, crust, squash=0.9)
    w.cyl((0, 0.245, 0.01), 0.006, 0.042, steel, seg=8, axis="X")
    wheel = s.part("T_disc", parent="Waffe", origin=(0, 0.245, 0.01))
    wheel.cyl((0, 0.245, 0.01), 0.072, 0.006, steel, seg=18, axis="X")
    wheel.ring((0, 0.245, 0.01), 0.072, 0.0035, steel, axis="X", seg=18, sides=3)
    wheel.cyl((0, 0.245, 0.01), 0.055, 0.009, cheese, seg=18, axis="X")
    pep = M("#c22a1c", 0.6)
    for a, r in ((20, 0.033), (140, 0.03), (262, 0.036), (330, 0.012)):
        y, z = 0.245 + r * math.cos(math.radians(a)), 0.01 + r * math.sin(math.radians(a))
        wheel.cyl((0, y, z), 0.012, 0.013, pep, seg=8, axis="X")
    w.ring((0, -0.094, 0), 0.022, 0.008, crust, axis="X", seg=10)


# 10 Sugar Crook: Zuckerstange mit Haken und Schleife
def candy(s):
    w = s.part("Waffe")
    stripes = s.fx("#f4f4ff", rough=0.15, metal=0.0, glow=0.3)
    red, green = M("#e0203c", 0.2), M("#1f9d55", 0.4)
    handle(w, stripes)
    pts = [(0, 0.045, 0), (0, 0.15, 0), (0, 0.27, 0)]
    pts += [(0, y, z) for y, z in arc(0.29, -0.048, 0.048, 108, -100, 10)]
    w.tube(pts, 0.0165, stripes, seg=8)
    w.spike((0, 0.283, -0.095), (0, 0.235, -0.085), 0.016, red, seg=8)
    w.ico((0, 0.055, 0), 0.015, green)
    for z in (-1, 1):
        w.prism([(0.055, z * 0.008), (0.03, z * 0.062), (0.085, z * 0.055)], 0.012, red)
        w.tube([(0, 0.058, z * 0.008), (0, 0.085, z * 0.03), (0, 0.12, z * 0.045)], 0.004, green, taper=0.5)
    w.ico((0, -0.092, 0), 0.025, red)
    w.ring((0, -0.092, 0), 0.025, 0.004, stripes, axis="Y", seg=12)


# 11 Crusty Rapier: Baguette mit Einschnitten
def baguette(s):
    w = s.part("Waffe")
    crumb = s.fx("#f6dca0", rough=0.9, metal=0.0, glow=0.35)
    crust, dark = M("#c98532", 0.85), M("#8c4f18", 0.85)
    paper, red = M("#e9e2d0", 0.9), M("#b83227", 0.8)
    handle(w, paper)
    bands(w, red, ys=(-0.03, 0.01), size=0.012)
    pts = [(0, 0.048, 0), (0, 0.09, 0.002), (0, 0.18, 0.008), (0, 0.27, 0.006), (0, 0.345, -0.002), (0, 0.385, -0.006)]
    radii = [0.024, 0.039, 0.043, 0.04, 0.03, 0.012]
    rings = [[Vector((r * 0.8 * math.cos(k * math.pi / 4), p[1], p[2] + r * math.sin(k * math.pi / 4)))
              for k in range(8)] for p, r in zip(pts, radii)]
    for a, b in zip(rings, rings[1:]):
        w.loft(a, b, crust)
    w.ico((0, 0.388, -0.007), 0.012, dark)
    for y in (0.115, 0.178, 0.241, 0.303):
        rot = Matrix.Rotation(math.radians(38), 3, "X")
        w.box((0, y, 0.031), (0.048, 0.018, 0.024), crumb, rot)
        w.box((0, y - 0.012, 0.037), (0.05, 0.007, 0.02), dark, rot)
    w.prism([(0.04, -0.035), (0.085, -0.048), (0.075, 0.0), (0.085, 0.048), (0.04, 0.035)], 0.052, paper)
    w.ico((0, -0.085, -0.004), 0.022, dark, jitter=0.2, seed=3)


# 12 Melon Cleave: Wassermelonenspalte
def melon(s):
    w = s.part("Waffe")
    flesh = s.fx("#ff3b52", rough=0.35, metal=0.0, glow=0.3)
    rind, light, seed = M("#1f7a2e", 0.5), M("#d9f2b0", 0.6), M("#14100c", 0.3)
    handle(w, rind)
    bands(w, light, ys=(-0.05, -0.018, 0.014), size=0.007)

    def bow(y):
        return math.sin(math.pi * (y - 0.06) / 0.33)
    ys = [0.06 + i * 0.033 for i in range(11)]
    low = [(y, -0.012 - 0.062 * bow(y)) for y in ys]
    top = [(y, 0.026) for y in ys]
    w.prism([(y, z + 0.02) for y, z in low] + top[::-1], 0.022, flesh)
    w.prism([(y, z + 0.008) for y, z in low] + [(y, z + 0.02) for y, z in low[::-1]], 0.024, light)
    w.tube([(0, y, z + 0.004) for y, z in low], 0.0125, rind, seg=6)
    for i, (y, z) in enumerate([(0.12, 0.004), (0.17, -0.022), (0.215, 0.006), (0.255, -0.026), (0.30, 0.0),
                                (0.19, 0.012), (0.33, -0.008)]):
        w.spike((0, y - 0.008, z), (0, y + 0.012, z - 0.003 * (i % 3)), 0.0135, seed, seg=4)
    w.ico((0, 0.05, 0), 0.022, rind, squash=1.2)
    w.ico((0, -0.093, 0), 0.026, rind)
    w.tube([(0, -0.115, 0), (0, -0.128, 0.012), (0, -0.124, 0.028)], 0.004, light)


# 13 Meltdown Pop: Eis am Stiel mit Biss
def popsicle(s):
    w = s.part("Waffe")
    ice = s.fx("#ff5fae", rough=0.12, metal=0.0, glow=0.35)
    stick, choc = M("#e8c48a", 0.8), M("#53301f", 0.4)
    handle(w, stick, width=0.02)
    w.cyl((0, -0.07, -0.003), 0.024, 0.02, stick, seg=10, axis="X")
    prof = [(0.075, -0.048), (0.30, -0.05)] + arc(0.30, 0.0, 0.05, -90, 10, 4)[1:]
    prof += [(0.335, 0.012), (0.352, 0.028), (0.318, 0.03), (0.315, 0.052), (0.29, 0.05), (0.075, 0.048),
             (0.06, 0.032), (0.06, -0.032)]
    w.prism(prof, 0.03, ice)
    for z in (-0.02, 0.018):
        w.box((0, 0.19, z), (0.034, 0.2, 0.008), M("#fff1d0", 0.3))
    w.prism([(0.06, -0.033), (0.075, -0.05), (0.115, -0.05), (0.115, -0.02), (0.14, -0.012), (0.105, 0.0),
             (0.128, 0.02), (0.1, 0.026), (0.108, 0.049), (0.075, 0.05), (0.06, 0.033)], 0.034, choc)
    w.cyl((0, 0.052, 0), 0.008, 0.02, stick, seg=8, axis="Y")


# 14 Pitmaster: breites Hackbeil mit Loch
def cleaver(s):
    w = s.part("Waffe")
    heat = s.fx("#5a4640", rough=0.3, metal=0.8, glow=0.8)
    steel, wood, brass = M("#c2c9d2", 0.35, 0.55), M("#4a2a17", 0.7), M("#d4a640", 0.3, 0.9)
    handle(w, wood)
    for y in (-0.045, -0.008, 0.028):
        w.cyl((0, y, -0.001), 0.0075, 0.03, brass, seg=8, axis="X")
    w.box((0, 0.062, 0.006), (0.018, 0.034, 0.045), brass)
    # Blatt in Streifen um das Loch herum
    w.prism([(0.075, 0.028), (0.25, 0.028), (0.25, 0.062), (0.075, 0.05)], 0.012, steel)
    w.prism([(0.075, -0.066), (0.325, -0.066), (0.318, 0.028), (0.075, 0.028)], 0.011, steel)
    w.prism([(0.25, 0.028), (0.318, 0.028), (0.316, 0.045), (0.25, 0.038)], 0.012, steel)
    w.prism([(0.28, 0.045), (0.318, 0.045), (0.314, 0.064), (0.28, 0.063)], 0.012, steel)
    w.prism([(0.25, 0.053), (0.29, 0.053), (0.29, 0.064), (0.25, 0.062)], 0.012, steel)
    w.ring((0, 0.266, 0.046), 0.0135, 0.004, brass, axis="X", seg=10)
    w.prism([(0.075, -0.082), (0.31, -0.086), (0.325, -0.066), (0.075, -0.066)], 0.013, heat)
    w.ring((0, -0.096, 0.0), 0.022, 0.006, brass, axis="X", seg=10)
    w.tube([(0, -0.11, -0.014), (0, -0.14, -0.022), (0, -0.155, -0.008)], 0.004, M("#9a3b25", 0.8))


# 15 Carpenter's Rip: Fuchsschwanz mit grossen Zaehnen
def saw(s):
    w = s.part("Waffe")
    grain = s.fx("#b97a3c", rough=0.55, metal=0.0, glow=0.2)
    steel, brass = M("#d8dee6", 0.3, 0.55), M("#d4a640", 0.3, 0.9)
    handle(w, grain)
    for z in (-1, 1):                     # geschlossener Buegel des Saegegriffs
        w.tube([(0, -0.065, z * 0.02), (0, -0.075, z * 0.056), (0, -0.02, z * 0.068), (0, 0.04, z * 0.055),
                (0, 0.058, z * 0.02)], 0.01, grain, seg=6)
    w.prism([(0.042, -0.045), (0.085, -0.04), (0.085, 0.048), (0.042, 0.045)], 0.022, grain)
    for z in (-0.026, 0.026):
        w.cyl((0, 0.064, z), 0.008, 0.028, brass, seg=8, axis="X")
    w.prism([(0.08, -0.038), (0.39, -0.014), (0.40, 0.012), (0.375, 0.028), (0.08, 0.052)], 0.006, steel)
    n = 12
    for i in range(n):
        a = 0.08 + i * (0.31 / n)
        b = a + 0.31 / n
        za, zb = -0.038 + 0.024 * (a - 0.08) / 0.31, -0.038 + 0.024 * (b - 0.08) / 0.31
        w.prism([(a, za), (b, zb), (a + 0.004, za - 0.02)], 0.007, steel)
    w.box((0, 0.21, 0.049), (0.011, 0.25, 0.008), brass, Matrix.Rotation(math.radians(-4.6), 3, "X"))


# 16 Anvil Oath: frisch geschmiedete Klinge mit Amboss als Parier
def forge(s):
    w = s.part("Waffe")
    hot = s.fx("#ff7b23", rough=0.35, metal=0.6, glow=1.4)
    iron, leather, scale = M("#3a3d43", 0.45, 0.8), M("#3b2314", 0.8), M("#23252a", 0.6, 0.6)
    handle(w, leather)
    bands(w, iron, ys=(-0.058, 0.036), size=0.012)
    blade(w, [(0.08, 0.03, -0.03), (0.16, 0.026, -0.026), (0.26, 0.036, -0.036), (0.33, 0.034, -0.034),
              (0.40, 0.003, -0.003)], scale, hot, thick=0.014, bevel=0.022)
    w.box((0, 0.20, 0.0), (0.016, 0.22, 0.008), hot)
    w.prism([(0.046, -0.028), (0.062, -0.02), (0.062, 0.02), (0.046, 0.028)], 0.034, iron)
    w.prism([(0.062, -0.055), (0.088, -0.045), (0.088, 0.04), (0.108, 0.075), (0.062, 0.055)], 0.038, iron)
    w.spike((0, 0.075, -0.05), (0, 0.082, -0.095), 0.014, iron, seg=6)
    w.box((0, -0.092, 0.0), (0.038, 0.034, 0.056), iron)                   # Hammerkopf als Knauf
    w.box((0, -0.092, 0.033), (0.03, 0.026, 0.012), scale)
    w.box((0, -0.092, -0.033), (0.03, 0.026, 0.012), scale)


# 17 Painter's Flick: breiter Pinsel mit farbgetraenkten Borsten
def painter(s):
    w = s.part("Waffe")
    paint = s.fx("#3ad0ff", rough=0.2, metal=0.0, glow=0.5)
    wood, tin, hair = M("#e7a94b", 0.45), M("#c3c9d1", 0.2, 0.95), M("#caa476", 0.8)
    handle(w, wood)
    w.tube([(0, 0.042, 0), (0, 0.10, 0)], 0.015, wood, seg=8)
    w.prism([(0.095, -0.018), (0.125, -0.046), (0.195, -0.048), (0.195, 0.048), (0.125, 0.046), (0.095, 0.018)],
            0.028, tin)
    for y in (0.135, 0.18):
        w.box((0, y, 0), (0.031, 0.006, 0.098), M("#d4a640", 0.3, 0.9))
    for i in range(6):
        z = -0.04 + i * 0.016
        end = 0.30 + 0.012 * math.sin(i * 2.1) + i * 0.006
        w.loft([(-0.011, 0.195, z - 0.008), (0.011, 0.195, z - 0.008), (0.011, 0.195, z + 0.008), (-0.011, 0.195, z + 0.008)],
               [(-0.006, 0.262, z - 0.007), (0.006, 0.262, z - 0.007), (0.006, 0.262, z + 0.007), (-0.006, 0.262, z + 0.007)], hair)
        w.spike((0, 0.258, z), (0, end + 0.035, z + 0.012), 0.0095, paint, seg=4, twist=math.pi / 4)
    w.ico((0.0, 0.33, -0.058), 0.012, paint, squash=1.4)
    w.ring((0, -0.095, 0), 0.022, 0.006, wood, axis="X", seg=10)
    w.cyl((0.0, -0.095, 0), 0.012, 0.012, paint, seg=10, axis="X")


# 18 Skeleton Key: Schluessel mit Bart und Kleeblattgriff
def key(s):
    w = s.part("Waffe")
    rune = s.fx("#1fd8b0", rough=0.3, metal=0.4, glow=1.2)
    brass, old = M("#f0c04e", 0.3, 0.6, 0.12), M("#a57c30", 0.4, 0.6)
    handle(w, old)
    bands(w, brass, ys=(-0.052, 0.03), size=0.012)
    w.tube([(0, 0.045, 0), (0, 0.39, 0)], 0.0145, brass, seg=8)
    for y in (0.065, 0.082, 0.34):
        w.ring((0, y, 0), 0.0175, 0.0055, old, axis="Y", seg=10)
    w.ico((0, 0.395, 0), 0.017, brass)
    w.prism([(0.245, -0.012), (0.245, -0.085), (0.27, -0.085), (0.27, -0.052), (0.292, -0.052), (0.292, -0.075),
             (0.318, -0.075), (0.318, -0.045), (0.34, -0.045), (0.34, -0.085), (0.368, -0.085), (0.368, -0.012)],
            0.01, brass)
    w.box((0, 0.21, 0), (0.031, 0.19, 0.008), rune)
    w.box((0, 0.21, 0), (0.008, 0.19, 0.031), rune)
    for y, z in ((-0.11, 0), (-0.092, 0.034), (-0.092, -0.034)):
        w.ring((0, y, z), 0.024, 0.0065, brass, axis="X", seg=10)
    w.ico((0, -0.105, 0), 0.01, rune)


# 19 Resonance Fork: Stimmgabel mit schwingender Kugel
def fork(s):
    w = s.part("Waffe")
    wave = s.fx("#b78bff", rough=0.15, metal=0.8, glow=0.7)
    chrome, black = M("#dfe4ee", 0.12, 1.0), M("#191a22", 0.4, 0.5)
    handle(w, black)
    bands(w, chrome, ys=(-0.055, -0.03, 0.028), size=0.006)
    w.cyl((0, 0.062, 0), 0.012, 0.035, chrome, seg=10, axis="Y")
    for name, z in (("T_prong_up", 1), ("T_prong_down", -1)):
        p = s.part(name, parent="Waffe", origin=(0, 0.085, 0))
        p.tube([(0, 0.082, 0), (0, 0.10, z * 0.027), (0, 0.13, z * 0.036)], 0.009, chrome, seg=6)
        p.box((0, 0.26, z * 0.036), (0.013, 0.262, 0.016), wave)
        p.box((0, 0.394, z * 0.036), (0.015, 0.012, 0.019), chrome)
    orb = s.part("T_orb", parent="Waffe", origin=(0, 0.19, 0))
    orb.ico((0, 0.19, 0), 0.014, wave)
    w.ico((0, -0.094, 0), 0.025, chrome)
    w.ring((0, -0.094, 0), 0.027, 0.004, wave, axis="X", seg=12)


# 20 Tailor's Half: eine Scherenhaelfte mit grossem Fingerring
def shear(s):
    w = s.part("Waffe")
    shine = s.fx("#c9d2e0", rough=0.1, metal=0.9, glow=0.5)
    steel, gold, pink = M("#9aa3b2", 0.2, 0.95), M("#e6b84a", 0.25, 0.95), M("#e63b86", 0.5)
    handle(w, pink)
    w.ring((0, -0.112, -0.018), 0.042, 0.009, pink, axis="X", seg=14)
    w.tube([(0, -0.06, -0.025), (0, -0.01, -0.05), (0, 0.025, -0.062), (0, 0.048, -0.052)], 0.0055, pink)
    w.prism([(0.045, 0.022), (0.12, 0.034), (0.405, 0.028), (0.34, 0.006), (0.12, -0.026), (0.045, -0.02)], 0.011, shine)
    w.prism([(0.12, -0.027), (0.34, 0.005), (0.405, 0.027), (0.32, 0.012), (0.12, -0.012)], 0.013, steel)
    w.box((0, 0.22, 0.022), (0.013, 0.2, 0.004), steel)
    w.cyl((0, 0.105, 0.004), 0.019, 0.022, gold, seg=12, axis="X")
    w.box((0, 0.105, 0.004), (0.026, 0.005, 0.026), steel, Matrix.Rotation(0.7, 3, "X"))
    w.spike((0, 0.075, -0.024), (0, 0.058, -0.052), 0.007, steel)


# 21 Selene's Crescent: Mondsichel mit schwebendem Stern
def selene(s):
    w = s.part("Waffe")
    moon = s.fx("#cfd8ff", rough=0.25, metal=0.6, glow=0.9)
    night, silver = M("#161b45", 0.4, 0.4), M("#aeb6d6", 0.2, 0.95)
    handle(w, night)
    bands(w, silver, ys=(-0.05, 0.0, 0.036), size=0.007)
    outer = arc(0.215, 0.0, 0.15, 180, -10, 16)
    outer = [(y, -z) for y, z in outer]            # Bogen nach unten, Spitze oben vorne
    inner = [(y, z) for y, z in ((0.36, 0.03), (0.34, -0.035), (0.30, -0.078), (0.245, -0.095), (0.18, -0.085),
                                 (0.125, -0.05), (0.095, 0.0))]
    prof = [(y, z * 0.85) for y, z in outer] + [(y, z * 0.85) for y, z in inner]
    w.prism([(y, z + 0.055) for y, z in prof], 0.01, moon)
    w.tube([(0, 0.045, 0), (0, 0.075, 0.025), (0, 0.09, 0.05)], 0.011, silver)
    star = s.part("T_star", parent="Waffe", origin=(0, 0.23, 0.055))
    for a in range(0, 360, 72):
        star.spike((0, 0.23, 0.055), (0, 0.23 + 0.032 * math.sin(math.radians(a)), 0.055 + 0.032 * math.cos(math.radians(a))),
                   0.009, M("#fff3a6", 0.2, 0.3, 1.5))
    w.ring((0, -0.098, 0), 0.026, 0.007, silver, axis="X", seg=12, arc=270)


# 22 Coiled Oath: Schlangen-Kris
def serpent(s):
    w = s.part("Waffe")
    scales = s.fx("#1fa56a", rough=0.3, metal=0.5, glow=0.3)
    gold, steel, red = M("#e1b23c", 0.25, 0.95), M("#eef4f8", 0.25, 0.45, 0.2), M("#ff2438", 0.2, 0.2, 1.5)
    handle(w, scales)
    stations = []
    for i in range(19):
        y = 0.08 + i * 0.018
        mid = 0.022 * math.sin(i * math.pi / 3.6) * (1 - i / 30)
        half = 0.025 * (1 - (i / 18) ** 3) + 0.001
        stations.append((y, mid + half, mid - half))
    blade(w, stations, steel, gold, thick=0.01)
    helix = []
    for i in range(22):
        a = i * 0.9
        helix.append((0.02 * math.cos(a), -0.06 + i * 0.0062, 0.029 * math.sin(a)))
    w.tube(helix, 0.005, gold, taper=1.3)
    w.ico((0, 0.07, 0.008), 0.028, scales, squash=0.85)                     # Kopf
    for z in (-1, 1):
        w.prism([(0.075, z * 0.012), (0.135, z * 0.05), (0.09, z * 0.032)], 0.026, scales)
        w.spike((0, 0.092, z * 0.028), (0, 0.125, z * 0.012), 0.006, steel)
    for x in (-1, 1):
        w.ico((x * 0.022, 0.078, 0.018), 0.007, red)
    w.tube([(0, -0.068, 0), (0, -0.11, 0.008), (0, -0.125, -0.02), (0, -0.103, -0.035)], 0.012, scales, taper=0.2)


# 23 Tempest Trident: drei Zinken mit Sturmkern
def trident(s):
    w = s.part("Waffe")
    bolt = s.fx("#2f6bff", rough=0.2, metal=0.7, glow=1.2)
    bronze, teal = M("#b77b3a", 0.3, 0.9), M("#1f6f6a", 0.4, 0.6)
    handle(w, teal)
    for i in range(6):
        w.ring((0, -0.055 + i * 0.019, -0.001), 0.022, 0.0035, bronze, axis="Y", seg=8)
    w.tube([(0, 0.045, 0), (0, 0.16, 0)], 0.011, bronze, seg=8)
    w.prism([(0.15, -0.02), (0.165, -0.068), (0.195, -0.068), (0.19, -0.02), (0.19, 0.02), (0.195, 0.068),
             (0.165, 0.068), (0.15, 0.02)], 0.018, bronze)
    for z, tip in ((0.0, 0.41), (0.058, 0.345), (-0.058, 0.345)):
        w.tube([(0, 0.18, z), (0, tip - 0.055, z)], 0.0075, bronze, seg=6)
        w.prism([(tip - 0.075, z), (tip - 0.055, z + 0.02), (tip, z), (tip - 0.055, z - 0.02)], 0.009, bolt)
    w.ico((0, 0.172, 0), 0.022, bolt)
    w.ring((0, 0.172, 0), 0.028, 0.004, bronze, axis="X", seg=10)
    w.spike((0, -0.07, 0), (0, -0.155, 0), 0.02, bolt, seg=4)
    w.ring((0, -0.075, 0), 0.022, 0.006, bronze, axis="Y", seg=8)


# 24 Sunstone Macuahuitl: Holzschwert mit Obsidiansplittern und Sonnenscheibe
def sunstone(s):
    w = s.part("Waffe")
    sun = s.fx("#ffb200", rough=0.3, metal=0.8, glow=1.0)
    wood, obsidian = M("#6b3d20", 0.75), M("#1c1730", 0.08, 0.6)
    teal, red = M("#14a7a0", 0.5), M("#c63a24", 0.6)
    handle(w, wood)
    bands(w, teal, ys=(-0.04, 0.012), size=0.012)
    bands(w, red, ys=(-0.014,), size=0.01)
    w.prism([(0.045, -0.02), (0.12, -0.036), (0.36, -0.042), (0.395, -0.018), (0.395, 0.018), (0.36, 0.042),
             (0.12, 0.036), (0.045, 0.02)], 0.018, wood)
    for i in range(5):
        y = 0.135 + i * 0.05
        for z in (-1, 1):
            w.prism([(y, z * 0.036), (y + 0.038, z * 0.038), (y + 0.038, z * 0.075), (y + 0.014, z * 0.064)], 0.008, obsidian)
    w.cyl((0, 0.095, 0), 0.03, 0.028, sun, seg=12, axis="X")
    for y in (0.17, 0.235, 0.30):
        w.cyl((0, y, 0), 0.014, 0.022, sun, seg=4, axis="X")
    for name, z in (("T_tassel", -1),):
        p = s.part(name, parent="Waffe", origin=(0, -0.07, 0))
        for x, m in ((-0.012, red), (0.0, teal), (0.012, red)):
            p.prism([(-0.07, -0.006), (-0.15, -0.022), (-0.155, -0.004), (-0.07, 0.006)], 0.006, m, x=x)
    w.ico((0, -0.075, 0), 0.02, sun)


# 25 Geode Choir: Kristallklinge mit kreisenden Splittern
def geode(s):
    w = s.part("Waffe")
    crystal = s.fx("#a45cff", rough=0.05, metal=0.5, glow=0.9)
    rock, silver = M("#4b4651", 0.95), M("#d9d4ea", 0.2, 0.9)
    handle(w, rock)
    bands(w, silver, ys=(-0.05, 0.028), size=0.006)

    def prism6(y0, y1, z0, z1, r, tip):
        a = [(r * math.cos(k * math.pi / 3), y0, z0 + r * math.sin(k * math.pi / 3)) for k in range(6)]
        b = [(r * math.cos(k * math.pi / 3), y1, z1 + r * math.sin(k * math.pi / 3)) for k in range(6)]
        w.loft(a, b, crystal)
        w.spike((0, y1, z1), (0, tip, z1 + (z1 - z0) * 0.3), r, crystal, seg=6)
    prism6(0.055, 0.30, 0.0, 0.008, 0.024, 0.39)
    prism6(0.055, 0.17, -0.018, -0.045, 0.017, 0.215)
    prism6(0.055, 0.135, 0.018, 0.05, 0.015, 0.175)
    for k, (y, z) in enumerate(((0.05, 0.03), (0.05, -0.03), (0.055, 0.0))):
        w.ico((0, y, z), 0.025, rock, jitter=0.3, seed=k)
    w.ico((0, -0.095, 0), 0.028, rock, jitter=0.3, seed=9)
    w.spike((0, -0.1, 0), (0, -0.14, 0.01), 0.013, crystal, seg=6)
    for i in range(3):
        name = f"T_shard{i}"
        a = i * 2 * math.pi / 3
        x, z = 0.055 * math.cos(a), 0.055 * math.sin(a)
        p = s.part(name, parent="Waffe", origin=(0, 0.23, 0))
        p.spike((x, 0.23, z), (x, 0.262, z), 0.01, crystal, seg=4)
        p.spike((x, 0.23, z), (x, 0.205, z), 0.01, crystal, seg=4)


SKINS = [phoenix, kraken, frost, bone, hive, mantis, butterfly, scorpion, pizza, candy, baguette, melon, popsicle,
         cleaver, saw, forge, painter, key, fork, shear, selene, serpent, trident, sunstone, geode]
