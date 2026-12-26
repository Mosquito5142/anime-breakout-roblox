"""Awakening Wave 4: one-time patch of Client/AwakeningFX (already applied - do not rerun)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
p=R+'/src/Client/AwakeningFX.luau'; b=open(p,'rb').read().decode('utf8'); crlf='\r\n' in b; t=b.replace('\r\n','\n')
def r(x,y,n=1):
    global t
    assert t.count(x)==n,(t.count(x),x[:90]); t=t.replace(x,y)
r('''Finish = "smile", Sign = "smile" },
''','''Finish = "smile", Sign = "smile" },
	-- wave 4. Keep: PowerFX knows these heroes by the colours of their skills
	CheckeredBlade = { Shape = "flame", Main = Color3.fromHex("3FA9F5"), Core = Color3.fromHex("DFF3FF"), Finish = "sundance", Sign = "sunwheel", Keep = true },
	SleepyThunder = { Shape = "spark", Main = Color3.fromHex("F29A1F"), Core = Color3.fromHex("FFF1B0"), Finish = "thundergod", Sign = "drums", Keep = true },
	OrangeFighter = { Shape = "spark", Main = Color3.fromHex("F07C1E"), Core = Color3.fromHex("CFF1FF"), Finish = "redgod", Sign = "aura", Keep = true },
	RoyalPrince = { Shape = "spark", Main = Color3.fromHex("FFD23A"), Core = Color3.fromHex("E3CCFF"), Finish = "royal", Sign = "crown", Keep = true },
	AntiMagicBoy = { Shape = "spark", Main = Color3.fromHex("A8323C"), Core = Color3.fromHex("D9CFCB"), Finish = "runebreak", Sign = "runes", Keep = true },
	WindProdigy = { Shape = "spirit", Main = Color3.fromHex("8FCFA0"), Core = Color3.fromHex("EDFBEF"), Finish = "cyclone", Sign = "wisp" },
	StarDelinquent = { Shape = "spark", Main = Color3.fromHex("2F9F98"), Core = Color3.fromHex("D5F2EE"), Finish = "starfall", Sign = "star", Keep = true },
	GoldenNightLord = { Shape = "spark", Main = Color3.fromHex("7A66B4"), Core = Color3.fromHex("EFE6C8"), Finish = "clock", Sign = "knives", Keep = true },
''')
r('''------------------------------------------------------------------ the aura
type Mote''','''---- wave 4
local SHOCK, SPIKE, SWIRL, FISTS = base("FX_Shock"), base("IceSpike"), base("FX_Swirl"), base("GiantFist")
signs.sunwheel = { -- a wheel of fire stands behind him, tongues lick round its rim
	Stage = 1.3,
	make = function(s)
		local list: { BasePart } = { mesh("FX_Shock", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0) }
		for i = 1, 7 do
			list[2 + i] = mesh("FX_Flame", AWAY, 0.1, i % 2 == 0 and s.core or s.main, 0)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local face = screen(at, r * 1.5, r * 0.95)
		local w = r * (1.75 + 0.06 * math.sin(t * 6))
		list[1].Size, list[1].CFrame = SHOCK * V(w, 1.5, w), face * CFrame.Angles(0, t * 1.4, 0)
		list[2].Size, list[2].CFrame = RING * V(w * 0.66, 1.5, w * 0.66), face * CFrame.new(0, 0.05, 0)
		for i = 1, 7 do -- a fan of flames over the upper half
			local a = (i - 4) * 0.44
			local h = r * (0.42 + 0.14 * math.sin(t * 14 + i * 2.1))
			list[2 + i].Size = FLAME * V(r * 0.24, h, r * 0.24)
			list[2 + i].CFrame = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, w * 0.96 + h * 0.8) * CFrame.Angles(math.pi / 2, 0, 0)
		end
	end,
}
signs.drums = { -- the thunder god's drums: a bow of six behind him, struck one after another
	Stage = 1.35,
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 6 do
			table.insert(list, orb(AWAY.Position, 1, s.core))
			table.insert(list, mesh("FX_Ring", AWAY, 1, s.main, 0))
		end
		for i = 13, 16 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and s.core or s.main)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local face = screen(at, r * 1.15, r * 0.9)
		local beat = t * 7 % 6
		local x0, z0 = 0, 0
		for i = 1, 6 do
			local a = (i - 3.5) * 0.52
			local x, z = math.sin(a) * r * 1.75, math.cos(a) * r * 1.75
			local on = math.max(0, 1 - math.abs(beat - (i - 0.5)) * 1.3)
			local d = r * (0.5 + 0.22 * on)
			local spot = face * CFrame.new(x, 0, z)
			list[i * 2 - 1].Size, list[i * 2 - 1].CFrame = V(d, d * 0.3, d), spot
			list[i * 2].Size, list[i * 2].CFrame = RING * V(d * 0.66, 2.5, d * 0.66), spot * CFrame.new(0, 0.03, 0)
			if on > 0.45 then
				x0, z0 = x, z
			end
		end
		local step = math.floor(t * 14)
		local from = face * CFrame.new(x0, 0.1, z0) -- a bolt leaps out of the one just struck
		for i = 1, 4 do
			local lean = ((step * 5 + i * 3) % 5 - 2) * 0.32 + (i % 2 == 0 and 0.5 or -0.5)
			local long = r * 0.42
			local bar = from * CFrame.Angles(0, lean + math.atan2(x0, z0), 0) * CFrame.new(0, 0, long / 2)
			list[12 + i].Size, list[12 + i].CFrame = V(r * 0.1, r * 0.1, long), (x0 ~= 0 or z0 ~= 0) and bar or AWAY
			from = bar * CFrame.new(0, 0, long / 2) * CFrame.Angles(0, -lean - math.atan2(x0, z0), 0)
		end
	end,
}
signs.aura = { -- the red of the gods burns straight up round him, sparks run through it
	Stage = 1.25,
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 11 do
			list[i] = mesh("FX_Flame", AWAY, 0.1, i % 3 == 0 and deep(s) or s.main, 0)
		end
		for i = 12, 14 do -- his hair stands up and glows
			list[i] = mesh("FX_Flame", AWAY, 0.1, s.core, 0)
		end
		for i = 15, 20 do
			list[i] = box(AWAY, V(1, 1, 1), s.core)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local front = CFrame.lookAt(at.Position, at.Position + lens)
		for i = 1, 11 do -- a wall round his back, highest in the middle
			local a = (i - 6) * 0.36
			local h = r * (1.15 - 0.13 * math.abs(i - 6)) * (1 + 0.22 * math.sin(t * 17 + i * 2.7))
			list[i].Size = FLAME * V(r * 0.36, h, r * 0.3)
			list[i].CFrame = front * CFrame.Angles(0, math.pi + a, 0) * CFrame.new(0, h * 0.95, -r * 1.25) * CFrame.Angles(0.12, 0, 0)
		end
		for i = 1, 3 do
			local h = r * (0.4 + 0.1 * math.sin(t * 19 + i * 2))
			list[11 + i].Size = FLAME * V(r * 0.17, h, r * 0.17)
			list[11 + i].CFrame = front * CFrame.new((i - 2) * r * 0.34, r * 2.1 + h * 0.6, r * 0.5) * CFrame.Angles(0, 0, -(i - 2) * 0.35)
		end
		for i = 1, 6 do
			local beat = math.floor(t * 11 + i * 0.4)
			local a, up = beat * 2.4 + i * 1.3, (beat * 0.41 + i * 0.23) % 1
			list[14 + i].Size = V(r * 0.09, r * 0.09, r * (0.35 + 0.3 * up))
			list[14 + i].CFrame = (beat + i) % 3 ~= 0 and CFrame.new(at.Position) * CFrame.Angles(0, a, 0) * CFrame.new(0, r * (0.4 + 1.6 * up), r * 1.45) * CFrame.Angles(a, 0.7, 0) or AWAY
		end
	end,
}
-- A crown, 12 parts, `w` across, standing on `cf`.
local function crownParts(s: Style): { BasePart }
	local list: { BasePart } = { mesh("FX_Ring", AWAY, 1, s.core, 0), mesh("FX_Ring", AWAY, 1, s.main, 0) }
	for i = 1, 5 do
		table.insert(list, mesh("IceSpike", AWAY, 0.1, s.core, 0))
		table.insert(list, orb(AWAY.Position, 1, s.main))
	end
	return list
end
local function crownPose(list: { BasePart }, cf: CFrame, w: number, t: number)
	list[1].Size, list[1].CFrame = RING * V(w * 0.5, w * 3.2, w * 0.5), cf * CFrame.new(0, w * 0.06, 0)
	list[2].Size, list[2].CFrame = RING * V(w * 0.53, w * 1.1, w * 0.53), cf * CFrame.new(0, w * 0.06, 0)
	for i = 1, 5 do
		local p = cf * CFrame.Angles(0, t + i * math.pi * 0.4, 0) * CFrame.new(0, 0, -w * 0.44)
		local h = w * 0.62
		list[1 + i * 2].Size, list[1 + i * 2].CFrame = V(w * 0.34, h, w * 0.12), p * CFrame.new(0, h * 0.5, 0) * CFrame.Angles(0.14, 0, 0)
		local d = w * 0.17
		list[2 + i * 2].Size, list[2 + i * 2].CFrame = V(d, d, d), p * CFrame.new(0, h * 1.02, -h * 0.12)
	end
end
signs.crown = { -- his crown, and two golden beams in a violet edge that circle him like guards
	Stage = 1.05,
	make = function(s)
		local list = crownParts(s)
		for i = 13, 16 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and s.core or s.main)
		end
		return list
	end,
	draw = function(list, at, r, t)
		crownPose(list, CFrame.new(at.Position + V(0, r * (2.35 + 0.05 * math.sin(t * 3)), 0)), r * 1.15, t * 0.9)
		for i = 0, 1 do
			local p = CFrame.new(at.Position) * CFrame.Angles(0, t * 2.3 + i * math.pi, 0) * CFrame.new(r * 1.7, r * (0.95 + 0.2 * math.sin(t * 3 + i * 2)), 0) * CFrame.Angles(0.2, 0, 0)
			list[13 + i * 2].Size, list[13 + i * 2].CFrame = V(r * 0.3, r * 0.16, r * 1.7), p
			list[14 + i * 2].Size, list[14 + i * 2].CFrame = V(r * 0.13, r * 0.24, r * 1.8), p
		end
	end,
}
-- The black blade, point up along Z of `face` (see `screen`), 11 parts: three pieces with a red rune each. `apart`: 0 whole, 1 in pieces.
local function swordParts(s: Style): { BasePart }
	local list: { BasePart } = {}
	for i = 1, 3 do
		list[i] = box(AWAY, V(1, 1, 1), s.core)
	end
	list[4], list[5] = box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), s.core)
	for i = 6, 11 do
		list[i] = box(AWAY, V(1, 1, 1), s.main)
	end
	return list
end
local function swordPose(list: { BasePart }, face: CFrame, long: number, apart: number, t: number)
	local w = long * 0.2
	local seg = long * 0.27
	for i = 1, 3 do
		local drift = apart * (i == 2 and 1 or -1) * w
		local p = face * CFrame.new(drift * 0.7, 0, long * 0.16 + (i - 0.5) * seg * (1 + 0.3 * apart)) * CFrame.Angles(0, drift * 0.35 / w * (1 + 0.2 * math.sin(t * 3 + i)), 0)
		list[i].Size, list[i].CFrame = V(w * (i == 3 and 0.72 or 1), w * 0.24, seg * 0.97), p
		-- its rune: an upright and a slanted stroke
		list[4 + i * 2].Size, list[4 + i * 2].CFrame = V(w * 0.13, w * 0.34, seg * 0.62), p * CFrame.new(-w * 0.1, 0, 0)
		list[5 + i * 2].Size, list[5 + i * 2].CFrame = V(w * 0.13, w * 0.36, seg * 0.42), p * CFrame.new(w * 0.1, 0, i % 2 == 0 and seg * 0.1 or -seg * 0.08) * CFrame.Angles(0, i % 2 == 0 and 0.7 or -0.7, 0)
	end
	list[4].Size, list[4].CFrame = V(w * 1.9, w * 0.4, w * 0.3), face * CFrame.new(0, 0, long * 0.13)
	list[5].Size, list[5].CFrame = V(w * 0.3, w * 0.3, long * 0.15), face * CFrame.new(0, 0, long * 0.05)
end
signs.runes = { -- the black blade hangs behind him, breaks and closes again; splinters of its runes circle
	Stage = 1.4,
	make = function(s)
		local list = swordParts(s)
		for i = 12, 17 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and s.main or s.core)
		end
		return list
	end,
	draw = function(list, at, r, t)
		swordPose(list, screen(at, r * 0.35, r * 1.15) * CFrame.Angles(0, 0.45, 0), r * 2.9, math.max(0, math.sin(t * 2.2)) ^ 2, t)
		for i = 1, 6 do
			local p = CFrame.new(at.Position) * CFrame.Angles(0, t * 1.9 + i * math.pi / 3, 0) * CFrame.new(0, r * (0.8 + 0.45 * math.sin(t * 2.6 + i * 1.9)), r * 1.6)
			list[11 + i].Size, list[11 + i].CFrame = V(r * 0.13, r * 0.3, r * 0.22), p * CFrame.Angles(t * 3 + i, i, 0.6)
		end
	end,
}
signs.wisp = { -- two ribbons of wind climb round him, a small spirit rides on them
	Stage = 1.25,
	make = function(s)
		local list: { BasePart } = { orb(AWAY.Position, 1, s.core), mesh("FX_Swirl", AWAY, 0.1, s.main, 0) }
		for i = 3, 4 do
			list[i] = mesh("FX_Slash", AWAY, 0.1, s.core, 0)
		end
		for i = 5, 12 do
			list[i] = mesh("FX_Slash", AWAY, 0.1, i % 2 == 0 and s.core or s.main, 0)
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 0, 7 do -- each crescent a quarter of a turn, every ribbon four of them, rising
			local ribbon, n = i % 2, i // 2
			local k = (t * 0.6 + n / 4) % 1
			local size = math.sin(math.pi * k)
			local wide = r * (1.55 - 0.35 * k)
			list[5 + i].Size = SLASH * V(wide * 0.95, 1.5, wide * 0.5 * size + 0.02)
			list[5 + i].CFrame = CFrame.new(at.Position) * CFrame.Angles(0, t * 4.2 + ribbon * math.pi + n * 1.57, 0) * CFrame.new(0, r * (0.15 + 1.9 * k), wide * 0.75) * CFrame.Angles(0.15, 0, 0)
		end
		local p = CFrame.new(at.Position) * CFrame.Angles(0, -t * 1.7, 0) * CFrame.new(r * 1.75, r * (1.45 + 0.25 * math.sin(t * 3)), 0)
		list[1].Size, list[1].CFrame = V(0.3, 0.36, 0.3) * r, p
		list[2].Size, list[2].CFrame = SWIRL * r * 0.26, p * CFrame.Angles(t * 5, t * 7, 0)
		for i = 0, 1 do
			local side = i == 0 and -1 or 1
			list[3 + i].Size = SLASH * V(r * 0.4, 1.5, r * 0.34)
			list[3 + i].CFrame = p * CFrame.new(side * r * 0.3, r * 0.12, r * 0.1) * CFrame.Angles(0, side * 0.9, side * (0.5 + 0.55 * math.sin(t * 22)))
		end
	end,
}
-- A star with five points, 10 parts: a wide one in one colour, a smaller one in the other in front of it.
local function starParts(s: Style): { BasePart }
	local list: { BasePart } = {}
	for i = 1, 10 do
		list[i] = mesh("IceSpike", AWAY, 0.1, i <= 5 and s.main or s.core, 0)
	end
	return list
end
-- `face`: X across, Z up, Y to the lens. `flip`: the two colours change places, like a negative.
local function starPose(list: { BasePart }, face: CFrame, r: number, flip: boolean, turn: number)
	for i = 0, 9 do
		local wide = (i < 5) ~= flip
		local k = wide and 1 or 0.6
		local p = face * CFrame.new(0, wide and 0 or r * 0.12, 0) * CFrame.Angles(0, turn + i * math.pi * 0.4, 0)
		list[i + 1].Size = V(r * 0.8 * k, r * k, r * 0.16)
		list[i + 1].CFrame = p * CFrame.new(0, 0, r * k * 0.48) * CFrame.Angles(math.pi / 2, 0, 0)
	end
end
signs.star = { -- the star of his cap over his head, the picture turns to its negative with every beat
	Stage = 1.1,
	make = function(s)
		local list = starParts(s)
		for i = 11, 14 do
			list[i] = mesh("FX_Star", AWAY, 0.1, i % 2 == 0 and s.core or s.main, 0)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local beat = t * 1.6
		local pop = math.max(0, 1 - (beat % 1) * 5) * 0.22 -- it jumps when it turns over
		starPose(list, screen(at, r * (2.8 + 0.06 * math.sin(t * 3)), r * 0.4), r * (0.92 + pop), beat % 2 >= 1, 0)
		for i = 1, 4 do
			local p = CFrame.new(at.Position) * CFrame.Angles(0, t * 2 + i * math.pi / 2, 0) * CFrame.new(0, 0, r * 1.65)
			local d = r * (0.24 + 0.1 * math.sin(t * 9 + i * 1.7))
			list[10 + i].Size, list[10 + i].CFrame = V(d * 2, 0.08, d * 2), screen(p, r * (0.8 + 0.3 * math.sin(t * 2.7 + i)), 0) * CFrame.Angles(0, t * 3, 0)
		end
	end,
}
-- A throwing knife along Z, its point at -Z, 4 parts, one of them its violet shadow a little beside it.
local function knifeParts(s: Style): { BasePart }
	return { mesh("IceSpike", AWAY, 0.1, s.main, 0), box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), deep(s)), mesh("IceSpike", AWAY, 0.1, s.core, 0) }
end
local function knifePose(list: { BasePart }, cf: CFrame, long: number, shade: Vector3)
	local w = long * 0.2
	list[1].Size, list[1].CFrame = V(w, long * 0.66, w * 0.4), cf * CFrame.new(0, 0, -long * 0.17) * CFrame.Angles(-math.pi / 2, 0, 0)
	list[2].Size, list[2].CFrame = V(w * 1.7, w * 0.6, w * 0.4), cf * CFrame.new(0, 0, long * 0.17)
	list[3].Size, list[3].CFrame = V(w * 0.55, w * 0.55, long * 0.32), cf * CFrame.new(0, 0, long * 0.33)
	list[4].Size, list[4].CFrame = V(w * 1.25, long * 1.05, w * 0.35), (cf + shade) * CFrame.Angles(-math.pi / 2, 0, 0)
end
signs.knives = { -- eight knives stand round him like the hours of a clock, and move only when it ticks
	Stage = 1.3,
	make = function(s)
		local list: { BasePart } = {}
		for _ = 1, 8 do
			table.move(knifeParts(s), 1, 4, #list + 1, list)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local tick = t * 1.5
		local turn = (math.floor(tick) + math.min(1, tick % 1 * 7)) * math.pi / 8
		local face = screen(at, r * 1.45, r * 0.9)
		for i = 0, 7 do
			local p = face * CFrame.Angles(0, turn + i * math.pi / 4, 0) * CFrame.new(0, 0, -r * 1.75)
			knifePose({ list[i * 4 + 1], list[i * 4 + 2], list[i * 4 + 3], list[i * 4 + 4] }, p, r * 0.95, face.UpVector * -r * 0.12 + face.RightVector * r * 0.1)
		end
	end,
}

------------------------------------------------------------------ the aura
type Mote''')
r('''function kinds.awburn(_, color, d) -- indigo fire''','''---- the endings of wave 4
function finish.sundance(cf, s) -- fire runs along a figure of eight, and the sun stands over it
	for i = 1, 18 do
		local a = i / 18 * math.pi * 2
		task.delay(i * 0.022, function()
			flameUp(cf * CFrame.new(math.sin(a) * 13, 0, math.sin(a * 2) * 5.5), 1.4, 3.6 + 1.6 * math.abs(math.sin(a * 2)), i % 3 == 0 and s.core or s.main, 1)
		end)
	end
	local mid = facing((cf * CFrame.new(0, 13, 0)).Position, 8)
	local list = { mesh("FX_Shock", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0), mesh("FX_Shock", AWAY, 1, deep(s), 0) }
	figure(list, 1.25, function(age, k)
		for i, w in { 9, 5.4, 11.5 } do
			local base3 = i == 2 and RING or SHOCK
			list[i].Size, list[i].CFrame = base3 * V(w * k, 2, w * k), mid * CFrame.new(0, i == 3 and -0.3 or i * 0.1, 0) * CFrame.Angles(0, age * (i == 3 and -2 or 2), 0)
		end
	end)
end
function finish.thundergod(cf, s) -- the sky comes down in eight bolts, the last one as thick as a tree
	for i = 1, 7 do
		task.delay(i * 0.04, function()
			local a = i / 7 * math.pi * 2
			local foot = (cf * CFrame.new(math.sin(a) * 11, 0.5, math.cos(a) * 7)).Position
			bolt(foot + V(rng:NextNumber(-3, 3), 30, 0), foot, i % 2 == 0 and s.core or s.main, 0.55, 0.45)
			ring(foot, 0.5, 5, s.main, 0.35)
		end)
	end
	task.delay(0.3, function()
		local foot = (cf * CFrame.new(0, 0.5, 0)).Position
		bolt(foot + V(1, 36, -1), foot, s.main, 0.7, 1.5)
		bolt(foot + V(1, 36, 0), foot + V(0, 0, 1), s.core, 0.6, 0.7)
		for i = 0, 2 do
			ring(foot + V(0, i * 0.3, 0), 1, 17 - i * 4, i == 1 and s.core or s.main, 0.5 + i * 0.08, i == 0)
		end
		FX.Sound("zap", 0.6, 1.2)
	end)
end
function finish.redgod(cf, s) -- a pillar of crimson that tears the street up with it
	around(cf, 12, 7, function(at, i)
		task.delay(i % 3 * 0.05, flameUp, at * CFrame.Angles(0.1, 0, 0), 2.1, i % 3 == 0 and 11 or i % 2 == 0 and 7.5 or 9, i % 3 == 0 and s.core or i % 3 == 1 and s.main or deep(s), 1.1)
	end)
	for i = 0, 4 do
		task.delay(i * 0.09, ring, cf * CFrame.new(0, 0.6 + i * 4, 0), 3, 14 - i * 1.4, i % 2 == 0 and s.main or s.core, 0.5, i == 0)
	end
	around(cf, 9, 15, function(at, i)
		bolt((cf * CFrame.new(0, 3, 0)).Position, at.Position + V(0, i % 3 * 6 + 2, 0), i % 2 == 0 and s.core or s.main, 0.65, 0.45)
	end)
end
function finish.royal(cf, s) -- three pillars of gold in violet edges, and the crown comes down on them
	for i = -1, 1 do
		task.delay(math.abs(i) * 0.09, function()
			local foot = cf * CFrame.new(i * 8, 0, i == 0 and -2 or 0) * CFrame.Angles(0, 0, -i * 0.16)
			for j, look in { { s.main, i == 0 and 4 or 2.6 }, { s.core, i == 0 and 2.4 or 1.4 } } do
				local w = look[2] :: number
				local p = box(foot * CFrame.new(0, 0.5, j * 0.5), V(w, 0.4, w), look[1] :: Color3)
				FX.Tween(p, 0.16, { Size = V(w, 34, w), CFrame = foot * CFrame.new(0, 17, j * 0.5) }, "Quad")
				task.delay(0.62, FX.Fade, p, 0.3, { Size = V(0.04, 36, 0.04), Transparency = 0 }, "Quad", "In")
			end
			ring(foot * CFrame.new(0, 0.5, 0), 1, i == 0 and 15 or 8, i == 0 and s.main or s.core, 0.5, i == 0)
		end)
	end
	local crown = crownParts(s)
	figure(crown, 1.25, function(age, k)
		crownPose(crown, cf * CFrame.new(0, 13 + 14 * (1 - math.clamp(age / 0.25, 0, 1)), 3) * CFrame.Angles(0.35, 0, 0), 11 * k, age * 1.6)
	end)
end
-- red runes torn out of something, spinning off in the plane of `cf`
local function runeBits(cf: CFrame, r: number, n: number, s: Style, t: number)
	for i = 1, n do
		local out = cf * CFrame.Angles(0, i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2), 0)
		local w = r * rng:NextNumber(0.07, 0.12)
		for j = 1, 2 do
			local p = box(out * CFrame.new(0, j * 0.1, -r * 0.25) * CFrame.Angles(0, j == 1 and 0.3 or 1.3, 0), j == 1 and V(w, 0.24, w * 4) or V(w, 0.26, w * 2.6), i % 3 == 0 and s.core or s.main)
			FX.Fade(p, t * rng:NextNumber(0.8, 1.15), { CFrame = out * CFrame.new(0, j * 0.1, -r * rng:NextNumber(0.85, 1.2)) * CFrame.Angles(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), 0), Size = V(0.03, 0.03, w * 1.4), Transparency = 0 }, "Quad")
		end
	end
end
function finish.runebreak(cf, s) -- the black blade falls out of the sky and everything written breaks
	local sword = swordParts(s)
	local face = facing((cf * CFrame.new(0, 1, 0)).Position, 5) * CFrame.Angles(0, math.pi, 0) -- point down
	figure(sword, 1.15, function(age, k)
		local fall = math.clamp(age / 0.17, 0, 1) ^ 2
		swordPose(sword, face * CFrame.new(0, 0, -25 - 24 * (1 - fall)), 25 * math.min(1, k * 1.5), math.clamp((age - 0.5) / 0.4, 0, 1) * 1.2, age)
	end)
	task.delay(0.17, function()
		runeBits(facing((cf * CFrame.new(0, 8, 0)).Position, 4), 17, 14, s, 0.75)
		for i = 0, 2 do
			ring(cf * CFrame.new(0, 0.5 + i * 0.25, 0), 1, 18 - i * 4.5, i == 1 and s.core or s.main, 0.45 + i * 0.08, i == 0)
		end
		around(cf, 8, 14, function(at, i) -- the street cracks
			bolt((cf * CFrame.new(0, 0.6, 0)).Position, at.Position + V(0, 0.6, 0), i % 2 == 0 and s.core or s.main, 0.7, 0.4)
		end)
	end)
end
function finish.cyclone(cf, s) -- a tower of wind, wider and wider, with the spirit's ribbons in it
	local list: { BasePart } = {}
	for i = 1, 9 do
		list[i] = mesh("FX_Ring", AWAY, 1, i % 2 == 0 and s.core or s.main, 0)
	end
	for i = 10, 17 do
		list[i] = mesh("FX_Slash", AWAY, 1, i % 2 == 0 and s.core or deep(s), 0)
	end
	figure(list, 1.3, function(age, k)
		for i = 1, 9 do
			local w = (2.2 + i * 1.05) * k
			list[i].Size = RING * V(w, 2.5, w)
			list[i].CFrame = cf * CFrame.new(math.sin(age * 9 + i * 0.7) * 0.9, i * 2.3 * k, math.cos(age * 9 + i * 0.7) * 0.9) * CFrame.Angles(0.12 * math.sin(age * 11 + i), age * 9, 0.12)
		end
		for i = 1, 8 do
			local up = (i / 8 + age * 0.7) % 1
			local w = (4 + 8 * up) * k
			list[9 + i].Size = SLASH * V(w, 2, w * 0.6)
			list[9 + i].CFrame = cf * CFrame.Angles(0, age * 13 + i * 2.4, 0) * CFrame.new(0, 21 * up * k, w * 0.8)
		end
	end)
end
-- One great fist, 2 parts: knuckles to -Z of `cf`, a dark one behind the bright one.
local function fistPose(list: { BasePart }, cf: CFrame, size: number)
	list[1].Size, list[1].CFrame = FISTS * size, cf * FX.FLIP
	list[2].Size, list[2].CFrame = FISTS * size * 0.92, cf * CFrame.new(size * 0.5, -size * 0.4, size * 1.5) * FX.FLIP
end
local function fistParts(s: Style, swap: boolean?): { BasePart }
	return { mesh("GiantFist", AWAY, 0.1, swap and s.core or s.main, 0), mesh("GiantFist", AWAY, 0.1, swap and s.main or s.core, 0) }
end
function finish.starfall(cf, s) -- his star behind the boss, turning to its negative and back, fists out of every point
	local list = starParts(s)
	local mid = facing((cf * CFrame.new(0, 12, 0)).Position, 7)
	figure(list, 1.25, function(age, k)
		starPose(list, mid, 14 * math.min(1, k * 1.2), math.floor(age * 6) % 2 == 1, 0.25 * (1 - math.clamp(age / 0.3, 0, 1)))
	end)
	for i = 0, 4 do
		task.delay(0.1 + i * 0.05, function()
			local out = mid * CFrame.Angles(0, i * math.pi * 0.4, 0) * CFrame.new(0, 1.2, 15)
			local hit = (mid * CFrame.new(0, 1.2, 0)).Position
			local fist = fistParts(s, i % 2 == 1)
			figure(fist, 0.5, function(age, k)
				local go = math.clamp(age / 0.16, 0, 1) ^ 2
				fistPose(fist, CFrame.lookAt(out.Position:Lerp(hit, go * 0.7), hit), 0.95 * math.min(1, k * 1.5))
			end)
		end)
	end
	for i = 0, 2 do
		task.delay(0.26 + i * 0.07, ring, mid * CFrame.new(0, 0.6, 0), 2, 19 - i * 4, i == 1 and s.core or s.main, 0.45, i == 0)
	end
end
function finish.clock(cf, s) -- a clock as large as the boss. It stops; twelve knives go to the middle
	local mid = facing((cf * CFrame.new(0, 12, 0)).Position, 7)
	local list: { BasePart } = { mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0), box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.main) }
	for i = 5, 16 do
		list[i] = box(AWAY, V(1, 1, 1), i % 3 == 2 and s.core or s.main)
	end
	figure(list, 1.3, function(age, k)
		local r = 12.5 * k
		local run = 1 - (1 - math.clamp(age / 0.5, 0, 1)) ^ 3 -- the hands race and stand still
		list[1].Size, list[1].CFrame = RING * V(r, 2, r), mid
		list[2].Size, list[2].CFrame = RING * V(r * 0.88, 2, r * 0.88), mid * CFrame.new(0, 0.1, 0)
		for i, hand in { { 0.5, 1, 1.1 }, { 0.78, 12, 0.6 } } do
			local l = r * hand[1]
			list[2 + i].Size, list[2 + i].CFrame = V(hand[3] * k, 0.4, l), mid * CFrame.new(0, 0.3 + i * 0.1, 0) * CFrame.Angles(0, run * hand[2] * 0.55 + (i == 1 and 0.6 or 0), 0) * CFrame.new(0, 0, l * 0.45)
		end
		for i = 1, 12 do
			local big = i % 3 == 0
			list[4 + i].Size = V((big and 0.9 or 0.45) * k, 0.3, (big and 2.4 or 1.4) * k)
			list[4 + i].CFrame = mid * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, i * math.pi / 6, 0) * CFrame.new(0, 0, r * 0.76)
		end
	end)
	for i = 1, 12 do
		local knife = knifeParts(s)
		local out = mid * CFrame.new(0, 1, 0) * CFrame.Angles(0, i * math.pi / 6 + 0.26, 0)
		figure(knife, 1, function(age, k)
			local go = math.clamp((age - 0.5 - i * 0.012) / 0.12, 0, 1) ^ 2
			knifePose(knife, out * CFrame.new(0, 0, 16 - 13 * go), 5 * math.min(1, k * 1.4), mid.RightVector * 0.5 - mid.UpVector * 0.4)
		end)
	end
	task.delay(0.64, function()
		ring(mid * CFrame.new(0, 1.2, 0), 1, 16, s.main, 0.4, true)
		ring(mid * CFrame.new(0, 1.3, 0), 1, 11, s.core, 0.45)
	end)
end

function kinds.awburn(_, color, d) -- indigo fire''')
r('''
-- PowerFX owns the table of effects''','''---- wave 4
function kinds.awdance(at, _, d) -- half a round of the eight: the wyrm leaves its ring in a crown of copper fire
	local s = own("CheckeredBlade")
	around(CFrame.new(on(at, 0.2)) * CFrame.Angles(0, (d.Index or 1) * 0.5, 0), 8, d.Radius * 0.9, function(spot, i)
		task.delay(i * 0.018, flameUp, spot * CFrame.Angles(0.25, 0, 0), 0.75, i % 2 == 0 and 1.7 or 2.5, i % 3 == 0 and s.core or s.main, 0.8)
	end)
	local wheel = mesh("FX_Shock", CFrame.new(on(at, 0.55)), V(1, 1, 1), s.core, 0)
	FX.Fade(wheel, 0.5, { Size = SHOCK * V(d.Radius * 1.15, 1, d.Radius * 1.15), CFrame = wheel.CFrame * CFrame.Angles(0, 1.4, 0), Transparency = 0 }, "Quart")
	FX.Sound("fireWhoosh", 0.8, 0.8)
	FX.Shake(0.5)
end

function kinds.awthunder(at, _, d) -- where his dash ends the sky answers, once for each of the two
	local s = own("SleepyThunder")
	ring(on(at, 0.45), 0.6, 6, s.core, 0.3)
	for i, p in d.Points do
		local foot = on(p, 0.6)
		local sky = foot + V(rng:NextNumber(-4, 4), 24, rng:NextNumber(-3, 1))
		ring(on(p, 0.4), 4.5, 1, s.main, d.Time) -- the mark
		task.delay(d.Time, function()
			bolt(sky, foot, s.main, 0.42, 0.95)
			bolt(sky + V(0, 0, 0.7), foot + V(0, 0, 0.7), s.core, 0.36, 0.45)
			ring(on(p, 0.5), 0.6, 5.5, s.main, 0.4, true)
			for j = 1, 5 do
				local a = j / 5 * math.pi * 2 + i
				bolt(foot, foot + V(math.cos(a) * 4, rng:NextNumber(0.3, 2.4), math.sin(a) * 4), j % 2 == 0 and s.core or s.main, 0.32, 0.22)
			end
			FX.Sound("zap", 0.75 + i * 0.12, 1)
			FX.Shake(0.9)
		end)
	end
end

function kinds.awgod(_, _, d) -- nothing on the street stops him: crimson sparks tear off him as he goes through
	local s = own("OrangeFighter")
	local nextAt, n = 0, 0
	play(d.Duration, function(age, free)
		if age < nextAt or not free then
			return
		end
		nextAt, n = age + 0.16, n + 1
		local ball = ballOf(d.BallId)
		if not ball then
			return
		end
		local mid = ball.Position + V(0, 0.8, 0)
		for i = 1, 2 do
			local a = n * 2.4 + i * math.pi
			local out = V(math.cos(a), 0.45, math.sin(a))
			bolt(mid + out * 1.4, mid + out * 4.6, i == 1 and s.core or s.main, 0.26, 0.24)
		end
		if n % 3 == 0 then
			ring(on(mid, 0.4), 1.2, 5.5, n % 2 == 0 and s.main or s.core, 0.35)
		end
		flameUp(CFrame.new(on(mid, 0.2) + V(rng:NextNumber(-1, 1), 0, rng:NextNumber(0, 1.4))), 0.6, 1.8, s.main, 0.45)
	end, function() end)
	FX.Sound("charge", 0.8, 1)
	FX.Shake(0.8)
end

function kinds.awroyal(at, _, d) -- the violet beam in the wake of the gold: an edge of violet, a heart of gold
	local s = own("RoyalPrince")
	local a, b = on(at, 3), on(d.To, 3)
	local way = CFrame.lookAt(a, b)
	local long = (b - a).Magnitude
	for i, look in { { deep(s), d.Width, 0 }, { s.main, d.Width * 0.82, 0.25 }, { s.core, d.Width * 0.24, 0.5 } } do
		local w, up = look[2] :: number, look[3] :: number
		local p = box(way * CFrame.new(0, up, -0.5), V(w, 0.5 + i * 0.4, 1), look[1] :: Color3)
		FX.Tween(p, d.Time, { Size = V(w, 0.5 + i * 0.4, long), CFrame = way * CFrame.new(0, up, -long / 2) }, "Quad", "In")
		task.delay(d.Time + 0.16, FX.Fade, p, 0.3, { Size = V(0.04, 0.1, long), Transparency = 0 }, "Quad", "In")
	end
	for i = 1, 5 do -- rings run along it
		task.delay(d.Time * i / 5, ring, CFrame.new(a:Lerp(b, i / 5)) * way.Rotation * CFrame.Angles(math.pi / 2, 0, 0), d.Width * 0.3, d.Width * 0.85, i % 2 == 0 and s.core or s.main, 0.32)
	end
	task.delay(d.Time, function()
		local crown = crownParts(s)
		figure(crown, 0.8, function(age, k)
			crownPose(crown, CFrame.new(b + V(0, 9 + age * 3, 3)) * CFrame.Angles(0.4, 0, 0), 6 * k, age * 3)
		end)
		burst(facing(b + V(0, 5, 0), 3), 9, s)
		FX.ImpactFrame(s.main, 0.6)
		FX.Shake(1.8)
	end)
	FX.Sound("energyBlast", 0.75, 1.2)
end

function kinds.awrune(_, _, d) -- what is written on the street comes off it in red splinters, along the whole cut
	local s = own("AntiMagicBoy")
	local a, b = on(d.From, 1.4), on(d.To, 1.4)
	for i = 1, 6 do
		task.delay(i * 0.035, function()
			local p = a:Lerp(b, (i - 0.5) / 6)
			runeBits(CFrame.new(p), d.Width * 1.05, 5, s, 0.6)
			local c = box(CFrame.lookAt(p, b), V(d.Width * 0.24, 0.2, (b - a).Magnitude / 5), i % 2 == 0 and s.main or s.core)
			FX.Fade(c, 0.45, { Size = V(0.03, 0.1, c.Size.Z), Transparency = 0 }, "Quad", "In")
		end)
	end
	for _, p in d.Points do -- the rune stones under it
		ring(on(p, 0.5), 0.6, 7, s.main, 0.45, true)
		ring(on(p, 0.7), 0.5, 5, s.core, 0.5)
		runeBits(CFrame.new(on(p, 2)), 7, 9, s, 0.8)
	end
	task.delay(0.22, function() -- and his shield
		runeBits(facing(b + V(0, 7, 2), 0), 11, 10, s, 0.7)
		ring(facing(b + V(0, 7, 0), 2), 2, 12, s.main, 0.4, true)
	end)
	FX.Sound("steel", 0.6, 1)
	FX.Sound("rock", 1.2, 0.9)
	FX.Shake(1.2)
end

function kinds.awgale(at, _, d) -- the spirit stays on the ball she has caught
	local s = own("WindProdigy")
	local list: { BasePart } = {}
	for i = 1, 6 do
		list[i] = mesh("FX_Slash", AWAY, 0.1, i % 2 == 0 and s.core or s.main, 0)
	end
	list[7] = mesh("FX_Swirl", AWAY, 0.1, s.main, 0)
	play(d.Duration, function(age, free)
		local ball = free and ballOf(d.BallId)
		local k = math.min(1, age * 7) * math.clamp((d.Duration - age) * 5, 0.01, 1)
		for i = 1, 6 do
			local r = (2.4 + 0.5 * (i % 3)) * k
			list[i].Size = SLASH * V(r, 1.5, r * 0.6)
			list[i].CFrame = ball and CFrame.new(ball.Position + V(0, (i - 2) * 0.6, 0)) * CFrame.Angles(0.3 * math.sin(i), age * 15 + i * 2.1, 0.3 * math.cos(i * 2)) * CFrame.new(0, 0, r * 0.7) or AWAY
		end
		list[7].Size, list[7].CFrame = SWIRL * 2.6 * k, ball and CFrame.new(ball.Position) * CFrame.Angles(age * 6, age * 11, 0) or AWAY
	end, function()
		for _, p in list do
			p:Destroy()
		end
	end)
	ring(on(at, 0.45), 1, 9, s.main, 0.45, true)
	ring(on(at, 0.7), 0.8, 6, s.core, 0.5)
	FX.Sound("wind", 1.7, 1, 0.6)
end

-- Fists thrown while time stood still: they hang round the boss until `awstar`, or their own time, lets them go.
local hanging: { { list: { BasePart }, from: Vector3, big: number, done: boolean? } } = {}
local HANG = 10
function kinds.awstop(at, _, d)
	local s = own("StarDelinquent")
	local mid = on(at, 9)
	for i = 1, HANG do
		task.delay(d.Duration * 0.8 * (i - 1) / HANG, function()
			local a = (i * 0.618 % 1 - 0.5) * 2.7 -- a half circle on the side of the street
			local from = mid + V(math.sin(a) * 13, (i * 0.37 % 1) * 11 - 4, math.cos(a) * 10 + 3)
			local fist = { list = fistParts(s, i % 2 == 0), from = from, big = 0.62 + 0.12 * (i % 3) }
			table.insert(hanging, fist :: any)
			local t0 = os.clock()
			local look = CFrame.lookAt(from, mid)
			local conn: RBXScriptConnection
			conn = RunService.RenderStepped:Connect(function()
				local age = os.clock() - t0
				if (fist :: any).done or age > d.Duration + 1.5 then
					conn:Disconnect()
					for _, p in fist.list do
						p:Destroy()
					end
					local n = table.find(hanging, fist :: any)
					if n then
						table.remove(hanging, n)
					end
				else -- dead still once it is there
					fistPose(fist.list, SkillShow.Active and AWAY or look, fist.big * math.min(1, age / 0.1))
				end
			end)
			ring(look * CFrame.Angles(math.pi / 2, 0, 0), 0.5, 3.6, i % 2 == 0 and s.main or s.core, 0.25)
			FX.Sound("tick", 1.2 + i * 0.05, 0.6)
		end)
	end
end
function kinds.awstar(at, _, d) -- time runs again: all of them at once, and his star over it
	local s = own("StarDelinquent")
	local mid = on(at, 9)
	for i, h in table.clone(hanging) do
		h.done = true
		local fist = fistParts(s, i % 2 == 0)
		figure(fist, 0.42, function(age, k)
			local go = math.clamp(age / 0.11, 0, 1) ^ 2
			fistPose(fist, CFrame.lookAt(h.from:Lerp(mid, go * 0.72), mid), h.big * 1.25 * math.min(1, k * 1.6))
		end)
	end
	task.delay(0.1, function()
		local face = facing(mid + V(0, 1, 0), -2)
		local star = starParts(s)
		figure(star, 0.95, function(age, k)
			starPose(star, face, d.Radius * k, math.floor(age * 9) % 2 == 1, age * 0.5)
		end)
		for i = 0, 3 do
			ring(face * CFrame.new(0, -i * 0.3, 0), 1, d.Radius * (1.5 - i * 0.25), i % 2 == 0 and s.main or s.core, 0.38 + i * 0.07, i == 0)
		end
		shards(face, d.Radius * 1.2, 22, s, 0.45)
		ring(on(at, 0.5), 2, 18, s.main, 0.5)
		FX.ImpactFrame(s.main, 1)
		FX.Sound("blastBig", 0.9, 1.2)
		FX.Sound("punch", 0.7, 1.3)
		FX.Shake(2.4)
	end)
end

function kinds.awspare(at, _, d) -- knives with nothing left to stick in turn round, one after another, to the boss
	local s = own("GoldenNightLord")
	local mid = on(at, 8)
	for i, p in d.Points do
		task.delay((i - 1) * d.Gap, function()
			local from, to = on(p, 3.4), mid + V(rng:NextNumber(-5, 5), rng:NextNumber(-4, 5), 4)
			local look = CFrame.lookAt(from, to)
			local knife = knifeParts(s)
			ring(on(p, 0.5), 2.4, 0.5, s.core, 0.2)
			figure(knife, d.Time + 0.35, function(age, k)
				local go = math.clamp(age / d.Time, 0, 1) ^ 1.6
				knifePose(knife, CFrame.new(from:Lerp(to, go)) * look.Rotation, 4.4 * math.min(1, k * 1.8), look.LookVector * -2.2 * go + V(0.3, -0.3, 0))
			end)
			task.delay(d.Time, function()
				if i % 2 == 1 then
					ring(look.Rotation * CFrame.Angles(math.pi / 2, 0, 0) + to, 0.5, 4, s.main, 0.26)
				end
				bolt(to, to + V(rng:NextNumber(-3, 3), rng:NextNumber(-2, 3), 1.5), i % 2 == 0 and s.core or s.main, 0.25, 0.25)
				FX.Sound("steel", 1.2 + i * 0.03, 0.5)
			end)
		end)
	end
	task.delay(d.Time + d.Gap * #d.Points, FX.Shake, 0.6 + 0.1 * #d.Points)
end

-- PowerFX owns the table of effects''')
open(p,'wb').write((t.replace('\n','\r\n') if crlf else t).encode('utf8')); print('ok',len(t))
