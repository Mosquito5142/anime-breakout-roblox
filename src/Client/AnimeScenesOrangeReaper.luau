--!strict
-- Soul Wardens. The Orange Spike Soul Reaper: CrescentMoonWave, TripleBlinkDash and BlackMoonEclipseSlash.
-- Deep indigo energy with a sky-blue edge, painted in flat layers with an ink outline: SmoothPlastic only.
-- In the R his hand wipes a half-mask onto his face, a black chained katana grows out of the haze and a tattered long coat
-- unrolls from his shoulders. The moons and the mask themselves come from ReaperFX, which the street uses too.
-- AnimeScenes hands over its kit and merges what this returns.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local ReaperFX = require(script.Parent:WaitForChild("ReaperFX"))
local Awakening = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Awakening"))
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
local COAT, FOLD, LINING, SLEEVE = hex("15121F"), hex("262034"), hex("8E1426"), hex("26335A")
local STEEL, GUARD, EDGE = hex("1B1924"), hex("4A4356"), hex("E0203A")
local CRIMSON = ReaperFX.Crimson
local SHAKE = 1.3 -- none of his scenes shakes the picture harder than this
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
	local VOLT_RED: Tones, COIL_RED: Tones = { { CRIMSON, 1.25 }, { INK, 0.8 } }, { { INK, 1.2 }, { CRIMSON, 0.62 } }
	local COIL: Tones = { { INK, 1.2 }, { SKY, 0.62 } }
	local SMEAR: Tones, ARC_RED: Tones = { { hex("14060C"), 1 }, { CRIMSON, 0.6 } }, { { CRIMSON, 1 }, { hex("0C0A20"), 0.72 }, { BONE, 0.14 } }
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
	local function storm(c: any, name: string, count: number, n: number, red: boolean?): (number, Vector3?, Vector3?, number?, number?, number?, number?) -> ()
		local rim, heart = inked(c, name, INK), inked(c, name .. "Heart", nil, FROST, 0.1)
		local list: { any } = {}
		for i = 1, count do list[i] = { skin = ribbon(rim, n, red and VOLT_RED or VOLT, tapered), heart = ribbon(heart, n, VOLT_HEART, tapered, 2) } end
		return function(i: number, a: Vector3?, b: Vector3?, w: number?, wild: number?, t: number?, head: number?)
			local q = list[i]
			if not a or not b or not w or not wild or not t then q.skin(); q.heart(); return end
			local line = jag(a, b, wild, i, t, n)
			q.skin(line, 0, head or 1, w); q.heart(line, 0, head or 1, w)
		end
	end
	local function shock(at: Vector3, r: number, t: number, red: boolean?) -- three flat rings, dark between the bright ones
		hoop(at + V(0, 0.3, 0), r * 0.12, r, INDIGO, t); hoop(at + V(0, 0.45, 0), r * 0.08, r * 0.8, INK, t * 0.92); hoop(at + V(0, 0.6, 0), r * 0.05, r * 0.6, red and CRIMSON or ROYAL, t * 0.85)
	end

	-- what it leaves in the asphalt: a jagged black trench with light at the bottom
	local function trench(c: any, a: Vector3, b: Vector3, glow: Color3): (number?, number?) -> ()
		local m = inked(c, "ReaperTrench")
		local N = 26
		local dir = (b - a).Unit
		local across = V(-dir.Z, 0, dir.X)
		local pts: { Vector3 } = {}
		for i = 0, N do pts[i + 1] = a:Lerp(b, i / N) + across * ((i % 2 == 0 and 1 or -1) * rng:NextNumber(0.25, 1.1)) end
		local rows: { any } = {}
		for i = 1, N do rows[i] = { solid(m, "box", INK), solid(m, "box", glow) } end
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
	local function crescent(c: any, name: string, n: number, tones: ReaperFX.Tones): (CFrame?, number?, number?, number?) -> ()
		local draw, drop = ReaperFX.MakeCrescent(name, n, tones)
		keep(c, { Destroy = drop })
		return draw
	end
	-- what the caster's own awakening gives, so that the picture shows as many steps and as wide a moon as the street gets
	local function modsOf(c: any): any
		return c.data.Awaken and Awakening.GetMods(c.data.AwakenHero or "", c.data.Awaken) or {}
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
	local function gear(c: any, red: boolean?): any
		local rig, p0 = c.rig, c.pose
		local self = {
			bendR = Vector3.zero, bendL = Vector3.zero, squint = 0.25, scowl = true, wind = 0.1, aura = 0, coil = 0,
			coat = 0, katana = 0, cleaver = 1, pace = 1, after = nil :: ((any) -> ())?, tip = V(0, -120, 0), root = V(0, -120, 0),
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
		local rim = inked(c, "ReaperEdge", INK, red and CRIMSON or SKY, 0.75)
		local fire = red and CRIMSON or ROYAL
		local halo = { flat = solid(rim, "box", fire), tip = solid(rim, "spike", fire) }
		local licks: { any } = {}
		for i = 1, 9 do licks[i] = solid(rim, "spike", i % 3 == 0 and INK or fire) end
		local coils = { ribbon(rim, 16, red and COIL_RED or COIL, tapered), ribbon(rim, 16, red and COIL_RED or COIL, tapered) }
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
			if self.after then self.after(r) end
			local p = r.drawn or p0
			local z, now = p.scale, os.clock()
			local dt = clamp(now - last, 1 / 480, 1 / 20)
			last = now
			clock += dt * (0.55 + self.wind) * self.pace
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
			if rig.gone then return end -- the ball went away in the middle of the scene, and he with it
			rig.model.Parent = FX.Folder
			rig:_show("ArmR", true); rig:_show("ArmL", true); rig:_show("Stow", true); rig:_show("Hat", true)
		end })
		return self
	end
	-- light on his back, so navy cloth keeps an edge against the night
	local function backlight(c: any, name: string, tint: Color3?): (Vector3, number) -> ()
		local q = keep(c, solid(FX.Folder, "box", INK))
		q.Name, q.Transparency, q.Size, q.CFrame = name, 1, V(0.2, 0.2, 0.2), CFrame.new(c.pos + V(0, 5, 4))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = tint or hex("9AD4FF"), 18, 0, false, q
		return function(at: Vector3, power: number) q.CFrame, l.Brightness = CFrame.new(at), math.min(power, 2.2) * 0.4 end
	end

	------------------------------------------------------------------ Q: off the shoulder, down to the hip, and up through the street
	-- A moon flying from a to b, tipped towards whoever watches from `side`: its edge goes first, its horns and tongues follow
	local function flight(a: Vector3, b: Vector3, side: number, tip: number): (number) -> CFrame
		local way = CFrame.lookAt(a, b).Rotation * A(0, 0, -side * tip)
		return function(u: number): CFrame return CFrame.new(a:Lerp(b, u)) * way end
	end
	function scenes.CrescentMoonWave(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 20, 0, 30)
		CameraRig.Cap = SHAKE
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local mods = modsOf(c)
		local big = (mods.WaveWidth or 5) / 5
		local g = gear(c)
		local light = backlight(c, "ReaperRim")
		local clear = clearing(c, pos.Z - 24)
		clear(true)
		p.bladeR = CFrame.new()
		local moon, ink = crescent(c, "ReaperMoon", 32, ReaperFX.Moon), inked(c, "ReaperArc", INK, SKY, 0.75)
		local arc = ribbon(ink, 24, ARC)
		local wakes = { ribbon(ink, 14, WIND), ribbon(ink, 14, WIND) }
		FX.Mood(INDIGO, -0.08, 0.35, 0)

		-- 1. the weight comes down off the shoulder, both hands close on the grip, and the blade begins to burn
		local COIL_UP = 0.66
		local eye1, look1 = pos + mid + V(4.8, -0.7, -10.8), pos + mid + V(0.9, 0.25, 0)
		run(c, COIL_UP, function(k, dt, t)
			local drop = smooth(seg(k, 0.12, 0.6))
			face(p, "Open", "Smirk")
			local lean = rad(-3 - 11 * drop)
			p.swords = 1
			p.cf = body(pos, lerp(0.05, -0.55, drop), S, -0.42 * S * drop, lean)
			plant(p, 0.46 + 0.2 * drop, 0.42 * drop, 0.42 * drop, lean)
			p.rh = hold(SHOULDER, FLAT):Lerp(hold(HIP), drop) + V(0.3, 0, -0.1) * sin(drop * pi)
			p.lh = second(p.rh, 0, reach(-1.2, -0.35, -0.65))
			g.bendR, g.bendL = V(0.2, -0.22, 0.1), V(-0.2, -0.15, 0)
			g.aura, g.squint, g.wind = 1.25 * smooth(seg(k, 0.3, 0.9)), 0.55 * drop + 0.2, 0.3
			g.coil = 1.35 * smooth(seg(k, 0.4, 0.95))
			breeze(c, dt, 0.03 + 0.05 * drop, 0.05 * sin(t * 14))
			light(pos + mid + V(-2.5, 3, 4.5), 2.2)
			if c.once("in") then FX.Sound("steel", 0.7, 1); FX.Sound("charge", 0.8, 1) end
			if drop > 0.75 and c.once("set") then
				FX.Sound("land", 0.8, 0.9); FX.Shake(0.5); FX.Puffs(pos + V(1.5, 0.3, 2.5), 5, 3.5, 0.9, DUST, 0.45, 1)
			end
			if k > 0.4 and every(t, dt, 12) then hoop(pos + V(0, 0.25, 0), 6, 1.5, floor(t * 12) % 2 == 0 and ROYAL or INK, 0.26) end
			if k > 0.88 and c.once("ting") then spark(g.tip, 2.2, FROST); FX.Sound("steel", 1.5, 0.9) end
			cam(eye1 + V(-0.6, 0, 1.7) * smooth(k), look1, lerp(48, 42, k), lerp(-5, -1, k))
		end)

		-- 2. up through it. The lens swings out over the lane, so that the moon crosses the picture edge first
		local from, to = V(pos.X, pos.Y + 3.4, pos.Z - 4), V(BOSS.X, FLOOR + 5, BOSS.Z + 5)
		local CUT0, CUT1, GO = COIL_UP + 0.05, COIL_UP + 0.22, COIL_UP + 0.17
		local side = pos.X > 0 and -1 or 1
		local eye2, look2 = pos + V(side * 7.5, 4.2, 8.5), pos + V(side * -0.4, 3.9, -6)
		local eye3 = V(clamp(pos.X + side * 21, -33, 33), FLOOR + 16, lerp(pos.Z, to.Z, 0.42) + 7)
		local on = flight(from, to, side, 0.72)
		local split = trench(c, V(from.X, FLOOR, from.Z), V(to.X, FLOOR, to.Z), ROYAL)
		local frame: CFrame? = nil
		local eyeNow, lookNow = eye2, look2
		local function trail(tail: number, head: number, w: number)
			for i, draw in wakes do
				draw(function(u: number): Vector3 return from:Lerp(to, u) + V((i == 1 and 2.6 or -2.6) + 0.3 * sin(u * 19 + i), i == 1 and -1.6 * side or 1.6 * side, 0) end, tail, head, w, 1.7)
			end
		end
		run(c, hit, function(_, dt, t)
			local s = smooth(seg(t, CUT0, CUT1))
			face(p, "Open", s > 0 and "Open" or "Smirk")
			local lean = rad(lerp(-14, 9, s))
			p.swords = 1
			p.cf = body(pos + V(0, 0, -1.4 * s), lerp(-0.62, 0.55, s), S, lerp(-0.42, 0.16, s) * S, lean)
			plant(p, 0.66, lerp(0.42, -0.35, s), lerp(0.42, 0.02, s), lean)
			p.rh = (s > 0 and slashHold(HIP, UP_L, s) or hold(HIP)):Lerp(hold(THROUGH, V(0, 0.3, 1)), smooth(seg(t, CUT1 + 0.02, CUT1 + 0.24)))
			p.lh = second(p.rh, smooth(seg(t, CUT0 - 0.05, CUT0 + 0.03)), reach(-1.2, -0.35, -0.65))
			g.bendR, g.bendL = V(0.25, -0.2, -0.1) * (1 - s), V(-0.3, -0.15, -0.25)
			g.aura, g.coil, g.squint = 1.25 - 0.6 * seg(t, GO + 0.1, hit), 1.35 * (1 - s), 0.3
			breeze(c, dt, 0.09, -0.12 * (1 - s))
			light(pos + mid + V(-side * 4, 4, -5), 2.4)
			if s > 0 and c.once("cut") then
				frame = CFrame.new(pos + mid) * A(rad(-3), 0, 0)
				FX.Sound("swing", 0.6, 1.4); FX.Sound("slash", 0.8, 1.6); FX.Shake(1); FX.SpeedLines(0.22, PALE)
			end
			if frame then
				local tail = smooth(seg(t, GO, GO + 0.28))
				arc(tipLine(frame, S, HIP, UP_L, 2.6), tail, math.max(s, 0.02), 2.3 * (1 - 0.6 * tail), 1.2)
			end
			local u = seg(t, GO, hit) ^ 1.15
			if t >= GO then
				if c.once("go") then
					clear(false)
					FX.Sound("energyBlast", 0.8, 1.2); FX.Shake(1.2)
					hoop(CFrame.lookAt(from, to) * A(pi / 2, 0, 0), 0.8, 8, SKY, 0.3, INK, true)
					for x = -1, 1, 2 do FX.Puffs(pos + V(x * 3.2, 0.4, -1.5), 3, 4.5, 1.1, DUST, 0.45, 1.3) end
				end
				local grown = out(seg(u, 0, 0.22))
				moon(on(u), 5.6 * big * lerp(0.6, 1, grown), 3.5 * big * lerp(0.5, 1, grown), 1.25)
				trail(math.max(0, u - 0.34), math.max(0, u - 0.05), 0.42)
				split(u, 1.5 * big)
				if every(t, dt, 22) then -- it carves the road on its way
					local at = from:Lerp(to, u)
					FX.Burst(V(at.X, FLOOR + 0.6, at.Z + 1), "spark", 8, FROST, SKY, 26, 1, 0.35, V(0, -30, 0))
					for x = -1, 1, 2 do FX.Puffs(V(at.X + x * 2.4, FLOOR + 0.5, at.Z + 2), 1, 2.6, 1, DUST, 0.4, 1.8) end
				end
			end
			local e = smooth(seg(t, CUT1, GO + 0.3))
			eyeNow, lookNow = eye2:Lerp(eye3, e), look2:Lerp(from:Lerp(to, math.min(1, 0.1 + u * 0.9)) + V(0, -1, -1), e)
			cam(eyeNow, lookNow, lerp(58, 52, e), side * lerp(-5, 2, e))
		end)

		-- 3. it arrives
		CameraRig.Hit(1.6); FX.ImpactFrame(SKY); FX.Shake(1.3)
		FX.Sound("cleave", 0.85, 1.6); FX.Sound("blast", 0.8, 1.2); FX.Sound("sub", 0.8, 1)
		local star = shockStar(c, "ReaperStar", INK, { INK, SKY, BONE }, 14)
		local under = V(to.X, FLOOR, to.Z)
		shock(under, 14, 0.42)
		FX.Burst(to + V(0, 2, 1), "spark", 15, FROST, ROYAL, 42, 1.3, 0.42); FX.Puffs(under + V(0, 0.5, 0), 8, 9, 1.5, BLUEDUST, 0.45, 1.8)
		local chunks = rubble(c, "ReaperRubble", 10, function(): (Vector3, Vector3)
			local a = rng:NextNumber(0, pi * 2)
			return under + V(0, 0.4, 0), V(cos(a) * 12, rng:NextNumber(9, 17), sin(a) * 12)
		end)
		local eye4, look4 = eyeNow, lookNow
		watch(c, function(k, t)
			local T = t - hit
			local x = seg(T, 0, 0.14)
			if x < 1 then moon(on(1 + 0.04 * x), (5.6 + 1.6 * x) * big, 3.5 * big * (1 - x), 1.25) else moon() end
			trail(lerp(0.62, 1, seg(T, 0, 0.2)), 1, 0.42 * (1 - seg(T, 0, 0.2)))
			split(1, 1.5 * big * (1 - smooth(seg(T, 0.05, 0.36))))
			arc()
			star(to + V(0, 3, 3), 9, seg(T, 0, 0.34)); chunks(T)
			local calm = smooth(seg(k, 0.12, 0.85))
			if T > 0.04 and T < 0.26 and every(t, 1 / 60, 24) then FX.Burst(g.tip:Lerp(g.root, rng:NextNumber(0, 0.6)), "spark", 3, FROST, ROYAL, 9, 0.7, 0.35) end
			face(p, "Open", "Smirk")
			local lean = rad(9 * (1 - calm))
			p.squash = Vector3.one
			p.cf = body((pos + V(0, 0, -1.4)):Lerp(home, calm), 0.55 * (1 - calm), S, 0.16 * S * (1 - calm), lean)
			plant(p, lerp(0.66, 0.42, calm), -0.35 * (1 - calm), 0, lean)
			local down = smooth(seg(k, 0.1, 0.55))
			p.swords = k < 0.86 and 1 or 0
			p.rh = (hold(THROUGH, V(0, 0.3, 1)):Lerp(hold(SHOULDER, FLAT), down) + V(0, 0, -0.5) * sin(down * pi)):Lerp(reach(1.28, -0.3, -0.25), smooth(seg(k, 0.84, 1)))
			p.lh = second(p.rh, 1 - smooth(seg(k, 0, 0.3)), reach(-1.28, -0.3, -0.25))
			g.bendR, g.bendL = V(0.2, -0.22, 0.1) * down * (1 - seg(k, 0.8, 1)), V(-0.3, -0.15, -0.25) * (1 - down)
			g.aura, g.coil, g.wind = 0.6 * (1 - smooth(seg(k, 0, 0.6))), 0, 0.1
			light(pos + mid + V(0, 4, 4), 2 * (1 - calm))
			settle(seg(k, 0.14, 0.96), eye4, look4, 52, side * 2)
		end)
		star(); chunks(); split()
	end

	------------------------------------------------------------------ E: he is not where you look
	-- what stays in the air where he stood: his own silhouette, white skin and indigo cloth, frozen mid-stance
	-- cut out of him beforehand and kept out of sight, so the meshes are there when the picture is taken
	local function afterimage(c: any, name: string): (() -> (), (number, Vector3) -> ())
		local m = inked(c, name, SKY, WHITE, 0.88)
		local list: { any } = {}
		for _, d in c.rig.model:GetChildren() do
			if d:IsA("BasePart") and not d.Name:match("^Flame") and not d.Name:match("^Mouth") and not d.Name:match("^Point") then
				local q = d:Clone()
				local pale = d.Name == "Hair" or d.Name == "Cap" or d.Name:match("^Hand") or d.Name:match("^Blade")
				if q:IsA("MeshPart") then q.TextureID = "" end
				q.Color, q.Transparency, q.CastShadow, q.CFrame = pale and WHITE or d.Name:match("^Eyes") and INK or ROYAL, 0, false, AWAY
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
			hl.OutlineTransparency, hl.FillTransparency = smooth(seg(k, 0.35, 0.95)), lerp(0.88, 1, k)
			local thin = 0.3 * smooth(seg(os.clock() - born, 0.5, 0.9)) -- solid while the ink is wet (outlines skip glassy parts), then see-through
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
		pos = stand(c, 18, 8, 31)
		CameraRig.Cap = SHAKE
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local n = modsOf(c).Blinks or 3 -- the awakened hand takes one more step
		local g = gear(c)
		local light = backlight(c, "ReaperRim")
		local clear = clearing(c, pos.Z - 34)
		clear(true)
		p.bladeR = CFrame.new()
		local side = pos.X > 0 and -1 or 1
		-- a zigzag down the street: out to one side, across to the other, and in at the boss
		local spots: { Vector3 }, head: { number } = { pos }, { 0 }
		for i = 1, n do
			local x = i == n and pos.X * 0.55 or clamp(pos.X + (i % 2 == 1 and -side or side) * 9, -25, 25)
			local z = pos.Z - 27 * i / n
			spots[i + 1] = V(x, ground(x, z), z)
			local d = spots[i + 1] - spots[i]
			head[i + 1] = i == n and 0 or math.atan2(-d.X, -d.Z)
		end
		local beat = (hit - 0.5) / n
		local LAND: { number }, LEAVE: { number } = {}, {}
		for i = 1, n do
			LAND[i] = hit - (n - i) * beat
			LEAVE[i] = LAND[i] - beat * 0.42
		end
		local ink = inked(c, "ReaperWind", ROBE)
		local lines: { any } = {}
		for i = 1, 5 do lines[i] = ribbon(ink, 10, WIND) end
		local shoot: { any }, ghosts: { any } = {}, {}
		for i = 1, n do shoot[i], ghosts[i] = afterimage(c, "ReaperGhost" .. i) end
		local cyan, red = crescent(c, "ReaperCross", 18, ReaperFX.Moon), crescent(c, "ReaperCrossRed", 18, ReaperFX.Eclipse)
		FX.Mood(hex("9FB0D8"), -0.1, 0.25, 0)

		-- how each stop is held: coiled, then cuts from left and right in turn, and the last one up through the middle
		local function stance(i: number, k: number)
			p.swords = 1
			if i <= 1 then
				local lean = rad(-24 * k)
				p.cf = body(spots[1], head[2] * 0.5 * k, S, -0.52 * S * k, lean)
				plant(p, 0.42 + 0.16 * k, 0.72 * k, 0.52 * k, lean)
				p.rh = hold(REST):Lerp(hold(BACK), k)
				p.lh = reach(-1.28, -0.3, -0.25):Lerp(reach(-0.72, -1.05, -1.05), k) -- fingertips on the asphalt
				g.bendR, g.bendL = V(0.15, 0.1, 0.1) * k, V(-0.2, 0, 0) * k
			else
				local last, left = i == n + 1, i % 2 == 0
				local a: Hold, b: Hold = left and BACK or LEFT, left and LEFT or OUT_R
				if last then a, b = BACK, UP_L end
				local lean = rad(last and -12 or -22)
				p.cf = body(spots[i] + V(0, not last and 0.9 or 0, 0), head[i] + (left and 0.5 or -0.45) * k, S, (last and -0.42 or -0.3) * S, lean)
				plant(p, 0.62, left and 0.6 or -0.6, last and 0.42 or 0.3, lean)
				p.rh, p.lh = slashHold(a, b, k), reach(-1.25, -0.1, 0.45)
				g.bendR, g.bendL = Vector3.zero, V(-0.12, 0, 0.1)
			end
		end

		-- 1. down on his fingertips; the air snaps round his sandals
		local eye1, look1 = pos + mid + V(-4.6, -1.7, -8.6), pos + mid + V(0.2, -0.45, 0)
		local GONE = LEAVE[1]
		run(c, GONE - 0.12, function(k, dt, t)
			local e = out(seg(k, 0, 0.6))
			face(p, "Open", "Smirk")
			stance(1, e)
			g.squint, g.wind, g.aura = 0.3 + 0.4 * e, 0.4, 0.7 * smooth(seg(k, 0.4, 0.9))
			breeze(c, dt, 0.08, 0.05 * sin(t * 17))
			light(pos + mid + V(2.5, 3, 4), 2)
			if c.once("in") then FX.Sound("wind", 1.5, 0.9, 0.4); FX.Sound("charge", 1.5, 0.7) end
			for i = 1, 3 do
				if k > 0.15 + i * 0.2 and c.once("snap" .. i) then
					hoop(pos + V(i == 2 and -0.9 or 0.9, 0.2 + i * 0.12, 0), 4.2, 1, i == 2 and ROYAL or PALE, 0.2, nil, true)
					FX.Sound("tick", 1.1 + i * 0.25, 0.9)
				end
			end
			cam(eye1 + V(0.5, 0.1, 1.2) * k, look1, lerp(50, 44, k), lerp(6, 2, k))
		end)

		-- 2. gone. and there. and there. and there
		local eye2, look2 = V(clamp(pos.X * 0.5 + side * 15, -33, 33), FLOOR + 19, pos.Z + 9), V(pos.X * 0.85, FLOOR + 1, pos.Z - 11)
		local eye3, look3 = eye2 + V(-side * 3, 0.5, -9), look2 + V(0, 0.5, -10)
		local model = c.rig.model
		local function streaks(t: number)
			for i, draw in lines do
				local on = false
				for j = 1, n do
					local a, b = LEAVE[j], LAND[j]
					if t >= a and t < b + 0.12 then
						on = true
						local from, to = spots[j] + mid, spots[j + 1] + mid
						local high = V(0.5 * sin(i * 2.4), (i - 3) * 0.95, 0)
						draw(function(u: number): Vector3 return from:Lerp(to, u) + high end, inn(seg(t, a + 0.05 + i * 0.008, b + 0.12), 1.4), math.max(0.02, out(seg(t, a, b), 1.6)), i == 3 and 1.3 or 0.55, 1.5)
					end
				end
				if not on then draw() end
			end
			-- the X that is left hanging where each cut fell, both moons opening the way he struck
			local j = 0
			for i = 1, n do
				if t >= LAND[i] then j = i end
			end
			local x = j > 0 and seg(t, LAND[j], LAND[j] + (j == n and 0.42 or math.min(0.34, beat))) or 1
			if x >= 1 then cyan(); red() return end
			local last = j == n
			local goal = last and V(BOSS.X, FLOOR + 5, BOSS.Z) or spots[j + 1] + V(0, mid.Y, -10)
			local at = spots[j + 1] + mid + V(0, 0.3, 0)
			local way = CFrame.lookAt(at, V(goal.X, at.Y + (last and 1 or 0), goal.Z)).Rotation
			local go = out(x, 3)
			local size, deep = (last and 10.5 or 8) * (0.6 + 0.4 * go), (last and 5 or 3.8) * (1 - x * x)
			local push = (last and 10 or 6) * go
			cyan((way + at) * A(0, 0, -side * 0.6) * CFrame.new(0, 0, -push), size, deep, 1.2)
			red((way + at) * A(0, 0, side * 0.5) * CFrame.new(0, 0, -push + 0.8), size * 0.94, deep * 0.9, 1.2)
		end
		local function images(t: number)
			for i, ghost in ghosts do
				if t < LEAVE[i] then continue end
				ghost(seg(t, hit + 0.06 + i * 0.03, hit + 0.34 + i * 0.03), V(0, 0.6, 5))
			end
		end
		run(c, hit, function(_, _, t)
			local at = 0
			for j = 1, n do
				if t >= LEAVE[j] and c.once("leave" .. j) then
					shoot[j]()
					local o = spots[j] + mid
					local d = (spots[j + 1] - spots[j]).Unit
					hoop(CFrame.lookAt(o, o + d) * A(pi / 2, 0, 0), 1, 7, PALE, 0.24, ROYAL, true)
					FX.Puffs(spots[j] + V(0, 0.3, 0.5), 5, 4.5, 0.9, DUST, 0.4, 0.9)
					FX.Sound("lunge", 1.5 + j * 0.12, 1.2); FX.Sound("slash", 1.7, 0.6)
				end
				if t >= LAND[j] then at = j end
			end
			local away = at < n and t >= LEAVE[at + 1]
			model.Parent = not away and FX.Folder or nil
			face(p, "Open", at > 0 and "Open" or "Smirk")
			stance(at + 1, at == 0 and 1 or out(seg(t, LAND[at] - 0.02, LAND[at] + 0.09)))
			g.squint, g.wind, g.aura = 0.3, 0.8, 0.8
			if at > 0 and at < n and c.once("land" .. at) then
				CameraRig.Hit(0.4)
				FX.Sound("slash", 1.1 + at * 0.12, 1.5); FX.Shake(0.8); spark(spots[at + 1] + mid + V(0, 0.4, -3), 3, PALE)
				hoop(spots[at + 1] + V(0, 0.25, 0), 1.5, 8, at % 2 == 1 and PALE or ROYAL, 0.28)
				FX.SpeedLines(0.12, PALE)
			end
			if c.once("open") then clear(false) end
			streaks(t); images(t)
			light(p.cf.Position + V(-side * 3, 4, 3), 2)
			local e = smooth(seg(t, GONE, hit))
			cam(eye2:Lerp(eye3, e), look2:Lerp(look3, e), lerp(60, 56, e), side * lerp(-5, 2, e))
		end)

		-- 3. the last one lands
		model.Parent = FX.Folder
		local last = spots[n + 1]
		CameraRig.Hit(1.6); FX.ImpactFrame(PALE); FX.Shake(1.3)
		FX.Sound("cleave", 1.1, 1.6); FX.Sound("slash", 0.9, 1.5); FX.Sound("sub", 1, 0.9)
		hoop(last + V(0, 0.3, 0), 2, 15, PALE, 0.42); hoop(last + V(0, 0.45, 0), 1.5, 11, ROYAL, 0.38); hoop(last + V(0, 0.6, 0), 1, 7, BONE, 0.32)
		FX.Burst(last + mid + V(0, 0, -3), "spark", 14, WHITE, SKY, 40, 1.1, 0.35); FX.Puffs(last + V(0, 0.4, 0), 8, 9, 1.3, DUST, 0.5, 1.4)
		watch(c, function(k, t)
			images(t); streaks(t)
			-- holds the landing, then one last step home while nobody is close enough to see it
			local back = k > 0.72
			if back and c.once("home") then hoop(home + V(0, 0.3, 0), 1, 7, PALE, 0.25) end
			local calm = smooth(seg(k, 0.72, 1))
			face(p, "Open", "Smirk")
			if back then
				p.cf = body(home, 0, S, -0.3 * S * (1 - calm), 0)
				plant(p, 0.42, 0, 0.3 * (1 - calm), 0)
				p.rh, p.lh = hold(REST):Lerp(reach(1.28, -0.3, -0.25), calm), reach(-1.28, -0.3, -0.25)
				p.swords = k < 0.9 and 1 or 0
			else
				stance(n + 1, 1)
			end
			p.squash = Vector3.one
			g.wind, g.squint, g.aura = 0.2, 0.25, 0.8 * (1 - seg(k, 0, 0.5))
			light(p.cf.Position + V(0, 4, 4), 2 * (1 - k))
			settle(seg(k, 0.3, 0.97), eye3, look3, 56, side * 2)
		end)
		cyan(); red()
	end

	------------------------------------------------------------------ R: the mask comes out
	-- red and black haze that rolls past behind him; how = 0..1 how thick
	local function haze(c: any, at: Vector3): (number, number) -> ()
		local q = keep(c, solid(FX.Folder, "box", INK))
		q.Name, q.Transparency, q.Size, q.CFrame = "ReaperHaze", 1, V(30, 5, 3), CFrame.new(at)
		local list: { ParticleEmitter } = {}
		for i, l in { { hex("8E1426"), hex("3A0712"), 0.12, 10 }, { hex("1A0610"), hex("0A0408"), 0.2, 7 }, { hex("D8263C"), hex("6A0E1C"), 0.3, 6 } } :: { any } do
			local e = Instance.new("ParticleEmitter")
			e.Texture = "rbxasset://textures/particles/smoke_main.dds"
			e.Color = ColorSequence.new(l[1], l[2])
			e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, l[4] * 0.6), NumberSequenceKeypoint.new(1, l[4] * 1.7) })
			e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, l[3]), NumberSequenceKeypoint.new(0.7, l[3] + 0.15), NumberSequenceKeypoint.new(1, 1) })
			e.Speed, e.Lifetime, e.SpreadAngle = NumberRange.new(5, 11), NumberRange.new(0.8, 1.5), Vector2.new(14, 14)
			e.EmissionDirection = i == 2 and Enum.NormalId.Top or Enum.NormalId.Right
			e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-40, 40)
			e.LightEmission, e.LightInfluence, e.Brightness, e.Rate, e.Parent = i == 2 and 0 or 0.35, 0, 1.6, 0, q
			list[i] = e
		end
		return function(how: number, speed: number)
			for i, e in list do e.Rate, e.TimeScale = how * (i == 3 and 24 or 38), speed end
		end
	end
	local WIPE_IN: Hold, WIPE_OUT: Hold = { at = V(0.95, 0.42, -0.98), dir = V(-0.6, 0.7, -0.2) }, { at = V(-1.12, 0.02, -0.85), dir = V(-0.9, 0.2, 0.2) }
	local GRIP: Hold = { at = V(1.12, -0.1, -0.95), dir = V(0.06, 1, -0.04) } -- the black blade upright beside his face
	function scenes.BlackMoonEclipseSlash(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, 2.1)
		pos = stand(c, 13, 8, 19)
		CameraRig.Cap = SHAKE
		local hit, last = c.data.HitAt, c.data.Duration
		local mods = modsOf(c)
		local big = (mods.EclipseWidth or 9) / 9
		local G = V(pos.X, FLOOR, pos.Z)
		pos, c.pos = G, G
		local mid = V(0, OrbHero.STAND * S, 0)
		local clear = clearing(c, -40)
		clear(true)
		local g = gear(c, true)
		p.bladeR = CFrame.new()
		local mask, _, dropMask = ReaperFX.MakeMask()
		keep(c, { Destroy = dropMask })
		local on, shine = 0, 0
		g.after = function(rig: any) mask(rig, on, shine) end -- it is posed right after he is
		local light = backlight(c, "ReaperRim", hex("FF8A8A"))
		local bolts = storm(c, "ReaperVolt", 6, 10, true)
		local fog = haze(c, pos + V(-6, 3.5, 9))
		fog(1, 1.4)
		local flip = G.X > 0 and -1 or 1
		FX.Mood(hex("B0182C"), -0.3, 0.3, -0.05)

		-- 1. his hand goes across his face, and there is something else on it
		local smear = inked(c, "ReaperSmear", hex("0A0408"), CRIMSON, 0.35)
		local streak = { ribbon(smear, 18, SMEAR), ribbon(smear, 14, SMEAR) }
		local PUT0, PUT1 = 0.44, 0.60
		local eye1, look1 = pos + mid + V(-1.9, -0.35, -10), pos + mid + V(-0.1, 0.35, 0)
		run(c, 1.4, function(k, dt, t)
			local raise, wipe = smooth(seg(k, 0.1, PUT0 - 0.03)), smooth(seg(k, PUT0, PUT1))
			local after = smooth(seg(k, PUT1 + 0.06, PUT1 + 0.26))
			on = smooth(seg(k, PUT0 + 0.07, PUT1 + 0.02))
			shine = 0.9 * seg(k, PUT1 + 0.04, PUT1 + 0.1) * (1 - 0.7 * seg(k, PUT1 + 0.12, PUT1 + 0.32))
			face(p, on < 0.5 and k > 0.16 and "Shut" or "Open", "Smirk")
			local lean = rad(lerp(-2, -9, raise) + 11 * after)
			p.swords = 0
			p.cf = body(pos, 0.12 * raise - 0.2 * wipe + 0.08 * after, S, 0.02 * S * sin(t * 5), lean)
			plant(p, 0.54, 0.08, 0, lean)
			local rh = reach(1.28, -0.35, -0.2):Lerp(hold(WIPE_IN), raise):Lerp(hold(WIPE_OUT), wipe) + V(0, 0, -0.42) * sin(wipe * pi)
			p.rh = rh:Lerp(reach(1.35, -0.5, -0.15), after)
			p.lh = reach(-1.32, -0.5, -0.05)
			g.bendR, g.bendL = V(0.32, -0.3, 0) * raise * (1 - after), V(-0.16, 0, 0.08)
			g.squint = 0.3
			g.coat, g.wind = out(seg(k, 0, 0.35), 2), 0.7 + 0.35 * wipe + 0.12 * sin(t * 6)
			breeze(c, dt, 0.05 + 0.05 * sin(t * 9), 0.15 + 0.1 * sin(t * 12))
			light(pos + mid + V(-3, 3, 4.5), 3 + 3 * wipe)
			if c.once("hush") then FX.Sound("wind", 0.5, 1.2, 1); FX.Sound("void", 0.5, 0.9, 1) end
			if wipe > 0.02 and c.once("wipe") then FX.Sound("swing", 0.7, 1.4); FX.Sound("fireWhoosh", 0.7, 1.2) end
			local tail = smooth(seg(k, PUT0 + 0.06, PUT1 + 0.16))
			for i, draw in streak do -- what his fingers drag across the picture
				if wipe < 0.03 or tail > 0.98 then draw() continue end
				draw(function(u: number): Vector3
					local h = hold(WIPE_IN):Lerp(hold(WIPE_OUT), u).Position + V(0, (i == 1 and 0.28 or -0.3) + 0.1 * sin(u * 9 + i), -0.42 * sin(u * pi) - 0.25)
					return p.cf * (h * S)
				end, tail, math.max(wipe, 0.05), (i == 1 and 1.5 or 0.9) * (1 - 0.5 * tail), 1.4)
			end
			if on > 0.95 and c.once("snap") then
				CameraRig.Hit(0.9); FX.Shake(1.2); FX.Flash(CRIMSON, 0.3, 0.2)
				FX.Sound("iceCrack", 0.7, 1.3); FX.Sound("thunder", 0.6, 1.2); FX.Sound("sub", 0.6, 1.2)
				FX.Burst(p.cf * (V(-0.5, 0.2, -1.2) * S), "spark", 12, ReaperFX.Bone, CRIMSON, 22, 0.9, 0.4)
				shock(pos, 16, 0.5, true)
			end
			local e = smooth(k)
			cam(eye1 + V(1.1, 0.25, 3.3) * e, look1 + V(0, 0.05, 0) * e, lerp(46, 40, e), lerp(-6, 3, e))
		end)
		for _, draw in streak do draw() end

		-- 2. the black blade. Everything round him has all the time in the world
		local flames = inked(c, "ReaperPillar", hex("0A0410"), hex("120C2A"), 0.55)
		local tongues: { any } = {}
		for i = 1, 40 do tongues[i] = { p = solid(flames, "spike", i % 4 == 0 and CRIMSON or i % 4 == 2 and INDIGO or hex("0C0A20")), a = i / 40 * pi * 2, r = i % 2 == 0 and 4.9 or 6.6, s = rng:NextNumber(0.7, 1.15) } end
		local function pillar(power: number, t: number)
			local lens = lensFrom(pos + mid)
			local flat = V(lens.X, 0, lens.Z).Unit
			for i, q in tongues do
				local a = q.a + t * 1.6
				local d = V(cos(a), 0, sin(a))
				local behind = smooth(seg(-d:Dot(flat), -0.2, 0.5)) -- never between him and the lens
				local h = power * q.s * lerp(1, 24, behind) * (0.8 + 0.3 * math.noise(i * 2.3, t * 8))
				if h < 0.15 then q.p.CFrame = AWAY continue end
				q.p.Size = V(math.min(2.6, 0.7 + h * 0.15), h, 0.9)
				q.p.CFrame = CFrame.lookAt(pos + d * q.r, pos + d * (q.r + 1)) * A(0.06, 0, 0.1 * sin(t * 13 + i)) * CFrame.new(0, h * 0.46, 0)
			end
		end
		local stones = inked(c, "ReaperStones", INK)
		local floats: { any } = {}
		for i = 1, 14 do -- bits of road that have forgotten to fall
			local a = lerp(-0.35, pi + 0.35, (i - 0.5) / 14) -- beside and behind him, never before his face
			floats[i] = { p = solid(stones, "box", i % 3 == 0 and INDIGO or ROAD), at = pos + V(cos(a) * (5.4 + i * 5 % 4), 0.3, sin(a) * (4.4 + i * 3 % 4) + 2.5), s = rng:NextNumber(0.25, 0.7), v = rng:NextNumber(2.2, 5.5) }
		end
		local function drift(T: number?)
			for i, q in floats do
				if not T then q.p.CFrame = AWAY continue end
				q.p.Size = V(1, 0.7, 1.2) * q.s
				q.p.CFrame = CFrame.new(q.at + V(0, q.v * out(T, 2), 0)) * A(T * 0.8 + i, i, T * 0.6)
			end
		end
		local a2 = 0
		run(c, 2.8, function(k, dt, t)
			local slow = (t - 1.4) * 0.38 -- the picture runs at a third of its speed
			local rise, draw = out(seg(k, 0, 0.3), 2), smooth(seg(k, 0.02, 0.5))
			on, shine = 1, 0.2 + 0.15 * sin(t * 4)
			face(p, "Open", "Smirk")
			local lean = rad(lerp(2, -3, draw))
			p.swords = 0
			p.cf = body(pos, lerp(0.04, -0.16, draw), S, 0.02 * S * sin(slow * 9), lean)
			plant(p, 0.6, 0.12, 0, lean)
			p.rh = reach(1.35, -0.5, -0.15):Lerp(hold(OUT_R), smooth(seg(k, 0, 0.18))):Lerp(hold(GRIP, V(1, 0, -0.3)), smooth(seg(k, 0.14, 0.6)))
			p.lh = reach(-1.36, -0.5, 0.05)
			g.bendR, g.bendL = V(0.3, -0.22, 0.05) * draw, V(-0.12, 0, 0.1)
			g.katana, g.cleaver = out(seg(k, 0.04, 0.34)), 0
			g.aura, g.coil, g.squint = 1.2 * smooth(seg(k, 0.2, 0.6)), 1.5 * smooth(seg(k, 0.3, 0.75)), 0.35
			g.wind, g.pace = 0.85 + 0.15 * sin(slow * 8), 0.4
			breeze(c, dt, -0.06, 0.07 * sin(slow * 16))
			pillar(rise * (1 + 0.2 * smooth(k)), slow)
			drift((t - 1.4) / 1.4)
			fog(1, 0.45)
			light(pos + mid + V(3, 3.5, 4.5), 5)
			if c.once("erupt") then
				FX.Sound("void", 0.45, 1.6, 1); FX.Sound("blastBig", 0.55, 1.4); FX.Sound("draw", 0.5, 1.5); FX.Shake(1.3)
				shock(pos, 22, 0.8, true)
			end
			if every(t, dt, 5) then FX.Shake(0.55); hoop(pos + V(0, 0.3, 0), 2, 13, floor(t * 5) % 2 == 0 and CRIMSON or INK, 0.6) end
			for i = 1, 4 do
				local a = (i % 2 == 0 and 0 or pi) + 0.6 * sin(floor(t * 7) * 2.3 + i)
				bolts(i, pos + V(cos(a) * 4, 0.2, abs(sin(a)) * 3 + 2), pos + V(cos(a) * 8.5, 1 + 6 * abs(sin(a * 5 + i)), abs(sin(a)) * 6 + 3), 0.5 * rise, 0.9, t * 0.5)
			end
			if k > 0.62 and c.once("ting") then spark(g.tip, 2.6, CRIMSON); FX.Sound("steel", 0.8, 1.2) end
			local e = smooth(k)
			a2 = lerp(-0.62, 0.16, e)
			local far = lerp(14.5, 11.4, e)
			cam(pos + V(sin(a2) * far, lerp(1.6, 3.2, e), -cos(a2) * far), pos + mid + V(0.9 * e, lerp(1.7, 1.75, e), 0), lerp(56, 47, e), lerp(6, -2, e))
		end)

		-- 3. nothing moves. Then his eyes do
		for i = 1, 6 do bolts(i) end
		run(c, 3.3, function(k, _, t)
			on = 1
			local flare = seg(t, 3.1, 3.14) * (1 - 0.55 * seg(t, 3.16, 3.3))
			shine = 0.1 + 1.1 * flare
			face(p, "Open", "Smirk")
			g.pace, g.aura, g.coil = 0, 0.7, 0
			pillar(1.2, 0.53)
			fog(0.7, 0.03)
			light(pos + mid + V(3, 3.5, 4.5), 3)
			if t > 3.1 and c.once("glint") then
				for i = 1, 2 do spark(p.cf * (V(i == 1 and 0.36 or -0.36, 0.08, -1.25) * S), i == 1 and 1.7 or 2.5, ReaperFX.Gold) end
				FX.Sound("chime", 0.6, 1.2); FX.Sound("steel", 1.5, 1.3); FX.Flash(ReaperFX.Gold, 0.25, 0.16)
			end
			cam(p.cf * (V(-0.25, 0.22, -3.5) * S) + V(0, 0, 0.35 * k), p.cf * (V(0.16, 0.2, 0) * S), 40, -3)
		end)
		pillar(0, 0); drift()

		-- 4. down
		FX.Mood(hex("B0182C"), -0.16, 0.12, 0)
		local a0, b0 = V(G.X, FLOOR, G.Z - 3), V(BOSS.X, FLOOR, BOSS.Z + 4)
		local along = (b0 - a0).Unit
		local across = V(-along.Z, 0, along.X)
		local moon = crescent(c, "ReaperEclipse", 48, ReaperFX.Eclipse)
		local high = V(0, 8.4, 0)
		local fly = flight(a0 + high, b0 + high, flip, 1.02)
		local split, road = trench(c, a0, b0, CRIMSON), slabs(c, a0, b0, 5.5 * big, 34)
		local ink = inked(c, "ReaperArc", hex("0A0410"), CRIMSON, 0.6)
		local arc, wakes = ribbon(ink, 24, ARC_RED), { ribbon(ink, 16, SMEAR), ribbon(ink, 16, SMEAR), ribbon(ink, 16, SMEAR) }
		local star = shockStar(c, "ReaperStar", hex("0A0410"), { hex("0C0A20"), CRIMSON, BONE }, 16)
		local eye4, look4 = G + V(flip * 7, 2.6, -11.5), G + V(0, 4.6, 0) -- from the front, looking up at him
		local eye5 = V(clamp(G.X + flip * 27, -35, 35), FLOOR + 17, lerp(G.Z, b0.Z, 0.45) + 9)
		local eyeNow, lookNow = eye5, look4
		local function trail(tail: number, head: number, w: number)
			for i, draw in wakes do
				draw(function(u: number): Vector3 return a0:Lerp(b0, u) + across * ((i - 2) * 3.4 + 0.4 * sin(u * 17 + i)) + V(0, ({ 3.2, 14, 7 })[i], 0) end, tail, head, w, 1.7)
			end
		end
		local swing: CFrame? = nil
		local CUT0, CUT1, GO = 3.42, 3.56, 3.6
		run(c, hit, function(_, dt, t)
			local up = smooth(seg(t, 3.3, CUT0 - 0.02))
			local cut = inn(seg(t, CUT0, CUT1), 1.6)
			local sink = smooth(seg(t, CUT0 + 0.06, CUT1 + 0.1))
			on, shine = 1, 0.5
			face(p, "Open", "Open")
			local lean = rad(lerp(11 * up, -20, cut))
			p.swords = 0
			p.cf = body(pos + V(0, 0, -1.6 * cut), 0, S, lerp(0.12 * up, -0.46, sink) * S, lean)
			plant(p, 0.64, 0.62 * sink, 0.46 * sink, lean)
			p.rh = cut > 0 and slashHold(RAISE, DOWN, cut) or hold(GRIP, V(1, 0, -0.3)):Lerp(hold(RAISE, V(0.4, 0, -1)), up)
			p.lh = second(p.rh, up, reach(-1.36, -0.5, 0.05))
			g.bendR, g.bendL = V(0.32, -0.02, -0.1) * (1 - 0.5 * cut), V(-0.32, -0.02, -0.1) * (1 - 0.5 * cut)
			g.aura, g.coil, g.wind, g.pace = 1.6 - 0.8 * sink, 1.5 * (1 - cut), 0.7, 1
			breeze(c, dt, 0.14, 0.05 * sin(t * 23))
			light(p.cf.Position + V(-flip * 4, 5, 5), 4)
			fog(0.4, 1)
			if cut > 0 and c.once("cut") then
				swing = CFrame.new(p.cf.Position)
				FX.Sound("cleave", 0.6, 1.9); FX.Sound("lunge", 0.5, 1.5)
			end
			if cut >= 0.6 and c.once("ink") then -- one page of black, white and red
				FX.ImpactFrame(hex("FF5A6E"), 1); FX.Shake(1.3); FX.SpeedLines(hit - t + 0.06, hex("FFD6D6"))
			end
			star(p.cf.Position + V(0, 0, 4), 15, cut > 0.55 and seg(t, CUT1 - 0.05, CUT1 + 0.24) or 1)
			if swing then
				local tail = smooth(seg(t, CUT1, CUT1 + 0.26))
				arc(tipLine(swing, S * 1.15, RAISE, DOWN, 2.9), tail, math.max(cut, 0.02), 3.6 * (1 - 0.6 * tail), 1.15)
			end
			local u = seg(t, GO, hit) ^ 1.15
			if t >= GO then
				if c.once("roar") then
					clear(false)
					FX.Sound("blastBig", 0.7, 1.7); FX.Sound("void", 0.5, 1.5, 0.8)
					shock(pos + V(0, 0, -3), 18, 0.42, true)
					for x = -1, 1, 2 do FX.Puffs(pos + V(x * 4, 0.5, -1), 5, 6, 1.7, BLUEDUST, 0.55, 2) end
				end
				local grown = out(seg(u, 0, 0.25))
				moon(fly(u), 10.5 * big * lerp(0.5, 1, grown), 6.6 * big * lerp(0.4, 1, grown), 1.25)
				trail(math.max(0, u - 0.45), math.max(0, u - 0.06), 0.9)
				split(u, 4.4 * big); road(u, min01(0.4 + u))
				for i = 1, 5 do
					local m = floor(t * 14) + i * 5
					local at = a0:Lerp(b0, clamp(u - 0.03 - 0.25 * ((m * 0.618) % 1), 0, 1))
					local d = (i % 2 == 0 and 1 or -1) * across
					bolts(i, at + d * 2 + V(0, 1 + i, 0), at + d * (7 + 4 * abs(math.noise(m * 1.3))) + V(0, 0.4 + i % 3 * 2, 0), 0.6, 1.3, t)
				end
				if every(t, dt, 18) then
					local at = a0:Lerp(b0, u)
					for s = -1, 1, 2 do FX.Puffs(at + across * s * 6 + V(0, 0.6, 1), 2, 4, 1.3, BLUEDUST, 0.5, 2.4) end
					FX.Burst(at + V(0, 3, 0), "spark", 6, hex("FFE3DC"), CRIMSON, 30, 1.3, 0.35); FX.Shake(1.3)
				end
			end
			-- in front of him for the blow, then out over the lane: the moon crosses the picture edge first
			local e = smooth(seg(t, GO - 0.02, GO + 0.2))
			eyeNow, lookNow = eye4:Lerp(eye5, e), look4:Lerp(a0:Lerp(b0, math.min(1, 0.12 + u * 0.88)) + V(0, 5, 0), e)
			cam(eyeNow, lookNow, lerp(60, 58, e), flip * lerp(-5, 2, e))
		end)

		-- 5. the road lies open from end to end
		CameraRig.Hit(1.9); FX.ImpactFrame(hex("FF5A6E")); FX.Shake(1.3)
		FX.Sound("blastBig", 0.55, 1.9); FX.Sound("cleave", 0.6, 1.7); FX.Sound("sub", 0.5, 1.6); FX.Sound("rock", 0.7, 1.3)
		for i = 1, 3 do shock(a0:Lerp(b0, i * 0.3 + 0.1), 14 + i * 3, 0.45 + i * 0.06, true) end
		FX.Burst(b0 + V(0, 8, 0), "spark", 15, hex("FFE3DC"), CRIMSON, 60, 1.7, 0.5)
		local chunks = rubble(c, "ReaperRubble", 36, function(i: number): (Vector3, Vector3)
			local s = i % 2 == 0 and 1 or -1
			return a0:Lerp(b0, clamp(i / 37 + rng:NextNumber(-0.02, 0.02), 0, 1)) + across * s * 1.5 + V(0, 0.5, 0), across * s * rng:NextNumber(4, 15) + V(0, rng:NextNumber(12, 26), 0) + along * rng:NextNumber(-3, 5)
		end)
		local halves: { any } = {} -- awakened: the moon breaks on the boss, and each half goes its own way, edge first
		if mods.TwinCrescents then
			for i = 1, 2 do halves[i] = crescent(c, "ReaperHalf" .. i, 20, ReaperFX.Eclipse) end
		end
		local eyeHit, lookHit = eyeNow, lookNow
		local eye6, look6 = V(G.X * 0.4 + flip * 6, FLOOR + 33, G.Z + 25), V(0, FLOOR + 2, -6)
		watch(c, function(_, t)
			local T = t - hit
			on, shine = 1, 0.5
			local gone = seg(T, 0, 0.3)
			if gone < 1 then moon(fly(1 + 0.05 * gone), (10.5 + 5 * out(gone)) * big, 6.6 * big * (1 - gone ^ 1.5), 1.25) else moon() end
			for i, half in halves do
				local x = seg(T, 0.12, 0.95)
				if x <= 0 or x >= 1 then half() continue end
				local s = i == 1 and -1 or 1
				local at = b0 + V(s * (3 + 25 * out(x, 1.6)), 4, 3 + 15 * x)
				local way = CFrame.lookAt(Vector3.zero, V(s * 25, 0, 11))
				half((way + at) * A(0, 0, s * 0.5), 5, 3.4 * math.min(1, x * 8) * (1 - x ^ 3), 1.25)
			end
			trail(lerp(0.55, 1, seg(T, 0, 0.35)), 1, 0.9 * (1 - seg(T, 0, 0.35)))
			arc()
			local shut = 1 - smooth(seg(T, 0.75, 1.25))
			split(1, 4.8 * big * shut); road(1, shut)
			star(b0 + V(0, 8, 4), 16, seg(T, 0, 0.46)); chunks(T)
			for i = 1, 6 do
				if T > 0.7 then bolts(i) continue end
				local m = floor(t * 13) + i * 5
				local o = a0:Lerp(b0, (m * 0.618) % 1)
				local d = (i % 2 == 0 and 1 or -1) * across
				bolts(i, o + V(0, 0.4, 0), o + d * (4 + 6 * abs(math.noise(m * 1.7))) + V(0, 1 + i % 3 * 2, 0), 1.1 * (1 - T / 0.72), 1.5, t)
			end
			if T < 0.6 and c.once("ash" .. floor(T * 14)) then
				local at = a0:Lerp(b0, (floor(T * 14) * 0.382 + 0.1) % 1)
				FX.Puffs(at + across * (floor(T * 14) % 2 == 0 and 7 or -7) + V(0, 0.6, 0), 4, 5, 1.7, BLUEDUST, 0.6, 3); FX.Burst(at + V(0, 2, 0), "spark", 5, hex("FFE3DC"), CRIMSON, 16, 1, 0.45, V(0, 8, 0))
				FX.Shake(1.3 * (1 - T))
			end
			fog(0, 1)
			-- the coat burns off on the way back to the ball. The mask does not
			local hop = smooth(seg(T, 0.6, 1.2))
			p.scale = lerp(S, small, hop)
			face(p, "Open", hop > 0.3 and "Smirk" or "Open")
			local lean = rad(-20 * (1 - hop))
			p.cf = body((pos + V(0, 0, -1.6)):Lerp(home, hop), 0, p.scale, -0.46 * S * (1 - hop) + 2.2 * sin(hop * pi), lean)
			plant(p, lerp(0.64, 0.42, hop), 0.62 * (1 - hop), 0.46 * (1 - hop), lean)
			p.squash = Vector3.one
			g.coat, g.katana = 1 - smooth(seg(T, 0.8, 1.22)), 1 - smooth(seg(T, 0.95, 1.26))
			if T > 0.95 and c.once("fold") then FX.Burst(p.cf.Position, "spark", 12, hex("FFE3DC"), CRIMSON, 18, 0.9, 0.35) end
			p.swords = 0
			p.rh = hold(DOWN):Lerp(hold(LOW_R), smooth(seg(T, 0.5, 0.85))):Lerp(reach(1.28, -0.3, -0.25), smooth(seg(T, 1.15, 1.4)))
			p.lh = second(p.rh, 1 - smooth(seg(T, 0.45, 0.75)), reach(-1.28, -0.3, -0.25))
			g.bendR, g.bendL = Vector3.zero, Vector3.zero
			g.aura, g.coil, g.wind, g.squint = 0.8 * (1 - seg(T, 0.2, 0.8)), 0, lerp(1, 0.15, hop), 0.25
			light(p.cf.Position + V(0, 4, 5), 3 * (1 - seg(T, 0, 0.8)))
			local rise = smooth(seg(T, 0.05, 0.75))
			settle(seg(T, 0.85, last - hit - 0.03), eyeHit:Lerp(eye6, rise), lookHit:Lerp(look6, rise), lerp(58, 62, rise), flip * 2 * (1 - rise))
		end)
		moon(); split(); road(); star(); chunks()
		ReaperFX.Wear(c.rig) -- it stays on his face for a while
	end

	return scenes
end
