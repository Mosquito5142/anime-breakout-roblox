"""Stage 3: Verdan, the sorcerer of the ruined castle, and his three masked witches. Original characters.
blender --background --python src/Blender/build_stage3.py -- <out folder> <picture folder> [figure ...]"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sculpt import *

for n, h in dict(
    robe="14583A", robeD="0B3A27", robeL="1F7A4C", inner="0E2219", moss="5E8C3A", leaf="3FA35A", leafD="256B3E", leafL="7CCB62",
    porcelain="F1EDE2", porcelainD="CFC8B8", hollow="0A1410", glow="7CFFB0", bone="D9C7A0", boneD="9C8660", gold="D9B04A", goldD="94702A",
    glove="1A2A22", book="5A3420", bookD="3A2014", page="F2E6C4", black="17141C", bark="6B4A2E", barkD="432C1A", barkL="93693F",
    red="B3202E", redD="741320", redL="D94A4A", catInk="7E1420", white="F7F3EE", glowR="FF8A6E", blush="E9A0A0",
    purple="5B2C8C", purpleD="381A5C", purpleL="8A55C4", wing="B79BE8", wingD="3E2368", wingE="F0C96A", glowP="E9A6FF",
    green="1E4A2C", greenD="112E1B", greenL="34703F", feather="4C6B3A", featherL="86A35A", glowG="D8FF7A", silver="C8D0D8", glass="9FE8E0", skin="D9C4B4",
).items():
    color(n, h)

pi = math.pi
S = (-1, 1)


def leaf(j, a, b, w, col, out, flat=0.16, bend=0.0, vein=None):
    """A pointed leaf from a to b; `out` is the way its face looks."""
    a, b, out = Vector(a), Vector(b), Vector(out).normalized()
    mid = (a + b) / 2 + out * bend
    j.curve([a, mid, b], 0.1, 0.01, col, 8, 8, flat, out, w)
    if vein:
        o = out * (w * flat + 0.03)
        j.curve([a + o * 0.6, mid + o, b + o * 0.2], 0.05, 0.01, vein, 6, 5)


def hood(j, z, k, col, dark, trim, tip=(0, 1.6, 1.2), gap=46):
    """A deep hood round a head whose middle is at height z; k scales it, tip is where its point hangs."""
    prof = [(1.75, -2.5), (2.2, -1.6), (2.42, -0.3), (2.36, 0.9), (1.95, 1.9), (1.2, 2.6), (0.05, 2.95)]
    prof = [(r * k, q * k) for r, q in prof]
    at = (0, 0.25 * k, z)
    j.lathe(prof, col, at, n=26, a0=gap, a1=360 - gap, thick=0.24 * k, sy=1.08)
    j.lathe([(r * 0.86, q * 0.94) for r, q in prof], dark, (0, 0.4 * k, z), n=22, a0=gap - 6, a1=366 - gap, thick=0.1)
    for s in S:  # rolled rim of the opening
        a = math.radians(gap)
        pts = [(s * math.sin(a) * r, 0.25 * k - math.cos(a) * r * 1.08, z + q) for r, q in prof]
        j.curve(pts, 0.2 * k, 0.2 * k, trim, 14, 8)
    t = Vector(tip) * k
    j.curve([(0, 0.4 * k, z + 1.7 * k), (0, 0.9 * k + t.y * 0.3, z + 2.7 * k + t.z * 0.4), (t.x, 0.5 * k + t.y, z + 2.4 * k + t.z)], 1.35 * k, 0.05, col, 10, 14)


def folds(count, deep, top):
    return lambda a, z: math.sin(a * count) * deep * max(0, top - z) / top


def cuff(j, a, b, r, trim, dark):
    """The mouth of a sleeve that runs from a to b: a trimmed rim round a dark opening."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    j.tube([b - d * 0.2, b + d * 0.16], [r * 1.02, r * 1.1], trim, 18)
    j.tube([b + d * 0.05, b + d * 0.2], [r * 0.9, r * 0.92], dark, 18)


def fingers(j, at, s, col, tip, r=0.2, spread=0.24, reach=1.7, up=0.35):
    x, y, z = at
    for k in range(4):
        a = (k - 1.5) * spread
        j.curve([(x + a * 1.6, y - 0.3, z), (x + a * 2.6, y - reach * 0.55, z + up * 0.3), (x + a * 3.1, y - reach, z + up - abs(a) * 0.5)], r, r * 0.45, col, 6, 7)
        j.curve([(x + a * 3.0, y - reach * 0.94, z + up - abs(a) * 0.45), (x + a * 3.3, y - reach * 1.25, z + up * 0.7 - abs(a) * 0.5)], r * 0.55, 0.01, tip, 4, 6)
    j.curve([(x - s * 0.45, y + 0.1, z), (x - s * 0.95, y - 0.4, z + 0.3), (x - s * 1.05, y - 0.9, z + 0.7)], r * 1.1, r * 0.4, col, 6, 7)


def verdan():
    body = Joint("Body", (0, 0, 8))
    fold = folds(13, 0.26, 8)
    body.lathe([(3.5, 0.35), (3.1, 2.2), (2.55, 4.8), (2.05, 7), (1.85, 8.3)], "inner", sy=0.9, n=40, wave=folds(10, 0.2, 8))
    body.lathe([(4.75, 0.2), (4.2, 1.6), (3.45, 4.0), (2.75, 6.2), (2.15, 8.0), (2.1, 8.5)], "robe", sy=0.95, n=52, a0=24, a1=336, thick=0.26, wave=fold)
    body.lathe([(4.86, 0.16), (4.76, 0.62)], "gold", sy=0.95, n=52, a0=24, a1=336, thick=0.4, wave=lambda a, z: fold(a, 0.4))
    for s in S:  # gold borders down the opening, with leaves climbing them
        a = math.radians(24)
        edge = [(s * math.sin(a) * r, -math.cos(a) * r * 0.95 - 0.08, z) for r, z in ((4.75, 0.3), (4.2, 1.6), (3.45, 4.0), (2.75, 6.2), (2.15, 8.1))]
        body.curve(edge, 0.2, 0.16, "gold", 12, 8)
        for i in range(5):
            p = Vector(edge[0]).lerp(Vector(edge[-1]), 0.1 + i * 0.18)
            leaf(body, p, p + Vector((s * 1.15, -0.05, 0.75)), 0.3, "leafL" if i % 2 else "leaf", (s * 0.35, -1, 0.1))
    body.plate([(-0.62, 8.0), (0.62, 8.0), (0.78, 3.4), (0, 2.2), (-0.78, 3.4)], 0.3, "robeL", (0, -2.35, 0), (-0.13, 0, 0))
    body.plate([(0, 6.2), (0.36, 5.4), (0, 4.6), (-0.36, 5.4)], 0.24, "gold", (0, -2.52, 0), (-0.13, 0, 0), 0.06)

    torso = Joint("Torso", (0, 0, 8))
    torso.lathe([(1.95, 7.7), (1.85, 8.5), (2.15, 10), (2.6, 11.6), (2.35, 12.6), (1.1, 13.4)], "robe", sx=1.1, sy=0.8, n=30)
    torso.plate([(-0.95, 12.7), (0.95, 12.7), (0.62, 9.3), (0, 8.5), (-0.62, 9.3)], 0.5, "inner", (0, -1.72, 0), (0.06, 0, 0))
    torso.lathe([(2.0, 8.05), (2.16, 8.3), (2.16, 8.75), (2.0, 9.0)], "bark", sx=1.1, sy=0.84, n=30)
    torso.lathe([(0.5, -0.12), (0.72, 0), (0.5, 0.12)], "gold", (0, -1.95, 8.5), n=18, rot=(pi / 2, 0, 0))
    for i in range(4):  # laced front
        z = 9.6 + i * 0.72
        w = 0.42 + i * 0.12
        torso.curve([(-w, -2.02 - i * 0.05, z), (0, -2.12 - i * 0.05, z - 0.22), (w, -2.02 - i * 0.05, z)], 0.07, 0.07, "gold", 6, 6)
    for row, (rad, z, ln, w, n) in enumerate(((2.55, 12.7, 2.7, 0.78, 13), (2.05, 13.05, 2.1, 0.66, 11))):  # mantle of leaves on the shoulders
        for i in range(n):
            a = 2 * pi * (i + 0.5 * row) / n
            d = Vector((math.sin(a) * 1.25, -math.cos(a) * 0.92, 0))
            leaf(torso, d * rad * 0.62 + Vector((0, 0, z)), d * (rad * 0.62 + ln * 0.75) + Vector((0, 0, z - ln * 0.62)), w,
                 ("leafD", "leaf")[(i + row) % 2] if row == 0 else ("leaf", "leafL")[i % 2], d + Vector((0, 0, 0.9)), 0.2, 0.42, "leafL" if row == 0 else "leafD")
    for i in range(9):  # tall collar standing behind the head
        a = math.radians(180 - 76 + i * 19)
        d = Vector((math.sin(a), -math.cos(a) * 0.9, 0))
        ln = 3.5 - abs(i - 4) * 0.42
        leaf(torso, d * 1.7 + Vector((0, 0.15, 12.7)), d * 3.45 + Vector((0, 0.5, 12.9 + ln)), 0.72, "robeL" if i % 2 else "leafD", -d + Vector((0, 0, 0.3)), 0.18, -0.2, "gold")

    cape = Joint("Cape", (0, 1.4, 12.4), "Torso")
    cape.lathe([(6.0, 0.5), (5.2, 3), (4.0, 7), (2.9, 10.4), (2.3, 12.3)], "robeD", sx=1.02, sy=0.92, n=40, a0=98, a1=262, thick=0.24, wave=lambda a, z: math.sin(a * 11) * 0.03 * max(0, 12 - z))
    for i in range(12):  # its hem is a row of leaves
        a = math.radians(100 + i * 14.6)
        d = Vector((math.sin(a) * 1.02, -math.cos(a) * 0.92, 0))
        leaf(cape, d * 5.6 + Vector((0, 0, 1.7)), d * 6.5 + Vector((0, 0, 0.05)), 0.7, "leafD" if i % 2 else "leaf", d, 0.18, 0.1)

    head = Joint("Head", (0, 0.1, 13), "Torso")
    head.tube([(0, 0.2, 12.6), (0, 0.1, 14.2)], [0.85, 0.85], "hollow", 12)
    head.ball((0, 0.15, 15.55), (1.75, 1.75, 2.05), "hollow", seg=18, rings=12)
    hood(head, 15.5, 1.0, "robe", "inner", "gold", (0, 1.9, 0.6), 50)
    # porcelain mask: long, calm, chipped at one temple
    head.ball((0, -0.75, 15.5), (1.42, 1.08, 1.88), "porcelain", seg=26, rings=18)
    head.ball((0, -0.2, 17.0), (1.62, 1.62, 0.85), "hollow", seg=20, rings=10)  # cap under the crown
    head.ball((0, -1.72, 15.25), (0.2, 0.34, 0.55), "porcelain", seg=10, rings=8)
    head.ball((0, -1.25, 14.05), (0.55, 0.5, 0.42), "porcelain", seg=12, rings=8)
    for s in S:
        head.ball((s * 0.56, -1.62, 15.78), (0.42, 0.22, 0.27), "hollow", (0, s * 0.18, s * 0.3), 14, 8)
        head.curve([(s * 0.18, -1.86, 16.1), (s * 0.62, -1.72, 16.32), (s * 1.12, -1.3, 16.2)], 0.09, 0.02, "gold", 7, 6)
        head.curve([(s * 0.95, -1.42, 15.2), (s * 0.85, -1.5, 14.7), (s * 0.55, -1.52, 14.3)], 0.07, 0.02, "gold", 7, 6)
    head.curve([(-0.42, -1.66, 14.62), (0, -1.76, 14.56), (0.42, -1.66, 14.62)], 0.06, 0.06, "hollow", 6, 6)
    head.plate([(0, 0.42), (0.24, 0), (0, -0.42), (-0.24, 0)], 0.18, "gold", (0, -1.68, 16.72), (-0.42, 0, 0), 0.05)

    eyes = Joint("Eyes", (0, 0.1, 13), "Torso", neon="7CFFB0")
    for s in S:
        eyes.ball((s * 0.56, -1.79, 15.78), (0.24, 0.1, 0.13), "glow", (0, s * 0.18, s * 0.3), 12, 8)

    def on(x, z):  # a point on the front of the mask
        return Vector((x, -0.75 - 1.08 * math.sqrt(max(0.02, 1 - (x / 1.42) ** 2 - ((z - 15.5) / 1.88) ** 2)) - 0.015, z))
    for line, r in (([(1.1, 16.45), (0.82, 16.15), (0.9, 15.95), (0.98, 15.5), (0.78, 15.1), (0.86, 14.75)], 0.055), ([(0.98, 15.5), (1.16, 15.3)], 0.04), ([(0.82, 16.15), (0.45, 16.5), (0.38, 16.9)], 0.045),
                    ([(-0.72, 15.35), (-0.55, 14.95), (-0.7, 14.6)], 0.045), ([(-0.55, 14.95), (-0.28, 14.85)], 0.035)):
        for p, q in zip(line, line[1:]):  # cracks with light behind them
            eyes.tube([on(*p), on((p[0] + q[0]) / 2, (p[1] + q[1]) / 2), on(*q)], [r, r, r * 0.8], "glow", 5)

    crown = Joint("Crown", (0, 0.3, 17), "Head")
    for s in S:
        beam = [(s * 1.0, -0.6, 17.1), (s * 2.1, -0.2, 18.1), (s * 3.3, 0.5, 19.4), (s * 3.5, 0.7, 21.2), (s * 2.7, 0.4, 22.6)]
        crown.curve(beam, 0.36, 0.05, "bone", 16, 9)
        crown.ball(beam[0], (0.5, 0.5, 0.36), "boneD", seg=10, rings=6)
        for a, b, c in (((s * 1.75, -0.35, 17.85), (s * 1.75, -1.2, 18.7), (s * 1.45, -1.6, 19.6)), ((s * 2.75, 0.2, 18.8), (s * 3.9, -0.3, 19.0), (s * 4.7, -0.6, 19.9)),
                        ((s * 3.45, 0.6, 20.0), (s * 4.4, 0.7, 20.8), (s * 4.7, 0.6, 21.9)), ((s * 3.4, 0.68, 21.3), (s * 2.7, 0.0, 21.4), (s * 2.1, -0.2, 21.9))):
            crown.curve([a, b, c], 0.24, 0.03, "bone", 8, 8)
        for p, q, c in (((s * 2.3, -0.1, 18.3), (s * 2.6, -0.9, 17.5), "leaf"), ((s * 3.3, 0.45, 19.5), (s * 3.9, -0.1, 18.6), "leafL"), ((s * 3.5, 0.65, 20.8), (s * 3.0, 0.0, 20.2), "leaf")):
            leaf(crown, p, q, 0.24, c, (0, -1, 0.4))
        crown.curve([(s * 1.1, -0.7, 17.35), (s * 1.9, -0.7, 17.9), (s * 2.3, 0.3, 18.6), (s * 3.2, 0.1, 19.1), (s * 3.5, 1.0, 19.9)], 0.09, 0.03, "moss", 14, 6)
    crown.lathe([(1.72, -0.22), (1.86, 0), (1.72, 0.26)], "gold", (0, 0.0, 17.15), sy=1.0, n=24, rot=(0.28, 0, 0))

    out = [body, torso, cape, head, eyes, crown]
    for side, s in (("R", -1), ("L", 1)):
        up = Joint("Upper" + side, (s * 2.75, 0, 11.7), "Torso")
        up.tube([(s * 2.7, 0, 11.7), (s * 3.7, -0.1, 10.3), (s * 4.4, -0.4, 8.9)], [1.0, 0.95, 0.9], "robe", 14)
        lo = Joint("Fore" + side, (s * 4.35, -0.4, 9.0), "Upper" + side)
        arm = [(s * 4.3, -0.35, 9.15), (s * 4.8, -1.5, 8.9), (s * 5.15, -2.9, 9.1)]
        lo.tube(arm, [0.9, 1.1, 1.5], "robe", 18)
        cuff(lo, (s * 4.72, -1.3, 9.05), arm[2], 1.5, "gold", "inner")
        lo.curve([(s * 5.05, -2.4, 7.9), (s * 5.2, -2.2, 6.4), (s * 5.0, -1.7, 4.7)], 1.0, 0.1, "robe", 9, 12, 0.32, (s, 0, 0.1), 0.15)  # hanging sleeve
        leaf(lo, (s * 5.35, -2.3, 7.4), (s * 5.15, -1.75, 4.4), 0.42, "leaf", (s, -0.2, 0.1), 0.2, 0.3, "gold")
        lo.tube([(s * 5.15, -2.8, 9.1), (s * 5.25, -3.9, 9.2)], [0.62, 0.5], "glove", 12)
        lo.tube([(s * 5.2, -3.35, 9.15), (s * 5.24, -3.75, 9.19)], [0.68, 0.62], "gold", 12)
        lo.ball((s * 5.28, -4.35, 9.25), (0.6, 0.68, 0.42), "glove", seg=14, rings=10)
        fingers(lo, (s * 5.28, -4.6, 9.3), s, "glove", "gold", 0.21, 0.24, 1.7, 0.45)
        out += [up, lo]

    book = Joint("Book", (6.6, -1.6, 13.2), "Body")  # floats open beside him
    m = lambda x, y, z: Matrix.Translation((6.6, -1.6, 13.2)) @ Euler((0.5, 0, 0.35)).to_matrix().to_4x4() @ Vector((x, y, z))
    r = (0.5, 0, 0.35)
    for s in S:
        lean = Euler(r).to_matrix() @ Euler((0, 0, s * 0.28)).to_matrix()
        rot = tuple(lean.to_euler())
        book.box(m(s * 0.98, 0.32, 0), (2.0, 0.2, 2.7), "book", rot, 0.08)
        book.box(m(s * 0.92, 0.06, 0), (1.76, 0.36, 2.42), "page", rot, 0.06)
        for z in (-1.15, 1.15):
            book.box(m(s * 1.72, 0.28, z), (0.5, 0.32, 0.42), "gold", rot, 0.06)
        for i in range(5):
            book.box(m(s * 0.95, -0.2 + 0.0 * i, 0.78 - i * 0.38), (1.2 - (i % 2) * 0.3, 0.06, 0.09), "bookD", rot, 0.02)
    book.tube([m(0, 0.38, -1.35), m(0, 0.38, 1.35)], [0.22, 0.22], "bookD", 10)
    leaf(book, m(0.05, 0.1, -1.2), m(0.2, -0.1, -2.5), 0.16, "redL", (0, -1, 0))
    out.append(book)
    return out


def witch(col, dark, light, trim, hoodtip, gap=48):
    """What the three share: a hooded robe, a cape, sleeves. Returns body, head and arms."""
    body = Joint("Body", (0, 0, 4.5))
    fold = folds(12, 0.2, 6)
    body.lathe([(2.35, 0.25), (2.05, 1.6), (1.6, 3.6), (1.2, 5.2), (1.35, 6.4), (1.45, 7.3), (0.75, 8.1)], dark, sy=0.86, n=36, wave=folds(9, 0.15, 5))
    body.lathe([(3.05, 0.15), (2.7, 1.2), (2.2, 3.2), (1.75, 5.2), (1.7, 7.0), (1.35, 7.9), (0.7, 8.25)], col, sy=0.95, n=46, a0=30, a1=330, thick=0.2, wave=fold)
    body.lathe([(3.13, 0.12), (3.05, 0.5)], trim, sy=0.95, n=46, a0=30, a1=330, thick=0.3, wave=lambda a, z: fold(a, 0.3))
    a = math.radians(30)
    for s in S:
        body.curve([(s * math.sin(a) * r, -math.cos(a) * r * 0.95 - 0.05, z) for r, z in ((3.05, 0.2), (2.7, 1.2), (2.2, 3.2), (1.75, 5.2), (1.7, 7.0))], 0.13, 0.11, trim, 12, 7)
    body.lathe([(1.26, 4.95), (1.36, 5.15), (1.3, 5.4)], trim, sy=0.9, n=26)
    head = Joint("Head", (0, 0, 7.9), "Body")
    head.tube([(0, 0.1, 7.6), (0, 0, 8.7)], [0.42, 0.42], "black", 10)
    head.ball((0, 0.05, 9.4), (1.25, 1.2, 1.4), "black", seg=16, rings=10)
    hood(head, 9.35, 0.72, col, dark, trim, hoodtip, gap)
    arms = []
    for side, s in (("R", -1), ("L", 1)):
        j = Joint("Arm" + side, (s * 1.35, 0, 7.2), "Body")
        j.tube([(s * 1.25, 0, 7.25), (s * 2.1, -0.3, 6.3), (s * 2.5, -1.2, 5.9), (s * 2.65, -2.1, 6.1)], [0.58, 0.62, 0.8, 1.1], col, 16)
        cuff(j, (s * 2.5, -1.2, 5.9), (s * 2.65, -2.1, 6.1), 1.1, trim, dark)
        j.curve([(s * 2.6, -1.8, 5.2), (s * 2.7, -1.6, 4.2), (s * 2.55, -1.3, 3.1)], 0.7, 0.08, col, 8, 10, 0.3, (s, 0, 0.1), 0.1)
        j.tube([(s * 2.62, -1.9, 6.1), (s * 2.72, -2.8, 6.25)], [0.36, 0.3], "black", 10)
        j.ball((s * 2.75, -3.05, 6.3), (0.38, 0.42, 0.28), "black", seg=12, rings=8)
        arms.append(j)
    return body, head, arms


def carmine():
    """Red: a grinning cat mask, and a hand mirror that swaps left and right."""
    body, head, (r, l) = witch("red", "redD", "redL", "gold", (0, 1.4, 0.2))
    for s in S:  # ears on the hood
        head.plate([(-0.62, -0.5), (0.62, -0.5), (0.1, 1.35)], 0.5, "red", (s * 1.08, 0.0, 11.35), (0.05, s * 0.36, 0), 0.12)
        head.plate([(-0.34, -0.3), (0.34, -0.3), (0.07, 0.8)], 0.2, "blush", (s * 1.08, -0.24, 11.35), (0.05, s * 0.36, 0), 0.05)
    head.ball((0, -0.62, 9.35), (1.12, 0.78, 1.06), "white", seg=24, rings=14)
    head.ball((0, -1.28, 9.0), (0.42, 0.3, 0.3), "white", seg=14, rings=8)
    head.plate([(-0.15, 0.1), (0.15, 0.1), (0, -0.12)], 0.14, "catInk", (0, -1.58, 9.16), (0, 0, 0), 0.03)
    for s in S:
        head.ball((s * 0.46, -1.27, 9.55), (0.34, 0.16, 0.2), "catInk", (0, s * 0.1, s * 0.42), 14, 8)
        head.curve([(0, -1.6, 9.02), (s * 0.3, -1.5, 8.84), (s * 0.66, -1.18, 9.02)], 0.05, 0.03, "catInk", 7, 6)
        for k in range(3):
            head.curve([(s * 0.55, -1.32, 9.12 - k * 0.14), (s * 1.0, -1.25, 9.16 - k * 0.2), (s * 1.45, -1.25, 9.24 - k * 0.3)], 0.035, 0.01, "catInk", 5, 5)
        head.curve([(s * 0.62, -1.16, 9.9), (s * 0.8, -1.03, 10.0), (s * 0.92, -0.86, 10.16)], 0.06, 0.02, "redL", 5, 6)
    head.plate([(0, 0.3), (0.16, 0), (0, -0.3), (-0.16, 0)], 0.12, "gold", (0, -1.2, 10.05), (-0.5, 0, 0), 0.03)
    eyes = Joint("Eyes", (0, 0, 7.9), "Body", neon="FF8A6E")
    for s in S:
        eyes.ball((s * 0.46, -1.39, 9.55), (0.2, 0.08, 0.12), "glowR", (0, s * 0.1, s * 0.42), 10, 6)
    # bell collar
    body.lathe([(0.85, 7.95), (0.98, 8.12), (0.85, 8.3)], "goldD", (0, -0.1, 0), sy=0.95, n=20)
    body.ball((0, -1.1, 7.85), 0.32, "gold", seg=12, rings=8)
    # tail
    body.curve([(0, 1.8, 2.2), (0.9, 3.0, 2.0), (1.6, 3.7, 3.4), (1.2, 3.9, 5.0), (1.9, 4.1, 6.0)], 0.3, 0.2, "redD", 16, 9)
    body.ball((1.92, 4.1, 6.05), (0.3, 0.3, 0.42), "white", seg=10, rings=8)
    # the mirror
    c = (-2.8, -3.35, 8.6)
    r.tube([(-2.76, -3.2, 5.6), (-2.78, -3.3, 7.4)], [0.16, 0.14], "goldD", 8)
    r.lathe([(0.9, -0.14), (1.28, -0.05), (1.28, 0.05), (0.9, 0.14)], "gold", c, n=26, rot=(pi / 2, 0, 0))
    r.lathe([(0.02, 0.17), (0.95, 0.13), (0.95, 0.0)], "glass", c, n=26, rot=(pi / 2, 0, 0))
    r.moon(0.55, 0.1, "white", (-2.8, -3.52, 8.6), (0, 0.8, 0), 150, 0.3)
    for k in range(6):
        a = 2 * pi * k / 6
        r.ball((c[0] + math.sin(a) * 1.3, c[1], c[2] + math.cos(a) * 1.3), 0.17, "redL", seg=8, rings=6)
    fingers(l, (2.75, -3.1, 6.35), 1, "black", "gold", 0.14, 0.17, 1.1, 0.35)
    return [body, head, eyes, r, l]


def mothra_wing(j, s, at, k, col, edge, spot):
    x, y, z = at
    up = [(0, 0), (1.2, 1.9), (3.0, 3.1), (4.3, 2.9), (4.1, 1.4), (3.0, 0.1), (1.4, -0.5)]
    low = [(0, -0.1), (1.5, -0.5), (2.9, -0.9), (3.1, -2.2), (2.2, -3.4), (1.5, -2.6), (0.7, -1.5)]
    for sh, d in ((up, 0.0), (low, 0.12)):
        j.plate([(s * a * k, b * k) for a, b in sh], 0.24, edge, (x, y + d, z), (0, 0, s * 0.35), 0.08)
        cx, cz = sum(p[0] for p in sh) / len(sh), sum(p[1] for p in sh) / len(sh)
        inner = [(s * (cx + (a - cx) * 0.78) * k, (cz + (b - cz) * 0.78) * k) for a, b in sh]
        j.plate(inner, 0.36, col, (x, y + d, z), (0, 0, s * 0.35), 0.06)
        for rr, c, t in ((0.52, edge, 0.44), (0.32, spot, 0.52), (0.14, edge, 0.58)):
            q = [(s * cx * 1.12 * k + math.cos(i * pi / 6) * rr * k, cz * 1.12 * k + math.sin(i * pi / 6) * rr * k) for i in range(12)]
            j.plate(q, t, c, (x, y + d, z), (0, 0, s * 0.35), 0.03)


def mauve():
    """Purple: a moth mask, folded moth wings, and a lantern whose light makes false balls."""
    body, head, (r, l) = witch("purple", "purpleD", "purpleL", "wingE", (0, 1.7, 1.5))
    wings = []
    for side, s in (("R", -1), ("L", 1)):
        w = Joint("Wing" + side, (s * 0.7, 1.5, 6.4), "Body")
        mothra_wing(w, s, (s * 0.7, 1.75, 6.4), 0.95, "wing", "wingD", "wingE")
        wings.append(w)
    # ruff of fur
    for i in range(16):
        a = 2 * pi * i / 16
        d = Vector((math.sin(a), -math.cos(a) * 0.9, 0))
        body.curve([d * 0.7 + Vector((0, 0, 8.1)), d * 1.35 + Vector((0, 0, 8.0)), d * 1.75 + Vector((0, 0, 7.35))], 0.34, 0.04, "white" if i % 2 else "wing", 6, 7, 0.7, d + Vector((0, 0, 0.6)))
    head.ball((0, -0.62, 9.4), (1.08, 0.74, 1.2), "wing", seg=24, rings=14)
    for s in S:  # the mask is a little moth itself
        head.plate([(0, 0.55), (s * 0.55, 1.05), (s * 1.3, 1.25), (s * 1.45, 0.55), (s * 0.95, -0.05), (s * 1.0, -0.7), (s * 0.45, -1.0), (0, -0.4)], 0.3, "white", (0, -1.32, 9.45), (0, 0, s * 0.3), 0.08)
        head.ball((s * 0.56, -1.34, 9.72), (0.4, 0.22, 0.34), "wingD", (0, 0, s * 0.3), 14, 8)
        head.plate([(s * 0.75, -0.25), (s * 0.95, -0.5), (s * 0.62, -0.72), (s * 0.45, -0.45)], 0.36, "purpleL", (0, -1.32, 9.45), (0, 0, s * 0.3), 0.05)
        ant = [(s * 0.32, -1.4, 10.5), (s * 0.7, -1.95, 11.6), (s * 1.4, -2.1, 12.4), (s * 2.1, -1.8, 12.6)]
        head.curve(ant, 0.09, 0.03, "wingE", 12, 6)
        for k in range(7):  # feathered antennae
            t = 0.25 + k * 0.11
            p = Vector(ant[1]).lerp(Vector(ant[3]), t) + Vector((0, 0, math.sin(t * pi) * 0.42))
            for u in (-1, 1):
                head.curve([p, p + Vector((s * 0.12, -0.02, u * 0.28)), p + Vector((s * 0.28, -0.02, u * 0.5 * (1 - k * 0.08)))], 0.05, 0.01, "wingE", 4, 5)
    head.ball((0, -1.5, 9.35), (0.16, 0.18, 0.75), "wingE", seg=10, rings=8)
    eyes = Joint("Eyes", (0, 0, 7.9), "Body", neon="E9A6FF")
    for s in S:
        eyes.ball((s * 0.56, -1.52, 9.72), (0.22, 0.08, 0.18), "glowP", (0, 0, s * 0.3), 10, 6)
    # lantern on a hooked staff
    r.curve([(-2.78, -3.1, 1.2), (-2.76, -3.1, 6), (-2.8, -3.1, 10.2), (-3.1, -3.4, 11.5), (-3.8, -3.9, 11.3), (-3.9, -4.0, 10.5)], 0.15, 0.09, "goldD", 24, 8)
    c = (-3.9, -4.0, 9.0)
    lamp = Joint("Lamp", (-3.9, -4.0, 10.5), "ArmR", neon="E9A6FF")
    lamp.ball((c[0], c[1], c[2] + 0.05), (0.52, 0.52, 0.66), "glowP", seg=14, rings=10)
    r.lathe([(0.1, 1.55), (0.35, 1.3), (0.95, 0.92), (0.9, 0.78)], "goldD", c, n=6, smooth=False)
    r.lathe([(0.8, -0.72), (0.92, -0.86), (0.5, -1.1), (0.08, -1.4)], "goldD", c, n=6, smooth=False)
    for i in range(6):
        a = 2 * pi * i / 6
        r.tube([(c[0] + math.sin(a) * 0.8, c[1] - math.cos(a) * 0.8, c[2] - 0.75), (c[0] + math.sin(a) * 0.84, c[1] - math.cos(a) * 0.84, c[2] + 0.82)], [0.07, 0.07], "goldD", 6)
    fingers(l, (2.75, -3.1, 6.35), 1, "black", "wingE", 0.14, 0.17, 1.1, 0.35)
    return [body, head, eyes, r, l, lamp] + wings


def fern():
    """Deep green: a carved wooden owl mask, a cloak of feathers, and a living staff that sends vines."""
    body, head, (r, l) = witch("green", "greenD", "greenL", "bark", (0, 1.2, 0.0), 52)
    for row, (rad, z, n, ln) in enumerate(((1.75, 5.6, 14, 1.9), (1.5, 6.7, 12, 1.8), (1.0, 7.8, 10, 1.7))):  # feathers in rows
        for i in range(n):
            a = 2 * pi * (i + 0.5 * (row % 2)) / n
            if row < 2 and abs(math.degrees(a) - 180) > 146:
                continue  # open at the front
            d = Vector((math.sin(a), -math.cos(a) * 0.95, 0))
            leaf(body, d * rad + Vector((0, 0, z)), d * (rad + 0.75) + Vector((0, 0, z - ln)), 0.44, ("feather", "featherL", "greenL")[(i + row) % 3], d + Vector((0, 0, 0.4)), 0.2, 0.22, "barkD")
    # the mask: a round owl face carved of wood
    head.lathe([(0.02, 0.5), (0.7, 0.44), (1.2, 0.2), (1.32, -0.1), (1.1, -0.3)], "barkL", (0, -0.95, 9.4), sx=1.0, sy=1.05, n=26, rot=(pi / 2, 0, 0))
    for s in S:
        c = (s * 0.52, -1.42, 9.62)
        head.lathe([(0.3, 0.12), (0.52, 0.16), (0.6, 0.02), (0.55, -0.1)], "barkD", c, n=20, rot=(pi / 2, 0, s * 0.12))
        head.lathe([(0.02, 0.08), (0.34, 0.06), (0.36, -0.1)], "black", c, n=18, rot=(pi / 2, 0, s * 0.12))
        head.curve([(s * 0.1, -1.55, 9.98), (s * 0.75, -1.45, 10.4), (s * 1.5, -0.95, 11.2)], 0.24, 0.03, "bark", 9, 8, 0.6, (0, -1, 0.2))  # brows that turn into ear tufts
        head.curve([(s * 0.95, -0.95, 10.45), (s * 1.3, -0.5, 11.3), (s * 1.25, -0.2, 12.2)], 0.34, 0.03, "feather", 8, 8, 0.5, (0, -1, 0))
        for k in range(3):  # carved grooves
            head.curve([(s * (0.35 + k * 0.24), -1.4 + k * 0.05, 8.92 + k * 0.08), (s * (0.42 + k * 0.26), -1.32 + k * 0.08, 8.62 + k * 0.12)], 0.06, 0.02, "barkD", 4, 6)
    head.curve([(0, -1.5, 9.62), (0, -1.88, 9.3), (0, -1.66, 8.9)], 0.24, 0.03, "gold", 7, 8)
    eyes = Joint("Eyes", (0, 0, 7.9), "Body", neon="D8FF7A")
    for s in S:
        eyes.ball((s * 0.52, -1.55, 9.62), (0.19, 0.08, 0.19), "glowG", seg=12, rings=8)
    # the staff: three roots twisted together, open round a seed
    for k in range(3):
        o = 2 * pi * k / 3
        pts = [(-2.78 + math.cos(o + z * 0.75) * 0.17, -3.1 + math.sin(o + z * 0.75) * 0.17, z) for z in (0.6, 2, 3.4, 4.8, 6.2, 7.6, 9.0)]
        pts += [(-2.78 + math.cos(o + 7) * 0.8, -3.1 + math.sin(o + 7) * 0.8, 10.2), (-2.78 + math.cos(o + 7.4) * 0.72, -3.1 + math.sin(o + 7.4) * 0.72, 11.3), (-2.78 + math.cos(o + 8.6) * 0.3, -3.1 + math.sin(o + 8.6) * 0.3, 12.3)]
        r.curve(pts, 0.17, 0.05, ("bark", "barkL", "barkD")[k], 30, 7)
    for z, a in ((4.0, 0.5), (7.9, 2.4), (9.4, 4.2), (11.3, 0.2)):
        p = Vector((-2.78 + math.cos(a) * 0.3, -3.1 + math.sin(a) * 0.3, z))
        leaf(r, p, p + Vector((math.cos(a) * 1.0, math.sin(a) * 1.0, 0.5)), 0.24, "leafL", (0, -0.6, 1), 0.2)
    seed = Joint("Seed", (-2.78, -3.1, 10.5), "ArmR", neon="D8FF7A")
    seed.ball((-2.78, -3.1, 10.5), (0.42, 0.42, 0.58), "glowG", seg=14, rings=10)
    fingers(l, (2.75, -3.1, 6.35), 1, "black", "barkL", 0.14, 0.17, 1.1, 0.35)
    return [body, head, eyes, r, l, seed]


FIGURES = {"Verdan": (verdan, 23), "Carmine": (carmine, 13), "Mauve": (mauve, 13), "Fern": (fern, 13)}

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    want = a[2:] or list(FIGURES)
    os.makedirs(a[0], exist_ok=True)
    os.makedirs(a[1], exist_ok=True)
    made = build({f: FIGURES[f][0]() for f in want}, a[0])
    for f in want:
        picture(made, f, os.path.join(a[1], f + ".png"), FIGURES[f][1])
