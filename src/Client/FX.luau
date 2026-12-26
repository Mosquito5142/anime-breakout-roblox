--!strict
-- Effect toolbox: Blender FX meshes, particles, screen-space anime effects and sounds.
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Audio = require(script.Parent:WaitForChild("Audio"))
local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local FX = {}
FX.FLIP = CFrame.Angles(0, math.pi, 0) -- imported mesh fronts sit on +Z, all our code treats -Z as front

local folder = Workspace:FindFirstChild("ClientVFX") or Instance.new("Folder")
folder.Name = "ClientVFX"
folder.Parent = Workspace
FX.Folder = folder

local rng = Random.new()
FX.Rng = rng

local function ease(style: string?, dir: string?): (Enum.EasingStyle, Enum.EasingDirection)
	return (Enum.EasingStyle :: any)[style or "Quad"], (Enum.EasingDirection :: any)[dir or "Out"]
end

function FX.Tween(inst: Instance, t: number, props: { [string]: any }, style: string?, dir: string?)
	local s, d = ease(style, dir)
	local tw = TweenService:Create(inst, TweenInfo.new(t, s, d), props)
	tw:Play()
	return tw
end

-- Clone a kit mesh as a glowing, unlit effect. `size` multiplies the modelled size.
function FX.Mesh(name: string, cf: CFrame, size: number | Vector3, color: Color3, transparency: number?): BasePart
	local src = Kit:WaitForChild(name) :: BasePart
	local p = src:Clone()
	p.Size = src.Size * (size :: any)
	p.CFrame = cf * FX.FLIP
	p.Color = color
	p.Transparency = transparency or 0
	p.CastShadow = false
	p.Parent = folder
	return p
end

-- Clone a kit prop (textured) at its modelled pose.
function FX.Prop(name: string, cf: CFrame, scale: number): BasePart
	local src = Kit:WaitForChild(name) :: BasePart
	local p = src:Clone()
	p.Size = src.Size * scale
	p.CFrame = cf * FX.FLIP
	p.Parent = folder
	return p
end

function FX.Ball(pos: Vector3, diameter: number, color: Color3, transparency: number?, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material = material or Enum.Material.Neon
	p.Color = color
	p.Transparency = transparency or 0
	p.Size = Vector3.one * diameter
	p.CFrame = CFrame.new(pos)
	p.Parent = folder
	return p
end

function FX.Box(cf: CFrame, size: Vector3, color: Color3, transparency: number?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color, p.Transparency, p.Size, p.CFrame = color, transparency or 0, size, cf
	p.Parent = folder
	return p
end

function FX.Fade(p: BasePart, t: number, props: { [string]: any }?, style: string?, dir: string?)
	local goal = props or {}
	if goal.Transparency == nil then
		goal.Transparency = 1
	end
	FX.Tween(p, t, goal, style or "Quart", dir)
	Debris:AddItem(p, t + 0.05)
end

-- Flat expanding ring on the ground (or along `cf`).
function FX.Ring(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number, mesh: string?)
	local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
	local src = Kit:WaitForChild(mesh or "FX_Shock") :: BasePart
	local p = FX.Mesh(mesh or "FX_Shock", cf * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Vector3.new(r0, 8, r0), color, 0.05)
	FX.Fade(p, t, { Size = src.Size * Vector3.new(r1, 2, r1) }, "Quart")
	return p
end

-- Crescent slash. `cf` looks along the slash travel; roll tilts the arc.
function FX.Slash(cf: CFrame, radius: number, color: Color3, t: number, travel: number?)
	local way = rng:NextNumber() < 0.5 and 1 or -1
	local layers = {
		{ 0.94, 0.7, Color3.new(1, 1, 1), 0, 0.75, 0.55 },
		{ 1, 1, color, 0.15, 1, 0.8 },
		{ 1.12, 1.1, color:Lerp(Color3.new(0, 0, 0), 0.25), 0.55, 1.35, 1.05 }, -- the slow outer edge that hangs in the air
	}
	for i, l in layers do
		local function at(turn: number, push: number): CFrame
			return cf * CFrame.Angles(0, turn * way, 0) * CFrame.new(0, -0.05 * (i - 1), -0.57 * radius - push)
		end
		local p = FX.Mesh("FX_Slash", at(-l[6], 0), Vector3.new(radius * l[1] * 0.8, 5 - i, radius * l[2]), l[3], l[4])
		FX.Fade(p, t * l[5], { CFrame = at(l[6] * 0.35, travel or radius * 0.35) * FX.FLIP, Size = p.Size * Vector3.new(1.55, 0.2, 0.3) }, "Quart")
	end
	if radius > 3.5 then
		FX.Burst((cf * CFrame.new(0, 0, -radius)).Position, "spark", 7, Color3.new(1, 1, 1), color, 26, 0.7, 0.35)
	end
end

-- Straight cut line through a point.
function FX.Cut(cf: CFrame, length: number, color: Color3, t: number, width: number?)
	local w = width or 0.7
	local core = FX.Box(cf, Vector3.new(length, w * 0.4, w * 0.4), Color3.new(1, 1, 1), 0)
	local glow = FX.Box(cf, Vector3.new(length * 0.96, w, w), color, 0.45)
	FX.Fade(core, t, { Size = Vector3.new(length * 1.15, 0.02, 0.02) }, "Quad", "In")
	FX.Fade(glow, t, { Size = Vector3.new(length * 1.1, 0.05, 0.05) }, "Quad", "In")
end

function FX.Star(cf: CFrame, size: number, color: Color3, t: number)
	local p = FX.Mesh("FX_Star", cf * CFrame.Angles(math.pi / 2, 0, 0), Vector3.new(0.1, 1, 0.1) * size, color, 0)
	FX.Fade(p, t, { Size = p.Size * Vector3.new(10, 1, 10), CFrame = p.CFrame * CFrame.Angles(0, 1.4, 0) }, "Quint")
end

function FX.Bolt(a: Vector3, b: Vector3, color: Color3, t: number, jitter: number?, width: number?)
	local n = math.clamp(math.floor((b - a).Magnitude / 1.6), 4, 11)
	local j = jitter or 2
	local prev = a
	for i = 1, n do
		local nxt = a:Lerp(b, i / n)
		if i < n then
			nxt += Vector3.new(rng:NextNumber(-j, j), rng:NextNumber(-j, j), rng:NextNumber(-j, j))
		end
		local len = (nxt - prev).Magnitude
		if len > 0.05 then
			local w = (width or 0.3) * (1.15 - 0.95 * i / n) -- tapers to a hair
			local p = FX.Box(CFrame.lookAt((prev + nxt) / 2, nxt), Vector3.new(w, w, len + w * 0.6), Color3.new(1, 1, 1):Lerp(color, 0.25 + 0.6 * i / n))
			FX.Fade(p, t, { Size = Vector3.new(0.02, 0.02, len) }, "Quad", "In")
		end
		prev = nxt
	end
end

-- Cartoon dust: modelled puffs that swell and shrink away.
function FX.Puffs(pos: Vector3, count: number, spread: number, size: number, color: Color3, t: number, lift: number?)
	for i = 1, count do
		local a = (i / count) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local s = size * rng:NextNumber(0.7, 1.2)
		local p = FX.Mesh("Puff", CFrame.new(pos + dir * spread * 0.25) * CFrame.Angles(0, a, 0), s * 0.4, color, 0)
		p.TextureID = ""
		p.Material = Enum.Material.SmoothPlastic
		local far = pos + dir * spread * rng:NextNumber(0.8, 1.2) + Vector3.new(0, (lift or 1.5) * rng:NextNumber(0.4, 1.2), 0)
		FX.Tween(p, t * 0.45, { Size = p.Size * 2.6, CFrame = CFrame.new(pos:Lerp(far, 0.75)) * p.CFrame.Rotation }, "Quart")
		task.delay(t * 0.45, function()
			FX.Fade(p, t * 0.55, { Size = p.Size * 0.1, CFrame = CFrame.new(far) * p.CFrame.Rotation, Transparency = 0.2 }, "Quad", "In")
		end)
	end
end

local TEX = {
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
}
function FX.Burst(pos: Vector3, kind: string, count: number, c1: Color3, c2: Color3, speed: number, size: number, life: number, accel: Vector3?)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = Workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = (TEX :: any)[kind] or TEX.spark
	e.Color = ColorSequence.new(c1, c2)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.5), NumberSequenceKeypoint.new(0.12, size), NumberSequenceKeypoint.new(0.5, size * 0.55), NumberSequenceKeypoint.new(1, 0) })
	e.Speed = NumberRange.new(speed * 0.35, speed)
	e.Lifetime = NumberRange.new(life * 0.5, life)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-200, 200)
	e.Drag = 3
	e.Acceleration = accel or Vector3.new(0, -12, 0)
	e.LightEmission = kind == "smoke" and 0.1 or 0.9
	e.LightInfluence = 0
	e.Rate = 0
	e.Parent = a
	if kind ~= "spark" then
		e:Emit(count)
	else -- half of them are streaks flying off, half glitter that hangs around
		local streaks = e:Clone()
		streaks.Orientation = Enum.ParticleOrientation.VelocityParallel
		streaks.Squash = NumberSequence.new(1.6, 0.6)
		streaks.Rotation, streaks.RotSpeed = NumberRange.new(0), NumberRange.new(0)
		streaks.Speed = NumberRange.new(speed * 0.7, speed * 1.5)
		streaks.Lifetime = NumberRange.new(life * 0.35, life * 0.7)
		streaks.Parent = a
		streaks:Emit(math.ceil(count * 0.6))
		e:Emit(math.ceil(count * 0.5))
		if count >= 16 then
			FX.Glow(pos, c2, 14 + size * 6, life * 0.8)
		end
	end
	Debris:AddItem(a, life + 0.2)
end

-- Light a blast throws on the street and the houses around it.
local glows = 0
function FX.Glow(pos: Vector3, color: Color3, range: number, t: number)
	if glows >= 5 then
		return
	end
	glows += 1
	local a = Instance.new("Attachment")
	a.WorldPosition = pos + Vector3.new(0, 1.5, 0)
	a.Parent = Workspace.Terrain
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, math.min(range, 60), 3.2, false
	l.Parent = a
	FX.Tween(l, t, { Brightness = 0, Range = range * 0.5 }, "Quad")
	task.delay(t, function()
		glows -= 1
		a:Destroy()
	end)
end

-- What a blow leaves behind: chunks of street that fly, bounce once and shrink, and a mark that cools down.
function FX.Rubble(floorPos: Vector3, count: number, power: number, color: Color3)
	for i = 1, count do
		local a = i / count * math.pi * 2 + rng:NextNumber(-0.5, 0.5)
		local out = Vector3.new(math.cos(a), 0, math.sin(a)) * power * rng:NextNumber(0.45, 1.1)
		local s = rng:NextNumber(0.35, 1) * (0.7 + power * 0.04)
		local p = FX.Box(CFrame.new(floorPos), Vector3.new(s, s * 0.7, s * 1.2), color, 0)
		p.Material = Enum.Material.Slate
		local high, spin = power * rng:NextNumber(0.35, 0.7), rng:NextNumber(5, 12)
		local life, t0 = rng:NextNumber(0.65, 0.95), os.clock()
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function()
			local k = (os.clock() - t0) / life
			if k >= 1 then
				conn:Disconnect()
				p:Destroy()
				return
			end
			local y = k < 0.66 and high * 4 * (k / 0.66) * (1 - k / 0.66) or high * 0.6 * ((k - 0.66) / 0.34) * (1 - (k - 0.66) / 0.34)
			local shrink = math.clamp((1 - k) / 0.25, 0.05, 1)
			p.Size = Vector3.new(s, s * 0.7, s * 1.2) * shrink
			p.CFrame = CFrame.new(floorPos + out * (1 - (1 - k) ^ 2) + Vector3.new(0, y + s * 0.3, 0)) * CFrame.Angles(k * spin, i, k * spin * 0.6)
		end)
	end
end
function FX.Scorch(floorPos: Vector3, radius: number, color: Color3, t: number?)
	local life = t or 1.4
	for i, l in { { 1, color, 0.35, 0.45 }, { 0.82, Color3.fromRGB(20, 14, 28), 0.25, 1 } } do
		local p = FX.Box(CFrame.new(floorPos + Vector3.new(0, 0.04 * i, 0)) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.08, radius * 2 * (l[1] :: number), radius * 2 * (l[1] :: number)), l[2] :: Color3, l[3] :: number)
		p.Shape = Enum.PartType.Cylinder
		if i == 2 then
			p.Material = Enum.Material.SmoothPlastic
		end
		FX.Fade(p, life * (l[4] :: number), nil, "Quad", "In")
	end
end

function FX.Text(pos: Vector3, text: string, color: Color3, size: number?, t: number?)
	local life = t or 0.8
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = Workspace.Terrain
	local bb = Instance.new("BillboardGui")
	bb.AlwaysOnTop, bb.LightInfluence, bb.Size = true, 0, UDim2.fromOffset(420, 90)
	bb.Adornee = a
	bb.Parent = a
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Size, l.Text = 1, UDim2.fromScale(1, 1), text
	l.TextColor3, l.TextSize = color, (size or 26)
	l.FontFace = Font.new("rbxasset://fonts/families/Bangers.json")
	l.Rotation = rng:NextNumber(-7, 7)
	l.Parent = bb
	local st = Instance.new("UIStroke")
	st.Thickness, st.Color = 3, Color3.fromRGB(18, 12, 26)
	st.Parent = l
	local sc = Instance.new("UIScale")
	sc.Scale = 1.7
	sc.Parent = l
	FX.Tween(sc, 0.14, { Scale = 1 }, "Back")
	FX.Tween(bb, life, { StudsOffset = Vector3.new(0, 3.2, 0) }, "Quad")
	task.delay(life * 0.6, function()
		FX.Tween(l, life * 0.4, { TextTransparency = 1 })
		FX.Tween(st, life * 0.4, { Transparency = 1 })
	end)
	Debris:AddItem(a, life + 0.05)
end

------------------------------------------------------------------ screen space
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "ScreenFX", true, false, 4
gui.ScreenInsets = Enum.ScreenInsets.None -- เต็มกระจกจริง ไม่เป็นกล่องที่ขาดตรงรอยบากของมือถือ
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local lines = Instance.new("Frame")
lines.BackgroundTransparency, lines.Size, lines.Visible = 1, UDim2.fromScale(1, 1), false
lines.Parent = gui
local spokes: { Frame } = {}
for i = 1, 54 do
	local f = Instance.new("Frame")
	f.AnchorPoint, f.BorderSizePixel = Vector2.new(0, 0.5), 0
	f.Position = UDim2.fromScale(0.5, 0.5)
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 0.65), NumberSequenceKeypoint.new(1, 0) })
	g.Parent = f
	f.Parent = lines
	table.insert(spokes, f)
end
local flash = Instance.new("Frame")
flash.Size, flash.BorderSizePixel, flash.BackgroundTransparency, flash.ZIndex = UDim2.fromScale(1, 1), 0, 1, 5
flash.Parent = gui

local linesUntil, linesNext = 0, 0
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	lines.Visible = now < linesUntil
	if lines.Visible and now >= linesNext then
		linesNext = now + 0.045
		local vp = gui.AbsoluteSize
		local diag = vp.Magnitude / 2
		for _, f in spokes do
			local inner = rng:NextNumber(0.42, 0.78) * diag
			local a = rng:NextNumber(0, math.pi * 2)
			-- frames rotate about their centre, so place the centre on the spoke
			local len = diag * 1.05 - inner
			local mid = inner + len / 2
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Size = UDim2.fromOffset(len, rng:NextNumber(2, 9))
			f.Position = UDim2.new(0.5, math.cos(a) * mid, 0.5, math.sin(a) * mid)
			f.Rotation = math.deg(a)
		end
	end
end)

-- Radial manga speed lines for `t` seconds.
function FX.SpeedLines(t: number, color: Color3?)
	linesUntil = math.max(linesUntil, os.clock() + t)
	for _, f in spokes do
		f.BackgroundColor3 = color or Color3.new(1, 1, 1)
	end
end

-- Never whites the picture out: capped at 45%, and only a hint for players who turned on Reduce Motion.
function FX.Flash(color: Color3, strength: number, t: number)
	flash.BackgroundColor3 = color
	flash.BackgroundTransparency = 1 - math.min(strength, 0.45) * (GuiService.ReducedMotionEnabled and 0.25 or 1)
	FX.Tween(flash, math.min(t, 0.4), { BackgroundTransparency = 1 }, "Quad", "In")
end

local mood = Instance.new("ColorCorrectionEffect")
mood.Name = "SceneMood"
mood.Parent = Lighting
-- Darken / tint the whole picture while a technique charges. Mood(nil) restores.
function FX.Mood(tint: Color3?, brightness: number?, t: number?, saturation: number?)
	FX.Tween(mood, t or 0.25, {
		TintColor = tint and tint:Lerp(Color3.new(1, 1, 1), 0.6) or Color3.new(1, 1, 1), -- a hint, so skin keeps its colour
		Brightness = (brightness or 0) * 0.45,
		Saturation = saturation or 0,
		Contrast = tint and 0.12 or 0,
	})
end

-- Two-tone impact frames: the picture turns to stark ink for a few frames.
local impact = Instance.new("ColorCorrectionEffect")
impact.Name, impact.Enabled = "ImpactFrame", false
impact.Parent = Lighting
local impactNext = 0
-- `sharp`: 0 to 1, a harder one for an awakened hero
function FX.ImpactFrame(tint: Color3?, sharp: number?)
	-- one soft two-tone beat, never a strobe
	local k = sharp or 0
	local now = os.clock()
	if now < impactNext or GuiService.ReducedMotionEnabled then
		return
	end
	impactNext = now + 0.6
	CameraRig.Hit(1 + 0.9 * k)
	impact.Enabled = true
	impact.Saturation, impact.Contrast, impact.Brightness = -1, 1.6 + 0.7 * k, 0.02
	impact.TintColor = (tint or Color3.fromRGB(255, 90, 110)):Lerp(Color3.new(1, 1, 1), 0.45)
	task.delay(0.09 + 0.05 * k, function()
		impact.Enabled = false
	end)
end

-- Puts the picture back at once: no tint, flash, speed lines, shake or lens of a match or a practice street is left.
local TINTS = { "PhantomTimeStop", "TimeStopFX", "TimeStopScene", "NightTimeStop", "SnowChill" } -- PowerFX and the scenes make these
function FX.Settle()
	FX.Mood(nil, 0, 0)
	impact.Enabled = false
	for _, name in TINTS do
		local tint = Lighting:FindFirstChild(name)
		if tint then
			tint:Destroy()
		end
	end
	linesUntil = 0
	FX.Tween(flash, 0, { BackgroundTransparency = 1 })
	CameraRig.Release()
	CameraRig.Trauma = 0
end

FX.Sound = Audio.Play

FX.Shake = CameraRig.Shake

return FX
