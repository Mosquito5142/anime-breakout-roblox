"""or_patch.py : first half of AnimeScenesOrangeReaper from git HEAD (paint, street, gear) + or_scenes.luau (Q, E, R)"""
import subprocess
P='../../src/Client/AnimeScenesOrangeReaper.luau'
s=subprocess.run(['git','show','HEAD:src/Client/AnimeScenesOrangeReaper.luau'],capture_output=True).stdout.decode('utf-8').replace('\r\n','\n')
def r(a,b,n=1):
    global s
    assert s.count(a)>=1,a; s=s.replace(a,b) if n==0 else s.replace(a,b,n)
r('-- In the R his cleaver folds into a steel katana and a tattered long coat unrolls from his shoulders.','-- In the R his hand wipes a half-mask onto his face, a black chained katana grows out of the haze and a tattered long coat\n-- unrolls from his shoulders. The moons and the mask themselves come from ReaperFX, which the street uses too.')
r('local GameConfig =','local ReaperFX = require(script.Parent:WaitForChild("ReaperFX"))\nlocal Awakening = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Awakening"))\nlocal GameConfig =')
r('local COAT, FOLD, LINING, SLEEVE = hex("17203A"), hex("2B3860"), hex("2C4FC4"), hex("26335A")\nlocal STEEL, GUARD, EDGE = hex("C9D5E3"), hex("3A4356"), hex("7FD0F5")',
 'local COAT, FOLD, LINING, SLEEVE = hex("15121F"), hex("262034"), hex("8E1426"), hex("26335A")\nlocal STEEL, GUARD, EDGE = hex("1B1924"), hex("4A4356"), hex("E0203A")\nlocal CRIMSON = ReaperFX.Crimson\nlocal SHAKE = 1.3 -- none of his scenes shakes the picture harder than this')
r('	local COIL: Tones, GALE: Tones = { { INK, 1.2 }, { SKY, 0.62 } }, { { INK, 1 }, { INDIGO, 0.66 }, { SKY, 0.22 } }\n',
 '	local VOLT_RED: Tones, COIL_RED: Tones = { { CRIMSON, 1.25 }, { INK, 0.8 } }, { { INK, 1.2 }, { CRIMSON, 0.62 } }\n	local COIL: Tones = { { INK, 1.2 }, { SKY, 0.62 } }\n	local SMEAR: Tones, ARC_RED: Tones = { { hex("14060C"), 1 }, { CRIMSON, 0.6 } }, { { CRIMSON, 1 }, { hex("0C0A20"), 0.72 }, { BONE, 0.14 } }\n')
# lightning, rings and trench in either colour
r('local function storm(c: any, name: string, count: number, n: number):','local function storm(c: any, name: string, count: number, n: number, red: boolean?):')
r('skin = ribbon(rim, n, VOLT, tapered)','skin = ribbon(rim, n, red and VOLT_RED or VOLT, tapered)')
r('	local function shock(at: Vector3, r: number, t: number) -- three flat rings, dark between the blues\n','	local function shock(at: Vector3, r: number, t: number, red: boolean?) -- three flat rings, dark between the bright ones\n')
r('hoop(at + V(0, 0.6, 0), r * 0.05, r * 0.6, ROYAL, t * 0.85)','hoop(at + V(0, 0.6, 0), r * 0.05, r * 0.6, red and CRIMSON or ROYAL, t * 0.85)')
r('-- what it leaves in the asphalt: a jagged black trench, blue at the bottom\n	local function trench(c: any, a: Vector3, b: Vector3)','-- what it leaves in the asphalt: a jagged black trench with light at the bottom\n	local function trench(c: any, a: Vector3, b: Vector3, glow: Color3)')
r('solid(m, "box", ROYAL) } end','solid(m, "box", glow) } end')
# the old crescent goes
a=s.index('	-- a sculpted crescent of plates'); b=s.index('	-- slabs of road thrown up')
s=s[:a]+'''	local function crescent(c: any, name: string, n: number, tones: ReaperFX.Tones): (CFrame?, number?, number?, number?) -> ()
		local draw, drop = ReaperFX.MakeCrescent(name, n, tones)
		keep(c, { Destroy = drop })
		return draw
	end
	-- what the caster's own awakening gives, so that the picture shows as many steps and as wide a moon as the street gets
	local function modsOf(c: any): any
		return c.data.Awaken and Awakening.GetMods(c.data.AwakenHero or "", c.data.Awaken) or {}
	end
'''+s[b:]
r('	local SHOW: Hold = { at = V(1.5, -0.2, -0.75), dir = V(0.5, 1, -0.05) }\n','')
# gear: a crimson version, its own pace, and somebody who is posed right after him
r('local function gear(c: any): any','local function gear(c: any, red: boolean?): any')
r('coat = 0, katana = 0, cleaver = 1,','coat = 0, katana = 0, cleaver = 1, pace = 1, after = nil :: ((any) -> ())?,')
r('inked(c, "ReaperEdge", INK, SKY, 0.75)','inked(c, "ReaperEdge", INK, red and CRIMSON or SKY, 0.75)')
r('local halo = { flat = solid(rim, "box", ROYAL), tip = solid(rim, "spike", ROYAL) }','local fire = red and CRIMSON or ROYAL\n		local halo = { flat = solid(rim, "box", fire), tip = solid(rim, "spike", fire) }')
r('i % 3 == 0 and INK or ROYAL) end\n		local coils = { ribbon(rim, 16, COIL, tapered), ribbon(rim, 16, COIL, tapered) }','i % 3 == 0 and INK or fire) end\n		local coils = { ribbon(rim, 16, red and COIL_RED or COIL, tapered), ribbon(rim, 16, red and COIL_RED or COIL, tapered) }')
r('OrbHero.Render(r, shown)\n','OrbHero.Render(r, shown)\n			if self.after then self.after(r) end\n')
r('clock += dt * (0.55 + self.wind)','clock += dt * (0.55 + self.wind) * self.pace')
r('			rig.model.Parent = FX.Folder\n','			if rig.gone then return end -- the ball went away in the middle of the scene, and he with it\n			rig.model.Parent = FX.Folder\n')
r('local function backlight(c: any, name: string)','local function backlight(c: any, name: string, tint: Color3?)')
r('l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = hex("9AD4FF"), 18','l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = tint or hex("9AD4FF"), 18')
r('-- blue light on his back, so navy cloth','-- light on his back, so navy cloth')
s=s[:s.index('	------------------------------------------------------------------ Q: off the shoulder')]+open('or_scenes.luau',encoding='utf-8').read()
open(P,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n'))
print('scenes',len(s))
