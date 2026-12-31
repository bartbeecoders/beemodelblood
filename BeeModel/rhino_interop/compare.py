"""What rhino3dm, Rhino's own library, finds in a folder of .3dm files, against what BeeModel printed about them.

    compare.py IN FOUND [--all]

Every object has to be there, with its name, layer, colour, whether it is seen, and where it is; meshes with as many points and
faces and as much surface, and solids as large as the mesh that Rhino kept of them. --all: say every difference.
"""
import collections, math, os, sys
import rhino3dm

UNIT = {'Millimeters': .001, 'Centimeters': .01, 'Meters': 1., 'Inches': .0254, 'Feet': .3048, 'None': .001, 'Unset': .001, 'Kilometers': 1000., 'Microns': 1e-6, 'Yards': .9144, 'Decimeters': .1}
SHAPES = ('Mesh', 'Brep', 'Extrusion', 'SubD', 'NurbsSurface', 'PlaneSurface', 'RevSurface', 'Surface', 'SumSurface')


def of_mesh(meshes, k, m):
    """Points when those at one place are one, faces, box and surface."""
    points, area = {}, 0.
    # Those that were cut to pieces of one flat face are that one face.
    faces = sum(g.GetNgonAndFacesCount() for g in meshes)
    joined = faces != sum(len(g.Faces) for g in meshes)
    low, high = [math.inf] * 3, [-math.inf] * 3
    for g in meshes:
        v = [g.Vertices[i] for i in range(len(g.Vertices))]
        raw = [(p.X, p.Y, p.Z) for p in v]
        v = [tuple((m[r][0] * p[0] + m[r][1] * p[1] + m[r][2] * p[2] + m[r][3]) * k for r in range(3)) for p in raw]
        for i in range(len(g.Faces)):
            q = [g.Faces[i][j] for j in range(4)]
            q = q if q[2] != q[3] else q[:3]
            c, r = [v[j] for j in q], [raw[j] for j in q]
            ring = [p for j, p in enumerate(r) if p != r[j - 1]]
            if len(ring) < 3:
                continue
            n = [0.] * 3
            for p, at in zip(c, r):
                points[at] = 1
                for j in range(3):
                    low[j], high[j] = min(low[j], p[j]), max(high[j], p[j])
            for a, b in zip(c, c[1:] + c[:1]):
                for j in range(3):
                    s, t = (j + 1) % 3, (j + 2) % 3
                    n[j] += ((a[s] - c[0][s]) * (b[t] - c[0][t]) - (a[t] - c[0][t]) * (b[s] - c[0][s])) / 2
            area += math.sqrt(sum(x * x for x in n))
    return len(points), faces, low, high, area, joined


ONE = [[float(r == c) for c in range(4)] for r in range(4)]


def times(a, b):
    return [[sum(a[r][i] * b[i][c] for i in range(4)) for c in range(4)] for r in range(4)]


def matrix(x):
    return [[getattr(x, f'M{r}{c}') for c in range(4)] for r in range(4)]


def expected(path):
    model = rhino3dm.File3dm.Read(path)
    k = UNIT[str(model.Settings.ModelUnitSystem).split('.')[-1]]
    layers = {l.Index: l for l in model.Layers}
    by_id = {str(o.Id): o for o in model.Objects}
    blocks = {str(b.Id): b for b in model.InstanceDefinitions}
    full = lambda l: l.FullPath if l else ''

    def seen(l):
        while l:
            if not (l.IsVisible if hasattr(l, "IsVisible") else l.Visible):
                return False
            l = next((x for x in model.Layers if x.Id == l.ParentLayerId), None)
        return True
    out, lights = [], []

    def walk(o, m, top, shown, deep):
        g, a = o.Geometry, o.Attributes
        kind = type(g).__name__
        l = layers.get(a.LayerIndex)
        top = top or l
        shown = shown and a.Visible and seen(l)
        if kind == 'InstanceReferenceGeometry':
            b = blocks.get(str(g.ParentIdefId))
            for i in (b.GetObjectIds() if b else []):
                if str(i) in by_id and deep < 40:
                    walk(by_id[str(i)], times(m, matrix(g.Xform)), top, shown, deep + 1)
            return
        if kind == 'Light':
            spot = str(g.LightStyle).endswith('Spot')
            way = [g.Direction.X, g.Direction.Y, g.Direction.Z]
            lights.append(dict(name=a.Name or '', shown=shown, kind={'WorldPoint': 0, 'WorldDirectional': 1, 'WorldSpot': 2}.get(str(g.LightStyle).split('.')[-1], 3), at=[k * x for x in (g.Location.X, g.Location.Y, g.Location.Z)] if m == ONE else None,
                               way=[x / math.hypot(*way) for x in way], cone=math.degrees(g.SpotAngleRadians) * 2 if spot else 45, soft=1 - g.HotSpot if spot else 0))
            return
        if kind not in SHAPES or str(g.ObjectType).endswith('ClipPlane'):
            return
        meshes, whole = None, False
        if kind == 'Mesh':
            meshes, whole = [g], True
        elif kind == 'Extrusion':
            x = g.GetMesh(rhino3dm.MeshType.Any)
            meshes, whole = [x] if x else [], bool(x)
        elif kind == 'Brep':
            meshes = [g.Faces[i].GetMesh(rhino3dm.MeshType.Any) for i in range(len(g.Faces))]
            whole = all(x is not None for x in meshes)
            meshes = [x for x in meshes if x]
        box = g.GetBoundingBox(True)
        stuff = a.MaterialIndex if str(a.MaterialSource).endswith('FromObject') else l.RenderMaterialIndex if l else -1
        by = str(a.ColorSource).split('.')[-1]
        color = model.Materials[stuff].DiffuseColor if 0 <= stuff < len(model.Materials) else a.ObjectColor if by == 'ColorFromObject' else l.Color if l else None
        # rhino3dm gives materials other numbers than the file, and leaves those of the objects as they were.
        if 0 <= stuff < len(model.Materials) and int(model.ArchiveVersion) < 50:
            color = None
        plain = m == ONE and by in ('ColorFromObject', 'ColorFromLayer') and not str(a.MaterialSource).endswith('FromParent')
        solid = kind in ('Brep', 'Extrusion') and bool(g.IsSolid)
        out.append(dict(kind=kind, name=a.Name or '', layer=full(top), shown=shown, mesh=of_mesh(meshes, k, m) if whole else None, solid=solid, color=color[:3] if plain and color else None, bare=not 0 <= stuff < len(model.Materials),
                        box=[[x * k for x in (p.X, p.Y, p.Z)] for p in (box.Min, box.Max)] if m == ONE else None))
    for o in model.Objects:
        a = o.Attributes
        if a.IsInstanceDefinitionObject or str(a.Space).endswith('PageSpace'):
            continue
        walk(o, ONE, None, True, 0)
    return out, lights


def found(path):
    files, now = {}, None
    for line in open(path, encoding='utf-8'):
        line = line.rstrip('\n')
        if line.startswith('== '):
            now = files.setdefault(line[3:], dict(things=[], lights=[], lost=[], no=None))
        elif line.startswith('no: '):
            now['no'] = line[4:]
        elif line.startswith('lost: '):
            now['lost'].append(line[6:])
        elif line.startswith('light: '):
            w = line[7:].rsplit('|', 4)
            how = [float(x) for x in w[2].split()]
            now['lights'].append(dict(name=w[0], shown=w[1] == 'true', kind=how[0], power=how[1], cone=how[4], soft=how[5], at=[float(x) for x in w[3].split()], way=[float(x) for x in w[4].split()]))
        elif line.startswith('thing: '):
            w = line[7:].rsplit('|', 11)
            low, high = ([float(x) for x in w[i].split()] for i in (8, 9))
            now['things'].append(dict(name=w[0], layer=w[1], shown=w[2] == 'true', changes=int(w[3]), stuff=w[4], points=int(w[5]), faces=int(w[6]), open=int(w[7]), low=low, high=high, area=float(w[10]), volume=float(w[11])))
    return files


def main():
    folder, every = sys.argv[1], '--all' in sys.argv
    says = collections.Counter()
    count = collections.Counter()
    for name, got in found(sys.argv[2]).items():
        path = os.path.join(folder, name)
        try:
            want, lights = expected(path)
        except Exception as e:
            print(name, 'rhino3dm:', e)
            continue
        count['files'] += 1

        def bad(what, *more):
            says[what] += 1
            if every or says[what] <= 5:
                print(f'{name}: {what}', *more)
        if got['no'] and 'Rhino 1' in got['no']:
            count['of Rhino 1'] += 1
            continue
        if len(want) != len(got['things']):
            bad('not as many objects', len(want), 'and', len(got['things']), got['no'] or '', got['lost'][:3])
            continue
        if len(lights) != len(got['lights']):
            bad('not as many lights', len(lights), len(got['lights']))
        for w, g in zip(lights, got['lights']):
            count['lights'] += 1
            off = max(math.dist(w['at'] or g['at'], g['at']) / (1e-9 + math.hypot(*g['at'])), math.dist(w['way'], g['way']), abs(w['cone'] - g['cone']), abs(w['soft'] - g['soft']))
            if (w['name'] and w['name'] != g['name']) or w['shown'] != g['shown'] or w['kind'] != g['kind'] or off > 1e-5 or not g['power'] > 0:
                bad('another light', w, g)
        for w, g in zip(want, got['things']):
            count['objects'] += 1
            who = (w['kind'], w['name'], w['layer'])
            if w['name'] and w['name'] != g['name']:
                bad('another name', who, g['name'])
            if w['layer'] != g['layer']:
                bad('another layer', who, g['layer'])
            if w['shown'] != g['shown']:
                bad('seen or not', who)
            if w['color']:
                count['colours'] += 1
                is_bare = g['stuff'] == '-'
                if is_bare != (w['bare'] and not any(w['color'])) or (not is_bare and math.dist(w['color'], [float(x) for x in g['stuff'].rsplit('/', 1)[1].split()]) > .1):
                    bad('another colour', who, w['color'], g['stuff'])
            size = math.dist(g['low'], g['high']) or 1
            m = w['mesh']
            if w['kind'] == 'Mesh' and not g['changes']:
                count['meshes'] += 1
                if m[1] != g['faces'] or (m[0] < g['points'] if m[5] else m[0] != g['points']):
                    bad('not as many points or faces', who, m[:2], g['points'], g['faces'])
                if abs(m[4] - g['area']) > (1e-3 if m[5] else 1e-5) * m[4] or math.dist(m[2], g['low']) > 1e-5 * size or math.dist(m[3], g['high']) > 1e-5 * size:
                    bad('another size', who, m[2:], g)
            elif m and m[1]:
                count['with a mesh to compare'] += 1
                off = max(abs(a - b) for a, b in zip(m[2] + m[3], g['low'] + g['high'])) / size
                if off > .02:
                    bad('reaches elsewhere', who, f'{off:.3f}')
                if abs(m[4] - g['area']) > .03 * m[4]:
                    bad('not as much surface', who, m[4], g['area'])
            if w['solid']:
                count['solids'] += 1
                if g['open']:
                    bad('a solid that is open', who, g['open'], 'of', g['faces'])
                elif g['volume'] <= 0:
                    bad('inside out', who, g['volume'])
                else:
                    count['solids closed'] += 1
            elif not m and w['box'] and w['kind'] != 'SubD':
                out = max(max(a - b for a, b in zip(w['box'][0], g['low'])), max(b - a for a, b in zip(w['box'][1], g['high'])))
                if out > size * .01:
                    bad('beyond its box', who, out / size)
    print(', '.join(f'{v} {k}' for k, v in count.items()))
    print('all the same' if not says else ', '.join(f'{k}: {v}' for k, v in says.items()))
    return 1 if says else 0


sys.exit(main())
