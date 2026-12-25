"""Plattform fuer Power-ups: flaches Achteck in Dunkelblau mit pinkem Rand und hellblauem Kern.

blender --background --factory-startup --python blender/powerup_pad.py
"""
import math
import os

import bpy

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def material(name, rgb, glow=0.0, rough=0.55):
    linear = [((c + 0.055) / 1.055) ** 2.4 if c > 0.04045 else c / 12.92 for c in rgb]
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    node = mat.node_tree.nodes["Principled BSDF"]
    node.inputs["Base Color"].default_value = (*linear, 1.0)
    node.inputs["Roughness"].default_value = rough
    node.inputs["Emission Color"].default_value = (*linear, 1.0)
    node.inputs["Emission Strength"].default_value = glow
    return mat


def mesh(name, verts, faces, mat):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.materials.append(mat)
    data.validate()
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def ring(radius, z, n=8, turn=math.pi / 8):
    return [(radius * math.cos(turn + math.tau * i / n), radius * math.sin(turn + math.tau * i / n), z)
            for i in range(n)]


def slab(name, outer, inner, low, high, mat):
    """Achteckiger Ring (inner > 0) oder Scheibe."""
    n = 8
    if inner <= 0.0:
        verts = ring(outer, low) + ring(outer, high)
        faces = [tuple(range(n, 2 * n)), tuple(reversed(range(n)))]
        faces += [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
    else:
        verts = ring(outer, low) + ring(outer, high) + ring(inner, high) + ring(inner, low)
        faces = []
        for a in range(4):
            b = (a + 1) % 4
            faces += [(a * n + i, a * n + (i + 1) % n, b * n + (i + 1) % n, b * n + i) for i in range(n)]
    return mesh(name, verts, faces, mat)


bpy.ops.wm.read_factory_settings(use_empty=True)
base = material("pad_base", (0.10, 0.11, 0.18), rough=0.7)
pink = material("pad_pink", (1.0, 0.25, 0.55), 0.9)
cyan = material("pad_cyan", (0.30, 0.90, 0.95), 0.9)

slab("Sockel", 1.75, 0.0, 0.0, 0.14, base)
slab("Rand", 1.62, 1.34, 0.14, 0.23, pink)
slab("Ring", 1.02, 0.84, 0.14, 0.19, cyan)
slab("Kern", 0.42, 0.0, 0.14, 0.21, cyan)

# Vier schraege Zinken am Rand, abwechselnd pink und hellblau.
for k in range(4):
    angle = math.tau * k / 4
    out = (math.cos(angle), math.sin(angle))
    side = (-out[1], out[0])

    def point(r, s, z):
        return (out[0] * r + side[0] * s, out[1] * r + side[1] * s, z)

    verts = [point(1.55, -0.2, 0.1), point(1.95, -0.2, 0.1), point(1.95, 0.2, 0.1), point(1.55, 0.2, 0.1),
             point(1.82, -0.08, 0.85), point(1.96, -0.08, 0.85), point(1.96, 0.08, 0.85), point(1.82, 0.08, 0.85)]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    mesh("Zinke_%d" % k, verts, faces, pink if k % 2 == 0 else cyan)

bpy.ops.export_scene.gltf(filepath=os.path.join(ROOT, "models", "powerup_pad.glb"), export_format="GLB")
