--!strict
-- Sea Rovers. The Spotted Hat Surgeon: PositionSwap, PiercingZone and LevitatingSlashZone.
-- Drawn like an operating plan: see-through lavender, thin pale rings, ink outlines, SmoothPlastic only.
-- He hardly moves. Two fingers, an open palm, a fist: the street does the rest, and the long nodachi leaves its sheath once.
-- AnimeScenes hands over its kit and merges what this returns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position
local FRONT = BOSS.Z + GameConfig.Boss.ShadowShogun.HitboxSize.Z / 2 + 1.5 -- where the server says the boss begins
local MIDDLE = Vector3.new(0, FLOOR, (GameConfig.ARENA_ORIGIN.Z + GameConfig.PADDLE_Z + BOSS.Z) / 2) -- the server's centre of the zone
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs, math.floor
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local ZONE, PALE, DEEP, GRID, INK = hex("B9A6F0"), hex("C9BAF5"), hex("9F88E6"), hex("F3EEFF"), hex("241A3A")
local STEEL, SPINE, LILAC, VIOLET, FUR = hex("DCE4EC"), hex("8D9DB2"), hex("B9A6E0"), hex("4A3A78"), hex("F6F3FA")
local SKIN, HOODIE, CUFF, JEANS, GLOVE, GOLD = hex("D9A97E"), hex("7C8A3A"), hex("2A2320"), hex("26304A"), hex("1C1C23"), hex("E3B72A")
local ASPHALT, KERB, ROCK, ROCK2 = hex("56627A"), hex("C9D3E0"), hex("8A97AD"), hex("6C7890")
local DUST = hex("DDD6F0")
local AWAY = CFrame.new(0, -120, 0)
local rng = FX.Rng

return function(kit: any): { [string]: (any) -> () }
	local run, keep, body = kit.run, kit.keep, kit.body
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local begin, watch, cam, face, every = kit.begin, kit.watch, kit.cam, kit.face, kit.every
	local scenes: { [string]: (any) -> () } = {}

	------------------------------------------------------------------ paint
	local function cel(q: any): any
		q.Material = Enum.Material.SmoothPlastic
		return q
	end
	-- a group with one ink outline round all of it; fill = flat paint over the shading, 1 = none
	local function inked(c: any, name: string, ink: Color3?, paint: Color3?, fill: number?): Model
		local m = keep(c, Instance.new("Model"))
		m.Name, m.Parent = name, FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.FillTransparency = paint or WHITE, fill or 1
		hl.OutlineColor, hl.OutlineTransparency = ink or WHITE, ink and 0 or 1
		hl.DepthMode, hl.Parent = Enum.HighlightDepthMode.Occluded, m
		return m
	end
	-- box, ball (stretches), tube (along X); spike is a kit mesh standing up along +Y
	local function solid(m: Instance, shape: string, color: Color3, tr: number?): any
		local q: any
		if shape == "spike" then
			q = Kit:WaitForChild("IceSpike"):Clone()
		else
			q = Instance.new("Part")
			if shape == "tube" then
				q.Shape = Enum.PartType.Cylinder
			elseif shape == "ball" then
				local s = Instance.new("SpecialMesh")
				s.MeshType, s.Parent = Enum.MeshType.Sphere, q
			end
		end
		q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
		q.Transparency, q.Color, q.CFrame = tr or 0, color, AWAY
		cel(q).Parent = m
		return q
	end
	local function tube(q: any, a: Vector3, b: Vector3, w: number)
		q.Size, q.CFrame = V(math.max(0.02, (b - a).Magnitude), w, w), CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.0001)) * A(0, pi / 2, 0)
	end
	-- a thin flat ring that runs from r0 to r1
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
		cel(FX.Ring(where, r0, r1, color, t, "FX_Ring"))
	end
	local function lensFrom(at: Vector3): Vector3 -- the way to the lens
		local lens = CameraRig.Override
		local d = lens and lens.Position - at or V(0, 1, 1)
		return d.Magnitude > 0.05 and d.Unit or V(0, 1, 0)
	end
	-- a painted star that turns towards the lens
	local function spark(at: Vector3, size: number)
		local flat = CFrame.lookAt(at, at + lensFrom(at)) * A(pi / 2, 0, 0)
		for i, l in { { 1.25, INK }, { 1.05, DEEP }, { 0.8, WHITE } } do
			local q = cel(FX.Mesh("FX_Star", flat * CFrame.new(0, i * -0.12, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end

	------------------------------------------------------------------ the pen he draws with
	-- a line of n straight strokes along f(u), drawn from u0 to u1. x = 0..1 how far it has come apart
	type Path = (number) -> Vector3
	local function strip(m: Instance, n: number, color: Color3): (Path?, number?, number?, number?, number?) -> ()
		local rows: { any } = {}
		for i = 1, n do
			rows[i] = { p = solid(m, "box", color), v = V(rng:NextNumber(-1, 1), rng:NextNumber(-0.2, 1), rng:NextNumber(-1, 1)) }
		end
		local shown = false
		return function(f: Path?, w: number?, u0: number?, u1: number?, x: number?)
			local gone, from, to = x or 0, u0 or 0, u1 or 1
			if not f or not w or w < 0.015 or gone >= 0.97 or to - from < 0.004 then
				if shown then
					shown = false
					for _, r in rows do r.p.CFrame = AWAY end
				end
				return
			end
			shown = true
			local a = f(from)
			for i, r in rows do
				local b = f(lerp(from, to, i / n))
				local len = (b - a).Magnitude
				if len < 0.004 then
					r.p.CFrame = AWAY
				else
					local mid, dir = (a + b) / 2, (b - a) / len
					local thick = w * (1 - gone * 0.6)
					if gone > 0 then
						mid += r.v * 5 * gone * (0.4 + w)
						dir = (dir + r.v * gone * 1.6 + V(0, 0, 0.001)).Unit
						len *= 1 - gone
					end
					r.p.Size = V(thick, thick, len + (gone > 0 and 0 or w * 0.35))
					r.p.CFrame = CFrame.lookAt(mid, mid + dir)
				end
				a = b
			end
		end
	end
	local function circle(cf: CFrame, r: number): Path -- lies flat in cf
		return function(u) return cf * V(cos(u * pi * 2) * r, 0, sin(u * pi * 2) * r) end
	end
	-- cross-hair ring: a circle, four ticks through it, a diamond turning the other way
	local function reticle(m: Instance, n: number, color: Color3): (CFrame?, number?, number?, number?, number?) -> ()
		local rim, inner, ticks = strip(m, n, color), strip(m, 4, DEEP), {}
		for i = 1, 4 do ticks[i] = strip(m, 1, color) end
		return function(cf: CFrame?, r: number?, w: number?, turn: number?, x: number?)
			if not cf or not r or not w or r < 0.03 then
				rim(); inner()
				for _, q in ticks do q() end
				return
			end
			local a = turn or 0
			rim(circle(cf, r), w, 0, 1, x)
			inner(circle(cf * A(0, -a * 1.6, 0), r * 0.7), w * 0.8, 0, 1, x)
			for i, q in ticks do
				local o = cf * A(0, a + i * pi / 2, 0)
				q(function(u) return o * V(r * lerp(0.82, 1.24, u), 0, 0) end, w * 1.3, 0, 1, x)
			end
		end
	end
	local MOTES: { any } = { GRID, ZONE, DEEP }
	-- little cubes that pop off, slow down and shrink. born says where each one starts and how fast
	local function scatter(m: Instance, tones: { any }, count: number, size: number, pull: number, born: (number) -> (Vector3, Vector3)): (number?) -> ()
		local list: { any } = {}
		for i = 1, count do
			local at, v = born(i)
			list[i] = { p = solid(m, "box", tones[(i - 1) % #tones + 1]), at = at, v = v, s = size * rng:NextNumber(0.5, 1.3), life = rng:NextNumber(0.6, 1) }
		end
		return function(T: number?)
			for i, q in list do
				local x = T and T / q.life or 1
				local small = 1 - seg(x, 0.35, 1)
				if not T or T < 0 or small < 0.03 then q.p.CFrame = AWAY continue end
				local at = q.at + q.v * T + V(0, -pull * T * T, 0)
				q.p.Size, q.p.CFrame = Vector3.one * q.s * small, CFrame.new(at.X, math.max(FLOOR + 0.1, at.Y), at.Z) * A(T * 5 + i, i, T * 4)
			end
		end
	end

	------------------------------------------------------------------ the surgical zone
	-- a see-through dome of level rings stacked to the top, and concentric rings drawn on the road.
	-- draw(at, r, flat, turn, w, x, airy): flat 1 = a half sphere, 0 = only the plan; x = how far the grid has come apart;
	-- airy = 0..1 thinner skin, when what goes on inside matters more
	local LATS = { 0, rad(24), rad(47), rad(68) }
	local MIDS = { rad(12), rad(35), rad(57), rad(79) } -- the finer rings between them
	local function room(c: any, n: number): (Vector3?, number?, number?, number?, number?, number?, number?) -> ()
		local shell, grid = inked(c, "ZoneShell", GRID), inked(c, "ZoneGrid", nil, GRID, 0.1)
		local skin, core = solid(shell, "ball", ZONE, 0.62), solid(shell, "ball", PALE, 0.8)
		local plan = solid(shell, "tube", DEEP, 0.72)
		local lats, mers, lines, shine = {}, {}, {}, { strip(grid, 5, WHITE), strip(grid, 2, WHITE) }
		for i = 1, #LATS do lats[i] = strip(grid, n, GRID) end
		for i = 1, 4 do mers[i] = strip(grid, n, GRID) end
		for i = 1, 3 do lines[i] = strip(grid, n, GRID) end
		return function(at: Vector3?, r: number?, flat: number?, turn: number?, w: number?, x: number?, airy: number?)
			if not at or not r or not flat or not turn or not w or r < 0.1 or (x or 0) >= 1 then
				skin.CFrame, core.CFrame, plan.CFrame = AWAY, AWAY, AWAY
				for _, l in { lats, mers, lines, shine } do
					for _, q in l :: any do q() end
				end
				return
			end
			local gone = x or 0
			local high = flat > 0.04 and gone < 0.35
			skin.Transparency, core.Transparency = lerp(lerp(0.62, 0.8, airy or 0), 1, math.min(1, gone / 0.35)), lerp(lerp(0.8, 0.96, airy or 0), 1, math.min(1, gone / 0.35))
			skin.Size, skin.CFrame = V(r * 2, r * 2 * flat, r * 2), high and CFrame.new(at) or AWAY
			core.Size, core.CFrame = V(r, r * flat, r) * 1.84, high and CFrame.new(at) or AWAY
			plan.Size, plan.CFrame = V(0.06, r * 2, r * 2), gone < 0.35 and CFrame.new(at + V(0, 0.12, 0)) * A(0, 0, pi / 2) or AWAY
			for i, q in lats do
				local up = LATS[i]
				if i > 1 and flat < 0.04 then
					q(circle(CFrame.new(at + V(0, 0.25, 0)), r * (1 - (i - 1) * 0.24)), i < 4 and w * 0.7 or 0, 0, 1, gone)
				else
					q(circle(CFrame.new(at + V(0, 0.25 + sin(up) * r * flat, 0)) * A(0, turn * (i % 2 == 0 and 1 or -1), 0), r * lerp(1 - (i - 1) * 0.24, cos(up), math.min(1, flat * 2))), w * (i == 1 and 2 or 1), 0, 1, gone)
				end
			end
			for i, q in mers do
				local up = MIDS[i]
				q(flat > 0.04 and circle(CFrame.new(at + V(0, 0.25 + sin(up) * r * flat, 0)) * A(0, -turn, 0), r * cos(up)) or nil, w * 0.6, 0, 1, gone)
			end
			for i, q in lines do
				q(circle(CFrame.new(at + V(0, 0.2, 0)) * A(0, turn * (i - 2), 0), r * (i * 0.24 - 0.08)), w * 0.6, 0, 1, gone)
			end
			-- two strokes of white where the light catches it
			local see = lensFrom(at)
			local side = math.atan2(see.Z, see.X) + 0.55
			for i, q in shine do
				local from, to = i == 1 and -0.3 or 0.12, i == 1 and 0.06 or 0.2
				q(flat > 0.4 and function(u: number): Vector3
					local a, b = side - lerp(from, to, u), rad(56)
					return at + V(cos(a) * cos(b), sin(b) * flat, sin(a) * cos(b)) * r * 1.012
				end or nil, w * 3.2, 0, 1, gone)
			end
		end
	end
	-- the zone while it still fits in a hand: a ball in three turning hoops
	local function seed(c: any): (Vector3?, number?, number?) -> ()
		local shell, grid = inked(c, "ZoneSeed", INK), inked(c, "ZoneSeedGrid", nil, GRID, 0.05)
		local skin, core = solid(shell, "ball", ZONE, 0.45), solid(grid, "ball", WHITE)
		local hoops, shine = { strip(grid, 18, GRID), strip(grid, 18, GRID), strip(grid, 18, DEEP) }, strip(grid, 3, WHITE)
		return function(at: Vector3?, r: number?, t: number?)
			if not at or not r or not t or r < 0.05 then
				skin.CFrame, core.CFrame = AWAY, AWAY
				for _, q in hoops do q() end
				shine()
				return
			end
			skin.Size, skin.CFrame = Vector3.one * r * 2, CFrame.new(at)
			core.Size, core.CFrame = Vector3.one * r * (0.5 + 0.06 * sin(t * 23)), CFrame.new(at)
			for i, q in hoops do
				local cf = CFrame.new(at) * (i == 1 and A(0, 0, 0.35) or i == 2 and A(t * 4, 0.6, 0) or A(1.2, 0, t * -5))
				q(circle(cf, r * (i == 1 and 1.34 or 1.04)), r * 0.085)
			end
			local look = CFrame.lookAt(at, at + lensFrom(at))
			shine(function(u) local a = lerp(1.9, 2.7, u); return look * V(cos(a) * -r * 0.72, sin(a) * r * 0.72, -r * 0.75) end, r * 0.16)
		end
	end

	------------------------------------------------------------------ pieces of the street
	-- a slab with its kerb, its stripe and the rock it was torn out of. It is two halves from the start, cut at height `cut`:
	-- draw(top, bottom, size) puts them where they belong; the pale cut faces only show once they are apart
	local function chunk(m: Instance, w: number, h: number, d: number, cut: number): (CFrame?, CFrame?, number?) -> ()
		local list: { any } = {}
		local function piece(shape: string, color: Color3, size: Vector3, cf: CFrame, top: boolean)
			table.insert(list, { p = solid(m, shape, color), size = size, cf = cf, top = top })
		end
		local lid = h * 0.2 -- the road surface
		local under = h / 2 - lid
		piece("box", ASPHALT, V(w, lid, d), CFrame.new(0, h / 2 - lid / 2, 0), true)
		piece("box", KERB, V(w * 0.16, lid * 1.35, d * 1.02), CFrame.new(w * 0.44, h / 2 - lid * 0.42, 0), true)
		piece("box", GRID, V(w * 0.1, lid * 0.2, d * 0.62), CFrame.new(-w * 0.12, h / 2 + 0.02, 0), true)
		piece("box", ROCK, V(w * 0.9, under - cut, d * 0.9), CFrame.new(0, (under + cut) / 2, 0), true)
		piece("box", ROCK2, V(w * 0.4, (under - cut) * 0.7, d * 0.3), CFrame.new(-w * 0.32, (under + cut) / 2 + 0.05, d * 0.36), true)
		piece("box", GRID, V(w * 0.86, 0.08, d * 0.86), CFrame.new(0, cut + 0.02, 0), true)
		local low = cut + h * 0.28 -- how thick the lower box is before it turns into teeth
		piece("box", ROCK, V(w * 0.9, low, d * 0.9), CFrame.new(0, cut - low / 2, 0), false)
		piece("box", GRID, V(w * 0.86, 0.08, d * 0.86), CFrame.new(0, cut - 0.02, 0), false)
		for i = 1, 4 do
			local x, z = (i % 2 == 0 and 1 or -1) * w * 0.22, (i > 2 and 1 or -1) * d * 0.21
			local long = h * rng:NextNumber(0.34, 0.6)
			piece("spike", i % 2 == 0 and ROCK2 or ROCK, V(w * 0.5, long, d * 0.5), CFrame.new(x, cut - low - long * 0.42, z) * A(pi, i, 0), false)
		end
		return function(top: CFrame?, bottom: CFrame?, size: number?)
			local s = size or 1
			for _, q in list do
				local base = q.top and top or bottom
				if not base or not top or s < 0.03 then q.p.CFrame = AWAY continue end
				q.p.Size, q.p.CFrame = q.size * s, base * CFrame.new(q.cf.Position * s) * q.cf.Rotation
			end
		end
	end

	------------------------------------------------------------------ the street
	local function parkedBlocks(): { BasePart }
		local list = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and not (CameraRig.Preview and not b:GetAttribute("Practice")) then table.insert(list, b) end
		end
		return list
	end
	-- what is parked on the stage steps out of the picture
	local function clearing(c: any): (boolean) -> ()
		local parked: { BasePart } = {}
		for _, b in parkedBlocks() do
			table.insert(parked, b)
			for _, d in b:GetDescendants() do
				if d:IsA("BasePart") then table.insert(parked, d) end
			end
		end
		local function set(on: boolean)
			for _, d in parked do d.LocalTransparencyModifier = on and 1 or 0 end
			if not on then table.clear(parked) end
		end
		keep(c, { Destroy = function() set(false) end })
		return set
	end
	local function stand(c: any, wide: number, z0: number, z1: number): Vector3
		c.pos = V(clamp(c.pos.X, -wide, wide), FLOOR, clamp(c.pos.Z, z0, z1))
		return c.pos
	end
	-- back to where the raid is watched from
	local function settle(k: number, from: Vector3, to: Vector3, fov: number, roll: number)
		local e = smooth(k)
		cam(from:Lerp(V(0, FLOOR + 61, 50), e), to:Lerp(V(0, FLOOR, 4), e), lerp(fov, 60, e), roll * (1 - e))
	end
	-- a cool light at his back, so he keeps an edge against the night
	local function backlight(c: any): (Vector3, number) -> ()
		local q = keep(c, solid(FX.Folder, "box", INK, 1))
		q.Name, q.Size, q.CFrame = "ZoneRim", V(0.2, 0.2, 0.2), CFrame.new(c.pos + V(0, 5, 4))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = PALE, 20, 0, false, q
		return function(at: Vector3, power: number) q.CFrame, l.Brightness = CFrame.new(at), power * 0.45 end
	end
	local function breeze(c: any, dt: number, x: number, z: number)
		c.rig.swayV += V(x, z * 0.6, z) * 520 * math.min(dt, 1 / 20)
	end

	------------------------------------------------------------------ the surgeon
	type Hold = { at: Vector3, dir: Vector3 }
	local SHOULDER: Hold = { at = V(1.3, -0.4, -0.78), dir = V(0.34, 0.66, 0.74) } -- sheathed, over the right shoulder
	local LOWERED: Hold = { at = V(1.36, -0.62, -0.5), dir = V(0.62, 0.34, 0.72) }
	local FREE_R = CFrame.new(1.28, -0.3, -0.25)
	-- his left hand: fingers along +Y, palm looks down -Z, thumb on +X
	local POCKET = CFrame.new(-1.12, -0.7, -0.12) * A(pi, 0, 0)
	local SPREAD, FIST, TWO, LOOSE = { 0, 0, 0, 0, 0, 1 }, { 1, 1, 1, 1, 1, 0 }, { 1, 0, 0, 1, 1, 0.12 }, { 0.35, 0.3, 0.35, 0.4, 0.45, 0.2 } -- curls thumb to little finger, spread
	local LONG, HILT = 4.7, 1.35 -- blade and grip, in body radii: he is hardly two of them across
	local function hold(h: Hold): CFrame
		return CFrame.lookAt(h.at, h.at + h.dir, V(0, 1, -0.01))
	end
	local function mixed(a: Hold, b: Hold, k: number): CFrame
		return hold({ at = a.at:Lerp(b.at, k), dir = a.dir.Unit:Lerp(b.dir.Unit, k) })
	end
	-- the one cut: from far right, level, across the front to far left
	local function sweep(k: number): CFrame
		local a = lerp(-1.95, 1.75, k) -- 0 = straight ahead, minus = his right
		local at = V(-sin(a) * 1.34, -0.12, -cos(a) * 1.34 - 0.1)
		return CFrame.lookAt(at, at + V(-sin(a + 0.35 * (k - 0.35)), 0, -cos(a + 0.35 * (k - 0.35))), V(0, 1, 0)) * A(0, 0, pi / 2)
	end
	-- feet apart, k = how low
	local function brace(p: any, g: any, k: number, lean: number)
		local up = A(-lean, 0, 0)
		p.rf = up * CFrame.new(0.42 + 0.34 * k, 0.32 * k - 1.45, 0.42 * k) * A(-0.25 * k, 0, 0)
		p.lf = up * CFrame.new(-0.42 - 0.34 * k, 0.32 * k - 1.45, -0.5 * k)
		g.kneeR, g.kneeL = V(0.2, 0.08, -0.22) * k, V(-0.2, 0.12, -0.36) * k
	end

	-- what the ball rig does not have on its own: a left hand with five fingers, hoodie sleeves, plain trousers,
	-- and a nodachi longer than he is tall, in a cross-wrapped sheath with fur round its mouth
	local function gear(c: any): any
		local rig, p0 = c.rig, c.pose
		local self = {
			fingers = LOOSE, big = 1, kneeR = Vector3.zero, kneeL = Vector3.zero, elbowR = V(0.2, -0.2, 0.1), elbowL = V(-0.2, -0.2, 0.1),
			bare = 0, -- how much of the blade is out of the sheath, 0..1
			sheath = nil :: CFrame?, -- where the sheath is while the blade is out, in body space (radii)
			palm = AWAY.Position, tips = AWAY.Position, guard = AWAY.Position, tip = AWAY.Position,
		}
		local function part(shape: string, color: Color3): any
			return keep(c, solid(rig.model, shape, color))
		end
		local limbs: { any } = {}
		for i = 1, 2 do
			local spots = {}
			for j = 1, 6 do spots[j] = part("ball", JEANS) end
			limbs[i] = {
				up = part("tube", HOODIE), fore = part("tube", HOODIE), joint = part("ball", HOODIE), cuff = part("tube", HOODIE), band = part("tube", CUFF), now = Vector3.zero,
				thigh = part("tube", JEANS), shin = part("tube", JEANS), knee = part("ball", JEANS), spots = spots, bent = Vector3.zero,
			}
		end
		-- the hand
		local palm, heel, mark = part("box", GLOVE), part("ball", GLOVE), { part("box", GLOVE), part("box", GLOVE) } -- fingerless glove, nothing drawn on it
		local ROOTS = { V(0.17, -0.08, -0.03), V(0.155, 0.17, 0), V(0.052, 0.2, 0), V(-0.052, 0.19, 0), V(-0.155, 0.15, 0) }
		local LONGS = { 0.3, 0.36, 0.41, 0.37, 0.29 }
		local digits: { any } = {}
		for i = 1, 5 do digits[i] = { a = part("tube", SKIN), b = part("tube", SKIN), k = part("ball", SKIN), t = part("ball", SKIN) } end
		local curl = table.clone(LOOSE)
		-- the sword
		local BITS = 11
		local steel, edge, spine, wood, wraps = {}, {}, {}, {}, {}
		for i = 1, BITS do
			steel[i], edge[i], spine[i], wood[i] = part("box", STEEL), part("box", WHITE), part("box", SPINE), part("box", VIOLET)
			wraps[i] = { part("box", FUR), part("box", i % 2 == 0 and LILAC or FUR) }
		end
		local point, butt, grip, pommel = part("spike", STEEL), part("ball", FUR), part("tube", VIOLET), part("ball", GOLD)
		local tape: { any }, fur: { any }, collar: { any } = {}, {}, {}
		for i = 1, 5 do tape[i] = { part("box", FUR), part("box", FUR) } end
		for i = 1, 14 do fur[i] = part("ball", i % 3 == 0 and LILAC or FUR) end
		for i = 1, 8 do collar[i] = part("ball", i % 2 == 0 and LILAC or FUR) end
		local function along(u: number): Vector3 -- the bow of the blade, guard to point
			return V(0, 0.42 * u * u, -LONG * u)
		end

		for _, a in c.crew do -- he paints his own arcs, the see-through ribbons that follow every hand stay off
			for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
		end
		local OFF = { "ArmR", "ArmL", "LegR", "LegL", "HandL", "SleeveR", "SleeveL", "Gear", "Stow" }
		local last = os.clock()
		rig.Render = function(r: any, shown: any) -- right after the rig is posed
			OrbHero.Render(r, shown)
			for _, k in OFF do r:_show(k, false) end
			local p = r.drawn or p0
			local z, now = p.scale, os.clock()
			local dt = clamp(now - last, 1 / 480, 1 / 20)
			last = now
			local ease = 1 - math.exp(-dt * 24)
			for i, l in limbs do
				local s = i == 1 and 1 or -1
				l.now, l.bent = l.now:Lerp(i == 1 and self.elbowR or self.elbowL, ease), l.bent:Lerp(i == 1 and self.kneeR or self.kneeL, ease)
				local hand = r:HandWorld(i == 2).Position
				local a = p.cf * (V(0.9 * s, -0.12, -0.05) * p.squash * z)
				local mid = (a + hand) / 2 + p.cf:VectorToWorldSpace(l.now) * z
				local w = p.armWidth * 2 * z
				local wrist = mid:Lerp(hand, 0.86)
				tube(l.up, a, mid, w * 1.4); tube(l.fore, mid, wrist, w * 1.5)
				l.joint.Size, l.joint.CFrame = Vector3.one * w * 1.48, CFrame.new(mid)
				tube(l.cuff, mid:Lerp(hand, 0.62), wrist, w * 1.74); tube(l.band, mid:Lerp(hand, 0.72), mid:Lerp(hand, 0.8), w * 1.8)
				local foot = r.parts[i == 1 and "FootR" or "FootL"].part.CFrame
				local ankle = foot.Position + foot.UpVector * 0.1 * z
				local hip = p.cf * (V(0.42 * s, -0.74, 0) * p.squash * z)
				local knee = (hip + ankle) / 2 + p.cf:VectorToWorldSpace(l.bent) * z
				local lw = 0.38 * z * p.limb
				tube(l.thigh, hip, knee, lw * 1.12); tube(l.shin, knee, ankle, lw)
				l.knee.Size, l.knee.CFrame = Vector3.one * lw * 1.14, CFrame.new(knee)
				for j, q in l.spots do
					local a1, b1 = j <= 2 and hip or knee, j <= 2 and knee or ankle
					local o = CFrame.lookAt(a1:Lerp(b1, (j * 0.37) % 0.8 + 0.1), b1 + V(0, 0, 0.0001)) * A(0, 0, j * 2.1 + i)
					q.Size, q.CFrame = V(0.17, 0.05, 0.17) * z, o * CFrame.new(0, lw * (j <= 2 and 0.55 or 0.49), 0)
				end
			end

			-- fingers
			for i = 1, 6 do curl[i] += (self.fingers[i] - curl[i]) * ease end
			local h = z * p.limb * self.big
			local hand = r:HandWorld(true)
			palm.Size, palm.CFrame = V(0.4, 0.38, 0.17) * h, hand
			heel.Size, heel.CFrame = V(0.46, 0.5, 0.27) * h, hand * CFrame.new(0, -0.03 * h, 0)
			for i, q in mark do q.Size, q.CFrame = V(0.05, 0.24, 0.03) * h, hand * CFrame.new(0, 0, 0.125 * h) * A(0, 0, i == 1 and 0.78 or -0.78) end
			local tips = Vector3.zero
			for i, q in digits do
				local k, long = curl[i], LONGS[i]
				local root, d1, d2 = ROOTS[i], nil :: any, nil :: any
				if i == 1 then
					d1 = V(0.85, 0.5 + 0.2 * curl[6], -0.12):Lerp(V(0.05, 0.6, -0.8), k).Unit
					d2 = V(0.7, 0.75, -0.12):Lerp(V(-0.95, 0.25, -0.35), k).Unit
				else
					local s = (3.5 - i) * 0.24 * curl[6] * (1 - k)
					local a1, a2 = k * 1.5, k * 3.1
					d1, d2 = V(sin(s) * cos(a1), cos(s) * cos(a1), -sin(a1)), V(sin(s) * cos(a2), cos(s) * cos(a2), -sin(a2))
				end
				local joint = root + d1 * long * 0.52
				local tip = joint + d2 * long * 0.48
				local w = (i == 1 and 0.135 or i == 5 and 0.105 or 0.12) * h
				local ra, ja, ta = hand * (root * h), hand * (joint * h), hand * (tip * h)
				tube(q.a, ra, ja, w); tube(q.b, ja, ta, w * 0.94)
				q.k.Size, q.k.CFrame = Vector3.one * w * 1.04, CFrame.new(ja)
				q.t.Size, q.t.CFrame = Vector3.one * w * 0.96, CFrame.new(ta)
				if i == 2 or i == 3 then tips += ta / 2 end
			end
			self.palm, self.tips = hand * (V(0, 0.05, -0.1) * h), tips

			-- the nodachi: `sword` is its guard, the blade runs down -Z
			local sword = r:HandWorld() * p.bladeR * CFrame.new(0, 0, -0.42 * z)
			local case = self.sheath and p.cf * CFrame.new(self.sheath.Position * z) * self.sheath.Rotation or sword
			self.guard, self.tip = sword.Position, sword * (along(1) * z)
			for i = 1, BITS do
				local a, b = along((i - 1) / BITS), along(i / BITS)
				local cf = CFrame.lookAt((a + b) / 2 * z, b * z)
				local len = (b - a).Magnitude * z * 1.06
				local on = self.bare * BITS > i - 0.6
				local thin = 1 - 0.35 * (i / BITS)
				steel[i].Size, steel[i].CFrame = V(0.07, 0.2 * thin, len) * V(z, z, 1), on and sword * cf or AWAY
				edge[i].Size, edge[i].CFrame = V(0.05, 0.06, len) * V(z, z, 1), on and sword * cf * CFrame.new(0, -0.11 * thin * z, 0) or AWAY
				spine[i].Size, spine[i].CFrame = V(0.085, 0.045, len) * V(z, z, 1), on and sword * cf * CFrame.new(0, 0.1 * thin * z, 0) or AWAY
				wood[i].Size, wood[i].CFrame = V(0.19, 0.3, len) * V(z, z, 1), case * cf
				for j, q in wraps[i] do
					q.Size, q.CFrame = V(0.205, 0.5, 0.04) * z, case * cf * A((j == 1 and 1 or -1) * 0.72, 0, 0)
				end
			end
			local e1, e2 = along(0.94), along(1)
			point.Size = V(0.09, 0.62, 0.2) * z
			point.CFrame = self.bare > 0.95 and sword * CFrame.lookAt(e2 * z, (e2 * 2 - e1) * z) * CFrame.new(0, 0.02 * z, -0.24 * z) * A(-pi / 2, 0, 0) or AWAY
			butt.Size, butt.CFrame = V(0.3, 0.4, 0.3) * z, case * CFrame.new(e2 * z)
			tube(grip, sword * V(0, 0, 0), sword * V(0, 0, HILT * z), 0.19 * z)
			pommel.Size, pommel.CFrame = V(0.25, 0.25, 0.16) * z, sword * CFrame.new(0, 0, HILT * z)
			for i, t in tape do
				for j, q in t do
					q.Size, q.CFrame = V(0.2, 0.26, 0.045) * z, sword * CFrame.new(0, 0, (0.12 + i * 0.21) * z) * A((j == 1 and 1 or -1) * 0.72, 0, 0)
				end
			end
			for i, q in fur do -- tufts round the guard
				local a = i / #fur * pi * 2
				local w = 0.2 + 0.05 * (i % 3)
				q.Size, q.CFrame = V(w, w * 1.3, 0.2) * z, sword * A(0, 0, a) * CFrame.new(0, 0.2 * z, (i % 2 == 0 and 0.04 or -0.05) * z) * A(0, 0, 0.3)
			end
			for i, q in collar do
				q.Size, q.CFrame = V(0.2, 0.26, 0.2) * z, case * A(0, 0, i / #collar * pi * 2) * CFrame.new(0, 0.15 * z, -0.24 * z)
			end
		end
		keep(c, { Destroy = function()
			rig.Render = nil
			rig.model.Parent = FX.Folder
			for _, k in OFF do rig:_show(k, true) end
		end })
		return self
	end

	------------------------------------------------------------------ Q: two fingers, one flick
	function scenes.PositionSwap(c)
		local p, S, pos = begin(c)
		-- the server swaps him with the block nearest to the boss, or puts him in front of the boss if there is none
		local block: BasePart?, best = nil, math.huge
		for _, b in parkedBlocks() do
			local far = ((b.Position - BOSS) * V(1, 0, 1)).Magnitude
			if far < best then block, best = b, far end
		end
		local goal = block and block.Position or V(BOSS.X, 0, FRONT + 12)
		pos = stand(c, 22, 8, 30)
		goal = V(clamp(goal.X, -24, 24), FLOOR, clamp(goal.Z, FRONT + 8, 26))
		if (goal - pos).Magnitude < 12 then pos = V(pos.X, FLOOR, math.min(30, goal.Z + 14)); c.pos = pos end
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		-- what trades places with him: a painted copy of that block, or a piece of the street
		local lump = inked(c, "SwapBlock", INK, ZONE, 0.88)
		local slab = chunk(lump, 6, 4, 5, 0)
		local copy: { any } = {}
		local high = 2
		if block then
			high = block.Position.Y - FLOOR
			local src: { any } = { block }
			for _, d in block:GetDescendants() do table.insert(src, d) end
			for _, d in src do
				if d:IsA("BasePart") and d.Transparency < 0.95 then
					local q: any = d:Clone()
					for _, x in q:GetChildren() do
						if not x:IsA("DataModelMesh") and not x:IsA("SurfaceAppearance") then x:Destroy() end
					end
					q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow, q.LocalTransparencyModifier = true, false, false, false, false, 0
					if q.Material == Enum.Material.Neon then cel(q) end
					q.CFrame, q.Parent = AWAY, lump
					table.insert(copy, { p = q, size = q.Size, rel = block.CFrame.Rotation * block.CFrame:ToObjectSpace(d.CFrame) })
				end
			end
		end
		-- thin = 0..1: pulled into an upright line, the way both of them go
		local function place(at: Vector3, thin: number)
			if thin >= 0.97 then
				slab()
				for _, q in copy do q.p.CFrame = AWAY end
			elseif #copy > 0 then
				for _, q in copy do
					q.p.Size, q.p.CFrame = q.size * (1 - thin), CFrame.new(at + V(0, high + thin * 3, 0)) * CFrame.new(q.rel.Position * (1 - thin)) * q.rel.Rotation
				end
			else
				local cf = CFrame.new(at + V(0, 3 + thin * 2, 0)) * A(0, 0.5, 0)
				slab(cf, cf, 1 - thin)
			end
		end
		local clear = clearing(c)
		clear(true)
		local g, light = gear(c), backlight(c)
		local lines = inked(c, "SwapLines", nil, GRID, 0.05)
		local blue = inked(c, "SwapRings", INK, ZONE, 0.1)
		local target = reticle(lines, 24, GRID)
		local rings, waves = {}, {}
		for i = 1, 2 do rings[i] = { reticle(blue, 32, ZONE), reticle(lines, 32, GRID), strip(lines, 26, GRID) } end
		for i = 1, 5 do waves[i] = strip(i % 2 == 0 and lines or blue, 26, i % 2 == 0 and GRID or ZONE) end
		FX.Mood(DEEP, -0.12, 0.25, -0.1)

		-- 1. the sword comes down a little, two fingers go up, a ring starts turning round them
		local UP = CFrame.new(-1.42, 0.1, -1.2) * A(rad(-8), rad(-12), rad(-6))
		local FLICK = CFrame.new(-1.62, 0.22, -1.1) * A(rad(-20), rad(150), rad(28))
		local eye1, look1 = pos + mid + V(-3, 0.5, -11.6), pos + mid + V(-0.9, 0.25, 0)
		run(c, 0.55, function(k, dt, t)
			local e = out(seg(k, 0.05, 0.6), 3)
			face(p, "Open", "Smirk")
			p.swords = 0
			p.cf = body(pos, 0.14 * e, S, 0, rad(2 * e))
			p.rh, p.lh = mixed(SHOULDER, LOWERED, e), POCKET:Lerp(UP, e)
			g.fingers, g.big = e > 0.2 and TWO or LOOSE, lerp(1, 1.2, e)
			g.elbowL = V(-0.32, -0.42, 0.15) * e
			brace(p, g, 0.25 * e, 0)
			breeze(c, dt, 0.02, 0.02 * sin(t * 9))
			light(pos + mid + V(2.5, 3, 4), 2.4)
			place(goal, 0)
			local r = 1.05 * out(seg(k, 0.4, 0.8)) * (1 + 0.05 * sin(t * 30))
			target(k > 0.4 and CFrame.new(g.tips - V(0, 0.25, 0)) * A(0.32, 0, 0.2) or nil, r, 0.085, t * 7)
			if c.once("in") then FX.Sound("steel", 1.3, 0.6); FX.Sound("charge", 1.9, 0.8) end
			if k > 0.42 and c.once("ring") then FX.Sound("tick", 1.6, 1.2); FX.Sound("void", 1.8, 0.5, 0.3) end
			cam(eye1 + V(0.5, -0.1, 1.7) * smooth(k), look1, lerp(48, 42, k), lerp(-4, -1, k))
		end)

		-- 2. the wrist turns over; one ring under him, one under what is standing down the street
		local way = (goal - pos)
		local side = pos.X > 0 and -1 or 1
		local across = V(-way.Z, 0, way.X).Unit
		local eye2, look2 = pos + V(side * 9.5, 9.5, 14.5), pos:Lerp(goal, 0.5) + V(0, 2.2, 0)
		local SNAP, CUTTO = 0.64, 0.8
		run(c, hit, function(k, dt, t)
			local flick = out(seg(t, SNAP, SNAP + 0.09), 2)
			local thin = inn(seg(t, hit - 0.13, hit), 2)
			face(p, "Open", "Smirk")
			p.cf = thin < 0.97 and body(pos, 0.14, S * 1, thin * 3, rad(2 - 5 * flick)) or AWAY
			p.squash = V(1 - 0.75 * thin, 1 + 0.9 * thin, 1 - 0.75 * thin)
			p.limb = 1 - 0.6 * thin
			p.rh, p.lh = hold(LOWERED), UP:Lerp(FLICK, flick)
			g.fingers = TWO
			g.elbowL = V(-0.32, -0.42, 0.15)
			brace(p, g, 0.25, 0)
			breeze(c, dt, 0.07 * flick, 0.05 * sin(t * 27))
			light(pos + mid + V(2.5, 3, 4), 2.4)
			local wind = 0.25 * (1 - flick) * seg(t, 0.55, SNAP)
			target(t < SNAP + 0.14 and CFrame.new(g.tips - V(0, 0.25, 0)) * A(0.32, 0, 0.2 + wind) or nil, lerp(1.05, 3.4, flick), 0.085 * (1 + flick), t * 9, seg(t, SNAP + 0.05, SNAP + 0.14))
			if t > SNAP and c.once("snap") then
				FX.Sound("pop", 1.5, 1.4); FX.Sound("zap", 1.7, 0.9); FX.Shake(0.8); CameraRig.Hit(0.4)
				spark(g.tips, 2.2)
			end
			local open = out(seg(t, SNAP + 0.04, hit - 0.1), 3)
			local shut = inn(seg(t, hit - 0.13, hit), 2)
			for i, q in rings do
				local at = i == 1 and pos or goal
				local r = lerp(0.5, 5.4, open) * (1 - 0.72 * shut)
				local on = open > 0
				q[1](on and CFrame.new(at + V(0, 0.35, 0)) or nil, r, 0.42, t * 5)
				q[2](on and CFrame.new(at + V(0, 0.6, 0)) or nil, r * 0.8, 0.16, -t * 7)
				-- a third one climbs up them like a scanner
				q[3](on and circle(CFrame.new(at + V(0, 0.6 + 6 * ((t * 2.6 + i * 0.3) % 1), 0)), r * 0.78) or nil, 0.13)
			end
			place(goal, thin)
			-- the street between them ripples
			local head = smooth(seg(t, CUTTO - 0.05, hit - 0.12))
			for i, q in waves do
				local o = across * (i - 3) * 1.15
				q(head > 0.02 and function(u: number): Vector3
					local swell = sin(u * pi)
					return pos:Lerp(goal, u) + o * (0.45 + 0.55 * swell) + across * sin(u * 19 + t * 34 * (i % 2 == 0 and -1 or 1) + i) * 0.55 * swell + V(0, 0.9 + 1.5 * swell, 0)
				end or nil, i == 3 and 0.26 or 0.15, 0, head)
			end
			if t > CUTTO and c.once("rings") then FX.Sound("void", 1.5, 0.9, 0.4); FX.Sound("swing", 1.4, 0.7); FX.SpeedLines(0.25, GRID) end
			if t < CUTTO then
				cam(eye1 + V(0.5, -0.1, 1.7) + V(0, 0, 0.6) * k, look1, lerp(42, 40, k), -1)
			else
				local z = seg(t, CUTTO, hit)
				cam(eye2 + V(0, -0.8, -2) * smooth(z), look2, lerp(58, 53, z), side * lerp(5, 3, z))
			end
		end)

		-- 3. he is there, it is here
		p.squash, p.limb = Vector3.one, 1
		local near = side * -1
		if abs(goal.X + near * 9) > 34 then near = -near end
		local eye3, look3 = goal + V(near * 6.5, 4.4, -9.6), goal + V(near * -1.4, 2.5, 3)
		eye3 = V(eye3.X, eye3.Y, math.max(eye3.Z, -38))
		CameraRig.Look(eye3, look3, 56, near * -5)
		CameraRig.Hit(1.4); FX.ImpactFrame(ZONE); FX.Shake(2)
		FX.Sound("pop", 0.9, 1.6); FX.Sound("zap", 1.1, 1.2); FX.Sound("blast", 1.5, 0.9); FX.Sound("steel", 1.7, 0.9)
		for i, at in { goal, pos } do
			hoop(at + V(0, 0.5, 0), 2, 11, GRID, 0.42); hoop(at + V(0, 0.35, 0), 1.5, 8.5, DEEP, 0.36)
			FX.Burst(at + mid, "spark", i == 1 and 14 or 10, WHITE, ZONE, 30, 1.1, 0.34)
			FX.Puffs(at + V(0, 0.4, 0), 5, 5, 0.9, DUST, 0.4, 1.2)
		end
		local bits = scatter(blue, MOTES, 26, 0.42, 5, function(i: number): (Vector3, Vector3)
			local a = i * 2.4
			return (i % 2 == 0 and goal or pos) + V(cos(a) * 1.4, rng:NextNumber(0.5, 6), sin(a) * 1.4), V(cos(a) * 11, rng:NextNumber(0, 7), sin(a) * 11)
		end)
		for _, q in waves do q() end
		target()
		watch(c, function(k, t)
			local T = t - hit
			local rest = smooth(seg(T, 0.08, 0.26))
			face(p, "Open", "Smirk")
			p.cf = body(goal, near * -0.32 * (1 - seg(k, 0.6, 1)), S, 0, rad(-4 * (1 - rest)))
			brace(p, g, 0.35 * (1 - rest), 0)
			p.rh, p.lh = mixed(LOWERED, SHOULDER, rest), FLICK:Lerp(POCKET, smooth(seg(T, 0.14, 0.3)))
			g.fingers = rest > 0.4 and LOOSE or TWO
			g.elbowL = V(-0.32, -0.42, 0.15) * (1 - rest)
			light(goal + mid + V(-2, 4, 4), 2.4 * (1 - k))
			place(pos, 0)
			local fade = seg(T, 0.02, 0.32)
			for i, q in rings do
				local at = i == 1 and pos or goal
				q[1](CFrame.new(at + V(0, 0.35, 0)), lerp(2, 6.4, out(fade)), 0.42 * (1 - fade), t * 5, seg(fade, 0.45, 1))
				q[2](CFrame.new(at + V(0, 0.6, 0)), lerp(1.5, 5, out(fade)), 0.16 * (1 - fade), -t * 7, seg(fade, 0.45, 1))
				q[3](fade < 0.9 and circle(CFrame.new(at + V(0, 0.6 + 6.5 * fade, 0)), 3.2 * (1 - 0.5 * fade)) or nil, 0.13)
			end
			bits(T)
			local up = seg(k, 0.4, 1)
			settle(up, eye3 + V(near * 12, 9, 0) * sin(smooth(up) * pi), look3, 56, near * -5)
			if T > 0.24 and c.once("clear") then clear(false); place(pos, 1); lump.Parent = nil end
		end)
		bits()
	end

	------------------------------------------------------------------ E: an open palm, and it is his room now
	function scenes.PiercingZone(c)
		local p, S = begin(c)
		local home = c.pos
		local pos = stand(c, 14, 17, 28)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local R = 16 -- the server's radius
		local clear = clearing(c)
		clear(true)
		local g, light = gear(c), backlight(c)
		local orb, zone = seed(c), room(c, 28)
		local side = pos.X > 0 and -1 or 1
		FX.Mood(DEEP, -0.14, 0.25, -0.08)

		-- 1. the flat of his hand, straight at the lens
		local PUSH = CFrame.new(-1.38, 0.08, -1.5) * A(rad(6), rad(-6), rad(4))
		local TURN = CFrame.new(-1.42, -0.2, -1.4) * A(rad(-84), rad(-8), rad(4)) -- palm to the sky, fingers forward
		local eye1, look1 = pos + mid + V(-3, 0.5, -12.4), pos + mid + V(-1.1, 0.2, 0)
		run(c, 0.45, function(k, dt, t)
			local e = out(seg(k, 0.05, 0.6), 3)
			face(p, "Open", "Smirk")
			p.swords = 0
			p.cf = body(pos, 0.12 * e, S, 0, rad(-4 * e))
			p.rh, p.lh = hold(SHOULDER), POCKET:Lerp(PUSH, e)
			g.fingers, g.big = e > 0.15 and SPREAD or LOOSE, lerp(1, 1.3, e)
			g.elbowL = V(-0.2, -0.28, 0.05) * e
			brace(p, g, 0.4 * e, 0)
			breeze(c, dt, 0.03 * e, 0.03 * sin(t * 13))
			light(pos + mid + V(2.5, 3, 4), 2.4)
			local r = 0.7 * out(seg(k, 0.42, 0.95), 2)
			orb(g.palm + V(-0.15, 0.2, -1.1), r, t)
			if c.once("in") then FX.Sound("wind", 1.7, 0.6); FX.Sound("charge", 1.7, 0.9) end
			if k > 0.45 and c.once("seed") then FX.Sound("void", 1.8, 0.8, 0.4); hoop(CFrame.new(g.palm + V(0, 0, -1)) * A(pi / 2, 0, 0), 3.4, 0.6, GRID, 0.22) end
			cam(eye1 + V(0.7, -0.2, 1.6) * smooth(k), look1, lerp(50, 44, k), lerp(5, 2, k))
		end)

		-- 2. the wrist rolls over; the ball rises off his palm, drops onto the street and opens
		local GO = 0.86
		local eye2, look2 = pos + V(side * 12, 13.5, 19), MIDDLE + V(0, 3.4, 1)
		run(c, hit, function(k, dt, t)
			local roll = smooth(seg(t, 0.45, 0.66))
			local fly = seg(t, GO - 0.1, GO + 0.06)
			local grow = seg(t, GO + 0.02, hit)
			face(p, "Open", grow > 0 and "Open" or "Smirk")
			p.cf = body(pos, 0.12, S, 0, rad(-4))
			p.rh, p.lh = hold(SHOULDER), PUSH:Lerp(TURN, roll) + V(0, 0.38 * out(seg(t, 0.7, GO)), 0)
			g.fingers = SPREAD
			g.elbowL = V(-0.2, -0.34, 0.05)
			brace(p, g, 0.4, 0)
			breeze(c, dt, -0.05 * grow, 0.05 * sin(t * 24))
			light(pos + mid + V(2.5, 3, 4), 2.4)
			local over = g.palm + (V(-0.2, 0.2, -1.1)):Lerp(V(0, 1.25, 0), roll)
			orb(fly < 1 and over:Lerp(MIDDLE + V(0, 1, 0), inn(fly, 2)) or nil, lerp(0.7, 0.95, roll) * (1 - 0.3 * fly), t * (1 + roll))
			if t > 0.5 and c.once("roll") then FX.Sound("swing", 1.5, 0.6) end
			if grow > 0 then
				local r = R * (0.75 * out(grow, 2.4) + 0.25 * grow ^ 6)
				zone(MIDDLE, r, 1, t * 0.8 + 2 * (1 - out(grow)), 0.2)
				if c.once("open") then
					FX.Sound("void", 1.15, 1.4, 0.7); FX.Sound("wind", 1.3, 0.9, 0.5); FX.Shake(1.2)
					hoop(MIDDLE + V(0, 0.4, 0), 1, 15, WHITE, 0.45)
				end
				if every(t, dt, 15) then
					local a = rng:NextNumber(0, pi * 2)
					FX.Puffs(MIDDLE + V(cos(a) * r, 0.4, sin(a) * r), 2, 3, 0.9, DUST, 0.35, 1.2)
				end
			end
			if t < GO - 0.1 then
				cam(eye1 + V(0.7, -0.2, 1.6) + V(-0.6, 0.7, 0.4) * smooth(k * 2), look1 + V(0, 0.4 * roll, 0), 44, 2)
			else
				local z = out(seg(t, GO - 0.1, GO + 0.2), 3)
				local from = pos + V(side * 8, 5, 12)
				cam(from:Lerp(eye2, z), (pos + mid):Lerp(look2, z), lerp(52, 60, z), side * lerp(-6, 2, z))
			end
		end)

		-- 3. the dome sinks into the road and only its plan is left
		CameraRig.Hit(1.3); FX.ImpactFrame(PALE); FX.Shake(1.9)
		FX.Sound("sub", 0.9, 1.2); FX.Sound("steel", 1.2, 1); FX.Sound("blast", 1.4, 0.8)
		hoop(MIDDLE + V(0, 0.6, 0), 12, 22, GRID, 0.4); hoop(MIDDLE + V(0, 0.45, 0), 10, 19, DEEP, 0.34)
		orb()
		local bits = scatter(inked(c, "ZoneMotes", nil, GRID, 0.3), MOTES, 30, 0.5, 4, function(i: number): (Vector3, Vector3)
			local a = i / 30 * pi * 2
			return MIDDLE + V(cos(a) * R, 0.6, sin(a) * R), V(cos(a) * 6, rng:NextNumber(4, 10), sin(a) * 6)
		end)
		watch(c, function(k, t)
			local T = t - hit
			local down = smooth(seg(T, 0.12, 0.34))
			local ease = smooth(seg(T, 0.08, 0.3))
			face(p, "Open", "Smirk")
			p.cf = body(pos:Lerp(home, smooth(seg(k, 0.5, 1))) + V(0, 0.35 * sin(ease * pi), 1.3 * ease * (1 - seg(k, 0.6, 1))), 0.12 * (1 - ease), S, 0, rad(-4 + 6 * sin(ease * pi)))
			brace(p, g, 0.4 * (1 - ease), 0)
			p.rh, p.lh = hold(SHOULDER), (TURN + V(0, 0.38, 0)):Lerp(POCKET, ease)
			g.fingers, g.big = ease > 0.4 and LOOSE or SPREAD, lerp(1.3, 1, ease)
			g.elbowL = V(-0.2, -0.34, 0.05) * (1 - ease)
			light(pos + mid + V(2.5, 3, 4), 2.4 * (1 - k))
			zone(MIDDLE, R * (1 + 0.05 * sin(seg(T, 0, 0.16) * pi)), 1 - down, t * 0.8, lerp(0.2, 0.26, down))
			bits(T)
			settle(seg(k, 0.36, 1), eye2, look2, 60, side * 2)
			if T > 0.2 and c.once("clear") then clear(false) end
			if down >= 1 and c.once("down") then FX.Sound("tick", 0.8, 1.2) end
		end)
		bits()
	end

	------------------------------------------------------------------ R: everything floats, and one level cut
	function scenes.LevitatingSlashZone(c)
		local small = c.S
		local p, S = begin(c, 2.2)
		local home = c.pos
		local pos = stand(c, 7, 14, 16)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local R = 30 -- sixty studs across
		local CUT_Y = FLOOR + 9 -- where the one cut goes through
		-- where there are real blocks, a piece of the street comes up in their place
		local spots: { Vector3 } = {}
		for _, b in parkedBlocks() do
			if #spots < 5 and ((b.Position - MIDDLE) * V(1, 0, 1)).Magnitude < 22 and ((b.Position - pos) * V(1, 0, 1)).Magnitude > 10 then table.insert(spots, V(b.Position.X, 0, b.Position.Z)) end
		end
		for _, q in { V(-15, 0, -4), V(13, 0, -7), V(-3, 0, -13), V(-19, 0, 8), V(19, 0, 5), V(4, 0, -21), V(-11, 0, -18), V(16, 0, -17), V(5, 0, 1), V(-8, 0, 5), V(17, 0, 15) } do
			local free = true
			for _, o in spots do free = free and (o - q).Magnitude > 8 end
			if free and #spots < 11 then table.insert(spots, q + V(MIDDLE.X, 0, MIDDLE.Z)) end
		end
		local clear = clearing(c)
		clear(true)
		local g, light = gear(c), backlight(c)
		local orb, zone = seed(c), room(c, 30)
		local pale, blue = inked(c, "ZoneLines", nil, GRID, 0.05), inked(c, "ZoneRings", INK, ZONE, 0.1)
		FX.Mood(DEEP, -0.22, 0.4, -0.12)

		-- 1. the sword on his shoulder; the left hand leaves the pocket and goes all the way up
		local HIGH = CFrame.new(-1.3, 1.42, -0.62) * A(rad(-74), rad(-10), rad(12)) -- palm to the sky
		local eye1, look1 = pos + mid + V(-4.6, -1, -15), pos + mid + V(-0.9, 1.75, 0)
		run(c, 1.0, function(k, dt, t)
			local up = smooth(seg(k, 0.2, 0.6))
			face(p, "Open", "Smirk")
			p.swords = 0
			p.cf = body(pos, 0.2 - 0.06 * up, S, 0, rad(3 * up))
			brace(p, g, 0.12 + 0.2 * up, 0)
			p.rh = hold(SHOULDER)
			p.lh = up < 0.5 and POCKET:Lerp(CFrame.new(-1.75, 0.3, -0.75) * A(rad(-20), 0, rad(30)), up * 2) or (CFrame.new(-1.75, 0.3, -0.75) * A(rad(-20), 0, rad(30))):Lerp(HIGH, up * 2 - 1)
			g.fingers, g.big = up > 0.3 and SPREAD or LOOSE, lerp(1, 1.3, up)
			g.elbowL = V(-0.34, -0.2, 0.05) * sin(up * pi) + V(-0.18, 0, 0.05) * up
			breeze(c, dt, 0.02 + 0.05 * up, 0.03 * sin(t * 11))
			light(pos + mid + V(2.5, 3, 4), 2.6)
			local born = out(seg(k, 0.6, 0.92), 2)
			orb(g.palm + V(0, 1.45, 0), 1.05 * born, t)
			if c.once("in") then FX.Sound("wind", 0.8, 0.8, 0.8); FX.Sound("steel", 0.9, 0.6) end
			if k > 0.2 and c.once("lift") then FX.Sound("wind", 1.7, 0.7); FX.Sound("charge", 1.2, 1.1) end
			if k > 0.6 and c.once("orb") then
				FX.Sound("void", 1.6, 1, 0.5); FX.Shake(0.6); spark(g.palm + V(0, 1.4, 0), 2.6)
				hoop(g.palm + V(0, 1.4, 0), 4.5, 0.8, GRID, 0.3); hoop(pos + V(0, 0.3, 0), 1.5, 9, DEEP, 0.5)
			end
			cam(eye1 + V(0.8, 0, 1.4) * smooth(k), look1 + V(0, 0.4, 0) * smooth(k), lerp(48, 46, k), lerp(-6, -2, k))
		end)

		-- 2. it does not stop at the kerb
		eye1 += V(0.8, 0, 1.4); look1 += V(0, 0.4, 0)
		local eye2, look2 = V(-24, FLOOR + 31, 47), MIDDLE + V(0, 7, 2)
		local top = pos + mid + V(-1.3, 1.6, -0.6) * S + V(0, 1, 0)
		run(c, 2.2, function(k, dt, t)
			local pulse = seg(t, 1, 1.14)
			local grow = seg(t, 1.12, 2.1)
			local e = 0.35 * grow + 0.65 * smooth(grow)
			face(p, "Open", "Open")
			p.cf = body(pos, 0.14, S, 0, rad(3 + 4 * out(grow)))
			brace(p, g, 0.4, 0)
			p.rh, p.lh = hold(SHOULDER), HIGH + V(0, 0.12 * out(grow), 0)
			g.fingers, g.big, g.elbowL = SPREAD, 1.3, V(-0.18, 0, 0.05)
			breeze(c, dt, -0.09 * (1 - grow), 0.06 * sin(t * 23))
			light(pos + mid + V(2.5, 3, 4), 2.6)
			orb(pulse < 1 and g.palm + V(0, 1.45, 0) or nil, 1.05 * (1 - 0.5 * sin(pulse * pi * 0.5)), t * 2) -- it draws breath first
			if grow > 0 then
				local r = lerp(1.2, R, e)
				local at = top:Lerp(MIDDLE, smooth(seg(grow, 0, 0.45)))
				zone(at, r, 1, 0.5 * t, lerp(0.09, 0.3, e))
				if c.once("open") then
					FX.Sound("void", 0.8, 1.8, 1.2); FX.Sound("sub", 0.7, 1.3); FX.Sound("blast", 0.9, 0.9); FX.Shake(2); FX.Flash(PALE, 0.28, 0.16); CameraRig.Hit(0.5)
					for i = 1, 3 do hoop(top - V(0, i * 1.4, 0), 1, 8 + i * 5, i == 2 and WHITE or DEEP, 0.45 + i * 0.08) end
				end
				if every(t, dt, 18) and grow < 0.95 then
					for _ = 1, 2 do
						local a = rng:NextNumber(0, pi * 2)
						local o = MIDDLE + V(cos(a), 0, sin(a)) * r
						FX.Puffs(V(o.X, FLOOR + 0.6, o.Z), 2, 4, 1.6, DUST, 0.45, 2)
					end
					FX.Shake(0.9)
				end
			end
			if t > 2.08 and c.once("full") then FX.Sound("tick", 0.7, 1.6); FX.Sound("steel", 0.8, 0.8); FX.Shake(1.2); hoop(MIDDLE + V(0, 0.5, 0), 27, 34, WHITE, 0.4) end
			local z = smooth(seg(t, 1.06, 1.72))
			cam(eye1:Lerp(eye2, z) + V(-17 * sin(z * pi), 2 * sin(z * pi), 0), look1:Lerp(look2, z), lerp(46, 60, z), lerp(-2, 3, z))
		end)
		orb()

		-- 3. an open hand closes, and what lies on the road does not lie there any longer
		local stones = inked(c, "ZoneStreet", INK, ZONE, 0.9)
		local slabs: { any } = {}
		for i, q in spots do
			local h = rng:NextNumber(3.4, 5)
			local y = CUT_Y + rng:NextNumber(-0.7, 0.7)
			slabs[i] = {
				at = q, y = y, h = h, lag = 0.05 + 0.3 * ((i * 0.37) % 1), yaw = rng:NextNumber(0, 6.28), tilt = rng:NextNumber(-0.5, 0.5), way = V(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)),
				draw = chunk(stones, rng:NextNumber(4.2, 6.6), h, rng:NextNumber(3.8, 5.6), CUT_Y - y), risen = strip(blue, 20, ZONE), risen2 = strip(pale, 20, GRID),
			}
		end
		local pebbles: { any } = {}
		for i = 1, 26 do
			local a = i * 2.4
			local far = 5 + 21 * ((i * 0.618) % 1)
			pebbles[i] = { p = solid(stones, "box", i % 3 == 0 and KERB or i % 3 == 1 and ROCK or ASPHALT), at = MIDDLE + V(cos(a) * far, 0, sin(a) * far), h = rng:NextNumber(4, 17), s = rng:NextNumber(0.4, 1) }
		end
		-- lift 0..1 (each has its own moment); level = 1 when they hang dead still, waiting
		local function float(k: number, t: number, level: number)
			for i, q in slabs do
				local e = out(seg(k, q.lag, q.lag + 0.6), 2.6)
				local bob = sin(t * 2.4 + i) * 0.45 * (1 - level)
				local cf = CFrame.new(q.at.X, lerp(FLOOR - q.h * 0.9, q.y, e) + bob * e, q.at.Z) * A(0, q.yaw + (t - 2.2) * 0.35, 0) * A(q.tilt * (1 - level) * sin(e * pi * 0.8), 0, 0.12 * sin(t * 1.9 + i) * (1 - level))
				q.draw(e > 0.01 and cf or nil, cf, 1)
				local x = seg(k, q.lag, q.lag + 0.75)
				for j, ring in { q.risen, q.risen2 } do
					local v = seg(x, (j - 1) * 0.18, 0.8 + (j - 1) * 0.2)
					ring(v > 0 and v < 1 and circle(CFrame.new(q.at.X, FLOOR + 0.4 + 11 * out(v, 2), q.at.Z), lerp(4.6, 2.6, v)) or nil, (j == 1 and 0.34 or 0.14) * (1 - v))
				end
				if x > 0.02 and c.once("rise" .. i) then
					FX.Puffs(V(q.at.X, FLOOR + 0.4, q.at.Z), 4, 4.5, 1.2, DUST, 0.5, 1.6)
					if i % 3 == 1 then FX.Sound("rock", rng:NextNumber(0.8, 1.2), 0.7); FX.Shake(1) end
				end
			end
			for i, q in pebbles do
				local e = out(seg(k, 0.1 + (i % 7) * 0.05, 1), 2)
				q.p.Size = Vector3.one * q.s
				q.p.CFrame = e > 0 and CFrame.new(q.at.X, FLOOR + q.h * e, q.at.Z) * A(t * 0.8 + i, i, t * 0.6) or AWAY
			end
		end
		local OPEN = CFrame.new(-1.5, -0.1, -1.15) * A(rad(-70), 0, rad(10))
		local CLENCH = CFrame.new(-1.62, 0.95, -0.95) * A(rad(-12), rad(160), rad(8))
		local eye3, look3 = pos + V(-6.2, 3, 9.6), V(pos.X * 0.5 + 1.5, FLOOR + 7, MIDDLE.Z - 7)
		run(c, 3.0, function(k, dt, t)
			local down = seg(k, 0, 0.12)
			local lift = smooth(seg(k, 0.14, 0.62))
			face(p, "Open", "Smirk")
			p.cf = body(pos, 0.1, S, 0.12 * lift, rad(-3 + 7 * lift))
			brace(p, g, 0.5 - 0.2 * lift, 0)
			p.rh, p.lh = hold(SHOULDER), (HIGH:Lerp(OPEN, down)):Lerp(CLENCH, lift)
			g.fingers, g.big = k > 0.12 and FIST or SPREAD, 1.35
			g.elbowL = V(-0.3, -0.36, 0.05)
			breeze(c, dt, -0.03, 0.03 * sin(t * 12))
			light(pos + mid + V(2.5, 3, 5), 3)
			if k > 0.12 and c.once("fist") then FX.Sound("land", 1.1, 1); FX.Sound("sub", 0.8, 1.2); FX.Sound("void", 0.9, 1, 0.7); FX.Shake(1.6); spark(g.palm, 2.4) end
			zone(MIDDLE, R, 1, 0.5 * t, 0.26, 0, 1)
			float(k * 1.02, t, smooth(seg(k, 0.75, 1)))
			cam(eye3 + V(0.6, -0.9, -1.2) * smooth(k), look3 + V(0, 1.2, 0) * smooth(k), lerp(72, 68, k), lerp(4, 1, k))
		end)

		-- 4. the blade comes out, and goes round once
		local rest = hold(SHOULDER) * CFrame.new(0, 0, -0.42)
		g.sheath = rest -- the sheath stays where it was
		local WIDE, CUT0 = 3.3, 3.45
		local AT_HIP = CFrame.lookAt(V(-1.25, -0.62, -0.35), V(-1.9, -0.25, 1.2))
		local front, frontTo = pos + mid + V(3.4, -0.7, -11.2), pos + mid + V(0.5, 0.15, 0)
		local eye4, look4 = V(-24, FLOOR + 23, 40), MIDDLE + V(0, 7, 2)
		-- the cut itself, seen from the side: strips of the plane behind a long white crescent
		local sheet, rim = inked(c, "ZoneCut", GRID, STEEL, 0.6), inked(c, "ZoneCutEdge", INK, WHITE, 0)
		local N = 22
		local planks: { any }, moon: { any } = {}, {}
		for i = 1, N do planks[i] = solid(sheet, "box", i % 4 == 0 and GRID or i % 2 == 0 and STEEL or PALE, 0.5) end
		for i = 1, 40 do moon[i] = solid(rim, "box", WHITE) end
		-- k = how far across, thin = 1..0 how much of it is left
		local function plane(k: number, thin: number)
			local rr = math.sqrt(R * R - (CUT_Y - FLOOR) ^ 2) + 1.2
			local x1 = lerp(rr, -rr, k)
			for i, q in planks do
				local o = lerp(-1, 1, (i - 0.5) / N)
				local half = math.sqrt(1 - o * o) * rr
				local from = math.max(-half, x1 + 9 * o * o)
				local long = half - from
				if long < 0.2 or thin < 0.03 or k <= 0 then q.CFrame = AWAY continue end
				q.Size = V(long, 0.12 + 0.1 * thin, 2 * rr / N * (i % 2 == 0 and thin or thin ^ 2.2) * 0.98)
				q.CFrame = CFrame.new(MIDDLE.X + (half + from) / 2, CUT_Y, MIDDLE.Z + o * rr)
			end
			for i, q in moon do
				local o = lerp(-0.98, 0.98, (i - 0.5) / #moon)
				local fat = (1 - o * o) * 3.4 * math.min(1, k * 5) * (k < 1 and 1 or thin ^ 3)
				if fat < 0.05 or k <= 0 then q.CFrame = AWAY continue end
				local slant = math.atan(18 * o / rr)
				q.Size = V(fat * cos(slant), 0.4, 2 * rr / #moon * 1.12 / cos(slant))
				q.CFrame = CFrame.new(MIDDLE.X + x1 + 9 * o * o + fat / 2, CUT_Y + 0.05, MIDDLE.Z + o * rr) * A(0, slant, 0)
			end
		end
		local streaks: { any } = {}
		for i = 1, 3 do streaks[i] = strip(i == 2 and pale or blue, 16, i == 2 and WHITE or DEEP) end
		run(c, hit, function(k, dt, t)
			local draw = seg(t, 3.02, WIDE) ^ 1.6
			local swing = smooth(seg(t, CUT0, hit - 0.03))
			local coil = out(seg(t, WIDE, CUT0), 2)
			local close = t < WIDE
			face(p, "Open", close and "Smirk" or "Open")
			local lean = rad(close and 2 or -10)
			p.cf = body(pos, close and 0.1 - 0.35 * draw or lerp(-0.35, -0.75, coil) + 1.35 * swing, S, 0, lean)
			brace(p, g, close and 0.5 or 0.9, lean)
			if close then -- hand and hilt come forward, out of the sheath
				local h = SHOULDER
				p.rh = hold({ at = h.at - h.dir.Unit * 1.15 * draw, dir = h.dir })
				g.bare = 0.34 * draw
				g.sheath = rest
				p.lh = CLENCH:Lerp(CFrame.new(-1.3, -0.35, -0.9) * A(rad(-30), rad(60), 0), smooth(draw))
			else
				p.rh, p.lh = sweep(0.02 + 0.98 * swing), CFrame.new(-1.25, -0.5, -0.3) * A(rad(80), 0, 0)
				g.bare, g.sheath = 1, AT_HIP
			end
			g.elbowR, g.elbowL = V(0.24, -0.1, 0.15) * (1 - swing), V(-0.25, -0.05, 0.2)
			g.fingers, g.big = FIST, 1.2
			breeze(c, dt, 0.03, 0.08 * swing)
			light(pos + mid + V(-2.5, 3, 4), 3)
			if c.once("draw") then FX.Sound("steel", 0.75, 1.5); FX.Sound("charge", 0.9, 0.9) end
			if draw > 0.45 and c.once("glint") then spark(g.guard + V(0, 0.4, -0.4), 2.4); FX.Sound("tick", 2, 1.2) end
			zone(MIDDLE, R, 1, 0.5 * t, 0.28, 0, 1)
			float(1.4, t, 1)
			local across = inn(seg(t, CUT0 + 0.04, hit), 1.5)
			plane(across, 1)
			-- the arc the point of the sword leaves in the air
			for i, q in streaks do
				q(swing > 0.02 and function(u: number): Vector3
					local a = lerp(-1.95, 1.75, u) + 0.35 + lerp(-0.75, 0.6, u)
					return pos + mid + V(-sin(a), 0, -cos(a)) * (5 + LONG * S * 0.62 + (i - 2) * 1.1) + V(0, -0.3, 0)
				end or nil, i == 2 and 0.3 or 0.42, math.max(0, swing - 0.6), swing)
			end
			if t > CUT0 and c.once("swing") then
				FX.Sound("swing", 0.6, 1.8); FX.Sound("slash", 0.7, 1.6); FX.Sound("cleave", 1.1, 1.2); FX.Shake(1.6); FX.SpeedLines(hit - CUT0, GRID)
			end
			if close then
				cam(front + V(-0.4, 0, 1.4) * smooth(draw), frontTo, lerp(47, 42, draw), lerp(-3, -7, draw))
			else
				local z = seg(t, WIDE, hit)
				cam(eye4 + V(2.4, -1.4, -3) * z, look4, lerp(60, 56, z), lerp(-5, -8, z))
			end
		end)

		-- 5. for a moment nothing happens. Then everything has two halves
		eye4 += V(2.4, -1.4, -3)
		CameraRig.Hit(2); FX.ImpactFrame(ZONE); FX.Shake(3)
		FX.Sound("cleave", 0.6, 2); FX.Sound("sub", 0.55, 1.6); FX.Sound("steel", 0.6, 1.4); FX.Sound("blastBig", 0.8, 1.2)
		for i = 1, 3 do hoop(MIDDLE + V(0, CUT_Y - FLOOR + (i - 2) * 0.3, 0), 22, 32 + i * 3, i == 2 and WHITE or DEEP, 0.36 + i * 0.06) end
		for _, q in slabs do
			q.risen(); q.risen2()
			FX.Burst(V(q.at.X, CUT_Y, q.at.Z), "spark", 7, WHITE, ZONE, 26, 1.1, 0.35)
		end
		for _, q in streaks do q() end
		local motes = scatter(blue, MOTES, 60, 0.75, -2, function(i: number): (Vector3, Vector3)
			local up, a = math.asin((i - 0.5) / 60), i * 2.4
			local o = V(cos(a) * cos(up), sin(up), sin(a) * cos(up))
			return MIDDLE + o * R * 0.96, o * -13 + V(0, 3, 0)
		end)
		local crumbs = scatter(stones, { ROCK, ROCK2, KERB }, 34, 0.7, 24, function(i: number): (Vector3, Vector3)
			local q = slabs[(i - 1) % #slabs + 1]
			return V(q.at.X, CUT_Y, q.at.Z), V(rng:NextNumber(-9, 9), rng:NextNumber(2, 11), rng:NextNumber(-9, 9))
		end)
		local BACK = 0.8 -- one last swap: he is back where the ball is
		local rings = { reticle(pale, 26, GRID), reticle(pale, 26, GRID) }
		watch(c, function(_, t)
			local T = t - hit
			local fall = math.max(0, T - 0.1)
			for i, q in slabs do
				local base = CFrame.new(q.at.X, q.y, q.at.Z) * A(0, q.yaw + (hit - 2.2) * 0.35, 0)
				local left = seg(T, 0.03, 0.3)
				local apart = q.way.Unit * 2.6 * out(left, 2) + q.way.Unit * 3 * fall
				local gone = 1 - smooth(seg(T, 0.58, 0.82))
				local floorY = FLOOR + q.h * 0.3 * gone
				local topY = math.max(floorY + 0.4, q.y + 0.9 * out(left, 2) + 3 * fall - 34 * fall * fall)
				local lowY = math.max(floorY - 0.3, q.y - 0.5 * out(left, 2) - 44 * fall * fall)
				local turn = fall * (i % 2 == 0 and 1.7 or -1.7)
				q.draw(
					CFrame.new(q.at.X + apart.X, topY, q.at.Z + apart.Z) * base.Rotation * A(turn * 0.8, 0, turn),
					CFrame.new(q.at.X - apart.X, lowY, q.at.Z - apart.Z) * base.Rotation * A(-turn * 0.5, 0, -turn * 0.7),
					gone
				)
				if lowY <= floorY and c.once("land" .. i) then
					FX.Puffs(V(q.at.X, FLOOR + 0.5, q.at.Z), 4, 5, 1.4, DUST, 0.45, 1.8)
					if i % 3 == 0 then FX.Sound("rock", rng:NextNumber(0.8, 1.2), 0.8); FX.Shake(1.1) end
				end
			end
			for i, q in pebbles do
				local s = q.s * (1 - seg(T, 0.45, 0.7))
				q.p.Size = Vector3.one * math.max(s, 0.02)
				q.p.CFrame = s > 0.03 and CFrame.new(q.at.X, math.max(FLOOR + 0.3, FLOOR + q.h - 40 * fall * fall), q.at.Z) * A(t * 3 + i, i, t * 2) or AWAY
			end
			crumbs(T > 0.05 and T - 0.05 or nil)
			plane(1, 1 - out(seg(T, 0.04, 0.42), 2))
			local x = seg(T, 0.3, 0.72)
			zone(x < 1 and MIDDLE or nil, R * (1 - 0.22 * inn(x, 2)), 1, 0.5 * t, 0.28, x, 1)
			motes(T > 0.32 and T - 0.32 or nil)
			if x > 0 and c.once("burst") then FX.Sound("ice", 0.9, 1.3); FX.Sound("void", 1.6, 0.8, 0.4); FX.Shake(1) end

			-- a long follow-through, the blade goes home, the sword back on his shoulder
			local back = T >= BACK
			local put = smooth(seg(T, 0.36, 0.66))
			local thin = back and 1 - out(seg(T, BACK, BACK + 0.14), 2) or inn(seg(T, BACK - 0.12, BACK), 2)
			p.scale = (back and small or S)
			face(p, "Open", "Smirk")
			p.squash, p.limb = V(1 - 0.75 * thin, 1 + 0.8 * thin, 1 - 0.75 * thin), 1 - 0.6 * thin
			p.cf = thin < 0.97 and body(back and home or pos, (0.6 + 0.12 * seg(T, 0, 0.3)) * (1 - put), p.scale, thin * 2, rad(-10 * (1 - put))) or AWAY
			brace(p, g, 0.9 * (1 - put), rad(-10 * (1 - put)))
			g.bare, g.sheath = put < 0.55 and 1 or 0, put < 0.55 and AT_HIP or nil
			p.rh = put < 0.55 and sweep(1) or hold(SHOULDER)
			p.lh = (CFrame.new(-1.25, -0.5, -0.3) * A(rad(80), 0, 0)):Lerp(POCKET, put)
			g.fingers, g.big, g.elbowR, g.elbowL = put > 0.5 and LOOSE or FIST, lerp(1.2, 1, put), V(0.1, -0.2, 0.1), V(-0.2, -0.1, 0.15)
			if put >= 0.55 and c.once("click") then FX.Sound("tick", 1.3, 1.4); FX.Sound("steel", 1.5, 0.8); spark(g.guard, 2.4) end
			light(p.cf.Position + V(0, 4, 4), 2.6 * (1 - seg(T, 0.8, 1.1)))
			for i, q in rings do
				local v = seg(T, BACK - 0.16, BACK + 0.24)
				q(v > 0 and v < 1 and CFrame.new((i == 1 and pos or home) + V(0, 0.4, 0)) or nil, lerp(1, 5.6, out(v)), 0.26 * (1 - v), t * 6)
			end
			if back and c.once("home") then FX.Sound("pop", 1.3, 1); hoop(home + V(0, 0.4, 0), 1, 7, GRID, 0.28) end
			settle(seg(T, 0.42, 1.06), eye4, look4, 56, -8)
			if T > 0.62 and c.once("clear") then clear(false) end
		end)
		motes(); crumbs(); zone(); plane(0, 0)
	end

	return scenes
end
