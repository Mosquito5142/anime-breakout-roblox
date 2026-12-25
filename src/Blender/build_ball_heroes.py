"""The 20 heroes of batch 1 as ball characters. The looks are the designer's (build_heroes_batchA-D.py and the
model briefs in docs/superpowers/specs/2026-12-24-new-heroes-batch1.md), sculpted finer for the ball.
  python build_ball_heroes.py [Hero ...]      writes assets/blender/heroes_batch1/ball/<Hero>.glb, .json, .png
Parts: Body (skin + clothes), Hair, EyesOpen, Foot, and when needed Gear (always worn), Stow (worn while the hands are
empty), Sleeve (follows the arm: hand at the origin, shoulder towards +Z), Blade / BladeL (grip at the origin, tip +Z)."""
import json, math, os, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from orbkit import Atlas, Mesh, S, glb, render, rgb, rot, spline, unit

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "blender", "heroes_batch1", "ball")
HEROES = {}
sin, cos = lambda a: math.sin(math.radians(a)), lambda a: math.cos(math.radians(a))


def hero(f):
    HEROES[f.__name__] = f
    return f


def table(*pts):
    """symmetric function of |az| through (az, value) points"""
    x, y = zip(*pts)
    return lambda a: float(np.interp(abs((a + 180) % 360 - 180), x, y))


# -- eyes ---------------------------------------------------------------------------------------------
def step(x, w):
    return np.clip(x / w + 0.5, 0, 1)


def eye_picture(side, w, h, iris, iw, ih, ix, iy, dark, light, pupil, white="FFFFFF", star=True, slit=False, n=1024):
    """one eye, seen from the front. side: -1 on the viewer's left, 1 on the right"""
    x, y = np.meshgrid(np.linspace(-w, w, n), np.linspace(h, -h, n))
    aa = 2.5 * w / n * 2
    c = np.ones((n, n, 3)) * rgb(white)
    c = c * (1 - 0.30 * np.clip((y / h - 0.05) / 0.95, 0, 1) ** 1.2)[..., None] * np.array([0.985, 0.985, 1.0])
    cx, cy = ix * -side, iy
    q = np.hypot((x - cx) / iw, (y - cy) / ih)
    ang = np.arctan2((y - cy) / ih, (x - cx) / iw)
    t = np.clip((y - cy) / ih * 0.5 + 0.5, 0, 1)[..., None]
    base, dk, lt = rgb(iris), rgb(dark), rgb(light)
    ic = np.where(t > 0.5, base + (dk - base) * np.clip(t * 2 - 1, 0, 1) ** 0.9, lt + (base - lt) * (t * 2) ** 0.8)
    ray = (0.5 + 0.5 * np.sin(ang * 26 + 2 * np.sin(ang * 7))) * np.clip(q * 1.6 - 0.55, 0, 1) * np.clip((0.9 - q) * 6, 0, 1)
    ic = ic + (lt - ic) * (ray * 0.30)[..., None]
    glow = np.exp(-(((x - cx) / iw) ** 2 * 2.2 + ((y - cy) / ih + 0.62) ** 2 * 9))
    ic = ic + (255 - ic) * (glow * 0.35)[..., None]
    ring = step(q - 0.84, 0.10)[..., None]
    ic = ic * (1 - ring) + dk * 0.45 * ring
    m = step(1 - q, aa / iw)[..., None]
    c = c * (1 - m) + ic * m
    pw, ph = pupil
    p = np.hypot((x - cx) / (iw * pw), (y - cy - ih * 0.04) / (ih * ph))
    if slit:
        p = np.abs((x - cx) / (iw * pw)) + ((y - cy) / (ih * ph)) ** 2
    m = step(1 - p, aa / (iw * pw))[..., None]
    c = c * (1 - m) + np.array([12, 9, 18]) * m
    lid = np.clip((y / h - 0.45) / 0.55, 0, 1)[..., None]
    c = c * (1 - 0.42 * lid)
    for ox, oy, rx, ry, a in ((-0.36, 0.42, 0.30, 0.24, 1.0), (0.40, -0.44, 0.15, 0.12, 0.92), (-0.12, -0.70, 0.08, 0.06, 0.6)) if star else ():
        d = np.hypot((x - cx - ox * iw) / (rx * iw), (y - cy - oy * ih) / (ry * ih))
        m = (step(1 - d, aa / (rx * iw)) * a)[..., None]
        c = c * (1 - m) + 255 * m
    return Image.fromarray(np.clip(c, 0, 255).astype(np.uint8))


class Hero:
    def __init__(self, name):
        self.name, self.A, self.parts = name, Atlas(), {}
        self.A.col("ink", "17131F", hi="3A3348")
        self.A.col("white", "F4F2EC", hi="FFFFFF", lo="A9A6BC")

    def col(self, **k):
        for n, v in k.items():
            self.A.col(n, *(v if isinstance(v, tuple) else (v,)))

    def part(self, name):
        if name not in self.parts:
            self.parts[name] = Mesh(self.A)
        return self.parts[name]

    # -- face ----------------------------------------------------------------------------------------
    def skin(self, base, hi=None, lo=None, ears=True, nose=True, blush=None, ear_el=3):
        lo = lo or "%02X%02X%02X" % tuple(int(v) for v in np.clip(rgb(base) * np.array([0.80, 0.60, 0.58]), 0, 255))
        self.A.col("skin", base, hi, lo)
        b = self.part("Body")
        b.ball((0, 0, 0), 1.0, "skin", n=56, m=36, lo=0.34, hi=0.66)
        for s in (-1, 1) if ears else ():
            c = S(s * 88, ear_el, 1.0)
            R = rot(0, s * -14, s * -8)
            b.ball(c, (0.11, 0.185, 0.13), "skin", R, 16, 12, 0.35, 0.75)
            b.ball(c + R @ np.array([s * 0.035, 0.0, 0.055]), (0.075, 0.125, 0.085), "skin", R, 12, 8, 0.05, 0.3)
        if nose:
            b.ball(S(0, -8.5, 0.995), (0.042, 0.034, 0.05), "skin", None, 12, 8, 0.2, 0.95)
        if blush:
            self.A.col("blush", blush)
            for s in (-1, 1):
                b.decal([(cos(a) * 0.12, sin(a) * 0.055) for a in range(0, 360, 24)], s * 37, -15, 1.004, "blush", lift=0.01, shade=0.6)
        return b

    def eyes(self, iris, dark, light, w=0.235, h=0.30, az=21.5, el=4, lid=(0.72, 0.30), low=-0.94, iw=0.178, ih=0.235, ix=0.02, iy=-0.01,
             pupil=(0.44, 0.50), lash=0.075, wing=0.035, bag=None, slit=False, lashcol="ink", white="FFFFFF", star=True, power=2.15, lower=0.022):
        """lid = (height of the upper lid, how much lower it sits at the inner corner); units of h"""
        e = self.part("EyesOpen")
        for s in (-1, 1):  # s = 1: viewer's right
            def top(x):  # x from inner (-1) to outer (1)
                return h * (lid[0] + lid[1] * (x + 1) / 2)
            out = []
            for a in np.linspace(0, 360, 56, endpoint=False):
                X, Y = math.copysign(abs(cos(a)) ** (2 / power), cos(a)), math.copysign(abs(sin(a)) ** (2 / power), sin(a))
                y = min(Y * h, top(X)) if Y > 0 else max(Y * h, low * h)
                out.append((X * w * s, y))
            im = eye_picture(s, w, h, iris, iw, ih, ix, iy, dark, light, pupil, white, star, slit)
            o = np.array(out)
            uv = self.A.picture(im)
            hi, lo = o[:, 1].max(), o[:, 1].min()
            f = lambda u, v, uv=uv, hi=hi, lo=lo: uv(u, (h - (hi - np.asarray(v) * (hi - lo))) / (2 * h))
            e.decal(out, s * az, el, 1.012, None, uvf=f, lift=0.03, cell=0.06, dome=0.02)
            # upper lash: follows the lid, thick outside, with a wing
            P = []
            for X in np.linspace(-0.96, 0.97, 11):
                Y = (1 - abs(X) ** power) ** (1 / power)
                P.append((X * w * s * 1.02, min(Y * h, top(X)) + lash * 0.22))
            P[0] = (P[0][0], P[0][1] * 0.45 + P[1][1] * 0.55)
            P[-1] = (P[-1][0], P[-1][1] * 0.7 + P[-2][1] * 0.3)
            P.append((w * s * 1.02 + wing * 0.75 * s, P[-1][1] + wing * 0.35))
            e.stroke(P, [0.006, lash * 0.6, lash * 0.85, lash, lash * 1.1, lash * 0.95, 0.004], 1.046, lashcol, 26, lift=0.05, shade=0.4, az=s * az, el=el)
            if lower:
                P = [(X * w * s, max(-((1 - abs(X) ** power) ** (1 / power)) * h, low * h) - 0.004) for X in np.linspace(-0.55, 0.97, 9)]
                e.stroke(P, [0.004, lower * 0.8, lower, lower * 1.3, lower * 0.8], 1.034, lashcol, 16, lift=0.04, shade=0.35, az=s * az, el=el)
            if bag:
                P = [(X * w * s * 0.92, -h * (1.10 + 0.13 * (1 - X * X))) for X in np.linspace(-0.9, 0.9, 7)]
                self.part("Body").stroke(P, [0.006, 0.04, 0.05, 0.04, 0.006], 1.006, bag, 14, lift=0.02, shade=0.5, az=s * az, el=el)

    def brows(self, col, y=0.40, inner=0.15, tilt=0.10, L=0.40, w=0.065, arch=0.04, az=21.5, el=4, r=1.02):
        """tilt > 0: the inner end sits lower (determined), < 0: worried"""
        for s in (-1, 1):
            x0, x1 = -inner - 0.02, -inner - 0.02 + L
            P = [(s * (x0 + (x1 - x0) * k), y - tilt * (1 - k) + arch * math.sin(k * math.pi) - 0.03 * k) for k in (0, 0.3, 0.65, 1)]
            self.part("Body").stroke(P, [w * 0.75, w, w * 0.8, 0.006], r, col, 14, lift=0.04, shade=0.5, az=s * az, el=el)

    def mane(self, rows, a0=72, drop=30, w=0.17, r=1.15, col="hair", seed=1, jit=7, p=1.2, a1=None, bulge=0.05, dr=0.0, **k):
        """layers of locks around the back of the head. rows: (latitude, how many)"""
        g = np.random.default_rng(seed)
        q = self.part("Hair")
        for i, (e, n) in enumerate(rows):
            lo, hi = a0, 360 - a0
            for j in range(n):
                t = (j + (0.5 if i % 2 else 0.0)) / max(n - (0 if i % 2 else 1), 1)
                a = lo + (hi - lo) * t
                q.lock(a, e, a + g.uniform(-jit, jit), e - drop * g.uniform(0.85, 1.2), r + dr * i + g.uniform(-0.02, 0.03), w * g.uniform(0.88, 1.12), col, r0=1.0, p=p, bulge=bulge, bend=g.uniform(-0.12, 0.12), **k)

    # -- clothes ---------------------------------------------------------------------------------------
    def suit(self, col, front=-41, side=-30, back=-14, r=1.03, vee=0, veew=34, folds=0.010, seed=0, bot=-90, **k):
        f = table((0, front), (60, side - 3), (100, side + 3), (180, back))
        def top(a):
            a = (a + 180) % 360 - 180
            return f(a) - max(0, 1 - abs(a) / veew) * vee
        wave = lambda a, t: folds * (math.sin(math.radians(a * 7 + 40 * seed) + 4 * t) + 0.7 * math.sin(math.radians(a * 13 + 90 * seed) - 6 * t)) * min(1, t * 3)
        self.part("Body").wrap(top, bot, r, col, wave=wave if folds else None, **k)
        return top

    def belt(self, col, el=-62, h=0.13, r=1.05, th=0.05, a0=0, a1=360, shade=0.55, tilt=0):
        a = np.arange(a0, a1 + 0.1, 7.5)
        P = np.stack([S(q, el + tilt * sin(q), r) for q in a])
        self.part("Body").ribbon(P, h, col, up=S(a, el * 0 + -32) if False else P, th=th, shade=(shade, shade))

    def strap(self, pts, w, col, r=1.05, th=0.035, steps=14, mesh="Body", shade=(0.62, 0.5)):
        """strap on the ball through (az, el[, r]) points"""
        P = np.array([S(p[0], p[1], p[2] if len(p) > 2 else r) for p in pts])
        self.part(mesh).ribbon(P, w, col, th=th, steps=steps, shade=shade)

    def button(self, az, el, r=0.045, col="gold", R=1.05, mesh="Body"):
        c = S(az, el, R)
        self.part(mesh).gem(c, r, col, c)

    def cape(self, col, prof, a0, a1, colf=None, thick=0.035, n=72, folds=0.03, nf=9, rows=10, lift=None, mesh="Body", sz=1.0, sx=1.0, seed=0, s=(0.7, 0.4), wave=None):
        w = wave or (lambda a, k: folds * k ** 0.8 * (math.sin(math.radians(a * nf + seed)) + 0.35 * math.sin(math.radians(a * nf * 1.9 + 60 + seed))))
        self.part(mesh).shell(prof, a0, a1, col, thick, n, w, colf=colf, rows=rows, lift=lift, sz=sz, sx=sx, shade=np.linspace(s[0], s[1], rows + 1)[:, None])

    def arms(self, fn):
        """runs fn(mesh, side) with the shoulder at the origin and the arm along -Y"""
        for s in (-1, 1):
            m = self.part("Body")
            m.at((s * 0.84, -0.09, 0.03), rot(0, 0, s * 58))
            fn(m, s)
            m.reset()

    def cuff(self, prof, col, colf=None, n=32, folds=0.0, thick=0.03, trim=None, rows=None, more=None):
        """sleeve that follows the arm. prof: (radius, distance from the hand towards the shoulder), wrist first"""
        m = self.part("Sleeve")
        m.at((0, 0, 0), rot(90, 0, 0))  # +Y becomes +Z
        P = [(r, d) for r, d in prof][::-1]
        m.shell(P, 0, 360, col, thick, n, (lambda a, k: folds * k * math.sin(math.radians(a * 6))) if folds else None, colf=colf, rows=rows)
        if trim:
            r, d = prof[0]
            m.torus((0, d, 0), r - thick * 0.4, thick * 0.9, trim, rot(90, 0, 0), 28, 8)
        if more:
            more(m)
        m.reset()

    def foot(self, body, sole, shaft=None, top=0.20, r=0.205, trim=None, toe=None, wraps=0, strap=None, laces=None, skin=None, flare=1.0):
        f = self.part("Foot")
        flat = lambda x, y, z: (x * (1 + 0.10 * max(z, 0) / 0.3), max(y, -0.135) if y < 0 else y * (1 - 0.42 * max(0, min(1, (z + 0.05) / 0.35))), z)
        f.ball((0, -0.035, 0.075), (0.195, 0.19, 0.31), skin or body, None, 24, 16, 0.3, 0.72, f=flat)
        o = [(sin(a) * (0.215 + 0.02 * cos(a)), cos(a) * 0.335 + 0.075) for a in range(0, 360, 15)]
        f.plate([(x, -z) for x, z in o], 0.06, sole, (0, -0.178, 0), rot(-90, 0, 0) @ np.diag([1, 1, 1]), 0.015, 0.5)
        if toe:
            f.ball((0, -0.045, 0.215), (0.195, 0.145, 0.205), toe, None, 20, 12, 0.35, 0.8, f=lambda x, y, z: (x, max(y, -0.12), max(z, -0.03)))
        if shaft:
            if wraps:
                k = np.linspace(0, 1, wraps * 4 + 1)
                p = [(0.17, -0.06)] + [(r * (0.94 + 0.06 * q) + 0.014 * abs(math.sin(q * wraps * math.pi)), -0.05 + (top + 0.05) * q) for q in k] + [(0.15, top + 0.005)]
                sh = [0.3] + [0.28 + 0.45 * abs(math.sin(q * wraps * math.pi)) for q in k] + [0.3]
                f.lathe(p, shaft, n=24, shade=sh, crease=30)
            else:
                f.lathe([(0.16, -0.08), (r * 0.96, -0.05), (r * 0.94, 0.03), (r * 0.98, top * 0.6), (r * flare, top - 0.015), (r * flare - 0.012, top), (0.15, top)], shaft, n=24, shade=[0.3, 0.35, 0.42, 0.55, 0.66, 0.8, 0.3])
        if trim:
            f.torus((0, top, 0), r * flare - 0.012, 0.026, trim, rot(90, 0, 0), 24, 8)
        if strap:
            for s in (-1, 1):
                f.ribbon([(0, 0.03, 0.27), (s * 0.12, 0.055, 0.16), (s * 0.195, -0.02, 0.03), (s * 0.19, -0.13, -0.06)], 0.05, strap, up=[(0, 1, 0.3), (s * 0.5, 1, 0.2), (s, 0.3, 0), (s, 0, 0)] if False else (s * 0.6, 1, 0.1), th=0.04, steps=10)
        for i in range(laces and 3 or 0):
            z = 0.13 + i * 0.05
            f.ribbon([(-0.08, 0.075 - i * 0.022, z), (0, 0.105 - i * 0.026, z), (0.08, 0.075 - i * 0.022, z)], 0.026, laces, up=(0, 1, 0.4), th=0.02, steps=6)

    # -- blades ----------------------------------------------------------------------------------------
    def katana(self, mesh, blade, edge, grip, wrap, guard, L=2.65, curve=0.16, h=0.075, th=0.024, pommel=None, guardf="round", habaki="gold", glen=0.62, at=None, tip=0.16, bare=False):
        m = self.part(mesh)
        if at:
            m.at(*at)
        if not bare:
            z = np.linspace(0.10, L, 22)
            k = (z - 0.1) / (L - 0.1)
            C = np.stack([z * 0, curve * k ** 2, z], -1)
            t = np.clip((L - z) / tip, 0.03, 1) ** 0.7
            H = h * (1 - 0.18 * k)
            for sec, c, sh in (([(0, -1), (0.75, 0.15), (0.9, 0.62), (0, 1), (-0.9, 0.62), (-0.75, 0.15)], blade, (0.62, 0.5, 0.82, 0.95, 0.82, 0.5)),
                               ([(0, -1.03), (0.62, -0.18), (0, -0.05), (-0.62, -0.18)], edge, (0.95, 0.8, 0.7, 0.8))):
                q = np.array(sec, float)[None] * np.array([th, 1])
                q = np.repeat(q, len(z), 0)
                q[..., 1] = (q[..., 1] + 1) * H[:, None] * t[:, None] - H[:, None] + (1 - t[:, None]) * H[:, None] * 0.4 * 2 * 0.8
                q[..., 0] *= (0.35 + 0.65 * t)[:, None] * (1.05 if c == edge else 1)
                m.sweep(C, np.repeat([[1.0, 0, 0]], len(z), 0), np.repeat([[0, 1.0, 0]], len(z), 0), q, c, np.array(sh)[None], 18)
            m.box((0, 0, 0.115), (0.062, h * 2.2, 0.07), habaki, None, 0.008, 0.6)
        g = {"round": [(cos(a) * 0.17, sin(a) * 0.17) for a in range(0, 360, 15)],
             "square": [(-0.15, -0.17), (0.15, -0.17), (0.15, 0.17), (-0.15, 0.17)],
             "flower": [(cos(a) * (0.165 + 0.02 * cos(a * 4)), sin(a) * (0.165 + 0.02 * cos(a * 4))) for a in range(0, 360, 10)],
             "manji": [(-0.05, 0.05), (-0.05, 0.2), (0.12, 0.2), (0.12, 0.14), (0.05, 0.14), (0.05, 0.05), (0.2, 0.05), (0.2, -0.12), (0.14, -0.12), (0.14, -0.05), (0.05, -0.05), (0.05, -0.2), (-0.12, -0.2), (-0.12, -0.14), (-0.05, -0.14), (-0.05, -0.05), (-0.2, -0.05), (-0.2, 0.12), (-0.14, 0.12), (-0.14, 0.05)]}[guardf]
        m.plate(g, 0.045, guard, (0, 0, 0.06), None, 0.012, 0.55)
        m.tube([(0, 0, 0.04), (0, 0, -glen)], [0.062, 0.056], grip, 12, 6, flat=1.25)
        for i in range(6):  # crossed wrapping
            z0 = 0.0 - (i + 0.5) * glen / 6.3
            for s in (-1, 1):
                m.ribbon([(s * 0.068, -0.04, z0 + 0.045), (s * 0.078, 0.0, z0), (s * 0.068, 0.04, z0 - 0.045)], 0.034, wrap, up=(s, 0, 0), th=0.014, steps=4)
                m.ribbon([(s * 0.068, 0.04, z0 + 0.045), (s * 0.078, 0.0, z0), (s * 0.068, -0.04, z0 - 0.045)], 0.034, wrap, up=(s, 0, 0), th=0.012, steps=4)
        m.ball((0, 0, -glen), (0.068, 0.082, 0.05), pommel or guard, None, 14, 10)
        m.reset()

    def saya(self, mesh, col, tip, at, L=2.0, curve=0.12, r=0.075, trim=None):
        m = self.part(mesh)
        m.at(*at)
        z = np.linspace(0.08, L, 12)
        C = np.stack([z * 0, curve * ((z - 0.08) / L) ** 2, z], -1)
        m.tube(C, [r * 1.02, r, r * 0.9], col, 14, flat=1.35, lo=0.25, hi=0.85)
        m.ball(C[-1], (r * 0.92, r * 1.25, 0.06), tip, None, 14, 10)
        m.tube([(0, 0, 0.07), (0, 0, 0.13)], [r * 1.18, r * 1.18], tip, 14, flat=1.3)
        if trim:
            m.tube([C[3] - (0, 0, 0.05), C[3] + (0, 0, 0.05)], [r * 1.12, r * 1.12], trim, 14, flat=1.3)
        m.reset()

    # -- out -------------------------------------------------------------------------------------------
    def stage(self, extra=True):
        """what the renderer shows: the hero standing like in the game"""
        P = {k: m.done() for k, m in self.parts.items()}
        q = [P[k] for k in ("Body", "Hair", "EyesOpen", "Gear", "Stow") if k in P]
        move = lambda p, t, R=np.eye(3): (p[0] @ R.T + np.asarray(t), p[1] @ R.T, p[2], p[3])
        prop = Mesh(self.A)
        for s in (-1, 1):
            q.append(move(P["Foot"], (s * 0.42, -1.45, 0)))
            prop.tube([(s * 0.42, -0.8, 0), (s * 0.42, -1.35, 0)], [0.17, 0.17], self.leg, 16)
            hand, sh = np.array([s * 1.28, -0.30, 0.25]), np.array([s * 0.90, -0.12, 0.05])
            prop.tube([sh, hand], [0.13, 0.13], self.arm, 14)
            prop.ball(hand + (0, 0, 0.02), (0.25, 0.23, 0.27), self.hand, None, 20, 14, 0.35, 0.75)
            prop.ball(hand + (-s * 0.17, 0.10, 0.10), (0.085, 0.085, 0.12), self.hand, None, 12, 8, 0.35, 0.8)
            if "Sleeve" in P:
                z = unit(sh - hand)
                x = unit(np.cross((0, 1, 0), z))
                q.append(move(P["Sleeve"], hand, np.stack([x, np.cross(z, x), z], 1)))
        mouth = [(-0.16, 0.02), (-0.05, -0.028), (0.06, -0.03), (0.2, 0.045)]
        if not getattr(self, "nomouth", False):
            prop.stroke(mouth, [0.008, 0.034, 0.034, 0.008], 1.012, "ink", 12, az=0, el=-25)
        q.append(prop.done())
        return q

    def save(self):
        os.makedirs(OUT, exist_ok=True)
        parts = {k: m.done() for k, m in self.parts.items()}
        info = glb(os.path.join(OUT, self.name + ".glb"), {f"{self.name}_{k}": v for k, v in parts.items()}, self.A)
        json.dump(info, open(os.path.join(OUT, self.name + ".json"), "w"), indent=1)
        q = self.stage()
        im = [render(q, self.A, 460, y, p, getattr(self, 'span', 3.9), (0, getattr(self, 'mid', 0.02), 0)) for y, p in ((0, 4), (-38, 8), (180, 10))]
        W = Image.new("RGB", (460 * 3, 460))
        for i, x in enumerate(im):
            W.paste(x, (460 * i, 0))
        W.save(os.path.join(OUT, self.name + ".png"))
        return {k: v["tris"] for k, v in info.items()}


# =====================================================================================================
SHORT = table((0, 44), (30, 38), (52, 26), (66, 8), (78, 4), (90, 14), (100, 2), (118, -14), (150, -26), (180, -28))


def slayer(h, col, gold, belt):
    """Blade Corps Corps uniform"""
    b = h.part("Body")
    h.suit(col, front=-41, side=-30, back=-12)
    h.strap([(a, -41.5 + 0.0045 * a * a * 0.6) for a in (-34, -17, 0, 17, 34)], 0.10, col, r=1.055, th=0.04, shade=(0.75, 0.75))  # stand collar
    h.strap([(0, -44), (0, -60), (0, -78)], 0.045, col, r=1.048, th=0.02, shade=(0.3, 0.2))
    for e in (-48.5, -56):
        h.button(3.5, e, 0.036, gold, 1.052)
    h.belt(belt, -65, 0.13, 1.055)
    b.box(S(0, -64.5, 1.09), (0.15, 0.13, 0.04), belt, rot(64.5, 0, 0), 0.015, 0.75)


def haori(h, base, colf, trim=None, a=30, n=60, rows=7, hem=(1.24, -1.06)):
    lift = lambda az, k: (1 - k) * 0.16 * (1 - cos(az)) / 2
    prof = [(0.985, -0.20), (1.07, -0.34), (1.12, -0.60), (1.17, -0.85), hem]
    h.cape(base, prof, a, 360 - a, colf, 0.04, n, 0.022, 8, rows, lift)
    if trim:
        for s in (-1, 1):
            P = [S(s * a, 0) * 0 + np.array([sin(s * a) * r, y + 0.0, cos(a) * r]) for r, y in [(0.99, -0.20)] + prof[1:]]
            h.part("Body").ribbon(P, 0.10, trim, up=[(sin(s * a) * 1, 0.1, cos(a))] * len(P), th=0.05, steps=12, shade=(0.6, 0.45))
        P = [np.array([sin(q) * 1.0, -0.20 + lift(q, 0), cos(q) * 1.0]) for q in np.arange(a, 360 - a + 1, 10)]
        h.part("Body").ribbon(P, 0.09, trim, up=[p * (1, 0, 1) + (0, 0.5, 0) for p in P], th=0.05)


@hero
def CheckeredBlade(h):
    h.col(hair=("5A1E1E", "A03A30", "2A0C12"), suit="1F2A2A", gold="C9A44A", green=("1E6B4F", "2F9470", "0E3B30"), black=("17171A", "33333C", "08080C"),
          wrap="EDEAE2", red=("8E2F2A", "C0453A"), scar=("8A3F3F", "B5605A"), card="F4F1EA", sun="C0392B", steel=("B9C2CC", "FFFFFF"), blade=("222227", "55555F", "0B0B0E"))
    b = h.skin("F1C9A5")
    h.eyes("9E1F22", "3A060C", "E8685A", w=0.245, h=0.305, lid=(0.86, 0.10), iw=0.17, ih=0.235)
    h.brows("hair", y=0.42, tilt=0.05, w=0.06)
    # the burn scar, viewer's right of the forehead
    b.decal([(-0.13, 0.02), (-0.10, 0.13), (-0.02, 0.10), (0.02, 0.20), (0.09, 0.12), (0.16, 0.13), (0.13, 0.03), (0.17, -0.05), (0.07, -0.05), (0.02, -0.11), (-0.04, -0.04)], 24, 39, 1.008, "scar", scale=0.95, lift=0.02, shade=0.45)
    slayer(h, "suit", "gold", "wrap")
    haori(h, "black", lambda i, j: "green" if (i + j // 4) % 2 else "black", "black")
    h.arms(lambda m, s: m.shell([(0.15, 0.06), (0.21, -0.02), (0.25, -0.18), (0.285, -0.30)], 0, 360, "black", 0.03, 32, colf=lambda i, j: "green" if (i + j // 4) % 2 else "black", rows=3))
    h.cuff([(0.30, 0.06), (0.27, 0.20), (0.22, 0.36)], "black", lambda i, j: "green" if (i + j // 4) % 2 else "black", rows=3)
    h.foot("red", "black", "wrap", 0.27, 0.205, wraps=4, strap="red", skin="wrap")
    q = h.part("Hair")
    h.mane([(44, 8), (22, 9), (4, 9)], 82, 30, 0.19, 1.19, seed=3)
    q.scalp(table((0, 50), (28, 46), (50, 30), (64, 8), (78, 2), (90, 14), (100, 0), (118, -14), (150, -24), (180, -26)), 1.07)
    for a, e, a1, e1, r, w in [(-8, 72, -46, 46, 1.30, 0.17), (10, 72, 52, 50, 1.30, 0.17), (-14, 62, -40, 24, 1.13, 0.15), (16, 62, 47, 28, 1.14, 0.14),
                               (-34, 58, -60, 14, 1.14, 0.15), (36, 58, 62, 14, 1.14, 0.15), (-52, 48, -72, -4, 1.12, 0.12), (54, 48, 72, -4, 1.12, 0.12)]:
        q.lock(a, e, a1, e1, r, w, bulge=0.08, bend=0.10 if a < 0 else -0.10)
    for a, e, a1, e1, r, w in [(-4, 80, -6, 74, 1.46, 0.19), (-35, 66, -38, 58, 1.50, 0.19), (35, 66, 36, 60, 1.48, 0.19), (-72, 48, -76, 38, 1.48, 0.19), (72, 48, 78, 40, 1.48, 0.19),
                               (-104, 30, -112, 18, 1.44, 0.18), (104, 30, 112, 18, 1.44, 0.18), (180, 70, 180, 60, 1.50, 0.22), (140, 52, 146, 42, 1.50, 0.21), (-140, 52, -146, 42, 1.50, 0.21),
                               (180, 34, 180, 20, 1.46, 0.22), (150, 14, 156, -2, 1.38, 0.19), (-150, 14, -156, -2, 1.38, 0.19), (120, 6, 126, -14, 1.28, 0.16), (-120, 6, -126, -14, 1.28, 0.16), (180, -4, 180, -24, 1.30, 0.19)]:
        q.lock(a, e, a1, e1, r, w, r0=0.95, p=1.0, bulge=0.05, full=0.25)
    for s in (-1, 1):  # hanafuda earrings
        c = S(s * 88, -8, 1.10)
        q.tube([c + (0, 0.03, 0.02), c + (0, -0.05, 0.02)], [0.012, 0.012], "gold", 6)
        q.plate([(-0.07, -0.15), (0.07, -0.15), (0.07, 0.10), (-0.07, 0.10)], 0.028, "card", c + (0, -0.16, 0.02), rot(0, s * 25, 0), 0.008, 0.7)
        R = rot(0, s * 25, 0)
        for z in (0.016, -0.016):
            q.plate([(cos(a) * 0.035, sin(a) * 0.035) for a in range(0, 360, 30)], 0.012, "sun", c + (0, -0.12, 0.02) + R @ (0, 0, z), R, 0.004, 0.6)
            q.plate([(-0.07, -0.05), (0.07, -0.05), (0.07, 0.0), (0, 0.035), (-0.07, 0.0)], 0.010, "sun", c + (0, -0.26, 0.02) + R @ (0, 0, z), R, 0.003, 0.4)
    at = ((1.02, -0.46, 0.62), rot(18, 168, 0))
    h.saya("Gear", "black", "black", at, 1.75)
    h.katana("Stow", "blade", "steel", "black", "red", "black", bare=True, at=at)
    h.katana("Blade", "blade", "steel", "black", "red", "black")
    h.arm, h.leg, h.hand = "black", "suit", "skin"


@hero
def OrangeFighter(h):
    h.col(hair=("3FB8E6", "B8F0FF", "1668A8"), gi=("F07C1E", "FFA552", "A8420E"), navy=("233E8C", "4767C4", "111C4E"), yellow="E8C33A", brow=("2A86B8", "5CC0E6"), white2="F4F4F0")
    b = h.skin("F2C39A")
    h.eyes("2AA7B8", "0B4A66", "9FF0F2", w=0.235, h=0.275, lid=(0.42, 0.50), iw=0.15, ih=0.215, lash=0.085, el=3)
    h.brows("brow", y=0.36, tilt=0.17, w=0.085, L=0.44, arch=0.0)
    h.suit("navy", front=-39, side=-28, back=-12, r=1.022, folds=0)
    h.suit("gi", front=-40, side=-27, back=-11, r=1.05, vee=22, veew=34, folds=0.014)
    for s in (-1, 1):
        h.strap([(s * 66, -29), (s * 40, -35), (s * 20, -46), (0, -64)], 0.11, "gi", r=1.075, th=0.045, shade=(0.8, 0.7))
    h.belt("navy", -66, 0.17, 1.075, 0.06)
    b.ball(S(16, -66, 1.10), (0.085, 0.075, 0.07), "navy", None, 14, 10)
    h.strap([(16, -66, 1.12), (11, -76, 1.16), (6, -84, 1.26)], [0.09, 0.12], "navy", th=0.035)
    h.strap([(17, -66, 1.12), (28, -75, 1.17), (34, -83, 1.24)], [0.09, 0.12], "navy", th=0.035)
    # the turtle school badge place on the chest: a plain round patch, as the designer left it
    b.decal([(cos(a) * 0.115, sin(a) * 0.115) for a in range(0, 360, 20)], 33, -47, 1.085, "white2", lift=0.03, shade=0.6)
    b.decal([(cos(a) * 0.085, sin(a) * 0.085) for a in range(0, 360, 20)], 33, -47, 1.095, "navy", lift=0.02, shade=0.6)
    h.arms(lambda m, s: m.shell([(0.16, 0.07), (0.235, 0.0), (0.255, -0.12), (0.245, -0.22)], 0, 360, "gi", 0.035, 32, lambda a, k: 0.012 * math.sin(math.radians(a * 7)), rows=4))
    h.cuff([(0.185, 0.10), (0.19, 0.16), (0.185, 0.26), (0.175, 0.30)], "navy", rows=4)
    h.foot("navy", "yellow", "navy", 0.30, 0.215, trim="yellow", laces="yellow", flare=1.06)
    q = h.part("Hair")
    q.scalp(table((0, 47), (30, 42), (52, 30), (66, 10), (78, 4), (90, 16), (100, 2), (120, -14), (150, -22), (180, -22)), 1.07)
    h.mane([(52, 6), (30, 7), (10, 8), (-4, 8)], 100, 26, 0.25, 1.36, seed=5, p=1.1, th=0.45, bulge=0.06)
    q.lock(2, 66, -30, 25, 1.17, 0.18, bulge=0.12, bend=0.12)
    q.lock(14, 66, 12, 24, 1.20, 0.17, bulge=0.14, bend=-0.10)
    q.lock(26, 60, 42, 27, 1.18, 0.14, bulge=0.10, bend=-0.08)
    for s in (-1, 1):
        q.lock(s * 56, 44, s * 70, 0, 1.10, 0.13, bulge=0.08)
    Z = lambda x, y, z=0.0: np.array([x, y, z])
    for a, e, t, w, md in [(-20, 62, Z(-0.62, 1.95, 0.28), 0.30, None), (22, 62, Z(0.42, 2.12, 0.22), 0.32, None), (-52, 48, Z(-1.30, 1.55, 0.10), 0.30, None), (54, 46, Z(1.12, 1.68, 0.05), 0.31, None),
                           (-84, 34, Z(-1.62, 0.92, -0.08), 0.28, None), (84, 34, Z(1.60, 1.02, -0.10), 0.28, None), (-100, 12, Z(-1.50, 0.35, -0.38), 0.23, None), (100, 12, Z(1.50, 0.42, -0.38), 0.23, None),
                           (180, 72, Z(0.10, 1.98, -0.55), 0.33, None), (-140, 50, Z(-0.95, 1.55, -0.95), 0.32, None), (140, 50, Z(0.95, 1.62, -0.95), 0.32, None), (180, 34, Z(0.0, 1.05, -1.55), 0.34, None),
                           (-140, 12, Z(-0.92, 0.35, -1.32), 0.27, None), (140, 12, Z(0.92, 0.38, -1.32), 0.27, None), (180, 0, Z(0.0, 0.15, -1.50), 0.28, None), (0, 80, Z(-0.10, 1.85, 0.05), 0.28, None)]:
        q.spike(a, e, t, w, mid=md, full=0.28, th=0.55, up=S(a, e) + (0, 0.1, 0.9))
    h.arm, h.leg, h.hand = "skin", "gi", "skin"


@hero
def OrangeReaper(h):
    h.col(hair=("F07A1E", "FFB45C", "A83C0C"), robe=("1D1D22", "3E3E4A", "0A0A0E"), band="EFEDE6", steel=("A9B2BD", "F2F6FA", "5C6470"), black2=("26262C", "4A4A56"), clothw=("E9E6DC", "FFFFFF", "9C98A8"), red="B01E2A", straw=("C9A05A", "E8C987"))
    b = h.skin("F0C7A0")
    h.eyes("8A4A1E", "3A1A0A", "E0954C", w=0.23, h=0.265, lid=(0.36, 0.52), iw=0.14, ih=0.20, lash=0.08, el=3)
    h.brows("hair", y=0.34, tilt=0.18, w=0.08, L=0.42, arch=-0.01)
    h.suit("band", front=-39, side=-27, back=-11, r=1.022, vee=16, folds=0)
    h.suit("robe", front=-40, side=-26, back=-10, r=1.05, vee=26, veew=36, folds=0.016)
    for s in (1, -1):
        h.strap([(s * 70, -27), (s * 42, -33), (s * 20, -46), (s * -3, -66)], 0.075, "band", r=1.072 + s * 0.006, th=0.04, shade=(0.75, 0.6))
        h.strap([(s * 74, -31), (s * 46, -38), (s * 25, -50), (s * 0, -70)], 0.10, "robe", r=1.078 + s * 0.006, th=0.045, shade=(0.8, 0.6))
    h.belt("band", -67, 0.17, 1.09, 0.06)
    b.ball(S(-14, -67, 1.12), (0.09, 0.075, 0.07), "band", None, 14, 10)
    h.strap([(-14, -67, 1.13), (-10, -77, 1.20), (-6, -84, 1.32)], [0.08, 0.13], "band", th=0.03)
    h.strap([(-15, -67, 1.13), (-26, -75, 1.20), (-31, -82, 1.30)], [0.08, 0.13], "band", th=0.03)
    h.cape("robe", [(0.72, -0.80), (0.86, -0.92), (0.98, -1.10), (1.05, -1.20)], 0, 360, None, 0.04, 72, 0.035, 10, 6, s=(0.5, 0.35))
    h.arms(lambda m, s: m.shell([(0.15, 0.07), (0.225, 0.0), (0.26, -0.14), (0.30, -0.30)], 0, 360, "robe", 0.035, 32, lambda a, k: 0.015 * k * math.sin(math.radians(a * 6)), rows=5))
    h.cuff([(0.31, 0.08), (0.28, 0.20), (0.23, 0.36)], "robe", folds=0.012, trim="band", rows=4)
    h.foot("band", "straw", "band", 0.10, 0.18, strap="robe")
    q = h.part("Hair")
    q.scalp(table((0, 48), (30, 42), (52, 28), (66, 8), (78, 0), (90, 14), (100, 0), (120, -18), (150, -24), (180, -26)), 1.07)
    h.mane([(56, 7), (36, 9), (16, 9), (-2, 9)], 84, 15, 0.19, 1.36, seed=4, p=1.0)
    for a, e, a1, e1, r, w, bd in [(-4, 68, -10, 17, 1.13, 0.13, 0.08), (12, 68, 14, 22, 1.15, 0.13, -0.1), (-18, 64, -34, 22, 1.15, 0.13, 0.1), (28, 62, 38, 23, 1.15, 0.13, -0.1), (-36, 58, -54, 20, 1.15, 0.13, 0.1),
                                   (44, 56, 58, 20, 1.15, 0.13, -0.1), (-56, 44, -70, -8, 1.12, 0.12, 0.05), (56, 44, 70, -8, 1.12, 0.12, -0.05)]:
        q.lock(a, e, a1, e1, r, w, bulge=0.10, bend=bd)
    for a, e, a1, e1, r, w in [(0, 76, -4, 66, 1.62, 0.20), (-30, 66, -30, 56, 1.68, 0.20), (32, 66, 30, 58, 1.66, 0.20), (-62, 54, -66, 44, 1.70, 0.20), (62, 54, 68, 46, 1.68, 0.20), (-86, 36, -90, 26, 1.60, 0.19), (86, 36, 90, 26, 1.60, 0.19),
                               (-104, 16, -112, 4, 1.46, 0.17), (104, 16, 112, 4, 1.46, 0.17), (180, 74, 180, 68, 1.62, 0.22), (-130, 58, -134, 52, 1.66, 0.21), (130, 58, 134, 52, 1.66, 0.21), (180, 44, 180, 36, 1.62, 0.22),
                               (-145, 28, -148, 18, 1.55, 0.20), (145, 28, 148, 18, 1.55, 0.20), (180, 12, 180, 0, 1.45, 0.20), (-126, 2, -130, -14, 1.34, 0.16), (126, 2, 130, -14, 1.34, 0.16), (-156, -6, -158, -24, 1.30, 0.17), (156, -6, 158, -24, 1.30, 0.17)]:
        q.lock(a, e, a1, e1, r, w, r0=0.95, p=1.0, bulge=0.04, full=0.25)
    zangetsu(h, "Stow", ((0.62, 0.55, -1.22), rot(-58, 0, 0) @ rot(0, 0, 0)), True)
    zangetsu(h, "Blade")
    h.arm, h.leg, h.hand = "robe", "robe", "skin"


def zangetsu(h, mesh, at=None, wrapped=False):
    """the big cleaver, cloth-wrapped grip; on the back it is wound in white cloth"""
    m = h.part(mesh)
    if at:
        m.at((0.72, -0.72, -1.16), rot(0, 0, 38) @ rot(-90, 0, 0) @ rot(0, 0, 90))
    o = [(0.0, -0.20), (1.9, -0.30), (2.75, 0.02), (2.45, 0.20), (0.35, 0.17), (0.0, 0.10)]
    R = np.stack([(0, 0, 1.0), (0, 1.0, 0), (-1.0, 0, 0)], 1)
    m.plate(o, 0.07, "clothw" if wrapped else "black2", (0, 0, 0.1), R, 0.02, 0.5)
    if wrapped:
        for i in range(9):
            z = 0.28 + i * 0.27
            k = -0.21 - 0.05 * z
            for s in (-1, 1):
                m.ribbon([(s * 0.05, k, z), (s * 0.058, 0, z + 0.09), (s * 0.05, 0.18, z + 0.17)], 0.17, "clothw", up=(s, 0, 0), th=0.02, steps=4, shade=(0.35, 0.8))
    else:
        m.plate([(0.0, -0.20), (1.9, -0.30), (2.75, 0.02), (1.88, -0.19), (0.0, -0.10)], 0.074, "steel", (0, 0, 0.1), R, 0.012, 0.75)
    m.tube([(0, -0.03, 0.12), (0, -0.03, -0.75)], [0.055, 0.05], "clothw", 12, 6)
    for i in range(8):
        m.torus((0, -0.03, 0.05 - i * 0.1), 0.055, 0.02, "clothw", rot(12, 0, 0), 16, 6)
    m.ribbon([(0, -0.03, -0.74), (0.05, -0.14, -0.86), (-0.02, -0.34, -0.92), (0.05, -0.55, -0.90)], [0.09, 0.11, 0.07], "clothw", up=(1, 0, 0.2), th=0.02, steps=12)
    m.reset()


@hero
def SleepyThunder(h):
    h.col(hair=("F2C230", "FFE27A", "B4741A"), tip=("E8872B", "F6A24A"), suit=("1F2326", "3A4148"), gold="C9A44A", yel=("F4C542", "FFE08A", "C08A1C"), tri="F7F7F2", wrap="EDEAE2",
          brow=("B8791A", "DCA23A"), blade=("E8C33A", "FFF0A0", "A87C14"), bolt="FFFBE0", steel="FFF6C8", navy=("2B3550", "46557C"))
    b = h.skin("F3CDAA", blush="EFA98A")
    h.eyes("B8741C", "4A2408", "F6C860", wing=0.07, w=0.245, h=0.31, lid=(0.95, -0.06), iw=0.17, ih=0.225)
    h.brows("brow", y=0.42, tilt=-0.09, w=0.105, L=0.36, arch=0.02)
    slayer(h, "suit", "gold", "wrap")
    haori(h, "yel", None, "yel")
    prof = np.array([(1.07, -0.34), (1.12, -0.60), (1.17, -0.85), (1.24, -1.06)])
    def tri(az, y, s):
        r = np.interp(-y, -prof[:, 1], prof[:, 0]) + 0.012
        b.plate([(-s * 0.55, -s * 0.5), (s * 0.55, -s * 0.5), (0, s * 0.62)], 0.022, "tri", (sin(az) * r, y, cos(az) * r), rot(-13, az, 0), 0.006, 0.7)
    for i in range(16):
        tri(42 + i * 18.4, -0.96, 0.21)
        tri(51 + i * 18.4 if i < 15 else 42, -0.74, 0.155) if i < 15 else None
        tri(42 + i * 18.4, -0.55, 0.11)
    def sl(m, s):
        m.shell([(0.15, 0.06), (0.21, -0.02), (0.25, -0.18), (0.285, -0.30)], 0, 360, "yel", 0.03, 32, rows=3)
        for q in range(0, 360, 60):
            m.plate([(-0.045, -0.05), (0.045, -0.05), (0, 0.06)], 0.015, "tri", (sin(q) * 0.272, -0.22, cos(q) * 0.272), rot(-14, q, 0), 0.004, 0.7)
    h.arms(sl)
    def tr(m):
        for q in range(0, 360, 45):
            m.plate([(-0.055, 0.06), (0.055, 0.06), (0, -0.07)][::-1], 0.015, "tri", (sin(q) * 0.297, 0.13, cos(q) * 0.297), rot(12, q, 0), 0.004, 0.7)
    h.cuff([(0.30, 0.06), (0.27, 0.20), (0.22, 0.36)], "yel", rows=3, more=tr)
    h.foot("wrap", "gold", "wrap", 0.27, 0.205, wraps=4, strap="yel", skin="wrap")
    q = h.part("Hair")
    q.scalp(table((0, 44), (30, 40), (52, 26), (66, 8), (78, 0), (90, 12), (100, 0), (118, -16), (150, -26), (180, -28)), 1.09)
    T = dict(tipcol="tip", tipat=0.74)
    for a, e, a1, e1, r, w, bd in [(-3, 74, -17, 21, 1.14, 0.165, 0.12), (6, 74, 19, 21, 1.14, 0.165, -0.12), (-16, 70, -36, 20, 1.15, 0.16, 0.1), (18, 70, 37, 20, 1.15, 0.16, -0.1), (-30, 66, -54, 12, 1.16, 0.16, 0.1), (32, 66, 55, 12, 1.16, 0.16, -0.1),
                                   (-46, 58, -69, -4, 1.17, 0.155, 0.08), (48, 58, 70, -4, 1.17, 0.155, -0.08), (-60, 48, -82, -16, 1.18, 0.14, 0.06), (60, 48, 82, -16, 1.18, 0.14, -0.06), (1, 70, 3, 30, 1.17, 0.10, 0)]:
        q.lock(a, e, a1, e1, r, w, bulge=0.10, bend=bd, **T)
    h.mane([(66, 9), (42, 11), (18, 12)], 66, 46, 0.19, 1.17, seed=8, bulge=0.09, **T)
    q.lock(10, 86, 34, 74, 1.34, 0.07, r0=1.05, bulge=0.05, **T)
    q.lock(-30, 84, -52, 72, 1.30, 0.06, r0=1.05, bulge=0.05, **T)
    at = ((1.02, -0.46, 0.62), rot(18, 168, 0))
    h.saya("Gear", "wrap", "gold", at, 1.75)
    h.katana("Stow", "blade", "steel", "wrap", "yel", "gold", bare=True, at=at)
    h.katana("Blade", "blade", "steel", "wrap", "yel", "gold")
    z = np.linspace(0.35, 2.4, 13)
    for s in (-1, 1):
        h.part("Blade").ribbon([(s * 0.026, 0.16 * ((q - 0.1) / 2.55) ** 2 + (0.03 if i % 2 else -0.01), q) for i, q in enumerate(z)], 0.018, "bolt", up=(s, 0, 0), th=0.008, shade=(0.9, 0.9))
    h.arm, h.leg, h.hand = "yel", "suit", "skin"


@hero
def RoyalPrince(h):
    h.col(hair=("1F1F26", "52526A", "09090D"), armor=("EDEDED", "FFFFFF", "A9ADC0"), navy=("1E2F7A", "4460B8", "0E1640"), gold=("D4A93A", "F6D878", "8C6416"), glove="F2F2F2")
    b = h.skin("F0C29B")
    h.eyes("26262C", "0A0A0E", "6A6A78", w=0.23, h=0.245, lid=(0.30, 0.56), iw=0.13, ih=0.185, lash=0.085, el=2)
    h.brows("hair", y=0.31, tilt=0.20, w=0.085, L=0.45, arch=-0.02)
    h.suit("navy", front=-38, side=-26, back=-10, r=1.022, folds=0.006)
    h.suit("armor", front=-42, side=-31, back=-15, r=1.075, folds=0, bot=-90)
    f = lambda a: -60 - 4 * cos(a * 2)
    b.wrap(f, -90, 1.09, "gold", rows=4, s0=0.7, s1=0.3)
    for i, e in enumerate((-66, -73, -80)):
        h.strap([(a, e) for a in range(-180, 181, 20)], 0.022, "ink", r=1.093, th=0.012, steps=36, shade=(0.3, 0.3))
    h.strap([(a, f(a) + 1) for a in range(-180, 181, 15)], 0.05, "armor", r=1.10, th=0.03, steps=48, shade=(0.8, 0.8))
    h.strap([(a, -43 + (11 if False else 0) + 11 * (1 - cos(a)) / 2 * 1.0) for a in range(-75, 76, 15)], 0.045, "gold", r=1.088, th=0.03, steps=24)
    h.strap([(0, -47), (0, -58)], 0.02, "ink", r=1.082, th=0.012, shade=(0.3, 0.3))
    for s in (-1, 1):
        h.strap([(s * 8, -50), (s * 24, -52), (s * 38, -46)], 0.022, "ink", r=1.082, th=0.012, shade=(0.3, 0.3))
        # the big curved shoulder guards
        b.at((s * 0.90, -0.06, 0.0), rot(0, 0, s * 26))
        k = np.linspace(0, 1, 7)
        b.shell([(0.10 + 0.38 * math.sin(q * 1.5), 0.20 - 0.34 * q ** 1.8) for q in k], 0, 360, "armor", 0.045, 36, shade=np.linspace(0.85, 0.5, 7), sz=1.05)
        b.lathe([(0.02, 0.19), (0.115, 0.20), (0.02, 0.225)], "armor", n=20)
        b.torus((0, -0.135, 0), 0.462, 0.032, "gold", rot(90, 0, 0) @ np.diag([1, 1.05, 1]), 36, 8)
        b.reset()
    h.cuff([(0.215, 0.07), (0.205, 0.14), (0.20, 0.30), (0.215, 0.34)], "glove", rows=5)
    h.foot("glove", "glove", "glove", 0.32, 0.21, toe="gold", flare=1.08)
    q = h.part("Hair")
    q.scalp(table((0, 40), (10, 47), (28, 58), (46, 52), (62, 26), (74, 12), (90, 18), (100, 2), (120, -14), (150, -22), (180, -22)), 1.06)
    Z = lambda x, y, z: np.array([x, y, z])
    for a, e, t, w in [(0, 58, Z(0.0, 2.45, 0.05), 0.33), (-24, 60, Z(-0.48, 2.32, 0.08), 0.31), (24, 60, Z(0.50, 2.36, 0.06), 0.31), (-46, 52, Z(-0.92, 2.05, 0.0), 0.29), (46, 52, Z(0.95, 2.08, 0.0), 0.29),
                       (-70, 40, Z(-1.28, 1.62, -0.10), 0.27), (70, 40, Z(1.30, 1.64, -0.10), 0.27), (-90, 26, Z(-1.42, 1.12, -0.30), 0.25), (90, 26, Z(1.42, 1.14, -0.30), 0.25), (-12, 72, Z(-0.22, 2.5, -0.25), 0.30), (14, 72, Z(0.24, 2.52, -0.28), 0.30),
                       (180, 74, Z(0, 2.35, -0.70), 0.34), (-135, 56, Z(-0.72, 2.05, -0.75), 0.32), (135, 56, Z(0.74, 2.08, -0.75), 0.32), (-150, 36, Z(-0.62, 1.55, -1.18), 0.31), (150, 36, Z(0.62, 1.56, -1.18), 0.31), (180, 34, Z(0, 1.45, -1.35), 0.31),
                       (-112, 30, Z(-1.22, 1.25, -0.80), 0.27), (112, 30, Z(1.22, 1.26, -0.80), 0.27)]:
        q.spike(a, e, t, w, full=0.30, th=0.5, up=S(a, e) + (0, 0.1, 0.9), mid=S(a, e) * 0.62 + t * 0.42 + np.array([0, -0.02, 0]))
    q.lock(0, 60, 0, 33, 1.06, 0.12, bulge=0.05)
    h.mane([(16, 8), (0, 8)], 100, 20, 0.21, 1.25, seed=5, p=1.0)
    h.span, h.mid = 4.4, 0.35
    h.arm, h.leg, h.hand = "navy", "navy", "glove"


@hero
def CrimsonCaptain(h):
    h.col(hair=("B5292A", "EC6A5A", "5E0F1A"), shirt=("F1EEE6", "FFFFFF", "A8A3B4"), cape=("1F1F24", "44444F", "0A0A0D"), scar=("7E3A3A", "9A4E4A"), sash=("A8282C", "D9534E", "5C1018"), beard=("B98A6A", "C99A78"), brown=("6B4A32", "8E6848"), pant=("B79C72", "D8C096"), gold="D9B45A", steel=("C6CED6", "FFFFFF"), blade=("A9B2BD", "EEF3F8"), saya=("2A2024", "4A3A40"))
    b = h.skin("EBBB92")
    h.eyes("2C2428", "0C080A", "7A6A66", w=0.225, h=0.25, lid=(0.52, 0.22), iw=0.13, ih=0.185, lash=0.075, el=3)
    h.brows("hair", y=0.36, tilt=0.07, w=0.075, L=0.40)
    for i in range(3):  # the three claw marks over the viewer's right eye
        b.stroke([(-0.13 + i * 0.105, 0.42 - i * 0.02), (-0.085 + i * 0.105, 0.10), (-0.05 + i * 0.105, -0.27 - i * 0.02)], [0.008, 0.032, 0.036, 0.008], 1.047 if False else 1.012, "scar", 14, lift=0.03, shade=0.5, az=23, el=8)
    g = np.random.default_rng(2)  # light stubble
    for i in range(40):
        a, e = g.uniform(-34, 34), g.uniform(-40, -30)
        if abs(a) > 14 or e < -34:
            b.stroke([(0, 0.014), (0.004, -0.016)], [0.006, 0.004], 1.003, "beard", 2, lift=0.01, shade=0.5, az=a, el=e + 4 * abs(a) / 34)
    h.suit("shirt", front=-42, side=-28, back=-12, r=1.045, vee=30, veew=30, folds=0.016)
    for s in (-1, 1):
        h.strap([(s * 64, -29), (s * 38, -36), (s * 20, -50), (s * 5, -70)], 0.10, "shirt", r=1.07, th=0.035, shade=(0.8, 0.65))
    h.belt("sash", -70, 0.20, 1.08, 0.06)
    h.strap([(26, -70, 1.10), (30, -79, 1.18), (31, -84, 1.34)], [0.11, 0.15], "sash", th=0.035)
    h.strap([(22, -70, 1.10), (19, -80, 1.18), (16, -85, 1.30)], [0.10, 0.13], "sash", th=0.035)
    h.cape("cape", [(0.99, -0.12), (1.12, -0.22), (1.20, -0.50), (1.25, -0.85), (1.34, -1.14)], 52, 308, None, 0.04, 72, 0.045, 8, 9, lambda az, k: (1 - k) * 0.10 * (1 - cos(az)) / 2)
    P = [np.array([sin(q) * 1.03, -0.13 + 0.10 * (1 - cos(q)) / 2, cos(q) * 1.03]) for q in np.arange(50, 311, 10)]
    b.ribbon(P, 0.16, "cape", up=[p * (1, 0, 1) + (0, 0.7, 0) for p in P], th=0.07, shade=(0.8, 0.8))
    h.arms(lambda m, s: m.shell([(0.15, 0.06), (0.21, -0.02), (0.225, -0.16), (0.235, -0.26)], 0, 360, "shirt", 0.04, 28, lambda a, k: 0.012 * math.sin(math.radians(a * 6)), rows=4) if s < 0 else
           m.shell([(0.15, 0.06), (0.20, -0.02), (0.19, -0.20), (0.15, -0.42), (0.13, -0.60)], 0, 360, "shirt", 0.03, 28, lambda a, k: 0.05 * k * math.sin(math.radians(a * 2)), rows=7))  # his left sleeve hangs empty
    h.foot("skin", "brown", None, strap="ink")
    q = h.part("Hair")
    q.scalp(table((0, 50), (30, 44), (52, 28), (66, 6), (80, -8), (100, -18), (130, -26), (180, -30)), 1.07)
    for a, e, a1, e1, r, w, bd in [(14, 72, -12, 28, 1.17, 0.17, 0.20), (12, 70, -32, 22, 1.19, 0.18, 0.18), (8, 70, -52, 12, 1.19, 0.18, 0.14), (20, 70, 36, 27, 1.17, 0.15, -0.16), (24, 68, 54, 12, 1.18, 0.17, -0.12),
                                   (-40, 60, -68, -14, 1.17, 0.18, 0.08), (42, 60, 70, -14, 1.17, 0.18, -0.08), (-58, 46, -80, -34, 1.15, 0.16, 0.05), (58, 46, 80, -34, 1.15, 0.16, -0.05), (16, 72, 8, 36, 1.18, 0.10, -0.1)]:
        q.lock(a, e, a1, e1, r, w, bulge=0.11, bend=bd)
    h.mane([(64, 9), (40, 11), (14, 12), (-6, 12)], 74, 38, 0.18, 1.18, seed=11, bulge=0.08)
    at = ((1.05, -0.62, 0.42), rot(22, 172, 0))
    h.saya("Gear", "saya", "gold", at, 1.7, curve=0.18)
    def hilt(m):
        P = [(0, -0.02, 0.10), (0, -0.16, 0.02), (0, -0.20, -0.18), (0, -0.13, -0.42), (0, -0.02, -0.52)]
        m.ribbon(P, [0.13, 0.11, 0.06], "gold", up=[(0, -0.4, 1), (0, -1, 0.3), (0, -1, -0.2), (0, -1, -0.5)], th=0.03, steps=14)
    for n, bare, a in (("Stow", True, at), ("Blade", False, None)):
        h.katana(n, "blade", "steel", "sash", "sash", "gold", bare=bare, at=a, L=2.75, curve=0.20, h=0.085)
        m = h.part(n)
        if a:
            m.at(*a)
        hilt(m)
        m.reset()
    h.arm, h.leg, h.hand, h.onearm = "skin", "pant", "skin", True


@hero
def StarDelinquent(h):
    h.col(hair=("1B1B22", "4A4A5E", "08080C"), cap=("1F2740", "3E4B78", "0C1022"), coat=("232C4A", "45558A", "0E1328"), green=("2E4A3C", "4C7460"), gold=("D9B040", "FFE792", "8E661A"), black="1C1C22")
    b = h.skin("E8BE98", ears=True)
    h.eyes("3F78B8", "10264A", "A8D4F2", w=0.225, h=0.235, lid=(0.24, 0.44), iw=0.125, ih=0.18, lash=0.085, el=0)
    h.brows("hair", y=0.27, tilt=0.12, w=0.10, L=0.46, arch=0.0)
    h.suit("green", front=-41, side=-28, back=-12, r=1.03, folds=0.006)
    h.strap([(-20, -44), (0, -52), (20, -44)], 0.05, "green", r=1.05, th=0.03, shade=(0.8, 0.8))
    h.belt("black", -68, 0.13, 1.055)
    b.box(S(0, -67, 1.10), (0.17, 0.14, 0.05), "gold", rot(67, 0, 0), 0.02, 0.65)
    lift = lambda az, k: (1 - k) * 0.12 * (1 - cos(az)) / 2
    h.cape("coat", [(1.02, -0.26), (1.08, -0.40), (1.12, -0.62), (1.17, -0.88), (1.25, -1.20)], 24, 336, None, 0.045, 72, 0.022, 7, 9, lift)
    # tall collar
    h.cape("coat", [(1.22, 0.02), (1.14, -0.12), (1.04, -0.30)], 38, 322, None, 0.05, 60, 0.0, 1, 4, lambda az, k: (1 - k) * 0.10 * (1 - cos(az)) / 2, s=(0.85, 0.45))
    for s in (-1, 1):  # lapels
        b.plate([(0, 0), (s * 0.30, 0.10), (s * 0.40, -0.10), (s * 0.24, -0.20), (s * 0.02, -0.52)], 0.045, "coat", S(s * 25, -27, 1.10), rot(28, s * 25, 0), 0.015, 0.75)
    # chain from the collar
    P = spline([S(27, -13, 1.27), S(31, -25, 1.25), S(40, -28, 1.27), S(50, -12, 1.31)], 13)
    for i, p in enumerate(P):
        b.torus(p, 0.036, 0.013, "gold", rot(0, 40, 0) @ rot(90 * (i % 2), 0, 45), 12, 6)
    for y, r in ((-0.62, 1.125), (-0.84, 1.165)):
        for s in (-1, 1):
            b.gem((sin(s * 29) * r, y, cos(s * 29) * r), 0.045, "gold", (sin(s * 29), 0.1, cos(s * 29)))
    h.arms(lambda m, s: m.shell([(0.16, 0.07), (0.24, 0.0), (0.245, -0.14), (0.235, -0.28)], 0, 360, "coat", 0.04, 28, rows=4))
    h.cuff([(0.225, 0.06), (0.225, 0.20), (0.215, 0.36)], "coat", rows=3, folds=0.006)
    h.foot("black", "black", "coat", 0.16, 0.19)
    q = h.part("Hair")
    q.scalp(table((0, 40), (50, 26), (66, 6), (80, -4), (90, 10), (100, -2), (120, -18), (150, -26), (180, -28)), 1.06)
    for s in (-1, 1):
        q.lock(s * 60, 36, s * 72, -10, 1.10, 0.13, bulge=0.06)
        q.lock(s * 74, 34, s * 80, -4, 1.10, 0.11, bulge=0.06)
    h.mane([(30, 9), (12, 10), (-6, 10)], 88, 24, 0.19, 1.27, seed=21, p=1.0)
    # the cap: crown, band, brim; it melts into the hair at the back
    q.shell([(0.02, 1.36), (0.45, 1.33), (0.82, 1.20), (1.05, 0.98), (1.13, 0.74), (1.115, 0.48)], 0, 360, "cap", 0.05, 64, lambda a, k: -0.03 * max(0, cos(a * 1.0 + 180)) * k, rows=12, lift=lambda a, k: 0.05 * cos(a) - 0.05, shade=np.linspace(0.85, 0.42, 13)[:, None])
    q.ball((0, 1.36, 0), (0.07, 0.04, 0.07), "cap", None, 14, 8)
    q.shell([(1.145, 0.62), (1.15, 0.56), (1.145, 0.43)], 0, 360, "cap", 0.04, 64, rows=3, shade=np.array([[0.3], [0.62], [0.62], [0.3]]))
    n = 26
    a = np.linspace(-72, 72, n + 1)
    U = np.array([[sin(q_) * (1.10 + d * 0.46 * cos(q_ * 1.12) ** 0.8), 0.45 - 0.17 * d * cos(q_) - 0.05 * d * d, cos(q_) * (1.10 + d * 0.46 * cos(q_ * 1.12) ** 0.8)] for d in np.linspace(0, 1, 5) for q_ in a])
    m = len(U)
    V = np.concatenate([U, U - (0, 0.045, 0)])
    F = [f[::-1] for f in Mesh._grid(5, n + 1, False)]
    F2 = [tuple(i + m for i in f[::-1]) for f in F]
    e = 4 * (n + 1)
    F3 = [(e + i, e + i + m, e + i + 1 + m, e + i + 1) for i in range(n)]
    sh = np.concatenate([np.repeat(np.linspace(0.35, 0.85, 5), n + 1), np.full(m, 0.1)])
    q.put(V, F + F2 + F3, "cap", sh, 50, "none")
    # gold palm badge
    c, R = np.array([0, 0.80, 1.165]), rot(-14, 0, 0)
    palm = [(-0.075, -0.13), (0.075, -0.13), (0.10, -0.02), (0.085, 0.03), (-0.085, 0.03), (-0.10, -0.02)]
    q.plate(palm, 0.05, "gold", c, R, 0.015, 0.7)
    for x, l, t in ((-0.062, 0.12, 8), (-0.02, 0.15, 3), (0.022, 0.145, -3), (0.064, 0.115, -8), (0.105, 0.09, -48)):
        p0 = c + R @ np.array([x, 0.02 if abs(t) < 20 else -0.05, 0.0])
        q.tube([p0, p0 + R @ np.array([-sin(t) * l, cos(t) * l, 0.0])], [0.022, 0.018], "gold", 8, 3, lo=0.5, hi=0.95)
    P = spline([(1.13, 0.52, 0.26), (1.22, 0.30, 0.24), (1.17, 0.08, 0.20)], 8)
    for i, p in enumerate(P):
        q.torus(p, 0.034, 0.012, "gold", rot(0, 90 * (i % 2), 90), 12, 6)
    h.span, h.mid = 4.1, 0.05
    h.arm, h.leg, h.hand = "coat", "coat", "skin"


@hero
def GoldenNightLord(h):
    h.col(hair=("E8C24A", "FFF0A8", "9C6E1A"), tank=("E0852E", "F6B060", "96480F"), jacket=("E8B832", "FFE07C", "9A6E12"), green=("2F8A50", "5CC07C"), gold=("F0C23C", "FFF0A0", "A8761A"), black="1E1A1E", pant=("D9782A", "F2A154", "8E420E"), lip=("B85A5A", "CF7A74"))
    b = h.skin("EAD9C4", hi="FBF2E6")
    h.eyes("D08A18", "5A2A04", "FFE07A", w=0.23, h=0.24, lid=(0.30, 0.44), iw=0.12, ih=0.185, lash=0.08, wing=0.13, el=1, pupil=(0.34, 0.60))
    h.brows("hair", y=0.33, tilt=0.16, w=0.07, L=0.46, arch=0.03)
    h.suit("tank", front=-43, side=-30, back=-14, r=1.03, folds=0.012)
    lift = lambda az, k: (1 - k) * 0.12 * (1 - cos(az)) / 2
    h.cape("jacket", [(1.02, -0.22), (1.10, -0.38), (1.14, -0.60), (1.15, -0.80)], 34, 326, None, 0.045, 72, 0.02, 7, 7, lift)
    h.cape("jacket", [(1.20, -0.04), (1.13, -0.16), (1.03, -0.32)], 44, 316, None, 0.05, 60, 0.0, 1, 4, lambda az, k: (1 - k) * 0.08 * (1 - cos(az)) / 2, s=(0.9, 0.5))
    for s in (-1, 1):
        b.plate([(0, 0.02), (s * 0.30, 0.16), (s * 0.42, -0.02), (s * 0.24, -0.14), (s * 0.03, -0.46)], 0.045, "jacket", S(s * 33, -27, 1.10), rot(28, s * 30, 0), 0.015, 0.8)
        h.strap([(s * 34, -40, 1.055), (s * 20, -52, 1.055), (s * 5, -60, 1.055)], 0.05, "gold", th=0.03)
    heart = [(0, -0.16), (0.10, -0.05), (0.155, 0.05), (0.13, 0.125), (0.065, 0.135), (0, 0.075), (-0.065, 0.135), (-0.13, 0.125), (-0.155, 0.05), (-0.10, -0.05)]
    h.belt("jacket", -70, 0.12, 1.06)
    b.plate(heart, 0.06, "gold", S(0, -58, 1.09), rot(50, 0, 0), 0.02, 0.75)
    b.plate(np.array(heart) * 0.85, 0.06, "gold", S(0, -73, 1.12), rot(64, 0, 0), 0.02, 0.75)
    h.arms(lambda m, s: m.shell([(0.16, 0.08), (0.25, 0.01), (0.27, -0.12), (0.25, -0.20)], 0, 360, "jacket", 0.045, 28, rows=4))
    h.cuff([(0.18, 0.09), (0.19, 0.13), (0.18, 0.18)], "gold", rows=2)
    h.foot("jacket", "tank", "jacket", 0.30, 0.215, toe="gold", trim="green", flare=1.05)
    q = h.part("Hair")
    q.scalp(table((0, 47), (30, 43), (52, 30), (66, 10), (78, 0), (90, 14), (100, 0), (120, -18), (150, -28), (180, -32)), 1.06)
    for a, e, a1, e1, r, w in [(-8, 50, -14, 80, 1.34, 0.17), (8, 50, 12, 80, 1.36, 0.17), (-24, 50, -40, 76, 1.32, 0.17), (24, 50, 42, 76, 1.33, 0.17), (-42, 46, -70, 62, 1.28, 0.17), (42, 46, 70, 62, 1.28, 0.17)]:
        q.lock(a, e, a1, e1, r, w, bulge=0.12, p=1.0, r0=1.0)
    for s in (-1, 1):  # long side locks
        q.lock(s * 58, 42, s * 71, -34, 1.12, 0.12, bulge=0.07)
        q.lock(s * 70, 38, s * 82, -44, 1.18, 0.15, bulge=0.08)
    h.mane([(70, 9), (46, 11), (20, 12), (-4, 12)], 74, 46, 0.19, 1.24, seed=31, bulge=0.09, dr=0.02)
    # headband with the heart
    P = np.array([S(a, 37 - 12 * (1 - cos(a)) / 2, 1.125) for a in range(0, 361, 9)])
    q.ribbon(P, 0.13, "gold", th=0.06, shade=(0.6, 0.6))
    q.plate(np.array(heart) * 1.05, 0.07, "green", S(0, 38, 1.19), rot(-34, 0, 0), 0.025, 0.8)
    for s in (-1, 1):
        q.gem(S(s * 88, -10, 1.10), 0.05, "gold", S(s * 60, 0))
    h.span, h.mid = 4.0, 0.0
    knife(h, "Blade")
    h.arm, h.leg, h.hand = "skin", "pant", "skin"


def knife(h, mesh):
    m = h.part(mesh)
    if "ksteel" not in h.A.n:
        h.col(ksteel=("C6CED6", "FFFFFF", "7A8494"), kgrip=("4A3A30", "7A6250"))
    R = np.stack([(0, 0, 1.0), (0, 1.0, 0), (-1.0, 0, 0)], 1)
    m.plate([(0.08, -0.10), (0.75, -0.09), (1.12, 0.05), (0.7, 0.07), (0.08, 0.07)], 0.045, "ksteel", (0, 0, 0), R, 0.018, 0.62)
    m.box((0, -0.01, 0.07), (0.09, 0.30, 0.05), "gold", None, 0.012)
    m.tube([(0, -0.01, 0.05), (0, -0.01, -0.34)], [0.05, 0.058], "kgrip", 10, 4, flat=1.3)
    m.ball((0, -0.01, -0.36), (0.055, 0.07, 0.04), "gold", None, 12, 8)


@hero
def SpottedSurgeon(h):
    h.col(hair=("1C1C22", "4A4A5C", "08080B"), fur=("EFEFEA", "FFFFFF", "B2B0C2"), spot=("1E1E22", "44444C"), hood=("E3B72A", "FFE27A", "9E7212"), jean=("26304A", "465688"), saya=("241E2E", "4C4260"), cross="F4F2EE", red=("B8282E", "E05A52"), gold="D0A848", steel=("D0D8E0", "FFFFFF"), blade=("A9B2BD", "EEF3F8"), black="1E1E24", bagc=("8E6452", "A87A66"))
    b = h.skin("D9A97E")
    h.eyes("7A7470", "2A2422", "D8CFC4", w=0.225, h=0.235, lid=(0.34, 0.26), iw=0.12, ih=0.18, lash=0.075, el=0, bag="bagc")
    h.brows("hair", y=0.28, tilt=0.08, w=0.075, L=0.42)
    b.decal([(-0.085, 0.06), (0.085, 0.06), (0.05, -0.02), (0.0, -0.13), (-0.05, -0.02)], 0, -36, 1.014, "hair", lift=0.02, shade=0.5)  # goatee
    for s in (-1, 1):
        b.stroke([(0, 0.18), (s * 0.02, 0.02), (-s * 0.02, -0.16)], [0.075, 0.06, 0.008], 1.012, "hair", 8, az=s * 73, el=-12, shade=0.45)
        for k in (0, 1):
            b.torus(S(s * 92, -9 - k * 6, 1.08), 0.035, 0.012, "gold", rot(0, s * 60, 0), 14, 6)
    h.suit("hood", front=-42, side=-30, back=-12, r=1.045, folds=0.014)
    h.strap([(a, -42 + 0.0028 * a * a) for a in (-60, -40, -20, 0, 20, 40, 60)], 0.11, "hood", r=1.075, th=0.07, shade=(0.8, 0.8))
    # the smile on his chest
    b.stroke([(-0.24, 0.03), (-0.13, -0.075), (0, -0.105), (0.13, -0.075), (0.24, 0.03)], [0.02, 0.042, 0.046, 0.042, 0.02], 1.064, "spot", 18, az=0, el=-55, shade=0.4)
    for s in (-1, 1):
        b.decal([(cos(a) * 0.036, sin(a) * 0.036) for a in range(0, 360, 30)], s * 11, -49, 1.064, "spot", shade=0.4)
    b.wrap(-78, -90, 1.06, "jean", rows=3)
    # hood lying on the back
    h.cape("hood", [(1.04, 0.0), (1.22, -0.02), (1.28, -0.16), (1.18, -0.34), (1.04, -0.40)], 105, 255, None, 0.05, 40, 0.012, 9, 8, s=(0.75, 0.35))
    h.arms(lambda m, s: m.shell([(0.16, 0.07), (0.225, 0.0), (0.225, -0.14), (0.215, -0.28)], 0, 360, "hood", 0.04, 28, lambda a, k: 0.01 * math.sin(a / 9 + 6 * k), rows=5))
    h.cuff([(0.185, 0.07), (0.215, 0.12), (0.22, 0.24), (0.21, 0.36)], "hood", rows=5, trim="spot")
    h.foot("black", "black", "black", 0.24, 0.205, flare=1.04)
    g = np.random.default_rng(3)
    for i in range(9):  # spots on the boot tops
        a = i * 40 + 10
    q = h.part("Hair")
    q.scalp(table((0, 42), (50, 26), (66, 4), (80, -8), (90, 8), (100, -4), (120, -18), (150, -24), (180, -26)), 1.05)
    for s in (-1, 1):
        q.lock(s * 58, 34, s * 66, -6, 1.10, 0.11, bulge=0.06)
        q.lock(s * 72, 30, s * 78, -18, 1.12, 0.12, bulge=0.06)
    h.mane([(26, 9), (8, 10), (-8, 10)], 84, 24, 0.17, 1.20, seed=41, p=1.0)
    # soft fur hat with dark spots
    pr = np.array([(0.02, 1.34), (0.42, 1.30), (0.78, 1.16), (1.03, 0.92), (1.12, 0.62)])
    fluff = lambda a, k: 0.014 * math.sin(a * 0.9 + 9 * k) * math.sin(a * 0.41 + 17 * k) * min(1, k * 4)
    q.shell(pr, 0, 360, "fur", 0.05, 80, fluff, rows=12, shade=np.linspace(0.88, 0.5, 13)[:, None])
    q.ball((0, 1.33, 0), (0.06, 0.03, 0.06), "fur", None, 12, 8)
    k = np.linspace(-1.35, 1.35, 9)
    q.shell([(1.10 + 0.11 * math.cos(t), 0.52 - 0.17 * math.sin(t) / math.sin(1.35)) for t in k][::1], 0, 360, "fur", 0.05, 80, lambda a, t: 0.016 * math.sin(a * 1.1 + 11 * t) * math.sin(a * 0.53), shade=(0.45 + 0.4 * np.sin(np.linspace(0.6, 2.9, 9)))[:, None], lift=lambda a, t: 0.02 * cos(a))
    d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pr, axis=0), axis=1))]
    for i in range(34):
        t = ((i + 0.5) / 34) ** 0.75
        r, y = np.interp(t * d[-1] * 0.93, d, pr[:, 0]), np.interp(t * d[-1] * 0.93, d, pr[:, 1])
        a, s = i * 137.5, 0.042 + 0.028 * g.random()
        p = np.array([sin(a) * r, y, cos(a) * r])
        nrm = unit(p - (0, 0.35, 0))
        q.gem(p, s, "spot", nrm, 0.35, 10)
    longBlade(h)
    h.span, h.mid = 4.3, 0.05
    h.arm, h.leg, h.hand = "hood", "jean", "skin"


def longBlade(h):
    at = ((-1.02, -0.45, -0.52), rot(-68, 26, 0))
    h.saya("Gear", "saya", "gold", at, 2.55, 0.18, 0.08)
    m = h.part("Gear")
    m.at(*at)
    for i in range(7):  # white crosses down the scabbard
        z = 0.5 + i * 0.29
        y = 0.18 * ((z - 0.08) / 2.47) ** 2
        for s in (-1, 1):
            m.ribbon([(s * 0.085, y - 0.06, z - 0.06), (s * 0.088, y + 0.06, z + 0.06)], 0.034, "cross", up=(s, 0, 0), th=0.015, steps=2)
            m.ribbon([(s * 0.085, y + 0.06, z - 0.06), (s * 0.088, y - 0.06, z + 0.06)], 0.034, "cross", up=(s, 0, 0), th=0.015, steps=2)
    m.torus((0, 0, 0.17), 0.11, 0.05, "fur", None, 18, 8)
    m.ribbon([(0.09, 0.05, 0.36), (0.16, -0.12, 0.40), (0.12, -0.36, 0.42), (0.18, -0.55, 0.38)], [0.05, 0.05, 0.08], "red", up=(1, 0, 0), th=0.03, steps=10)
    m.reset()
    h.katana("Stow", "blade", "steel", "black", "cross", "gold", bare=True, at=at, glen=0.75, guardf="flower")
    h.katana("Blade", "blade", "steel", "black", "cross", "gold", L=3.2, curve=0.20, glen=0.75, guardf="flower")
    m = h.part("Blade")
    m.torus((0, 0, 0.13), 0.10, 0.045, "fur", None, 18, 8)


@hero
def HauntedSwordsman(h):
    h.col(hair=("1E1E25", "52526A", "08080C"), white2=("E8E6E0", "FFFFFF", "A4A2B6"), navy=("23283A", "404866"), black=("1B1B20", "3C3C46"), gold="C9A44A", bagc=("8C7484", "A08898"), steel=("D5DCE4", "FFFFFF"), blade=("A9B2BD", "EEF3F8"), wrap="E4DCCB")
    b = h.skin("E8D3C0")
    h.eyes("4A4452", "15121C", "A49CB0", w=0.235, h=0.28, lid=(0.66, 0.04), iw=0.15, ih=0.21, lash=0.075, el=2, bag="bagc")
    h.brows("hair", y=0.38, tilt=-0.05, w=0.05, L=0.36)
    h.suit("white2", front=-41, side=-28, back=-10, r=1.045, folds=0.014)
    h.strap([(a, -41 + 0.0032 * a * a) for a in range(-90, 91, 15)], 0.13, "white2", r=1.075, th=0.05, steps=24, shade=(0.85, 0.85))
    h.strap([(0, -46), (0, -62), (0, -80)], 0.03, "white2", r=1.062, th=0.02, shade=(0.25, 0.2))
    h.button(5, -50, 0.034, "gold", 1.065)
    h.button(5.5, -58, 0.034, "gold", 1.065)
    h.strap([(-62, -28, 1.075), (-40, -42, 1.08), (-12, -56, 1.085), (28, -68, 1.085), (90, -66, 1.08)], 0.09, "black", th=0.03, steps=20)
    b.wrap(-74, -90, 1.06, "navy", rows=3)
    h.arms(lambda m, s: m.shell([(0.16, 0.07), (0.22, 0.0), (0.22, -0.14), (0.21, -0.28)], 0, 360, "white2", 0.035, 28, lambda a, k: 0.01 * math.sin(a / 9 + 6 * k), rows=5))
    h.cuff([(0.205, 0.07), (0.215, 0.18), (0.205, 0.36)], "white2", rows=5, folds=0.008)
    h.foot("black", "white2", "navy", 0.14, 0.19, laces="white2", toe="black")
    q = h.part("Hair")
    q.scalp(table((0, 46), (30, 42), (52, 28), (66, 8), (78, 0), (90, 12), (100, 0), (120, -16), (150, -24), (180, -26)), 1.07)
    for a, e, a1, e1, r, w, bd in [(-2, 72, -8, 14, 1.13, 0.13, 0.12), (8, 72, 10, 18, 1.14, 0.12, -0.10), (-14, 70, -27, 15, 1.14, 0.13, 0.12), (18, 70, 28, 13, 1.14, 0.13, -0.12), (-28, 66, -45, 12, 1.15, 0.13, 0.1), (32, 66, 46, 12, 1.15, 0.13, -0.1),
                                   (-44, 58, -62, 0, 1.15, 0.13, 0.08), (46, 58, 62, 0, 1.15, 0.13, -0.08), (-60, 46, -76, -18, 1.14, 0.12, 0.05), (60, 46, 76, -18, 1.14, 0.12, -0.05)]:
        q.lock(a, e, a1, e1, r, w, bulge=0.12, bend=bd)
    for a, e, a1, e1, r, w in [(-30, 74, -52, 58, 1.42, 0.13), (28, 74, 50, 58, 1.44, 0.13), (0, 82, 14, 70, 1.38, 0.13), (-66, 52, -78, 34, 1.42, 0.13), (66, 52, 80, 34, 1.44, 0.13), (-88, 36, -96, 16, 1.38, 0.13), (88, 36, 96, 16, 1.38, 0.13)]:
        q.lock(a, e, a1, e1, r, w, r0=1.0, p=1.1, bulge=0.07)
    h.mane([(66, 9), (44, 11), (20, 12), (0, 11)], 76, 26, 0.16, 1.26, seed=51, p=1.1, jit=10)
    at = ((-0.80, 0.52, -1.08), rot(40, 118, 0))
    h.saya("Gear", "black", "gold", at, 2.1, 0.06)
    h.katana("Stow", "blade", "steel", "black", "wrap", "gold", bare=True, at=at, guardf="square")
    h.katana("Blade", "blade", "steel", "black", "wrap", "gold", curve=0.05, guardf="square")
    h.arm, h.leg, h.hand = "white2", "navy", "skin"


@hero
def PolearmFighter(h):
    h.col(hair=("2E4A3A", "5E8C70", "12241A"), navy=("2A2F45", "4C5478", "121526"), gold="C9A44A", brown=("7A4A2C", "A8703F"), black=("1E1E24", "44444F"), frame=("23262E", "555B6A"), steel=("D5DCE4", "FFFFFF"), blade=("A9B2BD", "EEF3F8", "5E6674"), iron=("4A4E58", "8A90A0"))
    b = h.skin("F0CBA8")
    h.eyes("4C7A44", "16301A", "B4D890", w=0.225, h=0.26, lid=(0.50, 0.28), iw=0.14, ih=0.20, lash=0.08, wing=0.12, el=2)
    h.brows("hair", y=0.36, tilt=0.09, w=0.055, L=0.38)
    for s in (-1, 1):  # round glasses
        R = rot(0, s * 21, 0)
        b.torus(S(s * 21, 2, 1.075), 0.30, 0.02, "frame", R @ np.diag([1, 1.02, 1]), 36, 8)
        b.tube([S(s * 37, 4, 1.09), S(s * 60, 5, 1.07), S(s * 86, 6, 1.05)], [0.016, 0.016], "frame", 6, 8)
    b.tube([S(-5.5, 5, 1.09), S(0, 7, 1.10), S(5.5, 5, 1.09)], [0.018, 0.018], "frame", 6, 6)
    h.suit("navy", front=-41, side=-28, back=-10, r=1.045, folds=0.012)
    h.strap([(a, -41 + 0.0032 * a * a) for a in range(-90, 91, 15)], 0.13, "navy", r=1.075, th=0.05, steps=24, shade=(0.85, 0.85))
    h.strap([(0, -46), (0, -62)], 0.03, "navy", r=1.062, th=0.02, shade=(0.2, 0.2))
    for e in (-49, -57):
        h.button(5, e, 0.038, "gold", 1.065)
    h.belt("brown", -68, 0.13, 1.075, 0.05)
    b.box(S(0, -67, 1.11), (0.15, 0.13, 0.045), "gold", rot(67, 0, 0), 0.02, 0.65)
    h.arms(lambda m, s: m.shell([(0.16, 0.07), (0.225, 0.0), (0.22, -0.14), (0.205, -0.28)], 0, 360, "navy", 0.035, 28, rows=4))
    h.cuff([(0.205, 0.07), (0.21, 0.18), (0.20, 0.36)], "navy", rows=4)
    h.foot("black", "black", "black", 0.32, 0.205, flare=1.05, laces="iron")
    q = h.part("Hair")
    q.scalp(table((0, 47), (30, 43), (52, 28), (66, 8), (78, 0), (90, 14), (100, 2), (120, -10), (150, -16), (180, -18)), 1.055, swirl=0)
    for a, e, a1, e1, r, w, bd in [(-3, 74, -7, 20, 1.13, 0.12, 0.08), (8, 74, 9, 22, 1.13, 0.12, -0.08), (-14, 72, -24, 19, 1.14, 0.13, 0.1), (18, 72, 26, 19, 1.14, 0.13, -0.1), (-28, 68, -42, 17, 1.14, 0.13, 0.1), (32, 68, 43, 17, 1.14, 0.13, -0.1),
                                   (-44, 60, -60, 6, 1.13, 0.12, 0.08), (46, 60, 60, 6, 1.13, 0.12, -0.08), (-58, 48, -70, -38, 1.11, 0.105, 0.05), (58, 48, 70, -38, 1.11, 0.105, -0.05)]:
        q.lock(a, e, a1, e1, r, w, bulge=0.10, bend=bd)
    for i in range(14):  # combed up to the tie
        a = 80 + i * (200 / 13)
        q.lock(a, -8 if 100 < a < 260 else 12, 180, 66, 1.12, 0.12, bulge=0.06, p=1.0, base=0.9, s0=0.35, s1=0.6)
    tie = S(180, 66, 1.12)
    q.torus(tie, 0.13, 0.055, "black", rot(-28, 0, 0) @ rot(90, 0, 0), 20, 8)
    for x, y, z, w in ((0, 0.42, -1.45, 0.22), (-0.22, 0.30, -1.38, 0.19), (0.22, 0.30, -1.38, 0.19), (-0.10, 0.02, -1.42, 0.19), (0.12, -0.05, -1.42, 0.19), (0.0, 0.18, -1.52, 0.2), (0.30, 0.62, -1.30, 0.13), (-0.30, 0.60, -1.30, 0.13)):
        q.strand(spline([tie, tie + (x * 0.6, 0.34, -0.22), tie + (x * 1.3, 0.18, -0.68), (x, y - 0.35, z)], 12), w, "hair", up=(0, 0.35, -1), th=0.5)
    # three-section staff on the back
    m = h.part("Stow")
    m.at((-0.62, -1.18, -1.22), rot(0, 0, 24) @ rot(-90, 0, 0))
    staff(m)
    m.reset()
    staff(h.part("Blade"), -0.9)
    h.span, h.mid = 4.2, 0.1
    h.arm, h.leg, h.hand = "navy", "navy", "skin"


def staff(m, z0=0.0):
    for i in range(3):
        a = z0 + i * 1.02
        m.tube([(0, 0, a), (0, 0, a + 0.86)], [0.06, 0.06], "black", 14, 4, lo=0.3, hi=0.95)
        for z in (a + 0.03, a + 0.83):
            m.tube([(0, 0, z - 0.045), (0, 0, z + 0.045)], [0.075, 0.075], "iron", 14)
        if i < 2:
            for k in range(2):
                m.torus((0, 0, a + 0.905 + k * 0.07), 0.035, 0.014, "iron", rot(0, 90, 0) @ rot(90 * k, 0, 0), 12, 6)


@hero
def SnowMaiden(h):
    h.col(hair=("1C1C26", "55557A", "08080E"), robe=("1D1D22", "3E3E4A", "0A0A0E"), band="EFEDE6", straw=("C9A05A", "E8C987"), snow=("F6F8FC", "FFFFFF", "AEB8D0"), ice=("BFE2F6", "F4FCFF", "7FB2D8"), scarf=("F4F6FA", "FFFFFF", "B4BACE"))
    b = h.skin("F3DCCB", blush="F0B4A8")
    h.eyes("7A5AA8", "2A1650", "D0B4F4", w=0.25, h=0.315, lid=(0.90, 0.08), iw=0.18, ih=0.245, lash=0.08, wing=0.11, el=3)
    h.brows("hair", y=0.42, tilt=0.05, w=0.045, L=0.34)
    h.suit("band", front=-43, side=-29, back=-12, r=1.022, vee=14, folds=0)
    h.suit("robe", front=-44, side=-28, back=-11, r=1.05, vee=22, veew=34, folds=0.014)
    for s in (1, -1):
        h.strap([(s * 66, -31), (s * 40, -38), (s * 18, -52), (s * -3, -68)], 0.07, "band", r=1.072 + s * 0.006, th=0.04, shade=(0.75, 0.6))
    h.belt("band", -68, 0.16, 1.09, 0.06)
    b.ball(S(14, -68, 1.12), (0.085, 0.07, 0.07), "band", None, 14, 10)
    h.strap([(14, -68, 1.13), (10, -78, 1.20), (6, -84, 1.32)], [0.08, 0.12], "band", th=0.03)
    h.strap([(15, -68, 1.13), (26, -76, 1.20), (31, -82, 1.30)], [0.08, 0.12], "band", th=0.03)
    h.cape("robe", [(0.72, -0.80), (0.88, -0.92), (1.02, -1.10), (1.10, -1.22)], 0, 360, None, 0.04, 72, 0.035, 10, 6, s=(0.5, 0.35))
    # the long scarf
    e = table((0, -40), (60, -30), (120, -20), (180, -14))
    P = np.array([S(a, e(a), 1.10) for a in range(0, 361, 8)])
    b.tube(P, [0.085], "scarf", 12, flat=1.35, up=(0, 1, 0.01), lo=0.35, hi=0.95)
    P2 = np.array([S(a, e(a) - 8, 1.12) for a in range(0, 361, 8)])
    b.tube(P2, [0.07], "scarf", 12, flat=1.2, up=(0, 1, 0.01), lo=0.25, hi=0.85)
    for t in ([(0.62, -0.42, -1.02), (0.75, -0.62, -1.22), (0.66, -0.98, -1.34), (0.86, -1.30, -1.50)], [(0.40, -0.40, -1.10), (0.42, -0.72, -1.32), (0.26, -1.02, -1.42), (0.40, -1.25, -1.66)]):
        b.ribbon(t, [0.16, 0.20, 0.24], "scarf", up=(0.3, 0.1, -1), th=0.04, steps=14, shade=(0.6, 0.8))
    h.arms(lambda m, s: m.shell([(0.15, 0.07), (0.22, 0.0), (0.26, -0.14), (0.30, -0.30)], 0, 360, "robe", 0.035, 32, lambda a, k: 0.015 * k * math.sin(math.radians(a * 6)), rows=5))
    h.cuff([(0.31, 0.08), (0.28, 0.20), (0.23, 0.36)], "robe", folds=0.012, trim="band", rows=4)
    h.foot("band", "straw", "band", 0.10, 0.18, strap="robe")
    q = h.part("Hair")
    q.scalp(table((0, 47), (30, 42), (52, 28), (66, 8), (78, -2), (90, 8), (100, -6), (120, -20), (150, -26), (180, -28)), 1.07)
    q.lock(4, 74, 0, -4, 1.13, 0.10, bulge=0.13, bend=0.05)  # the strand between her eyes
    for a, e_, a1, e1, r, w, bd in [(-10, 72, -20, 20, 1.13, 0.13, 0.08), (12, 72, 21, 20, 1.13, 0.13, -0.08), (-22, 70, -36, 15, 1.14, 0.13, 0.08), (24, 70, 37, 15, 1.14, 0.13, -0.08), (-36, 64, -53, 6, 1.15, 0.14, 0.06), (38, 64, 54, 6, 1.15, 0.14, -0.06),
                                    (-52, 54, -68, -18, 1.16, 0.14, 0.05), (52, 54, 68, -18, 1.16, 0.14, -0.05), (-66, 44, -82, -26, 1.19, 0.14, 0.05), (66, 44, 82, -26, 1.19, 0.14, -0.05)]:
        q.lock(a, e_, a1, e1, r, w, bulge=0.11, bend=bd)
    h.mane([(66, 9), (44, 11), (18, 12)], 72, 40, 0.18, 1.18, seed=61, bulge=0.09)
    h.mane([(-6, 11)], 84, 16, 0.15, 1.34, seed=62, p=1.0)
    at = ((1.02, -0.46, 0.62), rot(18, 168, 0))
    h.saya("Gear", "snow", "ice", at, 1.75)
    h.katana("Stow", "snow", "ice", "snow", "ice", "snow", bare=True, at=at, guardf="flower", habaki="ice")
    h.katana("Blade", "snow", "ice", "snow", "ice", "snow", guardf="flower", habaki="ice")
    h.part("Blade").ribbon([(0, 0, -0.62), (0.06, -0.12, -0.90), (-0.05, -0.30, -1.15), (0.10, -0.42, -1.50), (0, -0.62, -1.85)], [0.06, 0.09, 0.10], "scarf", up=(1, 0.3, 0), th=0.018, steps=20, shade=(0.7, 0.8))
    h.arm, h.leg, h.hand = "robe", "robe", "skin"


def bull(m, col, c, R, k=1.0):
    """the Black Bulls' head: horns, face, ring"""
    m.plate(np.array([(-0.06, 0.05), (0.06, 0.05), (0.045, -0.07), (0, -0.105), (-0.045, -0.07)]) * k, 0.03, col, c, R, 0.008, 0.75)
    for s in (-1, 1):
        P = np.array([(s * 0.05, 0.03, 0.0), (s * 0.13, 0.04, 0.0), (s * 0.165, 0.10, 0.0), (s * 0.13, 0.17, 0.0)]) * k
        m.tube(P @ np.asarray(R).T + c, [0.026 * k, 0.022 * k, 0.003], col, 8, 8, lo=0.45, hi=0.95)


def grimoire(m, cover, trim, at, R, k=1.0, leaves=4, page="page"):
    m.at(at, R, k)
    m.box((0, 0, 0), (0.46, 0.60, 0.14), page, None, 0.01, 0.7)
    for z in (-0.085, 0.085):
        m.box((0.01, 0, z), (0.52, 0.66, 0.035), cover, None, 0.012, 0.55)
    m.box((-0.25, 0, 0), (0.04, 0.66, 0.2), cover, None, 0.012, 0.45)
    for z in (-0.107, 0.107):
        f = 1 if z > 0 else -1
        for x in (-0.20, 0.22):
            for y in (-0.28, 0.28):
                m.box((x, y, z), (0.09, 0.09, 0.012), trim, None, 0.01, 0.7)
        for i in range(leaves):  # clover
            a = 45 + i * 360 / leaves if leaves == 4 else 90 + i * 72
            c = np.array([cos(a) * 0.085, sin(a) * 0.085, z])
            heart = np.array([(0, -0.075), (0.06, 0.0), (0.05, 0.05), (0, 0.03), (-0.05, 0.05), (-0.06, 0.0)])
            m.plate(heart, 0.014, trim, c, rot(0, 0, a - 90), 0.004, 0.8)
    m.reset()


@hero
def AntiMagicBoy(h):
    h.col(hair=("9A9A96", "E2E2DE", "55555C"), dark=("5C5C62", "8E8E96"), black=("1E1E22", "42424C", "0A0A0D"), gold=("D9A83A", "FFE792", "8E661A"), tank=("26262C", "484852"), brown=("5A3A26", "80563A"), page=("E8DCC0", "FFF8E4"), iron=("33333A", "74747F", "141418"), edge=("8C8F98", "D8DCE4"), rust=("4A3F3E", "6E6060"))
    b = h.skin("E9BE96")
    h.eyes("3F9450", "123A1C", "A8EAA0", w=0.24, h=0.29, lid=(0.56, 0.36), iw=0.165, ih=0.225, lash=0.08, el=3)
    h.brows("dark", y=0.37, tilt=0.13, w=0.075, L=0.38)
    h.suit("tank", front=-45, side=-33, back=-18, r=1.03, folds=0.012)
    h.belt("brown", -67, 0.14, 1.06, 0.05)
    b.box(S(0, -66, 1.10), (0.17, 0.14, 0.05), "gold", rot(66, 0, 0), 0.02, 0.65)
    lift = lambda az, k: (1 - k) * 0.14 * (1 - cos(az)) / 2
    prof = [(1.03, -0.20), (1.10, -0.36), (1.15, -0.60), (1.20, -0.84), (1.27, -1.04)]
    h.cape("black", prof, 40, 320, None, 0.045, 72, 0.028, 8, 8, lift)
    a = np.arange(40, 321, 5)
    b.ribbon(np.array([(sin(q) * (1.275 + 0.028 * math.sin(math.radians(q * 8))), -1.04, cos(q) * (1.275 + 0.028 * math.sin(math.radians(q * 8)))) for q in a]), 0.07, "gold", th=0.05, shade=(0.6, 0.6))
    for s in (-1, 1):
        P = [np.array([sin(s * 40) * r, y, cos(40) * r]) for r, y in prof]
        b.ribbon(P, 0.075, "gold", up=(sin(s * 40), 0.1, cos(40)), th=0.055, steps=12, shade=(0.7, 0.55))
    P = [np.array([sin(q) * 1.03, -0.19 + lift(q, 0), cos(q) * 1.03]) for q in np.arange(38, 323, 8)]
    b.ribbon(P, 0.15, "black", up=[p * (1, 0, 1) + (0, 0.6, 0) for p in P], th=0.06, shade=(0.8, 0.8))
    bull(b, "gold", np.array([0, -0.66, -1.245]), rot(-7, 180, 0), 1.9)
    h.cuff([(0.165, 0.09), (0.18, 0.13), (0.185, 0.24), (0.175, 0.29)], "brown", rows=4)
    h.foot("black", "brown", "black", 0.32, 0.21, flare=1.05)
    q = h.part("Hair")
    q.scalp(table((0, 46), (30, 42), (52, 28), (66, 10), (78, 4), (90, 14), (100, 2), (120, -14), (150, -22), (180, -22)), 1.06)
    P = np.array([S(a, 39 - 12 * (1 - cos(a)) / 2, 1.115) for a in range(0, 361, 9)])
    q.ribbon(P, 0.24, "black", th=0.06, shade=(0.6, 0.6))
    bull(q, "gold", S(0, 37.5, 1.175), rot(-38, 0, 0), 1.15)
    for a, e, a1, e1, r, w in [(-10, 58, -16, 52, 1.52, 0.16), (10, 58, 14, 54, 1.56, 0.17), (-32, 56, -38, 48, 1.55, 0.17), (32, 56, 38, 48, 1.55, 0.17), (-54, 50, -62, 40, 1.56, 0.17), (54, 50, 62, 40, 1.56, 0.17), (-76, 40, -82, 28, 1.50, 0.17), (76, 40, 82, 28, 1.50, 0.17),
                               (0, 78, -8, 72, 1.60, 0.18), (-60, 72, -66, 64, 1.58, 0.18), (60, 72, 66, 64, 1.58, 0.18), (-96, 24, -102, 10, 1.42, 0.16), (96, 24, 102, 10, 1.42, 0.16)]:
        q.lock(a, e, a1, e1, r, w, r0=0.98, p=1.0, bulge=0.03, full=0.25)
    for a, e, a1, e1, r in [(-22, 58, -26, 50, 1.44), (22, 58, 26, 52, 1.46), (44, 54, 50, 44, 1.46), (-44, 54, -50, 44, 1.46), (90, 50, 96, 40, 1.45), (-90, 50, -96, 40, 1.45)]:
        q.lock(a, e, a1, e1, r, 0.12, "dark", r0=0.98, p=1.0, bulge=0.03, full=0.25)
    for a, a1, e1 in ((-18, -27, 23), (20, 28, 23), (-30, -42, 24), (32, 43, 24)):  # fringe over the band
        q.lock(a, 60, a1, e1, 1.22, 0.10, r0=1.06, bulge=0.12)
    h.mane([(62, 7), (40, 9), (18, 10), (0, 10)], 92, 14, 0.18, 1.38, seed=71, p=1.0)
    grimoire(h.part("Gear"), "black", "gold", S(-66, -48, 1.36), rot(20, -66, 10), 0.75, 5)
    h.col(page2="F4ECD8")
    cleaver(h, "Stow", ((0.66, -1.02, -1.42), rot(0, 0, 34) @ rot(-90, 0, 0) @ rot(0, 0, 90)))
    cleaver(h, "Blade")
    h.span, h.mid = 4.2, 0.1
    h.arm, h.leg, h.hand = "skin", "black", "skin"


def cleaver(h, mesh, at=None):
    """the Armor-Breaking Black Blade: huge, thick, chipped"""
    m = h.part(mesh)
    if at:
        m.at(*at)
    R = np.stack([(0, 0, 1.0), (0, 1.0, 0), (-1.0, 0, 0)], 1)
    o = [(0.0, -0.22), (0.7, -0.24), (0.78, -0.21), (0.86, -0.245), (1.7, -0.25), (1.78, -0.215), (1.85, -0.25), (2.55, -0.24), (2.86, 0.0), (2.55, 0.24), (1.35, 0.25), (1.28, 0.215), (1.2, 0.25), (0.0, 0.22)]
    m.plate(o, 0.12, "iron", (0, 0, 0.16), R, 0.075, 0.5)
    m.plate([(0.1, -0.055), (2.3, -0.05), (2.45, 0), (2.3, 0.05), (0.1, 0.055)], 0.145, "rust", (0, 0, 0.16), R, 0.02, 0.4)
    m.plate([(2.36, -0.235), (2.56, -0.245), (2.875, 0.0), (2.56, 0.245), (2.36, 0.235), (2.62, 0.0)], 0.10, "edge", (0, 0, 0.16), R, 0.03, 0.7)
    m.box((0, 0, 0.12), (0.17, 0.56, 0.12), "edge", None, 0.03, 0.5)
    m.tube([(0, 0, 0.08), (0, 0, -0.66)], [0.062, 0.058], "brown", 12, 5, flat=1.2)
    for i in range(6):
        m.torus((0, 0, 0.0 - i * 0.11), 0.068, 0.018, "black", rot(10, 0, 0), 16, 6)
    m.ball((0, 0, -0.68), (0.095, 0.10, 0.06), "edge", None, 12, 8)
    m.reset()


@hero
def WindProdigy(h):
    h.col(hair=("1C1C22", "50506A", "08080C"), cloak=("F1EEE6", "FFFFFF", "AEABC0"), gold=("C9A44A", "F6DE96", "80601C"), black=("1E1E24", "44444F", "0A0A0D"), brown=("6B4A32", "96694A"), page=("E8DCC0", "FFF8E4"), mint=("A8E0B0", "E8FFEA", "5CA878"), wing=("D4F6E0", "FFFFFF", "8FCFAA"), sskin=("F6E2D2", "FFFFFF"))
    b = h.skin("F0CBA8")
    h.eyes("D4A02A", "5C3604", "FFE88C", w=0.235, h=0.265, lid=(0.42, 0.34), iw=0.15, ih=0.21, lash=0.08, el=2)
    h.brows("hair", y=0.35, tilt=0.10, w=0.055, L=0.40)
    h.suit("black", front=-41, side=-28, back=-12, r=1.03, folds=0.01)
    h.strap([(a, -41 + 0.0032 * a * a) for a in range(-60, 61, 15)], 0.10, "black", r=1.055, th=0.04, steps=20, shade=(0.8, 0.8))
    h.belt("brown", -68, 0.12, 1.06, 0.05)
    lift = lambda az, k: (1 - k) * 0.14 * (1 - cos(az)) / 2
    prof = [(1.03, -0.20), (1.11, -0.36), (1.16, -0.60), (1.21, -0.86), (1.28, -1.10)]
    w = lambda q, k=1: 0.028 * k ** 0.8 * (math.sin(math.radians(q * 8)) + 0.35 * math.sin(math.radians(q * 15.2 + 60)))
    h.cape("cloak", prof, 32, 328, None, 0.045, 72, 0.028, 8, 8, lift)
    b.ribbon(np.array([(sin(q) * (1.285 + w(q)), -1.10, cos(q) * (1.285 + w(q))) for q in np.arange(32, 329, 4)]), 0.075, "gold", th=0.05, shade=(0.6, 0.6))
    for s in (-1, 1):
        P = [np.array([sin(s * 32) * r, y, cos(32) * r]) for r, y in prof]
        b.ribbon(P, 0.08, "gold", up=(sin(s * 32), 0.1, cos(32)), th=0.055, steps=12, shade=(0.7, 0.55))
    P = [np.array([sin(q) * 1.04, -0.19 + lift(q, 0), cos(q) * 1.04]) for q in np.arange(30, 331, 8)]
    b.ribbon(P, 0.17, "cloak", up=[p * (1, 0, 1) + (0, 0.6, 0) for p in P], th=0.06, shade=(0.85, 0.85))
    c = np.array([sin(40) * 1.13, -0.34, cos(40) * 1.13])  # Golden Dawn brooch
    b.gem(c, 0.085, "gold", (sin(40), 0.1, cos(40)), 0.4, 20)
    for i in range(8):
        R = rot(0, 40, 0) @ rot(0, 0, i * 45)
        b.plate([(-0.022, 0.08), (0.022, 0.08), (0, 0.135)], 0.02, "gold", c, R, 0.004, 0.7)
    h.arms(lambda m, s: m.shell([(0.15, 0.07), (0.22, 0.0), (0.23, -0.14), (0.24, -0.28)], 0, 360, "cloak", 0.035, 28, lambda a, k: 0.01 * math.sin(a / 9 + 5 * k), rows=4))
    h.cuff([(0.245, 0.08), (0.24, 0.20), (0.22, 0.36)], "cloak", trim="gold", rows=4)
    h.foot("black", "brown", "black", 0.30, 0.205, flare=1.04, trim="gold")
    q = h.part("Hair")
    q.scalp(table((0, 50), (30, 46), (52, 30), (66, 8), (78, 0), (90, 12), (100, 0), (120, -14), (150, -22), (180, -24)), 1.07)
    # swept over from the viewer's right to the left, covering the edge of one eye
    for a, e, a1, e1, r, w_, bd in [(22, 70, -14, 28, 1.17, 0.16, 0.16), (20, 68, -30, 17, 1.18, 0.17, 0.16), (14, 68, -44, 6, 1.18, 0.17, 0.12), (4, 68, -58, -4, 1.17, 0.16, 0.10), (-30, 60, -72, -14, 1.16, 0.15, 0.06),
                                    (28, 70, 40, 30, 1.18, 0.14, -0.18), (34, 66, 56, 16, 1.17, 0.15, -0.12), (50, 54, 72, -8, 1.15, 0.14, -0.06), (24, 72, 8, 38, 1.18, 0.10, 0.10)]:
        q.lock(a, e, a1, e1, r, w_, bulge=0.12, bend=bd)
    for a, e, a1, e1, r in [(-78, 26, -92, 6, 1.40), (78, 26, 92, 6, 1.40), (-90, 12, -102, -10, 1.36), (90, 12, 102, -10, 1.36)]:
        q.lock(a, e, a1, e1, r, 0.13, p=1.1, bulge=0.05)
    h.mane([(66, 9), (44, 11), (20, 12), (0, 11)], 78, 28, 0.17, 1.21, seed=81, bulge=0.08)
    g = h.part("Gear")
    grimoire(g, "brown", "gold", S(-66, -48, 1.36), rot(20, -66, 10), 0.75, 4)
    windSpirit(g, (1.42, 0.78, 0.28), 0.42)
    h.span, h.mid = 4.1, 0.05
    h.arm, h.leg, h.hand = "cloak", "black", "skin"


def windSpirit(g, at, k):
    """the little wind spirit at his shoulder, a ball like the rest"""
    g.at(at, rot(0, -22, 0), k)
    g.ball((0, 0.35, 0), 0.42, "sskin", None, 24, 16, 0.4, 0.8)
    g.scalp(table((0, 40), (50, 20), (80, -20), (180, -40)), 0.46, "mint", 48, 8, 20, 0.008) if False else None
    for i in range(16):
        a = i * 22.5
        f = abs((a + 180) % 360 - 180)
        L = 0.24 if f < 40 else 0.62
        d = np.array([sin(a), 0, cos(a)])
        g.strand(spline([(0, 0.80, 0), d * 0.34 + (0, 0.66, 0), d * 0.47 + (0, 0.66 - L * 0.6, 0), d * 0.50 + (0, 0.62 - L, 0)], 7), 0.13, "mint", up=d + (0, 0.4, 0), s0=0.45, s1=0.95)
    for s in (-1, 1):
        g.ball((s * 0.15, 0.33, 0.385), (0.05, 0.085, 0.03), "ink", None, 10, 8, 0.1, 0.4)
        g.ball((s * 0.15 - 0.015, 0.365, 0.412), (0.016, 0.022, 0.01), "white", None, 6, 5, 0.9, 1)
        for y, L, t in ((0.0, 0.85, 32), (-0.12, 0.62, -12)):
            o = [(0, 0), (0.25, 0.16), (0.7, 0.20), (1.0, 0.05), (0.72, -0.10), (0.3, -0.10)]
            o = np.array(o) * L * np.array([s, 1])
            g.plate(o, 0.03, "wing", (s * 0.10, y, -0.22), rot(0, s * 24, s * t), 0.012, 0.75)
    g.lathe([(0.30, -0.62), (0.32, -0.60), (0.22, -0.35), (0.13, -0.10), (0.10, 0.0)], "cloak", (0, 0, 0), None, 20, shade=[0.3, 0.5, 0.65, 0.75, 0.6])
    g.reset()


def scouts(h, tie=None):
    """Survey Corps: white shirt, short jacket, leather harness"""
    b = h.part("Body")
    h.suit("shirt", front=-42, side=-28, back=-12, r=1.03, vee=8, folds=0.008)
    lift = lambda az, k: (1 - k) * 0.12 * (1 - cos(az)) / 2
    h.cape("jacket", [(1.02, -0.24), (1.09, -0.40), (1.11, -0.60), (1.08, -0.78)], 30, 330, None, 0.045, 72, 0.014, 9, 7, lift)
    P = [np.array([sin(q) * 1.04, -0.23 + lift(q, 0), cos(q) * 1.04]) for q in np.arange(30, 331, 8)]
    b.ribbon(P, 0.14, "jacket", up=[p * (1, 0, 1) + (0, 0.6, 0) for p in P], th=0.055, shade=(0.8, 0.8))
    for s in (-1, 1):
        b.plate([(0, 0.02), (s * 0.24, 0.12), (s * 0.30, -0.06), (s * 0.17, -0.12), (s * 0.02, -0.38)], 0.04, "jacket", S(s * 27, -31, 1.09), rot(32, s * 27, 0), 0.014, 0.8)
        h.strap([(s * 30, -40, 1.055), (s * 21, -54, 1.06), (s * 14, -68, 1.065)], 0.055, "leather", th=0.03)
        c = np.array([sin(s * 44) * 1.125, -0.58, cos(44) * 1.125])
        b.box(c, (0.20, 0.13, 0.03), "jacket", rot(0, s * 44, 0), 0.01, 0.75)
    h.belt("leather", -57, 0.07, 1.06, 0.035)
    h.belt("leather", -70, 0.12, 1.075, 0.045)
    b.box(S(0, -69, 1.11), (0.15, 0.12, 0.045), "steelb", rot(69, 0, 0), 0.02, 0.7)
    b.wrap(-74, -90, 1.05, "pants", rows=3)
    def sl(m, s):
        m.shell([(0.16, 0.07), (0.225, 0.0), (0.225, -0.14), (0.215, -0.28)], 0, 360, "jacket", 0.035, 28, lambda a, k: 0.01 * math.sin(a / 9 + 5 * k), rows=5)
    h.arms(sl)
    h.cuff([(0.215, 0.07), (0.215, 0.20), (0.205, 0.36)], "jacket", rows=5, folds=0.008, more=lambda m: m.torus((0, 0.12, 0), 0.215, 0.018, "leather", rot(90, 0, 0), 24, 6))
    h.foot("boot", "leather", "boot", 0.36, 0.205, trim="leather", flare=1.05)


def wings(m, c, R, k):
    """the crossed wings of the Survey Corps on a shield"""
    sh = np.array([(-0.20, 0.20), (0.20, 0.20), (0.20, -0.04), (0.12, -0.17), (0, -0.25), (-0.12, -0.17), (-0.20, -0.04)]) * k
    m.plate(sh, 0.02, "steelb", c, R, 0.006, 0.45)
    f = np.asarray(R)[:, 2]
    for s, col, z in ((1, "navyw", 0.014), (-1, "white", 0.022)):
        for i in range(4):
            L = 0.30 - i * 0.045
            o = np.array([(0, 0), (0.06, 0.05), (0.055, L * 0.8), (0.0, L), (-0.02, L * 0.6)]) * k
            o = o * np.array([s, 1])
            m.plate(o, 0.012, col, c + f * z + np.asarray(R) @ np.array([-s * 0.045 * k, -0.15 * k, 0]), np.asarray(R) @ rot(0, 0, -s * (-6 + i * 25)), 0.003, 0.6 - i * 0.06)


@hero
def SpinningCaptain(h):
    h.col(hair=("1C1C21", "50505E", "08080B"), shirt=("F1EFE8", "FFFFFF", "AAA8BC"), jacket=("A68A5B", "CDB07C", "664E2E"), leather=("4A3526", "775640", "241710"), pants="EDEAE2", boot=("4A3020", "74503A", "241610"), cape=("3E5236", "648058", "1C2A18"), steelb=("9AA2AC", "E0E6EC", "565E6A"), navyw=("2E4878", "5474AC"), blade=("C5CBD1", "FFFFFF", "7E8894"), bagc=("A88E86", "BCA49C"), box=("7E8590", "C4CAD4", "454C58"))
    b = h.skin("EBD3BE")
    h.eyes("7C838A", "23272E", "D8E0E8", w=0.225, h=0.225, lid=(0.18, 0.40), iw=0.12, ih=0.175, lash=0.08, el=1, bag="bagc")
    h.brows("hair", y=0.27, tilt=0.12, w=0.045, L=0.44, arch=0.0)
    scouts(h)
    # cravat
    P = [S(a, -39 + 0.003 * a * a, 1.06) for a in range(-60, 61, 10)]
    b.tube(P, [0.055, 0.075, 0.055], "shirt", 10, 20, flat=1.2, lo=0.35, hi=0.95)
    b.ball(S(0, -42, 1.10), (0.075, 0.06, 0.06), "shirt", None, 14, 10, 0.4, 0.95)
    for t, w in ((-9, 0.13), (8, 0.14), (0, 0.16)):
        b.ribbon([S(t * 0.2, -43, 1.11), S(t * 0.7, -51, 1.12), S(t, -61, 1.12)], [0.07, w], "shirt", th=0.035, steps=8, shade=(0.6, 0.85))
    lift = lambda az, k: (1 - k) * 0.12 * (1 - cos(az)) / 2
    h.cape("cape", [(1.08, -0.14), (1.18, -0.28), (1.24, -0.56), (1.29, -0.88), (1.38, -1.16)], 70, 290, None, 0.04, 66, 0.045, 9, 9, lift)
    P = [np.array([sin(q) * 1.10, -0.15 + lift(q, 0), cos(q) * 1.10]) for q in np.arange(66, 295, 8)]
    b.ribbon(P, 0.17, "cape", up=[p * (1, 0, 1) + (0, 0.7, 0) for p in P], th=0.07, shade=(0.85, 0.85))
    for s in (-1, 1):
        b.ribbon([S(s * 68, -8, 1.17), S(s * 48, -19, 1.18), S(s * 31, -30, 1.17)], [0.14, 0.06], "cape", th=0.05, steps=8, shade=(0.75, 0.6))
    wings(b, np.array([0, -0.52, -1.285]), rot(-6, 180, 0), 1.45)
    g = h.part("Gear")  # vertical manoeuvring gear: blade boxes and gas
    for s in (-1, 1):
        R = rot(0, s * 78, 0) @ rot(0, 0, 0)
        g.at((s * 1.20, -0.86, 0.02), rot(14, 0, s * -10))
        g.box((0, 0, 0), (0.17, 0.26, 0.74), "box", None, 0.03, 0.5)
        g.box((s * 0.09, 0, 0), (0.02, 0.15, 0.60), "steelb", None, 0.01, 0.75)
        for i in range(5):
            g.box((0, 0.135 if False else (-0.09 + i * 0.045), 0.385), (0.10, 0.018, 0.05), "blade", None, 0.004, 0.75)
        g.tube([(0, 0.19, 0.32), (0, 0.19, -0.36)], [0.075, 0.075], "steelb", 14, lo=0.3, hi=0.95)
        g.ball((0, 0.19, 0.33), (0.073, 0.073, 0.05), "steelb", None, 12, 8)
        g.reset()
    h.belt("leather", -62, 0.06, 1.13, 0.04, 60, 300)
    q = h.part("Hair")
    q.scalp(table((0, 52), (30, 48), (52, 34), (66, 16), (78, 8), (90, 16), (100, 6), (120, -6), (150, -14), (180, -16)), 1.03, amp=0.004, s0=0.4, s1=0.35)  # the undercut
    for a, e, a1, e1, r, w, bd in [(3, 76, -20, 28, 1.17, 0.14, 0.24), (2, 76, -36, 21, 1.18, 0.16, 0.20), (-2, 74, -51, 14, 1.18, 0.16, 0.14), (-8, 72, -66, 12, 1.17, 0.16, 0.10),
                                   (8, 76, 22, 30, 1.17, 0.14, -0.24), (10, 76, 38, 21, 1.18, 0.16, -0.20), (14, 74, 53, 14, 1.18, 0.16, -0.14), (20, 72, 68, 12, 1.17, 0.16, -0.10), (6, 78, 4, 40, 1.19, 0.08, 0.1)]:
        q.lock(a, e, a1, e1, r, w, bulge=0.13, bend=bd)
    h.mane([(76, 9), (54, 13)], 66, 36, 0.19, 1.13, seed=91, bulge=0.11)
    cableHook(h, "Blade")
    h.span, h.mid = 4.1, 0.0
    h.arm, h.leg, h.hand = "jacket", "pants", "skin"


def cableHook(h, mesh):
    """thin snapped-edge blade on a trigger grip"""
    m = h.part(mesh)
    R = np.stack([(0, 0, 1.0), (0, 1.0, 0), (-1.0, 0, 0)], 1)
    m.plate([(0.1, -0.085), (2.30, -0.085), (2.52, 0.06), (0.1, 0.06)], 0.022, "blade", (0, 0, 0), R, 0.008, 0.6)
    m.plate([(0.1, -0.09), (2.31, -0.09), (2.40, -0.035), (0.1, -0.05)], 0.028, "blade", (0, 0, 0), R, 0.010, 0.95)
    for i in range(6):
        z = 0.45 + i * 0.33
        m.tube([(0, -0.085, z - 0.07), (0, 0.06, z + 0.07)], [0.0135, 0.0135], "steelb", 5, lo=0.1, hi=0.3)
    m.box((0, -0.01, 0.06), (0.10, 0.22, 0.14), "steelb", None, 0.02, 0.5)
    m.tube([(0, -0.02, 0.0), (0, -0.05, -0.42)], [0.058, 0.055], "leather", 12, 5, flat=1.35)
    for i in range(3):
        m.torus((0, -0.12, -0.06 - i * 0.09), 0.045, 0.013, "steelb", rot(0, 90, 0), 14, 6)


@hero
def WallBreaker(h):
    h.col(hair=("4A3326", "8A6248", "20120C"), shirt=("F1EFE8", "FFFFFF", "AAA8BC"), jacket=("A68A5B", "CDB07C", "664E2E"), leather=("4A3526", "775640", "241710"), pants="EDEAE2", boot=("4A3020", "74503A", "241610"), steelb=("9AA2AC", "E0E6EC", "565E6A"), navyw=("2E4878", "5474AC"), gold=("C9A03A", "FFE792", "80601C"))
    b = h.skin("E8BE98")
    h.eyes("2FA088", "0C3A36", "9CF0D8", w=0.235, h=0.275, lid=(0.46, 0.42), iw=0.155, ih=0.215, lash=0.085, el=3)
    h.brows("hair", y=0.35, tilt=0.15, w=0.08, L=0.42, arch=0.0)
    scouts(h)
    wings(b, np.array([0, -0.50, -1.14]), rot(2, 180, 0), 1.25)
    # the basement key on its cord
    for s in (-1, 1):
        b.tube([S(s * 34, -34, 1.07), S(s * 15, -45, 1.085), S(0, -51, 1.10)], [0.011, 0.011], "leather", 6, 10)
    c = S(0, -55, 1.12)
    R = rot(55, 0, 0)
    b.torus(c, 0.05, 0.016, "gold", R, 16, 8)
    b.box(c + R @ (0, -0.13, 0), (0.028, 0.17, 0.028), "gold", R, 0.006, 0.7)
    for y in (-0.17, -0.205):
        b.box(c + R @ (0.035, y, 0), (0.06, 0.02, 0.026), "gold", R, 0.005, 0.7)
    q = h.part("Hair")
    q.scalp(table((0, 52), (30, 46), (52, 30), (66, 8), (78, -6), (90, -14), (120, -24), (150, -30), (180, -32)), 1.07)
    for a, e, a1, e1, r, w, bd in [(5, 74, -13, 26, 1.17, 0.12, 0.22), (2, 74, -30, 16, 1.18, 0.15, 0.18), (-4, 72, -48, 2, 1.19, 0.16, 0.12), (-14, 70, -62, -18, 1.18, 0.16, 0.08), (-34, 62, -73, -36, 1.17, 0.16, 0.05),
                                   (9, 74, 18, 28, 1.17, 0.12, -0.22), (12, 74, 33, 16, 1.18, 0.15, -0.18), (18, 72, 50, 2, 1.19, 0.16, -0.12), (28, 70, 63, -18, 1.18, 0.16, -0.08), (44, 62, 74, -36, 1.17, 0.16, -0.05)]:
        q.lock(a, e, a1, e1, r, w, bulge=0.12, bend=bd)
    h.mane([(68, 9), (46, 11), (20, 12), (-4, 12)], 72, 44, 0.18, 1.19, seed=101, bulge=0.09, dr=0.015)
    h.arm, h.leg, h.hand = "jacket", "pants", "skin"


@hero
def SpikyAngler(h):
    h.col(hair=("1E2620", "4E6A54", "0A100C"), jacket=("3E8E41", "72C674", "1C5426"), tank="F4F1E8", yel=("F2C23A", "FFE68A"), trim=("E8752A", "F8A05C"), brown=("6B4326", "9A6A42"), line="E8EAF0", wood=("8A5A32", "B98352"), iron=("8A909A", "D0D6DE"))
    b = h.skin("E3B184", blush="E8946E")
    h.eyes("A8702A", "3E1E08", "F2C070", w=0.25, h=0.31, lid=(0.94, 0.02), iw=0.185, ih=0.245, lash=0.075, el=4)
    h.brows("hair", y=0.42, tilt=0.12, w=0.085, L=0.34, arch=0.02)
    h.suit("tank", front=-44, side=-30, back=-14, r=1.025, vee=4, folds=0.006)
    lift = lambda az, k: (1 - k) * 0.12 * (1 - cos(az)) / 2
    prof = [(1.02, -0.26), (1.08, -0.42), (1.10, -0.62), (1.07, -0.82)]
    h.cape("jacket", prof, 20, 340, None, 0.045, 72, 0.014, 9, 7, lift)
    for s in (-1, 1):
        b.ribbon([np.array([sin(s * 20) * r, y, cos(20) * r]) for r, y in prof], 0.065, "yel", up=(sin(s * 20), 0.1, cos(20)), th=0.055, steps=12, shade=(0.7, 0.55))
        b.plate([(0, 0.02), (s * 0.24, 0.14), (s * 0.32, -0.04), (s * 0.18, -0.13), (s * 0.02, -0.30)], 0.04, "jacket", S(s * 24, -30, 1.09), rot(30, s * 24, 0), 0.014, 0.85)
        h.button(s * 38, -44, 0.04, "trim", 1.11)
    b.ribbon(np.array([(sin(q) * 1.095, -0.80, cos(q) * 1.095) for q in np.arange(20, 341, 8)]), 0.075, "trim", th=0.05, shade=(0.6, 0.6))
    P = [np.array([sin(q) * 1.03, -0.25 + lift(q, 0), cos(q) * 1.03]) for q in np.arange(24, 337, 8)]
    b.ribbon(P, 0.13, "jacket", up=[p * (1, 0, 1) + (0, 0.6, 0) for p in P], th=0.055, shade=(0.85, 0.85))
    b.wrap(-66, -90, 1.045, "jacket", rows=4, s0=0.5, s1=0.3)
    h.arms(lambda m, s: (m.shell([(0.16, 0.07), (0.235, 0.0), (0.245, -0.12), (0.25, -0.20)], 0, 360, "jacket", 0.04, 28, rows=4), m.torus((0, -0.20, 0), 0.235, 0.026, "trim", rot(90, 0, 0), 26, 8)))
    h.foot("jacket", "yel", "jacket", 0.34, 0.21, trim="yel", flare=1.06, laces="yel")
    q = h.part("Hair")
    q.scalp(table((0, 46), (14, 50), (30, 44), (52, 30), (66, 12), (78, 4), (90, 14), (100, 2), (120, -14), (150, -20), (180, -20)), 1.06)
    Z = lambda x, y, z: np.array([x, y, z])
    for a, e, t, w in [(0, 58, Z(0.05, 2.10, 0.30), 0.27), (-24, 58, Z(-0.55, 2.05, 0.25), 0.26), (26, 58, Z(0.62, 2.02, 0.25), 0.26), (-48, 52, Z(-1.08, 1.80, 0.12), 0.25), (50, 52, Z(1.12, 1.76, 0.12), 0.25), (-72, 40, Z(-1.48, 1.34, 0.0), 0.24), (72, 40, Z(1.50, 1.30, 0.0), 0.24),
                       (-90, 24, Z(-1.58, 0.82, -0.18), 0.22), (90, 24, Z(1.58, 0.80, -0.18), 0.22), (-100, 6, Z(-1.42, 0.35, -0.40), 0.19), (100, 6, Z(1.42, 0.35, -0.40), 0.19), (180, 76, Z(0, 2.12, -0.45), 0.29), (-130, 58, Z(-0.80, 1.85, -0.75), 0.27), (130, 58, Z(0.80, 1.85, -0.75), 0.27),
                       (-14, 74, Z(-0.28, 2.18, -0.05), 0.25), (16, 74, Z(0.34, 2.16, -0.05), 0.25)]:
        q.spike(a, e, t, w, full=0.28, th=0.5, up=S(a, e) + (0, 0.1, 0.9), tipcol=None)
    for a, a1, e1 in ((-16, -22, 32), (-2, 0, 30), (14, 20, 32), (-34, -44, 26), (34, 44, 26)):
        q.lock(a, 60, a1, e1, 1.12, 0.11, bulge=0.08)
    for s in (-1, 1):
        q.lock(s * 56, 44, s * 70, -2, 1.10, 0.11, bulge=0.06)
    h.mane([(48, 6), (28, 8), (8, 9)], 96, 12, 0.22, 1.42, seed=111, p=1.0)
    m = h.part("Stow")  # fishing rod
    m.at((-0.78, -1.05, -1.20), rot(0, 0, -32) @ rot(-90, 0, 0))
    rod(m)
    m.reset()
    rod(h.part("Blade"))
    h.nomouth = False
    h.span, h.mid = 4.4, 0.3
    h.arm, h.leg, h.hand = "skin", "skin", "skin"


def rod(m):
    m.tube([(0, 0, -0.55), (0, 0, 0.35)], [0.062, 0.05], "brown", 12, 5)
    for z in (-0.5, -0.2, 0.1, 0.32):
        m.torus((0, 0, z), 0.058, 0.016, "yel", None, 16, 6)
    C = spline([(0, 0, 0.3), (0, 0, 1.4), (0, 0.10, 2.4), (0, 0.32, 3.1)], 14)
    m.tube(C, [0.036, 0.024, 0.010], "wood", 10, lo=0.35, hi=0.9)
    for i in (4, 8, 11, 14):
        m.torus(C[i] - (0, 0.04, 0), 0.03, 0.008, "iron", None, 12, 6)
    m.tube([(-0.09, -0.10, 0.14), (0.09, -0.10, 0.14)], [0.085, 0.085], "iron", 16)
    m.tube([C[-1], C[-1] + (0, -0.55, -0.1), (0, -0.10, 1.2), (0, -0.09, 0.2)], [0.006, 0.006], "line", 5, 14)
    m.ball(C[-1] + (0, -0.55, -0.1), (0.045, 0.06, 0.045), "trim", None, 10, 8)


@hero
def SilverAssassin(h):
    h.col(hair=("DDE1EC", "FFFFFF", "8C96B4"), shade2=("B4BDD2", "E0E6F2", "76809C"), purple=("3B2A5C", "69529A", "1A1030"), under=("E9E8F2", "FFFFFF"), short=("BFC3C9", "E8EBF0", "7E8490"), blue=("2F5FA8", "6A98DC", "16305E"), brow=("8A93AC", "B4BCD0"), silver=("C2C9D4", "FFFFFF", "6E7788"))
    b = h.skin("F2DCCB")
    h.eyes("2F6FC8", "0A2050", "A4D4FF", w=0.24, h=0.275, lid=(0.42, 0.46), iw=0.165, ih=0.225, lash=0.08, wing=0.08, el=3, pupil=(0.30, 0.66), slit=True)
    h.brows("brow", y=0.36, tilt=0.12, w=0.055, L=0.38)
    h.suit("purple", front=-41, side=-28, back=-10, r=1.045, folds=0.014)
    P = np.array([S(a, table((0, -40), (60, -29), (120, -19), (180, -11))(a), 1.06) for a in range(0, 361, 8)])
    b.tube(P, [0.075], "purple", 12, flat=1.3, up=(0, 1, 0.01), lo=0.35, hi=0.95)
    P = np.array([S(a, table((0, -45), (60, -34), (120, -24), (180, -16))(a), 1.065) for a in range(0, 361, 8)])
    b.tube(P, [0.055], "purple", 12, flat=1.2, up=(0, 1, 0.01), lo=0.25, hi=0.8)
    b.wrap(-61, -90, 1.068, "short", rows=5, s0=0.7, s1=0.45)
    h.arms(lambda m, s: m.shell([(0.16, 0.07), (0.225, 0.0), (0.225, -0.14), (0.225, -0.28)], 0, 360, "purple", 0.035, 28, lambda a, k: 0.01 * math.sin(a / 9 + 5 * k), rows=5))
    h.cuff([(0.235, 0.08), (0.23, 0.20), (0.215, 0.36)], "purple", rows=5, folds=0.01, trim="purple")
    h.foot("blue", "white", "blue", 0.12, 0.185, laces="white", toe="white")
    q = h.part("Hair")
    q.scalp(table((0, 46), (30, 42), (52, 28), (66, 8), (78, 0), (90, 12), (100, 0), (120, -16), (150, -24), (180, -24)), 1.07)
    for a, e, a1, e1, r, w, bd in [(-4, 70, -9, 20, 1.18, 0.15, 0.10), (10, 70, 13, 23, 1.19, 0.14, -0.12), (-18, 68, -30, 19, 1.19, 0.15, 0.12), (24, 68, 33, 19, 1.19, 0.15, -0.12), (-34, 62, -50, 12, 1.20, 0.15, 0.1), (38, 62, 51, 12, 1.20, 0.15, -0.1),
                                   (-54, 48, -68, -10, 1.18, 0.14, 0.06), (54, 48, 68, -10, 1.18, 0.14, -0.06)]:
        q.lock(a, e, a1, e1, r, w, bulge=0.12, bend=bd)
    g = np.random.default_rng(5)
    for a, e, a1, e1, r in [(0, 78, -14, 68, 1.52), (30, 72, 40, 60, 1.58), (-32, 72, -44, 58, 1.60), (-60, 58, -70, 44, 1.62), (60, 58, 72, 42, 1.60), (-80, 42, -88, 26, 1.62), (80, 42, 88, 24, 1.62), (-92, 24, -99, 6, 1.54), (92, 24, 99, 6, 1.54), (-102, 8, -110, -12, 1.42), (102, 8, 110, -12, 1.42), (90, 76, 110, 66, 1.56), (-90, 76, -110, 66, 1.56)]:
        q.lock(a, e, a1, e1, r, 0.185, r0=0.98, p=1.0, bulge=0.05, full=0.28)
        q.lock(a + 9, e - 5, a1 + 13, e1 - 7, r - 0.14, 0.13, "shade2", r0=0.98, p=1.0, bulge=0.04, full=0.28)
    h.mane([(60, 8), (38, 10), (16, 11), (-4, 11)], 92, 16, 0.18, 1.42, seed=121, p=1.0, jit=10)
    m = h.part("Blade")  # yo-yo
    yoyo(m)
    h.span, h.mid = 4.2, 0.15
    h.arm, h.leg, h.hand = "purple", "short", "skin"


def yoyo(m, z=1.15):
    m.tube([(0, 0, 0.1), (0, 0, z)], [0.012, 0.012], "silver", 6)
    for s in (-1, 1):
        m.lathe([(0.05, 0.02), (0.27, 0.035), (0.30, 0.07), (0.28, 0.12), (0.15, 0.15), (0.02, 0.155)], "silver", (0, 0, z + 0.2), rot(0, 0, 90 * s), 32, shade=[0.2, 0.3, 0.6, 0.9, 0.7, 0.95])
        m.torus((s * -0.145, 0, z + 0.2), 0.15, 0.014, "blue", rot(0, 90, 0), 24, 6)


@hero
def ShadowSovereign(h):
    h.col(hair=("17171C", "4E4E66", "060608"), coat=("1A1A1F", "40404E", "08080B"), shirt=("26262E", "4A4A58"), violet=("8E5CFF", "C8AEFF", "4A2AA8"), steel=("C4C4D8", "FFFFFF", "6E6C8C"), black=("1E1E24", "44444F"), grip=("2A2430", "544A62"), silver="B8BEC8")
    b = h.skin("EEDBCB")
    h.eyes("6A64A0", "17142C", "CFC0FF", w=0.23, h=0.24, lid=(0.28, 0.44), iw=0.13, ih=0.185, lash=0.085, el=2)
    h.brows("hair", y=0.31, tilt=0.13, w=0.065, L=0.44, arch=0.0)
    h.suit("shirt", front=-41, side=-28, back=-12, r=1.03, folds=0.01)
    h.belt("black", -68, 0.10, 1.05)
    b.box(S(0, -67, 1.08), (0.13, 0.10, 0.04), "silver", rot(67, 0, 0), 0.015, 0.65)
    lift = lambda az, k: (1 - k) * 0.12 * (1 - cos(az)) / 2
    h.cape("coat", [(1.02, -0.24), (1.09, -0.38), (1.13, -0.62), (1.18, -0.90), (1.27, -1.24)], 26, 334, None, 0.045, 72, 0.03, 8, 9, lift)
    h.cape("coat", [(1.24, 0.05), (1.15, -0.10), (1.04, -0.28)], 46, 314, None, 0.05, 60, 0.0, 1, 4, lambda az, k: (1 - k) * 0.10 * (1 - cos(az)) / 2, s=(0.95, 0.5))
    for s in (-1, 1):
        b.plate([(0, 0), (s * 0.28, 0.14), (s * 0.40, -0.04), (s * 0.24, -0.15), (s * 0.02, -0.50)], 0.045, "coat", S(s * 27, -27, 1.10), rot(28, s * 27, 0), 0.015, 0.95)
        P = [np.array([sin(s * 26) * r, y, cos(26) * r]) for r, y in [(1.09, -0.38), (1.13, -0.62), (1.18, -0.90), (1.27, -1.24)]]
        b.ribbon(P, 0.022, "violet", up=(sin(s * 26), 0.1, cos(26)), th=0.06, steps=10, shade=(0.6, 0.4))
    h.arms(lambda m, s: m.shell([(0.16, 0.07), (0.235, 0.0), (0.235, -0.14), (0.225, -0.28)], 0, 360, "coat", 0.04, 28, rows=4))
    h.cuff([(0.225, 0.07), (0.225, 0.20), (0.21, 0.36)], "coat", rows=4, trim="coat")
    h.foot("black", "black", "black", 0.30, 0.205, flare=1.05, trim="silver")
    q = h.part("Hair")
    q.scalp(table((0, 48), (30, 44), (52, 30), (66, 10), (78, 2), (90, 14), (100, 2), (120, -14), (150, -22), (180, -24)), 1.07)
    for a, e, a1, e1, r, w, bd in [(6, 74, -8, 20, 1.17, 0.14, 0.16), (2, 74, -24, 15, 1.18, 0.15, 0.16), (-6, 72, -40, 13, 1.18, 0.15, 0.12), (-22, 66, -56, 6, 1.17, 0.15, 0.08), (-46, 56, -70, -8, 1.15, 0.14, 0.05),
                                   (12, 74, 14, 26, 1.18, 0.13, -0.18), (18, 74, 32, 16, 1.18, 0.15, -0.14), (28, 70, 48, 12, 1.18, 0.15, -0.1), (42, 60, 62, 2, 1.16, 0.15, -0.08), (54, 50, 73, -10, 1.14, 0.13, -0.05), (10, 74, 3, 33, 1.20, 0.09, 0.1)]:
        q.lock(a, e, a1, e1, r, w, bulge=0.13, bend=bd)
    for a, e, a1, e1, r in [(-20, 82, -40, 72, 1.32), (30, 80, 52, 70, 1.34), (-78, 44, -88, 26, 1.32), (78, 44, 88, 26, 1.32)]:
        q.lock(a, e, a1, e1, r, 0.15, p=1.1, bulge=0.06)
    h.mane([(66, 9), (44, 11), (22, 12), (2, 11)], 78, 26, 0.17, 1.24, seed=131, p=1.1)
    dagger(h, "Blade")
    h.span, h.mid = 4.0, 0.0
    h.arm, h.leg, h.hand = "coat", "coat", "skin"


def dagger(h, mesh, at=None):
    m = h.part(mesh)
    if at:
        m.at(*at)
    R = np.stack([(0, 0, 1.0), (0, 1.0, 0), (-1.0, 0, 0)], 1)
    top = [(0.10, 0.09), (0.5, 0.10), (1.0, 0.03), (1.45, -0.14), (1.72, -0.34)]
    bot = [(1.35, -0.30), (0.95, -0.18), (0.62, -0.115), (0.56, -0.15), (0.48, -0.10), (0.10, -0.09)]
    m.plate(bot[::-1] + top[::-1], 0.07, "steel", (0, 0, 0), R, 0.032, 0.6)
    m.plate([(0.16, 0.0), (0.6, 0.012), (1.02, -0.07), (1.35, -0.21), (0.98, -0.10), (0.6, -0.022)], 0.085, "violet", (0, 0, 0), R, 0.01, 0.7)
    m.plate([(-0.10, -0.16), (0.02, -0.10), (0.06, 0.0), (0.02, 0.12), (-0.08, 0.20), (-0.02, 0.05), (-0.02, -0.05)], 0.10, "grip", (0, 0, 0.10), R, 0.02, 0.8)
    m.tube([(0, 0, 0.08), (0, -0.02, -0.38)], [0.052, 0.05], "grip", 12, 5, flat=1.25)
    for i in range(4):
        m.torus((0, -0.004 * i, -0.02 - i * 0.09), 0.058, 0.013, "violet", rot(14, 0, 0), 14, 6)
    m.gem((0, -0.02, -0.38), 0.05, "violet", (0, 0, -1), 0.8, 12)
    m.reset()


@hero
def GoldenDancer(h):
    h.col(hair=("E8C86A", "FFF2B8", "9C7828"), armor=("ECEAE4", "FFFFFF", "A8A6BA"), gold=("D9A83A", "FFE792", "8E661A"), black=("22222A", "484856", "0C0C10"), steel=("D0D8E0", "FFFFFF", "7C8694"), gem2=("5CA8F0", "D0ECFF", "2458A0"), brow=("A8802E", "C8A450"))
    b = h.skin("F3DECF", blush="F2B4A4")
    h.eyes("D9962A", "5A3006", "FFE494", w=0.245, h=0.30, lid=(0.74, 0.18), iw=0.17, ih=0.235, lash=0.085, wing=0.12, el=3)
    h.brows("brow", y=0.40, tilt=0.08, w=0.045, L=0.36)
    h.suit("black", front=-40, side=-27, back=-10, r=1.022, folds=0.006)
    h.suit("armor", front=-46, side=-34, back=-18, r=1.075, folds=0)
    f = table((0, -46), (60, -37), (100, -31), (180, -18))
    h.strap([(a, f(a) + 0.5) for a in range(-180, 181, 12)], 0.05, "gold", r=1.088, th=0.035, steps=60, shade=(0.65, 0.65))
    b.stroke([(-0.17, 0.12), (0, -0.06), (0.17, 0.12)], [0.05, 0.075, 0.05], 1.09, "gold", 10, az=0, el=-56, shade=0.7)
    b.gem(S(0, -53, 1.09), 0.055, "gem2", S(0, -48), 0.7)
    for s in (-1, 1):
        h.strap([(s * 14, -52), (s * 30, -56), (s * 50, -50), (s * 70, -40)], 0.018, "gold", r=1.082, th=0.018, shade=(0.6, 0.5))
        b.at((s * 0.92, -0.07, 0.0), rot(0, 0, s * 34))
        k = np.linspace(0, 1, 7)
        for j, (y, z) in enumerate(((0.0, 1.0), (-0.13, 0.92))):
            b.shell([((0.06 + 0.30 * math.sin(q * 1.5)) * z, 0.17 - 0.26 * q ** 1.8 + y) for q in k], 0, 360, "armor", 0.04, 32, shade=np.linspace(0.9, 0.5, 7))
            b.torus((0, -0.09 + y, 0), 0.352 * z, 0.022, "gold", rot(90, 0, 0), 32, 8)
        b.ball((0, 0.16, 0), (0.075, 0.03, 0.075), "gold", None, 14, 8)
        b.reset()
    h.belt("gold", -70, 0.09, 1.09, 0.05)
    # plated skirt, open in front
    for i in range(9):
        a = 38 + i * 35.5
        o = [(-0.27, 0.0), (0.27, 0.0), (0.33, -0.34), (0.0, -0.46), (-0.33, -0.34)]
        R = rot(-22, a, 0)
        c = np.array([sin(a) * 0.80, -0.78, cos(a) * 0.80])
        b.plate(o, 0.05, "armor", c, R, 0.02, 0.55 + 0.1 * (i % 2))
        b.ribbon([c + R @ np.array(p) for p in ((-0.32, -0.33, 0.03), (0.0, -0.445, 0.03), (0.32, -0.33, 0.03))], 0.045, "gold", up=R[:, 2], th=0.03, shade=(0.6, 0.6))
    def g(m):
        m.torus((0, 0.36, 0), 0.215, 0.022, "gold", rot(90, 0, 0), 26, 8)
        m.plate([(-0.10, 0.10), (0.10, 0.10), (0.13, 0.30), (0, 0.42), (-0.13, 0.30)], 0.03, "armor", (0, 0, 0.21), None, 0.01, 0.8)
    h.cuff([(0.195, 0.07), (0.205, 0.16), (0.215, 0.34)], "armor", rows=4, trim="gold", more=g)
    h.foot("armor", "gold", "armor", 0.36, 0.205, trim="gold", flare=1.06)
    q = h.part("Hair")
    q.scalp(table((0, 48), (30, 44), (52, 30), (66, 10), (78, 2), (90, 14), (100, 2), (120, -10), (150, -16), (180, -18)), 1.055, swirl=0)
    for a, e, a1, e1, r, w, bd in [(6, 74, -6, 23, 1.14, 0.12, 0.14), (2, 74, -20, 19, 1.15, 0.14, 0.14), (-6, 72, -36, 15, 1.15, 0.14, 0.12), (-24, 66, -54, 4, 1.15, 0.14, 0.08), (12, 74, 14, 26, 1.14, 0.12, -0.14), (18, 74, 30, 18, 1.15, 0.14, -0.14), (30, 70, 44, 14, 1.15, 0.14, -0.1), (42, 62, 57, 2, 1.15, 0.14, -0.08),
                                   (-54, 50, -69, -38, 1.12, 0.12, 0.06), (54, 50, 69, -38, 1.12, 0.12, -0.06)]:
        q.lock(a, e, a1, e1, r, w, bulge=0.11, bend=bd)
    for i in range(14):
        a = 80 + i * (200 / 13)
        q.lock(a, -8 if 100 < a < 260 else 12, 180, 66, 1.12, 0.12, bulge=0.06, p=1.0, base=0.9, s0=0.35, s1=0.6)
    tie = S(180, 66, 1.12)
    q.torus(tie, 0.13, 0.05, "gold", rot(-28, 0, 0) @ rot(90, 0, 0), 20, 8)
    for x, y, z, w in ((0, -0.45, -1.62, 0.23), (-0.24, -0.30, -1.52, 0.20), (0.24, -0.30, -1.52, 0.20), (-0.12, -0.75, -1.50, 0.19), (0.14, -0.80, -1.50, 0.19), (0.0, -0.15, -1.72, 0.2), (0.34, 0.25, -1.42, 0.13), (-0.34, 0.22, -1.42, 0.13)):
        q.strand(spline([tie, tie + (x * 0.6, 0.36, -0.24), tie + (x * 1.3, 0.16, -0.78), (x * 1.2, 0.1 + y * 0.3, -1.52), (x, y - 0.25, z)], 14), w, "hair", up=(0, 0.35, -1), th=0.5)
    longsword(h, "Stow", ((1.02, -0.42, 0.55), rot(26, 172, 0)), True)
    longsword(h, "Blade")
    h.span, h.mid = 4.2, 0.15
    h.arm, h.leg, h.hand = "black", "black", "skin"


def longsword(h, mesh, at=None, sheathed=False):
    m = h.part(mesh)
    if at:
        m.at(*at)
    R = np.stack([(0, 0, 1.0), (0, 1.0, 0), (-1.0, 0, 0)], 1)
    if sheathed:
        m.plate([(0.1, -0.11), (1.75, -0.09), (1.95, 0), (1.75, 0.09), (0.1, 0.11)], 0.12, "armor", (0, 0, 0), R, 0.035, 0.6)
        m.plate([(1.55, -0.10), (1.77, -0.095), (1.98, 0), (1.77, 0.095), (1.55, 0.10)], 0.13, "gold", (0, 0, 0), R, 0.03, 0.6)
        m.plate([(0.1, -0.12), (0.3, -0.12), (0.38, 0), (0.3, 0.12), (0.1, 0.12)], 0.13, "gold", (0, 0, 0), R, 0.03, 0.6)
    else:
        m.plate([(0.1, -0.095), (2.35, -0.07), (2.72, 0), (2.35, 0.07), (0.1, 0.095)], 0.055, "steel", (0, 0, 0), R, 0.05, 0.72)
        m.plate([(0.15, -0.02), (1.9, -0.012), (2.0, 0), (1.9, 0.012), (0.15, 0.02)], 0.062, "gold", (0, 0, 0), R, 0.006, 0.6)
    m.plate([(-0.03, -0.34), (0.06, -0.36), (0.10, -0.08), (0.16, 0), (0.10, 0.08), (0.06, 0.36), (-0.03, 0.34), (-0.06, 0)], 0.10, "gold", (0, 0, 0.04), R, 0.025, 0.65)
    m.gem((0.05, 0, 0.09), 0.05, "gem2", (1, 0, 0), 0.6, 12)
    m.gem((-0.05, 0, 0.09), 0.05, "gem2", (-1, 0, 0), 0.6, 12)
    m.tube([(0, 0, 0.02), (0, 0, -0.52)], [0.055, 0.048], "armor", 12, 5, flat=1.2, lo=0.4, hi=0.95)
    for i in range(4):
        m.torus((0, 0, -0.08 - i * 0.11), 0.056, 0.011, "gold", rot(14, 0, 0), 14, 6)
    m.ball((0, 0, -0.56), (0.075, 0.08, 0.065), "gold", None, 14, 10)
    m.reset()


def make(name):
    h = Hero(name)
    HEROES[name](h)
    return name, h.save()


if __name__ == "__main__":
    who = sys.argv[1:] or list(HEROES)
    with ProcessPoolExecutor(min(max(2, (os.cpu_count() or 4) - 2), 6, len(who))) as ex:
        for n, t in ex.map(make, who):
            print(n, sum(t.values()), t)
