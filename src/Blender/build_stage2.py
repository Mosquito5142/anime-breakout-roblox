"""Stage 2: Shirogane, the silver lord of the lantern street, and his three retainers. Original characters.
blender --background --python src/Blender/build_stage2.py -- <out folder> <picture folder> [figure ...]"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

for n, h in dict(
    white="F4F1EC", cream="DAD3CC", grey="A9A3B4", black="1C1823", soot="342D40", silver="C9D2E4", steel="8C97B4", hair="E6EAF7", hairD="AEB6D6",
    skin="B9AECB", skinD="8E81A8", ivory="F3E3BC", ivoryD="CDB07C", amber="FFB63A", plum="5B2E6B", wine="8A2742", mouth="4A2038",
    indigo="2E3A86", indigoD="1D2459", robe="6E7390", robeD="474B66", paper="F7EBCB", ink="B3263B", tan="E3BFA2", tanD="B98C70",
    snow="FAFDFF", ice="A9E4F5", iceD="5DB9DC", teal="1F7F92", tealD="125466", rose="E98BA5",
    blue="3C6FC4", blueD="264787", gold="F2C14B", goldD="B27F22", drum="C74433", hide="E9DDC4", spark="FFE76A", rope="D8A24A",
    # สีใหม่สำหรับลูกน้อง LV2 ที่ปรับตามที่เจ้าของเกมขอ (2026-12-24)
    maroon="6B1A24", maroonD="45101A", plumR="5A2A78", plumRD="3A1A52", hakamaP="221430", eyeGold="FFD45A", pupil="1A0A10",
    cult="EDE6F2", cultD="CFC3DC", cultRed="7A1E3A", cultRedD="4E1226",
    pink="E86A8E", pinkD="B83E66", tattoo="0E0F2E",
    rb1="E8404F", rb2="F59A2E", rb3="F4DE45", rb4="4CC46A", rb5="3F7FE0", rb6="8E4FD0",
).items():
    color(n, h)

pi = math.pi
S = (-1, 1)


def shirogane():
    legs = Joint("Legs", (0, 0, 7))
    for s in S:
        legs.tube([(s * 1.3, 0.1, 7.6), (s * 1.45, 0, 4), (s * 1.5, 0.15, 1)], [1.35, 1.0, 0.8], "white", 14)
        legs.tube([(s * 1.45, -1.33, 7), (s * 1.5, -0.98, 4), (s * 1.52, -0.7, 1.2)], [0.1, 0.09, 0.08], "cream", 6)
        legs.ball((s * 1.55, -0.55, 0.55), (0.95, 1.75, 0.62), "black")
        legs.ball((s * 1.55, -1.5, 0.62), (0.8, 0.85, 0.5), "soot")
        legs.lathe([(1.02, 0.75), (1.08, 1.15), (0.92, 1.6)], "cream", (s * 1.5, 0.1, 0), n=14)
    torso = Joint("Torso", (0, 0, 7))
    torso.lathe([(1.7, 6.6), (2.0, 7.2), (1.95, 8.2), (2.45, 10), (2.95, 11.4), (2.5, 12.4), (1.1, 13)], "white", sx=1.08, sy=0.72, n=28)
    # black shirt in the open front, silver waistcoat below it
    torso.plate([(-0.95, 12.6), (0.95, 12.6), (0.5, 9.7), (0, 9.2), (-0.5, 9.7)], 0.5, "black", (0, -1.83, 0), (0.05, 0, 0))
    torso.plate([(-0.85, 9.9), (0, 9.15), (0.85, 9.9), (1.15, 8.2), (0.55, 7.2), (0, 7.55), (-0.55, 7.2), (-1.15, 8.2)], 0.6, "steel", (0, -1.42, 0))
    for z in (8.9, 8.3, 7.8):
        torso.ball((0, -1.78, z), 0.15, "amber", seg=8, rings=6)
    for s in S:  # lapels like moth wings
        torso.plate([(s * 0.75, 12.75), (s * 2.25, 12.1), (s * 2.75, 11.0), (s * 1.75, 10.9), (s * 1.9, 10.1), (s * 0.62, 9.2), (s * 0.7, 10.6)], 0.34, "cream", (0, -2.0, 0), (0.02, 0, s * 0.1))
        torso.lathe([(0.1, 0.95), (1.1, 0.8), (1.65, 0.25), (1.75, -0.1), (1.5, -0.15)], "white", (s * 3.05, 0, 11.55), n=18, rot=(0, s * 0.42, 0))
        for k in range(7):  # silver fringe
            a = (k - 3) * 0.42
            x, y = 3.05 + math.cos(a) * 1.55, math.sin(a) * 1.7
            torso.tube([(s * x, y, 10.95), (s * (x + 0.12), y, 9.9)], [0.27, 0.14], "silver", 7)
    torso.lathe([(1.0, 12.4), (1.35, 13.4), (1.25, 13.5), (0.95, 12.9)], "black", sy=0.9, n=18)
    torso.moon(0.62, 0.4, "amber", (0, -2.25, 12.3))
    torso.lathe([(2.02, 7.0), (2.1, 7.25), (2.02, 7.5)], "black", sx=1.08, sy=0.74, n=28)
    tails = Joint("Tails", (0, 0.5, 7.6), "Torso")
    fold = lambda a, z: math.sin(a * 9) * 0.045 * max(0, 8 - z)
    for a, b in ((32, 176), (184, 328)):  # two long tails, split at the back
        tails.lathe([(3.9, 1.3), (3.35, 3), (2.75, 5.2), (2.2, 7), (2.05, 7.7)], "white", sx=1.05, sy=0.85, n=22, a0=a, a1=b, thick=0.22, wave=fold)
        tails.lathe([(3.72, 1.25), (3.18, 3), (2.6, 5.2), (2.02, 7)], "plum", sx=1.05, sy=0.85, n=22, a0=a + 1, a1=b - 1, thick=0.12, wave=fold)
    head = Joint("Head", (0, 0.2, 13), "Torso")
    head.tube([(0, 0.2, 12.3), (0, 0.1, 14)], [0.8, 0.8], "skinD", 12)
    head.ball((0, 0, 15.6), (2.15, 2.05, 2.3), "skin", seg=24, rings=16)
    head.ball((0, -0.55, 14.25), (1.35, 1.35, 1.05), "skin", seg=18, rings=12)
    head.ball((0, -2.12, 15.05), (0.2, 0.3, 0.36), "skin", seg=8, rings=6)
    for s in S:
        head.ball((s * 0.9, -1.72, 15.62), (0.68, 0.42, 0.42), "plum", (0, s * 0.22, s * 0.34))
        head.curve([(s * 0.3, -2.12, 16.05), (s * 0.95, -1.98, 16.4), (s * 1.6, -1.45, 16.35)], 0.17, 0.05, "hairD", n=6)
        head.curve([(s * 2.0, 0, 15.5), (s * 2.7, 0.2, 15.95), (s * 3.35, 0.45, 16.75)], 0.5, 0.04, "skin", flat=0.45, up=(0, 1, 0))
        head.ball((s * 2.45, -0.1, 14.75), (0.13, 0.13, 0.36), "amber", seg=8, rings=6)
    head.curve([(-0.72, -1.78, 14.42), (0, -1.96, 14.24), (0.82, -1.74, 14.56)], 0.07, 0.03, "mouth", n=6)
    # hair: swept back, one long tail over the shoulder, tied with an amber cord
    head.ball((0, 0.42, 16.1), (2.35, 2.1, 2.2), "hair", seg=22, rings=14)
    for i in range(11):
        a = math.radians(-100 + i * 20)
        x, y = math.sin(a) * 2.2, 0.35 + math.cos(a) * 1.9
        head.curve([(x * 0.8, y * 0.8, 17.3), (x * 1.06, y * 1.05 + 0.1, 15.8), (x * 0.92, y * 1.02 + 0.35, 13.7 - (i % 2) * 0.5)], 0.62, 0.12, "hair" if i % 2 else "hairD", flat=0.55, up=(x, y, 0.1), belly=0.12)
    for s, z in ((-1, 13.0), (1, 13.7)):
        head.curve([(s * 0.55, -1.6, 17.5), (s * 1.75, -1.75, 16.7), (s * 2.1, -1.25, 15), (s * 1.85, -1.15, z)], 0.42, 0.05, "hair", 10, flat=0.5, up=(0, -1, 0), belly=0.1)
    head.curve([(0.2, -1.75, 17.6), (0.75, -2.35, 17.0), (0.35, -2.25, 16.2)], 0.3, 0.03, "hair", flat=0.5, up=(0, -1, 0))
    eyes = Joint("Eyes", (0, 0.2, 13), "Torso", neon="FFB63A")
    for s in S:
        eyes.ball((s * 0.9, -2.03, 15.62), (0.42, 0.18, 0.2), "amber", (0, s * 0.22, s * 0.38), 12, 8)
    braid = Joint("Braid", (0, 2.0, 14.6), "Head")
    path = [(0, 1.9, 15), (-0.9, 2.7, 13.4), (-1.5, 3.0, 11), (-1.1, 3.4, 8.4), (-2.0, 3.7, 6)]
    braid.curve(path, 0.95, 0.05, "hair", 16, 12, belly=0.3)
    braid.curve([(p[0] + 0.45, p[1] + 0.35, p[2] - 0.2) for p in path], 0.5, 0.04, "hairD", 14, 8, belly=0.15)
    braid.lathe([(0.85, -0.25), (1.08, 0), (0.85, 0.25)], "amber", (-0.45, 2.4, 14.1), n=14, rot=(0.5, 0.35, 0))
    hat = Joint("Hat", (0.3, 0.1, 17.6), "Head")
    r = (-0.1, 0.16, 0)
    at = (0.25, 0.25, 17.55)
    hat.lathe([(3.05, 0.22), (3.2, 0.3), (3.1, 0.46), (1.9, 0.42), (1.85, 0.0), (2.0, -0.05)], "white", at, n=30, rot=r, wave=lambda a, z: 0)
    hat.lathe([(1.86, 0.3), (1.78, 1.6), (2.02, 3.1), (1.95, 3.28), (0.2, 3.3)], "white", at, n=28, rot=r)
    hat.lathe([(1.93, 0.42), (1.9, 1.05), (1.82, 1.1)], "black", at, n=28, rot=r)
    hat.moon(0.85, 0.5, "silver", (0.3, -1.85, 18.75), (-0.1, 0.5, 0))
    hat.ball((0.36, -1.9, 18.85), 0.22, "amber", seg=10, rings=8)
    out = [legs, torso, tails, head, eyes, braid, hat]
    for side, s in (("R", -1), ("L", 1)):
        up = Joint("Upper" + side, (s * 3.3, 0, 11.4), "Torso")
        up.tube([(s * 3.3, 0, 11.5), (s * 4.3, -0.1, 9.9), (s * 5.0, -0.3, 8.3)], [1.05, 0.98, 0.88], "white", 14)
        lo = Joint("Fore" + side, (s * 5.0, -0.3, 8.3), "Upper" + side)
        lo.tube([(s * 4.95, -0.25, 8.5), (s * 5.3, -1.4, 7.4), (s * 5.45, -2.5, 6.7)], [0.88, 0.9, 1.05], "white", 14)
        lo.tube([(s * 5.4, -2.3, 6.82), (s * 5.48, -2.85, 6.5)], [1.16, 1.2], "black", 14)
        lo.tube([(s * 5.45, -2.7, 6.6), (s * 5.5, -3.2, 6.3)], [0.72, 0.62], "silver", 12)
        lo.ball((s * 5.55, -3.7, 6.05), (0.72, 0.8, 0.62), "black")
        for k in range(4):  # open, inviting hands
            a = (k - 1.5) * 0.24
            lo.curve([(s * 5.55 + a * 1.9, -4.2, 6.1), (s * 5.6 + a * 3, -5.0, 6.25), (s * 5.65 + a * 3.6, -5.6, 6.65 - abs(a) * 0.4)], 0.24, 0.09, "black", 6, 7)
        lo.curve([(s * 5.05, -3.6, 6.2), (s * 4.55, -4.1, 6.5), (s * 4.45, -4.6, 6.95)], 0.24, 0.1, "black", 6, 7)
        # the arm it can turn into: plates of silver over dark flesh, far too big for the coat
        big = Joint("Beast" + side, (s * 3.3, 0, 11.4), "Torso")
        big.ball((s * 3.7, 0, 11.5), (1.75, 1.6, 1.6), "skinD", seg=18, rings=12)
        big.tube([(s * 3.6, 0, 11.4), (s * 5.6, -0.3, 9.9), (s * 7.2, -1.2, 7.8)], [1.35, 1.7, 1.45], "skinD", 16)
        big.tube([(s * 7.0, -1.1, 8.1), (s * 7.9, -2.4, 6.0), (s * 8.0, -3.6, 3.9)], [1.4, 2.3, 1.9], "skin", 18)
        for k in range(5):  # overlapping plates down the outside
            q = k / 4
            at = Vector((s * 4.6, 0.1, 11.6)).lerp(Vector((s * 9.4, -2.9, 5.0)), q)
            big.curve([at + Vector((-s * 0.7, -1.5, 0.6)), at + Vector((s * 0.55, -0.3, 0.5)), at + Vector((s * 0.1, 1.5, 0.5))], 0.75, 0.3, "silver" if k % 2 else "steel", 9, 9, 0.4, (s * 1, 0, 0.7), 0.35)
        for k in range(3):  # torn sleeve
            a = (k - 1) * 0.8
            big.curve([(s * 3.6, a * 1.6, 12.9), (s * 5.0, a * 2.1, 12.0), (s * 5.7, a * 2.3, 10.6 - k * 0.3)], 0.62, 0.05, "white", 7, 8, 0.3, (s, 0, 1))
        big.ball((s * 7.95, -4.3, 3.2), (1.95, 1.75, 1.5), "skinD", seg=18, rings=12)
        for k in range(4):
            x = s * (6.65 + k * 0.88)
            big.curve([(x, -5.2, 3.3), (x * 1.01, -6.7, 3.0), (x, -7.4, 1.9)], 0.62, 0.42, "skinD", 7, 9)
            big.curve([(x, -7.2, 2.2), (x, -7.9, 1.2), (x * 0.99, -7.8, 0.1)], 0.44, 0.02, "plum", 7, 8)
        big.curve([(s * 6.3, -4.0, 3.2), (s * 5.2, -5.0, 2.8), (s * 5.1, -5.9, 1.8)], 0.62, 0.38, "skinD", 6, 9)
        big.curve([(s * 5.1, -5.7, 2.0), (s * 5.2, -6.4, 1.1), (s * 5.4, -6.4, 0.3)], 0.4, 0.02, "plum", 6, 8)
        out += [up, lo, big]
    return out


def face(head, at, r, skin, blush=None):
    x, y, z = at
    head.ball(at, r, skin, seg=22, rings=14)
    head.ball((x, y - r[1] * 0.98, z - r[2] * 0.12), (0.12, 0.18, 0.2), skin, seg=8, rings=6)
    for s in S:
        head.ball((x + s * r[0] * 0.98, y + 0.1, z - 0.1), (0.2, 0.32, 0.42), skin, seg=10, rings=8)
        if blush:
            head.ball((x + s * r[0] * 0.58, y - r[1] * 0.78, z - r[2] * 0.3), (0.3, 0.14, 0.16), blush, (0, 0, s * 0.6), 10, 6)


def utsuro():
    """The hollow blade: six glowing eyes, maroon hair, a purple kimono over dark hakama, sword in its sheath."""
    body = Joint("Body", (0, 0, 4.5))
    pleat = lambda a, z: (math.sin(a * 14) * 0.1 + abs(math.cos(a / 2 + pi / 2)) ** 6 * 0.0) * max(0, 5 - z) * 0.32
    for s in S:  # split trousers, wide and pleated
        body.lathe([(1.55, 0.55), (1.35, 2.2), (0.95, 4.2), (0.7, 5.0)], "hakamaP", (s * 0.95, 0, 0), sx=0.95, sy=1.05, n=42, wave=pleat)
        body.ball((s * 0.95, -1.0, 0.32), (0.5, 0.9, 0.34), "paper", seg=12, rings=8)
        body.tube([(s * 1.2, -0.95, 0.5), (s * 0.95, -1.35, 0.62), (s * 0.7, -0.95, 0.5)], [0.09] * 3, "wine", 6)
    body.lathe([(1.62, 4.0), (1.42, 4.9), (1.45, 5.8), (1.72, 7.2), (1.3, 7.9), (0.6, 8.2)], "plumR", sx=1.1, sy=0.82, n=26)
    for s in S:
        for w, c, d in ((0.5, "wine", 0.0), (0.36, "paper", 0.07)):  # crossed collars, two layers
            if s < 0 or c == "wine":
                body.tube([(s * 0.8, -0.85, 8.15), (s * 0.85, -1.42 - d, 7.3), (s * 0.3, -1.66 - d - (s > 0) * 0.14, 6.3), (-s * 0.35, -1.54 - d, 5.3)], [w * 0.8, w, w, w * 0.8], c, 10, 0.4, (0, -1, 0.2))
        body.plate([(-0.42, -0.28), (0.42, -0.28), (0.42, 0.28), (0, 0.5), (-0.42, 0.28)], 0.1, "paper", (s * 1.25, -1.22, 6.95), (0.1, 0, s * 0.45), 0.03)
    body.lathe([(1.5, 4.55), (1.64, 4.7), (1.64, 5.35), (1.5, 5.5)], "wine", sx=1.06, sy=0.86, n=26)
    for z in (4.85, 5.2):
        body.lathe([(1.62, -0.09), (1.74, 0), (1.62, 0.09)], "rope", (0, 0, z), sx=1.06, sy=0.86, n=26)
    head = Joint("Head", (0, 0, 8.0), "Body")
    head.tube([(0, 0, 7.6), (0, 0, 8.8)], [0.45, 0.45], "tanD", 10)
    face(head, (0, 0, 9.7), (1.3, 1.25, 1.42), "tan")
    head.curve([(-0.32, -1.13, 9.02), (0, -1.2, 9.0), (0.32, -1.13, 9.02)], 0.04, 0.04, "mouth", n=6)
    # hair down to the knees
    head.ball((0, 0.22, 10.05), (1.48, 1.35, 1.35), "maroon", seg=20, rings=12)
    for i in range(13):
        a = math.radians(-108 + i * 18)
        x, y = math.sin(a), math.cos(a)
        low = 5.0 - 2.4 * math.cos(a) - (i % 3) * 0.45
        head.curve([(x * 1.0, y * 0.9 + 0.1, 10.9), (x * 1.42, y * 1.3 + 0.1, 9.6), (x * 1.5, y * 1.45 + 0.35, 7.8), (x * 1.75, y * 1.7 + 0.5, low)], 0.42, 0.05, "maroon" if i % 2 else "maroonD", 11, 8, 0.55, (x, y, 0.1), 0.1)
    for s in S:
        head.curve([(s * 0.25, -1.0, 11.05), (s * 1.05, -1.15, 10.4), (s * 1.32, -0.85, 9.1), (s * 1.2, -0.95, 7.2)], 0.3, 0.04, "maroon", 10, 8, 0.5, (0, -1, 0), 0.06)
    head.curve([(0, 0.5, 11.2), (0.15, 1.2, 12.0), (0, 2.0, 11.4)], 0.34, 0.05, "maroonD", 7, 8)
    # ตา 6 ดวง: สามคู่เรียงซ้อนกันแนวตั้ง คู่กลางใหญ่สุด เรืองแสง (เอายันต์ที่ปิดตาออกแล้ว)
    eyes = Joint("Eyes", (0, 0, 8.0), "Body", neon="FFD45A")
    R = (1.3, 1.25, 1.42)

    def fy(x, z):  # ผิวหน้าด้านหน้า (-Y) ของหัวทรงรี
        return -R[1] * math.sqrt(max(0.05, 1 - (x / R[0]) ** 2 - ((z - 9.7) / R[2]) ** 2))

    for z, dx, w, h in ((10.36, 0.4, 0.25, 0.12), (9.8, 0.5, 0.37, 0.19), (9.24, 0.38, 0.26, 0.13)):
        for s in S:
            tilt = (0, s * 0.12, -s * 0.18)
            eyes.ball((s * dx, fy(s * dx, z) - 0.03, z), (w * 1.14, 0.07, h * 1.25), "maroonD", tilt, 12, 8)  # ขอบตาเข้ม
            eyes.ball((s * dx, fy(s * dx, z) - 0.07, z), (w, 0.07, h), "eyeGold", tilt, 12, 8)
            eyes.ball((s * dx, fy(s * dx, z) - 0.12, z), (w * 0.2, 0.04, h * 0.8), "pupil", tilt, 8, 6)
    # the sword waits in its sheath at the left hip; the right hand rests on the grip
    d = Vector((-0.94, -0.3, 0.16)).normalized()
    mouth = Vector((1.05, -1.72, 4.95))
    saya = Joint("Saya", (1.05, -1.72, 4.95), "Body")
    pts = [mouth - d * (k * 0.95) + Vector((0, 0.0, -0.05 * k * k * 0.35)) for k in range(9)]
    saya.tube(pts, [0.33] * 7 + [0.31, 0.24], "indigoD", 10, 0.62, (0, 1, 0))
    for k in (0, 2, 8):
        saya.ball(pts[k], (0.42, 0.36, 0.42), "silver", seg=12, rings=8)
    saya.curve([pts[2] + Vector((0, -0.3, 0)), pts[2] + Vector((0.3, -0.6, -1.2)), pts[2] + Vector((0.1, -0.5, -2.2))], 0.13, 0.1, "wine", 6, 6)

    def grip(j, h, d, blade):
        j.tube([h - d * 1.15, h + d * 1.0], [0.19, 0.19], "wine", 8)
        for k in range(4):
            j.ball(h + d * (-0.85 + k * 0.5), 0.23, "paper", seg=8, rings=5)
        j.tube([h + d * 1.0, h + d * 1.18], [0.55, 0.55], "silver", 8)
        if blade:
            side = d.cross(Vector((1, 0, 0))).normalized()
            q = [h + d * (1.15 + 7.6 * k / 8) + side * (0.5 * (k / 8) ** 2) for k in range(9)]
            j.tube(q, [0.3, 0.32, 0.32, 0.32, 0.32, 0.31, 0.3, 0.25, 0.02], "silver", 8, 0.22, d.cross(side))
            j.tube([x - side * 0.24 for x in q], [0.13] * 8 + [0.01], "indigo", 6, 0.8, d.cross(side))
    h = mouth + d * 1.2
    rest = Joint("Hilt", tuple(mouth), "Body")
    grip(rest, h, -d, False)
    r = Joint("ArmR", (-1.6, 0, 7.3), "Body")
    r.tube([(-1.5, 0, 7.4), (-2.3, -0.7, 6.4), (-1.75, -1.6, 5.6)], [0.62, 0.85, 1.05], "plumR", 12)
    r.curve([(-2.2, -0.7, 5.9), (-2.35, -0.85, 4.6), (-1.95, -1.2, 3.7)], 0.8, 0.5, "plumR", 6, 10, 0.45, (0.6, 1, 0))
    r.tube([(-1.8, -1.52, 5.65), (-1.6, -1.8, 5.45)], [0.88, 0.8], "wine", 12)
    r.tube([(-1.6, -1.75, 5.45), (-0.75, -2.2, 5.2)], [0.36, 0.3], "tan", 10)
    r.ball((-0.55, -2.3, 5.18), (0.42, 0.38, 0.4), "tan", seg=12, rings=8)
    drawn = Joint("Drawn", (-1.6, 0, 7.3), "ArmR")
    grip(drawn, Vector((-0.55, -2.3, 5.18)), Vector((0.1, -0.62, 0.78)).normalized(), True)
    l = Joint("ArmL", (1.6, 0, 7.3), "Body")
    l.tube([(1.5, 0, 7.4), (2.3, -0.4, 6.3), (2.2, -1.2, 5.5)], [0.62, 0.85, 1.05], "plumR", 12)
    l.curve([(2.3, -0.5, 5.9), (2.5, -0.6, 4.6), (2.2, -0.9, 3.7)], 0.8, 0.5, "plumR", 6, 10, 0.45, (-0.6, 1, 0))
    l.tube([(2.2, -1.12, 5.55), (2.05, -1.45, 5.35)], [0.88, 0.8], "wine", 12)
    l.ball((1.75, -1.75, 5.15), (0.4, 0.42, 0.4), "tan", seg=12, rings=8)
    return [body, head, eyes, saya, rest, r, drawn, l]


def yukihana():
    """The snow fan dancer, tall and slim: rainbow eyes, cult-leader ceremonial robes, draped over-robe, sash,
    priest hat, and a pair of large golden fans."""
    body = Joint("Body", (0, 0, 4.0))
    wave = lambda a, h: math.sin(a * 10) * 0.035
    # ชุดเจ้าลัทธิ: เสื้อคลุมพิธีหลายชั้น ชั้นในสีแดงเข้ม ชั้นนอกสีขาวอมม่วง ชายกระโปรงซ้อนกัน
    body.lathe([(2.55, 0.15), (2.25, 1.2), (1.6, 3.0), (1.15, 4.4)], "cultRedD", sy=0.9, n=32, wave=wave)
    body.lathe([(2.42, 0.45), (2.12, 1.5), (1.5, 3.1), (1.1, 4.4)], "cultRed", sy=0.9, n=32, a0=28, a1=332, thick=0.08, wave=wave)
    body.lathe([(2.3, 0.8), (1.95, 1.9), (1.4, 3.3), (1.05, 4.4)], "cult", sy=0.9, n=32, a0=42, a1=318, thick=0.08, wave=wave)
    body.lathe([(2.2, 1.05), (2.3, 1.2), (2.2, 1.35)], "gold", sy=0.9, n=32, a0=44, a1=316, thick=0.1)  # แถบทองชายเสื้อ
    # ลำตัวเสื้อคลุมชั้นในสีขาว ปกไขว้สีแดงเข้มขลิบทอง
    body.lathe([(1.08, 4.0), (1.0, 4.9), (1.28, 6.1), (0.95, 6.8), (0.5, 7.0)], "cult", sy=0.82, n=22)
    for s in S:
        body.tube([(s * 0.62, -0.7, 6.95), (s * 0.66, -1.08, 6.2), (s * 0.22, -1.2, 5.45), (-s * 0.3, -1.12, 4.7)], [0.2, 0.26, 0.26, 0.2], "cultRed", 8, 0.4, (0, -1, 0.2))
        body.tube([(s * 0.5, -0.78, 6.95), (s * 0.54, -1.14, 6.2), (s * 0.16, -1.26, 5.45)], [0.06, 0.07, 0.06], "gold", 6, 0.5, (0, -1, 0.2))
    # เสื้อคลุมตัวนอกยาวคลุมไหล่ เปิดด้านหน้า ชายยาวห้อยลงด้านข้างและด้านหลัง
    drape = lambda a, h: math.sin(a * 7) * 0.05 * max(0, 4.5 - h)
    body.lathe([(2.05, 0.4), (1.95, 2.4), (1.72, 4.6), (1.5, 6.2), (1.08, 6.95), (0.62, 7.1)], "cult", sy=0.9, n=32, a0=48, a1=312, thick=0.1, wave=drape)
    body.lathe([(2.07, 0.4), (2.1, 0.62)], "gold", sy=0.9, n=32, a0=48, a1=312, thick=0.12)
    for s in S:  # ขอบหน้าของเสื้อคลุมตัวนอก ขลิบทอง
        body.curve([(s * 0.62, -0.75, 6.95), (s * 1.25, -1.0, 5.4), (s * 1.62, -0.95, 3.2), (s * 1.85, -0.85, 0.45)], 0.13, 0.11, "gold", 10, 6)
        # ชายเสื้อคลุมตัวนอกด้านหน้า ห้อยยาวสองข้างของลำตัว
        body.curve([(s * 0.95, -0.85, 6.6), (s * 1.45, -1.05, 4.6), (s * 1.75, -1.0, 2.4), (s * 1.95, -0.9, 0.5)], 0.42, 0.62, "cult", 10, 8, 0.22, (0, -1, 0))
    # ผ้าคล้องคอพิธี (stole) พาดไหล่แล้วห้อยลงด้านหน้าสองแถบถึงเข่า
    for s in S:
        body.curve([(s * 0.75, 0.55, 7.0), (s * 0.7, -0.6, 7.05), (s * 0.62, -1.2, 6.3), (s * 0.6, -1.28, 4.75), (s * 0.62, -1.2, 2.6)], 0.3, 0.34, "cultRed", 12, 8, 0.25, (0, -1, 0))
        body.box((s * 0.62, -1.3, 2.75), (0.62, 0.06, 0.1), "gold", (0, 0, 0), 0.02)
    # สายคาดเอว (sash) สีแดงเข้ม คาดทอง และปมโบว์ด้านหลังพร้อมชายห้อย
    body.lathe([(1.1, 4.25), (1.2, 4.45), (1.2, 5.05), (1.1, 5.25)], "cultRed", sy=0.86, n=24)
    for z in (4.36, 5.14):
        body.lathe([(1.2, -0.04), (1.26, 0), (1.2, 0.04)], "gold", (0, 0, z), sy=0.86, n=24)
    body.box((0, -1.1, 4.75), (0.62, 0.22, 0.5), "gold", (0, 0, 0), 0.05)
    body.ball((0, -1.2, 4.75), (0.16, 0.1, 0.16), "cultRed", seg=8, rings=6)
    for s in S:
        body.ball((s * 0.45, 1.05, 4.85), (0.5, 0.35, 0.38), "cultRed", seg=10, rings=8)
        for k in range(2):
            body.curve([(s * 0.35, 1.1, 4.8), (s * (0.8 + k * 0.35), 1.5, 4.0 - k * 0.3), (s * (1.0 + k * 0.45), 1.6, 2.2 - k * 0.4)], 0.28, 0.12, "cultRed" if k else "cultRedD", 8, 7, 0.3, (0, 1, 0))
    for s in S:
        body.ball((s * 0.5, -0.5, 0.35), (0.36, 0.7, 0.3), "cult", seg=12, rings=8)
    head = Joint("Head", (0, 0, 7.0), "Body")
    head.tube([(0, 0, 6.8), (0, 0, 7.8)], [0.36, 0.36], "tanD", 10)
    face(head, (0, 0, 8.75), (1.32, 1.25, 1.36), "tan", "rose")
    head.curve([(-0.36, -1.1, 8.22), (0, -1.19, 8.1), (0.36, -1.1, 8.22)], 0.05, 0.05, "ink", n=6)
    head.ball((0, 0.25, 9.1), (1.5, 1.35, 1.32), "snow", seg=20, rings=12)
    for s in S:  # ผมขาว ปอยข้างหน้ายาว
        head.curve([(s * 0.12, -1.0, 10.05), (s * 0.8, -1.3, 9.6), (s * 1.22, -1.0, 8.9)], 0.42, 0.08, "snow", 8, 8, 0.5, (0, -1, 0), 0.05)
        head.curve([(s * 1.15, -0.8, 9.7), (s * 1.45, -0.75, 8.4), (s * 1.3, -0.85, 6.9)], 0.27, 0.04, "snow", 8, 7, 0.5, (0, -1, 0))
    # หมวกนักบวชทรงสูง (eboshi) สีดำ เอียงไปด้านหลังเล็กน้อย คาดแถบทองและมีจุกทองบนยอด
    hr = (-0.22, 0, 0)
    hat_at = (0, 0.35, 9.95)
    head.lathe([(1.62, -0.1), (1.7, 0.05), (1.55, 0.28), (1.2, 0.3)], "black", hat_at, sy=0.95, n=24, rot=hr)
    head.lathe([(1.22, 0.25), (1.05, 1.2), (0.8, 2.3), (0.55, 3.1), (0.42, 3.35), (0.62, 3.55), (0.3, 3.75)], "black", hat_at, sy=0.9, n=20, rot=hr)
    head.lathe([(1.2, 0.32), (1.14, 0.62)], "gold", hat_at, sy=0.92, n=20, rot=hr)
    hm = Matrix.Translation(hat_at) @ Euler(hr).to_matrix().to_4x4()
    head.ball(hm @ Vector((0, 0, 3.85)), 0.2, "gold", seg=8, rings=6)
    # ตาสีรุ้ง: ม่านตาวงแหวนหลายสีซ้อนกัน (แดง ส้ม เหลือง เขียว ฟ้า ม่วง) มีรูม่านตากลาง
    eyes = Joint("Eyes", (0, 0, 7.0), "Body")
    for s in S:
        c = Vector((s * 0.5, -1.17, 8.72))
        tilt = (0, 0, s * 0.35)
        eyes.ball(c, (0.33, 0.07, 0.4), "black", tilt, 16, 8)  # ขอบตา
        for k, col in enumerate(("rb1", "rb2", "rb3", "rb4", "rb5", "rb6")):
            f = 1 - k * 0.14
            eyes.ball(c + Vector((0, -0.035 - k * 0.012, 0)), (0.29 * f, 0.05, 0.355 * f), col, tilt, 16, 8)
        eyes.ball(c + Vector((0, -0.12, 0)), (0.06, 0.03, 0.08), "black", tilt, 8, 6)
        eyes.ball(c + Vector((-s * 0.08, -0.14, 0.12)), 0.045, "snow", seg=6, rings=4)  # แสงสะท้อน
    out = [body, head, eyes]
    for side, s in (("R", -1), ("L", 1)):
        a = Joint("Arm" + side, (s * 1.2, 0, 6.3), "Body")
        a.tube([(s * 1.1, 0, 6.4), (s * 2.0, -0.3, 6.0), (s * 2.95, -0.95, 6.3)], [0.42, 0.58, 0.85], "cult", 12)
        a.tube([(s * 2.85, -0.88, 6.27), (s * 3.05, -1.02, 6.36)], [0.95, 0.95], "cultRed", 12)
        a.curve([(s * 2.8, -0.85, 5.6), (s * 2.95, -0.7, 4.4), (s * 2.6, -0.5, 3.4)], 0.6, 0.12, "cultD", 7, 8, 0.4, (0, 1, 0))
        a.ball((s * 3.35, -1.35, 6.5), (0.32, 0.34, 0.34), "tan", seg=10, rings=8)
        # พัดทองคู่ ก้านพัดสีทองเข้ม
        a.fan(3.1, "gold", "goldD", (s * 3.45, -1.55, 6.6), (0.12, s * 0.62, s * 0.2), "goldD")
        out.append(a)
    for j in out:  # drawn out tall and slender; head, hands and fans keep their shape
        if j.name == "Body":
            j.v = [Vector((v.x * 0.84, v.y * 0.86, v.z * 1.32 if v.z > 0.7 else v.z)) for v in j.v]
        else:
            j.v = [v + Vector((0, 0, 2.15)) for v in j.v]
            j.pivot = j.pivot + Vector((0, 0, 2.15))
    return out


def band(j, pts, radii, half, col, n=16, flat=1.0, up=(0, 0, 1)):
    """ลายสัก: แถบบางรัดรอบแขนขาตามแนวท่อ วางตามจุดกลาง pts สองจุด"""
    a, b = Vector(pts[0]), Vector(pts[1])
    d = (b - a).normalized()
    j.tube([a - d * half, b + d * half], list(radii), col, n, flat, up)


def dondoro():
    """The thunder drummer: pink-red hair, dark tattoo stripes over the whole body, a normal man's height
    (about as tall as Utsuro), still muscular with broad shoulders and a narrow waist; his fists are drums."""
    body = Joint("Body", (0, 0, 4.6))
    for s in S:  # ขายาวแบบคนปกติ
        body.tube([(s * 1.0, 0, 6.0), (s * 1.1, -0.1, 3.2), (s * 1.1, 0, 0.9)], [0.8, 0.66, 0.52], "blue", 14)
        body.ball((s * 1.1, -0.4, 0.42), (0.62, 1.0, 0.42), "blueD", seg=14, rings=8)
        body.lathe([(0.6, -0.16), (0.7, 0), (0.6, 0.16)], "rope", (s * 1.1, 0, 1.35), n=14)
        def leg_at(z):  # จุดกลางและรัศมีของขาที่ความสูง z
            if z > 3.2:
                q = (6.0 - z) / 2.8
                return s * (1.0 + 0.1 * q), -0.1 * q, 0.8 - 0.14 * q
            q = (3.2 - z) / 2.3
            return s * 1.1, 0, 0.66 - 0.14 * q
        for z, half in ((5.35, 0.15), (4.6, 0.19), (2.85, 0.17), (2.3, 0.17), (1.78, 0.15)):  # แถบลายสักหนารอบต้นขาและน่อง
            x, y, rr = leg_at(z)
            body.lathe([(rr + 0.1, -half), (rr + 0.1, half)], "tattoo", (x, y, z), n=18)
    prof = [(1.55, 5.3), (1.35, 5.9), (1.18, 6.6), (1.75, 7.6), (2.3, 8.5), (1.9, 9.2), (0.8, 9.5)]
    body.lathe(prof, "blue", sx=1.08, sy=0.78, n=28)
    for s in S:
        body.ball((s * 0.95, -1.3, 8.25), (1.1, 0.7, 0.6), "blue", (0.1, s * 0.12, s * -0.1), 18, 10)  # อก
        body.ball((s * 1.75, 0.1, 9.1), (1.15, 0.8, 0.6), "blue", (0, s * 0.45, 0), 14, 10)  # ไหล่
        for k in range(3):  # กล้ามท้อง
            body.ball((s * 0.42, -1.0, 7.15 - k * 0.5), (0.44, 0.26, 0.26), "blue", seg=12, rings=8)
        body.ball((s * 1.05, -0.55, 6.7), (0.36, 0.48, 0.7), "blueD", (0, s * 0.35, 0), 12, 8)
        body.tube([(s * 1.6, -0.6, 9.3), (s * 1.3, -1.75, 8.55), (s * 0.55, -2.0, 7.8), (-s * 0.5, -1.55, 6.6), (-s * 1.25, -0.95, 5.7)], [0.18] * 5, "rope", 8)
    body.lathe([(0.5, -0.16), (0.58, 0), (0.5, 0.16)], "gold", (0, -1.85, 7.25), n=18, rot=(pi / 2, 0, 0))
    body.ball((0, -1.87, 7.25), (0.4, 0.16, 0.4), "drum", seg=14, rings=8)
    # ลายสักลำตัว: แถบบางรอบเอวและอก ตามรัศมีของลำตัว
    def torso_r(z):
        for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
            if z0 <= z <= z1:
                return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
        return prof[-1][0]
    def surf(x, z, front=True):
        """หา y ของผิวนอกลำตัว (รวมกล้าม) ที่ตำแหน่ง x, z ด้านหน้าหรือด้านหลัง"""
        ys = [v.y for v in body.v if abs(v.x - x) < 0.14 and abs(v.z - z) < 0.1]
        if not ys:
            rr = torso_r(z)
            return (-0.78 if front else 0.78) * rr
        return min(ys) if front else max(ys)
    def hband(z, half, r=0.16, front=True):  # แถบลายสักแนวนอนพาดลำตัว ด้านหน้าหรือด้านหลัง
        pts = []
        for k in range(13):
            x = (k - 6) / 6 * half
            pts.append((x, surf(x, z, front) + (-0.07 if front else 0.07), z))
        body.curve(pts, r, r, "tattoo", 20, 8, 0.5, (0, -1 if front else 1, 0))
    def side_r(z):
        return torso_r(z) * 1.08 + 0.08
    hband(6.25, 1.2)            # หน้าท้องช่วงล่าง
    hband(6.95, 1.3, 0.13)      # หน้าท้องช่วงบน
    hband(7.7, 2.0)             # อก ใต้สร้อย
    for z, w in ((6.25, 1.2), (6.95, 1.3), (7.7, 2.0), (8.35, 2.15)):
        hband(z, w, 0.16 if z != 6.95 else 0.13, front=False)  # หลัง
    for s in S:
        for z in (6.25, 6.95, 7.7):  # แถบข้างลำตัวเชื่อมด้านหน้ากับด้านหลัง
            rr = side_r(z)
            body.curve([(s * rr * 0.72, -rr * 0.5, z), (s * rr, 0, z), (s * rr * 0.72, rr * 0.5, z)], 0.15, 0.15, "tattoo", 10, 8, 0.5, (s, 0, 0))
        # เส้นแนวตั้งสองข้างหน้าท้อง
        pts = [(s * 0.98, surf(s * 0.98, z) - 0.06, z) for z in (6.05, 6.35, 6.65, 6.95)]
        body.curve(pts, 0.11, 0.11, "tattoo", 10, 8, 0.5, (0, -1, 0))
        # เส้นแนวตั้งกลางหลัง
        pts = [(s * 0.55, surf(s * 0.55, z, False) + 0.06, z) for z in (6.0, 6.8, 7.6, 8.5)]
        body.curve(pts, 0.11, 0.11, "tattoo", 10, 8, 0.5, (0, 1, 0))
    # เส้นเฉียงบนอกทั้งสองข้าง (เหนือแถบอก)
    for s in S:
        pts = [(s * x, surf(s * x, z) - 0.06, z) for x, z in ((0.45, 8.75), (0.95, 8.5), (1.45, 8.2))]
        body.curve(pts, 0.12, 0.12, "tattoo", 10, 8, 0.5, (0, -1, 0))
    zig = lambda a, z: math.sin(a * 7) * 0.1 * max(0, 2.2 - z)
    body.lathe([(1.95, 4.3), (1.7, 5.0), (1.5, 5.8)], "hide", sx=1.1, sy=0.98, n=36, a0=8, a1=352, thick=0.15, wave=zig)
    body.lathe([(1.45, 5.5), (1.58, 5.8), (1.45, 6.1)], "drum", sx=1.1, sy=0.92, n=26)
    head = Joint("Head", (0, -0.2, 9.2), "Body")
    head.tube([(0, -0.1, 9.0), (0, -0.15, 9.9)], [0.55, 0.5], "blue", 12)
    HC, HR = (0, -0.3, 10.35), (1.25, 1.18, 1.2)
    head.ball(HC, HR, "blue", seg=20, rings=12)
    head.ball((0, -0.7, 9.8), (1.25, 1.0, 0.75), "blue", seg=20, rings=12)
    head.ball((0, -1.55, 10.12), (0.32, 0.32, 0.26), "blueD", seg=12, rings=8)
    head.tube([(-0.72, -1.38, 9.66), (0, -1.66, 9.58), (0.72, -1.38, 9.66)], [0.09, 0.13, 0.09], "mouth", 8)
    for s in S:
        head.curve([(s * 0.58, -1.5, 9.55), (s * 0.7, -1.7, 9.95), (s * 0.66, -1.62, 10.25)], 0.15, 0.02, "ivory", 6, 8)
        head.curve([(s * 0.16, -1.42, 10.9), (s * 0.58, -1.4, 11.0), (s * 1.0, -1.05, 11.22)], 0.16, 0.06, "pinkD", 6, 7)
        head.ball((s * 1.26, -0.15, 10.22), (0.18, 0.34, 0.4), "blueD", seg=10, rings=8)
        head.lathe([(0.24, -0.05), (0.3, 0), (0.24, 0.05)], "gold", (s * 1.34, -0.2, 9.75), n=12, rot=(0, pi / 2, 0))

    def hy(x, z, rr):  # ผิวหน้าด้านหน้าของหัว
        return HC[1] - HR[1] * math.sqrt(max(0.04, 1 - (x / rr[0]) ** 2 - ((z - HC[2]) / rr[2]) ** 2))

    # ลายสักบนหน้า: แถบหนาพาดหน้าผาก เส้นหนากรอบตา และแถบหนาลงมาตามแก้ม
    def face_y(x, z):
        return HC[1] - HR[1] * math.sqrt(max(0.05, 1 - (x / HR[0]) ** 2 - ((z - HC[2]) / HR[2]) ** 2))
    def jaw_y(x, z):
        return -0.7 - 1.0 * math.sqrt(max(0.04, 1 - (x / 1.25) ** 2 - ((z - 9.8) / 0.75) ** 2))
    pts = [(x * 0.2, face_y(x * 0.2, 10.95) - 0.06, 10.95) for x in range(-4, 5)]
    head.curve(pts, 0.1, 0.1, "tattoo", 14, 8, 0.5, (0, -1, 0))  # แถบหน้าผาก
    for s in S:
        # กรอบรอบตา: เส้นโค้งจากหัวคิ้วอ้อมข้างนอกตาลงมาใต้ตา
        ring = [(s * 0.2, 10.8), (s * 0.55, 10.86), (s * 0.92, 10.68), (s * 0.97, 10.42), (s * 0.78, 10.22), (s * 0.45, 10.2)]
        head.curve([(x, face_y(x, z) - 0.06, z) for x, z in ring], 0.085, 0.085, "tattoo", 16, 8, 0.5, (0, -1, 0))
        # แถบหนาสองเส้นลงมาตามแก้ม
        for x0, rr in ((0.86, 0.1), (1.1, 0.085)):
            x = s * x0
            pts = [(x, jaw_y(x, z) - 0.05, z) for z in (10.02, 9.86, 9.7, 9.55)]
            head.curve(pts, rr, rr * 0.8, "tattoo", 8, 8, 0.5, (0, -1, 0))
    head.curve([(0, -1.3, 10.95), (0, -1.8, 12.0), (0, -1.7, 13.35)], 0.38, 0.02, "ivory", 8, 10)  # one horn ยื่นไปข้างหน้าและสูงพ้นผม
    head.lathe([(0.38, -0.09), (0.46, 0), (0.38, 0.09)], "gold", (0, -1.5, 11.15), n=12, rot=(0.5, 0, 0))
    # โคนผมชมพูแดงคลุมกระหม่อมทั้งหัว (เดิมโคนสีเข้มเป็นวงรอบ ทำให้ดูเหมือนผ้าคาดหัวสีแดง)
    head.ball((0, -0.2, 11.0), (1.32, 1.25, 0.82), "pink", seg=20, rings=12)
    for i in range(22):  # ช่อผมชมพูแดงชี้ฟูรอบหัว ทั้งด้านหน้า ข้าง และหลัง
        a = math.radians(i * 360 / 22)
        x, y = math.sin(a), math.cos(a)
        front = max(0, -y)
        h = 12.15 + 0.75 * math.cos(a * 2 + 0.5) * 0.4 + (i % 2) * 0.55 - front * 0.9
        head.curve([(x * 0.75, y * 0.7 - 0.2 + front * 0.25, 10.95), (x * 1.45, y * 1.35 - 0.2 + front * 0.7, 11.45 - front * 0.3), (x * 1.95, y * 1.85 - 0.1 + front * 1.3, h)],
                   0.5, 0.02, "pink" if i % 2 else "pinkD", 7, 7, 0.6, (x, y, 0))
    for i in range(11):  # ช่อผมชั้นในตั้งสูงขึ้นกลางหัว รอบเขา
        a = math.radians(i * 360 / 11 + 16)
        x, y = math.sin(a), math.cos(a)
        h = 12.75 + (i % 3) * 0.3 - max(0, -y) * 0.5
        head.curve([(x * 0.45, y * 0.42 - 0.05 + front * 0.3, 11.35), (x * 0.8, y * 0.75 + front * 0.8, 12.0 - front * 0.2), (x * 1.0 + (0.12 if i % 2 else -0.12), y * 0.95 + 0.1 + front * 1.3, h - front * 0.3)],
                   0.42, 0.02, "pink" if i % 2 else "pinkD", 7, 7, 0.6, (x, y, 0))
    eyes = Joint("Eyes", (0, -0.2, 9.2), "Body", neon="FFE76A")
    for s in S:
        eyes.ball((s * 0.52, -1.42, 10.5), (0.27, 0.13, 0.14), "spark", (0, s * -0.3, s * 0.35), 12, 8)
    out = [body, head, eyes]
    for side, s in (("R", -1), ("L", 1)):
        a = Joint("Arm" + side, (s * 2.3, 0, 8.5), "Body")
        a.ball((s * 2.45, 0, 8.45), (0.9, 0.9, 0.85), "blue", seg=16, rings=10)
        arm = [(s * 2.6, 0, 8.5), (s * 2.95, -0.1, 7.5), (s * 3.2, -0.4, 6.6), (s * 3.35, -0.9, 5.9), (s * 3.42, -1.45, 5.3)]
        a.tube(arm, [0.68, 0.84, 0.56, 0.72, 0.55], "blue", 14)
        P = [Vector(p) for p in arm]
        R = [0.68, 0.84, 0.56, 0.72, 0.55]
        def arm_band(seg, t, half):  # แถบลายสักหนารัดรอบแขน ที่ตำแหน่ง t บนช่วง seg
            p0, p1 = P[seg], P[seg + 1]
            c = p0 + (p1 - p0) * t
            rr = R[seg] + (R[seg + 1] - R[seg]) * t
            rot = (p1 - p0).normalized().to_track_quat("Z", "Y").to_euler()
            a.lathe([(rr + 0.09, -half), (rr + 0.09, half)], "tattoo", tuple(c), n=18, rot=tuple(rot))
        arm_band(0, 0.75, 0.16)  # ต้นแขน
        arm_band(1, 0.35, 0.18)  # ต้นแขน
        arm_band(2, 0.8, 0.13)   # ข้อศอก
        arm_band(3, 0.3, 0.18)   # ปลายแขน
        arm_band(3, 0.85, 0.16)  # ปลายแขน
        q = (s * 3.5, -2.35, 4.85)
        rot = (pi / 2 + 0.25, 0, 0)
        k = 0.62  # กลองหมัดเล็กลงให้พอดีมือของคนตัวปกติ
        a.lathe([(1.25 * k, -1.35 * k), (1.6 * k, -0.6 * k), (1.68 * k, 0), (1.6 * k, 0.6 * k), (1.25 * k, 1.35 * k)], "drum", q, n=22, rot=rot)
        for z in (-1.3 * k, 1.3 * k):
            a.lathe([(1.36 * k, z - 0.1), (1.46 * k, z), (1.36 * k, z + 0.1)], "gold", q, n=22, rot=rot)
        a.lathe([(1.22 * k, 1.38 * k), (1.15 * k, 1.5 * k), (0.3 * k, 1.56 * k)], "hide", q, n=20, rot=rot)
        m = Matrix.Translation(q) @ Euler(rot).to_matrix().to_4x4()
        for kk in range(10):
            tt = 2 * pi * kk / 10
            a.ball(m @ Vector((math.cos(tt) * 1.6 * k, math.sin(tt) * 1.6 * k, 0.75 * k)), 0.1, "goldD", seg=6, rings=5)
        a.moon(0.55 * k, 0.13, "ink", m @ Vector((0, 0, 1.6 * k)), (rot[0] - pi / 2, 0, 0))
        out.append(a)
    return out


FIGURES = {"Shirogane": (shirogane, 21), "Utsuro": (utsuro, 14), "Yukihana": (yukihana, 15), "Dondoro": (dondoro, 14)}
RA = ["ArmR", "Drawn"]
# picture name, figure, joints left out, pose
LOOKS = [
    ("Shirogane", "Shirogane", ["BeastR", "BeastL"], []),
    ("Shirogane_arms", "Shirogane", ["UpperR", "ForeR", "UpperL", "ForeL", "Hat"], []),
    ("Utsuro", "Utsuro", ["Drawn"], []),
    ("Utsuro_drawn", "Utsuro", ["Hilt"], [((-1.6, 0, 7.3), (-0.5, 0, -0.95), RA)]),
    ("Yukihana", "Yukihana", [], []),
    ("Dondoro", "Dondoro", [], []),
]

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    want = a[2:] or list(FIGURES)
    made = build({f: FIGURES[f][0]() for f in want}, a[0])
    for name, f, hide, pose in LOOKS:
        if f in want:
            picture(made, f, os.path.join(a[1], name + ".png"), FIGURES[f][1], hide, pose)
