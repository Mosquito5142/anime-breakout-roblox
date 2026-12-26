--!strict
-- Soul Wardens. The Orange Spike Soul Reaper: CrescentMoonWave, TripleBlinkDash and BlackMoonEclipseSlash.
-- Deep indigo energy with a sky-blue edge, painted in flat layers with an ink outline: SmoothPlastic only.
-- In the R his cleaver folds into a steel katana and a tattered long coat unrolls from his shoulders.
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
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs, math.floor
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local ROYAL, SKY, INDIGO, INK, BONE = hex("2C4FC4"), hex("56C8FF"), hex("1B2A6B"), hex("0B1130"), hex("F0F0F2")
local FROST, PALE, ROBE = hex("C8EEFF"), hex("E8E8EE"), hex("1F2A4A")
local COAT, FOLD, LINING, SLEEVE = hex("17203A"), hex("2B3860"), hex("2C4FC4"), hex("26335A")
local STEEL, GUARD, EDGE = hex("C9D5E3"), hex("3A4356"), hex("7FD0F5")
local DUST, BLUEDUST, ROAD = hex("C2C6D2"), hex("3C4A78"), hex("4A4650")
local AWAY = CFrame.new(0, -120, 0)
local rng = FX.Rng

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
	-- box, ball (stretches), tube (along X); spike is a kit mesh standing up along +Y, ring one lying flat
	local function solid(m: Instance, shape: string, color: Color3): any
		local q: any
		if shape == "spike" or shape == "ring" then
			q = Kit:WaitForChild(shape == "spike" and "IceSpike" or "FX_Ring"):Clone()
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
	local VOLT: Tones, VOLT_HEART: Tones = { { SKY, 1.25 }, { INK, 0.8 } }, { { FROST, 0.16 } }
	local COIL: Tones, GALE: Tones = { { INK, 1.2 }, { SKY, 0.62 } }, { { INK, 1 }, { INDIGO, 0.66 }, { SKY, 0.22 } }
	local ARC: Tones, WIND: Tones = { { SKY, 1 }, { INK, 0.72 }, { BONE, 0.14 } }, { { ROBE, 1 }, { PALE, 0.62 } }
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
		local function set(on: boolean)
			for _, d in parked do d.LocalTransparencyModifier = on and 1 or 0 end
			if not on then table.clear(parked) end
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
			list[i] = { p = solid(m, "box", i % 4 == 0 and INDIGO or i % 2 == 0 and ROAD or hex("6B6470")), at = at, v = v, s = rng:NextNumber(0.5, 1.35), spin = rng:NextNumber(4, 11) }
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

	-- jagged ink-dark lightning with a sky-blue rim: a set of bolts that share two outlines
	local function storm(c: any, name: string, count: number, n: number): (number, Vector3?, Vector3?, number?, number?, number?, number?) -> ()
		local rim, heart = inked(c, name, INK), inked(c, name .. "Heart", nil, FROST, 0.1)
		local list: { any } = {}
		for i = 1, count do list[i] = { skin = ribbon(rim, n, VOLT, tapered), heart = ribbon(heart, n, VOLT_HEART, tapered, 2) } end
		return function(i: number, a: Vector3?, b: Vector3?, w: number?, wild: number?, t: number?, head: number?)
			local q = list[i]
			if not a or not b or not w or not wild or not t then q.skin(); q.heart(); return end
			local line = jag(a, b, wild, i, t, n)
			q.skin(line, 0, head or 1, w); q.heart(line, 0, head or 1, w)
		end
	end
	local function shock(at: Vector3, r: number, t: number) -- three flat rings, dark between the blues
		hoop(at + V(0, 0.3, 0), r * 0.12, r, INDIGO, t); hoop(at + V(0, 0.45, 0), r * 0.08, r * 0.8, INK, t * 0.92); hoop(at + V(0, 0.6, 0), r * 0.05, r * 0.6, ROYAL, t * 0.85)
	end

	-- what it leaves in the asphalt: a jagged black trench, blue at the bottom
	local function trench(c: any, a: Vector3, b: Vector3): (number?, number?) -> ()
		local m = inked(c, "ReaperTrench")
		local N = 26
		local dir = (b - a).Unit
		local across = V(-dir.Z, 0, dir.X)
		local pts: { Vector3 } = {}
		for i = 0, N do pts[i + 1] = a:Lerp(b, i / N) + across * ((i % 2 == 0 and 1 or -1) * rng:NextNumber(0.25, 1.1)) end
		local rows: { any } = {}
		for i = 1, N do rows[i] = { solid(m, "box", INK), solid(m, "box", ROYAL) } end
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
	------------------------------------------------------------------ black moons
	-- a sculpted crescent of plates: sky-blue body, a thick indigo core, a white line of wind along the front and
	-- tongues of indigo flame off its back. cf = the front of it, looking the way it flies; n = how many plates
	local function crescent(c: any, name: string, n: number): (CFrame?, number?, number?, number?) -> ()
		local rim, core = inked(c, name, INK, SKY, 0.72), inked(c, name .. "Core", nil, INDIGO, 0.05)
		local list: { any } = {}
		for i = 1, n do
			list[i] = { skin = solid(rim, "box", SKY), core = solid(core, "box", INDIGO), line = solid(rim, "box", WHITE) }
			if i % 2 == 0 then list[i].tongue = solid(rim, "spike", i % 4 == 0 and INDIGO or SKY) end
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
	local function slabs(c: any, a: Vector3, b: Vector3, wide: number, n: number): (number?, number?) -> ()
		local m = inked(c, "ReaperSlabs", INK)
		local dir = (b - a).Unit
		local across = V(-dir.Z, 0, dir.X)
		local list: { any } = {}
		for i = 1, n do
			local s = i % 2 == 0 and 1 or -1
			local u = (i - 0.5) / n
			list[i] = { p = solid(m, "box", i % 5 == 0 and INDIGO or i % 3 == 0 and ROAD or hex("6B6470")), u = u, s = s, at = a:Lerp(b, u) + across * s * (wide * 0.5 + rng:NextNumber(0.5, 1.3)), size = V(rng:NextNumber(2.6, 4.2), 0.8, rng:NextNumber(2.2, 3.8)), yaw = rng:NextNumber(-0.4, 0.4), tilt = rng:NextNumber(0.5, 1) }
		end
		return function(head: number?, h: number?)
			for _, q in list do
				if not head or not h or h < 0.03 or q.u > head then q.p.CFrame = AWAY continue end
				q.p.Size = q.size * V(1, 1, 1) * (0.4 + 0.6 * h)
				q.p.CFrame = CFrame.lookAt(q.at, q.at + dir) * A(0, q.yaw, 0) * A(0, 0, q.s * q.tilt * h) + V(0, 1.1 * h - 0.3, 0)
			end
		end
	end

	------------------------------------------------------------------ the reaper
	type Hold = { at: Vector3, dir: Vector3 }
	local REST: Hold = { at = V(1.28, -0.4, -0.3), dir = V(0.3, -0.5, -1) }
	local SHOULDER: Hold = { at = V(1.22, -0.34, -0.85), dir = V(0.42, 1, 0.5) }
	local HIP: Hold = { at = V(1.3, -0.62, -0.1), dir = V(0.75, -0.2, 0.9) }
	local FLAT = V(1, -0.3, 0.2) -- the broad side of the cleaver towards whoever stands in front of him
	local THROUGH: Hold = { at = V(-1.1, 0.35, -0.6), dir = V(-1, 0.2, 0.7) }
	local UP_L: Hold = { at = V(-0.7, 0.9, -1.0), dir = V(-0.8, 1, -0.2) }
	local OUT_R: Hold = { at = V(1.45, 0.1, -0.75), dir = V(1, 0.22, -0.42) }
	local LOW_R: Hold = { at = V(1.42, -0.42, -0.45), dir = V(0.85, -0.42, -0.75) }
	local SHOW: Hold = { at = V(1.5, -0.2, -0.75), dir = V(0.5, 1, -0.05) }
	local RAISE: Hold = { at = V(0.14, 1.52, -0.75), dir = V(0.14, 1, 0.02) }
	local DOWN: Hold = { at = V(0.12, -0.5, -1.4), dir = V(-0.12, -0.42, -1) }
	local BACK: Hold = { at = V(1.25, -0.1, 0.35), dir = V(0.5, 0.1, 1) }
	local LEFT: Hold = { at = V(-0.95, -0.15, -1.05), dir = V(-1, 0.05, -0.35) }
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
		return free:Lerp(rh * CFrame.new(-0.05, 0, 0.5), k)
	end

	-- what the ball rig does not have on its own: sleeves over bent arms, eyes that narrow, energy along the blade,
	-- the steel katana with its chain and the Eclipse coat
	local function gear(c: any): any
		local rig, p0 = c.rig, c.pose
		local self = {
			bendR = Vector3.zero, bendL = Vector3.zero, squint = 0.25, scowl = true, wind = 0.1, aura = 0, coil = 0,
			coat = 0, katana = 0, cleaver = 1, tip = V(0, -120, 0), root = V(0, -120, 0),
		}
		local function part(shape: string, color: Color3): any
			return keep(c, solid(rig.model, shape, color))
		end
		local arms: { any } = {}
		for i = 1, 2 do arms[i] = { up = part("tube", SLEEVE), fore = part("tube", SLEEVE), joint = part("ball", SLEEVE), now = Vector3.zero } end

		-- the katana: everything in blade space, body radii, point at -Z, edge at -Y
		local SEG, LEN = 7, 2.75
		local sword: { any } = {}
		local function piece(shape: string, color: Color3, size: Vector3, at: CFrame, grows: boolean?)
			table.insert(sword, { p = part(shape, color), size = size, at = at, grows = grows })
		end
		piece("tube", ROBE, V(0.95, 0.13, 0.13), CFrame.new(0, 0, 0.17) * A(0, pi / 2, 0))
		for i = 0, 4 do piece("tube", ROYAL, V(0.055, 0.155, 0.155), CFrame.new(0, 0, -0.2 + i * 0.185) * A(0, pi / 2, 0)) end
		piece("ball", GUARD, V(0.2, 0.2, 0.12), CFrame.new(0, 0, 0.66))
		for i = 0, 3 do -- the notched cross: four arms, each with a hook
			local turn = CFrame.new(0, 0, -0.34) * A(0, 0, i * pi / 2)
			piece("box", GUARD, V(0.1, 0.32, 0.08), turn * CFrame.new(0, 0.16, 0))
			piece("box", GUARD, V(0.2, 0.09, 0.08), turn * CFrame.new(0.09, 0.3, 0))
		end
		piece("box", EDGE, V(0.1, 0.24, 0.1), CFrame.new(0, 0, -0.42))
		for i = 1, SEG do
			local function bow(u: number): Vector3 return V(0, 0.2 * u * u, -0.42 - LEN * u) end
			local a, b = bow((i - 1) / SEG), bow(i / SEG)
			local cf = CFrame.lookAt((a + b) / 2, b)
			local tall = 0.23 - 0.05 * i / SEG
			piece("box", STEEL, V(0.07, tall, (b - a).Magnitude * 1.06), cf, true)
			piece("box", EDGE, V(0.05, 0.045, (b - a).Magnitude * 1.04), cf * CFrame.new(0, -tall / 2 - 0.012, 0), true)
		end
		piece("spike", STEEL, V(0.2, 0.42, 0.07), CFrame.new(0, 0.225, -0.42 - LEN - 0.17) * A(-pi / 2 + 0.16, 0, 0), true)
		local chain: { any } = {}
		for i = 1, 8 do chain[i] = part("box", i % 2 == 0 and GUARD or SLEEVE) end
		local hang, tailAt = V(0, -1, 0), nil :: Vector3?

		-- the coat: navy outside, royal blue inside, torn along the hem
		local COLS, ROWS = 14, 5
		local cloth: { any } = {}
		for i = 1, COLS do
			local col: any = { rows = {}, hem = part("spike", i % 2 == 0 and COAT or FOLD), hemIn = part("spike", LINING), collar = part("box", COAT), collarIn = part("box", LINING), tear = rng:NextNumber(0.3, 0.75) }
			for j = 1, ROWS do col.rows[j] = { part("box", i % 2 == 0 and COAT or FOLD), part("box", LINING) } end
			cloth[i] = col
		end
		local coatOn = true

		-- energy
		local rim = inked(c, "ReaperEdge", INK, SKY, 0.75)
		local halo = { flat = solid(rim, "box", ROYAL), tip = solid(rim, "spike", ROYAL) }
		local licks: { any } = {}
		for i = 1, 9 do licks[i] = solid(rim, "spike", i % 3 == 0 and INK or ROYAL) end
		local coils = { ribbon(rim, 16, COIL, tapered), ribbon(rim, 16, COIL, tapered) }
		for _, a in c.crew do -- he paints his own arcs, the see-through ribbons that follow every hand stay off
			for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
		end
		local function tube(q: any, a: Vector3, b: Vector3, w: number)
			q.Size, q.CFrame = V(math.max(0.02, (b - a).Magnitude), w, w), CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.0001)) * A(0, pi / 2, 0)
		end
		local clock, last = 0, os.clock()
		rig:_show("ArmR", false); rig:_show("ArmL", false)
		rig.Render = function(r: any, shown: any) -- right after the rig is posed
			OrbHero.Render(r, shown)
			local p = r.drawn or p0
			local z, now = p.scale, os.clock()
			local dt = clamp(now - last, 1 / 480, 1 / 20)
			last = now
			clock += dt * (0.55 + self.wind)
			for i, arm in arms do
				local s = i == 1 and 1 or -1
				arm.now = arm.now:Lerp(i == 1 and self.bendR or self.bendL, 1 - math.exp(-dt * 22))
				local h: CFrame = r:HandWorld(i == 2)
				local a = p.cf * (V(0.9 * s, -0.12, -0.05) * p.squash * z)
				local mid = (a + h.Position) / 2 + p.cf:VectorToWorldSpace(arm.now) * z
				local w = p.armWidth * 2 * z
				tube(arm.up, a, mid, w * 1.25); tube(arm.fore, mid, h.Position, w * 1.35)
				arm.joint.Size, arm.joint.CFrame = Vector3.one * w * 1.3, CFrame.new(mid)
			end
			local eyes = r.parts.EyesOpen
			if eyes and self.squint ~= 0 then eyes.part.Size *= V(1, 1 - 0.45 * self.squint, 1) end
			local mouth = r.parts.MouthSmirk -- turned over, the smirk is a scowl
			if mouth and self.scowl and p.mouth == "MouthSmirk" then mouth.part.CFrame *= A(0, 0, pi) end
			local sway = p.cf * A(r.sway.X, r.sway.Y, r.sway.Z)
			local blade = r:HandWorld() * p.bladeR
			r:_show("Stow", p.swords == 0 and self.katana <= 0)
			r:_show("Hat", p.swords == 0 and self.katana <= 0) -- the steel plates and the chain of the sword on his back

			-- the cleaver folds up into the fist
			local big, e = p.swords > 0 and self.cleaver or 0, r.parts.BladeR
			if e and p.swords > 0 and self.cleaver < 1 then
				local k = math.max(self.cleaver, 0.01)
				e.part.Size = e.size * z * V(k, k, k)
				e.part.CFrame = k > 0.02 and blade * CFrame.new(e.c * z * k) or AWAY
			end
			-- the katana grows out of it
			local kat = self.katana
			local all = min01(kat * 3)
			for _, q in sword do
				if kat < 0.02 then q.p.CFrame = AWAY continue end
				local k = q.grows and kat or all
				q.p.Size = q.size * z * (q.grows and V(1, 1, math.max(k, 0.02)) or V(1, 1, 1) * math.max(k, 0.02))
				if q.grows and q.p.ClassName == "MeshPart" then q.p.Size = q.size * z end
				local at = q.at.Position
				q.p.CFrame = blade * CFrame.new((q.grows and V(at.X, at.Y * k * k, -0.42 + (at.Z + 0.42) * k) or at) * z) * q.at.Rotation
			end
			local pommel = blade * V(0, 0, 0.7 * z)
			local pull = tailAt and (tailAt - pommel) / dt * 0.02 or Vector3.zero
			tailAt = pommel
			if pull.Magnitude > 2.5 then pull = pull.Unit * 2.5 end
			hang = hang:Lerp((V(sin(now * 7) * 0.18, -1, 0) + pull + sway:VectorToWorldSpace(V(0, 0, 0.7 * self.wind))).Unit, 1 - math.exp(-dt * 9))
			local link, dir = pommel, blade.LookVector * -1
			for i, q in chain do
				if kat < 0.5 then q.CFrame = AWAY continue end
				dir = dir:Lerp(hang, 0.5).Unit
				local nxt = link + dir * 0.14 * z
				q.Size, q.CFrame = V(0.1, 0.035, 0.17) * z, CFrame.lookAt((link + nxt) / 2, nxt, V(0.02, 0, 1)) * A(0, 0, i % 2 * pi / 2)
				link = nxt
			end

			-- blue and indigo boiling along the steel
			local long = big > 0.5 and 2.9 * big or 0.45 + LEN * kat
			local tall = big > 0.5 and 0.5 or 0.2
			local low = big > 0.5 and -0.05 or 0.05
			self.root, self.tip = blade * V(0, 0, -0.3 * z), blade * V(0, big > 0.5 and 0 or 0.2 * z, -long * z)
			local g = self.aura * (1 + 0.1 * sin(now * 27))
			local live = g > 0.05 and (big > 0.5 or kat > 0.5)
			if live then
				local wide = tall + (big > 0.5 and 0.16 or 0.13) * g
				halo.flat.Size, halo.flat.CFrame = V(0.05, wide, long - 0.55) * z, blade * CFrame.new(0, low * z, -(long + 0.2) / 2 * z)
				halo.tip.Size = V(wide * 0.8, 0.3 + 0.35 * g, 0.05) * z
				halo.tip.CFrame = blade * CFrame.new(0, low * z, -(long + 0.1) * z) * A(0, 0, pi / 2) * A(-pi / 2, 0, 0)
			else
				halo.flat.CFrame, halo.tip.CFrame = AWAY, AWAY
			end
			for i, q in licks do -- tongues off the back of it
				if not live then q.CFrame = AWAY continue end
				local up = (0.35 + 0.5 * abs(math.noise(i * 5.1, now * 9))) * g
				q.Size = V(0.2, up * 0.75, 0.05) * z
				q.CFrame = blade * CFrame.new(0, (low + tall / 2 + up * 0.35) * z, -(0.45 + (long - 0.5) * i / 9) * z) * A(0.5, 0, 0) * A(0, pi / 2, 0)
			end
			for i, draw in coils do
				if self.coil < 0.05 or not live then draw() continue end
				local beat = floor(now * 18) + i * 9
				draw(function(u: number): Vector3
					local turn = u * 11 + now * 13 + i * pi
					local far = ((big > 0.5 and 0.42 or 0.2) + 0.1 * math.noise(u * 13.3, beat * 1.7)) * self.coil
					return blade * (V(cos(turn) * far, low + sin(turn) * far, -0.2 - (long - 0.1) * u) * z)
				end, 0, 1, 0.09 * z * self.coil)
			end

			-- the coat hangs from the shoulders, open in front, and stands out behind him in the wind
			local on, wind = self.coat, self.wind
			if on < 0.03 then
				if coatOn then
					coatOn = false
					for _, col in cloth do
						col.hem.CFrame, col.hemIn.CFrame, col.collar.CFrame, col.collarIn.CFrame = AWAY, AWAY, AWAY, AWAY
						for _, q in col.rows do q[1].CFrame, q[2].CFrame = AWAY, AWAY end
					end
				end
				return
			end
			coatOn = true
			local grid: { { Vector3 } } = {}
			for i = 0, COLS do
				local az = rad(lerp(52, 308, i / COLS))
				local d = V(sin(az), 0, -cos(az))
				local o = d:Lerp(V(0, 0, 1), min01(wind) * 0.35).Unit
				local at = d * 1.14 + V(0, 0.02, 0)
				local stand0 = 0.07 + 0.2 * smooth(1 - abs(i / COLS * 2 - 1)) -- the collar is low at the throat and stands up behind the neck
				local col = { sway * ((d * (1.14 + stand0 * 0.5) + V(0, stand0 * on, 0)) * z), sway * (at * z) }
				local step = (1.5 + 0.75 * min01(wind)) / ROWS * on
				for j = 1, ROWS do
					local v = j / ROWS
					local phi = 0.2 + wind * (0.6 + 0.6 * v) + (0.05 + 0.26 * min01(wind)) * sin(clock * 15 - v * 4.4 + i * 0.75) * v
					at += (o * sin(phi) - V(0, cos(phi), 0)) * step
					col[j + 2] = sway * (at * z)
				end
				grid[i + 1] = col
			end
			local axis = sway.Position
			for i, col in cloth do
				local function panel(j: number, q: any, inside: any)
					local top, bottom = (grid[i][j] + grid[i + 1][j]) / 2, (grid[i][j + 1] + grid[i + 1][j + 1]) / 2
					local across = grid[i + 1][j + 1] - grid[i][j + 1]
					local mid = (top + bottom) / 2
					local n = across:Cross(bottom - top)
					n = n.Magnitude > 0.001 and n.Unit or V(0, 0, 1)
					if n:Dot(mid - axis) < 0 then n = -n end
					local cf = CFrame.lookAt(mid, bottom, n)
					q.Size, q.CFrame = V(across.Magnitude * 1.12, 0.04 * z, (bottom - top).Magnitude * 1.12), cf
					inside.Size, inside.CFrame = q.Size * V(0.98, 1, 0.98), cf - n * 0.045 * z
					return bottom, (bottom - top).Unit, n, across.Magnitude
				end
				panel(1, col.collar, col.collarIn)
				for j, q in col.rows do
					local bottom, fall, n, w = panel(j + 1, q[1], q[2])
					if j == ROWS then
						local tear = col.tear * on * z
						local cf = CFrame.lookAt(bottom + fall * tear * 0.42, bottom + fall * tear, n) * A(-pi / 2, 0, 0)
						col.hem.Size, col.hem.CFrame = V(w * 1.15, tear, 0.05 * z), cf
						col.hemIn.Size, col.hemIn.CFrame = V(w * 1.05, tear * 0.94, 0.05 * z), cf - n * 0.045 * z
					end
				end
			end
		end
		keep(c, { Destroy = function()
			rig.Render = nil
			rig.model.Parent = FX.Folder
			rig:_show("ArmR", true); rig:_show("ArmL", true); rig:_show("Stow", true); rig:_show("Hat", true)
		end })
		return self
	end
	-- blue light on his back, so navy cloth keeps an edge against the night
	local function backlight(c: any, name: string): (Vector3, number) -> ()
		local q = keep(c, solid(FX.Folder, "box", INK))
		q.Name, q.Transparency, q.Size, q.CFrame = name, 1, V(0.2, 0.2, 0.2), CFrame.new(c.pos + V(0, 5, 4))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = hex("9AD4FF"), 18, 0, false, q
		return function(at: Vector3, power: number) q.CFrame, l.Brightness = CFrame.new(at), math.min(power, 2.2) * 0.4 end
	end

	------------------------------------------------------------------ Q: off the shoulder, down to the hip, and up through the street
	function scenes.CrescentMoonWave(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, 0, 30)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local light = backlight(c, "ReaperRim")
		local clear = clearing(c, pos.Z - 24)
		clear(true)
		p.bladeR = CFrame.new()
		local moon, ink = crescent(c, "ReaperMoon", 24), inked(c, "ReaperArc", INK, SKY, 0.75)
		local arc = ribbon(ink, 24, ARC)
		local wakes = { ribbon(ink, 14, WIND), ribbon(ink, 14, WIND) }
		FX.Mood(INDIGO, -0.08, 0.35, 0)

		-- 1. the weight comes down off the shoulder
		local eye1, look1 = pos + mid + V(4.8, -0.7, -10.8), pos + mid + V(0.9, 0.25, 0)
		run(c, 0.5, function(k, dt, t)
			local drop = smooth(seg(k, 0.18, 0.72))
			face(p, "Open", "Smirk")
			local lean = rad(-3 - 9 * drop)
			p.swords = 1
			p.cf = body(pos, lerp(0.05, -0.5, drop), S, -0.38 * S * drop, lean)
			plant(p, 0.46 + 0.2 * drop, 0.42 * drop, 0.38 * drop, lean)
			p.rh = hold(SHOULDER, FLAT):Lerp(hold(HIP), drop) + V(0.3, 0, -0.1) * sin(drop * pi)
			p.lh = second(p.rh, 0, reach(-1.2, -0.35, -0.65))
			g.bendR, g.bendL = V(0.2, -0.22, 0.1), V(-0.2, -0.15, 0)
			g.aura, g.squint, g.wind = smooth(seg(k, 0.45, 0.95)), 0.55 * drop + 0.2, 0.3
			g.coil = 1.1 * smooth(seg(k, 0.6, 1))
			breeze(c, dt, 0.03 + 0.05 * drop, 0.05 * sin(t * 14))
			light(pos + mid + V(-2.5, 3, 4.5), 2.2)
			if c.once("in") then FX.Sound("steel", 0.7, 1); FX.Sound("charge", 0.8, 1) end
			if drop > 0.75 and c.once("set") then
				FX.Sound("land", 0.8, 0.9); FX.Shake(0.5); FX.Puffs(pos + V(1.5, 0.3, 2.5), 5, 3.5, 0.9, DUST, 0.45, 1)
			end
			if k > 0.5 and every(t, dt, 12) then hoop(pos + V(0, 0.25, 0), 6, 1.5, floor(t * 12) % 2 == 0 and ROYAL or INK, 0.26) end
			cam(eye1 + V(-0.6, 0, 1.7) * smooth(k), look1, lerp(48, 43, k), lerp(-5, -1, k))
		end)

		-- 2. up through it
		local from, to = V(pos.X, pos.Y + 3.4, pos.Z - 4), V(BOSS.X, FLOOR + 5, BOSS.Z + 5)
		local CUT0, CUT1, GO = 0.56, 0.76, 0.7
		local side = pos.X > 0 and -1 or 1
		local eye2, look2 = pos + V(side * 6.5, 4.4, 10.5), pos + V(side * -0.8, 3.9, -8)
		local eye3, look3 = V(clamp(pos.X * 0.6 + side * 7, -30, 30), FLOOR + 13, pos.Z + 7), V(pos.X * 0.35, FLOOR + 3, lerp(pos.Z, to.Z, 0.6))
		local frame: CFrame? = nil
		local function wave(u: number, size: number, w: number)
			local at = from:Lerp(to, u)
			moon(CFrame.lookAt(at, to + (to - from)) * A(0, 0, -0.8) * A(1.05, 0, 0), size, w, 1.2)
		end
		local function trail(tail: number, head: number, w: number)
			for i, draw in wakes do
				draw(function(u: number): Vector3 return from:Lerp(to, u) + V((i == 1 and 1.7 or -1.7) + 0.3 * sin(u * 19 + i), i == 1 and -1.4 or 1.4, 0) end, tail, head, w, 1.7)
			end
		end
		run(c, hit, function(k, dt, t)
			local s = smooth(seg(t, CUT0, CUT1))
			face(p, "Open", s > 0 and "Open" or "Smirk")
			local lean = rad(lerp(-14, 9, s))
			p.swords = 1
			p.cf = body(pos + V(0, 0, -1.2 * s), lerp(-0.62, 0.55, s), S, lerp(-0.42, 0.08, s) * S, lean)
			plant(p, 0.66, lerp(0.42, -0.35, s), lerp(0.42, 0.02, s), lean)
			p.rh = (s > 0 and slashHold(HIP, UP_L, s) or hold(HIP)):Lerp(hold(THROUGH, V(0, 0.3, 1)), smooth(seg(t, CUT1 + 0.02, 0.98)))
			p.lh = second(p.rh, smooth(seg(t, 0.5, 0.6)), reach(-1.2, -0.35, -0.65))
			g.bendR, g.bendL = V(0.25, -0.2, -0.1) * (1 - s), V(-0.3, -0.15, -0.25)
			g.aura, g.coil, g.squint = 1.1 - 0.5 * seg(t, 0.8, hit), 1.1 * (1 - s), 0.3
			breeze(c, dt, 0.09, -0.12 * (1 - s))
			light(pos + mid + V(-side * 4, 4, -5), 2.4)
			if s > 0 and c.once("cut") then
				frame = CFrame.new(pos + mid) * A(rad(-3), 0, 0)
				FX.Sound("swing", 0.6, 1.4); FX.Sound("slash", 0.8, 1.6); FX.Shake(1.2); FX.SpeedLines(0.22, PALE)
			end
			if frame then
				local tail = smooth(seg(t, 0.7, 0.98))
				arc(tipLine(frame, S, HIP, UP_L, 2.6), tail, math.max(s, 0.02), 2.3 * (1 - 0.6 * tail), 1.2)
			end
			if t >= GO then
				local u = seg(t, GO, hit) ^ 1.2
				if c.once("go") then
					clear(false)
					FX.Sound("energyBlast", 0.8, 1.2); FX.Shake(1.5)
					hoop(CFrame.lookAt(from, to) * A(pi / 2, 0, 0), 0.8, 8, SKY, 0.3, INK, true)
					for x = -1, 1, 2 do FX.Puffs(pos + V(x * 3.2, 0.4, -1.5), 3, 4.5, 1.1, DUST, 0.45, 1.3) end
				end
				wave(u, 3 * lerp(0.6, 1, out(u * 4)), 2.7 * lerp(0.5, 1, out(u * 4)))
				trail(math.max(0, u - 0.42), u, 0.42)
				if every(t, dt, 18) then
					local at = from:Lerp(to, u)
					for x = -1, 1, 2 do FX.Puffs(V(at.X + x * 2.4, FLOOR + 0.5, at.Z + 1), 2, 2.6, 1, DUST, 0.4, 1.8) end
					FX.Burst(at, "spark", 5, FROST, ROYAL, 16, 0.9, 0.3)
				end
			end
			local e = smooth(seg(t, 0.68, hit))
			cam(eye2:Lerp(eye3, e), look2:Lerp(look3, e), lerp(58, 56, e), side * lerp(-5, 2, e))
		end)

		-- 3. it arrives
		CameraRig.Hit(1.6); FX.ImpactFrame(SKY); FX.Shake(2.3)
		FX.Sound("cleave", 0.85, 1.6); FX.Sound("blast", 0.8, 1.2); FX.Sound("sub", 0.8, 1)
		local star = shockStar(c, "ReaperStar", INK, { INK, SKY, BONE }, 14)
		local under = V(to.X, FLOOR, to.Z)
		shock(under, 14, 0.42)
		FX.Burst(to + V(0, 2, 1), "spark", 15, FROST, ROYAL, 42, 1.3, 0.42); FX.Puffs(under + V(0, 0.5, 0), 8, 9, 1.5, BLUEDUST, 0.45, 1.8)
		local chunks = rubble(c, "ReaperRubble", 10, function(): (Vector3, Vector3)
			local a = rng:NextNumber(0, pi * 2)
			return under + V(0, 0.4, 0), V(cos(a) * 12, rng:NextNumber(9, 17), sin(a) * 12)
		end)
		watch(c, function(k, t)
			local T = t - hit
			local x = seg(T, 0, 0.16)
			if x < 1 then wave(1 + 0.05 * x, 3 + 1.6 * x, 2.7 * (1 - x)) else moon() end
			trail(lerp(0.58, 1, seg(T, 0, 0.2)), 1, 0.42 * (1 - seg(T, 0, 0.2)))
			arc()
			star(to + V(0, 3, 3), 9, seg(T, 0, 0.34)); chunks(T)
			-- sparks still falling off the edge
			local calm = smooth(seg(k, 0.12, 0.85))
			if T > 0.04 and T < 0.26 and every(t, 1 / 60, 24) then FX.Burst(g.tip:Lerp(g.root, rng:NextNumber(0, 0.6)), "spark", 3, FROST, ROYAL, 9, 0.7, 0.35) end
			face(p, "Open", "Smirk")
			local lean = rad(9 * (1 - calm))
			p.squash = Vector3.one
			p.cf = body((pos + V(0, 0, -1.2)):Lerp(home, calm), 0.55 * (1 - calm), S, 0.08 * S * (1 - calm), lean)
			plant(p, lerp(0.66, 0.42, calm), -0.35 * (1 - calm), 0, lean)
			local down = smooth(seg(k, 0.1, 0.55))
			p.swords = k < 0.86 and 1 or 0
			p.rh = (hold(THROUGH, V(0, 0.3, 1)):Lerp(hold(SHOULDER, FLAT), down) + V(0, 0, -0.5) * sin(down * pi)):Lerp(reach(1.28, -0.3, -0.25), smooth(seg(k, 0.84, 1)))
			p.lh = second(p.rh, 1 - smooth(seg(k, 0, 0.3)), reach(-1.28, -0.3, -0.25))
			g.bendR, g.bendL = V(0.2, -0.22, 0.1) * down * (1 - seg(k, 0.8, 1)), V(-0.3, -0.15, -0.25) * (1 - down)
			g.aura, g.coil, g.wind = 0.6 * (1 - smooth(seg(k, 0, 0.6))), 0, 0.1
			light(pos + mid + V(0, 4, 4), 2 * (1 - calm))
			settle(seg(k, 0.12, 0.96), eye3, look3, 56, side * 2)
		end)
		star(); chunks()
	end

	------------------------------------------------------------------ E: three steps nobody sees
	-- what stays in the air where he stood: his own silhouette, pale skin and navy cloth, frozen mid-stance
	-- cut out of him beforehand and kept out of sight, so the meshes are there when the picture is taken
	local function afterimage(c: any, name: string): (() -> (), (number, Vector3) -> ())
		local m = inked(c, name, INK, PALE, 0.7)
		local list: { any } = {}
		for _, d in c.rig.model:GetChildren() do
			if d:IsA("BasePart") and not d.Name:match("^Flame") and not d.Name:match("^Mouth") and not d.Name:match("^Point") then
				local q = d:Clone()
				local pale = d.Name == "Body" or d.Name == "Hair" or d.Name:match("^Hand")
				if q:IsA("MeshPart") then q.TextureID = "" end
				q.Color, q.Transparency, q.CastShadow, q.CFrame = pale and PALE or ROBE, 0, false, AWAY
				cel(q).Parent = m
				table.insert(list, { p = q, from = d, cf = AWAY, late = rng:NextNumber(0, 0.35) })
			end
		end
		local hl = m:FindFirstChildOfClass("Highlight") :: Highlight
		local born = 0
		return function()
			born = os.clock()
			for _, q in list do
				q.p.Size, q.cf = q.from.Size, q.from.Transparency < 1 and q.from.CFrame or AWAY
				q.p.CFrame = q.cf
			end
		end, function(k: number, way: Vector3) -- 0 = crisp, 1 = gone with the wind
			hl.OutlineTransparency, hl.FillTransparency = smooth(seg(k, 0.35, 0.95)), lerp(0.7, 1, k)
			local thin = 0.35 * smooth(seg(os.clock() - born, 0.28, 0.6)) -- solid while the ink is wet (outlines skip glassy parts), then see-through
			for _, q in list do
				local e = inn(seg(k, q.late, 1), 1.6)
				q.p.Transparency = lerp(thin, 1, smooth(seg(k, q.late * 0.6, 0.95)))
				q.p.CFrame = q.cf + way * e
			end
		end
	end
	function scenes.TripleBlinkDash(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, 6, 31)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local g = gear(c)
		local light = backlight(c, "ReaperRim")
		local clear = clearing(c, pos.Z - 30)
		clear(true)
		p.bladeR = CFrame.new()
		local side = pos.X > 0 and -1 or 1
		local STEP = 8.5
		local spots: { Vector3 } = {}
		for i = 0, 3 do spots[i + 1] = V(pos.X, ground(pos.X, pos.Z - STEP * i), pos.Z - STEP * i) end
		spots[1] = pos
		local ink = inked(c, "ReaperWind", ROBE)
		local lines: { any } = {}
		for i = 1, 5 do lines[i] = ribbon(ink, 10, WIND) end
		local cuts: { any } = {}
		for i = 1, 3 do cuts[i] = { ribbon(ink, 10, WIND), ribbon(ink, 10, WIND) } end
		local puffs: { any } = {}
		for i = 1, 3 do puffs[i] = { ribbon(ink, 8, WIND), ribbon(ink, 8, WIND) } end
		local shoot: { any }, ghosts: { any } = {}, {}
		for i = 1, 3 do shoot[i], ghosts[i] = afterimage(c, "ReaperGhost" .. i) end
		FX.Mood(hex("9FB0D8"), -0.1, 0.25, 0)

		-- how each stop is held: coiled, a cut to the left, a cut to the right, the one that counts
		local function stance(i: number, k: number)
			p.swords = 1
			if i <= 1 then
				local lean = rad(-24 * k)
				p.cf = body(spots[1], -0.18 * k, S, -0.52 * S * k, lean)
				plant(p, 0.42 + 0.16 * k, 0.72 * k, 0.52 * k, lean)
				p.rh = hold(REST):Lerp(hold(BACK), k)
				p.lh = reach(-1.28, -0.3, -0.25):Lerp(reach(-0.72, -1.05, -1.05), k) -- fingertips on the asphalt
				g.bendR, g.bendL = V(0.15, 0.1, 0.1) * k, V(-0.2, 0, 0) * k
			else
				local a: Hold, b: Hold = i == 3 and LEFT or BACK, i == 3 and OUT_R or LEFT
				if i == 4 then a, b = BACK, UP_L end
				local lean = rad(i == 4 and -12 or -20)
				p.cf = body(spots[i] + V(0, i == 3 and 1.2 or 0, 0), (i == 3 and -0.45 or 0.5) * k, S, (i == 4 and -0.42 or -0.3) * S, lean)
				plant(p, 0.62, i == 3 and -0.6 or 0.6, i == 4 and 0.42 or 0.3, lean)
				p.rh, p.lh = slashHold(a, b, k), reach(-1.25, -0.1, 0.45)
				g.bendR, g.bendL = Vector3.zero, V(-0.12, 0, 0.1)
			end
		end

		-- 1. down on his fingertips; the air snaps round his sandals
		local eye1, look1 = pos + mid + V(-4.6, -1.7, -8.6), pos + mid + V(0.2, -0.45, 0)
		run(c, 0.35, function(k, dt, t)
			local e = out(seg(k, 0, 0.7))
			face(p, "Open", "Smirk")
			stance(1, e)
			g.squint, g.wind = 0.3 + 0.4 * e, 0.4
			breeze(c, dt, 0.08, 0.05 * sin(t * 17))
			light(pos + mid + V(2.5, 3, 4), 2)
			if c.once("in") then FX.Sound("wind", 1.5, 0.9, 0.4); FX.Sound("charge", 1.5, 0.7) end
			for i = 1, 3 do
				if k > 0.15 + i * 0.2 and c.once("snap" .. i) then
					hoop(pos + V(i == 2 and -0.9 or 0.9, 0.2 + i * 0.12, 0), 4.2, 1, i == 2 and ROBE or PALE, 0.2, nil, true)
					FX.Sound("tick", 1.1 + i * 0.25, 0.9)
				end
			end
			cam(eye1 + V(0.5, 0.1, 1.2) * k, look1, lerp(50, 44, k), lerp(6, 2, k))
		end)

		-- 2. gone. and there. and there. and there
		local LEAVE, LAND = { 0.36, 0.86, 1.11 }, { 0.7, 0.95, hit }
		local eye2, look2 = V(clamp(pos.X + side * 18, -34, 34), FLOOR + 8.5, pos.Z + 9), V(pos.X, FLOOR + 2.8, pos.Z - 9)
		local model = c.rig.model
		local function streaks(t: number)
			for i, draw in lines do
				local on = false
				for j = 1, 3 do
					local a, b = LEAVE[j], LAND[j]
					if t >= a and t < b + 0.12 then
						on = true
						local from, to = spots[j] + mid, spots[j + 1] + mid
						local high = V(0.5 * sin(i * 2.4), (i - 3) * 0.95, 0)
						draw(function(u: number): Vector3 return from:Lerp(to, u) + high end, inn(seg(t, a + 0.06 + i * 0.008, b + 0.12), 1.4), math.max(0.02, out(seg(t, a, b), 1.6)), i == 3 and 1.1 or 0.5, 1.5)
					end
				end
				if not on then draw() end
			end
			for i, pair in cuts do -- razor lines left across the lane where each cut fell
				local x = seg(t, LAND[i], LAND[i] + 0.3)
				if t < LAND[i] or x >= 1 then pair[1](); pair[2]() continue end
				local at = spots[i + 1] + mid + V(0, 0.2, -2.6)
				for s, draw in pair do
					local tilt = (i % 2 == 0 and 1 or -1) * (s == 1 and 0.32 or 0.55)
					local d = V(cos(tilt), sin(tilt), s == 1 and -0.45 or -0.15).Unit * (i == 3 and 11 or 8.5)
					draw(function(u: number): Vector3 return at + d * (u * 2 - 1) + V(0, 0, -sin(u * pi) * 1.8) end, inn(seg(x, 0.35, 1), 1.5), out(seg(x, 0, 0.3)), (i == 3 and 1.25 or 0.9) * (s == 1 and 1 or 0.5) * (1 - x * x))
				end
			end
		end
		local function images(t: number)
			for i, ghost in ghosts do
				if t < LEAVE[i] then continue end
				local x = seg(t, hit + 0.02 + i * 0.03, hit + 0.26 + i * 0.03)
				ghost(x, V(0, 0.6, 5))
				for s, draw in puffs[i] do
					if x <= 0 or x >= 1 then draw() continue end
					local at = spots[i] + mid + V(s == 1 and 0.6 or -0.7, s == 1 and 0.8 or -0.5, 0)
					draw(function(u: number): Vector3 return at + V(sin(u * 5 + s) * 0.35, 0.5 * u, u * 7) end, x * 0.8, math.min(1, x * 1.6 + 0.05), 0.55 * (1 - x), 1.4)
				end
			end
		end
		run(c, hit, function(k, dt, t)
			local at = 0
			for j = 1, 3 do
				if t >= LEAVE[j] and c.once("leave" .. j) then
					shoot[j]()
					local o = spots[j] + mid
					hoop(CFrame.new(o + V(0, 0, -1)) * A(pi / 2, 0, 0), 1, 8, PALE, 0.26, ROBE, true)
					hoop(spots[j] + V(0, 0.25, 0), 1, 7, PALE, 0.28)
					FX.Puffs(spots[j] + V(0, 0.3, 0.5), 5, 4.5, 0.9, DUST, 0.4, 0.9)
					FX.Sound("lunge", 1.5 + j * 0.12, 1.2); FX.Sound("slash", 1.7, 0.6)
				end
				if t >= LAND[j] then at = j end
			end
			local away = t < LAND[1] or (at < 3 and t >= LEAVE[at + 1])
			model.Parent = not away and FX.Folder or nil
			local n = math.max(at, 1) + 1
			face(p, "Open", "Open")
			stance(n, out(seg(t, LAND[n - 1] - 0.02, LAND[n - 1] + 0.1)))
			g.squint, g.wind = 0.3, 0.8
			if at > 0 and at < 3 and c.once("land" .. at) then
				CameraRig.Hit(0.45)
				FX.Sound("slash", 1.1 + at * 0.15, 1.5); FX.Shake(0.9); spark(spots[at + 1] + mid + V(0, 0.4, -3), 3.2, PALE)
				hoop(spots[at + 1] + V(0, 0.25, 0), 1.5, 8, at == 1 and PALE or ROBE, 0.28)
				FX.SpeedLines(0.12, PALE)
			end
			if t > 0.4 and c.once("open") then clear(false) end
			streaks(t); images(t)
			light(p.cf.Position + V(-side * 3, 4, 3), 2)
			local e = smooth(seg(t, 0.36, hit))
			cam(eye2 + V(-side * 1, 0.6, -5) * e, look2 + V(0, 0, -7) * e, lerp(62, 58, e), side * lerp(-5, 2, e))
		end)

		-- 3. the third one lands
		model.Parent = FX.Folder
		local last = spots[4]
		CameraRig.Hit(1.6); FX.ImpactFrame(PALE); FX.Shake(2.2)
		FX.Sound("cleave", 1.1, 1.6); FX.Sound("slash", 0.9, 1.5); FX.Sound("sub", 1, 0.9)
		local star = shockStar(c, "ReaperStar", INK, { ROBE, PALE, WHITE }, 14)
		hoop(last + V(0, 0.3, 0), 2, 15, PALE, 0.42); hoop(last + V(0, 0.45, 0), 1.5, 11, ROBE, 0.38); hoop(last + V(0, 0.6, 0), 1, 7, BONE, 0.32)
		FX.Burst(last + mid + V(0, 0, -3), "spark", 14, WHITE, PALE, 40, 1.1, 0.35); FX.Puffs(last + V(0, 0.4, 0), 8, 9, 1.3, DUST, 0.5, 1.4)
		watch(c, function(k, t)
			local T = t - hit
			images(t); streaks(t)
			star(last + mid + V(0, 0.6, -3.4), 7, seg(T, 0, 0.3))
			-- holds the landing, then one last step home while nobody is close enough to see it
			local back = k > 0.66
			if back and c.once("home") then hoop(home + V(0, 0.3, 0), 1, 7, PALE, 0.25) end
			local calm = smooth(seg(k, 0.66, 1))
			face(p, "Open", "Smirk")
			if back then
				p.cf = body(home, 0, S, -0.3 * S * (1 - calm), 0)
				plant(p, 0.42, 0, 0.3 * (1 - calm), 0)
				p.rh, p.lh = hold(REST):Lerp(reach(1.28, -0.3, -0.25), calm), reach(-1.28, -0.3, -0.25)
				p.swords = k < 0.85 and 1 or 0
			else
				stance(4, 1)
			end
			p.squash = Vector3.one
			g.wind, g.squint = 0.2, 0.25
			light(p.cf.Position + V(0, 4, 4), 2 * (1 - k))
			settle(seg(k, 0.12, 0.96), eye2 + V(-side * 1, 0.6, -5), look2 + V(0, 0, -7), 58, side * 2)
		end)
		star()
	end

	------------------------------------------------------------------ R: the moon goes dark
	function scenes.BlackMoonEclipseSlash(c)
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
		local light = backlight(c, "ReaperRim")
		local bolts = storm(c, "ReaperVolt", 8, 10)
		local gust = inked(c, "ReaperGale", INK, INDIGO, 0.7)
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
		FX.Mood(INDIGO, -0.18, 0.35, 0)

		-- 1. the cleaver on his shoulder, and that scowl
		local eye1, look1 = pos + mid + V(2.4, -0.9, -10.6), pos + mid + V(0.9, 1.05, 0)
		run(c, 1.0, function(k, dt, t)
			local glare = smooth(seg(k, 0.45, 0.6))
			face(p, "Open", "Smirk")
			local lean = rad(2 - 3 * glare)
			p.swords = 1
			p.cf = body(pos, 0.08, S, 0.02 * S * sin(t * 5), lean)
			plant(p, 0.52, 0.06, 0, lean)
			p.rh = hold(SHOULDER, FLAT) + V(0, 0.03 * sin(t * 5), 0)
			p.lh = reach(-1.25, -0.55, -0.2)
			g.bendR, g.bendL = V(0.24, -0.25, 0.1), V(-0.16, 0, 0.08)
			g.squint, g.wind, g.aura = 0.15 + 0.6 * glare, 0.4, 0.45 * glare
			breeze(c, dt, 0.05 + 0.05 * sin(t * 9), 0.13 + 0.09 * sin(t * 13))
			gale(pos, 5.8, 0.55 + 0.45 * glare, t)
			light(pos + mid + V(-3, 3, 4.5), 2.6 + 2 * glare)
			if c.once("hush") then FX.Sound("wind", 0.6, 1, 1); FX.Sound("steel", 0.6, 1) end
			if glare > 0.4 and c.once("glare") then
				FX.Sound("sub", 0.9, 1.2); FX.Shake(0.9); hoop(pos + V(0, 0.3, 0), 2, 14, SKY, 0.45)
				spark(g.tip, 2.6, BONE)
			end
			cam(eye1 + V(-0.6, 0.1, 2.3) * smooth(k), look1, lerp(47, 42, k), lerp(-5, -1, k))
		end)

		-- 2. it goes up like a chimney fire, and what steps out of it wears navy
		local flames = inked(c, "ReaperPillar", INK, INDIGO, 0.75)
		local tongues: { any } = {}
		for i = 1, 36 do tongues[i] = { p = solid(flames, "spike", i % 3 == 0 and SKY or i % 3 == 1 and INK or ROYAL), a = i / 36 * pi * 2, r = i % 2 == 0 and 4.7 or 6.2, s = rng:NextNumber(0.7, 1.15) } end
		local function pillar(power: number, t: number)
			local lens = lensFrom(pos + mid)
			local flat = V(lens.X, 0, lens.Z).Unit
			for i, q in tongues do
				local a = q.a + t * 1.6
				local d = V(cos(a), 0, sin(a))
				local behind = smooth(seg(-d:Dot(flat), -0.35, 0.45)) -- never between him and the lens
				local h = power * q.s * lerp(1.3, 21, behind) * (0.8 + 0.3 * math.noise(i * 2.3, t * 8))
				if h < 0.15 then q.p.CFrame = AWAY continue end
				q.p.Size = V(math.min(2.3, 0.7 + h * 0.14), h, 0.9)
				q.p.CFrame = CFrame.lookAt(pos + d * q.r, pos + d * (q.r + 1)) * A(0.06, 0, 0.1 * sin(t * 13 + i)) * CFrame.new(0, h * 0.46, 0)
			end
		end
		local star = shockStar(c, "ReaperStar", INK, { INK, SKY, BONE }, 16)
		local TURN = 0.44
		run(c, 2.2, function(k, dt, t)
			local rise = out(seg(k, 0, 0.16), 2)
			local change = seg(k, TURN, TURN + 0.2)
			local settleIn = smooth(seg(k, TURN + 0.08, TURN + 0.32))
			face(p, k < 0.12 and "Open" or "Open", k > 0.12 and k < TURN + 0.06 and "Open" or "Smirk")
			local lean = rad(lerp(-5, 3, settleIn))
			local hum = V(sin(t * 61), 0, cos(t * 53)) * 0.05 * (1 - settleIn)
			p.cf = body(pos + hum, 0.08, S, lerp(-0.12 * S * rise, 0.02 * S, settleIn), lean)
			plant(p, 0.6, 0.1, 0.12 * rise * (1 - settleIn), lean)
			p.swords = k < TURN + 0.1 and 1 or 0
			g.cleaver, g.katana = 1 - smooth(seg(k, TURN - 0.05, TURN + 0.08)), out(seg(k, TURN + 0.08, TURN + 0.26))
			g.coat = out(seg(k, TURN + 0.02, TURN + 0.34), 2)
			local up = smooth(seg(k, 0, 0.18))
			p.rh = hold(SHOULDER, FLAT):Lerp(hold(OUT_R), up):Lerp(hold(SHOW, V(1, -0.5, 0)), settleIn)
			p.lh = reach(-1.25, -0.55, -0.2):Lerp(reach(0.6, -0.72, -1.08, 0, -40), up * (1 - settleIn)):Lerp(reach(-1.42, -0.5, 0.05), settleIn)
			g.bendR, g.bendL = V(0.05, -0.1, 0), V(-0.1, -0.05, -0.55) * up * (1 - settleIn) + V(-0.12, 0, 0.1) * settleIn
			g.aura, g.coil, g.squint = k < TURN and 1.2 or lerp(1.2, 0.5, settleIn), k < TURN + 0.05 and 1.2 or 0, 0.45
			g.wind = lerp(1.05, 0.5, smooth(seg(k, TURN + 0.2, 1))) + 0.12 * sin(t * 7)
			breeze(c, dt, -0.13, 0.08 * sin(t * 21))
			pillar(rise * (1 - smooth(seg(k, 0.86, 1))) * (1 + 0.35 * sin(change * pi)), t)
			gale(pos, 7, 1 - smooth(seg(k, 0.8, 1)), t * 1.3)
			light(pos + mid + V(3 * sin(t * 2), 3.5, 4.5), 4 + 4 * sin(change * pi))
			if c.once("erupt") then
				FX.Sound("void", 0.65, 1.4, 1); FX.Sound("blastBig", 0.8, 1.4); FX.Shake(2.2)
				shock(pos, 20, 0.5)
				for x = -1, 1, 2 do FX.Puffs(pos + V(x * 6, 0.4, 6), 5, 5, 1.6, BLUEDUST, 0.55, 2) end
			end
			if every(t, dt, 6) then FX.Shake(0.9); hoop(pos + V(0, 0.3, 0), 2, 12, floor(t * 6) % 2 == 0 and ROYAL or INK, 0.36) end
			for i = 1, 5 do
				local a = i * 1.26 + floor(t * 13) * 1.1
				bolts(i, pos + V(cos(a) * 2.4, 0.2, sin(a) * 2.4), pos + V(cos(a) * 7, 0.5 + 2 * abs(sin(a * 3)), sin(a) * 7), 0.6 * (1 - settleIn), 0.9, t)
			end
			if k >= TURN and c.once("turn") then
				CameraRig.Hit(1); FX.Flash(SKY, 0.3, 0.22); FX.Shake(2.4); FX.SpeedLines(0.3, FROST)
				FX.Sound("thunder", 0.6, 1.5); FX.Sound("draw", 0.55, 1.6); FX.Sound("sub", 0.6, 1.3)
				shock(pos, 24, 0.55)
			end
			star(p.cf.Position + V(0, 0, 3.5), 12, k >= TURN and seg(k, TURN, TURN + 0.3) or 1)
			if k > TURN + 0.26 and c.once("ting") then spark(g.tip, 2.8, BONE); FX.Sound("steel", 1.2, 1.2) end
			local a = lerp(-0.95, 0.55, smooth(k))
			local far = lerp(12.5, 10.2, smooth(k)) + 1.6 * sin(k * pi)
			cam(pos + V(sin(a) * far, lerp(1.7, 3.1, k), -cos(a) * far), pos + mid + V(0, lerp(1.1, 0.35, smooth(seg(k, 0.4, 1))), 0), lerp(58, 52, k), lerp(5, -3, k))
		end)
		pillar(0, 0); star()
		for i = 1, 8 do bolts(i) end

		-- 3. both hands, all the way up; the night runs down the blade
		local moonlets: { any } = {}
		for i = 1, 3 do moonlets[i] = crescent(c, "ReaperSpark" .. i, 10) end
		-- behind him the moon comes up blue, and something slides across it
		local corona = inked(c, "ReaperCorona", INK)
		local lune, shade = solid(corona, "tube", ROYAL), solid(corona, "tube", INK)
		local rays: { any } = {}
		for i = 1, 20 do rays[i] = solid(corona, "spike", i % 2 == 0 and INDIGO or ROYAL) end
		local function eclipse(r: number, cover: number, t: number)
			if r < 0.1 then
				lune.CFrame, shade.CFrame = AWAY, AWAY
				for _, q in rays do q.CFrame = AWAY end
				return
			end
			local lens = CameraRig.Override
			local eye = lens and lens.Position or pos + V(0, 4, -20)
			local top = pos + mid + V(0, 6.6, 0)
			local at = top + (top - eye).Unit * 15
			local look = CFrame.lookAt(at, eye)
			lune.Size, lune.CFrame = V(0.4, r * 2, r * 2), look * A(0, pi / 2, 0)
			shade.Size, shade.CFrame = V(0.4, r * 1.74, r * 1.74), look * CFrame.new(r * 1.95 * (1 - cover), r * 0.5 * (1 - cover), -0.5) * A(0, pi / 2, 0)
			if cover < 0.03 then shade.CFrame = AWAY end
			for i, q in rays do
				local len = r * (0.3 + 0.24 * math.noise(i * 3.1, t * 7)) * (0.5 + cover)
				q.Size, q.CFrame = V(r * 0.3, len, 0.3), look * CFrame.new(0, 0, 0.5) * A(0, 0, i / 20 * pi * 2 + t * 0.4) * CFrame.new(0, r * 0.96 + len / 2, 0)
			end
		end
		local eye3, look3 = pos + mid + V(-4.6, -2.7, -12.6), pos + mid + V(0, 3.7, 0)
		run(c, 3.2, function(k, dt, t)
			local up = smooth(seg(k, 0, 0.3))
			local load = smooth(seg(k, 0.25, 0.95))
			face(p, "Open", "Smirk")
			local lean = rad(lerp(3, 9, up))
			p.swords = 0
			p.cf = body(pos + V(sin(t * 67), 0, 0) * 0.05 * load, 0.12 * (1 - up), S, 0.06 * S * up, lean)
			plant(p, 0.6, 0.12, 0, lean)
			eclipse(9.5 * out(seg(k, 0.1, 0.42)), smooth(seg(k, 0.4, 0.92)), t)
			p.rh = hold(SHOW, V(1, -0.5, 0)):Lerp(hold(RAISE, V(0.9, 0, -0.5)), up) + V(0.2, 0, -0.5) * sin(up * pi)
			p.lh = second(p.rh, smooth(seg(k, 0.14, 0.34)), reach(-1.42, -0.5, 0.05))
			g.bendR, g.bendL = V(0.32, -0.02, -0.1) * up, V(-0.32, -0.02, -0.1) * up
			g.katana, g.coat, g.cleaver = 1, 1, 0
			g.aura, g.coil, g.squint = 0.5 + 1.1 * load, 1.5 * load, 0.4
			g.wind = 0.6 + 0.35 * load + 0.1 * sin(t * 9)
			breeze(c, dt, -0.1 * load, 0.09 * sin(t * 17))
			gale(pos, 6.6, 0.5 + 0.5 * load, t * 1.4)
			light(p.cf.Position + V(3, 3.5, 4.5), 3 + 3 * load)
			if c.once("lift") then FX.Sound("swing", 0.7, 1.2); FX.Sound("charge", 0.6, 1.4, 1) end
			if k > 0.25 and c.once("rays") then FX.SpeedLines(0.75, SKY); FX.Sound("void", 0.8, 1.2, 0.8) end
			for i, moon in moonlets do -- small moons spiral in and are swallowed by the edge
				local x = ((k - 0.22) * 2.6 + i / 3) % 1
				if k < 0.24 or k > 0.93 then moon() continue end
				local a = i * 2.1 + x * 4.6
				local far = 6.5 * (1 - x ^ 1.5) + 0.3
				local at = g.root:Lerp(g.tip, 0.35 + 0.2 * i) + V(cos(a) * far, sin(a * 1.3) * far * 0.35, sin(a) * far * 0.6)
				moon(CFrame.lookAt(at, at + V(-sin(a), -0.1, cos(a))) * A(0, 0, 0.9), lerp(2, 0.8, x), 1.1 * sin(min01(x * 1.05) * pi) ^ 0.5, 1.2)
				if x > 0.94 and every(t, dt, 30) then spark(g.root:Lerp(g.tip, 0.35 + 0.2 * i), 1.6, FROST) end
			end
			for i = 1, 8 do -- ink-black lightning finds the point
				if load < 0.1 or i > 5 then bolts(i) continue end
				local a = i * 0.785 + floor(t * 12) * 0.9
				local to = g.root:Lerp(g.tip, 0.3 + 0.7 * ((i * 0.37) % 1))
				bolts(i, to + V(cos(a) * 6, 1.5 + 3 * abs(sin(a * 2)), sin(a) * 3.5 + 1), to, 0.5 * load, 1, t)
			end
			if every(t, dt, 8) then FX.Shake(0.4 + load); hoop(pos + V(0, 0.3, 0), 9, 2, floor(t * 8) % 2 == 0 and SKY or INK, 0.3) end
			cam(eye3 + V(1.2, 0.3, 1.6) * smooth(k), look3, lerp(64, 60, k), lerp(-4, 4, k))
		end)
		eclipse(0, 0, 0)
		for _, moon in moonlets do moon() end
		for i = 1, 8 do bolts(i) end
		gale(nil, 1, 0, 0)
		clear(false)

		-- 4. down
		FX.Mood(INDIGO, -0.12, 0.15, 0)
		local a0, b0 = V(G.X, FLOOR, G.Z - 3), V(BOSS.X, FLOOR, BOSS.Z + 4)
		local along = (b0 - a0).Unit
		local across = V(-along.Z, 0, along.X)
		local moon = crescent(c, "ReaperEclipse", 48)
		local split, road = trench(c, a0, b0), slabs(c, a0, b0, 5.5, 34)
		local ink = inked(c, "ReaperArc", INK, SKY, 0.75)
		local arc, wakes = ribbon(ink, 24, ARC), { ribbon(ink, 16, WIND), ribbon(ink, 16, WIND), ribbon(ink, 16, WIND) }
		local flip = G.X > 0 and -1 or 1
		local eye4, look4 = G + V(flip * 6, 3.4, 11.5), G + V(flip * -0.6, 6.8, -10)
		local eye4b, look4b = V(clamp(G.X + flip * 13, -30, 30), FLOOR + 12, G.Z + 14), V(G.X * 0.4, FLOOR + 7, G.Z - 20)
		local function wave(u: number, r: number, w: number)
			local at = a0:Lerp(b0, u) + V(0, 9.4, 0)
			moon(CFrame.lookAt(at, at + along) * A(0, 0, flip * 1.12) * A(1.1, 0, 0), r, w, 1.25)
		end
		local function trail(tail: number, head: number, w: number)
			for i, draw in wakes do
				draw(function(u: number): Vector3 return a0:Lerp(b0, u) + across * ((i - 2) * 3.4 + 0.4 * sin(u * 17 + i)) + V(0, ({ 3.2, 14, 7 })[i], 0) end, tail, head, w, 1.7)
			end
		end
		local swing: CFrame? = nil
		run(c, hit, function(k, dt, t)
			local cut = inn(seg(k, 0.1, 0.36), 1.6)
			local sink = smooth(seg(k, 0.24, 0.42))
			face(p, "Open", "Open")
			local lean = rad(lerp(11, -20, cut))
			p.swords = 0
			p.cf = body(pos + V(0, 0, -1.6 * cut), 0, S, lerp(0.1, -0.46, sink) * S, lean)
			plant(p, 0.64, 0.62 * sink, 0.46 * sink, lean)
			p.rh = cut > 0 and slashHold(RAISE, DOWN, cut) or hold(RAISE, V(0.4, 0, -1))
			p.lh = second(p.rh, 1, p.rh)
			g.bendR, g.bendL = V(0.32, -0.02, -0.1) * (1 - 0.5 * cut), V(-0.32, -0.02, -0.1) * (1 - 0.5 * cut)
			g.aura, g.coil, g.wind = 1.6 - 0.8 * sink, 1.5 * (1 - cut), 0.62
			breeze(c, dt, 0.14, 0.05 * sin(t * 23))
			light(p.cf.Position + V(-flip * 4, 5, 5), 4)
			if cut > 0 and c.once("cut") then
				swing = CFrame.new(p.cf.Position)
				FX.Sound("cleave", 0.6, 1.9); FX.Sound("lunge", 0.5, 1.5); FX.SpeedLines(hit - t + 0.08, FROST)
			end
			if swing then
				local tail = smooth(seg(k, 0.36, 0.72))
				arc(tipLine(swing, S * 1.15, RAISE, DOWN, 2.9), tail, math.max(cut, 0.02), 3.6 * (1 - 0.6 * tail), 1.15)
			end
			local u = seg(k, 0.32, 1) ^ 1.25
			if k > 0.32 then
				if c.once("roar") then
					FX.Sound("blastBig", 0.7, 1.7); FX.Sound("void", 0.5, 1.5, 0.8); FX.Shake(2.6)
					shock(pos + V(0, 0, -3), 18, 0.42)
					for x = -1, 1, 2 do FX.Puffs(pos + V(x * 4, 0.5, -1), 5, 6, 1.7, BLUEDUST, 0.55, 2) end
				end
				local grown = out(seg(k, 0.32, 0.55))
				wave(u, lerp(5, 11, grown), lerp(2.5, 6.4, grown))
				trail(math.max(0, u - 0.5), u, 0.8)
				split(u, 4.4); road(u, min01(0.4 + u))
				for i = 1, 5 do
					local n = floor(t * 14) + i * 5
					local m = clamp(u - 0.03 - 0.25 * ((n * 0.618) % 1), 0, 1)
					local d = (i % 2 == 0 and 1 or -1) * across
					local o = a0:Lerp(b0, m)
					bolts(i, o + d * 2 + V(0, 1 + i, 0), o + d * (7 + 4 * abs(math.noise(n * 1.3))) + V(0, 0.4 + i % 3 * 2, 0), 0.6, 1.3, t)
				end
				if every(t, dt, 18) then
					local at = a0:Lerp(b0, u)
					for s = -1, 1, 2 do FX.Puffs(at + across * s * 6 + V(0, 0.6, 0), 2, 4, 1.3, BLUEDUST, 0.5, 2.4) end
					FX.Burst(at + V(0, 5, 0), "spark", 6, FROST, ROYAL, 30, 1.3, 0.35); FX.Shake(2.2)
				end
			end
			local e = smooth(seg(k, 0.3, 0.95))
			cam(eye4:Lerp(eye4b, e), look4:Lerp(look4b, e), lerp(60, 66, e), flip * lerp(6, -2, e))
		end)

		-- 5. the road lies open from end to end
		CameraRig.Hit(1.9); FX.ImpactFrame(SKY); FX.Shake(3)
		FX.Sound("blastBig", 0.55, 1.9); FX.Sound("cleave", 0.6, 1.7); FX.Sound("sub", 0.5, 1.6); FX.Sound("rock", 0.7, 1.3)
		for i = 1, 3 do shock(a0:Lerp(b0, i * 0.3 + 0.1), 14 + i * 3, 0.45 + i * 0.06) end
		FX.Burst(b0 + V(0, 8, 0), "spark", 15, FROST, ROYAL, 60, 1.7, 0.5)
		local chunks = rubble(c, "ReaperRubble", 36, function(i: number): (Vector3, Vector3)
			local s = i % 2 == 0 and 1 or -1
			return a0:Lerp(b0, clamp(i / 37 + rng:NextNumber(-0.02, 0.02), 0, 1)) + across * s * 1.5 + V(0, 0.5, 0), across * s * rng:NextNumber(4, 15) + V(0, rng:NextNumber(12, 26), 0) + along * rng:NextNumber(-3, 5)
		end)
		local eye5, look5 = V(G.X * 0.4 + flip * 4, FLOOR + 32, G.Z + 25), V(0, FLOOR + 2, -5)
		watch(c, function(_, t)
			local T = t - hit
			local gone = seg(T, 0, 0.42)
			if gone < 1 then wave(1 + 0.12 * gone, 11 + 5 * out(gone), 6.4 * (1 - gone ^ 1.5)) else moon() end
			trail(lerp(0.5, 1, seg(T, 0, 0.35)), 1, 0.8 * (1 - seg(T, 0, 0.35)))
			arc()
			local shut = 1 - smooth(seg(T, 0.55, 0.98))
			split(1, 4.8 * shut); road(1, shut)
			star(b0 + V(0, 8, 4), 15, seg(T, 0, 0.44)); chunks(T)
			for i = 1, 8 do
				if T > 0.6 then bolts(i) continue end
				local n = floor(t * 13) + i * 5
				local o = a0:Lerp(b0, (n * 0.618) % 1)
				local d = (i % 2 == 0 and 1 or -1) * across
				bolts(i, o + V(0, 0.4, 0), o + d * (4 + 6 * abs(math.noise(n * 1.7))) + V(0, 1 + i % 3 * 2, 0), 1.1 * (1 - T / 0.62), 1.5, t)
			end
			if T < 0.5 and c.once("ash" .. floor(T * 14)) then
				local at = a0:Lerp(b0, (floor(T * 14) * 0.382 + 0.1) % 1)
				FX.Puffs(at + across * (floor(T * 14) % 2 == 0 and 7 or -7) + V(0, 0.6, 0), 4, 5, 1.7, BLUEDUST, 0.6, 3); FX.Burst(at + V(0, 2, 0), "spark", 5, FROST, INDIGO, 16, 1, 0.45, V(0, 8, 0))
				FX.Shake(1.8 * (1 - T))
			end
			-- the coat burns off on the way back to the ball
			local hop = smooth(seg(T, 0.4, 0.88))
			p.scale = lerp(S, small, hop)
			face(p, "Open", hop > 0.3 and "Smirk" or "Open")
			local lean = rad(-20 * (1 - hop))
			p.cf = body((pos + V(0, 0, -1.6)):Lerp(home, hop), 0, p.scale, -0.46 * S * (1 - hop) + 2.2 * sin(hop * pi), lean)
			plant(p, lerp(0.64, 0.42, hop), 0.62 * (1 - hop), 0.46 * (1 - hop), lean)
			p.squash = Vector3.one
			g.coat, g.katana = 1 - smooth(seg(T, 0.6, 0.92)), 1 - smooth(seg(T, 0.72, 0.94))
			if T > 0.7 and c.once("fold") then FX.Burst(p.cf.Position, "spark", 12, FROST, INDIGO, 18, 0.9, 0.35) end
			p.swords = 0
			p.rh = hold(DOWN):Lerp(hold(LOW_R), smooth(seg(T, 0.36, 0.62))):Lerp(reach(1.28, -0.3, -0.25), smooth(seg(T, 0.9, 1.1)))
			p.lh = second(p.rh, 1 - smooth(seg(T, 0.3, 0.55)), reach(-1.28, -0.3, -0.25))
			g.bendR, g.bendL = Vector3.zero, Vector3.zero
			g.aura, g.coil, g.wind, g.squint = 0.8 * (1 - seg(T, 0.1, 0.6)), 0, lerp(1, 0.15, hop), 0.25
			light(p.cf.Position + V(0, 4, 5), 3 * (1 - seg(T, 0, 0.6)))
			local rise = smooth(seg(T, 0.04, 0.5))
			settle(seg(T, 0.44, last - hit - 0.03), eye4b:Lerp(eye5, rise), look4b:Lerp(look5, rise), lerp(66, 62, rise), flip * -2 * (1 - rise))
		end)
		moon(); split(); road(); star(); chunks()
	end

	return scenes
end
