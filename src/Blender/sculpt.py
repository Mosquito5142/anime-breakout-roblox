"""Small sculpting kit for the stage bosses. Units are studs, the front of a figure is -Y.
Every joint becomes one object; colours come from one shared palette image."""
import json, math, os
import bmesh
import bpy
from mathutils import Matrix, Vector, Euler

PALETTE = {}
ORDER = []
CELL = 16


def color(name, hexa):
    PALETTE[name] = hexa
    ORDER.append(name)


class Joint:
    def __init__(self, name, pivot=(0, 0, 0), parent=None, neon=None):
        self.name, self.pivot, self.parent, self.neon = name, Vector(pivot), parent, neon
        self.v, self.f, self.c, self.s = [], [], [], []

    def add(self, verts, faces, col, smooth=True, m=None):
        n = len(self.v)
        self.v += [m @ Vector(p) if m else Vector(p) for p in verts]
        for f in faces:
            self.f.append([i + n for i in f])
            self.c.append(col)
            self.s.append(smooth)
        return self

    def ball(self, at, r, col, rot=(0, 0, 0), seg=16, rings=10):
        r = (r, r, r) if isinstance(r, (int, float)) else r
        m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*r, 1))
        vs, fs = [(0, 0, 1)], []
        for i in range(1, rings):
            a = math.pi * i / rings
            vs += [(math.sin(a) * math.cos(2 * math.pi * j / seg), math.sin(a) * math.sin(2 * math.pi * j / seg), math.cos(a)) for j in range(seg)]
        vs.append((0, 0, -1))
        for j in range(seg):
            k = (j + 1) % seg
            fs.append((0, 1 + j, 1 + k))
            for i in range(rings - 2):
                a = 1 + i * seg
                fs.append((a + j, a + seg + j, a + seg + k, a + k))
            fs.append((len(vs) - 1, 1 + (rings - 2) * seg + k, 1 + (rings - 2) * seg + j))
        return self.add(vs, fs, col, True, m)

    def tube(self, pts, radii, col, n=10, flat=1.0, up=(0, 0, 1), smooth=True):
        """Loft through points. flat < 1 squashes it, towards `up`."""
        pts = [Vector(p) for p in pts]
        vs, fs, side = [], [], None
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            if side is None:
                side = d.cross(Vector(up))
                if side.length < 1e-3:
                    side = d.cross(Vector((0, 1, 0.01)))
            else:  # carried along the path, so the strand never twists
                side = side - d * side.dot(d)
            side = side.normalized()
            nrm = side.cross(d).normalized()
            r = max(radii[i], 0.01)
            vs += [p + side * math.cos(2 * math.pi * j / n) * r + nrm * math.sin(2 * math.pi * j / n) * r * flat for j in range(n)]
        for i in range(len(pts) - 1):
            for j in range(n):
                k = (j + 1) % n
                fs.append((i * n + j, i * n + k, (i + 1) * n + k, (i + 1) * n + j))
        fs.append(tuple(range(n))[::-1])
        fs.append(tuple(range((len(pts) - 1) * n, len(pts) * n)))
        return self.add(vs, fs, col, smooth)

    def curve(self, pts, r0, r1, col, steps=9, n=8, flat=1.0, up=(0, 0, 1), belly=0.0):
        """Smooth tapered strand through control points (Catmull-Rom)."""
        p = [Vector(q) for q in pts]
        p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
        out, rad = [], []
        for s in range(steps + 1):
            t = s / steps * (len(p) - 3)
            i = min(int(t), len(p) - 4)
            u = t - i
            a, b, c, d = p[i:i + 4]
            out.append(0.5 * ((2 * b) + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
            k = s / steps
            rad.append(r0 + (r1 - r0) * k + belly * math.sin(k * math.pi))
        return self.tube(out, rad, col, n, flat, up)

    def lathe(self, prof, col, at=(0, 0, 0), sx=1.0, sy=1.0, n=24, rot=(0, 0, 0), a0=0.0, a1=360.0, thick=0.0, smooth=True, wave=None):
        """Turn a (radius, height) profile. With a0..a1 it is an open shell with a thickness. 0 degrees is the front."""
        full = abs(a1 - a0) >= 359.9
        m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
        cols = n if full else n + 1
        def ring(off):
            out = []
            for r, z in prof:
                for j in range(cols):
                    a = math.radians(a0 + (a1 - a0) * j / n)
                    w = wave(a, z) if wave else 0
                    rr = max(r + off + w, 0.001)
                    out.append((math.sin(a) * rr * sx, -math.cos(a) * rr * sy, z))
            return out
        vs, fs, R = ring(0), [], len(prof)
        for i in range(R - 1):
            for j in range(n):
                k = (j + 1) % cols
                fs.append((i * cols + j, i * cols + k, (i + 1) * cols + k, (i + 1) * cols + j))
        if full:
            fs.append(tuple(range(cols))[::-1])
            fs.append(tuple(range((R - 1) * cols, R * cols)))
        elif thick:
            N = len(vs)
            vs += ring(-thick)
            fs += [tuple(q + N for q in f[::-1]) for f in fs[:]]
            for i in range(R - 1):
                for e in (0, cols - 1):
                    q = (i * cols + e, (i + 1) * cols + e, (i + 1) * cols + e + N, i * cols + e + N)
                    fs.append(q if e == 0 else q[::-1])
            for j in range(cols - 1):
                for i in (0, R - 1):
                    q = (i * cols + j, i * cols + j + N, i * cols + j + 1 + N, i * cols + j + 1)
                    fs.append(q if i == 0 else q[::-1])
        return self.add(vs, fs, col, smooth, m)

    def plate(self, outline, depth, col, at=(0, 0, 0), rot=(0, 0, 0), bevel=0.12):
        """Flat (x, z) outline, `depth` thick along y, with a bevelled rim. Any simple shape."""
        m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
        n = len(outline)
        cx, cz = sum(p[0] for p in outline) / n, sum(p[1] for p in outline) / n
        area = sum(outline[i][0] * outline[(i + 1) % n][1] - outline[(i + 1) % n][0] * outline[i][1] for i in range(n))
        if area < 0:
            outline = outline[::-1]
        def inset(k):
            out = []
            for i in range(n):
                a, b, c = (Vector(outline[(i + d) % n]) for d in (-1, 0, 1))
                e, f = (b - a).normalized(), (c - b).normalized()
                nn = Vector((-e.y - f.y, e.x + f.x))
                nn = nn.normalized() if nn.length > 1e-4 else Vector((-e.y, e.x))
                out.append(b + nn * k)
            return out
        h, ins = depth / 2, inset(bevel)
        vs = [(p.x, -h, p.y) for p in ins] + [(p[0], -h + min(bevel, h * 0.8), p[1]) for p in outline]
        vs += [(p[0], h - min(bevel, h * 0.8), p[1]) for p in outline] + [(p.x, h, p.y) for p in ins]
        fs = [tuple(range(n)), tuple(range(3 * n, 4 * n))[::-1]]
        for L in range(3):
            for i in range(n):
                k = (i + 1) % n
                fs.append((L * n + i, (L + 1) * n + i, (L + 1) * n + k, L * n + k))
        return self.add(vs, fs, col, False, m)

    def moon(self, r, depth, col, at=(0, 0, 0), rot=(0, 0, 0), arc=235, fat=0.46, n=18):
        """A crescent opening upwards, thick in the middle and sharp at both tips."""
        m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
        vs, fs = [], []
        for i in range(n + 1):
            t = i / n
            a = math.radians(-90 - arc / 2 + arc * t)
            w = max(math.sin(t * math.pi) ** 0.8 * fat * r, 0.02)
            h = depth / 2 * (0.25 + 0.75 * math.sin(t * math.pi))
            for q, y in ((r, 0), (r - w / 2, -h), (r - w, 0), (r - w / 2, h)):
                vs.append((math.cos(a) * q, y, math.sin(a) * q))
        for i in range(n):
            for j in range(4):
                k = (j + 1) % 4
                fs.append((i * 4 + j, i * 4 + k, i * 4 + 4 + k, i * 4 + 4 + j))
        fs += [(3, 2, 1, 0), tuple(n * 4 + j for j in range(4))]
        return self.add(vs, fs, col, False, m)

    def fan(self, r, col, edge, at, rot, rib="black", folds=12, arc=150):
        """An open folding fan, pivot at `at`, opening towards +z."""
        m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
        for r0, r1, c in ((0.3, 0.8, col), (0.8, 1.0, edge)):
            vs, fs = [], []
            for i in range(folds * 2 + 1):
                a = math.radians(-arc / 2 + arc * i / (folds * 2))
                y = 0.09 if i % 2 else -0.09
                for q in (r0, r1):
                    for d in (-0.05, 0.05):
                        vs.append((math.sin(a) * q * r, (y * q + d) * r * 0.5, math.cos(a) * q * r))
            for i in range(folds * 2):
                x, y = i * 4, i * 4 + 4
                fs += [(x, y, y + 2, x + 2), (x + 1, x + 3, y + 3, y + 1), (x + 2, y + 2, y + 3, x + 3), (x, x + 1, y + 1, y)]
            fs += [(0, 2, 3, 1), (folds * 8, folds * 8 + 1, folds * 8 + 3, folds * 8 + 2)]
            self.add(vs, fs, c, False, m)
        for i in range(7):
            a = math.radians(-arc / 2 + arc * i / 6)
            self.tube([m @ Vector((0, 0, 0)), m @ Vector((math.sin(a) * r * 0.86, -0.06 * r, math.cos(a) * r * 0.86))], [0.045 * r, 0.02 * r], rib, 6)
        return self.ball(at, 0.09 * r, edge, seg=8, rings=6)

    def box(self, at, size, col, rot=(0, 0, 0), bevel=0.12):
        x, y, z = (s / 2 for s in size)
        return self.plate([(-x, -z), (x, -z), (x, z), (-x, z)], y * 2, col, at, rot, min(bevel, x * 0.6, z * 0.6))


def star(r, k=0.45, n=5):
    return [(math.sin(math.pi * i / n) * r * (1 if i % 2 == 0 else k), math.cos(math.pi * i / n) * r * (1 if i % 2 == 0 else k)) for i in range(n * 2)]


def _material(out):
    n = 8
    size = n * CELL
    img = bpy.data.images.new("StagePalette", size, size)
    px = [1.0] * (size * size * 4)
    for i, name in enumerate(ORDER):
        h = PALETTE[name]
        rgb = [int(h[k:k + 2], 16) / 255 for k in (0, 2, 4)]
        cx, cy = i % n, i // n
        for y in range(cy * CELL, (cy + 1) * CELL):
            for x in range(cx * CELL, (cx + 1) * CELL):
                px[(y * size + x) * 4:(y * size + x) * 4 + 3] = rgb
    img.pixels = px
    img.filepath_raw, img.file_format = os.path.join(out, "stage_palette.png"), "PNG"
    img.save()
    mat = bpy.data.materials.new("StagePalette")
    nt = mat.node_tree
    b = nt.nodes.get("Principled BSDF")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image, t.interpolation = img, "Closest"
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.8
    nt.nodes.active = t
    return mat


def build(figures, out):
    """figures: {name: [Joint]}. Writes one glb and one json with joint data per figure, returns the objects."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat = _material(out)
    made, info = {}, {}
    for fig, joints in figures.items():
        made[fig], info[fig] = [], {}
        for j in joints:
            me = bpy.data.meshes.new(f"{fig}_{j.name}")
            lo = Vector([min(v[i] for v in j.v) for i in range(3)])
            hi = Vector([max(v[i] for v in j.v) for i in range(3)])
            mid = (lo + hi) / 2
            me.from_pydata([v - mid for v in j.v], [], j.f)
            uv = me.uv_layers.new(name="UV")
            for p, c, s in zip(me.polygons, j.c, j.s):
                i = ORDER.index(c)
                p.use_smooth = s
                for l in p.loop_indices:
                    uv.data[l].uv = ((i % 8 + 0.5) / 8, (i // 8 + 0.5) / 8)
            me.materials.append(mat)
            me.validate()
            bm = bmesh.new()
            bm.from_mesh(me)
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4], ngon_method="EAR_CLIP")
            bm.to_mesh(me)
            bm.free()
            ob = bpy.data.objects.new(me.name, me)
            ob.location = mid
            bpy.context.collection.objects.link(ob)
            made[fig].append(ob)
            me.calc_loop_triangles()
            # game space: x mirrored, height, depth (front is -Z)
            info[fig][j.name] = dict(c=[-mid.x, mid.z, mid.y], pivot=[-j.pivot.x, j.pivot.z, j.pivot.y], parent=j.parent, neon=j.neon, tris=len(me.loop_triangles))
        for o in bpy.context.selected_objects:
            o.select_set(False)
        for o in made[fig]:
            o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, fig + ".glb"), export_format="GLB", use_selection=True, export_yup=True, export_apply=True)
        json.dump(info[fig], open(os.path.join(out, fig + ".json"), "w"), indent=1)
        print(fig, sum(q["tris"] for q in info[fig].values()), "tris", {k: q["tris"] for k, q in info[fig].items()})
    return made


def picture(made, fig, path, height, hide=(), pose=None, bg="2B2440"):
    """Front and three-quarter view side by side. pose: {joint: (pivot, euler, names that move with it)}"""
    turn = {}
    for pivot, rot, names in (pose or []):
        m = Matrix.Translation(pivot) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Translation(-Vector(pivot))
        for n in names:
            turn[f"{fig}_{n}"] = m
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_WORKBENCH"
    sh = sc.display.shading
    sh.light, sh.color_type, sh.show_cavity, sh.show_object_outline = "STUDIO", "TEXTURE", True, True
    sh.studio_light = "paint.sl"
    sh.cavity_type, sh.object_outline_color = "BOTH", (0.05, 0.03, 0.08)
    sh.show_shadows, sh.shadow_intensity = True, 0.35
    sh.background_type, sh.background_color = "VIEWPORT", tuple((int(bg[k:k + 2], 16) / 255) ** 2.2 for k in (0, 2, 4))
    sc.display.render_aa = "8"
    sc.view_settings.view_transform = "Standard"
    for f, obs in made.items():
        for o in obs:
            o.hide_render = f != fig
    copies = []
    for k, (x, yaw) in enumerate([(-height * 0.5, 0), (height * 0.5, math.radians(-38))]):
        root = bpy.data.objects.new("turn", None)
        bpy.context.collection.objects.link(root)
        root.location, root.rotation_euler = (x, 0, 0), (0, 0, yaw)
        for o in made[fig]:
            if o.name[len(fig) + 1:] in hide:
                continue
            c = o.copy()
            c.matrix_basis = turn.get(o.name, Matrix()) @ o.matrix_basis
            c.parent = root
            c.hide_render = False
            bpy.context.collection.objects.link(c)
            copies.append(c)
        copies.append(root)
        for o in made[fig]:
            o.hide_render = True
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    bpy.context.collection.objects.link(cam)
    cam.data.type, cam.data.ortho_scale = "ORTHO", height * 2.15
    cam.location, cam.rotation_euler = (0, -80, height * 0.5 + 14), (math.radians(80), 0, 0)
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = 1400, 800
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for c in copies + [cam]:
        bpy.data.objects.remove(c)
