"""Small stand-in for Blender's mathutils, enough for sculpt.py and the hero scripts."""
import math


class Vector:
    __slots__ = ("d",)

    def __init__(self, p=(0.0, 0.0, 0.0)):
        self.d = [float(q) for q in p]

    def _g(i):
        return property(lambda s: s.d[i], lambda s, v: s.d.__setitem__(i, float(v)))
    x, y, z = _g(0), _g(1), _g(2)

    def __len__(s): return len(s.d)
    def __iter__(s): return iter(s.d)
    def __getitem__(s, i): return s.d[i]
    def __setitem__(s, i, v): s.d[i] = v
    def __add__(s, o): return Vector([a + b for a, b in zip(s.d, o)])
    __radd__ = __add__
    def __sub__(s, o): return Vector([a - b for a, b in zip(s.d, o)])
    def __rsub__(s, o): return Vector([b - a for a, b in zip(s.d, o)])
    def __mul__(s, k): return Vector([a * k for a in s.d])
    __rmul__ = __mul__
    def __truediv__(s, k): return Vector([a / k for a in s.d])
    def __neg__(s): return Vector([-a for a in s.d])
    def __eq__(s, o): return list(s) == list(o)
    def __repr__(s): return "V(%s)" % ", ".join("%.3f" % a for a in s.d)
    def dot(s, o): return sum(a * b for a, b in zip(s.d, o))
    def cross(s, o):
        a, b = s.d, list(o)
        return Vector((a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]))
    @property
    def length(s): return math.sqrt(sum(a * a for a in s.d))
    magnitude = length
    def normalized(s):
        n = s.length
        return Vector([a / n for a in s.d]) if n > 1e-12 else Vector([0] * len(s.d))
    def normalize(s): s.d = s.normalized().d
    def copy(s): return Vector(s.d)
    def lerp(s, o, k): return Vector([a + (b - a) * k for a, b in zip(s.d, o)])
    def to_tuple(s, *_): return tuple(s.d)
    def rotate(s, r):
        m = r if isinstance(r, Matrix) else r.to_matrix()
        s.d = (m.to_3x3() @ s).d
    def angle(s, o, *_):
        return math.acos(max(-1, min(1, s.normalized().dot(Vector(o).normalized()))))
    def to_track_quat(s, track="Z", up="Y"):
        # the track axis follows the vector, the up axis leans towards world +Z
        sg = -1 if track.startswith("-") else 1
        t, u = "XYZ".index(track[-1]), "XYZ".index(up)
        d = s.normalized() * sg
        ref = Vector((0, 0, 1))
        w = ref - d * ref.dot(d)
        if w.length < 1e-6:
            w = Vector((0, 1, 0))
        w = w.normalized()
        ax = [None] * 3
        ax[t], ax[u] = d, w
        k = 3 - t - u
        ax[k] = ax[(k + 1) % 3].cross(ax[(k + 2) % 3])
        return Matrix([[ax[c][r] for c in range(3)] for r in range(3)]).to_quaternion()
    def rotation_difference(s, o):
        a, b = s.normalized(), Vector(o).normalized()
        c = a.cross(b)
        w = 1 + a.dot(b)
        if w < 1e-9:
            ax = a.cross((1, 0, 0))
            if ax.length < 1e-6:
                ax = a.cross((0, 1, 0))
            ax = ax.normalized()
            return Quaternion((0, ax.x, ax.y, ax.z))
        return Quaternion((w, c.x, c.y, c.z)).normalized()


class Quaternion:
    def __init__(s, q=(1, 0, 0, 0), ang=None):
        if ang is not None:
            v = Vector(q).normalized() * math.sin(ang / 2)
            q = (math.cos(ang / 2), v.x, v.y, v.z)
        s.q = [float(a) for a in q]
    def normalized(s):
        n = math.sqrt(sum(a * a for a in s.q))
        return Quaternion([a / n for a in s.q])
    def to_matrix(s):
        w, x, y, z = s.normalized().q
        return Matrix([[1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y)],
                       [2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x)],
                       [2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y)]])
    def to_euler(s, *_): return s.to_matrix().to_euler()
    def inverted(s):
        w, x, y, z = s.normalized().q
        return Quaternion((w, -x, -y, -z))
    def __matmul__(s, o): return s.to_matrix() @ o


class Euler:
    def __init__(s, e=(0, 0, 0), order="XYZ"):
        s.e, s.order = [float(a) for a in e], order
    x, y, z = (property(lambda s, i=i: s.e[i]) for i in range(3))
    def __iter__(s): return iter(s.e)
    def __len__(s): return 3
    def __getitem__(s, i): return s.e[i]
    def to_matrix(s):
        r = {"X": Matrix.Rotation(s.e[0], 3, "X"), "Y": Matrix.Rotation(s.e[1], 3, "Y"), "Z": Matrix.Rotation(s.e[2], 3, "Z")}
        m = Matrix([[1, 0, 0], [0, 1, 0], [0, 0, 1]])
        for a in s.order:
            m = r[a] @ m
        return m
    def to_quaternion(s): return s.to_matrix().to_quaternion()


class Matrix:
    def __init__(s, rows=None):
        s.m = [list(map(float, r)) for r in rows] if rows is not None else [[float(i == j) for j in range(4)] for i in range(4)]
    @staticmethod
    def Identity(n): return Matrix([[float(i == j) for j in range(n)] for i in range(n)])
    @staticmethod
    def Translation(t):
        m = Matrix()
        for i, a in enumerate(t):
            m.m[i][3] = float(a)
        return m
    @staticmethod
    def Diagonal(d): return Matrix([[d[i] if i == j else 0 for j in range(len(d))] for i in range(len(d))])
    @staticmethod
    def Scale(k, n, axis=None): return Matrix([[(k if i == j and i < 3 else float(i == j)) for j in range(n)] for i in range(n)])
    @staticmethod
    def Rotation(a, n, axis):
        c, q = math.cos(a), math.sin(a)
        if isinstance(axis, str):
            r = {"X": [[1, 0, 0], [0, c, -q], [0, q, c]], "Y": [[c, 0, q], [0, 1, 0], [-q, 0, c]], "Z": [[c, -q, 0], [q, c, 0], [0, 0, 1]]}[axis]
        else:
            r = Quaternion(axis, a).to_matrix().m
        m = Matrix(r)
        return m.to_4x4() if n == 4 else m
    def __getitem__(s, i): return s.m[i]
    def __matmul__(s, o):
        if isinstance(o, Matrix):
            n = len(s.m)
            return Matrix([[sum(s.m[i][k] * o.m[k][j] for k in range(n)) for j in range(len(o.m[0]))] for i in range(n)])
        v = list(o)
        n = len(s.m)
        if n == 4 and len(v) == 3:
            return Vector([sum(s.m[i][k] * v[k] for k in range(3)) + s.m[i][3] for i in range(3)])
        return Vector([sum(s.m[i][k] * v[k] for k in range(n)) for i in range(n)])
    def to_4x4(s): return Matrix([[(s.m[i][j] if i < len(s.m) and j < len(s.m) else float(i == j)) for j in range(4)] for i in range(4)])
    def to_3x3(s): return Matrix([r[:3] for r in s.m[:3]])
    def transposed(s): return Matrix([list(r) for r in zip(*s.m)])
    def copy(s): return Matrix(s.m)
    def to_translation(s): return Vector([s.m[i][3] for i in range(3)])
    translation = property(to_translation)
    def inverted(s):
        import numpy as np
        return Matrix(np.linalg.inv(np.array(s.m)).tolist())
    def to_matrix(s): return s.copy()
    def to_quaternion(s):
        m = s.m
        t = m[0][0] + m[1][1] + m[2][2]
        if t > 0:
            r = math.sqrt(1 + t) * 2
            return Quaternion((r / 4, (m[2][1] - m[1][2]) / r, (m[0][2] - m[2][0]) / r, (m[1][0] - m[0][1]) / r))
        i = max(range(3), key=lambda k: m[k][k])
        j, k = (i + 1) % 3, (i + 2) % 3
        r = math.sqrt(max(1e-12, 1 + m[i][i] - m[j][j] - m[k][k])) * 2
        q = [0, 0, 0, 0]
        q[0], q[i + 1], q[j + 1], q[k + 1] = (m[k][j] - m[j][k]) / r, r / 4, (m[j][i] + m[i][j]) / r, (m[k][i] + m[i][k]) / r
        return Quaternion(q)
    def to_euler(s, *_):
        m = s.m
        cy = math.hypot(m[0][0], m[1][0])
        if cy > 1e-6:
            return Euler((math.atan2(m[2][1], m[2][2]), math.atan2(-m[2][0], cy), math.atan2(m[1][0], m[0][0])))
        return Euler((math.atan2(-m[1][2], m[1][1]), math.atan2(-m[2][0], cy), 0))
