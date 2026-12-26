"""Haende mit einzelnen Fingern, fuer die Figuren (characters.py) und die Ego-Ansicht (weapons.py).

Eine Hand liegt in einem eigenen Achsenkreuz mit dem Handgelenk im Ursprung: +Y ist die Richtung der
Finger, +Z der Handruecken, der Daumen sitzt bei der rechten Hand auf -X, bei der linken auf +X.
"""
import math
from collections import namedtuple

from mathutils import Matrix, Vector

FINGERS = ("Index", "Middle", "Ring", "Pinky", "Thumb")
PALM = Vector((0.084, 0.082, 0.03))
KNUCKLES = 0.085                 # so weit sind die Fingerwurzeln vom Handgelenk weg
THICK = 0.019
LENGTHS = (0.056, 0.04)          # Fingerglieder
THUMB = (0.056, 0.042)
THUMB_BASE = Vector((-0.03, 0.012, -0.004))

# Kruemmung je Finger in Grad (erstes, zweites Glied), Zeigefinger zuerst.
FLAT = ((0, 0),) * 4
RELAXED = ((12, 25), (18, 30), (24, 36), (30, 42))
GRIP = ((90, 88),) * 4
TRIGGER = ((66, 40), (90, 88), (90, 88), (90, 88))
# Richtung der beiden Daumenglieder.
THUMB_FLAT = ((-0.75, 0.66, 0), (-0.55, 0.83, 0))
THUMB_GRIP = ((-0.05, 0.1, -1), (-0.05, 1, 0))

Piece = namedtuple("Piece", "name parent base center size rot")


def pieces(frame, wrist, side="R", fingers=RELAXED, thumb=THUMB_FLAT):
    """Alle Teile der Hand: Handflaeche und je zwei Glieder pro Finger."""
    wrist = Vector(wrist)
    m = 1 if side == "R" else -1

    def at(p):
        return wrist + frame @ Vector((p[0] * m, p[1], p[2]))

    yield Piece("Hand", None, wrist, at((0, 0.004 + PALM.y / 2, 0)), PALM, frame)
    for i in range(4):
        base, angle, parent = Vector((-0.0315 + i * 0.021, KNUCKLES, 0)), 0.0, "Hand"
        shorter = 0.88 if i == 3 else 1.0
        for joint in range(2):
            angle += math.radians(fingers[i][joint])
            d = Vector((0, math.cos(angle), -math.sin(angle)))
            length = LENGTHS[joint] * shorter
            # Bis in die Gelenke hinein, damit an den Knicken keine Luecke bleibt.
            size = Vector((THICK, length + THICK * 0.9, THICK * (1.0 if joint == 0 else 0.94)))
            yield Piece(f"{FINGERS[i]}{joint + 1}", parent, at(base), at(base + d * length / 2), size,
                        frame @ Matrix.Rotation(-angle, 3, "X"))
            parent = f"{FINGERS[i]}{joint + 1}"
            base = base + d * length
    base, parent = THUMB_BASE, "Hand"
    for joint in range(2):
        d = Vector(thumb[joint]).normalized()
        length = THUMB[joint]
        real = Vector((d.x * m, d.y, d.z))
        yield Piece(f"Thumb{joint + 1}", parent, at(base), at(base + d * length / 2),
                    Vector((0.022, length + 0.018, 0.022)), frame @ real.to_track_quat("Y", "Z").to_matrix())
        parent = f"Thumb{joint + 1}"
        base = base + d * length


def grip(center, up, fingers_to, half_width, half_depth, side="R"):
    """Achsenkreuz und Handgelenk fuer eine Hand, die einen Griff umschliesst.

    up: Richtung der Griffachse, auf der der Daumen sitzt; fingers_to: dorthin zeigt der Handruecken
    entlang bis zu den Knoecheln. Die Finger liegen dann vorne um den Griff.
    """
    up = Vector(up).normalized()
    y = Vector(fingers_to)
    y = (y - up * y.dot(up)).normalized()
    x = -up if side == "R" else up
    z = x.cross(y)
    frame = Matrix((x, y, z)).transposed()
    wrist = Vector(center) + z * (half_width + PALM.z / 2) + y * (half_depth + THICK / 2 - KNUCKLES)
    return frame, wrist
