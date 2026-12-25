"""Batch B: StarDelinquent (+Phantom Fighter), GoldenNightLord (+Frozen Time), SpottedSurgeon, HauntedSwordsman (+GuardianSpirit), PolearmFighter. New heroes batch 1.
blender --background -noaudio --python src/Blender/build_heroes_batchB.py -- <out folder> <preview folder> [Hero ...]
โมเดลฮีโร่ใหม่ชุด B แบบ cel "Zero-Neon" ใช้ชุดเครื่องมือ sculpt.py เดิม แยกชิ้นตามข้อต่อเพื่อให้จัดท่าได้
ระบบพิกัด: Z ขึ้น, หน้าตัวละครหันไปทาง -Y, แขนขวาของตัวละครอยู่ฝั่ง -X (เหมือน build_stage2.py)"""
import math, os, sys, shutil, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

for n, h in dict(
    # ใช้ร่วมกัน
    white="F4F1EC", snow="FAFDFF", black="14121A", ink="1A1722", grey="9A9AA6", silver="C9CED6", steel="7C8294",
    gold="E2B53E", goldD="A8801F", brown="7A5230", brownD="553720",
    # StarDelinquent
    jotCoat="232C4A", jotCoatD="171D33", jotCap="1F2740", jotHair="17171B", jotSkin="E8BE98", jotSkinD="C99A76",
    jotShirt="2E4A3C", jotShirtD="203529", spPurple="6A4BB5", spPurpleD="4A3288", spSkin="8C6AD0",
    eyeBlue="3E6FA8",
    # GoldenNightLord
    dioHair="E8C24A", dioHairD="C49A2C", dioSkin="EAD9C4", dioSkinD="CDB59C", dioTank="E0A030", dioTankD="B87E1E",
    dioJacket="E8B840", dioPants="E08A2A", dioKnee="3E8A4A", dioBoot="D8A030", twGold="D9B43A", twGoldD="A8862A",
    twDark="2A2730", twMask="1E1B24", knife="C9CED6", knifeD="8E95A2", roller="D8B62E", rollerD="5A5A62", rollerDrum="8C8F98",
    eyeAmber="C8902A",
    # SpottedSurgeon
    lawHat="EFEFEA", lawSpot="1A1A1A", lawHair="1C1A20", lawSkin="D9A97E", lawSkinD="B98A62", lawHood="E3B72A",
    lawHoodD="B8901A", lawJeans="26304A", lawJeansD="1A2236", lawSpotB="4A5A86", longBladeFur="E6DDF0", longBladeFurD="B9A6D8",
    longBlade="2A2433", bladeRed="B8282E", bladeWrap="EDEAE2", bladeGuard="3A3540", room="8FD3FF", roomLine="D8F1FF", tattoo="1A1A1A", dark="5A4A50",
    # HauntedSwordsman
    yuHair="1A1A1E", yuSkin="E8D3C0", yuSkinD="C9AE9A", yuDark="6B6070", yuShirt="E8E6E0", yuShirtD="C9C6BE",
    yuPants="23283A", guardian="D8D6CF", guardianD="A9A7A0", guardianMouth="5A2030", teeth="F4F1E6", ring="D8DCE6",
    # PolearmFighter
    makiHair="2E4A3A", makiHairD="1F3428", makiSkin="F0CBA8", makiSkinD="CDA585", makiUni="2A2F45", makiUniD="1C2030",
    staff="23232B", staffD="3A3A46", chain="8C8F98", ssk="D9DCE4", sskD="9AA0AE", burn="A8746A", burnD="8A544C",
    glass="2A2A30", lens="CFE3F0",
).items():
    color(n, h)

pi = math.pi
S = (-1, 1)
D = math.radians


def V(p):
    return Vector(p)


# ---------------------------------------------------------------- ตัวช่วยสำหรับใบหน้า (วางของบนผิวหัวทรงรี)
class HeadShape:
    def __init__(self, c, r):
        self.c, self.r = V(c), r

    def surf(self, x, z, out=0.0):
        """จุดบนผิวหน้าด้านหน้า (-Y) ที่ตำแหน่ง (x, z) ยื่นออกมาอีก out"""
        cx, cy, cz = self.c
        rx, ry, rz = self.r
        k = 1 - ((x - cx) / rx) ** 2 - ((z - cz) / rz) ** 2
        return cy - ry * math.sqrt(max(0.04, k)) - out

    def back(self, x, z, out=0.0):
        return 2 * self.c.y - self.surf(x, z, -out)

    def side(self, s, y, z, out=0.0):
        cx, cy, cz = self.c
        rx, ry, rz = self.r
        k = 1 - ((y - cy) / ry) ** 2 - ((z - cz) / rz) ** 2
        return cx + s * (rx * math.sqrt(max(0.04, k)) + out)


def eyes(j, hs, iris, dx, z, w=0.2, h=0.3, tilt=0.0, lash="ink", sharp=0.0, pupil="ink"):
    """ตาอนิเมะ: ขอบตาเข้ม ตาขาว ม่านตา รูม่านตา และแสงสะท้อน"""
    for s in S:
        x = hs.c.x + s * dx
        y = hs.surf(x, z)
        t = (0, s * (tilt + sharp), -s * tilt)
        j.ball((x, y + 0.02, z), (w * 1.12, 0.06, h * 1.12), lash, t, 16, 8)
        j.ball((x, y - 0.015, z - h * 0.04), (w * 0.98, 0.06, h * 0.9), "snow", t, 16, 8)
        j.ball((x, y - 0.05, z - h * 0.02), (w * 0.66, 0.05, h * 0.86), iris, t, 14, 8)
        j.ball((x, y - 0.075, z - h * 0.02), (w * 0.3, 0.04, h * 0.55), pupil, t, 10, 6)
        j.ball((x - s * w * 0.25, y - 0.1, z + h * 0.38), (w * 0.2, 0.03, w * 0.2), "snow", seg=8, rings=6)


def brows(j, hs, col, dx, z, w=0.26, t=0.05, ang=0.0, thick=1.0):
    for s in S:
        x = hs.c.x + s * dx
        y = hs.surf(x, z, 0.01)
        j.ball((x, y, z), (w, 0.05, t * thick), col, (0, 0, -s * ang), 10, 6)


def mouth(j, hs, col, z, w=0.16, smile=0.0, open_=False):
    cx = hs.c.x
    pts = [(cx - w, 0, z + smile), (cx, 0, z), (cx + w, 0, z + smile)]
    q = [(x, hs.surf(x, zz, 0.012), zz) for x, _, zz in pts]
    if open_:
        j.ball((cx, hs.surf(cx, z, -0.01), z - 0.03), (w * 0.9, 0.05, w * 0.7), col, seg=10, rings=6)
    else:
        j.curve(q, 0.025, 0.025, col, 6, 6)


def nose(j, hs, col, z):
    x = hs.c.x
    j.ball((x, hs.surf(x, z, -0.02), z), (0.06, 0.07, 0.06), col, seg=8, rings=6)


def ears(j, hs, col):
    for s in S:
        z = hs.c.z - 0.05
        j.ball((hs.side(s, hs.c.y + 0.05, z, -0.02), hs.c.y + 0.05, z), (0.08, 0.16, 0.22), col, seg=10, rings=6)


def hand(j, at, s, col, kind="fist", d=(0, 0, -1), size=1.0):
    """มือ: fist กำหมัด, open กางมือ, point ชี้นิ้ว, two ชี้นิ้วชี้+กลาง, pocket ไม่ใช้ (ซ่อนในกระเป๋า)"""
    at = V(at)
    d = V(d).normalized()
    k = size
    if kind == "fist":
        j.ball(at + d * 0.12 * k, (0.26 * k, 0.24 * k, 0.27 * k), col, seg=12, rings=8)
        return
    j.ball(at + d * 0.1 * k, (0.22 * k, 0.13 * k, 0.24 * k), col, seg=12, rings=8)
    side = d.cross(V((0, 1, 0)))
    if side.length < 0.1:
        side = d.cross(V((1, 0, 0)))
    side.normalize()
    if kind in ("point", "two"):
        n = 1 if kind == "point" else 2
        for i in range(n):
            o = side * ((i - (n - 1) / 2) * 0.11 * k)
            j.tube([at + d * 0.22 * k + o, at + d * 0.62 * k + o], [0.055 * k, 0.045 * k], col, 7)
        j.ball(at + d * 0.2 * k - side * 0.0 + V((0, -0.12 * k, 0)), (0.16 * k, 0.1 * k, 0.14 * k), col, seg=8, rings=6)
    else:  # open
        for i in range(4):
            o = side * ((i - 1.5) * 0.1 * k)
            j.tube([at + d * 0.22 * k + o, at + d * (0.56 - abs(i - 1.5) * 0.05) * k + o], [0.05 * k, 0.04 * k], col, 7)
        j.tube([at + d * 0.08 * k - side * s * 0.18 * k, at + d * 0.25 * k - side * s * 0.36 * k], [0.06 * k, 0.045 * k], col, 7)


def ring_frame(j, at, R, thick, col, n=20):
    """ขอบแว่นทรงกลมบาง เปิดตรงกลาง มองเห็นตาด้านในได้ (หันหน้าไปทาง -Y)"""
    at = V(at)
    pts = [at + V((math.cos(2 * pi * i / n) * R, 0, math.sin(2 * pi * i / n) * R)) for i in range(n + 1)]
    return j.tube(pts, [thick] * (n + 1), col, 5)


def heart(j, at, size, col, rot=(0, 0, 0), depth=0.08):
    """หัวใจแบน หันหน้าไปทาง -Y"""
    pts = []
    for i in range(28):
        t = 2 * pi * i / 28
        x = 16 * math.sin(t) ** 3
        z = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((x * size / 16, z * size / 16))
    return j.plate(pts, depth, col, at, rot, min(0.03, depth * 0.3))


# ---------------------------------------------------------------- โครงคนแบบจิบิ ~3 หัว
class Fig:
    """สัดส่วนตัวละคร: H = ความสูงถึงยอดหัว (ไม่รวมผม/หมวกที่ชี้ขึ้น)"""

    def __init__(self, prefix, H, slim=1.0, shoulder=1.0, heads=3.0):
        self.p, self.H = prefix, H
        hh = H / heads  # ความสูงหัว
        self.hh = hh
        self.top = H
        self.chin = H - hh
        self.hc = (0, 0, self.chin + hh * 0.47)
        self.hr = (hh * 0.47, hh * 0.43, hh * 0.49)
        self.neck = self.chin - hh * 0.02
        self.sho = self.neck - hh * 0.16
        self.hip = H * 0.40
        self.knee = H * 0.215
        self.slim, self.shoulder = slim, shoulder

    def n(self, name):
        return self.p + name


def humanoid(F, skin, sleeve, pants, shoe, torso_col=None, leg_r=0.36, arm_r=0.27, boot_h=0.0, hand_kind=("fist", "fist"),
             hands=True, leg_spread=1.0, shoe_col2=None):
    """สร้าง Legs, Torso, Head, UpperR/L, ForeR/L พื้นฐาน คืน dict ของ joint"""
    H, hh, sl = F.H, F.hh, F.slim
    J = {}
    legs = Joint(F.n("Legs"), (0, 0, F.hip))
    for s, nm in ((-1, "LegR"), (1, "LegL")):
        x = s * 0.42 * sl * leg_spread
        legs.tube([(x, 0, F.hip + 0.25), (x * 1.05, 0, F.knee), (x * 1.08, 0.02, boot_h + 0.12)], [leg_r * sl * 1.05, leg_r * sl * 0.92, leg_r * sl * 0.8], pants, 14)
        if boot_h > 0:
            legs.tube([(x * 1.08, 0.02, boot_h + 0.2), (x * 1.08, 0.02, 0.12)], [leg_r * sl * 0.95, leg_r * sl * 0.9], shoe, 14)
        legs.ball((x * 1.08, -0.2, 0.17), (leg_r * sl * 0.95, leg_r * sl * 1.75, 0.19), shoe, seg=14, rings=8)
    J["Legs"] = legs
    torso_col = torso_col or sleeve
    t = Joint(F.n("Torso"), (0, 0, F.hip))
    w = sl
    t.lathe([(0.62 * w, F.hip - 0.25), (0.66 * w, F.hip + 0.1), (0.62 * w, (F.hip + F.sho) / 2), (0.74 * w * F.shoulder, F.sho - 0.15),
             (0.7 * w * F.shoulder, F.sho + 0.05), (0.36 * w, F.neck + 0.02), (0.2 * w, F.neck + 0.05)], torso_col, sx=1.15, sy=0.78, n=24)
    t.tube([(0, 0, F.neck - 0.1), (0, 0, F.chin + 0.2)], [0.2 * w, 0.19 * w], skin, 10)
    J["Torso"] = t
    head = Joint(F.n("Head"), (0, 0, F.chin), F.n("Torso"))
    hs = HeadShape(F.hc, F.hr)
    head.ball(F.hc, F.hr, skin, seg=26, rings=16)
    ears(head, hs, skin)
    J["Head"] = head
    F.hs = hs
    sw = 0.78 * w * F.shoulder
    for s, nm, hk in ((-1, "R", hand_kind[0]), (1, "L", hand_kind[1])):
        sx = s * sw
        elb = (s * (sw + 0.16), 0.0, F.sho - hh * 0.62)
        wri = (s * (sw + 0.26), -0.02, F.sho - hh * 1.2)
        up = Joint(F.n("Upper" + nm), (sx, 0, F.sho), F.n("Torso"))
        up.ball((sx, 0, F.sho - 0.02), arm_r * sl * 1.25, sleeve, seg=12, rings=8)
        up.tube([(sx, 0, F.sho), elb], [arm_r * sl * 1.1, arm_r * sl * 0.95], sleeve, 12)
        fo = Joint(F.n("Fore" + nm), elb, F.n("Upper" + nm))
        fo.ball(elb, arm_r * sl * 0.98, sleeve, seg=12, rings=8)
        fo.tube([elb, wri], [arm_r * sl * 0.95, arm_r * sl * 0.78], sleeve, 12)
        if hands and hk != "none":
            hand(fo, wri, s, skin, hk, (s * 0.1, -0.02, -1), size=sl * 1.05)
        J["Upper" + nm] = up
        J["Fore" + nm] = fo
        F.__dict__["elb" + nm] = V(elb)
        F.__dict__["wri" + nm] = V(wri)
        F.__dict__["sho" + nm] = V((sx, 0, F.sho))
    return J


# ---------------------------------------------------------------- StarDelinquent
def stardelinquent():
    F = Fig("", 6.75, slim=1.12, shoulder=1.22, heads=3.0)
    J = humanoid(F, "jotSkin", "jotCoat", "jotCoat", "black", torso_col="jotCoat", leg_r=0.4, arm_r=0.3,
                 hand_kind=("none", "none"))
    H, hh = F.H, F.hh
    T, Hd = J["Torso"], J["Head"]
    hs = F.hs
    # เสื้อโค้ทยาวถึงเข่า ผ่าหน้า มีคอตั้ง
    coat = Joint("Coat", (0, 0, F.hip), "Torso")
    coat.lathe([(0.98, 1.25), (0.94, 2.2), (0.86, F.hip + 0.3), (0.8, F.sho - 0.3), (0.96, F.sho + 0.02), (0.5, F.neck + 0.05)],
               "jotCoat", sx=1.12, sy=0.86, n=28, a0=22, a1=338, thick=0.08)
    for s in S:  # ปกเสื้อโค้ท
        coat.plate([(s * 0.12, F.neck + 0.02), (s * 0.62, F.sho - 0.05), (s * 0.42, F.sho - 0.75), (s * 0.1, F.hip + 0.75)], 0.08, "jotCoatD",
                   (0, -0.66, 0), (0.12, 0, 0), 0.02)
    coat.lathe([(0.4, F.neck - 0.08), (0.46, F.neck + 0.22), (0.42, F.neck + 0.3)], "jotCoat", sx=1.05, sy=0.95, n=18)  # คอตั้ง
    # เสื้อในสีเขียวเข้มโผล่ตรงหน้าอก
    T.plate([(-0.3, F.neck - 0.02), (0.3, F.neck - 0.02), (0.22, F.sho - 0.9), (0, F.sho - 1.1), (-0.22, F.sho - 0.9)], 0.06, "jotShirt", (0, -0.6, 0))
    # โซ่ทองคล้องปก
    for i in range(9):
        a = pi * (0.15 + 0.7 * i / 8)
        x = -math.cos(a) * 0.62
        z = F.sho - 0.25 - math.sin(a) * 0.42
        coat.ball((x, -0.7 - math.sin(a) * 0.04, z), 0.065, "gold", seg=8, rings=6)
    # เข็มขัด
    T.lathe([(0.8, F.hip - 0.02), (0.83, F.hip + 0.02), (0.83, F.hip + 0.2), (0.8, F.hip + 0.24)], "jotCoatD", sx=1.12, sy=0.86, n=26)
    T.box((0, -0.72, F.hip + 0.11), (0.26, 0.08, 0.2), "gold", bevel=0.03)
    # กระเป๋าโค้ทสองข้าง (มือล้วงอยู่)
    for s in S:
        coat.plate([(s * 0.52, F.hip + 0.05), (s * 0.92, F.hip - 0.02), (s * 0.9, F.hip - 0.22), (s * 0.5, F.hip - 0.16)], 0.06, "jotCoatD",
                   (0, -0.66, 0), (0, 0, 0), 0.02)
    # แขนเสื้อโค้ท + มือซุกกระเป๋า: ปลายแขนหายเข้าไปในกระเป๋า
    for nm, s in (("R", -1), ("L", 1)):
        fo = J["Fore" + nm]
        w = fo.v  # ปลายแขน
        wr = F.__dict__["wri" + nm]
        fo.tube([wr, (wr.x + s * 0.02, -0.3, wr.z - 0.3), (s * 0.8, -0.72, F.hip + 0.12)], [0.3, 0.28, 0.25], "jotCoat", 12)
        fo.ball((s * 0.8, -0.74, F.hip + 0.1), (0.27, 0.2, 0.22), "jotCoat", seg=10, rings=6)
    # ใบหน้า: ตาฟ้า คม คิ้วหนา
    eyes(Hd, hs, "eyeBlue", 0.4, hs.c.z + 0.02, 0.2, 0.27, tilt=0.12)
    brows(Hd, hs, "jotHair", 0.42, hs.c.z + 0.42, 0.3, 0.075, ang=-0.18, thick=1.2)
    nose(Hd, hs, "jotSkinD", hs.c.z - 0.22)
    mouth(Hd, hs, "jotSkinD", hs.c.z - 0.5, 0.16, -0.02)
    # หมวกแก๊ปติดผม
    cap = Joint("Cap", (0, 0, F.chin), "Head")
    cz = hs.c.z + 0.28
    cap.ball((0, 0.05, cz + 0.25), (hs.r[0] * 1.1, hs.r[1] * 1.12, hs.r[2] * 0.86), "jotCap", seg=26, rings=12)
    cap.lathe([(0.2, 0), (hs.r[0] * 1.25, -0.02), (hs.r[0] * 1.3, -0.1), (0.2, -0.12)], "jotCap", (0, -0.35, cz - 0.08), sy=0.9, n=24, a0=-78, a1=78)
    # ตราฝ่ามือสีทองด้านหน้าหมวก
    fy = -hs.r[1] * 1.12 - 0.02
    cap.ball((0, fy + 0.02, cz + 0.42), (0.2, 0.05, 0.17), "gold", seg=10, rings=6)
    for i, dx in enumerate((-0.15, -0.05, 0.05, 0.15)):
        cap.tube([(dx, fy, cz + 0.5), (dx * 1.1, fy - 0.01, cz + 0.5 + (0.2 if i in (1, 2) else 0.15))], [0.035, 0.025], "gold", 6)
    cap.tube([(-0.17, fy, cz + 0.36), (-0.3, fy, cz + 0.46)], [0.04, 0.03], "gold", 6)
    # ผมดำโผล่ด้านหลังหมวกและข้างแก้ม
    for i in range(7):
        a = math.radians(-60 + i * 20)
        x, y = math.sin(a), math.cos(a)
        Hd.curve([(x * 0.7, y * 0.7 + 0.1, cz + 0.1), (x * 1.15, y * 1.15 + 0.1, cz - 0.35), (x * 1.2, y * 1.25 + 0.1, cz - 0.95 - (i % 2) * 0.2)],
                 0.2, 0.03, "jotHair", 7, 7, 0.6, (x, y, 0))
    for s in S:
        Hd.curve([(s * 0.95, -0.35, cz + 0.1), (s * 1.12, -0.5, cz - 0.4), (s * 1.02, -0.55, cz - 0.85)], 0.16, 0.03, "jotHair", 6, 7, 0.6)
    # โซ่ทองห้อยด้านซ้ายของหมวก (+X)
    for i in range(6):
        cap.ball((hs.r[0] * 1.08 + 0.02, -0.45, cz - 0.05 - i * 0.13), (0.05, 0.035, 0.065), "gold", seg=8, rings=6)
    out = [J["Legs"], T, Hd, cap, coat, J["UpperR"], J["ForeR"], J["UpperL"], J["ForeL"]]
    for nm, s_, kind in (("R", -1, "two"), ("L", 1, "fist")):
        up = Joint("Upper" + nm + "Alt", J["Upper" + nm].pivot, "Torso")
        fo = Joint("Fore" + nm + "Alt", J["Fore" + nm].pivot, "Upper" + nm + "Alt")
        sh, el, wr = F.__dict__["sho" + nm], F.__dict__["elb" + nm], F.__dict__["wri" + nm]
        up.ball((sh.x, 0, sh.z - 0.02), 0.3 * 1.12 * 1.25, "jotCoat", seg=12, rings=8)
        up.tube([sh, el], [0.3 * 1.12 * 1.1, 0.3 * 1.12 * 0.95], "jotCoat", 12)
        fo.ball(el, 0.3 * 1.12 * 0.98, "jotCoat", seg=12, rings=8)
        fo.tube([el, wr], [0.3 * 1.12 * 0.95, 0.3 * 1.12 * 0.8], "jotCoat", 12)
        hand(fo, wr, s_, "jotSkin", kind, (s_ * 0.1, -0.02, -1), size=1.12 * 1.05)
        out += [up, fo]
    out += star_platinum()
    scale_all(out, 7.2 / 7.04)
    return out, F


def star_platinum():
    """Phantom Fighter: ตัวกล้ามสีม่วง ผมยาวดำลอย ผ้าคาดหัวทอง ถุงมือน้ำตาล เกราะไหล่"""
    P = "SP_"
    F = Fig(P, 7.2, slim=1.35, shoulder=1.55, heads=3.3)
    ox = 3.3  # ยืนข้างหลังนักเลงหมวกดาวทางซ้าย (+X) และถอยไปหลัง
    oy = 2.4
    J = humanoid(F, "spSkin", "spPurple", "spPurple", "spPurpleD", torso_col="spPurple", leg_r=0.42, arm_r=0.36,
                 hand_kind=("fist", "fist"), boot_h=0.55)
    T, Hd, L = J["Torso"], J["Head"], J["Legs"]
    hs = F.hs
    # กล้ามอก / หน้าท้อง
    for s in S:
        T.ball((s * 0.42, -0.62, F.sho - 0.55), (0.46, 0.25, 0.36), "spPurple", seg=12, rings=8)
    for z in (F.hip + 0.75, F.hip + 0.35):
        for s in S:
            T.ball((s * 0.22, -0.55, z), (0.2, 0.16, 0.17), "spPurple", seg=10, rings=6)
    # กางเกงรัดมีผ้าคาดเอว และรองเท้าบูท
    T.lathe([(0.95, F.hip - 0.35), (1.0, F.hip - 0.25), (1.0, F.hip + 0.05), (0.95, F.hip + 0.12)], "gold", sx=1.1, sy=0.8, n=24)
    for s in S:
        L.lathe([(0.5, 0.5), (0.56, 0.62), (0.5, 0.74)], "gold", (s * 0.42 * 1.35, 0, 0), n=14)
    # เกราะไหล่
    for nm, s in (("R", -1), ("L", 1)):
        up = J["Upper" + nm]
        sh = F.__dict__["sho" + nm]
        up.ball((sh.x + s * 0.12, 0, sh.z + 0.12), (0.62, 0.58, 0.42), "gold", seg=14, rings=8)
        up.ball((sh.x + s * 0.12, 0, sh.z + 0.12), (0.5, 0.46, 0.36), "spPurpleD", seg=14, rings=8)
        fo = J["Fore" + nm]
        wr = F.__dict__["wri" + nm]
        fo.lathe([(0.36, -0.12), (0.4, 0.0), (0.36, 0.12)], "gold", (wr.x, wr.y, wr.z + 0.18), n=12)  # กำไลข้อมือ
        # ถุงมือน้ำตาล
        fo.ball(wr + V((s * 0.03, -0.02, -0.3)), (0.4, 0.36, 0.4), "brown", seg=12, rings=8)
    # ใบหน้าคม ตาเรียว
    eyes(Hd, hs, "spPurpleD", 0.36, hs.c.z + 0.02, 0.19, 0.2, tilt=0.25)
    brows(Hd, hs, "jotHair", 0.38, hs.c.z + 0.34, 0.28, 0.06, ang=-0.3)
    mouth(Hd, hs, "spPurpleD", hs.c.z - 0.48, 0.18, -0.03)
    # ผ้าคาดหัวทอง + ผมยาวดำลอยขึ้น
    hb = Joint(P + "Hair", (0, 0, F.chin), P + "Head")
    cz = hs.c.z + 0.2
    hb.lathe([(hs.r[0] * 1.02, cz - 0.1), (hs.r[0] * 1.1, cz), (hs.r[0] * 1.1, cz + 0.26), (hs.r[0] * 1.0, cz + 0.36)], "gold", sx=1.0, sy=0.95, n=22)
    hb.ball((0, 0.1, cz + 0.55), (hs.r[0] * 1.02, hs.r[1] * 1.02, hs.r[2] * 0.75), "jotHair", seg=20, rings=10)
    for i in range(11):
        a = math.radians(-150 + i * 30)
        x, y = math.sin(a), math.cos(a)
        if y < -0.6:
            continue
        hb.curve([(x * 0.6, y * 0.6 + 0.1, cz + 0.8), (x * 1.2, y * 1.2 + 0.5, cz + 1.3), (x * 1.5 + 0.3, y * 1.6 + 1.2, cz + 1.9 + (i % 3) * 0.25),
                  (x * 1.6 + 0.6, y * 1.8 + 1.9, cz + 1.4 + (i % 2) * 0.5)], 0.24, 0.03, "jotHair", 9, 7, 0.55, (x, y, 0.2))
    for s in S:  # ปอยผมข้างหน้า
        hb.curve([(s * 0.5, -0.6, cz + 0.35), (s * 0.85, -0.95, cz + 0.1), (s * 0.95, -1.0, cz - 0.5)], 0.14, 0.02, "jotHair", 6, 6, 0.5)
    js = [L, T, Hd, hb, J["UpperR"], J["ForeR"], J["UpperL"], J["ForeL"]]
    for j in js:
        j.v = [v + V((ox, oy, 0)) for v in j.v]
        j.pivot = j.pivot + V((ox, oy, 0))
    return js




# ---------------------------------------------------------------- GoldenNightLord
def goldennightlord():
    F = Fig("", 6.55, slim=1.08, shoulder=1.18, heads=3.0)
    J = humanoid(F, "dioSkin", "dioSkin", "dioPants", "dioBoot", torso_col="dioTank", leg_r=0.38, arm_r=0.27,
                 hand_kind=("fist", "fist"), boot_h=0.75)
    T, Hd, L = J["Torso"], J["Head"], J["Legs"]
    hs = F.hs
    hh = F.hh
    # สายคาดรูปหัวใจที่อก และกางเกง
    for s in S:
        T.tube([(s * 0.62, -0.2, F.sho + 0.02), (s * 0.5, -0.62, F.sho - 0.5), (s * 0.1, -0.66, F.sho - 0.95)], [0.07, 0.07, 0.07], "gold", 6)
    heart(T, (0, -0.7, F.sho - 1.0), 0.2, "gold")
    T.lathe([(0.74, F.hip - 0.05), (0.78, F.hip), (0.78, F.hip + 0.2), (0.74, F.hip + 0.25)], "goldD", sx=1.15, sy=0.8, n=24)
    heart(T, (0, -0.66, F.hip + 0.1), 0.17, "gold")
    # สนับเข่าสีเขียว
    for s in S:
        x = s * 0.42 * 1.08
        L.ball((x * 1.05, -0.3, F.knee), (0.4, 0.22, 0.36), "dioKnee", seg=12, rings=8)
    # เสื้อคลุมตัวสั้นสีเหลือง เปิดหน้า มีปกตั้ง
    jk = Joint("Jacket", (0, 0, F.hip), "Torso")
    jk.lathe([(0.98, F.hip + 0.35), (0.92, F.hip + 0.9), (0.86, F.sho - 0.3), (1.02, F.sho + 0.05), (0.55, F.neck + 0.06)],
             "dioJacket", sx=1.12, sy=0.86, n=26, a0=40, a1=320, thick=0.08)
    jk.lathe([(0.42, F.neck - 0.1), (0.52, F.neck + 0.3), (0.48, F.neck + 0.38)], "dioJacket", sx=1.05, sy=0.95, n=18, a0=40, a1=320, thick=0.06)
    for s in S:
        jk.plate([(s * 0.42, F.neck + 0.25), (s * 0.78, F.sho - 0.1), (s * 0.62, F.sho - 0.8), (s * 0.46, F.hip + 0.45)], 0.07, "dioTankD",
                 (0, -0.74, 0), (0.1, 0, 0), 0.02)
    # ใบหน้าคม ตาอำพัน
    eyes(Hd, hs, "eyeAmber", 0.4, hs.c.z + 0.02, 0.2, 0.25, tilt=0.22)
    brows(Hd, hs, "dioHairD", 0.42, hs.c.z + 0.4, 0.3, 0.06, ang=-0.25)
    nose(Hd, hs, "dioSkinD", hs.c.z - 0.22)
    mouth(Hd, hs, "dioSkinD", hs.c.z - 0.5, 0.2, 0.07)  # ยิ้มมุมปาก
    # ผมทองยาวประบ่า เสยไปหลัง
    hair = Joint("Hair", (0, 0, F.chin), "Head")
    c = hs.c
    hair.ball((0, 0.08, c.z + 0.3), (hs.r[0] * 1.08, hs.r[1] * 1.08, hs.r[2] * 0.86), "dioHair", seg=24, rings=12)
    for i in range(9):  # ปอยผมด้านหลังยาวลงถึงบ่า ปลายงอนออก
        a = math.radians(-80 + i * 20)
        x, y = math.sin(a), math.cos(a)
        hair.curve([(x * 0.6, y * 0.6 + 0.1, c.z + 0.8), (x * 1.15, y * 1.1 + 0.25, c.z + 0.2), (x * 1.25, y * 1.25 + 0.35, c.z - 1.0),
                    (x * 1.45, y * 1.45 + 0.45, c.z - 2.0 - (i % 2) * 0.25)], 0.26, 0.04, "dioHair" if i % 2 else "dioHairD", 9, 7, 0.55, (x, y, 0))
    for i, x in enumerate((-0.75, -0.4, 0.0, 0.4, 0.75)):  # ผมหน้าม้าเสยขึ้นไปด้านหลัง
        hair.curve([(x * 0.6, -0.75, c.z + 0.55), (x * 0.9, -0.55, c.z + 1.15), (x * 1.1, 0.1, c.z + 1.45), (x * 1.2, 0.7, c.z + 1.2)],
                   0.22, 0.03, "dioHair", 8, 7, 0.5, (0, -1, 0.3))
    for s in S:  # ปอยข้างแก้ม
        hair.curve([(s * 0.95, -0.45, c.z + 0.45), (s * 1.18, -0.55, c.z - 0.2), (s * 1.12, -0.5, c.z - 1.05)], 0.17, 0.03, "dioHair", 6, 7, 0.5)
    # ที่คาดหัวรูปหัวใจสีทอง
    band = Joint("Headband", (0, 0, F.chin), "Head")
    band.lathe([(hs.r[0] * 1.07, c.z + 0.28), (hs.r[0] * 1.13, c.z + 0.34), (hs.r[0] * 1.13, c.z + 0.56), (hs.r[0] * 1.05, c.z + 0.62)], "gold", sy=1.0, n=24)
    heart(band, (0, -hs.r[1] * 1.13 - 0.02, c.z + 0.47), 0.2, "goldD", depth=0.06)
    out = [L, T, Hd, hair, band, jk, J["UpperR"], J["ForeR"], J["UpperL"], J["ForeL"]]
    out += the_world()
    out += goldennightlord_props()
    scale_all(out, 7.3 / 6.89)
    return out, F


def the_world():
    """Frozen Time: ตัวกล้ามสีเหลืองทอง หน้ากากดำ ท่อออกซิเจนที่หลัง อุปกรณ์ดำที่ไหล่"""
    P = "TW_"
    F = Fig(P, 7.2, slim=1.35, shoulder=1.55, heads=3.3)
    ox, oy = 3.4, 2.4
    J = humanoid(F, "twGold", "twGold", "twGold", "twDark", torso_col="twGold", leg_r=0.42, arm_r=0.36,
                 hand_kind=("fist", "fist"), boot_h=0.6)
    T, Hd, L = J["Torso"], J["Head"], J["Legs"]
    hs = F.hs
    for s in S:
        T.ball((s * 0.42, -0.62, F.sho - 0.55), (0.46, 0.25, 0.36), "twGold", seg=12, rings=8)
    for z in (F.hip + 0.75, F.hip + 0.35):
        for s in S:
            T.ball((s * 0.22, -0.55, z), (0.2, 0.16, 0.17), "twGold", seg=10, rings=6)
    # อุปกรณ์ดำที่ไหล่ (แผงมีหมุด)
    for nm, s in (("R", -1), ("L", 1)):
        up = J["Upper" + nm]
        sh = F.__dict__["sho" + nm]
        up.ball((sh.x + s * 0.15, 0, sh.z + 0.15), (0.62, 0.6, 0.42), "twDark", seg=14, rings=8)
        for k in range(3):
            up.ball((sh.x + s * (0.0 + k * 0.2), -0.5, sh.z + 0.3), 0.07, "gold", seg=6, rings=4)
        fo = J["Fore" + nm]
        wr = F.__dict__["wri" + nm]
        fo.lathe([(0.36, -0.12), (0.4, 0.0), (0.36, 0.12)], "twDark", (wr.x, wr.y, wr.z + 0.18), n=12)
    # หัวใจที่หัวเข่า
    for s in S:
        heart(L, (s * 0.42 * 1.35 * 1.05, -0.5, F.knee), 0.2, "twDark", depth=0.06)
    # ท่อออกซิเจนที่หลัง สองถัง
    gear = Joint(P + "Gear", (0, 0, F.hip), P + "Torso")
    for s in S:
        gear.tube([(s * 0.38, 0.85, F.hip + 0.4), (s * 0.38, 0.85, F.sho - 0.1)], [0.26, 0.26], "twDark", 12)
        gear.ball((s * 0.38, 0.85, F.sho - 0.1), (0.26, 0.26, 0.16), "steel", seg=10, rings=6)
        gear.curve([(s * 0.38, 0.85, F.sho), (s * 0.7, 0.6, F.sho + 0.3), (s * 0.55, -0.2, F.neck + 0.05)], 0.08, 0.08, "steel", 7, 6)
    # หน้ากากดำปิดหน้าส่วนบน ตาเหลือง
    c = hs.c
    eyes(Hd, hs, "gold", 0.36, c.z + 0.02, 0.18, 0.2, tilt=0.25, lash="twMask")
    mask = Joint(P + "Mask", (0, 0, F.chin), P + "Head")
    mask.ball((0, 0.06, c.z + 0.32), (hs.r[0] * 1.06, hs.r[1] * 1.06, hs.r[2] * 0.84), "twMask", seg=24, rings=12)
    mask.lathe([(hs.r[0] * 1.02, c.z - 0.05), (hs.r[0] * 1.08, c.z + 0.05), (hs.r[0] * 1.08, c.z + 0.62), (hs.r[0] * 1.0, c.z + 0.72)], "twDark", sy=0.96, n=22,
               a0=-120, a1=120, thick=0.05)
    mouth(Hd, hs, "twDark", c.z - 0.5, 0.2, -0.04)
    for s in S:  # ท่อข้างแก้ม
        mask.curve([(s * 0.9, -0.55, c.z + 0.1), (s * 1.05, -0.75, c.z - 0.45), (s * 0.6, -0.95, c.z - 0.7)], 0.08, 0.07, "steel", 6, 6)
    js = [L, T, Hd, gear, mask, J["UpperR"], J["ForeR"], J["UpperL"], J["ForeL"]]
    for j in js:
        j.parent = j.parent or (P + "Torso" if j.name != P + "Torso" else None)
        j.v = [v + V((ox, oy, 0)) for v in j.v]
        j.pivot = j.pivot + V((ox, oy, 0))
    F.tw = (ox, oy)
    return js


def knife(j, base, d, length=1.2, col="knife"):
    """มีดสั้น: ด้าม + ใบมีด ยาวรวม length ตามทิศ d"""
    base, d = V(base), V(d).normalized()
    side = d.cross(V((0, 1, 0)))
    if side.length < 0.1:
        side = d.cross(V((1, 0, 0)))
    side.normalize()
    j.tube([base, base + d * length * 0.28], [0.06, 0.06], "brownD", 8)
    j.tube([base + d * length * 0.26, base + d * length * 0.32], [0.13, 0.13], "goldD", 8)
    q = [base + d * length * (0.32 + 0.68 * k / 4) for k in range(5)]
    j.tube(q, [0.11, 0.1, 0.085, 0.06, 0.005], col, 6, 0.28, d.cross(side))


def goldennightlord_props():
    out = []
    # มีดในมือขวา (ถือระหว่างนิ้ว) — ผูกกับแขนท่อนล่างขวา
    k = Joint("Knife", (-1.45, -0.02, 2.0), "ForeR")
    knife(k, (-1.5, -0.1, 2.1), (0.1, -0.3, -1), 1.2)
    out.append(k)
    # มีดลอย 6 เล่มสำหรับฉาก R (หยุดเวลา)
    fl = Joint("KnivesFloat", (0, 0, 0))
    for i, (x, y, z, dx) in enumerate([(-2.6, -1.6, 5.6, -0.3), (-1.6, -2.4, 6.8, -0.1), (1.7, -2.3, 6.6, 0.1), (2.7, -1.5, 5.4, 0.3),
                                       (-3.2, -0.6, 4.2, -0.4), (3.3, -0.5, 4.3, 0.4)]):
        knife(fl, (x, y, z), (dx, -0.2, -1), 1.2)
    out.append(fl)
    # รถบดถนน (Road Roller) สำหรับคัตซีน R
    rr = Joint("RoadRoller", (0, 0, 0))
    cx, cy, cz = -4.6, 3.2, 1.45  # วางบนพื้นข้างๆ (ล้อแตะพื้น) ไม่ลอย
    rr.lathe([(1.25, -1.7), (1.35, -1.6), (1.35, 1.6), (1.25, 1.7)], "rollerDrum", (cx, cy - 1.5, cz), n=24, rot=(0, pi / 2, 0))
    rr.lathe([(1.0, -1.7), (1.1, -1.6), (1.1, 1.6), (1.0, 1.7)], "rollerDrum", (cx, cy + 1.6, cz + 0.1), n=24, rot=(0, pi / 2, 0))
    rr.box((cx, cy, cz + 1.25), (2.6, 4.2, 0.9), "roller", bevel=0.15)
    rr.box((cx, cy + 0.6, cz + 2.2), (2.0, 1.8, 1.1), "roller", bevel=0.12)
    rr.box((cx, cy + 0.6, cz + 2.85), (2.4, 2.2, 0.16), "rollerD", bevel=0.05)
    for s in S:
        rr.tube([(cx + s * 1.0, cy + 0.6, cz + 2.7), (cx + s * 1.0, cy + 0.6, cz + 1.7)], [0.07, 0.07], "rollerD", 6)
    rr.box((cx, cy - 1.6, cz + 1.9), (1.6, 1.0, 0.5), "rollerD", bevel=0.1)
    out.append(rr)
    return out




# ---------------------------------------------------------------- SpottedSurgeon
def spottedsurgeon():
    F = Fig("", 6.25, slim=0.95, shoulder=1.0, heads=3.0)
    J = humanoid(F, "lawSkin", "lawHood", "lawJeans", "black", torso_col="lawHood", leg_r=0.36, arm_r=0.26,
                 hand_kind=("fist", "fist"), boot_h=0.55)
    T, Hd, L = J["Torso"], J["Head"], J["Legs"]
    hs, c = F.hs, F.hs.c
    # ลายจุดบนกางเกงยีนส์
    import random
    rnd = random.Random(7)
    for s in S:
        x = s * 0.42 * 0.95
        for k in range(9):
            a = rnd.uniform(0, 2 * pi)
            z = rnd.uniform(0.8, F.hip - 0.05)
            rr = 0.36 * 0.95
            L.ball((x * 1.05 + math.sin(a) * rr * 0.95, math.cos(a) * rr * 0.95, z), 0.075, "lawSpot", seg=6, rings=4)
    # ฮู้ดด้านหลังคอ + ลายยิ้มสีดำที่อก
    hd = Joint("Hood", (0, 0, F.neck), "Torso")
    hd.ball((0, 0.42, F.neck - 0.05), (0.72, 0.5, 0.42), "lawHoodD", seg=16, rings=10)
    fy = -0.62 * 0.95 * 0.78 - 0.02
    smile = []
    for i in range(9):
        t = i / 8
        x = -0.42 + 0.84 * t
        smile.append((x, fy - 0.03, F.sho - 0.75 - math.sin(t * pi) * 0.2))
    T.curve(smile, 0.05, 0.05, "lawSpot", 10, 6)
    for s in S:  # ตาของหน้ายิ้ม
        T.ball((s * 0.2, fy - 0.03, F.sho - 0.55), (0.06, 0.03, 0.08), "lawSpot", seg=6, rings=4)
    for s in S:  # สายฮู้ด
        T.tube([(s * 0.18, fy, F.neck - 0.05), (s * 0.2, fy - 0.04, F.neck - 0.6)], [0.035, 0.035], "lawSpot", 6)
    # รอยสัก DEATH ที่นิ้วมือ (แถบดำเล็กๆ ที่นิ้ว)
    for nm in ("R", "L"):
        fo = J["Fore" + nm]
        wr = F.__dict__["wri" + nm]
        fo.lathe([(0.24, -0.05), (0.25, 0), (0.24, 0.05)], "lawSpot", (wr.x, wr.y, wr.z + 0.05), n=10)
    # ใบหน้า: ใต้ตาคล้ำ เคราแพะ
    eyes(Hd, hs, "dark", 0.38, c.z + 0.02, 0.19, 0.26, tilt=0.1)
    for s in S:
        x = s * 0.38
        Hd.ball((x, hs.surf(x, c.z - 0.3, -0.005), c.z - 0.3), (0.2, 0.03, 0.07), "yuDark", seg=10, rings=6)
    brows(Hd, hs, "lawHair", 0.4, c.z + 0.38, 0.26, 0.05, ang=-0.15)
    nose(Hd, hs, "lawSkinD", c.z - 0.22)
    mouth(Hd, hs, "lawSkinD", c.z - 0.48, 0.15, -0.02)
    Hd.curve([(-0.1, hs.surf(-0.1, c.z - 0.66, 0.0), c.z - 0.66), (0, hs.surf(0, c.z - 0.78, 0.02) - 0.02, c.z - 0.8), (0.1, hs.surf(0.1, c.z - 0.66, 0.0), c.z - 0.66)],
             0.06, 0.02, "lawHair", 6, 6)  # เคราแพะ
    Hd.ball((0, hs.surf(0, c.z - 0.6, 0.0), c.z - 0.6), (0.1, 0.03, 0.04), "lawHair", seg=8, rings=5)
    # ผมดำโผล่ใต้หมวกด้านข้าง
    for s in S:
        Hd.curve([(s * 0.9, -0.3, c.z + 0.3), (s * 1.1, -0.45, c.z - 0.1), (s * 1.02, -0.45, c.z - 0.7)], 0.17, 0.03, "lawHair", 6, 7, 0.5)
    for i in range(5):
        a = math.radians(-50 + i * 25)
        x, y = math.sin(a), math.cos(a)
        Hd.curve([(x * 0.8, y * 0.8 + 0.1, c.z + 0.2), (x * 1.1, y * 1.1 + 0.1, c.z - 0.2), (x * 1.05, y * 1.1 + 0.1, c.z - 0.7)], 0.16, 0.03, "lawHair", 6, 6, 0.5)
    # หมวกขนสัตว์สีขาวลายจุดดำ
    hat = Joint("Hat", (0, 0, F.chin), "Head")
    hat.ball((0, 0.04, c.z + 0.42), (hs.r[0] * 1.12, hs.r[1] * 1.12, hs.r[2] * 0.8), "lawHat", seg=24, rings=12)
    hat.lathe([(hs.r[0] * 1.1, c.z + 0.12), (hs.r[0] * 1.17, c.z + 0.18), (hs.r[0] * 1.17, c.z + 0.42), (hs.r[0] * 1.1, c.z + 0.48)], "lawHat", sy=1.0, n=24)
    rnd = random.Random(3)
    hr = (hs.r[0] * 1.12, hs.r[1] * 1.12, hs.r[2] * 0.8)
    for k in range(26):
        th = rnd.uniform(0.15, 1.25)
        ph = rnd.uniform(0, 2 * pi)
        px = math.sin(th) * math.cos(ph) * hr[0]
        py = 0.04 + math.sin(th) * math.sin(ph) * hr[1]
        pz = c.z + 0.42 + math.cos(th) * hr[2]
        n = V((px / hr[0] ** 2, (py - 0.04) / hr[1] ** 2, (pz - c.z - 0.42) / hr[2] ** 2)).normalized()
        hat.ball((px + n.x * 0.01, py + n.y * 0.01, pz + n.z * 0.01), 0.1, "lawSpot", seg=6, rings=4)
    out = [L, T, Hd, hd, hat, J["UpperR"], J["ForeR"], J["UpperL"], J["ForeL"]]
    out += spottedsurgeon_props(F)
    scale_all([j for j in out if j.name != "PiercingZone"], 7.0 / 6.48)
    spottedsurgeon_attach_sword(out)
    return out, F


def _frame_rot(d, side, nrm, sgn, tilt=0.0):
    """มุมหมุนของแผ่น plate (ระนาบ XY ของแผ่น) ให้วางบนผิวฝักด้าน nrm*sgn โดยแกนยาวตามแนวดาบ (เอียงได้ tilt เรเดียน)"""
    zax = nrm * sgn
    xax = (d * math.cos(tilt) + side * math.sin(tilt)).normalized()
    yax = zax.cross(xax).normalized()
    m = Matrix((xax, yax, zax)).transposed().to_4x4()
    return m.to_euler()


def _disc(j, at, axis, r, half, col, n=18):
    """แผ่นกลมบางตั้งฉากกับแกน axis"""
    axis = V(axis).normalized()
    a = axis.cross(V((0, 0, 1)))
    if a.length < 1e-3:
        a = axis.cross(V((0, 1, 0)))
    rot = axis.rotation_difference(V((0, 0, 1))).inverted().to_euler()
    j.lathe([(0.001, -half), (r, -half), (r, half), (0.001, half)], col, at, n=n, rot=rot)


def spottedsurgeon_props(F):
    out = []
    # ดาบคิโคคุ (อยู่ในฝัก): โนดาจิยาวเรียว พาดบ่าขวา ด้ามอยู่ในมือขวา
    # สร้างใน "ตำแหน่งท่า idle" แล้วค่อยแปลงกลับไปเป็นท่าพักของ ForeR ตอนท้าย spottedsurgeon() เพื่อให้ดาบตามมือในทุกท่า
    k = Joint("LongBlade", (0, 0, 0), "ForeR")
    d = V((-0.42, 0.55, 0.72)).normalized()          # จากด้ามขึ้นไปด้านหลังขวา พาดไหล่
    side = d.cross(V((0, 0, 1))).normalized()          # แกนขวางของดาบ
    nrm = side.cross(d).normalized()
    grip = V((-1.19, -1.99, 3.03)) / (7.0 / 6.48)      # ตำแหน่งมือขวาในท่า idle (ก่อนขยายสเกล)
    # ด้ามจับยาว ~1.5 ลายข้าวหลามตัดขาวดำ
    h0, h1 = grip - d * 0.62, grip + d * 0.78
    k.tube([h0, h1], [0.085, 0.09], "longBlade", 10)
    k.ball(h0, 0.1, "bladeGuard", seg=8, rings=6)       # ปลายด้าม
    nseg = 7
    for q in range(nseg):                              # ลายข้าวหลามตัด: แถบขาวสลับดำเป็นรูปเพชรสองด้าน
        t0 = q / nseg
        c0 = h0 + (h1 - h0) * (t0 + 0.5 / nseg)
        L = (h1 - h0).length / nseg
        for sgn in (1, -1):
            for lat in (0.55, -0.55):
                base = c0 + nrm * (sgn * 0.088) + side * (lat * 0.085)
                k.plate([(-L * 0.42, 0), (0, L * 0.42), (L * 0.42, 0), (0, -L * 0.42)], 0.02, "bladeWrap",
                        base, _frame_rot(d, side, nrm, sgn), 0.004)
    # การ์ดมือทรงกลมเล็ก
    g = h1 + d * 0.06
    _disc(k, g, d, 0.2, 0.035, "bladeGuard")
    _disc(k, g, d, 0.17, 0.045, "goldD")
    # ฝักสีดำยาวเรียว (ใบดาบยาวประมาณความสูงของหมอผ่าตัด)
    s0 = g + d * 0.06
    SL = 6.0
    s1 = s0 + d * SL
    k.tube([s0, s0 + d * SL * 0.5, s1 - d * 0.25, s1], [0.115, 0.11, 0.1, 0.06], "longBlade", 10, 0.8, nrm)
    # ลายเชือกไขว้สีขาวบนฝัก
    for q in range(9):
        c0 = s0 + d * (0.35 + q * 0.62)
        for sgn in (1, -1):
          for tilt in (0.7, -0.7):  # สองเส้นไขว้กันเป็นรูปกากบาท
            base = c0 + nrm * (sgn * 0.088)
            k.plate([(-0.36, -0.028), (0.36, -0.028), (0.36, 0.028), (-0.36, 0.028)], 0.015, "bladeWrap",
                    base + nrm * (sgn * (0.004 if tilt > 0 else 0)), _frame_rot(d, side, nrm, sgn, tilt), 0.003)
    # พู่ขนสีแดงสลับขาวใกล้การ์ดมือ
    for q in range(8):
        a = 2 * pi * q / 8
        nd = side * math.cos(a) + nrm * math.sin(a)
        col = "bladeRed" if q % 2 == 0 else "bladeWrap"
        b0 = s0 + d * 0.12 + nd * 0.1
        k.curve([b0, b0 + nd * 0.2 - d * 0.25, b0 + nd * 0.26 - d * 0.62 - V((0, 0, 0.08))], 0.07, 0.015, col, 6, 6)
    out.append(k)
    # ใบดาบเงินบาง (ใช้ตอนชักดาบ) ซ่อนไว้เป็นค่าเริ่มต้น
    bl = Joint("KikokuBlade", (0, 0, 0), "ForeR")
    b0 = g + d * 0.05
    pts = [b0 + d * (6.48 * t / 8) for t in range(9)]
    bl.tube(pts, [0.075] * 7 + [0.05, 0.005], "silver", 6, 0.28, nrm)
    out.append(bl)
    # โดม ROOM ครึ่งทรงกลม เส้นผ่านศูนย์กลาง 60 studs
    r = Joint("PiercingZone", (0, 0, 0))
    R = 30.0
    r.lathe([(R, 0.0), (R * 0.985, R * 0.17), (R * 0.94, R * 0.34), (R * 0.866, R * 0.5), (R * 0.766, R * 0.64), (R * 0.64, R * 0.766),
             (R * 0.5, R * 0.866), (R * 0.34, R * 0.94), (R * 0.17, R * 0.985), (0.01, R)], "room", n=48, a0=0, a1=360, thick=0.3)
    for i in range(1, 6):  # เส้นตารางแนวนอน
        z = R * i / 6
        rr = math.sqrt(R * R - z * z)
        r.lathe([(rr + 0.12, z - 0.12), (rr + 0.2, z), (rr + 0.12, z + 0.12)], "roomLine", n=48)
    for i in range(12):  # เส้นตารางแนวตั้ง
        a = 2 * pi * i / 12
        pts = []
        for q in range(13):
            e = (pi / 2) * q / 12
            pts.append((math.sin(a) * R * math.cos(e) * 1.006, -math.cos(a) * R * math.cos(e) * 1.006, R * math.sin(e)))
        r.tube(pts, [0.14] * 13, "roomLine", 5)
    out.append(r)
    return out




# ---------------------------------------------------------------- HauntedSwordsman
def hauntedswordsman():
    F = Fig("", 5.95, slim=0.92, shoulder=0.98, heads=3.0)
    J = humanoid(F, "yuSkin", "yuShirt", "yuPants", "black", torso_col="yuShirt", leg_r=0.35, arm_r=0.25,
                 hand_kind=("fist", "fist"))
    T, Hd, L = J["Torso"], J["Head"], J["Legs"]
    hs, c = F.hs, F.hs.c
    # เสื้อคอสูงสีขาว
    T.lathe([(0.3, F.neck - 0.12), (0.34, F.neck + 0.02), (0.33, F.neck + 0.28), (0.28, F.neck + 0.32)], "yuShirt", sx=1.0, sy=0.95, n=16)
    T.lathe([(0.62, F.hip - 0.2), (0.66, F.hip - 0.1), (0.66, F.hip + 0.02)], "yuShirtD", sx=1.15, sy=0.8, n=22)  # ชายเสื้อ
    # สายสะพายดาบพาดอก + แหวนที่คอ
    T.tube([(-0.55, -0.5, F.sho + 0.02), (-0.1, -0.62, (F.sho + F.hip) / 2), (0.5, -0.5, F.hip + 0.15)], [0.07, 0.07, 0.07], "black", 6)
    ring = Joint("Ring", (0, -0.3, F.neck), "Torso")
    ring.tube([(0, -0.12, F.neck + 0.25), (0, -0.36, F.neck - 0.35)], [0.025, 0.025], "black", 5)
    ring.lathe([(0.1, -0.025), (0.14, 0), (0.1, 0.025)], "ring", (0, -0.4, F.neck - 0.42), n=12, rot=(pi / 2, 0, 0))
    # ใบหน้า: ใต้ตาคล้ำสีม่วงเทา
    eyes(Hd, hs, "yuDark", 0.38, c.z + 0.0, 0.2, 0.29, tilt=0.05)
    for s in S:
        x = s * 0.38
        Hd.ball((x, hs.surf(x, c.z - 0.32, -0.004), c.z - 0.32), (0.21, 0.03, 0.07), "yuDark", seg=10, rings=6)
    brows(Hd, hs, "yuHair", 0.4, c.z + 0.4, 0.26, 0.05, ang=0.12)
    nose(Hd, hs, "yuSkinD", c.z - 0.22)
    mouth(Hd, hs, "yuSkinD", c.z - 0.5, 0.13, -0.03)
    # ผมดำยุ่ง ปรกหน้าผาก
    hair = Joint("Hair", (0, 0, F.chin), "Head")
    hair.ball((0, 0.08, c.z + 0.3), (hs.r[0] * 1.08, hs.r[1] * 1.08, hs.r[2] * 0.84), "yuHair", seg=24, rings=12)
    for i in range(9):
        a = math.radians(-160 + i * 40 / 1.0 * 0.0 + i * 40)
        x, y = math.sin(a), math.cos(a)
        hair.curve([(x * 0.5, y * 0.5 + 0.1, c.z + 0.95), (x * 1.1, y * 1.0 + 0.15, c.z + 0.75 + (i % 2) * 0.25), (x * 1.45, y * 1.3 + 0.2, c.z + 0.35 + (i % 3) * 0.2)],
                   0.22, 0.03, "yuHair", 6, 7, 0.5, (x, y, 0.3))
    for i, x in enumerate((-0.7, -0.35, 0.0, 0.35, 0.7)):  # หน้าม้าปรกหน้าผาก
        hair.curve([(x * 0.7, -0.55, c.z + 0.9), (x * 0.95, -1.0, c.z + 0.55), (x * 1.0 + 0.08, -1.08, c.z + 0.05 - (i % 2) * 0.18)],
                   0.2, 0.03, "yuHair", 6, 7, 0.45, (0, -1, 0))
    for s in S:
        hair.curve([(s * 0.95, -0.35, c.z + 0.45), (s * 1.15, -0.55, c.z - 0.1), (s * 1.05, -0.55, c.z - 0.75)], 0.16, 0.03, "yuHair", 6, 7, 0.5)
    out = [L, T, Hd, ring, hair, J["UpperR"], J["ForeR"], J["UpperL"], J["ForeL"]]
    # คาตานะใบตรง ฝักดำ พาดหลัง (แนวทแยงจากไหล่ซ้ายลงเอวขวา)
    kt = Joint("Katana", (0, 0.6, F.sho - 0.4), "Torso")
    d = V((-0.8, 0.0, -0.6)).normalized()
    top = V((1.25, 0.78, F.sho + 0.95))
    kt.tube([top, top + d * 0.1, top + d * 1.0], [0.1, 0.1, 0.1], "black", 8)  # ด้าม
    for i in range(4):
        kt.ball(top + d * (0.2 + i * 0.2), 0.115, "yuShirtD", seg=6, rings=4)
    kt.ball(top + d * 1.05, (0.22, 0.12, 0.22), "goldD", seg=10, rings=6)
    kt.tube([top + d * 1.1, top + d * 4.3], [0.15, 0.13], "black", 10, 0.7, (0, 1, 0))
    kt.ball(top + d * 4.3, (0.13, 0.1, 0.13), "goldD", seg=8, rings=5)
    out.append(kt)
    dr = Joint("KatanaDrawn", F.wriR, "ForeR")
    wr = F.wriR
    dd = V((0, -0.25, -1)).normalized()
    dr.tube([wr - dd * 0.1, wr - dd * 0.95], [0.09, 0.09], "black", 8)
    for i in range(4):
        dr.ball(wr - dd * (0.2 + i * 0.2), 0.1, "yuShirtD", seg=6, rings=4)
    dr.ball(wr + dd * 0.02, (0.2, 0.1, 0.2), "goldD", seg=10, rings=6)
    q = [wr + dd * (0.1 + 3.4 * k / 8) for k in range(9)]
    dr.tube(q, [0.11] * 7 + [0.08, 0.01], "silver", 6, 0.3, (1, 0, 0))
    out.append(dr)
    out += guardian()
    scale_all(out, 6.6 / 6.05, skip_prefix="GuardianSpirit_", extra={"GuardianSpirit_": 14.0 / 12.5})
    return out, F


def guardian():
    """วิญญาณผู้พิทักษ์ ร่างคำสาป สูง 14 studs ตัวขาวเทา หัวกลมใหญ่ ปากกว้างเห็นฟัน แขนยาว หางยาว"""
    P = "GuardianSpirit_"
    ox, oy = 4.6, 3.2
    body = Joint(P + "Body", (ox, oy, 4.0))
    body.ball((ox, oy, 4.6), (2.0, 1.7, 2.6), "guardian", seg=20, rings=12)
    body.curve([(ox, oy + 1.2, 3.4), (ox + 0.8, oy + 3.2, 2.2), (ox + 2.6, oy + 4.4, 1.0), (ox + 4.6, oy + 4.0, 0.5)], 0.9, 0.1, "guardianD", 10, 10)  # หาง
    head = Joint(P + "Head", (ox, oy, 7.0), P + "Body")
    head.ball((ox, oy - 0.2, 9.6), (3.0, 2.7, 2.9), "guardian", seg=24, rings=14)
    # ปากกว้างเห็นฟัน
    head.ball((ox, oy - 2.35, 8.7), (2.1, 0.7, 1.05), "guardianMouth", seg=18, rings=10)
    for i in range(7):
        x = ox - 1.6 + i * 0.53
        head.curve([(x, oy - 2.85, 9.55), (x, oy - 2.95, 9.0)], 0.16, 0.02, "teeth", 4, 5)
        head.curve([(x + 0.25, oy - 2.85, 7.85), (x + 0.25, oy - 2.95, 8.35)], 0.15, 0.02, "teeth", 4, 5)
    for s in S:  # ตาเล็ก
        head.ball((ox + s * 1.1, oy - 2.55, 10.6), (0.32, 0.12, 0.4), "ink", seg=10, rings=6)
        head.ball((ox + s * 1.1, oy - 2.66, 10.6), (0.14, 0.06, 0.2), "guardianD", seg=8, rings=5)
    js = [body, head]
    for s, nm in ((-1, "R"), (1, "L")):
        a = Joint(P + "Arm" + nm, (ox + s * 1.8, oy, 6.2), P + "Body")
        a.curve([(ox + s * 1.8, oy, 6.2), (ox + s * 3.0, oy - 0.4, 4.6), (ox + s * 3.2, oy - 1.2, 2.6), (ox + s * 2.9, oy - 1.8, 1.2)], 0.75, 0.55, "guardian", 9, 10)
        a.ball((ox + s * 2.85, oy - 1.95, 0.9), (0.85, 0.8, 0.7), "guardian", seg=12, rings=8)
        for k in range(3):  # นิ้วยาว
            a.curve([(ox + s * 2.85 + (k - 1) * 0.45, oy - 2.3, 0.6), (ox + s * 2.85 + (k - 1) * 0.55, oy - 2.7, 0.1)], 0.18, 0.04, "guardianD", 4, 6)
        js.append(a)
    return js


# ---------------------------------------------------------------- PolearmFighter
def polearmfighter():
    F = Fig("", 5.95, slim=0.9, shoulder=0.98, heads=3.0)
    J = humanoid(F, "makiSkin", "makiUni", "makiUni", "black", torso_col="makiUni", leg_r=0.34, arm_r=0.24,
                 hand_kind=("fist", "fist"), boot_h=0.6)
    T, Hd, L = J["Torso"], J["Head"], J["Legs"]
    hs, c = F.hs, F.hs.c
    # เครื่องแบบคอตั้ง กระดุมทอง
    T.lathe([(0.3, F.neck - 0.12), (0.34, F.neck + 0.02), (0.33, F.neck + 0.26), (0.28, F.neck + 0.3)], "makiUni", sx=1.0, sy=0.95, n=16)
    for z in (F.sho - 0.35, F.sho - 0.8, F.sho - 1.25):
        T.ball((0, -0.62 * 0.9 * 0.78 - 0.0, z), 0.06, "gold", seg=6, rings=4)
    T.lathe([(0.64, F.hip - 0.02), (0.67, F.hip + 0.02), (0.67, F.hip + 0.16), (0.64, F.hip + 0.2)], "brownD", sx=1.15, sy=0.8, n=22)
    # ใบหน้า
    eyes(Hd, hs, "makiHairD", 0.38, c.z + 0.0, 0.2, 0.28, tilt=0.14)
    brows(Hd, hs, "makiHairD", 0.4, c.z + 0.38, 0.26, 0.05, ang=-0.15)
    nose(Hd, hs, "makiSkinD", c.z - 0.22)
    mouth(Hd, hs, "makiSkinD", c.z - 0.5, 0.14, -0.01)
    # ผมเขียวเข้ม
    hair = Joint("Hair", (0, 0, F.chin), "Head")
    hair.ball((0, 0.08, c.z + 0.28), (hs.r[0] * 1.08, hs.r[1] * 1.08, hs.r[2] * 0.86), "makiHair", seg=24, rings=12)
    for i, x in enumerate((-0.7, -0.35, 0.0, 0.35, 0.7)):
        hair.curve([(x * 0.6, -0.6, c.z + 0.85), (x * 0.9, -1.02, c.z + 0.5), (x * 0.95 + 0.1, -1.05, c.z + 0.12 - (i % 2) * 0.12)],
                   0.2, 0.03, "makiHair", 6, 7, 0.45, (0, -1, 0))
    for s in S:  # ปอยข้างกรอบหน้า
        hair.curve([(s * 0.9, -0.45, c.z + 0.55), (s * 1.14, -0.62, c.z - 0.2), (s * 1.05, -0.6, c.z - 1.0)], 0.16, 0.03, "makiHair", 6, 7, 0.5)
    # หางม้าสูง (ร่างก่อนตื่น)
    pony = Joint("Ponytail", (0, 0, F.chin), "Head")
    pony.ball((0, 0.75, c.z + 1.0), (0.34, 0.34, 0.3), "makiHairD", seg=10, rings=6)
    pony.curve([(0, 0.8, c.z + 1.05), (0.1, 1.45, c.z + 1.35), (0.15, 1.75, c.z + 0.6), (0.1, 1.7, c.z - 0.5), (0.05, 1.55, c.z - 1.4)],
               0.36, 0.05, "makiHair", 10, 8, 0.7, (1, 0, 0), 0.08)
    # ผมสั้นร่างตื่น + รอยไหม้ (ซ่อนไว้ ใช้ในท่า R)
    aw = Joint("HairAwake", (0, 0, F.chin), "Head")
    for i in range(9):
        a = math.radians(-150 + i * 37)
        x, y = math.sin(a), math.cos(a)
        aw.curve([(x * 0.5, y * 0.5 + 0.1, c.z + 0.95), (x * 1.15, y * 1.05 + 0.1, c.z + 0.8), (x * 1.5, y * 1.35 + 0.15, c.z + 0.55 + (i % 2) * 0.2)],
                 0.22, 0.03, "makiHair", 6, 7, 0.5, (x, y, 0.3))
    burn = Joint("Burns", (0, 0, F.chin), "Head")
    for s in S:
        x = s * 0.62
        burn.ball((x, hs.surf(x, c.z - 0.32, -0.004), c.z - 0.32), (0.26, 0.03, 0.16), "burn", (0, 0, s * 0.3), 8, 5)
    burn.ball((0.2, hs.surf(0.2, c.z + 0.62, -0.004), c.z + 0.62), (0.22, 0.03, 0.12), "burnD", seg=8, rings=5)
    for nm, s in (("R", -1), ("L", 1)):
        fo = J["Fore" + nm]
    out = [L, T, Hd, hair, pony, aw, burn, J["UpperR"], J["ForeR"], J["UpperL"], J["ForeL"]]
    # แว่นตากรอบเล็ก
    g = Joint("Glasses", (0, 0, F.chin), "Head")
    for s in S:
        x = s * 0.38
        y = hs.surf(x, c.z, 0.1)
        ring_frame(g, (x, y, c.z), 0.29, 0.028, "glass")
        g.tube([(x + s * 0.3, y, c.z + 0.05), (hs.side(s, c.y, c.z + 0.05, 0.02), c.y + 0.1, c.z + 0.05)], [0.025, 0.025], "glass", 5)
    g.tube([(-0.08, hs.surf(0, c.z + 0.05, 0.1), c.z + 0.05), (0.08, hs.surf(0, c.z + 0.05, 0.1), c.z + 0.05)], [0.025, 0.025], "glass", 5)
    out.append(g)
    hd = Joint("KatanaHeld", F.wriR, "ForeR")
    wr = F.wriR
    d3 = V((-0.7, -0.7, 0.1)).normalized()
    hd.tube([wr - d3 * 0.8, wr + d3 * 0.15], [0.09, 0.09], "makiUniD", 8)
    hd.box(wr + d3 * 0.2, (0.4, 0.14, 0.08), "goldD", (0, 0, 0), 0.02)
    pts = [wr + d3 * (0.25 + 3.2 * k / 8) for k in range(9)]
    hd.tube(pts, [0.2] * 8 + [0.2], "ssk", 6, 0.22, (0, 0, 1))
    out.append(hd)
    out += polearmfighter_props(F)
    scale_all(out, 6.6 / 6.6)
    return out, F


def polearmfighter_props(F):
    out = []
    # พลองสามท่อน สีดำ ข้อต่อโซ่ พาดไหล่ขวา
    st = Joint("Staff", F.wriR, "ForeR")
    d = V((-0.12, -0.5, 0.86)).normalized()  # จากมือขวาพาดขึ้นไปบนไหล่ขวา อยู่ด้านหน้าลำตัวเล็กน้อย
    base = F.wriR + V((-0.05, -0.2, -0.6))
    segs = [(0.0, 1.5), (1.8, 3.3), (3.6, 5.1)]
    for a, b in segs:
        st.tube([base + d * a, base + d * b], [0.13, 0.13], "staff", 10)
        for e in (a, b):
            st.ball(base + d * e, 0.15, "staffD", seg=8, rings=5)
    for a, b in ((1.5, 1.8), (3.3, 3.6)):
        for k in range(3):
            st.ball(base + d * (a + (b - a) * (k + 0.5) / 3), 0.07, "chain", seg=6, rings=4)
    out.append(st)
    # ดาบวิญญาณแยก: ใบกว้าง ปลายตัด
    sw = Joint("Katana", (0.6, 0.62, F.sho - 0.3), "Torso")
    d2 = V((-0.62, 0.0, -0.78)).normalized()
    h = V((1.05, 0.66, F.sho + 0.95)) - d2 * 0.0
    sw.tube([h - d2 * 0.95, h], [0.1, 0.1], "makiUniD", 8)
    sw.box(h + d2 * 0.05, (0.42, 0.16, 0.08), "goldD", bevel=0.02)
    q0 = h + d2 * 0.12
    side = d2.cross(V((0, 1, 0))).normalized()
    n = 8
    pts = [q0 + d2 * (3.6 * k / n) for k in range(n + 1)]
    sw.tube(pts, [0.2] * n + [0.2], "ssk", 6, 0.22, d2.cross(side))
    out.append(sw)
    # ใบมีดหมุนรอบบอล (พร็อพคัตซีน R)
    bl = Joint("SpinBlade", (0, 0, 0))
    for i in range(3):
        a = 2 * pi * i / 3
        cx, cy = -3.2 + math.cos(a) * 1.1, -1.8 + math.sin(a) * 1.1
        bl.plate([(0, -0.55), (0.9, -0.35), (1.1, 0), (0.9, 0.35), (0, 0.55)], 0.08, "ssk", (cx, cy, 3.6), (0, 0, a), 0.02)
    out.append(bl)
    return out


def scale_all(joints, k, skip_prefix=None, extra=None):
    """ขยาย/ย่อทั้งหุ่นรอบจุดกำเนิด ให้ความสูงตรงสเปก"""
    for j in joints:
        kk = k
        if extra:
            for pre, v in extra.items():
                if j.name.startswith(pre):
                    kk = k * v
        elif skip_prefix and j.name.startswith(skip_prefix):
            continue
        j.v = [v * kk for v in j.v]
        j.pivot = j.pivot * kk


# ---------------------------------------------------------------- ระบบจัดท่า: หมุนข้อต่อตามลำดับชั้นพ่อ-ลูก
def _rot_about(pivot, eul, axis_first=None):
    return Matrix.Translation(pivot) @ Euler(eul).to_matrix().to_4x4() @ Matrix.Translation(-V(pivot))


def pose_matrices(joints, pose):
    """pose: {joint: (rx, ry, rz[, dx, dy, dz])} มุมเป็นเรเดียน หมุนรอบ pivot ของข้อต่อนั้น (ในท่าพัก)
    ข้อลูกรับการหมุนของพ่อต่อกันเป็นลำดับ"""
    by = {j.name: j for j in joints}
    world = {}

    def W(name):
        if name in world:
            return world[name]
        j = by[name]
        loc = Matrix()
        if name in pose:
            p = pose[name]
            loc = _rot_about(j.pivot, p[:3])
            if len(p) > 3:
                loc = Matrix.Translation(V(p[3:6])) @ loc
        par = j.parent if j.parent in by else None
        world[name] = (W(par) @ loc) if par else loc
        return world[name]

    return {n: W(n) for n in by}


def posed_pivot(joints, mats, name):
    by = {j.name: j for j in joints}
    return mats[name] @ by[name].pivot


def render_pose(made, joints, fig, path, frame_h, pose, hide=(), bg="2B2440"):
    """ภาพหน้าตรง + มุมสามส่วนสี่ แบบเดียวกับ picture() แต่รองรับท่าที่หมุนตามลำดับชั้นข้อต่อ"""
    mats = pose_matrices(joints, pose)
    turn = {f"{fig}_{n}": m for n, m in mats.items()}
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
    views = [(-1, 0.0), (1, math.radians(-38))]
    boxes = []
    for _, yaw in views:
        pts = []
        R = Matrix.Rotation(yaw, 4, "Z")
        for o in made[fig]:
            if o.name[len(fig) + 1:] in hide:
                continue
            m = R @ turn.get(o.name, Matrix())
            for c in o.bound_box:
                pts.append(m @ (o.matrix_basis @ V(c)))
        lo = V([min(p[i] for p in pts) for i in range(3)])
        hi = V([max(p[i] for p in pts) for i in range(3)])
        boxes.append((lo, hi))
    # ภาพ 1400x800 สองช่อง ช่องละ 700x800 -> อัตราส่วนกว้าง:สูง ของแต่ละช่อง = 0.875
    need_h = max(max(hi.z - lo.z for lo, hi in boxes), max((hi.x - lo.x) / 0.875 for lo, hi in boxes)) * 1.14
    need_h = max(need_h, frame_h * 1.05)
    ortho = need_h * 0.875 * 2  # ortho_scale คือความกว้างของภาพทั้งหมด
    copies = []
    for (side, yaw), (lo, hi) in zip(views, boxes):
        root = bpy.data.objects.new("turn", None)
        bpy.context.collection.objects.link(root)
        cx = (lo.x + hi.x) / 2
        root.location, root.rotation_euler = (side * ortho / 4 - cx, 0, 0), (0, 0, yaw)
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
    zc = sum((lo.z + hi.z) / 2 for lo, hi in boxes) / 2
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    bpy.context.collection.objects.link(cam)
    cam.data.type, cam.data.ortho_scale = "ORTHO", ortho
    cam.data.clip_end = 400
    cam.location, cam.rotation_euler = (0, -80, zc + 80 * math.tan(math.radians(10))), (math.radians(80), 0, 0)
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = 1400, 800
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for c in copies + [cam]:
        bpy.data.objects.remove(c)





# ---------------------------------------------------------------- จานสี
# จานสีของ sculpt.py รองรับ 64 สี (8x8 ช่อง) แต่ชุดนี้ใช้สีมากกว่า จึงขยายจานสีเป็น 16x16 ในสคริปต์นี้เอง (ไม่แก้ sculpt.py)
def _material_big(out):
    n = 16
    size = n * CELL
    img = bpy.data.images.new("HeroPalette", size, size)
    px = [1.0] * (size * size * 4)
    for i, name in enumerate(ORDER):
        h = PALETTE[name]
        rgb = [int(h[k:k + 2], 16) / 255 for k in (0, 2, 4)]
        cx, cy = i % n, i // n
        for y in range(cy * CELL, (cy + 1) * CELL):
            for x in range(cx * CELL, (cx + 1) * CELL):
                px[(y * size + x) * 4:(y * size + x) * 4 + 3] = rgb
    img.pixels = px
    img.filepath_raw, img.file_format = os.path.join(out, "heroes_batchB_palette.png"), "PNG"
    img.save()
    mat = bpy.data.materials.new("HeroPalette")
    nt = mat.node_tree
    b = nt.nodes.get("Principled BSDF")
    t = nt.nodes.new("ShaderNodeTexImage")
    t.image, t.interpolation = img, "Closest"
    nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.8
    nt.nodes.active = t
    return mat


import sculpt
sculpt._material = _material_big
_build = build


def build_big(figures, out):
    """เรียก build เดิม แล้วแปลง UV จากตาราง 8 ช่องเป็น 16 ช่อง"""
    made = _build(figures, out)
    for fig, obs in made.items():
        for o in obs:
            uv = o.data.uv_layers.active
            for d in uv.data:
                u, v = d.uv
                i = round(u * 8 - 0.5) + round(v * 8 - 0.5) * 8
                d.uv = ((i % 16 + 0.5) / 16, (i // 16 + 0.5) / 16)
    return made


SP = ["SP_Legs", "SP_Torso", "SP_Head", "SP_Hair", "SP_UpperR", "SP_ForeR", "SP_UpperL", "SP_ForeL"]
GUARDIAN = ["GuardianSpirit_Body", "GuardianSpirit_Head", "GuardianSpirit_ArmR", "GuardianSpirit_ArmL"]
TW = ["TW_Legs", "TW_Torso", "TW_Head", "TW_Gear", "TW_Mask", "TW_UpperR", "TW_ForeR", "TW_UpperL", "TW_ForeL"]
# ---------------------------------------------------------------- ท่าทางตาม motion design ในสเปก
# มุมเป็นองศา (rx, ry, rz[, dx, dy, dz]) หมุนรอบ pivot ของข้อต่อ ในพิกัด Blender: หน้า = -Y
# ยกแขนไปข้างหน้า = rx ติดลบ, กางแขนขวาออกข้าง = ry บวก, กางแขนซ้ายออกข้าง = ry ลบ
def PZ(**kw):
    out = {}
    for k, v in kw.items():
        out[k.replace("__", ".")] = tuple(D(x) for x in v[:3]) + tuple(v[3:])
    return out


JA = ["UpperRAlt", "ForeRAlt", "UpperLAlt", "ForeLAlt"]  # แขนสำรองของนักเลงหมวกดาว (มีมือ)
JI = ["UpperR", "ForeR", "UpperL", "ForeL"]  # แขนล้วงกระเป๋า
POSES = {
    "StarDelinquent": {
        # ยืนตรง มือล้วงกระเป๋าโค้ท หมวกบังตา
        "idle": (PZ(), SP + JA),
        # Q: ชี้ไปข้างหน้าด้วยมือขวา + Phantom Fighter ออกหมัดรัว
        "Q": (PZ(UpperRAlt=(0, 0, 0), ForeRAlt=(-88, 0, 0),
                 SP_UpperR=(-95, 0, 0), SP_ForeR=(-15, 0, 0), SP_UpperL=(-35, 0, 0), SP_ForeL=(-100, 0, 0), SP_Torso=(0, 0, -12)), JI),
        # E: Piercing Finger Shot ยื่นแขนขวาไปข้างหน้า ชี้นิ้วชี้และนิ้วกลาง
        "E": (PZ(UpperRAlt=(-85, -8, 0), ForeRAlt=(-8, 0, 0),
                 SP_UpperR=(-88, -5, 0), SP_ForeR=(-5, 0, 0)), JI + ["SP_UpperL", "SP_ForeL"][:0]),
        # R: มือขวาจับปีกหมวก ดึงลง แล้วชี้ (Phantom Fighter ต่อย)
        "R": (PZ(UpperRAlt=(-150, -20, 0), ForeRAlt=(-35, 0, 0), Head=(-6, 0, 0),
                 SP_UpperR=(-90, 0, 0), SP_ForeR=(-10, 0, 0), SP_UpperL=(-50, 0, 0), SP_ForeL=(-95, 0, 0)), JI),
    },
    "GoldenNightLord": {
        # ยืนกางขา มือซ้ายเท้าเอว มือขวายกขึ้นแตะคาง
        "idle": (PZ(UpperL=(0, -38, 0), ForeL=(-35, 80, 0), UpperR=(-32, -22, 0), ForeR=(-118, -38, 0)),
                 TW + ["KnivesFloat", "RoadRoller"]),
        # Q: ยกมือขวาขึ้นข้างหัว ถือมีด แล้วสะบัดไปข้างหน้า
        "Q": (PZ(UpperR=(-145, -25, 0), ForeR=(-35, 0, 0), UpperL=(0, -38, 0), ForeL=(-35, 80, 0)),
              TW + ["KnivesFloat", "RoadRoller"]),
        # E: Frozen Time ต่อยรัว GoldenNightLord ยืนกอดอกดู
        "E": (PZ(UpperR=(-45, 0, 0), ForeR=(-115, -70, 0), UpperL=(-45, 0, 0), ForeL=(-115, 70, 0),
                 TW_UpperR=(-95, 0, 0), TW_ForeR=(-10, 0, 0), TW_UpperL=(-40, 0, 0), TW_ForeL=(-100, 0, 0), TW_Torso=(0, 0, -10)),
              ["KnivesFloat", "RoadRoller"]),
        # R: ชูแขนทั้งสอง แล้วชี้ลง / มีดลอยค้าง รถบดถนน
        "R": (PZ(UpperR=(-160, 30, 0), ForeR=(-10, 0, 0), UpperL=(-160, -30, 0), ForeL=(-10, 0, 0), Head=(-15, 0, 0),
                 TW_UpperR=(-150, 20, 0), TW_UpperL=(-150, -20, 0)), []),
    },
    "SpottedSurgeon": {
        # ยืนตรง ดาบพาดบ่า มือขวาจับด้าม มือซ้ายล้วงกระเป๋า
        "idle": (PZ(UpperR=(-25, 10, 0), ForeR=(-70, 0, 0)), ["PiercingZone", "KikokuBlade"]),
        # Q: ยกมือซ้ายระดับอก นิ้วชี้กับนิ้วกลางชี้ขึ้น
        "Q": (PZ(UpperL=(-40, -10, 0), ForeL=(-95, 0, 0), UpperR=(-25, 10, 0), ForeR=(-70, 0, 0)), ["PiercingZone", "KikokuBlade"]),
        # E: กางมือซ้ายออกไปข้างหน้า
        "E": (PZ(UpperL=(-85, -12, 0), ForeL=(-10, 0, 0), UpperR=(-25, 10, 0), ForeR=(-70, 0, 0)), ["PiercingZone", "KikokuBlade"]),
        # R: ยกมือซ้ายขึ้นเหนือหัว กางนิ้ว แล้วฟันดาบแนวนอน
        "R": (PZ(UpperL=(-165, -15, 0), ForeL=(-10, 0, 0), UpperR=(-70, 0, 0), ForeR=(-20, 0, 0), Torso=(0, 0, 25)), ["PiercingZone", "KikokuBlade"]),
    },
    "HauntedSwordsman": {
        # ก้มหน้านิด มือขวาจับสายดาบที่อก มือซ้ายแตะแหวนที่คอ
        "idle": (PZ(Head=(10, 0, 0), UpperR=(-35, 0, 0), ForeR=(-100, -40, 0), UpperL=(-30, 0, 0), ForeL=(-115, 45, 0)),
                 GUARDIAN + ["KatanaDrawn"]),
        # Q: ชักดาบ ตั้งดาบตรงหน้า ใบดาบตั้งขึ้น
        "Q": (PZ(UpperR=(-70, 0, 0), ForeR=(-35, 0, 0), UpperL=(-20, -10, 0)), GUARDIAN + ["Katana"]),
        # E: ยกมือซ้ายขึ้น กางนิ้วไปทางบอส เรียกวิญญาณผู้พิทักษ์
        "E": (PZ(UpperL=(-85, -15, 0), ForeL=(-10, 0, 0), Head=(-8, 0, 0)), ["KatanaDrawn"]),
        # R: กางแขนออก แล้วชี้ดาบไปข้างหน้า + วิญญาณผู้พิทักษ์เต็มตัว
        "R": (PZ(UpperR=(-85, 0, 0), ForeR=(-5, 0, 0), UpperL=(0, -55, 0),
                 GuardianSpirit_ArmR=(0, 140, 0), GuardianSpirit_ArmL=(0, -140, 0)), ["Katana"]),
    },
    "PolearmFighter": {
        # ท่ายืนนักสู้ ถือพลองพาดไหล่ขวา มือซ้ายเท้าเอว
        "idle": (PZ(UpperL=(0, -38, 0), ForeL=(-35, 80, 0)), ["HairAwake", "Burns", "SpinBlade", "KatanaHeld"]),
        # Q: เหวี่ยงพลองขึ้นเหนือหัว แล้วฟาดลง ลำตัวก้ม 30
        "Q": (PZ(UpperR=(-150, 15, 0), ForeR=(-45, 0, 0), UpperL=(-110, -15, 0), ForeL=(-40, 0, 0), Staff=(-70, 0, 0), Torso=(12, 0, 0), Head=(-8, 0, 0)),
              ["HairAwake", "Burns", "SpinBlade", "KatanaHeld"]),
        # E: จับดาบสองมือทางขวา ฟันแนวนอน
        "E": (PZ(UpperR=(-60, -30, 0), ForeR=(-30, 0, 0), UpperL=(-55, 45, 0), ForeL=(-45, 0, 0), Torso=(0, 0, -35)),
              ["HairAwake", "Burns", "SpinBlade", "Katana", "Staff"]),
        # R: ร่างตื่น ถอดแว่น โยนทิ้ง หมุนอาวุธ
        "R": (PZ(UpperR=(-100, 20, 0), ForeR=(-40, 0, 0), UpperL=(-70, -30, 0), ForeL=(-60, 0, 0),
                 Glasses=(40, 0, 30, 1.6, -1.2, -2.6)),
              ["Hair", "Ponytail", "KatanaHeld"]),
    },
}
def spottedsurgeon_attach_sword(out):
    """ดาบคิโคคุสร้างไว้ในตำแหน่งของท่า idle (ผูกกับมือขวา) จึงคูณด้วย inverse ของ ForeR ในท่า idle
    เพื่อให้พอจัดท่า idle/Q/E แล้วกลับมาอยู่ที่เดิม และในท่า R ดาบจะตามมือขวาไปด้วย"""
    M = pose_matrices(out, POSES["SpottedSurgeon"]["idle"][0])["ForeR"].inverted()
    fore = next(j for j in out if j.name == "ForeR")
    for j in out:
        if j.name in ("LongBlade", "KikokuBlade"):
            j.v = [M @ v for v in j.v]
            j.pivot = fore.pivot.copy()


HEROES = {"StarDelinquent": stardelinquent, "GoldenNightLord": goldennightlord, "SpottedSurgeon": spottedsurgeon, "HauntedSwordsman": hauntedswordsman, "PolearmFighter": polearmfighter}
TMP = "/workspace/heroesB_work/out"


def measure(joints, skip_prefix=None):
    vs = [v.z for j in joints for v in j.v if not (skip_prefix and j.name.startswith(skip_prefix))]
    return round(min(vs), 2), round(max(vs), 2)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    out, prev = a[0], a[1]
    os.makedirs(out, exist_ok=True)
    os.makedirs(prev, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    want = a[2:] or list(HEROES)
    figs = {}
    for h in want:
        figs[h] = HEROES[h]()[0]
    made = build_big(figs, TMP)
    for h in want:
        for ext in (".glb", ".json"):
            shutil.copy(os.path.join(TMP, h + ext), os.path.join(out, h + ext))
        print(h, "z range", measure(figs[h]))
        for pn, (pose, hide) in POSES[h].items():
            render_pose(made, figs[h], h, os.path.join(prev, f"{h}_{pn}.png"), 8, pose, hide)
