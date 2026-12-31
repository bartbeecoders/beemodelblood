# Made toys.glb, with the `bpy` that Blender 5.3 has on PyPI:  python make.py toys.glb
import math
import sys

import bpy

bpy.ops.wm.read_factory_settings(use_empty=True)


def stuff(name, color, metal=0.0, rough=0.5, **more):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    for k, v in more.items():
        b.inputs[k.replace("_", " ")].default_value = v
    return m, b


def put(name, made, smooth=False):
    o = bpy.context.object
    o.name = o.data.name = name
    if made:
        o.data.materials.append(made)
    if smooth:
        bpy.ops.object.shade_smooth()
    return o


# A picture on two things: squares, with a light one in the middle of each.
size = 64
image = bpy.data.images.new("squares", size, size)
image.pixels = [v for y in range(size) for x in range(size) for v in ((0.9, 0.75, 0.4, 1) if (x // 8 + y // 8) % 2 else (0.35, 0.12, 0.05, 1))]
image.pack()
squares, b = stuff("Squares", (1, 1, 1))
t = squares.node_tree.nodes.new("ShaderNodeTexImage")
t.image = image
squares.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
grey, _ = stuff("Floor", (0.25, 0.27, 0.3), rough=0.8)
gold, _ = stuff("Gold", (1.0, 0.6, 0.15), metal=1.0, rough=0.25)
red, _ = stuff("Red", (0.7, 0.03, 0.03), rough=0.3)
glow, _ = stuff("Lamp", (0, 0, 0), Emission_Color=(0.2, 0.6, 1, 1), Emission_Strength=4.0)

bpy.ops.mesh.primitive_plane_add(size=9)
put("Floor", grey)
bpy.ops.mesh.primitive_cube_add(size=1.4, location=(-2, 0, 0.7), rotation=(0, 0, 0.4))
crate = put("Crate", squares)
bpy.ops.object.duplicate(linked=True)
bpy.context.object.location = (-1.8, 0.1, 1.9)
bpy.context.object.scale = (0.7, 0.7, 0.7)
bpy.context.object.name = "Small crate"
bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=16, radius=0.8, location=(0.3, 0.4, 0.8))
put("Ball", gold, True)
bpy.ops.mesh.primitive_torus_add(major_segments=32, minor_segments=12, major_radius=0.8, minor_radius=0.25, location=(2.4, 0, 1.05), rotation=(math.pi / 2, 0, 0))
ring = put("Ring", red, True)
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.2, location=(0, 0, 0))
bead = put("Bead", glow, True)
bead.parent = ring
bead.location = (0.8, 0, 0.5)
# The ring turns once in two seconds, and the bead with it.
for frame, turn in ((1, 0), (25, math.pi), (49, 2 * math.pi)):
    ring.rotation_euler = (math.pi / 2, 0, turn)
    ring.keyframe_insert("rotation_euler", frame=frame)
bpy.context.scene.frame_end = 49
bpy.ops.object.light_add(type="POINT", location=(3, -4, 5))
bpy.context.object.data.energy = 900
bpy.ops.object.camera_add(location=(5, -7, 4.2), rotation=(1.12, 0, 0.6))
bpy.context.scene.camera = bpy.context.object
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format="GLB", export_cameras=True, export_lights=True, export_yup=True)
