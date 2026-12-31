# Makes desk.3dm, with McNeel's own library:  pip install rhino3dm; python make.py desk.3dm
# Nothing in it has a display mesh, so whoever reads it needs the exact surfaces. In millimetres.
import math
import sys

import rhino3dm as r

file = r.File3dm()
file.Settings.ModelUnitSystem = r.UnitSystem.Millimeters
P, V = r.Point3d, r.Vector3d


def layer(name, color, inside=None, visible=True):
    l = r.Layer()
    l.Name, l.Color = name, (*color, 255)
    if inside is not None:
        l.ParentLayerId = file.Layers[inside].Id
    l.IsVisible = visible
    file.Layers.Add(l)
    return len(file.Layers) - 1


def said(name, layer, color=None, stuff=None):
    a = r.ObjectAttributes()
    a.Name, a.LayerIndex = name, layer
    if color:
        a.ColorSource, a.ObjectColor = r.ObjectColorSource.ColorFromObject, (*color, 255)
    if stuff is not None:
        a.MaterialSource, a.MaterialIndex = r.ObjectMaterialSource.MaterialFromObject, stuff
    return a


def turned(outline, at):
    """What a line in X and Z makes, turned all around Z."""
    c = r.NurbsCurve.Create(False, 3, [P(at[0] + x, at[1], z) for x, z in outline])
    return r.RevSurface.Create(c, r.Line(P(*at, 0), P(*at, 1)), 0, 2 * math.pi)


def closed(points):
    return r.PolylineCurve(r.Polyline([P(x, y, 0) for x, y in [*points, points[0]]]))


room = layer("Room", (150, 150, 150))
table = layer("Table", (176, 132, 90), room)
things = layer("Things", (90, 130, 160))
hidden = layer("Not shown", (255, 0, 0), things, visible=False)

glaze = r.Material()
glaze.Name, glaze.DiffuseColor, glaze.Shine = "Glaze", (196, 74, 52, 255), 220
file.Materials.Add(glaze)
brass = r.Material()
brass.Name, brass.DiffuseColor, brass.Shine, brass.Reflectivity = "Brass", (214, 170, 80, 255), 200, 0.8
file.Materials.Add(brass)
glaze, brass = 0, 1

# A solid from its faces, an extrusion with a round hole, and one with a round outline.
file.Objects.AddBrep(r.Brep.CreateFromBox(r.BoundingBox(P(-420, -260, -30), P(420, 260, 0))), said("Top", table))
plate = r.Extrusion.Create(closed([(-60, -40), (60, -40), (60, 10), (20, 40), (-60, 40)]), 14, True)
# Seen from where the outline begins.
plate.AddInnerProfile(r.Circle(P(40, 40, 0), 18).ToNurbsCurve())
plate.Translate(V(-230, -120, 0))
file.Objects.AddExtrusion(plate, said("Plate", things, (120, 170, 110)))
file.Objects.AddExtrusion(r.Extrusion.CreatePipeExtrusion(r.Cylinder(r.Circle(P(-60, -150, 0), 34), 46), 27, True, True), said("Pipe", things))

# Turned about an axis, a sphere, a cone and a ring.
file.Objects.AddSurface(turned([(0, 0), (55, 0), (74, 40), (70, 110), (24, 150), (30, 205), (46, 216)], (-210, 110)), said("Vase", things, stuff=glaze))
file.Objects.AddSphere(r.Sphere(P(-40, 60, 48), 48), said("Ball", things, stuff=brass))
file.Objects.AddBrep(r.Cone(r.Plane(P(105, 90, 130), V(0, 0, -1)), 130, 52).ToBrep(True), said("Cone", things, (110, 90, 170)))
file.Objects.AddBrep(r.Torus(r.Plane(P(270, 120, 20), V(0, 0, 1)), 70, 20).ToBrep(), said("Ring", things, stuff=brass))

# A free surface.
sail = r.NurbsSurface.Create(3, False, 4, 4, 5, 4)
for k in (sail.KnotsU, sail.KnotsV):
    n = len(k)
    for i in range(n):
        k[i] = float(max(0, min(i - 2, n - 5)))
for i in range(5):
    for j in range(4):
        sail.Points.SetPoint(i, j, P(120 + i * 55, -210 + j * 45, 40 + 38 * math.sin(i * 1.4) * math.cos(j * 1.1)))
file.Objects.AddSurface(sail, said("Sheet", things, (220, 180, 70)))

# A mesh, a SubD, a block that is there three times, once larger, and one that nobody sees.
gem = r.Mesh()
for i in range(6):
    gem.Vertices.Add(30 * math.cos(i * math.pi / 3) + 60, 30 * math.sin(i * math.pi / 3) - 60, 22)
gem.Vertices.Add(60, -60, 0)
gem.Vertices.Add(60, -60, 40)
for i in range(6):
    gem.Faces.AddFace(i, (i + 1) % 6, 7)
    gem.Faces.AddFace((i + 1) % 6, i, 6)
file.Objects.AddMesh(gem, said("Gem", things, (80, 190, 200)))
file.Objects.AddSubD(r.SubD.CreateFromCylinder(r.Cylinder(r.Circle(P(350, -20, 0), 40), 90), 8, 3, r.SubDEndCapStyle.Quads, r.SubDEdgeTag.Crease, r.SubDComponentLocation.ControlNet), said("Soft", things, (200, 120, 150)))
peg = r.Cylinder(r.Circle(P(0, 0, 0), 9), 40).ToBrep(True, True)
file.InstanceDefinitions.Add("Peg", "", "", "", P(0, 0, 0), [peg, r.Sphere(P(0, 0, 46), 13).ToBrep()], [said("Shaft", table), said("Knob", things, stuff=glaze)])
file_peg = next(b for b in file.InstanceDefinitions if b.Name == "Peg")
for i, k in enumerate((1, 1, 1.7)):
    x = r.Transform.Translation(-350, -180 + i * 90, 0)
    if k != 1:
        x = r.Transform.Multiply(x, r.Transform.Scale(P(0, 0, 0), k))
    file.Objects.AddInstanceObject(r.InstanceReferenceGeometry(file_peg.Id, x), said("", things))
file.Objects.AddBrep(r.Brep.CreateFromBox(r.BoundingBox(P(0, 0, 0), P(50, 50, 50))), said("Secret", hidden))
# What can't come along yet.
file.Objects.AddCircle(r.Circle(P(0, 0, 0), 300), said("Round line", things))
file.Objects.AddTextDot("Here", P(0, 0, 100))

assert file.Write(sys.argv[1], 7)
for o in file.Objects:
    print(type(o.Geometry).__name__, o.Attributes.Name, o.Geometry.IsValid)
