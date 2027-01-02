# What Blender runs to make a .blend for File, Export. It gets the folder where table.json, numbers.bin and the
# pictures are, and leaves out.blend there. All that comes from the scene is read as numbers and names, never run.
# After a change: tools/gen_make.py puts it into ../src/maker.blood.
import bpy, json, math, mathutils, os, sys
import numpy as np

print("BEE here", flush=True)

if bpy.app.version < (4, 2, 0):
    print("BEE wrong Blender 4.2 or newer is needed; this is " + bpy.app.version_string, flush=True)
    sys.exit(3)
D = sys.argv[-1]
with open(os.path.join(D, "table.json"), encoding="utf-8") as f: T = json.load(f)
N = np.memmap(os.path.join(D, "numbers.bin"), dtype=np.uint8, mode="r") if os.path.getsize(os.path.join(D, "numbers.bin")) else np.zeros(0, np.uint8)
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
missed = set()
F0, FN = T["setup"]["first"], T["setup"]["count"]
def arr(at, n, kind="<f4"): return np.frombuffer(N[at:at + n * 4].tobytes(), dtype=kind)
def by_columns(v): return mathutils.Matrix([[v[c * 4 + r] for c in range(4)] for r in range(4)])

def put(o, name, value):
    # A setting that this version doesn't have is left alone.
    try: setattr(o, name, value)
    except (AttributeError, TypeError, ValueError): missed.add(name)

pictures = {}
def picture(i, numbers=False):
    # One that holds colours in one place and numbers in another is there twice: that is a setting of the picture itself.
    p = T["pictures"][i]
    if p[0].endswith((".hdr", ".exr")): numbers = False
    if (i, numbers) not in pictures:
        m = bpy.data.images.load(os.path.join(D, p[0]))
        m.name = p[1]
        m.pack()
        m.filepath = "//" + bpy.path.clean_name(os.path.splitext(p[1])[0]) + os.path.splitext(p[0])[1]
        if numbers: m.colorspace_settings.name = "Non-Color"
        pictures[i, numbers] = m
    return pictures[i, numbers]

OF_MATH = {"Square Root": "SQRT", "Fraction": "FRACT", "Inverse Square Root": "INVERSE_SQRT", "To Radians": "RADIANS", "To Degrees": "DEGREES", "Hyperbolic Sine": "SINH", "Hyperbolic Cosine": "COSH", "Hyperbolic Tangent": "TANH", "Truncate": "TRUNC", "Ping-Pong": "PINGPONG", "Smooth Minimum": "SMOOTH_MIN", "Smooth Maximum": "SMOOTH_MAX"}
OF_VECTORS = {"Cross": "CROSS_PRODUCT", "Dot": "DOT_PRODUCT"}
OF_GRADIENTS = {"Quadratic Sphere": "QUADRATIC_SPHERE", "Sphere": "SPHERICAL"}
ONE = ("Dot", "Distance", "Length")
def big(s): return s.upper().replace(" ", "_")

class Net:
    # The nodes of a material as Blender's own. What is one node here is one there, but for a few that need help.
    KINDS = {"Value": "Value", "Color": "RGB", "Place": "TexCoord", "Mapping": "Mapping", "Noise": "TexNoise", "Voronoi": "TexVoronoi", "Wave": "TexWave", "Checker": "TexChecker", "Gradient": "TexGradient", "Brick": "TexBrick", "Magic": "TexMagic", "Ramp": "ValToRGB", "Mix": "Mix", "Math": "Math", "Range": "MapRange", "Hue": "HueSaturation", "Bright": "BrightContrast", "Invert": "Invert", "Gamma": "Gamma", "Picture": "TexImage", "Bump": "Bump", "Normal Map": "NormalMap", "Vector Math": "VectorMath"}
    INS = {"Mapping": ["Vector", "Location", "Rotation", "Scale"], "Noise": ["Vector", "Scale", "Detail", "Roughness", "Lacunarity", "Distortion"], "Voronoi": ["Vector", "Scale", "Randomness"], "Wave": ["Vector", "Scale", "Distortion", "Detail", "Detail Scale", "Detail Roughness", "Phase Offset"], "Checker": ["Vector", "Color1", "Color2", "Scale"], "Gradient": ["Vector"], "Brick": ["Vector", "Color1", "Color2", "Mortar", "Scale", "Mortar Size", "Mortar Smooth", "Bias", "Brick Width", "Row Height"], "Magic": ["Vector", "Scale", "Distortion"], "Ramp": ["Fac"], "Range": ["Value", "From Min", "From Max", "To Min", "To Max"], "Hue": ["Color", "Hue", "Saturation", "Value", "Fac"], "Bright": ["Color", "Bright", "Contrast"], "Invert": ["Color", "Fac"], "Gamma": ["Color", "Gamma"], "Picture": ["Vector"], "Bump": ["Strength", "Distance", "Height", "Normal"], "Normal Map": ["Strength", "Color"]}
    OUTS = {"Value": ["Value"], "Color": ["Color"], "Place": ["Generated", "Object", "UV", "Normal"], "Mapping": ["Vector"], "Noise": ["Fac", "Color"], "Voronoi": ["Distance", "Color"], "Wave": ["Fac"], "Checker": ["Color", "Fac"], "Gradient": ["Fac"], "Brick": ["Color", "Fac"], "Magic": ["Color", "Fac"], "Ramp": ["Color"], "Math": ["Value"], "Range": ["Result"], "Hue": ["Color"], "Bright": ["Color"], "Invert": ["Color"], "Gamma": ["Color"], "Picture": ["Color", "Alpha"], "Bump": ["Normal"], "Normal Map": ["Normal"]}
    ALSO = {"Fac": "Factor", "Bright": "Brightness"}
    def __init__(self, t, nodes):
        self.t, self.nodes, self.made, self.held = t, nodes, [], {}
        self.at = {n["id"]: i for i, n in enumerate(nodes)}
        for n in nodes: self.made.append(None if n["kind"] == "Surface" else self.make(n))
        for n, m in zip(nodes, self.made):
            if m is not None: self.fill(n, m)
    def new(self, kind, at):
        m = self.t.nodes.new("ShaderNode" + kind)
        m.location = (at[0], -at[1])
        return m
    def named(self, all, name):
        for want in (name, self.ALSO.get(name)):
            for s in all:
                if s.name == want and s.enabled: return s
        return next(s for s in all if s.name in (name, self.ALSO.get(name)))
    def make(self, n):
        k, way, at = n["kind"], n["way"], n["at"]
        # A picture that is missing is black here, and something glaring there.
        if k == "Picture" and n["picture"] is None: return self.new("RGB", at)
        if k in ("Split", "Join"):
            m = self.new(("Separate" if k == "Split" else "Combine") + ("Color" if way == "HSV" else "XYZ"), at)
            if way == "HSV": m.mode = "HSV"
            return m
        if k == "Rooms":
            # There is no such node: one colour of glass, and of the light of all its rooms together.
            a, b = self.new("RGB", at), self.new("RGB", (at[0], at[1] + 200.0))
            light, lit = n["ins"][6][0], min(1.0, max(0.0, n["ins"][3][0][0]))
            a.outputs[0].default_value, b.outputs[0].default_value = (0.05, 0.055, 0.065, 1.0), [v * lit * 0.5 for v in light] + [1.0]
            return (a.outputs[0], b.outputs[0])
        if k == "Wear":
            g = self.new("NewGeometry", at)
            def part(low, high, down):
                m = self.new("MapRange", (at[0] + 160.0, at[1] + down))
                m.inputs["From Min"].default_value, m.inputs["From Max"].default_value = low, high
                self.t.links.new(g.outputs["Pointiness"], m.inputs["Value"])
                return m.outputs["Result"]
            return (part(0.51, 0.58, 0.0), part(0.49, 0.42, 200.0), self.new("ObjectInfo", (at[0], at[1] + 300.0)).outputs["Random"])
        m = self.new(self.KINDS[k], at)
        if k == "Voronoi": m.feature = {"Second": "F2", "Edge": "DISTANCE_TO_EDGE"}.get(way, "F1")
        elif k == "Wave":
            words = way.split()
            m.wave_profile = {"Saw": "SAW", "Triangle": "TRI"}.get(words[0], "SIN")
            m.wave_type = words[-2].upper()
            put(m, "bands_direction" if words[-2] == "Bands" else "rings_direction", {"Sphere": "SPHERICAL"}.get(words[-1], words[-1].upper()))
        elif k == "Gradient": m.gradient_type = OF_GRADIENTS.get(way, big(way))
        elif k == "Mix":
            m.data_type = "RGBA"
            m.blend_type = big(way)
        elif k == "Math": m.operation = OF_MATH.get(way, big(way))
        elif k == "Range":
            m.interpolation_type = {"Smooth": "SMOOTHSTEP", "Smoother": "SMOOTHERSTEP"}.get(way, "LINEAR")
            m.clamp = way != "Free"
        elif k == "Bump": m.invert = way == "In"
        elif k == "Vector Math":
            try: m.operation = OF_VECTORS.get(way, big(way))
            except TypeError:
                # Before 5 a few of these are there for numbers only.
                self.t.nodes.remove(m)
                return self.apart(way, at)
        elif k == "Picture":
            m.projection = {"Box": "BOX", "Ball": "SPHERE"}.get(way.split()[0], "FLAT")
            if n["picture"] is not None:
                m.image = picture(n["picture"], way.endswith("Numbers"))
                # Its colours aren't darker where it is clear.
                if m.image.channels == 4: m.image.alpha_mode = "CHANNEL_PACKED"
        elif k == "Ramp":
            r = m.color_ramp
            r.interpolation = big(way)
            s = n["stops"]
            while len(r.elements) > 1: r.elements.remove(r.elements[-1])
            r.elements[0].position = 0.0
            for i in range(1, len(s)): r.elements.new(i / len(s))
            low, high = min(min(c) for p, c in s), max(max(c) for p, c in s)
            # Its colours can't be less than nothing there: then it goes from 0 to 1, and is made what it was after that.
            if low < 0.0:
                n["span"] = (max(high - low, 1e-9), low)
                s = [(p, [(v - low) / n["span"][0] for v in c]) for p, c in s]
            for e, (p, c) in zip(r.elements, s): e.color = c + [1.0]
            for i in reversed(range(len(s))): r.elements[i].position = s[i][0]
        return m

    def apart(self, way, at):
        a, b, j = self.new("SeparateXYZ", at), self.new("SeparateXYZ", at), self.new("CombineXYZ", at)
        for i in range(3):
            m = self.new("Math", at)
            m.operation = big(way)
            self.t.links.new(a.outputs[i], m.inputs[0])
            if m.inputs[1].enabled: self.t.links.new(b.outputs[i], m.inputs[1])
            self.t.links.new(m.outputs[0], j.inputs[i])
        return (a, b, j)
    def input(self, n, m, i):
        k = n["kind"]
        if k in ("Split", "Join", "Math"): return m.inputs[i]
        if k == "Mix": return m.inputs[(0, 6, 7)[i]]
        if k == "Vector Math": return (m[i].inputs[0] if i < 2 else None) if type(m) is tuple else m.inputs[i]
        names = self.INS.get(k, [])
        return self.named(m.inputs, names[i]) if i < len(names) else None
    def set(self, s, v, at):
        # A slot may take less than a value here can be: then a node gives it.
        if s.type == "VALUE":
            s.default_value = v[0]
            if abs(s.default_value - v[0]) <= 1e-6 * max(1.0, abs(v[0])): return
            m = self.new("Value", at)
            m.outputs[0].default_value = v[0]
        elif s.type in ("VECTOR", "RGBA"):
            for i in range(3): s.default_value[i] = v[i]
            if all(abs(s.default_value[i] - v[i]) <= 1e-6 * max(1.0, abs(v[i])) for i in range(3)): return
            m = self.new("CombineXYZ", at)
            for i in range(3): m.inputs[i].default_value = v[i]
        else: return
        self.t.links.new(m.outputs[0], s)
    def fill(self, n, m):
        k = n["kind"]
        if k in ("Rooms", "Wear"): return
        if k == "Value": m.outputs[0].default_value = n["ins"][0][0][0]; return
        if k == "Picture" and n["picture"] is None: m.outputs[0].default_value = [0.0, 0.0, 0.0, 1.0]; return
        if k == "Color": m.outputs[0].default_value = n["ins"][0][0] + [1.0]; return
        v = [i[0][0] for i in n["ins"]]
        if k == "Brick":
            o, s = (min(int(max(v[i], 0.0) + 0.5), 99) for i in (11, 13))
            if o < 1 or s < 1: m.offset, m.offset_frequency, m.squash, m.squash_frequency = 0.0, 1, 1.0, 1
            else: m.offset, m.offset_frequency, m.squash, m.squash_frequency = v[10], o, v[12], s
        elif k == "Magic": m.turbulence_depth = int(max(0.0, min(v[3], 10.0)))
        for i, (value, of, out) in enumerate(n["ins"]):
            s = self.input(n, m, i)
            # Not all ways need all; a line to one that is off would be shown as wrong.
            if s is None or not s.enabled: continue
            if of is not None: self.t.links.new(self.out(of, out, s.type), s)
            elif s.name == "Normal": pass
            elif s.name == "Vector" and i == 0 and k not in ("Split", "Vector Math"):
                # On its own a mapping has no place there, and a picture lies by the map.
                if k == "Mapping" or k == "Picture" and n["way"].split()[0] != "Flat": self.t.links.new(self.whole(n["at"]), s)
            else: self.set(s, value, (n["at"][0] - 180.0, n["at"][1] + 24.0 * i))
    def whole(self, at):
        if "whole" not in self.held: self.held["whole"] = self.new("TexCoord", (at[0] - 200.0, at[1])).outputs["Generated"]
        return self.held["whole"]
    def out(self, of, out, to):
        n, m = self.nodes[self.at[of]], self.made[self.at[of]]
        k, way, at = n["kind"], n["way"], n["at"]
        key = (of, out, to == "VALUE")
        if key in self.held: return self.held[key]
        if k == "Split": s = m.outputs[out]
        elif k in ("Rooms", "Wear"): s = m[out]
        elif k == "Mix": s = m.outputs[2]
        elif k == "Picture" and n["picture"] is None: s = m.outputs[0]
        elif k == "Join":
            s = m.outputs[0]
            if way == "HSV" and to == "VALUE":
                # As one number it is the mean here; a colour is how bright it is.
                x = self.new("VectorMath", (at[0] + 20.0, at[1] + 40.0))
                self.t.links.new(s, x.inputs[0])
                s = x.outputs[0]
        elif k == "Voronoi" and way == "Edge" and out == 1:
            # The colours are of the nearest one.
            x = self.new("TexVoronoi", (at[0], at[1] + 200.0))
            for i, name in enumerate(self.INS["Voronoi"]):
                value, f, o = n["ins"][i]
                q = self.named(x.inputs, name)
                if f is not None: self.t.links.new(self.out(f, o, q.type), q)
                elif i: self.set(q, value, at)
            s = x.outputs["Color"]
        elif "span" in n:
            x = self.new("VectorMath", (at[0] + 20.0, at[1] + 40.0))
            x.operation = "MULTIPLY_ADD"
            self.t.links.new(m.outputs["Color"], x.inputs[0])
            for i in (1, 2): x.inputs[i].default_value = [n["span"][i - 1]] * 3
            s = x.outputs[0]
        elif k == "Vector Math":
            s = m[2].outputs[0] if type(m) is tuple else m.outputs["Value"] if way in ONE else m.outputs["Vector"]
            if out == 1 and way not in ONE and to == "VALUE":
                x = self.new("SeparateXYZ", (at[0] + 20.0, at[1] + 40.0))
                self.t.links.new(s, x.inputs[0])
                s = x.outputs[0]
        else: s = self.named(m.outputs, self.OUTS[k][out])
        self.held[key] = s
        return s
    def bounded(self, of, had):
        # Whether a colour surely isn't more than all light.
        if of in had: return had[of]
        had[of] = False
        n = self.nodes[self.at[of]]
        k, way = n["kind"], n["way"]
        def ins(*l): return all(max(n["ins"][i][0]) <= 1.0 if n["ins"][i][1] is None else self.bounded(n["ins"][i][1], had) for i in l)
        def least(i): return n["ins"][i][0][0] if n["ins"][i][1] is None else None
        if k in ("Noise", "Wave", "Gradient", "Magic"): r = True
        elif k in ("Value", "Color"): r = ins(0)
        elif k == "Ramp": r = all(max(c) <= 1.0 for p, c in n["stops"])
        elif k == "Checker": r = ins(1, 2)
        elif k == "Brick": r = ins(1, 2, 3)
        elif k == "Picture": r = n["picture"] is None or not T["pictures"][n["picture"]][0].endswith((".hdr", ".exr"))
        elif k == "Mix": r = way not in ("Add", "Divide", "Linear Light") and ins(1, 2) or way == "Darken" and least(0) == 1.0 and (ins(1) or ins(2))
        elif k == "Range": r = way != "Free" and ins(3, 4)
        elif k == "Gamma": r = ins(0) and least(1) is not None and least(1) >= 0.0
        elif k == "Hue": r = ins(0) and least(3) is not None and least(3) <= 1.0
        elif k == "Join": r = ins(2) if way == "HSV" else ins(0, 1, 2)
        else: r = False
        had[of] = r
        return had[of]
    def color(self, of, out, at):
        s = self.out(of, out, "RGBA")
        if self.bounded(of, {}): return s
        x = self.new("Mix", at)
        x.data_type = "RGBA"
        x.clamp_result = True
        x.inputs[0].default_value = 0.0
        self.t.links.new(s, x.inputs[6])
        return x.outputs[2]

def spread(t):
    # Blender's nodes are wider and taller than those here: they lie further apart, and one that would be on another goes below it.
    more = {"ShaderNodeValToRGB": 130, "ShaderNodeTexImage": 170, "ShaderNodeBsdfPrincipled": 280, "ShaderNodeValue": -20, "ShaderNodeRGB": 130, "ShaderNodeTexBrick": 100, "ShaderNodeMix": 100, "ShaderNodeTexNoise": 80, "ShaderNodeTexVoronoi": 80, "ShaderNodeTexWave": 90, "ShaderNodeMath": 60, "ShaderNodeMapRange": 80, "ShaderNodeTexCoord": 60}
    def tall(n): return 46 + 22 * (sum(1 for s in list(n.inputs) + list(n.outputs) if s.enabled and not s.hide) + sum(3 for s in n.inputs if s.type == "VECTOR" and not s.is_linked and not s.hide_value and s.enabled)) + more.get(n.bl_idname, 24)
    lie = []
    for n in sorted(t.nodes, key=lambda n: (-n.location.x, -n.location.y)):
        x, y, w, h = n.location.x * 1.35, n.location.y * 1.35, n.width + 16, tall(n)
        near = sorted((b for b in lie if abs(b[0] - x) < (b[2] if b[0] < x else w)), key=lambda b: -b[1])
        for b in near:
            if y - h < b[1] and b[1] - b[3] < y: y = b[1] - b[3] - 4
        lie.append((x, y, w, h))
        n.location = (x, y)

def group_of(name, slots, shader):
    g = bpy.data.node_groups.new(name, "ShaderNodeTree")
    for what, kind, value in slots:
        s = g.interface.new_socket(what, in_out="INPUT", socket_type="NodeSocket" + kind)
        if value is not None: s.default_value = value
    if shader: g.interface.new_socket("Shader", in_out="OUTPUT", socket_type="NodeSocketShader")
    return g
groups_made = {}
def cartoon():
    # A few flat steps from dark to lit, as BeeModel draws them: only EEVEE can ask how much light there is.
    if "Cartoon" in groups_made: return groups_made["Cartoon"]
    g = groups_made["Cartoon"] = group_of("BeeModel Cartoon", [("Color", "Color", None), ("Steps", "Float", 3.0), ("Dark", "Float", 0.35), ("Normal", "Vector", None), ("Ink", "Float", 0.0), ("Ink Color", "Color", None)], True)
    i = g.nodes.new("NodeGroupInput")
    i.location = (-900, 0)
    def new(kind, x, y): n = g.nodes.new("ShaderNode" + kind); n.location = (x, y); return n
    x = [-500]
    def math_(how, a, b):
        m = new("Math", x[0], 200)
        x[0] += 170
        m.operation = how
        for k, v in enumerate((a, b)):
            if type(v) is float: m.inputs[k].default_value = v
            elif v is not None: g.links.new(v, m.inputs[k])
        return m.outputs[0]
    white = new("BsdfDiffuse", -700, 200)
    white.inputs["Color"].default_value = (1, 1, 1, 1)
    # Where no nodes say how it looks, it looks as its shape does.
    look = new("NewGeometry", -1300, -200).outputs["Normal"]
    any_ = new("VectorMath", -1100, -300)
    any_.operation = "LENGTH"
    g.links.new(i.outputs["Normal"], any_.inputs[0])
    pick = new("Mix", -900, -300)
    pick.data_type = "VECTOR"
    g.links.new(any_.outputs["Value"], pick.inputs[0])
    g.links.new(look, pick.inputs[4])
    g.links.new(i.outputs["Normal"], pick.inputs[5])
    g.links.new(pick.outputs[1], white.inputs["Normal"])
    lit = new("ShaderToRGB", -500, 400)
    g.links.new(white.outputs[0], lit.inputs[0])
    c = new("RGBToBW", -350, 400)
    g.links.new(lit.outputs[0], c.inputs[0])
    # How much light is all there is, and how paper looks in it: another shot may have another light.
    full, paper, sky, up = new("Value", -500, -100), new("RGB", 900, -300), new("Value", -500, -200), new("SeparateXYZ", -700, -300)
    g.links.new(pick.outputs[1], up.inputs[0])
    sky.name = sky.label = "Sky light"
    full.name = full.label = "Full light"
    paper.name = paper.label = "Paper"
    l = arr(T["setup"]["full"], FN * 5).reshape(FN, 5)
    here = l[min(max(0, int(T["setup"]["now"]) - F0), FN - 1)]
    full.outputs[0].default_value = here[0]
    sky.outputs[0].default_value = here[1]
    paper.outputs[0].default_value = here[2:5].tolist() + [1.0]
    run(g, 'nodes["Full light"].outputs[0].default_value', 0, l[:, 0])
    run(g, 'nodes["Sky light"].outputs[0].default_value', 0, l[:, 1])
    for k in range(3): run(g, 'nodes["Paper"].outputs[0].default_value', k, l[:, 2 + k])
    # Here the sky is a light from above, and there it is as bright below.
    below = math_("MULTIPLY", math_("SUBTRACT", 1.0, up.outputs[2]), math_("MULTIPLY", sky.outputs[0], 0.5))
    part = math_("DIVIDE", math_("MAXIMUM", math_("SUBTRACT", c.outputs[0], below), 0.0), full.outputs[0])
    part = math_("POWER", math_("MINIMUM", part, 1.0), 2.0 / 3.0)
    last = math_("SUBTRACT", i.outputs["Steps"], 1.0)
    step = math_("DIVIDE", math_("MINIMUM", math_("FLOOR", math_("MULTIPLY", part, i.outputs["Steps"]), None), last), last)
    much = math_("ADD", math_("MULTIPLY", step, math_("SUBTRACT", 1.0, i.outputs["Dark"])), i.outputs["Dark"])
    e, o = new("Emission", x[0] + 200, 0), g.nodes.new("NodeGroupOutput")
    o.location = (x[0] + 400, 0)
    lay = new("Mix", x[0] + 20, -100)
    lay.data_type, lay.blend_type = "RGBA", "MULTIPLY"
    lay.inputs[0].default_value = 1.0
    g.links.new(i.outputs["Color"], lay.inputs[6])
    g.links.new(paper.outputs[0], lay.inputs[7])
    g.links.new(lay.outputs[2], e.inputs["Color"])
    g.links.new(much, e.inputs["Strength"])
    g.links.new(e.outputs[0], o.inputs[0])
    return g
def inside(t, g, at):
    n = t.nodes.new("ShaderNodeGroup")
    n.node_tree, n.location, n.width = g, at, 190
    n.name = n.label = g.name
    return n

def stuff(d):
    m = bpy.data.materials.new(d["name"])
    m.use_nodes = True
    t = m.node_tree
    b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED")
    strength, glass, ior, coat, coat_roughness, alpha = d["values"]
    color = d["color"] + [1.0]
    b.inputs["Base Color"].default_value = color
    b.inputs["Metallic"].default_value = d["metallic"]
    b.inputs["Roughness"].default_value = d["roughness"]
    b.inputs["IOR"].default_value = ior
    b.inputs["Transmission Weight"].default_value = glass
    b.inputs["Coat Weight"].default_value = coat
    b.inputs["Coat Roughness"].default_value = coat_roughness
    b.inputs["Emission Color"].default_value = d["glow"] + [1.0]
    b.inputs["Emission Strength"].default_value = strength
    b.inputs["Alpha"].default_value = alpha
    net = Net(t, d["nodes"]) if d["nodes"] else None
    lines = net.nodes[0]["ins"] if net else [[None, None, 0]] * 5
    base = None
    if net:
        here = net.nodes[0]["at"]
        b.location = (here[0], -here[1])
        next(n for n in t.nodes if n.type == "OUTPUT_MATERIAL").location = (here[0] + 300.0, -here[1])
        if lines[0][1] is not None: base = net.color(lines[0][1], lines[0][2], (here[0] - 200.0, here[1]))
        for name, line in (("Metallic", lines[1]), ("Roughness", lines[2]), ("Normal", lines[3])):
            if line[1] is not None: t.links.new(net.out(line[1], line[2], b.inputs[name].type), b.inputs[name])
        # What is under a varnish shapes it here.
        if lines[3][1] is not None and coat > 0.0: t.links.new(net.out(lines[3][1], lines[3][2], "VECTOR"), b.inputs["Coat Normal"])
        if lines[4][1] is not None:
            # As it glows by its nodes, the colour of its glow is laid over that.
            x = t.nodes.new("ShaderNodeMix")
            x.data_type, x.blend_type = "RGBA", "MULTIPLY"
            x.location = (here[0] - 200.0, -here[1] - 300.0)
            x.inputs[0].default_value = 1.0
            x.inputs[7].default_value = d["glow"] + [1.0]
            t.links.new(net.out(lines[4][1], lines[4][2], "RGBA"), x.inputs[6])
            t.links.new(x.outputs[2], b.inputs["Emission Color"])
    deep, far, red, green, blue, edges, smudges, dirt, differs = d["finish"]
    if deep > 0.0 and far > 0.0:
        b.inputs["Subsurface Weight"].default_value = deep
        b.inputs["Subsurface Radius"].default_value = (red, green, blue)
        b.inputs["Subsurface Scale"].default_value = far
    if edges > 0.0:
        x = t.nodes.new("ShaderNodeBevel")
        x.samples, x.location = 4, (b.location.x - 230.0, b.location.y - 500.0)
        x.inputs["Radius"].default_value = edges
        if b.inputs["Normal"].is_linked: t.links.new(b.inputs["Normal"].links[0].from_socket, x.inputs["Normal"])
        t.links.new(x.outputs[0], b.inputs["Normal"])
    if edges + smudges + dirt + differs > 0.0:
        # Blender has no such things: they lie here for when the file comes back.
        g = groups_made.get("Wear") or group_of("BeeModel Wear", [(n, "Float", 0.0) for n in ("Edges", "Smudges", "Dirt", "Differs")], False)
        groups_made["Wear"] = g
        x = inside(t, g, (b.location.x, b.location.y - 800.0))
        for k, v in enumerate((edges, smudges, dirt, differs)): x.inputs[k].default_value = v
    if d["picture"] is None:
        if base is not None: t.links.new(base, b.inputs["Base Color"])
    else:
        i = t.nodes.new("ShaderNodeTexImage")
        i.image = picture(d["picture"])
        i.location = (b.location.x - 630, b.location.y + 300)
        out = i.outputs["Color"]
        if base is not None or min(d["color"]) < 0.9999:
            x = t.nodes.new("ShaderNodeMix")
            x.data_type = "RGBA"
            x.blend_type = "MULTIPLY"
            x.location = (b.location.x - 270, b.location.y + 300)
            x.inputs[0].default_value = 1.0
            t.links.new(out, x.inputs[6])
            if base is None: x.inputs[7].default_value = color
            else: t.links.new(base, x.inputs[7])
            out = x.outputs[2]
        t.links.new(out, b.inputs["Base Color"])
        if d["holes"]:
            out = i.outputs["Alpha"]
            if alpha < 1.0:
                x = t.nodes.new("ShaderNodeMath")
                x.operation = "MULTIPLY"
                x.location = (b.location.x - 270, b.location.y + 60)
                t.links.new(out, x.inputs[0])
                x.inputs[1].default_value = alpha
                out = x.outputs[0]
            t.links.new(out, b.inputs["Alpha"])
    steps, dark, ink, red, green, blue = d["toon"]
    if steps >= 2 or ink > 0.0:
        x = inside(t, cartoon(), (b.location.x + 20.0, b.location.y + 330.0))
        for k, v in (("Steps", steps), ("Dark", dark), ("Ink", ink), ("Ink Color", (red, green, blue, 1.0))): x.inputs[k].default_value = v
        x.inputs["Color"].default_value = color
        if b.inputs["Base Color"].is_linked: t.links.new(b.inputs["Base Color"].links[0].from_socket, x.inputs["Color"])
        if steps >= 2:
            if b.inputs["Normal"].is_linked: t.links.new(b.inputs["Normal"].links[0].from_socket, x.inputs["Normal"])
            here, last = [b.location.x + 320.0], x.outputs[0]
            def then(kind, pairs, out=0):
                n = t.nodes.new("ShaderNode" + kind)
                n.location = (here[0], b.location.y + 330.0)
                here[0] += 200.0
                for k, v in pairs:
                    if isinstance(v, bpy.types.NodeSocket): t.links.new(v, n.inputs[k])
                    else: n.inputs[k].default_value = v
                return n.outputs[out]
            def of(name): s = b.inputs[name]; return s.links[0].from_socket if s.is_linked else s.default_value
            if strength > 0.0: last = then("AddShader", ((0, last), (1, then("Emission", (("Color", of("Emission Color")), ("Strength", strength))))))
            if alpha < 1.0 or b.inputs["Alpha"].is_linked: last = then("MixShader", ((0, of("Alpha")), (1, then("BsdfTransparent", ())), (2, last)))
            o = t.nodes.new("ShaderNodeOutputMaterial")
            o.target, o.location = "EEVEE", (here[0] + 20.0, b.location.y + 330.0)
            t.links.new(last, o.inputs[0])
            # The other one is how it is without that: in Cycles, and when the file comes back.
            o.is_active_output = False
            next(n for n in t.nodes if n.type == "OUTPUT_MATERIAL" and n != o).is_active_output = True
    if net: spread(t)
    # As it looks where nothing is rendered.
    m.diffuse_color = d["color"] + [alpha]
    m.metallic = d["metallic"]
    m.roughness = d["roughness"]
    return m

def mesh(d):
    m = bpy.data.meshes.new(d["name"])
    at, n, f, c = d["at"], d["points"], d["faces"], d["corners"]
    def take(kind, many):
        nonlocal at
        a = np.frombuffer(N[at:at + many * 4].tobytes(), dtype=kind)
        at += many * 4
        return a
    points, starts, corners = take("<f4", n * 3), take("<u4", f + 1), take("<u4", c)
    m.vertices.add(n)
    m.vertices.foreach_set("co", points)
    if f:
        m.loops.add(c)
        m.loops.foreach_set("vertex_index", corners.astype(np.int32))
        m.polygons.add(f)
        m.polygons.foreach_set("loop_start", starts[:-1].astype(np.int32))
        m.polygons.foreach_set("loop_total", np.diff(starts.astype(np.int64)).astype(np.int32))
        m.polygons.foreach_set("use_smooth", np.full(f, d["smooth"], dtype=bool))
        if d["map"]:
            u = m.uv_layers.new(name="UVMap")
            u.data.foreach_set("uv", take("<f4", c * 2))
        if d["slots"]: m.polygons.foreach_set("material_index", take("<u4", f).astype(np.int32))
    m.update(calc_edges=True)
    cut = np.sort(take("<u4", d["seams"] * 2).astype(np.int64).reshape(-1, 2), axis=1)
    told = np.sort(take("<u4", d["marks"] * 2).astype(np.int64).reshape(-1, 2), axis=1)
    how = take("<f4", d["marks"] * 2).reshape(-1, 2)
    if d["flat"] and f: m.polygons.foreach_set("use_smooth", take("<u4", f) == 0)
    looks = take("<f4", c * 3).reshape(-1, 3) if d["looks"] else None
    if (d["seams"] or d["marks"]) and len(m.edges):
        e = np.empty(len(m.edges) * 2, dtype=np.int32)
        m.edges.foreach_get("vertices", e)
        e = np.sort(e.astype(np.int64).reshape(-1, 2), axis=1)
        e = e[:, 0] * n + e[:, 1]
        if d["seams"]: m.edges.foreach_set("use_seam", np.isin(e, cut[:, 0] * n + cut[:, 1]))
        if d["marks"]:
            order = np.argsort(e)
            at = order[np.minimum(np.searchsorted(e[order], told[:, 0] * n + told[:, 1]), len(e) - 1)]
            fits = e[at] == told[:, 0] * n + told[:, 1]
            sharp, crease = np.zeros(len(e), dtype=bool), np.zeros(len(e), dtype=np.float32)
            sharp[at[fits]] = how[fits, 0] > 0.5
            crease[at[fits]] = how[fits, 1]
            if sharp.any(): m.edges.foreach_set("use_edge_sharp", sharp)
            if crease.any(): m.attributes.new("crease_edge", "FLOAT", "EDGE").data.foreach_set("value", crease)
    m.validate()
    # Those that are 0 stay as the shape has them.
    if looks is not None and len(m.loops) == c: m.normals_split_custom_set(looks)
    return m

def dress(o, d):
    # What bones, faces and physics do with its points.
    me = o.data
    if "skin" in d:
        k, n = d["skin"], len(me.vertices)
        who, much = arr(k["at"], n * 4, "<u4").reshape(-1, 4), arr(k["at"] + n * 16, n * 4).reshape(-1, 4)
        for b, name in enumerate(k["who"]):
            g = o.vertex_groups.new(name=name)
            at, place = np.nonzero((who == b) & (much > 0.0))
            w = much[at, place]
            # Those with as much go in at once.
            for v in np.unique(w): g.add(at[w == v].tolist(), float(v), "ADD")
    if d.get("shapes"):
        o.shape_key_add(name="Basis", from_mix=False)
        for name, at, now in d["shapes"]:
            s = o.shape_key_add(name=name, from_mix=False)
            s.data.foreach_set("co", arr(at, len(me.vertices) * 3))
        kinds = list(me.shape_keys.key_blocks)[1:]
        w = arr(d["weights"], FN * len(d["shapes"])).reshape(FN, -1) if "weights" in d else None
        for i, s in enumerate(kinds):
            # Blender keeps a value within its slider, which ends at 0 and 1 unless it is told otherwise.
            now = d["shapes"][i][2]
            s.slider_min = max(-10.0, min(0.0, now, w[:, i].min() if w is not None else 0.0))
            s.slider_max = min(10.0, max(1.0, now, w[:, i].max() if w is not None else 1.0))
            s.value = now
        if w is not None:
            for i, s in enumerate(kinds): run(me.shape_keys, 'key_blocks["%s"].value' % bpy.utils.escape_identifier(s.name), 0, w[:, i])
    if "frames" in d:
        # As it is at each of these frames, one after another.
        k = me.shape_keys if me.shape_keys else None
        n = len(me.vertices)
        for i, f in enumerate(d["frames"]["list"]):
            s = o.shape_key_add(name="Frame %d" % f, from_mix=False)
            s.data.foreach_set("co", arr(d["frames"]["at"] + i * n * 12, n * 3))
            s.interpolation = "KEY_LINEAR"
        k = me.shape_keys
        k.use_relative = False
        at = np.array([s.frame for s in k.key_blocks], dtype=np.float32)
        keys(curve(k, "eval_time", 0), np.array(d["frames"]["list"], dtype=np.float32), at, 1)

def by_angle():
    # Blender's own, that comes with it.
    if "by_angle" not in found:
        found["by_angle"] = None
        try:
            for p in ("nodes", "geometry_nodes"):
                for n in ("geometry_nodes_essentials.blend", "smooth_by_angle.blend"):
                    f = os.path.join(bpy.utils.system_resource("DATAFILES"), "assets", p, n)
                    if found["by_angle"] or not os.path.exists(f): continue
                    with bpy.data.libraries.load(f, link=True) as (has, got):
                        if "Smooth by Angle" in has.node_groups: got.node_groups = ["Smooth by Angle"]
                    if got.node_groups: found["by_angle"] = got.node_groups[0]
        except Exception as e: print("by angle:", e)
    return found["by_angle"]
found = {}
KINDS = {"Mirror": "MIRROR", "Array": "ARRAY", "Solidify": "SOLIDIFY", "Subdivision": "SUBSURF", "Bevel": "BEVEL", "Boolean": "BOOLEAN", "Decimate": "DECIMATE", "Remesh": "REMESH", "Smooth by angle": "EDGE_SPLIT", "Skeleton": "ARMATURE"}
def change(o, d, all, last):
    k, v = d["kind"], d["values"]
    if k == "Smooth by angle":
        g = by_angle()
        if g is not None:
            m = o.modifiers.new("Smooth by Angle", "NODES")
            m.node_group = g
            m.show_viewport = m.show_render = d["on"]
            key = next(i.identifier for i in g.interface.items_tree if i.item_type == "SOCKET" and i.in_out == "INPUT" and i.name == "Angle")
            try: getattr(m.properties.inputs, key).value = math.radians(v[0])
            except AttributeError: m[key] = math.radians(v[0])
            m.use_pin_to_last = last
            return
    m = o.modifiers.new(k, KINDS[k])
    if m is None: missed.add(k); return
    m.show_viewport = m.show_render = d["on"]
    if k == "Mirror":
        m.use_axis = [x > 0.5 for x in v[0:3]]
        m.use_mirror_merge, m.merge_threshold = v[3] > 0, v[3]
    elif k == "Array":
        m.count = int(v[0])
        m.use_relative_offset, m.relative_offset_displace = any(v[1:4]), v[1:4]
        m.use_constant_offset, m.constant_offset_displace = any(v[4:7]), v[4:7]
        m.use_merge_vertices, m.merge_threshold = v[7] > 0, v[7]
    elif k == "Solidify": m.thickness, m.offset, m.use_even_offset = v[0], v[1], v[2] > 0.5
    elif k == "Subdivision":
        m.levels = m.render_levels = int(v[0])
        m.subdivision_type = "SIMPLE" if v[1] > 0.5 else "CATMULL_CLARK"
        m.use_creases = v[2] > 0.5
    elif k == "Smooth by angle": m.split_angle, m.use_edge_angle, m.use_edge_sharp = math.radians(v[0]), True, False
    elif k == "Bevel":
        m.width, m.segments = v[0], int(v[1])
        m.limit_method = "ANGLE" if v[2] > 0 else "NONE"
        m.angle_limit = math.radians(v[2])
        m.use_clamp_overlap = True
    elif k == "Boolean":
        m.operation, m.solver = ("DIFFERENCE", "UNION", "INTERSECT")[int(v[0])], "EXACT"
        if d["with"] is None: m.show_viewport = m.show_render = False
        else: m.object = all[d["with"]]
    elif k == "Decimate": m.ratio = v[0]
    elif k == "Remesh": m.mode, m.voxel_size = "VOXEL", v[0]
    elif k == "Skeleton": m.object, m.use_deform_preserve_volume = all[d["with"]], v[0] > 0.5

def light(d):
    l = bpy.data.lights.new("Light", d["kind"])
    l.color = d["color"]
    l.energy = d["power"]
    if d["kind"] == "SUN": l.angle = math.radians(d["size"])
    elif d["kind"] == "AREA": l.shape, l.size, l.size_y = "RECTANGLE", d["size"], d["height"]
    else: l.shadow_soft_size = d["size"]
    if d["kind"] == "SPOT": l.spot_size, l.spot_blend = math.radians(d["cone"]), d["soft"]
    return l

def lens(d):
    c = bpy.data.cameras.new("Camera")
    c.lens = d[0]
    c.sensor_width = 36
    if d[3] > 0: c.type, c.ortho_scale = "ORTHO", d[3]
    c.shift_x, c.shift_y = d[4], d[5]
    c.dof.use_dof = d[1] > 0
    if d[1] > 0: c.dof.aperture_fstop = d[1]
    c.dof.focus_distance = d[2]
    c.clip_start = d[6] if d[6] > 0 else 0.01
    c.clip_end = max(10000, c.clip_start * 1000)
    return c

def rig(d):
    # The bones of an armature as they rest. What is posed of them comes later.
    a = bpy.data.armatures.new(d["name"])
    o = bpy.data.objects.new(d["name"], a)
    S.collection.objects.link(o)
    a.display_type, o.show_in_front = "OCTAHEDRAL", True
    L = bpy.context.view_layer
    L.objects.active = o
    bpy.ops.object.mode_set(mode="EDIT")
    for b in d["rig"]:
        e = a.edit_bones.new(b["name"])
        e.head, e.tail = (0, 0, 0), (0, b["long"], 0)
        e.matrix = by_columns(b["rest"])
        if b["up"] is not None: e.parent = a.edit_bones[d["rig"][b["up"]]["name"]]
        e.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    L.objects.active = None
    S.collection.objects.unlink(o)
    for b in d["rig"]:
        p = o.pose.bones[b["name"]]
        p.rotation_mode = "QUATERNION"
        v = arr(b["at"], FN * 10).reshape(FN, 10)
        v = v[:, [0, 1, 2, 6, 3, 4, 5, 7, 8, 9]]
        q = v[min(max(0, int(T["setup"]["now"]) - F0), FN - 1)]
        p.location, p.rotation_quaternion, p.scale = q[0:3], q[3:7], q[7:10]
        name = 'pose.bones["%s"].' % bpy.utils.escape_identifier(b["name"])
        for path, first, many, least in (("location", 0, 3, 1e-5), ("rotation_quaternion", 3, 4, 1e-5), ("scale", 7, 3, 1e-5)):
            # A turn is one thing: all of it has keys, or nothing.
            if still(v[:, first:first + many], least): continue
            for i in range(many): run(o, name + path, i, v[:, first + i], 1e-7, always=path != "location", group=b["name"])
    return o

def world(u):
    w = bpy.data.worlds.new("World")
    S.world = w
    w.use_nodes = True
    t = w.node_tree
    b = next(n for n in t.nodes if n.type == "BACKGROUND")
    b.inputs["Color"].default_value = u["sky"] + [1.0]
    b.inputs["Strength"].default_value = u["strength"]
    if not u["skies"]: return
    m = t.nodes.new("ShaderNodeMapping")
    m.location = (-900, 300)
    m.inputs["Rotation"].default_value = (0, 0, -math.radians(u["turn"]))
    c = t.nodes.new("ShaderNodeTexCoord")
    c.location = (-1100, 300)
    t.links.new(c.outputs["Generated"], m.inputs["Vector"])
    last = None
    for k, p in enumerate(u["skies"]):
        e = t.nodes.new("ShaderNodeTexEnvironment")
        e.image = picture(p)
        e.location = (-700, 300 - 260 * k)
        t.links.new(m.outputs["Vector"], e.inputs["Vector"])
        if last is None: last = e.outputs["Color"]; continue
        # From one sky to the next, when its shot begins.
        x = t.nodes.new("ShaderNodeMix")
        x.data_type, x.location = "RGBA", (-400 + 180 * k, 300 - 100 * k)
        t.links.new(last, x.inputs[6])
        t.links.new(e.outputs["Color"], x.inputs[7])
        l = [(f, 1.0 if s >= k else 0.0) for f, s in u["sky_at"]]
        x.inputs[0].default_value = l[0][1]
        # A sky that changes all the time goes slowly from one of them to the next.
        if u["slow"]: keys(curve(t, 'nodes["%s"].inputs[0].default_value' % x.name, 0), [f for f, v in l], [v for f, v in l], 1)
        else: jumps(t, 'nodes["%s"].inputs[0].default_value' % x.name, l)
        last = x.outputs[2]
    t.links.new(last, b.inputs["Color"])
    b.location = (-400 + 180 * len(u["skies"]), 300)
    next(n for n in t.nodes if n.type == "OUTPUT_WORLD").location = (b.location.x + 250, 300)

def curve(what, path, i, group=None):
    a = what.animation_data_create()
    act = a.action
    if act is None: act = a.action = bpy.data.actions.new(what.name + "Action")
    if hasattr(act, "fcurve_ensure_for_datablock"):
        c = act.fcurve_ensure_for_datablock(what, path, index=i)
    elif len(getattr(act, "slots", ())) or not hasattr(act, "fcurves"):
        from bpy_extras import anim_utils
        if a.action_slot is None: a.action_slot = act.slots.new(what.id_type, what.name)
        c = anim_utils.action_ensure_channelbag_for_slot(act, a.action_slot).fcurves.new(path, index=i)
    else: c = act.fcurves.new(path, index=i)
    return c
def keys(c, at, v, how):
    # how: 0 it jumps, 1 straight from one to the next.
    c.keyframe_points.add(len(at))
    p = np.empty((len(at), 2), dtype=np.float32)
    p[:, 0], p[:, 1] = at, v
    c.keyframe_points.foreach_set("co", p.ravel())
    c.keyframe_points.foreach_set("interpolation", np.full(len(at), how, dtype=np.int32))
    c.update()
def still(v, least=1e-7): return len(v) < 2 or float(np.max(np.ptp(v, axis=0))) <= least * max(1.0, float(np.max(np.abs(v))))
def run(what, path, i, v, least=1e-7, always=False, group=None):
    # One number at each frame of the film. What stays for a while needs its first and its last key alone.
    if not always and still(v, least): return
    near = np.abs(np.diff(v)) <= 1e-7 * max(1.0, float(np.max(np.abs(v))))
    keep = np.ones(len(v), dtype=bool)
    keep[1:-1] = ~(near[:-1] & near[1:])
    at = np.nonzero(keep)[0]
    keys(curve(what, path, i, group), at + F0, v[at], 1)
def jumps(what, path, l, i=0):
    if len(l) > 1: keys(curve(what, path, i), [f for f, v in l], [v for f, v in l], 0)
def held(c):
    # Drawings that stay for some frames.
    for a, b, n, last in T["setup"]["holds"]:
        m = c.modifiers.new("STEPPED")
        m.frame_step, m.frame_offset = n, a
        if not last: m.use_frame_start, m.frame_start, m.use_frame_end, m.frame_end = True, a, True, b
def moved(what, path, i, m, k=1.0, free=False):
    # One curve, as it is here: its handles stay where they are until somebody moves a key there.
    c = curve(what, path, i)
    all = m[3]
    v = np.array([q[0] for q in all], dtype=np.float32)
    v[:, 1::2] *= k
    c.keyframe_points.add(len(all))
    for p, q in zip(c.keyframe_points, all):
        p.interpolation = ("CONSTANT", "LINEAR", "BEZIER")[q[1]]
        p.handle_left_type = p.handle_right_type = "ALIGNED" if q[2] < 2 else "FREE"
    c.keyframe_points.foreach_set("co", v[:, 0:2].ravel())
    c.keyframe_points.foreach_set("handle_left", v[:, 2:4].ravel())
    c.keyframe_points.foreach_set("handle_right", v[:, 4:6].ravel())
    before, after = m[1], m[2]
    if 1 in (before, after): c.extrapolation = "LINEAR"
    if before > 1 or after > 1:
        y = c.modifiers.new("CYCLES")
        names = ("NONE", "NONE", "REPEAT", "REPEAT_OFFSET", "MIRROR")
        y.mode_before, y.mode_after = names[before], names[after]
    c.update()
    if not free: held(c)

def stir(o, d):
    l = o.data
    def where(p):
        # Of a number of BeeModel: what it is there, and how many times as large.
        if p < 9: return (o, ("location", "rotation_euler", "scale")[p // 3], p % 3, 1.0)
        if l is None: return None
        if p < 12: return (l, "color", p - 9, 1.0)
        if p == 16: return (l, "energy", 0, 1.0)
        if p == 17: return (l, {"SUN": "angle", "AREA": "size"}.get(l.type, "shadow_soft_size"), 0, math.radians(1) if l.type == "SUN" else 1.0)
        return (l, {18: "lens", 19: "dof.aperture_fstop", 20: "dof.focus_distance"}[p], 0, 1.0)
    for m in d.get("moves", []):
        w = where(m[0])
        if w: moved(w[0], w[1], w[2], m, w[3], "lens" in d)
    for p, at in d.get("runs", []):
        w = where(p)
        if w: run(w[0], w[1], w[2], arr(at, FN) * w[3])
    if "bake" in d:
        v = arr(d["bake"], FN * 9).reshape(FN, 9)
        for i in range(9):
            if i >= 6 and "scale" not in d: break
            run(o, ("location", "rotation_euler", "scale")[i // 3], i % 3, v[:, i], 1e-6)
    if "optics" in d:
        v = arr(d["optics"], FN * 7).reshape(FN, 7)
        for i, path in enumerate(("lens", "dof.aperture_fstop", "dof.focus_distance", "ortho_scale", "shift_x", "shift_y", "clip_start")):
            if i == 6 and np.min(v[:, 6]) <= 0.0: continue
            run(l, path, 0, v[:, i])
    if "shine" in d: run(l, "energy", 0, arr(d["shine"], FN))
    if "seen" in d:
        for path in ("hide_viewport",) if d["cutter"] or d["absent"] else ("hide_render", "hide_viewport"): jumps(o, path, [(f, 1.0 - v) for f, v in d["seen"]])

def tint(m, d):
    # What moves of a material: the slots of its surface that no line goes to.
    t = m.node_tree
    b = next((n for n in t.nodes if n.type == "BSDF_PRINCIPLED"), None)
    flat = next((n for n in t.nodes if n.type == "GROUP" and n.node_tree.name == "BeeModel Cartoon"), None)
    names = {12: "Metallic", 13: "Roughness", 14: "Emission Strength", 15: "Alpha"}
    def slots(p):
        s = b.inputs.get(names.get(p, "Base Color"))
        out = [(b, s)]
        if p < 12 and flat: out.append((flat, flat.inputs["Color"]))
        return [('nodes["%s"].inputs[%d].default_value' % (bpy.utils.escape_identifier(n.name), list(n.inputs).index(s)), p - 9 if p < 12 else 0) for n, s in out if s is not None and not s.is_linked]
    for q in d["moves"]:
        l = slots(q[0])
        if not l: missed.add("movement of some materials")
        for path, i in l: moved(t, path, i, q)
    for p, at in d["runs"]:
        for path, i in slots(p): run(t, path, i, arr(at, FN))

def link(a, o):
    if o.name not in a.objects: a.objects.link(o)

stuffs = [stuff(d) for d in T["stuffs"]]
for m, d in zip(stuffs, T["stuffs"]): tint(m, d)
meshes = [mesh(d) for d in T["meshes"]]
groups, folders, all = {}, {}, []
tags = ["NONE", "COLOR_01", "COLOR_02", "COLOR_03", "COLOR_04", "COLOR_05", "COLOR_05", "COLOR_06", "COLOR_07"]
for f in T["folders"]:
    folders[f["id"]] = bpy.data.collections.new(f["name"])
    folders[f["id"]].color_tag = tags[f["color"]] if f["color"] < len(tags) else "NONE"
for f in T["folders"]: folders.get(f["inside"], S.collection).children.link(folders[f["id"]])
for d in T["objects"]:
    if "rig" in d: o = rig(d)
    else:
        what = light(d["light"]) if "light" in d else lens(d["lens"]) if "lens" in d else None if "empty" in d else meshes[d["mesh"]]
        if "mesh" not in d and what is not None: what.name = d["name"]
        o = bpy.data.objects.new(d["name"], what)
    all.append(o)
    o.location = d["at"]
    o.rotation_euler = [math.radians(v) for v in d["turn"]]
    if "scale" in d: o.scale = d["scale"]
    if "empty" in d: o.empty_display_size = d["empty"]
    if "mark" in d: o.pass_index = d["mark"]
    if "mesh" in d:
        mine = d["stuffs"]
        for i in range(max(len(mine), len(what.materials))):
            m = stuffs[mine[min(i, len(mine) - 1)]]
            if len(what.materials) <= i: what.materials.append(m)
            elif what.materials[i] != m:
                o.material_slots[i].link = "OBJECT"
                o.material_slots[i].material = m
    g = d["group"]
    if g and g not in groups:
        groups[g] = bpy.data.collections.new(g)
        folders.get(d["folder"], S.collection).children.link(groups[g])
    link(groups[g] if g else folders.get(d["folder"], S.collection), o)
    if d["locked"]: o.hide_select = True
    if d["unseen"]: o.visible_camera = False
    if d["shadowless"]: o.visible_shadow = False
    if d["kept_from"] & 1: o.visible_diffuse = False
    if d["kept_from"] & 2: o.visible_glossy = False
    if d["kept_from"] & 4: o.visible_transmission = False
    if d["cutter"]: o.hide_render, o.display_type = True, "WIRE"
    if d["absent"]: o.hide_render = True
for o, d in zip(all, T["objects"]):
    if "mesh" in d: dress(o, d)
    l = d.get("changes", [])
    for c in l: change(o, c, all, c is l[-1])
    if "parent" in d:
        o.parent = all[d["parent"]]
        if "bone" in d: o.parent_type, o.parent_bone = "BONE", d["bone"]
        o.matrix_parent_inverse = by_columns(d["fix"])
    stir(o, d)
    o.select_set(d["selected"])
    if d["hidden"]: o.hide_render = o.hide_viewport = True
# Copies that stand on others, each a thing of its own with the same mesh.
for d in T["copies"]:
    c = bpy.data.collections.new(d["name"])
    folders.get(d["folder"], S.collection).children.link(c)
    for p in d["parts"]:
        places = arr(p["at"], p["count"] * 16)
        for i in range(p["count"]):
            o = bpy.data.objects.new(p["name"], meshes[p["mesh"]])
            if len(meshes[p["mesh"]].materials) == 0:
                for k in p["stuffs"]: meshes[p["mesh"]].materials.append(stuffs[k])
            o.parent = all[d["on"]]
            o.matrix_basis = by_columns(places[i * 16:i * 16 + 16].tolist())
            c.objects.link(o)
u = T["setup"]
S.gravity = u["gravity"]
S.frame_start, S.frame_end = u["start"], u["end"]
rate = u["rate"]
S.render.fps = max(1, round(rate)) if abs(rate - round(rate)) < 1e-3 else math.ceil(rate)
S.render.fps_base = S.render.fps / rate
if u["beam"] is not None:
    # The sun of the sky, or the moon.
    v = arr(u["beam"], FN * 8).reshape(FN, 8)
    k = v[min(max(0, int(u["now"]) - F0), FN - 1)]
    l = bpy.data.lights.new("Sun of the sky", "SUN")
    o = bpy.data.objects.new("Sun of the sky", l)
    S.collection.objects.link(o)
    o.rotation_euler, l.energy, l.angle, l.color = k[0:3], k[3], k[4], k[5:8]
    for i in range(3): run(o, "rotation_euler", i, v[:, i]); run(l, "color", i, v[:, 5 + i])
    run(l, "energy", 0, v[:, 3])
    run(l, "angle", 0, v[:, 4])
world(u)
for name, f, camera in T["shots"]:
    m = S.timeline_markers.new(name, frame=f)
    if camera is not None: m.camera = all[camera]
if T["sounds"]:
    e = S.sequence_editor_create()
    l = e.strips if hasattr(e, "strips") else e.sequences
    for name, f, file in T["sounds"]:
        s = l.new_sound(name, os.path.join(D, file), 1, f)
        s.sound.pack()
        s.sound.name, s.sound.filepath = name, "//" + bpy.path.clean_name(name) + ".wav"
    S.sync_mode = "AUDIO_SYNC"
if u["camera"] is not None: S.camera = all[u["camera"]]
S.frame_set(math.floor(u["now"]), subframe=u["now"] - math.floor(u["now"]))
r = S.render
r.engine = "CYCLES"
S.cycles.samples = u["samples"]
S.cycles.max_bounces = u["bounces"]
S.cycles.use_adaptive_sampling = u["noise"] > 0
if u["noise"] > 0: S.cycles.adaptive_threshold = u["noise"]
put(S.cycles, "use_denoising", u["denoise"])
if u["drawn"]:
    try: r.engine = "BLENDER_EEVEE_NEXT"
    except TypeError: r.engine = "BLENDER_EEVEE"
if u["ink"][0] > 0.0:
    r.use_freestyle, r.line_thickness_mode, r.line_thickness = True, "RELATIVE", 1.0
    f = bpy.context.view_layer.freestyle_settings
    while len(f.linesets): f.linesets.remove(f.linesets[0])
    l = f.linesets.new("Ink")
    l.select_silhouette = l.select_border = l.select_external_contour = l.select_material_boundary = True
    l.select_crease = False
    if l.linestyle is None: l.linestyle = bpy.data.linestyles.new("Ink")
    l.linestyle.thickness, l.linestyle.color = u["ink"][0] * 480 / 1080, u["ink"][1:4]
r.resolution_x, r.resolution_y, r.resolution_percentage = u["width"], u["height"], 100
r.film_transparent = u["clear"]
if u["blur"] > 0.0: r.use_motion_blur, r.motion_blur_shutter = True, u["blur"] * 0.5
put(S.view_settings, "view_transform", u["film"])
if u["look"]: put(S.view_settings, "look", ("AgX - " if u["film"] == "AgX" else "") + u["look"])
S.view_settings.gamma = u["gamma"]
if u["curves"]:
    S.view_settings.use_curve_mapping = True
    m = S.view_settings.curve_mapping
    v = list(u["curves"])
    m.extend = "EXTRAPOLATED" if v[0] else "HORIZONTAL"
    m.black_level, m.white_level = v[1:4], v[4:7]
    m.use_clip = False
    v = v[7:]
    for i in (3, 0, 1, 2):
        n = int(v[0])
        p = m.curves[i].points
        for k in range(n):
            x, y, straight = v[1 + k * 3:4 + k * 3]
            if k < 2: q = p[0 if k == 0 else -1]; q.location = (x, y)
            else: q = p.new(x, y)
            q.handle_type = "VECTOR" if straight else "AUTO"
        v = v[1 + n * 3:]
    m.update()
S.view_settings.exposure = u["exposure"]
S.unit_settings.system = "METRIC"
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(D, "out.blend"), compress=True, relative_remap=False)
for m in sorted(missed): print("BEE missed " + m)
print("BEE done " + bpy.app.version_string, flush=True)
