"""Awakening Wave 3: one-time patch of Client/AwakeningFX (already applied - do not rerun)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
p=R+'/src/Client/AwakeningFX.luau'; b=open(p,'rb').read().decode('utf8'); crlf='\r\n' in b; t=b.replace('\r\n','\n')
def r(x,y,n=1):
    global t
    assert t.count(x)==n,(t.count(x),x[:90]); t=t.replace(x,y)
r('''Finish = "bloodmoon", Sign = "moon" },
''','''Finish = "bloodmoon", Sign = "moon" },
	BlindfoldMage = { Shape = "spirit", Main = Color3.fromHex("8F5CF2"), Core = Color3.fromHex("D6EBFF"), Finish = "limitless", Sign = "poles", Keep = true },
	ShadowSummoner = { Shape = "spirit", Main = Color3.fromHex("56B58E"), Core = Color3.fromHex("F3E3A0"), Finish = "wheel", Sign = "beast", Keep = true },
	CurseTyrant = { Shape = "spark", Main = Color3.fromHex("EB5562"), Core = Color3.fromHex("FFE2DE"), Finish = "shrine", Sign = "gate" },
	PolearmFighter = { Shape = "spark", Main = Color3.fromHex("C98F78"), Core = Color3.fromHex("F4ECE2"), Finish = "threearms", Sign = "arms", Keep = true },
	BlastHothead = { Shape = "flame", Main = Color3.fromHex("FFAE36"), Core = Color3.fromHex("FFF1C4"), Finish = "barrage", Sign = "smoke" },
	FrostfireProdigy = { Shape = "flame", Main = Color3.fromHex("A2E4F8"), Core = Color3.fromHex("FFBE8C"), Finish = "twopoles", Sign = "halves", Keep = true },
	GoldenChampion = { Shape = "spark", Main = Color3.fromHex("FFD45C"), Core = Color3.fromHex("FFF7D6"), Finish = "smile", Sign = "smile" },
''')
r('''------------------------------------------------------------------ the aura
type Mote''','''---- wave 3
signs.poles = { -- the blue pull and the red push circle him and take turns
	Stage = 1.3,
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 2 do
			local color = i == 1 and s.main or s.core
			table.insert(list, orb(AWAY.Position, 1, color))
			table.insert(list, mesh("FX_Ring", AWAY, 1, color, 0))
			table.insert(list, mesh("FX_Ring", AWAY, 1, color, 0))
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 1, 2 do
			local swell = 0.5 + 0.5 * math.sin(t * 4.2 + i * math.pi) -- one grows while the other shrinks
			local p = CFrame.new(at.Position) * CFrame.Angles(0, t * 2.4 + i * math.pi, 0) * CFrame.new(0, r * (1.1 + 0.35 * math.sin(t * 2 + i * math.pi)), r * 1.55)
			local d = r * (0.42 + 0.5 * swell)
			local n = (i - 1) * 3
			list[n + 1].Size, list[n + 1].CFrame = V(d, d, d), p
			list[n + 2].Size, list[n + 2].CFrame = RING * V(d * 0.95, 1, d * 0.95), p * CFrame.Angles(0.6, 0, t * 6)
			local w = r * (1.75 + 0.55 * swell) -- and so do their fields on the ground
			list[n + 3].Size, list[n + 3].CFrame = RING * V(w, 1, w), CFrame.new(at.Position + V(0, 0.33 + i * 0.03, 0))
		end
	end,
}
-- A wolf of shadow, 13 parts, its paws on the ground at `at`; r is as high as its back. Also the third beast of Q.
local PALE = Color3.fromHex("E9DCFF")
local function wolfParts(s: Style): { BasePart }
	local list: { BasePart } = { box(AWAY, V(1, 1, 1), s.main), orb(AWAY.Position, 1, s.main), orb(AWAY.Position, 1, s.main), box(AWAY, V(1, 1, 1), s.main) }
	for i = 5, 8 do
		list[i] = box(AWAY, V(1, 1, 1), s.main)
	end
	list[9], list[10] = mesh("FX_Flame", AWAY, 0.1, s.core, 0), mesh("FX_Flame", AWAY, 0.1, s.core, 0)
	list[11] = mesh("FX_Flame", AWAY, 0.1, s.core, 0)
	list[12], list[13] = orb(AWAY.Position, 1, PALE), orb(AWAY.Position, 1, PALE)
	return list
end
local function wolfPose(list: { BasePart }, at: CFrame, r: number, t: number)
	local function put(i: number, size: Vector3, cf: CFrame)
		list[i].Size, list[i].CFrame = size * r, at * CFrame.new(cf.Position * r) * cf.Rotation
	end
	local gait = math.sin(t * 14)
	local bob = 0.08 * math.cos(t * 14)
	put(1, V(0.5, 0.5, 1.3), CFrame.new(0, 0.78 + bob, 0))
	put(2, V(0.78, 0.78, 0.78), CFrame.new(0, 0.86 + bob, -0.5)) -- the chest
	put(3, V(0.66, 0.66, 0.66), CFrame.new(0, 1.22 + bob, -1.02))
	put(4, V(0.26, 0.24, 0.5), CFrame.new(0, 1.12 + bob, -1.42))
	for i = 0, 3 do
		local front = i < 2 and -1 or 1
		local swing = (i % 2 == 0 and gait or -gait) * 0.7
		put(5 + i, V(0.17, 0.74, 0.19), CFrame.new(i % 2 == 0 and -0.2 or 0.2, 0.6, front * 0.5) * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -0.24, 0))
	end
	for i = 0, 1 do
		local side = i == 0 and -1 or 1
		put(9 + i, FLAME * V(0.11, 0.24, 0.11), CFrame.new(side * 0.2, 1.62 + bob, -0.92) * CFrame.Angles(0.25, 0, -side * 0.2))
		put(12 + i, V(0.15, 0.15, 0.15), CFrame.new(side * 0.17, 1.34 + bob, -1.3))
	end
	put(11, FLAME * V(0.16, 0.5, 0.16), CFrame.new(0, 1.05 + bob, 0.95) * CFrame.Angles(1.1 + 0.25 * gait, 0, 0))
end
signs.beast = { -- it runs round him, never far
	Stage = 1.3,
	make = wolfParts,
	draw = function(list, at, r, t)
		wolfPose(list, CFrame.new(at.Position) * CFrame.Angles(0, t * 1.7, 0) * CFrame.new(r * 1.95, 0.1, 0), r * 0.95, t)
	end,
}
-- A torii seen from the front, 6 parts: `face` stands in the middle of its foot, X across, Z up (see `screen`).
local function gateParts(s: Style): { BasePart }
	local list: { BasePart } = {}
	for i = 1, 6 do
		list[i] = box(AWAY, V(1, 1, 1), (i == 4 or i == 6) and s.core or s.main)
	end
	return list
end
local function gatePose(list: { BasePart }, face: CFrame, w: number, h: number)
	local th = w * 0.1
	local function put(i: number, size: Vector3, x: number, up: number, lean: number?)
		list[i].Size, list[i].CFrame = size, face * CFrame.new(x, 0, up) * CFrame.Angles(0, lean or 0, 0)
	end
	put(1, V(th, th, h), -w * 0.36, h / 2, 0.05)
	put(2, V(th, th, h), w * 0.36, h / 2, -0.05)
	put(3, V(w * 1.08, th, th), 0, h * 0.94)
	put(4, V(w * 1.26, th * 1.3, th * 0.8), 0, h * 0.94 + th * 0.9) -- the black ridge
	put(5, V(w * 0.86, th * 0.8, th * 0.7), 0, h * 0.7)
	put(6, V(th * 1.3, th * 1.2, h * 0.2), 0, h * 0.82) -- its tablet
end
signs.gate = { -- the shrine stands behind him, two cuts hang in the air
	Stage = 1.5,
	make = function(s)
		local list = gateParts(s)
		for i = 7, 10 do
			list[i] = mesh("FX_Slash", AWAY, 1, i % 2 == 0 and s.core or s.main, 0)
		end
		return list
	end,
	draw = function(list, at, r, t)
		gatePose(list, screen(at, r * 0.55, r * 1.25), r * 2.5, r * 2.1)
		for i = 0, 1 do
			local p = CFrame.new(at.Position) * CFrame.Angles(0, t * 1.9 + i * math.pi, 0) * CFrame.new(0, r * (0.9 + 0.25 * math.sin(t * 3 + i * 2)), r * 1.7) * CFrame.Angles(0, 0, i == 0 and 0.5 or -0.5)
			list[7 + i * 2].Size, list[7 + i * 2].CFrame = SLASH * V(r * 0.85, 1.5, r * 0.62), p
			list[8 + i * 2].Size, list[8 + i * 2].CFrame = SLASH * V(r * 0.6, 1.5, r * 0.34), p * CFrame.new(0, 0.05, 0)
		end
	end,
}
-- One of the three arms along Z, its point at -Z: 1 a staff in three sections, 2 a sword, 3 a spear. 3 parts each.
local function armParts(s: Style, kind: number): { BasePart }
	if kind == 1 then
		return { box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.main) }
	elseif kind == 2 then
		return { box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), deep(s)) }
	end
	return { box(AWAY, V(1, 1, 1), s.main), mesh("FX_Flame", AWAY, 0.1, s.core, 0), box(AWAY, V(1, 1, 1), deep(s)) }
end
local function armPose(list: { BasePart }, kind: number, cf: CFrame, long: number, t: number)
	local w = long * 0.06
	if kind == 1 then
		for i = 1, 3 do -- it folds and opens
			local bend = (i - 2) * (0.35 + 0.25 * math.sin(t * 5))
			list[i].Size, list[i].CFrame = V(w * 1.5, w * 1.5, long * 0.31), cf * CFrame.new(0, 0, (i - 2) * long * 0.32) * CFrame.Angles(0, bend, 0)
		end
	elseif kind == 2 then
		list[1].Size, list[1].CFrame = V(w * 2, w * 0.6, long * 0.7), cf * CFrame.new(0, 0, -long * 0.15)
		list[2].Size, list[2].CFrame = V(w * 1.1, w * 1.1, long * 0.24), cf * CFrame.new(0, 0, long * 0.36)
		list[3].Size, list[3].CFrame = V(w * 4.6, w * 1.2, w), cf * CFrame.new(0, 0, long * 0.22)
	else
		list[1].Size, list[1].CFrame = V(w, w, long * 0.8), cf * CFrame.new(0, 0, long * 0.1)
		list[2].Size, list[2].CFrame = FLAME * V(w * 1.5, long * 0.17, w * 0.8), cf * CFrame.new(0, 0, -long * 0.4) * CFrame.Angles(-math.pi / 2, 0, 0)
		list[3].Size, list[3].CFrame = V(w * 2.4, w * 2.4, w * 1.6), cf * CFrame.new(0, 0, -long * 0.27)
	end
end
signs.arms = { -- staff, sword and spear wheel round him
	Stage = 1.35,
	make = function(s)
		local list: { BasePart } = {}
		for kind = 1, 3 do
			table.move(armParts(s, kind), 1, 3, #list + 1, list)
		end
		return list
	end,
	draw = function(list, at, r, t)
		for kind = 1, 3 do
			local p = CFrame.new(at.Position) * CFrame.Angles(0, -t * 2.6 + kind * math.pi * 2 / 3, 0) * CFrame.new(r * 1.75, r * (0.75 + 0.2 * math.sin(t * 3 + kind)), 0) * CFrame.Angles(0, 0, 0.35)
			armPose({ list[kind * 3 - 2], list[kind * 3 - 1], list[kind * 3] }, kind, p, r * 1.9, t)
		end
	end,
}
signs.smoke = { -- black smoke rolls off his shoulders, sparks snap in it
	Stage = 1.4,
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 9 do
			list[i] = orb(AWAY.Position, 1, i % 3 == 0 and deep(s) or s.core)
		end
		for i = 10, 15 do
			list[i] = box(AWAY, V(1, 1, 1), s.main)
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 1, 9 do
			local k = (t * 0.75 + i / 9) % 1
			local side = (i % 3 - 1) * 0.75
			local d = r * 1.05 * math.sin(math.pi * (0.12 + 0.88 * k)) + 0.02
			list[i].Size = V(d, d, d)
			list[i].CFrame = at * CFrame.new(r * (side + 0.25 * math.sin(t * 2 + i * 2.4)), r * (0.5 + 1.9 * k), r * (0.85 + 0.7 * k))
		end
		for i = 1, 6 do -- each in a new place a few times a second
			local beat = math.floor(t * 9 + i * 0.37)
			local a, up = beat * 2.4 + i * 1.7, (beat * 0.37 + i * 0.29) % 1
			local on = (beat + i) % 3 ~= 0
			list[9 + i].Size = V(r * 0.09, r * 0.09, r * (0.3 + 0.35 * up))
			list[9 + i].CFrame = on and CFrame.new(at.Position) * CFrame.Angles(0, a, 0) * CFrame.new(0, r * (0.4 + 1.9 * up), r * 1.5) * CFrame.Angles(a, 0.6, 0) or AWAY
		end
	end,
}
signs.halves = { -- ice on the one side of him, fire on the other
	Stage = 1.3,
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 5 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and WHITE or s.main)
			list[5 + i] = mesh("FX_Flame", AWAY, 0.1, i % 2 == 0 and Color3.fromHex("FFD27A") or s.core, 0)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local front = CFrame.lookAt(at.Position, at.Position + lens) -- the halves stay left and right for whoever looks
		for i = 1, 5 do
			local a = (i - 3) * 0.5
			local tall = 1 - 0.16 * math.abs(i - 3)
			local ice = front * CFrame.Angles(0, math.pi / 2 + a, 0) * CFrame.new(0, 0, -r * 1.5)
			local h = r * 1.35 * tall * (1 + 0.03 * math.sin(t * 2 + i))
			list[i].Size = V(r * 0.3, h, r * 0.3)
			list[i].CFrame = ice * CFrame.new(0, h * 0.42, 0) * CFrame.Angles(-0.35, 0, 0) * CFrame.Angles(0, math.pi / 4, 0)
			local fire = front * CFrame.Angles(0, -math.pi / 2 + a, 0) * CFrame.new(0, 0, -r * 1.5)
			local f = r * (0.62 + 0.16 * math.sin(t * 15 + i * 2)) * tall
			list[5 + i].Size = FLAME * V(r * 0.36, f, r * 0.36)
			list[5 + i].CFrame = fire * CFrame.new(0, f * 0.9, 0) * CFrame.Angles(-0.25, t * 5 + i, 0)
		end
	end,
}
-- A smile, 6 parts: `face` is its middle, X across, Z up, Y to the lens. `shine`: where the glint stands, 0 to 1.
local function smileParts(s: Style): { BasePart }
	return { mesh("FX_Slash", AWAY, 1, s.main, 0), mesh("FX_Slash", AWAY, 1, s.core, 0), mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.main, 0), box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.core) }
end
local function smilePose(list: { BasePart }, face: CFrame, w: number, shine: number)
	list[1].Size, list[1].CFrame = SLASH * V(w, 2, w * 0.9), face * CFrame.new(0, 0, -w * 0.12) * FX.FLIP
	list[2].Size, list[2].CFrame = SLASH * V(w * 0.8, 2, w * 0.5), face * CFrame.new(0, w * 0.05, -w * 0.02) * FX.FLIP
	for i = 0, 1 do -- eyes shut with laughing: the upper half of a ring is enough at that size
		list[3 + i].Size, list[3 + i].CFrame = RING * V(w * 0.26, 2, w * 0.13), face * CFrame.new((i == 0 and -1 or 1) * w * 0.5, 0, w * 0.62)
	end
	local glint = face * CFrame.new(w * (0.95 - 0.25 * shine), w * 0.12, w * (-0.1 + 0.3 * shine)) * CFrame.Angles(0, shine * 2, 0)
	local g = w * (0.15 + 0.5 * math.sin(math.pi * shine))
	list[5].Size, list[5].CFrame = V(g, w * 0.07, g * 0.16), glint
	list[6].Size, list[6].CFrame = V(g * 0.16, w * 0.07, g), glint
end
signs.smile = {
	Stage = 1.25,
	make = smileParts,
	draw = function(list, at, r, t)
		smilePose(list, screen(at, r * (2.75 + 0.08 * math.sin(t * 3)), r * 0.45), r * 0.85, (t * 0.8) % 1)
	end,
}

------------------------------------------------------------------ the aura
type Mote''')
r('''function kinds.awburn(_, color, d) -- indigo fire''','''---- the endings of wave 3: figures that move, posed frame by frame
-- comes out of nothing, stands, and is wiped away: 0 to 1 to 0
local function swell(age: number, time: number): number
	return math.clamp(age / 0.22, 0.01, 1) * math.clamp((time - age) / 0.25, 0.01, 1)
end
local function figure(list: { BasePart }, time: number, pose: (number, number) -> ())
	pose(0, 0.01)
	play(time, function(age)
		pose(age, swell(age, time))
	end, function()
		for _, p in list do
			p:Destroy()
		end
	end)
end
local VIOLET = Color3.fromHex("A44BFF")
function finish.limitless(cf, s) -- blue and red run into each other and are violet
	local mid = (cf * CFrame.new(0, 10, 0)).Position
	local blue, red, both = orb(mid, 1, s.main), orb(mid, 1, s.core), orb(mid, 0.1, VIOLET)
	figure({ blue, red, both }, 1.15, function(age, k)
		local near = math.clamp(age / 0.34, 0, 1)
		for i, p in { blue, red } do
			local d = 5 * k * (1 - 0.75 * near)
			p.Size = V(d, d, d)
			p.CFrame = CFrame.new(mid) * CFrame.Angles(0, 0, near * 4 + i * math.pi) * CFrame.new(12 * (1 - near), 0, 0)
		end
		local d = age < 0.3 and 0.1 or 9 * k * (1 + 0.05 * math.sin(age * 40))
		both.Size = V(d, d, d)
	end)
	task.delay(0.34, function()
		local plane = facing(mid, 4)
		for i = 0, 3 do
			ring(plane * CFrame.new(0, i * 0.2, 0), 1, 20 - i * 3.4, i == 0 and VIOLET or i % 2 == 0 and s.main or s.core, 0.5 + i * 0.07, i == 0)
		end
	end)
end
function finish.wheel(cf, s) -- the wheel with eight handles turns, notch by notch
	local mid = facing((cf * CFrame.new(0, 11, 0)).Position, 7)
	local gold = Color3.fromHex("E9B93C")
	local list: { BasePart } = { mesh("FX_Ring", AWAY, 1, gold, 0), mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0) }
	for i = 1, 8 do
		table.insert(list, box(AWAY, V(1, 1, 1), gold))
		table.insert(list, orb(AWAY.Position, 1, i % 2 == 0 and s.main or gold))
	end
	figure(list, 1.2, function(age, k)
		local step = age * 6
		local turn = (math.floor(step) + math.min(1, step % 1 * 2.2)) * math.pi / 4 -- it jumps and rests
		local r = 10 * k
		for i, w in { 1, 0.62, 1.16 } do
			list[i].Size, list[i].CFrame = RING * V(r * w, 2, r * w), mid * CFrame.new(0, i * 0.1, 0)
		end
		for i = 1, 8 do
			local out = mid * CFrame.Angles(0, turn + i * math.pi / 4, 0)
			list[2 + i * 2].Size, list[2 + i * 2].CFrame = V(0.7 * k, 0.5, r * 1.12), out * CFrame.new(0, 0.2, -r * 0.66)
			list[3 + i * 2].Size, list[3 + i * 2].CFrame = V(1.7, 1.7, 1.7) * k, out * CFrame.new(0, 0.2, -r * 1.24)
		end
	end)
end
function finish.shrine(cf, s) -- the gate rises over the boss, then he is cut through it
	local list = gateParts(s)
	local face = facing(cf.Position, 9)
	figure(list, 1.2, function(age, k)
		gatePose(list, face * CFrame.new(0, 0, -14 * (1 - math.clamp(age / 0.2, 0, 1))), 24 * math.min(1, k * 1.3), 19 * k)
	end)
	local plane = facing((cf * CFrame.new(0, 9, 0)).Position, 0)
	for i = 1, 8 do
		task.delay(0.12 + i * 0.05, function()
			local c = box(plane * CFrame.new(rng:NextNumber(-5, 5), 0, rng:NextNumber(-5, 5)) * CFrame.Angles(0, i * 1.9, 0), V(i % 3 == 0 and 0.9 or 0.5, 0.2, 26), i % 3 == 0 and s.core or s.main)
			FX.Fade(c, 0.3, { Size = V(0.02, 0.1, 32), Transparency = 0 }, "Quad", "In")
		end)
	end
end
function finish.threearms(cf, s) -- staff, sword and spear come down together
	for kind = 1, 3 do
		local list = armParts(s, kind)
		local at = cf * CFrame.Angles(0, (kind - 2) * 1.1, 0) * CFrame.new(0, 0, 3) * CFrame.Angles(-math.pi / 2 - 0.3, 0, 0) -- points down, leans in
		figure(list, 0.95 + kind * 0.08, function(age, k)
			local fall = math.clamp((age - kind * 0.05) / 0.16, 0, 1)
			armPose(list, kind, at * CFrame.new(0, 0, 26 * (1 - fall) + 9), 18 * math.min(1, k * 1.4), 0)
		end)
		task.delay(0.16 + kind * 0.05, ring, cf * CFrame.new((kind - 2) * 5, 0.5, 0), 1, 9, kind == 2 and s.core or s.main, 0.42)
	end
	around(cf, 9, 13, function(at, i)
		bolt((cf * CFrame.new(0, 2, 0)).Position, at.Position + V(0, i % 2 == 0 and 2 or 9, 0), i % 3 == 0 and s.core or s.main, 0.55, 0.45)
	end)
end
-- one painted explosion: a ball of fire that turns to smoke
local function pop(at: Vector3, r: number, s: Style)
	local fire = orb(at, r * 0.4, s.main)
	FX.Fade(fire, 0.2, { Size = V(1, 1, 1) * r * 1.7, Transparency = 0 }, "Quart")
	ring(CFrame.new(at.X, FLOOR + 0.45, at.Z), r * 0.3, r, s.main, 0.32)
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2 + at.X
		local puff = orb(at + V(math.cos(a), 0, math.sin(a)) * r * 0.4, r * 0.5, i == 1 and deep(s) or s.core)
		FX.Tween(puff, 0.16, { Size = V(1, 1, 1) * r * 0.95 }, "Quad")
		task.delay(0.17, FX.Fade, puff, 0.34, { Size = V(0.05, 0.05, 0.05), CFrame = puff.CFrame + V(math.cos(a), 1.6, math.sin(a)) * r * 0.5, Transparency = 0 }, "Quad", "In")
	end
end
function finish.barrage(cf, s) -- one after the other, all round him, and the last one on top
	around(cf, 8, 8, function(at, i)
		task.delay(i * 0.045, pop, at.Position + V(0, i % 2 == 0 and 3 or 8, 0), i % 2 == 0 and 5 or 6.5, s)
	end)
	task.delay(0.42, pop, (cf * CFrame.new(0, 9, 2)).Position, 10, s)
end
-- a crystal that shoots out of the ground, stands and breaks off thin
local function crystal(cf: CFrame, w: number, h: number, color: Color3, t: number)
	local c = box(cf * CFrame.Angles(0, math.pi / 4, 0), V(w, 0.2, w), color)
	FX.Tween(c, 0.13, { Size = V(w, h, w), CFrame = cf * CFrame.new(0, h * 0.45, 0) * CFrame.Angles(0, math.pi / 4, 0) }, "Back")
	task.delay(t * 0.6, FX.Fade, c, t * 0.4, { Size = V(0.04, h * 1.1, 0.04), Transparency = 0 }, "Quad", "In")
end
local EMBER = Color3.fromHex("FFD27A")
function finish.twopoles(cf, s) -- a wall of ice on the left, a wall of fire on the right
	for i = 1, 7 do
		task.delay(i * 0.025, function()
			local x, z = 2 + i * 1.7, (i % 3 - 1) * 2.4
			local h = (i % 2 == 0 and 8 or 12) + i * 0.3
			crystal(cf * CFrame.new(-x, 0.2, z) * CFrame.Angles(0, 0, 0.12 + i * 0.05), 1.9, h, i % 3 == 0 and WHITE or s.main, 1.1)
			flameUp(cf * CFrame.new(x, 0, z) * CFrame.Angles(0, 0, -0.1 - i * 0.03), 1.8, h * 0.62, i % 3 == 0 and EMBER or s.core, 1.1)
		end)
	end
	ring(cf * CFrame.new(-1, 0.5, 0), 1, 17, s.main, 0.6)
	ring(cf * CFrame.new(1, 0.8, 0), 1, 14, s.core, 0.6)
end
function finish.smile(cf, s) -- the last thing the villain sees
	local list = smileParts(s)
	local face = facing((cf * CFrame.new(0, 13, 0)).Position, 6)
	figure(list, 1.25, function(age, k)
		smilePose(list, face * CFrame.new(0, 0, -1), 9.5 * k, math.clamp((age - 0.3) / 0.6, 0, 1))
	end)
	for i = 1, 16 do -- and the sun behind it
		local out = face * CFrame.new(0, -3, 0) * CFrame.Angles(0, i / 16 * math.pi * 2, 0)
		local ray = box(out * CFrame.new(0, 0, -11), V(i % 2 == 0 and 1.6 or 0.8, 0.2, 1), i % 2 == 0 and s.main or s.core)
		FX.Tween(ray, 0.25, { Size = V(ray.Size.X, 0.2, i % 2 == 0 and 13 or 8), CFrame = out * CFrame.new(0, 0, -19) }, "Back")
		task.delay(0.65, FX.Fade, ray, 0.35, { Size = V(0.03, 0.1, 15), Transparency = 0 }, "Quad", "In")
	end
end

function kinds.awburn(_, color, d) -- indigo fire''')
r('''
-- PowerFX owns the table of effects''','''---- wave 3
function kinds.awlimit(at, _, d) -- blue from the vortex, red from his hand, and in the middle nothing is left
	local s = own("BlindfoldMage")
	local red, blue, mid = on(d.From, 3), on(d.To, 3), on(at, 3)
	local a, b = orb(blue, 2.6, s.main), orb(red, 2.6, s.core)
	ring(on(d.To, 0.4), 6, 1, s.main, d.Time)
	ring(on(d.From, 0.4), 6, 1, s.core, d.Time)
	ring(on(at, 0.35), d.Radius, d.Radius * 0.92, VIOLET, d.Time + 0.1) -- where it will be
	play(d.Time, function(age)
		local k = (age / d.Time) ^ 1.7
		a.CFrame, b.CFrame = CFrame.new(blue:Lerp(mid, k)), CFrame.new(red:Lerp(mid, k))
	end, function()
		a:Destroy()
		b:Destroy()
		local core = orb(mid, 2, VIOLET)
		FX.Tween(core, 0.14, { Size = V(1, 1, 1) * d.Radius * 1.05 }, "Back")
		task.delay(0.2, FX.Fade, core, 0.28, { Size = V(0.05, 0.05, 0.05), Transparency = 0 }, "Quad", "In")
		burst(CFrame.new(on(at, 0.45)), d.Radius * 0.72, s)
		for i = 0, 2 do
			ring(on(at, 0.6 + i * 0.2), 1, d.Radius * (1 - i * 0.18), i == 1 and s.core or i == 0 and VIOLET or s.main, 0.4 + i * 0.1, i == 0)
		end
		FX.ImpactFrame(VIOLET, 0.6)
		FX.Sound("void", 1.2, 1)
		FX.Sound("blastBig", 1, 1)
		FX.Shake(1.8)
	end)
end

function kinds.awwolf(_, _, d) -- the third beast: out of his shadow, leap after leap, up to the boss
	local s = own("ShadowSummoner")
	local wolf = wolfParts(s)
	local points: { Vector3 } = d.Points
	local n, landed = #points - 1, 0
	ring(on(points[1], 0.4), 4.5, 0.6, s.core, 0.3)
	play(d.Step * n, function(age)
		local u = math.clamp(age / d.Step, 0, n - 0.001)
		local i = math.floor(u) + 1
		local a, b = on(points[i], 0), on(points[i + 1], 0)
		local p = a:Lerp(b, u % 1) + V(0, math.sin((u % 1) * math.pi) * 2.6, 0)
		wolfPose(wolf, CFrame.lookAt(p, p + (b - a)), 2.7, age)
		ghost(p + V(0, 2, 0), 2, s)
		if i - 1 > landed then
			landed = i - 1
			ring(on(a, 0.4), 1, d.Radius, landed % 2 == 0 and s.core or s.main, 0.32)
			FX.Sound("land", 1 + landed * 0.08, 0.9)
			FX.Shake(0.4)
		end
	end, function()
		for _, p in wolf do
			p:Destroy()
		end
		burst(facing(on(points[n + 1], 5), 2), 5, s)
		FX.Sound("slash", 0.8, 1)
	end)
end

function kinds.awdomain(_, _, d) -- the shrine's sign lies on the street for as long as he cuts
	local s = own("CurseTyrant")
	local mid = CFrame.new(V(GameConfig.ARENA_ORIGIN.X, FLOOR + 0.3, GameConfig.ARENA_ORIGIN.Z - 6))
	local lines: { { p: BasePart, size: Vector3, cf: CFrame } } = {}
	local function line(x: number, z: number, w: number, l: number, turn: number, color: Color3)
		local cf = mid * CFrame.new(x, color == s.core and 0.02 or 0.06, z) * CFrame.Angles(0, turn, 0)
		table.insert(lines, { p = box(AWAY, V(w, 0.06, l), color), size = V(w, 0.06, l), cf = cf })
	end
	for i, k in { 1.35, 0.7 } do -- a torii drawn flat, crimson on a wider black
		local color = i == 1 and s.core or s.main
		line(-9, 2, 2 * k, 26, 0, color)
		line(9, 2, 2 * k, 26, 0, color)
		line(0, -12, 2.6 * k, 31, math.pi / 2, color)
		line(0, -5.5, 1.8 * k, 22, math.pi / 2, color)
		line(0, -8.8, 1.8 * k, 5, 0, color)
	end
	for i = 0, 7 do -- eight strokes stand round it
		local a = i / 8 * math.pi * 2 + math.pi / 8
		line(math.sin(a) * 22, math.cos(a) * 22, 1.1, 8, a + math.pi / 2, i % 2 == 0 and s.main or deep(s))
	end
	local rims = { mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0) }
	play(d.Duration, function(age, free)
		local k = math.min(1, age * 5) * math.clamp((d.Duration - age) * 4, 0.01, 1)
		for _, l in lines do
			l.p.Size = V(l.size.X * k, 0.06, l.size.Z * math.min(1, k * 1.4))
			l.p.CFrame = free and l.cf or AWAY
		end
		for i, p in rims do
			local w = (i == 1 and 26 or 24.4) * (0.7 + 0.3 * k)
			p.Size, p.CFrame = RING * V(w, 1, w), free and mid * CFrame.Angles(0, age * (i == 1 and 0.5 or -0.5), 0) or AWAY
		end
	end, function()
		for _, l in lines do
			l.p:Destroy()
		end
		for _, p in rims do
			p:Destroy()
		end
	end)
	FX.Sound("sub", 0.7, 0.9)
end
function kinds.awshrine(at, _, d) -- one more cut, and one across it
	local s = own("CurseTyrant")
	task.delay(d.Time, function()
		local turn = (d.Index or 1) * 2.2
		for i = 0, 1 do
			local cf = CFrame.new(on(at, 2.2 + i * 0.3)) * CFrame.Angles(0, turn + i * 1.25, 0)
			for j, look in { { s.core, 1.5 }, { s.main, 0.8 } } do
				local c = box(cf * CFrame.new(0, j * 0.12, 0), V(look[2] :: number, 0.16, d.Radius * 3), look[1] :: Color3)
				FX.Fade(c, 0.24 + j * 0.06, { Size = V(0.02, 0.1, d.Radius * 3.7), Transparency = 0 }, "Quad", "In")
			end
		end
		ring(on(at, 0.5), 0.6, d.Radius, s.main, 0.28)
		FX.Sound("slash", 0.8 + 0.09 * (d.Index or 1), 0.9)
		FX.Shake(0.5)
	end)
end

function kinds.awstaff(at, _, d) -- the blow of the staff goes on into the neighbours
	local s = own("PolearmFighter")
	local spot = on(at, 1.2)
	ring(on(at, 0.45), 0.8, d.Radius, s.main, 0.34, true)
	ring(on(at, 0.7), 0.5, d.Radius * 0.7, s.core, 0.4)
	for i = 1, 6 do
		local out = CFrame.new(spot) * CFrame.Angles(0, i / 6 * math.pi * 2, 0)
		local p = box(out * CFrame.new(0, 0, -1.4), V(0.45, 0.35, 1.6), i % 2 == 0 and s.core or s.main)
		FX.Fade(p, 0.32, { CFrame = out * CFrame.new(0, 0, -d.Radius), Size = V(0.04, 0.04, 2.4), Transparency = 0 }, "Quart")
	end
	FX.Sound("rock", 1.3, 0.8)
	FX.Shake(0.6)
end
function kinds.awknife(at, _, d) -- off the rail, and one of the three arms flies on alone
	local s = own("PolearmFighter")
	local a, b = on(at, 2.2), on(d.To, 2.2)
	local kind = rng:NextInteger(2, 3)
	local arm = armParts(s, kind)
	local aim = CFrame.lookAt(a, b + V(0, 0, 0.001)).Rotation
	ring(on(at, 0.45), 0.6, 4.5, s.main, 0.3)
	for i = -1, 1 do -- sparks where he struck the rail
		bolt(a, a + V(a.X > 0 and -2.5 or 2.5, 1.5 + i, i * 2.5), i == 0 and s.core or s.main, 0.25, 0.22)
	end
	play(d.Time, function(age)
		local p = a:Lerp(b, math.clamp(age / d.Time, 0, 1))
		armPose(arm, kind, CFrame.new(p) * aim * CFrame.Angles(0, 0, age * 30), 5, 0)
		ghost(p, 1.6, s)
	end, function()
		for _, p in arm do
			p:Destroy()
		end
		for i = 1, 2 do
			local c = box(CFrame.new(b) * CFrame.Angles(0, i * 1.6 + 0.4, 0), V(0.6, 0.2, 7), i == 1 and s.main or s.core)
			FX.Fade(c, 0.28, { Size = V(0.02, 0.1, 9), Transparency = 0 }, "Quad", "In")
		end
		FX.Sound("slash", 1.35, 0.9)
		FX.Shake(0.4)
	end)
end

function kinds.awpop(_, _, d) -- what he has broken goes off as well, a chain of small ones down the street
	local s = own("BlastHothead")
	local points = table.clone(d.Points)
	table.sort(points, function(a, b)
		return a.Z > b.Z
	end)
	local gap = math.max(1, #points / 14) -- fourteen tell the story of forty
	local n = 0
	for i = 1, #points, gap do
		n += 1
		task.delay(n * 0.035, pop, on(points[math.floor(i)], 1.6), d.Radius * 1.35, s)
	end
	for i = 0, math.min(3, math.floor(n / 4)) do
		task.delay(0.035 + i * 0.12, FX.Sound, "blastBig", 1.5 - i * 0.1, 0.5)
	end
	FX.Shake(0.5 + n * 0.08)
end

function kinds.awfrost(_, _, d) -- fire goes in, cold comes out
	local s = own("FrostfireProdigy")
	for i, p in d.Points do
		if i > 18 then
			break
		end
		task.delay(i % 6 * 0.03, function()
			ring(on(p, 0.45), 0.5, d.Radius + 1, i % 2 == 0 and s.core or s.main, 0.36)
			for j = 1, 4 do
				local a = j / 4 * math.pi * 2 + i
				crystal(CFrame.new(on(p, 0.2) + V(math.cos(a), 0, math.sin(a)) * 1.7) * CFrame.Angles(math.sin(a) * 0.5, 0, -math.cos(a) * 0.5), 0.6, 2.4 + j % 2, j == 1 and WHITE or s.main, 0.7)
			end
			flameUp(CFrame.new(on(p, 0.2)), 0.8, 1.6, s.core, 0.55)
		end)
	end
	FX.Sound("chime", 0.8, 0.9)
	FX.Shake(0.8)
end

function kinds.awsmile(at, _, d) -- to everybody on the team: it will be all right
	local s = own("GoldenChampion")
	local list = smileParts(s)
	local spot = CFrame.new(on(at, 0))
	figure(list, 1.2, function(age, k)
		smilePose(list, screen(spot, 5 + age * 1.6, 0), 2.3 * k, math.clamp((age - 0.2) / 0.6, 0, 1))
	end)
	ring(on(at, 0.4), 0.8, d.Radius, s.main, 0.5)
	ring(on(at, 0.6), 0.5, d.Radius * 0.7, s.core, 0.6)
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		local p = box(CFrame.new(on(at, 0.8) + V(math.cos(a), 0, math.sin(a)) * d.Radius * 0.7), V(0.24, 1.6, 0.24), i % 2 == 0 and s.core or s.main)
		FX.Fade(p, 0.75, { CFrame = p.CFrame + V(0, 6, 0), Size = V(0.03, 2.4, 0.03), Transparency = 0 }, "Quad")
	end
	FX.Sound("chime", 1.4, 0.9)
end

-- PowerFX owns the table of effects''')
open(p,'wb').write((t.replace('\n','\r\n') if crlf else t).encode('utf8')); print('ok',len(t))
