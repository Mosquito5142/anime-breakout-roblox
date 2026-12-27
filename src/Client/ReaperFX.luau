--!strict
-- The Orange Spike Soul Reaper's own shapes, drawn the same way in his scenes and on the street:
-- MakeCrescent = the moon he cuts out of the air, MakeMask = the half-mask of his R with the golden eyes behind it,
-- Wear = the mask on the live ball after an R. Crescent / Blink / Twins = Q and R, E and the awakened moons in play.
-- Flat cel paint on SmoothPlastic, one ink outline per group: nothing in this file glows by material.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FX = require(script.Parent:WaitForChild("FX"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local V, A = Vector3.new, CFrame.Angles
local hex = Color3.fromHex
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp
local FLOOR = GameConfig.ARENA_ORIGIN.Y
local AWAY = CFrame.new(0, -120, 0)
local MATTE = Enum.Material.SmoothPlastic
local WHITE = Color3.new(1, 1, 1)

export type Tones = { ink: Color3, rim: Color3, body: Color3, core: Color3, edge: Color3, wisp: Color3 }
local ReaperFX = {
	Moon = { ink = hex("0B1130"), rim = hex("56C8FF"), body = hex("2C4FC4"), core = hex("1B2A6B"), edge = hex("EAFBFF"), wisp = hex("56C8FF") } :: Tones,
	Eclipse = { ink = hex("0A0510"), rim = hex("E0203A"), body = hex("1B1F4E"), core = hex("0C0A20"), edge = hex("FFE3DC"), wisp = hex("A3122E") } :: Tones,
	Gold = hex("FFC21F"),
	Crimson = hex("C4162C"),
	Night = hex("16091A"),
	Bone = hex("F4F1E8"),
	MASK_TIME = 6, -- seconds of play the mask stays on after an R
}
local PALE, ROBE, DUST, BLUEDUST = hex("E8E8EE"), hex("1F2A4A"), hex("C2C6D2"), hex("3C4A78")

------------------------------------------------------------------ paint
-- parts in one group melt into one flat shape with one outline
local function group(name: string, color: Color3, fill: number, ink: Color3?): Model
	local m, hl = Instance.new("Model"), Instance.new("Highlight")
	m.Name = name
	hl.FillColor, hl.FillTransparency = color, fill
	hl.OutlineColor, hl.OutlineTransparency = ink or WHITE, ink and 0 or 1
	hl.DepthMode, hl.Parent = Enum.HighlightDepthMode.Occluded, m
	m.Parent = FX.Folder
	return m
end
local function solid(m: Instance, shape: string, color: Color3): BasePart
	local q: any
	if shape == "box" or shape == "ball" then
		q = Instance.new("Part")
		if shape == "ball" then
			local s = Instance.new("SpecialMesh")
			s.MeshType, s.Parent = Enum.MeshType.Sphere, q
		end
	else
		q = Kit:WaitForChild(shape == "spike" and "IceSpike" or shape):Clone()
	end
	q.Name = "ReaperPaint"
	q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
	q.Material, q.Transparency, q.Color, q.CFrame, q.Parent = MATTE, 0, color, AWAY, m
	return q
end
local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
	FX.Ring(where, r0, r1, color, t).Material = MATTE
end
local function play(time: number, each: (number, number) -> (), done: () -> ())
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t >= time then
			conn:Disconnect()
			done()
		else
			each(t / time, t)
		end
	end)
end
local function up(p: Vector3, y: number): Vector3
	return V(p.X, FLOOR + y, p.Z)
end

------------------------------------------------------------------ the crescent
-- A sickle moon flying belly first. draw(cf, r, w, open): cf stands on the very front of the blade and LOOKS THE WAY IT
-- FLIES, the moon lies in its X-Z plane. Both horns sweep back from there and the tongues of energy stream off the hollow
-- side, so nothing jagged is ever ahead of the edge. r = radius of the edge, w = how deep the belly is,
-- open = how far the horns reach round (radians to each side). draw() puts it away.
function ReaperFX.MakeCrescent(name: string, n: number, tones: Tones): ((CFrame?, number?, number?, number?) -> (), () -> ())
	local rim, heart, edge = group(name, tones.rim, 0.15, tones.ink), group(name .. "Core", tones.body, 0.1), group(name .. "Edge", tones.edge, 0)
	local list: { any } = {}
	for i = 1, n do
		list[i] = { rim = solid(rim, "box", tones.rim), body = solid(heart, "box", tones.body), edge = solid(edge, "box", tones.edge) }
		if i % 2 == 0 and i > n * 0.12 and i < n * 0.9 then
			list[i].wisp = solid(rim, "spike", tones.wisp)
		end
	end
	local shown = true
	local function draw(cf: CFrame?, r: number?, w: number?, open: number?)
		if not cf or not r or not w or w < 0.05 then
			if shown then
				shown = false
				for _, q in list do
					for _, d in q do d.CFrame = AWAY end
				end
			end
			return
		end
		shown = true
		local span = open or 1.25
		local beat = os.clock() * 7
		local thick = 0.16 + w * 0.05
		for i, q in list do
			local u = (i - 0.5) / n
			local belly = sin(u * pi) ^ 0.85
			local deep = w * belly + 0.03
			local long = r * 2 * span / n * 1.1
			local turn = span - 2 * span * u
			local at = cf * CFrame.new(0, 0, r) * A(0, turn, 0) * CFrame.new(0, 0, -r)
			q.rim.Size, q.rim.CFrame = V(long, thick, deep), at * CFrame.new(0, 0, deep / 2)
			q.edge.Size, q.edge.CFrame = V(long, thick * 1.5, math.max(0.03, deep * 0.1)), at * CFrame.new(0, 0, deep * 0.05)
			if belly > 0.2 then
				q.body.Size, q.body.CFrame = V(long, thick * 1.35, deep * 0.62), at * CFrame.new(0, 0, deep * 0.5)
			else
				q.body.CFrame = AWAY
			end
			if q.wisp then
				local len = deep * (0.75 + 0.6 * math.noise(i * 3.7, beat)) + 0.05
				q.wisp.Size = V(long * 1.9, len, thick * 0.8)
				-- leans back towards the line of flight, like a flame in the wind
				q.wisp.CFrame = at * CFrame.new(0, 0, deep * 0.86) * A(0, -turn * 0.75, 0) * CFrame.new(0, 0, len / 2) * A(pi / 2, 0, 0)
			end
		end
	end
	return draw, function()
		rim:Destroy()
		heart:Destroy()
		edge:Destroy()
	end
end

------------------------------------------------------------------ the mask
local GOLD_EYE = { V(0.36, 0.05, 0), V(-0.36, 0.05, 0) } -- where his eyes are, in head radii: the bare one, the one behind the mask
local CREST = { { V(-0.20, 0.92, -0.62), V(-0.30, 1.75, -0.42), 0.26 }, { V(-0.50, 0.76, -0.58), V(-0.86, 1.52, -0.30), 0.24 }, { V(-0.76, 0.46, -0.52), V(-1.36, 1.02, -0.10), 0.22 } }
-- A half-mask of bone on his left side, three swept horns on its brow, and both eyes gone black and gold.
-- pose(rig, on, shine): on = 0..1 how far it has grown out of the hand that wipes across his face; shine > 0 = the eyes flare.
-- pose(nil) puts it away. shatter(rig) = it bursts off his face.
function ReaperFX.MakeMask(): ((any?, number?, number?) -> (), (any) -> (), () -> ())
	local bone, marks = group("ReaperMask", ReaperFX.Bone, 0.35, hex("14080C")), group("ReaperMaskMarks", ReaperFX.Crimson, 0.1)
	local dark, gold = group("ReaperEyes", hex("08060C"), 0), group("ReaperEyesGold", ReaperFX.Gold, 0)
	local shell, stripes = solid(bone, "ReaperMask_Bone", ReaperFX.Bone), solid(marks, "ReaperMask_Marks", ReaperFX.Crimson)
	local shellSize, stripeSize = shell.Size, stripes.Size
	local shellAt, stripeAt = shell:GetAttribute("C") :: Vector3, stripes:GetAttribute("C") :: Vector3
	local horns = {}
	for i in CREST do horns[i] = solid(bone, "spike", ReaperFX.Bone) end
	local eyes: { any } = {}
	for i = 1, 2 do
		eyes[i] = { white = solid(dark, "ball", hex("08060C")), lid = solid(dark, "box", hex("08060C")), iris = solid(gold, "ball", ReaperFX.Gold), slit = solid(dark, "ball", hex("08060C")) }
	end
	local all: { BasePart } = {}
	for _, m in { bone, marks, dark, gold } do
		for _, q in m:GetChildren() do
			if q:IsA("BasePart") then table.insert(all, q) end
		end
	end
	local shown = true
	local function away()
		if shown then
			shown = false
			for _, q in all do q.CFrame = AWAY end
		end
	end
	local function head(rig: any): (CFrame, Vector3)
		local p = rig.drawn or rig.pose
		return p.cf, p.squash * p.scale
	end
	local function pose(rig: any?, on: number?, shine: number?)
		local k = on or 1
		if not rig or k < 0.02 then
			away()
			return
		end
		shown = true
		local cf, z = head(rig)
		local flare = shine or 0
		local grow = 0.55 + 0.45 * k -- it comes up from inside his face and locks at full size
		local function put(q: BasePart, at: Vector3, size: Vector3, turn: CFrame?)
			q.Size, q.CFrame = size * z, cf * CFrame.new(at * z) * (turn or CFrame.identity)
		end
		put(shell, shellAt * V(1, grow, 0.9 + 0.1 * k), shellSize * V(k, grow, 1))
		put(stripes, stripeAt * V(1, grow, 0.9 + 0.1 * k), stripeSize * V(k, grow, 1))
		for i, h in CREST do
			local foot, tip, wide = h[1] :: Vector3, h[2] :: Vector3, h[3] :: number
			local far = foot:Lerp(tip, clamp(k * 2 - 1, 0.02, 1))
			local d = (far - foot) * z
			horns[i].Size = V(wide, 0, wide * 0.8) * z + V(0, d.Magnitude * 1.1, 0)
			horns[i].CFrame = cf * CFrame.lookAt(foot * z + d / 2, foot * z + d, V(0, 0, -1)) * A(-pi / 2, 0, 0)
		end
		-- a ball sunk into the head: only a lens of it stands out, like an eye
		for i, e in eyes do
			local s = i == 1 and 1 or -1
			local at = GOLD_EYE[i]
			local out = V(at.X, at.Y, -math.sqrt(1 - at.X * at.X - at.Y * at.Y))
			local turn = CFrame.lookAt(Vector3.zero, out)
			local pop = 1 + 0.5 * flare
			if s > 0 then
				put(e.white, out * 0.965, V(0.5, 0.48, 0.15) * V(1, k, 1), turn)
			else -- fills the whole slit of the mask, out to its far corner
				put(e.white, V(-0.52, 0.12, -0.845) * 0.98, V(0.92, 0.44, 0.12) * V(1, k, 1), CFrame.lookAt(Vector3.zero, V(-0.52, 0.12, -0.845)) * A(0, 0, -0.38))
			end
			local far = s > 0 and 1 or 1.05 -- the one behind the mask looks out through the slit
			put(e.iris, out * far, V(0.22, 0.24, 0.12) * pop * V(1, k, 1), turn)
			put(e.slit, out * (far + 0.03), V(0.05, 0.16, 0.12) * V(1, k, 1), turn)
			put(e.lid, out * 0.99 + V(0, 0.2, 0), V(0.56, 0.12, 0.12), turn * A(0, 0, s * 0.42)) -- falls towards the nose
		end
	end
	return pose, function(rig: any)
		local cf, z = head(rig)
		local at = cf * (V(-0.45, 0.1, -0.95) * z)
		away()
		local bits = group("ReaperShards", ReaperFX.Bone, 0.3, hex("14080C"))
		for i = 1, 9 do
			local q = solid(bits, "spike", i % 3 == 0 and ReaperFX.Crimson or ReaperFX.Bone)
			local s = z.Y * FX.Rng:NextNumber(0.18, 0.42)
			local a = i * 0.7
			q.Size, q.CFrame = V(s * 0.8, s, s * 0.3), CFrame.new(at) * A(a, a * 2, 0)
			local go = cf:VectorToWorldSpace(V(cos(a) * 2.2 - 0.6, sin(a) * 1.8 + 0.6, -1.2)) * z.Y
			FX.Fade(q, 0.45, { CFrame = q.CFrame * A(a * 2, 2, a) + go, Size = q.Size * 0.08, Transparency = 0 }, "Quad")
		end
		Debris:AddItem(bits, 0.55)
		FX.Burst(at, "spark", 9, ReaperFX.Bone, ReaperFX.Crimson, 16, 0.8, 0.4)
		FX.Sound("iceCrack", 1.4, 0.8)
	end, function()
		for _, m in { bone, marks, dark, gold } do m:Destroy() end
	end
end

-- After an R the mask stays on the ball while it plays: for MASK_TIME seconds of play, then it bursts. It steps aside for any
-- scene, and goes at once with the ball, with another hero in its place or with the end of the match.
local worn: { [any]: () -> () } = {}
function ReaperFX.Wear(rig: any, time: number?)
	if worn[rig] then worn[rig]() end -- a second R puts on a new one
	local pose, shatter, drop = ReaperFX.MakeMask()
	local smoke = group("ReaperMaskWisps", ReaperFX.Night, 0.1, ReaperFX.Crimson)
	local wisps = {}
	for i = 1, 5 do wisps[i] = solid(smoke, "spike", ReaperFX.Night) end
	local form, left, last = rig.formId, time or ReaperFX.MASK_TIME, os.clock()
	local conn: RBXScriptConnection
	local function off()
		conn:Disconnect()
		worn[rig] = nil
		drop()
		smoke:Destroy()
	end
	worn[rig] = off
	conn = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local dt = now - last
		last = now
		if rig.gone or rig.formId ~= form then
			off()
			return
		end
		if rig.puppet or not rig.model.Parent then -- a scene has him, or he is not on stage
			pose()
			for _, q in wisps do q.CFrame = AWAY end
			return
		end
		left -= dt
		if left <= 0 then
			shatter(rig)
			off()
			return
		end
		pose(rig, 1, 0.25 + 0.25 * sin(now * 6))
		local p = rig.pose
		local s = p.scale
		local fade = clamp(left * 1.5, 0, 1)
		for i, q in wisps do -- thin black flames with a red edge, licking up off the bone
			local u = (now * 1.3 + i * 0.37) % 1
			local long = s * 1.5 * sin(u * pi) * fade
			if long < 0.08 then
				q.CFrame = AWAY
				continue
			end
			local foot = p.cf * (V(-0.35 - 0.2 * (i % 3), 0.55 + 0.2 * (i % 2), -0.55 + 0.32 * i) * s)
			q.Size = V(s * 0.3, long, s * 0.24)
			q.CFrame = CFrame.new(foot + V(sin(now * 5 + i) * 0.15 * s, long * 0.5 + u * s * 0.7, 0)) * A(0.25 * sin(now * 7 + i), i, 0.3 * cos(now * 6 + i))
		end
	end)
end

------------------------------------------------------------------ in play
-- a flat streak of wind that runs from a to b and thins out
local function gust(m: Model, a: Vector3, b: Vector3, w: number, life: number, dark: Color3, pale: Color3)
	local cf, len = CFrame.lookAt(a, b + V(0, 0, 0.001)), (b - a).Magnitude
	for j, l in { { dark, 1 }, { pale, 0.6 } } :: { any } do
		local p = solid(m, "box", l[1])
		play(life, function(k)
			local head, tail = math.min(1, k / 0.35), clamp((k - 0.3) / 0.7, 0, 1) ^ 1.5
			local long = math.max(len * (head - tail), 0.05)
			p.Size, p.CFrame = V(w * l[2] * (1 - k * k) + 0.02, 0.08, long), cf * CFrame.new(0, j * 0.1, -len * tail - long / 2)
		end, function() p:Destroy() end)
	end
end
-- a crossed pair of moons where a blade fell, both opening towards `way`
local function cross(at: Vector3, way: CFrame, size: number, life: number)
	for s = -1, 1, 2 do
		local draw, drop = ReaperFX.MakeCrescent("ReaperCross", 12, s < 0 and ReaperFX.Moon or ReaperFX.Eclipse)
		play(life, function(k)
			local go = 1 - (1 - k) ^ 3
			draw((way + at) * A(0, 0, s * 0.62) * CFrame.new(0, s * 0.1, -size * 0.5 * go), size * (0.55 + 0.45 * go), size * 0.42 * (1 - k * k), 1.15)
		end, drop)
	end
end

-- Q and R as the street sees them: d.To = where it ends, d.Width = the lane it clears, from horn to horn; d.Giant = the R
function ReaperFX.Crescent(at: Vector3, _: Color3, d: any)
	local giant = d.Giant == true
	local tones = giant and ReaperFX.Eclipse or ReaperFX.Moon
	local y = giant and 4 or 2.8
	local wide: number = d.Width or 5
	local a = up(at, y)
	local b = d.To and up(d.To, y) or (a + V(0, 0, -24))
	local way = CFrame.lookAt(a, b + V(0, 0, 0.001))
	local fly, fade, open = giant and 0.42 or 0.32, 0.18, 1.2
	local moon, drop = ReaperFX.MakeCrescent("ReaperWave", giant and 26 or 18, tones)
	-- the ball is nearly as wide as the wave: the small one is drawn a little wider than it cuts and leaves from in front of him
	local r = wide * (giant and 1 or 1.6) / 2 / sin(open)
	a += giant and V(0, 0, 0) or way.LookVector * math.min(5, (b - a).Magnitude * 0.3)
	play(fly + fade, function(_, t)
		local go, gone = math.min(1, t / fly), clamp((t - fly) / fade, 0, 1)
		moon(CFrame.new(a:Lerp(b, go ^ 1.15)) * way.Rotation * A(0.12, 0, 0), r, (giant and 3.9 or 3.6) * (1 - gone), open)
	end, drop)
	local wind = group("ReaperWind", PALE, 0.8, ROBE)
	Debris:AddItem(wind, fly + fade + 0.1)
	for s = -1, 1, 2 do
		local o = way.RightVector * s * wide * 0.42
		gust(wind, a + o, b + o, giant and 0.8 or 0.45, fly + fade, giant and ReaperFX.Crimson or ROBE, PALE)
	end
	if giant then
		local gap = group("ReaperRift", tones.rim, 0.2, tones.ink)
		Debris:AddItem(gap, 1)
		local from = up(at, 0.3)
		for i = 1, 9 do -- the road splits under it
			local to = up(at:Lerp(d.To or b, i / 9), 0.3) + way.RightVector * (i < 9 and (i % 2 == 0 and 0.8 or -0.8) or 0)
			local a0, b0 = from, to
			from = to
			task.delay(fly * i / 9, function()
				local black, red = solid(gap, "box", tones.ink), solid(gap, "box", tones.rim)
				local cf, len = CFrame.lookAt((a0 + b0) / 2, b0), (b0 - a0).Magnitude
				play(0.5, function(k)
					black.Size, black.CFrame = V(2.6 * (1 - k * k) + 0.02, 0.12, len), cf
					red.Size, red.CFrame = V(0.9 * (1 - k * k) + 0.02, 0.12, len), cf + V(0, 0.08, 0)
				end, function()
					black:Destroy()
					red:Destroy()
				end)
				FX.Puffs(b0 + way.RightVector * (i % 2 == 0 and 4 or -4), 3, 4, 1.6, BLUEDUST, 0.55, 2.4)
			end)
		end
	end
	FX.Sound("slash", giant and 0.65 or 1.1, giant and 1.4 or 1.0)
	FX.Shake(giant and 1.3 or 0.9)
	task.delay(fly, function()
		hoop(up(b, 0.4), 1, giant and 17 or 9, giant and tones.rim or tones.body, 0.4)
		hoop(up(b, 0.55), 1, giant and 12 or 6, giant and tones.body or tones.rim, 0.36)
		FX.Burst(b, "spark", giant and 15 or 10, tones.edge, tones.rim, 40, 1.3, 0.38)
		FX.Puffs(up(b, 0.5), giant and 8 or 5, giant and 9 or 5, 1.5, giant and BLUEDUST or DUST, 0.5, 1.8)
	end)
end

-- One step of E: his shape stays behind in white and indigo, and where he comes out a pair of moons cross. d.To = there
function ReaperFX.Blink(at: Vector3, _: Color3, d: any)
	local a = up(at, 2.6)
	local b = d.To and up(d.To, 2.6) or (a + V(0, 0, -9))
	local life = 0.5
	-- whichever hero ball is nearest is the one that blinked
	local near: Instance?, best = nil, 14
	for _, m in FX.Folder:GetChildren() do
		local o = m.Name == "OrbHero" and m:FindFirstChild("Body") :: BasePart?
		if o then
			local far = (V(o.Position.X, 0, o.Position.Z) - V(at.X, 0, at.Z)).Magnitude
			if far < best then near, best = m, far end
		end
	end
	if near then
		local shape = group("ReaperGhost", PALE, 0.88, hex("56C8FF"))
		local hl = shape:FindFirstChildOfClass("Highlight") :: Highlight
		local o = ((near :: any).Body :: BasePart).Position
		local shift = V(at.X - o.X, 0, at.Z - o.Z)
		local list: { any } = {}
		for _, q in near:GetChildren() do
			if q:IsA("BasePart") and q.Transparency < 1 and q.Position.Y > -60 and not q.Name:match("^Flame") then
				local p = q:Clone()
				if p:IsA("MeshPart") then p.TextureID = "" end
				p.Material, p.Color, p.CastShadow = MATTE, (q.Name == "Hair" or q.Name == "Cap" or q.Name:match("^Hand")) and WHITE or hex("2C4FC4"), false
				p.CFrame, p.Parent = q.CFrame + shift, shape
				table.insert(list, { p = p, cf = p.CFrame })
			end
		end
		local drift = (a - b).Magnitude < 0.1 and V(0, 0.5, 0) or (a - b).Unit * 2.4
		play(life, function(k)
			local e = clamp((k - 0.35) / 0.65, 0, 1)
			hl.OutlineTransparency, hl.FillTransparency = e, 0.88 + 0.12 * e
			for _, q in list do
				q.p.Transparency, q.p.CFrame = 0.3 * math.min(1, k / 0.35) * (1 - e) + e, q.cf + drift * e * e
			end
		end, function() shape:Destroy() end)
	end
	local wind = group("ReaperWind", PALE, 0.8, ROBE)
	Debris:AddItem(wind, 0.4)
	for i = -1, 1 do
		local o = V(i * 1.1, i * 0.5, 0)
		gust(wind, a + o, b + o, i == 0 and 0.9 or 0.4, 0.32, ROBE, PALE)
	end
	local way = (b - a).Magnitude > 0.1 and CFrame.lookAt(a, b).Rotation or CFrame.identity
	cross(b, way, 4.2, 0.34)
	hoop(up(at, 0.4), 0.8, 5, PALE, 0.25)
	hoop(up(b, 0.4), 0.8, 6, hex("2C4FC4"), 0.28)
	FX.Puffs(up(b, 0.4), 4, 3.5, 0.9, DUST, 0.4, 1)
	FX.Sound("slash", 1.85, 0.75)
	FX.Shake(0.4)
end

-- Awakened R: the moon breaks on the boss, one half goes left and one goes right. d.Points = where they end, d.Time = when
function ReaperFX.Twins(at: Vector3, _: Color3, d: any)
	hoop(up(at, 0.5), 1, 8, ReaperFX.Eclipse.rim, 0.35)
	for i, p in d.Points do
		local a, b = up(at, 2.6), up(p, 2.6)
		local way = CFrame.lookAt(a, b).Rotation
		local moon, drop = ReaperFX.MakeCrescent("ReaperTwin", 16, ReaperFX.Eclipse)
		local puff = 0
		play(d.Time + 0.18, function(_, t)
			local size = d.Width * 0.72 * math.min(1, 0.4 + t * 6)
			local spot = a:Lerp(b, math.min(1, t / d.Time))
			moon(CFrame.new(spot) * way * A(0.12, 0, 0), size, size * 0.85 * clamp((d.Time + 0.18 - t) / 0.18, 0, 1), 1.25)
			if t > puff and t < d.Time then
				puff = t + 0.05
				local cut = FX.Box(CFrame.new(spot.X, FLOOR + 0.5, spot.Z) * way, V(d.Width * 0.5, 0.14, 1.9), i % 2 == 0 and ReaperFX.Eclipse.rim or ReaperFX.Eclipse.body, 0)
				cut.Material = MATTE
				FX.Fade(cut, 0.4, { Size = V(0.04, 0.1, 2.6), Transparency = 0 }, "Quad", "In")
			end
		end, function()
			drop()
			hoop(up(p, 0.5), 0.6, 5, ReaperFX.Eclipse.rim, 0.35)
		end)
	end
	FX.Sound("slash", 0.6, 1.1)
	FX.Shake(0.9)
end

return ReaperFX
