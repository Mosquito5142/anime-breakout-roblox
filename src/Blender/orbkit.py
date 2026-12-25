"""Sculpting kit for the ball heroes. Pure numpy: no Blender needed.
Space: the ball has radius 1, +X is the viewer's right, +Y up, +Z towards the viewer (glTF axes).
In the game a part is drawn with a 180 degree yaw, so its centre there is (-x, y, -z).
Colours are ramps in one atlas per hero: u picks the colour, v runs from its shadow to its highlight."""
import io, json, math, struct
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.spatial import Delaunay

ATLAS, SLOT = 1024, 32
rad = math.radians


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float)


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def S(az, el, r=1.0):
    """Point on the ball. Degrees; az 0 is the face, positive to the viewer's right."""
    a, e = np.radians(az), np.radians(el)
    return np.stack(np.broadcast_arrays(np.sin(a) * np.cos(e) * r, np.sin(e) * r, np.cos(a) * np.cos(e) * r), -1)


def rot(x=0, y=0, z=0):
    x, y, z = map(rad, (x, y, z))
    X = np.array([[1, 0, 0], [0, math.cos(x), -math.sin(x)], [0, math.sin(x), math.cos(x)]])
    Y = np.array([[math.cos(y), 0, math.sin(y)], [0, 1, 0], [-math.sin(y), 0, math.cos(y)]])
    Z = np.array([[math.cos(z), -math.sin(z), 0], [math.sin(z), math.cos(z), 0], [0, 0, 1]])
    return Y @ X @ Z


def spline(pts, steps):
    p = [np.asarray(q, float) for q in pts]
    if len(p) == 2:
        k = np.linspace(0, 1, steps + 1)[:, None]
        return p[0] * (1 - k) + p[1] * k
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for s in range(steps + 1):
        t = s / steps * (len(p) - 3)
        i = min(int(t), len(p) - 4)
        u = t - i
        a, b, c, d = p[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
    return np.array(out)


def inside(poly, q):
    x, y = q[:, 0], q[:, 1]
    r = np.zeros(len(q), bool)
    j = len(poly) - 1
    for i in range(len(poly)):
        (xi, yi), (xj, yj) = poly[i], poly[j]
        if yi != yj:
            r ^= ((yi > y) != (yj > y)) & (x < (xj - xi) * (y - yi) / (yj - yi) + xi)
        j = i
    return r


def earclip(poly):
    p = [np.asarray(q, float) for q in poly]
    cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    idx, out, guard = list(range(len(p))), [], 0
    while len(idx) > 3 and guard < 5000:
        guard += 1
        for k in range(len(idx)):
            a, b, c = idx[k - 1], idx[k], idx[(k + 1) % len(idx)]
            if cr(p[a], p[b], p[c]) <= 1e-12:
                continue
            if any(cr(p[a], p[b], p[q]) >= 0 and cr(p[b], p[c], p[q]) >= 0 and cr(p[c], p[a], p[q]) >= 0 for q in idx if q not in (a, b, c)):
                continue
            out.append((a, b, c))
            idx.pop(k)
            break
        else:
            break
    if len(idx) >= 3:
        out += [(idx[0], idx[i], idx[i + 1]) for i in range(1, len(idx) - 1)]
    return out


class Atlas:
    """32 colour ramps in the lower half of the picture, two painted squares (the eyes) in the upper half."""

    def __init__(self):
        self.n, self.img = {}, np.full((ATLAS, ATLAS, 3), 255.0)
        self.paint = 0

    def col(self, name, base, hi=None, lo=None):
        b = rgb(base)
        lum = b.mean() / 255
        lo = rgb(lo) if lo else b * (0.50 + 0.12 * lum) + np.array([18, 10, 34]) * 0.35
        hi = rgb(hi) if hi else b + (255 - b) * (0.20 if lum > 0.12 else 0.16)
        i = self.n.setdefault(name, len(self.n))
        assert i < ATLAS // SLOT, "too many colours"
        t = np.linspace(0, 1, ATLAS // 2)[:, None]
        k = np.clip(t * 2, 0, 1)
        k = k * k * (3 - 2 * k)
        g = np.clip(t * 2 - 1, 0, 1)
        ramp = lo * (1 - k) + b * k
        ramp = ramp * (1 - g) + hi * g
        self.img[ATLAS // 2:, i * SLOT:(i + 1) * SLOT] = np.clip(ramp, 0, 255)[:, None]
        return name

    def uv(self, name, shade):
        shade = np.clip(shade, 0.02, 0.98)
        return np.stack([np.full(np.shape(shade), (self.n[name] + 0.5) * SLOT / ATLAS), 0.5 + shade * 0.5], -1)

    def picture(self, im):
        """Adds a painted square, returns the function local (0..1, 0..1 from the top left) -> uv"""
        q, i = ATLAS // 2, self.paint
        x, y = i * q, 0
        self.img[y:y + q, x:x + q] = np.asarray(im.convert("RGB").resize((q, q), Image.LANCZOS), float)
        self.paint += 1
        return lambda u, v: np.stack([(x + 1.5 + np.asarray(u) * (q - 3)) / ATLAS, (y + 1.5 + np.asarray(v) * (q - 3)) / ATLAS], -1)

    def image(self):
        return Image.fromarray(self.img.astype(np.uint8))


class Mesh:
    def __init__(self, atlas):
        self.A, self.P, self.N, self.U, self.F, self.count = atlas, [], [], [], [], 0
        self.xf = None

    # -- the one way in: welded points, faces, a shade per point ------------------------------------
    def put(self, P, F, col, shade=0.55, crease=38, orient="vol", uv=None):
        P = np.asarray(P, float)
        F = np.asarray([t for f in F for t in ([f] if len(f) == 3 else [(f[0], f[i], f[i + 1]) for i in range(1, len(f) - 1)])], int)
        a, b, c = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]
        n = np.cross(b - a, c - a)
        keep = np.linalg.norm(n, axis=1) > 1e-10
        F, n, a, b, c = F[keep], n[keep], a[keep], b[keep], c[keep]
        if orient == "vol":
            m = P.mean(0)
            flip = np.einsum("ij,ij->i", a - m, n).sum() < 0
        elif orient == "out":
            flip = np.einsum("ij,ij->i", (a + b + c) / 3, n).sum() < 0
        else:
            flip = False
        if flip:
            F, n = F[:, ::-1], -n
        area = np.linalg.norm(n, axis=1, keepdims=True)
        u = n / area
        near = [[] for _ in range(len(P))]
        for i, f in enumerate(F):
            for q in f:
                near[q].append(i)
        cosc = math.cos(rad(crease))
        seen, NP, NN, src, out = {}, [], [], [], []
        for i, f in enumerate(F):
            tri = []
            for q in f:
                nb = near[q]
                w = u[nb]
                ok = w @ u[i] >= cosc
                v = (n[nb][ok]).sum(0)
                v = v / max(np.linalg.norm(v), 1e-12)
                key = (q, *np.round(v, 2))
                if key not in seen:
                    seen[key] = len(NP)
                    NP.append(P[q]); NN.append(v); src.append(q)
                tri.append(seen[key])
            out.append(tri)
        src = np.array(src)
        if uv is None:
            sh = np.broadcast_to(np.asarray(shade, float), (len(P),))[src]
            if callable(col):
                raise TypeError
            uv = self.A.uv(col, sh)
        else:
            uv = np.asarray(uv)[src]
        NP, NN = np.array(NP), np.array(NN)
        if self.xf is not None:
            R, t = self.xf
            NP, NN = NP @ R.T + t, unit(NN @ R.T)
        self.P.append(NP); self.N.append(NN); self.U.append(uv); self.F.append(np.array(out) + self.count)
        self.count += len(NP)
        return self

    def at(self, t=(0, 0, 0), R=None, s=1.0):
        """Everything put after this is moved. Call without arguments to reset."""
        R = np.eye(3) if R is None else R
        self.xf = (R * s, np.asarray(t, float))
        return self

    def reset(self):
        self.xf = None
        return self

    def done(self):
        return np.concatenate(self.P), np.concatenate(self.N), np.concatenate(self.U), np.concatenate(self.F)

    # -- shapes -------------------------------------------------------------------------------------
    @staticmethod
    def _grid(R, C, wrap):
        k = C if wrap else C - 1
        return [(i * C + j, i * C + (j + 1) % C, (i + 1) * C + (j + 1) % C, (i + 1) * C + j) for i in range(R - 1) for j in range(k)]

    def ball(self, at, r, col, R=None, n=24, m=16, lo=0.3, hi=0.72, crease=60, f=None):
        r = np.broadcast_to(np.asarray(r, float), (3,))
        P = [(0, 1, 0)]
        for i in range(1, m):
            a = math.pi * i / m
            P += [(math.sin(a) * math.cos(2 * math.pi * j / n), math.cos(a), math.sin(a) * math.sin(2 * math.pi * j / n)) for j in range(n)]
        P.append((0, -1, 0))
        F = [(0, 1 + j, 1 + (j + 1) % n) for j in range(n)]
        F += [tuple(q + 1 for q in f) for f in self._grid(m - 1, n, True)]
        e = 1 + (m - 2) * n
        F += [(len(P) - 1, e + (j + 1) % n, e + j) for j in range(n)]
        P = np.array(P)
        sh = lo + (hi - lo) * (P[:, 1] * 0.5 + 0.5)
        P = P * r
        F = self._fix(P, F)
        if f:
            P = np.array([f(*q) for q in P])
        if R is not None:
            P = P @ R.T
        return self.put(P + np.asarray(at, float), F, col, sh, crease)

    @staticmethod
    def _fix(P, F):
        """turns every face away from the middle (convex shapes only)"""
        m, out = P.mean(0), []
        for f in F:
            a, b, c = P[f[0]], P[f[1]], P[f[2]]
            n = np.cross(b - a, c - a)
            out.append(f if n @ ((a + b + c) / 3 - m) >= 0 else f[::-1])
        return out

    def sweep(self, C, side, nrm, sec, col, shade, crease=38, caps=True, tipcol=None, tipat=0.68):
        """C, side, nrm: K rows. sec: (K, J, 2) section points along side / nrm. shade (K, J)"""
        K, J = sec.shape[:2]
        P = C[:, None] + side[:, None] * sec[..., :1] + nrm[:, None] * sec[..., 1:]
        F = self._grid(K, J, True)
        if caps:
            F += [tuple(range(J))[::-1], tuple(range((K - 1) * J, K * J))]
        P, sh = P.reshape(-1, 3), np.broadcast_to(shade, (K, J)).reshape(-1)
        if tipcol:
            a, b, c = P[[f[0] for f in F]], P[[f[1] for f in F]], P[[f[2] for f in F]]
            if np.einsum("ij,ij->i", a - P.mean(0), np.cross(b - a, c - a)).sum() < 0:
                F = [f[::-1] for f in F]
            n = int(tipat * (K - 1)) * J
            self.put(P, [f for f in F if min(f) < n], col, sh, crease, "none")
            return self.put(P, [f for f in F if min(f) >= n], tipcol, sh * 0 + 0.55, crease, "none")
        return self.put(P, F, col, sh, crease)

    @staticmethod
    def frames(C, up):
        """tangent, side, normal along a path. up: one vector or one per point"""
        T = unit(np.gradient(C, axis=0))
        N = np.broadcast_to(np.asarray(up, float), C.shape)
        N = unit(N - T * np.einsum("ij,ij->i", N, T)[:, None])
        return T, unit(np.cross(T, N)), N

    LENS = np.array([(-1, 0), (-0.55, 0.62), (0, 1), (0.55, 0.62), (1, 0), (0.45, -0.4), (-0.45, -0.4)])

    def strand(self, C, w, col, th=0.42, up=None, s0=0.18, s1=0.85, full=0.35, base=0.75, steps=None, tip=0.02, crease=34, tipcol=None, tipat=0.68):
        """A hair lock with sharp edges, a ridge and a needle tip. C: path, up: which way its back faces."""
        C = np.asarray(C, float)
        k = np.linspace(0, 1, len(C))
        up = C if up is None else up
        T, side, N = self.frames(C, up)
        prof = np.where(k < full, base + (1 - base) * np.sin(k / full * math.pi / 2), np.cos((k - full) / (1 - full) * math.pi / 2) ** 0.85)
        prof = np.maximum(prof, tip)
        sec = self.LENS[None] * np.array([1, th]) * (w * prof)[:, None, None]
        sh = (s0 + (s1 - s0) * k ** 0.9)[:, None] + np.array([-0.12, 0.02, 0.14, 0.02, -0.12, -0.3, -0.3])[None]
        return self.sweep(C, side, N, sec, col, sh, crease, tipcol=tipcol, tipat=tipat)

    def lock(self, a0, e0, a1, e1, r1, w, col="hair", r0=0.99, bulge=0.05, p=1.4, bend=0.0, steps=9, **k):
        """Hair lock from (a0,e0) on the scalp to the direction (a1,e1) at distance r1. bend curves it sideways."""
        d0, d1 = S(a0, e0), S(a1, e1)
        t = np.linspace(0, 1, steps + 1)
        om = math.acos(float(np.clip(d0 @ d1, -1, 1)))
        D = np.outer(np.sin((1 - t) * om), d0) + np.outer(np.sin(t * om), d1) if om > 1e-3 else np.repeat(d0[None], len(t), 0) * 1.0
        D = unit(D)
        ax = unit(np.cross(d0, d1)) if om > 1e-3 else np.zeros(3)
        D = unit(D + ax * (np.sin(t * math.pi) * bend)[:, None])
        r = r0 + (r1 - r0) * t ** p + bulge * np.sin(t * math.pi)
        return self.strand(D * r[:, None], w, col, up=D if r1 < 1.3 else D + np.array([0, 0.3, 1.2]), **k)

    def spike(self, a, e, tip, w, col="hair", mid=None, r0=0.93, steps=8, up=None, **k):
        """Hair spike from the scalp to a free point in space."""
        p0, tip = S(a, e, r0), np.asarray(tip, float)
        mid = p0 * 0.45 + tip * 0.55 + S(a, e) * 0.10 if mid is None else np.asarray(mid, float)
        C = spline([p0, mid, tip], steps)
        return self.strand(C, w, col, up=np.array([0, 0.35, 1.0]) if up is None else up, **k)

    def tube(self, pts, r, col, n=10, steps=None, flat=1.0, up=(0, 1, 0.01), lo=0.3, hi=0.7, crease=40, shade=None):
        C = spline(pts, steps) if steps else np.asarray(pts, float)
        K = len(C)
        r = np.broadcast_to(np.interp(np.linspace(0, 1, K), np.linspace(0, 1, len(np.atleast_1d(r))), np.atleast_1d(r)), (K,))
        T = unit(np.gradient(C, axis=0))
        N, prev = [], np.asarray(up, float)
        for i in range(K):  # carried along the path, never twists
            v = prev - T[i] * (prev @ T[i])
            if np.linalg.norm(v) < 1e-3:
                v = np.cross(T[i], (0.3, 0.2, 1))
            prev = v / np.linalg.norm(v)
            N.append(prev)
        N = np.array(N)
        a = np.arange(n) * 2 * math.pi / n
        sec = np.stack([np.cos(a), np.sin(a) * flat], -1)[None] * r[:, None, None]
        side = np.cross(T, N)
        w = side[:, None] * sec[..., :1] + N[:, None] * sec[..., 1:]
        sh = lo + (hi - lo) * (unit(w)[..., 1] * 0.5 + 0.5) if shade is None else np.broadcast_to(np.asarray(shade)[:, None], (K, n))
        return self.sweep(C, side, N, sec, col, sh, crease)

    def lathe(self, prof, col, at=(0, 0, 0), R=None, n=32, sx=1.0, sz=1.0, shade=None, crease=38):
        """(radius, height) profile turned around Y, bottom to top. Closed at both ends."""
        prof = np.asarray(prof, float)
        a = np.arange(n) * 2 * math.pi / n
        P = np.stack([np.outer(prof[:, 0], np.sin(a)) * sx, np.repeat(prof[:, 1:2], n, 1), np.outer(prof[:, 0], np.cos(a)) * sz], -1)
        K = len(prof)
        sh = np.linspace(0.35, 0.7, K) if shade is None else np.asarray(shade, float)
        F = self._grid(K, n, True) + [tuple(range(n))[::-1], tuple(range((K - 1) * n, K * n))]
        P = P.reshape(-1, 3)
        if R is not None:
            P = P @ R.T
        return self.put(P + np.asarray(at, float), F, col, np.repeat(np.broadcast_to(sh, (K,)), n), crease)

    def shell(self, prof, a0, a1, col, thick=0.035, n=48, wave=None, shade=None, colf=None, crease=38, trim=None, sx=1.0, sz=1.0, rows=None, lift=None):
        """Cloth around the ball: (radius, height) profile from top to bottom, over a0..a1 degrees (0 = front).
        wave(az, k) moves it out, lift(az, k) moves it up, colf(i, j) picks a colour per cell. A full turn is closed at the seam."""
        prof = np.asarray(prof, float)
        if rows:
            d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(prof, axis=0), axis=1))]
            q = np.linspace(0, d[-1], rows + 1)
            prof = np.stack([np.interp(q, d, prof[:, 0]), np.interp(q, d, prof[:, 1])], -1)
        full = abs(a1 - a0) >= 359.9
        K, C = len(prof), n if full else n + 1
        az = a0 + (a1 - a0) * np.arange(C) / n
        k = np.linspace(0, 1, K)
        W = np.array([[wave(a, q) if wave else 0.0 for a in az] for q in k])
        H = prof[:, 1:2] + np.array([[lift(a, q) if lift else 0.0 for a in az] for q in k])
        def ring(off):
            r = prof[:, :1] + W + off
            a = np.radians(az)[None]
            return np.stack([np.sin(a) * r * sx, H, np.cos(a) * r * sz], -1).reshape(-1, 3)
        P = np.concatenate([ring(0), ring(-thick)])
        N = K * C
        top = self._grid(K, C, full)
        F = [f[::-1] for f in top] + [tuple(q + N for q in f) for f in top]
        for j in range(C if full else C - 1):
            g = (j + 1) % C
            F += [(j, g, g + N, j + N), ((K - 1) * C + j, (K - 1) * C + j + N, (K - 1) * C + g + N, (K - 1) * C + g)]
        if not full:
            for i in range(K - 1):
                F += [(i * C, i * C + N, (i + 1) * C + N, (i + 1) * C), (i * C + C - 1, (i + 1) * C + C - 1, (i + 1) * C + C - 1 + N, i * C + C - 1 + N)]
        sh = np.linspace(0.72, 0.42, K)[:, None] if shade is None else np.asarray(shade, float).reshape(K, -1)
        sh = np.broadcast_to(sh, (K, C)) + np.clip(W * 6, -0.28, 0.28)
        sh = np.concatenate([sh.reshape(-1), sh.reshape(-1) * 0 + 0.12])
        if colf is None:
            return self.put(P, F, col, sh, crease, "none")
        groups = {}
        for q, f in enumerate(F):
            i, j = divmod(q, n) if q < len(top) else (None, None)
            groups.setdefault(colf(i, j) if i is not None else col, []).append(f)
        for c, fs in groups.items():
            self.put(P, fs, c, sh, crease, "none")
        return self

    def wrap(self, top, bot, r, col, n=72, rows=12, wave=None, s0=0.7, s1=0.3, a0=0, a1=360, lip=0.05, colf=None, crease=50):
        """Skin-tight layer on the ball between two edges (functions or numbers, in degrees of latitude)."""
        f = lambda q: q if callable(q) else (lambda a: q)
        top, bot = f(top), f(bot)
        full = abs(a1 - a0) >= 359.9
        C = n if full else n + 1
        az = a0 + (a1 - a0) * np.arange(C) / n
        az = (az + 180) % 360 - 180
        t = np.linspace(0, 1, rows + 1)
        E = np.array([[top(a) + (bot(a) - top(a)) * q for a in az] for q in t])
        W = np.array([[wave(a, q) if wave else 0.0 for a in az] for q in t])
        G = S(az[None], E, r + W)
        rim0 = S(az, E[0], r - lip)
        rim1 = S(az, E[-1], r - lip)
        P = np.concatenate([rim0[None], G, rim1[None]])
        K = len(P)
        fs = [q[::-1] for q in self._grid(K, C, full)]
        if not full:
            fs += [tuple(i * C for i in range(K)), tuple(i * C + C - 1 for i in range(K))[::-1]]
        sh = np.linspace(s0, s1, rows + 1)[:, None] + np.clip(W * 7, -0.3, 0.3)
        sh = np.concatenate([sh[:1] - 0.2, sh, sh[-1:] - 0.1]).reshape(-1)
        P = P.reshape(-1, 3)
        if colf is None:
            return self.put(P, fs, col, sh, crease, "none")
        groups = {}
        for q, g in enumerate(fs):
            i, j = divmod(q, n)
            groups.setdefault(colf(max(0, min(i - 1, rows - 1)), j) if i < K - 1 else col, []).append(g)
        for c, g in groups.items():
            self.put(P, g, c, sh, crease, "none")
        return self

    def scalp(self, line, r, col="hair", n=138, rows=9, grooves=46, amp=0.014, swirl=20, squash=(1, 1, 1), s0=0.62, s1=0.28, flow=None, crown=(0, 90)):
        """The hair mass under the locks: from the crown down to a hairline(az), with combed grooves."""
        az = np.arange(n) * 360 / n
        z = (az + 180) % 360 - 180
        P, sh = [], []
        t = np.linspace(0.0, 1, rows + 1)[1:]
        E = np.array([[90 + (line(a) - 90) * q for a in z] for q in t])
        g = np.array([[abs(((a * grooves / 360 + swirl / 360 * grooves * q) % 1) * 2 - 1) for a in az] for q in t])
        rr = r + amp * (g - 0.5) * np.minimum(1, t * 3)[:, None]
        G = S(z[None], E, rr) * np.asarray(squash)
        tuck = S(z, E[-1] - 1.0, 0.97) * np.asarray(squash)
        P = np.concatenate([[[0, r * squash[1], 0]], G.reshape(-1, 3), tuck])
        shd = (s0 + (s1 - s0) * t)[:, None] + (g - 0.6) * 0.34
        sh = np.concatenate([[s0], shd.reshape(-1), np.full(n, 0.05)])
        F = [(0, 1 + j, 1 + (j + 1) % n) for j in range(n)] + [tuple(q + 1 for q in f)[::-1] for f in self._grid(rows + 1, n, True)]
        F = [f if i >= n else f for i, f in enumerate(F)]
        return self.put(P, F, col, sh, 60, "none")

    def decal(self, poly, az, el, r, col, tilt=0, scale=1.0, lift=0.03, shade=0.55, cell=0.07, uvf=None, dome=0.0, shadef=None, pos=None):
        """A flat drawing (viewer's right / up) laid on the ball around (az, el), with a rim down to the skin."""
        poly = np.asarray(poly, float) * scale
        if np.sum(poly[:, 0] * np.roll(poly[:, 1], -1) - np.roll(poly[:, 0], -1) * poly[:, 1]) < 0:
            poly = poly[::-1]
        pts = []
        for i in range(len(poly)):
            a, b = poly[i], poly[(i + 1) % len(poly)]
            m = max(1, int(np.linalg.norm(b - a) / cell + 0.5))
            pts += [a + (b - a) * j / m for j in range(m)]
        E = np.array(pts)
        lo, hi = E.min(0), E.max(0)
        gx, gy = np.meshgrid(np.arange(lo[0] + cell / 2, hi[0], cell), np.arange(lo[1] + cell / 2, hi[1], cell))
        I = np.stack([gx.ravel() + (np.arange(gy.size) // max(gx.shape[1], 1) % 2) * cell / 2, gy.ravel()], -1)
        if len(I):
            I = I[inside(E, I)]
        if len(I):
            d = np.min(np.linalg.norm(I[:, None] - E[None], axis=2), axis=1)
            I = I[d > cell * 0.45]
        Q = np.concatenate([E, I]) if len(I) else E
        T = [t for t in Delaunay(Q).simplices]
        cen = Q[np.array(T)].mean(1)
        T = [t for t, ok in zip(T, inside(E, cen)) if ok]
        det = lambda a, b: a[0] * b[1] - a[1] * b[0]
        T = [t if det(Q[t[1]] - Q[t[0]], Q[t[2]] - Q[t[0]]) > 0 else t[::-1] for t in T]
        R = rot(0, az, 0) @ rot(-el, 0, 0) @ rot(0, 0, tilt)
        def lay(q, rr):
            d = unit(np.concatenate([q, np.ones((len(q), 1))], 1)) @ R.T
            return d * np.asarray(rr).reshape(-1, 1)
        rr = np.full(len(Q), float(r))
        if dome:
            c, h = (lo + hi) / 2, (hi - lo) / 2
            rr += dome * np.sqrt(np.clip(1 - (((Q - c) / h) ** 2).sum(1), 0, 1))
        n = len(E)
        P = np.concatenate([lay(Q, rr), lay(E, np.full(n, r - lift))])
        F = [tuple(t) for t in T] + [(i, len(Q) + i, len(Q) + (i + 1) % n, (i + 1) % n) for i in range(n)]
        if uvf:
            q = (np.concatenate([Q, E]) - lo) / (hi - lo)
            return self.put(P, F, None, uv=uvf(q[:, 0], 1 - q[:, 1]), crease=50, orient="none")
        sh = shadef(np.concatenate([Q, E]) / scale) if shadef else np.full(len(P), shade)
        return self.put(P, F, col, sh, 40, "none")

    def stroke(self, path, w, r, col, steps=14, lift=0.03, shade=0.5, az=0, el=0, tilt=0):
        """A tapering brush line on the ball. path: points in the drawing plane, w: widths along it."""
        c = spline([np.r_[p, 0] for p in np.asarray(path, float)], steps)[:, :2]
        t = unit(np.gradient(c, axis=0))
        n = np.stack([-t[:, 1], t[:, 0]], -1)
        ww = np.interp(np.linspace(0, 1, len(c)), np.linspace(0, 1, len(w)), w)[:, None] / 2
        A, B = c + n * ww, c - n * ww
        R = rot(0, az, 0) @ rot(-el, 0, 0) @ rot(0, 0, tilt)
        lay = lambda q, rr: unit(np.concatenate([q, np.ones((len(q), 1))], 1)) @ R.T * rr
        m = len(c)
        P = np.concatenate([lay(B, r - lift), lay(B, r), lay(c, r + 0.012), lay(A, r), lay(A, r - lift)])
        F = [(j * m + i, j * m + i + 1, (j + 1) * m + i + 1, (j + 1) * m + i) for j in range(4) for i in range(m - 1)]
        F += [tuple(j * m for j in range(4, -1, -1)), tuple(j * m + m - 1 for j in range(5))]
        return self.put(P, F, col, shade, 40, "none")

    def ribbon(self, pts, w, col, up=None, th=0.03, steps=None, shade=(0.6, 0.5), crease=38):
        """A flat strap through space (belts, sashes, blades of cloth). up: the way its face looks."""
        C = spline(pts, steps) if steps else np.asarray(pts, float)
        K = len(C)
        w = np.interp(np.linspace(0, 1, K), np.linspace(0, 1, len(np.atleast_1d(w))), np.atleast_1d(w))
        if up is not None and np.ndim(up) == 2 and len(up) != K:
            up = np.stack([np.interp(np.linspace(0, 1, K), np.linspace(0, 1, len(up)), np.asarray(up, float)[:, i]) for i in range(3)], -1)
        T, side, N = self.frames(C, C if up is None else up)
        sec = np.array([(-1, -1), (-1, 0.6), (-0.86, 1), (0.86, 1), (1, 0.6), (1, -1)], float)[None] * np.stack([w / 2, np.full(K, th / 2)], -1)[:, None]
        sh = np.linspace(shade[0], shade[1], K)[:, None] + np.array([-0.2, 0, 0.06, 0.06, 0, -0.2])[None]
        return self.sweep(C, side, N, sec, col, sh, crease)

    def plate(self, outline, depth, col, at=(0, 0, 0), R=None, bevel=0.03, shade=0.55, crease=25, shadef=None):
        """A flat (x, y) outline with thickness along z and a bevelled rim."""
        o = np.asarray(outline, float)
        n = len(o)
        if np.sum(o[:, 0] * np.roll(o[:, 1], -1) - np.roll(o[:, 0], -1) * o[:, 1]) < 0:
            o = o[::-1]
        e1, e2 = unit(o - np.roll(o, 1, 0)), unit(np.roll(o, -1, 0) - o)
        nn = np.stack([-(e1 + e2)[:, 1], (e1 + e2)[:, 0]], -1)
        half = np.maximum(np.linalg.norm(nn, axis=1, keepdims=True) / 2, 0.35)
        ins = o + unit(nn) * bevel / half
        h, b = depth / 2, min(bevel, depth * 0.4)
        z = lambda q, v: np.concatenate([q, np.full((n, 1), v)], 1)
        P = np.concatenate([z(ins, h), z(o, h - b), z(o, -h + b), z(ins, -h)])
        T = earclip(ins)
        F = [t for t in T] + [tuple(q + 3 * n for q in t[::-1]) for t in T]
        for L in range(3):
            F += [(L * n + i, (L + 1) * n + i, (L + 1) * n + (i + 1) % n, L * n + (i + 1) % n) for i in range(n)]
        sh = np.full(len(P), shade) if shadef is None else shadef(P[:, :2])
        sh = sh + np.r_[np.full(n, 0.1), np.zeros(2 * n), np.full(n, 0.0)]
        if R is not None:
            P = P @ np.asarray(R).T
        return self.put(P + np.asarray(at, float), F, col, sh, crease, "none")

    def box(self, at, size, col, R=None, bevel=0.02, shade=0.55):
        x, y, z = (s / 2 for s in size)
        return self.plate([(-x, -y), (x, -y), (x, y), (-x, y)], z * 2, col, at, R, min(bevel, x * 0.6, y * 0.6), shade)

    def gem(self, at, r, col, face=(0, 0, 1), h=0.5, n=16):
        """A domed button facing `face`."""
        f = unit(face)
        a = unit(np.cross(f, (0.1, 1, 0.05)))
        R = np.stack([a, f, np.cross(a, f)], 1)
        k = np.linspace(0, math.pi / 2, 5)
        prof = [(r, -r * 0.3)] + [(math.cos(q) * r + 1e-3, math.sin(q) * r * h) for q in k]
        return self.lathe(prof, col, at, R, n, shade=np.linspace(0.3, 0.95, len(prof)), crease=50)

    def torus(self, at, R0, r, col, R=None, n=28, m=8, a0=0, a1=360, flat=1.0):
        a = np.radians(np.linspace(a0, a1, n + 1))
        C = np.stack([np.cos(a) * R0, np.sin(a) * R0, a * 0], -1)
        if R is not None:
            C = C @ np.asarray(R).T
        up = np.array([0, 0, 1.0]) if R is None else np.asarray(R)[:, 2]
        T, side, N = self.frames(C, up)
        q = np.arange(m) * 2 * math.pi / m
        sec = np.repeat(np.stack([np.cos(q), np.sin(q) * flat], -1)[None] * r, n + 1, 0)
        if abs(a1 - a0) >= 359.9:
            T[0] = T[-1] = unit(T[0] + T[-1]); side[0] = side[-1] = unit(side[0] + side[-1])
        return self.sweep(C + np.asarray(at, float), side, N, sec, col, 0.45 + 0.25 * np.sin(q)[None], 40, caps=abs(a1 - a0) < 359.9)


# -- files -------------------------------------------------------------------------------------------
def glb(path, parts, atlas):
    """parts: {name: (P, N, U, F)}; each mesh is centred, returns {name: centre} in game space"""
    buf, views, acc, meshes, nodes, centre = bytearray(), [], [], [], [], {}
    def view(b, target=None):
        while len(buf) % 4:
            buf.append(0)
        v = dict(buffer=0, byteOffset=len(buf), byteLength=len(b))
        if target:
            v["target"] = target
        buf.extend(b); views.append(v)
        return len(views) - 1
    for name, (P, N, U, F) in parts.items():
        lo, hi = P.min(0), P.max(0)
        c = (lo + hi) / 2
        centre[name] = dict(c=[round(float(q), 4) for q in (-c[0], c[1], -c[2])], size=[round(float(q), 4) for q in hi - lo], tris=len(F))
        p = (P - c).astype("<f4")
        i0 = len(acc)
        acc.append(dict(bufferView=view(p.tobytes(), 34962), componentType=5126, count=len(p), type="VEC3", min=p.min(0).tolist(), max=p.max(0).tolist()))
        acc.append(dict(bufferView=view(N.astype("<f4").tobytes(), 34962), componentType=5126, count=len(p), type="VEC3"))
        acc.append(dict(bufferView=view(U.astype("<f4").tobytes(), 34962), componentType=5126, count=len(p), type="VEC2"))
        acc.append(dict(bufferView=view(F.astype("<u4").tobytes(), 34963), componentType=5125, count=F.size, type="SCALAR"))
        meshes.append(dict(name=name, primitives=[dict(attributes=dict(POSITION=i0, NORMAL=i0 + 1, TEXCOORD_0=i0 + 2), indices=i0 + 3, material=0)]))
        nodes.append(dict(name=name, mesh=len(meshes) - 1, translation=[float(q) for q in c]))
    b = io.BytesIO()
    atlas.image().save(b, "PNG", optimize=True)
    iv = view(b.getvalue())
    while len(buf) % 4:
        buf.append(0)
    js = dict(asset=dict(version="2.0", generator="orbkit"), scene=0, scenes=[dict(nodes=list(range(len(nodes))))], nodes=nodes, meshes=meshes,
              materials=[dict(name="Atlas", pbrMetallicRoughness=dict(baseColorTexture=dict(index=0), metallicFactor=0, roughnessFactor=0.8))],
              textures=[dict(source=0, sampler=0)], samplers=[dict(magFilter=9729, minFilter=9987, wrapS=33071, wrapT=33071)],
              images=[dict(bufferView=iv, mimeType="image/png")], accessors=acc, bufferViews=views, buffers=[dict(byteLength=len(buf))])
    j = json.dumps(js, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(buf)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))
    return centre


# -- a small software renderer, so models can be checked without any 3D program ----------------------
def render(parts, atlas, size=420, yaw=0, pitch=8, span=3.5, centre=(0, -0.12, 0), bg="5B6478", ss=2):
    """parts: [(P, N, U, F)]. Backfaces are culled exactly like in Roblox."""
    n = size * ss
    R = rot(pitch, 0, 0) @ rot(0, yaw, 0)
    tex = np.asarray(atlas.image(), float)
    zb = np.full((n, n), -1e9)
    nb, ub, hit = np.zeros((n, n, 3)), np.zeros((n, n, 2)), np.zeros((n, n), bool)
    for P, N, U, F in parts:
        q = (P - np.asarray(centre)) @ R.T
        nn = N @ R.T
        x, y, z = (q[:, 0] / span + 0.5) * n, (0.5 - q[:, 1] / span) * n, q[:, 2]
        X, Y = x[F], y[F]
        area = (X[:, 1] - X[:, 0]) * (Y[:, 2] - Y[:, 0]) - (X[:, 2] - X[:, 0]) * (Y[:, 1] - Y[:, 0])
        x0, x1 = np.floor(X.min(1)).astype(int), np.ceil(X.max(1)).astype(int)
        y0, y1 = np.floor(Y.min(1)).astype(int), np.ceil(Y.max(1)).astype(int)
        for i in np.nonzero((area < -1e-6) & (x1 > 0) & (y1 > 0) & (x0 < n) & (y0 < n))[0]:
            a0, a1, b0, b1 = max(x0[i], 0), min(x1[i] + 1, n), max(y0[i], 0), min(y1[i] + 1, n)
            gx, gy = np.arange(a0, a1) + 0.5, (np.arange(b0, b1) + 0.5)[:, None]
            (xa, xb, xc), (ya, yb, yc), s = X[i], Y[i], area[i]
            w0 = ((xb - gx) * (yc - gy) - (xc - gx) * (yb - gy)) / s
            w1 = ((xc - gx) * (ya - gy) - (xa - gx) * (yc - gy)) / s
            w2 = 1 - w0 - w1
            m = (w0 >= 0) & (w1 >= 0) & (w2 >= 0)
            if not m.any():
                continue
            f = F[i]
            d = w0 * z[f[0]] + w1 * z[f[1]] + w2 * z[f[2]]
            m &= d > zb[b0:b1, a0:a1]
            if not m.any():
                continue
            yy, xx = np.nonzero(m)
            w = np.stack([w0[m], w1[m], w2[m]], -1)
            yy, xx = yy + b0, xx + a0
            zb[yy, xx], hit[yy, xx] = d[m], True
            nb[yy, xx], ub[yy, xx] = w @ nn[f], w @ U[f]
    u = np.clip((ub * ATLAS).astype(int), 0, ATLAS - 1)
    c = tex[u[..., 1], u[..., 0]] / 255
    N = unit(nb)
    key = N @ unit((-0.45, 0.75, 0.75))
    lit = 0.62 + 0.42 * np.clip(key * 0.5 + 0.5, 0, 1) ** 1.3 + 0.10 * np.clip(key, 0, 1)
    rim = np.clip(1 - N[..., 2], 0, 1) ** 3 * 0.12
    c = c * lit[..., None] + rim[..., None]
    z = np.where(hit, zb, -9)
    r = n / 150  # contact shadow from the depth buffer
    occ = np.zeros_like(z)
    for k in range(12):
        a = k * 2.4
        q = r * (1 + k) * 0.9
        sh = np.roll(z, (int(math.sin(a) * q), int(math.cos(a) * q)), (0, 1))
        occ += np.clip((sh - z - 0.02) * 6, 0, 1) * (sh - z < 0.6)
    c *= (1 - 0.42 * np.clip(occ / 12, 0, 1))[..., None]
    e = np.zeros_like(hit)
    for d in range(1, ss + 1):
        for ax in (0, 1):
            for s in (d, -d):
                g = np.roll(z, s, ax)
                e |= (g - z > 0.10) | (hit & (np.roll(hit, s, ax) == False))
    c = np.where((e & hit)[..., None], np.array([14, 10, 22]) / 255, c)
    c = np.where(hit[..., None], c, rgb(bg) / 255)
    return Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).resize((size, size), Image.LANCZOS)
