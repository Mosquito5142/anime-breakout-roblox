import bpy
import math
import os

# Reset scene
bpy.ops.wm.read_factory_settings(use_empty=True)

def make_mat(name, color, roughness=0.45, metallic=0.1):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat

mat_pressure = make_mat("HakiDark", (0.09, 0.06, 0.12), roughness=0.35, metallic=0.3)
mat_crimson = make_mat("HakiCrimson", (0.72, 0.12, 0.18), roughness=0.4, metallic=0.15)
mat_wrap = make_mat("Gear5CloudWrap", (0.94, 0.94, 0.97), roughness=0.65, metallic=0.0)

parts = []

def add_uv_sphere(name, loc, scale, rot=(0, 0, 0), mat=mat_pressure, segs=20, rings=14):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=rings, radius=1.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    parts.append(obj)
    return obj

def add_cylinder(name, loc, scale, rot=(0, 0, 0), mat=mat_pressure, verts=20):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=1.0, depth=2.0, location=loc, rotation=rot)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    parts.append(obj)
    return obj

# Fist points DOWNWARD (-Y in Roblox, -Z in Blender; Blender Z-up exports to glTF Y-up)
# 1. Muscular Forearm extending upward (+Z in Blender)
add_cylinder("Forearm", (0.0, 0.0, 2.3), (1.15, 1.05, 1.65), (0, 0, 0), mat_pressure)
# Wrist band / white Awakened steam cloud ring around forearm
for i in range(8):
    ang = (i / 8.0) * math.pi * 2.0
    add_uv_sphere(f"SteamRing_{i}", (math.cos(ang) * 1.25, math.sin(ang) * 1.15, 2.65), (0.48, 0.48, 0.42), (0, 0, 0), mat_wrap, 14, 10)

# 2. Broad Palm / Metacarpal Core
add_uv_sphere("PalmCore", (0.0, 0.05, 0.45), (1.45, 1.05, 1.15), (0, 0, 0), mat_pressure)
add_uv_sphere("BackHand", (0.0, -0.35, 0.45), (1.38, 0.78, 1.05), (0, 0, 0), mat_crimson)

# 3. 4 Curled Fingers + Pronounced Knuckles at bottom (-Z)
finger_x = [-1.02, -0.34, 0.34, 1.02]
finger_scale_z = [0.78, 0.88, 0.85, 0.74]
for idx, fx in enumerate(finger_x):
    fz = finger_scale_z[idx]
    # Prominent knuckle dome at impact face (-Z)
    add_uv_sphere(f"Knuckle_{idx}", (fx, -0.25, -0.58 - (fz - 0.75) * 0.4), (0.37, 0.42, 0.42), (0, 0, 0), mat_crimson, 16, 12)
    # Proximal finger segment curled forward
    add_uv_sphere(f"FingerMid_{idx}", (fx, 0.25, -0.78 - (fz - 0.75) * 0.35), (0.35, 0.46, 0.38), (math.radians(22), 0, 0), mat_pressure, 16, 12)
    # Curled fingertip tucked into palm
    add_uv_sphere(f"FingerTip_{idx}", (fx, 0.78, -0.32), (0.33, 0.38, 0.40), (0, 0, 0), mat_pressure, 14, 10)

# 4. Thumb wrapped tightly across the front of the curled fingers
add_uv_sphere("ThumbBase", (-1.28, 0.55, 0.25), (0.46, 0.52, 0.58), (0, math.radians(25), math.radians(-20)), mat_pressure)
add_uv_sphere("ThumbWrap", (-0.52, 0.92, -0.35), (0.76, 0.40, 0.38), (0, math.radians(-10), math.radians(15)), mat_crimson)

# Join all parts into one clean multi-material mesh
bpy.ops.object.select_all(action='DESELECT')
for p in parts:
    p.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.join()
fist = bpy.context.active_object
fist.name = "SkyfallFist"

out_dir = r"c:\Users\PC\Desktop\CODE\MCPROBLOX\assets\blender"
os.makedirs(out_dir, exist_ok=True)
out_path = os.path.join(out_dir, "SkyfallFist.glb")

bpy.ops.export_scene.gltf(
    filepath=out_path,
    export_format='GLB',
    use_selection=True,
    export_apply=True,
    export_yup=True,
)
print("EXPORTED:", out_path, "TRIS:", sum(len(p.vertices) - 2 for p in fist.data.polygons))
