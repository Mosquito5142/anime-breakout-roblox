"""cm_patch1.py : CrimsonMoon rework, the edits in files that already exist"""
import os
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
def edit(f,*pairs):
    raw=open(f,'rb').read(); crlf=b'\r\n' in raw; s=raw.decode('utf-8').replace('\r\n','\n')
    for a,b in pairs:
        assert s.count(a)==1,(f,s.count(a),a[:80]); s=s.replace(a,b)
    open(f,'wb').write((s.replace('\n','\r\n') if crlf else s).encode('utf-8')); print(f)
edit('src/Shared/HeroPowers.luau',
('''local function rows(c: C, dmg: number, step: number, fn: ((number, number) -> ())?)
''','''-- struck: called with every block of a row that is hit and still stands
local function rows(c: C, dmg: number, step: number, fn: ((number, number) -> ())?, struck: ((any) -> ())?)
'''),
('''			where(c, dmg, function(b)
				return abs(b.z - z) <= half
			end)
		end)
	end
end
-- a modelled thing''','''			local met = {}
			where(c, dmg, function(b)
				local inRow = abs(b.z - z) <= half
				if inRow and struck then
					table.insert(met, b)
				end
				return inRow
			end)
			for _, b in met do
				if struck and c.e.running and not b.destroyed then
					struck(b)
				end
			end
		end)
	end
end
-- a modelled thing'''),
('''------------------------------------------------------------------ Crimson Moon Legend: fire, wood, stone
function cast.GreatFireWave(c)
	fx(c, "inferno", 0, -16, { Time = 0.8 })
	rows(c, 2, 0.09)
	boss(c, 65 * c.pow)
end
function cast.TimberSerpent(c)
	local lx, lz = c.x0, c.z0
	local n = aw(c).SerpentParts or 8
''','''------------------------------------------------------------------ Crimson Moon Legend: fire, the armored fox, stone
-- What the wave leaves alight burns for BURN_TICKS beats. On each beat a burning block loses a point and lights the
-- nearest block that this fire has not had yet. A fire lights nothing new after BURN_SPREAD seconds, so it always dies out.
-- The flames are drawn by Client/CrimsonFX, on every block that has the attribute MoonBurn.
local BURN_TICKS, BURN_GAP, BURN_REACH, BURN_SPREAD = 5, 0.75, 7, 4
local function catchFire(e: any, b: any, fire: any)
	b.moonBurn, b.moonFire = { at = e.clock:Now() + BURN_GAP, left = BURN_TICKS, fire = fire }, fire
	e.powers._moonBurning = true
	if b.part and b.part.Parent then
		b.part:SetAttribute("MoonBurn", true)
	end
end
local function stepMoonFire(e: any, now: number)
	local alight = {}
	for _, b in ipairs(e.blocks) do
		if b.moonBurn and not b.destroyed then
			table.insert(alight, b)
		end
	end
	e.powers._moonBurning = false
	for _, b in alight do
		local f = b.moonBurn
		if b.destroyed then
			continue
		elseif now >= f.at then
			f.at += BURN_GAP
			f.left -= 1
			if now < f.fire.untilT then
				local best, bd = nil, BURN_REACH * BURN_REACH
				for _, o in ipairs(e.blocks) do
					local d = (o.x - b.x) ^ 2 + (o.z - b.z) ^ 2
					if d <= bd and o ~= b and not o.destroyed and not o.moonBurn and o.moonFire ~= f.fire then
						best, bd = o, d
					end
				end
				if best then
					catchFire(e, best, f.fire)
				end
			end
			if f.left <= 0 then
				b.moonBurn = nil
				if b.part and b.part.Parent then
					b.part:SetAttribute("MoonBurn", nil)
				end
			end
			e:DamageBlock(b, 1, f.fire.c.pl, true)
			if not e.running then
				return
			end
		end
		if b.moonBurn and not b.destroyed then
			e.powers._moonBurning = true
		end
	end
end
function cast.GreatFireWave(c)
	local bx, bz = along(c, 1)
	fx(c, "moonwave", c.x0, c.z0, { To = world(c, bx, bz), Time = 0.72 })
	local fire = lasting(c, "moonfire", BURN_SPREAD)
	rows(c, 2, 0.09, nil, function(b)
		catchFire(c.e, b, fire)
	end)
	boss(c, 65 * c.pow)
end
-- the nine-tailed fox in its armor charges down the lane: one cut of its twin blades per step
function cast.TimberSerpent(c)
	local lx, lz = c.x0, c.z0
	local n, r = aw(c).SerpentParts or 8, aw(c).SerpentRadius or 4.6
'''),
('''			throw(c, "P_WoodDragon", lx, lz, x, z, { Time = 0.13, Size = 1, Body = true })
			lx, lz = x, z
			circle(c, x, z, aw(c).SerpentRadius or 4.6, 3)
''','''			fx(c, "foxslash", lx, lz, { To = world(c, x, z), Radius = r, Index = i, Last = i == n })
			lx, lz = x, z
			circle(c, x, z, r, 3)
'''),
('''function cast.TwinMeteorFall(c)
	for i, k in { 0.5, 1 } do -- the first lands on the street, the second on whoever is still standing
		later(c, (i - 1) * 0.75, function()''','''local METEOR_GAP = 1.9 -- seconds between the two: Client/AnimeScenesCrimsonMoon shows him asking about the second one
function cast.TwinMeteorFall(c)
	for i, k in { 0.5, 1 } do -- the first lands on the street, the second on whoever is still standing
		later(c, (i - 1) * METEOR_GAP, function()'''),
('''	-- ล้างสีแรงกดดันราชาเมื่อหมดเวลา
''','''	if e.powers._moonBurning then -- blocks the Crimson Moon Legend's fire wave has lit
		stepMoonFire(e, now)
		if not e.running then
			return
		end
	end
	-- ล้างสีแรงกดดันราชาเมื่อหมดเวลา
'''))
edit('src/Shared/Roster.luau',
('Cast = 1.8, Hit = 1.3, Color = "FF501E", Blurb = "คลื่นไฟกวาดขึ้นไปทั้งถนน"','Cast = 2.1, Hit = 1.3, Color = "FF501E", Blurb = "พ่นคลื่นเพลิงยักษ์กวาดถนน ติดไฟเผาไหม้และลามไปยังบล็อกข้างเคียง"'),
('Name = "Timber Serpent", Kanji = "木蛇", Cast = 1.9, Hit = 1.4, Color = "B0813F", Blurb = "มังกรไม้เลื้อยเข้าหาบอส"','Name = "Armored Nine-Tailed Fox", Kanji = "鎧九尾狐", Cast = 2.8, Hit = 1.75, Color = "2D5BFF", Blurb = "อัญเชิญจิ้งจอกเก้าหางสวมเกราะ ฟันดาบคู่แล้วพุ่งทะลวงถนนใส่บอส"'),
('Cast = 5.2, Hit = 3.9, Color = "DC4B2D", Blurb = "อุกกาบาตลูกแรก แล้วตามด้วยลูกที่สอง"','Cast = 5.9, Hit = 2.5, Color = "DC4B2D", Blurb = "อุกกาบาตลูกแรกถล่มถนน แล้วลูกที่สองที่ใหญ่กว่าตกทับบอส"'))
edit('src/Shared/Awakening.luau',
('ability("E มังกรไม้ +2 ท่อน", "E มังกรไม้ 8 → 10 ท่อน", { SerpentParts = 10 })','ability("E จิ้งจอกสวมเกราะ +2 ดาบ", "E จิ้งจอกเก้าหางสวมเกราะฟัน 8 → 10 ครั้ง", { SerpentParts = 10 })'),
('stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E รัศมี 4.6 → 5.4", 0.11, { SerpentRadius = 5.4 })','stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E จิ้งจอกเก้าหางสวมเกราะ รัศมีดาบ 4.6 → 5.4", 0.11, { SerpentRadius = 5.4 })'))
edit('src/Client/PowerFX.client.luau',
('''	FoxSpiritOrb = { beam = true, nova = true },
}
for _, kind in { "prop", "line", "ring", "beam", "nova" } do''','''	FoxSpiritOrb = { beam = true, nova = true },
	GreatFireWave = { moonwave = true }, -- and those of the Crimson Moon Legend his own wall of fire and his own craters
	TwinMeteorFall = { nova = true, breaker = true },
}
for _, kind in { "prop", "line", "ring", "beam", "nova", "breaker", "moonwave" } do'''))
edit('src/Client/AwakeningFX.luau',('{ SpiralBladeBurst = 0.4, FoxSpiritOrb = 0.18 }','{ SpiralBladeBurst = 0.4, FoxSpiritOrb = 0.18, TwinMeteorFall = 1.9 }'))
edit('src/Client/SkillArt.luau',('	TimberSerpent = "staff",','	TimberSerpent = "slash3",'))
edit('src/Client/SkillShow.luau',
('	TimberSerpent = "Earth", TwinMeteorFall = "Earth",','	TwinMeteorFall = "Earth",'),
('''local fusions = require(''','''for id, scene in require(script.Parent:WaitForChild("AnimeScenesCrimsonMoon"))(helpers) do -- and of the Crimson Moon Legend
	roster[id] = scene
end
local fusions = require('''))
edit('src/Client/SpiritFoxRig.luau',
('''	self.shown, self.muzzle,''','''	self.joints, self.scale = {} :: { [string]: CFrame }, 0 -- as Pose left them: SpiritFoxArmor hangs its plates on these
	self.shown, self.muzzle,'''),
('links = {}, core = {}, licks = {} }','links = {}, core = {}, licks = {}, at = {}, girth = {} }'),
('''	for _, q: Piece in self.pieces do
		put(''','''	self.joints, self.scale = W, s
	for _, q: Piece in self.pieces do
		put('''),
('''			put(e.links[j], at,''','''			e.at[j], e.girth[j] = at, w * s
			put(e.links[j], at,'''))
import re
f='src/Client/PowerFX.client.luau'; s=open(f,encoding='utf-8',newline='').read()
i=s.index('function kinds.inferno('); j=s.index('-- a modelled thing thrown from one spot')
s=s[:i]+'''kinds.moonwave = CrimsonFX.Wave
kinds.foxslash = CrimsonFX.Slash

'''+s[j:]
a='''			elseif d.Body then -- the neck stays where the head has been
				local ring = FX.Ball(pos, 3.2, Color3.fromHex("8A5E30"), 0, Enum.Material.Wood)
				task.delay(0.45, FX.Fade, ring, 0.4, { Size = V(0.3, 0.3, 0.3) })
'''
assert s.count(a)==1; s=s.replace(a,'')
s=s.replace('wolves, shuriken, fists, the dragon\'s head','wolves, shuriken, fists')
a='local CameraRig = require(script.Parent:WaitForChild("CameraRig"))\n'; assert s.count(a)==1
s=s.replace(a,a+'local CrimsonFX = require(script.Parent:WaitForChild("CrimsonFX"))\n'); open(f,'w',encoding='utf-8',newline='').write(s)
f='src/Client/AnimeScenes.luau'; s=open(f,encoding='utf-8',newline='').read()
i=s.index('	------------------------------------------------------------------------------------------- CRIMSON MOON LEGEND'); j=s.index('	------------------------------------------------------------------------------------------- TATTOOED CURSE TYRANT')
cut=s[i:j]; s=s[:i]+s[j:]; print('folded still used:',s.count('folded('),'statue used:',s.count('statue(c'))
open(f,'w',encoding='utf-8',newline='').write(s)
