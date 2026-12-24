"""Stylized Anime Expansion Cutscene Asset Builder & GLB Exporter (Blender 4.x / 5.x).

Generates 3 Roblox-ready, stylized anime cutscene .glb models with smooth shading,
crisp bevels, multi-material Principled BSDF PBR slots, and verified triangle budgets
(< 8,000 triangles per asset, 1 Roblox stud = 0.28 m):

  1. MalevolentShrine.glb  — Sukuna's demonic Japanese shrine (curved layered roof,
                             skull/rib pillars, dark stone dais; pivot at ground center)
  2. TengaiMeteor.glb      — Dramatic cratered volcanic celestial meteor sphere with
                             jagged rock ridges and glowing-crack material slot (centered)
  3. MahoragaWheel.glb     — Iconic 8-handled Golden Dharma Wheel with ring, 8 spherical-
                             tipped handles, and central hub (centered, horizontal spin axis)

Usage:
  blender --background --python src/Blender/build_expansion_assets.py
  blender --background --python src/Blender/build_expansion_assets.py -- --output-dir assets/blender
"""

from __future__ import annotations

import argparse
import math
import sys
from pathlib import Path
from typing import Dict, List, Optional, Sequence, Tuple

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

STUD_TO_METERS = 0.28
MAX_TRIANGLES = 8000


# ---------------------------------------------------------------------------
# Scene & Mesh Utilities (Blender 4.x / 5.x Safe)
# ---------------------------------------------------------------------------


def reset_scene() -> None:
    """Clear the scene to a clean empty metric state."""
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
    bevel_segments: int = 1,
    bevel_angle_deg: float = 35.0,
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


def _assign_mat_to_verts(bm: bmesh.types.BMesh, verts: Sequence[bmesh.types.BMVert], mat_index: int) -> None:
    vert_set = set(verts)
    for f in bm.faces:
        if all(v in vert_set for v in f.verts):
            f.material_index = mat_index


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
    _assign_mat_to_verts(bm, verts, mat_index)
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
    """Create a tapered or straight cylinder with material index."""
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
    _assign_mat_to_verts(bm, verts, mat_index)
    return verts


def add_icosphere(
    bm: bmesh.types.BMesh,
    radius: float,
    subdivisions: int = 2,
    center: Tuple[float, float, float] = (0.0, 0.0, 0.0),
    scale: Tuple[float, float, float] = (1.0, 1.0, 1.0),
    mat_index: int = 0,
) -> List[bmesh.types.BMVert]:
    """Create an icosphere at center with optional non-uniform scale."""
    mat = Matrix.Translation(Vector(center)) @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
    ret = bmesh.ops.create_icosphere(bm, subdivisions=subdivisions, radius=radius, matrix=mat)
    verts = ret["verts"]
    _assign_mat_to_verts(bm, verts, mat_index)
    return verts


def add_lofted_rings(
    bm: bmesh.types.BMesh,
    rings: Sequence[Sequence[Vector]],
    closed_profile: bool = True,
    closed_loop: bool = False,
    cap_start: bool = True,
    cap_end: bool = True,
    edge_mat_fn=None,
) -> List[List[bmesh.types.BMVert]]:
    """Loft a sequence of vertex rings into clean quad strips."""
    bm_rings: List[List[bmesh.types.BMVert]] = [
        [bm.verts.new(p) for p in ring] for ring in rings
    ]
    n_rings = len(bm_rings)
    n_pts = len(bm_rings[0])
    seg_count = n_pts if closed_profile else n_pts - 1
    pair_count = n_rings if closed_loop else n_rings - 1

    for r in range(pair_count):
        ring_a = bm_rings[r]
        ring_b = bm_rings[(r + 1) % n_rings]
        for i in range(seg_count):
            j = (i + 1) % n_pts
            try:
                f = bm.faces.new((ring_a[i], ring_a[j], ring_b[j], ring_b[i]))
                if edge_mat_fn is not None:
                    f.material_index = edge_mat_fn(r, i)
            except ValueError:
                pass

    if not closed_loop:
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
# Asset 1: MalevolentShrine.glb (Sukuna's Demonic Japanese Shrine)
# ---------------------------------------------------------------------------


def _add_curved_shrine_roof(
    bm: bmesh.types.BMesh,
    half_x: float,
    half_y: float,
    z_eave: float,
    roof_height: float,
    eave_upturn: float,
    thickness: float,
    mat_roof: int,
    mat_trim: int,
) -> None:
    """Build a dramatic curved Japanese shrine pagoda roof tier with upturned corners."""
    # Lofted 2D grid of top/bottom roof surfaces around a flared rectangular crown
    nx = 10
    ny = 6
    top_grid: List[List[bmesh.types.BMVert]] = []
    bot_grid: List[List[bmesh.types.BMVert]] = []

    for ix in range(nx + 1):
        u = (ix / nx) * 2.0 - 1.0  # -1..+1
        top_row: List[bmesh.types.BMVert] = []
        bot_row: List[bmesh.types.BMVert] = []
        for iy in range(ny + 1):
            v = (iy / ny) * 2.0 - 1.0  # -1..+1
            x = u * half_x
            y = v * half_y
            # Parabolic Japanese irimoya roof slope: highest at ridge (v=0), curved down to eaves
            ridge_t = 1.0 - (abs(v) ** 1.35)
            gable_t = 1.0 - 0.30 * (abs(u) ** 2.2)
            # Dramatic upturned anime eaves at the corners
            corner_lift = eave_upturn * (abs(u) ** 2.4) * (0.45 + 0.55 * (abs(v) ** 1.6))
            z_top = z_eave + roof_height * ridge_t * gable_t + corner_lift
            top_row.append(bm.verts.new(Vector((x, y, z_top))))
            bot_row.append(bm.verts.new(Vector((x, y, z_top - thickness))))
        top_grid.append(top_row)
        bot_grid.append(bot_row)

    # Top & bottom faces
    for ix in range(nx):
        for iy in range(ny):
            ft = bm.faces.new(
                (top_grid[ix][iy], top_grid[ix + 1][iy], top_grid[ix + 1][iy + 1], top_grid[ix][iy + 1])
            )
            ft.material_index = mat_roof
            fb = bm.faces.new(
                (bot_grid[ix][iy + 1], bot_grid[ix + 1][iy + 1], bot_grid[ix + 1][iy], bot_grid[ix][iy])
            )
            fb.material_index = mat_trim

    # Perimeter fascia walls (crimson trim under eaves)
    for ix in range(nx):
        f1 = bm.faces.new((bot_grid[ix][0], bot_grid[ix + 1][0], top_grid[ix + 1][0], top_grid[ix][0]))
        f1.material_index = mat_trim
        f2 = bm.faces.new((top_grid[ix][ny], top_grid[ix + 1][ny], bot_grid[ix + 1][ny], bot_grid[ix][ny]))
        f2.material_index = mat_trim
    for iy in range(ny):
        f3 = bm.faces.new((top_grid[0][iy], top_grid[0][iy + 1], bot_grid[0][iy + 1], bot_grid[0][iy]))
        f3.material_index = mat_trim
        f4 = bm.faces.new((bot_grid[nx][iy], bot_grid[nx][iy + 1], top_grid[nx][iy + 1], top_grid[nx][iy]))
        f4.material_index = mat_trim


def _add_stylized_skull(
    bm: bmesh.types.BMesh,
    center: Tuple[float, float, float],
    scale: float,
    yaw_rad: float,
    mat_bone: int,
    mat_dark: int,
) -> None:
    """Add a low-poly stylized anime horned demon skull ornament."""
    cx, cy, cz = center
    rot = Euler((0.0, 0.0, yaw_rad), "XYZ").to_matrix().to_4x4()
    xform = Matrix.Translation(Vector((cx, cy, cz))) @ rot

    # Cranium dome
    p_cran = xform @ Vector((0.0, 0.0, 0.14 * scale))
    add_icosphere(bm, radius=0.34 * scale, subdivisions=1, center=tuple(p_cran), scale=(0.95, 1.10, 0.90), mat_index=mat_bone)
    # Jaw / snout block
    p_jaw = xform @ Vector((0.0, -0.22 * scale, -0.10 * scale))
    add_box(bm, size=(0.40 * scale, 0.34 * scale, 0.28 * scale), center=tuple(p_jaw), rot_euler=(0.0, 0.0, yaw_rad), mat_index=mat_bone)

    # Dark eye sockets
    for side in (-1.0, 1.0):
        p_eye = xform @ Vector((side * 0.14 * scale, -0.34 * scale, 0.05 * scale))
        add_box(bm, size=(0.13 * scale, 0.10 * scale, 0.11 * scale), center=tuple(p_eye), rot_euler=(0.0, 0.0, yaw_rad), mat_index=mat_dark)

        # Sweeping demon bull horns
        horn_rings: List[List[Vector]] = []
        for s in range(5):
            t = s / 4.0
            hx = side * (0.24 + 0.42 * t) * scale
            hy = (-0.05 - 0.26 * (t ** 1.4)) * scale
            hz = (0.20 + 0.38 * (t ** 1.6)) * scale
            r = (0.095 * (1.0 - 0.78 * t) + 0.015) * scale
            ring = [
                xform @ Vector((hx, hy - r, hz)),
                xform @ Vector((hx + side * r * 0.6, hy, hz - r)),
                xform @ Vector((hx, hy + r, hz)),
                xform @ Vector((hx - side * r * 0.6, hy, hz + r)),
            ]
            horn_rings.append(ring)
        add_lofted_rings(bm, horn_rings, closed_profile=True, cap_start=True, cap_end=True, edge_mat_fn=lambda _r, _i: mat_bone)


def build_malevolent_shrine() -> List[bpy.types.Object]:
    """Build Sukuna's MalevolentShrine (~7.2m wide, ~6.8m tall, 5 material slots)."""
    col = bpy.context.scene.collection

    mat_stone = make_material("ShrineDarkStone", (0.11, 0.10, 0.12, 1.0), metallic=0.05, roughness=0.84)
    mat_bone = make_material("ShrineBone", (0.86, 0.82, 0.74, 1.0), metallic=0.04, roughness=0.52)
    mat_crimson = make_material(
        "ShrineCrimson",
        (0.68, 0.05, 0.06, 1.0),
        metallic=0.15,
        roughness=0.34,
        coat_weight=0.25,
        emission_color=(0.85, 0.06, 0.04, 1.0),
        emission_strength=0.35,
    )
    mat_roof = make_material("ShrineBlackRoof", (0.05, 0.05, 0.07, 1.0), metallic=0.18, roughness=0.28, coat_weight=0.30)
    mat_gold = make_material("ShrineGoldAccent", (0.90, 0.68, 0.18, 1.0), metallic=0.92, roughness=0.22)

    materials = [mat_stone, mat_bone, mat_crimson, mat_roof, mat_gold]
    bm = bmesh.new()

    # 1. Stepped Dark Stone Dais (Z = 0.00 to 1.10m)
    add_box(bm, size=(6.40, 5.20, 0.45), center=(0.0, 0.0, 0.225), mat_index=0)
    add_box(bm, size=(5.40, 4.30, 0.45), center=(0.0, 0.0, 0.675), mat_index=0)
    add_box(bm, size=(4.50, 3.50, 0.22), center=(0.0, 0.0, 1.01), mat_index=2)
    # Front stone altar steps
    for s in range(3):
        add_box(
            bm,
            size=(2.40, 0.55, 0.26),
            center=(0.0, -2.65 + s * 0.38, 0.13 + s * 0.28),
            mat_index=0,
        )

    # 2. Central Gaping Demonic Shrine Core & Fang Maw (Z = 1.10 to 3.90m)
    add_box(bm, size=(3.10, 2.50, 2.75), center=(0.0, 0.10, 2.48), mat_index=0)
    # Blood-crimson recessed shrine mouth opening (front & back)
    add_box(bm, size=(1.95, 2.66, 2.05), center=(0.0, 0.10, 2.25), mat_index=2)
    # Jagged bone fangs framing upper & lower shrine maw
    for side_y in (-1.28, 1.48):
        for i in range(5):
            fx = -0.76 + i * 0.38
            # Upper hanging fangs
            add_cylinder(bm, radius1=0.015, radius2=0.10, depth=0.46, segments=6, center=(fx, side_y, 3.04), mat_index=1)
            # Lower rising fangs
            add_cylinder(bm, radius1=0.09, radius2=0.015, depth=0.36, segments=6, center=(fx, side_y, 1.40), mat_index=1)

    # 3. Four Corner Pillars + Sweeping Bone Ribcage Arches
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            px = sx * 1.92
            py = sy * 1.45
            # Dark stone pillar pedestal + crimson-wrapped pillar
            add_cylinder(bm, radius1=0.34, radius2=0.28, depth=0.38, segments=8, center=(px, py, 1.28), mat_index=0)
            add_cylinder(bm, radius1=0.22, radius2=0.20, depth=2.65, segments=10, center=(px, py, 2.75), mat_index=2)
            # Corner bone skull capitals
            yaw = math.atan2(sx, -sy)
            _add_stylized_skull(bm, (px * 1.04, py * 1.04, 3.62), scale=0.82, yaw_rad=yaw, mat_bone=1, mat_dark=0)

        # Sweeping bone rib arches along left & right flanks (4 ribs per side)
        for r_idx in range(4):
            ry = -1.05 + r_idx * 0.70
            rib_rings: List[List[Vector]] = []
            for k in range(7):
                t = k / 6.0
                # Curved rib bowing outward from shrine wall and curling upward to eave
                rx = sx * (1.42 + 0.96 * math.sin(t * math.pi * 0.85))
                rz = 1.28 + 2.55 * t
                rad = 0.11 * (1.0 - 0.35 * abs(t - 0.5))
                ring = [
                    Vector((rx - rad, ry, rz)),
                    Vector((rx, ry - rad * 0.8, rz)),
                    Vector((rx + rad, ry, rz)),
                    Vector((rx, ry + rad * 0.8, rz)),
                ]
                rib_rings.append(ring)
            add_lofted_rings(bm, rib_rings, closed_profile=True, cap_start=True, cap_end=True, edge_mat_fn=lambda _r, _i: 1)

    # Central giant horned Oni/Bull Skull mounted on the front roof gable
    _add_stylized_skull(bm, (0.0, -1.78, 4.78), scale=1.35, yaw_rad=0.0, mat_bone=1, mat_dark=2)

    # 4. Double-Tiered Curved Demonic Japanese Shrine Roofs (Z = 3.85 to 6.80m)
    # Lower flaring curved shrine roof (~7.2m wide)
    _add_curved_shrine_roof(
        bm,
        half_x=3.55,
        half_y=2.65,
        z_eave=3.92,
        roof_height=1.18,
        eave_upturn=0.58,
        thickness=0.22,
        mat_roof=3,
        mat_trim=2,
    )
    # Upper gable core between roofs
    add_box(bm, size=(3.10, 2.20, 0.85), center=(0.0, 0.0, 4.95), mat_index=0)
    # Upper flaring curved shrine roof (~5.1m wide)
    _add_curved_shrine_roof(
        bm,
        half_x=2.55,
        half_y=1.95,
        z_eave=5.25,
        roof_height=1.12,
        eave_upturn=0.52,
        thickness=0.20,
        mat_roof=3,
        mat_trim=2,
    )

    # Curved golden-trimmed ridge beam (Mune) & Onigawara end-finials
    ridge_rings: List[List[Vector]] = []
    for i in range(9):
        u = (i / 8.0) * 2.0 - 1.0
        rx = u * 2.45
        rz = 6.32 + 0.32 * (abs(u) ** 2.2)
        ridge_rings.append(
            [
                Vector((rx, -0.22, rz - 0.14)),
                Vector((rx, 0.22, rz - 0.14)),
                Vector((rx, 0.14, rz + 0.20)),
                Vector((rx, -0.14, rz + 0.20)),
            ]
        )
    add_lofted_rings(bm, ridge_rings, closed_profile=True, cap_start=True, cap_end=True, edge_mat_fn=lambda _r, _i: 4)

    # Central cursed gold roof spire finial
    add_cylinder(bm, radius1=0.22, radius2=0.05, depth=0.65, segments=8, center=(0.0, 0.0, 6.62), mat_index=4)

    shrine_obj = finalize_bmesh(
        "MalevolentShrine",
        bm,
        materials,
        col,
        bevel_width=0.014,
        bevel_segments=1,
        bevel_angle_deg=38.0,
        smooth=True,
    )
    return [shrine_obj]


# ---------------------------------------------------------------------------
# Asset 2: TengaiMeteor.glb (Cratered Volcanic Celestial Meteor)
# ---------------------------------------------------------------------------


def build_tengai_meteor() -> List[bpy.types.Object]:
    """Build Madara's TengaiMeteor (~5.0m diameter cratered volcanic meteor, 3 material slots)."""
    col = bpy.context.scene.collection

    mat_rock = make_material("MeteorVolcanicRock", (0.14, 0.13, 0.15, 1.0), metallic=0.05, roughness=0.88)
    mat_ridge = make_material("MeteorRidgeStone", (0.28, 0.27, 0.30, 1.0), metallic=0.08, roughness=0.80)
    mat_crack = make_material(
        "MeteorGlowingCrack",
        (1.0, 0.25, 0.04, 1.0),
        metallic=0.0,
        roughness=0.20,
        emission_color=(1.0, 0.22, 0.03, 1.0),
        emission_strength=3.8,
    )
    materials = [mat_rock, mat_ridge, mat_crack]

    bm = bmesh.new()
    base_radius = 2.25
    # Subdivisions=4 gives 1,280 crisp triangles for detailed craters & lava fissures
    ret = bmesh.ops.create_icosphere(bm, subdivisions=4, radius=base_radius)
    sphere_verts = ret["verts"]

    # Deterministic 6 major impact craters around the sphere
    craters: List[Tuple[Vector, float, float]] = [
        (Vector((0.80, -0.50, 0.35)).normalized(), 0.56, 0.34),
        (Vector((-0.72, -0.45, -0.52)).normalized(), 0.50, 0.30),
        (Vector((0.15, 0.88, 0.45)).normalized(), 0.58, 0.36),
        (Vector((-0.40, 0.65, -0.65)).normalized(), 0.46, 0.28),
        (Vector((0.45, 0.10, -0.88)).normalized(), 0.48, 0.28),
        (Vector((-0.30, -0.25, 0.92)).normalized(), 0.52, 0.32),
    ]

    def sample_meteor_displacement(n: Vector) -> Tuple[float, float, float]:
        """Return (radius_offset, crack_intensity, ridge_intensity) for unit normal n."""
        # Multi-frequency faceted anime rock noise
        n1 = math.sin(n.x * 4.3 + n.y * 2.1) * math.cos(n.z * 3.9 - n.x * 1.7)
        n2 = math.sin(n.y * 7.8 - n.z * 6.4) * math.cos(n.x * 6.9 + n.y * 5.2)
        n3 = math.cos(n.x * 11.2 + n.y * 9.5 - n.z * 10.1)

        # Sharp tectonic lava crack lines (zero-crossings of smooth warped planes)
        fissure_a = abs(n.x * 0.72 + n.y * 0.54 - n.z * 0.43 + 0.18 * n1)
        fissure_b = abs(-n.x * 0.38 + n.y * 0.81 + n.z * 0.45 + 0.16 * n2)
        fissure_c = abs(n.x * 0.58 - n.y * 0.22 + n.z * 0.78 + 0.14 * n1)
        min_fissure = min(fissure_a, fissure_b, fissure_c)

        crack = max(0.0, 1.0 - (min_fissure / 0.105))
        crack_dip = -0.22 * (crack ** 1.4)

        # Crater bowls + raised rocky crater rims
        crater_disp = 0.0
        rim_boost = 0.0
        for c_dir, c_ang, c_depth in craters:
            d = n.dot(c_dir)
            ang = math.acos(max(-1.0, min(1.0, d)))
            if ang < c_ang * 1.35:
                u = ang / c_ang
                if u < 0.78:
                    # Concave impact bowl
                    crater_disp -= c_depth * ((1.0 - (u / 0.78) ** 2.0) ** 1.3)
                    if u < 0.35:
                        crack = max(crack, 0.75 * (1.0 - u / 0.35))
                else:
                    # Raised jagged crater rim
                    rim_t = 1.0 - abs(u - 1.02) / 0.33
                    if rim_t > 0.0:
                        crater_disp += c_depth * 0.52 * (rim_t ** 1.5)
                        rim_boost = max(rim_boost, rim_t)

        # Jagged angular ridges
        ridge = max(0.0, n1 * 0.55 + abs(n2) * 0.45) + rim_boost * 0.65
        disp = 0.26 * n1 + 0.14 * n2 + 0.07 * n3 + crater_disp + crack_dip
        return disp, crack, ridge

    vert_crack: Dict[int, float] = {}
    vert_ridge: Dict[int, float] = {}
    for idx, v in enumerate(sphere_verts):
        n = v.co.normalized()
        disp, crack, ridge = sample_meteor_displacement(n)
        # Slight oblate celestial rock proportions
        r = base_radius + disp
        v.co = Vector((n.x * r * 1.05, n.y * r * 0.98, n.z * r * 0.94))
        vert_crack[idx] = crack
        vert_ridge[idx] = ridge

    # Assign material slots per face based on crack depth vs high jagged ridge
    vert_to_idx = {v: idx for idx, v in enumerate(sphere_verts)}
    for f in bm.faces:
        c_avg = sum(vert_crack[vert_to_idx[v]] for v in f.verts) / len(f.verts)
        r_avg = sum(vert_ridge[vert_to_idx[v]] for v in f.verts) / len(f.verts)
        if c_avg > 0.34:
            f.material_index = 2  # Glowing lava crack
        elif r_avg > 0.44:
            f.material_index = 1  # Lighter jagged ridge stone
        else:
            f.material_index = 0  # Dark volcanic basalt

    # Add 10 protruding jagged volcanic rock ridge shards around the silhouette
    shard_dirs = [
        Vector((1.0, 0.2, 0.3)),
        Vector((-0.9, 0.4, -0.2)),
        Vector((0.3, -0.95, 0.25)),
        Vector((-0.3, 0.9, 0.4)),
        Vector((0.6, 0.6, -0.55)),
        Vector((-0.65, -0.55, 0.55)),
        Vector((0.2, 0.15, 0.96)),
        Vector((-0.15, -0.2, -0.96)),
        Vector((0.85, -0.45, -0.35)),
        Vector((-0.82, 0.15, 0.55)),
    ]
    for s_idx, s_dir in enumerate(shard_dirs):
        n = s_dir.normalized()
        q = Vector((0.0, 0.0, 1.0)).rotation_difference(n)
        pos = n * (base_radius * 0.96)
        r_base = 0.36 + 0.08 * (s_idx % 3)
        h_shard = 0.68 + 0.16 * ((s_idx + 1) % 3)
        add_cylinder(
            bm,
            radius1=r_base,
            radius2=0.06,
            depth=h_shard,
            segments=5,
            center=tuple(pos),
            rot_euler=tuple(q.to_euler("XYZ")),
            scale=(1.15, 0.72, 1.0),
            mat_index=1 if s_idx % 2 == 0 else 0,
        )

    meteor_obj = finalize_bmesh(
        "TengaiMeteor",
        bm,
        materials,
        col,
        bevel_width=0.0,  # Keep crisp faceted volcanic rock silhouette
        smooth=False,     # Faceted cel-shaded anime rock look!
    )
    return [meteor_obj]


# ---------------------------------------------------------------------------
# Asset 3: MahoragaWheel.glb (8-Handled Golden Dharma Wheel)
# ---------------------------------------------------------------------------


def build_mahoraga_wheel() -> List[bpy.types.Object]:
    """Build Mahoraga's 8-handled Golden Dharma Wheel (~3.66m tip-to-tip, horizontal XY plane)."""
    col = bpy.context.scene.collection

    mat_gold = make_material(
        "WheelGold",
        (0.96, 0.76, 0.18, 1.0),
        metallic=0.94,
        roughness=0.18,
        coat_weight=0.25,
    )
    mat_bronze = make_material(
        "WheelBronzeTrim",
        (0.62, 0.42, 0.10, 1.0),
        metallic=0.88,
        roughness=0.30,
    )
    mat_obsidian = make_material(
        "WheelObsidianCore",
        (0.06, 0.06, 0.08, 1.0),
        metallic=0.52,
        roughness=0.32,
    )
    materials = [mat_gold, mat_bronze, mat_obsidian]

    bm = bmesh.new()

    # 1. Outer Sculpted Golden Ring (closed torus with beveled octagonal cross-section)
    major_r = 1.15
    tube_r = 0.135
    major_segs = 32
    minor_segs = 8
    ring_loops: List[List[Vector]] = []
    for i in range(major_segs):
        theta = (i / major_segs) * 2.0 * math.pi
        ct, st = math.cos(theta), math.sin(theta)
        loop: List[Vector] = []
        for j in range(minor_segs):
            phi = (j / minor_segs) * 2.0 * math.pi + (math.pi / minor_segs)
            rr = major_r + math.cos(phi) * tube_r
            zz = math.sin(phi) * tube_r * 1.12
            loop.append(Vector((ct * rr, st * rr, zz)))
        ring_loops.append(loop)

    add_lofted_rings(
        bm,
        ring_loops,
        closed_profile=True,
        closed_loop=True,
        edge_mat_fn=lambda _r, seg_i: 1 if seg_i in (1, 5) else 0,
    )

    # Inner decorative bronze accent ring
    inner_r = 0.96
    inner_tube = 0.042
    inner_loops: List[List[Vector]] = []
    for i in range(24):
        theta = (i / 24.0) * 2.0 * math.pi
        ct, st = math.cos(theta), math.sin(theta)
        loop = [
            Vector((ct * (inner_r + math.cos(phi) * inner_tube), st * (inner_r + math.cos(phi) * inner_tube), math.sin(phi) * inner_tube))
            for phi in (k * (2.0 * math.pi / 6.0) for k in range(6))
        ]
        inner_loops.append(loop)
    add_lofted_rings(bm, inner_loops, closed_profile=True, closed_loop=True, edge_mat_fn=lambda _r, _i: 1)

    # 2. Central Hub (layered golden drum + bronze bezel + obsidian center medallion)
    add_cylinder(bm, radius1=0.35, radius2=0.35, depth=0.22, segments=16, center=(0.0, 0.0, 0.0), mat_index=0)
    add_cylinder(bm, radius1=0.26, radius2=0.22, depth=0.30, segments=16, center=(0.0, 0.0, 0.0), mat_index=1)
    add_cylinder(bm, radius1=0.16, radius2=0.16, depth=0.33, segments=16, center=(0.0, 0.0, 0.0), mat_index=2)

    # 3. Eight Radially Spaced Handles + Collar Bands + Iconic Spherical Tips
    for i in range(8):
        ang = (i / 8.0) * 2.0 * math.pi
        dx, dy = math.cos(ang), math.sin(ang)
        # Align cylinder Z-axis radially outward along (dx, dy, 0)
        q = Vector((0.0, 0.0, 1.0)).rotation_difference(Vector((dx, dy, 0.0)))
        rot = tuple(q.to_euler("XYZ"))

        # Inner spoke from hub (0.30m) to outer ring (1.12m)
        add_cylinder(
            bm,
            radius1=0.068,
            radius2=0.056,
            depth=0.84,
            segments=10,
            center=(dx * 0.71, dy * 0.71, 0.0),
            rot_euler=rot,
            mat_index=0,
        )
        # Decorative bronze collar boss where handle meets the outer ring
        add_cylinder(
            bm,
            radius1=0.115,
            radius2=0.115,
            depth=0.16,
            segments=10,
            center=(dx * 1.25, dy * 1.25, 0.0),
            rot_euler=rot,
            mat_index=1,
        )
        # Outer handle shaft extending beyond the ring (1.28m to 1.62m)
        add_cylinder(
            bm,
            radius1=0.072,
            radius2=0.058,
            depth=0.38,
            segments=10,
            center=(dx * 1.45, dy * 1.45, 0.0),
            rot_euler=rot,
            mat_index=0,
        )
        # Iconic spherical golden orb tip at R = 1.67m (outermost diameter ~3.68m)
        add_icosphere(
            bm,
            radius=0.175,
            subdivisions=2,
            center=(dx * 1.67, dy * 1.67, 0.0),
            mat_index=0,
        )
        # Small bronze collar ring right under the spherical tip
        add_cylinder(
            bm,
            radius1=0.088,
            radius2=0.088,
            depth=0.06,
            segments=10,
            center=(dx * 1.52, dy * 1.52, 0.0),
            rot_euler=rot,
            mat_index=1,
        )

    wheel_obj = finalize_bmesh(
        "MahoragaWheel",
        bm,
        materials,
        col,
        bevel_width=0.008,
        bevel_segments=1,
        bevel_angle_deg=40.0,
        smooth=True,
    )
    return [wheel_obj]


# ---------------------------------------------------------------------------
# CLI Entrypoint
# ---------------------------------------------------------------------------


ASSETS = [
    ("MalevolentShrine.glb", build_malevolent_shrine),
    ("TengaiMeteor.glb", build_tengai_meteor),
    ("MahoragaWheel.glb", build_mahoraga_wheel),
]


def parse_args(argv: Sequence[str]) -> argparse.Namespace:
    """Parse optional CLI arguments passed after Blender's `--` separator."""
    if "--" in argv:
        script_args = list(argv[argv.index("--") + 1 :])
    else:
        script_args = []

    default_out = Path(__file__).resolve().parents[2] / "assets" / "blender"
    parser = argparse.ArgumentParser(description="Build & export stylized anime expansion .glb assets.")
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
        help="Optional subset of asset filenames to export.",
    )
    return parser.parse_args(script_args)


def main() -> int:
    args = parse_args(sys.argv)
    output_dir: Path = args.output_dir.resolve()
    output_dir.mkdir(parents=True, exist_ok=True)

    selected = set(args.only) if args.only else None
    results: List[Dict[str, object]] = []

    print(f"[build_expansion_assets] Blender {bpy.app.version_string}")
    print(f"[build_expansion_assets] Output directory: {output_dir}")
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
        print(f"[build_expansion_assets] WARNING: {len(failed)} asset(s) exceeded {MAX_TRIANGLES} tris.")
        return 1

    print(f"[build_expansion_assets] Exported {len(results)} expansion anime .glb asset(s) successfully.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
