"""Awakening Wave 5: one-time patch of Client/AwakeningFX (already applied - do not rerun)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
p=R+'/src/Client/AwakeningFX.luau'; b=open(p,'rb').read().decode('utf8'); crlf='\r\n' in b; t=b.replace('\r\n','\n')
def r(x,y,n=1):
    global t
    assert t.count(x)==n,(t.count(x),x[:90]); t=t.replace(x,y)
r('''Finish = "clock", Sign = "knives", Keep = true },
''','''Finish = "clock", Sign = "knives", Keep = true },
	-- wave 5
	OrangeReaper = { Shape = "spirit", Main = Color3.fromHex("56C8FF"), Core = Color3.fromHex("F07A1E"), Finish = "eclipse", Sign = "crescents", Keep = true },
	SnowMaiden = { Shape = "spirit", Main = Color3.fromHex("A9CDEB"), Core = Color3.fromHex("C9B4EC"), Finish = "snowfall", Sign = "snow", Keep = true },
	SpinningCaptain = { Shape = "spark", Main = Color3.fromHex("7C8BA6"), Core = Color3.fromHex("C24455"), Finish = "bladestorm", Sign = "cables", Keep = true },
	WallBreaker = { Shape = "flame", Main = Color3.fromHex("C9A27E"), Core = Color3.fromHex("F5D64A"), Finish = "wallbreak", Sign = "steam", Keep = true },
	SpikyAngler = { Shape = "spark", Main = Color3.fromHex("FFB02E"), Core = Color3.fromHex("FFF0C0"), Finish = "threehands", Sign = "hands", Keep = true },
	SilverAssassin = { Shape = "spark", Main = Color3.fromHex("BFC7D6"), Core = Color3.fromHex("A87CFF"), Finish = "thunderclaw", Sign = "arcs", Keep = true },
	ShadowSovereign = { Shape = "spirit", Main = Color3.fromHex("5B3FA8"), Core = Color3.fromHex("D9CCFF"), Finish = "throne", Sign = "shade", Keep = true },
	GoldenDancer = { Shape = "spark", Main = Color3.fromHex("E8C98A"), Core = Color3.fromHex("FFFFFF"), Finish = "lightdance", Sign = "glitter", Keep = true },
''')
r('''------------------------------------------------------------------ the aura
type Mote''','''---- wave 5
local function many(n: number, make: (number) -> BasePart): { BasePart }
	local list: { BasePart } = {}
	for i = 1, n do
		list[i] = make(i)
	end
	return list
end
-- A sickle moon in the plane of `face` (X and Z), 18 parts: its own colour in front of an edge of the core colour.
-- `turn`: 0 = the belly to +Z.
local HORN = 9
local function moonParts(s: Style): { BasePart }
	return many(HORN * 2, function(i)
		return box(AWAY, V(1, 1, 1), i <= HORN and s.main or s.core)
	end)
end
local function moonPose(list: { BasePart }, face: CFrame, r: number, turn: number)
	for i = 0, HORN - 1 do
		local u = i / (HORN - 1) * 2 - 1
		local fat = math.sqrt(math.max(0.012, 1 - u * u))
		local arm = face * CFrame.Angles(0, turn + u * 1.95, 0)
		local long = r * 3.9 / (HORN - 1) * 1.18
		list[i + 1].Size, list[i + 1].CFrame = V(long, r * 0.12, r * 0.42 * fat), arm * CFrame.new(0, r * 0.04, r * (0.8 + 0.1 * fat))
		list[HORN + i + 1].Size, list[HORN + i + 1].CFrame = V(long * 1.12, r * 0.08, r * 0.3 * fat), arm * CFrame.new(0, 0, r * (0.86 + 0.3 * fat))
	end
end
signs.crescents = { -- the black moon stands behind him with a red edge, two small ones chase each other round his feet
	Stage = 1.35,
	make = function(s)
		local list = moonParts(s)
		table.move(moonParts(s), 1, HORN * 2, #list + 1, list)
		table.move(moonParts(s), 1, HORN * 2, #list + 1, list)
		return list
	end,
	draw = function(list, at, r, t)
		moonPose(table.move(list, 1, 18, 1, {}), screen(at, r * 2.45, r * 0.6), r * 1.15, math.pi * 0.62 + 0.12 * math.sin(t * 2.2))
		for i = 1, 2 do
			local p = CFrame.new(at.Position + V(0, r * (0.42 + 0.12 * math.sin(t * 4 + i)), 0)) * CFrame.Angles(0, -t * 3.4 + i * math.pi, 0) * CFrame.new(0, 0, r * 1.15) * CFrame.Angles(0.25, 0, 0)
			moonPose(table.move(list, i * 18 + 1, i * 18 + 18, 1, {}), p, r * 0.75, 0)
		end
	end,
}
-- A snow crystal in the plane of `face`, 15 parts.
local function flakeParts(s: Style): { BasePart }
	return many(15, function(i)
		return box(AWAY, V(1, 1, 1), i <= 3 and s.core or i % 2 == 0 and s.main or s.core)
	end)
end
local function flakePose(list: { BasePart }, face: CFrame, r: number, turn: number)
	for i = 1, 3 do
		list[i].Size, list[i].CFrame = V(r * 0.13, r * 0.1, r * 2), face * CFrame.Angles(0, turn + i * math.pi / 3, 0)
	end
	for i = 0, 5 do
		local tip = face * CFrame.Angles(0, turn + i * math.pi / 3, 0) * CFrame.new(0, r * 0.02, r * 0.52)
		for j = 0, 1 do
			local lean = j == 0 and 0.85 or -0.85
			list[4 + i * 2 + j].Size, list[4 + i * 2 + j].CFrame = V(r * 0.1, r * 0.09, r * 0.46), tip * CFrame.Angles(0, lean, 0) * CFrame.new(0, 0, r * 0.22)
		end
	end
end
signs.snow = { -- one great crystal turns behind her, small ones come down round her
	Stage = 1.3,
	make = function(s)
		local list = flakeParts(s)
		for i = 16, 33 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and s.main or s.core)
		end
		return list
	end,
	draw = function(list, at, r, t)
		flakePose(list, screen(at, r * 1.75, r * 1), r * (1.55 + 0.05 * math.sin(t * 3)), t * 0.5)
		for i = 0, 5 do
			local k = (t * 0.45 + i / 6) % 1
			local a = i * 2.4 + t * 0.7
			local d = r * 0.5 * math.min(1, k * 6, (1 - k) * 6)
			local spot = screen(CFrame.new(at.Position + V(math.sin(a), 0, math.cos(a)) * r * 1.55), r * 2.5 * (1 - k) + r * 0.15, 0)
			for j = 1, 3 do
				local q = list[15 + i * 3 + j]
				q.Size, q.CFrame = V(d * 0.2, r * 0.05, math.max(0.02, d)), spot * CFrame.Angles(0, t * 1.6 + i + j * math.pi / 3, 0)
			end
		end
	end,
}
-- One of his blades along Z, its point at -Z, 3 parts.
local function bladeParts(s: Style): { BasePart }
	return { box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), deep(s)) }
end
local function bladePose(list: { BasePart }, cf: CFrame, long: number)
	list[1].Size, list[1].CFrame = V(long * 0.05, long * 0.07, long * 0.72), cf * CFrame.new(-long * 0.06, 0, -long * 0.14)
	list[2].Size, list[2].CFrame = V(long * 0.13, long * 0.05, long * 0.7), cf * CFrame.new(long * 0.02, 0, -long * 0.12)
	list[3].Size, list[3].CFrame = V(long * 0.1, long * 0.09, long * 0.26), cf * CFrame.new(0, 0, long * 0.36)
end
signs.cables = { -- steel cable wound round him like a gyroscope, two blades of shadow ride on it
	Stage = 1.2,
	make = function(s)
		local list = many(4, function(i)
			return mesh("FX_Ring", AWAY, 1, i % 2 == 0 and s.core or s.main, 0)
		end)
		table.move(bladeParts(s), 1, 3, 5, list)
		table.move(bladeParts(s), 1, 3, 8, list)
		return list
	end,
	draw = function(list, at, r, t)
		local mid = CFrame.new(at.Position + V(0, r * 1.05, 0))
		for i = 1, 4 do
			local w = r * (1.62 + 0.07 * i)
			list[i].Size = RING * V(w, 1, w)
			list[i].CFrame = mid * CFrame.Angles(0, t * (i % 2 == 0 and 3 or -2.4) + i * 1.57, 0) * CFrame.Angles(0.5 + i * 0.17, 0, 0)
		end
		for i = 0, 1 do
			local p = mid * CFrame.Angles(0, -t * 7 + i * math.pi, 0) * CFrame.new(r * 2, -r * 0.35, 0) * CFrame.Angles(0, 0.35, -0.25)
			bladePose({ list[5 + i * 3], list[6 + i * 3], list[7 + i * 3] }, p, r * 1.75)
		end
	end,
}
signs.steam = { -- golden steam boils off him in two thick plumes, lightning runs through it
	Stage = 1.25,
	make = function(s)
		local list = many(14, function(i)
			return orb(AWAY.Position, 1, i % 3 == 0 and s.core or i % 3 == 1 and s.main or deep(s))
		end)
		for i = 15, 20 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and s.core or s.main)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local front = CFrame.lookAt(at.Position, at.Position + lens)
		for i = 1, 14 do -- off his two shoulders, wider as it climbs
			local side = i % 2 == 0 and 1 or -1
			local k = (t * 0.75 + i / 14) % 1
			local d = r * (0.3 + 0.62 * k) * math.min(1, (1 - k) * 4) * (1 + 0.1 * math.sin(t * 11 + i * 2))
			list[i].Size = V(d, d, d)
			list[i].CFrame = front * CFrame.new(side * r * (0.75 + 0.85 * k + 0.12 * math.sin(t * 5 + i)), r * (0.5 + 2.7 * k), r * (0.85 + 0.35 * k))
		end
		for i = 1, 6 do
			local beat = math.floor(t * 10 + i * 0.5)
			local a, up = beat * 1.9 + i * 1.05, (beat * 0.37 + i * 0.29) % 1
			list[14 + i].Size = V(r * 0.09, r * 0.09, r * (0.4 + 0.35 * up))
			list[14 + i].CFrame = (beat + i) % 3 ~= 0 and CFrame.new(at.Position) * CFrame.Angles(0, a, 0) * CFrame.new(0, r * (0.3 + 1.3 * up), r * 1.4) * CFrame.Angles(a, 0.8, 0) or AWAY
		end
	end,
}
-- The three hands of the game as emblems `w` across, in the plane of `face` (Y to the lens, Z up). 1 rock, 2 scissors, 3 paper.
local function handParts(s: Style, kind: number): { BasePart }
	if kind == 1 then
		return { mesh("GiantFist", AWAY, 0.1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0) }
	elseif kind == 2 then
		return { box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.core), mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.main, 0) }
	end
	return { box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), s.main) }
end
local FIST_WIDE = math.max(FISTS.X, FISTS.Y)
local function handPose(list: { BasePart }, kind: number, face: CFrame, w: number, t: number)
	if kind == 1 then
		list[1].Size, list[1].CFrame = FISTS * (w * 0.72 / FIST_WIDE), face * CFrame.Angles(math.pi / 2, 0, 0) * FX.FLIP
		list[2].Size, list[2].CFrame = RING * V(w * 0.6, 1.2, w * 0.6), face * CFrame.new(0, -w * 0.2, 0)
	elseif kind == 2 then
		local open = 0.3 + 0.2 * math.sin(t * 9) -- it snips
		for i = 1, 2 do
			local arm = face * CFrame.new(0, i * w * 0.05, -w * 0.05) * CFrame.Angles(0, i == 1 and open or -open, 0)
			list[i].Size, list[i].CFrame = V(w * 0.15, w * 0.08, w * 0.8), arm * CFrame.new(0, 0, w * 0.18)
			list[2 + i].Size, list[2 + i].CFrame = RING * V(w * 0.17, 1.5, w * 0.17), arm * CFrame.new(0, 0, -w * 0.36)
		end
	else
		local leaf = face * CFrame.Angles(0, 0.12 * math.sin(t * 4), 0)
		list[1].Size, list[1].CFrame = V(w * 0.72, w * 0.06, w * 0.92), leaf
		for i = 1, 3 do
			list[1 + i].Size, list[1 + i].CFrame = V(w * (i == 3 and 0.3 or 0.5), w * 0.08, w * 0.09), leaf * CFrame.new(i == 3 and w * 0.1 or 0, w * 0.02, w * (0.5 - i * 0.25))
		end
	end
end
signs.hands = { -- rock, scissors and paper float round him, the next one always on top
	Stage = 1.15,
	make = function(s)
		local list = handParts(s, 1)
		table.move(handParts(s, 2), 1, 4, 3, list)
		table.move(handParts(s, 3), 1, 4, 7, list)
		return list
	end,
	draw = function(list, at, r, t)
		local face = screen(at, r * 1.35, r * 0.85)
		local game = t * 0.55
		local turn = (math.floor(game) + math.clamp(game % 1 * 4 - 3, 0, 1)) * math.pi * 2 / 3 -- waits, then moves on
		for i, first in { 1, 3, 7 } do
			local a = turn + (i - 1) * math.pi * 2 / 3
			local top = (1 + math.cos(a)) / 2
			local p = face * CFrame.new(math.sin(a) * r * 1.9, 0, math.cos(a) * r * 0.7 + r * 0.75)
			handPose(table.move(list, first, first == 1 and 2 or first + 3, 1, {}), i, p, r * (0.85 + 0.42 * top), t)
		end
	end,
}
signs.arcs = { -- lightning stands in his hair and jumps round him from claw to claw
	Stage = 1.25,
	make = function(s)
		return many(24, function(i)
			return box(AWAY, V(1, 1, 1), i % 3 == 0 and s.core or i > 15 and s.core or s.main)
		end)
	end,
	draw = function(list, at, r, t)
		local step = math.floor(t * 13)
		local face = screen(at, r * 1.25, r * 0.85)
		for i = 1, 5 do -- five spikes of it, a new shape thirteen times a second
			local from = face * CFrame.Angles(0, (i - 3) * 0.5, 0) * CFrame.new(0, 0, r * 0.85)
			for j = 1, 3 do
				local lean = ((step * 7 + i * 5 + j * 3) % 7 - 3) * 0.13 + (j % 2 == 0 and 0.55 or -0.55)
				local long = r * (0.62 - 0.08 * math.abs(i - 3)) * (1.1 - j * 0.12)
				local bar = from * CFrame.Angles(0, lean, 0) * CFrame.new(0, 0, long / 2)
				local q = list[(i - 1) * 3 + j]
				q.Size, q.CFrame = V(r * (0.2 - j * 0.045), r * 0.08, long * 1.1), bar
				from = bar * CFrame.new(0, 0, long / 2) * CFrame.Angles(0, -lean, 0)
			end
		end
		for i = 0, 2 do -- and three arcs along the ground
			local a0 = step * 0.9 + i * 2.1
			for j = 1, 3 do
				local a, b = a0 + (j - 1) * 0.42, a0 + j * 0.42
				local w1, w2 = r * (1.55 + 0.3 * ((step + j + i) % 2)), r * (1.55 + 0.3 * ((step + j + 1 + i) % 2))
				local p, q = at.Position + V(math.sin(a) * w1, r * 0.55, math.cos(a) * w1), at.Position + V(math.sin(b) * w2, r * 0.55, math.cos(b) * w2)
				list[15 + i * 3 + j].Size, list[15 + i * 3 + j].CFrame = V(r * 0.1, r * 0.1, (q - p).Magnitude * 1.1), CFrame.lookAt((p + q) / 2, q)
			end
		end
	end,
}
signs.shade = { -- his shadow lies on the street like a pool, reaches out, and two eyes look out of the dark behind him
	Stage = 1.2,
	make = function(s)
		local list: { BasePart } = { orb(AWAY.Position, 1, INK), orb(AWAY.Position, 1, deep(s)) }
		for i = 3, 12 do
			list[i] = mesh("FX_Flame", AWAY, 0.1, i % 2 == 0 and INK or deep(s), 0)
		end
		for i = 13, 19 do
			list[i] = mesh("FX_Flame", AWAY, 0.1, i % 2 == 0 and s.main or deep(s), 0)
		end
		list[20], list[21] = box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.core)
		return list
	end,
	draw = function(list, at, r, t)
		local floor = CFrame.new(at.Position)
		local wide = r * (staged and 3.6 or 5) * (1 + 0.05 * math.sin(t * 2.4))
		list[1].Size, list[1].CFrame = V(wide, 0.16, wide), floor * CFrame.new(0, 0.1, 0)
		list[2].Size, list[2].CFrame = V(wide * 0.8, 0.16, wide * 0.8), floor * CFrame.new(0, 0.15, 0)
		for i = 1, 10 do -- tongues of it creep over the ground
			local h = r * (0.85 + 0.45 * math.sin(t * 3.1 + i * 2.3))
			list[2 + i].Size = FLAME * V(r * 0.36, h, r * 0.06)
			list[2 + i].CFrame = floor * CFrame.Angles(0, i * math.pi / 5 + 0.25 * math.sin(t * 1.3 + i), 0) * CFrame.new(0, 0.18, -wide * 0.44 - h * 0.7) * CFrame.Angles(-math.pi / 2, 0, 0)
		end
		local front = CFrame.lookAt(at.Position, at.Position + lens)
		for i = 1, 7 do -- the cloak behind him
			local h = r * (1.15 - 0.17 * math.abs(i - 4)) * (1 + 0.14 * math.sin(t * 6 + i * 1.9))
			list[12 + i].Size = FLAME * V(r * 0.42, h, r * 0.3)
			list[12 + i].CFrame = front * CFrame.new((i - 4) * r * 0.42, h * 0.95, r * 1.25)
		end
		local blink = t % 3.1 < 0.12 and 0.15 or 1
		for i = -1, 1, 2 do
			local eye = screen(at, r * 2.05, r * 0.95) * CFrame.new(i * r * 0.34, r * 0.3, 0) * CFrame.Angles(0, i * 0.35, 0)
			list[i == -1 and 20 or 21].Size, list[i == -1 and 20 or 21].CFrame = V(r * 0.42, r * 0.1, r * 0.15 * blink), eye
		end
	end,
}
signs.glitter = { -- a ribbon of light sweeps round her, and stars of four points flash up in it
	Stage = 1.15,
	make = function(s)
		local list = many(16, function(i)
			return box(AWAY, V(1, 1, 1), i % 4 < 2 and s.core or s.main)
		end)
		for i = 17, 30 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and s.main or s.core)
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 0, 7 do -- a star is two crossed strokes; each has its own moment
			local life = t * 0.9 + i * 0.37
			local n, k = math.floor(life), life % 1
			local a, up = n * 2.4 + i * 0.79, (n * 0.31 + i * 0.27) % 1
			local d = r * (0.95 + 0.4 * (i % 2)) * math.sin(k * math.pi)
			local p = screen(CFrame.new(at.Position + V(math.sin(a), 0, math.cos(a)) * r * 1.6), r * (0.35 + 2.1 * up), 0)
			list[i * 2 + 1].Size, list[i * 2 + 1].CFrame = V(d * 0.13, r * 0.07, math.max(0.02, d)), p
			list[i * 2 + 2].Size, list[i * 2 + 2].CFrame = V(math.max(0.02, d * 0.7), r * 0.07, d * 0.13), p
		end
		for i = 0, 13 do -- two arms of seven pieces, thin at the end
			local arm, j = i % 2, i // 2
			local function spot(k: number): Vector3
				local a = -t * 4.2 + arm * math.pi + k * 0.34
				return at.Position + V(math.sin(a) * r * 1.75, r * (0.95 + 0.6 * math.sin(a + t)), math.cos(a) * r * 1.75)
			end
			local p, q = spot(j), spot(j + 1)
			local w = r * 0.2 * (1 - j / 7.5)
			list[17 + i].Size, list[17 + i].CFrame = V(w * 0.4, w, (q - p).Magnitude * 1.12), CFrame.lookAt((p + q) / 2, q)
		end
	end,
}

------------------------------------------------------------------ the aura
type Mote''')
r('''function kinds.awburn(_, color, d)''','''---- the endings of wave 5
function finish.eclipse(cf, s) -- a black sun with a burning edge, and the moon that covered it breaks in two
	local mid = facing((cf * CFrame.new(0, 13, 0)).Position, 8)
	local list = { orb(AWAY.Position, 1, INK), mesh("FX_Shock", AWAY, 1, s.core, 0), mesh("FX_Ring", AWAY, 1, s.core, 0) }
	figure(list, 1.3, function(age, k)
		list[1].Size, list[1].CFrame = V(19, 1, 19) * k, mid * CFrame.new(0, -0.4, 0)
		list[2].Size, list[2].CFrame = SHOCK * V(12.5 * k, 2, 12.5 * k), mid * CFrame.new(0, -0.9, 0) * CFrame.Angles(0, age * 0.8, 0)
		list[3].Size, list[3].CFrame = RING * V(10.4 * k, 3, 10.4 * k), mid
	end)
	for side = -1, 1, 2 do
		local moon = moonParts(s)
		figure(moon, 1.1, function(age, k)
			local go = 1 - (1 - math.clamp((age - 0.28) / 0.6, 0, 1)) ^ 2
			moonPose(moon, mid * CFrame.new(side * 17 * go, 1.2, -3 * go), 10 * math.min(1, k * 1.3) * (1 - 0.35 * go), side * (math.pi / 2 + 0.7 * go))
		end)
	end
	task.delay(0.28, function()
		ring(cf * CFrame.new(0, 0.5, 0), 2, 19, s.main, 0.5, true)
		ring(cf * CFrame.new(0, 0.8, 0), 1, 14, s.core, 0.55)
	end)
end
function finish.snowfall(cf, s) -- the largest crystal of all, and the street freezes up round the boss
	local mid = facing((cf * CFrame.new(0, 13, 0)).Position, 6)
	local list = flakeParts(s)
	figure(list, 1.3, function(age, k)
		flakePose(list, mid, 14 * k, 0.9 * (1 - math.clamp(age / 0.45, 0, 1)) ^ 2)
	end)
	around(cf, 12, 13, function(at, i)
		task.delay(i % 4 * 0.05, crystal, at * CFrame.Angles(-0.25, 0, 0), 1.7, i % 3 == 0 and 11 or i % 2 == 0 and 5.5 or 8, i % 3 == 0 and s.core or s.main, 1.15)
	end)
	for i = 0, 2 do
		ring(mid * CFrame.new(0, 0.5 + i * 0.2, 0), 2, 18 - i * 4, i == 1 and s.core or s.main, 0.5 + i * 0.09, i == 0)
	end
end
function finish.bladestorm(cf, s) -- fourteen cuts from every side in half a second, inside three hoops of cable
	local mid = facing((cf * CFrame.new(0, 11, 0)).Position, -3)
	for i = 1, 14 do
		task.delay(i * 0.032, function()
			local cut = mid * CFrame.new(rng:NextNumber(-4, 4), i * 0.06, rng:NextNumber(-4, 4)) * CFrame.Angles(0, i * 2.4, 0)
			local w = i % 3 == 0 and 1.1 or 0.65
			local p = box(cut, V(w, 0.2, 4), i % 3 == 0 and s.core or i % 3 == 1 and s.main or INK)
			FX.Tween(p, 0.09, { Size = V(w, 0.2, 27) }, "Quad")
			task.delay(0.16, FX.Fade, p, 0.3, { Size = V(0.03, 0.1, 32), Transparency = 0 }, "Quad", "In")
		end)
	end
	local list = many(3, function(i)
		return mesh("FX_Ring", AWAY, 1, i == 2 and s.core or s.main, 0)
	end)
	local blades = { bladeParts(s), bladeParts(s) }
	figure(list, 1.2, function(age, k)
		for i = 1, 3 do
			local w = (10 + i * 1.6) * k
			list[i].Size, list[i].CFrame = RING * V(w, 3, w), cf * CFrame.new(0, 11, 0) * CFrame.Angles(0, age * (i % 2 == 0 and 7 or -6) + i, 0) * CFrame.Angles(0.5 + i * 0.3, 0, 0)
		end
	end)
	for i, blade in blades do -- and the pair of them stays standing, crossed
		figure(blade, 1.2, function(age, k)
			local side = i == 1 and 1 or -1
			local fall = 1 - math.clamp((age - 0.4) / 0.14, 0, 1)
			bladePose(blade, mid * CFrame.Angles(0, side * 0.75, 0) * CFrame.new(0, 1.4 + i * 0.3, 18 * fall), 23 * math.min(1, k * 1.3) * (age < 0.35 and 0.01 or 1))
		end)
	end
end
function finish.wallbreak(cf, s) -- a wall rises behind the boss, somebody roars, and there is no wall
	local mid = facing((cf * CFrame.new(0, 11, 0)).Position, 7)
	for row = -2, 2 do
		for col = -3, 3 do
			local spot = mid * CFrame.new(col * 4.6 + (row % 2 == 0 and 1.15 or -1.15), 0, row * 3.6)
			local color = (row * 3 + col) % 4 == 0 and s.core or (row + col) % 2 == 0 and s.main or deep(s)
			local p = box(spot * CFrame.new(0, 0, -16), V(4.3, 1.4, 3.3), color)
			FX.Tween(p, 0.16, { CFrame = spot }, "Quad")
			task.delay(0.36 + rng:NextNumber(0, 0.05), function()
				local out = V(col * 4.6, 0, row * 3.6)
				local way = out.Magnitude > 1 and out.Unit or V(0, 0, 1)
				FX.Fade(p, rng:NextNumber(0.5, 0.75), { CFrame = spot * CFrame.new(way * rng:NextNumber(12, 20) + V(0, rng:NextNumber(2, 9), 0)) * CFrame.Angles(rng:NextNumber(-4, 4), rng:NextNumber(-4, 4), 0), Size = V(0.3, 0.2, 0.3), Transparency = 0 }, "Quad")
			end)
		end
	end
	task.delay(0.34, function()
		for i = 0, 4 do -- the roar
			task.delay(i * 0.07, ring, mid * CFrame.new(0, 1.8 + i * 0.2, 0), 1.5, 21 - i * 2, i % 2 == 0 and s.main or s.core, 0.5, i == 0)
		end
		around(cf, 8, 9, function(at, i)
			flameUp(at, 2.6, i % 2 == 0 and 8 or 5.5, i % 2 == 0 and s.core or s.main, 0.95)
		end)
		FX.Shake(1.4)
	end)
end
function finish.threehands(cf, s) -- rock! scissors! paper! each larger than the last
	local mid = facing((cf * CFrame.new(0, 12, 0)).Position, 0)
	for i = 1, 3 do
		task.delay((i - 1) * 0.17, function()
			local list = handParts(s, i)
			local spot = mid * CFrame.new((2 - i) * 13, 2, i == 2 and 5 or 0)
			local w = 10 + i
			figure(list, 1.35 - i * 0.12, function(age, k)
				handPose(list, i, spot * CFrame.new(0, 14 * (1 - math.clamp(age / 0.12, 0, 1)), 0), w * k, age)
			end)
			task.delay(0.1, function()
				ring(spot, 1, 9, i % 2 == 0 and s.core or s.main, 0.4, true)
				shards(spot, 8, 9, s, 0.4)
				FX.Sound("punch", 0.8 + i * 0.15, 0.8)
			end)
		end)
	end
end
function finish.thunderclaw(cf, s) -- five claws of lightning tear down across the boss, then five back
	local mid = facing((cf * CFrame.new(0, 11, 0)).Position, -3)
	for pass = 0, 1 do
		task.delay(pass * 0.2, function()
			local side = pass == 0 and 1 or -1
			for i = -2, 2 do
				local bow = 12 - math.abs(i) * 1.4
				local a = (mid * CFrame.new(side * bow + i * 3, 0.5, bow)).Position
				local b = (mid * CFrame.new(-side * bow + i * 3, 0.5, -bow)).Position
				bolt(a, b, pass == 0 and s.main or s.core, 0.75, 0.75 - math.abs(i) * 0.1)
			end
			ring(mid, 2, 17, pass == 0 and s.core or s.main, 0.4, pass == 1)
			FX.Sound("zap", 0.9 + pass * 0.3, 1.1)
		end)
	end
	local foot = (cf * CFrame.new(0, 0.6, 0)).Position
	task.delay(0.36, function()
		around(cf, 10, 16, function(at, i)
			bolt(foot, at.Position + V(0, i % 2 * 3, 0), i % 2 == 0 and s.core or s.main, 0.6, 0.4)
		end)
	end)
end
function finish.throne(cf, s) -- the street turns to shadow, his army stands up out of it, and over them the king
	local pool = { orb(AWAY.Position, 1, INK), orb(AWAY.Position, 1, deep(s)) }
	figure(pool, 1.35, function(_, k)
		pool[1].Size, pool[1].CFrame = V(42 * k, 0.5, 34 * k), cf * CFrame.new(0, 0.2, 2)
		pool[2].Size, pool[2].CFrame = V(35 * k, 0.5, 27 * k), cf * CFrame.new(0, 0.32, 2)
	end)
	around(cf, 10, 13, function(at, i)
		local man = { mesh("FX_Flame", AWAY, 0.1, i % 2 == 0 and deep(s) or INK, 0), box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.core) }
		figure(man, 1.2, function(age, k)
			local h = 3.6 * math.clamp((age - i % 3 * 0.05) / 0.2, 0.01, 1) * k
			local spot = cf * CFrame.new(cf:PointToObjectSpace(at.Position))
			man[1].Size, man[1].CFrame = FLAME * V(1.5 * k, h, 1.2 * k), spot * CFrame.new(0, h, 0)
			for j = 1, 2 do
				man[1 + j].Size, man[1 + j].CFrame = V(0.75, 0.28, 0.3) * k, spot * CFrame.new(j == 1 and 0.6 or -0.6, h * 1.05, 1.9)
			end
		end)
	end)
	local king = facing((cf * CFrame.new(0, 13, 0)).Position, 7)
	local body = many(7, function(i)
		return mesh("FX_Flame", AWAY, 0.1, i % 2 == 0 and s.main or deep(s), 0)
	end)
	figure(body, 1.3, function(age, k)
		for i = 1, 7 do
			local h = (9.5 - 1.6 * math.abs(i - 4)) * k * (1 + 0.07 * math.sin(age * 16 + i * 2))
			body[i].Size, body[i].CFrame = FLAME * V(2.6 * k, h, 1), king * CFrame.new((i - 4) * 4, 0, h - 13) * CFrame.Angles(math.pi / 2, 0, 0)
		end
	end)
	local eyes = many(2, function()
		return box(AWAY, V(1, 1, 1), s.core)
	end)
	figure(eyes, 1.25, function(age, k)
		for i = 1, 2 do
			local side = i == 1 and 1 or -1
			eyes[i].Size, eyes[i].CFrame = V(4.2 * k, 0.4, 1.3 * k * math.clamp((age - 0.25) / 0.12, 0.02, 1)), king * CFrame.new(side * 3.6, 3.5, 2) * CFrame.Angles(0, side * 0.35, 0)
		end
	end)
end
-- a star of four points, `d` high, in the plane of `face`; wiped away by itself
local function glint(face: CFrame, d: number, color: Color3, t: number)
	for i = 1, 2 do
		local long = i == 1 and d or d * 0.66
		local p = box(face * CFrame.Angles(0, i == 1 and 0 or math.pi / 2, 0), V(d * 0.13, 0.12, d * 0.1), color)
		FX.Tween(p, t * 0.3, { Size = V(d * 0.13, 0.12, long) }, "Back")
		task.delay(t * 0.5, FX.Fade, p, t * 0.5, { Size = V(0.02, 0.08, long * 1.15), Transparency = 0 }, "Quad", "In")
	end
end
function finish.lightdance(cf, s) -- line after line of light, each across the one before, until the boss stands in a lattice
	local mid = facing((cf * CFrame.new(0, 12, 0)).Position, -2)
	for i = 0, 7 do
		task.delay(i * 0.05, function()
			local line = mid * CFrame.Angles(0, (i % 2 == 0 and 0.785 or -0.785), 0) * CFrame.new((i // 2 - 1.5) * 5.6, i * 0.05, 0)
			local p = box(line * CFrame.new(0, 0, -15), V(0.9, 0.24, 1), i % 2 == 0 and s.main or s.core)
			FX.Tween(p, 0.13, { Size = V(0.9, 0.24, 31), CFrame = line }, "Quad")
			task.delay(0.66 - i * 0.03, FX.Fade, p, 0.3, { Size = V(0.03, 0.1, 35), Transparency = 0 }, "Quad", "In")
		end)
	end
	task.delay(0.42, function()
		glint(mid * CFrame.new(0, 1.2, 0), 27, s.core, 0.7)
		for i = 1, 12 do
			task.delay(i * 0.025, glint, mid * CFrame.new(rng:NextNumber(-15, 15), 1.5, rng:NextNumber(-10, 10)), rng:NextNumber(3, 7), i % 2 == 0 and s.main or s.core, 0.6)
		end
		ring(cf * CFrame.new(0, 0.5, 0), 2, 18, s.main, 0.5, true)
		ring(cf * CFrame.new(0, 0.8, 0), 1, 13, s.core, 0.55)
	end)
end

function kinds.awburn(_, color, d)''')
r('''-- PowerFX owns the table of effects and is still building it''','''---- wave 5
function kinds.awmoons(at, _, d) -- the moon breaks on the boss, one half goes left and one goes right
	local s = own("OrangeReaper")
	ring(on(at, 0.5), 1, 8, s.core, 0.35, true)
	for i, p in d.Points do
		local a, b = on(at, 2.4), on(p, 2.4)
		local way = CFrame.lookAt(a, b).Rotation * CFrame.Angles(0, math.pi, 0) -- its belly goes ahead
		local moon = moonParts(s)
		local puff = 0
		play(d.Time + 0.18, function(age, free)
			local go = math.min(1, age / d.Time)
			local size = d.Width * 0.72 * math.min(1, 0.4 + age * 6) * math.clamp((d.Time + 0.18 - age) / 0.18, 0.01, 1)
			local spot = a:Lerp(b, go)
			moonPose(moon, free and CFrame.new(spot) * way or AWAY, size, 0)
			if free and age > puff then
				puff = age + 0.05
				local cut = box(CFrame.new(spot.X, FLOOR + 0.5, spot.Z) * way, V(d.Width * 0.5, 0.14, 1.9), i % 2 == 0 and s.main or s.core)
				FX.Fade(cut, 0.4, { Size = V(0.04, 0.1, 2.6), Transparency = 0 }, "Quad", "In")
			end
		end, function()
			for _, q in moon do
				q:Destroy()
			end
			ring(on(p, 0.5), 0.6, 5, s.main, 0.35)
		end)
	end
	FX.Sound("slash", 0.6, 1.1)
	FX.Shake(0.9)
end

function kinds.awsnow(_, _, d) -- it snows on the whole street for as long as the ice holds
	local s = own("SnowMaiden")
	local o = GameConfig.ARENA_ORIGIN
	local flakes = {}
	for i = 1, 16 do
		flakes[i] = { x = (i * 0.618 % 1 - 0.5) * 52, z = (i * 0.414 % 1 - 0.5) * 50 - 4, n = i * 0.37, size = 0.8 + i % 3 * 0.35, bars = many(3, function(j)
			return box(AWAY, V(1, 1, 1), (i + j) % 3 == 0 and s.main or s.core)
		end) }
	end
	play(d.Duration, function(age, free)
		free = free and ballOf(d.BallId) ~= nil -- not after the match, nor once she has left the practice street
		local k = math.clamp(age * 2, 0, 1) * math.clamp((d.Duration - age) * 1.5, 0, 1)
		for i, f in flakes do
			local fall = (age * 0.32 + f.n) % 1
			local size = math.max(0.02, f.size * k * math.min(1, (1 - fall) * 7, fall * 7))
			local spot = CFrame.new(o + V(f.x + 1.6 * math.sin(age * 1.7 + i), 13 * (1 - fall) + 0.6, f.z)) * CFrame.Angles(math.rad(32), 0, 0)
			for j, p in f.bars do
				p.Size = V(size * 0.2, 0.08, size * 2)
				p.CFrame = free and spot * CFrame.Angles(0, age * (i % 2 == 0 and 1.4 or -1.4) + j * math.pi / 3, 0) or AWAY
			end
		end
	end, function()
		for _, f in flakes do
			for _, p in f.bars do
				p:Destroy()
			end
		end
	end)
	FX.Sound("chime", 0.7, 0.8)
end

function kinds.awtwin(_, _, d) -- two blades of shadow go round the ball for as long as he spins
	local s = own("SpinningCaptain")
	local blades = { bladeParts(s), bladeParts(s) }
	local mode, beat, over = nil :: any, 0, false
	play(d.Duration + 1.6, function(age, free) -- his opening flight at the boss comes on top of the form
		local ball = ballOf(d.BallId)
		local now = ball and ball:GetAttribute("Mode") or ""
		mode = mode or (now ~= "" and now) or nil
		over = over or (mode ~= nil and now ~= mode) or not ball
		local show = ball and free and not over
		for i, blade in blades do
			local turn = -age * 13 + i * math.pi
			local mid = show and CFrame.new(on((ball :: BasePart).Position, 1.6)) or AWAY
			bladePose(blade, mid * CFrame.Angles(0, turn, 0) * CFrame.new(d.Radius * 0.86, 0, 0) * CFrame.Angles(0, 0.3, 0), 4.2)
		end
		if show and age - beat >= 0.5 then
			beat = age
			local at = (ball :: BasePart).Position
			ring(on(at, 0.45), d.Radius * 0.5, d.Radius + 0.6, s.main, 0.28)
			for i = 1, 3 do
				local out = CFrame.new(on(at, 1.4)) * CFrame.Angles(0, age * 5 + i * 2.1, 0) * CFrame.new(0, 0, -d.Radius * 0.9)
				local cut = box(out, V(3.6, 0.14, 0.4), i == 1 and s.core or s.main)
				FX.Fade(cut, 0.24, { Size = V(5, 0.06, 0.03), Transparency = 0 }, "Quad", "In")
			end
		end
	end, function()
		for _, blade in blades do
			for _, p in blade do
				p:Destroy()
			end
		end
	end)
	FX.Sound("steel", 0.9, 0.9)
end

function kinds.awcolossus(at, _, d) -- the fourth one: he steps out of golden steam
	local s = own("WallBreaker")
	around(CFrame.new(on(at, 0.2)), 8, d.Radius * 0.75, function(spot, i)
		flameUp(spot * CFrame.Angles(-0.2, 0, 0), 1.3, i % 2 == 0 and 3.6 or 2.4, i % 2 == 0 and s.main or s.core, 0.6)
	end)
	ring(on(at, 0.45), 1, d.Radius * 1.15, s.main, 0.4, true)
	ring(on(at, 0.7), 1, d.Radius * 0.8, s.core, 0.45)
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		bolt(on(at, 0.7), on(at, 0.7) + V(math.cos(a), 0, math.sin(a)) * d.Radius, i % 2 == 0 and s.core or deep(s), 0.4, 0.3)
	end
	FX.Sound("land", 0.4, 1.2)
	FX.Shake(1.1)
end

local HAND = { Q = 1, E = 2, R = 3 }
function kinds.awhands(at, _, d) -- the hand he has just thrown; all three together win the game
	local s = own("SpikyAngler")
	local spot = CFrame.new(on(at, 0))
	local all = d.Won or d.Ready
	for i = 1, 3 do
		if all or i == HAND[d.Key] then
			local list = handParts(s, i)
			figure(list, all and 1.1 or 0.8, function(age, k)
				local close = d.Won and math.clamp((age - 0.45) / 0.25, 0, 1) ^ 2 or 0 -- won: they run into one another
				local face = screen(spot, 4.6 + age, 0) * CFrame.new(all and (2 - i) * 3.4 * (1 - close) or 0, 0, all and i == 2 and 1.2 * (1 - close) or 0)
				handPose(list, i, face, (all and 2.9 or 3.4) * k, age)
			end)
		end
	end
	ring(on(at, 0.45), 1, 6, s.main, 0.4, true)
	if d.Won then
		task.delay(0.68, function()
			local face = screen(spot, 5.4, 0)
			for i = 0, 2 do
				ring(face * CFrame.new(0, i * 0.2, 0), 0.6, 8 - i * 1.7, i == 1 and s.core or s.main, 0.4 + i * 0.07, i == 0)
			end
			shards(face, 7, 16, s, 0.45)
			FX.Sound("blastBig", 1.3, 0.9)
			FX.Shake(1.1)
		end)
		FX.Sound("chime", 1.5, 1)
	else
		FX.Sound(d.Ready and "chime" or "tick", d.Ready and 1.1 or 1.2, 0.7)
	end
end

function kinds.awclaw(at, _, d) -- the tear goes on: three short claws on every block it reaches
	local s = own("SilverAssassin")
	for i, p in d.Points do
		if i > 8 then
			break
		end
		local way = CFrame.lookAt(on(at, 2), on(p, 2) + V(0, 0, 0.001)).Rotation
		for j = -1, 1 do
			local c = box(CFrame.new(on(p, 2.2)) * way * CFrame.new(j * 0.8, 0, 0), V(0.26, 0.14, 0.8), j == 0 and s.core or s.main)
			FX.Tween(c, 0.08, { Size = V(0.26, 0.14, 3.4) }, "Quad")
			task.delay(0.1, FX.Fade, c, 0.22, { Size = V(0.02, 0.06, 4), Transparency = 0 }, "Quad", "In")
		end
	end
end

function kinds.awbolt(at, _, d) -- he has turned already when the block behind him is struck
	local s = own("SilverAssassin")
	local foot = on(d.To, 1.4)
	bolt(foot + V(rng:NextNumber(-2.5, 2.5), 13, rng:NextNumber(-2, 1)), foot, s.main, 0.3, 0.55)
	bolt(on(at, 1.8), foot + V(0, 0.6, 0), s.core, 0.24, 0.26)
	ring(on(d.To, 0.5), 0.5, 3.6, s.main, 0.28)
	for i = 1, 3 do
		local a = i * 2.1 + rng:NextNumber(0, 2)
		bolt(foot, foot + V(math.cos(a) * 2.6, rng:NextNumber(0.4, 1.8), math.sin(a) * 2.6), s.core, 0.24, 0.17)
	end
	FX.Sound("zap", 1.4, 0.5)
end

function kinds.awshade(at, _, d) -- a soldier who has reached the boss goes up in shadow
	local s = own("ShadowSovereign")
	local pool = orb(on(at, 0.3), 1, INK)
	pool.Size = V(1, 0.3, 1)
	FX.Tween(pool, 0.16, { Size = V(d.Radius * 2, 0.3, d.Radius * 2) }, "Quad")
	task.delay(0.3, FX.Fade, pool, 0.35, { Size = V(0.1, 0.1, 0.1), Transparency = 0 }, "Quad", "In")
	around(CFrame.new(on(at, 0.2)), 7, d.Radius * 0.55, function(spot, i)
		flameUp(spot * CFrame.Angles(-0.35, 0, 0), 1.1, i % 2 == 0 and 3.4 or 2.3, i % 3 == 0 and s.core or i % 2 == 0 and deep(s) or s.main, 0.55)
	end)
	ring(on(at, 0.5), 0.8, d.Radius, s.main, 0.36, true)
	ring(on(at, 0.7), 0.5, d.Radius * 0.7, s.core, 0.42)
	FX.Sound("sub", 1.3, 0.6)
	FX.Shake(0.5)
end

function kinds.awlight(at, _, d) -- a line of light breaks, and shines on across itself
	local s = own("GoldenDancer")
	local a, b = on(at, 2.2), on(d.To, 2.2)
	local mid = a:Lerp(b, 0.5)
	local way = CFrame.lookAt(mid, b)
	local long = (b - a).Magnitude
	for i, look in { { s.main, 0.95, 0 }, { s.core, 0.36, 0.12 } } do
		local w = look[2] :: number
		local p = box(way * CFrame.new(0, look[3] :: number, 0), V(w, 0.16, 0.6), look[1] :: Color3)
		FX.Tween(p, d.Time, { Size = V(w, 0.16, long) }, "Quad")
		task.delay(d.Time + 0.05, FX.Fade, p, 0.26, { Size = V(0.03, 0.1, long * 1.2), Transparency = 0 }, "Quad", "In")
	end
	for i, p in { mid, a, b } do
		task.delay(i == 1 and 0 or d.Time * 0.8, glint, screen(CFrame.new(p), 0.9, 0), i == 1 and 4.6 or 2.8, i == 1 and s.core or s.main, 0.5)
	end
	FX.Sound("chime", 1.9, 0.3)
end

-- PowerFX owns the table of effects and is still building it''')
open(p,'wb').write((t.replace('\n','\r\n') if crlf else t).encode('utf8')); print('ok',len(t))
