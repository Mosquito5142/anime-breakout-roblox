"""Stylized Anime 3D Asset Builder & GLB Exporter for Blender 4.x / 5.x.

Generates 4 Roblox-ready, stylized anime .glb models with smooth shading,
crisp bevels, Principled BSDF PBR materials, and verified triangle budgets
(< 8,000 triangles per asset, 1 Roblox stud = 0.28 m):

  1. TripleBladeKatana.glb  (~1.20 m long, pivot at grip)
  2. SunforgedBlade.glb   (~1.20 m long, pivot at grip)
  3. CrimsonToriiGate.glb  (~6.00 m wide, pivot at ground center)
  4. ShadowShogunBoss.glb (~5.20 m tall, pivot at ground center)

Usage:
  blender --background --python src/Blender/build_weapon_assets.py
  blender --background --python src/Blender/build_weapon_assets.py -- --output-dir assets/blender
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path
from typing import Dict, Iterable, List, Optional, Sequence, Tuple

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

STUD_TO_METERS = 0.28
MAX_TRIANGLES = 8000


# ---------------------------------------------------------------------------
# Scene & Mesh Utilities (Blender 4.x / 5.x Safe)
# ---------------------------------------------------------------------------


def reset_scene() -> None:
    """Clear the scene to a clean empty state without startup objects."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0


def set_bsdf_input(bsdf: bpy.types.Node, names: Sequence[str], value) -> None:
    """Set the first matching Principled BSDF input name (4.x/5.x safe)."""
    for name in names:
        if name in bsdf.inputs:
            bsdf.inputs[name].default_value = value
            return


def make_material(
    name: str,
    base_color: Tuple[float, float, float, float],
    metallic: float = 0.0,
    roughness: float = 0.45,
    specular: float = 0.5,
    coat_weight: float = 0.0,
    emission_color: Optional[Tuple[float, float, float, float]] = None,
    emission_strength: float = 0.0,
) -> bpy.types.Material:
    """Create or reuse a Principled BSDF material compatible with Blender 4.x/5.x."""
    if name in bpy.data.materials:
        return bpy.data.materials[name]

    mat = bpy.data.materials.new(name=name)
    if bpy.app.version < (5, 0, 0) and hasattr(mat, "use_nodes"):
        mat.use_nodes = True
    nodes = mat.node_tree.nodes
    links = mat.node_tree.links
    nodes.clear()

    bsdf = nodes.new(type="ShaderNodeBsdfPrincipled")
    bsdf.location = (0, 0)
    output = nodes.new(type="ShaderNodeOutputMaterial")
    output.location = (300, 0)
    links.new(bsdf.outputs["BSDF"], output.inputs["Surface"])

    set_bsdf_input(bsdf, ("Base Color",), base_color)
    set_bsdf_input(bsdf, ("Metallic",), metallic)
    set_bsdf_input(bsdf, ("Roughness",), roughness)
    set_bsdf_input(bsdf, ("Specular IOR Level", "Specular"), specular)
    set_bsdf_input(bsdf, ("Coat Weight", "Clearcoat"), coat_weight)

    if emission_color is not None and emission_strength > 0.0:
        set_bsdf_input(bsdf, ("Emission Color", "Emission"), emission_color)
        set_bsdf_input(bsdf, ("Emission Strength",), emission_strength)

    return mat


def finalize_bmesh(
    name: str,
    bm: bmesh.types.BMesh,
    materials: Sequence[bpy.types.Material],
    collection: bpy.types.Collection,
    bevel_width: float = 0.0,
    bevel_segments: int = 2,
    bevel_angle_deg: float = 32.0,
    smooth: bool = True,
) -> bpy.types.Object:
    """Finalize a BMesh into a scene object with optional sharp-edge bevel & smooth shading."""
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    if bevel_width > 0.0:
        angle_rad = math.radians(bevel_angle_deg)
        sharp_edges = [
            e
            for e in bm.edges
            if len(e.link_faces) == 2 and e.calc_face_angle(0.0) >= angle_rad
        ]
        if sharp_edges:
            bmesh.ops.bevel(
                bm,
                geom=sharp_edges,
                offset=bevel_width,
                offset_type="OFFSET",
                segments=bevel_segments,
                profile=0.5,
                affect="EDGES",
                clamp_overlap=True,
            )
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()

    for mat in materials:
        mesh.materials.append(mat)

    if smooth and len(mesh.polygons) > 0:
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.update()

    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    return obj


def add_box(
    bm: bmesh.types.BMesh,
    size: Tuple[float, float, float],
    center: Tuple[float, float, float] = (0.0, 0.0, 0.0),
    rot_euler: Tuple[float, float, float] = (0.0, 0.0, 0.0),
    mat_index: int = 0,
) -> List[bmesh.types.BMVert]:
    """Create a box with dimensions (sx, sy, sz) placed at center with Euler rotation."""
    sx, sy, sz = size
    mat = (
        Matrix.Translation(Vector(center))
        @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        @ Matrix.Diagonal((sx, sy, sz, 1.0))
    )
    ret = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = ret["verts"]
    vert_set = set(verts)
    for f in bm.faces:
        if all(v in vert_set for v in f.verts):
            f.material_index = mat_index
    return verts


def add_cylinder(
    bm: bmesh.types.BMesh,
    radius1: float,
    radius2: float,
    depth: float,
    segments: int = 16,
    center: Tuple[float, float, float] = (0.0, 0.0, 0.0),
    rot_euler: Tuple[float, float, float] = (0.0, 0.0, 0.0),
    scale: Tuple[float, float, float] = (1.0, 1.0, 1.0),
    cap_ends: bool = True,
    mat_index: int = 0,
) -> List[bmesh.types.BMVert]:
    """Create a tapered or straight cylinder (cone primitive) with material index."""
    mat = (
        Matrix.Translation(Vector(center))
        @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
        @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    )
    ret = bmesh.ops.create_cone(
        bm,
        cap_ends=cap_ends,
        cap_tris=False,
        segments=segments,
        radius1=radius1,
        radius2=radius2,
        depth=depth,
        matrix=mat,
    )
    verts = ret["verts"]
    vert_set = set(verts)
    for f in bm.faces:
        if all(v in vert_set for v in f.verts):
            f.material_index = mat_index
    return verts


def add_lofted_rings(
    bm: bmesh.types.BMesh,
    rings: Sequence[Sequence[Vector]],
    closed_profile: bool = True,
    cap_start: bool = True,
    cap_end: bool = True,
    edge_mat_fn=None,
) -> List[List[bmesh.types.BMVert]]:
    """Loft a sequence of vertex rings into clean quad strips.

    edge_mat_fn(ring_idx, seg_idx) -> int selects per-quad material_index.
    """
    bm_rings: List[List[bmesh.types.BMVert]] = []
    for ring in rings:
        bm_rings.append([bm.verts.new(p) for p in ring])

    n_rings = len(bm_rings)
    n_pts = len(bm_rings[0])
    seg_count = n_pts if closed_profile else n_pts - 1

    for r in range(n_rings - 1):
        ring_a = bm_rings[r]
        ring_b = bm_rings[r + 1]
        for i in range(seg_count):
            j = (i + 1) % n_pts
            try:
                f = bm.faces.new((ring_a[i], ring_a[j], ring_b[j], ring_b[i]))
                if edge_mat_fn is not None:
                    f.material_index = edge_mat_fn(r, i)
            except ValueError:
                pass

    if cap_start and closed_profile and len(bm_rings[0]) >= 3:
        try:
            f = bm.faces.new(list(reversed(bm_rings[0])))
            if edge_mat_fn is not None:
                f.material_index = edge_mat_fn(0, 0)
        except ValueError:
            pass

    if cap_end and closed_profile and len(bm_rings[-1]) >= 3:
        try:
            f = bm.faces.new(bm_rings[-1])
            if edge_mat_fn is not None:
                f.material_index = edge_mat_fn(n_rings - 1, 0)
        except ValueError:
            pass

    return bm_rings


def add_curved_plate(
    bm: bmesh.types.BMesh,
    width: float,
    height: float,
    thickness: float,
    arc_angle_rad: float,
    center: Tuple[float, float, float] = (0.0, 0.0, 0.0),
    rot_euler: Tuple[float, float, float] = (0.0, 0.0, 0.0),
    segs_x: int = 6,
    mat_index: int = 0,
) -> None:
    """Create a curved samurai armor plate (sode / kusazuri / shikoro) along X-Z."""
    xform = Matrix.Translation(Vector(center)) @ Euler(rot_euler, "XYZ").to_matrix().to_4x4()
    half_h = height * 0.5
    half_t = thickness * 0.5

    if abs(arc_angle_rad) < 1e-4:
        add_box(bm, (width, thickness, height), center=center, rot_euler=rot_euler, mat_index=mat_index)
        return

    radius = width / arc_angle_rad
    rings: List[List[Vector]] = []
    for ix in range(segs_x + 1):
        u = ix / segs_x
        ang = (u - 0.5) * arc_angle_rad
        cx = radius * math.sin(ang)
        cy = radius * (1.0 - math.cos(ang))
        nx = math.sin(ang)
        ny = -math.cos(ang)

        # 4-point cross section at this arc station
        p0 = xform @ Vector((cx + nx * half_t, cy + ny * half_t, -half_h))
        p1 = xform @ Vector((cx - nx * half_t, cy - ny * half_t, -half_h))
        p2 = xform @ Vector((cx - nx * half_t, cy - ny * half_t, half_h))
        p3 = xform @ Vector((cx + nx * half_t, cy + ny * half_t, half_h))
        rings.append([p0, p1, p2, p3])

    add_lofted_rings(
        bm,
        rings,
        closed_profile=True,
        cap_start=True,
        cap_end=True,
        edge_mat_fn=lambda _r, _i: mat_index,
    )


def measure_objects(objects: Sequence[bpy.types.Object]) -> Tuple[int, Vector]:
    """Return total evaluated triangle count and combined world-space bounding size (m)."""
    depsgraph = bpy.context.evaluated_depsgraph_get()
    total_tris = 0
    min_v = Vector((float("inf"), float("inf"), float("inf")))
    max_v = Vector((float("-inf"), float("-inf"), float("-inf")))

    for obj in objects:
        if obj.type != "MESH":
            continue
        eval_obj = obj.evaluated_get(depsgraph)
        eval_mesh = eval_obj.to_mesh()
        eval_mesh.calc_loop_triangles()
        total_tris += len(eval_mesh.loop_triangles)
        eval_obj.to_mesh_clear()

        for corner in obj.bound_box:
            wc = obj.matrix_world @ Vector(corner)
            min_v.x = min(min_v.x, wc.x)
            min_v.y = min(min_v.y, wc.y)
            min_v.z = min(min_v.z, wc.z)
            max_v.x = max(max_v.x, wc.x)
            max_v.y = max(max_v.y, wc.y)
            max_v.z = max(max_v.z, wc.z)

    size = max_v - min_v if total_tris > 0 else Vector((0.0, 0.0, 0.0))
    return total_tris, size


def export_objects_glb(objects: Sequence[bpy.types.Object], output_path: Path) -> Tuple[int, Vector]:
    """Export the given objects to a single .glb file and return (tris, bbox_size)."""
    output_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    if objects:
        bpy.context.view_layer.objects.active = objects[0]

    tris, size = measure_objects(objects)
    bpy.ops.export_scene.gltf(
        filepath=str(output_path),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_materials="EXPORT",
        export_normals=True,
        export_yup=True,
    )
    return tris, size


# ---------------------------------------------------------------------------
# Shared Katana Blade & Tsuka Builder Helpers
# ---------------------------------------------------------------------------


def _build_katana_blade_mesh(
    name: str,
    collection: bpy.types.Collection,
    mat_edge: bpy.types.Material,
    mat_spine: bpy.types.Material,
    mat_habaki: bpy.types.Material,
    z_start: float = 0.145,
    blade_length: float = 0.915,
    sori_curve: float = 0.044,
    base_width: float = 0.034,
    base_thickness: float = 0.009,
) -> bpy.types.Object:
    """Build a curved anime katana blade with split edge/spine materials and habaki collar."""
    bm = bmesh.new()

    # Lofted 6-vertex shinogi-zukuri cross-section:
    # 0: cutting edge (front, -Y), 1: right shinogi ridge, 2: right spine corner,
    # 3: spine back peak (+Y), 4: left spine corner, 5: left shinogi ridge
    stations = 20
    rings: List[List[Vector]] = []
    for i in range(stations + 1):
        t = i / stations
        z = z_start + t * blade_length
        # Graceful upward sori curve toward +Y (spine direction)
        y_curve = sori_curve * (t ** 1.85)

        if t < 0.86:
            # Gentle taper along the main blade body
            w = base_width * (1.0 - 0.18 * (t / 0.86))
            th = base_thickness * (1.0 - 0.25 * (t / 0.86))
        else:
            # Crisp kissaki (point) taper
            kt = (t - 0.86) / 0.14
            w = base_width * 0.82 * (1.0 - 0.92 * (kt ** 1.35))
            th = base_thickness * 0.75 * (1.0 - 0.88 * (kt ** 1.25))

        half_w = max(w * 0.5, 0.0012)
        half_th = max(th * 0.5, 0.0008)

        ring = [
            Vector((0.0, y_curve - half_w, z)),                          # 0: sharp edge
            Vector((half_th, y_curve + half_w * 0.18, z)),               # 1: right ridge
            Vector((half_th * 0.82, y_curve + half_w * 0.85, z)),        # 2: right mune
            Vector((0.0, y_curve + half_w, z)),                          # 3: spine apex
            Vector((-half_th * 0.82, y_curve + half_w * 0.85, z)),       # 4: left mune
            Vector((-half_th, y_curve + half_w * 0.18, z)),              # 5: left ridge
        ]
        rings.append(ring)

    # Segments 0 (edge->right ridge) & 5 (left ridge->edge) use mat_edge (0);
    # Segments 1..4 (ridges & spine) use mat_spine (1).
    def blade_mat(_r: int, seg_i: int) -> int:
        return 0 if seg_i in (0, 5) else 1

    bm_rings = add_lofted_rings(
        bm, rings, closed_profile=True, cap_start=True, cap_end=False, edge_mat_fn=blade_mat
    )

    # Close the tip cleanly into a sharp kissaki vertex
    tip_z = z_start + blade_length + 0.012
    tip_y = sori_curve + 0.006
    tip_v = bm.verts.new(Vector((0.0, tip_y, tip_z)))
    top_ring = bm_rings[-1]
    for i in range(6):
        j = (i + 1) % 6
        try:
            f = bm.faces.new((top_ring[i], top_ring[j], tip_v))
            f.material_index = 0 if i in (0, 5) else 1
        except ValueError:
            pass

    # Habaki (metallic blade collar at base)
    add_cylinder(
        bm,
        radius1=0.019,
        radius2=0.017,
        depth=0.032,
        segments=8,
        center=(0.0, 0.0, z_start + 0.014),
        scale=(0.56, 1.08, 1.0),
        mat_index=2,
    )

    return finalize_bmesh(
        name,
        bm,
        [mat_edge, mat_spine, mat_habaki],
        collection,
        bevel_width=0.0006,
        bevel_segments=1,
        bevel_angle_deg=55.0,
        smooth=True,
    )


def _build_katana_hilt_mesh(
    name: str,
    collection: bpy.types.Collection,
    mat_rayskin: bpy.types.Material,
    mat_wrap: bpy.types.Material,
    mat_metal: bpy.types.Material,
    z_bottom: float = -0.14,
    z_top: float = 0.135,
) -> bpy.types.Object:
    """Build an oval anime tsuka hilt with diamond-wrapped ito, fuchi collar, and pommel."""
    bm = bmesh.new()
    length = z_top - z_bottom
    z_mid = (z_bottom + z_top) * 0.5

    # Core oval hilt (rayskin / samegawa visible through diamond windows)
    add_cylinder(
        bm,
        radius1=0.0165,
        radius2=0.0180,
        depth=length,
        segments=16,
        center=(0.0, 0.0, z_mid),
        scale=(0.72, 1.15, 1.0),
        mat_index=0,
    )

    # Diamond-wrapped tsuka-ito bands (overlapping tilted ellipses creating classic diamonds)
    wrap_count = 9
    wrap_span = length - 0.042
    for i in range(wrap_count):
        t = i / (wrap_count - 1)
        wz = (z_bottom + 0.021) + t * wrap_span
        for tilt_sign in (-1.0, 1.0):
            add_cylinder(
                bm,
                radius1=0.0192,
                radius2=0.0192,
                depth=0.0105,
                segments=14,
                center=(0.0, 0.0, wz),
                rot_euler=(tilt_sign * math.radians(24.0), 0.0, 0.0),
                scale=(0.75, 1.16, 1.0),
                mat_index=1,
            )

    # Fuchi (upper metallic hilt collar)
    add_cylinder(
        bm,
        radius1=0.0195,
        radius2=0.0205,
        depth=0.018,
        segments=16,
        center=(0.0, 0.0, z_top - 0.007),
        scale=(0.76, 1.20, 1.0),
        mat_index=2,
    )

    # Kashira (gold pommel cap at bottom)
    add_cylinder(
        bm,
        radius1=0.0155,
        radius2=0.0188,
        depth=0.022,
        segments=16,
        center=(0.0, 0.0, z_bottom + 0.005),
        scale=(0.76, 1.20, 1.0),
        mat_index=2,
    )
    # Pommel end finial lip
    add_cylinder(
        bm,
        radius1=0.011,
        radius2=0.015,
        depth=0.008,
        segments=14,
        center=(0.0, 0.0, z_bottom - 0.008),
        scale=(0.75, 1.15, 1.0),
        mat_index=2,
    )

    # Menuki (small side grip ornaments)
    for side_x, z_off in ((0.0145, 0.025), (-0.0145, -0.025)):
        add_box(
            bm,
            size=(0.004, 0.012, 0.022),
            center=(side_x, 0.0, z_mid + z_off),
            mat_index=2,
        )

    return finalize_bmesh(
        name,
        bm,
        [mat_rayskin, mat_wrap, mat_metal],
        collection,
        bevel_width=0.0012,
        bevel_segments=1,
        bevel_angle_deg=40.0,
        smooth=True,
    )


# ---------------------------------------------------------------------------
# Asset 1: TripleBladeKatana.glb (~1.2m long, pivot at grip)
# ---------------------------------------------------------------------------


def build_tripleBlade_katana() -> List[bpy.types.Object]:
    """Build TripleBladeKatana: silver/dark curved blade, ornate gold tsuba, dark-green/black hilt."""
    col = bpy.context.scene.collection

    mat_silver = make_material(
        "KatanaEdgeSilver",
        (0.88, 0.92, 0.96, 1.0),
        metallic=0.96,
        roughness=0.14,
        coat_weight=0.25,
    )
    mat_spine = make_material(
        "KatanaSpineDark",
        (0.11, 0.13, 0.17, 1.0),
        metallic=0.86,
        roughness=0.28,
    )
    mat_gold = make_material(
        "KatanaGold",
        (0.94, 0.74, 0.20, 1.0),
        metallic=0.92,
        roughness=0.20,
        coat_weight=0.15,
    )
    mat_green = make_material(
        "TsukaDarkGreen",
        (0.06, 0.29, 0.16, 1.0),
        metallic=0.05,
        roughness=0.52,
    )
    mat_black_wrap = make_material(
        "TsukaBlackWrap",
        (0.04, 0.05, 0.06, 1.0),
        metallic=0.0,
        roughness=0.68,
    )
    mat_dark_metal = make_material(
        "TsubaDarkInset",
        (0.08, 0.09, 0.10, 1.0),
        metallic=0.82,
        roughness=0.35,
    )

    blade = _build_katana_blade_mesh(
        "TripleBlade_Blade",
        col,
        mat_edge=mat_silver,
        mat_spine=mat_spine,
        mat_habaki=mat_gold,
        z_start=0.145,
        blade_length=0.905,
        sori_curve=0.045,
    )
    hilt = _build_katana_hilt_mesh(
        "TripleBlade_Hilt",
        col,
        mat_rayskin=mat_green,
        mat_wrap=mat_black_wrap,
        mat_metal=mat_gold,
        z_bottom=-0.14,
        z_top=0.135,
    )

    # Ornate circular gold tsuba handguard at Z = 0.140
    bm_tsuba = bmesh.new()
    # Outer circular disc
    add_cylinder(
        bm_tsuba,
        radius1=0.048,
        radius2=0.048,
        depth=0.008,
        segments=24,
        center=(0.0, 0.0, 0.140),
        mat_index=0,
    )
    # Recessed dark inner ring for ornate contrast
    add_cylinder(
        bm_tsuba,
        radius1=0.036,
        radius2=0.036,
        depth=0.0092,
        segments=20,
        center=(0.0, 0.0, 0.140),
        mat_index=1,
    )
    # Raised central gold boss
    add_cylinder(
        bm_tsuba,
        radius1=0.023,
        radius2=0.023,
        depth=0.011,
        segments=16,
        center=(0.0, 0.0, 0.140),
        scale=(0.82, 1.18, 1.0),
        mat_index=0,
    )
    # 4 ornate gold spokes & outer rim bosses
    for i in range(4):
        ang = i * (math.pi * 0.5) + math.pi * 0.25
        add_box(
            bm_tsuba,
            size=(0.008, 0.072, 0.0105),
            center=(0.0, 0.0, 0.140),
            rot_euler=(0.0, 0.0, ang),
            mat_index=0,
        )
        rx = math.cos(ang) * 0.044
        ry = math.sin(ang) * 0.044
        add_cylinder(
            bm_tsuba,
            radius1=0.007,
            radius2=0.007,
            depth=0.011,
            segments=10,
            center=(rx, ry, 0.140),
            mat_index=0,
        )
    # Seppa washers above & below tsuba
    for z_sep in (0.133, 0.147):
        add_cylinder(
            bm_tsuba,
            radius1=0.021,
            radius2=0.021,
            depth=0.003,
            segments=16,
            center=(0.0, 0.0, z_sep),
            scale=(0.74, 1.18, 1.0),
            mat_index=0,
        )

    tsuba = finalize_bmesh(
        "TripleBlade_Tsuba",
        bm_tsuba,
        [mat_gold, mat_dark_metal],
        col,
        bevel_width=0.0012,
        bevel_segments=1,
        bevel_angle_deg=35.0,
        smooth=True,
    )

    return [blade, tsuba, hilt]


# ---------------------------------------------------------------------------
# Asset 2: SunforgedBlade.glb (~1.2m long, pivot at grip)
# ---------------------------------------------------------------------------


def build_nichirin_blade() -> List[bpy.types.Object]:
    """Build SunforgedBlade: crimson-black blade, flame-shaped golden-red tsuba, wrapped hilt."""
    col = bpy.context.scene.collection

    mat_crimson_edge = make_material(
        "NichirinCrimsonEdge",
        (0.82, 0.09, 0.06, 1.0),
        metallic=0.84,
        roughness=0.18,
        coat_weight=0.30,
        emission_color=(0.95, 0.14, 0.05, 1.0),
        emission_strength=0.45,
    )
    mat_obsidian_spine = make_material(
        "NichirinObsidianSpine",
        (0.04, 0.04, 0.05, 1.0),
        metallic=0.88,
        roughness=0.22,
    )
    mat_flame_gold = make_material(
        "NichirinFlameGold",
        (0.96, 0.72, 0.16, 1.0),
        metallic=0.92,
        roughness=0.18,
        coat_weight=0.20,
    )
    mat_flame_red = make_material(
        "NichirinFlameRed",
        (0.86, 0.11, 0.05, 1.0),
        metallic=0.55,
        roughness=0.24,
        emission_color=(1.0, 0.16, 0.04, 1.0),
        emission_strength=0.65,
    )
    mat_hilt_crimson = make_material(
        "NichirinHiltCrimson",
        (0.56, 0.06, 0.07, 1.0),
        metallic=0.05,
        roughness=0.48,
    )
    mat_hilt_black = make_material(
        "NichirinHiltWrapBlack",
        (0.04, 0.04, 0.05, 1.0),
        metallic=0.0,
        roughness=0.65,
    )

    blade = _build_katana_blade_mesh(
        "Sunforged_Blade",
        col,
        mat_edge=mat_crimson_edge,
        mat_spine=mat_obsidian_spine,
        mat_habaki=mat_flame_gold,
        z_start=0.145,
        blade_length=0.905,
        sori_curve=0.048,
    )
    hilt = _build_katana_hilt_mesh(
        "Sunforged_Hilt",
        col,
        mat_rayskin=mat_hilt_crimson,
        mat_wrap=mat_hilt_black,
        mat_metal=mat_flame_gold,
        z_bottom=-0.14,
        z_top=0.135,
    )

    # Flame-shaped golden-red tsuba guard at Z = 0.140
    bm_tsuba = bmesh.new()
    # Sculpted flame-star outer silhouette (2-layer lofted polygon: gold outer, red inner core)
    n_lobes = 8
    pts_per_lobe = 4
    total_pts = n_lobes * pts_per_lobe
    outer_bot: List[Vector] = []
    outer_top: List[Vector] = []
    inner_bot: List[Vector] = []
    inner_top: List[Vector] = []

    for i in range(total_pts):
        ang = (i / total_pts) * (2.0 * math.pi)
        lobe_phase = (i % pts_per_lobe) / pts_per_lobe
        # Sharp swept flame tongue modulation
        flame_wave = math.sin(lobe_phase * math.pi) ** 1.4
        skew = 0.14 * math.sin(lobe_phase * 2.0 * math.pi)
        r_outer = 0.037 + 0.022 * flame_wave
        r_inner = 0.027 + 0.015 * flame_wave

        a_eff = ang + skew * 0.35
        outer_bot.append(Vector((math.cos(a_eff) * r_outer, math.sin(a_eff) * r_outer, 0.1355)))
        outer_top.append(Vector((math.cos(a_eff) * r_outer, math.sin(a_eff) * r_outer, 0.1445)))
        inner_bot.append(Vector((math.cos(a_eff) * r_inner, math.sin(a_eff) * r_inner, 0.1340)))
        inner_top.append(Vector((math.cos(a_eff) * r_inner, math.sin(a_eff) * r_inner, 0.1460)))

    add_lofted_rings(
        bm_tsuba,
        [outer_bot, outer_top],
        closed_profile=True,
        cap_start=True,
        cap_end=True,
        edge_mat_fn=lambda _r, _i: 0,
    )
    add_lofted_rings(
        bm_tsuba,
        [inner_bot, inner_top],
        closed_profile=True,
        cap_start=True,
        cap_end=True,
        edge_mat_fn=lambda _r, _i: 1,
    )

    # Central gold collar & seppa washers
    add_cylinder(
        bm_tsuba,
        radius1=0.021,
        radius2=0.021,
        depth=0.016,
        segments=16,
        center=(0.0, 0.0, 0.140),
        scale=(0.76, 1.20, 1.0),
        mat_index=0,
    )

    tsuba = finalize_bmesh(
        "Sunforged_FlameTsuba",
        bm_tsuba,
        [mat_flame_gold, mat_flame_red],
        col,
        bevel_width=0.0010,
        bevel_segments=1,
        bevel_angle_deg=35.0,
        smooth=True,
    )

    return [blade, tsuba, hilt]


# ---------------------------------------------------------------------------
# Asset 3: CrimsonToriiGate.glb (~6.0m wide, pivot at ground center)
# ---------------------------------------------------------------------------


def build_anime_torii_gate() -> List[bpy.types.Object]:
    """Build stylized anime vermilion Japanese Torii gate (~6.0m wide)."""
    col = bpy.context.scene.collection

    mat_vermilion = make_material(
        "ToriiVermilion",
        (0.84, 0.13, 0.07, 1.0),
        metallic=0.04,
        roughness=0.36,
        coat_weight=0.18,
    )
    mat_black_lacquer = make_material(
        "ToriiBlackLacquer",
        (0.05, 0.05, 0.06, 1.0),
        metallic=0.12,
        roughness=0.22,
        coat_weight=0.35,
    )
    mat_stone_dark = make_material(
        "ToriiStoneDark",
        (0.20, 0.21, 0.23, 1.0),
        metallic=0.0,
        roughness=0.84,
    )
    mat_stone_light = make_material(
        "ToriiStonePlinth",
        (0.30, 0.31, 0.34, 1.0),
        metallic=0.0,
        roughness=0.80,
    )
    mat_gold = make_material(
        "ToriiGoldPlaque",
        (0.95, 0.74, 0.20, 1.0),
        metallic=0.92,
        roughness=0.18,
        emission_color=(0.95, 0.70, 0.15, 1.0),
        emission_strength=0.25,
    )

    bm_struct = bmesh.new()
    # Material indices for bm_struct:
    # 0 = vermilion, 1 = black lacquer, 2 = stone dark, 3 = stone light, 4 = gold

    pillar_x = 1.88
    pillar_tilt = math.radians(2.8)

    # 1. Stone base pedestals (Kamebara) + black lacquer base sleeves (Nemaki) + main pillars (Hashira)
    for sign in (-1.0, 1.0):
        px = sign * pillar_x
        # Lower octagonal stone plinth
        add_cylinder(
            bm_struct,
            radius1=0.48,
            radius2=0.44,
            depth=0.24,
            segments=8,
            center=(px, 0.0, 0.12),
            mat_index=3,
        )
        # Upper beveled dark stone collar
        add_cylinder(
            bm_struct,
            radius1=0.38,
            radius2=0.31,
            depth=0.38,
            segments=12,
            center=(px, 0.0, 0.42),
            mat_index=2,
        )
        # Black lacquer base sleeve (Nemaki)
        add_cylinder(
            bm_struct,
            radius1=0.265,
            radius2=0.248,
            depth=0.58,
            segments=20,
            center=(px - sign * 0.02, 0.0, 0.88),
            rot_euler=(0.0, -sign * pillar_tilt, 0.0),
            mat_index=1,
        )
        # Main vermilion pillar (Hashira)
        add_cylinder(
            bm_struct,
            radius1=0.235,
            radius2=0.195,
            depth=3.35,
            segments=20,
            center=(px - sign * 0.10, 0.0, 2.75),
            rot_euler=(0.0, -sign * pillar_tilt, 0.0),
            mat_index=0,
        )
        # Pillar top capital collar (Daiwa)
        add_cylinder(
            bm_struct,
            radius1=0.225,
            radius2=0.235,
            depth=0.14,
            segments=20,
            center=(px - sign * 0.17, 0.0, 4.30),
            mat_index=1,
        )
        # Decorative black wedge blocks (Kusabi) where Nuki crosses pillar
        add_box(
            bm_struct,
            size=(0.56, 0.36, 0.12),
            center=(px - sign * 0.14, 0.0, 3.60),
            mat_index=1,
        )

    # 2. Lower tie beam (Nuki) piercing through both pillars
    add_box(
        bm_struct,
        size=(4.95, 0.24, 0.28),
        center=(0.0, 0.0, 3.60),
        mat_index=0,
    )
    # Gold end-caps on the Nuki beam
    for sign in (-1.0, 1.0):
        add_box(
            bm_struct,
            size=(0.06, 0.26, 0.30),
            center=(sign * 2.48, 0.0, 3.60),
            mat_index=4,
        )

    # 3. Center Strut (Gakuzuka) & Ornate Gold Center Plaque (Gaku)
    add_box(
        bm_struct,
        size=(0.24, 0.22, 0.72),
        center=(0.0, 0.0, 4.02),
        mat_index=0,
    )
    # Plaque black lacquer outer frame
    add_box(
        bm_struct,
        size=(0.64, 0.16, 0.76),
        center=(0.0, -0.06, 4.02),
        mat_index=1,
    )
    # Gold plaque face (both front & back so it looks great from any camera angle)
    add_box(
        bm_struct,
        size=(0.48, 0.19, 0.60),
        center=(0.0, -0.06, 4.02),
        mat_index=4,
    )
    # Stylized raised shrine crest bars on the plaque
    add_box(
        bm_struct,
        size=(0.26, 0.22, 0.06),
        center=(0.0, -0.06, 4.14),
        mat_index=1,
    )
    add_box(
        bm_struct,
        size=(0.08, 0.22, 0.34),
        center=(0.0, -0.06, 3.98),
        mat_index=1,
    )

    # 4. Gracefully Curved Upper Lintel (Shimaki + Kasagi) with upturned anime ends (~6.0m wide)
    def add_curved_lintel(
        half_span: float,
        z_base: float,
        curve_rise: float,
        y_half_bot: float,
        y_half_top: float,
        height: float,
        end_flare: float,
        mat_idx: int,
    ) -> None:
        stations = 24
        rings: List[List[Vector]] = []
        for i in range(stations + 1):
            u = (i / stations) * 2.0 - 1.0  # -1 .. +1
            abs_u = abs(u)
            x = u * half_span
            # Smooth shrine sori curve with steeper upturned eaves at the tips
            z_off = curve_rise * (abs_u ** 2.6)
            h_local = height * (1.0 + 0.16 * (abs_u ** 3.0))
            flare_x = (1.0 if u >= 0 else -1.0) * end_flare * (abs_u ** 4.0)

            p0 = Vector((x, -y_half_bot, z_base + z_off))
            p1 = Vector((x, y_half_bot, z_base + z_off))
            p2 = Vector((x + flare_x, y_half_top, z_base + z_off + h_local))
            p3 = Vector((x + flare_x, -y_half_top, z_base + z_off + h_local))
            rings.append([p0, p1, p2, p3])

        add_lofted_rings(
            bm_struct,
            rings,
            closed_profile=True,
            cap_start=True,
            cap_end=True,
            edge_mat_fn=lambda _r, _i: mat_idx,
        )

    # Vermilion under-lintel (Shimaki)
    add_curved_lintel(
        half_span=2.76,
        z_base=4.34,
        curve_rise=0.34,
        y_half_bot=0.22,
        y_half_top=0.28,
        height=0.22,
        end_flare=0.10,
        mat_idx=0,
    )
    # Black-lacquer curved roof lintel (Kasagi, full ~6.0m span)
    add_curved_lintel(
        half_span=2.88,
        z_base=4.54,
        curve_rise=0.42,
        y_half_bot=0.32,
        y_half_top=0.38,
        height=0.26,
        end_flare=0.12,
        mat_idx=1,
    )
    # Gold ridge trim along the Kasagi crown
    add_curved_lintel(
        half_span=2.92,
        z_base=4.79,
        curve_rise=0.44,
        y_half_bot=0.14,
        y_half_top=0.08,
        height=0.07,
        end_flare=0.08,
        mat_idx=4,
    )

    torii_obj = finalize_bmesh(
        "CrimsonToriiGate",
        bm_struct,
        [mat_vermilion, mat_black_lacquer, mat_stone_dark, mat_stone_light, mat_gold],
        col,
        bevel_width=0.015,
        bevel_segments=1,
        bevel_angle_deg=35.0,
        smooth=True,
    )

    return [torii_obj]


# ---------------------------------------------------------------------------
# Asset 4: ShadowShogunBoss.glb (~5.2m tall, pivot at ground center)
# ---------------------------------------------------------------------------


def build_shadow_shogun_boss() -> List[bpy.types.Object]:
    """Build ShadowShogunBoss: dark samurai boss with horned gold kabuto, crimson pauldrons, obsidian chest, glowing red visor (~5.2m tall)."""
    col = bpy.context.scene.collection

    mat_obsidian = make_material(
        "ShogunObsidian",
        (0.05, 0.05, 0.08, 1.0),
        metallic=0.78,
        roughness=0.25,
        coat_weight=0.25,
    )
    mat_crimson = make_material(
        "ShogunCrimson",
        (0.70, 0.06, 0.07, 1.0),
        metallic=0.32,
        roughness=0.28,
        coat_weight=0.30,
    )
    mat_gold = make_material(
        "ShogunGold",
        (0.95, 0.74, 0.18, 1.0),
        metallic=0.94,
        roughness=0.18,
        coat_weight=0.20,
    )
    mat_shadow = make_material(
        "ShogunShadowVoid",
        (0.02, 0.02, 0.03, 1.0),
        metallic=0.05,
        roughness=0.88,
    )
    mat_visor_glow = make_material(
        "ShogunVisorGlow",
        (1.0, 0.08, 0.05, 1.0),
        metallic=0.0,
        roughness=0.12,
        emission_color=(1.0, 0.07, 0.04, 1.0),
        emission_strength=5.5,
    )

    materials = [mat_obsidian, mat_crimson, mat_gold, mat_shadow, mat_visor_glow]
    bm = bmesh.new()

    # 1. Armored Stance Base & Lower Kusazuri Skirt (Z = 0.00 to 1.85m)
    # Dark octagonal armored plinth base
    add_cylinder(
        bm,
        radius1=1.22,
        radius2=1.06,
        depth=0.28,
        segments=8,
        center=(0.0, 0.0, 0.14),
        mat_index=0,
    )
    add_cylinder(
        bm,
        radius1=1.10,
        radius2=1.02,
        depth=0.06,
        segments=8,
        center=(0.0, 0.0, 0.29),
        mat_index=2,
    )

    # Armored samurai legs / greaves (Suneate) rising into the waist skirt
    for sign in (-1.0, 1.0):
        lx = sign * 0.48
        # Lower shin greave
        add_cylinder(
            bm,
            radius1=0.28,
            radius2=0.32,
            depth=1.15,
            segments=10,
            center=(lx, 0.0, 0.85),
            rot_euler=(0.0, -sign * math.radians(5.0), 0.0),
            scale=(0.95, 1.05, 1.0),
            mat_index=0,
        )
        # Knee guard (Poleyn) with gold boss
        add_box(
            bm,
            size=(0.34, 0.22, 0.34),
            center=(lx, -0.26, 1.15),
            rot_euler=(math.radians(-12.0), 0.0, 0.0),
            mat_index=1,
        )
        add_box(
            bm,
            size=(0.18, 0.08, 0.18),
            center=(lx, -0.37, 1.15),
            mat_index=2,
        )

    # Shadow waist core
    add_cylinder(
        bm,
        radius1=0.72,
        radius2=0.64,
        depth=0.95,
        segments=12,
        center=(0.0, 0.0, 1.65),
        scale=(1.15, 0.82, 1.0),
        mat_index=3,
    )

    # 6 Layered Kusazuri (armored tasset skirt plates around waist)
    for i in range(6):
        ang = (i / 6.0) * (2.0 * math.pi) + math.pi / 6.0
        for tier in range(3):
            r_t = 0.78 + tier * 0.11
            z_t = 1.78 - tier * 0.26
            px = math.sin(ang) * r_t
            py = -math.cos(ang) * r_t
            add_curved_plate(
                bm,
                width=0.62 + tier * 0.06,
                height=0.22,
                thickness=0.07,
                arc_angle_rad=math.radians(28.0),
                center=(px, py, z_t),
                rot_euler=(math.radians(16.0), 0.0, ang),
                segs_x=4,
                mat_index=0 if tier % 2 == 0 else 1,
            )

    # Gold waist obi belt & central buckle
    add_cylinder(
        bm,
        radius1=0.74,
        radius2=0.72,
        depth=0.22,
        segments=14,
        center=(0.0, 0.0, 2.02),
        scale=(1.16, 0.84, 1.0),
        mat_index=1,
    )
    add_box(
        bm,
        size=(0.38, 0.14, 0.28),
        center=(0.0, -0.62, 2.02),
        mat_index=2,
    )

    # 2. Obsidian Chestplate (Do) (Z = 2.05 to 3.55m)
    # Broad heroic V-tapered obsidian torso
    add_cylinder(
        bm,
        radius1=0.72,
        radius2=1.04,
        depth=1.42,
        segments=12,
        center=(0.0, 0.0, 2.82),
        scale=(1.14, 0.72, 1.0),
        mat_index=0,
    )
    # Sculpted angular front pectorals & layered chest lamellae
    for sign in (-1.0, 1.0):
        add_box(
            bm,
            size=(0.76, 0.34, 0.62),
            center=(sign * 0.44, -0.54, 3.06),
            rot_euler=(math.radians(-10.0), sign * math.radians(10.0), -sign * math.radians(14.0)),
            mat_index=0,
        )
        # Crimson trim ridge on chest plates
        add_box(
            bm,
            size=(0.72, 0.10, 0.10),
            center=(sign * 0.44, -0.70, 2.82),
            rot_euler=(0.0, sign * math.radians(8.0), -sign * math.radians(14.0)),
            mat_index=1,
        )
    # Ornate golden samurai chest crest (Mon) + glowing crimson core
    add_cylinder(
        bm,
        radius1=0.26,
        radius2=0.22,
        depth=0.10,
        segments=8,
        center=(0.0, -0.74, 3.05),
        rot_euler=(math.radians(90.0), 0.0, 0.0),
        mat_index=2,
    )
    add_cylinder(
        bm,
        radius1=0.12,
        radius2=0.12,
        depth=0.12,
        segments=8,
        center=(0.0, -0.76, 3.05),
        rot_euler=(math.radians(90.0), 0.0, 0.0),
        mat_index=4,
    )

    # Armored high collar / gorget (Nodowa)
    add_cylinder(
        bm,
        radius1=0.58,
        radius2=0.68,
        depth=0.34,
        segments=12,
        center=(0.0, 0.04, 3.58),
        scale=(1.08, 0.92, 1.0),
        mat_index=0,
    )
    add_cylinder(
        bm,
        radius1=0.67,
        radius2=0.69,
        depth=0.07,
        segments=12,
        center=(0.0, 0.04, 3.74),
        scale=(1.08, 0.92, 1.0),
        mat_index=2,
    )

    # 3. Crimson Layered Shoulder Pauldrons (Sode) & Armored Arms
    for sign in (-1.0, 1.0):
        # Upper armored arm & gauntlet silhouette
        add_cylinder(
            bm,
            radius1=0.28,
            radius2=0.34,
            depth=1.18,
            segments=10,
            center=(sign * 1.28, 0.0, 2.52),
            rot_euler=(0.0, sign * math.radians(12.0), 0.0),
            mat_index=0,
        )
        add_cylinder(
            bm,
            radius1=0.24,
            radius2=0.28,
            depth=0.42,
            segments=8,
            center=(sign * 1.40, -0.06, 1.84),
            mat_index=1,
        )

        # 4 Overlapping crimson layered shoulder pauldron plates (Sode)
        for tier in range(4):
            sx = sign * (1.28 + tier * 0.14)
            sz = 3.58 - tier * 0.27
            plate_w = 0.88 + tier * 0.08
            # Main crimson plate
            add_curved_plate(
                bm,
                width=plate_w,
                height=0.25,
                thickness=0.09,
                arc_angle_rad=math.radians(48.0),
                center=(sx, 0.0, sz),
                rot_euler=(0.0, sign * math.radians(32.0 - tier * 4.0), sign * math.radians(90.0)),
                segs_x=5,
                mat_index=1,
            )
            # Gold trim bar on each tier
            add_curved_plate(
                bm,
                width=plate_w * 0.96,
                height=0.055,
                thickness=0.11,
                arc_angle_rad=math.radians(48.0),
                center=(sx + sign * 0.03, 0.0, sz - 0.10),
                rot_euler=(0.0, sign * math.radians(32.0 - tier * 4.0), sign * math.radians(90.0)),
                segs_x=5,
                mat_index=2,
            )

        # Top obsidian shoulder cap
        add_box(
            bm,
            size=(0.64, 0.68, 0.18),
            center=(sign * 1.16, 0.0, 3.74),
            rot_euler=(0.0, sign * math.radians(22.0), 0.0),
            mat_index=0,
        )

    # 4. Shadow Head, Oni Menpo Face Mask & Glowing Red Visor (Z = 3.62 to 4.30m)
    add_cylinder(
        bm,
        radius1=0.38,
        radius2=0.40,
        depth=0.66,
        segments=14,
        center=(0.0, 0.0, 3.96),
        mat_index=3,
    )
    # Angular obsidian Menpo (lower samurai face mask)
    add_curved_plate(
        bm,
        width=0.64,
        height=0.28,
        thickness=0.10,
        arc_angle_rad=math.radians(72.0),
        center=(0.0, -0.36, 3.80),
        rot_euler=(math.radians(-10.0), 0.0, 0.0),
        segs_x=4,
        mat_index=0,
    )
    # Glowing Red Anime Visor (sharp V-angled menacing eye slits)
    for sign in (-1.0, 1.0):
        add_box(
            bm,
            size=(0.28, 0.10, 0.085),
            center=(sign * 0.15, -0.39, 4.02),
            rot_euler=(0.0, sign * math.radians(14.0), -sign * math.radians(22.0)),
            mat_index=4,
        )
    # Center glowing visor bridge
    add_box(
        bm,
        size=(0.12, 0.09, 0.055),
        center=(0.0, -0.41, 3.99),
        mat_index=4,
    )

    # 5. Horned Golden Kabuto Helmet (Z = 3.95 to 5.20m)
    # Main ribbed obsidian helmet dome (Hachi)
    dome_rings: List[List[Vector]] = []
    dome_segs = 16
    dome_levels = [
        (4.06, 0.49),
        (4.24, 0.50),
        (4.44, 0.44),
        (4.60, 0.30),
        (4.70, 0.12),
    ]
    for z_lvl, rad in dome_levels:
        ring = [
            Vector((math.cos(2.0 * math.pi * i / dome_segs) * rad, math.sin(2.0 * math.pi * i / dome_segs) * rad * 1.04, z_lvl))
            for i in range(dome_segs)
        ]
        dome_rings.append(ring)
    add_lofted_rings(
        bm,
        dome_rings,
        closed_profile=True,
        cap_start=True,
        cap_end=True,
        edge_mat_fn=lambda _r, _i: 0,
    )

    # Helmet brow visor brim (Mabizashi) with gold edge
    add_curved_plate(
        bm,
        width=0.76,
        height=0.16,
        thickness=0.07,
        arc_angle_rad=math.radians(85.0),
        center=(0.0, -0.46, 4.14),
        rot_euler=(math.radians(32.0), 0.0, 0.0),
        segs_x=6,
        mat_index=0,
    )
    add_curved_plate(
        bm,
        width=0.78,
        height=0.045,
        thickness=0.08,
        arc_angle_rad=math.radians(85.0),
        center=(0.0, -0.50, 4.09),
        rot_euler=(math.radians(32.0), 0.0, 0.0),
        segs_x=6,
        mat_index=2,
    )

    # Flaring layered crimson-laced neck guard (Shikoro) around back & sides
    for tier in range(3):
        z_sh = 4.04 - tier * 0.18
        r_sh = 0.50 + tier * 0.11
        add_curved_plate(
            bm,
            width=1.42 + tier * 0.24,
            height=0.17,
            thickness=0.07,
            arc_angle_rad=math.radians(170.0),
            center=(0.0, r_sh * 0.45, z_sh),
            rot_euler=(math.radians(-22.0), 0.0, math.radians(180.0)),
            segs_x=8,
            mat_index=0 if tier < 2 else 1,
        )

    # Ornate Golden Kabuto Crest (Maedate) & Sweeping Horned Kuwagata (reaching Z = 5.20m!)
    # Central golden sun/diamond emblem
    add_cylinder(
        bm,
        radius1=0.22,
        radius2=0.18,
        depth=0.09,
        segments=6,
        center=(0.0, -0.49, 4.34),
        rot_euler=(math.radians(84.0), 0.0, 0.0),
        mat_index=2,
    )
    # Sweeping left & right golden samurai horns (lofted tapered blades)
    for sign in (-1.0, 1.0):
        horn_rings: List[List[Vector]] = []
        horn_steps = 10
        for s in range(horn_steps + 1):
            t = s / horn_steps
            # Dramatic sweeping S-curve rising from brow (4.30m) to 5.20m
            hx = sign * (0.14 + 0.82 * (t ** 0.85) - 0.18 * (t ** 2.6))
            hy = -0.48 - 0.14 * math.sin(t * math.pi * 0.75) + 0.08 * t
            hz = 4.30 + 0.90 * (t ** 1.15)
            w_h = 0.13 * (1.0 - 0.88 * (t ** 1.25)) + 0.010
            th_h = 0.045 * (1.0 - 0.80 * t) + 0.008

            ring = [
                Vector((hx - sign * w_h * 0.5, hy, hz - w_h * 0.3)),
                Vector((hx, hy - th_h, hz)),
                Vector((hx + sign * w_h * 0.5, hy, hz + w_h * 0.3)),
                Vector((hx, hy + th_h, hz)),
            ]
            horn_rings.append(ring)

        add_lofted_rings(
            bm,
            horn_rings,
            closed_profile=True,
            cap_start=True,
            cap_end=True,
            edge_mat_fn=lambda _r, _i: 2,
        )

    # Top helmet gold finial (Tehen)
    add_cylinder(
        bm,
        radius1=0.12,
        radius2=0.04,
        depth=0.12,
        segments=10,
        center=(0.0, 0.0, 4.74),
        mat_index=2,
    )

    shogun_obj = finalize_bmesh(
        "ShadowShogunBoss",
        bm,
        materials,
        col,
        bevel_width=0.012,
        bevel_segments=1,
        bevel_angle_deg=38.0,
        smooth=True,
    )

    return [shogun_obj]


# ---------------------------------------------------------------------------
# CLI Entrypoint
# ---------------------------------------------------------------------------


ASSETS = [
    ("TripleBladeKatana.glb", build_tripleBlade_katana),
    ("SunforgedBlade.glb", build_nichirin_blade),
    ("CrimsonToriiGate.glb", build_anime_torii_gate),
    ("ShadowShogunBoss.glb", build_shadow_shogun_boss),
]


def parse_args(argv: Sequence[str]) -> argparse.Namespace:
    """Parse optional CLI arguments passed after Blender's `--` separator."""
    if "--" in argv:
        script_args = list(argv[argv.index("--") + 1 :])
    else:
        script_args = []

    default_out = Path(__file__).resolve().parents[2] / "assets" / "blender"
    parser = argparse.ArgumentParser(description="Build & export stylized anime .glb assets.")
    parser.add_argument(
        "--output-dir",
        type=Path,
        default=default_out,
        help=f"Output directory for .glb files (default: {default_out})",
    )
    parser.add_argument(
        "--only",
        nargs="*",
        default=None,
        help="Optional subset of asset filenames (e.g. TripleBladeKatana.glb) to export.",
    )
    return parser.parse_args(script_args)


def main() -> int:
    args = parse_args(sys.argv)
    output_dir: Path = args.output_dir.resolve()
    output_dir.mkdir(parents=True, exist_ok=True)

    selected = set(args.only) if args.only else None
    results: List[Dict[str, object]] = []

    print(f"[build_weapon_assets] Blender {bpy.app.version_string}")
    print(f"[build_weapon_assets] Output directory: {output_dir}")
    print("-" * 78)

    for filename, builder in ASSETS:
        if selected and filename not in selected:
            continue

        reset_scene()
        objects = builder()
        out_path = output_dir / filename
        tris, size = export_objects_glb(objects, out_path)

        status = "OK" if tris <= MAX_TRIANGLES else f"OVER BUDGET (>{MAX_TRIANGLES})"
        studs = size / STUD_TO_METERS
        print(
            f"  {filename:<22} | {tris:>5} tris ({status}) | "
            f"{size.x:.2f} x {size.y:.2f} x {size.z:.2f} m "
            f"({studs.x:.1f} x {studs.y:.1f} x {studs.z:.1f} studs)"
        )
        results.append({"file": str(out_path), "tris": tris, "size": size, "ok": tris <= MAX_TRIANGLES})

    print("-" * 78)
    failed = [r for r in results if not r["ok"]]
    if failed:
        print(f"[build_weapon_assets] WARNING: {len(failed)} asset(s) exceeded {MAX_TRIANGLES} tris.")
        return 1

    print(f"[build_weapon_assets] Exported {len(results)} stylized anime .glb asset(s) successfully.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
