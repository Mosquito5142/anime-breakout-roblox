--!strict
-- Grimoire Knights. The Shouting Anti-Magic Boy: ArmorBreakingBlackBlade, ReturnStrikeBlackBlade and GiantBlackBladeCharge.
-- Anti-magic is pitch-black ink with a jagged crimson rim, painted in flat layers: SmoothPlastic only.
-- In the R half of him goes dark (one wing, one horn, a marked arm) and his greatsword grows eighteen studs long.
-- AnimeScenes hands over its kit and merges what this returns.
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
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs, math.floor
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local CRIMSON, BLAZE, BLOOD, INK, BONE = hex("8E1B1B"), hex("C4252B"), hex("5E1014"), hex("141016"), hex("F0EEF0")
local ROSE, PALE, ROBE = hex("F0655C"), hex("D8D4DC"), hex("3A3D45")
local SLEEVE, GRIP = hex("3A3D45"), hex("5A4636")
local STEEL, SPINE, EDGE, NICK = hex("232326"), hex("686A70"), hex("A9ABB2"), hex("38383E") -- the broad blade
local SLIM, FEATHER, QUILL = hex("28242E"), hex("7A1424"), hex("2A222E")
local COVERT = hex("4A0C18") -- the short feathers of the deep crimson wing
local DUST, REDDUST, ROAD = hex("C9C2C4"), hex("4A2A30"), hex("4A4650")
local AWAY = CFrame.new(0, -120, 0)
local rng = FX.Rng

-- blocks a scene has taken off the stage. One listener from before the driver's and one from after it (see clearing),
-- so whichever order they run in, hidden stays hidden
local HIDDEN: { BasePart } = {}
local function hideParked()
	for _, d in HIDDEN do d.LocalTransparencyModifier = 1 end
end
RunService.RenderStepped:Connect(hideParked)

return function(kit: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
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
	-- box, ball (stretches), tube (along X); wedge falls away towards -Z; spike is a kit mesh standing up along +Y, ring one lying flat
	local function solid(m: Instance, shape: string, color: Color3): any
		local q: any
		if shape == "spike" or shape == "ring" then
			q = Kit:WaitForChild(shape == "spike" and "IceSpike" or "FX_Ring"):Clone()
		else
			q = Instance.new("Part")
			if shape == "tube" then
				q.Shape = Enum.PartType.Cylinder
			elseif shape == "wedge" then
				q.Shape = Enum.PartType.Wedge
			elseif shape == "ball" then
				local s = Instance.new("SpecialMesh")
				s.MeshType, s.Parent = Enum.MeshType.Sphere, q
			end
		end
		q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
		q.Transparency, q.Color, q.CFrame = 0, color, AWAY
		cel(q).Parent = m
		return q
	end
	-- a flat ring that runs from r0 to r1; crisp = the thin even one instead of the ragged shock
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number, ink: Color3?, crisp: boolean?)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		local mesh = crisp and "FX_Ring" or "FX_Shock"
		if ink and r1 < 10 and r0 < r1 then cel(FX.Ring(cf, r0 * 1.06, r1 * 1.06, ink, t * 1.1, mesh)) end
		cel(FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t, mesh))
	end
	local function lensFrom(at: Vector3): Vector3 -- the way to the lens
		local lens = CameraRig.Override
		local d = lens and lens.Position - at or V(0, 1, 1)
		return d.Magnitude > 0.05 and d.Unit or V(0, 1, 0)
	end
	local function toLens(at: Vector3): CFrame -- lies flat against the picture, normal along Y
		return CFrame.lookAt(at, at + lensFrom(at)) * A(pi / 2, 0, 0)
	end
	-- a painted star that turns towards the lens
	local function spark(at: Vector3, size: number, color: Color3)
		for i, l in { { 1.25, INK }, { 1, color } } do
			local q = cel(FX.Mesh("FX_Star", toLens(at) * CFrame.new(0, i * -0.12, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end

	type Tones = { any }
	local VOLT: Tones, VOLT_HEART: Tones = { { BLAZE, 1.25 }, { INK, 0.8 } }, { { ROSE, 0.16 } }
	local COIL: Tones, GALE: Tones = { { INK, 1.2 }, { BLAZE, 0.62 } }, { { INK, 1 }, { BLOOD, 0.66 }, { BLAZE, 0.22 } }
	local ARC: Tones, WIND: Tones = { { BLAZE, 1 }, { INK, 0.72 }, { BONE, 0.14 } }, { { ROBE, 1 }, { PALE, 0.62 } }
	local function min01(x: number): number
		return clamp(x, 0, 1)
	end
	local function tapered(u: number): number
		return 1.05 - 0.75 * u
	end
	-- a tapered ribbon in flat layers. draws the piece tail..head (0..1) of the line at(u); lead < 1 moves the belly to the tail,
	-- profile = its own width along the line instead of a pointed leaf, above = how many layers lie under it already
	local function ribbon(m: Instance, n: number, set: { any }, profile: ((number) -> number)?, above: number?): (((number) -> Vector3)?, number?, number?, number?, number?) -> ()
		local rows: { { any } } = {}
		for i = 1, n do
			rows[i] = {}
			for j, l in set do rows[i][j] = solid(m, "box", l[1]) end
		end
		local shown = true
		return function(at: ((number) -> Vector3)?, tail: number?, head: number?, w: number?, lead: number?)
			if not at or not tail or not head or not w or head - tail < 0.004 or w < 0.03 then
				if shown then
					shown = false
					for _, r in rows do
						for _, q in r do q.CFrame = AWAY end
					end
				end
				return
			end
			shown = true
			local prev = at(tail)
			for i, r in rows do
				local nxt = at(lerp(tail, head, i / n))
				local len = (nxt - prev).Magnitude
				if len < 0.01 then
					for _, q in r do q.CFrame = AWAY end
				else
					local mid, dir = (prev + nxt) / 2, (nxt - prev) / len
					local see = lensFrom(mid)
					local flat = see - dir * see:Dot(dir)
					flat = flat.Magnitude > 0.01 and flat.Unit or V(0, 1, 0)
					local z = w * (profile and profile((i - 0.5) / n) or math.max(0.05, sin(pi * ((i - 0.5) / n) ^ (lead or 1)) ^ 0.8))
					for j, q in r do
						local wide = z * set[j][2]
						local lift = flat * (j + (above or 0)) * (0.05 + w * 0.02)
						q.Size = V(wide, 0.06, len + wide * (profile == tapered and 0.62 or 0.16))
						q.CFrame = CFrame.lookAt(mid + lift, nxt + lift, flat)
					end
				end
				prev = nxt
			end
		end
	end

	-- the hair is caught by the draught; x lifts it, z swings it sideways (radians)
	local function breeze(c: any, dt: number, x: number, z: number)
		c.rig.swayV += V(x, z * 0.6, z) * 520 * math.min(dt, 1 / 20)
	end
	-- feet that stay on the street while the body leans and drops (drop in body radii)
	local function plant(p: any, wide: number, stride: number, drop: number, lean: number)
		local up = A(-lean, 0, 0)
		p.rf, p.lf = up * CFrame.new(wide, drop - 1.45, stride), up * CFrame.new(-wide, drop - 1.45, -stride)
	end
	------------------------------------------------------------------ the street
	local function ground(x: number, z: number): number
		local top = FLOOR
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
				local half = b.ExtentsSize / 2
				if abs(b.Position.X - x) < half.X + 0.6 and abs(b.Position.Z - z) < half.Z + 0.6 then
					top = math.max(top, b.Position.Y + half.Y)
				end
			end
		end
		return top
	end
	-- right in front of the boss or up against the houses there is no room for a lens
	local function stand(c: any, wide: number, z0: number, z1: number): Vector3
		local x, z = clamp(c.pos.X, -wide, wide), clamp(c.pos.Z, z0, z1)
		if x ~= c.pos.X or z ~= c.pos.Z then c.pos = V(x, ground(x, z), z) end
		return c.pos
	end
	-- back to where the raid is watched from
	local function settle(k: number, from: Vector3, to: Vector3, fov: number, roll: number)
		local e = smooth(k)
		cam(from:Lerp(V(0, FLOOR + 61, 50), e), to:Lerp(V(0, FLOOR, 4), e), lerp(fov, 60, e), roll * (1 - e))
	end
	-- what is parked on the stage steps out of the picture for the close shots
	local function clearing(c: any, far: number): (boolean) -> ()
		local parked: { BasePart } = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and b.Position.Z > far and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
				table.insert(parked, b)
				for _, d in b:GetDescendants() do
					if d:IsA("BasePart") then table.insert(parked, d) end
				end
			end
		end
		-- the driver turns what is right before the lens to glass every frame: hide it again behind its back
		local conn = RunService.RenderStepped:Connect(hideParked)
		local function set(on: boolean)
			HIDDEN = on and parked or {}
			for _, d in parked do d.LocalTransparencyModifier = on and 1 or 0 end
			if not on then table.clear(parked); conn:Disconnect() end
		end
		keep(c, { Destroy = function() set(false) end })
		return set
	end
	-- a jagged bolt between two points; corners sit on the joints of an n-piece ribbon, and it strikes a new shape sixteen times a second
	local function jag(a: Vector3, b: Vector3, wild: number, seed: number, t: number, n: number): (number) -> Vector3
		local beat = floor(t * 16) * 7.3 + seed * 13.7
		return function(u: number): Vector3
			local i = floor(u * n + 0.5)
			local function roll(k: number): number return ((sin(i * 127.1 + beat * 31.7 + k * 74.7) * 43758.5453) % 1) * 2 - 1 end
			return a:Lerp(b, u) + V(roll(1), roll(2) * 0.6, roll(3)) * 1.5 * wild * sin(min01(u) * pi) ^ 0.5
		end
	end
	-- chunks of street on their way up and down again; born says where each one starts and how fast
	local function rubble(c: any, name: string, count: number, born: (number) -> (Vector3, Vector3)): (number?) -> ()
		local m = inked(c, name, INK)
		local list: { any } = {}
		for i = 1, count do
			local at, v = born(i)
			list[i] = { p = solid(m, "box", i % 4 == 0 and BLOOD or i % 2 == 0 and ROAD or hex("6B6470")), at = at, v = v, s = rng:NextNumber(0.5, 1.35), spin = rng:NextNumber(4, 11) }
		end
		return function(T: number?)
			for i, q in list do
				local air = T and q.v.Y * T - 34 * T * T or -1
				local small = T and 1 - seg(T, 0.55, 0.95) or 0
				if not T or T > 0.95 or small < 0.03 then q.p.CFrame = AWAY continue end
				q.p.Size = V(1, 0.7, 1.2) * q.s * small
				q.p.CFrame = CFrame.new(q.at + V(q.v.X * T, math.max(0, air), q.v.Z * T)) * A(T * q.spin, i, T * q.spin * 0.7)
			end
		end
	end

	-- a comic-book star of blades, flat against the picture: r = how far the long ones reach, k = 0..1 of its life
	local function shockStar(c: any, name: string, ink: Color3, tones: { Color3 }, points: number): (Vector3?, number?, number?) -> ()
		local layers: { any } = {}
		for j, color in tones do
			local m = inked(c, name, j == 1 and ink or nil, color, 0.2)
			local blades: { any } = {}
			for i = 1, points do blades[i] = solid(m, "spike", color) end
			layers[j] = { blades = blades, heart = solid(m, "ball", color), size = ({ 1, 0.7, 0.42 })[j] }
		end
		return function(at: Vector3?, r: number?, k: number?)
			local live = at and r and k and k < 1
			local grow, thin = live and out(seg(k :: number, 0, 0.35), 4) or 0, live and 1 - inn(seg(k :: number, 0.3, 1), 2) or 0
			for j, l in layers do
				if not live or thin < 0.03 then
					l.heart.CFrame = AWAY
					for _, q in l.blades do q.CFrame = AWAY end
					continue
				end
				local look = CFrame.lookAt(at :: Vector3, (at :: Vector3) + lensFrom(at :: Vector3)) * CFrame.new(0, 0, -0.5 * j) * A(0, 0, 0.35 * grow)
				local s = (r :: number) * l.size * grow
				l.heart.Size, l.heart.CFrame = V(0.86 * s * thin, 0.86 * s * thin, 0.3), look
				for i, q in l.blades do
					local len = s * (i % 2 == 0 and 0.62 or 1) * (0.7 + 0.3 * thin)
					q.Size, q.CFrame = V(s * 0.3 * thin, len, 0.3), look * A(0, 0, i / points * pi * 2) * CFrame.new(0, len * 0.5, 0)
				end
			end
		end
	end

	-- jagged ink-black lightning with a crimson rim: a set of bolts that share two outlines
	local function storm(c: any, name: string, count: number, n: number): (number, Vector3?, Vector3?, number?, number?, number?, number?) -> ()
		local rim, heart = inked(c, name, INK), inked(c, name .. "Heart", nil, ROSE, 0.1)
		local list: { any } = {}
		for i = 1, count do list[i] = { skin = ribbon(rim, n, VOLT, tapered), heart = ribbon(heart, n, VOLT_HEART, tapered, 2) } end
		return function(i: number, a: Vector3?, b: Vector3?, w: number?, wild: number?, t: number?, head: number?)
			local q = list[i]
			if not a or not b or not w or not wild or not t then q.skin(); q.heart(); return end
			local line = jag(a, b, wild, i, t, n)
			q.skin(line, 0, head or 1, w); q.heart(line, 0, head or 1, w)
		end
	end
	local function shock(at: Vector3, r: number, t: number) -- three flat rings, black between the reds
		hoop(at + V(0, 0.3, 0), r * 0.12, r, BLOOD, t); hoop(at + V(0, 0.45, 0), r * 0.08, r * 0.8, INK, t * 0.92); hoop(at + V(0, 0.6, 0), r * 0.05, r * 0.6, CRIMSON, t * 0.85)
	end

	-- what it leaves in the asphalt: a jagged black trench, crimson at the bottom
	local function trench(c: any, a: Vector3, b: Vector3): (number?, number?) -> ()
		local m = inked(c, "GrimoireTrench")
		local N = 26
		local dir = (b - a).Unit
		local across = V(-dir.Z, 0, dir.X)
		local pts: { Vector3 } = {}
		for i = 0, N do pts[i + 1] = a:Lerp(b, i / N) + across * ((i % 2 == 0 and 1 or -1) * rng:NextNumber(0.25, 1.1)) end
		local rows: { any } = {}
		for i = 1, N do rows[i] = { solid(m, "box", INK), solid(m, "box", CRIMSON) } end
		return function(head: number?, w: number?)
			for i, r in rows do
				local live = head and w and w > 0.03 and i / N <= head + 0.001
				for j, q in r do
					if not live then q.CFrame = AWAY continue end
					local wide = (w :: number) * (j == 1 and 1 or 0.36) * (0.55 + 0.45 * sin(pi * i / (N + 1)))
					local p0, p1 = pts[i], pts[i + 1]
					q.Size = V(wide, 0.06, (p1 - p0).Magnitude + wide * 0.35)
					q.CFrame = CFrame.lookAt((p0 + p1) / 2, p1) + V(0, 0.1 + j * 0.05, 0)
				end
			end
		end
	end
	------------------------------------------------------------------ black waves
	-- a sculpted crescent of plates: blazing crimson body, a thick ink-black core, a white line of wind along the front and
	-- tongues of black flame off its back. cf = the front of it, looking the way it flies; n = how many plates
	local function crescent(c: any, name: string, n: number): (CFrame?, number?, number?, number?) -> ()
		local rim, core = inked(c, name, INK, BLAZE, 0.72), inked(c, name .. "Core", nil, INK, 0.05)
		local list: { any } = {}
		for i = 1, n do
			list[i] = { skin = solid(rim, "box", CRIMSON), core = solid(core, "box", INK), line = solid(rim, "box", WHITE) }
			if i % 2 == 0 then list[i].tongue = solid(rim, "spike", i % 4 == 0 and INK or CRIMSON) end
		end
		local shown = true
		return function(cf: CFrame?, r: number?, w: number?, open: number?)
			if not cf or not r or not w or w < 0.05 then
				if shown then
					shown = false
					for _, q in list do for _, d in q do d.CFrame = AWAY end end
				end
				return
			end
			shown = true
			local span0 = open or 1.25
			local beat = os.clock() * 21
			for i, q in list do
				local u = (i - 0.5) / n
				local belly = sin(u * pi)
				local wide, long = w * belly ^ 0.75 + 0.04, r * 2 * span0 / n * 1.12
				local thick = 0.22 + w * 0.06
				local at = cf * CFrame.new(0, 0, r) * A(0, -lerp(-span0, span0, u), 0) * CFrame.new(0, 0, -r)
				q.skin.Size, q.skin.CFrame = V(long, thick, wide), at * CFrame.new(0, 0, wide / 2)
				local fat = min01((belly - 0.22) / 0.78)
				if fat > 0 then
					local deep = wide * 0.66 * fat ^ 0.5
					q.core.Size, q.core.CFrame = V(long, thick * 1.35, deep), at * CFrame.new(0, 0, wide * 0.24 + deep / 2)
					q.line.Size, q.line.CFrame = V(long, thick * 1.5, wide * 0.055), at * CFrame.new(0, 0, wide * 0.15)
				else
					q.core.CFrame, q.line.CFrame = AWAY, AWAY
				end
				if q.tongue then
					local len = wide * (0.75 + 0.5 * math.noise(i * 3.7, beat * 0.35)) + 0.05
					q.tongue.Size = V(long * 1.7, len, thick * 0.8)
					q.tongue.CFrame = at * CFrame.new(0, 0, wide * 0.9 + len / 2) * A(pi / 2, 0, 0)
				end
			end
		end
	end
	-- slabs of road thrown up along both sides of a line; h = 0..1 how far they stand up
	-- jagged splits that run out from a blow: ink with crimson at the bottom, a few of them reaching further up the street
	local function cracks(c: any, at: Vector3, r: number, count: number): (number?, number?) -> ()
		local m = inked(c, "GrimoireCracks")
		local list: { any } = {}
		for i = 1, count do
			local a = i / count * pi * 2 + rng:NextNumber(-0.16, 0.16)
			local long = r * rng:NextNumber(0.65, 1.1) * (1 + 0.55 * math.max(0, -sin(a)))
			local d = V(cos(a), 0, sin(a))
			local across = V(-d.Z, 0, d.X)
			local prev = at
			for j = 1, 4 do
				local nxt = at + d * long * j / 4 + across * (j % 2 == 0 and 1 or -1) * rng:NextNumber(0.3, 0.75) * (j < 4 and 1 or 0)
				table.insert(list, { a = prev, b = nxt, u = j / 4, w = 1.15 - 0.24 * j, black = solid(m, "box", INK), red = solid(m, "box", BLAZE) })
				prev = nxt
			end
		end
		return function(head: number?, w: number?)
			for i, q in list do
				local on = head and w and w > 0.03 and seg(head, q.u - 0.25, q.u) or 0
				if on <= 0 then q.black.CFrame, q.red.CFrame = AWAY, AWAY continue end
				local tip = q.a:Lerp(q.b, on)
				local len = (tip - q.a).Magnitude
				if len < 0.02 then q.black.CFrame, q.red.CFrame = AWAY, AWAY continue end
				local cf = CFrame.lookAt((q.a + tip) / 2, tip) + V(0, 0.1 + i % 3 * 0.01, 0)
				local wide = q.w * (w :: number)
				q.black.Size, q.black.CFrame = V(wide, 0.06, len + wide * 0.3), cf
				q.red.Size, q.red.CFrame = V(wide * 0.36, 0.06, len + wide * 0.1), cf + V(0, 0.05, 0)
			end
		end
	end
	-- a wall of ink that tears up the street: rows of jagged tongues behind a head, tallest just after it
	local function surge(c: any, a: Vector3, b: Vector3, wide: number): (number?, number?) -> ()
		local m = inked(c, "GrimoireSurge", BLAZE)
		local dir = (b - a).Unit
		local across = V(-dir.Z, 0, dir.X)
		local len = (b - a).Magnitude
		local list: { any } = {}
		for row = 0, 8 do
			for i = -2, 2 do
				list[#list + 1] = { p = solid(m, "spike", (row + i) % 4 == 0 and CRIMSON or (row + i) % 4 == 2 and QUILL or INK), lag = row * 1.5 + abs(i) * 1.3, x = i / 2 * wide * 0.5 + rng:NextNumber(-0.4, 0.4), s = rng:NextNumber(0.75, 1.2), i = i, seed = rng:NextNumber(0, 9) }
			end
		end
		return function(head: number?, h: number?)
			local now = os.clock()
			for _, q in list do
				local at = head and head * len - q.lag or -1
				local u = q.lag / 16
				local tall = h and h * q.s * (1 - 0.35 * abs(q.i) / 2) * sin(pi * min01(0.24 + u * 0.8)) * (0.85 + 0.35 * math.noise(q.seed, now * 9)) or 0
				if at < 0 or at > len or tall < 0.25 then q.p.CFrame = AWAY continue end
				local foot = a + dir * at + across * q.x
				q.p.Size = V(1.5 + tall * 0.16, tall, 1.1)
				q.p.CFrame = CFrame.lookAt(foot, foot + dir) * A(-0.55, 0, -0.22 * q.i) * CFrame.new(0, tall * 0.42, 0)
			end
		end
	end
	-- ink that hangs in the air: dark smoke out of a box
	local function haze(c: any, c1: Color3, c2: Color3): (CFrame, Vector3, number, number, number) -> ()
		local q = keep(c, solid(FX.Folder, "box", INK))
		q.Name, q.Transparency = "GrimoireHaze", 1
		local e = Instance.new("ParticleEmitter")
		e.Texture, e.Color = "rbxasset://textures/particles/smoke_main.dds", ColorSequence.new(c1, c2)
		e.LightEmission, e.LightInfluence, e.Rate, e.Drag = 0, 0, 0, 1.5
		e.Lifetime, e.SpreadAngle = NumberRange.new(0.3, 0.6), Vector2.new(24, 24)
		e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-160, 160)
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.6, 0.55), NumberSequenceKeypoint.new(1, 1) })
		e.Parent = q
		return function(cf: CFrame, box: Vector3, rate: number, size: number, speed: number)
			q.Size, q.CFrame, e.Rate = box, cf, rate
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(0.4, size), NumberSequenceKeypoint.new(1, size * 0.3) })
			e.Speed = NumberRange.new(speed * 0.5, speed)
		end
	end

	------------------------------------------------------------------ the black blades
	-- blade space: the grip at the origin, point along -Z, edges at +Y and -Y
	type Piece = { shape: string, color: Color3, size: Vector3, at: CFrame, grows: boolean? }
	local UNDER = A(0, 0, pi)
	local ALONG = A(0, pi / 2, 0) -- lays a tube along the blade
	-- returns draw(cf, scale, how far it has grown out of its guard); draw() puts it away
	local function weapon(c: any, parent: Instance, root: number, pieces: { Piece }): (CFrame?, number?, number?) -> ()
		local list: { any } = {}
		for i, q in pieces do list[i] = { p = keep(c, solid(parent, q.shape, q.color)), q = q } end
		local shown = true
		return function(cf: CFrame?, z: number?, grown: number?)
			if not cf or not z or z < 0.02 then
				if shown then
					shown = false
					for _, l in list do l.p.CFrame = AWAY end
				end
				return
			end
			shown = true
			local g = grown or 1
			for _, l in list do
				local q: Piece = l.q
				local at = q.at.Position
				if q.grows and g < 1 then
					if g < 0.02 then l.p.CFrame = AWAY continue end
					l.p.Size = (q.shape == "spike" and q.size * g or V(q.size.X, q.size.Y * (0.3 + 0.7 * g), q.size.Z * g)) * z
					at = V(at.X, at.Y * (0.3 + 0.7 * g), root + (at.Z - root) * g)
				else
					l.p.Size = q.size * z
				end
				l.p.CFrame = cf * CFrame.new(at * z) * q.at.Rotation
			end
		end
	end
	-- the armour breaker: a thick weathered slab, grey ridge down the middle, edges chipped by everything it went through. body radii
	local function broadPieces(): { Piece }
		local L: { Piece } = {}
		local function add(shape: string, color: Color3, size: Vector3, at: CFrame) table.insert(L, { shape = shape, color = color, size = size, at = at }) end
		add("box", STEEL, V(0.17, 0.68, 2.5), CFrame.new(0, 0, -1.65))
		add("box", SPINE, V(0.25, 0.12, 2.62), CFrame.new(0, 0, -1.7))
		for s = 0, 1 do
			local turn = s == 0 and CFrame.identity or UNDER
			add("wedge", STEEL, V(0.17, 0.34, 0.62), turn * CFrame.new(0, 0.17, 0) + V(0, 0, -3.21))
			add("wedge", EDGE, V(0.1, 0.42, 0.78), turn * CFrame.new(0, 0.21, 0) + V(0, 0, -3.28))
			local z = -0.42
			for i, l in (s == 0 and { 0.62, 0.3, 0.55, 0.42, 0.61 } or { 0.36, 0.7, 0.28, 0.62, 0.54 }) do
				local chipped = i == (s == 0 and 2 or 3)
				add("box", chipped and STEEL or i % 2 == 0 and SPINE or EDGE, V(0.1, chipped and 0.05 or 0.13, l - 0.03), CFrame.new(0, (s == 0 and 1 or -1) * (chipped and 0.35 or 0.38), z - l / 2))
				z -= l
			end
		end
		for i, x in { -0.95, -1.7, -2.35 } do -- old scratches across the flat
			add("box", NICK, V(0.18, 0.035, 0.42), CFrame.new(0, (i % 2 == 0 and 0.2 or -0.21), x) * A(i % 2 == 0 and 0.5 or -0.6, 0, 0))
		end
		add("box", SPINE, V(0.32, 1.04, 0.17), CFrame.new(0, 0, -0.36))
		for s = -1, 1, 2 do -- notches in the guard, and its hooked ends
			add("box", INK, V(0.34, 0.12, 0.19), CFrame.new(0, 0.27 * s, -0.36))
			add("box", SPINE, V(0.36, 0.17, 0.32), CFrame.new(0, 0.53 * s, -0.42))
		end
		add("tube", STEEL, V(1.15, 0.15, 0.15), CFrame.new(0, 0, 0.27) * ALONG)
		for i = 0, 5 do add("tube", GRIP, V(0.1, 0.19, 0.19), CFrame.new(0, 0, -0.18 + i * 0.17) * ALONG) end
		add("ball", SPINE, V(0.28, 0.28, 0.22), CFrame.new(0, 0, 0.9))
		return L
	end
	-- the parrying blade: narrow, dark, a crimson fuller all the way up. body radii
	local function slimPieces(): { Piece }
		local L: { Piece } = {}
		local function add(shape: string, color: Color3, size: Vector3, at: CFrame, grows: boolean?) table.insert(L, { shape = shape, color = color, size = size, at = at, grows = grows }) end
		add("box", SLIM, V(0.1, 0.27, 2.6), CFrame.new(0, 0, -1.65), true)
		add("box", CRIMSON, V(0.13, 0.085, 2.35), CFrame.new(0, 0.01, -1.55), true)
		for s = 0, 1 do
			local turn = s == 0 and CFrame.identity or UNDER
			add("wedge", SLIM, V(0.1, 0.135, 0.55), turn * CFrame.new(0, 0.0675, 0) + V(0, 0, -3.225), true)
			add("box", s == 0 and SPINE or PALE, V(0.06, 0.045, 2.62), CFrame.new(0, s == 0 and 0.145 or -0.145, -1.66), true)
		end
		add("box", SPINE, V(0.2, 0.62, 0.11), CFrame.new(0, 0, -0.34))
		add("box", CRIMSON, V(0.23, 0.16, 0.13), CFrame.new(0, 0, -0.34))
		for s = -1, 1, 2 do add("spike", SPINE, V(0.18, 0.34, 0.12), CFrame.new(0, 0.32 * s, -0.42) * A(s > 0 and -0.9 or pi + 0.9, 0, 0)) end
		add("tube", ROBE, V(0.9, 0.12, 0.12), CFrame.new(0, 0, 0.16) * ALONG)
		for i = 0, 3 do add("tube", CRIMSON, V(0.05, 0.15, 0.15), CFrame.new(0, 0, -0.14 + i * 0.2) * ALONG) end
		add("ball", SPINE, V(0.18, 0.18, 0.14), CFrame.new(0, 0, 0.66))
		return L
	end
	-- the giant: eighteen studs from pommel to point, in studs
	local FACET = hex("544A5C")
	local function giantPieces(): { Piece }
		local L: { Piece } = {}
		local function add(shape: string, color: Color3, size: Vector3, at: CFrame, grows: boolean?) table.insert(L, { shape = shape, color = color, size = size, at = at, grows = grows }) end
		add("box", INK, V(0.8, 2.7, 6), CFrame.new(0, 0, -4.2), true)
		add("box", INK, V(0.8, 3.3, 5.6), CFrame.new(0, 0, -9.8), true)
		add("box", FACET, V(1.02, 1.25, 11.6), CFrame.new(0, 0, -6.9), true)
		for s = 0, 1 do
			local up = s == 0 and 1 or -1
			local turn = s == 0 and CFrame.identity or UNDER
			add("wedge", INK, V(0.8, 1.65, 2.8), turn * CFrame.new(0, 0.825, 0) + V(0, 0, -14), true)
			add("wedge", CRIMSON, V(0.5, 1.85, 3), turn * CFrame.new(0, 0.925, 0) + V(0, 0, -14.1), true)
			add("wedge", FACET, V(1.02, 0.625, 1.9), turn * CFrame.new(0, 0.3125, 0) + V(0, 0, -13.65), true)
			add("box", CRIMSON, V(0.5, 0.26, 5.9), CFrame.new(0, 1.44 * up, -4.2), true)
			add("box", CRIMSON, V(0.5, 0.26, 5.6), CFrame.new(0, 1.74 * up, -9.8), true)
			for i = 0, 8 do -- ribs of anti-magic, raked back towards the hilt
				local z = -1.9 - i * 1.3
				local len = 1.3 + 0.8 * ((i * 0.618 + s * 0.4) % 1)
				add("spike", i % 3 == 1 and CRIMSON or i % 3 == 2 and INK or BLAZE, V(1.1, len, 0.42), CFrame.new(0, (z > -7 and 1.35 or 1.65) * up + len * 0.36 * up, z + 0.3) * (s == 0 and A(0.62, 0, 0) or A(pi - 0.62, 0, 0)) * A(0, pi / 2, 0), true)
			end
			add("spike", STEEL, V(1.1, 2.6, 1.1), CFrame.new(0, 2.9 * up, -1.35) * (s == 0 and A(-0.75, 0, 0) or A(pi + 0.75, 0, 0)))
			add("spike", CRIMSON, V(0.8, 1.5, 0.8), CFrame.new(0, 2.1 * up, -0.1) * (s == 0 and A(0.7, 0, 0) or A(pi - 0.7, 0, 0)))
		end
		local prev = V(0, 0.2, -1.4)
		for i = 1, 9 do -- the split that runs up the middle of it
			local nxt = V(0, (i % 2 == 0 and 0.42 or -0.42) * (i < 9 and 1 or 0), -1.4 - i * 1.33)
			add("box", i % 3 == 0 and ROSE or BLAZE, V(1.14, 0.2, (nxt - prev).Magnitude * 1.06), CFrame.lookAt((prev + nxt) / 2, nxt), true)
			prev = nxt
		end
		add("box", STEEL, V(1.5, 4.6, 0.85), CFrame.new(0, 0, -0.95))
		add("box", SPINE, V(1.7, 1.5, 1), CFrame.new(0, 0, -0.95))
		add("ball", BLAZE, V(2, 0.9, 0.9), CFrame.new(0, 0, -0.95))
		add("tube", INK, V(3, 0.62, 0.62), CFrame.new(0, 0, 0.8) * ALONG)
		for i = 0, 4 do add("tube", i % 2 == 0 and CRIMSON or GRIP, V(0.28, 0.76, 0.76), CFrame.new(0, 0, -0.25 + i * 0.5) * ALONG) end
		add("ball", SPINE, V(1, 1, 0.8), CFrame.new(0, 0, 2.2))
		return L
	end

	------------------------------------------------------------------ how he holds them
	type Hold = { at: Vector3, dir: Vector3 }
	local FLAT = V(1, -0.3, 0.2) -- the broad side towards whoever stands in front of him
	local REST: Hold = { at = V(1.28, -0.4, -0.3), dir = V(0.3, -0.5, -1) }
	local SHOULDER: Hold = { at = V(1.22, -0.34, -0.85), dir = V(0.42, 1, 0.5) }
	local RAISE: Hold = { at = V(0.14, 1.52, -0.75), dir = V(0.1, 1, 0.12) }
	local OVER: Hold = { at = V(0.14, 1.5, -0.35), dir = V(0.12, 0.8, 0.9) } -- all the way back behind his head
	local DOWN: Hold = { at = V(0.12, -0.62, -1.4), dir = V(-0.04, -0.2, -1) }
	local PLANT: Hold = { at = V(0.12, -0.6, -1.35), dir = V(0, -0.015, -1) }
	local GUARD: Hold = { at = V(1.0, -0.98, -1.12), dir = V(-0.87, 0.5, -0.12) }
	local LEFT: Hold = { at = V(-0.95, -0.15, -1.05), dir = V(-1, 0.12, 0.25) }
	local OUT_R: Hold = { at = V(1.45, 0.1, -0.75), dir = V(1, 0.22, -0.3) }
	local ROAR: Hold = { at = V(1.42, -0.3, -0.62), dir = V(0.75, 0.75, -0.3) }
	local SHOW: Hold = { at = V(-0.25, -0.75, -1.3), dir = V(-0.75, 0.75, -0.05) } -- across him, clear of the wing
	local function hold(h: Hold, edge: Vector3?): CFrame -- the edge of the blade looks along `edge`
		return CFrame.lookAt(h.at, h.at + h.dir, -(edge or V(0, -1, 0.01)))
	end
	local function sweep(a: Hold, b: Hold, k: number): Hold -- through the front, arms at full stretch half way
		local bow = sin(k * pi)
		return { at = a.at:Lerp(b.at, k) + V(0, 0, -0.75 * bow), dir = a.dir.Unit:Lerp(b.dir.Unit, k) + V(0, 0, -1.3 * bow) }
	end
	local function slashHold(a: Hold, b: Hold, k: number): CFrame
		return hold(sweep(a, b, k), b.dir.Unit - a.dir.Unit)
	end
	local function tipLine(F: CFrame, z: number, a: Hold, b: Hold, far: number): (number) -> Vector3
		return function(u: number): Vector3
			local h = sweep(a, b, u)
			return F * ((h.at + h.dir.Unit * far) * z)
		end
	end
	local function second(rh: CFrame, k: number, free: CFrame): CFrame -- the left hand takes the end of the grip
		return free:Lerp(rh * CFrame.new(-0.05, 0, 0.55), k)
	end

	-- what the ball rig does not have on its own: bare bent arms, eyes that narrow, two swords, energy along the steel,
	-- and the half of him that goes dark
	local WINGBONE = { -- folded, open; body radii
		{ V(0.5, 0.25, 0.95), V(0.5, 0.3, 0.95) }, { V(0.95, 0.7, 1.25), V(1.6, 1.65, 1.2) },
		{ V(1.1, 0.1, 1.4), V(3.2, 2.45, 1.15) }, { V(0.95, -0.5, 1.35), V(4.4, 2.0, 1.05) },
	}
	local function gear(c: any): any
		local rig, p0 = c.rig, c.pose
		local self = {
			bendR = Vector3.zero, bendL = Vector3.zero, squint = 0.25, scowl = false, broad = 0, slim = 0, grown = 1, aura = 0, coil = 0,
			wing = 0, flap = 0, horn = 0, marks = 0, tip = V(0, -120, 0), root = V(0, -120, 0),
		}
		local function part(shape: string, color: Color3): any
			return keep(c, solid(rig.model, shape, color))
		end
		local arms: { any } = {}
		for i = 1, 2 do arms[i] = { up = part("tube", SLEEVE), fore = part("tube", SLEEVE), joint = part("ball", SLEEVE), now = Vector3.zero } end
		local broad, slim = weapon(c, rig.model, -0.42, broadPieces()), weapon(c, rig.model, -0.42, slimPieces())

		-- the dark half: outlined in crimson, or black would drown in the night
		local dark = inked(c, "GrimoireDark", BLAZE)
		local bones: { any }, feathers: { any } = {}, {}
		for i = 1, 3 do bones[i] = { rod = solid(dark, "tube", FEATHER), knob = solid(dark, "ball", FEATHER) } end
		for i = 1, 20 do
			local covert = i > 12
			feathers[i] = { p = solid(dark, "spike", covert and COVERT or FEATHER), rim = not covert and solid(dark, "spike", BLAZE) or nil,
				u = covert and (i - 12.5) / 8 or (i - 0.5) / 12, covert = covert, jig = rng:NextNumber(0.9, 1.12) }
		end
		local claw = solid(dark, "spike", CRIMSON)
		local horn: { any } = {}
		for i = 1, 7 do horn[i] = { rod = solid(dark, i < 7 and "tube" or "spike", QUILL), band = i < 6 and solid(dark, "tube", CRIMSON) or nil } end
		local zigs: { any } = {}
		for i = 1, 14 do zigs[i] = part("box", i % 3 == 0 and BLAZE or CRIMSON) end

		-- energy
		local rim = inked(c, "GrimoireEdge", INK, BLAZE, 0.8)
		local licks: { any } = {}
		for i = 1, 12 do licks[i] = solid(rim, "spike", i % 3 == 0 and BLAZE or i % 3 == 1 and INK or CRIMSON) end
		local coils = { ribbon(rim, 16, COIL, tapered), ribbon(rim, 16, COIL, tapered) }
		local smoke = haze(c, INK, CRIMSON)
		for _, a in c.crew do -- he paints his own arcs, the see-through ribbons that follow every hand stay off
			for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
		end
		local function tube(q: any, a: Vector3, b: Vector3, w: number)
			q.Size, q.CFrame = V(math.max(0.02, (b - a).Magnitude), w, w), CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.0001)) * A(0, pi / 2, 0)
		end
		local last = os.clock()
		rig:_show("ArmR", false); rig:_show("ArmL", false)
		rig.Render = function(r: any, shown: any) -- right after the rig is posed
			OrbHero.Render(r, shown)
			local p = r.drawn or p0
			local z, now = p.scale, os.clock()
			local dt = clamp(now - last, 1 / 480, 1 / 20)
			last = now
			local elbow, wrist, shoulder = Vector3.zero, Vector3.zero, Vector3.zero
			for i, arm in arms do
				local s = i == 1 and 1 or -1
				arm.now = arm.now:Lerp(i == 1 and self.bendR or self.bendL, 1 - math.exp(-dt * 22))
				local h: CFrame = r:HandWorld(i == 2)
				local a = p.cf * (V(0.9 * s, -0.12, -0.05) * p.squash * z)
				local mid = (a + h.Position) / 2 + p.cf:VectorToWorldSpace(arm.now) * z
				local w = p.armWidth * 2 * z
				tube(arm.up, a, mid, w * 1.2); tube(arm.fore, mid, h.Position, w * 1.12)
				arm.joint.Size, arm.joint.CFrame = Vector3.one * w * 1.22, CFrame.new(mid)
				if i == 1 then
					shoulder, elbow, wrist = a, mid, h.Position
					local tone = SLEEVE:Lerp(hex("4A252C"), self.marks)
					arm.up.Color, arm.fore.Color, arm.joint.Color = tone, tone, tone
				end
			end
			-- crackle markings wind round the right arm
			local prev: Vector3? = nil
			for i, q in zigs do
				local u = i / #zigs
				local a, b = shoulder, elbow
				if u > 0.5 then a, b = elbow, wrist end
				local k = u > 0.5 and (u - 0.5) * 2 or u * 2
				local frame = CFrame.lookAt(a, b + V(0, 0, 0.0001))
				local turn = i * 0.95 + (i % 2 == 0 and 0.55 or -0.55)
				local at = a:Lerp(b, k) + (frame.RightVector * cos(turn) + frame.UpVector * sin(turn)) * p.armWidth * 1.3 * z
				if prev and self.marks > 0.03 and u <= self.marks + 0.001 then
					q.Size, q.CFrame = V(0.1 * z, 0.1 * z, (at - prev).Magnitude * 1.1), CFrame.lookAt((prev + at) / 2, at + V(0, 0, 0.0001))
				else
					q.CFrame = AWAY
				end
				prev = at
			end
			local eyes = r.parts.EyesOpen
			if eyes and self.squint ~= 0 then eyes.part.Size *= V(1, 1 - 0.45 * self.squint, 1) end
			local mouth = r.parts.MouthSmirk -- turned over, the smirk is a scowl
			if mouth and self.scowl and p.mouth == "MouthSmirk" then mouth.part.CFrame *= A(0, 0, pi) end
			local blade = r:HandWorld() * p.bladeR
			r:_show("Stow", self.broad < 0.03)
			broad(self.broad > 0.03 and blade or nil, z * self.broad, 1)
			slim(self.slim > 0.03 and blade or nil, z * math.min(1, self.slim * 2), self.slim)

			-- ink and crimson boiling along the steel
			local heavy = self.broad > 0.5
			local long, tall = heavy and 3.4 or 3.2, heavy and 0.84 or 0.3
			self.root, self.tip = blade * V(0, 0, -0.3 * z), blade * V(0, 0, -long * z)
			local g = self.aura * (1 + 0.1 * sin(now * 27))
			local live = g > 0.05 and (heavy or self.slim > 0.5)
			for i, q in licks do -- tongues off both edges, streaming back from the point
				if not live then q.CFrame = AWAY continue end
				local s = i % 2 == 0 and 1 or -1
				local up = (0.4 + 0.55 * abs(math.noise(i * 5.1, now * 9))) * g
				q.Size = V(heavy and 0.34 or 0.24, up * 0.85, 0.06) * z
				q.CFrame = blade * CFrame.new(0, s * (tall / 2 + up * 0.26) * z, -(0.5 + (long - 0.55) * i / 12) * z) * (s > 0 and A(0.7, 0, 0) or A(pi - 0.7, 0, 0)) * A(0, pi / 2, 0)
			end
			for i, draw in coils do
				if self.coil < 0.05 or not live then draw() continue end
				local beat = floor(now * 18) + i * 9
				draw(function(u: number): Vector3
					local turn = u * 10 + now * 13 + i * pi
					local far = ((heavy and 0.56 or 0.27) + 0.1 * math.noise(u * 13.3, beat * 1.7)) * self.coil
					return blade * (V(cos(turn) * far, sin(turn) * far, -0.2 - (long - 0.1) * u) * z)
				end, 0, 1, 0.11 * z * self.coil)
			end
			smoke(blade * CFrame.new(0, 0, -long * 0.55 * z) * A(-pi / 2, 0, 0), V(0.2, long * 0.9, tall) * z, live and 34 * g or 0, 0.5 * z, 3)

			-- one wing out of the right side of his back
			local open = self.wing
			if open > 0.02 then
				local lift = self.flap * sin(now * 6.4)
				local pts: { Vector3 } = {}
				for i, w in WINGBONE do
					local v = w[1]:Lerp(w[2], open)
					local arm = math.max(0, v.X - 0.5)
					pts[i] = p.cf * ((v + V(0, lift * arm * 0.2, lift * arm * -0.07)) * z * V(1, 1, 1))
				end
				local grow = min01(open * 2.5)
				for i, b in bones do
					local w = (0.4 - 0.09 * i) * z * grow
					tube(b.rod, pts[i], pts[i + 1], w)
					b.knob.Size, b.knob.CFrame = Vector3.one * w * 1.35, CFrame.new(pts[i + 1])
				end
				local back = p.cf.LookVector * -1
				for i, f in feathers do
					local x = f.u * 3
					local n = math.min(2, floor(x))
					local at = pts[n + 1]:Lerp(pts[n + 2], x - n)
					local spread = lerp(0.05, 1, open)
					local d = V(lerp(-0.2, 1.05, f.u ^ 1.3) * spread + 0.06, lerp(-1, -0.42, f.u ^ 1.5 * spread), 0.12 - 0.05 * lift)
					local dir = p.cf:VectorToWorldSpace(d.Unit)
					local len = (f.covert and 0.85 or lerp(1.6, 2.9, sin(min01(f.u * 0.8 + 0.12) * pi / 1.25))) * f.jig * grow * z
					local side = dir:Cross(back).Unit
					local shift = back * (f.covert and -0.09 or i % 2 * 0.05) * z
					local wide = (f.covert and 0.62 or 0.85) * z * grow
					local cf = CFrame.fromMatrix(at + dir * len * 0.44 + shift, side, dir)
					f.p.Size, f.p.CFrame = V(wide, len, 0.07 * z), cf
					if f.rim then f.rim.Size, f.rim.CFrame = V(wide * 1.22, len * 1.07, 0.035 * z), cf * CFrame.new(0, len * -0.02, 0) end
				end
				claw.Size = V(0.2, 0.55, 0.2) * z * grow
				claw.CFrame = CFrame.new(pts[3]) * p.cf.Rotation * A(0, 0, 0.25) * CFrame.new(0, 0.3 * z * grow, 0)
			else
				claw.CFrame = AWAY
				for _, b in bones do b.rod.CFrame, b.knob.CFrame = AWAY, AWAY end
				for _, f in feathers do
					f.p.CFrame = AWAY
					if f.rim then f.rim.CFrame = AWAY end
				end
			end
			-- one horn over the right brow, out and then up
			local function curl(u: number): Vector3
				u *= self.horn
				return p.cf * ((V(0.4, 0.66, -0.82) + V(0.4 * sin(u * 1.9), 1.4 * u ^ 1.25, -0.45 * sin(u * 2.4))) * z)
			end
			for i, h in horn do
				if self.horn < 0.05 then
					h.rod.CFrame = AWAY
					if h.band then h.band.CFrame = AWAY end
					continue
				end
				local a, b = curl((i - 1) / 7), curl(i / 7)
				local w = (0.42 - 0.048 * i) * z * math.min(1, self.horn * 1.6)
				if i < 7 then
					tube(h.rod, a, b + (b - a) * 0.12, w)
					if h.band then tube(h.band, b - (b - a) * 0.12, b + (b - a) * 0.1, w * 1.1) end
				else
					local d = (b - a).Unit
					h.rod.Size, h.rod.CFrame = V(w, 0.36 * z * self.horn, w), CFrame.lookAt(a, a + d) * A(-pi / 2, 0, 0) * CFrame.new(0, 0.14 * z * self.horn, 0)
				end
			end
		end
		keep(c, { Destroy = function()
			rig.Render = nil
			rig.model.Parent = FX.Folder
			rig:_show("ArmR", true); rig:_show("ArmL", true); rig:_show("Stow", true)
		end })
		return self
	end
	-- red light on his back, so black cloth keeps an edge against the night
	local function backlight(c: any): (Vector3, number) -> ()
		local q = keep(c, solid(FX.Folder, "box", INK))
		q.Name, q.Transparency, q.Size, q.CFrame = "GrimoireRim", 1, V(0.2, 0.2, 0.2), CFrame.new(c.pos + V(0, 5, 4))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = hex("FF9A90"), 18, 0, false, q
		return function(at: Vector3, power: number) q.CFrame, l.Brightness = CFrame.new(at), math.min(power, 2.2) * 0.4 end
	end
	local STAR = { INK, BLAZE, BONE }

	------------------------------------------------------------------ Q: off the shoulder, over his head, through whatever is in front
	function scenes.ArmorBreakingBlackBlade(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, 0, 30)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local light = backlight(c)
		local clear = clearing(c, pos.Z - 24)
		clear(true)
		p.bladeR = CFrame.new()
		g.broad = 1
		local ink = inked(c, "GrimoireArc", INK, BLAZE, 0.75)
		local arc = ribbon(ink, 24, ARC)
		FX.Mood(BLOOD, -0.03, 0.35, 0)

		-- 1. off the shoulder and all the way up
		local side = pos.X > 0 and -1 or 1
		local eye1, look1 = pos + mid + V(4.6, -1.2, -12), pos + mid + V(0.5, 0.7, 0)
		run(c, 0.5, function(k, dt, t)
			local up = smooth(seg(k, 0.3, 0.86))
			local dip = sin(seg(k, 0.05, 0.42) * pi)
			face(p, "Open", up > 0.25 and "Open" or "Smirk")
			local lean = rad(-6 * dip + 7 * up)
			p.cf = body(pos, lerp(0.05, -0.25, up), S, -0.2 * S * dip, lean)
			plant(p, 0.46 + 0.16 * up, 0.12 + 0.2 * up, 0.2 * dip, lean)
			p.rh = hold(SHOULDER, FLAT):Lerp(hold(RAISE, V(0.7, 0, -0.7)), up) + V(0.35, 0, -0.45) * sin(up * pi)
			p.lh = second(p.rh, smooth(seg(k, 0.4, 0.72)), reach(-1.2, -0.35, -0.65))
			g.bendR, g.bendL = V(0.22, -0.22, 0.1) * (1 - up) + V(0.34, -0.02, -0.1) * up, V(-0.2, -0.15, 0) * (1 - up) + V(-0.34, -0.02, -0.1) * up
			g.aura, g.coil, g.squint = smooth(seg(k, 0.35, 0.9)), 1.2 * smooth(seg(k, 0.45, 1)), 0.4
			breeze(c, dt, 0.03 + 0.08 * up, 0.05 * sin(t * 14))
			light(pos + mid + V(-2.5, 3, 4.5), 2.2)
			if c.once("in") then FX.Sound("steel", 0.65, 1); FX.Sound("charge", 0.75, 1) end
			if up > 0.1 and c.once("heave") then
				FX.Sound("swing", 0.6, 1.2); FX.Shake(0.5); FX.Puffs(pos + V(0, 0.3, 1.5), 6, 4, 0.9, DUST, 0.45, 1)
			end
			if k > 0.4 and every(t, dt, 12) then hoop(pos + V(0, 0.25, 0), 6.5, 1.5, floor(t * 12) % 2 == 0 and CRIMSON or INK, 0.26) end
			cam(eye1 + V(-0.4, 0, 1.2) * smooth(k), look1 + V(-0.2, 1.7, 0) * up, lerp(48, 58, up), lerp(-6, -1, k))
		end)

		-- 2. a breath at the top, then the whole weight of it
		local CUT0, CUT1 = 0.94, 1.15
		local spot = V(pos.X, pos.Y + 0.05, pos.Z - 8.6) -- where the point goes in
		local eye2, look2 = pos + V(side * 14, 2.6, -5), pos + V(0, 6.3, -0.6)
		local eye3, look3 = pos + V(side * 15, 4.4, -4), pos + V(0, 3.2, -6)
		local frame: CFrame? = nil
		run(c, hit, function(k, dt, t)
			local load = smooth(seg(t, 0.5, 0.88))
			local cut = inn(seg(t, CUT0, CUT1), 1.7)
			local sink = smooth(seg(t, CUT0 + 0.06, CUT1))
			face(p, "Open", "Open")
			local lean = rad(lerp(7 + 9 * load, -20, cut))
			local hum = V(sin(t * 63), 0, 0) * 0.05 * load * (1 - cut)
			p.cf = body(pos + hum + V(0, 0, -1.4 * cut), lerp(-0.25, 0, cut), S, lerp(0.12 * load, -0.5, sink) * S, lean)
			plant(p, 0.64, lerp(0.3, 0.66, sink), lerp(-0.05 * load, 0.5, sink), lean)
			p.rh = cut > 0 and slashHold(OVER, DOWN, cut) or hold(RAISE, V(0.7, 0, -0.7)):Lerp(hold(OVER, V(0, 0.8, -0.8)), load)
			p.lh = second(p.rh, 1, p.rh)
			g.bendR, g.bendL = V(0.36, -0.02, -0.1) * (1 - 0.6 * cut), V(-0.36, -0.02, -0.1) * (1 - 0.6 * cut)
			g.aura, g.coil, g.squint = lerp(1.1, 1.5, load), 1.4 * (1 - cut), 0.35 + 0.2 * load
			breeze(c, dt, cut > 0 and 0.14 or -0.06 * load, 0.05 * sin(t * 19))
			light(pos + mid + V(-side * 4, 4, 3), 2.4)
			if load < 1 and every(t, dt, 12) then hoop(pos + V(0, 0.25, 0), 8, 1.5, floor(t * 12) % 2 == 0 and CRIMSON or INK, 0.24) end
			if load > 0.95 and c.once("glint") then spark(g.tip, 1.3, BONE); FX.Sound("tick", 1.4, 1) end
			if cut > 0 and c.once("cut") then
				frame = CFrame.new(p.cf.Position)
				FX.Sound("lunge", 0.6, 1.4); FX.Sound("swing", 0.5, 1.6); FX.SpeedLines(0.26, ROSE)
			end
			if frame then arc(tipLine(frame, S, OVER, DOWN, 3.2), 0.5 * smooth(seg(t, 1.05, hit)), math.max(cut, 0.02), 2.9, 1.15) end
			local e = smooth(seg(t, CUT0 - 0.05, hit))
			cam(eye2:Lerp(eye3, e) + V(side * -0.8, 0, 0) * load, look2:Lerp(look3, e), lerp(64, 58, e), side * lerp(-5, 3, e))
		end)

		-- 3. nothing that was armoured is any more
		CameraRig.Hit(1.7); FX.ImpactFrame(BLAZE); FX.Shake(2.6)
		FX.Sound("cleave", 0.7, 1.8); FX.Sound("rock", 0.9, 1.4); FX.Sound("blast", 0.7, 1.3); FX.Sound("sub", 0.7, 1.2)
		local from, to = spot, V(BOSS.X, FLOOR, BOSS.Z + 5)
		local moon = crescent(c, "GrimoireWave", 26)
		local split, road = cracks(c, spot, 8.5, 11), trench(c, spot, V(lerp(pos.X, to.X, 0.45), FLOOR, lerp(spot.Z, to.Z, 0.45)))
		local star = shockStar(c, "GrimoireStar", INK, STAR, 14)
		shock(spot, 15, 0.42)
		FX.Burst(spot + V(0, 1.5, 0), "spark", 15, ROSE, CRIMSON, 44, 1.4, 0.42); FX.Puffs(spot + V(0, 0.5, 0), 9, 9, 1.5, REDDUST, 0.5, 1.8)
		local chunks = rubble(c, "GrimoireRubble", 14, function(): (Vector3, Vector3)
			local a = rng:NextNumber(0, pi * 2)
			return spot + V(0, 0.4, 0), V(cos(a) * 13, rng:NextNumber(10, 19), sin(a) * 13 - 4)
		end)
		watch(c, function(k, t)
			local T = t - hit
			local fly, gone = seg(T, 0, 0.26) ^ 1.1, seg(T, 0.24, 0.35)
			if T > 0.15 and c.once("street") then clear(false) end
			local R = lerp(3.6, 5.4, fly)
			if gone < 1 then
				local at = from:Lerp(to, fly)
				moon(CFrame.lookAt(V(at.X, FLOOR + R * 0.86, at.Z), V(to.X, FLOOR + R * 0.86, to.Z - 1)) * A(0, 0, pi / 2), R, 3 * (1 - gone), 1.22)
				if every(t, 1 / 60, 20) then FX.Puffs(V(at.X, FLOOR + 0.5, at.Z + 1), 2, 3.4, 1.1, REDDUST, 0.35, 1.8) end
			else
				moon()
			end
			local shut = 1 - smooth(seg(T, 0.2, 0.38))
			split(out(seg(T, -0.02, 0.09), 2), shut); road(fly, 2.2 * shut)
			star(spot + V(0, 2, 1), 8, seg(T, 0, 0.32)); chunks(T)
			arc(frame and tipLine(frame :: CFrame, S, OVER, DOWN, 3.2) or nil, lerp(0.5, 1, seg(T, 0, 0.12)), 1, 2.9 * (1 - seg(T, 0, 0.12)), 1.15)
			if T > 0.05 and T < 0.28 and every(t, 1 / 60, 24) then FX.Burst(g.tip:Lerp(g.root, rng:NextNumber(0, 0.7)), "spark", 3, ROSE, CRIMSON, 9, 0.7, 0.35) end
			-- stays down on it, then up
			local calm = smooth(seg(k, 0.5, 1))
			face(p, "Open", calm > 0.4 and "Smirk" or "Open")
			local lean = rad(-20 * (1 - calm))
			p.squash = Vector3.one
			p.cf = body((pos + V(0, 0, -1.4)):Lerp(home, calm), 0, S, -0.5 * S * (1 - calm), lean)
			plant(p, lerp(0.64, 0.42, calm), 0.66 * (1 - calm), 0.5 * (1 - calm), lean)
			p.rh = hold(DOWN):Lerp(reach(1.28, -0.3, -0.25), calm)
			p.lh = second(p.rh, 1 - smooth(seg(k, 0.42, 0.65)), reach(-1.28, -0.3, -0.25))
			g.bendR, g.bendL = V(0.14, 0, 0) * (1 - calm), V(-0.14, 0, 0) * (1 - calm)
			g.broad = 1 - smooth(seg(k, 0.72, 0.92))
			g.aura, g.coil, g.squint = 0.9 * (1 - smooth(seg(k, 0, 0.55))), 0, 0.25
			light(pos + mid + V(0, 4, 4), 2 * (1 - calm))
			settle(seg(k, 0.24, 0.98), eye3, look3, 58, side * 3)
		end)
		star(); chunks(); moon(); split(); road()
	end

	------------------------------------------------------------------ E: give it all back
	function scenes.ReturnStrikeBlackBlade(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, 0, 30)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local light = backlight(c)
		local clear = clearing(c, pos.Z - 26)
		clear(true)
		p.bladeR = CFrame.new()
		local side = pos.X > 0 and -1 or 1
		local ink = inked(c, "GrimoireArc", INK, BLAZE, 0.75)
		local arc = ribbon(ink, 24, ARC)
		FX.Mood(CRIMSON, -0.03, 0.3, 0)
		-- the edge rings: they beat outwards from the guard, crimson between black
		local function pulse(n: number, r: number)
			hoop(pos + V(0, 0.3, 0), 1.6, r, n % 2 == 0 and BLAZE or CRIMSON, 0.34, INK, true)
			hoop(CFrame.new(pos + V(0, 1.1, 0)) * A(rad(n % 2 == 0 and 5 or -4), 0, rad(n % 2 == 0 and -4 or 5)), 3, r * 0.8, n % 2 == 0 and CRIMSON or BLAZE, 0.3, INK, true)
		end
		local lhGuard = reach(-0.82, 0.02, -1.42)

		-- 1. a thinner blade comes out of the ink, straight across his chest
		local eye1, look1 = pos + mid + V(-4.2, -0.8, -10.4), pos + mid + V(0, -0.05, 0)
		run(c, 0.5, function(k, dt, t)
			local e = smooth(seg(k, 0.1, 0.55))
			face(p, "Open", "Smirk")
			local lean = rad(-7 * e)
			p.cf = body(pos, 0.16 * e, S, -0.24 * S * e, lean)
			plant(p, 0.42 + 0.22 * e, 0.34 * e, 0.24 * e, lean)
			p.rh = hold(REST):Lerp(hold(GUARD, V(-0.4, -0.7, -0.6)), e)
			p.lh = reach(-1.28, -0.3, -0.25):Lerp(lhGuard, smooth(seg(k, 0.3, 0.7)))
			g.slim = out(seg(k, 0.06, 0.55), 2)
			g.bendR, g.bendL = V(0.34, -0.12, 0.1) * e, V(-0.36, -0.2, 0) * e
			g.aura, g.coil, g.squint, g.scowl = 0.7 * smooth(seg(k, 0.4, 1)), 0.9 * smooth(seg(k, 0.4, 0.9)), 0.3 + 0.35 * e, e > 0.5
			breeze(c, dt, 0.05, 0.05 * sin(t * 15))
			light(pos + mid + V(2.5, 3, 4.5), 2.2)
			if c.once("in") then FX.Sound("draw", 1, 1.3); FX.Sound("void", 1.3, 0.7, 0.4) end
			if e > 0.9 and c.once("set") then FX.Sound("steel", 1.25, 1.2); FX.Shake(0.5); spark(g.tip, 0.9, BONE); FX.Puffs(pos + V(0, 0.3, 1), 5, 3.6, 0.8, DUST, 0.4, 0.8) end
			if k > 0.35 and every(t, dt, 7) then pulse(floor(t * 7), 7) end
			cam(eye1 + V(0.8, 0.1, 1.5) * smooth(k), look1, lerp(50, 45, k), lerp(5, 1, k))
		end)

		-- 2. holds, holds, and whips it round
		local CUT0, CUT1 = 1.12, 1.35
		local eye2, look2 = pos + V(-6.2, 1.9, -12), pos + mid + V(0, 0.1, 0)
		local eye2b, look2b = pos + V(-6.5, 7.4, 11.5), pos + V(0.5, 2.8, -10)
		local frame: CFrame? = nil
		run(c, hit, function(k, dt, t)
			local wind = smooth(seg(t, 0.74, 1.06))
			local cut = out(seg(t, CUT0, CUT1), 1.5)
			face(p, "Open", cut > 0 and "Open" or "Smirk")
			local lean = rad(lerp(-7, -13, cut))
			p.cf = body(pos + V(sin(t * 60) * 0.04 * wind * (1 - cut), 0, -1.2 * cut), lerp(lerp(0.16, 0.75, wind), -0.55, cut), S, -0.3 * S, lean)
			plant(p, 0.66, lerp(0.34, -0.5, cut), 0.3, lean)
			p.rh = cut > 0 and slashHold(LEFT, OUT_R, cut) or hold(GUARD, V(-0.4, -0.7, -0.6)):Lerp(hold(LEFT, V(0.3, 0, -1)), wind)
			p.lh = lhGuard:Lerp(reach(-0.95, -0.55, -0.85), wind):Lerp(reach(-1.35, -0.1, 0.5), cut)
			g.slim = 1
			g.bendR, g.bendL = V(0.3, -0.14, -0.15) * (1 - cut), V(-0.34, -0.2, 0) * (1 - cut) + V(-0.12, 0, 0.1) * cut
			g.aura, g.coil, g.squint, g.scowl = 0.8 + 0.6 * wind, 1.1 * (1 - cut), 0.5, true
			breeze(c, dt, 0.06, cut > 0 and -0.16 or 0.08 * wind)
			light(pos + mid + V(side * 4, 4, -4), 2.4)
			if cut <= 0 and every(t, dt, 8) then pulse(floor(t * 8), 9) end
			if wind > 0 and c.once("wind") then FX.Sound("charge", 1.2, 1.1) end
			if cut > 0 and c.once("cut") then
				frame = CFrame.new(p.cf.Position) * A(0, 0.1, 0)
				FX.Sound("slash", 0.8, 1.7); FX.Sound("swing", 0.9, 1.4); FX.SpeedLines(0.26, ROSE)
			end
			if frame then arc(tipLine(frame, S, LEFT, OUT_R, 3), 0.55 * smooth(seg(t, 1.24, hit)), math.max(cut, 0.02), 2.4, 1) end
			if t < CUT0 - 0.03 then
				cam(eye2 + V(0.7, 0.2, 1.4) * smooth(k), look2, lerp(54, 47, k), lerp(-6, -2, k))
			else
				cam(eye2b + V(0, 0, 1.2) * seg(t, CUT0, hit), look2b, 60, lerp(4, -3, seg(t, CUT0, hit)))
			end
		end)

		-- 3. and back it goes
		CameraRig.Hit(1.6); FX.ImpactFrame(BLAZE); FX.Shake(2.4)
		FX.Sound("cleave", 1, 1.7); FX.Sound("steel", 0.9, 1.5); FX.Sound("energyBlast", 0.7, 1.2); FX.Sound("sub", 0.9, 1)
		clear(false)
		local from, to = V(pos.X, FLOOR + 3.2, pos.Z - 5), V(BOSS.X, FLOOR + 4.5, BOSS.Z + 5)
		local moon = crescent(c, "GrimoireWave", 34)
		local bolts = storm(c, "GrimoireVolt", 4, 9)
		local wakes = { ribbon(ink, 14, GALE), ribbon(ink, 14, GALE) }
		local star = shockStar(c, "GrimoireStar", INK, STAR, 14)
		shock(pos + V(0, 0, -3), 14, 0.4)
		hoop(CFrame.lookAt(from, to) * A(pi / 2, 0, 0), 1.5, 9.5, BLAZE, 0.3, INK, true)
		FX.Burst(from, "spark", 15, ROSE, CRIMSON, 46, 1.2, 0.4); FX.Puffs(pos + V(0, 0.4, -2), 8, 8, 1.3, REDDUST, 0.45, 1.4)
		watch(c, function(k, t)
			local T = t - hit
			local fly, gone = seg(T, 0, 0.27) ^ 1.05, seg(T, 0.25, 0.36)
			local at = from:Lerp(to, fly)
			if gone < 1 then
				moon(CFrame.lookAt(at, to + (to - from)) * A(0, 0, side * 0.1), lerp(4.5, 9.5, out(fly, 2)) + 3 * gone, 3.6 * (1 - gone), 1.2)
			else
				moon()
			end
			for i, draw in wakes do
				draw(function(u: number): Vector3 return from:Lerp(to, u) + V((i == 1 and 1 or -1) * lerp(3.5, 7.5, u), 0.4 * sin(u * 17 + i), 0) end, math.max(0, fly - 0.5) + 0.5 * gone, math.max(fly, 0.01), 0.7 * (1 - gone), 1.6)
			end
			for i = 1, 4 do -- crackles thrown off the wave
				if T > 0.3 then bolts(i) continue end
				local s = i % 2 == 0 and 1 or -1
				local o = at + V(s * lerp(2, 5, fly), 0, 1.5)
				bolts(i, o, o + V(s * 4, 1.5 - i, 4 + i), 0.55 * (1 - gone), 1.1, t)
			end
			star(pos + mid + V(0, 0.2, -3.6), 7, seg(T, 0, 0.3))
			arc(frame and tipLine(frame :: CFrame, S, LEFT, OUT_R, 3) or nil, lerp(0.55, 1, seg(T, 0, 0.12)), 1, 2.4 * (1 - seg(T, 0, 0.12)), 1)
			if gone > 0 and c.once("arrive") then
				hoop(V(to.X, FLOOR + 0.4, to.Z), 1, 13, CRIMSON, 0.32); FX.Burst(to, "spark", 12, ROSE, CRIMSON, 34, 1.1, 0.32); FX.Sound("punch", 0.7, 1.2)
			end
			if T > 0.04 and T < 0.28 and every(t, 1 / 60, 24) then FX.Burst(g.tip:Lerp(g.root, rng:NextNumber(0, 0.7)), "spark", 3, ROSE, CRIMSON, 9, 0.7, 0.35) end
			-- settles behind the blade again
			local calm = smooth(seg(k, 0.3, 0.75))
			local rest = smooth(seg(k, 0.8, 1))
			face(p, "Open", "Smirk")
			g.scowl = false
			local lean = rad(-13 * (1 - calm))
			p.squash = Vector3.one
			p.cf = body((pos + V(0, 0, -1.2)):Lerp(home, calm), lerp(-0.55, 0, calm), S, -0.3 * S * (1 - calm) - 0.1 * S * calm * (1 - rest), lean)
			plant(p, lerp(0.66, 0.42, calm), -0.5 * (1 - calm), 0.3 * (1 - calm) + 0.1 * calm * (1 - rest), lean)
			p.rh = slashHold(LEFT, OUT_R, 1):Lerp(hold(GUARD, V(-0.4, -0.7, -0.6)), calm):Lerp(reach(1.28, -0.3, -0.25), rest)
			p.lh = reach(-1.35, -0.1, 0.5):Lerp(lhGuard, calm):Lerp(reach(-1.28, -0.3, -0.25), rest)
			g.bendR, g.bendL = V(0.34, -0.12, 0.1) * calm * (1 - rest), V(-0.36, -0.2, 0) * calm * (1 - rest)
			g.slim = 1 - smooth(seg(k, 0.78, 0.96))
			g.aura, g.coil, g.squint = 0.8 * (1 - smooth(seg(k, 0, 0.6))), 0, 0.25
			light(pos + mid + V(0, 4, 4), 2 * (1 - calm))
			settle(seg(k, 0.2, 0.98), eye2b + V(0, 0, 1.2), look2b, 60, -3)
		end)
		star(); moon()
	end

	------------------------------------------------------------------ R: eighteen studs of no
	function scenes.GiantBlackBladeCharge(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, 2.1)
		pos = stand(c, 13, 8, 19)
		local hit, last = c.data.HitAt, c.data.Duration
		local G = V(pos.X, FLOOR, pos.Z)
		pos, c.pos = G, G
		local mid = V(0, OrbHero.STAND * S, 0)
		local clear = clearing(c, -40)
		clear(true)
		local g = gear(c)
		p.bladeR = CFrame.new()
		g.broad = 1
		local light = backlight(c)
		local bolts = storm(c, "GrimoireVolt", 8, 10)
		local gust = inked(c, "GrimoireGale", INK, BLOOD, 0.7)
		local winds: { any } = {}
		for i = 1, 6 do winds[i] = ribbon(gust, 12, GALE) end
		local function gale(at: Vector3?, wide: number, power: number, t: number)
			for i, draw in winds do
				if not at or power < 0.04 then draw() continue end
				local a0, r, h = t * (4.2 + i % 3) + i * 2.1, wide * (0.85 + 0.14 * (i % 3)), 0.6 + i * 1.25
				draw(function(u: number): Vector3
					local a = a0 + u * 1.7
					return at + V(cos(a) * r, 0.3 + h * (0.5 + 0.5 * sin(a)) ^ 1.8, sin(a) * r) -- low where it passes in front of him
				end, 0, 1, 0.55 * power, 1.4)
			end
		end
		local smoke = haze(c, INK, BLOOD)
		FX.Mood(BLOOD, -0.04, 0.35, 0)

		-- 1. feet wide, and he lets the whole street hear it
		local eye1, look1 = pos + mid + V(3.4, -1.1, -13), pos + mid + V(0.35, 0.35, 0)
		run(c, 1.0, function(k, dt, t)
			local breath = smooth(seg(k, 0.1, 0.36)) * (1 - smooth(seg(k, 0.38, 0.46)))
			local shout = smooth(seg(k, 0.38, 0.48))
			local shake = V(sin(t * 71), 0.6 * sin(t * 57), 0) * 0.055 * shout
			face(p, shout < 0.1 and breath > 0.4 and "Shut" or "Open", shout > 0.2 and "Open" or "Smirk")
			local lean = rad(-7 * breath + 9 * shout)
			p.cf = body(pos + shake, 0.06, S, (-0.16 * breath - 0.1 * shout) * S, lean)
			p.squash = V(1, 1, 1) + V(-0.03, 0.05, -0.03) * shout * sin(t * 34)
			plant(p, lerp(0.5, 0.78, smooth(seg(k, 0, 0.25))), 0.08, 0.16 * breath + 0.1 * shout, lean)
			p.rh = hold(SHOULDER, FLAT):Lerp(hold(ROAR, V(0.6, -0.8, 0)), smooth(seg(k, 0.3, 0.5)))
			p.lh = reach(-1.25, -0.5, -0.3):Lerp(reach(-0.95, -0.72, -0.85), breath):Lerp(reach(-1.5, -0.62, -0.55, 40, 0, 20), shout) -- the fist
			g.bendR, g.bendL = V(0.24, -0.25, 0.1), V(-0.3, -0.12, 0.1)
			g.squint, g.scowl, g.aura = 0.3 + 0.25 * shout, breath > 0.3, 0.9 * shout
			breeze(c, dt, -0.16 * shout, 0.1 * sin(t * 27) * shout)
			gale(pos, 6.4, 0.2 + 0.8 * shout, t)
			light(pos + mid + V(-3, 3, 4.5), 2 + 2 * shout)
			if c.once("hush") then FX.Sound("wind", 0.6, 1, 0.8); FX.Sound("steel", 0.6, 1) end
			if shout > 0.05 and c.once("roar") then
				FX.Sound("blastBig", 0.9, 1.3); FX.Sound("void", 0.9, 1.3, 0.8); FX.Shake(2); FX.SpeedLines(0.5, ROSE)
				shock(pos, 17, 0.5); for x = -1, 1, 2 do FX.Puffs(pos + V(x * 5, 0.4, 5), 4, 3.5, 1.4, REDDUST, 0.55, 1.4) end
			end
			if shout > 0.5 and every(t, dt, 9) then -- the shout itself, ring after ring towards the lens
				local mouth = p.cf * (V(0, -0.35, -1.1) * S)
				hoop(CFrame.lookAt(mouth, mouth + lensFrom(mouth)) * A(-pi / 2, 0, 0) * CFrame.new(0, -1.5, 0), 5.5, 15, floor(t * 9) % 2 == 0 and BONE or BLAZE, 0.3, nil, true)
				FX.Shake(1.1)
			end
			local push = lerp(0.35 * smooth(seg(k, 0, 0.4)), 1, out(seg(k, 0.36, 1), 2))
			cam(eye1:Lerp(pos + mid + V(1.7, -1.3, -8.4), push), look1:Lerp(pos + mid + V(0.25, 0.05, 0), push), lerp(50, 46, push), lerp(-7, 2, push))
		end)

		-- 2. the half of him that magic never touched
		local flames = inked(c, "GrimoirePillar", INK)
		local tongues: { any } = {}
		for i = 1, 56 do tongues[i] = { p = solid(flames, "spike", i % 2 == 0 and (i % 4 == 0 and CRIMSON or INK) or (i % 4 == 1 and BLOOD or hex("380C12"))), a = i / 56 * pi * 2, r = i % 2 == 0 and 9.5 or 11.5, tall = i % 2 == 0 and 0.5 or 1, s = rng:NextNumber(0.7, 1.15) } end
		local function pillar(power: number, t: number)
			local lens = lensFrom(pos + mid)
			local flat = V(lens.X, 0, lens.Z).Unit
			for i, q in tongues do
				local a = q.a + t * 1.6
				local d = V(cos(a), 0, sin(a))
				local behind = smooth(seg(-d:Dot(flat), 0.3, 0.75)) -- never between him and the lens
				local h = power * q.s * q.tall * lerp(0, 25, behind) * (0.8 + 0.3 * math.noise(i * 2.3, t * 8))
				if h < 0.15 then q.p.CFrame = AWAY continue end
				q.p.Size = V(math.min(2.6, 0.6 + h * 0.13), h, 0.9)
				q.p.CFrame = CFrame.lookAt(pos + d * q.r, pos + d * (q.r + 1)) * A(0.06, 0, 0.1 * sin(t * 13 + i)) * CFrame.new(0, h * 0.34, 0)
			end
		end
		local star = shockStar(c, "GrimoireStar", INK, STAR, 16)
		local TURN = 0.36
		run(c, 2.2, function(k, dt, t)
			local rise = out(seg(k, 0, 0.14), 2)
			local open = seg(k, TURN, TURN + 0.26)
			local proud = smooth(seg(k, TURN, TURN + 0.2))
			face(p, k > 0.1 and k < TURN and "Shut" or "Open", k > TURN - 0.02 and k < TURN + 0.22 and "Open" or "Smirk")
			local lean = rad(lerp(-13, 4, proud))
			local hum = V(sin(t * 61), 0, cos(t * 53)) * 0.055 * (1 - proud)
			p.squash = Vector3.one
			p.cf = body(pos + hum, 0.06, S, lerp(-0.26 * rise, 0.02, proud) * S, lean)
			plant(p, 0.7, 0.1, 0.26 * rise * (1 - proud), lean)
			p.rh = hold(ROAR, V(0.6, -0.8, 0)):Lerp(reach(1.15, -0.75, -0.95), rise):Lerp(reach(1.95, 0.2, -0.75, 60, 0, -10), proud)
			p.lh = reach(-1.5, -0.62, -0.55, 40, 0, 20):Lerp(reach(-0.95, -0.8, -0.95), rise):Lerp(reach(-1.42, -0.5, -0.1), proud)
			g.bendR, g.bendL = V(0.3, -0.1, 0.1), V(-0.3, -0.1, 0.1)
			g.broad = 1 - smooth(seg(k, 0, 0.12)) -- both hands free: it waits on his back
			-- springs open past the end and comes back
			local e = open >= 1 and 1 or 1 + 2.2 * (open - 1) ^ 3 + 1.2 * (open - 1) ^ 2
			g.wing, g.flap = math.max(0, e), 0.35 + 0.9 * sin(open * pi)
			g.horn, g.marks = out(seg(k, TURN + 0.05, TURN + 0.32), 2), smooth(seg(k, TURN - 0.1, TURN + 0.24))
			g.squint, g.scowl = 0.45, k < TURN
			breeze(c, dt, -0.13, 0.08 * sin(t * 21))
			pillar(rise * lerp(1, 0.8, proud), t)
			smoke(CFrame.new(pos + V(0, 0.6, 2.5)), V(9, 0.5, 5), 40 * rise, 3.4, 17)
			gale(pos, 7.4, 1 - 0.6 * proud, t * 1.3)
			light(pos + mid + V(3 * sin(t * 2), 3.5, 4.5), 4)
			if c.once("erupt") then
				FX.Sound("void", 0.6, 1.5, 1); FX.Sound("blastBig", 0.75, 1.4); FX.Shake(2.2)
				shock(pos, 20, 0.5)
				for x = -1, 1, 2 do FX.Puffs(pos + V(x * 6, 0.4, 6), 5, 5, 1.6, REDDUST, 0.55, 2) end
			end
			if every(t, dt, 6) then FX.Shake(0.9); hoop(pos + V(0, 0.3, 0), 2, 12, floor(t * 6) % 2 == 0 and CRIMSON or INK, 0.36) end
			for i = 1, 4 do -- ink lightning, out to both sides and clear of him
				local s = i % 2 == 0 and 1 or -1
				local n = floor(t * 13) * 0.618 + i * 0.4
				if s > 0 and proud > 0.3 then bolts(i) continue end -- the wing has that side
				local o = pos + V(s * 4.2, 0.4, 2)
				bolts(i, o, o + V(s * (3 + 4 * (n % 1)), 1.5 + 5.5 * ((n * 1.7) % 1), 1), 0.5, 0.95, t)
			end
			if k >= TURN and c.once("turn") then
				CameraRig.Hit(1); FX.Flash(BLAZE, 0.3, 0.22); FX.Shake(2.4); FX.SpeedLines(0.3, ROSE)
				FX.Sound("thunder", 0.55, 1.5); FX.Sound("swing", 0.45, 1.8); FX.Sound("sub", 0.6, 1.3)
				shock(pos, 24, 0.55); FX.Burst(p.cf * (V(1.4, 0.8, 1.1) * S), "smoke", 14, INK, CRIMSON, 16, 2, 0.6)
			end
			star(p.cf.Position + V(0, 0, 3.5), 12, k >= TURN and seg(k, TURN, TURN + 0.24) or 1)
			local a = lerp(0.85, -0.5, smooth(k))
			local far = lerp(12.5, 14.2, smooth(k)) + 1.4 * sin(k * pi)
			cam(pos + V(sin(a) * far, lerp(1.5, 3, k), -cos(a) * far), pos + mid + V(1.7 * proud, lerp(0.6, 1.5, proud), 0), lerp(56, 54, k), lerp(-5, 3, k))
		end)
		star()
		for i = 1, 8 do bolts(i) end

		-- 3. straight up, and it does not stop growing
		local steel = inked(c, "GrimoireGiant", BLAZE)
		local giant = weapon(c, steel, -1.2, giantPieces())
		local licks: { any } = {}
		local fire = inked(c, "GrimoireGiantFire", INK, BLAZE, 0.75)
		for i = 1, 18 do licks[i] = solid(fire, "spike", i % 3 == 0 and INK or i % 3 == 1 and CRIMSON or BLAZE) end
		local function burn(cf: CFrame?, z: number, grown: number, power: number) -- tongues along both edges of it
			for i, q in licks do
				local z0 = -1.6 - i / 18 * 12.4
				if not cf or power < 0.05 or grown < i / 18 then q.CFrame = AWAY continue end
				local s = i % 2 == 0 and 1 or -1
				local len = (1.5 + 2.4 * abs(math.noise(i * 4.7, os.clock() * 7))) * power * z
				q.Size = V(0.9 * z, len, 0.3)
				q.CFrame = cf * CFrame.new(0, s * (1.8 * z + len * 0.2), z0 * z) * (s > 0 and A(0.95, 0, 0) or A(pi - 0.95, 0, 0)) * A(0, pi / 2, 0)
			end
		end
		local streams: { any } = {}
		for i = 1, 4 do streams[i] = ribbon(gust, 14, GALE) end
		local UP = V(0.96, 0, -0.28) -- the flat of it faces the lens
		local eye3, look3 = pos + mid + V(-5.6, -2.7, -15.5), pos + mid + V(0, 1.6, 0)
		run(c, 3.2, function(k, dt, t)
			local up = smooth(seg(k, 0, 0.24))
			local grown = out(seg(k, 0.26, 0.74), 2.2)
			local load = smooth(seg(k, 0.2, 0.9))
			face(p, "Open", k > 0.24 and "Open" or "Smirk")
			local lean = rad(lerp(4, 8, up))
			p.cf = body(pos + V(sin(t * 67), 0, 0) * 0.06 * load, 0.1 * (1 - up), S, (0.05 * up - 0.1 * sin(seg(k, 0.26, 0.5) * pi)) * S, lean)
			plant(p, 0.72, 0.14, 0.05 + 0.1 * sin(seg(k, 0.26, 0.5) * pi), lean)
			g.broad = smooth(seg(k, 0, 0.1)) * (1 - smooth(seg(k, 0.26, 0.36)))
			p.rh = hold(SHOW, V(1, -0.5, 0)):Lerp(hold(RAISE, UP), up) + V(0.3, 0, -0.6) * sin(up * pi)
			p.lh = second(p.rh, smooth(seg(k, 0.12, 0.26)), reach(-1.42, -0.5, -0.1))
			g.bendR, g.bendL = V(0.34, -0.02, -0.1) * up, V(-0.34, -0.02, -0.1) * up
			g.wing, g.horn, g.marks, g.flap = 1, 1, 1, 0.5 + 0.4 * load
			g.aura, g.coil, g.squint, g.scowl = 1.4 * up, 1.4 * up, 0.4, false
			breeze(c, dt, -0.12 * load, 0.09 * sin(t * 17))
			local grip = c.rig:HandWorld() * CFrame.new(0, 0, 0.15 * S)
			local cf = grip * A(0, 0, 0.02 * sin(t * 43) * load)
			local z = lerp(0.45, 1, grown)
			giant(k > 0.27 and cf or nil, z, grown)
			burn(k > 0.4 and cf or nil, z, grown, load)
			for i, draw in streams do -- ink climbs out of the street into the steel
				if k < 0.12 or grown > 0.97 then draw() continue end
				local h = ((t * 1.5 + i / 4) % 1)
				draw(function(u: number): Vector3
					local a = i * pi / 2 + u * 4.4 + t * 2
					local far = 6.4 * (1 - u) ^ 0.8 + 0.8
					return pos + V(cos(a) * far, u * lerp(9, 21, grown), abs(sin(a)) * far * 0.7 + 1.8)
				end, math.max(0, h - 0.4), h, 1.15 * up, 1.2)
			end
			gale(nil, 1, 0, 0)
			pillar(lerp(0.8, 1.35, grown) * (1 - 0.5 * seg(k, 0.94, 1)), t)
			smoke(CFrame.new(pos + V(0, 0.6, 2)), V(10, 0.5, 6), 30, 3, 20)
			light(p.cf.Position + V(3, 3.5, 4.5), 3 + 2 * load)
			if c.once("lift") then FX.Sound("swing", 0.6, 1.3); FX.Sound("charge", 0.55, 1.4, 1) end
			if k > 0.27 and c.once("forge") then
				FX.Sound("void", 0.5, 1.5, 0.8); FX.Sound("steel", 0.45, 1.6); FX.Shake(2); FX.SpeedLines(0.45, BLAZE)
				shock(pos, 18, 0.5)
			end
			if k > 0.72 and c.once("whole") then
				local point = cf * V(0, 0, -15)
				CameraRig.Hit(0.8); FX.Sound("steel", 0.7, 1.7); FX.Sound("thunder", 0.7, 1.3); FX.Shake(1.8)
				spark(point, 6, BONE); hoop(CFrame.new(cf * V(0, 0, -7)), 2, 12, BLAZE, 0.4, nil, true); shock(pos, 22, 0.5)
			end
			for i = 1, 8 do
				if k < 0.3 then bolts(i) continue end
				local a = i * 0.785 + floor(t * 12) * 0.9
				local to = cf * V(0, 0, -(2 + 12 * ((i * 0.37 + floor(t * 12) * 0.21) % 1)) * grown)
				bolts(i, to + V(cos(a) * 5, 1.5 * sin(a * 2), 1.5), i <= 3 and to or nil, 0.5 * load, 1, t)
			end
			if every(t, dt, 8) then FX.Shake(0.4 + load); hoop(pos + V(0, 0.3, 0), 10, 2, floor(t * 8) % 2 == 0 and BLAZE or INK, 0.3) end
			local e = smooth(seg(k, 0.16, 0.72))
			cam(eye3 + V(1.4, 0.2, 0.8) * smooth(k), look3 + V(0, 5.2, 0) * e, lerp(52, 70, e), lerp(-4, 4, k))
		end)
		for i = 1, 8 do bolts(i) end
		for _, draw in streams do draw() end
		pillar(0, 0)

		-- 4. down on one knee with all of it
		FX.Mood(BLOOD, -0.03, 0.15, 0)
		local flip = -1 -- his left: the wing is on the other side
		local a0, b0 = V(G.X, FLOOR, G.Z - 5), V(BOSS.X, FLOOR, BOSS.Z + 4)
		local along = (b0 - a0).Unit
		local ink = inked(c, "GrimoireArc", INK, BLAZE, 0.75)
		local arc = ribbon(ink, 26, ARC)
		local eye4, look4 = G + V(flip * 20, 4, -6), G + V(0, 10, -4)
		local eye4b, look4b = G + V(flip * 21, 6.5, -4), G + V(0, 3.2, -9)
		local swing: CFrame? = nil
		local grip = CFrame.new()
		run(c, hit, function(k, dt, t)
			local cut = inn(seg(k, 0.26, 0.86), 1.9)
			local sink = smooth(seg(k, 0.42, 0.88))
			face(p, "Open", "Open")
			local lean = rad(lerp(8 + 6 * seg(k, 0, 0.26), -17, cut))
			p.cf = body(pos + V(0, 0, -1.6 * cut), 0, S, lerp(0.05, -0.52, sink) * S, lean)
			plant(p, 0.6, 0.8 * sink, 0.52 * sink, lean)
			p.rh = cut > 0 and slashHold(RAISE, PLANT, cut) or hold(RAISE, V(0, 0, -1))
			p.lh = second(p.rh, 1, p.rh)
			g.bendR, g.bendL = V(0.34, -0.02, -0.1) * (1 - 0.5 * cut), V(-0.34, -0.02, -0.1) * (1 - 0.5 * cut)
			g.broad, g.aura, g.coil, g.squint = 0, 0, 0, 0.35
			g.wing, g.horn, g.marks, g.flap = 1, 1, 1, 0.8
			breeze(c, dt, 0.14, 0.05 * sin(t * 23))
			grip = c.rig:HandWorld() * CFrame.new(0, 0, 0.15 * S)
			giant(grip, 1, 1); burn(grip, 1, 1, 1)
			smoke(CFrame.new(pos + V(0, 0.6, 2)), V(10, 0.5, 6), 20, 3, 14)
			light(p.cf.Position + V(-flip * 4, 5, 5), 4)
			if cut > 0 and c.once("cut") then
				swing = CFrame.new(p.cf.Position)
				FX.Sound("lunge", 0.4, 1.8); FX.Sound("cleave", 0.45, 1.6); FX.SpeedLines(hit - t + 0.05, ROSE)
			end
			if swing then arc(tipLine(swing, S, RAISE, PLANT, 6.6), 0.45 * smooth(seg(k, 0.6, 1)), math.max(cut, 0.02), 6, 1.15) end
			local e = smooth(seg(k, 0.15, 1))
			cam(eye4:Lerp(eye4b, e), look4:Lerp(look4b, e), lerp(72, 60, e), flip * lerp(5, -3, e))
		end)

		-- 5. and then it leaves
		CameraRig.Hit(2); FX.ImpactFrame(BLAZE); FX.Shake(3)
		FX.Sound("blastBig", 0.5, 1.9); FX.Sound("cleave", 0.5, 1.8); FX.Sound("sub", 0.45, 1.7); FX.Sound("rock", 0.65, 1.5)
		local front = V(G.X, FLOOR, G.Z - 11)
		local split, gap = cracks(c, front, 13, 13), trench(c, a0, b0)
		local wave = surge(c, a0, b0, 9)
		for i = 1, 3 do shock(a0 + along * (i * 5 - 3), 13 + i * 3, 0.42 + i * 0.05) end
		FX.Burst(front + V(0, 2, 0), "spark", 15, ROSE, CRIMSON, 60, 1.8, 0.5); FX.Puffs(front + V(0, 0.6, 0), 7, 15, 1.7, REDDUST, 0.4, 2)
		local across = V(-along.Z, 0, along.X)
		local chunks = rubble(c, "GrimoireRubble", 18, function(i: number): (Vector3, Vector3)
			local s = i % 2 == 0 and 1 or -1
			return a0 + along * rng:NextNumber(0, 16) + across * s * 1.5 + V(0, 0.5, 0), across * s * rng:NextNumber(4, 16) + V(0, rng:NextNumber(12, 27), 0) + along * rng:NextNumber(-3, 8)
		end)
		local eye5, look5 = V(G.X * 0.4 + flip * 5, FLOOR + 33, G.Z + 25), V(0, FLOOR + 2, -6)
		local GO, LAND = 0.14, 0.66 -- the blade is off, the blade is there
		local seat = grip
		local lane = CFrame.lookAt(V(0, 0, 0), along)
		watch(c, function(_, t)
			local T = t - hit
			local fly = inn(seg(T, GO, LAND), 1.5)
			local gone = seg(T, LAND, LAND + 0.14)
			if T > 0.1 and c.once("street") then clear(false) end
			-- the ball is a sword: it lifts out of the asphalt, turns flat over the street and goes
			local start, goal = V(G.X, FLOOR + 9, G.Z - 4.2), b0 - along * 11 + V(0, 10, 0)
			local at = CFrame.new(start:Lerp(goal, fly)) * lane * A(0, 0, flip * (pi / 2 * smooth(seg(T, GO, GO + 0.12)) + 0.12 * sin(T * 24)))
			local cf = seat:Lerp(at, smooth(seg(T, GO - 0.06, GO + 0.1)))
			local big = (1 + 0.35 * smooth(seg(T, GO, GO + 0.2))) * (1 - gone)
			if gone < 1 then giant(cf, big, 1); burn(cf, big, 1, 0.4 * (1 - seg(T, GO, GO + 0.1))) else giant(); burn(nil, 0, 0, 0) end
			local point = clamp(((cf * V(0, 0, -13)) - a0):Dot(along) / (b0 - a0).Magnitude, 0, 1)
			local shut = 1 - smooth(seg(T, 0.6, 0.95))
			split(out(seg(T, -0.02, 0.12), 2), 1.1 * shut); gap(point, 2.6 * shut)
			local roll = seg(T, 0, LAND + 0.1)
			wave(min01(0.34 + 1.2 * roll), 8 * out(seg(T, -0.03, 0.08), 2) * (1 - smooth(seg(T, 0.1, 0.3))))
			arc(swing and tipLine(swing :: CFrame, S, RAISE, PLANT, 6.6) or nil, lerp(0.45, 1, seg(T, 0, 0.14)), 1, 6 * (1 - seg(T, 0, 0.14)), 1.15)
			star(T < LAND and front + V(0, 3, 3) or b0 + V(0, 7, 4), T < LAND and 12 or 14, T < LAND and seg(T, 0, 0.3) or seg(T, LAND, LAND + 0.28)); chunks(T)
			if T > GO and gone <= 0 then -- rings it punches through on the way
				local n = floor((T - GO) / 0.075)
				if c.once("ring" .. n) then
					local o = cf * V(0, 0, -6)
					hoop(CFrame.lookAt(o, o + along) * A(pi / 2, 0, 0), 2, 9 + n % 2 * 2, n % 2 == 0 and BLAZE or CRIMSON, 0.26, nil, true)
					hoop(V(o.X, FLOOR + 0.4, o.Z), 1.5, 9, n % 2 == 0 and INK or CRIMSON, 0.3)
					for s = -1, 1, 2 do FX.Puffs(V(o.X, FLOOR + 0.5, o.Z) + across * s * 6, 2, 3, 1.1, REDDUST, 0.4, 1.4) end
					FX.Shake(1.8)
				end
			end
			if T > GO and c.once("launch") then FX.Sound("lunge", 0.5, 1.9); FX.Sound("energyBlast", 0.55, 1.4); FX.SpeedLines(0.35, ROSE) end
			if gone > 0 and c.once("arrive") then
				FX.Sound("blastBig", 0.6, 1.8); FX.Sound("steel", 0.5, 1.4); FX.Shake(2.8); CameraRig.Hit(0.7)
				shock(b0, 20, 0.36); FX.Burst(b0 + V(0, 6, 0), "spark", 15, ROSE, CRIMSON, 60, 1.6, 0.42); FX.Puffs(b0 + V(0, 0.6, 0), 9, 10, 1.8, REDDUST, 0.42, 2.4)
			end
			for i = 1, 8 do
				if T > GO + 0.06 then bolts(i) continue end
				local n = floor(t * 14) + i * 5
				local o = cf * V(0, 0, -(1 + 12 * ((n * 0.618) % 1)))
				local d = (i % 2 == 0 and 1 or -1) * across
				bolts(i, o, o + d * (4 + 5 * abs(math.noise(n * 1.7))) + V(0, 2.5 - i % 3 * 2.4, 0) - along * 3, 0.95, 1.4, t)
			end
			smoke(cf * CFrame.new(0, 0, -5) * A(pi / 2, 0, 0), V(3, 1, 3), gone > 0 and 0 or 14, 2.2, 6)
			-- the dark lets go of him on the way back
			local hop = smooth(seg(T, 0.36, 0.84))
			p.scale = lerp(S, small, hop)
			face(p, "Open", hop > 0.3 and "Smirk" or "Open")
			local lean = rad(-17 * (1 - hop))
			p.cf = body((pos + V(0, 0, -1.6)):Lerp(home, hop), 0, p.scale, -0.52 * S * (1 - hop) + 2.2 * sin(hop * pi), lean)
			plant(p, lerp(0.6, 0.42, hop), 0.8 * (1 - hop), 0.52 * (1 - hop), lean)
			p.squash = Vector3.one
			local free = smooth(seg(T, GO, 0.36))
			p.rh = hold(PLANT):Lerp(reach(1.35, -0.1, -1.05), free):Lerp(reach(1.28, -0.3, -0.25), hop)
			p.lh = second(hold(PLANT), 1 - free, reach(-1.3, -0.45, -0.3)):Lerp(reach(-1.28, -0.3, -0.25), hop)
			g.bendR, g.bendL = Vector3.zero, Vector3.zero
			local fold = smooth(seg(T, 0.4, 0.74))
			g.wing, g.horn, g.marks, g.flap = 1 - fold, 1 - fold, 1 - fold, 0.8
			if T > 0.62 and c.once("shed") then FX.Burst(p.cf.Position, "smoke", 10, INK, CRIMSON, 12, 1.4, 0.4); FX.Burst(p.cf.Position, "spark", 10, ROSE, BLOOD, 18, 0.9, 0.35) end
			g.squint, g.scowl = 0.25, false
			light(p.cf.Position + V(0, 4, 5), 3 * (1 - seg(T, 0, 0.6)))
			local lift = smooth(seg(T, 0.05, 0.52))
			settle(seg(T, 0.46, last - hit - 0.03), eye4b:Lerp(eye5, lift), look4b:Lerp(look5, lift), lerp(60, 63, lift), flip * -3 * (1 - lift))
		end)
		giant(); burn(nil, 0, 0, 0); split(); gap(); wave(); star(); chunks()
	end

	return scenes
end
