--!strict
-- The Crimson Moon Legend's fire and the cuts of his armored fox: the pieces his scenes and the street both draw with.
-- MakeWall = the breaking wave of fire. Wave / Slash = Q and E where they land (PowerFX plays them). And whatever block
-- the server has given the attribute MoonBurn wears flames here, until the attribute or the block is gone.
-- Flat cel paint on SmoothPlastic, one ink outline per group: nothing in this file glows by material.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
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
local BLOOD, FLAME, GOLD, SMOKE, FIRE_INK = hex("C8240F"), hex("FF6A1E"), hex("FFC93A"), hex("33232C"), hex("2A0608")
local COBALT, TRIM, SEA_INK = hex("2D5BFF"), hex("7BB4FF"), hex("0B1440")

local CrimsonFX = { Blood = BLOOD, Flame = FLAME, Gold = GOLD, Smoke = SMOKE, Ink = FIRE_INK, Cobalt = COBALT, Trim = TRIM, SeaInk = SEA_INK }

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
	if shape == "spike" then
		q = Kit:WaitForChild("IceSpike"):Clone()
	else
		q = Instance.new("Part")
		local s = Instance.new("SpecialMesh")
		s.MeshType, s.Parent = Enum.MeshType.Sphere, q
	end
	q.Name = "MoonPaint"
	q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
	q.Material, q.Transparency, q.Color, q.CFrame, q.Parent = MATTE, 0, color, AWAY, m
	return q
end
local function hoop(cf: CFrame, r0: number, r1: number, color: Color3, t: number, ink: Color3?, mesh: string?)
	if ink then
		FX.Ring(cf, r0 * 1.07, r1 * 1.07, ink, t * 1.1, mesh).Material = MATTE
	end
	FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t, mesh).Material = MATTE
end
-- a spike with its foot at `foot` and its point at `tip`
local function stab(q: BasePart, foot: Vector3, tip: Vector3, wide: number)
	local d = tip - foot
	local len = math.max(0.05, d.Magnitude)
	local dir = d / len
	q.Size = V(wide, len * 1.08, wide)
	q.CFrame = CFrame.lookAt(foot + d * 0.5, tip + dir, math.abs(dir.Y) > 0.98 and V(0, 0, 1) or V(0, 1, 0)) * A(-pi / 2, 0, 0)
end

------------------------------------------------------------------ the wave of fire
-- Tongue behind tongue in three tones, bent forward like a sea about to break, rolling smoke on its crest.
-- draw(front, wide, tall, t): front stands on the road and looks where it rolls; nil puts it away
function CrimsonFX.MakeWall(): ((CFrame?, number?, number?, number?) -> (), () -> ())
	local models: { [string]: Model } = {
		soot = group("MoonWaveSoot", SMOKE, 0.2, hex("120A12")),
		low = group("MoonWave", BLOOD, 0.12, FIRE_INK),
		mid = group("MoonWaveBody", FLAME, 0.1, hex("8E1A08")),
		hot = group("MoonWaveHeart", GOLD, 0.08),
	}
	local rows: { any } = {}
	-- how many abreast, how tall, how fat, which sides of the wave they stand on, lumps under the point
	for i, l in { { "low", BLOOD, 11, 1, 1.5, 0, 3 }, { "mid", FLAME, 10, 0.74, 1.15, 1, 2 }, { "hot", GOLD, 11, 0.42, 0.8, 2, 1 } } :: { any } do
		for j = 1, l[3] do
			for side = -1, 1, 2 do
				if l[6] == 0 and side == 1 then
					continue
				end
				local e: any = { x = (j - 0.5) / l[3] * 2 - 1, h = l[4] * (0.74 + 0.5 * ((j * 0.618 + i * 0.3) % 1)), w = l[5], z = side * l[6] * 0.085, off = j * 1.9 + i * 2.3 + side, lumps = {} }
				for n = 1, l[7] do
					e.lumps[n] = solid(models[l[1]], "ball", l[2])
				end
				e.tip = solid(models[l[1]], "spike", l[2])
				table.insert(rows, e)
			end
		end
	end
	local soot = {}
	for i = 1, 20 do
		soot[i] = { p = solid(models.soot, "ball", SMOKE), x = (i - 0.5) / 20 * 2 - 1, off = i * 0.618 % 1, d = 0.7 + 0.5 * (i * 0.37 % 1) }
	end
	local function draw(front: CFrame?, wide: number?, tall: number?, t: number?)
		if not front or not wide or not tall or not t or tall < 0.2 then
			for _, e in rows do
				e.tip.CFrame = AWAY
				for _, q in e.lumps do q.CFrame = AWAY end
			end
			for _, e in soot do e.p.CFrame = AWAY end
			return
		end
		local step = wide / 11
		for _, e in rows do
			local h = tall * e.h * (1 + 0.12 * sin(t * 17 + e.off * 2)) * (1 - 0.35 * e.x * e.x)
			local foot = V(e.x * wide / 2, 0, tall * (e.z + 0.22 * e.x * e.x))
			local function on(u: number): Vector3 -- up, and over
				return foot + V(sin(t * 11 + e.off - u * 3) * 0.13 * h * u, h * (u - 0.1 * u ^ 3), tall * (0.12 * sin(u * pi) - 0.5 * e.h * u ^ 2.4))
			end
			local n = #e.lumps
			local top = 0.3 + n * 0.12
			for i, q in e.lumps do
				local a, b = on((i - 1) / n * top - 0.05), on(i / n * top + 0.1)
				local w = step * e.w * (1.25 - 0.2 * i)
				q.Size = V(w, w * 0.8, (b - a).Magnitude * 1.5)
				q.CFrame = front * CFrame.lookAt((a + b) / 2, b, V(0, 0, 1))
			end
			stab(e.tip, front * on(top * 0.72), front * on(1), step * e.w * 0.9)
		end
		for i, e in soot do
			local u = (t * 1.1 + e.off) % 1
			local d = tall * 0.3 * e.d * sin(pi * (0.15 + 0.85 * u)) * clamp((wide - 9) / 3, 0, 1) -- a young wave has no smoke yet
			e.p.Size = V(1.25, 1, 1.1) * math.max(0.05, d)
			e.p.CFrame = front * CFrame.new(e.x * wide * 0.5, tall * (0.72 + 0.5 * u - 0.25 * e.x * e.x), tall * (0.32 + 0.45 * u)) * A(i, t * 2 + i, 0)
		end
	end
	return draw, function()
		for _, m in models do
			m:Destroy()
		end
	end
end

-- Q without a scene, as a team sees it. d.To = where it breaks, d.Time = seconds to get there, d.Wide = the lane it hits
function CrimsonFX.Wave(at: Vector3, _: Color3, d: any)
	local wall, done = CrimsonFX.MakeWall()
	local from, to = V(at.X, FLOOR, at.Z), V(d.To.X, FLOOR, d.To.Z)
	local way = CFrame.lookAt(from, to).Rotation
	local t0, last = os.clock(), 0
	FX.Sound("fireBlast", 0.6, 1.8)
	FX.Sound("fireWhoosh", 0.7, 1.4)
	FX.Shake(1.2)
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local k = t / d.Time
		if k >= 1.35 then
			conn:Disconnect()
			done()
			return
		end
		local e = math.min(k, 1)
		wall(way + from:Lerp(to, e), d.Wide * (0.7 + 0.3 * math.min(1, e * 3)), 9 * math.min(1, k * 5) * (1 - clamp((k - 1) / 0.35, 0, 1) ^ 2), t)
		if t - last > 0.07 and k < 1 then
			last = t
			FX.Burst(from:Lerp(to, e) + V(FX.Rng:NextNumber(-0.5, 0.5) * d.Wide, 4, 0), "spark", 6, GOLD, FLAME, 24, 1.5, 0.6, V(0, 18, 0))
		end
	end)
end

------------------------------------------------------------------ E: one cut of the fox's twin blades
-- d.To = where it cuts, d.Radius = how far, as the server counts it, d.Last = the one that meets the boss
function CrimsonFX.Slash(at: Vector3, _: Color3, d: any)
	local spot = V(d.To.X, FLOOR, d.To.Z)
	local from = V(at.X, FLOOR, at.Z)
	local way = (spot - from).Magnitude > 0.1 and CFrame.lookAt(from, spot).Rotation or CFrame.identity
	local r: number = d.Radius
	for s = -1, 1, 2 do -- a pair of crescents, crossed
		for i, l in { { 1.12, SEA_INK }, { 1, COBALT }, { 0.8, TRIM } } :: { any } do
			local cf = (way + spot + V(0, 2.2 + i * 0.12, 0)) * A(0, s * 0.45, s * 0.4)
			local p = FX.Mesh("FX_Slash", cf * CFrame.new(0, 0, 1.5), V(r * 0.5, 2, r * 0.5) * l[1], l[2], 0)
			p.Material = MATTE
			FX.Fade(p, 0.3, { CFrame = cf * CFrame.new(0, 0, -2.5) * FX.FLIP, Size = p.Size * V(1.7, 0.3, 0.25), Transparency = 0 }, "Quad")
		end
	end
	hoop(CFrame.new(spot + V(0, 0.4, 0)), 0.8, r, COBALT, 0.34, SEA_INK)
	hoop(CFrame.new(spot + V(0, 0.6, 0)), 0.5, r * 0.72, TRIM, 0.28, nil, "FX_Ring")
	FX.Burst(spot + V(0, 2, 0), "spark", 7, TRIM, FLAME, 30, 1.1, 0.4)
	FX.Sound("slash", 0.75 + 0.05 * (d.Index or 1), 0.9)
	FX.Shake(d.Last and 1.2 or 0.5)
	if d.Last then
		local mid = spot + V(0, 7, 2)
		hoop(CFrame.new(mid) * A(pi / 2, 0, 0), 2, 15, COBALT, 0.42, SEA_INK, "FX_Ring")
		FX.Sound("cleave", 0.8, 1.2)
	end
end

------------------------------------------------------------------ blocks on fire
local TONGUES = 3
local burning: { [BasePart]: any } = {}
local drawing: RBXScriptConnection? = nil
local coats: { Model }? = nil

local function putOut(b: BasePart)
	local e = burning[b]
	if e then
		burning[b] = nil
		for _, q in e.parts do
			q:Destroy()
		end
	end
	if next(burning) == nil and drawing then -- the last one is out
		drawing:Disconnect()
		drawing = nil
		for _, m in coats or {} do
			m:Destroy()
		end
		coats = nil
	end
end
local function drawFires()
	local now = os.clock()
	local lens = (Workspace.CurrentCamera :: Camera).CFrame.Position
	for b, e in burning do
		if not b:IsDescendantOf(Workspace) then
			putOut(b)
			continue
		end
		local seen = b.LocalTransparencyModifier < 0.9 and not (CameraRig.Preview and not b:GetAttribute("Practice"))
		local at, t = b.Position, now + e.off
		local up = b.Size.Y / 2
		local grow = math.min(1, (now - e.since) * 5)
		local see = (lens - at).Unit
		for i, f in e.tongues do
			if not seen then
				f.low.CFrame, f.hot.CFrame, f.smoke.CFrame = AWAY, AWAY, AWAY
				continue
			end
			local h = f.h * grow * (1 + 0.2 * sin(t * 15 + i * 2.1))
			local foot = at + V((i - 2) * b.Size.X * 0.31, up - 0.5, f.z)
			local lean = V(sin(t * 9 + i * 1.7) * 0.5, h, 0.35 * cos(t * 7 + i))
			stab(f.low, foot, foot + lean, 1.9 * grow)
			stab(f.hot, foot + see * 0.75, foot + see * 0.75 + lean * 0.56, 1.05 * grow)
			local u = (t * 0.8 + i / TONGUES) % 1 -- a puff leaves the tip
			f.smoke.Size = Vector3.one * math.max(0.05, 1.1 * sin(pi * u) * grow)
			f.smoke.CFrame = CFrame.new(foot + V(sin(t + i) * 0.5, h * 0.9 + u * 2.8, -0.4))
		end
	end
end
local function setAlight(b: BasePart)
	if burning[b] then
		return
	end
	if not coats then
		coats = { group("MoonBurn", FLAME, 0.1, hex("7A1206")), group("MoonBurnHeart", GOLD, 0.05), group("MoonBurnSmoke", SMOKE, 0.2) }
	end
	local c = coats :: { Model }
	local e: any = { since = os.clock(), off = FX.Rng:NextNumber(0, 9), parts = {}, tongues = {} }
	for i = 1, TONGUES do
		local f = { low = solid(c[1], "spike", FLAME), hot = solid(c[2], "spike", GOLD), smoke = solid(c[3], "ball", SMOKE), h = i == 2 and 4.4 or 3.2, z = i == 2 and -0.3 or 0.3 }
		e.tongues[i] = f
		table.insert(e.parts, f.low)
		table.insert(e.parts, f.hot)
		table.insert(e.parts, f.smoke)
	end
	burning[b] = e
	FX.Sound("fireWhoosh", 1.4, 0.3)
	if not drawing then
		drawing = RunService.RenderStepped:Connect(drawFires)
	end
end
-- Q: the road goes on burning where a block stood in the lane. Sent again on every beat for as long as it does
local embers: { [string]: { spot: Part, till: number } } = {}
function CrimsonFX.Ember(at: Vector3, _: Color3, d: any)
	local key = string.format("%.1f %.1f", at.X, at.Z)
	local till = os.clock() + d.Time
	local old = embers[key]
	if old then
		old.till = till
		return
	end
	local spot = Instance.new("Part")
	spot.Name, spot.Transparency, spot.Material = "MoonEmber", 1, MATTE
	spot.Anchored, spot.CanCollide, spot.CanTouch, spot.CanQuery, spot.CastShadow = true, false, false, false, false
	spot.Size, spot.CFrame = V(4.6, 1, 2), CFrame.new(at.X, FLOOR + 0.2, at.Z)
	spot.Parent = FX.Folder
	setAlight(spot)
	local e = { spot = spot, till = till }
	embers[key] = e
	task.spawn(function()
		while os.clock() < e.till do
			task.wait(e.till - os.clock())
		end
		embers[key] = nil
		putOut(spot)
		spot:Destroy()
	end)
end
local function mind(b: Instance)
	if not b:IsA("BasePart") then
		return
	end
	local function look()
		if b:GetAttribute("MoonBurn") then
			setAlight(b)
		else
			putOut(b)
		end
	end
	b:GetAttributeChangedSignal("MoonBurn"):Connect(look)
	if b:GetAttribute("MoonBurn") then
		look()
	end
end
task.spawn(function()
	local blocks = Workspace:WaitForChild("World"):WaitForChild("Arena"):WaitForChild("Blocks")
	blocks.ChildAdded:Connect(mind)
	blocks.ChildRemoved:Connect(function(b)
		if b:IsA("BasePart") then
			putOut(b)
		end
	end)
	for _, b in blocks:GetChildren() do
		mind(b)
	end
end)

return CrimsonFX
