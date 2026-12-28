"""Generate the Snowbound camper with Blender 4.3.2 in a fresh background session.

From the repository root: blender -b --factory-startup --python-exit-code 1 -P Assets/Source/van.py
Blender coordinates: X right, Y forward, Z up. Units are metres.
"""
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

if not bpy.app.background:
    raise RuntimeError("Run in background mode in a fresh Blender session.")

bpy.ops.wm.read_factory_settings(use_empty=True)
output = Path(__file__).resolve().parents[1] / "game" / "van.glb"
output.parent.mkdir(exist_ok=True)
paint = bpy.data.materials.new("Alpine enamel")
paint.use_nodes = True
nodes = paint.node_tree.nodes
shader = nodes.get("Principled BSDF")
shader.inputs["Roughness"].default_value = 0.58
colors = nodes.new("ShaderNodeVertexColor")
colors.layer_name = "Paint"
paint.node_tree.links.new(colors.outputs["Color"], shader.inputs["Base Color"])

RED, DARK, IVORY, GOLD = "E14B24", "992F1A", "FFF1CC", "FFB32B"
RUBBER, IRON, SILVER, BLACK = "222433", "374358", "AFBEC2", "121A29"
GLASS, SKY, TEAL, LEATHER = "224057", "386078", "308484", "81432D"
verts, faces, shades = [], [], []


def solid(points, polys, color):
    start = len(verts)
    verts.extend(points)
    faces.extend(tuple(i + start for i in face) for face in polys)
    shades.extend([color] * len(points))


def finish(name, center=(0, 0, 0)):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([Vector(v) - Vector(center) for v in verts], [], faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    attr = mesh.color_attributes.new(name="Paint", type="BYTE_COLOR", domain="POINT")
    for item, hex_color in zip(attr.data, shades):
        item.color_srgb = (*[v / 255 for v in bytes.fromhex(hex_color)], 1)
    mesh.materials.append(paint)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = center
    verts.clear()
    faces.clear()
    shades.clear()


def loft(rings, color):
    n = len(rings[0])
    points = [point for ring in rings for point in ring]
    polys = [list(reversed(range(n))), list(range(len(points) - n, len(points)))]
    for row in range(len(rings) - 1):
        for i in range(n):
            a, b = row * n + i, row * n + (i + 1) % n
            polys.append((a, b, b + n, a + n))
    solid(points, polys, color)


def outline(x, y, w, d, cut):
    u, v = w / 2, d / 2
    if not cut:
        return [(x + i * u, y + j * v) for i, j in [(-1, -1), (1, -1), (1, 1), (-1, 1)]]
    c = min(cut, u * 0.95, v * 0.95)
    return [(x + i, y + j) for i, j in [
        (-u + c, -v), (u - c, -v), (u, -v + c), (u, v - c),
        (u - c, v), (-u + c, v), (-u, v - c), (-u, -v + c)]]


def body(rings, color):
    loft([[(x, y, z) for x, y in outline(0, cy, w, d, bevel)]
          for z, cy, w, d, bevel in rings], color)


def box(x, y, z, w, d, h, color, cut=0):
    loft([[(a, b, z + k * h / 2) for a, b in outline(x, y, w, d, cut)]
          for k in (-1, 1)], color)


def panel(poly, axis, center, thick, color):
    def point(a, b, offset):
        return (offset, a, b) if axis == "x" else (a, offset, b)
    loft([[point(a, b, center + k * thick / 2) for a, b in poly] for k in (-1, 1)], color)


def tube(a, b, radius, color, count=12):
    direction = (Vector(b) - Vector(a)).normalized()
    guide = Vector((0, 0, 1)) if abs(direction.z) < 0.99 else Vector((1, 0, 0))
    u = guide.cross(direction).normalized()
    v = direction.cross(u)
    angles = [math.tau * i / count for i in range(count)]
    loft([[Vector(end) + radius * (math.cos(t) * u + math.sin(t) * v)
           for t in angles] for end in (a, b)], color)


# Lower body and cut-away wheel wells.
box(0, 0, 0.50, 1.48, 4.29, 0.35, BLACK, 0.09)
body([(0.78, 0, 1.88, 4.40, 0.12), (1.27, 0, 1.88, 4.40, 0.12)], RED)
for y, length in [(0, 2.04), (-2.035, 0.33), (2.035, 0.33)]:
    box(0, y, 0.605, 1.88, length, 0.35, RED, 0.045)
for side in [-1, 1]:
    for y in [-1.45, 1.45]:
        arch = [(y - 0.43, 0.43), (y - 0.43, 0.58), (y - 0.23, 0.83),
                (y + 0.23, 0.83), (y + 0.43, 0.58), (y + 0.43, 0.43)]
        for a, b in zip(arch, arch[1:]):
            tube((side * 0.934, *a), (side * 0.934, *b), 0.046, IRON, 6)
    box(side * 0.95, 0, 0.424, 0.115, 1.98, 0.058, IRON, 0.03)
    box(side * 0.943, 0, 0.934, 0.012, 4.15, 0.05, GOLD)
    box(side * 0.943, 0, 1.002, 0.012, 4.15, 0.048, IVORY)
    for seam in (-1.95, 0.40, 1.945):
        box(side * 0.943, seam, 1.02, 0.008, 0.011, 0.48, DARK)
    for y in [0.6, -1.77]:
        box(side * 0.957, y, 1.15, 0.04, 0.18, 0.042, IRON, 0.012)
    for y in [-1, 1]:
        box(side * 0.721, y * 2.191, 0.58, 0.21, 0.085, 0.08, IRON)
for end in [-1, 1]:
    box(0, end * 2.215, 0.447, 1.94, 0.17, 0.18, IRON, 0.055)
    box(0, end * 2.296, 0.476, 1.68, 0.022, 0.048, SILVER)
    box(0, end * 2.209, 0.646, 0.47, 0.03, 0.16, BLACK)
    box(0, end * 2.229, 0.646, 0.426, 0.02, 0.122, GOLD)
    for i in (-3, -2, 0, 1, 2, 3):
        box(i * 0.05, end * 2.243, 0.646, 0.023, 0.01, 0.067, IRON)

# Cab and windows, with sloping windshield and clipped corners.
body([(1.27, 0, 1.88, 4.4, 0.12), (2.04, -0.14, 1.88, 4.12, 0.12)], IVORY)
body([(1.26, 0, 1.91, 4.43, 0.12), (1.31, 0, 1.91, 4.43, 0.12)], IVORY)
body([(2.03, -0.14, 1.96, 4.20, 0.13), (2.10, -0.14, 1.96, 4.20, 0.13),
      (2.20, -0.14, 1.78, 4.02, 0.11)], IVORY)
for side in [-1, 1]:
    for y, width in [(-1.45, 1.1), (-0.22, 1.14), (1.235, 1.47)]:
        for inset, x, tint in [(0, 0.942, RUBBER), (0.036, 0.954, GLASS)]:
            shape = outline(y, 1.665, width - 2 * inset, 0.592 - 2 * inset, 0.044)
            panel([(a - max(0, b - 1.37) * 0.36 if a > 1.6 else a, b)
                   for a, b in shape], "x", side * x, 0.016, tint)
        box(0.964 * side, y - 0.16, 1.665, 0.012, 0.024, 0.54, RUBBER)
    tube((side * 0.92, 1.74, 1.33), (side * 1.09, 1.67, 1.54), 0.025, IRON)
    box(side * 1.095, 1.69, 1.55, 0.16, 0.099, 0.256, IRON, 0.03)
    box(side * 1.095, 1.635, 1.55, 0.12, 0.016, 0.21, SILVER)
    for y, r, color in [(2.215, 0.167, IRON), (2.25, 0.137, SILVER), (2.275, 0.11, "FFF5C0")]:
        tube((side * 0.64, 2.19, 1.02), (side * 0.64, y, 1.02), r, color)
    box(side * 0.64, 2.211, 0.776, 0.202, 0.03, 0.065, GOLD)
for h in [0.85, 0.94, 1.03, 1.12]:
    box(0, 2.205, h, 0.81, 0.021, 0.045, IRON)
for inset, depth, color in [(0, 0.01, RUBBER), (0.04, 0.023, GLASS)]:
    poly = outline(0, 1.67, 1.63 - 2 * inset, 0.61 - 2 * inset, 0.046)
    loft([[(x, 2.20 - (z - 1.27) * 0.28 / 0.77 + depth + off, z)
           for x, z in poly] for off in [-0.019, 0]], color)
for x in [-0.42, 0.34]:
    tube((x - 0.22, 2.176, 1.39), (x + 0.24, 2.14, 1.52), 0.016, IRON, 6)

# Split rear glazing, signal clusters and roof access.
for side in [-1, 1]:
    for inset, y, tint in [(0, -2.206, RUBBER), (0.036, -2.217, GLASS)]:
        panel(outline(side * 0.409, 1.665, 0.749 - 2 * inset, 0.59 - 2 * inset, 0.05),
              "y", y, 0.016, tint)
    box(side * 0.755, -2.218, 0.91, 0.175, 0.064, 0.434, RUBBER, 0.024)
    for z, h, color in [(1.039, 0.113, GOLD), (0.9, 0.142, "FF2820"), (0.775, 0.07, IVORY)]:
        box(side * 0.755, -2.253, z, 0.129, 0.048, h, color, 0.012)
box(0, -2.215, 2.003, 0.484, 0.05, 0.052, "FF3220")
box(0.08, -2.211, 1.18, 0.2, 0.039, 0.039, IRON)
for x in [0.245, 0.574]:
    tube((x, -2.307, 0.57), (x, -2.307, 2.26), 0.027, IRON, 8)
    for z in [0.61, 2.23]:
        tube((x, -2.307, z), (x, -2.064, z), 0.027, IRON, 8)
for i in range(7):
    z = 0.679 + i * 0.246
    tube((0.245, -2.307, z), (0.574, -2.307, z), 0.023, SILVER, 8)

# Spare tyre with a printed alpine patch.
for y, r, color in [(-2.39, 0.36, RUBBER), (-2.405, 0.314, IVORY), (-2.413, 0.291, TEAL)]:
    tube((-0.304, -2.18, 1.114), (-0.304, y, 1.114), r, color, 20)
tube((-0.2, -2.414, 1.24), (-0.2, -2.42, 1.24), 0.062, GOLD)
panel([(-0.56, 1.02), (-0.365, 1.29), (-0.18, 1.02)], "y", -2.424, 0.008, IVORY)
panel([(-0.37, 1.02), (-0.185, 1.19), (-0.063, 1.02)], "y", -2.434, 0.008, IVORY)
box(-0.304, -2.422, 0.978, 0.366, 0.015, 0.024, GOLD)

# Roof rack, slats, camping trunk and rolled sleeping mat.
for x in [-0.73, 0.73]:
    box(x, -0.47, 2.277, 0.059, 2.87, 0.12, IRON)
for i in range(10):
    box(0, -1.77 + i * 0.29, 2.261, 1.44, 0.177, 0.064, LEATHER)
for y in [-1.86, 0.92, -0.55]:
    box(0, y, 2.226, 1.58, 0.076, 0.076, IRON)
box(0, -0.47, 2.42, 1.29, 1.34, 0.244, TEAL, 0.086)
box(0, -0.47, 2.54, 1.32, 1.37, 0.102, "58AAA0", 0.084)
tube((-0.63, -1.475, 2.465), (0.63, -1.475, 2.465), 0.172, GOLD)
for x in [-0.391, 0.391]:
    box(x, -0.47, 2.442, 0.071, 1.4, 0.317, RUBBER)
    tube((x - 0.038, -1.475, 2.465), (x + 0.038, -1.475, 2.465), 0.183, LEATHER)
finish("Camper")

for side, suffix in [(-1, "L"), (1, "R")]:
    for y, axle in [(1.45, "F"), (-1.45, "R")]:
        for start, end, radius, color in [
            (0.775, 1.005, 0.36, RUBBER), (1, 1.016, 0.26, BLACK),
            (1.01, 1.027, 0.224, IVORY), (1.02, 1.035, 0.14, IRON),
            (1.03, 1.048, 0.095, SILVER)]:
            tube((side * start, y, 0.36), (side * end, y, 0.36), radius, color, 16)
        for i in range(6):
            a = math.tau * i / 6
            yz = y + 0.18 * math.cos(a), 0.36 + 0.18 * math.sin(a)
            tube((side * 1.026, *yz), (side * 1.031, *yz), 0.027, RUBBER, 6)
        finish("Wheel" + axle + suffix, (side * 0.89, y, 0.36))

bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB", export_yup=True,
                          export_animations=False, export_vertex_color="ACTIVE")
