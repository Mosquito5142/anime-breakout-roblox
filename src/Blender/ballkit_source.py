"""Runs the designer's four hero scripts without Blender and records every primitive they place,
so the ball versions are made from the very same shapes, colours and positions."""
import importlib, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, "noblender"), HERE]
sys.dont_write_bytecode = True
import sculpt


class Piece:
    __slots__ = ("kind", "col", "a", "b", "args", "smooth", "vs", "fs")


def _wrap(kind):
    raw = getattr(sculpt.Joint, kind)

    def f(self, *a, **k):
        depth = getattr(self, "_depth", 0)
        self._depth = depth + 1
        n, fn = len(self.v), len(self.f)
        try:
            r = raw(self, *a, **k)
        finally:
            self._depth = depth
        if depth == 0:
            p = Piece()
            p.kind, p.a, p.b, p.args = kind, (n, len(self.v)), (fn, len(self.f)), (a, k)
            p.col = self.c[fn] if len(self.f) > fn else None
            self.__dict__.setdefault("pieces", []).append(p)
        return r
    setattr(sculpt.Joint, kind, f)


for _k in ("add", "ball", "tube", "curve", "lathe", "plate", "moon", "fan", "box"):
    _wrap(_k)

BATCH = {"A": ["OrangeFighter", "RoyalPrince", "CheckeredBlade", "SleepyThunder", "CrimsonCaptain"], "B": ["StarDelinquent", "GoldenNightLord", "SpottedSurgeon", "HauntedSwordsman", "PolearmFighter"],
         "C": ["OrangeReaper", "SnowMaiden", "AntiMagicBoy", "WindProdigy", "SpinningCaptain"], "D": ["WallBreaker", "SpikyAngler", "SilverAssassin", "ShadowSovereign", "GoldenDancer"]}
FN = {"GoldenDancer": "cha"}
_mods = {}


def module(b):
    if b not in _mods:
        _mods[b] = importlib.import_module("build_heroes_batch" + b)
    return _mods[b]


def joints(hero):
    """-> {joint name: Joint} in the designer's own units (front -Y, up +Z), before the height scaling"""
    b = next(k for k, v in BATCH.items() if hero in v)
    m = module(b)
    if b == "A":
        js = m.HEROES[hero]()[0].joints
    elif b == "B":
        js = m.HEROES[hero]()[0]
    elif b == "C":
        js = m.HEROES[hero][0]()[0]
    else:
        js = getattr(m, FN.get(hero, hero.lower()))()[0]
    return {j.name: j for j in js}
