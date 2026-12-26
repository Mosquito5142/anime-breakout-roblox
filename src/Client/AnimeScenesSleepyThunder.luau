--!strict
-- Blade Corps. The Sleepy Thunder Blade: LightningLineDash, SixfoldLightningDash and ThunderWyrmZigzag.
-- Comic-book lightning: flat gold paint with an amber rim, a white heart and ink outlines, SmoothPlastic only.
-- He sleeps through all of it. In the R his eyes open once, and what leaves the scabbard is a sculpted thunder wyrm.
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
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp, abs, floor = math.rad, math.sin, math.cos, math.pi, math.clamp, math.abs, math.floor
local hex = Color3.fromHex
local WHITE = Color3.new(1, 1, 1)
local GOLD, AMBER, FLASH, INK = hex("FFE45C"), hex("F29A1F"), hex("FFFCE0"), hex("1A1410")
local HAORI, CLOTH, WRAP, BAND, BROW = hex("E8872B"), hex("1F2326"), hex("F7F7F2"), hex("CFC8B6"), hex("B8661C")
local STEEL, RUST = hex("E8C33A"), hex("A85A12")
local DUST, ROAD = hex("D9CDB0"), hex("5A5346")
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
	-- three flat paints on top of each other: amber rim with the ink line, gold, white heart
	local function paint(c: any, name: string): { Model }
		return { inked(c, name, INK, AMBER, 0.25), inked(c, name .. "Mid", nil, GOLD, 0.15), inked(c, name .. "Core", nil, FLASH, 0) }
	end
	local TONES = { AMBER, GOLD, FLASH }
	-- a flat ring that runs from r0 to r1; crisp = the thin even one instead of the ragged shock
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number, crisp: boolean?)
		cel(FX.Ring(where, r0, r1, color, t, crisp and "FX_Ring" or "FX_Shock"))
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
		for i, l in { { 1.3, INK }, { 1.1, AMBER }, { 0.9, color } } do
			local q = cel(FX.Mesh("FX_Star", toLens(at) * CFrame.new(0, i * -0.12, 0), V(0.1, 1, 0.1) * size * (l[1] :: number), l[2] :: Color3, 0))
			FX.Fade(q, 0.28, { Size = q.Size * V(10, 1, 10), CFrame = q.CFrame * A(0, 1.1, 0) }, "Quint")
		end
	end
	-- a flat point that stands on `at`, looks along `dir` and shows the lens its broad side
	local function tongue(q: any, at: Vector3, dir: Vector3, len: number, wide: number)
		if len < 0.06 or wide < 0.03 then q.CFrame = AWAY return end
		local x = dir:Cross(lensFrom(at))
		x = x.Magnitude > 0.05 and x.Unit or V(1, 0, 0)
		q.Size = V(wide, len, math.max(0.08, wide * 0.4))
		q.CFrame = CFrame.fromMatrix(at + dir * len * 0.46, x, dir)
	end

	------------------------------------------------------------------ lightning
	-- one jagged bolt of n straight strokes. Its corners are fixed in the world, so it hangs where it was thrown.
	-- line(u) is the way it runs, side the way the corners jump, tail..head the part that is drawn, x = 0..1 how far it has shattered
	type Line = (number) -> Vector3
	local function thunder(m: { Instance }, n: number, barbed: boolean?): (Line?, Vector3?, number?, number?, number?, number?, number?, number?) -> ()
		local rows: { any } = {}
		for i = 1, n do
			local r: any = {}
			for j = 1, 3 do r[j] = solid(m[j], "box", TONES[j]) end
			if barbed and i < n then r[4], r[5] = solid(m[1], "spike", AMBER), solid(m[2], "spike", GOLD) end
			rows[i] = r
		end
		local shown = false
		local function hide()
			if not shown then return end
			shown = false
			for _, r in rows do
				for _, q in r do q.CFrame = AWAY end
			end
		end
		return function(line: Line?, side: Vector3?, head: number?, w: number?, jag: number?, seed: number?, x: number?, tail: number?)
			local gone, from = x or 0, tail or 0
			if not line or not side or not head or not w or not jag or w < 0.03 or gone >= 1 or head - from < 0.004 then hide() return end
			shown = true
			local function corner(j: number): Vector3
				local p = line(j / n)
				if j == 0 or j == n then return p end
				return p + side * ((j % 2 == 0 and 1 or -1) * jag * (0.55 + 1.1 * abs(math.noise(j * 1.73 + 0.31, (seed or 0) * 1.37 + 0.17))))
			end
			local a = corner(0)
			for i, r in rows do
				local b = corner(i)
				local k0, k1 = clamp(from * n - (i - 1), 0, 1), clamp(head * n - (i - 1), 0, 1)
				local len = (b - a).Magnitude * (k1 - k0)
				if len < 0.03 then
					for _, q in r do q.CFrame = AWAY end
				else
					local dir = (b - a).Unit
					local mid = a:Lerp(b, (k0 + k1) / 2)
					local flip = i % 2 == 0 and 1 or -1
					local z = w * (0.4 + 0.6 * sin(pi * (i - 0.5) / n) ^ 0.6) * (i % 2 == 0 and 1 or 0.72) * (1 - gone * 0.7)
					if gone > 0 then -- the strokes come apart and spin off
						mid += (side * flip * 2.6 + V(0, 1.2 + math.noise(i * 2.3, 4.1) * 3, 0)) * gone
						dir = (dir + side * flip * gone * 1.3).Unit
						len *= 1 - gone * 0.75
					end
					local see = lensFrom(mid)
					local flat = see - dir * see:Dot(dir)
					flat = flat.Magnitude > 0.01 and flat.Unit or V(0, 1, 0)
					for j = 1, 3 do
						local wide = z * (j == 1 and 1 or j == 2 and 0.68 or 0.26)
						local lift = flat * j * (0.05 + w * 0.03)
						r[j].Size = V(wide, 0.06, len + wide * (j == 3 and 0.2 or 0.55))
						r[j].CFrame = CFrame.lookAt(mid + lift, mid + lift + dir, flat)
					end
					if r[4] then -- the stroke shoots past its corner
						local on = k1 >= 1 and gone < 0.3
						tongue(r[4], b - dir * z * 0.3, dir, on and z * 2.1 or 0, z * 0.85)
						tongue(r[5], b - dir * z * 0.3 + flat * 0.15, dir, on and z * 1.5 or 0, z * 0.52)
					end
				end
				a = b
			end
		end
	end
	-- the way across a line that shows a zigzag best: mostly sideways, a little up
	local function acrossOf(a: Vector3, b: Vector3): Vector3
		local d = b - a
		local s = V(-d.Z, 0, d.X)
		return ((s.Magnitude > 0.01 and s.Unit or V(1, 0, 0)) + V(0, 0.45, 0)).Unit
	end
	-- n little arcs that jump about; spot(i) gives the two ends of one, a new shape `rate` times a second
	local function crackle(m: { Instance }, n: number): (number, number, number, (number, number) -> (Vector3, Vector3)) -> ()
		local list = {}
		for i = 1, n do list[i] = { draw = thunder(m, 5), beat = -1, a = Vector3.zero, b = Vector3.zero } end
		return function(t: number, power: number, rate: number, spot: (number, number) -> (Vector3, Vector3))
			for i, q in list do
				local f = t * rate + i * 0.37
				local beat = floor(f)
				if beat ~= q.beat then q.beat = beat; q.a, q.b = spot(i, beat) end
				local on = (beat + i) % 3 ~= 0
				local len = (q.b - q.a).Magnitude
				if on and power > 0.05 and len > 0.1 then
					local a, b = q.a, q.b
					q.draw(function(u) return a:Lerp(b, u) end, (acrossOf(a, b) + lensFrom(a):Cross((b - a).Unit)).Unit, 1, 0.34 * power * (1 - 0.5 * (f - beat)), len * 0.17, beat * 3.1 + i)
				else
					q.draw()
				end
			end
		end
	end
	-- straight comic streaks along the way he flies
	local function streaks(m: { Instance }, n: number): (Vector3?, Vector3?, number?, number?, number?) -> ()
		local list = {}
		for i = 1, n do
			local a = i / n * pi * 2 + rng:NextNumber(-0.3, 0.3)
			list[i] = { p = solid(m[i % 3 == 0 and 3 or 2], "box", i % 3 == 0 and FLASH or GOLD), x = cos(a) * rng:NextNumber(1.8, 4.2), y = sin(a) * rng:NextNumber(1.2, 2.6), z = rng:NextNumber(), l = rng:NextNumber(0.5, 1) }
		end
		return function(at: Vector3?, dir: Vector3?, long: number?, w: number?, t: number?)
			for _, q in list do
				if not at or not dir or not long or not w or not t or long < 0.2 or w < 0.02 then q.p.CFrame = AWAY continue end
				local o = CFrame.lookAt(at, at + dir) * V(q.x, q.y, 2 + ((q.z + t * 3.5) % 1) * long * 0.8)
				if o.Y < FLOOR + 0.25 then o = V(o.X, FLOOR + 0.25, o.Z) end
				q.p.Size, q.p.CFrame = V(w, w, long * q.l * 0.6), CFrame.lookAt(o, o + dir)
			end
		end
	end
	-- sparks, stones: up, over and gone. born says where each one starts and how fast
	local function scatter(m: { Instance }, tones: { any }, shape: string, count: number, size: number, born: (number) -> (Vector3, Vector3)): (number?) -> ()
		local list: { any } = {}
		for i = 1, count do
			local tone = tones[(i - 1) % #tones + 1]
			local at, v = born(i)
			list[i] = { p = solid(m[tone[2]], shape, tone[1]), at = at, v = v, s = size * rng:NextNumber(0.5, 1.3), life = rng:NextNumber(0.6, 1) }
		end
		return function(T: number?)
			for i, q in list do
				local x = T and T / q.life or 1
				local small = 1 - seg(x, 0.5, 1)
				if not T or T < 0 or small < 0.03 then q.p.CFrame = AWAY continue end
				local at = V(q.at.X + q.v.X * T, math.max(FLOOR + 0.1, q.at.Y + q.v.Y * T - 26 * T * T), q.at.Z + q.v.Z * T)
				if shape == "spike" then
					tongue(q.p, at, (q.v + V(0, -52 * T, 0.01)).Unit, q.s * small * 1.8, q.s * small * 0.5)
				else
					q.p.Size, q.p.CFrame = V(1, 0.7, 1.2) * q.s * small, CFrame.new(at) * A(T * 7 + i, i, T * 5)
				end
			end
		end
	end
	local SPARKS, STONES = { { AMBER, 1 }, { GOLD, 2 }, { FLASH, 3 } } :: { any }, { { ROAD, 1 }, { hex("7A705C"), 1 } } :: { any }
	-- a comic-book star of blades, flat against the picture: r = how far the long ones reach, k = 0..1 of its life
	local function shockStar(c: any, points: number): (Vector3?, number?, number?) -> ()
		local layers: { any } = {}
		for j, m in paint(c, "ThunderStar") do
			local blades: { any } = {}
			for i = 1, points do blades[i] = solid(m, "spike", TONES[j]) end
			layers[j] = { blades = blades, heart = solid(m, "ball", TONES[j]), size = ({ 1, 0.72, 0.4 })[j] }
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
				l.heart.Size, l.heart.CFrame = V(0.8 * s * thin, 0.8 * s * thin, 0.3), look
				for i, q in l.blades do
					local len = s * (i % 2 == 0 and 0.55 or i % 3 == 0 and 1.15 or 0.9) * (0.7 + 0.3 * thin)
					q.Size, q.CFrame = V(s * 0.26 * thin, len, 0.3), look * A(0, 0, i / points * pi * 2) * CFrame.new(0, len * 0.5, 0)
				end
			end
		end
	end
	-- a painted copy of him, exactly as he stands, that breaks into little pieces: draw(x) with x = 0..1 how far
	local function afterimage(c: any, shift: Vector3, color: Color3): (number) -> ()
		local m = inked(c, "ThunderImage", INK, color, 0.6)
		local list = {}
		for _, d in c.rig.model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.5 and d.Position.Y > -50 then
				local q: any = d:Clone()
				if q:IsA("MeshPart") then q.TextureID = "" end
				local dark = d.Name:match("^Eyes") or d.Name:match("^Mouth")
				q.Color, q.CastShadow, q.LocalTransparencyModifier = dark and INK or color, false, 0
				q.CFrame = d.CFrame + shift
				cel(q).Parent = m
				table.insert(list, { p = q, size = q.Size, cf = q.CFrame, v = V(rng:NextNumber(-3, 3), rng:NextNumber(0, 4), rng:NextNumber(-3, 3)) })
			end
		end
		return function(x: number)
			if x <= 0 or not m.Parent then return end
			if x >= 1 then m.Parent = nil return end
			for _, q in list do q.p.Size, q.p.CFrame = q.size * (1 - x), q.cf * A(x * q.v.X * 0.4, 0, x * q.v.Z * 0.4) + q.v * x end
		end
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
		c.pos = V(clamp(c.pos.X, -wide, wide), FLOOR, clamp(c.pos.Z, z0, z1))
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
	-- a light at his back, so dark cloth keeps an edge against the night
	local function backlight(c: any): (Vector3, number) -> ()
		local q = keep(c, solid(FX.Folder, "box", INK))
		q.Name, q.Transparency, q.Size, q.CFrame = "ThunderRim", 1, V(0.2, 0.2, 0.2), CFrame.new(c.pos + V(0, 5, 4))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = hex("FFD88A"), 18, 0, false, q
		return function(at: Vector3, power: number) q.CFrame, l.Brightness = CFrame.new(at), math.min(power, 3) * 0.4 end
	end
	-- the hair is caught by the draught; x lifts it, z swings it sideways (radians)
	local function breeze(c: any, dt: number, x: number, z: number)
		c.rig.swayV += V(x, z * 0.6, z) * 520 * math.min(dt, 1 / 20)
	end

	------------------------------------------------------------------ the swordsman
	type Hold = { at: Vector3, dir: Vector3 }
	local HILT: Hold = { at = V(-0.8, -0.42, -1.06), dir = V(-0.16, -0.23, 0.96) } -- on the grip, blade still in the scabbard
	local OUT_R: Hold = { at = V(1.42, -0.05, -0.55), dir = V(1, 0.08, -0.35) }
	local BACK: Hold = { at = V(1.32, 0.05, 0.6), dir = V(0.42, 0.22, 1) } -- whipped back behind the shoulder
	local DOWN: Hold = { at = V(1.3, -0.5, -0.25), dir = V(0.5, -0.62, -0.5) }
	local FREE_L, FREE_R = CFrame.new(-1.28, -0.3, -0.25), CFrame.new(1.28, -0.3, -0.25)
	local SHEATH_L = CFrame.new(-1.3, -0.62, -0.42) * A(0, rad(-15), 0) -- the left hand steadies the scabbard
	local TRAIL_L = CFrame.new(-1.3, -0.1, 0.65)
	local function hold(h: Hold): CFrame
		return CFrame.lookAt(h.at, h.at + h.dir, V(0, 1, -0.01))
	end
	-- iai: from the left hip through the front to the right
	local function draw(k: number): CFrame
		local bow = sin(k * pi)
		return hold({ at = HILT.at:Lerp(OUT_R.at, k) + V(0, 0, -0.75 * bow), dir = (k < 0.12 and HILT.dir or V(-1, 0, -0.1):Lerp(OUT_R.dir.Unit, k) + V(0, 0, -1.2 * bow)) })
	end
	-- one knee on the road, hip low; k = how far down
	local function crouch(p: any, g: any, k: number, lean: number)
		local up = A(-lean, 0, 0)
		p.rf = up * CFrame.new(0.42 + 0.2 * k, 0.5 * k - 1.45, -0.62 * k)
		p.lf = up * CFrame.new(-0.42 - 0.12 * k, 0.5 * k - 1.45 + 0.06 * k, 0.95 * k) * A(-1.05 * k, 0, 0)
		g.kneeR, g.kneeL = V(0.14, 0.2, -0.5) * k, V(-0.08, -0.22, -0.45) * k
	end
	-- sitting on his heels, both knees on the road
	local function seiza(p: any, g: any, k: number, lean: number)
		local up = A(-lean, 0, 0)
		p.rf = up * CFrame.new(0.42, 0.56 * k - 1.42, 0.8 * k) * A(-1.3 * k, 0, 0)
		p.lf = up * CFrame.new(-0.42, 0.56 * k - 1.42, 0.8 * k) * A(-1.3 * k, 0, 0)
		g.kneeR, g.kneeL = V(0.16, -0.06, -1.3) * k, V(-0.16, -0.06, -1.3) * k
	end
	-- flat out along the road, legs behind him
	local function flying(p: any, g: any, t: number)
		p.rf = CFrame.new(0.38, -1.5, 0.35 + 0.06 * sin(t * 50)) * A(-1, 0, 0)
		p.lf = CFrame.new(-0.42, -1.25, 0.75) * A(-1.2, 0, 0)
		g.kneeR, g.kneeL = V(0, 0, -0.08), V(0, 0.05, -0.2)
		g.bendR, g.bendL = V(0.12, 0.1, 0), V(-0.12, 0.05, 0)
	end
	local function yawOf(d: Vector3): number
		return math.atan2(-d.X, -d.Z)
	end

	-- what the ball rig does not have on its own: haori sleeves with their white teeth, bent legs in wraps, heavy brows,
	-- eyes that open white, and lightning along the blade and the scabbard
	local function gear(c: any, m: { Instance }): any
		local rig, p0 = c.rig, c.pose
		local self = { bendR = Vector3.zero, bendL = Vector3.zero, kneeR = Vector3.zero, kneeL = Vector3.zero, fury = 0, frown = 0.6, power = 0, tip = AWAY.Position, guard = AWAY.Position }
		local function part(shape: string, color: Color3): any
			return keep(c, solid(rig.model, shape, color))
		end
		local limbs: { any } = {}
		for i = 1, 2 do
			local teeth = {}
			for j = 1, 10 do teeth[j] = part("box", WRAP) end
			limbs[i] = {
				up = part("tube", HAORI), fore = part("tube", HAORI), joint = part("ball", HAORI), teeth = teeth, now = Vector3.zero,
				thigh = part("tube", CLOTH), shin = part("tube", WRAP), knee = part("ball", CLOTH), bands = { part("tube", BAND), part("tube", BAND) }, bent = Vector3.zero,
				brow = part("box", BROW), socket = part("ball", INK), eye = part("ball", WHITE),
			}
		end
		local white = inked(c, "ThunderEyes", nil, WHITE, 0) -- unlit white, whatever the street looks like
		for _, l in limbs do l.eye.Parent = white end
		local edge = crackle(m, 4)
		for _, a in c.crew do -- he paints his own arcs, the see-through ribbons that follow every hand stay off
			for _, q in a.motion.ribbons do q.trail.Transparency = NumberSequence.new(1) end
		end
		local function tube(q: any, a: Vector3, b: Vector3, w: number)
			q.Size, q.CFrame = V(math.max(0.02, (b - a).Magnitude), w, w), CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.0001)) * A(0, pi / 2, 0)
		end
		local last = os.clock()
		for _, k in { "ArmR", "ArmL", "LegR", "LegL" } do rig:_show(k, false) end
		rig.Render = function(r: any, shown: any) -- right after the rig is posed
			OrbHero.Render(r, shown)
			local p = r.drawn or p0
			local z, now = p.scale, os.clock()
			local dt = clamp(now - last, 1 / 480, 1 / 20)
			last = now
			local ease = 1 - math.exp(-dt * 22)
			for i, l in limbs do
				local s = i == 1 and 1 or -1
				l.now, l.bent = l.now:Lerp(i == 1 and self.bendR or self.bendL, ease), l.bent:Lerp(i == 1 and self.kneeR or self.kneeL, ease)
				local hand = r:HandWorld(i == 2).Position
				local a = p.cf * (V(0.9 * s, -0.12, -0.05) * p.squash * z)
				local mid = (a + hand) / 2 + p.cf:VectorToWorldSpace(l.now) * z
				local w = p.armWidth * 2 * z
				tube(l.up, a, mid, w * 1.35); tube(l.fore, mid, hand, w * 1.6)
				l.joint.Size, l.joint.CFrame = Vector3.one * w * 1.5, CFrame.new(mid)
				-- one jagged white lightning line round the hem of the sleeve
				local cuff = CFrame.lookAt(mid:Lerp(hand, 0.74), mid + V(0, 0, 0.0001))
				local jag = 0.13 * (hand - mid).Magnitude
				local function corner(j: number): Vector3
					local a = j / 10 * pi * 2
					return cuff * V(cos(a) * 0.88 * w, sin(a) * 0.88 * w, j % 2 == 0 and jag or -jag)
				end
				for j, q in l.teeth do
					local from, to = corner(j), corner(j + 1)
					q.Size = V(0.2 * w, 0.2 * w, (to - from).Magnitude + 0.1 * w)
					q.CFrame = CFrame.lookAt((from + to) / 2, to + V(0, 0, 0.0001))
				end
				local foot = r.parts[i == 1 and "FootR" or "FootL"].part.CFrame
				local ankle = foot.Position + foot.UpVector * 0.1 * z
				local hip = p.cf * (V(0.42 * s, -0.74, 0) * p.squash * z)
				local knee = (hip + ankle) / 2 + p.cf:VectorToWorldSpace(l.bent) * z
				local lw = 0.36 * z * p.limb
				tube(l.thigh, hip, knee, lw * 1.15); tube(l.shin, knee, ankle, lw)
				l.knee.Size, l.knee.CFrame = Vector3.one * lw * 1.2, CFrame.new(knee)
				for j, q in l.bands do tube(q, knee:Lerp(ankle, j * 0.32), knee:Lerp(ankle, j * 0.32 + 0.09), lw * 1.06) end
				-- the face
				local f = self.fury
				local open = p.eyes == "EyesShut" or f > 0.05
				l.brow.Size = V(0.5, 0.13 + 0.03 * f, 0.1) * z
				l.brow.CFrame = open and p.cf * CFrame.new(V(0.38 * s, 0.4 - 0.1 * self.frown, -0.99) * z) * A(0, -0.36 * s, 0) * A(0, 0, s * (0.12 + 0.3 * self.frown)) or AWAY
				if f > 0.05 then
					local at = p.cf * CFrame.new(V(0.38 * s, 0.08, -0.93) * z) * A(0, -0.36 * s, 0) * A(0, 0, s * 0.3)
					l.socket.Size, l.socket.CFrame = V(0.52, 0.12 + 0.28 * f, 0.16) * z, at
					l.eye.Size, l.eye.CFrame = V(0.42, 0.26 * f, 0.16) * z, at * CFrame.new(0, 0, -0.04 * z)
				else
					l.socket.CFrame, l.eye.CFrame = AWAY, AWAY
				end
			end
			r:_show("Stow", p.swords == 0)
			local grip = p.cf * CFrame.new(V(-0.99, -0.42, -0.72) * z)
			local blade = p.swords > 0 and r:HandWorld() * p.bladeR or grip * A(0, pi, 0)
			self.guard = p.swords > 0 and blade * V(0, 0, -0.3 * z) or grip.Position
			self.tip = p.swords > 0 and blade * V(0, 0.05 * z, -2.6 * z) or p.cf * (V(-1.3, -0.85, 1.1) * z)
			local from, to = self.guard, self.tip
			edge(now, self.power * z * 0.5, 17, function(): (Vector3, Vector3)
				local a = rng:NextNumber(0, 0.55)
				local off = V(rng:NextNumber(-0.25, 0.25), rng:NextNumber(-0.25, 0.25), rng:NextNumber(-0.25, 0.25)) * z
				return from:Lerp(to, a) - off, from:Lerp(to, a + rng:NextNumber(0.3, 0.45)) + off
			end)
		end
		keep(c, { Destroy = function()
			rig.Render = nil
			rig.model.Parent = FX.Folder
			for _, k in { "ArmR", "ArmL", "LegR", "LegL", "Stow" } do rig:_show(k, true) end
		end })
		return self
	end
	-- arcs that leap off him and into the road
	local function groundArcs(at: Vector3, r: number): (number, number) -> (Vector3, Vector3)
		return function(i: number): (Vector3, Vector3)
			local a = i * 1.9 + rng:NextNumber(-0.7, 0.7)
			local o = V(cos(a), 0, sin(a))
			return at + o * r * 0.55 + V(0, rng:NextNumber(0.6, 1.6), 0), at + o * r * rng:NextNumber(1.2, 1.7) + V(0, 0.15, 0)
		end
	end

	------------------------------------------------------------------ Q: one line, straight up the lane
	function scenes.LightningLineDash(c)
		local p, S, pos = begin(c)
		local ball = pos
		pos = stand(c, 22, 2, 30)
		-- the server puts the ball down 22 studs nearer to the boss
		local way = V(BOSS.X - ball.X, 0, FRONT - ball.Z)
		local far = math.max(way.Magnitude, 0.01)
		local fin = V(ball.X, FLOOR, ball.Z) + way / far * math.min(22, far)
		fin = V(clamp(fin.X, -26, 26), FLOOR, math.max(fin.Z, -37))
		if pos.Z - fin.Z < 15 then pos = V(pos.X, FLOOR, fin.Z + 15); c.pos = pos end
		local dir = (fin - pos).Unit
		local yaw = yawOf(dir)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local volt = paint(c, "ThunderBolt")
		local g = gear(c, volt)
		local light = backlight(c)
		local clear = clearing(c, fin.Z - 8)
		clear(true)
		p.bladeR = CFrame.new()
		local arcs = crackle(volt, 6)
		local bolt, twin = thunder(volt, 13, true), thunder(volt, 17)
		local lines = streaks(volt, 14)
		local side = pos.X > 0 and -1 or 1
		FX.Mood(hex("FFE9A8"), -0.16, 0.2, -0.05)

		-- 1. down on one knee, the hand closes on the grip
		local eye1, look1 = pos + mid + V(-6, -0.4, -11.4), pos + mid + V(-0.2, -1.05, 0)
		run(c, 0.42, function(k, dt, t)
			local down = out(seg(k, 0, 0.5), 3)
			local lean = rad(-20 * down)
			face(p, "Shut", "Smirk")
			p.swords = 0
			p.cf = body(pos, yaw - 0.12 * down, S, -0.5 * S * down, lean)
			crouch(p, g, down, lean)
			p.rh, p.lh = FREE_R:Lerp(hold(HILT), out(seg(k, 0.15, 0.6))), FREE_L:Lerp(SHEATH_L, down)
			g.bendR, g.bendL = V(0.3, -0.25, -0.62) * down, V(-0.25, -0.02, 0.05) * down
			g.power, g.frown = smooth(seg(k, 0.3, 0.8)), 0.5 + 0.5 * down
			breeze(c, dt, 0.05 * down, 0.05 * sin(t * 25))
			light(pos + mid + V(2.5, 3, 4), 2 + g.power)
			arcs(t, g.power * 1.2, 15, groundArcs(pos, 2.3))
			if c.once("in") then FX.Sound("steel", 1.1, 0.8); FX.Sound("charge", 1.6, 0.8) end
			if k > 0.4 and c.once("set") then
				FX.Sound("land", 1, 0.9); FX.Sound("zap", 1.2, 0.9); FX.Shake(0.5)
				hoop(pos + V(0, 0.25, 0), 1.5, 8, GOLD, 0.3, true); FX.Puffs(pos - dir * 3.5 + V(0, 0.3, 0), 5, 4, 0.7, DUST, 0.4, 0.8)
			end
			if k > 0.72 and c.once("glint") then spark(g.guard, 1.5, WHITE); FX.Sound("tick", 1.9, 1) end
			cam(eye1 + V(0.8, -0.3, 2) * smooth(k), look1, lerp(46, 42, k), lerp(-5, -1, k))
		end)

		-- 2. gone
		local GO = 0.5
		local mid1 = V(0, 1.45 * S, 0)
		local long = (fin - pos).Magnitude
		local wide = acrossOf(pos, fin)
		local function lane(u: number): Vector3 return pos:Lerp(fin, u) + V(0, 2.5, 0) end
		eye1 += V(0.8, -0.3, 2)
		local eye2, look2 = eye1, look1
		run(c, hit, function(k, dt, t)
			local e = seg(t, GO, hit) ^ 1.7
			local go = smooth(seg(t, GO - 0.05, GO + 0.05))
			local at = pos + dir * long * e
			local lean = rad(lerp(-22, -40, go))
			face(p, "Shut", "Smirk")
			p.swords = go > 0.3 and 1 or 0
			p.cf = body(at, yaw, S, lerp(-0.55, -0.45, go) * S, lean)
			if go < 0.3 then crouch(p, g, 1, lean) else flying(p, g, t) end
			p.rh, p.lh = hold(HILT):Lerp(hold(BACK), go), SHEATH_L:Lerp(TRAIL_L, go)
			g.power, g.frown = 1.6, 1
			breeze(c, dt, 0.12, 0.04 * sin(t * 31))
			light(at + mid1 - dir * 3 + V(0, 3, 0), 3)
			if go > 0 and c.once("go") then
				FX.Sound("zap", 0.9, 1.5); FX.Sound("lunge", 1.2, 1.3); FX.Sound("steel", 1.3, 1.2); FX.Shake(1.6)
				FX.Flash(FLASH, 0.3, 0.12); FX.SpeedLines(hit - GO, GOLD)
				hoop(CFrame.lookAt(pos + mid1, pos + mid1 + dir) * A(pi / 2, 0, 0), 1, 7, GOLD, 0.35, true)
				hoop(pos + V(0, 0.3, 0), 1, 10, AMBER, 0.35); FX.Puffs(pos - dir * 4 + V(0, 0.4, 0), 7, 5, 1, DUST, 0.45, 1.4)
			end
			if e > 0 then
				arcs(t, 0.9, 20, groundArcs(at, 2.2))
				bolt(lane, wide, e, 1.75, 1.15, 3)
				twin(lane, wide, e, 0.7, 2.1, 8.4)
				lines(at + mid1, dir, math.min(9, long * e), 0.13, t)
				for i = 1, 3 do -- golden rings mark the way
					if e > i * 0.26 and c.once("ring" .. i) then
						local o = pos + dir * long * i * 0.26 + V(0, 2.8, 0)
						hoop(CFrame.lookAt(o, o + dir) * A(pi / 2, 0, 0), 1.2, 5.5, i % 2 == 0 and FLASH or GOLD, 0.45, true)
						FX.Sound("zap", 1.5 + i * 0.12, 0.6); FX.Shake(0.8)
					end
				end
			else
				arcs(t, 1.4, 20, groundArcs(pos, 2.3))
			end
			local chase = smooth(seg(t, 0.42, 0.72))
			local eye, to = at + V(side * lerp(8.5, 9.5, e), 2.6, 0) + dir * lerp(8.5, 6, e), at + mid1 - dir * lerp(0.6, 2.6, e)
			eye2, look2 = eye1:Lerp(eye, chase), look1:Lerp(to, chase)
			cam(eye2, look2, lerp(42, 58, chase), side * lerp(0, 6, chase))
		end)

		-- 3. upright at the end of the line; the blade flicks down, the street catches up
		CameraRig.Hit(1.6); FX.ImpactFrame(AMBER); FX.Shake(2.3)
		FX.Sound("zap", 0.6, 1.8); FX.Sound("cleave", 1.1, 1.3); FX.Sound("blast", 1.2, 1)
		local star = shockStar(c, 14)
		local mark = fin + mid + V(0, 0.8, 0) - (eye2 - look2).Unit * 4.5 -- behind him, so he stands out against it
		hoop(fin + V(0, 0.3, 0), 2, 15, AMBER, 0.4); hoop(fin + V(0, 0.45, 0), 1.5, 11, GOLD, 0.35); hoop(fin + V(0, 0.6, 0), 1, 7, FLASH, 0.3)
		FX.Puffs(fin - (eye2 - look2).Unit * V(4, 0, 4) + V(0, 0.6, 0), 6, 7, 1.3, DUST, 0.45, 2)
		local bits = scatter(volt, SPARKS, "spike", 26, 0.8, function(i: number): (Vector3, Vector3)
			return lane((i - 0.5) / 26), wide * rng:NextNumber(-13, 13) + V(0, rng:NextNumber(3, 13), 0)
		end)
		lines()
		watch(c, function(k, t)
			local T = t - hit
			local up = out(seg(T, 0.02, 0.16))
			local flick = smooth(seg(T, 0.1, 0.24))
			local lean = rad(lerp(-34, 3 * sin(flick * pi), up))
			face(p, "Shut", "Smirk")
			p.squash = Vector3.one
			p.cf = body(fin, yaw * (1 - flick), S, lerp(-0.4, 0, up) * S, lean)
			crouch(p, g, 0.7 * (1 - up), lean)
			p.swords = k < 0.92 and 1 or 0
			p.rh, p.lh = hold(OUT_R):Lerp(hold(DOWN), flick), TRAIL_L:Lerp(FREE_L, up)
			g.bendR, g.bendL = V(0.08, 0, 0), Vector3.zero
			g.power, g.frown = 1.2 * (1 - seg(T, 0.12, 0.3)), 0.6
			light(fin + mid + V(0, 4, 4), 3 * (1 - k))
			star(mark, 9.5, seg(T, 0, 0.27))
			local gone = seg(T, 0.2, 0.34) -- hangs a moment longer than he does
			bolt(lane, wide, 1, 1.75 * (1 + 0.15 * sin(t * 70)), 1.15, 3, gone); twin(lane, wide, 1, 0.7, 2.1, 8.4, gone)
			bits(T - 0.19); arcs(t, 0.8 * (1 - seg(T, 0, 0.2)), 20, groundArcs(fin, 2.2))
			settle(seg(k, 0.44, 1), eye2, look2, 58, side * 6)
			if T > 0.16 and c.once("clear") then clear(false) end
		end)
		star(); bolt(); twin(); bits()
	end

	------------------------------------------------------------------ E: six times, and never the same way
	function scenes.SixfoldLightningDash(c)
		local p, S, pos = begin(c)
		local home = pos
		pos = stand(c, 14, 14, 30)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local volt = paint(c, "ThunderBolt")
		local g = gear(c, volt)
		local light = backlight(c)
		local clear = clearing(c, -40)
		clear(true)
		p.bladeR = CFrame.new()
		local arcs = crackle(volt, 5)
		local lines = streaks(volt, 10)
		local side = pos.X > 0 and -1 or 1
		FX.Mood(hex("FFE9A8"), -0.18, 0.2, -0.05)

		-- 1. asleep on one knee; six rings close round him
		local rings: { any } = {}
		for i = 1, 6 do
			local q = solid(volt[i % 2 == 0 and 2 or 1], "ring", i % 2 == 0 and GOLD or AMBER)
			rings[i] = { p = q, base = q.Size }
		end
		local eye1, look1 = pos + mid + V(-3.4, 0.9, -11), pos + mid + V(-0.1, -0.5, 0)
		run(c, 0.36, function(k, dt, t)
			local down = out(seg(k, 0, 0.45), 3)
			local lean = rad(-16 * down)
			face(p, "Shut", "Smirk")
			p.swords = 0
			p.cf = body(pos, 0.12 * down, S, -0.5 * S * down, lean)
			crouch(p, g, down, lean)
			p.rh, p.lh = FREE_R:Lerp(hold(HILT), out(seg(k, 0.1, 0.55))), FREE_L:Lerp(SHEATH_L, down)
			g.bendR, g.bendL = V(0.3, -0.25, -0.62) * down, V(-0.25, -0.02, 0.05) * down
			g.power, g.frown = smooth(seg(k, 0.2, 0.7)), 0.5 + 0.5 * down
			breeze(c, dt, 0.06 * down, 0.05 * sin(t * 28))
			light(pos + mid + V(2.5, 3, 4), 2 + g.power)
			arcs(t, g.power, 16, groundArcs(pos, 2.3))
			for i, q in rings do
				local x = seg(k, (i - 1) * 0.1, (i - 1) * 0.1 + 0.42)
				local r = lerp(7.5, i % 2 == 0 and 3.6 - i * 0.3 or 3.2 + i * 0.25, out(x))
				if x <= 0 then q.p.CFrame = AWAY continue end
				q.p.Size = q.base * V(r, 5, r)
				q.p.CFrame = CFrame.new(pos + V(0, ({ 0.3, 4.6, 0.8, 5.1, 1.3, 5.6 })[i], 0)) * A(0.09 * sin(i * 2.3 + t * 9), t * (i % 2 == 0 and 9 or -9), 0.09 * cos(i * 1.7 + t * 9))
				if c.once("ring" .. i) then FX.Sound("tick", 1.1 + i * 0.16, 1) end
			end
			if c.once("in") then FX.Sound("steel", 1.1, 0.8); FX.Sound("charge", 1.8, 1) end
			cam(eye1 + V(0.5, -0.2, 1.8) * smooth(k), look1, lerp(50, 43, k), lerp(5, 1, k))
		end)
		for _, q in rings do q.p.CFrame = AWAY end
		hoop(pos + V(0, 0.4, 0), 3, 12, GOLD, 0.35, true)

		-- 2. six straight lines
		local top = V(BOSS.X, FLOOR, FRONT + 5)
		local P: { Vector3 } = { pos }
		for i = 1, 6 do
			local on = pos:Lerp(top, i / 6)
			P[i + 1] = i == 6 and top or V(clamp(on.X + (i % 2 == 1 and -side or side) * (11 - i * 0.6), -24, 24), FLOOR, on.Z)
		end
		local STEP, START, FLY = 0.172, 0.4, 0.085
		local LAST = START + 5 * STEP
		local bolts: { any }, images: { any } = {}, {}
		for i = 1, 6 do bolts[i] = thunder(volt, 9, true) end
		local function bolted(i: number, head: number, w: number, gone: number)
			local a, b = P[i] + V(0, 2.4, 0), P[i + 1] + V(0, 2.4, 0)
			bolts[i](function(u) return a:Lerp(b, u) end, acrossOf(a, b), head, w, 1.35, i * 2.7, gone)
		end
		local eye2, look2 = V(side * 17, FLOOR + 17, pos.Z + 11), V(0, FLOOR + 1, lerp(pos.Z, top.Z, 0.42))
		local eye3, look3 = V(side * 15, FLOOR + 14, lerp(pos.Z, top.Z, 0.5) + 5), V(0, FLOOR + 2.5, top.Z + 5)
		run(c, hit, function(k, dt, t)
			local i = clamp(floor((t - START) / STEP) + 1, 1, 6)
			local x = i == 6 and seg(t, LAST, hit) ^ 1.4 or seg(t, START + (i - 1) * STEP, START + (i - 1) * STEP + FLY)
			local a, b = P[i], P[i + 1]
			local dir = (b - a).Unit
			local at = a:Lerp(b, x)
			local fly = x > 0 and x < 1
			local turn = x >= 1 and P[i + 2] and (P[i + 2] - b).Unit or dir -- at a corner he already looks down the next line
			local lean = rad(fly and -44 or -20)
			face(p, "Shut", "Smirk")
			p.swords = t > START and 1 or 0
			p.cf = body(at, yawOf(turn), S, (fly and -0.4 or -0.45) * S, lean)
			if fly then flying(p, g, t) else crouch(p, g, 0.9, lean) end
			p.rh, p.lh = t <= START and hold(HILT) or hold(fly and BACK or OUT_R), TRAIL_L
			g.power, g.frown = 1.5, 1
			breeze(c, dt, 0.1, 0.06 * sin(t * 31))
			light(at + mid + V(0, 4, 3), 3)
			for j = 1, i do bolted(j, j < i and 1 or x, 1.5, 0) end
			lines(fly and at + mid or nil, dir, 7, 0.14, t)
			arcs(t, 0.9, 20, groundArcs(at, 2.2))
			if x > 0 and c.once("dash" .. i) then
				FX.Sound("zap", 1.1 + i * 0.12, 1.1); FX.Sound("swing", 1.2 + i * 0.08, 0.8); FX.Shake(0.9 + i * 0.12)
				hoop(a + V(0, 0.3, 0), 1, 7, i % 2 == 0 and GOLD or AMBER, 0.3); FX.Puffs(a + V(0, 0.3, 0), 4, 4, 0.9, DUST, 0.4, 1)
				-- what stays behind at the corner
				local shift = a + V(0, (OrbHero.STAND - 0.45) * S, 0) - c.rig.parts.Body.part.Position
				if (shift * V(1, 0, 1)).Magnitude < 60 then table.insert(images, afterimage(c, shift, i % 2 == 0 and GOLD or AMBER)) end
			end
			local e = t >= START and 1 or 0 -- a cut, not a sweep over the empty road
			local z = smooth(seg(t, 0.75, hit))
			cam(eye1:Lerp(eye2:Lerp(eye3, z), e), look1:Lerp(look2:Lerp(look3, z), e), lerp(46, lerp(60, 57, z), e), side * lerp(-3, 4, e) * (1 - 0.5 * z))
		end)

		-- 3. the blade goes home, and only then does the street fall apart
		CameraRig.Hit(1.6); FX.ImpactFrame(AMBER); FX.Shake(2.5)
		FX.Sound("zap", 0.55, 1.9); FX.Sound("cleave", 0.95, 1.4); FX.Sound("blast", 1.05, 1.1)
		local star = shockStar(c, 16)
		hoop(top + V(0, 0.3, 0), 2, 17, AMBER, 0.42); hoop(top + V(0, 0.45, 0), 1.5, 13, GOLD, 0.36); hoop(top + V(0, 0.6, 0), 1, 8, FLASH, 0.3)
		FX.Puffs(top + V(0, 0.6, 0), 8, 9, 1.5, DUST, 0.5, 2.2)
		local bits = scatter(volt, SPARKS, "spike", 36, 0.8, function(i: number): (Vector3, Vector3)
			local j = (i - 1) % 6 + 1
			return P[j]:Lerp(P[j + 1], rng:NextNumber()) + V(0, 2.4, 0), V(rng:NextNumber(-10, 10), rng:NextNumber(4, 14), rng:NextNumber(-8, 8))
		end)
		lines()
		watch(c, function(k, t)
			local T = t - hit
			local sheath = smooth(seg(T, 0.05, 0.2))
			local back = T > 0.33 -- one last flicker, back to where the ball is
			local at = back and home or top
			local rise = out(seg(T, 0.33, 0.4))
			local lean = rad(-14 * (1 - rise))
			face(p, "Shut", "Smirk")
			p.squash = Vector3.one
			p.cf = body(at, 0, S, -0.45 * S * (1 - rise), lean)
			crouch(p, g, 0.9 * (1 - rise), lean)
			p.swords = sheath < 0.9 and 1 or 0
			p.rh, p.lh = back and FREE_R or draw(1 - sheath), back and FREE_L or SHEATH_L
			g.bendR, g.bendL = V(0.3, -0.2, -0.5) * sheath * (back and 0 or 1), Vector3.zero
			g.power, g.frown = 1 - sheath, 0.6
			light(at + mid + V(0, 4, 4), 3 * (1 - k))
			star(top + mid + V(0, 0.5, -3), 9.5, seg(T, 0, 0.27))
			if sheath >= 0.9 and c.once("click") then
				FX.Sound("tick", 1.4, 1.4); FX.Sound("steel", 1.5, 0.8); spark(g.guard, 2.2, WHITE)
			end
			local gone = seg(T, 0.2, 0.36)
			for i = 1, 6 do bolted(i, 1, 1.5 * (1 + 0.15 * sin(t * 70 + i)), gone) end
			for _, q in images do q(seg(T, 0.17, 0.33)) end
			if T > 0.19 and c.once("fall") then FX.Sound("ice", 1.3, 0.8); FX.Sound("zap", 1.8, 0.7) end
			bits(T - 0.19); arcs(t, 0.7 * (1 - seg(T, 0, 0.15)), 20, groundArcs(top, 2.2))
			settle(seg(k, 0.42, 1), eye3, look3, 57, side * 2)
			if T > 0.18 and c.once("clear") then clear(false) end
		end)
		star(); bits()
		for i = 1, 6 do bolts[i]() end
	end

	------------------------------------------------------------------ the thunder wyrm, sixteen studs of it
	-- diamond plates over an amber hide, bolts for fins and whiskers, horns with a kink in them, white eyes.
	-- f(v) is the line it swims along, v0 where the head is, nothing is drawn before vmin; size = 1 is all sixteen studs
	local function wyrm(c: any): (((number) -> Vector3)?, number?, number?, number?, number?, number?) -> ()
		local m = paint(c, "ThunderWyrm")
		local dark, lit = inked(c, "ThunderWyrmInk", nil, INK, 0), inked(c, "ThunderWyrmEyes", nil, WHITE, 0)
		local rust = inked(c, "ThunderWyrmShade", nil, RUST, 0.1)
		local N, GAP, GIRTH = 17, 0.8, 1.12
		local segs: { any } = {}
		for i = 1, N do
			segs[i] = {
				hide = solid(m[1], "ball", AMBER), plate = solid(m[2], "box", GOLD), seam = solid(rust, "box", RUST), zig = solid(m[3], "box", FLASH),
				fin = solid(m[1], "spike", AMBER), fin2 = solid(m[1], "spike", AMBER), glow = solid(m[2], "spike", GOLD), glow2 = solid(m[2], "spike", GOLD), low = solid(m[1], "spike", AMBER),
			}
		end
		local legs: { any } = {}
		for _, at in { 5, 11 } do
			for s = -1, 1, 2 do
				local claws = {}
				for j = 1, 3 do claws[j] = solid(m[3], "spike", FLASH) end
				table.insert(legs, { at = at, s = s, up = solid(m[1], "tube", AMBER), low = solid(m[2], "tube", GOLD), claws = claws })
			end
		end
		local tuft: { any } = {}
		for i = 1, 5 do tuft[i] = solid(m[i % 2 == 0 and 2 or 1], "spike", i % 2 == 0 and GOLD or AMBER) end
		-- the head, in its own space: nose along -Z, one unit = its half width
		local head: { any } = {}
		local function piece(g: Instance, shape: string, color: Color3, size: Vector3, cf: CFrame, jaw: boolean?)
			table.insert(head, { p = solid(g, shape, color), size = size, cf = cf, jaw = jaw })
		end
		local function point(g: Instance, color: Color3, a: Vector3, b: Vector3, w: number, jaw: boolean?) -- a spike from a to b
			local y = (b - a).Unit
			local x = y:Cross(V(0.02, 0.1, 1)).Unit
			piece(g, "spike", color, V(w, (b - a).Magnitude, w), CFrame.fromMatrix((a + b) / 2, x, y), jaw)
		end
		local function bar(g: Instance, color: Color3, a: Vector3, b: Vector3, w: number)
			piece(g, "box", color, V(w, w, (b - a).Magnitude * 1.1), CFrame.lookAt((a + b) / 2, b) * A(0, 0, pi / 4))
		end
		piece(m[1], "ball", AMBER, V(2.05, 1.6, 2.2), CFrame.new(0, 0.1, 0.15))
		piece(m[2], "box", GOLD, V(1.05, 1.05, 1.7), CFrame.new(0, 0.42, -0.1) * A(rad(-8), 0, 0) * A(0, 0, pi / 4)) -- brow plate
		piece(m[1], "ball", AMBER, V(1.35, 0.85, 2.4), CFrame.new(0, 0, -1.3))
		piece(m[2], "box", GOLD, V(0.66, 0.66, 2.05), CFrame.new(0, 0.2, -1.35) * A(rad(-7), 0, 0) * A(0, 0, pi / 4)) -- snout ridge
		piece(m[2], "ball", GOLD, V(1.25, 0.62, 0.7), CFrame.new(0, 0.1, -2.25))
		piece(m[3], "box", FLASH, V(0.2, 0.12, 0.8), CFrame.new(0.12, 0.98, -0.2) * A(rad(-8), 0.42, 0)) -- a bolt painted on the forehead
		piece(m[3], "box", FLASH, V(0.2, 0.12, 0.8), CFrame.new(-0.06, 0.8, -0.82) * A(rad(-16), -0.42, 0))
		piece(dark, "ball", INK, V(1.1, 0.55, 2.1), CFrame.new(0, -0.32, -0.95)) -- the inside of the mouth
		piece(m[1], "ball", AMBER, V(1.1, 0.42, 2.2), CFrame.new(0, -0.2, -1), true)
		piece(m[2], "box", GOLD, V(0.46, 0.46, 1.7), CFrame.new(0, -0.32, -1.05) * A(0, 0, pi / 4), true)
		point(m[2], GOLD, V(0, -0.3, -1.75), V(0, -1.3, -1.1), 0.45, true)
		for s = -1, 1, 2 do
			piece(dark, "ball", INK, V(0.22, 0.2, 0.28), CFrame.new(s * 0.32, 0.26, -2.5))
			piece(dark, "ball", INK, V(0.46, 0.74, 1.12), CFrame.new(s * 0.74, 0.4, -0.75) * A(0, 0, s * 0.35))
			piece(lit, "ball", WHITE, V(0.46, 0.44, 0.8), CFrame.new(s * 0.82, 0.38, -0.8) * A(rad(-14), 0, s * 0.35))
			piece(rust, "box", RUST, V(0.44, 0.26, 1.45), CFrame.new(s * 0.7, 0.8, -0.78) * A(rad(-22), 0, s * -0.35)) -- brow, angry
			for j = 0, 2 do point(m[3], FLASH, V(s * 0.5, -0.1, -2.1 + j * 0.42), V(s * 0.48, -0.75 + j * 0.13, -2.18 + j * 0.42), 0.24) end
			for j = 0, 1 do point(m[3], FLASH, V(s * 0.4, -0.08, -1.9 + j * 0.45), V(s * 0.42, 0.42, -1.98 + j * 0.45), 0.2, true) end
			-- horns: a stroke up, a kink back, a stroke up again
			local h = { V(s * 0.5, 0.75, 0.1), V(s * 0.95, 1.75, 0.55), V(s * 0.8, 1.6, 1.45), V(s * 1.35, 2.95, 2.5) }
			bar(m[3], FLASH, h[1], h[2], 0.32); bar(m[3], FLASH, h[2], h[3], 0.27)
			point(m[3], FLASH, h[3] - (h[4] - h[3]) * 0.1, h[4], 0.4)
			point(m[2], GOLD, h[2], h[2] + V(s * 0.55, 0.85, -0.3), 0.28)
			point(m[1], AMBER, V(s * 0.85, -0.05, 0.1), V(s * 2.05, -0.35, 1.15), 0.62) -- cheek fins
			point(m[2], GOLD, V(s * 0.85, 0.2, 0.3), V(s * 1.8, 0.65, 1.5), 0.5)
		end
		local mane: { any } = {}
		for i = 1, 14 do mane[i] = solid(m[i % 2 == 0 and 2 or 1], "spike", i % 2 == 0 and GOLD or AMBER) end
		local whiskers = { thunder(m, 7), thunder(m, 7) }
		local shown = true
		local function tube(q: any, a: Vector3, b: Vector3, w: number)
			q.Size, q.CFrame = V((b - a).Magnitude * 1.1, w, w), CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.0001)) * A(0, pi / 2, 0)
		end
		local function hide(q: any) for _, d in q do d.CFrame = AWAY end end
		return function(f: ((number) -> Vector3)?, v0: number?, vmin: number?, size: number?, t: number?, jaw: number?)
			if not f or not v0 or not vmin or not size or not t or size < 0.05 then
				if shown then
					shown = false
					for _, q in segs do hide(q) end
					for _, q in legs do q.up.CFrame, q.low.CFrame = AWAY, AWAY; hide(q.claws) end
					hide(tuft); hide(mane)
					for _, q in head do q.p.CFrame = AWAY end
					whiskers[1](); whiskers[2]()
				end
				return
			end
			shown = true
			local gap, R = GAP * size, GIRTH * size
			local v = v0
			local last = f(v)
			local face0: Vector3? = nil
			local tail, tailDir = last, V(0, 0, 1)
			local joints: { [number]: { any } } = {}
			for i, q in segs do
				local pace = math.max((f(v) - f(v - 0.004)).Magnitude / 0.004, 0.5)
				v -= gap / pace
				local here = f(v)
				local len = (last - here).Magnitude
				if v < vmin or len < 0.01 then hide(q) last = here continue end
				local u = i / N
				local r = R * (0.74 + 0.4 * sin(math.min(1, u * 1.5) * pi)) * (1 - 0.84 * u ^ 2.4)
				local dir = (last - here) / len
				if i <= 2 then face0 = face0 and (face0 + dir) or dir end
				local at = (last + here) / 2
				local see = lensFrom(at)
				local flat = see - dir * see:Dot(dir)
				flat = flat.Magnitude > 0.05 and flat.Unit or V(0, 1, 0)
				local cf = CFrame.lookAt(at, at + dir, flat)
				q.hide.Size, q.hide.CFrame = V(r * 2, r * 2, len * 2), cf
				local d = r * 1.16
				q.plate.Size, q.plate.CFrame = V(d, d, len * 0.92), cf * CFrame.new(0, r * 0.3, 0) * A(0, 0, pi / 4)
				q.seam.Size, q.seam.CFrame = V(d * 0.98, d * 0.98, len * 0.16), cf * CFrame.new(0, r * 0.3, len * 0.5) * A(0, 0, pi / 4)
				q.zig.Size, q.zig.CFrame = V(r * 0.26, r * 0.2, len * 1.3), cf * CFrame.new(0, r * 1.12, 0) * A(0, (i % 2 == 0 and 1 or -1) * 0.62, 0)
				-- each fin is a little bolt: up, then a kink and back
				local up = V(0, 1, 0) - dir * dir.Y
				up = up.Magnitude > 0.1 and up.Unit or flat
				local big = (i % 2 == 0 and 1 or 0.62) * (0.92 + 0.16 * math.noise(i * 2.7, t * 9))
				local d1, d2 = (up - dir * 0.35).Unit, (up * 0.62 - dir * 1.1).Unit
				local root = at + up * r * 0.55
				local kink = root + d1 * r * 1.35 * big + dir * r * 0.35
				tongue(q.fin, root, d1, r * 2 * big, r * 1.25); tongue(q.fin2, kink, d2, r * 2.3 * big, r * 0.95)
				tongue(q.glow, root + see * 0.2, d1, r * 1.6 * big, r * 0.75); tongue(q.glow2, kink + see * 0.2, d2, r * 1.6 * big, r * 0.5)
				tongue(q.low, at - up * r * 0.7, (-up * 0.6 - dir * 1.3).Unit, r * 1.4, r * 0.8)
				joints[i] = { at = at, dir = dir, up = up, r = r }
				tail, tailDir, last = here, -dir, here
			end
			for i, q in legs do
				local j = joints[q.at]
				if not j then q.up.CFrame, q.low.CFrame = AWAY, AWAY; hide(q.claws) continue end
				local o = j.up:Cross(j.dir).Unit * q.s
				local kick = 0.35 * sin(t * 13 + i * 1.6)
				local a = j.at + o * j.r * 0.7 - j.up * j.r * 0.3
				local knee = a + (o * 0.95 - j.up * 0.5 - j.dir * (0.4 + kick)) * R * 1.15
				local paw = knee + (o * 0.25 - j.up * 0.9 + j.dir * (0.9 + kick)) * R * 0.95
				tube(q.up, a, knee, R * 0.52); tube(q.low, knee, paw, R * 0.38)
				for n, d in q.claws do tongue(d, paw, (j.dir - j.up * 0.55 + o * (n - 2) * 0.6).Unit, R * 0.85, R * 0.3) end
			end
			for i, d in tuft do
				if v < vmin then d.CFrame = AWAY continue end
				local side = tailDir:Cross(lensFrom(tail))
				side = side.Magnitude > 0.05 and side.Unit or V(1, 0, 0)
				tongue(d, tail - tailDir * 0.3, (tailDir + side * (i - 3) * 0.42).Unit, R * (2.8 - abs(i - 3) * 0.6) * (i % 2 == 0 and 0.75 or 1), R * 0.7)
			end
			-- the head
			local fwd = face0 and face0.Unit or (f(v0) - f(v0 - 0.01) + V(0, 0, -0.0001)).Unit
			local H = R * 1.42
			local at = CFrame.lookAt(f(v0) + fwd * H * 0.5, f(v0) + fwd * H * 2, abs(fwd.Y) > 0.96 and V(0, 0, 1) or V(0, 1, 0))
			local hinge = CFrame.new(0, -0.3, 0.1) * A(-(jaw or 0.4), 0, 0)
			for _, q in head do
				local rel = q.jaw and hinge * q.cf or q.cf
				q.p.Size, q.p.CFrame = q.size * H, at * CFrame.new(rel.Position * H) * rel.Rotation
			end
			for i, d in mane do
				local a = (i - 0.5) / 14 * pi * 2
				local o = V(sin(a), cos(a), 0)
				local wave = (i % 2 == 0 and 1 or 0.75) * (1 + 0.3 * math.noise(i * 4.1, t * 9))
				tongue(d, at * (V(o.X * 0.7, o.Y * 0.6 + 0.1, 0.6) * H), at:VectorToWorldSpace(V(o.X * 0.95, o.Y * 0.95 + 0.12, 1)).Unit, 2.1 * H * wave, 0.75 * H)
			end
			for i, draw0 in whiskers do
				local s = i == 1 and 1 or -1
				draw0(function(u: number): Vector3
					return at * (V(s * (0.5 + 1.9 * sin(u * 2.1)), 0.05 + 0.5 * u, -2.2 + 4.6 * u) * H)
				end, at.UpVector, 1, 0.3 * H, 0.32 * H, i)
			end
		end
	end

	------------------------------------------------------------------ R: what he dreams about
	function scenes.ThunderWyrmZigzag(c)
		local small, home = c.S, c.pos
		local p, S, pos = begin(c, 2.1)
		pos = stand(c, 9, 25, 29)
		local hit = c.data.HitAt
		local mid = V(0, OrbHero.STAND * S, 0)
		local flip = pos.X > 0 and -1 or 1
		local clear = clearing(c, -40)
		clear(true)
		local volt = paint(c, "ThunderBolt")
		local g = gear(c, volt)
		p.bladeR = CFrame.new()
		local light = backlight(c)
		local arcs, shoulders = crackle(volt, 6), crackle(volt, 7)
		local lines = streaks(volt, 18)

		-- 1. asleep on his heels, the hand resting on the grip, the street gone dark
		FX.Mood(hex("8FA0D8"), -0.5, 0.35, -0.45)
		local motes: { any } = {}
		for i = 1, 14 do motes[i] = { p = solid(volt[i % 3 == 0 and 3 or 2], "box", i % 3 == 0 and FLASH or GOLD), a = rng:NextNumber(0, pi * 2), r = rng:NextNumber(3, 7.5), y = rng:NextNumber(), s = rng:NextNumber(0.1, 0.22) } end
		local function drift(t: number, power: number)
			for i, q in motes do
				if power < 0.03 then q.p.CFrame = AWAY continue end
				local y = (q.y + t * 0.16) % 1
				local s = q.s * power * sin(y * pi)
				q.p.Size, q.p.CFrame = V(s, s * 2.2, s) + V(0.01, 0.01, 0.01), CFrame.new(pos + V(sin(q.a + t * 0.25) * q.r, y * 7, cos(q.a + t * 0.25) * q.r)) * A(t + i, i, 0.6)
			end
		end
		local function kneel(k: number) -- k = 0 upright, 1 bowed over the hilt
			local lean = rad(lerp(-4, -27, k))
			p.squash = Vector3.one
			p.cf = body(pos, 0.08 * (1 - k), S, -0.56 * S, lean)
			seiza(p, g, 1, lean)
			p.swords, p.rh, p.lh = 0, hold(HILT), SHEATH_L
			g.bendR, g.bendL = V(0.3, -0.25, -0.62), V(-0.25, -0.02, 0.05)
		end
		run(c, 1.0, function(k, dt, t)
			face(p, "Shut", "Smirk")
			kneel(0)
			p.cf += V(0, 0.05 * sin(t * 4), 0) -- breathing
			g.power, g.frown, g.fury = 0, 0.35, 0
			breeze(c, dt, 0.01, 0.03 * sin(t * 3))
			light(pos + mid + V(2.8, 3.5, 4.5), 2.6)
			drift(t, smooth(seg(k, 0, 0.3)))
			if c.once("in") then FX.Sound("wind", 0.7, 0.9, 1) end
			if k > 0.5 and c.once("drip") then FX.Sound("tick", 0.8, 0.9); hoop(pos + V(0, 0.2, 0), 2, 9, GOLD, 0.7, true) end
			local e = 1 - (1 - k) ^ 2
			local a = lerp(-0.95, -0.42, e)
			local far = lerp(14.5, 11.6, e)
			cam(pos + V(sin(a) * far, mid.Y + lerp(1.6, -0.5, e), -cos(a) * far), pos + mid + V(0, -1.25, 0), lerp(44, 39, k), lerp(4, 0, k))
		end)

		-- 2. a spark at the guard; the eyes open
		local EYES = 1.24
		run(c, 1.6, function(k, dt, t)
			local bow = out(seg(k, 0, 0.35), 3)
			local wake = seg(t, EYES, EYES + 0.05)
			local shiver = V(sin(t * 90), 0, cos(t * 77)) * 0.03 * wake
			face(p, wake > 0 and "None" or "Shut", "Smirk")
			kneel(bow)
			p.cf += shiver
			g.power, g.frown, g.fury = 0.5 + wake, 0.4 + 0.6 * bow, wake * (1.25 - 0.25 * seg(t, EYES, EYES + 0.14))
			breeze(c, dt, 0.09 * wake, 0.06 * sin(t * 33) * wake)
			light(pos + mid + V(2, 4, 4.5), 2.6 + wake)
			drift(t, 1 - wake)
			if t > 1.03 and c.once("spark") then
				spark(g.guard, 3, WHITE); FX.Sound("steel", 1.5, 1.4); FX.Sound("zap", 1.9, 1); FX.Shake(0.5)
				FX.Burst(g.guard, "spark", 12, FLASH, GOLD, 15, 0.8, 0.35)
			end
			if wake > 0 and c.once("eyes") then
				FX.Sound("zap", 0.8, 1.6); FX.Sound("charge", 1.1, 1.2); FX.Shake(1.4); FX.Flash(FLASH, 0.3, 0.14)
				FX.Mood(hex("FFD27A"), -0.3, 0.12, -0.1)
				hoop(pos + V(0, 0.3, 0), 2, 13, AMBER, 0.4); hoop(pos + V(0, 0.45, 0), 2, 10, GOLD, 0.35, true)
			end
			arcs(t, 1.6 * wake, 18, groundArcs(pos, 3))
			local at = p.cf
			shoulders(t, 1.7 * wake, 16, function(i: number): (Vector3, Vector3)
				local s = i % 2 == 0 and 1 or -1
				local from = at * (V(s * 0.8, 0.35, 0.25) * S)
				return from, from + V(s * rng:NextNumber(1.2, 3.4), rng:NextNumber(0.8, 3.6), rng:NextNumber(0, 1.5))
			end)
			local e = smooth(seg(k, 0, 0.5))
			local a = lerp(-0.42, -0.14, e)
			local far = lerp(11.6, 7.8, e)
			cam(pos + V(sin(a) * far, mid.Y + lerp(-0.5, -1.35, e), -cos(a) * far), pos + mid + V(0, lerp(-1.25, -1.05, e), -0.6 * e), lerp(39, 43, e), lerp(0, -5, e))
		end)
		drift(0, 0)

		-- 3. nothing left of him but the line he runs on
		local GO, GONE = 1.68, 2.2
		local gate = V(pos.X * 0.6, FLOOR, 9)
		local bolt, twin, third = thunder(volt, 15, true), thunder(volt, 19), thunder(volt, 11)
		local dir = (gate - pos).Unit
		local yaw = yawOf(dir)
		local wide = acrossOf(pos, gate)
		local function lane(u: number): Vector3 return pos:Lerp(gate, u) + V(0, 3.2, 0) end
		local eyeA, lookA = pos + V(sin(-0.14) * 7.8, mid.Y - 1.35, -cos(-0.14) * 7.8), pos + mid + V(0, -1.05, -0.6)
		local eye3, look3 = eyeA, lookA
		run(c, 2.6, function(k, dt, t)
			local go = smooth(seg(t, GO - 0.06, GO + 0.05))
			local e = seg(t, GO, 2.6)
			e = 0.4 * e + 0.6 * e * e
			local fade = seg(t, GONE - 0.12, GONE + 0.1) -- he thins out into the bolt
			local at = pos:Lerp(gate, e)
			local lean = rad(lerp(-27, -40, go))
			face(p, "None", "Open")
			p.swords = go > 0.3 and 1 or 0
			p.squash = V(1 - 0.5 * fade, 1 + 0.5 * fade, 1 - 0.5 * fade)
			p.scale = math.max(0.05, S * (1 - fade))
			p.cf = fade < 1 and body(at + V(0, 1.4 * fade * S, 0), yaw, p.scale, lerp(-0.5, -0.1, go) * p.scale, lean) or AWAY
			if go < 0.3 then crouch(p, g, 1, lean) else flying(p, g, t) end
			p.rh, p.lh = hold(HILT):Lerp(hold(BACK), go), SHEATH_L:Lerp(TRAIL_L, go)
			g.power, g.frown, g.fury = 2 * (1 - fade), 1, fade < 0.8 and 1 or 0
			breeze(c, dt, 0.13, 0.05 * sin(t * 31))
			light(at + V(0, 6, 3), 3)
			if go > 0 and c.once("go") then
				FX.Sound("zap", 0.7, 1.8); FX.Sound("lunge", 0.9, 1.5); FX.Sound("blast", 1.1, 1.2); FX.Shake(2.2); CameraRig.Hit(0.5)
				FX.SpeedLines(0.9, GOLD); FX.Flash(FLASH, 0.3, 0.12)
				hoop(pos + V(0, 0.3, 0), 2, 16, AMBER, 0.4); hoop(pos + V(0, 0.45, 0), 1.5, 11, GOLD, 0.35)
				FX.Puffs(pos + V(0, 0.4, 3.5), 7, 7, 1.1, DUST, 0.45, 1.4)
			end
			if fade > 0.5 and c.once("gone") then
				FX.Sound("zap", 0.6, 1.8); FX.Sound("void", 1.2, 1.1); FX.Shake(2)
				local o = at + V(0, 3.2, 0)
				for i = 0, 2 do hoop(CFrame.lookAt(o - dir * i * 1.6, o + dir * 9) * A(pi / 2, 0, 0), 1, 9 - i * 2, i == 1 and FLASH or GOLD, 0.4 + i * 0.06, true) end
			end
			if e > 0 then
				local fat = lerp(1.7, 2.6, fade)
				bolt(lane, wide, e, fat, 1.3, 3); twin(lane, wide, e, fat * 0.42, 2.5, 8.4)
				third(lane, V(0, 1, 0), e, fat * 0.5 * fade, 2, 5.2)
				lines(at + V(0, 3.4, 0), dir, 12 * math.min(1, e * 4), 0.17, t)
				if every(t, dt, 13) then hoop(at + V(0, 0.3, 0), 1, 7, GOLD, 0.35); FX.Sound("zap", rng:NextNumber(1.3, 1.8), 0.5); FX.Shake(1) end
			end
			arcs(t, 1.3, 22, groundArcs(at, 2.8))
			shoulders(t, 1.5, 22, function(i: number): (Vector3, Vector3) -- off the head of the bolt
				local a = i * 0.9 + rng:NextNumber(-0.4, 0.4)
				local o = at + V(0, 3.3, 0)
				return o, o + V(cos(a), sin(a) * 0.8, 0) * rng:NextNumber(2, 4.6) - dir * rng:NextNumber(-1, 3)
			end)
			local chase = smooth(seg(t, 1.64, 1.9))
			local orbit = smooth(seg(t, 1.9, 2.6))
			local eye = at + V(flip * lerp(8, 10, orbit), lerp(2.2, 5.4, orbit), lerp(-9, 7, orbit))
			eye3, look3 = eyeA:Lerp(eye, chase), lookA:Lerp(at + V(0, 2.8, 0) - dir * lerp(1.2, -4, orbit), chase)
			cam(eye3, look3, lerp(43, 66, chase), flip * lerp(0, lerp(9, -4, orbit), chase))
		end)
		lines()

		-- 4. it comes out of the line with its jaws open, and takes the street from bottom to top
		p.squash, p.scale = Vector3.one, S
		local beast = wyrm(c)
		local from4 = V(gate.X, FLOOR + 4.4, gate.Z + 3)
		local far4 = from4.Z - (FRONT + 6.5)
		local function line4(v: number): Vector3 -- it winds as it flies
			return V(gate.X * (1 - v) + 2.6 * sin(v * 10) * (1 - 0.7 * v), from4.Y + 1.2 + 1.9 * sin(v * 10 + 1.3) * (1 - 0.5 * v), from4.Z - far4 * v)
		end
		local split, splitTwin = thunder(volt, 21, true), thunder(volt, 25)
		local a4, b4 = V(pos.X, FLOOR + 0.5, 36), V(BOSS.X, FLOOR + 0.5, FRONT + 4)
		local function road(u: number): Vector3 return a4:Lerp(b4, u) end
		local stones = scatter({ inked(c, "ThunderStones", INK) }, STONES, "box", 26, 1, function(i: number): (Vector3, Vector3)
			return road(lerp(0.45, 1, i / 26)), V((i % 2 == 0 and 1 or -1) * rng:NextNumber(5, 13), rng:NextNumber(10, 19), rng:NextNumber(-3, 3))
		end)
		local eye4, look4 = eye3, look3
		run(c, hit, function(k, dt, t)
			p.cf = AWAY
			g.power, g.fury = 0, 0
			local v = 1.02 * (0.45 * k + 0.55 * k * k) + 0.12 * math.min(1, k * 6) * (1 - k)
			local h = line4(v)
			if c.once("burst") then
				FX.Sound("void", 0.7, 1.7, 1); FX.Sound("zap", 0.45, 2); FX.Sound("blastBig", 0.9, 1.3); FX.Shake(2.8); FX.Flash(GOLD, 0.32, 0.18); CameraRig.Hit(0.6)
				for i = 1, 3 do hoop(CFrame.new(from4 + V(0, 1, -i)) * A(pi / 2, 0, 0), 2, 8 + i * 3, i == 2 and FLASH or i == 1 and GOLD or AMBER, 0.35 + i * 0.05, i == 2) end
			end
			beast(line4, v, -0.6, out(seg(k, 0, 0.16), 2), t, 0.35 + 0.3 * k + 0.12 * sin(t * 30))
			light(h + V(0, 7, 3), 3)
			-- the road opens behind it
			local u = clamp((a4.Z - h.Z) / (a4.Z - b4.Z), 0, 1)
			split(road, V(1, 0, 0), u, 2.6, 1.7, 6.3); splitTwin(road, V(1, 0, 0), u, 0.9, 4, 2.2)
			bolt(lane, wide, 1, 2.6 * (1 - k), 1.3, 3, seg(k, 0.1, 0.35)); twin(lane, wide, 1, 1.3, 2.5, 8.4, seg(k, 0.1, 0.35)); third()
			stones(seg(k, 0.25, 1) > 0 and (t - 2.75) or nil)
			arcs(t, 1.7, 22, groundArcs(V(h.X, FLOOR, h.Z), 3.4))
			shoulders(t, 1.6, 20, function(i: number): (Vector3, Vector3) -- sparks between the teeth and off the back
				local o = line4(v - (i % 4) * 0.09)
				return o, o + V(rng:NextNumber(-4, 4), rng:NextNumber(0, 4.5), rng:NextNumber(-3, 1))
			end)
			if every(t, dt, 15) then
				FX.Burst(h + V(0, -0.6, -4), "spark", 8, FLASH, GOLD, 24, 1.1, 0.35); FX.Shake(1.2 + k)
				FX.Puffs(V(h.X, FLOOR + 0.5, h.Z + 2), 3, 7, 1.6, DUST, 0.5, 2.6)
			end
			-- the lens is dragged along beside its jaw
			local eye = V(clamp(h.X + flip * lerp(12, 15.5, k), -34, 34), FLOOR + lerp(4, 7.2, k), h.Z + lerp(-8.5, 0.5, smooth(k)))
			local to = V(h.X, h.Y + lerp(0.2, -0.2, k), h.Z + lerp(3.2, 1.4, k))
			local swing = smooth(seg(k, 0, 0.14))
			eye4, look4 = eye3:Lerp(eye, swing), look3:Lerp(to, swing)
			cam(eye4, look4, lerp(62, 60, k), flip * lerp(7, -5, k))
		end)

		-- 5. from above: up the street and down again, a bolt for every pass
		local mark = V(BOSS.X, FLOOR + 6, FRONT + 3)
		local foot = V(mark.X, FLOOR, mark.Z)
		CameraRig.Hit(2); FX.ImpactFrame(AMBER); FX.Shake(3); FX.Mood(hex("FFE9A8"), -0.1, 0.3, 0)
		FX.Sound("blastBig", 0.55, 2); FX.Sound("zap", 0.4, 2); FX.Sound("sub", 0.55, 1.5); FX.Sound("cleave", 0.7, 1.5)
		local star = shockStar(c, 18)
		hoop(foot + V(0, 0.3, 0), 3, 24, AMBER, 0.48); hoop(foot + V(0, 0.45, 0), 2, 18, GOLD, 0.42); hoop(foot + V(0, 0.6, 0), 1.5, 12, FLASH, 0.35)
		FX.Puffs(foot + V(0, 0.6, 2), 11, 14, 2, DUST, 0.55, 3)
		local bits = scatter(volt, SPARKS, "spike", 30, 1.2, function(): (Vector3, Vector3)
			local a = rng:NextNumber(0, pi * 2)
			return mark + V(0, 0, 2), V(cos(a) * 24, rng:NextNumber(4, 22), abs(sin(a)) * 20)
		end)
		lines(); bolt(); twin(); third()
		local x5 = clamp(home.X, -25, 25)
		local topZ, lowZ = FRONT + 6, math.max(home.Z, 24)
		-- v runs 0..3: down, up, and down to where the ball belongs
		local function lap(v: number): Vector3
			local e = (1 - cos(pi * v)) / 2
			local swing = (v < 2 and 4.2 or 3) * sin(pi * v)
			return V(lerp(mark.X, x5, smooth(math.min(1, v * 1.4))) + swing, FLOOR + 3.4, lerp(topZ, v > 2 and home.Z or lowZ, e))
		end
		local passes = { thunder(volt, 17, true), thunder(volt, 17, true), thunder(volt, 17, true) }
		local shards = scatter(volt, SPARKS, "spike", 36, 1.1, function(i: number): (Vector3, Vector3)
			return lap(i / 12), V(rng:NextNumber(-9, 9), rng:NextNumber(4, 12), rng:NextNumber(-6, 6))
		end)
		local T0, T1 = 0.12, 0.84
		watch(c, function(_, t)
			local T = t - hit
			local v = 3 * seg(T, T0, T1)
			local land = smooth(seg(T, T1 - 0.02, T1 + 0.14))
			local on = v > 0
			local at, ahead = lap(v), lap(v + 0.02)
			local turn = yawOf(ahead - at)
			p.scale, p.squash = lerp(S, small, land), Vector3.one
			face(p, "Shut", "Smirk")
			g.fury, g.power, g.frown = 0, on and 1.5 * (1 - land) or 0, 0.6
			local base = V(at.X, FLOOR + 1.3, at.Z):Lerp(home, land)
			p.cf = on and body(base, (T < T1 and turn or 0) * (1 - land), p.scale, 0, rad(-55 * (1 - land))) or AWAY
			if land < 0.5 then flying(p, g, t) else crouch(p, g, 0, 0); g.bendR, g.bendL = Vector3.zero, Vector3.zero end
			p.swords = land < 0.6 and 1 or 0
			p.rh, p.lh = hold(BACK):Lerp(FREE_R, land), TRAIL_L:Lerp(FREE_L, land)
			light(base + V(0, 7, 3), 3 * (1 - land))
			star(mark - (eye4 - look4).Unit * 6, 15, seg(T, 0, 0.34)); stones(t - 2.75); bits(T)
			local old = seg(T, 0.2, 0.36)
			split(road, V(1, 0, 0), 1, 2.6, 1.7, 6.3, old); splitTwin(road, V(1, 0, 0), 1, 0.9, 4, 2.2, old)
			-- the wyrm flies with the ball now, folding itself into it when he lands
			if T < T0 then
				beast(line4, 1.02 + 0.05 * T / T0, -0.6, 1, t, 0.75)
			else
				beast(function(u) return lap(math.max(u, 0)) + V(0, u < 0 and u * 6 or 0, 0) end, v, 0, lerp(1, 0.92, seg(T, T0, 0.3)) * (1 - smooth(seg(T, T1 - 0.1, T1 + 0.06))), t, 0.6)
			end
			local gone = seg(T, T1 + 0.08, T1 + 0.26)
			for i, q in passes do
				q(function(u) return lap(i - 1 + u) end, V(1, 0, 0), clamp(v - (i - 1), 0, 1), 2 * (1 + 0.12 * sin(t * 60 + i)), 1.7, i * 4.7, gone)
				if v > i - 0.5 and c.once("pass" .. i) then
					FX.Sound("zap", 0.9 + i * 0.15, 1.3); FX.Shake(1.4)
				end
				if v > i - 0.02 and c.once("turn" .. i) then
					local o = lap(i)
					hoop(V(o.X, FLOOR + 0.4, o.Z), 1.5, 11, i == 2 and FLASH or GOLD, 0.4); FX.Burst(o, "spark", 10, FLASH, GOLD, 28, 1.4, 0.4)
				end
			end
			arcs(t, on and 1.5 * (1 - land) or 0, 20, groundArcs(base, 3)); shoulders(t, 0, 20, groundArcs(base, 3))
			if gone > 0 and c.once("fall") then FX.Sound("ice", 1.1, 0.9); FX.Sound("zap", 1.8, 0.7) end
			shards(T - T1 - 0.06)
			if land > 0.5 and c.once("home") then hoop(home + V(0, 0.3, 0), 1, 8, GOLD, 0.24); FX.Sound("land", 0.9, 1) end
			settle(seg(T, 0.08, 0.5), eye4, look4, 60, flip * -5)
			if T > 0.3 and c.once("clear") then clear(false) end
		end)
		star(); stones(); bits(); shards(); split(); splitTwin(); beast()
		for _, q in passes do q() end
	end

	return scenes
end
