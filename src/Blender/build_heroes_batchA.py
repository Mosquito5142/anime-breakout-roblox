"""ฮีโร่ใหม่ชุดที่ 1 — ชุด A: OrangeFighter, RoyalPrince, CheckeredBlade, SleepyThunder, CrimsonCaptain
ใช้ชุดปั้นเดิม sculpt.py (ไม่แก้ไฟล์ชุดกลาง) สไตล์ Zero-Neon cel-shaded หัวโตแบบจิบิ ~3 หัว
ด้านหน้าของตัวละครคือ -Y · หน่วยเป็น studs · ข้อต่อแยกชิ้นเพื่อจัดท่า/แอนิเมตภายหลัง
รัน: /workspace/tools/blender/blender -noaudio --background --python src/Blender/build_heroes_batchA.py -- <out folder> <preview folder> [Hero ...]
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *
import bpy
from mathutils import Matrix, Vector, Euler

for n, h in dict(
    white="F7F7F2", black="141414", ink="1A1A1D", silver="C9CDD6", gold="D4A93A", teeth="FFFFFF",
    wrapW="EDEAE2", gHair="3FB8E6", gHairT="8FE0F7", gHairD="2A8FC0", gSkin="F2C39A", gEye="2AA7B8",
    gGi="F07C1E", gGiD="C75E12", gBelt="233E8C", gBoot="1B2F6E", gSole="E8C33A", kai="E0312B",
    kaiD="8E1414", bomb="BFEFFF", bombD="7FD4F2", vHairL="34343E", vSkin="F0C29B", vArmor="EDEDED",
    vArmorD="BFC2CC", purp="9B4DFF", purpD="4B1F8C", purpL="D3B0FF", flashC="FFFBE0", tHair="5A1E1E",
    tHairT="8E2F2A", tSkin="F1C9A5", tEye="8B1A1A", tUni="1F2A2A", tBtn="C9A44A", hanaR="C0392B",
    haoG="1E6B4F", water="3FA9F5", waterD="1F5F99", fire1="FF7A2A", fire3="FFF1B0", fireD="D8411E",
    zHair="F2C230", zHairT="E8872B", zSkin="F3CDAA", zEye="9A6A2A", zUni="1F2326", bolt="FFE45C",
    sHair="B5292A", sSkin="EBBB92", sScar="8C4A4A", sShirt="F1EEE6", sShirtD="D6D1C6", capeD="2E2E34",
    sPants="C8B48A", sStripe="7A5A38", hiltR="8E1E22", pressure="7A0F14", slashE="C4202A", stubble="6E4A3A", mouth="6B2A2A",
).items():
    color(n, h)

pi = math.pi
S = (-1, 1)
D = math.radians


# ---------------------------------------------------------------- ตัวช่วยทั่วไป
class Fig:
    """รวมข้อต่อของตัวละครหนึ่งตัว พร้อมจดชื่อพ่อไว้จัดท่าแบบลำดับชั้น"""
    def __init__(self, name):
        self.name, self.joints = name, []

    def j(self, name, pivot, parent=None):
        q = Joint(name, pivot, parent)
        self.joints.append(q)
        return q

    def get(self, name):
        return next(q for q in self.joints if q.name == name)


def ell(c, r, p):
    """ระยะหน้าผิวทรงรี: คืนค่า y ของผิวด้านหน้า (-Y) ที่ตำแหน่ง (x, z)"""
    u = 1 - ((p[0] - c[0]) / r[0]) ** 2 - ((p[1] - c[2]) / r[2]) ** 2
    return c[1] - r[1] * math.sqrt(max(u, 0.02))


def spike(j, base, tip, r, col, tipcol=None, flat=0.6, n=7, bend=None):
    """ช่อผมแหลม จากโคนไปปลาย ปลายเปลี่ยนสีได้"""
    base, tip = Vector(base), Vector(tip)
    mid = base.lerp(tip, 0.55) + (Vector(bend) if bend else Vector())
    out = Vector((tip.x - base.x, tip.y - base.y, 0))
    up = (out.x, out.y, 0.3) if out.length > 1e-3 else (0, 1, 0)
    if tipcol:
        j.curve([base, mid, base.lerp(tip, 0.8)], r, r * 0.45, col, 6, n, flat, up, 0.05)
        j.curve([base.lerp(tip, 0.72), base.lerp(tip, 0.9), tip], r * 0.5, 0.02, tipcol, 5, n, flat, up)
    else:
        j.curve([base, mid, tip], r, 0.02, col, 8, n, flat, up, 0.05)


def fist(j, at, s, col, r=0.3, axis=(0, 0, -1)):
    """กำปั้น: ทรงกลมมีร่องนิ้ว"""
    at = Vector(at)
    j.ball(at, (r, r * 1.05, r * 0.95), col, seg=12, rings=8)
    a = Vector(axis).normalized()
    side = Vector((s, 0, 0))
    for k in range(3):
        o = at + a * r * 0.55 + side * (k - 1) * r * 0.42
        j.ball(o - Vector((0, r * 0.55, 0)), (r * 0.2, r * 0.3, r * 0.2), col, seg=8, rings=6)


def palm(j, at, s, col, r=0.3, normal=(0, -1, 0)):
    """มือแบ: ฝ่ามือ + นิ้วสี่นิ้ว + นิ้วโป้ง"""
    at = Vector(at)
    n = Vector(normal).normalized()
    up = Vector((0, 0, 1)) if abs(n.z) < 0.9 else Vector((0, -1, 0))
    side = n.cross(up).normalized()
    up = side.cross(n).normalized()
    j.ball(at, (r, r * 0.55, r * 1.05) if abs(n.y) > 0.5 else (r, r * 1.05, r * 0.55), col, seg=12, rings=8)
    for k in range(4):
        o = at + side * (k - 1.5) * r * 0.42 + up * r * 0.8
        j.curve([o, o + up * r * 0.55, o + up * r * 0.95 - n * r * 0.1], r * 0.17, r * 0.12, col, 4, 6)
    th = at + side * s * r * 0.8
    j.curve([th, th + side * s * r * 0.45 + up * r * 0.3, th + side * s * r * 0.55 + up * r * 0.7], r * 0.2, r * 0.13, col, 4, 6)


def katana(j, grip, d, length, blade, edge, wrap, wrap2, guard, guard_r=0.42, hilt=1.25, hilt_end=None):
    """ดาบญี่ปุ่น: ด้ามพันลาย โกร่ง ใบดาบ (blade สีใบ, edge สีสัน) ทิศ d จากด้ามไปปลาย"""
    grip, d = Vector(grip), Vector(d).normalized()
    side = d.cross(Vector((1, 0, 0))).normalized() if abs(d.x) < 0.9 else d.cross(Vector((0, 0, 1))).normalized()
    flatdir = d.cross(side)
    j.tube([grip - d * hilt * 0.5, grip + d * hilt * 0.5], [0.15, 0.16], wrap, 8)
    for k in range(5):  # ลายพันด้ามสลับสี
        c = grip - d * hilt * 0.4 + d * (k * hilt * 0.2)
        j.ball(c, 0.19, wrap2, seg=8, rings=5)
    j.tube([grip - d * hilt * 0.55, grip - d * hilt * 0.45], [0.2, 0.2], guard, 8)
    g = grip + d * hilt * 0.55
    j.lathe([(guard_r, -0.05), (guard_r, 0.05)], guard, tuple(g), n=16, rot=Vector((0, 0, 1)).rotation_difference(d).to_euler())
    q = [g + d * (0.12 + length * k / 10) + side * (0.35 * (k / 10) ** 2) for k in range(11)]
    j.tube(q, [0.2] * 9 + [0.16, 0.02], blade, 8, 0.25, flatdir, smooth=False)
    j.tube([x + side * 0.15 for x in q], [0.07] * 9 + [0.05, 0.01], edge, 6, 0.3, flatdir, smooth=False)
    if hilt_end:
        hilt_end.append(grip - d * hilt * 0.5)
    return g + d * 0.12


def lightning(j, pts, w, col, edge=None, seed=0.0):
    """สายฟ้าหยักแบบคอมิก เป็นแท่งแบนหักศอก"""
    pts = [Vector(p) for p in pts]
    out = []
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        d = (b - a)
        side = d.cross(Vector((0, -1, 0)))
        side = side.normalized() if side.length > 1e-3 else Vector((1, 0, 0))
        for k in range(4):
            t = k / 4
            off = side * (w * 1.6 * (1 if (k + int(seed)) % 2 else -1)) if k else Vector()
            out.append(a + d * t + off)
    out.append(pts[-1])
    if edge:
        j.tube(out, [w * 1.7] * len(out), edge, 4, 0.35, (0, -1, 0), smooth=False)
    j.tube(out, [w] * len(out), col, 4, 0.3, (0, -1, 0), smooth=False)


def flame_strip(j, pts, r0, cols, width=1.0):
    """เปลวไฟทรงริบบิ้นซ้อนหลายชั้น (นอกเข้ม ในอ่อน)"""
    for k, c in enumerate(cols):
        f = 1 - k * 0.32
        j.curve(pts, r0 * f, 0.03, c, 14, 8, 0.35, (0, -1, 0), 0.15 * width)


# ---------------------------------------------------------------- โครงร่างจิบิ (สร้างที่ความสูงมาตรฐาน 7.0 แล้วย่อ)
BASE_TOP = 7.0


def layout(broad=1.0):
    L = dict(
        hip=2.55, knee=1.45, ankle=0.42, waist=3.15, chest=3.95, shoulder=4.25, neck=4.55,
        hc=(0, 0.0, 5.65), hr=(1.18, 1.1, 1.12),
    )
    L["shx"] = 1.02 * broad
    L["legx"] = 0.46 * broad
    return L


def face_y(L, x, z, off=0.0):
    return ell(L["hc"], L["hr"], (x, z)) - off


def base_head(F, L, skin, skinD=None):
    head = F.j("Head", (0, 0, L["neck"]), "Torso")
    head.tube([(0, 0, L["neck"] - 0.2), (0, 0, L["hc"][2] - 0.6)], [0.36, 0.38], skin, 12)
    c, r = L["hc"], L["hr"]
    head.ball(c, r, skin, seg=24, rings=16)
    # คางสอบแบบอนิเมะ
    head.ball((0, -0.18, c[2] - 0.62), (0.72, 0.78, 0.5), skin, seg=18, rings=12)
    for s in S:  # หู
        head.ball((s * r[0] * 0.97, 0.05, c[2] - 0.12), (0.16, 0.26, 0.32), skin, seg=10, rings=8)
    return head


def anime_eyes(F, L, iris, parent="Head", closed=False, white="teeth", pupil=None, lash="black", w=0.3, h=0.36, dx=0.47, dz=-0.08, tilt=0.0):
    eyes = F.j("Eyes", (0, 0, L["neck"]), parent)
    c = L["hc"]
    for s in S:
        x, z = s * dx, c[2] + dz
        y = face_y(L, x, z)
        t = (0, 0, s * tilt)
        if closed:
            eyes.curve([(x - s * w, y - 0.02, z + 0.04), (x, y - 0.05, z - 0.06), (x + s * w, y - 0.02, z + 0.04)], 0.045, 0.035, lash, 6, 6)
            continue
        eyes.ball((x, y - 0.015, z), (w * 1.08, 0.06, h * 1.12), lash, t, 14, 10)  # ขอบตา
        eyes.ball((x, y - 0.04, z - 0.01), (w, 0.06, h), white, t, 14, 10)
        eyes.ball((x, y - 0.075, z - 0.02), (w * 0.7, 0.05, h * 0.82), iris, t, 12, 8)
        eyes.ball((x, y - 0.1, z - 0.03), (w * 0.32, 0.04, h * 0.45), pupil or "ink", t, 10, 6)
        eyes.ball((x - s * w * 0.28, y - 0.12, z + h * 0.36), (w * 0.24, 0.03, h * 0.2), "teeth", t, 8, 6)
        # เส้นขอบตาบนหนา
        eyes.curve([(x - s * w * 1.1, y - 0.03, z + h * 0.7), (x, y - 0.07, z + h * 1.02), (x + s * w * 1.2, y - 0.03, z + h * 0.62)], 0.05, 0.025, lash, 6, 6)
    return eyes


def brows(head, L, col, angry=0.25, dz=0.42, dx=0.47, w=0.34, thick=0.06):
    c = L["hc"]
    for s in S:
        x, z = s * dx, c[2] + dz
        y = face_y(L, x, z, 0.02)
        head.curve([(x - s * w, y, z + angry * 0.5), (x, y - 0.03, z + 0.05), (x + s * w, y, z - angry * 0.5)], thick, thick * 0.6, col, 6, 6)


def mouth(head, L, kind="smile", dz=-0.66, col="mouth"):
    c = L["hc"]
    z = c[2] + dz
    y = ell((0, -0.18, c[2] - 0.62), (0.72, 0.78, 0.5), (0, z)) - 0.02
    if kind == "smile":
        head.curve([(-0.2, y + 0.04, z + 0.04), (0, y - 0.01, z - 0.03), (0.2, y + 0.04, z + 0.04)], 0.035, 0.03, col, 6, 6)
    elif kind == "smirk":
        head.curve([(-0.2, y + 0.04, z - 0.02), (0.02, y - 0.01, z - 0.02), (0.22, y + 0.04, z + 0.08)], 0.035, 0.03, col, 6, 6)
    elif kind == "frown":
        head.curve([(-0.18, y + 0.04, z - 0.03), (0, y - 0.01, z + 0.02), (0.18, y + 0.04, z - 0.03)], 0.035, 0.03, col, 6, 6)
    elif kind == "shout":
        head.ball((0, y + 0.02, z - 0.04), (0.2, 0.08, 0.17), col, seg=12, rings=8)
        head.ball((0, y - 0.03, z + 0.07), (0.15, 0.04, 0.05), "teeth", seg=10, rings=6)
    elif kind == "flat":
        head.curve([(-0.15, y + 0.03, z), (0, y - 0.01, z), (0.15, y + 0.03, z)], 0.03, 0.03, col, 4, 6)
    # จมูกเล็ก
    nz = c[2] - 0.36
    head.ball((0, face_y(L, 0, nz) - 0.02, nz), (0.06, 0.07, 0.07), col, seg=8, rings=6)


def legs(F, L, pants, shoe, sole=None, shin=None, shin_col="EDEAE2", boot_top=None, knee_pants=True, wide=1.0):
    """ขาแยก Thigh/Shin ต่อข้าง · pants สีกางเกง · shoe สีรองเท้า"""
    out = []
    for side, s in (("R", -1), ("L", 1)):
        x = s * L["legx"]
        th = F.j("Thigh" + side, (x, 0, L["hip"]), "Pelvis")
        th.ball((x, 0, L["hip"]), 0.4 * wide, pants, seg=12, rings=8)
        th.tube([(x, 0, L["hip"] + 0.05), (x * 1.05, 0, L["knee"])], [0.42 * wide, 0.36 * wide], pants, 14)
        sn = F.j("Shin" + side, (x * 1.05, 0, L["knee"]), "Thigh" + side)
        low = shin or pants
        sn.tube([(x * 1.05, 0, L["knee"] + 0.05), (x * 1.08, 0, L["ankle"] + 0.1)], [0.36 * wide, 0.31 * wide], low, 14)
        if shin_col and shin == "wrap":
            pass
        out += [th, sn]
        sn.ball((x * 1.08, -0.12, 0.2), (0.3 * wide, 0.56, 0.2), shoe, seg=12, rings=8)
        if sole:
            sn.ball((x * 1.08, -0.12, 0.08), (0.32 * wide, 0.58, 0.09), sole, seg=12, rings=6)
    return out


def arm(F, L, side, s, upper_col, fore_col, hand_col, sleeve_end=None, thick=1.0, hand="fist", cuff=None, bare_fore=False):
    sx = s * L["shx"]
    up = F.j("Upper" + side, (sx, 0, L["shoulder"]), "Torso")
    ex = s * (L["shx"] + 0.22)
    ez = L["shoulder"] - 0.82
    up.ball((sx, 0, L["shoulder"]), 0.36 * thick, upper_col, seg=12, rings=8)
    up.tube([(sx, 0, L["shoulder"]), (ex, 0, ez)], [0.33 * thick, 0.3 * thick], upper_col, 12)
    fo = F.j("Fore" + side, (ex, 0, ez), "Upper" + side)
    wx, wz = s * (L["shx"] + 0.3), ez - 0.72
    fo.ball((ex, 0, ez), 0.3 * thick, fore_col, seg=12, rings=8)
    fo.tube([(ex, 0, ez), (wx, -0.04, wz)], [0.3 * thick, 0.25 * thick], fore_col, 12)
    if cuff:
        fo.tube([(wx, -0.03, wz + 0.2), (wx, -0.04, wz)], [0.3 * thick, 0.29 * thick], cuff, 12)
    hd = F.j("Hand" + side, (wx, -0.04, wz), "Fore" + side)
    if hand == "fist":
        fist(hd, (wx, -0.06, wz - 0.24), s, hand_col, 0.28 * thick)
    elif hand == "open":
        palm(hd, (wx, -0.06, wz - 0.26), s, hand_col, 0.27 * thick, (0, -1, 0))
    elif hand == "down":
        hd.ball((wx, -0.05, wz - 0.22), (0.24 * thick, 0.18 * thick, 0.3 * thick), hand_col, seg=12, rings=8)
    return up, fo, hd, (wx, -0.06, wz - 0.24)


# ---------------------------------------------------------------- OrangeFighter (Super Saiyan Blue) · 7.0 studs · ไหล่กว้าง 1.25 เท่า
def orangefighter():
    F = Fig("OrangeFighter")
    L = layout(1.25)
    # ขา: กางเกงส้ม รองเท้าบูทน้ำเงินพื้นเหลือง
    pelvis = F.j("Pelvis", (0, 0, L["hip"]))
    pelvis.lathe([(0.95, 2.25), (1.02, 2.75), (0.9, 3.05)], "gGi", sx=1.1, sy=0.85, n=20)
    for side, s in (("R", -1), ("L", 1)):
        x = s * L["legx"]
        th = F.j("Thigh" + side, (x, 0, L["hip"]), "Pelvis")
        th.tube([(x, 0, L["hip"] + 0.05), (x * 1.06, 0, L["knee"])], [0.52, 0.46], "gGi", 14)
        sn = F.j("Shin" + side, (x * 1.06, 0, L["knee"]), "Thigh" + side)
        sn.tube([(x * 1.06, 0, L["knee"] + 0.05), (x * 1.08, 0, 0.62)], [0.47, 0.42], "gGi", 14)
        sn.lathe([(0.47, 0.3), (0.5, 0.66), (0.47, 0.74)], "gBoot", (x * 1.08, 0, 0), n=14)  # บูทน้ำเงิน
        sn.ball((x * 1.08, -0.16, 0.24), (0.4, 0.66, 0.24), "gBoot", seg=12, rings=8)
        sn.ball((x * 1.08, -0.16, 0.08), (0.42, 0.68, 0.09), "gSole", seg=12, rings=6)
    torso = F.j("Torso", (0, 0, L["waist"]), "Pelvis")
    torso.lathe([(0.92, 2.8), (0.98, 3.3), (1.12, 3.9), (1.2, 4.25), (0.95, 4.48), (0.42, 4.56)], "gGi", sx=1.15, sy=0.8, n=24)
    # เสื้อในน้ำเงินเข้มโผล่ตรงคอรูปตัววี และแขนเสื้อใน
    torso.plate([(-0.5, 4.5), (0.5, 4.5), (0.0, 3.78)], 0.12, "gBelt", (0, -0.9, 0), bevel=0.02)
    for s in S:  # ปกเสื้อกี่ส้มทับ
        torso.plate([(s * 0.02, 4.5), (s * 0.62, 4.5), (s * 0.1, 3.66), (s * -0.08, 3.8)], 0.1, "gGi", (0, -0.95, 0), bevel=0.02)
        torso.curve([(s * 0.6, -0.55, 4.5), (s * 0.36, -0.86, 4.1), (s * 0.02, -0.93, 3.7)], 0.05, 0.04, "gGiD", 6, 6)
    # ผ้าคาดเอวน้ำเงิน ผูกปมด้านหน้า
    torso.lathe([(1.0, 2.92), (1.07, 3.02), (1.07, 3.3), (1.0, 3.4)], "gBelt", sx=1.15, sy=0.82, n=24)
    torso.ball((0.12, -0.92, 3.16), (0.24, 0.14, 0.2), "gBelt", seg=10, rings=8)
    for s, dz in ((-1, 0.0), (1, -0.12)):
        torso.curve([(0.12, -0.92, 3.12), (0.12 + s * 0.22, -0.98, 2.8 + dz), (0.12 + s * 0.34, -0.9, 2.42 + dz)], 0.15, 0.11, "gBelt", 6, 8, 0.45)
    head = base_head(F, L, "gSkin")
    anime_eyes(F, L, "gEye", w=0.29, h=0.33, tilt=-0.08)
    brows(head, L, "ink", angry=0.3, thick=0.075)
    mouth(head, L, "frown")
    # ผม Super Saiyan Blue: 6 ช่อหลักด้านบน + 2 ช่อหน้าผาก + ช่อข้าง
    c = L["hc"]
    head.ball((0, 0.12, c[2] + 0.2), (1.24, 1.16, 1.1), "gHair", seg=24, rings=14)
    top = [
        ((0, 0.1, 6.55), (-0.25, 0.35, 7.0), 0.42),
        ((-0.45, 0.0, 6.5), (-1.15, 0.2, 6.95), 0.4),
        ((0.45, 0.0, 6.5), (1.15, 0.2, 6.95), 0.4),
        ((-0.8, 0.35, 6.3), (-1.6, 0.55, 6.6), 0.38),
        ((0.8, 0.35, 6.3), (1.6, 0.55, 6.6), 0.38),
        ((0, 0.6, 6.45), (0.1, 1.25, 6.98), 0.42),
    ]
    for b, t, r in top:
        spike(head, b, t, r, "gHair", "gHairT", flat=0.7)
    for s in S:  # 2 ช่อหน้าผาก
        spike(head, (s * 0.3, -0.75, 6.55), (s * 0.42, -1.25, 5.95), 0.26, "gHair", "gHairT", flat=0.5)
        spike(head, (s * 0.95, -0.55, 6.25), (s * 1.42, -0.85, 5.75), 0.3, "gHair", "gHairT", flat=0.55)  # จอนข้าง
        spike(head, (s * 1.1, 0.1, 6.1), (s * 1.55, 0.3, 5.55), 0.3, "gHairD", flat=0.55)
    for i in range(5):  # ผมด้านหลัง
        a = math.radians(-140 + i * 25 + 90)
        x, y = math.sin(a) * 1.0, 0.2 + math.cos(a) * 0.95
        spike(head, (x * 0.8, y * 0.8 + 0.1, 6.3), (x * 1.45, y * 1.4 + 0.1, 5.6), 0.32, "gHairD" if i % 2 else "gHair", flat=0.6)
    for side, s in (("R", -1), ("L", 1)):
        up, fo, hd, hp = arm(F, L, side, s, "gGi", "gSkin", "gSkin", thick=1.18, hand="fist")
        # แขนเสื้อกี่สั้นสีส้ม + สายรัดข้อมือน้ำเงิน
        ex = s * (L["shx"] + 0.22)
        up.tube([(s * L["shx"], 0, L["shoulder"] + 0.02), (ex, 0, L["shoulder"] - 0.5)], [0.44, 0.42], "gGi", 12)
        wx = s * (L["shx"] + 0.3)
        wz = L["shoulder"] - 0.82 - 0.72
        fo.tube([(wx, -0.035, wz + 0.34), (wx, -0.04, wz + 0.02)], [0.32, 0.31], "gBelt", 12)
    # พร็อพ/เอฟเฟกต์ (ซ่อนในท่า idle)
    aura = F.j("Aura_Kaioken", (0, 0, 0), "Pelvis")
    for i in range(9):
        a = math.radians(-125 + i * 31)  # ด้านข้างและด้านหลังเท่านั้น ให้เห็นตัวละครด้านหน้า
        x, y = math.sin(a) * 1.55, 0.35 + math.cos(a) * 1.05
        aura.curve([(x, y, 0.05), (x * 1.12, y + 0.15, 1.8), (x * 0.95, y, 3.4 + (i % 3) * 0.5), (x * 1.15, y + 0.2, 5.0 + (i % 2) * 0.7)], 0.34, 0.02, "kaiD" if i % 2 else "kai", 10, 6, 0.4, (x, y, 0), 0.2)
        aura.curve([(x * 0.97, y, 0.3), (x * 1.05, y + 0.1, 1.8), (x * 0.95, y, 3.2 + (i % 3) * 0.4)], 0.15, 0.02, "gSole", 8, 5, 0.4, (x, y, 0))
    bomb = F.j("GatheredWishesOrb", (0, 0, 8.6), "Torso")
    bomb.ball((0, 0, 8.6), 1.3, "bombD", seg=24, rings=16)
    bomb.ball((0, -0.05, 8.6), 1.18, "bomb", seg=24, rings=16)
    bomb.ball((0, -0.7, 8.95), 0.55, "teeth", seg=16, rings=10)
    for i in range(7):
        a = i * 0.9
        bomb.ball((math.sin(a) * 1.7, math.cos(a * 1.3) * 0.7, 6.5 + (i % 4) * 0.55), 0.1 + 0.04 * (i % 3), "teeth", seg=8, rings=6)
    warp = F.j("WarpRing", (0, 0, 3.4), "Pelvis")
    warp.lathe([(1.9, -0.04), (2.15, -0.04), (2.15, 0.04), (1.9, 0.04)], "teeth", (0, 1.35, 3.5), n=32, rot=(pi / 2, 0, 0))
    warp.lathe([(2.3, -0.03), (2.42, -0.03), (2.42, 0.03), (2.3, 0.03)], "bomb", (0, 1.35, 3.5), n=32, rot=(pi / 2, 0, 0))
    return F, 7.0


# ---------------------------------------------------------------- การจัดท่าและเรนเดอร์พรีวิว
def _rot(pivot, euler_deg, shift=(0, 0, 0)):
    m = Matrix.Translation(pivot) @ Euler(tuple(D(a) for a in euler_deg)).to_matrix().to_4x4() @ Matrix.Translation(-Vector(pivot))
    return Matrix.Translation(shift) @ m


def pose_matrices(F, pose, k=1.0):
    """pose: {joint: (rx, ry, rz) องศา} หมุนรอบจุดหมุนของข้อต่อ · คีย์พิเศษ 'ROOT' = (shift xyz, rot xyz)
    ลูกหมุนตามพ่อแบบลำดับชั้น · คืนค่า {ชื่อข้อต่อ: matrix}"""
    byname = {q.name: q for q in F.joints}
    cache = {}

    def world(name):
        if name in cache:
            return cache[name]
        q = byname[name]
        local = Matrix()
        if name in pose:
            local = _rot(q.pivot, pose[name])
        par = q.parent
        w = (world(par) if par in byname else Matrix()) @ local
        cache[name] = w
        return w

    out = {}
    root = Matrix()
    if "ROOT" in pose:
        sh, rt = pose["ROOT"]
        root = Matrix.Translation(Vector(sh) * k) @ Euler(tuple(D(a) for a in rt)).to_matrix().to_4x4()
    for q in F.joints:
        out[q.name] = root @ world(q.name)
    return out


def shot(made, fig, path, frame, hide=(), turn=None, bg="2B2440"):
    """ภาพหน้าตรง + สามส่วนสี่ แบบ picture() ของ sculpt.py แต่จัดท่าแบบลำดับชั้นและจัดกรอบตามขนาดจริง"""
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
            o.hide_render = True
    copies, pts = [], []
    for x, yaw in ((-frame * 0.5, 0), (frame * 0.5, math.radians(-38))):
        root = bpy.data.objects.new("turn", None)
        bpy.context.collection.objects.link(root)
        root.location, root.rotation_euler = (x, 0, 0), (0, 0, yaw)
        copies.append(root)
        for o in made[fig]:
            n = o.name[len(fig) + 1:]
            if n in hide:
                continue
            c = o.copy()
            c.matrix_basis = (turn or {}).get(n, Matrix()) @ o.matrix_basis
            c.parent = root
            c.hide_render = False
            bpy.context.collection.objects.link(c)
            copies.append(c)
            pts += [c.matrix_basis @ Vector(v) for v in c.bound_box]
    lo = Vector([min(p[i] for p in pts) for i in range(3)])
    hi = Vector([max(p[i] for p in pts) for i in range(3)])
    ctr = (lo + hi) / 2
    span = max(hi.x - lo.x, hi.z - lo.z, 1)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    bpy.context.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(frame * 2.15, span * 2.25, (hi.z - lo.z) * 2.25)
    cam.location, cam.rotation_euler = (0, -80, ctr.z + 14), (math.radians(80), 0, 0)
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = 1400, 800
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for c in copies + [cam]:
        bpy.data.objects.remove(c)


def scale_fig(F, k):
    for q in F.joints:
        q.v = [v * k for v in q.v]
        q.pivot = q.pivot * k


def bounds_body(F):
    """ขอบเขตเฉพาะตัวละคร ไม่รวมเอฟเฟกต์ เพื่อวัดความสูงตามสเปก"""
    fx = {n for v in FX.values() for n in v}
    vs = [v for q in F.joints if q.name not in fx for v in q.v]
    return [min(v[i] for v in vs) for i in range(3)], [max(v[i] for v in vs) for i in range(3)]


def bounds(F):
    vs = [v for q in F.joints for v in q.v]
    return [min(v[i] for v in vs) for i in range(3)], [max(v[i] for v in vs) for i in range(3)]


# ---------------------------------------------------------------- RoyalPrince · 6.9 studs · ชุดเกราะไซย่าขาวทับบอดี้สูทน้ำเงิน
def royalprince():
    F = Fig("RoyalPrince")
    L = layout(1.15)
    pelvis = F.j("Pelvis", (0, 0, L["hip"]))
    pelvis.lathe([(0.9, 2.25), (0.98, 2.75), (0.86, 3.05)], "gBelt", sx=1.05, sy=0.82, n=20)
    for side, s in (("R", -1), ("L", 1)):
        x = s * L["legx"]
        th = F.j("Thigh" + side, (x, 0, L["hip"]), "Pelvis")
        th.tube([(x, 0, L["hip"] + 0.05), (x * 1.06, 0, L["knee"])], [0.48, 0.42], "gBelt", 14)
        sn = F.j("Shin" + side, (x * 1.06, 0, L["knee"]), "Thigh" + side)
        sn.tube([(x * 1.06, 0, L["knee"] + 0.05), (x * 1.08, 0, 0.95)], [0.43, 0.4], "gBelt", 14)
        # รองเท้าบูทขาว ปลายเท้าทอง
        sn.lathe([(0.46, 0.36), (0.5, 0.9), (0.52, 1.02), (0.46, 1.06)], "vArmor", (x * 1.08, 0, 0), n=14)
        sn.ball((x * 1.08, -0.16, 0.26), (0.4, 0.66, 0.26), "vArmor", seg=12, rings=8)
        sn.ball((x * 1.08, -0.62, 0.24), (0.32, 0.3, 0.22), "gold", seg=12, rings=8)
        sn.ball((x * 1.08, -0.14, 0.07), (0.42, 0.68, 0.08), "vArmorD", seg=12, rings=6)
    torso = F.j("Torso", (0, 0, L["waist"]), "Pelvis")
    torso.lathe([(0.86, 2.8), (0.92, 3.3), (1.02, 3.9), (1.08, 4.25), (0.86, 4.48), (0.4, 4.56)], "gBelt", sx=1.12, sy=0.8, n=24)
    # เกราะขาว: อกและหลัง เปิดช่วงท้องสีทอง
    torso.lathe([(1.0, 3.62), (1.14, 3.95), (1.2, 4.28), (0.98, 4.52), (0.5, 4.62)], "vArmor", sx=1.12, sy=0.84, n=24)
    torso.lathe([(0.95, 3.5), (1.02, 3.62)], "vArmorD", sx=1.12, sy=0.84, n=24)
    torso.lathe([(0.9, 2.9), (0.97, 3.0), (0.99, 3.5), (0.95, 3.56)], "gold", sx=1.13, sy=0.82, n=24)  # ช่วงท้องสีทอง
    # คอเกราะตั้งสีขาว
    torso.lathe([(0.5, 4.5), (0.56, 4.78), (0.5, 4.84), (0.42, 4.8)], "vArmor", sy=0.9, n=18)
    head = base_head(F, L, "vSkin")
    anime_eyes(F, L, "ink", w=0.32, h=0.22, tilt=-0.22, dz=-0.06)  # ตาเรียว
    brows(head, L, "ink", angry=0.45, thick=0.08, dz=0.36)
    mouth(head, L, "smirk")
    # ผมดำ เปลวไฟชี้ขึ้น หน้าผากกว้าง (M hairline) ปลายแหลมด้านหลัง
    c = L["hc"]
    head.ball((0, 0.14, c[2] + 0.22), (1.24, 1.16, 1.08), "ink", seg=24, rings=14)
    # แนวไรผมรูปตัว M: ช่อกลางหน้าผากลงมาเป็นติ่ง
    head.curve([(0, -0.9, 6.5), (0, -1.14, 6.25), (0, -1.12, 5.92)], 0.24, 0.03, "ink", 6, 7, 0.45, (0, -1, 0))
    for s in S:  # ไรผมสองข้างถอยขึ้นเป็นหน้าผากกว้าง
        head.curve([(s * 0.3, -1.0, 6.3), (s * 0.7, -0.98, 6.42), (s * 1.02, -0.62, 6.3)], 0.16, 0.06, "ink", 6, 7, 0.5, (0, -1, 0))
    flames = [
        ((0, -0.15, 6.35), (0.0, -0.75, 7.0), 0.46),
        ((-0.42, -0.1, 6.35), (-0.62, -0.7, 7.0), 0.42),
        ((0.42, -0.1, 6.35), (0.62, -0.7, 7.0), 0.42),
        ((-0.82, 0.0, 6.2), (-1.2, -0.5, 6.92), 0.4),
        ((0.82, 0.0, 6.2), (1.2, -0.5, 6.92), 0.4),
        ((0, 0.35, 6.45), (0, 0.2, 7.0), 0.46),
        ((-0.45, 0.4, 6.35), (-0.62, 0.55, 7.0), 0.4),
        ((0.45, 0.4, 6.35), (0.62, 0.55, 7.0), 0.4),
        ((-0.85, 0.45, 6.15), (-1.25, 0.75, 6.8), 0.36),
        ((0.85, 0.45, 6.15), (1.25, 0.75, 6.8), 0.36),
    ]
    for b, t, r in flames:
        spike(head, b, t, r, "ink", "vHairL", flat=0.7)
    for s in S:  # ผมข้างและปลายแหลมด้านหลัง
        spike(head, (s * 1.0, -0.5, 6.2), (s * 1.32, -0.85, 5.6), 0.26, "ink", flat=0.5)
        spike(head, (s * 1.05, 0.35, 6.0), (s * 1.45, 0.9, 5.7), 0.3, "ink", flat=0.55)
        spike(head, (s * 0.6, 0.9, 6.0), (s * 0.9, 1.55, 5.75), 0.32, "ink", "vHairL", flat=0.55)
    spike(head, (0, 1.0, 5.9), (0, 1.7, 5.55), 0.34, "ink", flat=0.55)
    for side, s in (("R", -1), ("L", 1)):
        up, fo, hd, hp = arm(F, L, side, s, "gBelt", "gBelt", "vArmor", thick=1.12, hand="fist")
        # ไหล่เกราะใหญ่ทรงโค้ง
        sx = s * L["shx"]
        up.ball((sx + s * 0.12, 0, L["shoulder"] + 0.08), (0.66, 0.62, 0.42), "vArmor", (0, s * 0.35, 0), 16, 10)
        up.lathe([(0.62, -0.1), (0.66, 0.0), (0.5, 0.12)], "vArmorD", (sx + s * 0.12, 0, L["shoulder"] - 0.2), n=16, rot=(0, s * 0.35, 0))
        # ถุงมือขาว
        wx = s * (L["shx"] + 0.3)
        wz = L["shoulder"] - 0.82 - 0.72
        fo.tube([(wx, -0.03, wz + 0.42), (wx, -0.04, wz - 0.02)], [0.33, 0.32], "vArmor", 12)
        fo.lathe([(0.36, 0), (0.37, 0.1)], "vArmorD", (wx, -0.03, wz + 0.34), n=12)
    # เอฟเฟกต์
    bb = F.j("BigBangCharge", (s * 0 + 1.3, -0.3, 6.2), "HandR")
    bb.ball((1.45, -0.3, 6.3), 0.62, "purpD", seg=18, rings=12)
    bb.ball((1.45, -0.36, 6.3), 0.5, "purp", seg=18, rings=12)
    bb.ball((1.45, -0.7, 6.45), 0.2, "purpL", seg=10, rings=8)
    bb.lathe([(0.78, -0.03), (0.92, -0.03), (0.92, 0.03), (0.78, 0.03)], "purpL", (1.45, -0.3, 6.3), n=24, rot=(1.2, 0.3, 0))
    gal = F.j("GalickCharge", (1.1, -1.3, 3.6), "Torso")
    gal.ball((1.15, -1.35, 3.6), 0.5, "purpD", seg=16, rings=10)
    gal.ball((1.15, -1.4, 3.6), 0.4, "purp", seg=16, rings=10)
    ff = F.j("FinalFlashCharge", (0, -1.6, 3.8), "Torso")
    for s in S:
        ff.ball((s * 0.95, -1.4, 3.9), 0.55, "gSole", seg=16, rings=10)
        ff.ball((s * 0.95, -1.45, 3.9), 0.42, "flashC", seg=16, rings=10)
    ff.ball((0, -1.9, 3.8), 0.7, "gSole", seg=18, rings=12)
    ff.ball((0, -1.95, 3.8), 0.55, "flashC", seg=18, rings=12)
    return F, 6.9


# ---------------------------------------------------------------- ชุดนักล่าอสูร (ใช้ร่วมกัน CheckeredBlade / SleepyThunder)
def corps_legs(F, L, uni, zori):
    out = []
    for side, s in (("R", -1), ("L", 1)):
        x = s * L["legx"]
        th = F.j("Thigh" + side, (x, 0, L["hip"]), "Pelvis")
        th.tube([(x, 0, L["hip"] + 0.05), (x * 1.06, 0, L["knee"])], [0.46, 0.4], uni, 14)
        sn = F.j("Shin" + side, (x * 1.06, 0, L["knee"]), "Thigh" + side)
        sn.tube([(x * 1.06, 0, L["knee"] + 0.05), (x * 1.08, 0, 1.0)], [0.41, 0.38], uni, 14)
        # พันแข้งขาว มีเส้นพันเฉียง
        sn.lathe([(0.4, 0.34), (0.43, 0.62), (0.42, 1.02)], "wrapW", (x * 1.08, 0, 0), n=14)
        for k in range(3):
            z = 0.46 + k * 0.2
            sn.lathe([(0.435, -0.025), (0.44, 0.025)], "sShirtD", (x * 1.08, 0, z), n=14, rot=(0.25, 0, 0))
        # รองเท้าแตะ (โซริ) + สายคาด
        sn.ball((x * 1.08, -0.16, 0.16), (0.32, 0.58, 0.15), zori, seg=12, rings=8)
        sn.ball((x * 1.08, -0.1, 0.3), (0.26, 0.3, 0.12), "zSkin", seg=12, rings=8)
        sn.tube([(x * 1.08 - 0.24, -0.36, 0.2), (x * 1.08, -0.2, 0.44), (x * 1.08 + 0.24, -0.36, 0.2)], [0.05] * 3, "white", 6)
        out += [th, sn]
    return out


def corps_torso(F, L, uni, belt="white"):
    torso = F.j("Torso", (0, 0, L["waist"]), "Pelvis")
    torso.lathe([(0.84, 2.75), (0.9, 3.3), (0.98, 3.9), (1.04, 4.25), (0.84, 4.48), (0.38, 4.56)], uni, sx=1.08, sy=0.8, n=24)
    # ปกคอตั้งและสาบอกเสื้อกระดุมทอง
    torso.lathe([(0.44, 4.42), (0.5, 4.66), (0.44, 4.7)], uni, sy=0.9, n=16)
    for z in (4.2, 3.9, 3.6):
        torso.ball((0, -0.83, z), 0.07, "tBtn", seg=8, rings=6)
    torso.lathe([(0.9, 3.02), (0.95, 3.08), (0.95, 3.3), (0.9, 3.36)], belt, sx=1.08, sy=0.82, n=24)
    return torso


def checker_cells(j, L, a0, a1, rows, cols, r_of, colA, colB, sx=1.0, sy=1.0, thick=0.035):
    """ลายตารางหมากรุกบนผิวทรงกระบอก (มุมองศาแบบ lathe: 0 = ด้านหน้า)"""
    for i in range(rows):
        za, zb = rows_z(rows, i)
        for k in range(cols):
            aa = a0 + (a1 - a0) * k / cols
            ab = a0 + (a1 - a0) * (k + 1) / cols
            col = colA if (i + k) % 2 == 0 else colB
            prof = [(r_of(za) + thick, za), (r_of(zb) + thick, zb)]
            j.lathe(prof, col, sx=sx, sy=sy, n=2, a0=aa + 0.6, a1=ab - 0.6, thick=thick)


def rows_z(rows, i):
    z0, z1 = CHECK_Z
    return z0 + (z1 - z0) * i / len(rows) if isinstance(rows, list) else z0 + (z1 - z0) * i / rows, z0 + (z1 - z0) * (i + 1) / (len(rows) if isinstance(rows, list) else rows)


CHECK_Z = (2.05, 4.3)


def nichirin_saya(F, L, saya_col, cord, parent="Pelvis"):
    """ฝักดาบที่เอวซ้าย (+X) เฉียงลงไปด้านหลัง"""
    d = Vector((-0.95, 0.25, -0.2)).normalized()  # จากปากฝักไปปลายฝัก
    mouth_p = Vector((0.95, -0.62, 3.12))
    saya = F.j("Saya", tuple(mouth_p), parent)
    pts = [mouth_p + d * (k * 0.27) + Vector((0, 0, -0.012 * k * k)) for k in range(9)]
    saya.tube(pts, [0.17] * 7 + [0.15, 0.1], saya_col, 10, 0.6, (0, 0, 1))
    saya.lathe([(0.2, -0.04), (0.2, 0.04)], "ink", tuple(mouth_p), n=12)
    saya.curve([mouth_p + d * 0.5 + Vector((0, -0.12, 0)), mouth_p + d * 0.6 + Vector((0.05, -0.2, -0.5)), mouth_p + d * 0.4 + Vector((0.0, -0.15, -0.95))], 0.05, 0.03, cord, 6, 6)
    return saya, mouth_p, d


def hanafuda(head, L):
    c = L["hc"]
    for s in S:
        x = s * (L["hr"][0] + 0.02)
        at = (x + s * 0.08, -0.02, c[2] - 0.62)
        head.tube([(x, 0.0, c[2] - 0.3), (at[0], at[1], at[2] + 0.2)], [0.025, 0.025], "ink", 5)
        head.box(at, (0.05, 0.3, 0.4), "white", bevel=0.01)
        for i in range(3):  # ลายตารางแดงขาวบนต่างหู
            for k in range(2):
                if (i + k) % 2 == 0:
                    head.box((at[0] + s * 0.03, at[1] - 0.075 + k * 0.15, at[2] - 0.13 + i * 0.13), (0.012, 0.14, 0.12), "hanaR", bevel=0.003)


# ---------------------------------------------------------------- CheckeredBlade · 6.3 studs
def checkeredblade():
    F = Fig("CheckeredBlade")
    L = layout(1.0)
    pelvis = F.j("Pelvis", (0, 0, L["hip"]))
    pelvis.lathe([(0.86, 2.3), (0.92, 2.75), (0.82, 3.0)], "tUni", sx=1.05, sy=0.82, n=20)
    corps_legs(F, L, "tUni", "tHair")
    torso = corps_torso(F, L, "tUni")
    # ฮาโอริลายตารางหมากรุกเขียวสลับดำ ยาวถึงเข่า เปิดด้านหน้า
    haori = F.j("Haori", (0, 0, 4.3), "Torso")
    fold = lambda a, z: math.sin(a * 10) * 0.03 * max(0, 3.6 - z)
    prof = [(1.22, 2.0), (1.2, 2.6), (1.16, 3.3), (1.2, 4.0), (1.12, 4.38), (0.62, 4.56)]
    haori.lathe(prof, "black", sx=1.12, sy=0.9, n=36, a0=28, a1=332, thick=0.08, wave=fold)
    def r_of(z):
        for (r0, za), (r1, zb) in zip(prof, prof[1:]):
            if za <= z <= zb:
                return r0 + (r1 - r0) * (z - za) / (zb - za)
        return prof[-1][0]
    global CHECK_Z
    CHECK_Z = (2.02, 4.28)
    checker_cells(haori, L, 30, 330, 6, 14, r_of, "haoG", "black", sx=1.12, sy=0.9, thick=0.025)
    # ปกฮาโอริขาวด้านในเล็กน้อย และขอบชาย
    haori.lathe([(1.24, 2.0), (1.24, 2.1)], "haoG", sx=1.12, sy=0.9, n=36, a0=28, a1=332, thick=0.1)
    head = base_head(F, L, "tSkin")
    anime_eyes(F, L, "tEye", w=0.3, h=0.36)
    brows(head, L, "tHair", angry=0.1, thick=0.06)
    mouth(head, L, "smile")
    hanafuda(head, L)
    # ผมแดงเลือดหมู ทรงสั้นยุ่ง ชี้ขึ้น หน้าม้าแหวก
    c = L["hc"]
    head.ball((0, 0.12, c[2] + 0.2), (1.25, 1.17, 1.1), "tHair", seg=24, rings=14)
    tufts = [
        ((0, -0.1, 6.5), (-0.1, -0.2, 7.0), 0.36),
        ((-0.4, -0.05, 6.45), (-0.8, -0.25, 6.92), 0.34),
        ((0.4, -0.05, 6.45), (0.85, -0.3, 6.9), 0.34),
        ((-0.75, 0.2, 6.3), (-1.35, 0.1, 6.7), 0.32),
        ((0.75, 0.2, 6.3), (1.35, 0.05, 6.72), 0.32),
        ((-0.25, 0.45, 6.5), (-0.45, 0.8, 6.98), 0.34),
        ((0.3, 0.5, 6.5), (0.55, 0.9, 6.95), 0.34),
    ]
    for b, t, r in tufts:
        spike(head, b, t, r, "tHair", "tHairT", flat=0.65)
    for s in S:  # หน้าม้าแหวกกลาง เปิดหน้าผากให้เห็นแผลเป็นด้านซ้ายของตัวละคร (+X)
        head.curve([(s * 0.15, -0.85, 6.55), (s * 0.62, -1.1, 6.3), (s * 0.92, -1.02, 5.78)], 0.26, 0.03, "tHair", 8, 7, 0.45, (0, -1, 0), 0.06)
        spike(head, (s * 1.02, -0.5, 6.15), (s * 1.32, -0.78, 5.45), 0.24, "tHair", "tHairT", flat=0.5)
    for i in range(7):  # ผมด้านหลังฟู ปลายแดง
        a = math.radians(-60 + i * 20)
        x, y = math.sin(a) * 1.0, 0.15 + math.cos(a) * 1.0
        spike(head, (x * 0.8, y * 0.8 + 0.1, 6.2), (x * 1.35, y * 1.3 + 0.15, 5.35 - (i % 2) * 0.25), 0.3, "tHair", "tHairT", flat=0.55)
    # แผลเป็นไฟไหม้ที่หน้าผากซ้าย (+X ของตัวละคร)
    sx_, sz_ = 0.5, c[2] + 0.62
    sy_ = face_y(L, sx_, sz_, 0.03)
    head.ball((sx_, sy_, sz_), (0.27, 0.05, 0.22), "sScar", (0, 0.2, 0.3), 12, 8)
    head.ball((sx_ + 0.12, sy_ - 0.005, sz_ + 0.2), (0.1, 0.04, 0.12), "sScar", seg=8, rings=6)
    saya, mouth_p, d = nichirin_saya(F, L, "ink", "hanaR")
    for side, s in (("R", -1), ("L", 1)):
        # แขนเสื้อฮาโอริกว้าง
        up, fo, hd, hp = arm(F, L, side, s, "tUni", "tUni", "tSkin", thick=1.0, hand="down")
    # แขนเสื้อฮาโอริ: ทรงกระบอกกว้างคลุมต้นแขน/ปลายแขน ลายตาราง
    for side, s in (("R", -1), ("L", 1)):
        sl = F.j("Sleeve" + side, (s * L["shx"], 0, L["shoulder"]), "Upper" + side)
        ex = s * (L["shx"] + 0.22)
        ez = L["shoulder"] - 0.82
        wx = s * (L["shx"] + 0.3)
        wz = ez - 0.72
        pts = [(s * L["shx"], 0, L["shoulder"] + 0.1), (ex, 0, ez + 0.1), (wx, -0.02, wz + 0.28)]
        sl.tube(pts, [0.5, 0.62, 0.7], "black", 14)
        for k in range(3):
            a, b = Vector(pts[k]), Vector(pts[min(k + 1, 2)])
            for m in range(6):
                ang = m * pi / 3 + (k % 2) * pi / 6
                rr = 0.52 + k * 0.09
                p = a.lerp(b, 0.5) + Vector((math.cos(ang) * rr * 0.9, math.sin(ang) * rr, 0))
                if (m + k) % 2 == 0:
                    sl.ball(p, 0.17, "haoG", seg=6, rings=4)
        # ปลายแขนเสื้อเปิด เห็นซับใน
        sl.lathe([(0.7, -0.03), (0.7, 0.03)], "haoG", (wx, -0.02, wz + 0.3), n=14)
    # ดาบในมือ (ใช้ตอนชัก) — ซ่อนในท่า idle
    sword = F.j("Sword", (-1.36, -0.06, 2.47), "HandR")
    katana(sword, Vector((-1.36, -0.12, 2.3)), Vector((0, -1, 0.12)).normalized(), 2.9, "ink", "silver", "black", "hanaR", "ink", 0.36, 1.0)
    # ด้ามดาบตอนเก็บในฝัก โผล่ที่เอวซ้าย มือขวาวางบนด้าม
    hilt = F.j("Hilt", tuple(mouth_p), "Pelvis")
    hd_dir = -d
    hilt.tube([mouth_p, mouth_p + hd_dir * 0.95], [0.13, 0.12], "black", 8)
    for k in range(4):
        hilt.ball(mouth_p + hd_dir * (0.15 + k * 0.22), 0.15, "hanaR", seg=8, rings=5)
    # เอฟเฟกต์
    wat = F.j("WaterRibbon", (0, -1.5, 3.0), "Torso")
    pts = [(-2.6, -1.6, 2.2), (-1.6, -2.2, 3.4), (-0.3, -2.4, 2.6), (1.0, -2.2, 3.6), (2.4, -1.6, 2.9)]
    wat.curve(pts, 0.26, 0.05, "waterD", 16, 8, 0.35, (0, -1, 0), 0.1)
    wat.curve([(p[0], p[1] - 0.06, p[2]) for p in pts], 0.16, 0.03, "water", 16, 8, 0.35, (0, -1, 0), 0.08)
    for p in ((-2.2, -1.9, 3.6), (0.4, -2.5, 3.7), (2.0, -1.9, 3.8), (-0.8, -2.3, 1.9)):
        wat.ball(p, 0.12, "white", seg=8, rings=6)
    ring = F.j("FireRing", (0, 0, 0.05), "Pelvis")
    ring.lathe([(1.9, 0), (2.3, 0), (2.3, 0.08), (1.9, 0.08)], "fireD", n=32)
    ring.lathe([(1.98, 0.08), (2.22, 0.08), (2.22, 0.12), (1.98, 0.12)], "gSole", n=32)
    for i in range(10):
        a = i * pi / 5
        x, y = math.sin(a) * 2.1, math.cos(a) * 2.1
        ring.curve([(x, y, 0.05), (x * 1.05, y * 1.05, 0.45), (x * 0.95 + 0.1, y * 0.95, 0.85 + (i % 3) * 0.15)], 0.2, 0.02, "fire1" if i % 2 else "gSole", 6, 6, 0.4, (x, y, 0))
    return F, 6.3


# ---------------------------------------------------------------- SleepyThunder · 6.3 studs
def sleepythunder():
    F = Fig("SleepyThunder")
    L = layout(1.0)
    pelvis = F.j("Pelvis", (0, 0, L["hip"]))
    pelvis.lathe([(0.86, 2.3), (0.92, 2.75), (0.82, 3.0)], "zUni", sx=1.05, sy=0.82, n=20)
    corps_legs(F, L, "zUni", "zUni")
    torso = corps_torso(F, L, "zUni", belt="white")
    # ฮาโอริเหลือง ลายสามเหลี่ยมขาวไล่จากชายขึ้นมาครึ่งตัว
    haori = F.j("Haori", (0, 0, 4.3), "Torso")
    fold = lambda a, z: math.sin(a * 10) * 0.03 * max(0, 3.6 - z)
    haori.lathe([(1.22, 2.0), (1.2, 2.6), (1.16, 3.3), (1.2, 4.0), (1.12, 4.38), (0.62, 4.56)], "zHair", sx=1.12, sy=0.9, n=36, a0=28, a1=332, thick=0.08, wave=fold)
    # สามเหลี่ยมลายเกล็ด: แถวล่างใหญ่ แถวบนเล็กลง วางแนบผิวโค้งของฮาโอริ (หันออกด้านนอก)
    zprof = [(1.22, 2.0), (1.2, 2.6), (1.16, 3.3), (1.2, 4.0)]

    def zr(z):
        for (r0, za), (r1, zb) in zip(zprof, zprof[1:]):
            if za <= z <= zb:
                return r0 + (r1 - r0) * (z - za) / (zb - za)
        return 1.2
    for row, (zb, hgt, hw) in enumerate(((2.0, 0.66, 0.25), (2.5, 0.52, 0.21), (2.92, 0.38, 0.16))):
        cnt = 12
        for k in range(cnt):
            a = 32 + (296 / (cnt - 1)) * k + (row % 2) * (296 / (cnt - 1)) * 0.5
            if a > 330:
                continue
            ar = math.radians(a)
            rr = zr(zb + hgt * 0.4) + 0.1
            px_, py_ = math.sin(ar) * rr * 1.12, -math.cos(ar) * rr * 0.9
            haori.plate([(-hw, 0), (hw, 0), (0, hgt)], 0.035, "white", (px_, py_, zb), (0, 0, ar), bevel=0.006)
    head = base_head(F, L, "zSkin")
    anime_eyes(F, L, "zEye", w=0.31, h=0.37)
    brows(head, L, "zHairT", angry=-0.25, thick=0.09, dz=0.44)  # คิ้วหนา ตกปลายแบบกังวล
    mouth(head, L, "frown")
    # ผมทอง ปลายส้ม ทรงทุยสั้น หน้าม้าแตกกลาง
    c = L["hc"]
    head.ball((0, 0.1, c[2] + 0.18), (1.27, 1.18, 1.12), "zHair", seg=24, rings=14)
    # ทุยด้านข้างและด้านหลังบานออก
    for i in range(12):
        a = math.radians(-150 + i * 27.3)
        x, y = math.sin(a), math.cos(a)
        if y < -0.55:
            continue
        head.curve([(x * 0.9, 0.1 + y * 0.85, 6.35), (x * 1.35, 0.1 + y * 1.3, 5.95), (x * 1.55, 0.1 + y * 1.5, 5.35 - (i % 2) * 0.2)], 0.36, 0.06, "zHair", 8, 7, 0.5, (x, y, 0.1), 0.12)
        head.curve([(x * 1.45, 0.1 + y * 1.4, 5.6), (x * 1.55, 0.1 + y * 1.5, 5.35 - (i % 2) * 0.2), (x * 1.62, 0.1 + y * 1.56, 5.15 - (i % 2) * 0.2)], 0.14, 0.02, "zHairT", 4, 7, 0.5, (x, y, 0.1))
    for s in S:  # หน้าม้าแตกกลาง
        head.curve([(s * 0.08, -0.8, 6.62), (s * 0.45, -1.12, 6.35), (s * 0.7, -1.12, 5.85)], 0.28, 0.04, "zHair", 8, 7, 0.4, (0, -1, 0), 0.05)
        head.curve([(s * 0.62, -1.12, 5.98), (s * 0.7, -1.12, 5.85), (s * 0.76, -1.1, 5.72)], 0.1, 0.02, "zHairT", 4, 7, 0.4, (0, -1, 0))
        head.curve([(s * 0.7, -0.85, 6.5), (s * 1.05, -1.0, 6.05), (s * 1.18, -0.8, 5.45)], 0.26, 0.04, "zHair", 8, 7, 0.45, (s, -0.6, 0), 0.05)
    # กระบังผมด้านบนทุยเล็ก
    for s in S:
        spike(head, (s * 0.35, 0.1, 6.6), (s * 0.75, -0.1, 6.95), 0.28, "zHair", "zHairT", flat=0.6)
    spike(head, (0, 0.3, 6.65), (0, 0.45, 6.98), 0.3, "zHair", "zHairT", flat=0.6)
    saya, mouth_p, d = nichirin_saya(F, L, "ink", "white")
    for side, s in (("R", -1), ("L", 1)):
        up, fo, hd, hp = arm(F, L, side, s, "zUni", "zUni", "zSkin", thick=1.0, hand="fist")
    for side, s in (("R", -1), ("L", 1)):
        sl = F.j("Sleeve" + side, (s * L["shx"], 0, L["shoulder"]), "Upper" + side)
        ex = s * (L["shx"] + 0.22)
        ez = L["shoulder"] - 0.82
        wx = s * (L["shx"] + 0.3)
        wz = ez - 0.72
        pts = [(s * L["shx"], 0, L["shoulder"] + 0.1), (ex, 0, ez + 0.1), (wx, -0.02, wz + 0.28)]
        sl.tube(pts, [0.5, 0.62, 0.7], "zHair", 14)
        base = Vector(pts[2]).lerp(Vector(pts[1]), 0.12)
        for m in range(7):  # ลายสามเหลี่ยมขาวชายแขนเสื้อ แนบผิวแขนเสื้อ
            ang = m * 2 * pi / 7
            nx, ny = math.cos(ang), math.sin(ang)
            p = base + Vector((nx * 0.72, ny * 0.72, 0.02))
            sl.plate([(-0.13, 0), (0.13, 0), (0, 0.3)], 0.035, "white", tuple(p), (0, 0, math.atan2(nx, -ny)), bevel=0.006)
    sword = F.j("Sword", (-1.36, -0.06, 2.47), "HandR")
    katana(sword, Vector((-1.36, -0.12, 2.3)), Vector((0, -1, 0.12)).normalized(), 2.9, "gSole", "bolt", "white", "bolt", "silver", 0.34, 1.0)
    # ลายสายฟ้าบนใบดาบ
    hilt = F.j("Hilt", tuple(mouth_p), "Pelvis")
    hd_dir = -d
    hilt.tube([mouth_p, mouth_p + hd_dir * 0.95], [0.13, 0.12], "white", 8)
    for k in range(4):
        hilt.ball(mouth_p + hd_dir * (0.15 + k * 0.22), 0.15, "bolt", seg=8, rings=5)
    # สายฟ้าเอฟเฟกต์
    lt = F.j("Lightning", (0, 0, 3), "Pelvis")
    lightning(lt, [(-2.2, -0.9, 6.6), (-1.6, -1.0, 5.2), (-2.4, -1.0, 4.2), (-1.7, -1.0, 2.6)], 0.13, "bolt", "zHairT", 0)
    lightning(lt, [(2.3, -0.6, 6.4), (1.7, -0.8, 5.0), (2.5, -0.8, 4.0), (1.8, -0.9, 2.4)], 0.13, "bolt", "zHairT", 1)
    lightning(lt, [(-1.2, 1.2, 7.0), (-0.8, 1.3, 5.8), (-1.4, 1.3, 4.8)], 0.12, "bolt", "zHairT", 0)
    # เส้นพุ่ง (dash trail) ด้านหลัง
    dash = F.j("DashTrail", (0, 1.5, 3), "Pelvis")
    for k, z in enumerate((2.2, 3.2, 4.2)):
        dash.curve([(-0.6 + k * 0.6, 1.2, z), (-0.6 + k * 0.6, 3.0, z + 0.1), (-0.6 + k * 0.6, 4.8, z)], 0.12, 0.02, "bolt" if k % 2 else "zHairT", 6, 6, 0.5)
    return F, 6.3


# ---------------------------------------------------------------- CrimsonCaptain · 7.0 studs · แขนซ้ายขาด (แขนเสื้อเปล่า)
def crimsoncaptain():
    F = Fig("CrimsonCaptain")
    L = layout(1.12)
    pelvis = F.j("Pelvis", (0, 0, L["hip"]))
    pelvis.lathe([(0.95, 2.2), (1.0, 2.75), (0.9, 3.0)], "sPants", sx=1.08, sy=0.84, n=20)
    for side, s in (("R", -1), ("L", 1)):
        x = s * L["legx"]
        th = F.j("Thigh" + side, (x, 0, L["hip"]), "Pelvis")
        th.tube([(x, 0, L["hip"] + 0.05), (x * 1.06, 0, L["knee"] - 0.15)], [0.56, 0.54], "sPants", 16)  # กางเกงสามส่วน
        for k in range(3):  # ลายทาง
            th.tube([(x * 1.0 + math.sin(k * 2.1) * 0.0, 0, L["hip"] - 0.1 - k * 0.0)], [0.01], "sPants", 4) if False else None
        sn = F.j("Shin" + side, (x * 1.06, 0, L["knee"]), "Thigh" + side)
        sn.tube([(x * 1.06, 0, L["knee"] + 0.05), (x * 1.08, 0, L["ankle"] - 0.05)], [0.36, 0.31], "sSkin", 12)
        # รองเท้าแตะ
        sn.ball((x * 1.08, -0.16, 0.16), (0.33, 0.6, 0.15), "sStripe", seg=12, rings=8)
        sn.tube([(x * 1.08 - 0.25, -0.38, 0.2), (x * 1.08, -0.2, 0.44), (x * 1.08 + 0.25, -0.38, 0.2)], [0.05] * 3, "ink", 6)
    # ลายทางบนกางเกง: แถบตั้ง
    for side, s in (("R", -1), ("L", 1)):
        th = F.get("Thigh" + side)
        x = s * L["legx"]
        for k in range(4):
            a = k * pi / 2 + 0.4
            ox, oy = math.sin(a) * 0.55, -math.cos(a) * 0.55
            th.tube([(x * 1.02 + ox, oy, L["hip"]), (x * 1.05 + ox, oy, L["knee"] - 0.15)], [0.06, 0.06], "sStripe", 5, 0.5, (ox, oy, 0))
    torso = F.j("Torso", (0, 0, L["waist"]), "Pelvis")
    torso.lathe([(0.92, 2.75), (0.98, 3.3), (1.1, 3.9), (1.16, 4.25), (0.92, 4.48), (0.42, 4.56)], "sShirt", sx=1.14, sy=0.8, n=24)
    # อกเปิดเป็นตัววี เห็นผิว
    torso.plate([(-0.42, 4.5), (0.42, 4.5), (0.0, 3.62)], 0.1, "sSkin", (0, -0.9, 0), bevel=0.02)
    for s in S:
        torso.plate([(s * 0.0, 4.52), (s * 0.58, 4.42), (s * 0.12, 3.55), (s * -0.04, 3.66)], 0.08, "sShirtD", (0, -0.95, 0), bevel=0.015)
    # ผ้าคาดเอวแดง
    torso.lathe([(1.0, 2.86), (1.06, 2.94), (1.06, 3.22), (1.0, 3.3)], "sHair", sx=1.14, sy=0.82, n=24)
    torso.curve([(0.7, -0.8, 3.1), (0.85, -0.9, 2.6), (0.75, -0.85, 2.05)], 0.14, 0.08, "sHair", 6, 8, 0.4)
    # ผ้าคลุมดำคลุมไหล่ ยาวถึงเอวด้านหลัง
    cape = F.j("Cape", (0, 0.3, 4.45), "Torso")
    fold = lambda a, z: math.sin(a * 8) * 0.05 * max(0, 4.2 - z)
    cape.lathe([(1.5, 2.75), (1.46, 3.4), (1.4, 4.0), (1.3, 4.42), (0.7, 4.62)], "ink", sx=1.12, sy=0.95, n=32, a0=100, a1=260, thick=0.08, wave=fold)
    for s in S:  # ผ้าคลุมพาดไหล่มาด้านหน้าเล็กน้อย
        cape.curve([(s * 0.55, 0.2, 4.58), (s * 1.25, -0.35, 4.42), (s * 1.42, -0.75, 3.9)], 0.3, 0.18, "ink", 8, 8, 0.35, (0, 0, 1))
    head = base_head(F, L, "sSkin")
    anime_eyes(F, L, "ink", w=0.28, h=0.3, tilt=-0.05)
    brows(head, L, "hiltR", angry=0.1, thick=0.06)
    mouth(head, L, "smirk")
    c = L["hc"]
    # หนวดเคราจาง รอบปากและคาง
    zc = c[2] - 0.66
    yc = ell((0, -0.18, c[2] - 0.62), (0.72, 0.78, 0.5), (0, zc))
    head.ball((0, yc + 0.1, zc - 0.2), (0.5, 0.3, 0.22), "stubble", seg=12, rings=8)
    for s in S:
        head.ball((s * 0.42, yc + 0.18, zc + 0.02), (0.2, 0.16, 0.1), "stubble", seg=10, rings=6)
    # แผลเป็นสามเส้นพาดตาซ้าย (ด้านขวาของภาพ = +X)
    for k in range(3):
        x0 = 0.36 + k * 0.16
        pts = []
        for t in range(5):
            u = t / 4
            x = x0 + 0.2 * u
            z = c[2] + 0.5 - 1.05 * u
            pts.append((x, face_y(L, x, z, 0.025), z))
        head.curve(pts, 0.035, 0.025, "sScar", 6, 5)
    # ผมแดง ยาวประปรายถึงคอ ยุ่ง แสกข้าง
    head.ball((0, 0.12, c[2] + 0.2), (1.25, 1.17, 1.1), "sHair", seg=24, rings=14)
    for i in range(11):
        a = math.radians(-160 + i * 32)
        x, y = math.sin(a), math.cos(a)
        if y < -0.5:
            continue
        low = 4.75 - (i % 3) * 0.2
        head.curve([(x * 0.9, 0.1 + y * 0.85, 6.35), (x * 1.3, 0.12 + y * 1.25, 5.8), (x * 1.35 + 0.1 * (i % 2), 0.15 + y * 1.35, low)], 0.34, 0.05, "sHair" if i % 2 else "hiltR", 9, 7, 0.5, (x, y, 0.1), 0.1)
    # แสกข้าง: หน้าม้าปัดไปด้านหนึ่ง
    head.curve([(-0.55, -0.7, 6.6), (-0.1, -1.12, 6.35), (0.55, -1.08, 6.0)], 0.3, 0.05, "sHair", 8, 7, 0.4, (0, -1, 0), 0.06)
    head.curve([(0.2, -0.75, 6.62), (0.75, -1.05, 6.35), (1.05, -0.85, 5.75)], 0.28, 0.04, "sHair", 8, 7, 0.45, (0, -1, 0), 0.06)
    head.curve([(-0.75, -0.7, 6.5), (-1.12, -0.9, 6.0), (-1.15, -0.7, 5.3)], 0.26, 0.04, "sHair", 8, 7, 0.45, (-1, -0.5, 0), 0.05)
    for s, xx in ((-1, -0.3), (1, 0.35)):
        spike(head, (xx, 0.1, 6.6), (xx + s * 0.3, -0.1, 7.0), 0.3, "sHair", flat=0.6)
    # แขนขวา (-X) ครบ แขนเสื้อขาวพับ
    side, s = "R", -1
    up, fo, hd, hp = arm(F, L, side, s, "sShirt", "sSkin", "sSkin", thick=1.1, hand="down")
    ex = s * (L["shx"] + 0.22)
    up.tube([(s * L["shx"], 0, L["shoulder"] + 0.05), (ex * 0.98, 0, L["shoulder"] - 0.55)], [0.46, 0.46], "sShirt", 12)
    up.lathe([(0.49, -0.06), (0.5, 0.06)], "sShirtD", (ex * 0.98, 0, L["shoulder"] - 0.55), n=12, rot=(0, s * 0.25, 0))
    # แขนซ้าย (+X): ต้นแขนสั้นในแขนเสื้อ แล้วแขนเสื้อเปล่าห้อยลง
    sx = L["shx"]
    ul = F.j("UpperL", (sx, 0, L["shoulder"]), "Torso")
    ul.ball((sx, 0, L["shoulder"]), 0.4, "sShirt", seg=12, rings=8)
    ul.tube([(sx, 0, L["shoulder"] + 0.02), (sx + 0.2, 0, L["shoulder"] - 0.45)], [0.46, 0.44], "sShirt", 12)
    empty = F.j("EmptySleeveL", (sx + 0.2, 0, L["shoulder"] - 0.45), "UpperL")
    empty.curve([(sx + 0.2, 0, L["shoulder"] - 0.4), (sx + 0.32, -0.02, L["shoulder"] - 1.0), (sx + 0.3, -0.05, L["shoulder"] - 1.55)], 0.42, 0.3, "sShirt", 8, 12, 0.8, (0, 1, 0))
    empty.ball((sx + 0.3, -0.05, L["shoulder"] - 1.55), (0.3, 0.25, 0.08), "capeD", seg=12, rings=6)  # ปากแขนเสื้อเปล่าด้านในมืด
    # ดาบกริฟฟอนที่เอวซ้าย (+X) ด้ามพันแดง โกร่งโค้ง
    d = Vector((-0.95, 0.2, -0.22)).normalized()
    mp = Vector((1.0, -0.6, 3.05))
    saya = F.j("Saya", tuple(mp), "Pelvis")
    pts = [mp + d * (k * 0.36) + Vector((0, 0, -0.012 * k * k)) for k in range(10)]
    saya.tube(pts, [0.17] * 8 + [0.15, 0.08], "ink", 10, 0.6)
    sword = F.j("SwordHilt", tuple(mp), "Pelvis")
    hd_dir = -d
    grip = mp + hd_dir * 0.55
    sword.tube([mp + hd_dir * 0.02, mp + hd_dir * 1.15], [0.13, 0.12], "hiltR", 8)
    for k in range(5):
        sword.ball(mp + hd_dir * (0.12 + k * 0.22), 0.15, "ink" if k % 2 else "hiltR", seg=8, rings=5)
    sword.ball(mp + hd_dir * 1.2, 0.16, "gold", seg=8, rings=6)
    # โกร่งโค้งแบบกระบี่
    g0 = mp + hd_dir * 0.0
    sword.curve([g0 + Vector((0.0, -0.3, 0.1)), g0 + hd_dir * 0.35 + Vector((0, -0.42, 0)), g0 + hd_dir * 0.75 + Vector((0, -0.2, -0.05))], 0.07, 0.04, "gold", 8, 6)
    sword.curve([g0 + Vector((0.0, 0.3, -0.1)), g0 - hd_dir * 0.3 + Vector((0, 0.4, 0)), g0 - hd_dir * 0.6 + Vector((0, 0.2, 0.05))], 0.07, 0.04, "gold", 8, 6)
    sword.lathe([(0.3, -0.04), (0.3, 0.04)], "gold", tuple(g0), n=14)
    # ใบดาบตอนชัก: อยู่ในมือขวา ปลายชี้ลงในท่าพัก (ซ่อนในท่า idle)
    drawn = F.j("DrawnBlade", (-1.42, -0.06, 2.5), "HandR")
    g = Vector((-1.42, -0.1, 2.3))
    katana(drawn, g, Vector((0.05, -1, 0.1)).normalized(), 3.3, "silver", "white", "hiltR", "ink", "gold", 0.3, 1.05)
    # เอฟเฟกต์แรงกดดัน / ฟัน
    hk = F.j("HakiLightning", (0, 0, 3.5), "Pelvis")
    for i, (a0, zz) in enumerate(((200, 6.2), (250, 5.4), (290, 6.6), (160, 4.6), (340, 4.8))):
        a = math.radians(a0)
        x, y = math.sin(a) * 2.0, math.cos(a) * 1.6
        lightning(hk, [(x * 0.6, y * 0.6 + 0.8, zz), (x, y + 0.9, zz - 0.7), (x * 0.8, y * 0.8 + 0.9, zz - 1.5), (x * 1.2, y * 1.2 + 0.9, zz - 2.2)], 0.1, "pressure", "ink", i)
    hk.lathe([(2.2, -0.03), (2.5, -0.03), (2.5, 0.03), (2.2, 0.03)], "pressure", (0, 0, 0.06), n=32)
    sl = F.j("SlashArcs", (0, -2.0, 3.5), "Torso")
    for k, (dz, rot) in enumerate(((0.6, 0.5), (-0.6, -0.5))):
        sl.moon(2.2, 0.12, "slashE", (0, -2.2, 3.6 + dz), (pi / 2, rot, 0), arc=150, fat=0.3)
        sl.moon(2.05, 0.1, "sShirt", (0, -2.26, 3.6 + dz), (pi / 2, rot, 0), arc=140, fat=0.22)
    kam = F.j("KamusariArc", (0, -2.0, 4.0), "Torso")
    kam.moon(3.4, 0.14, "slashE", (0, -2.4, 4.2), (pi / 2, -0.8, 0), arc=170, fat=0.22)
    kam.moon(3.2, 0.12, "sShirt", (0, -2.46, 4.2), (pi / 2, -0.8, 0), arc=160, fat=0.16)
    return F, 7.0


HEROES = {"OrangeFighter": orangefighter, "RoyalPrince": royalprince, "CheckeredBlade": checkeredblade, "SleepyThunder": sleepythunder, "CrimsonCaptain": crimsoncaptain}
HEIGHT = {"OrangeFighter": 7.0, "RoyalPrince": 6.9, "CheckeredBlade": 6.3, "SleepyThunder": 6.3, "CrimsonCaptain": 7.0}
FX = {
    "OrangeFighter": ["Aura_Kaioken", "GatheredWishesOrb", "WarpRing"],
    "RoyalPrince": ["BigBangCharge", "GalickCharge", "FinalFlashCharge"],
    "CheckeredBlade": ["WaterRibbon", "FireRing", "Sword"],
    "SleepyThunder": ["Lightning", "DashTrail", "Sword"],
    "CrimsonCaptain": ["HakiLightning", "SlashArcs", "KamusariArc", "DrawnBlade"],
}
# ---------------------------------------------------------------- ท่าทางตามหัวข้อ Motion design ของสเปก
# มุมเป็นองศาในแกน Blender: ยกแขน/ขาไปหน้า = หมุน X ติดลบ · กางแขนขวา (-X) ออกข้าง = หมุน Y ติดลบ · กางแขนซ้าย (+X) = หมุน Y บวก
# งอเข่าไปหลัง = แข้งหมุน X บวก · ก้มตัวไปหน้า = ลำตัวหมุน X บวก · หันซ้าย/ขวา = หมุน Z


def arm_pose(side, sh=(0, 0, 0), el=(0, 0, 0), ha=(0, 0, 0)):
    return {"Upper" + side: sh, "Fore" + side: el, "Hand" + side: ha}


def merge(*ds):
    out = {}
    for d in ds:
        out.update(d)
    return out


def both(**kw):
    """ใส่ท่าเดียวกันให้สองข้าง โดยกลับเครื่องหมายมุม Y และ Z ของข้างซ้าย"""
    out = {}
    for part, ang in kw.items():
        nm = {"sh": "Upper", "el": "Fore", "ha": "Hand"}[part]
        out[nm + "R"] = tuple(ang)
        out[nm + "L"] = (ang[0], -ang[1], -ang[2])
    return out


def kneel_legs(front="R", depth=1.0):
    """คุกเข่าข้างเดียว: เข่าหลังแตะพื้น"""
    if front == "R":
        return {"ThighR": (-80 * depth, 0, 0), "ShinR": (80 * depth, 0, 0), "ThighL": (15, 0, 0), "ShinL": (110 * depth, 0, 0)}
    return {"ThighL": (-80 * depth, 0, 0), "ShinL": (80 * depth, 0, 0), "ThighR": (15, 0, 0), "ShinR": (110 * depth, 0, 0)}


POSES = {
    # OrangeFighter — Idle: ท่าต่อสู้ เท้าซ้ายหน้า หมัดซ้ายหน้าอก หมัดขวาที่เอว ลำตัวเฉียง 30°
    "OrangeFighter": {
        "idle": (merge({"ROOT": ((0, 0, 0), (0, 0, -30)), "Torso": (6, 0, 0),
                        "ThighL": (-22, 0, 0), "ShinL": (16, 0, 0), "ThighR": (14, 0, 0), "ShinR": (12, 0, 0)},
                       arm_pose("L", (-55, 25, 0), (-75, 0, 0)), arm_pose("R", (15, -20, 0), (-95, 0, 0))), []),
        # Q Crimson Surge: เงยหน้า ตะโกน กางแขนออกข้าง ศอกงอ 90° เกร็ง มีออร่าแดง
        "Q": (merge({"Torso": (-8, 0, 0), "Head": (-18, 0, 0), "ThighR": (0, -8, 0), "ThighL": (0, 8, 0)},
                    both(sh=(-10, -50, 0), el=(-30, -55, 0))), ["Aura_Kaioken"]),
        # E Blink Step: ยกมือขวาแตะนิ้วที่หน้าผาก ก้มหน้าเล็กน้อย + วงแหวนวาร์ป
        "E": (merge({"Head": (10, 0, 0)}, arm_pose("R", (-70, -35, 0), (-135, 0, 0)), arm_pose("L", (5, -8, 0))), ["WarpRing"]),
        # R Wishes Orb: สองมือประคองเหนือหัว ศอกงอออกข้าง
        "R": (merge({"Head": (-22, 0, 0)}, both(sh=(-160, -25, 0), el=(-30, 0, 0))), ["GatheredWishesOrb"]),
    },
    # RoyalPrince — Idle: กอดอก คางเชิด หันหน้าเฉียง 20°
    "RoyalPrince": {
        "idle": (merge({"ROOT": ((0, 0, 0), (0, 0, 20)), "Head": (-10, 0, 0)},
                       both(sh=(-30, 10, 0), el=(-100, 0, 70))), []),
        # Q VioletCross Gun: ย่อเข่า หงายมือทั้งสองไปข้างหน้าด้านขวาของลำตัว ข้อมือชิด แล้วผลักไปหน้า
        "Q": (merge({"ROOT": ((0, 0, -0.25), (0, 0, 0)), "Torso": (8, 0, -30), "ThighR": (-35, 0, 0), "ShinR": (40, 0, 0), "ThighL": (-35, 0, 0), "ShinL": (40, 0, 0)},
                    arm_pose("R", (-80, -10, 0), (-15, 0, 0)), arm_pose("L", (-70, 35, 0), (-25, 0, 0))), ["GalickCharge"]),
        # E Planted Energy Mine: สะบัดแขนขวาลงไปข้างหน้า ปล่อยลูกพลัง
        "E": (merge({"Torso": (5, 0, -20), "ThighR": (-15, 0, 0), "ShinR": (15, 0, 0)},
                    arm_pose("R", (-95, -15, 0), (-5, 0, 0)), arm_pose("L", (10, -15, 0), (-20, 0, 0))), ["BigBangCharge"]),
        # R Golden Wide Beam: มือทั้งสองประกบกันด้านหน้าอก แล้วผลักไปหน้า
        "R": (merge({"Torso": (10, 0, 0), "Head": (5, 0, 0), "ThighR": (-25, 0, 0), "ShinR": (25, 0, 0), "ThighL": (-25, 0, 0), "ShinL": (25, 0, 0)},
                    both(sh=(-85, 0, 0), el=(-12, 0, 22))), ["FinalFlashCharge"]),
    },
    # CheckeredBlade
    "CheckeredBlade": {
        # Idle: เข่างอเล็กน้อย มือขวาวางบนด้ามดาบที่เอวซ้าย มือซ้ายกำหลวม
        "idle": (merge({"ThighR": (-8, 0, 0), "ShinR": (10, 0, 0), "ThighL": (-8, 0, 0), "ShinL": (10, 0, 0)},
                       arm_pose("R", (-20, 0, 0), (-45, 0, 62)), arm_pose("L", (0, 6, 0), (-10, 0, 0))), []),
        # Q Rippling Water Slash: ค้างท่าจบ ดาบอยู่ซ้ายลำตัว แขนซ้ายกางออกช่วยทรงตัว
        "Q": (merge({"Torso": (5, 0, 40), "ThighR": (-30, 0, 0), "ShinR": (25, 0, 0), "ThighL": (15, 0, 0), "ShinL": (10, 0, 0)},
                    arm_pose("R", (-80, -10, 0), (-10, 0, 50)), arm_pose("L", (0, 60, 0), (-15, 0, 0))), ["Sword", "WaterRibbon"]),

        # E Sunfire Dance: หมุนตัว ดาบถือสองมือหน้าอก ปลายดาบชี้ขึ้น 45° ขาซ้ายยกเล็กน้อย
        "E": (merge({"ROOT": ((0, 0, 0), (0, 0, 35)), "ThighL": (-35, 0, 0), "ShinL": (70, 0, 0)},
                    arm_pose("R", (-60, -10, 0), (-55, 0, 30)), arm_pose("L", (-60, 10, 0), (-55, 0, -30))), ["Sword", "FireRing"]),
        # R: ลงพื้นคุกเข่าข้างเดียว ดาบชี้ไปข้างหน้าหาบอส
        "R": (merge({"ROOT": ((0, 0, -0.55), (0, 0, 0)), "Torso": (12, 0, 0), "Sword": (-85, 0, 0)}, kneel_legs("R"),
                    arm_pose("R", (-85, -5, 0), (-5, 0, 0)), arm_pose("L", (-60, 15, 0), (-25, 0, 0))), ["Sword"]),
    },
    # SleepyThunder
    "SleepyThunder": {
        # Idle: หลังค่อมนิด ไหล่ห่อ มือทั้งสองกำอยู่หน้าอกแบบกลัวๆ เข่าชิด
        "idle": (merge({"Torso": (10, 0, 0), "Head": (8, 0, 0), "ThighR": (0, 5, 0), "ThighL": (0, -5, 0)},
                       both(sh=(-35, 12, 0), el=(-110, 0, -30))), []),
        # Q Thunderclap: ย่อต่ำ คุกเข่าข้างเดียว มือขวาจับด้ามที่เอวซ้าย หลังงอ
        "Q": (merge({"ROOT": ((0, 0, -0.6), (0, 0, 0)), "Torso": (30, 0, 15), "Head": (-15, 0, 0)}, kneel_legs("L", 0.9),
                    arm_pose("R", (-20, -5, 0), (-70, 0, 45)), arm_pose("L", (-30, 10, 0), (-40, 0, 0))), ["Lightning"]),
        # E Sixfold: ท่าพุ่ง ตัวเอนไปหน้า ดาบชักออกไปข้างหลัง ภาพติดตาเป็นเส้น
        "E": (merge({"ROOT": ((0, 0, -0.3), (28, 0, -20)), "Head": (-25, 0, 0), "ThighR": (-40, 0, 0), "ShinR": (30, 0, 0), "ThighL": (30, 0, 0), "ShinL": (20, 0, 0)},
                    arm_pose("R", (55, -10, 0), (-10, 0, 0)), arm_pose("L", (-60, 20, 0), (-20, 0, 0))), ["Sword", "Lightning", "DashTrail"]),
        # R Thunder Wyrm Zigzag: พุ่งตัว ขายืด แขนขวาเหวี่ยงดาบไปข้างหลัง
        "R": (merge({"ROOT": ((0, 0, -0.15), (35, 0, 0)), "Head": (-30, 0, 0), "ThighR": (-55, 0, 0), "ShinR": (15, 0, 0), "ThighL": (35, 0, 0), "ShinL": (5, 0, 0)},
                    arm_pose("R", (65, -15, 0), (-5, 0, 0)), arm_pose("L", (-75, 25, 0), (-15, 0, 0))), ["Sword", "Lightning", "DashTrail"]),
    },
    # CrimsonCaptain
    "CrimsonCaptain": {
        # Idle: ยืนสบาย มือขวาห้อยใกล้ด้ามดาบ ตัวเอนไปหลัง 5°
        "idle": (merge({"ROOT": ((0, 0, 0), (-5, 0, 0))}, arm_pose("R", (-8, -6, 0), (-18, 0, 0)), {"UpperL": (0, 4, 0)}), []),
        # Q Conqueror's Pressure: ยืนตรง เงยหน้า กางอก ผ้าคลุมสะบัดไปหลัง
        "Q": (merge({"Head": (-20, 0, 0), "Torso": (-8, 0, 0), "Cape": (-25, 0, 0)},
                    arm_pose("R", (10, -35, 0), (-15, 0, 0)), {"UpperL": (5, 25, 0), "EmptySleeveL": (10, 30, 0)}), ["HakiLightning"]),
        # E TwinCrescent Flying Slash: ชักดาบฟันเฉียง
        "E": (merge({"Torso": (5, 0, 35), "ThighR": (-15, 0, 0), "ShinR": (12, 0, 0)},
                    arm_pose("R", (-60, -40, 0), (-25, 0, 0))), ["DrawnBlade", "SlashArcs"]),
        # R SkyDiagonal: ฟันลงแนวทแยง ลำตัวหมุน 60° ก้าวเท้าขวาไปหน้า
        "R": (merge({"ROOT": ((0, 0, -0.15), (0, 0, 0)), "Torso": (15, 0, 60), "Head": (0, 0, -30),
                     "ThighR": (-35, 0, 0), "ShinR": (25, 0, 0), "ThighL": (20, 0, 0), "ShinL": (15, 0, 0)},
                    arm_pose("R", (-40, -20, 0), (-10, 0, 0))), ["DrawnBlade", "KamusariArc"]),
    },
}
HIDE = {}

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    out, prev = a[0], a[1]
    os.makedirs(out, exist_ok=True)
    os.makedirs(prev, exist_ok=True)
    want = a[2:] or list(HEROES)
    figs = {}
    for h in want:
        F, top = HEROES[h]()
        lo, hi = bounds_body(F)
        k = HEIGHT[h] / (hi[2] - min(lo[2], 0))
        scale_fig(F, k)
        figs[h] = (F, k)
        print("SCALE", h, round(k, 4), "top", round(hi[2], 3))
    # build() เขียน stage_palette.png ลงโฟลเดอร์ปลายทาง ซึ่งชุดอื่นใช้ร่วมกัน จึงสร้างในโฟลเดอร์ชั่วคราวของชุด A แล้วค่อยย้าย .glb/.json
    import shutil, tempfile
    tmp = tempfile.mkdtemp(prefix="heroesA_")
    made = build({h: figs[h][0].joints for h in want}, tmp)
    for h in want:
        for ext in (".glb", ".json"):
            shutil.move(os.path.join(tmp, h + ext), os.path.join(out, h + ext))
    shutil.move(os.path.join(tmp, "stage_palette.png"), os.path.join(out, "heroes_batchA_palette.png"))
    shutil.rmtree(tmp)
    for h in want:
        F, k = figs[h]
        for pn, (pose, extra_show) in POSES[h].items():
            hide = [n for n in FX.get(h, []) if n not in extra_show] + [n for n in HIDE.get(h, {}).get(pn, [])]
            shot(made, h, os.path.join(prev, f"{h}_{pn}.png"), HEIGHT[h] * 1.05, hide, pose_matrices(F, pose, k))

