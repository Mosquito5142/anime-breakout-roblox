"""Awakening Wave 2: one-time patch of Client/AwakeningFX (and the captain's middle wave) (already applied - do not rerun)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
class F:
    def __init__(s,p): s.p=R+'/src/'+p; b=open(s.p,'rb').read().decode('utf8'); s.crlf='\r\n' in b; s.t=b.replace('\r\n','\n')
    def r(s,a,b,n=1):
        assert s.t.count(a)==n,(s.p,s.t.count(a),a[:90]); s.t=s.t.replace(a,b)
    def save(s): open(s.p,'wb').write((s.t.replace('\n','\r\n') if s.crlf else s.t).encode('utf8')); print('ok',s.p[len(R):])
h=F('Shared/HeroPowers.luau')
h.r('Width = 2.6 * wide / 3, Color = Color3.fromHex("F1EEE6") })\n	end\n	for _, side','Width = wide })\n	end\n	for _, side')
h.r('fx(c, "cut", ax, az, { To = world(c, bx, bz), Width = wide })','fx(c, "awcrescent", ax, az, { To = world(c, bx, bz), Width = wide })')
h.r('Width = 2.6 * wide / 3, Color','Width = 2.6, Color') # PowerFX knows his curves by this width

f=F('Client/AwakeningFX.luau')
f.r('''export type Look = { Shape: string, Main: Color3?, Core: Color3?, Finish: string }
''','''-- Sign: what only this hero carries at A6, see `signs`. Keep: his effects are drawn by their own colours, never dyed.
export type Look = { Shape: string, Main: Color3?, Core: Color3?, Finish: string, Sign: string?, Keep: boolean? }
''')
f.r('''Finish = "oath" },
''','''Finish = "oath" },
	RubberCaptain = { Shape = "spark", Main = Color3.fromHex("F2B93B"), Core = Color3.fromHex("FFF6DA"), Finish = "laugh", Sign = "cloud" },
	TriplePirate = { Shape = "spark", Main = Color3.fromHex("3FCB7A"), Core = Color3.fromHex("E6FFEE"), Finish = "nineblades", Sign = "blades" },
	SpottedSurgeon = { Shape = "spirit", Main = Color3.fromHex("9F88E6"), Core = Color3.fromHex("EDE6FF"), Finish = "theatre", Sign = "halo", Keep = true },
	CrimsonCaptain = { Shape = "spark", Main = Color3.fromHex("9E2A2F"), Core = Color3.fromHex("F1EEE6"), Finish = "pressure", Sign = "pressure", Keep = true },
	CrimsonAvenger = { Shape = "flame", Main = Color3.fromHex("8A4FE0"), Core = Color3.fromHex("BFE0FF"), Finish = "blackfire", Sign = "eye", Keep = true },
	FoxRascal = { Shape = "flame", Main = Color3.fromHex("FF7B2E"), Core = Color3.fromHex("FFE3A6"), Finish = "foxes", Sign = "tails" },
	CrimsonMoon = { Shape = "spirit", Main = Color3.fromHex("E0603A"), Core = Color3.fromHex("FFE0B0"), Finish = "bloodmoon", Sign = "moon" },
''')
f.r('main: Color3, core: Color3, finish: string }\n','main: Color3, core: Color3, finish: string, sign: string?, keep: boolean? }\n')
f.r('''		tier = tier, shape = look.Shape, finish = look.Finish,
''','''		tier = tier, shape = look.Shape, finish = look.Finish, sign = tier.Awake and look.Sign or nil, keep = look.Keep,
''')
f.r('''AwakeningFX.StyleOf = styleOf
''','''AwakeningFX.StyleOf = styleOf
-- What this ball's hero has at its level, for a picture that has to be as large as the skill.
function AwakeningFX.Mods(part: BasePart): { [string]: any }
	return Awakening.GetMods(part:GetAttribute("Hero") or "", part:GetAttribute("Awaken") or 0)
end
''')
f.r('''local function ring(at: Vector3 | CFrame, r0''','''local function orb(at: Vector3, d: number, color: Color3): Part
	local p = FX.Ball(at, d, color, 0, MATTE)
	p:SetAttribute("AwakenFX", true)
	paint(p, color)
	return p
end
local function ring(at: Vector3 | CFrame, r0''')
f.r('''------------------------------------------------------------------ the aura
type Mote = { a: BasePart, b: BasePart }
type Aura = { hero: string, level: number, s: Style, rings: { BasePart }, motes: { Mote }, shown: boolean, ghostAt: number }
''','''------------------------------------------------------------------ the signs of A6
-- One figure for each hero that only his last awakening wears. `make` builds the parts once, `draw` poses them every
-- frame: `at` stands on the ground under him and looks where he goes, r is his size, t the time.
type Sign = { make: (Style) -> { BasePart }, draw: ({ BasePart }, CFrame, number, number) -> () }
local signs: { [string]: Sign } = {}
local function deep(s: Style): Color3 -- the one shade between his colour and the ink; one more colour is one more Highlight
	return s.main:Lerp(INK, 0.35)
end
-- upright and leaning to the camera above the shields, whichever way he goes
local function screen(at: CFrame, up: number, back: number): CFrame
	return CFrame.new(at.Position + V(0, up, -back)) * CFrame.Angles(math.rad(58), 0, 0)
end

signs.cloud = { -- a scarf of white cloud that never stops bubbling, gold beneath
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 9 do
			list[i] = orb(AWAY.Position, 1, s.core)
			list[9 + i] = orb(AWAY.Position, 1, s.main)
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 1, 9 do
			local a = (i - 5) * 0.52
			local tail = math.abs(i - 5) / 4 -- its two ends stream away behind him
			local p = at * CFrame.Angles(0, a, 0) * CFrame.new(0, r * (1.7 + 0.35 * tail + 0.12 * math.sin(t * 7 + i * 1.9)), r * (0.95 + tail * 0.5))
			local d = r * (0.62 - 0.26 * tail) * (1 + 0.12 * math.sin(t * 9 + i * 2.3))
			list[i].Size, list[i].CFrame = V(d, d, d), p
			list[9 + i].Size, list[9 + i].CFrame = V(d, d, d) * 0.9, p * CFrame.new(0, -d * 0.42, d * 0.12)
		end
	end,
}
signs.blades = { -- three swords made of shadow, a fan behind him
	make = function(s)
		local list: { BasePart } = {}
		for _ = 1, 3 do
			table.insert(list, box(AWAY, V(1, 1, 1), s.main))
			table.insert(list, box(AWAY, V(1, 1, 1), s.core))
			table.insert(list, box(AWAY, V(1, 1, 1), deep(s)))
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 1, 3 do
			local k = i - 2
			local sway = math.sin(t * 4 + i * 1.7) * 0.07
			local hilt = at * CFrame.new(k * r * 0.35, r * 0.95, r * 0.9) * CFrame.Angles(0.42 + sway, -k * 0.5, 0) -- Z runs on to the point
			local n = (i - 1) * 3
			list[n + 1].Size, list[n + 1].CFrame = V(r * 0.34, r * 0.07, r * 2), hilt * CFrame.new(0, 0, r * 1.1)
			list[n + 2].Size, list[n + 2].CFrame = V(r * 0.1, r * 0.1, r * 1.9), hilt * CFrame.new(r * 0.12, 0.02, r * 1.05)
			list[n + 3].Size, list[n + 3].CFrame = V(r * 0.62, r * 0.12, r * 0.12), hilt
		end
	end,
}
signs.halo = { -- a surgeon's lamp of a halo, and two green crosses that keep watch
	make = function(s)
		local list: { BasePart } = { mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0) }
		for _ = 1, 4 do
			table.insert(list, box(AWAY, V(1, 1, 1), s.core))
		end
		return list
	end,
	draw = function(list, at, r, t)
		local over = screen(at, r * 2.75 + 0.1 * math.sin(t * 2.4), r * 0.3) * CFrame.Angles(-0.35, 0, 0)
		list[1].Size, list[1].CFrame = RING_BASE * V(r * 0.95, 1.5, r * 0.95), over
		list[2].Size, list[2].CFrame = RING_BASE * V(r * 0.62, 1.5, r * 0.62), over * CFrame.new(0, 0.06, 0)
		for i = 0, 1 do
			local p = CFrame.new(at.Position) * CFrame.Angles(0, t * 1.5 + i * math.pi, 0) * CFrame.new(0, 0, r * 1.7)
			local face = screen(p, r * (1 + 0.15 * math.sin(t * 3 + i)), 0)
			list[3 + i * 2].Size, list[3 + i * 2].CFrame = V(r * 0.62, r * 0.12, r * 0.2), face
			list[4 + i * 2].Size, list[4 + i * 2].CFrame = V(r * 0.2, r * 0.13, r * 0.62), face
		end
	end,
}
signs.pressure = { -- waves that roll out of him over the street, one after another
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 4 do
			list[i] = mesh("FX_Ring", AWAY, 1, i % 2 == 0 and deep(s) or s.main, 0)
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i, p in list do
			local k = (t * 0.55 + i / 4) % 1
			local w = r * (1.5 + 2 * (1 - (1 - k) ^ 2))
			p.Size = RING_BASE * V(w, 1, w)
			p.CFrame = k < 0.93 and CFrame.new(at.Position + V(0, 0.42 - k * 0.2, 0)) or AWAY
		end
	end,
}
signs.eye = { -- a crimson eye that stands open over him, and blinks
	make = function(s)
		return { mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.main, 0), box(AWAY, V(1, 1, 1), s.core), mesh("FX_Flame", AWAY, 0.1, s.main, 0), mesh("FX_Flame", AWAY, 0.1, s.main, 0), orb(AWAY.Position, 1, s.main) }
	end,
	draw = function(list, at, r, t)
		local lid = t % 3.4
		local open = lid < 0.16 and math.max(0.08, math.abs(lid - 0.08) / 0.08) or 1
		local face = screen(at, r * 2.7, r * 0.5)
		list[1].Size, list[1].CFrame = RING_BASE * V(r * 1.15, 1.5, r * 0.66 * open), face
		list[2].Size, list[2].CFrame = RING_BASE * V(r * 0.5, 1.5, r * 0.5 * open), face * CFrame.new(0, 0.04, 0)
		list[3].Size, list[3].CFrame = V(r * 0.17, r * 0.2, r * 0.72 * open), face * CFrame.new(0, 0.1, 0)
		list[6].Size, list[6].CFrame = V(1, 1, 1) * r * 0.55 * open, face * CFrame.new(0, -r * 0.2, 0)
		for i = 0, 1 do -- its corners burn
			local side = i == 0 and -1 or 1
			local h = r * (0.42 + 0.08 * math.sin(t * 13 + i * 2))
			list[4 + i].Size = FLAME_BASE * V(r * 0.13, h * 0.5, r * 0.13)
			list[4 + i].CFrame = face * CFrame.new(side * r * 1.3, 0, -r * 0.18) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, 0, -side * 0.7)
		end
	end,
}
local TAIL = 6
signs.tails = { -- three foxtails, orange with a golden tip
	make = function(s)
		local list: { BasePart } = {}
		for _ = 1, 3 do
			for j = 1, TAIL do
				table.insert(list, orb(AWAY.Position, 1, j >= TAIL - 1 and s.core or s.main))
			end
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 1, 3 do
			local k = i - 2
			for j = 1, TAIL do
				local u = j / TAIL
				local swing = math.sin(t * 5 - u * 2.6 + i * 1.3) * 0.5 * u
				local p = at * CFrame.Angles(0, k * 0.62 + swing * 0.6, 0) * CFrame.new(0, r * (0.6 + 1.75 * u * u), r * (0.75 + 1.5 * u))
				local d = r * (0.34 + 0.52 * math.sin(math.pi * math.min(1, u * 0.86 + 0.06)))
				list[(i - 1) * TAIL + j].Size, list[(i - 1) * TAIL + j].CFrame = V(d, d, d), p
			end
		end
	end,
}
signs.moon = { -- the red crescent hangs behind him and lights three petals of ash
	make = function(s)
		return { mesh("FX_Slash", AWAY, 1, s.main, 0), mesh("FX_Slash", AWAY, 1, s.core, 0), orb(AWAY.Position, 1, deep(s)), orb(AWAY.Position, 1, s.main), orb(AWAY.Position, 1, deep(s)) }
	end,
	draw = function(list, at, r, t)
		local face = screen(at, r * 2.2, r * 0.9) * CFrame.Angles(0, 0.9 + 0.12 * math.sin(t * 1.3), 0)
		list[1].Size, list[1].CFrame = SLASH_BASE * V(r * 1.5, 2, r * 1.5), face
		list[2].Size, list[2].CFrame = SLASH_BASE * V(r * 1.2, 2, r * 0.8), face * CFrame.new(0, 0.08, -r * 0.22)
		for i = 1, 3 do
			local d = r * (0.24 + 0.05 * math.sin(t * 5 + i))
			list[2 + i].Size = V(d, d, d)
			list[2 + i].CFrame = CFrame.new(at.Position) * CFrame.Angles(0, t * 1.1 + i * 2.1, 0) * CFrame.new(0, r * (1.2 + 0.4 * math.sin(t * 1.9 + i * 2)), r * 1.5)
		end
	end,
}

------------------------------------------------------------------ the aura
type Mote = { a: BasePart, b: BasePart }
type Aura = { hero: string, level: number, s: Style, rings: { BasePart }, motes: { Mote }, sign: { BasePart }, last: Vector3?, way: Vector3, shown: boolean, ghostAt: number }
''')
f.r('RING_BASE','RING',f.t.count('RING_BASE')); f.r('FLAME_BASE','FLAME',f.t.count('FLAME_BASE')); f.r('SLASH_BASE','SLASH',f.t.count('SLASH_BASE'))
f.r('local RING, FLAME = base("FX_Ring"), base("FX_Flame")\n','local RING, FLAME, SLASH = base("FX_Ring"), base("FX_Flame"), base("FX_Slash")\n')
f.r('shown = true, motes = {}, rings = {}, ghostAt = 0 }\n','shown = true, motes = {}, rings = {}, sign = s.sign and signs[s.sign].make(s) or {}, way = V(0, 0, -1), ghostAt = 0 }\n')
f.r('''		fn(m.a)
		fn(m.b)
	end
''','''		fn(m.a)
		fn(m.b)
	end
	for _, p in a.sign do
		fn(p)
	end
''')
f.r('''	local n = #a.motes
	for i, m in a.motes do
''','''	if a.s.sign then
		local d = a.last and floor - a.last or V(0, 0, 0)
		a.last = floor
		if d.Magnitude > 0.02 and d.Magnitude < 8 then
			local way = a.way:Lerp(V(d.X, 0, d.Z).Unit, 0.16)
			a.way = way.Magnitude > 0.2 and way.Unit or V(d.X, 0, d.Z).Unit
		end
		signs[a.s.sign].draw(a.sign, CFrame.lookAt(floor, floor + a.way), radius, t)
	end
	local n = #a.motes
	for i, m in a.motes do
''')
f.r('''
-- Called right before SkillShow.Play,''','''function finish.laugh(cf, s) -- cloud boils up all round, and laughs in rings
	around(cf, 14, 6, function(at, i)
		local p = orb((at * CFrame.new(0, 1.5, 0)).Position, 1, i % 3 == 0 and s.main or s.core)
		FX.Tween(p, 0.4, { Size = V(1, 1, 1) * (i % 2 == 0 and 5 or 3.6), CFrame = at * CFrame.new(0, i % 2 == 0 and 3 or 7, -6) }, "Back")
		task.delay(0.55, function()
			FX.Fade(p, 0.4, { Size = V(0.05, 0.05, 0.05), CFrame = p.CFrame + V(0, 4, 0), Transparency = 0 }, "Quad", "In")
		end)
	end)
	for i = 0, 3 do
		task.delay(i * 0.09, ring, cf * CFrame.new(0, 0.5 + i * 0.3, 0), 2, 17 - i * 2, i % 2 == 0 and s.main or s.core, 0.5)
	end
end
function finish.nineblades(cf, s) -- nine swords, one after the other, points down
	around(cf, 9, 9, function(at, i)
		task.delay(i * 0.035, function()
			local lean = CFrame.Angles(0.22, 0, 0)
			local b = box(at * lean * CFrame.new(0, 24, 0), V(1.3, 11, 0.3), i % 3 == 0 and s.core or s.main)
			local g = box(at * lean * CFrame.new(0, 29, 0), V(3, 0.5, 0.6), deep(s))
			FX.Tween(b, 0.14, { CFrame = at * lean * CFrame.new(0, 5, 0) }, "Quad", "In")
			FX.Tween(g, 0.14, { CFrame = at * lean * CFrame.new(0, 10, 0) }, "Quad", "In")
			task.delay(0.55, function()
				FX.Fade(b, 0.3, { Size = V(0.04, 12, 0.04), Transparency = 0 }, "Quad", "In")
				FX.Fade(g, 0.3, { Size = V(0.04, 0.04, 0.04), Transparency = 0 }, "Quad", "In")
			end)
		end)
	end)
end
-- a cross of two strokes that rises and is gone
local function cross(cf: CFrame, size: number, up: number, color: Color3, t: number)
	for i = 1, 2 do
		local p = box(cf, i == 1 and V(size, size * 0.2, size * 0.3) or V(size * 0.3, size * 0.21, size), color)
		FX.Fade(p, t, { CFrame = cf + V(0, up, 0), Size = p.Size * 0.05, Transparency = 0 }, "Quad", "In")
	end
end
function finish.theatre(cf, s) -- the operating room lights up
	for i = 0, 2 do
		ring(cf * CFrame.new(0, 0.5 + i * 0.2, 0), 1, 18 - i * 5, i == 1 and s.core or s.main, 0.8 - i * 0.1, i == 1)
	end
	for i = -3, 3 do -- its grid
		for _, turn in { 0, math.pi / 2 } do
			local b = box(cf * CFrame.Angles(0, turn, 0) * CFrame.new(i * 4, 0.45, 0), V(0.22, 0.1, 2 * math.sqrt(170 - 16 * i * i)), s.main)
			FX.Fade(b, 0.9, { Size = V(0.02, 0.1, b.Size.Z), Transparency = 0 }, "Quad", "In")
		end
	end
	around(cf, 6, 9, function(at, i)
		cross(screen(at, 2 + i % 2 * 2, 0), 3.4, 9, s.core, 0.95)
	end)
end
function finish.pressure(cf, s) -- the air itself gives way
	for i = 0, 4 do
		task.delay(i * 0.06, ring, cf * CFrame.new(0, 0.5 + i * 1.4, 0), 2, 19 - i * 2.4, i % 2 == 0 and s.main or deep(s), 0.55, i == 0)
	end
	around(cf, 8, 15, function(at, i)
		bolt((cf * CFrame.new(0, 2, 0)).Position, at.Position + V(0, i % 2 == 0 and 3 or 10, 0), i % 2 == 0 and s.core or s.main, 0.6, i % 2 == 0 and 0.3 or 0.65)
	end)
end
function finish.blackfire(cf, s) -- black fire in a crimson edge
	around(cf, 8, 9, function(at, i)
		task.delay(i * 0.02, function()
			flameUp(at, 1.7, i % 2 == 0 and 5 or 7.5, s.main, 0.95)
			flameUp(at * CFrame.new(0, 0, 0.8), 1.1, i % 2 == 0 and 4 or 6, s.core, 0.95)
		end)
	end)
end
function finish.foxes(cf, s) -- nine tails fan out behind the blow
	for i = 1, 9 do
		local lean = (i - 5) * 0.24
		task.delay(math.abs(i - 5) * 0.03, function()
			for j = 1, 5 do
				local u = j / 5
				local spot = cf * CFrame.new(0, 1, -3) * CFrame.Angles(0, 0, -lean * (0.7 + 0.5 * u)) * CFrame.new(0, 17 * u, 0)
				local p = orb((cf * CFrame.new(0, 1, -3)).Position, 0.6, j == 5 and s.core or s.main)
				FX.Tween(p, 0.3, { CFrame = spot, Size = V(1, 1, 1) * (1.4 + 2.6 * math.sin(math.pi * u * 0.88)) }, "Back")
				task.delay(0.6, function()
					FX.Fade(p, 0.32, { Size = V(0.05, 0.05, 0.05), Transparency = 0 }, "Quad", "In")
				end)
			end
		end)
	end
end
function finish.bloodmoon(cf, s) -- the moon turns once over the boss
	local mid = facing((cf * CFrame.new(0, 13, 0)).Position, 8)
	for i = 0, 2 do
		local m = mesh("FX_Slash", mid * CFrame.new(0, i * 0.25, 0), V(1, 2, 1), i == 1 and s.core or i == 0 and s.main or deep(s), 0)
		local r = 12 - i * 2.6
		FX.Tween(m, 0.4, { Size = SLASH * V(r, 2, r), CFrame = mid * CFrame.new(0, i * 0.25, 0) * CFrame.Angles(0, 2.2 + i * 0.3, 0) * FX.FLIP }, "Back")
		task.delay(0.6, function()
			FX.Fade(m, 0.35, { Size = SLASH * V(r * 1.1, 2, 0.02), Transparency = 0 }, "Quad", "In")
		end)
	end
	around(cf, 7, 11, function(at, i)
		flameUp(at, 1.1, i % 2 == 0 and 4 or 6, i % 2 == 0 and s.core or s.main, 0.9)
	end)
end

-- Called right before SkillShow.Play,''')
f.r('	if tier.Awake and not data.Mimic then\n','	if tier.Awake and not data.Mimic and not s.keep then\n')
f.r('''
-- PowerFX owns the table of effects''','''---- wave 2
local function own(hero: string): Style
	return styleOf(hero, Awakening.MAX_LEVEL) :: Style
end
local function on(at: Vector3, up: number): Vector3
	return V(at.X, FLOOR + up, at.Z)
end

function kinds.awlaugh(at, _, d) -- he does not shrink back, he laughs
	local s = own("RubberCaptain")
	for i = 0, 2 do
		task.delay(i * 0.1, ring, on(at, 0.4 + i * 0.15), 1, d.Radius * (1.5 - i * 0.25), i % 2 == 0 and s.main or s.core, 0.45)
	end
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		local p = orb(on(at, 1.4), 0.8, i % 3 == 0 and s.main or s.core)
		FX.Fade(p, 0.6, { CFrame = CFrame.new(on(at, 2 + i % 3) + V(math.cos(a), 0, math.sin(a)) * d.Radius), Size = V(1, 1, 1) * 0.1, Transparency = 0 }, "Quad")
	end
	FX.Sound("jump", 0.5, 1.3)
	FX.Shake(0.8)
end

function kinds.awblade(at, _, d) -- one of the three swords of shadow
	local s = own("TriplePirate")
	local spot, turn = on(at, 0), CFrame.Angles(0, (d.Index or 1) * 2.1, 0)
	local lean = CFrame.new(spot) * turn * CFrame.Angles(0.45, 0, 0)
	local parts = { { box(AWAY, V(1.1, 8, 0.28), s.main), 4.2 }, { box(AWAY, V(0.35, 7.6, 0.34), s.core), 4.2 }, { box(AWAY, V(2.6, 0.45, 0.6), deep(s)), 8.2 } }
	for _, p in parts do
		local b = p[1] :: Part
		b.CFrame = lean * CFrame.new(0, (p[2] :: number) + 17, 0)
		FX.Tween(b, d.Time, { CFrame = lean * CFrame.new(0, p[2] :: number, 0) }, "Quad", "In")
	end
	task.delay(d.Time, function()
		for i = -1, 1, 2 do -- the cut it leaves, corner to corner
			local out = (CFrame.new(spot) * turn * CFrame.Angles(0, i * 0.8, 0)).LookVector * d.Radius
			local cut = box(CFrame.lookAt(spot + V(0, 1.6, 0), spot + V(0, 1.6, 0) + out), V(0.7, 0.16, d.Radius * 2), i == 1 and s.main or s.core)
			FX.Fade(cut, 0.34, { Size = V(0.02, 0.1, d.Radius * 2.5), Transparency = 0 }, "Quad", "In")
		end
		ring(spot + V(0, 0.4, 0), 1, d.Radius, s.main, 0.4)
		FX.Sound("slash", 0.85 + 0.12 * (d.Index or 1), 1.1)
		FX.Shake(0.7)
		task.delay(0.18, function()
			for _, p in parts do
				local b = p[1] :: Part
				FX.Fade(b, 0.25, { Size = V(0.03, b.Size.Y, 0.03), Transparency = 0 }, "Quad", "In")
			end
		end)
	end)
end

function kinds.awheal(at, _, d) -- a heart is back: the lamp comes down over everybody
	local s = own("SpottedSurgeon")
	ring(on(at, 0.4), 0.6, d.Radius, s.core, 0.6)
	ring(on(at, 0.55), 0.4, d.Radius * 0.75, s.main, 0.75)
	for i = 0, 2 do
		local h = mesh("FX_Ring", CFrame.new(on(at, 7 + i * 1.6)), V(2.6 - i * 0.6, 2, 2.6 - i * 0.6), i % 2 == 0 and s.main or s.core, 0)
		FX.Fade(h, 0.7 + i * 0.12, { CFrame = CFrame.new(on(at, 0.5)), Transparency = 0, Size = RING * V(3.4, 0.5, 3.4) }, "Quad", "In")
	end
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		cross(screen(CFrame.new(on(at, 0) + V(math.cos(a), 0, math.sin(a)) * d.Radius * 0.6), 1 + i % 2, 0), 1.7, 6, s.core, 1.1)
	end
	FX.Sound("chime", 1.2, 0.9)
end

local function ballOf(id: any): BasePart?
	for part in auras do
		if part:GetAttribute("BallId") == id then
			return part :: BasePart
		end
	end
	return nil
end
function kinds.awpressure(at, _, d) -- as long as he stares, wave after wave goes out from him, up to the boss
	local s = own("CrimsonCaptain")
	local nextAt, n = 0, 0
	play(d.Duration, function(age, free)
		if age < nextAt or not free then
			return
		end
		nextAt, n = age + 0.55, n + 1
		local ball = ballOf(d.BallId)
		if ball then
			local spot = on(ball.Position, 0.35)
			ring(spot, 2, 13, n % 2 == 0 and s.main or deep(s), 0.6)
			ring(spot + V(0, 0.15, 0), 1.5, 9, s.core, 0.4)
		end
		local boss = GameConfig.Boss.ShadowShogun.Position
		ring(on(boss, 0.5), 9, 3, s.main, 0.5) -- and closes round him
		for i = -1, 1, 2 do
			local side = on(boss, 11) + V(i * 6, 0, 5)
			bolt(side, side + V(-i * 1.5, -9, 1), n % 2 == 0 and s.main or s.core, 0.3, 0.3)
		end
	end, function() end)
	FX.Sound("sub", 0.8, 0.9)
end

function kinds.awcrescent(at, _, d) -- the third wave, straight up the middle
	if SkillShow.Active then
		return
	end
	local s = own("CrimsonCaptain")
	local a, b = on(at, 3.1), on(d.To, 3.1)
	local cf = CFrame.lookAt(a, b)
	for i, look in { { deep(s), 1.25 }, { s.main, 1 }, { s.core, 0.55 } } do
		local w = d.Width * (look[2] :: number)
		local m = mesh("FX_Slash", cf * CFrame.new(0, i * 0.1, 0), V(w, 1.5, w), look[1] :: Color3, 0)
		FX.Tween(m, 0.34, { CFrame = CFrame.new(b) * cf.Rotation * CFrame.new(0, i * 0.1, 0) * FX.FLIP }, "Quad", "In")
		task.delay(0.34, function()
			FX.Fade(m, 0.22, { Size = SLASH * V(w * 2, 1, 0.02), Transparency = 0 }, "Quad")
		end)
	end
end

function kinds.aweye(at, _, d) -- black fire with a crimson rim: who burns in it is hurt more by everybody
	local s = own("CrimsonAvenger")
	kinds.awburn(at, s.main, { Points = d.Points, Time = d.Time, Core = s.core })
	for i, p in d.Points do
		if i > 24 then
			break
		end
		ring(on(p, 0.4), 3.4, 1.2, s.main, 0.35)
		local lid = mesh("FX_Ring", screen(CFrame.new(on(p, 0)), 4.4, 0), V(0.2, 1.5, 0.05), s.main, 0)
		local slit = box(lid.CFrame * CFrame.new(0, 0.1, 0), V(0.26, 0.2, 0.05), s.core)
		FX.Tween(lid, 0.16, { Size = RING * V(1.5, 1.5, 0.85) }, "Back") -- an eye opens over it
		FX.Tween(slit, 0.16, { Size = V(0.26, 0.2, 1.3) }, "Back")
		task.delay(0.6, function()
			FX.Fade(lid, 0.16, { Size = RING * V(1.7, 1.5, 0.03), Transparency = 0 }, "Quad", "In")
			FX.Fade(slit, 0.16, { Size = V(0.2, 0.2, 0.03), Transparency = 0 }, "Quad", "In")
		end)
	end
end

function kinds.awfox(at, _, d) -- a clone throws itself at the boss as a fox of fire
	local s = own("FoxRascal")
	local a = on(at, 1.8)
	local b = d.To + V(rng:NextNumber(-3, 3), rng:NextNumber(0, 5), 3)
	local cf = CFrame.lookAt(a, b)
	local head = orb(a, 1.7, s.main)
	local snout = orb(a, 0.9, s.core)
	local ears = { mesh("FX_Flame", AWAY, V(0.3, 0.55, 0.3), s.main, 0), mesh("FX_Flame", AWAY, V(0.3, 0.55, 0.3), s.main, 0) }
	local tail = {}
	for i = 1, 4 do
		tail[i] = orb(a, 1.5 - i * 0.25, i >= 3 and s.core or s.main)
	end
	ring(on(at, 0.4), 0.5, 3.4, s.main, 0.3)
	local function way(k: number): Vector3
		return a:Lerp(b, k) + V(0, math.sin(k * math.pi) * 5, 0)
	end
	play(d.Time, function(age)
		local k = math.clamp(age / d.Time, 0, 1) ^ 1.6
		local p = CFrame.new(way(k)) * cf.Rotation
		head.CFrame, snout.CFrame = p, p * CFrame.new(0, -0.2, -0.9)
		for i, e in ears do
			e.CFrame = p * CFrame.new(i == 1 and -0.55 or 0.55, 1.05, 0.1)
		end
		for i, e in tail do
			e.CFrame = CFrame.new(way(math.max(0, k - i * 0.045))) * cf.Rotation * CFrame.new(0, 0, 0.6 + i * 0.55)
		end
	end, function()
		for _, list in { { head, snout }, ears, tail } :: { { BasePart } } do
			for _, p in list do
				p:Destroy()
			end
		end
		burst(facing(b, 1), 3.4, s)
		FX.Sound("slash", 1.3, 0.5)
	end)
end

function kinds.awmeteor(at, _, d) -- a splinter of the red moon
	local s = own("CrimsonMoon")
	local spot = on(at, 0.8)
	local from = spot + V(10, 30, -12)
	local rock, glow = orb(from, 3.2, deep(s)), orb(from, 2.5, s.main)
	local fire = {}
	for i = 1, 3 do
		fire[i] = mesh("FX_Flame", AWAY, V(1.5 - i * 0.3, 2.6 - i * 0.4, 1.5 - i * 0.3), i == 3 and s.core or s.main, 0)
	end
	local back = CFrame.lookAt(spot, from) * CFrame.Angles(-math.pi / 2, 0, 0) -- Y points back up its way
	ring(on(at, 0.35), d.Radius, d.Radius * 0.9, s.main, d.Time + 0.1) -- where it will hit
	play(d.Time, function(age)
		local p = from:Lerp(spot, math.clamp(age / d.Time, 0, 1) ^ 1.4)
		rock.CFrame, glow.CFrame = CFrame.new(p), CFrame.new(p + (spot - from).Unit * 0.6)
		for i, e in fire do
			e.CFrame = CFrame.new(p) * back.Rotation * CFrame.new(0, 2.2 + i * 0.5, 0) * CFrame.Angles(0, age * 14 + i, 0)
		end
	end, function()
		rock:Destroy()
		glow:Destroy()
		for _, e in fire do
			e:Destroy()
		end
		burst(CFrame.new(on(at, 0.42)), d.Radius * 0.8, s)
		for i = 1, 5 do
			local a = i / 5 * math.pi * 2
			flameUp(CFrame.new(on(at, 0.3) + V(math.cos(a), 0, math.sin(a)) * d.Radius * 0.55), 0.7, 2 + i % 2, i % 2 == 0 and s.core or s.main, 0.6)
		end
		FX.Rubble(on(at, 0.3), 7, 9, deep(s))
		FX.Sound("blastBig", 1.3, 0.7)
		FX.Shake(0.9)
	end)
end

-- PowerFX owns the table of effects''')
f.r('				if s and s.tier.Awake and not d.Mimic and kind','				if s and s.tier.Awake and not s.keep and not d.Mimic and kind')
f.r('''				if s and typeof(at) == "Vector3" and not (d.Launch''','''				if s and typeof(at) == "Vector3" and kind ~= "piercezone" and not (d.Launch''')
f.r('''			if s.tier.Awake then
				d = table.clone(d)
				d.Color = s.main''','''			if s.tier.Awake and not s.keep then
				d = table.clone(d)
				d.Color = s.main''')
f.save(); h.save()
