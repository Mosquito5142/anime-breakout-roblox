"""ฮีโร่ใหม่ชุดที่ 1 — ชุด D: WallBreaker, SpikyAngler, SilverAssassin, ShadowSovereign, GoldenDancer (+ ร่าง/ทหารเงาสำหรับคัตซีน)
ใช้ชุดเครื่องมือ sculpt.py เดิม (ไม่แก้ไฟล์กลาง) สไตล์ Zero-Neon cel-shaded หัวโตแบบจิบิ
blender -noaudio --background --python src/Blender/build_heroes_batchD.py -- <out folder> <picture folder> [figure ...]
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

for n, h in dict(
    # ผิว / ตา / ปาก
    white="FFFFFF", black="141418", pupil="120E14", mouth="7A2E36", mouthIn="3A1218", teeth="F6F1E6", blush="E89A8A",
    skinEren="E8BE98", skinGon="E3B184", skinGonD="B9855C", skinKillua="F2DCCB", skinJin="EEDBCB", skinCha="F3DECF",
    # WallBreaker
    erenHair="4A3326", erenHairD="33221A", erenEye="3E8C7A", erenEyeGlow="6FE0B8", scout="A68A5B", scoutD="7C6540",
    shirt="F1EEE6", pants="E8E3D6", leather="5A3B26", leatherD="3D2718", boot="4A3326", bootD="2E2018", metal="9AA0A8",
    key="C9A24A", keyD="8C6E2A", blood="9E1B1B",
    giant="8E2B24", titanD="5E1A17", titanHair="17130F", titanTeeth="EDE3CC", titanLip="6A1F1C",
    wall="D8B39A", wallD="B08A72", wallRib="EAD9C6", wallHair="6E5A48",
    # SpikyAngler
    gonHair="1E2620", gonHairD="121813", gonEye="A8702A", gonJacket="3E8E41", gonJacketD="2C6A30", gonRed="C8372D",
    gonYellow="F2C230", gonBoot="3E8E41", sole="E8C23A", rod="8A5A2E", rodD="5A3A1C", aura="FFB02E", auraCore="FFE9A8", auraEdge="E07A12",
    adultHair="171C18",
    # SilverAssassin
    kilHair="E6E8EE", kilHairD="B9BECB", kilEye="2F5FA8", kilShirt="3B2A5C", kilShirtD="2A1D44", kilShorts="BFC3C9",
    kilShoe="2F4F9A", kilShoeD="1F356B", silver="C9CED6", silverD="8B919B", claw="D9DDE3",
    bolt="BFE6FF", boltD="3F7FD6", boltCore="F4FBFF",
    # ShadowSovereign
    jinHair="141418", jinHairD="0B0B0E", jinEye="4A4A55", jinGlow="8E5CFF", coat="1A1A1F", coatD="101014", coatIn="26262E",
    dagSil="C4BEDC", dagPurple="7A5BC0", shadow="16121E", shadowD="0C0A12", shadowEye="4FC3FF", shadowSmoke="2A1B3D",
    igBlack="1B1A22", igRed="8E1E2A", igRedD="5A1019", igTrim="3A3644",
    # Cha
    chaHair="E8C86A", chaHairD="C2A14A", chaEye="D9A23A", armor="ECEAE4", armorD="C9C5BA", gold="D9A23A", goldL="FFE9A8",
    under="1E1E24", chaBoot="F0EEE8", swordSil="D6DAE0", grip="EFEDE6",
).items():
    color(n, h)

pi = math.pi
S = (-1, 1)
D = math.radians


# ---------------------------------------------------------------- ตัวช่วยทั่วไป
def fy_of(c, R, x, z):
    """ผิวหน้าด้านหน้า (-Y) ของหัวทรงรี"""
    return c[1] - R[1] * math.sqrt(max(0.04, 1 - ((x - c[0]) / R[0]) ** 2 - ((z - c[2]) / R[2]) ** 2))


def face_base(head, c, R, skin, skinD):
    head.ball(c, R, skin, seg=24, rings=16)
    head.ball((c[0], c[1] - R[1] * 0.97, c[2] - R[2] * 0.16), (R[0] * 0.09, R[1] * 0.16, R[2] * 0.12), skin, seg=8, rings=6)  # จมูก
    for s in S:
        head.ball((c[0] + s * R[0] * 0.99, c[1] + R[1] * 0.08, c[2] - R[2] * 0.1), (R[0] * 0.13, R[1] * 0.25, R[2] * 0.26), skin, seg=10, rings=8)  # หู


def anime_eyes(eyes, c, R, iris, dx=0.42, z=None, w=0.25, h=0.33, lash="black", glow=None, cat=False, style="normal"):
    """ตาอนิเมะ: ตาขาว ตาดำสี iris รูม่านตา ประกายขาว และขนตาด้านบน"""
    z = c[2] - R[2] * 0.02 if z is None else z
    for s in S:
        x = c[0] + s * dx * R[0] / 0.95 * 0.95
        x = c[0] + s * dx
        y = fy_of(c, R, x, z)
        tilt = (0, 0, s * (0.12 if cat else 0.04))
        eyes.ball((x, y + 0.02, z), (w * 1.1, 0.06, h * 1.08), "white", tilt, 14, 10)
        eyes.ball((x, y - 0.025, z - h * 0.02), (w * 0.86, 0.06, h * 0.92), glow or iris, tilt, 14, 10)
        eyes.ball((x, y - 0.055, z - h * 0.02), (w * (0.22 if cat else 0.42), 0.04, h * 0.62), "pupil", tilt, 10, 8)
        eyes.ball((x - s * w * 0.32, y - 0.08, z + h * 0.36), (w * 0.26, 0.03, h * 0.2), "white", tilt, 8, 6)
        eyes.ball((x + s * w * 0.3, y - 0.08, z - h * 0.3), (w * 0.12, 0.03, h * 0.1), "white", tilt, 6, 5)
        # ขนตาบน
        eyes.curve([(x - s * w * 1.2, fy_of(c, R, x - s * w * 1.2, z + h * 0.55) - 0.02, z + h * 0.5),
                    (x, y - 0.05, z + h * 1.08),
                    (x + s * w * 1.3, fy_of(c, R, x + s * w * 1.3, z + h * 0.75) - 0.03, z + h * 0.72)], 0.045, 0.03, lash, 6, 6)


def brows(head, c, R, col, dx=0.42, angry=True, z=None):
    z = c[2] + R[2] * 0.36 if z is None else z
    for s in S:
        x0, x1 = c[0] + s * (dx - 0.2), c[0] + s * (dx + 0.24)
        zi, zo = (z - 0.07, z + 0.06) if angry else (z + 0.02, z)
        head.curve([(x0, fy_of(c, R, x0, zi) - 0.03, zi), ((x0 + x1) / 2, fy_of(c, R, (x0 + x1) / 2, z + 0.04) - 0.04, z + 0.04),
                    (x1, fy_of(c, R, x1, zo) - 0.03, zo)], 0.04, 0.025, col, 5, 6)


def mouth(head, c, R, kind="serious", dz=-0.5):
    z = c[2] + R[2] * dz
    y = fy_of(c, R, c[0], z) - 0.02
    x = c[0]
    if kind == "serious":
        head.curve([(x - 0.16, y + 0.02, z + 0.01), (x, y - 0.01, z), (x + 0.16, y + 0.02, z + 0.01)], 0.028, 0.028, "mouth", 5, 6)
    elif kind == "smile":
        head.curve([(x - 0.26, y + 0.06, z + 0.1), (x, y - 0.02, z - 0.06), (x + 0.26, y + 0.06, z + 0.1)], 0.035, 0.03, "mouth", 6, 6)
    elif kind == "grin":  # ยิ้มกว้างเห็นฟัน
        head.ball((x, y + 0.02, z + 0.02), (0.34, 0.06, 0.17), "mouthIn", seg=14, rings=8)
        head.ball((x, y - 0.005, z + 0.1), (0.29, 0.05, 0.07), "teeth", seg=12, rings=6)
    elif kind == "smirk":
        head.curve([(x - 0.2, y + 0.03, z - 0.02), (x + 0.02, y - 0.01, z - 0.03), (x + 0.22, y + 0.05, z + 0.08)], 0.03, 0.025, "mouth", 5, 6)
    elif kind == "shout":
        head.ball((x, y + 0.03, z - 0.02), (0.26, 0.07, 0.25), "mouthIn", seg=14, rings=8)
        head.ball((x, y - 0.005, z + 0.14), (0.22, 0.05, 0.07), "teeth", seg=12, rings=6)


def cap(j, c, R, col, back=0.12, grow=0.1, drop=0.35):
    """หมวกผมคลุมหัวด้านหลังและด้านบน"""
    j.ball((c[0], c[1] + back, c[2] + drop * 0.5), (R[0] + grow, R[1] + grow, R[2] + grow * 0.6), col, seg=22, rings=14)


def bolt_pts(a, b, segs=6, amp=0.25, seed=1.0):
    """เส้นหยักแบบสายฟ้าคอมิกจาก a ไป b"""
    a, b = Vector(a), Vector(b)
    d = b - a
    side = d.cross(Vector((0, 1, 0)))
    side = side.normalized() if side.length > 1e-3 else Vector((1, 0, 0))
    out = []
    for i in range(segs + 1):
        t = i / segs
        k = 0 if i in (0, segs) else (1 if i % 2 else -1) * amp * (0.7 + 0.3 * math.sin(i * seed))
        out.append(a + d * t + side * k)
    return out


def lightning(j, a, b, w=0.07, segs=6, amp=0.25, col="bolt", edge="boltD", seed=1.0):
    p = bolt_pts(a, b, segs, amp, seed)
    j.tube(p, [w * 1.9] * len(p), edge, 6)
    j.tube(p, [w] * len(p), col, 6)


# ---------------------------------------------------------------- โครงร่างคน (จิบิ ~3 หัว)
class Rig:
    pass


def humanoid(H, bulk=1.0, leg=0.40, headw=1.0, shoulder=1.0, child=False):
    """คำนวณสัดส่วนจากความสูงรวม H (studs) — ขา = leg*H, หัวใหญ่แบบจิบิ"""
    r = Rig()
    r.H = H
    hip = leg * H
    head_h = H * (0.36 if child else 0.33)
    r.hip = hip
    r.top = H
    r.neck = H - head_h
    hc = r.neck + head_h * 0.46
    r.hc = (0, 0, hc)
    r.HR = (head_h * 0.52 * headw, head_h * 0.49 * headw, head_h * 0.50)
    r.shoulder_z = r.neck - H * 0.035
    r.sx = H * 0.125 * shoulder * bulk
    r.ua = H * 0.125   # ต้นแขน
    r.fa = H * 0.115   # ปลายแขน
    r.arm_r = H * 0.048 * bulk
    r.leg_x = H * 0.062 * bulk
    r.knee = hip * 0.5
    r.leg_r = H * 0.058 * bulk
    r.torso_w = H * 0.12 * bulk
    r.torso_d = H * 0.08 * bulk
    return r


def legs_pair(r, col, boot=None, boot_top=0.0, sole=None, shoe_col=None, knee_pad=None, name_parent="Torso", thigh_col=None):
    """ขาแยกซ้ายขวา (LegR/LegL) และหน้าแข้ง/รองเท้า (ShinR/ShinL) เพื่อให้คุกเข่า/ก้าวได้"""
    out = []
    for side, s in (("R", -1), ("L", 1)):
        x = s * r.leg_x
        th = Joint("Leg" + side, (x, 0, r.hip), name_parent)
        th.tube([(x, 0, r.hip + 0.1), (x, 0, r.knee)], [r.leg_r * 1.15, r.leg_r], thigh_col or col, 12)
        sh = Joint("Shin" + side, (x, 0, r.knee), "Leg" + side)
        if boot:
            top = boot_top if boot_top else r.knee * 0.95
            sh.tube([(x, 0, r.knee + 0.05), (x, 0, top)], [r.leg_r * 1.02, r.leg_r * 0.95], col, 12)
            sh.tube([(x, 0, top + 0.02), (x, 0, r.H * 0.035)], [r.leg_r * 1.12, r.leg_r * 1.02], boot, 12)
            sh.lathe([(r.leg_r * 1.2, top - 0.06), (r.leg_r * 1.22, top + 0.1)], boot, (x, 0, 0), n=14)
            sh.ball((x, -r.leg_r * 0.45, r.H * 0.04), (r.leg_r * 1.15, r.leg_r * 1.75, r.H * 0.04), boot, seg=14, rings=8)
            if sole:
                sh.ball((x, -r.leg_r * 0.45, r.H * 0.012), (r.leg_r * 1.2, r.leg_r * 1.8, r.H * 0.014), sole, seg=14, rings=6)
        else:
            sh.tube([(x, 0, r.knee + 0.05), (x, 0, r.H * 0.05)], [r.leg_r, r.leg_r * 0.85], col, 12)
            sc = shoe_col or col
            sh.ball((x, -r.leg_r * 0.5, r.H * 0.04), (r.leg_r * 1.1, r.leg_r * 1.8, r.H * 0.04), sc, seg=14, rings=8)
            if sole:
                sh.ball((x, -r.leg_r * 0.5, r.H * 0.012), (r.leg_r * 1.15, r.leg_r * 1.85, r.H * 0.014), sole, seg=14, rings=6)
        if knee_pad:
            sh.ball((x, -r.leg_r * 0.6, r.knee), (r.leg_r * 0.9, r.leg_r * 0.55, r.leg_r * 0.8), knee_pad, seg=10, rings=6)
        out += [th, sh]
    return out


def arm_chain(r, side, sleeve, sleeve_end=0.55, skin="skinEren", cuff=None, hand="fist", lower_sleeve=None, bulk=1.0, claw=False, glove=None):
    """แขนแยก Upper/Fore; hand = fist | open | scissors | pocket"""
    s = -1 if side == "R" else 1
    x = s * r.sx
    z0 = r.shoulder_z
    up = Joint("Upper" + side, (x, 0, z0), "Torso")
    ze = z0 - r.ua
    rr = r.arm_r * bulk
    up.ball((x, 0, z0), rr * 1.25, sleeve, seg=12, rings=8)
    up.tube([(x, 0, z0), (s * (r.sx + r.H * 0.012), 0, ze)], [rr * 1.15, rr * 1.02], sleeve, 12)
    fo = Joint("Fore" + side, (s * (r.sx + r.H * 0.012), 0, ze), "Upper" + side)
    xe = s * (r.sx + r.H * 0.02)
    zw = ze - r.fa
    low = lower_sleeve or sleeve
    if sleeve_end >= 1.0:
        fo.tube([(s * (r.sx + r.H * 0.012), 0, ze + 0.05), (xe, 0, zw)], [rr, rr * 0.9], low, 12)
        if cuff:
            fo.tube([(xe, 0, zw + r.H * 0.03), (xe, 0, zw - r.H * 0.005)], [rr * 1.02, rr * 1.0], cuff, 12)
    elif sleeve_end > 0:
        zm = ze - r.fa * sleeve_end
        fo.tube([(s * (r.sx + r.H * 0.012), 0, ze + 0.05), (s * (r.sx + r.H * 0.016), 0, zm)], [rr * 1.02, rr * 1.08], low, 12)
        fo.tube([(s * (r.sx + r.H * 0.016), 0, zm), (xe, 0, zw)], [rr * 0.85, rr * 0.75], skin, 12)
    else:
        fo.tube([(s * (r.sx + r.H * 0.012), 0, ze + 0.05), (xe, 0, zw)], [rr * 0.95, rr * 0.78], skin, 12)
    hc = glove or skin
    hw = rr * 1.05
    if hand == "fist":
        fo.ball((xe, -hw * 0.15, zw - hw * 0.9), (hw, hw * 1.05, hw * 1.05), hc, seg=12, rings=8)
        fo.ball((xe - s * hw * 0.75, -hw * 0.55, zw - hw * 0.8), (hw * 0.4, hw * 0.45, hw * 0.6), hc, seg=8, rings=6)  # นิ้วโป้ง
    elif hand == "pocket":
        fo.ball((xe, -hw * 0.1, zw - hw * 0.8), (hw * 0.9, hw * 0.8, hw * 1.0), hc, seg=12, rings=8)
    else:
        fo.ball((xe, -hw * 0.05, zw - hw * 0.8), (hw * 0.9, hw * 0.6, hw * 1.0), hc, seg=12, rings=8)
        fl = hw * (2.4 if claw else 1.5)
        for k in range(4):
            fx = xe + (k - 1.5) * hw * 0.42
            if hand == "scissors" and k >= 2:
                fo.curve([(fx, -hw * 0.1, zw - hw * 1.5), (fx, -hw * 0.2, zw - hw * 2.0)], hw * 0.2, hw * 0.2, hc, 3, 6)  # นิ้วนาง/ก้อยพับ
                continue
            fo.curve([(fx, -hw * 0.1, zw - hw * 1.5), (fx, -hw * 0.15, zw - hw * 1.5 - fl)], hw * 0.2, hw * (0.05 if claw else 0.16), "claw" if claw else hc, 4, 6)
        fo.curve([(xe - s * hw * 0.8, -hw * 0.2, zw - hw * 0.7), (xe - s * hw * 1.25, -hw * 0.35, zw - hw * 1.4)], hw * 0.24, hw * 0.16, hc, 4, 6)
    return up, fo, (xe, 0, zw)


def torso_base(r, col, parent=None):
    t = Joint("Torso", (0, 0, r.hip), parent)
    t.lathe([(r.torso_w * 0.92, r.hip - r.H * 0.05), (r.torso_w, r.hip + r.H * 0.06), (r.torso_w * 1.02, (r.hip + r.shoulder_z) / 2),
             (r.torso_w * 1.12, r.shoulder_z - r.H * 0.01), (r.torso_w * 0.8, r.shoulder_z + r.H * 0.03), (r.torso_w * 0.3, r.neck + r.H * 0.005)],
            col, sx=1.0, sy=r.torso_d / r.torso_w, n=24)
    return t


def neck(head, r, skin):
    head.tube([(0, 0, r.neck - r.H * 0.04), (0, 0, r.hc[2] - r.HR[2] * 0.6)], [r.H * 0.04, r.H * 0.04], skin, 10)


# ---------------------------------------------------------------- Wall Breaker (6.6 studs)
def wallbreaker():
    r = humanoid(6.6, leg=0.41)
    out = []
    legs = legs_pair(r, "pants", boot="boot", boot_top=r.knee * 1.05)
    out += legs
    t = torso_base(r, "scout")
    H = r.H
    # เสื้อเชิ้ตขาวโผล่ที่คอและชายเสื้อ
    t.lathe([(r.torso_w * 0.55, r.neck - H * 0.005), (r.torso_w * 0.42, r.neck + H * 0.03)], "shirt", sy=0.8, n=16)
    t.plate([(-0.22, r.neck + 0.02), (0.22, r.neck + 0.02), (0.1, r.shoulder_z - 0.25), (0, r.shoulder_z - 0.38), (-0.1, r.shoulder_z - 0.25)], 0.06, "shirt", (0, -r.torso_d * 0.98, 0))
    for s in S:  # ปกเสื้อแจ็กเก็ต
        t.plate([(s * 0.05, r.neck + 0.0), (s * 0.42, r.shoulder_z + 0.02), (s * 0.3, r.shoulder_z - 0.42), (s * 0.08, r.shoulder_z - 0.36)], 0.08, "scoutD", (0, -r.torso_d * 1.02, 0), bevel=0.02)
    # สายรัดหนังของอุปกรณ์立体機動: อก, เอว, สายไขว้
    zc = (r.hip + r.shoulder_z) / 2
    t.lathe([(r.torso_w * 1.08, r.hip + 0.02), (r.torso_w * 1.1, r.hip + 0.2)], "leather", sy=r.torso_d / r.torso_w * 1.04, n=24)
    t.box((0, -r.torso_d * 1.12, r.hip + 0.11), (0.26, 0.08, 0.2), "metal", bevel=0.02)
    for s in S:
        t.tube([(s * r.torso_w * 0.95, -0.05, r.shoulder_z + 0.0), (s * r.torso_w * 0.5, -r.torso_d * 1.0, zc + 0.1), (-s * r.torso_w * 0.6, -r.torso_d * 1.02, r.hip + 0.2)], [0.07] * 3, "leatherD", 6, 0.5, (0, -1, 0))
    t.lathe([(r.torso_w * 1.15, zc + 0.12), (r.torso_w * 1.16, zc + 0.26)], "leatherD", sy=r.torso_d / r.torso_w * 1.03, n=24)
    # กระเป๋าเสื้อแจ็กเก็ต
    for s in S:
        t.box((s * r.torso_w * 0.62, -r.torso_d * 0.95, zc - 0.15), (0.36, 0.06, 0.3), "scoutD", bevel=0.03)
    out.append(t)
    # สายรัดต้นขา
    for side, s in (("R", -1), ("L", 1)):
        lg = [j for j in legs if j.name == "Leg" + side][0]
        z = (r.hip + r.knee) / 2 + 0.1
        lg.lathe([(r.leg_r * 1.2, z - 0.06), (r.leg_r * 1.2, z + 0.06)], "leatherD", (s * r.leg_x, 0, 0), n=14)
    # สร้อยกุญแจห้องใต้ดิน
    key = Joint("Key", (0, -r.torso_d * 0.9, r.neck - 0.05), "Torso")
    for s in S:
        key.curve([(s * 0.3, -r.torso_d * 0.55, r.neck + 0.05), (s * 0.2, -r.torso_d * 1.02, r.shoulder_z - 0.3), (0, -r.torso_d * 1.12, r.shoulder_z - 0.62)], 0.025, 0.025, "keyD", 6, 5)
    kz = r.shoulder_z - 0.62
    ky = -r.torso_d * 1.16
    key.lathe([(0.1, -0.02), (0.12, 0.0), (0.1, 0.02)], "key", (0, ky, kz - 0.1), n=12, rot=(pi / 2, 0, 0))
    key.lathe([(0.0, -0.02), (0.075, -0.02), (0.075, 0.02), (0.0, 0.02)], "key", (0, ky, kz - 0.1), n=12, rot=(pi / 2, 0, 0))
    key.box((0, ky, kz - 0.42), (0.07, 0.04, 0.48), "key", bevel=0.01)
    key.box((0.07, ky, kz - 0.6), (0.1, 0.04, 0.06), "key", bevel=0.01)
    key.box((0.06, ky, kz - 0.48), (0.08, 0.04, 0.05), "key", bevel=0.01)
    out.append(key)
    # หัว
    head = Joint("Head", (0, 0, r.neck), "Torso")
    neck(head, r, "skinEren")
    c, R = r.hc, r.HR
    face_base(head, c, R, "skinEren", "skinEren")
    mouth(head, c, R, "serious")
    brows(head, c, R, "erenHairD", dx=R[0] * 0.44, angry=True)
    # ผมยาวประบ่า น้ำตาลเข้ม ปรกหน้า
    cap(head, c, R, "erenHair", back=0.1, grow=0.09, drop=0.3)
    for i in range(13):
        a = math.radians(-115 + i * 19.2)
        x, y = math.sin(a), math.cos(a)
        low = c[2] - R[2] * 1.25 - (i % 2) * 0.15 + (0.25 if y < -0.3 else 0)
        head.curve([(x * R[0] * 0.7, y * R[1] * 0.7 + 0.08, c[2] + R[2] * 0.8), (x * (R[0] + 0.2), y * (R[1] + 0.2) + 0.08, c[2] + R[2] * 0.1),
                    (x * (R[0] + 0.22), y * (R[1] + 0.22) + 0.1, low)], 0.24, 0.05, "erenHair" if i % 2 else "erenHairD", 9, 8, 0.5, (x, y, 0.1), 0.06)
    # ปรกหน้า: แสกกลาง ปอยผมลงมาหน้าผาก
    fz = c[2] + R[2] * 0.95
    for s, ln in ((-1, 0.55), (1, 0.7), (-1, 0.35), (1, 0.42)):
        x = s * (0.12 if ln > 0.5 else 0.5)
        head.curve([(x * 0.6, -R[1] * 0.2, fz + 0.05), (x, -R[1] * 0.95, c[2] + R[2] * 0.55), (x + s * 0.12, -R[1] * 1.02, c[2] + R[2] * (0.62 - ln * 0.55))], 0.2, 0.03, "erenHair", 7, 8, 0.45, (0, -1, 0), 0.04)
    head.curve([(0, -R[1] * 0.1, fz + 0.1), (0.05, -R[1] * 0.9, c[2] + R[2] * 0.7), (-0.05, -R[1] * 1.0, c[2] + R[2] * 0.3)], 0.16, 0.03, "erenHairD", 7, 8, 0.45, (0, -1, 0))
    # ปอยข้างแก้มยาว
    for s in S:
        head.curve([(s * R[0] * 0.75, -R[1] * 0.55, c[2] + R[2] * 0.6), (s * (R[0] + 0.12), -R[1] * 0.72, c[2] - R[2] * 0.1), (s * (R[0] + 0.05), -R[1] * 0.62, c[2] - R[2] * 1.05)], 0.17, 0.03, "erenHair", 8, 7, 0.45, (s, -0.5, 0))
    out.append(head)
    eyes = Joint("Eyes", (0, 0, r.neck), "Head")
    anime_eyes(eyes, c, R, "erenEye", dx=R[0] * 0.44, w=0.22, h=0.28, lash="erenHairD")
    out.append(eyes)
    for side in ("R", "L"):
        up, fo, _ = arm_chain(r, side, "scout", sleeve_end=1.0, skin="skinEren", cuff="scoutD", hand="fist")
        out += [up, fo]
    return out, r


# ---------------------------------------------------------------- ร่างยักษ์จู่โจม (15 studs)
def attack_giant():
    H = 15.0
    out = []
    hip = 7.3
    # ขา
    for side, s in (("R", -1), ("L", 1)):
        x = s * 1.25
        th = Joint("Leg" + side, (x, 0, hip), "Torso")
        th.ball((x, 0, hip - 0.2), 1.25, "giant", seg=14, rings=10)
        th.tube([(x, 0, hip), (x * 1.05, -0.1, 4.2)], [1.25, 0.95], "giant", 14)
        th.ball((x * 1.05, -0.55, 4.15), (0.7, 0.45, 0.75), "titanD", seg=10, rings=8)
        sh = Joint("Shin" + side, (x * 1.05, 0, 4.2), "Leg" + side)
        sh.tube([(x * 1.05, 0, 4.3), (x * 1.05, 0.15, 2.6), (x * 1.05, 0, 0.7)], [0.9, 1.0, 0.6], "giant", 14)
        sh.curve([(x * 1.05, 0.75, 3.9), (x * 1.05, 0.95, 2.8), (x * 1.05, 0.55, 1.4)], 0.35, 0.15, "titanD", 6, 8)  # น่อง
        sh.ball((x * 1.05, -0.55, 0.4), (0.75, 1.55, 0.42), "giant", seg=12, rings=8)
        for k in range(4):
            sh.ball((x * 1.05 + (k - 1.5) * 0.32, -1.95, 0.28), (0.15, 0.28, 0.16), "titanTeeth", seg=6, rings=4)
        out += [th, sh]
    t = Joint("Torso", (0, 0, hip))
    t.lathe([(1.7, 6.6), (1.55, 8.0), (1.75, 9.0), (2.55, 10.6), (2.9, 11.6), (2.3, 12.4), (0.9, 12.7)], "giant", sx=1.0, sy=0.7, n=28)
    # กล้ามอก / ท้อง
    for s in S:
        t.ball((s * 1.15, -1.45, 11.0), (1.15, 0.6, 0.85), "giant", seg=14, rings=10)
        t.ball((s * 1.15, -1.75, 11.35), (0.18, 0.08, 0.14), "titanD", seg=6, rings=4)
    for z in (9.6, 8.7, 7.85):
        for s in S:
            t.ball((s * 0.55, -1.2, z), (0.5, 0.32, 0.38), "giant", seg=10, rings=8)
    # เส้นกล้ามเนื้อ
    for s in S:
        t.curve([(s * 0.2, -1.35, 9.9), (s * 0.15, -1.3, 8.6), (s * 0.2, -1.2, 7.5)], 0.05, 0.04, "titanD", 5, 5)
    out.append(t)
    # แขนยาวกล้ามใหญ่
    for side, s in (("R", -1), ("L", 1)):
        up = Joint("Upper" + side, (s * 2.9, 0, 11.6), "Torso")
        up.ball((s * 3.0, 0, 11.6), 1.25, "giant", seg=14, rings=10)
        up.tube([(s * 3.0, 0, 11.5), (s * 3.35, 0, 9.2)], [1.0, 0.85], "giant", 14)
        up.ball((s * 3.2, -0.45, 10.4), (0.6, 0.5, 0.95), "giant", seg=10, rings=8)
        fo = Joint("Fore" + side, (s * 3.35, 0, 9.2), "Upper" + side)
        fo.tube([(s * 3.35, 0, 9.3), (s * 3.5, -0.1, 7.9), (s * 3.55, -0.1, 6.7)], [0.95, 0.9, 0.62], "giant", 14)
        fo.ball((s * 3.58, -0.25, 6.05), (0.78, 0.7, 0.85), "giant", seg=12, rings=8)
        for k in range(4):
            fx = s * 3.58 + (k - 1.5) * 0.34
            fo.curve([(fx, -0.55, 5.6), (fx, -0.75, 5.1)], 0.17, 0.12, "giant", 3, 6)
        out += [up, fo]
    # หัว: ไม่มีผิวหนัง ฟันเห็น หูแหลม ผมดำยาว
    head = Joint("Head", (0, 0, 12.6), "Torso")
    head.tube([(0, 0.1, 12.2), (0, 0.1, 13.2)], [0.8, 0.85], "giant", 12)
    c = (0, 0, 13.75)
    R = (1.25, 1.2, 1.35)
    head.ball(c, R, "giant", seg=22, rings=14)
    head.ball((0, -0.55, 12.95), (0.95, 0.95, 0.7), "giant", seg=16, rings=10)  # ขากรรไกร
    # ปากแยกเห็นฟัน
    head.ball((0, -1.2, 13.12), (0.95, 0.35, 0.34), "mouthIn", seg=16, rings=8)
    for k in range(9):
        x = (k - 4) * 0.2
        yy = -1.5 + abs(x) * 0.25
        head.box((x, yy, 13.3), (0.17, 0.1, 0.26), "titanTeeth", bevel=0.02)
        head.box((x, yy + 0.02, 12.95), (0.17, 0.1, 0.24), "titanTeeth", bevel=0.02)
    head.ball((0, -1.22, 13.62), (0.16, 0.16, 0.14), "titanD", seg=8, rings=6)  # จมูก
    for s in S:  # โหนกคิ้ว
        head.ball((s * 0.55, -1.02, 14.2), (0.55, 0.28, 0.2), "titanD", (0, 0, -s * 0.2), 10, 6)
        # หูแหลม
        head.plate([(0, -0.45), (0.0, 0.45), (s * 0.95, 0.75)], 0.22, "giant", (s * 1.15, 0.05, 13.85), (0, 0, 0), 0.05)
    # ผมดำยาว
    head.ball((0, 0.25, 14.35), (1.38, 1.3, 1.05), "titanHair", seg=20, rings=12)
    for i in range(15):
        a = math.radians(-120 + i * 17)
        x, y = math.sin(a), math.cos(a)
        low = 10.6 - (i % 3) * 0.35 + (1.2 if y < -0.4 else 0)
        head.curve([(x * 0.9, y * 0.9 + 0.2, 14.9), (x * 1.55, y * 1.5 + 0.2, 13.6), (x * 1.7, y * 1.65 + 0.25, 12.2), (x * 1.55, y * 1.6 + 0.3, low)], 0.34, 0.06, "titanHair", 10, 8, 0.45, (x, y, 0.1), 0.08)
    for s in S:
        head.curve([(s * 0.3, -0.9, 14.95), (s * 0.95, -1.2, 14.4), (s * 1.3, -0.95, 13.2), (s * 1.2, -0.9, 11.9)], 0.26, 0.04, "titanHair", 8, 7, 0.45, (s, -0.6, 0))
    out.append(head)
    eyes = Joint("Eyes", (0, 0, 12.6), "Head", neon="6FE0B8")
    for s in S:
        x = s * 0.52
        y = fy_of(c, R, x, 13.85)
        eyes.ball((x, y - 0.02, 13.85), (0.34, 0.08, 0.2), "erenEyeGlow", (0, 0, -s * 0.15), 12, 8)
        eyes.ball((x, y - 0.07, 13.85), (0.12, 0.05, 0.14), "pupil", seg=8, rings=6)
    out.append(eyes)
    return out


# ---------------------------------------------------------------- ยักษ์กำแพง (18 studs) 3 ท่าเดิน
def wall_giant(phase=0):
    H = 18.0
    out = []
    hip = 9.6
    sw = [1.0, -0.6, 0.2][phase]  # ท่าเดินต่างกัน
    for side, s in (("R", -1), ("L", 1)):
        x = s * 0.95
        fwd = s * sw
        th = Joint("Leg" + side, (x, 0, hip), "Torso")
        th.tube([(x, 0, hip), (x, -fwd * 0.9, 5.4)], [0.85, 0.6], "wall", 12)
        sh = Joint("Shin" + side, (x, -fwd * 0.9, 5.4), "Leg" + side)
        sh.tube([(x, -fwd * 0.9, 5.5), (x, -fwd * 0.5, 3.0), (x, -fwd * 1.1, 0.6)], [0.58, 0.5, 0.36], "wall", 12)
        sh.ball((x, -fwd * 1.1 - 0.5, 0.3), (0.45, 1.2, 0.3), "wall", seg=10, rings=6)
        out += [th, sh]
    t = Joint("Torso", (0, 0, hip))
    t.lathe([(1.05, 8.8), (0.9, 11.0), (1.0, 12.6), (1.55, 14.4), (1.7, 15.2), (1.2, 15.8), (0.5, 16.0)], "wall", sx=1.0, sy=0.62, n=24)
    # ซี่โครงเห็น
    for k in range(5):
        z = 14.3 - k * 0.42
        for s in S:
            t.curve([(s * 0.1, -0.85, z + 0.1), (s * 0.8, -0.95, z), (s * 1.3 - k * 0.05, -0.3, z - 0.15)], 0.09, 0.06, "wallRib", 6, 6)
    t.curve([(0, -0.9, 14.5), (0, -0.85, 12.6)], 0.08, 0.06, "wallRib", 4, 6)
    # ผิวหนังลอกเป็นแผ่น
    for s in S:
        t.curve([(s * 1.5, -0.4, 14.8), (s * 1.75, -0.6, 13.6), (s * 1.6, -0.5, 12.6)], 0.2, 0.03, "wallD", 6, 6, 0.3)
    out.append(t)
    for side, s in (("R", -1), ("L", 1)):
        swa = -s * sw
        up = Joint("Upper" + side, (s * 1.8, 0, 15.1), "Torso")
        up.tube([(s * 1.8, 0, 15.1), (s * 2.0, swa * 0.6, 12.3)], [0.55, 0.42], "wall", 10)
        fo = Joint("Fore" + side, (s * 2.0, swa * 0.6, 12.3), "Upper" + side)
        fo.tube([(s * 2.0, swa * 0.6, 12.4), (s * 2.05, swa * 1.0, 9.4)], [0.42, 0.3], "wall", 10)
        fo.ball((s * 2.05, swa * 1.05, 9.0), (0.36, 0.26, 0.55), "wall", seg=10, rings=6)
        out += [up, fo]
    head = Joint("Head", (0, 0, 15.9), "Torso")
    head.tube([(0, 0, 15.6), (0, 0, 16.6)], [0.42, 0.45], "wall", 10)
    c = (0, -0.1, 17.0)
    R = (0.85, 0.95, 1.05)
    head.ball(c, R, "wall", seg=18, rings=12)
    head.ball((0, -0.55, 16.35), (0.6, 0.65, 0.5), "wall", seg=12, rings=8)
    head.ball((0, -0.95, 16.5), (0.6, 0.25, 0.22), "mouthIn", seg=12, rings=6)
    for k in range(7):
        x = (k - 3) * 0.16
        head.box((x, -1.15 + abs(x) * 0.2, 16.62), (0.13, 0.08, 0.18), "titanTeeth", bevel=0.02)
        head.box((x, -1.13 + abs(x) * 0.2, 16.38), (0.13, 0.08, 0.16), "titanTeeth", bevel=0.02)
    for s in S:
        head.ball((s * 0.36, -0.95, 17.15), (0.22, 0.1, 0.2), "mouthIn", seg=8, rings=6)
    head.ball((0, 0.2, 17.55), (0.92, 0.95, 0.6), "wallHair", seg=16, rings=10)
    for i in range(9):
        a = math.radians(-110 + i * 27)
        x, y = math.sin(a), math.cos(a)
        head.curve([(x * 0.6, y * 0.6 + 0.2, 17.9), (x * 1.05, y * 1.0 + 0.2, 16.8), (x * 1.0, y * 1.0 + 0.25, 15.6 - (i % 2) * 0.4)], 0.22, 0.04, "wallHair", 7, 6, 0.45, (x, y, 0.1))
    out.append(head)
    return out


# ---------------------------------------------------------------- Spiky Angler (5.6 studs เด็ก)
def spikyangler():
    r = humanoid(5.6, leg=0.38, child=True, headw=1.02)
    H = r.H
    out = []
    legs = legs_pair(r, "gonJacket", boot="gonBoot", boot_top=r.knee * 0.9, sole="sole", thigh_col="gonJacket")
    out += legs
    # กางเกงขาสั้นเขียว
    hips = Joint("Shorts", (0, 0, r.hip), "Torso")
    hips.lathe([(r.torso_w * 1.08, r.hip - H * 0.1), (r.torso_w * 1.12, r.hip + H * 0.05)], "gonJacketD", sy=0.75, n=20)
    out.append(hips)
    t = torso_base(r, "gonJacket")
    # เสื้อกล้ามขาวโผล่ตรงอก
    t.plate([(-0.2, r.neck + 0.0), (0.2, r.neck + 0.0), (0.24, r.shoulder_z - 0.35), (0, r.shoulder_z - 0.62), (-0.24, r.shoulder_z - 0.35)], 0.06, "shirt", (0, -r.torso_d * 0.98, 0), bevel=0.02)
    for s in S:  # ปกแจ็กเก็ตขอบเหลือง/แดง
        t.plate([(s * 0.12, r.neck + 0.0), (s * 0.46, r.shoulder_z + 0.0), (s * 0.3, r.shoulder_z - 0.7), (s * 0.16, r.shoulder_z - 0.5)], 0.07, "gonJacketD", (0, -r.torso_d * 1.03, 0), bevel=0.02)
        t.curve([(s * 0.15, -r.torso_d * 1.08, r.neck - 0.02), (s * 0.34, -r.torso_d * 1.08, r.shoulder_z - 0.66)], 0.035, 0.03, "gonYellow", 3, 5)
    # ซิป/ขอบล่างแจ็กเก็ต
    t.lathe([(r.torso_w * 1.02, r.hip - H * 0.045), (r.torso_w * 1.03, r.hip + H * 0.005)], "gonRed", sy=0.72, n=22)
    out.append(t)
    # คันเบ็ดตกปลาสะพายหลัง
    rod = Joint("Rod", (0.3, r.torso_d + 0.25, r.shoulder_z), "Torso")
    a = Vector((-1.3, r.torso_d + 0.3, r.hip - H * 0.18))
    b = Vector((1.5, r.torso_d + 0.45, r.neck + H * 0.36))
    rod.tube([a, a.lerp(b, 0.35), a.lerp(b, 0.7), b], [0.07, 0.055, 0.04, 0.022], "rod", 8)
    rod.tube([a, a.lerp(b, 0.22)], [0.085, 0.08], "rodD", 8)  # ด้ามจับ
    reel = a.lerp(b, 0.3) + Vector((0, 0.12, 0))
    rod.lathe([(0.02, -0.04), (0.17, -0.04), (0.17, 0.04), (0.02, 0.04)], "silver", tuple(reel), n=14, rot=(pi / 2, 0, 0))
    rod.ball(tuple(reel + Vector((0, 0.06, 0))), 0.05, "rodD", seg=6, rings=4)
    for k in (0.55, 0.8):
        p = a.lerp(b, k)
        rod.lathe([(0.05, -0.015), (0.07, 0), (0.05, 0.015)], "silverD", tuple(p), n=8, rot=(0.3, 0.5, 0))
    # สายสะพาย
    for s in S:
        t.tube([(s * r.torso_w * 0.75, -r.torso_d * 0.9, r.shoulder_z - 0.1), (s * r.torso_w * 1.0, 0, r.shoulder_z + 0.05), (s * 0.3, r.torso_d * 0.95, r.shoulder_z - H * 0.12)], [0.05] * 3, "leather", 6)
    out.append(rod)
    head = Joint("Head", (0, 0, r.neck), "Torso")
    neck(head, r, "skinGon")
    c, R = r.hc, r.HR
    face_base(head, c, R, "skinGon", "skinGonD")
    mouth(head, c, R, "grin", dz=-0.48)
    brows(head, c, R, "gonHairD", dx=R[0] * 0.45, angry=False)
    # ผมชี้ตั้งสูง ดำอมเขียว
    cap(head, c, R, "gonHair", back=0.1, grow=0.08, drop=0.28)
    top = H
    spikes = [(-0.75, 0.1, -0.55, 0.72), (-0.4, -0.1, -0.2, 0.95), (0.0, 0.15, 0.05, 1.0), (0.38, -0.05, 0.25, 0.92), (0.72, 0.12, 0.6, 0.7),
              (-0.55, 0.55, -0.7, 0.6), (0.0, 0.7, 0.0, 0.75), (0.55, 0.55, 0.7, 0.6), (-0.2, 0.4, -0.3, 0.85), (0.25, 0.45, 0.35, 0.8)]
    base_z = c[2] + R[2] * 0.55
    for i, (x, y, tx, hh) in enumerate(spikes):
        tipz = base_z + (top - base_z) * hh
        head.curve([(x * R[0] * 0.6, y * R[1] * 0.6 + 0.05, base_z), (x * R[0] * 0.9 + tx * 0.15, y * R[1] * 0.8 + 0.05, (base_z + tipz) / 2),
                    (x * R[0] + tx * 0.45, y * R[1] + 0.1 + tx * 0.1, tipz)], 0.26, 0.02, "gonHair" if i % 2 else "gonHairD", 7, 8, 0.7, (0, 1, 0), 0.05)
    # ปอยข้างและหน้าผากสั้น
    for s in S:
        head.curve([(s * R[0] * 0.8, -R[1] * 0.45, c[2] + R[2] * 0.55), (s * (R[0] + 0.08), -R[1] * 0.62, c[2] + R[2] * 0.1), (s * (R[0] + 0.02), -R[1] * 0.55, c[2] - R[2] * 0.45)], 0.15, 0.03, "gonHair", 6, 7, 0.45, (s, -0.5, 0))
        head.curve([(s * 0.25, -R[1] * 0.35, c[2] + R[2] * 0.95), (s * 0.4, -R[1] * 0.9, c[2] + R[2] * 0.6), (s * 0.5, -R[1] * 0.92, c[2] + R[2] * 0.35)], 0.16, 0.03, "gonHair", 5, 7, 0.45, (0, -1, 0))
    out.append(head)
    eyes = Joint("Eyes", (0, 0, r.neck), "Head")
    anime_eyes(eyes, c, R, "gonEye", dx=R[0] * 0.45, w=0.25, h=0.32, lash="gonHairD")
    out.append(eyes)
    hands = {}
    for side in ("R", "L"):
        up, fo, w = arm_chain(r, side, "gonJacket", sleeve_end=0.45, skin="skinGon", hand="fist")
        hands[side] = (fo, w)
        out += [up, fo]
    # ออร่า Jan Ken ที่หมัดขวา (ใช้ใน Q/E/R) — ซ่อนตอน idle
    fo, w = hands["R"]
    aura = Joint("AuraFist", (w[0], w[1], w[2] - 0.25), "ForeR")
    for k in range(8):
        a2 = 2 * pi * k / 8
        p0 = Vector((w[0] + math.cos(a2) * 0.3, -0.05 + math.sin(a2) * 0.3, w[2] - 0.42))
        p1 = p0 + Vector((math.cos(a2) * 0.22, math.sin(a2) * 0.22, 0.0))
        p2 = p1 + Vector((math.cos(a2) * 0.12 + 0.06 * (k % 2), math.sin(a2) * 0.12, 0.5 + 0.18 * (k % 3)))
        aura.curve([p0, p1, p2], 0.1, 0.01, "aura" if k % 2 else "auraCore", 5, 6)
    out.append(aura)
    return out, r


# ---------------------------------------------------------------- SpikyAngler ร่างผู้ใหญ่ (9 studs)
def spikyangler_adult():
    H = 9.0
    out = []
    hip = 4.5
    r = Rig()
    r.H, r.hip, r.neck = H, hip, 6.55
    for side, s in (("R", -1), ("L", 1)):
        x = s * 0.75
        th = Joint("Leg" + side, (x, 0, hip), "Torso")
        th.tube([(x, 0, hip + 0.1), (x * 1.05, 0, 2.5)], [0.82, 0.62], "skinGon", 14)
        th.lathe([(0.86, hip - 1.0), (0.95, hip - 0.1), (0.9, hip + 0.15)], "gonJacketD", (x, 0, 0), n=14)  # กางเกงขาสั้น
        sh = Joint("Shin" + side, (x * 1.05, 0, 2.5), "Leg" + side)
        sh.tube([(x * 1.05, 0, 2.6), (x * 1.05, 0.05, 1.5), (x * 1.05, 0, 0.75)], [0.6, 0.66, 0.45], "skinGon", 12)
        sh.tube([(x * 1.05, 0, 1.35), (x * 1.05, 0, 0.25)], [0.66, 0.6], "gonBoot", 12)
        sh.ball((x * 1.05, -0.35, 0.28), (0.62, 1.0, 0.28), "gonBoot", seg=12, rings=8)
        sh.ball((x * 1.05, -0.35, 0.08), (0.65, 1.05, 0.1), "sole", seg=12, rings=6)
        out += [th, sh]
    t = Joint("Torso", (0, 0, hip))
    t.lathe([(1.0, hip - 0.3), (1.05, hip + 0.2), (0.95, hip + 0.8), (1.45, hip + 1.6), (1.7, hip + 1.95), (1.2, hip + 2.2), (0.45, hip + 2.3)], "skinGon", sy=0.66, n=26)
    t.lathe([(1.08, hip - 0.55), (1.14, hip + 0.25)], "gonJacketD", sy=0.78, n=20)  # ขอบกางเกง
    for s in S:  # ขากางเกงขาด
        for k in range(3):
            t.plate([(0, 0), (0.18, -0.35 - 0.1 * k), (0.34, 0)], 0.1, "gonJacketD", (s * (0.55 + k * 0.0) - 0.3 + k * 0.3, -0.75, hip - 0.55), bevel=0.02)
    for s in S:
        t.ball((s * 0.62, -0.78, hip + 1.55), (0.62, 0.34, 0.46), "skinGon", seg=12, rings=8)
        for z in (hip + 0.95, hip + 0.5):
            t.ball((s * 0.3, -0.62, z), (0.28, 0.18, 0.2), "skinGon", seg=10, rings=6)
        t.curve([(0, -0.68, hip + 1.2), (0, -0.66, hip + 0.25)], 0.035, 0.03, "skinGonD", 4, 5)
    t.ball((0, -0.66, hip + 0.2), 0.05, "skinGonD", seg=6, rings=4)
    out.append(t)
    for side, s in (("R", -1), ("L", 1)):
        up = Joint("Upper" + side, (s * 1.75, 0, hip + 1.9), "Torso")
        up.ball((s * 1.8, 0, hip + 1.9), 0.66, "skinGon", seg=12, rings=8)
        up.tube([(s * 1.8, 0, hip + 1.85), (s * 2.0, 0, hip + 0.75)], [0.56, 0.46], "skinGon", 12)
        up.ball((s * 1.92, -0.25, hip + 1.35), (0.36, 0.3, 0.5), "skinGon", seg=10, rings=6)
        fo = Joint("Fore" + side, (s * 2.0, 0, hip + 0.75), "Upper" + side)
        fo.tube([(s * 2.0, 0, hip + 0.8), (s * 2.08, 0, hip - 0.3)], [0.5, 0.36], "skinGon", 12)
        fo.ball((s * 2.1, -0.08, hip - 0.65), (0.42, 0.4, 0.44), "skinGon", seg=12, rings=8)
        out += [up, fo]
    head = Joint("Head", (0, 0, r.neck), "Torso")
    head.tube([(0, 0, r.neck - 0.2), (0, 0, r.neck + 0.5)], [0.42, 0.42], "skinGon", 10)
    c = (0, 0, 7.55)
    R = (0.98, 0.92, 1.02)
    face_base(head, c, R, "skinGon", "skinGonD")
    mouth(head, c, R, "shout", dz=-0.5)
    brows(head, c, R, "adultHair", dx=R[0] * 0.44, angry=True)
    head.ball((0, 0.15, c[2] + 0.3), (1.08, 1.0, 0.9), "adultHair", seg=20, rings=12)
    # ผมดำยาวถึงเอว ตั้งชี้ขึ้น
    for i in range(11):
        a = math.radians(-100 + i * 20)
        x, y = math.sin(a), math.cos(a)
        if y < -0.55:
            continue
        head.curve([(x * 0.6, y * 0.6 + 0.1, c[2] + 1.1), (x * 1.2, y * 1.1 + 0.15, c[2] + 0.2), (x * 1.45, y * 1.4 + 0.2, c[2] - 1.6), (x * 1.3 + 0.1 * (i % 2), y * 1.55 + 0.2, c[2] - 3.3 - (i % 3) * 0.3)], 0.34, 0.05, "adultHair", 11, 8, 0.5, (x, y, 0.1), 0.08)
    for i, (x, tx) in enumerate(((-0.6, -0.7), (-0.25, -0.2), (0.1, 0.15), (0.45, 0.55), (-0.1, -0.05), (0.3, 0.3))):
        head.curve([(x * 0.6, 0.1, c[2] + 0.8), (x, 0.2, c[2] + 1.25), (x + tx * 0.5, 0.35, min(H - 0.05, c[2] + 1.45))], 0.26, 0.02, "adultHair", 6, 7, 0.6, (0, 1, 0), 0.05)
    for s in S:
        head.curve([(s * 0.7, -0.5, c[2] + 0.6), (s * 1.05, -0.6, c[2]), (s * 1.0, -0.55, c[2] - 0.9)], 0.18, 0.03, "adultHair", 6, 7, 0.45, (s, -0.5, 0))
    out.append(head)
    eyes = Joint("Eyes", (0, 0, r.neck), "Head")
    anime_eyes(eyes, c, R, "gonEye", dx=R[0] * 0.44, w=0.22, h=0.24, lash="adultHair")
    out.append(eyes)
    # ออร่าเหลืองเข้มรอบตัว (วงแหวนพลังที่พื้น + เปลวออร่า)
    au = Joint("Aura", (0, 0, 0), None)
    for k in range(14):
        a = 2 * pi * k / 14
        x, y = math.cos(a) * 1.9, math.sin(a) * 1.5
        au.curve([(x, y, 0.05), (x * 1.1, y * 1.1, 1.2 + 0.5 * (k % 3)), (x * 0.95, y * 0.95, 2.2 + 0.9 * (k % 2))], 0.3, 0.01, "aura" if k % 2 else "auraEdge", 6, 6, 0.4, (x, y, 0))
    out.append(au)
    return out


# ---------------------------------------------------------------- Silver Assassin (5.6 studs เด็ก)
def silverassassin():
    r = humanoid(5.6, leg=0.38, child=True)
    H = r.H
    out = []
    legs = legs_pair(r, "kilShorts", shoe_col="kilShoe", sole="white", thigh_col="kilShorts")
    for side, s in (("R", -1), ("L", 1)):  # แถบขาวบนรองเท้าผ้าใบ
        sh = [j for j in legs if j.name == "Shin" + side][0]
        x = s * r.leg_x
        sh.curve([(x - 0.18, -r.leg_r * 1.2, H * 0.07), (x, -r.leg_r * 2.0, H * 0.05), (x + 0.18, -r.leg_r * 1.2, H * 0.07)], 0.035, 0.035, "white", 4, 5)
    out += legs
    hips = Joint("Shorts", (0, 0, r.hip), "Torso")
    hips.lathe([(r.torso_w * 1.12, r.hip - H * 0.11), (r.torso_w * 1.14, r.hip + H * 0.05)], "kilShorts", sy=0.76, n=20)
    out.append(hips)
    t = torso_base(r, "kilShirt")
    # คอเต่า
    t.lathe([(r.H * 0.05, r.neck - H * 0.02), (r.H * 0.052, r.neck + H * 0.035), (r.H * 0.046, r.neck + H * 0.045)], "kilShirtD", n=16)
    out.append(t)
    head = Joint("Head", (0, 0, r.neck), "Torso")
    neck(head, r, "skinKillua")
    c, R = r.hc, r.HR
    face_base(head, c, R, "skinKillua", "skinKillua")
    mouth(head, c, R, "smirk", dz=-0.48)
    brows(head, c, R, "kilHairD", dx=R[0] * 0.45, angry=False)
    # ผมขาวเงินฟู ชี้หลายทิศ
    cap(head, c, R, "kilHair", back=0.1, grow=0.1, drop=0.3)
    base_z = c[2] + R[2] * 0.5
    n = 16
    for i in range(n):
        a = 2 * pi * i / n + 0.2
        x, y = math.sin(a), math.cos(a)
        up = 0.55 + 0.35 * ((i * 7) % 3) / 2
        tipz = min(H - 0.02, base_z + (H - base_z) * up + (0.0 if y > -0.3 else -0.25))
        spread = 1.25 + 0.25 * (i % 2)
        head.curve([(x * R[0] * 0.55, y * R[1] * 0.55 + 0.05, base_z), (x * R[0] * 1.0, y * R[1] * 1.0 + 0.05, (base_z + tipz) / 2 - 0.05),
                    (x * R[0] * spread, y * R[1] * spread + 0.08, tipz)], 0.25, 0.02, "kilHair" if i % 2 else "kilHairD", 7, 8, 0.6, (0, 0, 1), 0.05)
    for s in S:  # ปอยข้างแก้ม
        head.curve([(s * R[0] * 0.82, -R[1] * 0.4, c[2] + R[2] * 0.5), (s * (R[0] + 0.1), -R[1] * 0.6, c[2]), (s * (R[0] + 0.02), -R[1] * 0.55, c[2] - R[2] * 0.55)], 0.16, 0.03, "kilHair", 6, 7, 0.45, (s, -0.5, 0))
    for s, xx in ((-1, -0.2), (1, 0.22)):  # ปรกหน้าผาก
        head.curve([(xx, -R[1] * 0.3, c[2] + R[2] * 0.92), (xx * 1.6, -R[1] * 0.92, c[2] + R[2] * 0.62), (xx * 2.0, -R[1] * 0.95, c[2] + R[2] * 0.38)], 0.16, 0.03, "kilHair", 5, 7, 0.45, (0, -1, 0))
    out.append(head)
    eyes = Joint("Eyes", (0, 0, r.neck), "Head")
    anime_eyes(eyes, c, R, "kilEye", dx=R[0] * 0.45, w=0.24, h=0.29, lash="kilHairD", cat=True)
    out.append(eyes)
    hands = {}
    for side in ("R", "L"):
        up, fo, w = arm_chain(r, side, "kilShirt", sleeve_end=1.0, skin="skinKillua", hand="pocket")
        hands[side] = (fo, w)
        out += [up, fo]
    # มือกรงเล็บขวา (เล็บยาวแหลม) ใช้ตอน Q — ซ่อนตอน idle ที่มือล้วงกระเป๋า... ใช้มือเดียวกันไม่ได้ จึงทำเป็นชิ้นแยกวางที่ตำแหน่งมือ
    fo, w = hands["R"]
    claw = Joint("ClawR", (w[0], w[1], w[2]), "ForeR")
    hw = r.arm_r * 1.05
    claw.ball((w[0], -hw * 0.05, w[2] - hw * 0.9), (hw * 1.0, hw * 0.62, hw * 1.0), "skinKillua", seg=12, rings=8)
    for k in range(4):
        fx = w[0] + (k - 1.5) * hw * 0.42
        claw.curve([(fx, -hw * 0.1, w[2] - hw * 1.6), (fx, -hw * 0.2, w[2] - hw * 2.2), (fx + 0.02, -hw * 0.35, w[2] - hw * 3.3)], hw * 0.18, 0.012, "claw", 5, 6)
    out.append(claw)
    # โยโย่สองลูกพร้อมเส้นลวด
    for side in ("R", "L"):
        fo, w = hands[side]
        y = Joint("Yoyo" + side, (w[0], w[1], w[2]), "Fore" + side)
        yz = w[2] - 1.25
        y.tube([(w[0], -0.05, w[2] - 0.3), (w[0], -0.08, yz + 0.25)], [0.012, 0.012], "silverD", 4)
        y.lathe([(0.02, -0.07), (0.24, -0.09), (0.27, 0), (0.24, 0.09), (0.02, 0.07)], "silver", (w[0], -0.08, yz), n=18, rot=(pi / 2, 0, 0))
        y.lathe([(0.08, -0.095), (0.13, -0.095)], "boltD", (w[0], -0.08, yz), n=12, rot=(pi / 2, 0, 0))
        out.append(y)
    # สายฟ้า LightningReflex รอบตัว (E/R)
    gs = Joint("LightningReflex", (0, 0, r.hip), "Torso")
    arcs = [((-1.3, -0.2, 0.4), (-1.6, -0.4, 2.4)), ((-1.6, -0.4, 2.4), (-1.2, -0.6, 4.2)), ((1.3, 0.2, 0.6), (1.7, 0.3, 2.6)),
            ((1.7, 0.3, 2.6), (1.3, 0.1, 4.6)), ((-0.9, 0.9, 3.0), (-1.2, 1.1, 5.2)), ((0.9, 1.0, 1.2), (1.2, 1.2, 3.2)),
            ((-0.6, -0.9, 2.2), (-0.2, -1.0, 3.6)), ((0.3, -1.0, 3.4), (0.8, -0.9, 4.8))]
    for i, (a, b) in enumerate(arcs):
        lightning(gs, a, b, 0.035, 5, 0.18, seed=1.3 + i)
    out.append(gs)
    return out, r


# ---------------------------------------------------------------- อาวุธ
def dagger(j, grip_at, d, length=2.0, blade="dagSil", edge="dagPurple"):
    """มีดสั้นใบโค้ง ด้ามอยู่ที่ grip_at ใบมีดไปทาง d"""
    g = Vector(grip_at)
    d = Vector(d).normalized()
    side = d.cross(Vector((0, 1, 0)))
    side = side.normalized() if side.length > 1e-3 else Vector((1, 0, 0))
    flat = d.cross(side)
    j.tube([g - d * 0.45, g + d * 0.35], [0.08, 0.08], "coatD", 8)
    j.ball(g - d * 0.48, 0.09, "dagPurple", seg=8, rings=6)
    j.tube([g + d * 0.35 - side * 0.22, g + d * 0.35 + side * 0.22], [0.05, 0.05], "dagPurple", 6)
    q = [g + d * (0.4 + length * k / 8) + side * (0.45 * (k / 8) ** 2) for k in range(9)]
    j.tube(q, [0.13, 0.14, 0.14, 0.13, 0.12, 0.11, 0.09, 0.06, 0.01], blade, 6, 0.28, flat)
    j.tube([p - side * 0.08 for p in q[:-1]], [0.05] * 7 + [0.01], edge, 5, 0.5, flat)


def sword(j, grip_at, d, length=3.4):
    g = Vector(grip_at)
    d = Vector(d).normalized()
    side = d.cross(Vector((0, 1, 0)))
    side = side.normalized() if side.length > 1e-3 else Vector((1, 0, 0))
    flat = d.cross(side)
    j.tube([g - d * 0.55, g + d * 0.4], [0.075, 0.075], "grip", 8)
    j.ball(g - d * 0.58, 0.1, "gold", seg=8, rings=6)
    for k in range(3):
        j.ball(g - d * (0.4 - k * 0.25), 0.085, "armorD", seg=6, rings=4)
    j.tube([g + d * 0.42 - side * 0.3, g + d * 0.42 + side * 0.3], [0.06, 0.06], "gold", 6)
    q = [g + d * (0.48 + length * k / 6) for k in range(7)]
    j.tube(q, [0.14, 0.14, 0.135, 0.13, 0.12, 0.1, 0.01], "swordSil", 6, 0.22, flat)


# ---------------------------------------------------------------- Shadow Sovereign (7.0 studs)
def shadowsovereign():
    r = humanoid(7.0, leg=0.45, bulk=0.95)
    H = r.H
    out = []
    legs = legs_pair(r, "coatD", shoe_col="black", thigh_col="coatD")
    for side, s in (("R", -1), ("L", 1)):
        sh = [j for j in legs if j.name == "Shin" + side][0]
        x = s * r.leg_x
        sh.tube([(x, 0, r.knee * 0.75), (x, 0, H * 0.03)], [r.leg_r * 1.12, r.leg_r * 1.02], "black", 12)  # รองเท้าบูทดำ
        sh.lathe([(r.leg_r * 1.18, r.knee * 0.72), (r.leg_r * 1.18, r.knee * 0.8)], "coatIn", (x, 0, 0), n=12)
    out += legs
    t = torso_base(r, "coatIn")
    # เสื้อโค้ตยาวสีดำ ยาวถึงเข่า เปิดด้านหน้า
    hem = r.knee + 0.15
    t.lathe([(r.torso_w * 1.55, hem), (r.torso_w * 1.42, r.hip), (r.torso_w * 1.3, (r.hip + r.shoulder_z) / 2), (r.torso_w * 1.38, r.shoulder_z), (r.torso_w * 0.9, r.shoulder_z + H * 0.035)],
            "coat", sy=0.78, n=30, a0=28, a1=332, thick=0.08, wave=lambda a, z: math.sin(a * 6) * 0.03 * max(0, r.hip - z) * 0.5)
    t.lathe([(r.torso_w * 1.25, r.hip - H * 0.02), (r.torso_w * 1.3, r.hip + H * 0.12), (r.torso_w * 1.22, (r.hip + r.shoulder_z) / 2 + 0.1)], "coatIn", sy=0.74, n=20, a0=-28, a1=28, thick=0.02)
    # ปกตั้ง
    t.lathe([(r.torso_w * 0.62, r.neck - H * 0.03), (r.torso_w * 0.72, r.neck + H * 0.045)], "coat", sy=0.85, n=18, a0=40, a1=320, thick=0.06)
    for s in S:  # ปกพับหน้า
        t.plate([(s * 0.12, r.neck + 0.02), (s * 0.55, r.shoulder_z + 0.05), (s * 0.42, r.shoulder_z - 0.55), (s * 0.16, r.shoulder_z - 0.35)], 0.07, "coatD", (0, -r.torso_d * 1.15, 0), bevel=0.02)
    out.append(t)
    head = Joint("Head", (0, 0, r.neck), "Torso")
    neck(head, r, "skinJin")
    c, R = r.hc, r.HR
    face_base(head, c, R, "skinJin", "skinJin")
    mouth(head, c, R, "serious", dz=-0.5)
    brows(head, c, R, "jinHair", dx=R[0] * 0.44, angry=True)
    # ผมดำปรกหน้าผากเล็กน้อย ทรงยุ่งเล็กน้อย
    cap(head, c, R, "jinHair", back=0.1, grow=0.08, drop=0.3)
    for i in range(12):
        a = math.radians(-120 + i * 21.8)
        x, y = math.sin(a), math.cos(a)
        head.curve([(x * R[0] * 0.6, y * R[1] * 0.6 + 0.08, c[2] + R[2] * 0.75), (x * (R[0] + 0.16), y * (R[1] + 0.16) + 0.08, c[2] + R[2] * 0.2),
                    (x * (R[0] + 0.12) + 0.08 * (i % 2), y * (R[1] + 0.12) + 0.1, c[2] - R[2] * (0.55 + 0.2 * (i % 2)) + (0.3 if y < -0.2 else 0))], 0.24, 0.03, "jinHair" if i % 2 else "jinHairD", 8, 8, 0.5, (x, y, 0.1), 0.05)
    for i, (x, tx) in enumerate(((-0.5, -0.3), (-0.15, 0.1), (0.2, 0.25), (0.5, 0.1))):  # ช่อผมด้านบน
        head.curve([(x * 0.5, -0.1, c[2] + R[2] * 0.9), (x, -0.2, c[2] + R[2] * 1.2), (x + tx, -0.35 + 0.1 * i, H - 0.02 - 0.08 * (i % 2))], 0.2, 0.02, "jinHair", 6, 7, 0.55, (0, 0, 1), 0.04)
    for s, xx in ((-1, -0.3), (1, 0.15), (1, 0.45)):  # ปรกหน้าผาก
        head.curve([(xx * 0.6, -R[1] * 0.3, c[2] + R[2] * 0.95), (xx, -R[1] * 0.95, c[2] + R[2] * 0.6), (xx + s * 0.1, -R[1] * 1.0, c[2] + R[2] * 0.3)], 0.17, 0.03, "jinHair", 6, 7, 0.45, (0, -1, 0))
    out.append(head)
    eyes = Joint("Eyes", (0, 0, r.neck), "Head")
    anime_eyes(eyes, c, R, "jinEye", dx=R[0] * 0.44, w=0.22, h=0.25, lash="black")
    out.append(eyes)
    glow = Joint("EyesGlow", (0, 0, r.neck), "Head", neon="8E5CFF")
    anime_eyes(glow, c, R, "jinEye", dx=R[0] * 0.44, w=0.22, h=0.25, lash="black", glow="jinGlow")
    out.append(glow)
    hands = {}
    for side in ("R", "L"):
        up, fo, w = arm_chain(r, side, "coat", sleeve_end=1.0, skin="skinJin", cuff="coatD", hand="fist")
        hands[side] = (fo, w)
        out += [up, fo]
        # มีดสั้นถือคว่ำลง
        dg = Joint("Dagger" + side, (w[0], w[1] - 0.05, w[2] - 0.3), "Fore" + side)
        dagger(dg, (w[0], -0.12, w[2] - 0.3), (0, -0.15, -1), 2.0)
        out.append(dg)
    return out, r


# ---------------------------------------------------------------- ทหารเงา (6.5 studs)
def shadow_soldier(kind="spear"):
    H = 6.5
    out = []
    hip = 2.9
    for side, s in (("R", -1), ("L", 1)):
        x = s * 0.42
        th = Joint("Leg" + side, (x, 0, hip), "Torso")
        th.tube([(x, 0, hip + 0.1), (x, 0, 1.55)], [0.36, 0.3], "shadow", 10)
        sh = Joint("Shin" + side, (x, 0, 1.55), "Leg" + side)
        sh.tube([(x, 0, 1.6), (x, 0, 0.3)], [0.3, 0.24], "shadow", 10)
        sh.ball((x, -0.18, 0.2), (0.28, 0.5, 0.2), "shadowD", seg=10, rings=6)
        out += [th, sh]
    t = Joint("Torso", (0, 0, hip))
    t.lathe([(0.62, hip - 0.3), (0.58, hip + 0.6), (0.8, hip + 1.5), (0.85, hip + 1.8), (0.45, hip + 2.0)], "shadow", sy=0.7, n=18)
    if kind == "shadowKnight":
        t.lathe([(0.7, hip + 0.9), (0.9, hip + 1.7), (0.7, hip + 1.95)], "igBlack", sy=0.78, n=18)
        for s in S:
            t.ball((s * 0.95, 0, hip + 1.85), (0.42, 0.4, 0.3), "igRed", seg=10, rings=6)
        t.plate([(0, hip + 1.75), (0.22, hip + 1.45), (0, hip + 1.1), (-0.22, hip + 1.45)], 0.08, "igRed", (0, -0.66, 0), bevel=0.02)
    # ควันเงาที่ตัว
    for k in range(5):
        a = 2 * pi * k / 5 + 0.4
        x, y = math.cos(a) * 0.7, math.sin(a) * 0.55
        t.curve([(x, y, hip - 0.2), (x * 1.3, y * 1.3, hip + 0.6), (x * 1.1 + 0.2, y * 1.1, hip + 1.3 + 0.3 * (k % 2))], 0.16, 0.01, "shadowSmoke", 6, 6, 0.5, (x, y, 0))
    out.append(t)
    for side, s in (("R", -1), ("L", 1)):
        up = Joint("Upper" + side, (s * 0.9, 0, hip + 1.75), "Torso")
        up.tube([(s * 0.9, 0, hip + 1.75), (s * 1.05, -0.05, hip + 0.85)], [0.3, 0.25], "shadow", 10)
        fo = Joint("Fore" + side, (s * 1.05, -0.05, hip + 0.85), "Upper" + side)
        fo.tube([(s * 1.05, -0.05, hip + 0.9), (s * 1.1, -0.25, hip + 0.05)], [0.25, 0.2], "shadow", 10)
        fo.ball((s * 1.1, -0.3, hip - 0.15), 0.24, "shadow", seg=10, rings=6)
        out += [up, fo]
    head = Joint("Head", (0, 0, hip + 1.95), "Torso")
    head.ball((0, 0, hip + 2.75), (0.72, 0.68, 0.8), "shadow", seg=16, rings=10)
    for i in range(7):  # เปลวเงาบนหัว
        a = math.radians(-150 + i * 50)
        x, y = math.sin(a), math.cos(a)
        head.curve([(x * 0.4, y * 0.4, hip + 3.3), (x * 0.7, y * 0.7 + 0.1, hip + 3.8), (x * 0.9 + 0.15, y * 0.9 + 0.3, min(H, hip + 4.2 + 0.2 * (i % 2)))], 0.2, 0.01, "shadow" if i % 2 else "shadowSmoke", 5, 6, 0.5, (x, y, 0))
    if kind == "shadowKnight":
        head.ball((0, 0.05, hip + 2.85), (0.78, 0.74, 0.78), "igBlack", seg=16, rings=10)
        head.plate([(0, 0.55), (0.12, 0.1), (0, -0.2), (-0.12, 0.1)], 0.12, "igRed", (0, -0.72, hip + 3.3), bevel=0.02)
    out.append(head)
    eyes = Joint("Eyes", (0, 0, hip + 1.95), "Head", neon="4FC3FF")
    for s in S:
        eyes.ball((s * 0.26, -0.62, hip + 2.75), (0.17, 0.06, 0.08), "shadowEye", (0, 0, -s * 0.25), 10, 6)
    out.append(eyes)
    # อาวุธ
    if kind == "spear":
        fo = [j for j in out if j.name == "ForeR"][0]
        w = Joint("Weapon", (-1.1, -0.3, hip - 0.15), "ForeR")
        w.tube([(-1.1, -0.3, 0.3), (-1.1, -0.3, 5.6)], [0.06, 0.05], "shadowD", 6)
        w.plate([(0, 0.9), (0.2, 0.3), (0, 0), (-0.2, 0.3)], 0.08, "shadowSmoke", (-1.1, -0.3, 5.5), bevel=0.02)
        out.append(w)
    else:
        fo = [j for j in out if j.name == "ForeR"][0]
        w = Joint("Weapon", (-1.1, -0.3, hip - 0.15), "ForeR")
        sword(w, (-1.1, -0.3, hip - 0.15), (0, -0.2, -1) if kind != "shadowKnight" else (0, -0.1, 1), 2.6)
        out.append(w)
    return out


# ---------------------------------------------------------------- Golden Dancer (6.7 studs)
def cha():
    r = humanoid(6.7, leg=0.46, bulk=0.88)
    H = r.H
    out = []
    legs = legs_pair(r, "under", boot="chaBoot", boot_top=r.knee * 0.95, thigh_col="under")
    for side, s in (("R", -1), ("L", 1)):
        sh = [j for j in legs if j.name == "Shin" + side][0]
        x = s * r.leg_x
        sh.lathe([(r.leg_r * 1.2, r.knee * 0.93), (r.leg_r * 1.2, r.knee * 1.02)], "gold", (x, 0, 0), n=12)
        lg = [j for j in legs if j.name == "Leg" + side][0]
        lg.lathe([(r.leg_r * 1.25, r.hip - 0.55), (r.leg_r * 1.3, r.hip - 0.1)], "armor", (x, 0, 0), n=12)  # เกราะต้นขา
    out += legs
    t = torso_base(r, "under")
    # เกราะอกสีขาวขอบทอง
    t.lathe([(r.torso_w * 1.06, r.hip + 0.25), (r.torso_w * 1.1, (r.hip + r.shoulder_z) / 2), (r.torso_w * 1.2, r.shoulder_z - 0.05), (r.torso_w * 0.85, r.shoulder_z + 0.2)], "armor", sy=0.76, n=24)
    t.lathe([(r.torso_w * 1.1, r.hip + 0.22), (r.torso_w * 1.1, r.hip + 0.32)], "gold", sy=0.78, n=24)
    t.plate([(0, r.shoulder_z - 0.05), (0.3, r.shoulder_z - 0.35), (0, r.shoulder_z - 0.75), (-0.3, r.shoulder_z - 0.35)], 0.06, "gold", (0, -r.torso_d * 1.22, 0), bevel=0.02)
    # กระโปรงเกราะสั้น
    t.lathe([(r.torso_w * 1.45, r.hip - 0.7), (r.torso_w * 1.25, r.hip + 0.1), (r.torso_w * 1.12, r.hip + 0.3)], "armor", sy=0.8, n=24, wave=lambda a, z: math.sin(a * 8) * 0.04)
    t.lathe([(r.torso_w * 1.47, r.hip - 0.72), (r.torso_w * 1.45, r.hip - 0.62)], "gold", sy=0.8, n=24)
    out.append(t)
    head = Joint("Head", (0, 0, r.neck), "Torso")
    neck(head, r, "skinCha")
    c, R = r.hc, r.HR
    face_base(head, c, R, "skinCha", "skinCha")
    mouth(head, c, R, "serious", dz=-0.5)
    brows(head, c, R, "chaHairD", dx=R[0] * 0.44, angry=False)
    cap(head, c, R, "chaHair", back=0.1, grow=0.08, drop=0.3)
    for i in range(11):
        a = math.radians(-110 + i * 22)
        x, y = math.sin(a), math.cos(a)
        if y < -0.5:
            continue
        head.curve([(x * R[0] * 0.6, y * R[1] * 0.6 + 0.08, c[2] + R[2] * 0.75), (x * (R[0] + 0.15), y * (R[1] + 0.15) + 0.08, c[2] + R[2] * 0.1),
                    (x * (R[0] + 0.1), y * (R[1] + 0.1) + 0.1, c[2] - R[2] * 0.7)], 0.2, 0.04, "chaHair" if i % 2 else "chaHairD", 8, 8, 0.5, (x, y, 0.1))
    for s, xx in ((-1, -0.35), (1, 0.3), (-1, 0.0)):  # ปรกหน้าผากแสก
        head.curve([(xx * 0.5, -R[1] * 0.3, c[2] + R[2] * 0.95), (xx, -R[1] * 0.95, c[2] + R[2] * 0.62), (xx + s * 0.15, -R[1] * 0.98, c[2] + R[2] * 0.32)], 0.17, 0.03, "chaHair", 6, 7, 0.45, (0, -1, 0))
    for s in S:
        head.curve([(s * R[0] * 0.8, -R[1] * 0.45, c[2] + R[2] * 0.55), (s * (R[0] + 0.08), -R[1] * 0.62, c[2]), (s * (R[0] + 0.0), -R[1] * 0.55, c[2] - R[2] * 0.75)], 0.14, 0.03, "chaHair", 6, 7, 0.45, (s, -0.5, 0))
    out.append(head)
    # หางม้าสูงยาวถึงกลางหลัง
    pony = Joint("Ponytail", (0, R[1] * 0.6, c[2] + R[2] * 0.75), "Head")
    pz = c[2] + R[2] * 0.8
    pony.ball((0, R[1] * 0.75, pz), 0.26, "chaHairD", seg=10, rings=6)
    for k, dx in enumerate((-0.25, 0, 0.25)):
        pony.curve([(dx * 0.3, R[1] * 0.8, pz), (dx * 1.2, R[1] + 0.55, pz + 0.35 - abs(dx)), (dx * 1.6, R[1] + 0.75, c[2] - 0.4), (dx * 1.4, R[1] + 0.55, r.shoulder_z - 1.4 - 0.2 * (k == 1))], 0.26, 0.03, "chaHair" if k != 1 else "chaHairD", 10, 8, 0.6, (1, 0, 0), 0.06)
    out.append(pony)
    eyes = Joint("Eyes", (0, 0, r.neck), "Head")
    anime_eyes(eyes, c, R, "chaEye", dx=R[0] * 0.44, w=0.23, h=0.29, lash="chaHairD")
    out.append(eyes)
    hands = {}
    for side, s in (("R", -1), ("L", 1)):
        up, fo, w = arm_chain(r, side, "armor", sleeve_end=0.5, skin="skinCha", hand="fist", lower_sleeve="under")
        # เกราะไหล่
        up.ball((s * (r.sx + 0.05), 0, r.shoulder_z + 0.05), (r.arm_r * 1.7, r.arm_r * 1.6, r.arm_r * 1.2), "armor", seg=12, rings=8)
        up.lathe([(r.arm_r * 1.72, -0.02), (r.arm_r * 1.72, 0.04)], "gold", (s * (r.sx + 0.05), 0, r.shoulder_z - r.arm_r * 1.0), n=12)
        # ถุงมือเกราะขาว
        fo.ball((w[0], -0.02, w[2] - 0.05), (r.arm_r * 1.0, r.arm_r * 1.0, r.arm_r * 0.6), "armor", seg=10, rings=6)
        hands[side] = (fo, w)
        out += [up, fo]
    fo, w = hands["R"]
    sw = Joint("Sword", (w[0], -0.1, w[2] - 0.3), "ForeR")
    sword(sw, (w[0], -0.12, w[2] - 0.3), (0.05, -0.1, -1), 1.9)
    out.append(sw)
    return out, r


# ---------------------------------------------------------------- build/picture ของชุดนี้ (พาเลตต์ใหญ่ขึ้น และท่าทางแบบลำดับชั้น)
# sculpt.build ใช้พาเลตต์ 8x8 = 64 สี แต่ชุดนี้มีสีมากกว่า จึงทำพาเลตต์ 16x16 ในสคริปต์นี้เอง (ไม่แก้ sculpt.py)
import bpy, bmesh
from mathutils import Matrix, Vector, Euler
GRID = 16


def _material_big(out):
    size = GRID * CELL
    img = bpy.data.images.new("HeroPaletteD", size, size)
    px = [1.0] * (size * size * 4)
    for i, name in enumerate(ORDER):
        h = PALETTE[name]
        rgb = [int(h[k:k + 2], 16) / 255 for k in (0, 2, 4)]
        cx, cy = i % GRID, i // GRID
        for y in range(cy * CELL, (cy + 1) * CELL):
            for x in range(cx * CELL, (cx + 1) * CELL):
                px[(y * size + x) * 4:(y * size + x) * 4 + 3] = rgb
    img.pixels = px
    img.filepath_raw, img.file_format = os.path.join(out, "heroes_batchD_palette.png"), "PNG"
    img.save()
    mat = bpy.data.materials.new("HeroPaletteD")
    nt = mat.node_tree
    b = nt.nodes.get("Principled BSDF")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image, t.interpolation = img, "Closest"
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.8
    nt.nodes.active = t
    return mat


PARENTS = {}


def build_d(figures, out):
    assert len(ORDER) <= GRID * GRID, len(ORDER)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mat = _material_big(out)
    made, info = {}, {}
    for fig, joints in figures.items():
        made[fig], info[fig] = [], {}
        PARENTS[fig] = {j.name: j.parent for j in joints}
        PIV = {j.name: j.pivot for j in joints}
        PARENTS[fig]["_piv"] = PIV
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
                    uv.data[l].uv = ((i % GRID + 0.5) / GRID, (i // GRID + 0.5) / GRID)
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
            info[fig][j.name] = dict(c=[-mid.x, mid.z, mid.y], pivot=[-j.pivot.x, j.pivot.z, j.pivot.y], parent=j.parent, neon=j.neon, tris=len(me.loop_triangles))
        for o in bpy.context.selected_objects:
            o.select_set(False)
        for o in made[fig]:
            o.select_set(True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(out, fig + ".glb"), export_format="GLB", use_selection=True, export_yup=True, export_apply=True)
        json.dump(info[fig], open(os.path.join(out, fig + ".json"), "w"), indent=1)
        zs = [v.z for j in joints for v in j.v]
        print(fig, sum(q["tris"] for q in info[fig].values()), "tris", "z", round(min(zs), 2), round(max(zs), 2))
    return made


def _rot(pivot, rot):
    return Matrix.Translation(pivot) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Translation(-Vector(pivot))


def world_mats(fig, pose, extra=None):
    """pose: {joint: (rx, ry, rz) radians} หมุนรอบ pivot ของข้อต่อนั้น แล้วลูกทุกชิ้นตามไปด้วย"""
    par = PARENTS[fig]
    piv = par["_piv"]
    cache = {}

    def world(n):
        if n in cache:
            return cache[n]
        local = Matrix()
        if n in pose:
            local = local @ _rot(piv[n], pose[n])
        if extra and n in extra:
            local = extra[n] @ local
        p = par.get(n)
        m = (world(p) @ local) if p else local
        cache[n] = m
        return m
    return {n: world(n) for n in piv}


def picture_d(made, fig, path, height, hide=(), pose=None, bg="2B2440", shift=None, cam_z=None, yaw2=-38):
    """หน้าตรง + สามส่วนสี่ แบบ picture() แต่ท่าทางส่งต่อจากพ่อไปลูก"""
    pose = dict(pose or {})
    extra = {}
    for n, v in (shift or {}).items():
        extra[n] = Matrix.Translation(v)
    wm = world_mats(fig, pose, extra)
    turn = {f"{fig}_{n}": m for n, m in wm.items()}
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
    for k, (x, yaw) in enumerate([(-height * 0.5, 0), (height * 0.5, math.radians(yaw2))]):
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
    cz = height * 0.5 if cam_z is None else cam_z
    cam.location, cam.rotation_euler = (0, -80, cz + 14), (math.radians(80), 0, 0)
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = 1400, 800
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for c in copies + [cam]:
        bpy.data.objects.remove(c)


# ---------------------------------------------------------------- ท่าทาง (องศา, แกน Blender: หน้า = -Y, ขวาของตัวละคร = -X)
def P(**kw):
    return {k: tuple(D(a) for a in v) for k, v in kw.items()}


def merge(*ds):
    o = {}
    for d in ds:
        o.update(d)
    return o


def offset_joints(joints, dx=0.0, dy=0.0, dz=0.0, prefix=""):
    out = []
    for j in joints:
        q = Joint(prefix + j.name, tuple(j.pivot + Vector((dx, dy, dz))), (prefix + j.parent) if j.parent else None, j.neon)
        q.v = [v + Vector((dx, dy, dz)) for v in j.v]
        q.f, q.c, q.s = list(j.f), list(j.c), list(j.s)
        out.append(q)
    return out


# รูปพรีวิว: (ชื่อไฟล์, figure, ซ่อน, ท่า, เลื่อน)
def looks():
    L = []
    SOL = ["ShadowA", "ShadowB", "ShadowC"]
    # ---- WallBreaker
    L.append(("WallBreaker_idle", "WallBreaker", [], merge(P(Torso=(5, 0, 0)), P(UpperR=(0, 0, -6), UpperL=(0, 0, 6))), None))
    L.append(("WallBreaker_Q", "WallBreaker", [], merge(P(Torso=(-14, 0, 0), Head=(-16, 0, 0)), P(UpperL=(-95, 0, 38), ForeL=(-95, 0, 0)), P(UpperR=(-20, 0, -62), ForeR=(-30, 0, 0))), None))
    L.append(("WallBreaker_E", "WallBreaker", [], merge(P(Torso=(32, 0, 0), Head=(-30, 0, 0), LegR=(-78, 0, 0), ShinR=(80, 0, 0), LegL=(18, 0, 0), ShinL=(55, 0, 0)),
                                         P(UpperR=(-35, 0, -10), ForeR=(-20, 0, 0)), P(UpperL=(25, 0, 14), ForeL=(-30, 0, 0))), {"Torso": (0, 0, -1.05)}))
    L.append(("WallBreaker_R", "ErenScene", [], P(Head=(-24, 0, 0), UpperR=(-15, 0, -62), UpperL=(-15, 0, 62), ForeR=(-25, 0, 0), ForeL=(-25, 0, 0)), None))
    # ---- SpikyAngler
    L.append(("SpikyAngler_idle", "SpikyAngler", ["AuraFist"], P(UpperR=(-8, 0, -8), ForeR=(-14, 0, 0), UpperL=(-8, 0, 8), ForeL=(-14, 0, 0)), None))
    L.append(("SpikyAngler_Q", "SpikyAngler", [], merge(P(Torso=(8, 0, -18), LegR=(-30, 0, 0), ShinL=(20, 0, 0)), P(UpperR=(-88, 0, 4), ForeR=(-4, 0, 0)), P(UpperL=(25, 0, 16), ForeL=(-40, 0, 0))), None))
    L.append(("SpikyAngler_E", "SpikyAngler", ["AuraFist"], merge(P(Torso=(6, 0, 10)), P(UpperR=(-84, 0, -6), ForeR=(-6, 0, 0)), P(UpperL=(-30, 0, 12), ForeL=(-60, 0, 0))), None))
    L.append(("SpikyAngler_R", "GonScene", [], P(UpperR=(-88, 0, 4), ForeR=(-4, 0, 0), UpperL=(-30, 0, 20), ForeL=(-50, 0, 0)), None))
    # ---- SilverAssassin
    L.append(("SilverAssassin_idle", "SilverAssassin", ["LightningReflex", "ClawR"], merge(P(Torso=(7, 0, 0), Head=(4, 0, 6)), P(UpperR=(4, 0, -4), ForeR=(-10, 0, 0)), P(UpperL=(4, 0, 4), ForeL=(-10, 0, 0))), None))
    L.append(("SilverAssassin_Q", "SilverAssassin", ["LightningReflex", "YoyoR", "YoyoL"], merge(P(Torso=(10, 0, -8)), P(UpperR=(-70, 0, -22), ForeR=(-30, 0, 0)), P(UpperL=(6, 0, 4), ForeL=(-10, 0, 0))), None))
    L.append(("SilverAssassin_E", "SilverAssassin", ["ClawR", "YoyoR", "YoyoL"], merge(P(Torso=(34, 0, 0), Head=(-22, 0, 0), LegR=(-48, 0, 0), ShinR=(30, 0, 0), LegL=(32, 0, 0), ShinL=(50, 0, 0)),
                                                                     P(UpperR=(55, 0, -8), ForeR=(-25, 0, 0)), P(UpperL=(-45, 0, 8), ForeL=(-60, 0, 0))), {"Torso": (0, 0, -0.35)}))
    L.append(("SilverAssassin_R", "SilverAssassin", ["ClawR", "YoyoR", "YoyoL"], merge(P(Head=(-6, 0, 0)), P(UpperR=(-8, 0, -34), ForeR=(-10, 0, 0)), P(UpperL=(-8, 0, 34), ForeL=(-10, 0, 0))), None))
    # ---- ShadowSovereign
    L.append(("ShadowSovereign_idle", "ShadowSovereign", ["EyesGlow"], P(UpperR=(-4, 0, -5), UpperL=(-4, 0, 5)), None))
    L.append(("ShadowSovereign_Q", "ShadowSovereign", ["Eyes"], merge(P(Torso=(6, 0, -28), LegR=(-28, 0, 0), LegL=(22, 0, 0), ShinL=(25, 0, 0)),
                                                          P(UpperR=(-60, 0, -40), ForeR=(-55, 0, 0)), P(UpperL=(-50, 0, 45), ForeL=(-60, 0, 0))), None))
    L.append(("ShadowSovereign_E", "JinwooScene", ["Eyes", "ShadowC"], merge(P(Head=(18, 0, 0)), P(UpperR=(-20, 0, -10), ForeR=(-125, 0, 0)), P(UpperL=(-4, 0, 5))), None))
    L.append(("ShadowSovereign_R", "JinwooScene", ["Eyes", "ShadowC"], merge(P(UpperR=(-86, 0, -4), ForeR=(-6, 0, 0)), P(UpperL=(-10, 0, 40), ForeL=(-20, 0, 0))), None))
    # ---- Golden Dancer
    L.append(("GoldenDancer_idle", "GoldenDancer", [], P(UpperR=(-6, 0, -6), UpperL=(-2, 0, 4)), None))
    L.append(("GoldenDancer_Q", "GoldenDancer", [], merge(P(Torso=(0, 0, 38), Head=(0, 0, -20)), P(UpperR=(-60, 0, -70), ForeR=(-20, 0, 0)), P(UpperL=(-20, 0, 30), ForeL=(-30, 0, 0))), None))
    L.append(("GoldenDancer_E", "GoldenDancer", [], merge(P(Torso=(26, 0, 0), Head=(-16, 0, 0), LegR=(-42, 0, 0), ShinR=(20, 0, 0), LegL=(30, 0, 0), ShinL=(40, 0, 0)),
                                                 P(UpperR=(40, 0, -6), ForeR=(-20, 0, 0)), P(UpperL=(-45, 0, 8), ForeL=(-50, 0, 0))), {"Torso": (0, 0, -0.3)}))
    L.append(("GoldenDancer_R", "GoldenDancer", [], merge(P(Torso=(14, 0, 0)), P(UpperR=(-150, 0, -10), ForeR=(-25, 0, 0)), P(UpperL=(-40, 0, 20), ForeL=(-40, 0, 0))), None))
    return L


HEIGHT = {"WallBreaker": 6.6, "SpikyAngler": 5.6, "SilverAssassin": 5.6, "ShadowSovereign": 7.0, "GoldenDancer": 6.7, "ErenScene": 15.0, "GonScene": 9.0, "JinwooScene": 12.0}


def figures():
    F = {}
    F["WallBreaker"] = wallbreaker()[0]
    F["WallBreaker_GiantForm"] = attack_giant()
    # ยักษ์กำแพง 3 ท่าเดิน วางเรียงกันในไฟล์เดียว
    F["WallBreaker_WallColossus"] = offset_joints(wall_giant(0), -4.2, 0, 0, "WalkA") + offset_joints(wall_giant(1), 0, 0, 0, "WalkB") + offset_joints(wall_giant(2), 4.2, 0, 0, "WalkC")
    F["SpikyAngler"] = spikyangler()[0]
    F["SpikyAngler_Adult"] = spikyangler_adult()
    F["SilverAssassin"] = silverassassin()[0]
    F["ShadowSovereign"] = shadowsovereign()[0]
    F["ShadowSovereign_ShadowSoldier"] = shadow_soldier("spear")
    F["ShadowSovereign_ShadowKnight"] = shadow_soldier("shadowKnight")
    F["GoldenDancer"] = cha()[0]
    # ฉากคัตซีน R (ใช้เรนเดอร์พรีวิวเท่านั้น ไม่ export)
    F["ErenScene"] = offset_joints(attack_giant(), 0, 1.2, 0) + offset_joints(wallbreaker()[0], -3.6, -2.6, 0, "Mini")
    F["GonScene"] = spikyangler_adult()
    sol = []
    sol += offset_joints(shadow_soldier("spear"), -4.3, 1.8, 0, "ShadowA")
    sol += offset_joints(shadow_soldier("sword"), 4.3, 1.8, 0, "ShadowB")
    sol += offset_joints(shadow_soldier("shadowKnight"), 0.0, 3.6, 0, "ShadowC")
    F["JinwooScene"] = shadowsovereign()[0] + sol
    return F


EXPORT = ["WallBreaker", "WallBreaker_GiantForm", "WallBreaker_WallColossus", "SpikyAngler", "SpikyAngler_Adult", "SilverAssassin", "ShadowSovereign", "ShadowSovereign_ShadowSoldier", "ShadowSovereign_ShadowKnight", "GoldenDancer"]

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    out, pics = a[0], a[1]
    os.makedirs(out, exist_ok=True)
    os.makedirs(pics, exist_ok=True)
    F = figures()
    made = build_d(F, out)
    for f in F:
        if f not in EXPORT:
            os.remove(os.path.join(out, f + ".glb"))
            os.remove(os.path.join(out, f + ".json"))
    only = os.environ.get("BATCHD_LOOKS")
    for name, fig, hide, pose, shift in looks():
        if not only or name in only.split(","):
            picture_d(made, fig, os.path.join(pics, name + ".png"), HEIGHT[fig], hide, pose, shift=shift)
    for f, h in (("WallBreaker_WallColossus", 18.0), ("ShadowSovereign_ShadowSoldier", 6.5), ("ShadowSovereign_ShadowKnight", 6.8), ("WallBreaker_GiantForm", 15.0), ("SpikyAngler_Adult", 9.0)):
        if not only or f in only.split(","):
            picture_d(made, f, os.path.join(pics, f + ".png"), h)
