"""Heroes batch 1, batch C: OrangeReaper, SnowMaiden, AntiMagicBoy, WindProdigy, SpinningCaptain. Faithful anime designs, chibi ~3 heads, Zero-Neon cel style.
blender --background -noaudio --python src/Blender/build_heroes_batchC.py -- <out folder> <picture folder> [hero ...]
Rig is built at reference height 7.0 (adult) and scaled to the spec height; the character's right side is -X (front -Y)."""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

for n, h in dict(
    # ผิว / หน้า
    skinI="F0C7A0", skinR="F3DCCB", skinA="E9BE96", skinY="F0CBA8", skinL="EBD3BE", skinD="C99A78",
    white="F7F7F5", pupil="14101A", mouth="7A2E3A", tongue="D9607A", blush="F0A090", darkeye="3A2A30",
    browI="D8681A",
    # OrangeReaper
    orange="F07A1E", orangeD="C45A10", orangeL="FFA04A", 
    
    bankaiIn="6E1218", hollow="F4F1EA", hollowR="C8202E", 
    
    # SnowMaiden
    violet="7A5AA8", violetD="4A3470", 
    snowBD="C9D6DE", ice="DDF4FF", iceE="8FBED6", 
    # AntiMagicBoy
    astaHair="9A9A96", greenA="4E8A4A", greenAD="2C5A2A",
    bullRobe="1E1E22", 
    dslayer="232326", devilR="B3202E", 
    page="F0E6CC", pageD="CDBF9E",
    # WindProdigy
    goldY="D4A93A", goldYD="8A6A1E", dawn="EDEAE2", dawnD="CFCBBF", goldG="C9A44A",
    windSpiritH="A8E0B0", wingS="DFF5E1", spiritG="BFE8C4", spiritGD="7FBF8A",
    bowW="EAF8EC", grimYD="C9A44A", leaf="8FD09A",
    # SpinningCaptain
    leviHair="1A1A1D", leviHairL="33333A", greyE="7C838A", greyED="4A4F55", tired="B9A08E", cravat="F1EFE8", 
    jacket="A68A5B", jacketD="7E6640", leather="4A3526", leatherL="6A4E38", metalD="6E757C", gas="8E959C",
    cloak="3E5236", cloakD="2B3A26", cloakL="526A48", blade="C5CBD1", bladeE="EEF2F5",
    wire="A8AFB6", wingsB="3A5A8C", 
).items():
    color(n, h)

pi = math.pi
S = (-1, 1)
D = math.radians


# ---------------------------------------------------------------- ตัวช่วยทั่วไป
def frame(a, b):
    """Rotation that takes +Z to b - a."""
    d = (Vector(b) - Vector(a)).normalized()
    return d.to_track_quat("Z", "Y").to_matrix().to_4x4()


def along(j, a, b, r0, r1, col, n=10, flat=1.0):
    return j.tube([a, b], [r0, r1], col, n, flat)


def place(j, at, rot, fn):
    """Run fn() and transform everything it added into the frame at/rot (rot in radians)."""
    m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
    a, b = len(j.v), len(j.f)
    fn()
    for i in range(a, len(j.v)):
        j.v[i] = m @ j.v[i]


def surf_y(c, r, x, z):
    """Front (-Y) of an ellipsoid centred at c with radii r."""
    q = 1 - ((x - c[0]) / r[0]) ** 2 - ((z - c[2]) / r[2]) ** 2
    return c[1] - r[1] * math.sqrt(max(q, 0.02))


def scale_all(joints, k):
    for j in joints:
        j.v = [v * k for v in j.v]
        j.pivot = j.pivot * k


def top_of(joints):
    return max(v.z for j in joints for v in j.v)


# ---------------------------------------------------------------- โครงตัวละครชิบิ (สูงอ้างอิง 7.0)
class Rig:
    def __init__(self, bulk=1.0, slim=1.0, shoulder=1.0, head=1.0):
        self.bulk, self.slim, self.sh = bulk, slim, shoulder
        hr = 1.18 * head
        self.hr = (hr, hr * 0.95, hr * 0.98)
        self.hc = Vector((0, 0, 7.0 - hr * 1.02))       # จุดกลางหัว
        self.chin = self.hc.z - self.hr[2]
        self.neck = self.chin - 0.12
        self.shz = self.neck - 0.22                       # ความสูงไหล่
        self.hip = 2.45
        self.knee = 1.32
        self.sho = {s: Vector((s * 1.02 * shoulder * bulk, 0, self.shz)) for s in S}
        self.elb = {s: Vector((s * 1.34 * shoulder * bulk, -0.05, self.shz - 1.02)) for s in S}
        self.wri = {s: Vector((s * 1.46 * shoulder * bulk, -0.14, self.shz - 1.92)) for s in S}
        self.hand = {s: self.wri[s] + Vector((s * 0.05, -0.05, -0.3)) for s in S}
        self.thip = {s: Vector((s * 0.47 * bulk, 0, self.hip)) for s in S}
        self.knee_p = {s: Vector((s * 0.5 * bulk, -0.02, self.knee)) for s in S}
        self.ank = {s: Vector((s * 0.52 * bulk, 0.0, 0.36)) for s in S}


def face(head, eyes, R, skin, iris, irisD, style="normal", mouth="flat", brow=None, lashes=True):
    """ตาอนิเมะ 2 ชั้นสี + รูม่านตา + แสงสะท้อน, คิ้ว, ปาก. style: normal / sharp / tired / soft"""
    c, r = R.hc, R.hr
    ez = c.z - r[2] * 0.12
    ex = r[0] * 0.42
    ew, eh = r[0] * 0.27, r[2] * 0.33
    if style == "sharp":
        eh *= 0.8
    if style == "tired":
        eh *= 0.72
    for s in S:
        x = s * ex
        y = surf_y(c, r, x, ez)
        tilt_z = {"normal": s * 0.0, "sharp": -s * 0.22, "tired": -s * 0.12, "soft": s * 0.05}[style]
        eyes.ball((x, y + 0.05, ez), (ew * 1.12, 0.07, eh * 1.1), "pupil", (0, 0, tilt_z), 16, 10)          # ขอบตา
        eyes.ball((x, y - 0.005, ez - eh * 0.04), (ew * 0.95, 0.06, eh * 0.98), "white", (0, 0, tilt_z), 16, 10)
        eyes.ball((x, y - 0.04, ez - eh * 0.02), (ew * 0.62, 0.05, eh * 0.86), irisD, (0, 0, tilt_z), 14, 10)
        eyes.ball((x, y - 0.065, ez - eh * 0.1), (ew * 0.52, 0.045, eh * 0.7), iris, (0, 0, tilt_z), 14, 10)
        eyes.ball((x, y - 0.085, ez - eh * 0.02), (ew * 0.26, 0.035, eh * 0.42), "pupil", (0, 0, tilt_z), 10, 8)
        eyes.ball((x - s * ew * 0.28, y - 0.1, ez + eh * 0.38), ew * 0.2, "white", seg=8, rings=6)
        eyes.ball((x + s * ew * 0.25, y - 0.1, ez - eh * 0.4), ew * 0.1, "white", seg=6, rings=5)
        # ขนตาบนเส้นหนา
        eyes.curve([(x - s * ew * 1.15, y - 0.02, ez + eh * 0.55), (x, y - 0.08, ez + eh * 1.02), (x + s * ew * 1.2, y - 0.0, ez + eh * (0.62 if style != "sharp" else 0.95))], 0.055, 0.035, "pupil", 6, 6)
        if style == "tired":  # ใต้ตาคล้ำแบบหัวหน้าดาบหมุน
            eyes.curve([(x - s * ew * 0.8, y - 0.0, ez - eh * 1.2), (x, y - 0.05, ez - eh * 1.45), (x + s * ew * 0.9, y - 0.0, ez - eh * 1.15)], 0.035, 0.02, "tired", 6, 5)
        # คิ้ว
        bz = ez + eh * 1.55
        bc = brow or "pupil"
        if style in ("sharp", "tired"):  # คิ้วขมวดเฉียงลงหากลางหน้า
            eyes.curve([(x - s * ew * 1.05, surf_y(c, r, x - s * ew, bz + 0.12) - 0.03, bz + 0.14), (x, surf_y(c, r, x, bz) - 0.04, bz + 0.02), (x + s * ew * 0.95, surf_y(c, r, x + s * ew, bz) - 0.03, bz - 0.16)], 0.06, 0.035, bc, 6, 6)
        else:
            eyes.curve([(x - s * ew * 1.0, surf_y(c, r, x - s * ew, bz) - 0.03, bz - 0.04), (x, surf_y(c, r, x, bz) - 0.04, bz + 0.08), (x + s * ew * 1.0, surf_y(c, r, x + s * ew, bz) - 0.03, bz - 0.02)], 0.055, 0.03, bc, 6, 6)
    # จมูกเล็ก
    nz = ez - eh * 1.25
    head.ball((0, surf_y(c, r, 0, nz) - 0.02, nz), (0.05, 0.06, 0.05), R.skinD, seg=6, rings=4)
    mz = c.z - r[2] * 0.6
    my = surf_y(c, r, 0, mz) - 0.02
    if mouth == "smile":
        head.curve([(-0.26, my + 0.06, mz + 0.07), (0, my - 0.01, mz - 0.05), (0.26, my + 0.06, mz + 0.07)], 0.045, 0.03, "mouth", 6, 6)
    elif mouth == "grin":  # ยิ้มกว้างเห็นฟันแบบเด็กดาบดำ
        head.ball((0, my + 0.02, mz), (0.36, 0.05, 0.17), "pupil", seg=14, rings=8)
        head.ball((0, my - 0.0, mz + 0.07), (0.31, 0.05, 0.06), "white", seg=12, rings=6)
    elif mouth == "frown":
        head.curve([(-0.2, my + 0.04, mz - 0.04), (0, my - 0.01, mz + 0.03), (0.2, my + 0.04, mz - 0.04)], 0.04, 0.03, "mouth", 6, 6)
    else:
        head.curve([(-0.17, my + 0.03, mz), (0, my - 0.01, mz - 0.01), (0.17, my + 0.03, mz)], 0.035, 0.03, "mouth", 6, 6)


def shout_mouth(R, skin):
    """หน้าตะโกน/จริงจัง แยกเป็นข้อต่อ FaceShout (เปิดใช้ในคัตซีน R)"""
    j = Joint("FaceShout", tuple(R.hc), "Head")
    c, r = R.hc, R.hr
    ez = c.z - r[2] * 0.12
    mz = c.z - r[2] * 0.6
    my = surf_y(c, r, 0, mz)
    j.ball((0, my + 0.03, mz - 0.04), (0.27, 0.06, 0.24), "pupil", seg=14, rings=10)
    j.ball((0, my - 0.0, mz + 0.1), (0.21, 0.05, 0.06), "white", seg=12, rings=6)
    j.ball((0, my - 0.0, mz - 0.15), (0.15, 0.05, 0.07), "tongue", seg=10, rings=6)
    return j


def skull(head, R, skin):
    c, r = R.hc, R.hr
    head.tube([(0, 0, R.neck - 0.3), (0, 0, R.chin + 0.3)], [0.36, 0.34], skin, 12)
    head.ball(c, r, skin, seg=28, rings=18)
    for s in S:  # หู
        head.ball((s * r[0] * 0.98, 0.05, c.z - r[2] * 0.15), (0.1, 0.16, 0.22), skin, seg=8, rings=6)


def hair_cap(head, R, col, back=1.0, lift=0.08, front=0.0):
    """กระโหลกผมครอบหัว เว้นหน้า"""
    c, r = R.hc, R.hr
    head.ball((c.x, c.y + 0.1 * back, c.z + lift), (r[0] * 1.07, r[1] * 1.07 * back, r[2] * 1.05), col, seg=26, rings=16)


def spike(head, a, b, c_, r0, col, flat=0.6, n=7):
    head.curve([a, b, c_], r0, 0.02, col, 7, n, flat, (0, 0, 1), r0 * 0.15)


def limb_leg(R, s, pants, pants2=None, boot=None, boot_h=0.0, shoe=None, wrap=None):
    """ขาหนึ่งข้าง: ต้นขา (Thigh) + แข้ง/เท้า (Shin) คืนค่า joint ทั้งสอง"""
    side = "R" if s < 0 else "L"
    hip, knee, ank = R.thip[s], R.knee_p[s], R.ank[s]
    b = R.bulk
    th = Joint("Thigh" + side, tuple(hip), "Torso")
    th.tube([hip + Vector((0, 0, 0.25)), (hip + knee) / 2, knee + Vector((0, 0, 0.05))], [0.47 * b, 0.42 * b, 0.37 * b], pants, 14)
    sn = Joint("Shin" + side, tuple(knee), "Thigh" + side)
    if boot:
        sn.tube([knee + Vector((0, 0, 0.1)), (knee + ank) / 2, ank + Vector((0, 0, 0.02))], [0.39 * b, 0.36 * b, 0.33 * b], boot, 14)
        sn.lathe([(0.41 * b, 0), (0.43 * b, 0.12), (0.39 * b, 0.2)], leather_top(boot), (knee.x, knee.y, knee.z - 0.02), n=14)
    else:
        sn.tube([knee + Vector((0, 0, 0.1)), (knee + ank) / 2 + Vector((0, 0, 0.1)), ank + Vector((0, 0, 0.25))], [0.37 * b, 0.33 * b, 0.3 * b], pants2 or pants, 14)
    if wrap:
        for k in range(3):
            z = ank.z + 0.25 + k * 0.2
            sn.lathe([(0.36 * b, 0), (0.37 * b, 0.07)], wrap, (ank.x, ank.y, z), n=14)
    ft = shoe or boot or "pupil"
    sn.ball((ank.x, ank.y - 0.22, 0.2), (0.36 * b, 0.62 * b, 0.21), ft, seg=14, rings=8)
    sn.ball((ank.x, ank.y + 0.12, 0.24), (0.33 * b, 0.3 * b, 0.25), ft, seg=12, rings=8)
    return th, sn


def leather_top(boot):
    return boot


def arm(R, s, upper_col, fore_col, skin, sleeve_end=0.55, cuff=None, hand_col=None, muscle=1.0, glove_to_elbow=False):
    """แขนหนึ่งข้าง: ต้นแขน (Upper) + ปลายแขน/มือ (Fore); sleeve_end = สัดส่วนของปลายแขนที่แขนเสื้อคลุม"""
    side = "R" if s < 0 else "L"
    sho, elb, wri, hand = R.sho[s], R.elb[s], R.wri[s], R.hand[s]
    b = R.bulk * muscle
    up = Joint("Upper" + side, tuple(sho), "Torso")
    up.ball(sho, 0.4 * b, upper_col, seg=14, rings=10)
    up.tube([sho + Vector((s * 0.02, 0, 0.05)), (sho + elb) / 2, elb + Vector((0, 0, 0.04))], [0.37 * b, 0.34 * b, 0.31 * b], upper_col, 14)
    fo = Joint("Fore" + side, tuple(elb), "Upper" + side)
    fo.ball(elb, 0.31 * b, fore_col if sleeve_end > 0.05 else skin, seg=12, rings=8)
    mid = elb + (wri - elb) * sleeve_end
    if sleeve_end > 0.02:
        fo.tube([elb, mid], [0.32 * b, 0.3 * b], fore_col, 14)
        if cuff:
            fo.tube([mid - (wri - elb) * 0.08, mid + (wri - elb) * 0.06], [0.35 * b, 0.35 * b], cuff, 14)
    fo.tube([mid - (wri - elb) * 0.02, wri], [0.27 * b, 0.24 * b], skin if sleeve_end < 0.98 else fore_col, 12)
    hc = hand_col or skin
    fo.ball(hand, (0.27 * b, 0.24 * b, 0.31 * b), hc, seg=12, rings=8)
    fo.ball(hand + Vector((-s * 0.2 * b, -0.1, 0.08)), (0.1 * b, 0.1 * b, 0.16 * b), hc, seg=8, rings=6)  # นิ้วโป้ง
    return up, fo


def fist(fo, R, s, col):
    """เปลี่ยนมือเป็นกำปั้น (ใช้กับมือที่ไม่ถือของ)"""
    h = R.hand[s]
    fo.ball(h + Vector((0, -0.04, -0.02)), (0.3 * R.bulk, 0.28 * R.bulk, 0.3 * R.bulk), col, seg=12, rings=8)


# ---------------------------------------------------------------- OrangeReaper
def orangereaper():
    R = Rig(bulk=1.0)
    R.skinD = "skinD"
    out = []
    # ขา: กางเกงฮากามะดำ รองเท้าแตะ
    legs_j = []
    for s in S:
        th, sn = limb_leg(R, s, "bullRobe", "bullRobe", shoe="skinI")
        ank = R.ank[s]
        sn.ball((ank.x, ank.y - 0.22, 0.1), (0.38, 0.66, 0.1), "dawnD", seg=12, rings=6)        # พื้นรองเท้า
        sn.tube([(ank.x - 0.3, ank.y - 0.25, 0.3), (ank.x, ank.y - 0.62, 0.24), (ank.x + 0.3, ank.y - 0.25, 0.3)], [0.05] * 3, "leviHairL", 6)  # สายรองเท้า
        legs_j += [th, sn]
    torso = Joint("Torso", (0, 0, R.hip), None)
    # เสื้อคลุมยมทูตดำ คอไขว้ขาว
    torso.lathe([(1.18, R.hip - 0.25), (1.2, R.hip + 0.3), (1.12, R.shz - 0.7), (1.3, R.shz - 0.05), (1.18, R.shz + 0.18), (0.5, R.neck + 0.05)], "bullRobe", sx=1.05, sy=0.78, n=26)
    # ชายเสื้อคลุมยาวถึงต้นขา
    torso.lathe([(1.34, R.hip - 1.05), (1.28, R.hip - 0.4), (1.2, R.hip + 0.1)], "bullRobe", sx=1.05, sy=0.82, n=26, wave=lambda a, z: math.sin(a * 6) * 0.03)
    for s in S:
        torso.tube([(s * 0.62, -0.62, R.neck + 0.02), (s * 0.66, -0.98, R.shz - 0.45), (s * 0.22, -1.02, R.shz - 1.05), (-s * 0.3, -0.92, R.shz - 1.6)], [0.16, 0.2, 0.2, 0.14], "white", 8, 0.45, (0, -1, 0.2))
    # สายคาดเอวขาว
    torso.lathe([(1.2, R.hip + 0.02), (1.26, R.hip + 0.14), (1.26, R.hip + 0.42), (1.2, R.hip + 0.54)], "white", sx=1.05, sy=0.8, n=26)
    torso.ball((0.35, -1.02, R.hip + 0.2), (0.26, 0.12, 0.2), "white", seg=10, rings=6)
    out.append(torso)
    out += legs_j
    # หัว
    head = Joint("Head", (0, 0, R.neck), "Torso")
    skull(head, R, "skinI")
    c, r = R.hc, R.hr
    # ผมส้มชี้ยุ่ง
    hair_cap(head, R, "orange", back=1.02, lift=0.12)
    spikes = [  # (มุมรอบหัว, ความสูงปลาย, ความยาว, เอียง)
        (-170, 0.9, 0.9), (-140, 1.3, 1.1), (-110, 1.0, 1.0), (-80, 1.45, 1.2), (-50, 1.1, 1.0), (-20, 1.5, 1.25),
        (10, 1.2, 1.05), (40, 1.55, 1.25), (70, 1.0, 1.0), (100, 1.4, 1.15), (130, 1.05, 1.0), (160, 1.25, 1.05),
    ]
    for i, (ad, up, ln) in enumerate(spikes):
        a = D(ad)
        x, y = math.sin(a), math.cos(a)
        base = Vector((x * r[0] * 0.7, y * r[1] * 0.7 + 0.1, c.z + r[2] * 0.62))
        mid = Vector((x * r[0] * 1.1, y * r[1] * 1.1 + 0.1, c.z + r[2] * 0.95 + up * 0.25))
        tip = Vector((x * (r[0] * 1.25 + ln * 0.45), y * (r[1] * 1.25 + ln * 0.45) + 0.15, c.z + r[2] * 1.0 + up * 0.62))
        head.curve([base, mid, tip], 0.34, 0.02, "orange" if i % 2 == 0 else "orangeD", 7, 7, 0.7, (0, 0, 1), 0.08)
    # ผมหน้าม้าชี้ลงข้างหน้า
    for s, xx in ((-1, -0.75), (-1, -0.3), (1, 0.25), (1, 0.72)):
        head.curve([(xx * 0.7, -r[1] * 0.55, c.z + r[2] * 0.95), (xx, -r[1] * 1.02, c.z + r[2] * 0.62), (xx * 1.15, -r[1] * 1.12, c.z + r[2] * (0.18 if abs(xx) > 0.5 else 0.36))], 0.26, 0.02, "orange", 7, 7, 0.55, (0, -1, 0), 0.05)
    for s in S:  # จอนข้างหู
        head.curve([(s * r[0] * 0.9, -r[1] * 0.55, c.z + r[2] * 0.35), (s * r[0] * 1.08, -r[1] * 0.7, c.z - r[2] * 0.1), (s * r[0] * 1.0, -r[1] * 0.62, c.z - r[2] * 0.62)], 0.2, 0.02, "orangeD", 6, 6, 0.5, (s, 0, 0))
    out.append(head)
    eyes = Joint("Eyes", (0, 0, R.neck), "Head")
    face(head, eyes, R, "skinI", "browI", "orangeD", "sharp", "frown", brow="orangeD")
    out += [eyes, shout_mouth(R, "skinI")]
    # แขน
    for s in S:
        up, fo = arm(R, s, "bullRobe", "bullRobe", "skinI", sleeve_end=0.72, cuff="white")
        out += [up, fo]
    hr = R.hand[-1]
    # ดาบ Zangetsu ใบใหญ่พันผ้าขาว: ด้ามอยู่ในมือขวา ใบขึ้นไปด้านบน
    z = Joint("Zangetsu", tuple(hr), "ForeR")
    d = Vector((0.12, 0.18, 1)).normalized()
    grip_len = 1.25
    z.tube([hr - d * 0.55, hr + d * grip_len], [0.13, 0.13], "dawn", 10)
    for k in range(6):
        p = hr - d * 0.5 + d * (k * 0.3)
        z.lathe([(0.14, 0), (0.15, 0.05)], "dawnD", tuple(p), n=10, rot=tuple(d.to_track_quat("Z", "Y").to_euler()))
    z.ball(hr - d * 0.6, (0.2, 0.16, 0.14), "hollowR", seg=10, rings=6)
    base = hr + d * (grip_len + 0.05)
    bl = 4.3
    # ใบดาบทรงมีดใหญ่ กว้าง ปลายตัดเฉียง
    side = Vector((1, 0, 0))
    nrm = d.cross(side).normalized()
    rot = tuple(Matrix((side, nrm, d)).transposed().to_euler())
    def blade_pt(t, w):
        return base + d * (bl * t) + side * w
    outline = [(-0.42, 0), (0.5, 0), (0.52, bl * 0.86), (0.2, bl), (-0.42, bl * 0.97)]
    z.plate(outline, 0.16, "blade", tuple(base), rot, 0.04)
    z.plate([(-0.42, bl * 0.97), (0.2, bl), (0.16, bl - 0.12), (-0.42, bl * 0.9)], 0.17, "bladeE", tuple(base), rot, 0.02)
    # ผ้าขาวพันโคนใบ
    for k in range(4):
        p = base + d * (0.18 + k * 0.22)
        z.box(tuple(p), (1.06, 0.26, 0.16), "dawn", rot, 0.03)
    # สายแดงห้อยจากด้าม
    z.curve([hr - d * 0.62, hr - d * 0.7 + Vector((0.1, 0.1, -0.6)), hr - d * 0.5 + Vector((0.2, 0.25, -1.25))], 0.07, 0.05, "hollowR", 6, 6, 0.4)
    out.append(z)
    # Eclipse: Tensa Zangetsu ใบดำยาว ด้ามพันผ้าดำ โซ่ที่ปลายด้าม
    t = Joint("BlackMoonEclipseSlash", tuple(hr), "ForeR")
    t.tube([hr - d * 0.5, hr + d * 1.05], [0.12, 0.12], "pupil", 10)
    for k in range(5):
        p = hr - d * 0.42 + d * (k * 0.3)
        t.lathe([(0.13, 0), (0.14, 0.05)], "leviHairL", tuple(p), n=10, rot=tuple(d.to_track_quat("Z", "Y").to_euler()))
    tb = hr + d * 1.1
    t.plate([(-0.2, 0), (0.22, 0), (0.2, 4.6), (0.0, 5.05), (-0.2, 4.7)], 0.12, "bullRobe", tuple(tb), rot, 0.03)
    t.plate([(0.12, 0.1), (0.2, 0.1), (0.18, 4.55), (0.1, 4.5)], 0.13, "leviHairL", tuple(tb), rot, 0.01)
    # โซ่ที่ปลายด้าม
    cp = hr - d * 0.5
    for k in range(5):
        q = cp + Vector((0.08 * k, 0.05 * math.sin(k), -0.24 * k - 0.05 * k * k * 0.3))
        t.lathe([(0.09, -0.05), (0.11, 0), (0.09, 0.05)], "blade", tuple(q), n=8, rot=(pi / 2 if k % 2 else 0, 0, 0))
    out.append(t)
    # เสื้อคลุม Eclipse ดำยาว ชายขาด ซับในแดง
    bc = Joint("BankaiCoat", (0, 0.2, R.shz), "Torso")
    jag = lambda a, zz: (0.22 * math.sin(a * 7) + 0.12 * math.sin(a * 13 + 1)) * max(0, 1.2 - zz) if zz < 1.2 else 0
    bc.lathe([(1.62, 0.15), (1.5, 0.9), (1.38, 1.9), (1.34, R.hip - 0.1 + 0.0 - 0.0)[:2] and (1.34, 2.6), (1.42, R.shz - 0.25), (1.25, R.shz + 0.2), (0.62, R.neck + 0.08)], "bullRobe", sx=1.05, sy=0.84, n=30, a0=28, a1=332, thick=0.08,
             wave=lambda a, zz: (0.2 * math.sin(a * 7) + 0.1 * math.sin(a * 13 + 1)) * max(0.0, 1.0 - zz))
    bc.lathe([(1.55, 0.2), (1.44, 0.9), (1.33, 1.9)], "bankaiIn", sx=1.05, sy=0.84, n=30, a0=30, a1=330, thick=0.02,
             wave=lambda a, zz: (0.2 * math.sin(a * 7) + 0.1 * math.sin(a * 13 + 1)) * max(0.0, 1.0 - zz))
    for s in S:  # ปกคอตั้งของเสื้อคลุม Eclipse
        bc.plate([(s * 0.35, R.neck - 0.1), (s * 0.95, R.neck + 0.05), (s * 0.9, R.neck + 0.62), (s * 0.45, R.neck + 0.4)], 0.1, "bullRobe", (0, -0.55, 0), (0.2, 0, 0), 0.02)
    out.append(bc)
    # หน้ากากฮอลโลว์ ขาว ลายแดง (เก็บไว้ข้างเอวซ้าย)
    hm = Joint("HollowMask", (1.25, -0.3, R.hip + 0.2), "Torso")
    mp = Vector((1.42, -0.55, R.hip + 0.05))
    mrot = (D(10), D(-20), D(-25))
    mm = Matrix.Translation(mp) @ Euler(mrot).to_matrix().to_4x4()
    hm.ball(mp, (0.62, 0.3, 0.78), "hollow", mrot, 20, 14)
    for s in S:
        hm.ball(mm @ Vector((s * 0.24, -0.26, 0.16)), (0.15, 0.06, 0.17), "dawnD", mrot, 10, 8)
        hm.ball(mm @ Vector((s * 0.24, -0.29, 0.16)), (0.07, 0.04, 0.09), "pupil", mrot, 8, 6)
        hm.curve([mm @ Vector((s * 0.1, -0.3, 0.66)), mm @ Vector((s * 0.3, -0.3, 0.42)), mm @ Vector((s * 0.44, -0.25, 0.05))], 0.045, 0.03, "hollowR", 6, 5)
    for k in range(5):
        x = -0.32 + k * 0.16
        hm.box(tuple(mm @ Vector((x, -0.27, -0.36))), (0.1, 0.05, 0.2), "dawnD", mrot, 0.01)
    hm.curve([mm @ Vector((0, -0.3, -0.1)), mm @ Vector((0, -0.31, -0.2))], 0.03, 0.02, "dawnD", 3, 5)
    out.append(hm)
    return out, R


# ---------------------------------------------------------------- SnowMaiden
def snowmaiden():
    R = Rig(bulk=0.92, slim=1.0, shoulder=0.95, head=1.0)
    R.skinD = "skinD"
    out = []
    for s in S:
        th, sn = limb_leg(R, s, "bullRobe", "bullRobe", shoe="skinR")
        ank = R.ank[s]
        sn.ball((ank.x, ank.y - 0.22, 0.1), (0.36, 0.62, 0.1), "dawnD", seg=12, rings=6)
        sn.tube([(ank.x - 0.28, ank.y - 0.25, 0.28), (ank.x, ank.y - 0.58, 0.22), (ank.x + 0.28, ank.y - 0.25, 0.28)], [0.045] * 3, "leviHairL", 6)
        # ถุงเท้าขาวแบบทาบิ
        sn.tube([ank + Vector((0, 0, 0.02)), ank + Vector((0, 0, 0.42))], [0.31, 0.33], "white", 12)
        out += [th, sn]
    torso = Joint("Torso", (0, 0, R.hip))
    torso.lathe([(1.05, R.hip - 0.25), (1.06, R.hip + 0.3), (1.0, R.shz - 0.6), (1.14, R.shz - 0.05), (1.04, R.shz + 0.16), (0.46, R.neck + 0.05)], "bullRobe", sx=1.02, sy=0.78, n=26)
    torso.lathe([(1.2, R.hip - 1.0), (1.14, R.hip - 0.4), (1.07, R.hip + 0.1)], "bullRobe", sx=1.02, sy=0.82, n=26, wave=lambda a, z: math.sin(a * 6) * 0.03)
    for s in S:
        torso.tube([(s * 0.56, -0.56, R.neck + 0.02), (s * 0.6, -0.9, R.shz - 0.42), (s * 0.2, -0.94, R.shz - 0.98), (-s * 0.28, -0.84, R.shz - 1.5)], [0.14, 0.18, 0.18, 0.12], "white", 8, 0.45, (0, -1, 0.2))
    torso.lathe([(1.06, R.hip + 0.02), (1.12, R.hip + 0.14), (1.12, R.hip + 0.4), (1.06, R.hip + 0.5)], "white", sx=1.02, sy=0.8, n=26)
    out.append(torso)
    # ผ้าพันคอยาวสีขาว พันคอ ปลายห้อยด้านหลัง
    sc = Joint("Scarf", (0, 0, R.neck), "Torso")
    sc.lathe([(0.5, -0.12), (0.62, 0.02), (0.62, 0.22), (0.5, 0.34)], "white", sy=0.95, n=20)
    for s, ln in ((-1, 2.3), (1, 1.9)):
        sc.curve([(s * 0.3, 0.42, R.neck + 0.2), (s * 0.55, 0.95, R.neck - 0.6), (s * 0.7 + 0.1, 1.15, R.neck - ln * 0.6), (s * 0.6, 1.2, R.neck - ln * 0.8)], 0.24, 0.18, "white" if s < 0 else "dawnD", 9, 8, 0.3, (0, 1, 0))
    out.append(sc)
    head = Joint("Head", (0, 0, R.neck), "Torso")
    skull(head, R, "skinR")
    c, r = R.hc, R.hr
    hair_cap(head, R, "leviHair", back=1.03, lift=0.1)
    # ผมสั้นสีดำ ปลายแหลมชี้ลงรอบหัว (ทรงบ็อบสั้นปลายแหลมของรูเคีย)
    for i, ad in enumerate(range(-175, 180, 22)):
        a = D(ad)
        x, y = math.sin(a), math.cos(a)
        if y < -0.5:
            continue
        base = Vector((x * r[0] * 0.72, y * r[1] * 0.72 + 0.1, c.z + r[2] * 0.55))
        mid = Vector((x * r[0] * 1.14, y * r[1] * 1.16 + 0.1, c.z + r[2] * 0.2))
        tip = Vector((x * r[0] * 1.2, y * r[1] * 1.24 + 0.12, c.z - r[2] * (0.55 + 0.25 * (i % 2)) + 0.25 * max(0.0, -y)))
        head.curve([base, mid, tip], 0.3, 0.02, "leviHair" if i % 2 else "leviHairL", 7, 7, 0.55, (x, y, 0), 0.05)
    # กระจุกผมชี้เล็กๆ กลางกระหม่อม
    for xx, dx in ((-0.3, -0.25), (0.05, 0.05), (0.35, 0.3)):
        head.curve([(xx, 0.05, c.z + r[2] * 1.0), (xx + dx * 0.5, 0.0, c.z + r[2] * 1.18), (xx + dx, -0.1, c.z + r[2] * 1.3)], 0.16, 0.02, "leviHair", 5, 6)
    # หน้าม้าปลายแหลม
    for xx, zz in ((-0.82, -0.05), (-0.45, -0.25), (-0.08, -0.02), (0.32, -0.22), (0.72, -0.02)):
        head.curve([(xx * 0.6, -r[1] * 0.55, c.z + r[2] * 0.95), (xx, -r[1] * 1.03, c.z + r[2] * 0.6), (xx * 1.1, -r[1] * 1.1, c.z + r[2] * (0.2 + zz))], 0.24, 0.02, "leviHair", 7, 7, 0.5, (0, -1, 0), 0.05)
    for s in S:  # ปอยข้างแก้มยาวถึงคาง
        head.curve([(s * r[0] * 0.92, -r[1] * 0.5, c.z + r[2] * 0.35), (s * r[0] * 1.08, -r[1] * 0.62, c.z - r[2] * 0.2), (s * r[0] * 0.95, -r[1] * 0.55, c.z - r[2] * 0.95)], 0.2, 0.02, "leviHair", 6, 6, 0.5, (s, 0, 0))
    out.append(head)
    eyes = Joint("Eyes", (0, 0, R.neck), "Head")
    face(head, eyes, R, "skinR", "violet", "violetD", "soft", "flat", brow="leviHair")
    out += [eyes, shout_mouth(R, "skinR")]
    for s in S:
        up, fo = arm(R, s, "bullRobe", "bullRobe", "skinR", sleeve_end=0.8, cuff=None)
        out += [up, fo]
    # ดาบดาบหิมะขาว สีขาวทั้งเล่ม ริบบิ้นขาวที่ปลายด้าม — วางแนวตั้งหน้าลำตัว ด้ามอยู่ในมือทั้งสอง
    grip = Vector((0, -1.25, R.hip + 0.75))
    sw = Joint("Shirayuki", tuple(grip), "ForeR")
    sw.tube([grip + Vector((0, 0, 0.55)), grip - Vector((0, 0, 0.62))], [0.09, 0.09], "dawn", 10)
    for k in range(5):
        sw.lathe([(0.1, 0), (0.105, 0.04)], "snowBD", tuple(grip + Vector((0, 0, 0.45 - k * 0.22))), n=10)
    sw.lathe([(0.05, 0), (0.3, 0.02), (0.32, 0.07), (0.05, 0.09)], "white", tuple(grip - Vector((0, 0, 0.66))), n=18)  # ซึบะ
    bb = grip - Vector((0, 0, 0.72))
    sw.plate([(-0.13, 0), (0.13, 0), (0.12, -2.0), (0.0, -2.35), (-0.12, -2.05)], 0.07, "white", tuple(bb), (0, 0, 0), 0.02)
    # ริบบิ้นขาวยาวจากปลายด้าม
    top = grip + Vector((0, 0, 0.58))
    for s in S:
        sw.curve([top, top + Vector((s * 0.25, 0.1, 0.25)), top + Vector((s * 0.55, 0.2, -0.1)), top + Vector((s * 0.45, 0.35, -0.7))], 0.07, 0.03, "white", 8, 6, 0.35, (0, -1, 0))
    out.append(sw)
    # ร่าง Eclipse: ชุดขาวทั้งตัว (คลุมทับชุดยมทูต)
    bk = Joint("BankaiRobe", (0, 0, R.hip), "Torso")
    bk.lathe([(1.12, R.hip - 0.3), (1.13, R.hip + 0.3), (1.07, R.shz - 0.6), (1.21, R.shz - 0.05), (1.1, R.shz + 0.18), (0.5, R.neck + 0.06)], "white", sx=1.02, sy=0.78, n=26)
    bk.lathe([(1.62, 0.35), (1.42, R.hip - 0.9), (1.22, R.hip - 0.2), (1.14, R.hip + 0.15)], "white", sx=1.02, sy=0.84, n=28, wave=lambda a, z: math.sin(a * 8) * 0.05)
    for s in S:
        bk.tube([(s * 0.58, -0.6, R.neck + 0.04), (s * 0.62, -0.95, R.shz - 0.42), (s * 0.2, -0.99, R.shz - 0.98), (-s * 0.3, -0.88, R.shz - 1.5)], [0.14, 0.18, 0.18, 0.12], "dawnD", 8, 0.45, (0, -1, 0.2))
    bk.lathe([(1.12, R.hip + 0.0), (1.18, R.hip + 0.14), (1.18, R.hip + 0.42), (1.12, R.hip + 0.52)], "ice", sx=1.02, sy=0.8, n=26)
    # ผมยาวสีขาวด้านหลังแบบ Eclipse
    bk.curve([(0, 0.9, R.neck + 0.3), (0, 1.45, R.shz - 0.6), (0.1, 1.55, R.hip - 0.3), (0, 1.5, R.hip - 1.3)], 0.7, 0.25, "white", 10, 10, 0.45, (0, 1, 0), 0.15)
    out.append(bk)
    for s in S:
        side = "R" if s < 0 else "L"
        bs = Joint("BankaiSleeve" + side, tuple(R.sho[s]), "Upper" + side)
        bs.tube([R.sho[s] + Vector((0, 0, 0.08)), (R.sho[s] + R.elb[s]) / 2, R.elb[s]], [0.44, 0.42, 0.4], "white", 14)
        out.append(bs)
        bf = Joint("BankaiFore" + side, tuple(R.elb[s]), "Fore" + side)
        bf.tube([R.elb[s], R.elb[s] + (R.wri[s] - R.elb[s]) * 0.8], [0.38, 0.36], "white", 14)
        out.append(bf)
        bt = Joint("BankaiLeg" + side, tuple(R.thip[s]), "Thigh" + side)
        bt.tube([R.thip[s] + Vector((0, 0, 0.25)), (R.thip[s] + R.knee_p[s]) / 2, R.knee_p[s] + Vector((0, 0, 0.05))], [0.5, 0.46, 0.4], "white", 14)
        out.append(bt)
    return out, R


def grimoire(name, pivot, parent, cover, trim, emblem, at, rot):
    """ตำราเวทลอยเปิดอยู่: ปก + หน้ากระดาษสองข้าง + สัญลักษณ์"""
    b = Joint(name, pivot, parent)
    m = Matrix.Translation(at) @ Euler(rot).to_matrix().to_4x4()
    for s in S:
        lean = Euler(rot).to_matrix() @ Euler((0, 0, s * 0.22)).to_matrix()
        rr = tuple(lean.to_euler())
        b.box(m @ Vector((s * 0.62, 0.12, 0)), (1.25, 0.1, 1.7), cover, rr, 0.04)
        b.box(m @ Vector((s * 0.58, -0.02, 0)), (1.1, 0.18, 1.52), "page", rr, 0.03)
        for i in range(4):
            b.box(m @ Vector((s * 0.58, -0.12, 0.5 - i * 0.3)), (0.75 - (i % 2) * 0.2, 0.02, 0.05), "pageD", rr, 0.005)
        for zz in (-0.78, 0.78):
            b.box(m @ Vector((s * 1.12, 0.1, zz)), (0.22, 0.16, 0.2), trim, rr, 0.03)
    b.tube([m @ Vector((0, 0.14, -0.85)), m @ Vector((0, 0.14, 0.85))], [0.12, 0.12], cover, 10)
    if emblem:
        b.plate(star(0.3, 0.45, 5) if emblem == "star" else [(-0.26, -0.2), (0.26, -0.2), (0.3, 0.1), (0, 0.28), (-0.3, 0.1)], 0.05, trim, tuple(m @ Vector((-0.6, 0.19, 0.05))), tuple(rot), 0.01)
    return b


# ---------------------------------------------------------------- AntiMagicBoy
def antimagicboy():
    R = Rig(bulk=1.06, shoulder=1.08, head=1.0)
    R.skinD = "skinD"
    out = []
    for s in S:
        th, sn = limb_leg(R, s, "bullRobe", "bullRobe", boot="pupil")
        ank = R.ank[s]
        sn.lathe([(0.44, 0), (0.46, 0.18), (0.42, 0.3)], "pupil", (ank.x, ank.y, R.knee - 0.05), n=14)
        sn.ball((ank.x, ank.y - 0.22, 0.1), (0.4, 0.68, 0.1), "pupil", seg=12, rings=6)
        out += [th, sn]
    torso = Joint("Torso", (0, 0, R.hip))
    # เสื้อกล้ามดำ
    torso.lathe([(1.12, R.hip - 0.2), (1.14, R.hip + 0.3), (1.12, R.shz - 0.7), (1.3, R.shz - 0.05), (1.15, R.shz + 0.18), (0.5, R.neck + 0.02)], "bullRobe", sx=1.08, sy=0.78, n=26)
    torso.lathe([(1.16, R.hip - 0.05), (1.2, R.hip + 0.05), (1.2, R.hip + 0.25), (1.16, R.hip + 0.35)], "leather", sx=1.08, sy=0.8, n=26)  # เข็มขัด
    torso.box((0, -0.98, R.hip + 0.15), (0.3, 0.08, 0.24), "goldG", bevel=0.03)
    out.append(torso)
    # เสื้อคลุม Black Bull ดำ ขอบทอง เปิดด้านหน้า
    rb = Joint("Robe", (0, 0.1, R.shz), "Torso")
    rb.lathe([(1.62, R.hip - 1.15), (1.52, R.hip - 0.3), (1.46, R.hip + 0.6), (1.5, R.shz - 0.2), (1.36, R.shz + 0.22), (0.62, R.neck + 0.08)], "bullRobe", sx=1.06, sy=0.86, n=30, a0=32, a1=328, thick=0.08,
             wave=lambda a, z: math.sin(a * 7) * 0.04 * max(0, R.hip - z))
    rb.lathe([(1.64, R.hip - 1.15), (1.54, R.hip - 1.02)], "goldG", sx=1.06, sy=0.86, n=30, a0=32, a1=328, thick=0.1,
             wave=lambda a, z: math.sin(a * 7) * 0.04 * max(0, R.hip - z))
    for s in S:  # ขอบทองด้านหน้าเสื้อคลุม
        a = D(32)
        rb.tube([(s * math.sin(a) * 1.64 * 1.06, -math.cos(a) * 1.64 * 0.86, R.hip - 1.1), (s * math.sin(a) * 1.5 * 1.06, -math.cos(a) * 1.5 * 0.86, R.shz - 0.3), (s * 0.66, -0.62, R.neck + 0.02)], [0.05, 0.05, 0.05], "goldG", 6)
    # ตราวัวดำที่หลัง
    rb.ball((0, 1.42, R.shz - 0.55), (0.42, 0.06, 0.36), "pupil", seg=14, rings=8)
    for s in S:
        rb.curve([(s * 0.3, 1.46, R.shz - 0.35), (s * 0.55, 1.48, R.shz - 0.15), (s * 0.62, 1.44, R.shz + 0.05)], 0.07, 0.02, "goldG", 5, 6)  # เขา
    rb.ball((0, 1.47, R.shz - 0.72), (0.18, 0.04, 0.12), "goldG", seg=10, rings=6)
    out.append(rb)
    head = Joint("Head", (0, 0, R.neck), "Torso")
    skull(head, R, "skinA")
    c, r = R.hc, R.hr
    hair_cap(head, R, "astaHair", back=1.02, lift=0.1)
    # ผมเทาหม่นชี้สั้น
    for i, ad in enumerate(range(-170, 171, 28)):
        a = D(ad)
        x, y = math.sin(a), math.cos(a)
        base = Vector((x * r[0] * 0.7, y * r[1] * 0.7 + 0.1, c.z + r[2] * 0.62))
        mid = Vector((x * r[0] * 1.05, y * r[1] * 1.05 + 0.1, c.z + r[2] * 1.0))
        tip = Vector((x * r[0] * 1.3, y * r[1] * 1.3 + 0.1, c.z + r[2] * (1.25 + 0.12 * (i % 2))))
        head.curve([base, mid, tip], 0.3, 0.02, "astaHair" if i % 2 == 0 else "greyED", 6, 7, 0.7)
    for xx in (-0.7, -0.25, 0.25, 0.7):  # ผมหน้าม้าสั้นโผล่ใต้ผ้าคาดหัว
        head.curve([(xx * 0.7, -r[1] * 0.6, c.z + r[2] * 0.72), (xx, -r[1] * 1.02, c.z + r[2] * 0.55), (xx * 1.1, -r[1] * 1.08, c.z + r[2] * 0.3)], 0.2, 0.02, "astaHair", 5, 6, 0.5, (0, -1, 0))
    # ผ้าคาดหัวดำ + สัญลักษณ์ Black Bull สีทอง
    hz = c.z + r[2] * 0.42
    head.lathe([(1.0, -0.17), (1.03, -0.1), (1.03, 0.12), (1.0, 0.18)], "bullRobe", (0, 0.04, hz), sx=r[0] * 1.1, sy=r[1] * 1.12, n=28)
    head.plate([(-0.3, -0.12), (0.3, -0.12), (0.26, 0.1), (0, 0.16), (-0.26, 0.1)], 0.05, "pupil", (0, -r[1] * 1.2 - 0.02, hz), (D(8), 0, 0), 0.01)
    for s in S:
        head.curve([(s * 0.18, -r[1] * 1.24, hz + 0.08), (s * 0.32, -r[1] * 1.24, hz + 0.2), (s * 0.36, -r[1] * 1.2, hz + 0.3)], 0.035, 0.01, "goldG", 4, 5)
    head.ball((0, -r[1] * 1.25, hz - 0.04), (0.1, 0.03, 0.06), "goldG", seg=8, rings=6)
    for s, dz in ((-1, 0.0), (1, -0.25)):  # ปลายผ้าคาดหัวห้อยด้านหลัง
        head.curve([(s * 0.3, r[1] * 1.05, hz), (s * 0.55, r[1] * 1.35, hz - 0.5), (s * 0.45, r[1] * 1.3, hz - 1.1 + dz)], 0.12, 0.04, "bullRobe", 6, 6, 0.3, (0, 1, 0))
    out.append(head)
    eyes = Joint("Eyes", (0, 0, R.neck), "Head")
    face(head, eyes, R, "skinA", "greenA", "greenAD", "normal", "grin", brow="greyED")
    out += [eyes, shout_mouth(R, "skinA")]
    for s in S:
        up, fo = arm(R, s, "skinA", "skinA", "skinA", sleeve_end=0.0, muscle=1.12)
        if s > 0:
            fist(fo, R, s, "skinA")
        out += [up, fo]
    hr = R.hand[-1]
    # ดาบสังหารปีศาจ: ใบใหญ่หนาสีดำ สันเทา ยาวเกือบเท่าตัว
    ds = Joint("BladeCorps", tuple(hr), "ForeR")
    d = Vector((0.1, 0.15, 1)).normalized()
    side = Vector((1, 0, 0))
    nrm = d.cross(side).normalized()
    rot = tuple(Matrix((side, nrm, d)).transposed().to_euler())
    ds.tube([hr - d * 0.7, hr + d * 0.75], [0.14, 0.14], "leather", 10)
    for k in range(5):
        ds.lathe([(0.15, 0), (0.16, 0.05)], "pupil", tuple(hr - d * 0.6 + d * k * 0.28), n=10, rot=tuple(d.to_track_quat("Z", "Y").to_euler()))
    ds.ball(hr - d * 0.76, 0.19, "metalD", seg=10, rings=6)
    ds.box(tuple(hr + d * 0.82), (1.0, 0.34, 0.18), "metalD", rot, 0.04)  # การ์ด
    bb = hr + d * 0.92
    L = 4.6
    ds.plate([(-0.62, 0), (0.62, 0), (0.66, L * 0.9), (0.5, L), (-0.5, L), (-0.66, L * 0.9)], 0.26, "dslayer", tuple(bb), rot, 0.05)
    ds.plate([(-0.2, 0.1), (0.2, 0.1), (0.2, L - 0.15), (-0.2, L - 0.15)], 0.3, "metalD", tuple(bb), rot, 0.02)  # สันเทา
    ds.box(tuple(bb + d * 0.35), (0.5, 0.32, 0.3), "pupil", rot, 0.03)
    out.append(ds)
    # ดาบ Demon-Dweller ใบเรียวกว่า (ใช้ในท่า E)
    dw = Joint("DemonDweller", tuple(hr), "ForeR")
    dw.tube([hr - d * 0.6, hr + d * 0.7], [0.12, 0.12], "leather", 10)
    dw.box(tuple(hr + d * 0.76), (0.8, 0.26, 0.14), "goldG", rot, 0.03)
    dw.plate([(-0.3, 0), (0.3, 0), (0.28, 3.6), (0.0, 4.2), (-0.28, 3.6)], 0.14, "bullRobe", tuple(hr + d * 0.84), rot, 0.03)
    dw.plate([(-0.06, 0.2), (0.06, 0.2), (0.05, 3.5), (-0.05, 3.5)], 0.16, "devilR", tuple(hr + d * 0.84), rot, 0.01)
    out.append(dw)
    # ตำราเวทของ AntiMagicBoy (ปกดำ สัญลักษณ์ห้าแฉก) ลอยข้างตัว
    out.append(grimoire("Grimoire", (2.6, -0.6, R.shz + 0.3), "Torso", "bullRobe", "goldG", "star", (2.75, -0.9, R.shz + 0.55), (D(-15), 0, D(25))))
    # ร่าง Black AntiMagicBoy: แขนขวาปีศาจดำลายแดง, ปีกข้างเดียวที่หลังขวา, เขาข้างเดียว
    for nm, par, a_, b_ in (("DevilUpperR", "UpperR", R.sho[-1], R.elb[-1]), ("DevilForeR", "ForeR", R.elb[-1], R.wri[-1])):
        dv = Joint(nm, tuple(a_), par)
        dv.tube([a_, (a_ + b_) / 2, b_], [0.46, 0.44, 0.4] if nm == "DevilUpperR" else [0.42, 0.4, 0.36], "pupil", 14)
        for k in range(3):
            p0 = a_ + (b_ - a_) * (0.2 + k * 0.25)
            dv.curve([p0 + Vector((-0.4, -0.15, 0.08)), p0 + Vector((-0.2, -0.42, 0)), p0 + Vector((0.25, -0.3, -0.1))], 0.045, 0.03, "devilR", 5, 5)
        if nm == "DevilForeR":
            dv.ball(R.hand[-1], (0.36, 0.32, 0.38), "pupil", seg=12, rings=8)
            for k in range(3):  # กรงเล็บ
                p = R.hand[-1] + Vector((-0.18 + k * 0.18, -0.1, -0.25))
                dv.curve([p, p + Vector((0, -0.12, -0.22)), p + Vector((0, -0.1, -0.4))], 0.07, 0.01, "devilR", 4, 5)
        out.append(dv)
    wg = Joint("DevilWing", (-0.55, 0.75, R.shz - 0.2), "Torso")
    # ปีกปีศาจข้างเดียวที่หลังขวา: แผ่นปีกสีดำขอบหยัก มีกระดูกปีกและลายแดง
    root2 = Vector((-0.5, 1.05, R.shz - 0.35))
    tips = [Vector((-2.3, 1.25, R.shz + 2.3)), Vector((-3.5, 1.35, R.shz + 1.45)), Vector((-3.35, 1.35, R.shz + 0.25)), Vector((-2.6, 1.25, R.shz - 0.75))]
    outline = [root2, root2 + Vector((-0.55, 0.08, 1.35)), tips[0]]
    for i in range(len(tips) - 1):
        mid = (tips[i] + tips[i + 1]) / 2
        notch = root2 + (mid - root2) * 0.7
        outline += [notch, tips[i + 1]]
    outline += [root2 + Vector((-0.7, 0.05, -0.7))]
    wv, wf = [], []
    for dy in (-0.05, 0.05):
        for p in outline:
            wv.append((p.x, p.y + dy, p.z))
    n_ = len(outline)
    wf.append(tuple(range(n_))[::-1])
    wf.append(tuple(range(n_, 2 * n_)))
    for i in range(n_):
        k = (i + 1) % n_
        wf.append((i, k, k + n_, i + n_))
    wg.add(wv, wf, "bullRobe", False)
    for tp in tips:  # กระดูกปีก
        wg.curve([root2 + Vector((0, -0.07, 0)), (root2 + tp) / 2 + Vector((0, -0.1, 0.1)), tp], 0.13, 0.035, "pupil", 7, 6)
    wg.curve([root2 + Vector((-0.2, -0.08, 0.2)), root2 + Vector((-1.3, -0.1, 0.9)), root2 + Vector((-2.2, -0.08, 1.0))], 0.05, 0.02, "devilR", 6, 5)
    wg.ball(tips[0] + Vector((0.05, 0, -0.05)), 0.12, "pupil", seg=8, rings=6)
    out.append(wg)
    hn = Joint("DevilHorn", (-0.55, -0.2, c.z + r[2] * 0.8), "Head")
    hn.curve([(-0.55, -0.25, c.z + r[2] * 0.75), (-0.95, -0.45, c.z + r[2] * 1.15), (-1.0, -0.85, c.z + r[2] * 1.55)], 0.22, 0.02, "pupil", 7, 8)
    out.append(hn)
    return out, R


def feather_wing(j, root, s, span, col, dark, n=6, up=0.6):
    """ปีกขนนก: ก้านปีกโค้ง + ขนนกซ้อนกัน"""
    root = Vector(root)
    tip = root + Vector((s * span, 0.35, span * up))
    j.curve([root, (root + tip) / 2 + Vector((0, 0.05, 0.25)), tip], 0.1, 0.04, dark, 7, 6)
    for i in range(n):
        t = (i + 0.6) / n
        base = root + (tip - root) * t
        ln = span * (0.75 - 0.35 * t)
        end = base + Vector((s * ln * 0.25, 0.12, -ln))
        j.curve([base, (base + end) / 2 + Vector((0, -0.04, 0)), end], 0.16 * (1 - 0.3 * t), 0.03, col if i % 2 == 0 else dark, 6, 6, 0.25, (0, -1, 0), 0.04)


# ---------------------------------------------------------------- WindProdigy
def windprodigy():
    R = Rig(bulk=0.92, shoulder=0.95)
    R.skinD = "skinD"
    out = []
    for s in S:
        th, sn = limb_leg(R, s, "bullRobe", "bullRobe", boot="pupil")
        ank = R.ank[s]
        sn.lathe([(0.4, 0), (0.42, 0.16), (0.38, 0.26)], "pupil", (ank.x, ank.y, R.knee + 0.05), n=14)
        sn.ball((ank.x, ank.y - 0.22, 0.1), (0.37, 0.64, 0.1), "pupil", seg=12, rings=6)
        out += [th, sn]
    torso = Joint("Torso", (0, 0, R.hip))
    torso.lathe([(1.04, R.hip - 0.75), (1.03, R.hip - 0.2), (1.04, R.hip + 0.3), (1.0, R.shz - 0.6), (1.14, R.shz - 0.05), (1.02, R.shz + 0.16), (0.46, R.neck + 0.02)], "bullRobe", sx=1.02, sy=0.76, n=26)
    torso.lathe([(1.06, R.hip - 0.02), (1.1, R.hip + 0.06), (1.1, R.hip + 0.22), (1.06, R.hip + 0.3)], "leatherL", sx=1.02, sy=0.78, n=26)
    out.append(torso)
    # เสื้อคลุมขาว Golden Dawn ขอบทอง เปิดหน้า
    rb = Joint("Robe", (0, 0.1, R.shz), "Torso")
    rb.lathe([(1.5, R.hip - 1.25), (1.4, R.hip - 0.3), (1.32, R.hip + 0.6), (1.38, R.shz - 0.2), (1.26, R.shz + 0.22), (0.58, R.neck + 0.08)], "dawn", sx=1.04, sy=0.86, n=30, a0=34, a1=326, thick=0.07,
             wave=lambda a, z: math.sin(a * 7) * 0.04 * max(0, R.hip - z))
    rb.lathe([(1.52, R.hip - 1.25), (1.42, R.hip - 1.13)], "goldG", sx=1.04, sy=0.86, n=30, a0=34, a1=326, thick=0.09,
             wave=lambda a, z: math.sin(a * 7) * 0.04 * max(0, R.hip - z))
    for s in S:
        a = D(34)
        rb.tube([(s * math.sin(a) * 1.52 * 1.04, -math.cos(a) * 1.52 * 0.86, R.hip - 1.2), (s * math.sin(a) * 1.36 * 1.04, -math.cos(a) * 1.36 * 0.86, R.shz - 0.3), (s * 0.6, -0.58, R.neck + 0.02)], [0.045] * 3, "goldG", 6)
    rb.lathe([(0.6, R.neck - 0.02), (0.7, R.neck + 0.1), (0.66, R.neck + 0.3)], "dawn", sy=0.95, n=20, a0=40, a1=320, thick=0.06)  # ปกคอ
    # ตรา Golden Dawn ที่อกซ้าย
    rb.ball((0.62, -1.12, R.shz - 0.45), (0.17, 0.05, 0.17), "goldG", seg=10, rings=6)
    out.append(rb)
    head = Joint("Head", (0, 0, R.neck), "Torso")
    skull(head, R, "skinY")
    c, r = R.hc, R.hr
    hair_cap(head, R, "leviHair", back=1.02, lift=0.1)
    for i, ad in enumerate(range(-160, 170, 30)):  # ผมด้านหลังและข้าง ปลายแหลม
        a = D(ad)
        x, y = math.sin(a), math.cos(a)
        if y < -0.4:
            continue
        base = Vector((x * r[0] * 0.75, y * r[1] * 0.75 + 0.1, c.z + r[2] * 0.55))
        mid = Vector((x * r[0] * 1.12, y * r[1] * 1.12 + 0.1, c.z + r[2] * 0.6))
        tip = Vector((x * r[0] * 1.35, y * r[1] * 1.4 + 0.15, c.z + r[2] * 0.1 - 0.3 * (i % 2)))
        head.curve([base, mid, tip], 0.28, 0.02, "leviHair" if i % 2 else "leviHairL", 6, 7, 0.6)
    # ผมเสยข้าง ปรกตาข้างหนึ่ง (ข้างขวาของตัว = -X)
    head.curve([(0.55, -r[1] * 0.35, c.z + r[2] * 1.02), (0.1, -r[1] * 0.95, c.z + r[2] * 0.95), (-0.55, -r[1] * 1.12, c.z + r[2] * 0.55), (-0.85, -r[1] * 1.02, c.z - r[2] * 0.05)], 0.34, 0.03, "leviHair", 10, 8, 0.45, (0, -1, 0), 0.1)
    head.curve([(0.75, -r[1] * 0.4, c.z + r[2] * 0.9), (0.95, -r[1] * 0.95, c.z + r[2] * 0.55), (1.0, -r[1] * 1.0, c.z + r[2] * 0.0)], 0.26, 0.03, "leviHairL", 8, 7, 0.45, (0, -1, 0))
    head.curve([(0.3, -r[1] * 0.2, c.z + r[2] * 1.05), (-0.2, -r[1] * 0.7, c.z + r[2] * 1.3), (-0.75, -r[1] * 0.75, c.z + r[2] * 1.12)], 0.26, 0.02, "leviHair", 7, 7, 0.5, (0, -1, 0))
    for s in S:
        head.curve([(s * r[0] * 0.95, -r[1] * 0.45, c.z + r[2] * 0.3), (s * r[0] * 1.08, -r[1] * 0.55, c.z - r[2] * 0.2), (s * r[0] * 1.0, -r[1] * 0.45, c.z - r[2] * 0.7)], 0.18, 0.02, "leviHair", 6, 6, 0.5, (s, 0, 0))
    out.append(head)
    eyes = Joint("Eyes", (0, 0, R.neck), "Head")
    face(head, eyes, R, "skinY", "goldY", "goldYD", "normal", "flat", brow="leviHair")
    out += [eyes, shout_mouth(R, "skinY")]
    for s in S:
        up, fo = arm(R, s, "dawn", "dawn", "skinY", sleeve_end=0.85, cuff="goldG")
        out += [up, fo]
    out.append(grimoire("Grimoire", (-2.6, -0.6, R.shz + 0.3), "Torso", "dawn", "grimYD", None, (-2.75, -0.9, R.shz + 0.55), (D(-15), 0, D(-25))))
    # ภูตลม ตัวเล็กสูง 1.2 studs (อ้างอิง) ผมเขียวอ่อน ปีกโปร่ง ชุดขาว — ลอยข้างไหล่ซ้าย
    sp = Vector((2.15, -0.35, R.shz + 1.25))
    sy = Joint("Tailwind", tuple(sp), "Torso")
    k = 0.62  # สเกลของภูตลม
    sy.lathe([(0.2 * k, -0.95 * k), (0.42 * k, -0.55 * k), (0.3 * k, 0.1 * k), (0.34 * k, 0.3 * k), (0.12 * k, 0.42 * k)], "white", tuple(sp), n=14)
    sy.ball(sp + Vector((0, 0, 0.72 * k)), (0.42 * k, 0.4 * k, 0.42 * k), "skinY", seg=14, rings=10)
    sy.ball(sp + Vector((0, 0.05, 0.8 * k)), (0.47 * k, 0.45 * k, 0.42 * k), "windSpiritH", seg=14, rings=10)
    for s in S:
        sy.curve([sp + Vector((s * 0.3 * k, -0.3 * k, 1.0 * k)), sp + Vector((s * 0.5 * k, -0.1 * k, 0.5 * k)), sp + Vector((s * 0.45 * k, 0.05, 0.1 * k))], 0.12 * k, 0.02, "spiritGD", 5, 6)
        sy.ball(sp + Vector((s * 0.16 * k, -0.38 * k, 0.7 * k)), (0.07 * k, 0.04, 0.09 * k), "violetD", seg=6, rings=4)
        sy.curve([sp + Vector((s * 0.12 * k, 0.3 * k, 0.25 * k)), sp + Vector((s * 0.7 * k, 0.55 * k, 0.75 * k)), sp + Vector((s * 1.05 * k, 0.5 * k, 0.35 * k))], 0.22 * k, 0.03, "wingS", 6, 6, 0.18, (0, 1, 0), 0.08)
        sy.curve([sp + Vector((s * 0.12 * k, 0.3 * k, 0.15 * k)), sp + Vector((s * 0.6 * k, 0.55 * k, -0.1 * k)), sp + Vector((s * 0.8 * k, 0.5 * k, -0.5 * k))], 0.16 * k, 0.03, "wingS", 6, 6, 0.18, (0, 1, 0), 0.06)
        sy.ball(sp + Vector((s * 0.36 * k, -0.05, 0.12 * k)), (0.08 * k, 0.08 * k, 0.16 * k), "skinY", seg=6, rings=4)
    out.append(sy)
    # ร่าง Gale Arrow Dive: ปีกคู่สีเขียวอ่อน เขาสั้น ชุดขาวเขียว
    for s in S:
        side = "R" if s < 0 else "L"
        w = Joint("SpiritWing" + side, (s * 0.5, 0.8, R.shz - 0.1), "Torso")
        feather_wing(w, (s * 0.5, 0.85, R.shz - 0.1), s, 2.6, "spiritG", "spiritGD", 6, 0.75)
        out.append(w)
        h = Joint("SpiritHorn" + side, (s * 0.5, -0.1, c.z + r[2] * 0.85), "Head")
        h.curve([(s * 0.5, -0.1, c.z + r[2] * 0.85), (s * 0.75, -0.2, c.z + r[2] * 1.15), (s * 0.8, -0.45, c.z + r[2] * 1.4)], 0.14, 0.02, "spiritGD", 6, 7)
        out.append(h)
        st = Joint("SpiritRobe" + side, tuple(R.sho[s]), "Upper" + side)
        st.tube([R.sho[s] + Vector((0, 0, 0.06)), (R.sho[s] + R.elb[s]) / 2, R.elb[s]], [0.42, 0.4, 0.38], "spiritG", 14)
        out.append(st)
    so = Joint("SpiritRobe", (0, 0.1, R.shz), "Torso")
    so.lathe([(1.56, R.hip - 1.3), (1.46, R.hip - 0.3), (1.38, R.hip + 0.6), (1.44, R.shz - 0.2), (1.3, R.shz + 0.24), (0.6, R.neck + 0.1)], "spiritG", sx=1.04, sy=0.86, n=30, a0=34, a1=326, thick=0.07,
             wave=lambda a, z: math.sin(a * 7) * 0.04 * max(0, R.hip - z))
    so.lathe([(1.58, R.hip - 1.3), (1.48, R.hip - 1.18)], "dawn", sx=1.04, sy=0.86, n=30, a0=34, a1=326, thick=0.09)
    out.append(so)
    # คันธนูลมของท่า R
    bw = Joint("WindBow", tuple(R.hand[1]), "ForeL")
    hl = R.hand[1]
    bw.curve([hl + Vector((0, -0.1, 1.5)), hl + Vector((0, -0.75, 0.8)), hl + Vector((0, -0.9, 0)), hl + Vector((0, -0.75, -0.8)), hl + Vector((0, -0.1, -1.5))], 0.1, 0.1, "bowW", 12, 6, belly=0.03)
    bw.tube([hl + Vector((0, -0.1, 1.5)), hl + Vector((0.0, 0.55, 0)), hl + Vector((0, -0.1, -1.5))], [0.03, 0.03, 0.03], "wingS", 4)
    out.append(bw)
    return out, R


# ---------------------------------------------------------------- SpinningCaptain
def spinningcaptain_blade(j, hand, s, reverse=True):
    """ใบมีดบางสีเงิน ด้ามจับควบคุม; reverse = จับกลับด้าน ใบมีดชี้ลงไปด้านหลัง"""
    h = Vector(hand)
    # จับกลับด้าน: ใบมีดพาดไปด้านหลังตามแนวปลายแขน (ขนานพื้นไปด้านหลัง) แบบท่าเฉพาะของหัวหน้าดาบหมุน
    d = Vector((s * 0.05, 1.0, 0.12)).normalized() if reverse else Vector((s * 0.08, -0.35, 1)).normalized()
    j.box(tuple(h), (0.2, 0.26, 0.62), "metalD", tuple(d.to_track_quat("Z", "Y").to_euler()), 0.04)  # ด้ามควบคุม
    j.tube([h - d * 0.3, h + d * 0.35], [0.07, 0.07], "leather", 8)
    side = Vector((1, 0, 0))
    nrm = d.cross(side).normalized()
    rot = tuple(Matrix((side, nrm, d)).transposed().to_euler())
    bb = h + d * 0.4
    j.plate([(-0.07, 0), (0.09, 0), (0.08, 2.7), (0.0, 3.05), (-0.12, 2.75)], 0.035, "blade", tuple(bb), rot, 0.01)
    j.plate([(0.03, 0.05), (0.085, 0.05), (0.075, 2.68), (0.03, 2.66)], 0.04, "bladeE", tuple(bb), rot, 0.005)


def spinningcaptain():
    R = Rig(bulk=1.0, shoulder=1.1)
    R.skinD = "skinD"
    out = []
    for s in S:
        th, sn = limb_leg(R, s, "cravat", "cravat", boot="leather")
        ank = R.ank[s]
        sn.lathe([(0.42, 0), (0.44, 0.3), (0.42, 0.42)], "leather", (ank.x, ank.y, R.knee - 0.35), n=14)  # บูทยาว
        sn.ball((ank.x, ank.y - 0.22, 0.1), (0.38, 0.66, 0.1), "pupil", seg=12, rings=6)
        out += [th, sn]
    torso = Joint("Torso", (0, 0, R.hip))
    # เชิ้ตขาว + แจ็กเก็ตหน่วยสำรวจสีน้ำตาลอ่อน
    torso.lathe([(1.08, R.hip - 0.2), (1.1, R.hip + 0.3), (1.06, R.shz - 0.6), (1.26, R.shz - 0.05), (1.12, R.shz + 0.18), (0.48, R.neck + 0.02)], "jacket", sx=1.06, sy=0.78, n=26)
    torso.plate([(-0.3, R.neck - 0.02), (0.3, R.neck - 0.02), (0.2, R.shz - 0.75), (0, R.shz - 1.0), (-0.2, R.shz - 0.75)], 0.3, "cravat", (0, -0.86, 0), (0.05, 0, 0), 0.02)
    for s in S:  # ปกแจ็กเก็ต
        torso.plate([(s * 0.18, R.neck + 0.0), (s * 0.62, R.shz + 0.1), (s * 0.7, R.shz - 0.35), (s * 0.3, R.shz - 0.85), (s * 0.22, R.shz - 0.5)], 0.12, "jacketD", (0, -0.92, 0), (0.05, 0, 0), 0.02)
    # ชายแจ็กเก็ตสั้น
    torso.lathe([(1.2, R.hip - 0.55), (1.14, R.hip - 0.1), (1.1, R.hip + 0.2)], "jacket", sx=1.06, sy=0.8, n=26)
    torso.lathe([(1.12, R.hip - 0.02), (1.17, R.hip + 0.06), (1.17, R.hip + 0.2), (1.12, R.hip + 0.28)], "leather", sx=1.06, sy=0.8, n=26)
    for s in S:  # ตราปีกที่แขนเสื้อด้านบนจะอยู่บนต้นแขน — วาดที่อกแทนไม่ได้ จึงใส่ที่ไหล่ด้านข้าง
        pass
    out.append(torso)
    # ผ้าผูกคอขาว
    cr = Joint("Cravat", (0, 0, R.neck), "Torso")
    cr.lathe([(0.46, -0.1), (0.56, 0.02), (0.54, 0.26), (0.44, 0.34)], "cravat", sy=0.95, n=18)
    cr.plate([(-0.22, 0.05), (0.22, 0.05), (0.3, -0.3), (0, -0.62), (-0.3, -0.3)], 0.16, "cravat", (0, -0.62, R.neck - 0.02), (0.15, 0, 0), 0.03)
    out.append(cr)
    # สายรัดหนัง + อุปกรณ์สามมิติ: กล่องแก๊สเอวสองข้าง กล่องใบมีดข้างขา ด้ามควบคุม
    hg = Joint("Harness", (0, 0, R.hip), "Torso")
    for zz, rr in ((R.shz - 0.55, 1.2), (R.hip + 0.55, 1.12)):
        hg.lathe([(rr, -0.06), (rr + 0.04, 0), (rr + 0.04, 0.1), (rr, 0.16)], "leather", (0, 0, zz), sx=1.06, sy=0.8, n=26)
    for s in S:
        hg.tube([(s * 0.55, -0.95, R.shz + 0.05), (s * 0.62, -1.0, R.shz - 0.55), (s * 0.5, -0.92, R.hip + 0.6), (s * 0.45, -0.88, R.hip + 0.1)], [0.07] * 4, "leather", 6, 0.5, (0, -1, 0))
        hg.box((s * 0.58, -1.02, R.shz - 0.55), (0.16, 0.08, 0.16), "blade", bevel=0.02)  # หัวเข็มขัด
        # กล่องแก๊สที่เอว
        hg.lathe([(0.3, -0.55), (0.36, -0.45), (0.36, 0.45), (0.3, 0.55), (0.12, 0.62)], "gas", (s * 1.42, 0.05, R.hip + 0.1), n=16, rot=(0, s * D(8), 0))
        hg.lathe([(0.37, -0.1), (0.38, 0.0), (0.37, 0.1)], "metalD", (s * 1.42, 0.05, R.hip + 0.1), n=16)
        hg.box((s * 1.36, -0.35, R.hip + 0.62), (0.22, 0.22, 0.2), "metalD", bevel=0.03)
        # กล่องเก็บใบมีดข้างขา
        hg.box((s * 1.05, 0.05, R.hip - 0.75), (0.42, 0.62, 1.25), "metalD", (0, 0, s * D(-4)), 0.05)
        hg.box((s * 1.27, 0.05, R.hip - 0.75), (0.06, 0.5, 1.1), "blade", (0, 0, s * D(-4)), 0.02)
        for k in range(3):
            hg.box((s * 1.31, -0.12 + k * 0.17, R.hip - 0.25), (0.03, 0.08, 0.2), "blade", bevel=0.005)
        hg.tube([(s * 0.55, 0.0, R.hip + 0.2), (s * 0.95, 0.05, R.hip - 0.15), (s * 1.02, 0.05, R.hip - 0.35)], [0.06] * 3, "leather", 6)
    out.append(hg)
    for s in S:  # สายรัดต้นขา
        side = "R" if s < 0 else "L"
        lg = Joint("LegStrap" + side, tuple(R.thip[s]), "Thigh" + side)
        z = (R.hip + R.knee) / 2
        lg.lathe([(0.47, -0.06), (0.49, 0), (0.49, 0.1), (0.47, 0.16)], "leather", (R.thip[s].x, 0, z), n=14)
        out.append(lg)
    head = Joint("Head", (0, 0, R.neck), "Torso")
    skull(head, R, "skinL")
    c, r = R.hc, R.hr
    # ผมดำรองทรง อันเดอร์คัต: ด้านข้าง/หลังสั้นเกรียน ด้านบนยาวเสยไปข้างหลัง หน้าม้าปัดข้าง
    head.ball((c.x, c.y + 0.1, c.z + r[2] * 0.2), (r[0] * 1.025, r[1] * 1.03, r[2] * 0.92), "leviHairL", seg=26, rings=16)   # ผมเกรียนด้านข้าง
    head.ball((c.x, c.y + 0.1, c.z + r[2] * 0.5), (r[0] * 1.07, r[1] * 1.08, r[2] * 0.72), "leviHair", seg=26, rings=16)    # ผมด้านบนหนา
    for i, xx in enumerate((-0.72, -0.36, 0.0, 0.36, 0.72)):  # เลเยอร์ผมด้านบนเสยไปข้างหลัง
        head.curve([(xx * 0.75, -r[1] * 0.62, c.z + r[2] * 0.78), (xx * 0.95, -r[1] * 0.05, c.z + r[2] * 1.1), (xx * 1.0, r[1] * 0.6, c.z + r[2] * 1.0), (xx * 1.05, r[1] * 1.12, c.z + r[2] * 0.55)], 0.2, 0.04, "leviHair" if i % 2 == 0 else "leviHairL", 8, 7, 0.45, (0, 0, 1), 0.03)
    # หน้าม้าปัดไปด้านซ้ายของตัว (+X)
    head.curve([(-0.45, -r[1] * 0.55, c.z + r[2] * 0.95), (0.05, -r[1] * 1.0, c.z + r[2] * 0.78), (0.55, -r[1] * 1.08, c.z + r[2] * 0.55), (0.92, -r[1] * 0.92, c.z + r[2] * 0.28)], 0.22, 0.03, "leviHair", 8, 7, 0.4, (0, -1, 0), 0.05)
    head.curve([(-0.7, -r[1] * 0.5, c.z + r[2] * 0.85), (-0.92, -r[1] * 0.82, c.z + r[2] * 0.55), (-1.0, -r[1] * 0.78, c.z + r[2] * 0.2)], 0.16, 0.02, "leviHair", 6, 6, 0.4, (0, -1, 0))
    out.append(head)
    eyes = Joint("Eyes", (0, 0, R.neck), "Head")
    face(head, eyes, R, "skinL", "greyE", "greyED", "tired", "flat", brow="leviHair")
    out += [eyes, shout_mouth(R, "skinL")]
    for s in S:
        up, fo = arm(R, s, "jacket", "jacket", "skinL", sleeve_end=0.8, cuff="jacketD")
        out += [up, fo]
        side = "R" if s < 0 else "L"
        bl = Joint("Blade" + side, tuple(R.hand[s]), "Fore" + side)
        spinningcaptain_blade(bl, R.hand[s], s, reverse=True)
        out.append(bl)
    # ผ้าเช็ดในมือขวา (idle)
    hc = Joint("Cloth", tuple(R.hand[-1]), "ForeR")
    h = R.hand[-1]
    hc.box(tuple(h + Vector((-0.1, -0.2, -0.35))), (0.5, 0.08, 0.6), "white", (D(10), 0, D(8)), 0.02)
    out.append(hc)
    # ผ้าคลุมหน่วยสำรวจ เขียวเข้ม ตราปีกที่หลัง (ถอดออกได้)
    ck = Joint("Cloak", (0, 0.3, R.shz + 0.15), "Torso")
    ck.lathe([(1.95, R.hip - 1.35), (1.75, R.hip - 0.3), (1.55, R.shz - 0.5), (1.42, R.shz + 0.12), (0.7, R.neck + 0.12)], "cloak", sx=1.02, sy=0.9, n=30, a0=62, a1=298, thick=0.07,
             wave=lambda a, z: math.sin(a * 8) * 0.06 * max(0, R.hip - z) * 0.6)
    ck.lathe([(0.72, R.neck - 0.02), (0.8, R.neck + 0.12), (0.74, R.neck + 0.28)], "cloakD", sy=0.95, n=20, a0=60, a1=300, thick=0.06)
    # ตราปีกเสรีภาพที่หลัง: ปีกสองข้าง ฟ้า/ขาว
    ez = R.shz - 0.75
    for s in S:
        for k in range(4):
            x0 = s * (0.08 + k * 0.02)
            ck.curve([(x0, 1.62, ez + 0.35 - k * 0.05), (s * (0.35 + k * 0.1), 1.66, ez + 0.2 - k * 0.16), (s * (0.55 + k * 0.12), 1.62, ez - 0.1 - k * 0.2)], 0.06, 0.02, "white" if k % 2 == 0 else "wingsB", 5, 5, 0.4, (0, 1, 0))
    out.append(ck)
    # สายเคเบิล (พร็อพคัตซีน) ออกจากกล่องแก๊ส
    wr = Joint("Wires", (0, 0, R.hip), "Harness")
    for s in S:
        wr.tube([R.hand[s] + Vector((0, -0.1, 0)), R.hand[s] + Vector((s * 0.3, -1.8, 1.4)), R.hand[s] + Vector((s * 0.6, -3.6, 3.2))], [0.025, 0.022, 0.02], "wire", 5)
    out.append(wr)
    return out, R


# ---------------------------------------------------------------- รวมร่าง + สเกลตามสเปก
HEROES = {"OrangeReaper": (orangereaper, 7.0), "SnowMaiden": (snowmaiden, 6.0), "AntiMagicBoy": (antimagicboy, 6.2), "WindProdigy": (windprodigy, 6.3), "SpinningCaptain": (spinningcaptain, 6.3)}


def make(name):
    joints, R = HEROES[name][0]()
    for j in joints:
        if not j.v:
            raise RuntimeError(f"{name}: joint {j.name} is empty")
    k = HEROES[name][1] / top_of(joints)
    scale_all(joints, k)
    return joints




# ---------------------------------------------------------------- ท่าทาง idle / Q / E / R ตาม motion design ในสเปก
# แต่ละท่าเป็นมุมหมุน (องศา) ของข้อต่อ และรายชื่อข้อต่อที่ซ่อน (ร่างแปลง/พร็อพที่ใช้เฉพาะบางท่า)

FORM_I = ["BlackMoonEclipseSlash", "BankaiCoat", "HollowMask"]
BANKAI_I = ["Zangetsu", "HollowMask"]
FORM_R = ["BankaiRobe", "BankaiSleeveR", "BankaiForeR", "BankaiLegR", "BankaiSleeveL", "BankaiForeL", "BankaiLegL"]
FORM_A = ["DevilUpperR", "DevilForeR", "DevilWing", "DevilHorn", "DemonDweller"]
BLACK_A = ["DevilForeR", "DevilWing", "DevilHorn", "DemonDweller"]
FORM_Y = ["SpiritWingR", "SpiritWingL", "SpiritHornR", "SpiritHornL", "SpiritRobeR", "SpiritRobeL", "SpiritRobe"]
SH = ["FaceShout"]
NW = ["Wires"]
B = {}
POSES = {
 "OrangeReaper": {
  "idle": {"hide": FORM_I + SH, "UpperR": [0, 150, 0], "ForeR": [-60, 0, 0], "Zangetsu": [107, -38, 38], "UpperL": [-8, 0, 0], "ForeL": [-20, 0, 0]},
  "Q": {"hide": FORM_I + SH, "UpperR": [-70, 40, 0], "ForeR": [-20, 0, 0], "Zangetsu": [-30, 0, -40], "Torso": [0, 0, 10]},
  "E": {"hide": FORM_I + SH, "root": [0, 0, -0.55], "ThighR": [-55, 0, 0], "ShinR": [75, 0, 0], "ThighL": [-55, 0, 0], "ShinL": [75, 0, 0],
        "Torso": [-20, 0, 0], "UpperR": [-30, 20, 0], "UpperL": [-30, -20, 0]},
  "R": {"hide": BANKAI_I, "UpperR": [-150, 15, 0], "UpperL": [-140, -30, 0], "ForeL": [-20, 0, 0]},
 },
 "SnowMaiden": {
  "idle": dict(B, hide=FORM_R + SH),
  "Q": dict(B, hide=FORM_R + SH, Shirayuki=[180, 0, 0]),
  "E": dict(B, hide=FORM_R + SH, Shirayuki=[90, 90, 90]),
  "R": {"hide": SH, "UpperR": [-20, 0, 0], "UpperL": [-20, 0, 0], "Shirayuki": [180, 0, 0]},
 },
 "AntiMagicBoy": {
  "idle": {"hide": FORM_A + SH, "UpperR": [0, 150, 0], "ForeR": [-60, 0, 0], "BladeCorps": [105, -40, 42], "UpperL": [-15, -15, 0], "ForeL": [-50, 0, 0]},
  "Q": {"hide": FORM_A + SH, "root": [0, 0, -0.35], "ThighR": [-40, 0, 0], "ShinR": [55, 0, 0], "ThighL": [-40, 0, 0], "ShinL": [55, 0, 0],
        "Torso": [-25, 0, 0], "UpperR": [-80, 10, 0], "ForeR": [-10, 0, 0], "UpperL": [-75, -10, 0], "ForeL": [-10, 0, 0], "BladeCorps": [-107, 3, -9]},
  "E": {"hide": ["DevilUpperR", "DevilForeR", "DevilWing", "DevilHorn", "BladeCorps"] + SH, "UpperR": [-45, 0, 0], "ForeR": [-60, 0, -40],
        "UpperL": [-50, 0, 0], "ForeL": [-70, 0, 40], "DemonDweller": [-60, 0, -60]},
  "R": {"hide": ["DemonDweller"] + SH, "root": [0, 0, -0.6], "ThighR": [-80, 0, 0], "ShinR": [90, 0, 0], "ThighL": [10, 0, 0], "ShinL": [85, 0, 0],
        "Torso": [-30, 0, 0], "UpperR": [-70, 10, 0], "UpperL": [-70, -10, 0]},
 },
 "WindProdigy": {
  "idle": {"hide": FORM_Y + ["WindBow"] + SH},
  "Q": {"hide": FORM_Y + ["WindBow"] + SH, "UpperR": [-165, -20, 0], "ForeR": [-10, 0, 0], "Head": [-10, 0, 0]},
  "E": {"hide": FORM_Y + ["WindBow"] + SH, "UpperL": [-75, -15, 0], "ForeL": [-10, 0, 0]},
  "R": {"hide": SH + ["Robe"], "UpperL": [-85, 0, 0], "UpperR": [-60, -40, 0], "ForeR": [-100, 0, 0], "WindBow": [85, 0, 0]},
 },
 "SpinningCaptain": {
  "idle": {"hide": NW + SH},
  "Q": {"hide": SH, "root": [0, 0, -0.6], "ThighR": [-70, 0, 0], "ShinR": [100, 0, 0], "ThighL": [-70, 0, 0], "ShinL": [100, 0, 0],
        "Torso": [-30, 0, 0], "UpperR": [-80, 0, 0], "UpperL": [-80, 0, 0]},
  "E": {"hide": NW + SH, "UpperR": [0, 0, 85], "UpperL": [0, 0, -85], "ForeR": [-20, 0, 0], "ForeL": [-20, 0, 0]},
  "R": {"hide": SH, "root": [0, 0, 0.9], "ThighR": [-50, 0, 0], "ShinR": [80, 0, 0], "ThighL": [-50, 0, 0], "ShinL": [80, 0, 0],
        "UpperR": [-60, 0, 20], "UpperL": [-60, 0, -20], "ForeR": [-30, 0, 40], "ForeL": [-30, 0, -40]},
 },
}



# ---------------------------------------------------------------- ท่าทาง (motion design)
# picture() ของ sculpt.py ใส่ทรานส์ฟอร์มได้ข้อต่อละหนึ่งตัวและหมุนได้อย่างเดียว จึงเขียนตัวเรนเดอร์ของชุดนี้เอง
# ที่ต่อทรานส์ฟอร์มตามลำดับชั้น parent (ไหล่ -> ข้อศอก -> อาวุธ) และเลื่อนตัวลงได้ (ย่อ/คุกเข่า) แต่ใช้กล้อง/แสง/มุมมองแบบเดียวกัน
def _desc(joints):
    par = {j.name: j.parent for j in joints}
    return par


def pose_matrices(joints, pose):
    """pose: dict joint -> (rx, ry, rz) องศา หรือ dict พิเศษ {"root": (dx, dy, dz)} เลื่อนทั้งตัว (พิกัด Blender)"""
    from mathutils import Matrix, Euler, Vector
    par = _desc(joints)
    piv = {j.name: j.pivot.copy() for j in joints}
    local = {}
    for name, rot in pose.items():
        if name == "root":
            continue
        local[name] = Euler(tuple(math.radians(a) for a in rot)).to_matrix().to_4x4()
    world = {}

    def W(name):
        if name in world:
            return world[name]
        if name is None:
            m = Matrix.Identity(4)
        else:
            m = W(par.get(name))
            if name in local:
                p = m @ piv[name]
                m = Matrix.Translation(p) @ local[name] @ Matrix.Translation(-p) @ m
        world[name] = m
        return m
    root = Matrix.Translation(Vector(pose.get("root", (0, 0, 0))))
    out = {}
    for j in joints:
        pw = W(par.get(j.name))
        m = pw
        if j.name in local:
            p = pw @ piv[j.name]
            m = Matrix.Translation(p) @ local[j.name] @ Matrix.Translation(-p) @ pw
        out[j.name] = root @ m
    return out


def render_pose(made, fig, path, height, hide, pose, joints, bg="2B2440"):
    """หน้าตรง + สามส่วนสี่ เคียงกัน แบบ picture()"""
    turn = {f"{fig}_{k}": v for k, v in pose_matrices(joints, pose).items()}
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
    for x, yaw in ((-height * 0.5, 0), (height * 0.5, math.radians(-38))):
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


def render_all_poses(made, figs, pics, want):
    files = []
    for n in want:
        for look in ("idle", "Q", "E", "R"):
            p = dict(POSES[n][look])
            hide = list(p.pop("hide", []))
            path = os.path.join(pics, f"{n}_{look}.png")
            render_pose(made, n, path, HEROES[n][1] + 2.5, hide, p, figs[n])
            files.append(path)
        # รูปโชว์ร่างแปลง (Eclipse / Black AntiMagicBoy / Gale Arrow Dive)
        forms = {"OrangeReaper": ["Zangetsu", "HollowMask"], "SnowMaiden": [], "AntiMagicBoy": ["DevilForeR", "DemonDweller", "BladeCorps"],
                 "WindProdigy": ["Robe", "WindBow"], "SpinningCaptain": ["Cloak", "Wires"]}
        if n in ("OrangeReaper", "SnowMaiden", "AntiMagicBoy", "WindProdigy", "SpinningCaptain"):
            hide = [j.name for j in figs[n] if j.name in ("FaceShout",)] + forms[n]
            if n == "SpinningCaptain":
                hide = ["FaceShout", "Wires"]
            render_pose(made, n, os.path.join(pics, f"_form_{n}.png"), HEROES[n][1] + 2.5, hide, {}, figs[n])
    return files


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    out, pics = a[0], a[1]
    want = a[2:] or list(HEROES)
    os.makedirs(out, exist_ok=True)
    os.makedirs(pics, exist_ok=True)
    figs = {n: make(n) for n in want}
    made = build(figs, out)
    pal = os.path.join(out, "stage_palette.png")
    if os.path.exists(pal):
        os.replace(pal, os.path.join(out, "heroes_batchC_palette.png"))  # ไม่ทับ palette ของ batch อื่น
    for n in want:
        hide = [j.name for j in figs[n] if j.name.startswith(("Eclipse", "Devil", "Spirit", "Tensa", "FaceShout", "DemonDweller", "WindBow", "Wires"))]
        picture(made, n, os.path.join(pics, f"_draft_{n}.png"), HEROES[n][1] + 1.0, hide, [])
        tris = sum(len(o.data.polygons) for o in made[n])
        print(n, "top", round(top_of(figs[n]), 3), "tris", tris, "joints", [j.name for j in figs[n]])
    print("POSES", " ".join(render_all_poses(made, figs, pics, want)))
