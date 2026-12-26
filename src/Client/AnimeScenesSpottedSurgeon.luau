--!strict
-- Sea Rovers. The Spotted Hat Surgeon: PositionSwap, PiercingZone and LevitatingSlashZone.
-- Drawn like an operating plan: see-through lavender, thin pale rings, ink outlines, SmoothPlastic only.
-- Mint is for what heals: the crosses etched into the dome, the wave along the rail.
-- He hardly moves. Two fingers, an open palm, a fist: the street does the rest, and the long nodachi leaves its sheath once.
-- AnimeScenes hands over its kit and merges what this returns.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position
local THEATRE = Vector3.new(0, FLOOR, GameConfig.ARENA_ORIGIN.Z - 26) -- the middle of the dome the server leaves round the boss (E and R)
local TALL = 1.4 -- a little higher than half a ball, so the boss fits under it
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs, math.floor
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local ZONE, PALE, DEEP, GRID, INK = hex("B9A6F0"), hex("C9BAF5"), hex("9F88E6"), hex("F3EEFF"), hex("120C1E")
local MINT = hex("5CEEA8") -- what heals is mint, and only that
local STEEL, SPINE, LILAC, VIOLET, FUR = hex("DCE4EC"), hex("8D9DB2"), hex("B9A6E0"), hex("4A3A78"), hex("F6F3FA")
local SKIN, HOODIE, CUFF, JEANS, GLOVE, GOLD = hex("D9A97E"), hex("7C8A3A"), hex("2A2320"), hex("26304A"), hex("1C1C23"), hex("E3B72A")
local ASPHALT, KERB, ROCK, ROCK2 = hex("56627A"), hex("C9D3E0"), hex("8A97AD"), hex("6C7890")
local TAXI, GLASS, CRATES = hex("F2B93B"), hex("6E7BA8"), { hex("E8923A"), hex("D8505A"), hex("4F8FD8") }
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

	------------------------------------------------------------------ the mark of the healer
	-- a medical cross lying flat in cf, `size` across, arms `w` wide
	local function plus(m: Instance, color: Color3): (CFrame?, number?, number?) -> ()
		local a, b = solid(m, "box", color), solid(m, "box", color)
		return function(cf: CFrame?, size: number?, w: number?)
			if not cf or not size or not w or size < 0.05 then
				a.CFrame, b.CFrame = AWAY, AWAY
				return
			end
			local thick = math.max(0.05, w * 0.25)
			a.Size, b.Size = V(size, thick, w), V(w, thick * 1.05, size)
			a.CFrame, b.CFrame = cf, cf
		end
	end
	-- a heart: two beats, then rest. 0..1
	local function pulse(t: number): number
		local b = (t * 1.35) % 1
		return math.max(0, 1 - b * 6, 0.7 * (1 - abs(b - 0.26) * 9))
	end
	-- the seals etched into a dome: crosses turning on its floor, others turning the other way on its wall,
	-- and a mint ring that runs out from the middle with every beat
	local function wards(c: any, n: number): (Vector3, number, number, number, number) -> ()
		local mint, lilac = inked(c, "ZoneSeals", INK, MINT, 0.08), inked(c, "ZoneSeals2", INK, PALE, 0.1)
		local ground, wall: { any } = {}, {}
		for i = 1, 8 do ground[i] = plus(i % 2 == 0 and lilac or mint, i % 2 == 0 and PALE or MINT) end
		for i = 1, 6 do wall[i] = plus(i % 2 == 0 and lilac or mint, i % 2 == 0 and PALE or MINT) end
		local ripple, band = strip(mint, n, MINT), strip(lilac, n, ZONE)
		local begun = os.clock()
		return function(at: Vector3, r: number, flat: number, turn: number, beat: number)
			local z = math.min(r / 16, 1.8)
			local swell = 1 + 0.3 * beat
			local lens = CameraRig.Override
			local function near(o: Vector3): boolean
				return lens ~= nil and r > 20 and (lens.Position - o).Magnitude < 18
			end
			for i, q in ground do
				local a = turn + i * pi / 4
				local o = at + V(cos(a) * r * 0.8, 0.36, sin(a) * r * 0.8)
				q(not near(o) and CFrame.new(o) * A(0, -a, 0) or nil, (i % 2 == 0 and 1.7 or 2.7) * z * swell, (i % 2 == 0 and 0.5 or 0.85) * z)
			end
			local up = rad(28)
			for i, q in wall do
				local a = -turn * 0.8 + i * pi / 3
				local o = at + V(cos(a) * cos(up), sin(up) * flat, sin(a) * cos(up)) * r * 1.01
				local look = V(cos(a) * cos(up), sin(up) / flat, sin(a) * cos(up)).Unit
				q(not near(o) and CFrame.lookAt(o, o + look) * A(pi / 2, 0, 0) or nil, 2.6 * z * swell, 0.8 * z)
			end
			local u = ((os.clock() - begun) * 1.35) % 1
			ripple(circle(CFrame.new(at + V(0, 0.3, 0)), r * lerp(0.1, 1, out(u, 2))), (r > 20 and 0.34 or 0.7 * z) * (1 - u))
			band(circle(CFrame.new(at + V(0, 0.28, 0)) * A(0, -turn, 0), r * 0.9), 0.24 * math.min(1, z))
		end
	end
	-- a towering crescent in the plane of cf, `long` to each side, bowed `deep` along -Z.
	-- k = how far it has been drawn, thin = 1..0 how much of it is left, way = which side it starts from
	local function arc(c: any, n: number): (CFrame, number, number, number, number, number, number) -> ()
		local body2, core = inked(c, "ZoneArc", INK, ZONE, 0.1), inked(c, "ZoneArcCore", nil, WHITE, 0)
		local list: { any } = {}
		for i = 1, n do list[i] = { solid(body2, "box", ZONE), solid(core, "box", WHITE) } end
		return function(cf: CFrame, long: number, deep: number, way: number, k: number, thin: number, fat: number)
			local function f(u: number): Vector3
				local a = lerp(-1.25, 1.25, u) * way
				return V(sin(a) * long, 0, -cos(a) * deep)
			end
			for i, q in list do
				local u0, u1 = (i - 1) / n, i / n
				local a, b = f(u0), f(u1)
				local w = 6 * fat * sin((i - 0.5) / n * pi) ^ 0.8 * thin
				for j, s in q do
					local wide = w * (j == 1 and 1 or 0.5)
					if k < u1 or wide < 0.05 then s.CFrame = AWAY continue end
					s.Size = V(wide, j == 1 and 0.35 or 0.5, (b - a).Magnitude * 1.12)
					s.CFrame = cf * CFrame.lookAt((a + b) / 2, b)
				end
			end
		end
	end

	------------------------------------------------------------------ pieces of the street
	-- A thing made of boxes that is already in four pieces: split level at height `cut` and upright through its middle.
	-- draw(upper left, upper right, lower left, lower right, size) puts them where they belong.
	-- The pale cut faces lie inside until the pieces part.
	type Item = { color: Color3, size: Vector3, at: Vector3, core: boolean?, shape: string?, turn: CFrame? }
	local function carve(m: Instance, cut: number, items: { Item }): (CFrame, CFrame, CFrame, CFrame, number) -> ()
		local list: { any } = {}
		local function add(shape: string, color: Color3, size: Vector3, cf: CFrame, n: number)
			local q = solid(m, shape, color)
			q.Size = size
			table.insert(list, { p = q, size = size, cf = cf, n = n })
		end
		for _, it in items do
			if it.shape then
				add(it.shape, it.color, it.size, CFrame.new(it.at) * (it.turn or CFrame.identity), (it.at.Y >= cut and 0 or 2) + (it.at.X < 0 and 1 or 2))
				continue
			end
			local lo, hi = it.at - it.size / 2, it.at + it.size / 2
			for n = 1, 4 do
				local left, high = n % 2 == 1, n <= 2
				local x0, x1 = left and lo.X or math.max(lo.X, 0), left and math.min(hi.X, 0) or hi.X
				local y0, y1 = high and math.max(lo.Y, cut) or lo.Y, high and hi.Y or math.min(hi.Y, cut)
				if x1 - x0 < 0.03 or y1 - y0 < 0.03 then continue end
				local mx, my = (x0 + x1) / 2, (y0 + y1) / 2
				add("box", it.color, V(x1 - x0, y1 - y0, it.size.Z), CFrame.new(mx, my, it.at.Z), n)
				if it.core then
					if lo.Y < cut and hi.Y > cut then add("box", GRID, V(x1 - x0 - 0.1, 0.06, it.size.Z - 0.1), CFrame.new(mx, cut + (high and 0.02 or -0.02), it.at.Z), n) end
					if y1 - y0 > 0.2 then add("box", GRID, V(0.06, y1 - y0 - 0.1, it.size.Z - 0.1), CFrame.new(left and -0.02 or 0.02, my, it.at.Z), n) end
				end
			end
		end
		local last = 1
		return function(a: CFrame, b: CFrame, d: CFrame, e: CFrame, s: number)
			local to = { a, b, d, e }
			for _, q in list do
				if s < 0.04 then q.p.CFrame = AWAY continue end
				if s ~= last then q.p.Size = q.size * s end
				q.p.CFrame = to[q.n] * CFrame.new(q.cf.Position * s) * q.cf.Rotation
			end
			last = s
		end
	end
	local function carItems(): { Item }
		local list: { Item } = {
			{ color = TAXI, size = V(4.9, 1.7, 10), at = V(0, -0.4, 0), core = true },
			{ color = GLASS, size = V(4.2, 1.5, 4.9), at = V(0, 1.2, 0.5), core = true },
			{ color = TAXI, size = V(4.4, 0.35, 5.2), at = V(0, 2.1, 0.5) },
			{ color = INK, size = V(5, 0.5, 10.3), at = V(0, -1.15, 0) },
			{ color = GRID, size = V(5, 0.35, 8.4), at = V(0, 0, 0) },
			{ color = GRID, size = V(1.6, 0.55, 0.8), at = V(0, 2.5, 0.5) },
			{ color = GRID, size = V(4, 0.5, 0.2), at = V(0, -0.2, -5.05) },
			{ color = hex("C23A4A"), size = V(4, 0.45, 0.2), at = V(0, -0.2, 5.05) },
		}
		for i = 1, 4 do
			local x, z = i % 2 == 0 and 2.2 or -2.2, i > 2 and 3 or -3
			table.insert(list, { shape = "tube", color = INK, size = V(0.8, 2, 2), at = V(x, -1.25, z) })
			table.insert(list, { shape = "tube", color = KERB, size = V(0.9, 0.9, 0.9), at = V(x, -1.25, z) })
		end
		return list
	end
	local function crateItems(i: number): { Item } -- what the blocks in the way are: a vending machine
		local color = CRATES[i % #CRATES + 1]
		return {
			{ color = color, size = V(4.2, 4.6, 3.4), at = Vector3.zero, core = true },
			{ color = GRID, size = V(3.4, 2.2, 0.3), at = V(0, 0.8, -1.7) },
			{ color = DEEP, size = V(3, 0.3, 0.36), at = V(0, 0.8, -1.72) },
			{ color = INK, size = V(2.6, 0.7, 0.3), at = V(0, -1.4, -1.7) },
			{ color = GRID, size = V(4.4, 0.3, 3.6), at = V(0, 2.3, 0) },
			{ color = INK, size = V(4.3, 0.4, 3.5), at = V(0, -2.2, 0) },
		}
	end
	local function roadItems(): { Item } -- a slab with its kerb, its stripe and the rock it was torn out of
		local w, h, d = rng:NextNumber(4.6, 6.8), rng:NextNumber(3.4, 4.6), rng:NextNumber(4, 5.8)
		local list: { Item } = {
			{ color = ASPHALT, size = V(w, h * 0.22, d), at = V(0, h * 0.39, 0) },
			{ color = KERB, size = V(w * 0.16, h * 0.28, d * 1.02), at = V(w * 0.44, h * 0.4, 0) },
			{ color = GRID, size = V(w * 0.1, h * 0.05, d * 0.62), at = V(-w * 0.14, h * 0.51, 0) },
			{ color = ROCK, size = V(w * 0.9, h * 0.6, d * 0.9), at = Vector3.zero, core = true },
			{ color = ROCK2, size = V(w * 0.4, h * 0.35, d * 0.3), at = V(-w * 0.3, 0, d * 0.36) },
		}
		for i = 1, 4 do
			local long = h * rng:NextNumber(0.4, 0.7)
			table.insert(list, { shape = "spike", color = i % 2 == 0 and ROCK2 or ROCK, size = V(w * 0.5, long, d * 0.5), at = V((i % 2 == 0 and 1 or -1) * w * 0.22, -h * 0.28 - long * 0.42, (i > 2 and 1 or -1) * d * 0.21), turn = A(pi, i, 0) })
		end
		return list
	end

	------------------------------------------------------------------ the street
	local function parkedBlocks(): { BasePart }
		local list = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and not (CameraRig.Preview and not b:GetAttribute("Practice")) then table.insert(list, b) end
		end
		return list
	end
	-- what is parked on the stage steps out of the picture, and so does what is parked there meanwhile
	local function clearing(c: any): (boolean) -> ()
		local parked: { BasePart } = {}
		local late: RBXScriptConnection?, again: RBXScriptConnection? = nil, nil
		local function away(b: Instance)
			if b:IsA("BasePart") then
				table.insert(parked, b)
				b.LocalTransparencyModifier = 1
			end
		end
		local function set(on: boolean)
			if late then
				late:Disconnect()
				if again then again:Disconnect() end
			end
			late = nil
			for _, d in parked do d.LocalTransparencyModifier = 0 end
			table.clear(parked)
			if not on then return end
			for _, b in parkedBlocks() do
				away(b)
				for _, d in b:GetDescendants() do away(d) end
			end
			late = (Workspace :: any).World.Arena.Blocks.DescendantAdded:Connect(function(b)
				if not CameraRig.Preview then away(b) end
			end)
			-- deferred, to have the last word of the frame: the driver turns blocks near the lens to glass, these are not there at all
			local function gone()
				for _, d in parked do d.LocalTransparencyModifier = 1 end
			end
			again = RunService.RenderStepped:Connect(function() task.defer(gone) end)
		end
		keep(c, { Destroy = function() set(false) end })
		return set
	end
	-- the server's dome comes a few frames after the picture lets go: until then a still of this one stands there
	local function linger(c: any)
		for _, q in c.trash do
			if typeof(q) == "Instance" and q:IsA("Model") and (q.Name == "ZoneShell" or q.Name == "ZoneGrid" or q.Name == "ZoneSeals" or q.Name == "ZoneSeals2") then
				local still = q:Clone()
				still.Parent = FX.Folder
				task.delay(0.2, still.Destroy, still)
			end
		end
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
			if rig.gone then return end -- the match ended inside the scene and took the ball along
			rig.model.Parent = FX.Folder
			for _, k in OFF do rig:_show(k, true) end
		end })
		return self
	end

	------------------------------------------------------------------ Q: two fingers, one snap, everybody breathes again
	function scenes.PositionSwap(c)
		local p, S = begin(c)
		local home = c.pos
		local pos = stand(c, 24, 6, 30)
		local goal = V(clamp(home.X * 0.35, -10, 10), FLOOR, BOSS.Z + 11) -- where the server puts the ball it saves
		if (goal - pos).Magnitude < 14 then pos = V(pos.X, FLOOR, goal.Z + 16); c.pos = pos end
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local clear = clearing(c)
		clear(true)
		local g, light = gear(c), backlight(c)
		local lines, blue, green = inked(c, "SwapLines", nil, GRID, 0.05), inked(c, "SwapRings", INK, ZONE, 0.1), inked(c, "SwapHeal", INK, MINT, 0.1)
		local target, second = reticle(lines, 28, GRID), strip(blue, 32, ZONE)
		local ticks: { any } = {}
		for i = 1, 6 do ticks[i] = plus(i % 2 == 0 and green or blue, i % 2 == 0 and MINT or PALE) end
		-- the rings round his finger tips: r = how wide, x = how far they have come apart
		local function halo(at: Vector3?, r: number, turn: number, x: number?)
			local cf = at and CFrame.new(at) * A(0.32, 0, 0.2)
			target(cf, r * 0.62, 0.075, turn, x)
			second(cf and circle(cf * A(0.12, 0, -0.1), r) or nil, 0.13, 0, 1, x)
			for i, q in ticks do
				local a = -turn * 0.7 + i * pi / 3
				q(cf and (x or 0) < 0.5 and cf * CFrame.new(cos(a) * r * 1.32, 0, sin(a) * r * 1.32) or nil, 0.34 * math.min(1, r), 0.11)
			end
		end
		local ends = { reticle(blue, 32, ZONE), reticle(lines, 32, GRID) }
		local aim = strip(green, 1, MINT)
		FX.Mood(DEEP, -0.12, 0.25, -0.1)

		-- 1. the sword comes down a little, two fingers go up, the rings start turning round them
		local UP = CFrame.new(-1.42, 0.1, -1.2) * A(rad(-8), rad(-12), rad(-6))
		local COCK = CFrame.new(-1.3, 0.02, -1.32) * A(rad(4), rad(-34), rad(-16))
		local FLICK = CFrame.new(-1.62, 0.22, -1.1) * A(rad(-20), rad(150), rad(28))
		local eye1, look1 = pos + mid + V(-3, 0.5, -11.6), pos + mid + V(-0.9, 0.25, 0)
		local function him(e: number)
			face(p, "Open", "Smirk")
			p.swords = 0
			p.rh = mixed(SHOULDER, LOWERED, e)
			g.fingers, g.big = e > 0.2 and TWO or LOOSE, lerp(1, 1.25, e)
			g.elbowL = V(-0.32, -0.42, 0.15) * e
			brace(p, g, 0.25 * e, 0)
			light(pos + mid + V(2.5, 3, 4), 2.4)
		end
		run(c, 0.52, function(k, dt, t)
			local e = out(seg(k, 0.05, 0.6), 3)
			him(e)
			p.cf, p.lh = body(pos, 0.14 * e, S, 0, rad(2 * e)), POCKET:Lerp(UP, e)
			breeze(c, dt, 0.02, 0.02 * sin(t * 9))
			halo(k > 0.4 and g.tips - V(0, 0.25, 0) or nil, 1.5 * out(seg(k, 0.4, 0.85)), t * 7)
			if c.once("in") then FX.Sound("steel", 1.3, 0.6); FX.Sound("charge", 1.9, 0.8) end
			if k > 0.42 and c.once("ring") then FX.Sound("tick", 1.6, 1.2); FX.Sound("void", 1.8, 0.5, 0.3) end
			local z = smooth(k)
			cam(eye1 + V(0.3, -0.1, 3) * z, look1 + V(-0.5, 0.2, 0) * z, lerp(48, 42, k), lerp(-4, -1, k))
		end)

		-- 2. both ends are marked: him on the road, and the spot right before the boss
		local side = pos.X > 0 and -1 or 1
		run(c, 0.84, function(k, dt, t)
			him(1)
			p.cf, p.lh = body(pos, 0.14, S, 0, rad(2)), UP
			breeze(c, dt, 0.03, 0.04 * sin(t * 21))
			halo(g.tips - V(0, 0.25, 0), 1.5, t * 7)
			local open = out(seg(k, 0, 0.6), 3)
			ends[1](CFrame.new(pos + V(0, 0.4, 0)), 4.8 * open, 0.4, t * 5)
			ends[2](CFrame.new(goal + V(0, 0.5, 0)), lerp(9, 5.4, open), 0.4, -t * 6)
			aim(function(u) return pos:Lerp(goal, u) + V(0, 0.5, 0) end, 0.24, 0, smooth(seg(k, 0.1, 0.7)))
			if c.once("lock") then FX.Sound("tick", 1.9, 1.2); FX.Sound("swing", 1.5, 0.6) end
			cam(pos + V(side * 8, 7.5, 13.5) + V(0, -0.6, -1.4) * smooth(k), pos:Lerp(goal, 0.5) + V(0, 3, 0), lerp(56, 50, k), side * lerp(5, 2, k))
		end)
		for _, q in ends do q() end
		aim()

		-- 3. finger tips and one eye. The rings draw tight
		local tips = pos + mid + (UP.Position + V(0, 0.62, 0)) * S
		local eye3, look3 = tips + V(-1.6, 0.1, -6.8), tips:Lerp(pos + mid, 0.34) + V(0, 0.1, 0)
		run(c, hit, function(k, dt, t)
			him(1)
			p.cf, p.lh = body(pos, 0.2, S, 0, rad(2)), UP:Lerp(COCK, smooth(k))
			breeze(c, dt, 0.05, 0.05 * sin(t * 27))
			halo(g.tips - V(0, 0.25 - 0.2 * k, 0), lerp(1.75, 0.6, inn(k, 1.6)), t * lerp(7, 13, k))
			if c.once("tight") then FX.Sound("charge", 2.2, 0.8) end
			cam(eye3 + V(0.2, 0, 0.9) * smooth(k), look3, lerp(43, 37, k), lerp(3, 6, k))
		end)

		-- the snap
		p.lh = FLICK
		FX.ImpactFrame(WHITE); CameraRig.Hit(1.2); FX.Shake(2)
		FX.Sound("pop", 1.5, 1.6); FX.Sound("zap", 1.2, 1.2); FX.Sound("blast", 1.5, 0.9); FX.Sound("steel", 1.7, 0.9)
		spark(g.tips, 3)

		-- 4. from behind the rail: the wave runs along it, and one straight streak goes up the street
		local RAIL = V(clamp(home.X, -24, 24), FLOOR, GameConfig.ARENA_ORIGIN.Z + GameConfig.PADDLE_Z)
		local rail = { strip(green, 1, MINT), strip(green, 1, MINT), strip(lines, 1, GRID), strip(lines, 1, GRID) }
		local heals: { any } = {}
		for i = 1, 7 do heals[i] = { x = (i - 4) * 8.5, draw = plus(i % 2 == 0 and blue or green, i % 2 == 0 and PALE or MINT) } end
		local a0, b0 = pos + V(0, 2.4, 0), goal + V(0, 2.4, 0)
		local way = (b0 - a0).Unit
		local N = 16
		local shaft: { any } = {}
		for i = 1, N do shaft[i] = { solid(blue, "box", ZONE), solid(lines, "box", WHITE) } end
		local function streak(tail: number, head: number, fat: number)
			for i, q in shaft do
				local u0, u1 = lerp(tail, head, (i - 1) / N), lerp(tail, head, i / N)
				local w = 3.6 * (i / N) ^ 0.7 * (i == N and 0.55 or 1) * fat
				for j, b in q do
					local wide = w * (j == 1 and 1 or 0.42)
					if head - tail < 0.02 or wide < 0.04 then b.CFrame = AWAY continue end
					local m = a0:Lerp(b0, (u0 + u1) / 2) + V(0, (j - 1) * 0.25, 0)
					b.Size, b.CFrame = V(wide, j == 1 and 0.5 or 0.6, (b0 - a0).Magnitude * (u1 - u0) + 0.05), CFrame.lookAt(m, m + way)
				end
			end
		end
		local from, to = V(pos.X * 0.35, FLOOR + 21, 50), V(pos.X * 0.3, FLOOR + 1, 11)
		local GO = 0.07
		watch(c, function(k, t)
			local T = t - hit
			face(p, "Open", "Smirk")
			halo(T < 0.12 and g.tips or nil, lerp(0.6, 3.4, out(seg(T, 0, 0.1))), t * 9, seg(T, 0.02, 0.12))
			local there = T > GO + 0.09
			local thin = there and 1 - out(seg(T, GO + 0.09, GO + 0.2), 2) or inn(seg(T, GO, GO + 0.05), 2)
			local rest = smooth(seg(T, 0.2, 0.36))
			p.squash, p.limb = V(1 - 0.75 * thin, 1 + 0.9 * thin, 1 - 0.75 * thin), 1 - 0.6 * thin
			p.cf = thin < 0.97 and body(there and goal or pos, there and 0 or 0.2, S, thin * 2, rad(-5 * (1 - rest))) or AWAY
			p.rh, p.lh = mixed(LOWERED, SHOULDER, rest), FLICK:Lerp(POCKET, rest)
			g.fingers, g.elbowL = rest > 0.4 and LOOSE or TWO, V(-0.32, -0.42, 0.15) * (1 - rest)
			if T > GO and c.once("go") then
				hoop(RAIL + V(0, 0.4, 0), 2, 30, MINT, 0.5); hoop(RAIL + V(0, 0.6, 0), 1, 23, GRID, 0.42); hoop(RAIL + V(0, 0.3, 0), 1, 16, DEEP, 0.36)
				hoop(pos + V(0, 0.5, 0), 5, 1, GRID, 0.2)
				FX.Sound("swing", 1.3, 1.2); FX.Sound("void", 1.7, 0.7, 0.3)
			end
			local run2 = out(seg(T, GO, GO + 0.2), 2)
			for i, q in rail do
				local dir = i % 2 == 0 and 1 or -1
				q(function(u) return V(clamp(RAIL.X + dir * 60 * u, -31, 31), FLOOR + (i > 2 and 0.75 or 0.6), RAIL.Z) end, (i > 2 and 0.3 or 0.9) * (1 - seg(T, 0.2, 0.38)), 0, run2)
			end
			for _, q in heals do
				local v = seg(T, GO + abs(q.x - RAIL.X) / 60 * 0.2, GO + 0.3 + abs(q.x - RAIL.X) / 60 * 0.1)
				q.draw(v > 0 and v < 1 and CFrame.new(q.x, FLOOR + 1 + 4 * out(v, 2), RAIL.Z) * A(rad(50), 0, 0) or nil, 2.8 * out(seg(v, 0, 0.3)) * (1 - inn(seg(v, 0.55, 1), 2)), 0.9)
			end
			local head = seg(T, GO, GO + 0.1)
			streak(inn(seg(T, GO + 0.1, GO + 0.26), 2), head, 1 - 0.7 * seg(T, GO + 0.1, GO + 0.26))
			for i = 1, 4 do
				if head > i / 5 and c.once("gate" .. i) then
					local o = a0:Lerp(b0, i / 5)
					hoop(CFrame.lookAt(o, o + way) * A(pi / 2, 0, 0), 1, 3.6, i % 2 == 0 and MINT or GRID, 0.26)
				end
			end
			if there and c.once("there") then
				hoop(goal + V(0, 0.5, 0), 2, 11, GRID, 0.4); hoop(goal + V(0, 0.35, 0), 1.5, 8.5, DEEP, 0.34)
				spark(b0 + V(0, 1, 0), 3.4); FX.Burst(goal + mid, "spark", 14, WHITE, ZONE, 30, 1.1, 0.32); FX.Puffs(goal + V(0, 0.4, 0), 5, 5, 0.9, DUST, 0.36, 1.2)
				FX.Sound("pop", 0.9, 1.4); FX.Shake(1.6)
			end
			light(goal + mid + V(-2, 4, 4), 2.4 * (1 - k))
			if T > 0.05 then settle(seg(T, 0.12, 0.39), from, to, 62, side * 2) end
			if T > 0.22 and c.once("clear") then clear(false) end
		end)
		halo(nil, 0, 0); streak(0, 0, 0)
	end

	------------------------------------------------------------------ E: an open palm, and the boss lies on his table
	function scenes.PiercingZone(c)
		local p, S = begin(c)
		local home = c.pos
		local pos = stand(c, 14, 14, 27)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local R = 16 -- the server's radius
		local clear = clearing(c)
		clear(true)
		local g, light = gear(c), backlight(c)
		local orb, zone, seals = seed(c), room(c, 30), wards(c, 30)
		local mark = plus(inked(c, "ZoneMark", INK, MINT, 0.05), MINT)
		local side = pos.X > 0 and -1 or 1
		FX.Mood(DEEP, -0.14, 0.25, -0.08)

		-- 1. the flat of his hand, straight at the lens
		local PUSH = CFrame.new(-1.38, 0.08, -1.5) * A(rad(6), rad(-6), rad(4))
		local ACROSS = CFrame.new(-0.35, 0.2, -1.6) * A(rad(-10), rad(-50), rad(20))
		local WIDE = CFrame.new(-1.72, 0.42, -1.0) * A(rad(-14), rad(38), rad(8))
		local eye1, look1 = pos + mid + V(-3, 0.5, -12.4), pos + mid + V(-1.1, 0.2, 0)
		local function seedAt(at: Vector3, r: number, t: number)
			orb(at, r, t)
			mark(r > 0.05 and CFrame.lookAt(at + lensFrom(at) * r * 1.1, at) * A(pi / 2, 0, 0) or nil, r * 0.95, r * 0.3)
		end
		run(c, 0.52, function(k, dt, t)
			local e = out(seg(k, 0.05, 0.55), 3)
			face(p, "Open", "Smirk")
			p.swords = 0
			p.cf = body(pos, 0.12 * e, S, 0, rad(-4 * e))
			p.rh, p.lh = hold(SHOULDER), POCKET:Lerp(PUSH, e)
			g.fingers, g.big = e > 0.15 and SPREAD or LOOSE, lerp(1, 1.3, e)
			g.elbowL = V(-0.2, -0.28, 0.05) * e
			brace(p, g, 0.4 * e, 0)
			breeze(c, dt, 0.03 * e, 0.03 * sin(t * 13))
			light(pos + mid + V(2.5, 3, 4), 2.4)
			seedAt(g.palm + V(-0.15, 0.2, -1.1), 0.8 * out(seg(k, 0.36, 0.85), 2), t)
			if c.once("in") then FX.Sound("wind", 1.7, 0.6); FX.Sound("charge", 1.7, 0.9) end
			if k > 0.4 and c.once("seed") then FX.Sound("void", 1.8, 0.8, 0.4); hoop(CFrame.new(g.palm + V(0, 0, -1)) * A(pi / 2, 0, 0), 1.9, 0.5, GRID, 0.2) end
			cam(eye1 + V(0.5, -0.2, 2.6) * smooth(k), look1 + V(-0.3, 0, 0) * smooth(k), lerp(50, 42, k), lerp(5, 2, k))
		end)

		-- 2. the arm sweeps out, the ball runs down the street and opens round the boss
		local GO, LAND = 0.6, 0.8
		local eye2, look2 = pos + V(side * 7.5, 5.6, 14.5), THEATRE + V(0, 8, 0)
		local eye3 = V(side * 13, FLOOR + 13, clamp(pos.Z - 1, 14, 24))
		local thrown: Vector3? = nil
		run(c, hit, function(_, dt, t)
			local arm = smooth(seg(t, 0.52, 0.74))
			local grow = seg(t, LAND, hit)
			face(p, "Open", grow > 0 and "Open" or "Smirk")
			p.cf = body(pos, lerp(-0.25, 0.3, arm), S, 0, rad(-6))
			p.rh, p.lh = hold(SHOULDER), ACROSS:Lerp(WIDE, arm)
			g.fingers, g.big, g.elbowL = SPREAD, 1.3, V(-0.2, -0.34, 0.05)
			brace(p, g, 0.5, 0)
			breeze(c, dt, -0.06 * arm, 0.05 * sin(t * 24))
			light(pos + mid + V(2.5, 3, 4), 2.4)
			local fly = seg(t, GO, LAND)
			if fly <= 0 then
				seedAt(g.palm + V(0, 0.4, -1.2), 0.8, t)
			elseif fly < 1 then
				thrown = thrown or g.palm + V(0, 0.4, -1.2)
				seedAt((thrown :: Vector3):Lerp(THEATRE + V(0, 1.5, 0), inn(fly, 1.6)) + V(0, 4 * sin(fly * pi), 0), lerp(0.8, 1.4, fly), t * 2)
			else
				orb(); mark()
			end
			if c.once("sweep") then FX.Sound("swing", 1.2, 1); FX.Sound("wind", 1.5, 0.8) end
			if grow > 0 then
				local e = 0.78 * out(grow, 2.6) + 0.22 * grow ^ 5
				local r = R * e
				zone(THEATRE, r, TALL, t * 0.8 + 2.4 * (1 - out(grow)), 0.22)
				seals(THEATRE, r, TALL, t * 0.9 + 3 * (1 - out(grow)), pulse(t))
				if c.once("open") then
					FX.Sound("void", 1.15, 1.4, 0.7); FX.Sound("wind", 1.3, 0.9, 0.5); FX.Shake(1.4)
					hoop(THEATRE + V(0, 0.4, 0), 1, 17, WHITE, 0.45); hoop(THEATRE + V(0, 0.55, 0), 1, 13, MINT, 0.4)
				end
				if every(t, dt, 15) then
					local a = rng:NextNumber(0, pi * 2)
					FX.Puffs(THEATRE + V(cos(a) * r, 0.4, sin(a) * r), 2, 3, 0.9, DUST, 0.35, 1.2)
				end
			end
			local z = smooth(seg(t, LAND - 0.12, hit))
			cam(eye2:Lerp(eye3, z), look2 + V(0, 1.5, 0) * z, lerp(60, 54, z), side * lerp(-6, 2, z))
		end)

		-- 3. it stands: one clean beat of the heart, and it stays there when the picture lets go
		CameraRig.Hit(1.2); FX.ImpactFrame(WHITE); FX.Shake(2)
		FX.Sound("sub", 0.9, 1.2); FX.Sound("steel", 1.2, 1); FX.Sound("blast", 1.4, 0.8); FX.Sound("tick", 0.8, 1.2)
		hoop(THEATRE + V(0, 0.6, 0), 12, 23, GRID, 0.4); hoop(THEATRE + V(0, 0.45, 0), 10, 20, MINT, 0.36)
		orb(); mark()
		local bits = scatter(inked(c, "ZoneMotes", INK, GRID, 0.2), { GRID, MINT, ZONE }, 30, 0.55, 4, function(i: number): (Vector3, Vector3)
			local a = i / 30 * pi * 2
			return THEATRE + V(cos(a) * R, 0.6, sin(a) * R), V(cos(a) * 6, rng:NextNumber(5, 13), sin(a) * 6)
		end)
		watch(c, function(k, t)
			local T = t - hit
			local ease = smooth(seg(T, 0.1, 0.32))
			face(p, "Open", "Smirk")
			p.cf = body(pos:Lerp(home, smooth(seg(k, 0.5, 1))) + V(0, 0.35 * sin(ease * pi), 0), 0.3 * (1 - ease), S, 0, rad(-6 + 6 * ease))
			brace(p, g, 0.5 * (1 - ease), 0)
			p.rh, p.lh = hold(SHOULDER), WIDE:Lerp(POCKET, ease)
			g.fingers, g.big, g.elbowL = ease > 0.4 and LOOSE or SPREAD, lerp(1.3, 1, ease), V(-0.2, -0.34, 0.05) * (1 - ease)
			light(pos + mid + V(2.5, 3, 4), 2.4 * (1 - k))
			local r = R * (1 + 0.06 * sin(seg(T, 0, 0.18) * pi))
			zone(THEATRE, r, TALL, t * 0.8, 0.24, 0, 0.75 * ease)
			seals(THEATRE, r, TALL, t * 0.9, math.max(pulse(t), 1 - seg(T, 0, 0.2)))
			bits(T)
			settle(seg(k, 0.3, 1), eye3, look2 + V(0, 1.5, 0), 54, side * 2)
			if T > 0.18 and c.once("clear") then clear(false) end
		end)
		bits()
		linger(c)
	end

	------------------------------------------------------------------ R: everything floats, and three cuts go through all of it
	-- the title over the drawn blade
	local function card(c: any): (number) -> ()
		local gui = keep(c, Instance.new("ScreenGui"))
		gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder, gui.Enabled = "ZoneCard", true, false, 6, false
		gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
		local function band(color: Color3, tr: number, z: number): Frame
			local f = Instance.new("Frame")
			f.AnchorPoint, f.Position, f.BorderSizePixel, f.Rotation, f.ZIndex = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.27), 0, -4, z
			f.BackgroundColor3, f.BackgroundTransparency, f.Parent = color, tr, gui
			return f
		end
		local edge, bar = band(ZONE, 0, 1), band(INK, 0.06, 2)
		local function word(text: string, y: number, h: number, color: Color3, font: string, line: Color3): TextLabel
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency, l.Text, l.TextScaled, l.TextColor3, l.ZIndex = 1, text, true, color, 3
			l.AnchorPoint, l.Position, l.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, y), UDim2.fromScale(0.9, h)
			l.FontFace = Font.new(font, Enum.FontWeight.Bold)
			local s = Instance.new("UIStroke")
			s.Thickness, s.Color, s.Parent = 3, line, l
			l.Parent = bar
			return l
		end
		local big = word("浮遊斬域", 0.4, 0.78, WHITE, "rbxasset://fonts/families/NotoSansJP.json", VIOLET)
		word("LEVITATING SLASH ZONE", 0.85, 0.2, MINT, "rbxasset://fonts/families/Bangers.json", INK)
		return function(k: number) -- 0 = away, 1 = all there
			gui.Enabled = k > 0
			local h = 0.28 * out(k * 1.8, 3)
			bar.Size, edge.Size = UDim2.fromScale(1.2, h), UDim2.fromScale(1.2, h * 1.09)
			big.Size = UDim2.fromScale(0.9, lerp(1.2, 0.78, out(k, 4)))
		end
	end
	function scenes.LevitatingSlashZone(c)
		local small = c.S
		local p, S = begin(c, 2.3)
		local home = c.pos
		local pos = stand(c, 7, 13, 16)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local R = 58 -- kerbs, houses and sky: the whole street is inside
		local CUT_Y = FLOOR + 9 -- where the level cut goes through
		-- two taxis, then a crate wherever a real block stands, then pieces of the road itself
		local spots: { any } = {}
		local function claim(at: Vector3, kind: string, most: number)
			if #spots >= most or ((at - pos) * V(1, 0, 1)).Magnitude < 9 then return end
			for _, o in spots do
				if (o.at - at).Magnitude < 8 then return end
			end
			table.insert(spots, { at = at, kind = kind })
		end
		claim(V(-14, 0, 5), "car", 3); claim(V(15, 0, -4), "car", 3); claim(V(-5, 0, -17), "car", 3)
		for _, b in parkedBlocks() do
			if abs(b.Position.X) < 24 then claim(V(b.Position.X, 0, b.Position.Z), "crate", 7) end
		end
		for i, q in { V(4, 0, -8), V(-19, 0, -9), V(20, 0, 7), V(7, 0, -20), V(-10, 0, -5), V(19, 0, -16), V(-17, 0, -20), V(12, 0, 24) } do
			claim(q, i % 3 == 0 and "crate" or "road", 10)
		end
		local clear = clearing(c)
		clear(true)
		local g, light = gear(c), backlight(c)
		local orb, zone, seals = seed(c), room(c, 40), wards(c, 40)
		local pale, blue = inked(c, "ZoneLines", nil, GRID, 0.05), inked(c, "ZoneRings", INK, ZONE, 0.1)
		local title = card(c)
		FX.Mood(DEEP, -0.2, 0.4, -0.12)
		local function lit(power: number) light(pos + mid + V(2.5, 3, 4), power) end

		-- 1. from the road up: the left hand leaves the pocket and goes all the way up
		local HIGH = CFrame.new(-1.3, 1.42, -0.62) * A(rad(-74), rad(-10), rad(12)) -- palm to the sky
		local HALF = CFrame.new(-1.75, 0.3, -0.75) * A(rad(-20), 0, rad(30))
		local eye1, look1 = pos + V(-4.6, 0.9, -13), pos + mid + V(-0.9, 1.3, 0)
		local BLOW, FULL = 0.78, 1.55
		run(c, BLOW, function(k, dt, t)
			local up = smooth(seg(k, 0.1, 0.62))
			face(p, "Open", "Smirk")
			p.swords = 0
			p.cf = body(pos, 0.2 - 0.06 * up, S, 0, rad(3 * up))
			brace(p, g, 0.12 + 0.2 * up, 0)
			p.rh = hold(SHOULDER)
			p.lh = up < 0.5 and POCKET:Lerp(HALF, up * 2) or HALF:Lerp(HIGH, up * 2 - 1)
			g.fingers, g.big = up > 0.3 and SPREAD or LOOSE, lerp(1, 1.3, up)
			g.elbowL = V(-0.34, -0.2, 0.05) * sin(up * pi) + V(-0.18, 0, 0.05) * up
			breeze(c, dt, 0.02 + 0.05 * up, 0.03 * sin(t * 11))
			lit(2.6)
			local born = out(seg(k, 0.52, 0.8), 2) * (1 - 0.45 * inn(seg(k, 0.84, 1), 2)) -- it draws breath at the end
			orb(g.palm + V(0, 1.45, 0), 1.15 * born, t * 1.5)
			if c.once("in") then FX.Sound("wind", 0.8, 0.8, 0.8); FX.Sound("steel", 0.9, 0.6); FX.Sound("charge", 1.2, 1.1) end
			if k > 0.52 and c.once("orb") then
				FX.Sound("void", 1.6, 1, 0.5); FX.Shake(0.6); spark(g.palm + V(0, 1.4, 0), 2.6)
				hoop(g.palm + V(0, 1.4, 0), 3, 0.8, GRID, 0.26); hoop(pos + V(0, 0.3, 0), 1.5, 9, DEEP, 0.5)
			end
			cam(eye1 + V(0.9, -0.1, 1.8) * smooth(k), look1 + V(0, 0.9, 0) * smooth(k), lerp(54, 50, k), lerp(-8, -4, k))
		end)
		orb()

		-- it does not stop at the kerb: rings climb over the roofs until there is no street outside it
		local top = pos + mid + V(-1.3, 1.6, -0.6) * S + V(0, 1, 0)
		local eye2, look2 = V(clamp(pos.X + 9, -14, 14), FLOOR + 1.6, 38), pos + V(-1, 9, -6)
		run(c, FULL, function(k, dt, t)
			local e = 0.45 * k + 0.55 * smooth(k)
			face(p, "Open", "Open")
			p.cf = body(pos, 0.14, S, 0, rad(3 + 4 * out(k)))
			brace(p, g, 0.4, 0)
			p.rh, p.lh = hold(SHOULDER), HIGH + V(0, 0.12 * out(k), 0)
			g.fingers, g.big, g.elbowL = SPREAD, 1.3, V(-0.18, 0, 0.05)
			breeze(c, dt, -0.09 * (1 - k), 0.06 * sin(t * 23))
			lit(2.6)
			local r = lerp(1.4, R, e ^ 1.25)
			local at = top:Lerp(V(0, FLOOR, 0), smooth(seg(k, 0, 0.4)))
			zone(at, r, 1, 0.5 * t, lerp(0.1, 0.5, e))
			seals(at, r, 1, 0.5 * t, pulse(t))
			if c.once("open") then
				FX.Sound("void", 0.8, 1.8, 1.2); FX.Sound("sub", 0.7, 1.3); FX.Sound("blast", 0.9, 0.9); FX.Shake(2); FX.Flash(PALE, 0.28, 0.16); CameraRig.Hit(0.5)
				for i = 1, 3 do hoop(top - V(0, i * 1.4, 0), 1, 8 + i * 5, i == 2 and WHITE or DEEP, 0.4 + i * 0.08) end
			end
			if every(t, dt, 18) and r < 34 then
				for _ = 1, 2 do
					local a = rng:NextNumber(0, pi * 2)
					FX.Puffs(V(cos(a) * r, FLOOR + 0.6, sin(a) * r), 2, 4, 1.6, DUST, 0.45, 2)
				end
				FX.Shake(0.9)
			end
			if k > 0.93 and c.once("full") then FX.Sound("tick", 0.7, 1.6); FX.Sound("steel", 0.8, 0.8); FX.Shake(1.2) end
			local z = smooth(k)
			cam(eye2 + V(-2, 0, -2) * z, look2 + V(0, 9, -10) * z, lerp(58, 74, z), lerp(6, 2, z))
		end)

		-- 2. an open hand closes, and nothing keeps its weight
		local stones = inked(c, "ZoneStreet", INK, ZONE, 0.93)
		local things: { any } = {}
		for i, q in spots do
			local y, spin = CUT_Y + rng:NextNumber(-0.8, 0.8), i % 2 == 0 and 1 or -1
			things[i] = {
				at = q.at, y = y, low = q.kind == "road" and -4 or 2.4, lag = 0.02 + 0.3 * ((i * 0.37) % 1), yaw = (q.kind == "car" and 0.9 or pi) - 2.31 * spin + rng:NextNumber(-0.6, 0.6), tilt = rng:NextNumber(-0.5, 0.5),
				way = V(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit, spin = spin,
				draw = carve(stones, CUT_Y - y, q.kind == "car" and carItems() or q.kind == "crate" and crateItems(i) or roadItems()),
				rise = strip(blue, 20, ZONE), rise2 = strip(pale, 20, i % 2 == 0 and MINT or GRID),
			}
		end
		local pebbles: { any } = {}
		for i = 1, 26 do
			local a = i * 2.4
			local far = 5 + 23 * ((i * 0.618) % 1)
			pebbles[i] = { p = solid(stones, "box", i % 3 == 0 and KERB or i % 3 == 1 and ROCK or ASPHALT), at = V(cos(a) * far, 0, sin(a) * far), h = rng:NextNumber(4, 19), s = rng:NextNumber(0.4, 1.1) }
			pebbles[i].p.Size = Vector3.one * pebbles[i].s
		end
		-- where a thing hangs. lift 0..1 (each has its own moment), level = 1: dead still, waiting
		local function hang(q: any, i: number, e: number, t: number, level: number): CFrame
			return CFrame.new(q.at.X, lerp(FLOOR + q.low, q.y, e) + sin(t * 2.4 + i) * 0.5 * (1 - level) * e, q.at.Z) * A(0, q.yaw + math.min(t, 3.3) * 0.7 * q.spin, 0) * A(q.tilt * (1 - level) * e, 0, 0.16 * sin(t * 1.9 + i) * (1 - level) * e)
		end
		local function float(k: number, t: number, level: number)
			for i, q in things do
				local e = out(seg(k, q.lag, q.lag + 0.62), 2.4)
				local cf = hang(q, i, e, t, level)
				q.draw(cf, cf, cf, cf, 1)
				local x = seg(k, q.lag, q.lag + 0.75)
				for j, ring in { q.rise, q.rise2 } do
					local v = seg(x, (j - 1) * 0.18, 0.8 + (j - 1) * 0.2)
					ring(v > 0 and v < 1 and circle(CFrame.new(q.at.X, FLOOR + 0.4 + 11 * out(v, 2), q.at.Z), lerp(5, 3, v)) or nil, (j == 1 and 0.36 or 0.16) * (1 - v))
				end
				if x > 0.02 and c.once("rise" .. i) then
					FX.Puffs(V(q.at.X, FLOOR + 0.4, q.at.Z), 4, 4.5, 1.2, DUST, 0.5, 1.6)
					if i % 3 == 1 then FX.Sound("rock", rng:NextNumber(0.8, 1.2), 0.7); FX.Shake(1) end
				end
			end
			for i, q in pebbles do
				local e = out(seg(k, 0.1 + (i % 7) * 0.05, 1), 2)
				q.p.CFrame = e > 0 and CFrame.new(q.at.X, FLOOR + q.h * e, q.at.Z) * A(t * 0.8 + i, i, t * 0.6) or AWAY
			end
		end
		local ZERO = V(0, FLOOR, 0)
		local OPEN = CFrame.new(-1.5, -0.1, -1.15) * A(rad(-70), 0, rad(10))
		local CLENCH = CFrame.new(-1.62, 0.95, -0.95) * A(rad(-12), rad(160), rad(8))
		local eye3, look3 = V(-25, FLOOR + 2.6, 33), V(3, FLOOR + 7, -4)
		run(c, 2.6, function(k, dt, t)
			local down = seg(k, 0, 0.1)
			local lift = smooth(seg(k, 0.12, 0.55))
			face(p, "Open", "Smirk")
			p.cf = body(pos, 0.35, S, 0.14 * lift, rad(-3 + 7 * lift))
			brace(p, g, 0.5 - 0.2 * lift, 0)
			p.rh, p.lh = hold(SHOULDER), (HIGH:Lerp(OPEN, down)):Lerp(CLENCH, lift)
			g.fingers, g.big, g.elbowL = k > 0.1 and FIST or SPREAD, 1.35, V(-0.3, -0.36, 0.05)
			breeze(c, dt, -0.03, 0.03 * sin(t * 12))
			lit(3)
			if k > 0.1 and c.once("fist") then FX.Sound("land", 1.1, 1); FX.Sound("sub", 0.8, 1.2); FX.Sound("void", 0.9, 1, 0.7); FX.Shake(1.6); spark(g.palm, 2.4) end
			zone(ZERO, R, 1, 0.5 * t, 0.5, 0, 1)
			seals(ZERO, R, 1, 0.5 * t, pulse(t))
			float(k * 1.05, t, 0)
			local z = smooth(k)
			cam(eye3 + V(6, 2.6, -1) * z, look3 + V(0, 3.4, 0) * z, lerp(62, 56, z), lerp(5, -2, z))
		end)

		-- 3. his eyes. Then a hand's breadth of steel, and its name
		local EYES, OUT = 2.86, 3.4
		local rest = hold(SHOULDER) * CFrame.new(0, 0, -0.42)
		local AT_HIP = CFrame.lookAt(V(-1.25, -0.62, -0.35), V(-1.9, -0.25, 1.2))
		local front, frontTo = pos + mid + V(3.4, -0.5, -10.6), pos + mid + V(0.7, 1.35, 0)
		g.sheath = rest -- the sheath stays where it was
		run(c, OUT, function(_, dt, t)
			local draw = out(seg(t, EYES, EYES + 0.36), 2.4)
			face(p, "Open", "Smirk")
			p.cf = body(pos, 0.1 - 0.35 * draw, S, 0, rad(2))
			brace(p, g, 0.5, rad(2))
			p.rh = hold({ at = SHOULDER.at - SHOULDER.dir.Unit * 1.5 * draw, dir = SHOULDER.dir })
			g.bare, g.sheath = 0.42 * draw, rest
			p.lh = CLENCH:Lerp(CFrame.new(-1.3, -0.35, -0.9) * A(rad(-30), rad(60), 0), smooth(seg(t, 2.6, EYES)))
			g.fingers, g.big, g.elbowR, g.elbowL = FIST, 1.2, V(0.24, -0.1, 0.15), V(-0.25, -0.05, 0.2)
			breeze(c, dt, 0.03, 0.03 * sin(t * 17))
			lit(3)
			zone(ZERO, R, 1, 0.5 * t, 0.5, 0, 1)
			seals(ZERO, R, 1, 0.5 * t, pulse(t))
			float(1.4, t, smooth(seg(t, 2.6, 3.3)))
			if c.once("eyes") then FX.Sound("tick", 0.6, 1.4); FX.Sound("charge", 0.9, 0.9) end
			if t > EYES and c.once("draw") then FX.Sound("steel", 0.75, 1.6); FX.Sound("draw", 0.9, 1.2) end
			if draw > 0.8 and c.once("glint") then spark(g.guard + V(0, 0.9, -0.5), 3); FX.Sound("tick", 2, 1.2); FX.Shake(0.8) end
			title(t > EYES + 0.1 and seg(t, EYES + 0.1, EYES + 0.3) or 0)
			if t < EYES then
				local k = seg(t, 2.6, EYES)
				cam(pos + mid + V(0.9 - 0.7 * k, 0.5, -9.4), pos + mid + V(0.1, 0.32, 0), lerp(27, 23, k), lerp(-7, -4, k))
			else
				cam(front + V(-0.5, 0, 1.6) * draw, frontTo, lerp(46, 41, draw), lerp(-4, -8, draw))
			end
		end)
		title(0)

		-- 4. three waves, the same three the server deals: diagonal, the other diagonal, and level through everything
		local WAVES = { hit, hit + 0.18, hit + 0.36 }
		local cuts = { arc(c, 30), arc(c, 30), arc(c, 30) }
		local PLACE = { -- a huge crescent in its own plane, bowed towards the boss and up over the roofs
			CFrame.new(0, FLOOR + 8, 4) * A(0, 0, rad(30)) * A(rad(56), 0, 0),
			CFrame.new(0, FLOOR + 8, 4) * A(0, 0, rad(-30)) * A(rad(56), 0, 0),
			CFrame.new(0, CUT_Y - 1, 6) * A(rad(20), 0, 0),
		}
		local sheet = inked(c, "ZoneCut", GRID, STEEL, 0.6)
		local planks: { any } = {}
		local ROWS = 22
		for i = 1, ROWS do planks[i] = solid(sheet, "box", i % 4 == 0 and GRID or i % 2 == 0 and STEEL or PALE, 0.55) end
		local function plane(k: number, thin: number) -- the level cut: k = how far across, thin = how much of it is left
			for i, q in planks do
				local o = lerp(-1, 1, (i - 0.5) / ROWS)
				local half = math.sqrt(1 - o * o) * 32
				local from = math.max(-half, lerp(32, -32, k))
				if half - from < 0.2 or thin < 0.03 or k <= 0 then q.CFrame = AWAY continue end
				q.Size = V(half - from, 0.12 + 0.1 * thin, 64 / ROWS * (i % 2 == 0 and thin or thin ^ 2.2) * 0.98)
				q.CFrame = CFrame.new((half + from) / 2, CUT_Y, o * 32)
			end
		end
		local eye4, look4 = V(-13, FLOOR + 11.5, 47), V(0, FLOOR + 10.5, -8)
		local function slashes(t: number)
			for i, q in cuts do
				local lead = i == 1 and 0.1 or 0.07
				q(PLACE[i], 40, 20, i == 2 and -1 or 1, inn(seg(t, WAVES[i] - lead, WAVES[i]), 1.4), 1 - inn(seg(t, WAVES[i] + 0.05, WAVES[i] + 0.34), 1.5), i == 3 and 1.35 or 1)
			end
			plane(seg(t, WAVES[3] - 0.07, WAVES[3]), 1 - out(seg(t, WAVES[3] + 0.04, WAVES[3] + 0.4), 2))
		end
		-- the sword goes with each of them: right to left, back again, and level
		local function swing(t: number)
			local k1, k2, k3 = smooth(seg(t, OUT + 0.02, WAVES[1])), smooth(seg(t, WAVES[1] + 0.03, WAVES[2])), smooth(seg(t, WAVES[2] + 0.03, WAVES[3]))
			local k = k1 - k2 + k3
			local tilt = rad(27) * (1 - smooth(seg(t, WAVES[1], WAVES[1] + 0.1)) * 2) * (1 - k3)
			p.cf = body(pos, lerp(-0.75, 0.6, k), S, 0.15 * sin(k2 * pi), rad(-10))
			brace(p, g, 0.9, rad(-10))
			p.rh, p.lh = A(0, 0, tilt) * sweep(0.02 + 0.98 * k), CFrame.new(-1.25, -0.5, -0.3) * A(rad(80), 0, 0)
			g.bare, g.sheath = 1, AT_HIP
			g.fingers, g.big, g.elbowR, g.elbowL = FIST, 1.2, V(0.24, -0.1, 0.15) * (1 - k), V(-0.25, -0.05, 0.2)
		end
		local function wide(t: number)
			local z = seg(t, OUT, WAVES[3] + 0.1)
			cam(eye4 + V(9, 3.5, -3) * z, look4, lerp(64, 60, z), t < WAVES[1] and -7 or t < WAVES[2] and lerp(-7, 7, out(seg(t, WAVES[1], WAVES[1] + 0.1))) or lerp(7, 0, out(seg(t, WAVES[2], WAVES[2] + 0.12))))
		end
		run(c, hit, function(_, dt, t)
			face(p, "Open", "Open")
			swing(t); lit(3)
			breeze(c, dt, 0.05, 0.08)
			zone(ZERO, R, 1, 0.5 * t, 0.5, 0, 1)
			seals(ZERO, R, 1, 0.5 * t, pulse(t))
			float(1.4, t, 1)
			slashes(t)
			if c.once("swing") then FX.Sound("swing", 0.6, 1.8); FX.Sound("cleave", 1.1, 1.2); FX.SpeedLines(0.55, GRID) end
			wide(t)
		end)

		-- 5. for a moment everything still hangs together. Then all of it comes apart at once
		local function blow(i: number)
			FX.Shake(i == 3 and 3 or 2.5); FX.Sound("cleave", 0.95 - i * 0.12, 1.8); FX.Sound("slash", 0.6 + i * 0.1, 1.5)
			if i == 3 then FX.Sound("sub", 0.55, 1.6); FX.Sound("blastBig", 0.8, 1.2); FX.Sound("steel", 0.6, 1.4) end
			for n, q in things do
				if n % 3 == i % 3 then FX.Burst(V(q.at.X, q.y, q.at.Z), "spark", 8, WHITE, ZONE, 28, 1.2, 0.32) end
			end
		end
		CameraRig.Hit(1); FX.ImpactFrame(WHITE); blow(1)
		local APART, BACK = 0.46, 0.84
		local crumbs = scatter(stones, { ROCK, KERB, TAXI, GRID }, 48, 0.8, 26, function(i: number): (Vector3, Vector3)
			local q = things[(i - 1) % #things + 1]
			return V(q.at.X, q.y, q.at.Z), V(rng:NextNumber(-14, 14), rng:NextNumber(3, 15), rng:NextNumber(-14, 14))
		end)
		local motes = scatter(inked(c, "ZoneMotes", INK, GRID, 0.2), { GRID, MINT, ZONE }, 30, 0.7, -3, function(i: number): (Vector3, Vector3)
			local q, a = things[(i - 1) % #things + 1], i * 2.4
			return V(q.at.X, q.y, q.at.Z), V(cos(a) * 9, rng:NextNumber(2, 8), sin(a) * 9)
		end)
		local rings = { reticle(pale, 26, GRID), reticle(pale, 26, GRID) }
		local still = {}
		for i, q in things do
			q.rise(); q.rise2()
			still[i] = hang(q, i, 1, hit, 1)
		end
		watch(c, function(_, t)
			local T = t - hit
			for i = 2, 3 do
				if t >= WAVES[i] and c.once("wave" .. i) then blow(i) end
			end
			slashes(t)
			local slip = 0.1 + 0.14 * seg(T, 0.16, 0.2) + 0.2 * seg(T, 0.34, 0.38) -- each cut lets it slip a little further
			local fall = math.max(0, T - APART)
			local burst = out(seg(fall, 0, 0.26), 2)
			local gone = 1 - smooth(seg(T, 0.78, 0.98))
			if fall > 0 and c.once("apart") then
				FX.Sound("ice", 0.8, 1.4); FX.Sound("rock", 0.8, 1.2); FX.Sound("blast", 0.9, 1); FX.Shake(2.4)
				for i, q in things do
					if i % 2 == 0 then hoop(V(q.at.X, q.y, q.at.Z), 1, 6.5, i % 4 == 0 and MINT or GRID, 0.3) end
				end
			end
			for i, q in things do
				local cfs: { CFrame } = {}
				for n = 1, 4 do -- upper left, upper right, lower left, lower right
					local sx, sy = n % 2 == 0 and 1 or -1, n <= 2 and 1 or -1
					local cf = still[i] * CFrame.new(sx * (slip + 2.8 * burst), sy * (slip * 0.7 + 1.3 * burst), 0)
					local at = cf.Position + q.way * 6 * fall * sy + V(0, (sy > 0 and 6 or 1) * fall - 46 * fall * fall, 0)
					local low = FLOOR + 1.1 * gone
					cfs[n] = CFrame.new(at.X, math.max(low, at.Y), at.Z) * cf.Rotation * A(fall * 3.4 * sy, fall * 1.6 * sx, fall * 4.2 * sx)
					if at.Y <= low and n == 3 and c.once("land" .. i) then
						FX.Puffs(V(q.at.X, FLOOR + 0.5, q.at.Z), 4, 5, 1.4, DUST, 0.42, 1.8)
						if i % 4 == 0 then FX.Sound("rock", rng:NextNumber(0.8, 1.2), 0.8) end
					end
				end
				q.draw(cfs[1], cfs[2], cfs[3], cfs[4], gone)
			end
			for i, q in pebbles do
				local s = 1 - seg(T, 0.7, 0.9)
				q.p.CFrame = s > 0.03 and CFrame.new(q.at.X, math.max(FLOOR + 0.3, FLOOR + q.h - 44 * fall * fall), q.at.Z) * A(t * 3 + i, i, t * 2) or AWAY
				if s < 1 then q.p.Size = Vector3.one * math.max(0.02, q.s * s) end
			end
			crumbs(fall > 0 and fall or nil)
			motes(fall > 0 and fall or nil)
			-- the great dome draws in until it stands round the boss, where the server leaves it
			local x = smooth(seg(T, 0.5, 1))
			zone(ZERO:Lerp(THEATRE, x), lerp(R, 18, x), lerp(1, TALL, x), 0.5 * t, lerp(0.5, 0.26, x) * (1 - 0.72 * sin(x * pi)), 0, lerp(1, 0.75, x))
			seals(ZERO:Lerp(THEATRE, x), lerp(R, 18, x), lerp(1, TALL, x), 0.5 * t, math.max(pulse(t), x >= 1 and 1 - seg(T, 1, 1.15) or 0))
			if x >= 1 and c.once("stand") then FX.Sound("tick", 0.8, 1.2); hoop(THEATRE + V(0, 0.5, 0), 14, 22, MINT, 0.3) end

			-- the blade goes home, the sword back on his shoulder, and he is back where the ball is
			local back = T >= BACK
			face(p, "Open", T < 0.4 and "Open" or "Smirk")
			if T < 0.42 then
				swing(t)
			else
				local put = smooth(seg(T, 0.44, 0.72))
				local thin = back and 1 - out(seg(T, BACK, BACK + 0.14), 2) or inn(seg(T, BACK - 0.1, BACK), 2)
				p.scale = back and small or S
				p.squash, p.limb = V(1 - 0.75 * thin, 1 + 0.8 * thin, 1 - 0.75 * thin), 1 - 0.6 * thin
				p.cf = thin < 0.97 and body(back and home or pos, 0.6 * (1 - put), p.scale, thin * 2, rad(-10 * (1 - put))) or AWAY
				brace(p, g, 0.9 * (1 - put), rad(-10 * (1 - put)))
				g.bare, g.sheath = put < 0.55 and 1 or 0, put < 0.55 and AT_HIP or nil
				p.rh = put < 0.55 and sweep(1) or hold(SHOULDER)
				p.lh = (CFrame.new(-1.25, -0.5, -0.3) * A(rad(80), 0, 0)):Lerp(POCKET, put)
				g.fingers, g.big, g.elbowR, g.elbowL = put > 0.5 and LOOSE or FIST, lerp(1.2, 1, put), V(0.1, -0.2, 0.1), V(-0.2, -0.1, 0.15)
				if put >= 0.55 and c.once("click") then FX.Sound("tick", 1.3, 1.4); FX.Sound("steel", 1.5, 0.8); spark(g.guard, 2.4) end
			end
			light(p.cf.Position + V(0, 4, 4), 2.6 * (1 - seg(T, 0.8, 1.1)))
			for i, q in rings do
				local v = seg(T, BACK - 0.16, BACK + 0.24)
				q(v > 0 and v < 1 and CFrame.new((i == 1 and pos or home) + V(0, 0.4, 0)) or nil, lerp(1, 5.6, out(v)), 0.26 * (1 - v), t * 6)
			end
			if back and c.once("home") then FX.Sound("pop", 1.3, 1); hoop(home + V(0, 0.4, 0), 1, 7, GRID, 0.28) end
			if T < 0.5 then wide(t) else settle(seg(T, 0.5, 1.12), eye4 + V(9, 3.5, -3), look4, 60, 0) end
			if T > 0.8 and c.once("clear") then clear(false) end
		end)
		motes(); crumbs()
		linger(c)
	end

	return scenes
end
