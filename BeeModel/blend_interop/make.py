# Makes random scenes for tools/test_blender.sh, in Blender or with its Python module (`pip install bpy`):
#   blender -b --factory-startup -P make.py -- OUT FIRST LAST
#   python3 make.py OUT FIRST LAST        writes OUT/r<version>_<number>.blend for each number
import math
import os
import random
import sys

import bpy

R = random.Random()
NAMES = ["Box", "Wärme", "a.001", "Très long " * 5, "x|y", "日本"]


def vec(a, b, n=3):
    return tuple(R.uniform(a, b) for _ in range(n))


def chance(p):
    return R.random() < p


def give(o, **all):
    # Not every version has every setting.
    for k, v in all.items():
        try:
            setattr(o, k, v)
        except (AttributeError, TypeError, ValueError):
            pass


def any_value(s):
    try:
        v = s.default_value
        if s.type == "VALUE":
            s.default_value = R.choice([0.0, 1.0, 0.5, R.uniform(-1, 2), R.uniform(0, 10)])
        elif s.type == "INT":
            s.default_value = R.randrange(0, 8)
        elif s.type in ("RGBA", "VECTOR", "ROTATION"):
            for i in range(min(3, len(v))):
                v[i] = R.choice([0.0, 1.0, R.random(), R.uniform(-2, 2) if s.type != "RGBA" else R.random()])
    except (AttributeError, TypeError, ValueError):
        pass


def any_settings(n):
    for p in n.bl_rna.properties:
        if p.is_readonly or p.identifier in ("location", "parent", "mute", "hide", "name", "label", "select", "color", "bl_idname", "bl_label", "bl_description", "bl_icon", "width", "height", "bl_width_default", "bl_height_default"):
            continue
        try:
            if p.type == "ENUM" and not p.is_enum_flag and chance(0.5):
                setattr(n, p.identifier, R.choice([i.identifier for i in p.enum_items]))
            elif p.type == "BOOLEAN" and not p.is_array and chance(0.3):
                setattr(n, p.identifier, chance(0.5))
            elif p.type == "INT" and chance(0.3):
                setattr(n, p.identifier, R.randrange(0, 6))
            elif p.type == "FLOAT" and not p.is_array and chance(0.3):
                setattr(n, p.identifier, R.uniform(0, 2))
        except (AttributeError, TypeError, ValueError, RuntimeError):
            pass
    r = getattr(n, "color_ramp", None)
    if r:
        r.color_mode = R.choice(["RGB", "RGB", "HSV", "HSL"])
        r.interpolation = R.choice(["LINEAR", "EASE", "CONSTANT", "CARDINAL", "B_SPLINE"])
        for _ in range(R.randrange(4)):
            r.elements.new(R.random()).color = (*vec(0, 1), R.choice([1, R.random()]))
        for e in r.elements:
            if chance(0.4):
                e.color = (*vec(0, 1), 1)
    m = getattr(n, "mapping", None)
    if m and hasattr(m, "curves"):
        change_curves(m)


def change_curves(m):
    for c in m.curves:
        for _ in range(R.randrange(3)):
            p = c.points.new(R.random(), R.random())
            p.handle_type = R.choice(["AUTO", "VECTOR", "AUTO_CLAMPED"])
    give(m, extend=R.choice(["HORIZONTAL", "EXTRAPOLATED"]))
    m.update()


SHADERS = ["BsdfPrincipled"] * 8 + ["BsdfDiffuse", "BsdfAnisotropic", "BsdfGlossy", "BsdfGlass", "BsdfTransparent", "Emission", "MixShader", "MixShader", "AddShader", "BsdfMetallic", "BsdfTranslucent", "SubsurfaceScattering", "BsdfSheen", "BsdfRefraction", "Holdout"]
VALUES = ["TexImage"] * 5 + ["TexNoise", "TexVoronoi", "TexWave", "TexChecker", "TexGradient", "TexMagic", "TexBrick", "TexCoord", "UVMap", "Attribute", "VertexColor", "NewGeometry", "Mapping", "Mapping", "Mapping", "ValToRGB", "ValToRGB", "RGBCurve", "FloatCurve", "Mix", "Mix", "Mix", "HueSaturation", "BrightContrast", "Gamma", "Invert", "RGBToBW", "Clamp", "SeparateColor", "SeparateXYZ", "CombineColor", "CombineXYZ", "MapRange", "Math", "Math", "Math", "VectorMath", "VectorMath", "AmbientOcclusion", "Bump", "NormalMap", "Fresnel", "LayerWeight", "LightPath", "ObjectInfo", "RGB", "Value", "Blackbody", "VectorRotate", "Displacement", "Tangent", "Bevel", "MixRGB", "TexEnvironment"]


def net(t, end, pictures, groups=(), most=14):
    made = []
    for _ in range(R.randrange(2, most)):
        k = R.choice(VALUES) if chance(0.7) else R.choice(SHADERS)
        try:
            n = t.nodes.new("ShaderNode" + k) if chance(0.95) else t.nodes.new("NodeReroute")
        except RuntimeError:
            continue
        any_settings(n)
        if k in ("TexImage", "TexEnvironment") and pictures and hasattr(n, "image"):
            n.image = R.choice(pictures)
        for s in n.inputs:
            if chance(0.35):
                any_value(s)
        made.append(n)
    for g in groups:
        if chance(0.4):
            n = t.nodes.new("ShaderNodeGroup")
            n.node_tree = g
            made.append(n)
    R.shuffle(made)
    line(t, made, end)
    for n in made:
        n.location = vec(-900, 900, 2)
        if chance(0.05):
            n.mute = True


def line(t, made, end):
    # From an earlier one to a later one, so that there are no rings.
    for i, n in enumerate(made + [end]):
        for s in n.inputs:
            if n is not end and not chance(0.45):
                continue
            before = [o for m in made[:i] for o in m.outputs if (o.type == "SHADER") == (s.type == "SHADER") and o.enabled and not m == n]
            if before and s.enabled:
                t.links.new(R.choice(before), s)


def group(i, pictures):
    g = bpy.data.node_groups.new("Group %d" % i, "ShaderNodeTree")
    for name, kind in (("A", "NodeSocketColor"), ("B", "NodeSocketFloat"), ("C", "NodeSocketVector")):
        g.interface.new_socket(name, in_out="INPUT", socket_type=kind)
        if chance(0.7):
            g.interface.new_socket(name, in_out="OUTPUT", socket_type=kind)
    g.interface.new_socket("S", in_out="OUTPUT", socket_type="NodeSocketShader")
    n = g.nodes.new("NodeGroupInput")
    end = g.nodes.new("NodeGroupOutput")
    net(g, end, pictures, most=8)
    for s in end.inputs:
        if not s.is_linked and s.type != "SHADER" and chance(0.6):
            g.links.new(R.choice([o for o in n.outputs if o.name]), s)
    return g


def material(i, pictures, groups):
    m = bpy.data.materials.new(R.choice(NAMES))
    give(m, use_nodes=True, diffuse_color=(*vec(0, 1), 1), metallic=R.random(), roughness=R.random())
    if not m.node_tree:
        return m
    t = m.node_tree
    b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
    end = next(n for n in t.nodes if n.type == "OUTPUT_MATERIAL")
    for s in b.inputs:
        if chance(0.25):
            any_value(s)
    how = R.random()
    if how < 0.25:
        p = t.nodes.new("ShaderNodeTexImage")
        p.image = R.choice(pictures)
        any_settings(p)
        t.links.new(p.outputs[0], b.inputs["Base Color"])
        if chance(0.4):
            t.links.new(p.outputs[1], b.inputs["Alpha"])
        if chance(0.5):
            q = t.nodes.new("ShaderNodeMapping")
            any_settings(q)
            for s in q.inputs[1:]:
                any_value(s)
            c = t.nodes.new("ShaderNodeTexCoord")
            t.links.new(R.choice(c.outputs[:4]), q.inputs[0])
            t.links.new(q.outputs[0], p.inputs[0])
    elif how < 0.8:
        if chance(0.6):
            t.nodes.remove(b)
        net(t, end, pictures, groups)
    return m


def mesh(i, materials):
    m = bpy.data.meshes.new("Mesh %d" % i)
    n = R.randrange(2, 5)
    points = [(x / 2 + R.uniform(-.2, .2), y / 2 + R.uniform(-.2, .2), R.uniform(-.5, .5)) for y in range(n) for x in range(n)]
    faces = [(y * n + x, y * n + x + 1, y * n + n + x + 1, y * n + n + x) for y in range(n - 1) for x in range(n - 1)]
    if chance(0.3):
        faces[0] = faces[0][:3]
    m.from_pydata(points, [], faces if chance(0.95) else [])
    for k in range(R.randrange(3)):
        l = m.uv_layers.new(name=["UVMap", "Other"][k])
        for d in l.data:
            d.uv = vec(-1, 2, 2)
        l.active_render = chance(0.5)
    if chance(0.3):
        a = m.attributes.new(R.choice(["Col", "Paint"]), R.choice(["FLOAT_COLOR", "BYTE_COLOR", "FLOAT", "FLOAT_VECTOR"]), R.choice(["POINT", "CORNER"]))
        for d in a.data:
            if hasattr(d, "color"):
                d.color = (*vec(0, 1), 1)
            elif hasattr(d, "vector"):
                d.vector = vec(0, 1)
            else:
                d.value = R.random()
    for k in range(R.randrange(4)):
        m.materials.append(R.choice(materials) if chance(0.9) else None)
    for p in m.polygons:
        p.use_smooth = chance(0.5)
        p.material_index = R.randrange(5)
    for e in m.edges:
        e.use_edge_sharp = chance(0.2)
        e.use_seam = chance(0.2)
    if chance(0.3) and len(m.edges):
        m.attributes.new("crease_edge", "FLOAT", "EDGE").data[0].value = R.random()
    if chance(0.2) and len(m.polygons):
        m.normals_split_custom_set([vec(-1, 1) for _ in m.loops])
    return m


def keys(o, path, n):
    for f in sorted(R.sample(range(-5, 60), R.randrange(1, 5))):
        v = getattr(o, path)
        try:
            if hasattr(v, "__len__"):
                for i in range(len(v)):
                    v[i] += R.uniform(-.5, .5)
            elif isinstance(v, bool):
                setattr(o, path, chance(0.5))
            else:
                setattr(o, path, v * R.uniform(0.5, 1.5) + 0.1)
            o.keyframe_insert(path, frame=f)
        except (TypeError, AttributeError, RuntimeError):
            return
    d = o.id_data.animation_data
    if not d or not d.action:
        return
    curves = getattr(d.action, "fcurves", None)
    if curves is None:
        curves = [c for l in d.action.layers for s in l.strips for b in s.channelbags for c in b.fcurves]
    for c in curves:
        give(c, extrapolation=R.choice(["CONSTANT", "LINEAR"]))
        if chance(0.2):
            c.modifiers.new("CYCLES")
        for k in c.keyframe_points:
            give(k, interpolation=R.choice(["BEZIER", "BEZIER", "LINEAR", "CONSTANT", "SINE", "BOUNCE", "ELASTIC", "BACK"]), easing=R.choice(["AUTO", "EASE_IN", "EASE_OUT", "EASE_IN_OUT"]), handle_left_type=R.choice(["FREE", "AUTO", "VECTOR", "ALIGNED"]))


MODIFIERS = {"MIRROR": ["use_clip", "use_mirror_merge", "merge_threshold"], "ARRAY": ["count", "use_relative_offset", "use_constant_offset", "use_merge_vertices"], "SOLIDIFY": ["thickness", "offset", "use_even_offset"], "SUBSURF": ["levels", "render_levels", "use_creases"], "BEVEL": ["width", "segments", "limit_method", "offset_type", "profile"], "DECIMATE": ["ratio"], "REMESH": ["voxel_size"], "EDGE_SPLIT": ["split_angle", "use_edge_angle"], "WEIGHTED_NORMAL": [], "WELD": [], "DISPLACE": [], "TRIANGULATE": [], "BOOLEAN": ["operation"]}
CONSTRAINTS = ["COPY_LOCATION", "COPY_ROTATION", "COPY_SCALE", "COPY_TRANSFORMS", "LIMIT_LOCATION", "TRACK_TO", "DAMPED_TRACK", "CHILD_OF", "FLOOR", "LIMIT_ROTATION", "STRETCH_TO"]


def armature(i, D):
    a = D.armatures.new("Rig %d" % i)
    o = D.objects.new("Rig %d" % i, a)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT")
    made = []
    for k in range(R.randrange(1, 6)):
        b = a.edit_bones.new("Bone %d" % k)
        b.head = vec(-1, 1)
        b.tail = tuple(h + d for h, d in zip(b.head, vec(.1, 1)))
        b.roll = R.uniform(-3, 3)
        if made and chance(0.8):
            b.parent = R.choice(made)
            b.use_connect = chance(0.4)
        give(b, use_deform=chance(0.8), use_inherit_rotation=chance(0.8), inherit_scale=R.choice(["FULL", "FULL", "FIX_SHEAR", "ALIGNED", "AVERAGE", "NONE", "NONE_LEGACY"]), use_local_location=chance(0.8))
        made.append(b)
    bpy.ops.object.mode_set(mode="OBJECT")
    for b in o.pose.bones:
        b.rotation_mode = R.choice(["XYZ", "QUATERNION", "ZXY", "AXIS_ANGLE"])
        if chance(0.6):
            b.location, b.rotation_euler, b.scale = vec(-.3, .3), vec(-1, 1), vec(.7, 1.3)
            b.rotation_quaternion = vec(-1, 1, 4)
        if chance(0.3):
            keys(b, R.choice(["location", "scale", "rotation_euler", "rotation_quaternion"]), 4)
    return o


def scene(path, seed):
    R.seed(seed)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s, D = bpy.context.scene, bpy.data
    pictures = []
    for i in range(3):
        im = D.images.new("Pic %d" % i, 8, 4, alpha=i != 1)
        im.pixels = [c for y in range(4) for x in range(8) for c in (x / 8, y / 4, R.random(), 1.0 if i != 2 else R.random())]
        im.pack()
        im.colorspace_settings.name = R.choice(["sRGB", "sRGB", "Non-Color"])
        im.alpha_mode = R.choice(["STRAIGHT", "PREMUL", "CHANNEL_PACKED", "NONE"])
        pictures.append(im)
    groups = [group(i, pictures) for i in range(2)]
    materials = [material(i, pictures, groups) for i in range(R.randrange(1, 7))]
    folders = [s.collection]
    for i in range(R.randrange(4)):
        c = D.collections.new("Folder %d" % i)
        give(c, color_tag=R.choice(["NONE", "COLOR_01", "COLOR_05", "COLOR_08"]), hide_render=chance(0.2))
        R.choice(folders).children.link(c)
        folders.append(c)
    shapes = [mesh(i, materials) for i in range(R.randrange(1, 4))]
    apart = D.collections.new("Apart")
    all = []
    for i in range(R.randrange(2, 12)):
        k = R.random()
        if k < 0.55:
            d = R.choice(shapes)
        elif k < 0.7:
            d = D.lights.new("Light", R.choice(["POINT", "SUN", "SPOT", "AREA"]))
            give(d, energy=R.uniform(0, 100), color=vec(0, 1), shadow_soft_size=R.random(), size=R.random(), size_y=R.random(), shape=R.choice(["SQUARE", "RECTANGLE", "DISK", "ELLIPSE"]), spot_size=R.uniform(.1, 3), spot_blend=R.random(), exposure=R.choice([0, 1.5]), use_temperature=chance(.3), temperature=R.uniform(1500, 9000), normalize=chance(.7), angle=R.random())
            if chance(0.3):
                keys(d, R.choice(["energy", "color", "shadow_soft_size"]), 4)
        elif k < 0.8:
            d = D.cameras.new("Camera")
            give(d, type=R.choice(["PERSP", "PERSP", "ORTHO"]), lens=R.uniform(10, 200), ortho_scale=R.uniform(1, 9), shift_x=R.uniform(-1, 1), shift_y=R.uniform(-1, 1), sensor_fit=R.choice(["AUTO", "HORIZONTAL", "VERTICAL"]), clip_start=R.random())
            give(d.dof, use_dof=chance(.5), aperture_fstop=R.uniform(.05, 20), focus_distance=R.uniform(0, 9))
            if all and chance(0.4):
                d.dof.focus_object = R.choice(all)
            if chance(0.3):
                keys(d, R.choice(["lens", "shift_x"]), 4)
        elif k < 0.95:
            d = None
        else:
            d = D.curves.new("Curve", "CURVE")
        o = D.objects.new(R.choice(NAMES), d)
        R.choice(folders if chance(0.85) else [apart]).objects.link(o)
        o.rotation_mode = R.choice(["XYZ", "XYZ", "XYZ", "QUATERNION", "YZX", "AXIS_ANGLE"])
        o.location, o.rotation_euler, o.scale = vec(-5, 5), vec(-3, 3), R.choice([(1, 1, 1), vec(.3, 2), vec(-2, 2)])
        o.rotation_quaternion = vec(-1, 1, 4)
        if chance(0.1):
            o.delta_location, o.delta_rotation_euler, o.delta_scale = vec(-1, 1), vec(-1, 1), vec(.5, 2)
        give(o, hide_render=chance(.1), hide_viewport=chance(.1), hide_select=chance(.1), visible_camera=chance(.9), visible_shadow=chance(.9), visible_diffuse=chance(.9), visible_glossy=chance(.9), display_type=R.choice(["TEXTURED", "TEXTURED", "WIRE"]))
        if all and chance(0.35):
            o.parent = R.choice(all)
            if chance(0.5):
                o.matrix_parent_inverse = o.parent.matrix_world.inverted_safe()
        if chance(0.3):
            keys(o, R.choice(["location", "rotation_euler", "scale", "rotation_quaternion", "hide_render"]), 4)
        all.append(o)
    if chance(0.35):
        rig = armature(0, D)
        for o in R.sample(all, min(2, len(all))):
            if o.type == "MESH" and chance(.7):
                for b in rig.data.bones:
                    g = o.vertex_groups.new(name=b.name)
                    for p in range(len(o.data.vertices)):
                        if chance(0.5):
                            g.add([p], R.random(), "REPLACE")
                o.modifiers.new("Rig", "ARMATURE").object = rig
            elif chance(.7):
                o.parent, o.parent_type, o.parent_bone = rig, "BONE", R.choice(rig.data.bones).name
        give(rig.data, pose_position=R.choice(["POSE", "POSE", "REST"]))
        all.append(rig)
    for o in all:
        if o.type == "MESH":
            for _ in range(R.randrange(3)):
                k = R.choice(list(MODIFIERS))
                try:
                    m = o.modifiers.new(k, k)
                except (TypeError, RuntimeError):
                    continue
                if not m:
                    continue
                any_settings(m)
                if k == "SUBSURF":
                    m.levels, m.render_levels = R.randrange(3), R.randrange(3)
                if k == "BOOLEAN":
                    m.operand_type = "OBJECT"
                    q = R.choice([q for q in all if q.type == "MESH"])
                    m.object = None if q == o else q
                give(m, show_viewport=chance(.8), show_render=chance(.8))
        if chance(0.2) and o.type != "ARMATURE":
            k = o.constraints.new(R.choice(CONSTRAINTS))
            give(k, target=R.choice(all), influence=R.choice([1, 1, .5]))
            if getattr(k, "target", None) == o:
                k.target = None
    if chance(0.5):
        for _ in range(R.randrange(1, 3)):
            o = D.objects.new("Copy", None)
            s.collection.objects.link(o)
            o.instance_type, o.instance_collection = "COLLECTION", apart
            o.location, o.rotation_euler, o.scale = vec(-9, 9), vec(-3, 3), vec(.5, 2)
    cameras = [o for o in all if o.type == "CAMERA"]
    if cameras:
        s.camera = R.choice(cameras)
    w = D.worlds.new("World")
    s.world = w
    give(w, use_nodes=True)
    if w.node_tree:
        t = w.node_tree
        b = next((n for n in t.nodes if n.type == "BACKGROUND"), None)
        if b:
            for i in b.inputs:
                any_value(i)
            if chance(0.4):
                e = t.nodes.new("ShaderNodeTexEnvironment")
                e.image = pictures[0]
                t.links.new(e.outputs[0], b.inputs[0])
                if chance(0.6):
                    q = t.nodes.new("ShaderNodeMapping")
                    q.inputs["Rotation"].default_value = (0, 0, R.uniform(-3, 3))
                    t.links.new(t.nodes.new("ShaderNodeTexCoord").outputs["Generated"], q.inputs[0])
                    t.links.new(q.outputs[0], e.inputs[0])
    give(s.render, resolution_x=R.randrange(100, 3000), resolution_y=R.randrange(100, 3000), resolution_percentage=R.choice([100, 50]), fps=R.choice([24, 30, 60]), fps_base=R.choice([1, 1.001]))
    give(s, frame_start=R.randrange(0, 5), frame_end=R.randrange(20, 60), gravity=vec(-10, 10), use_gravity=chance(.8))
    s.frame_set(R.randrange(0, 40))
    v = s.view_settings
    give(v, view_transform=R.choice(["AgX", "Filmic", "Standard", "Khronos PBR Neutral", "Raw"]))
    try:
        v.look = R.choice([i.identifier for i in v.bl_rna.properties["look"].enum_items] + ["AgX - Punchy", "AgX - High Contrast", "None"])
    except TypeError:
        pass
    give(v, exposure=R.uniform(-2, 2), gamma=R.uniform(.5, 2), use_curve_mapping=chance(.3))
    if v.use_curve_mapping:
        change_curves(v.curve_mapping)
    if chance(0.3):
        try:
            bpy.ops.rigidbody.world_add()
            bodies = [o for o in all if o.type == "MESH"][:4]
            for o in bodies:
                with bpy.context.temp_override(object=o, active_object=o, selected_objects=[o]):
                    bpy.ops.rigidbody.object_add()
                give(o.rigid_body, type=R.choice(["ACTIVE", "PASSIVE"]), mass=R.uniform(0, 9), collision_shape=R.choice(["BOX", "SPHERE", "CONVEX_HULL", "MESH", "COMPOUND"]), kinematic=chance(.2), enabled=chance(.9), friction=R.random(), restitution=R.random())
            for k in range(2):
                e = D.objects.new("Joint", None)
                s.collection.objects.link(e)
                with bpy.context.temp_override(object=e, active_object=e, selected_objects=[e]):
                    bpy.ops.rigidbody.constraint_add(type=R.choice(["FIXED", "POINT", "HINGE", "SLIDER", "PISTON", "GENERIC", "MOTOR"]))
                give(e.rigid_body_constraint, object1=R.choice(bodies), object2=R.choice(bodies), use_limit_ang_z=chance(.5), limit_ang_z_lower=R.uniform(-2, 0), limit_ang_z_upper=R.uniform(-1, 2), use_limit_lin_x=chance(.5), limit_lin_x_lower=R.uniform(-2, 0), use_breaking=chance(.3), use_motor_ang=chance(.5), use_motor_lin=chance(.5))
        except (RuntimeError, IndexError):
            pass
    bpy.context.view_layer.update()
    bpy.ops.wm.save_as_mainfile(filepath=path, compress=chance(0.5), copy=True)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    for i in range(int(a[1]), int(a[2])):
        p = os.path.join(os.path.abspath(a[0]), "r%d%d_%04d.blend" % (bpy.app.version[0], bpy.app.version[1], i))
        try:
            scene(p, i)
        except Exception as e:
            print("left out", i, type(e).__name__, e, "at line", e.__traceback__.tb_next.tb_lineno if e.__traceback__.tb_next else "")
