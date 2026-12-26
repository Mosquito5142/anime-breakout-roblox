--!strict
-- The Spotted Hat Surgeon's operating theatre around the boss (his E, and what his R leaves behind). It stands exactly
-- as long as it works: the server sends the match time it has left with every state (HeroPowers.SurgeonDome), and that
-- time waits through cutscenes. A cutscene only hides it. Painted, no Neon anywhere.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Remotes = require(ReplicatedStorage.Shared:WaitForChild("Remotes"))
local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local SkillShow = require(script.Parent:WaitForChild("SkillShow"))

local SurgeonDome = {}

local V, A = Vector3.new, CFrame.Angles
local TAU = math.pi * 2
local CYAN, DEEP, PALE = Color3.fromHex("4FD9E8"), Color3.fromHex("1E8FA6"), Color3.fromHex("E6FFFA")
local MINT, LILAC, INK = Color3.fromHex("5CEEA8"), Color3.fromHex("B9A6F0"), Color3.fromHex("0E1A26")
local ALERT = Color3.fromHex("FFB03A")
local AWAY = CFrame.new(0, -120, 0)
local FLOOR = GameConfig.ARENA_ORIGIN.Y
local TALL = 1.35 -- higher than wide, so it clears the boss
local OPEN, WARN = 0.28, 1.5 -- seconds of unfolding, and of warning before it goes
local LEVELS = { 0.42, 0.82, 1.18 } -- the rings on its wall, as angles
local FLOOR_RINGS = { 0.36, 0.66 }
local ARCS, ARC_STEPS = 4, 14 -- arcs from kerb to kerb over the top

type Stroke = { Part }
type Look = {
	model: Model, skin: Part, plan: Part, ink: Stroke, rim: Stroke, rings: { Stroke }, levels: { Stroke }, arcs: { Stroke }, spokes: Stroke,
	beat: Stroke, ticks: Stroke, seals: { { Part } }, lit: Highlight, drawn: number, alert: boolean,
}

local function solid(parent: Instance, color: Color3, tr: number?): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Transparency, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, tr or 0, AWAY, parent
	return p
end
local function strokes(parent: Instance, n: number, color: Color3): Stroke
	local list = {}
	for i = 1, n do
		list[i] = solid(parent, color)
	end
	return list
end
-- a line along f(0..1)
local function draw(list: Stroke, f: (number) -> Vector3, w: number, h: number)
	local a = f(0)
	for i, p in list do
		local b = f(i / #list)
		p.Size = V(w, h, math.max(0.05, (b - a).Magnitude + w * 0.3))
		p.CFrame = CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.001))
		a = b
	end
end
local function ring(at: Vector3, r: number): (number) -> Vector3
	return function(u)
		return at + V(math.cos(u * TAU) * r, 0, math.sin(u * TAU) * r)
	end
end

local function build(): Look
	local m = Instance.new("Model")
	m.Name = "SurgeonDome"
	local lines = Instance.new("Model")
	lines.Name, lines.Parent = "Lines", m
	local hl = Instance.new("Highlight")
	hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency = 1, INK, 0.15
	hl.DepthMode, hl.Parent = Enum.HighlightDepthMode.Occluded, lines
	local skin, plan = solid(m, CYAN, 0.88), solid(m, DEEP, 0.78)
	local round = Instance.new("SpecialMesh")
	round.MeshType, round.Parent = Enum.MeshType.Sphere, skin
	plan.Shape = Enum.PartType.Cylinder
	local look: Look = {
		model = m, skin = skin, plan = plan, ink = strokes(m, 48, INK), rim = strokes(lines, 48, CYAN), rings = {}, levels = {}, arcs = {},
		spokes = strokes(m, 8, CYAN), beat = strokes(m, 32, MINT), ticks = strokes(lines, 12, PALE), seals = {}, lit = hl, drawn = -1, alert = false,
	}
	for i = 1, #FLOOR_RINGS do
		look.rings[i] = strokes(m, 28, i == 1 and MINT or CYAN)
	end
	for i = 1, #LEVELS do
		look.levels[i] = strokes(m, 28, i == 1 and PALE or CYAN)
	end
	for i = 1, ARCS do
		look.arcs[i] = strokes(m, ARC_STEPS, PALE)
	end
	for i = 1, 6 do -- medical crosses walking round the kerb
		local color = i % 2 == 0 and LILAC or MINT
		look.seals[i] = { solid(lines, color), solid(lines, color) }
	end
	return look
end

-- What only changes with its size: drawn while it unfolds, then left alone.
local function frame(look: Look, at: Vector3, s: number)
	look.skin.Size, look.skin.CFrame = V(s * 2, s * 2 * TALL, s * 2), CFrame.new(at)
	look.plan.Size, look.plan.CFrame = V(0.06, s * 2, s * 2), CFrame.new(at + V(0, 0.12, 0)) * A(0, 0, math.pi / 2)
	draw(look.ink, ring(at + V(0, 0.18, 0), s), 1.5, 0.12)
	draw(look.rim, ring(at + V(0, 0.32, 0), s), 0.72, 0.2)
	for i, k in FLOOR_RINGS do
		draw(look.rings[i], ring(at + V(0, 0.2, 0), s * k), 0.22, 0.1)
	end
	for i, high in LEVELS do
		draw(look.levels[i], ring(at + V(0, math.sin(high) * s * TALL, 0), s * math.cos(high)), 0.2, 0.2)
	end
	for i, arc in look.arcs do
		local w = (i - 0.5) / ARCS * math.pi
		draw(arc, function(u)
			local e = u * math.pi
			return at + V(math.cos(w) * math.cos(e) * s, math.sin(e) * s * TALL, math.sin(w) * math.cos(e) * s)
		end, 0.16, 0.16)
	end
	for i, p in look.spokes do
		local w = i / #look.spokes * TAU
		local dir = V(math.cos(w), 0, math.sin(w))
		local a, b = at + V(0, 0.2, 0) + dir * s * FLOOR_RINGS[1], at + V(0, 0.2, 0) + dir * s
		p.Size, p.CFrame = V(0.16, 0.1, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b)
	end
end

local function recolor(look: Look, on: boolean)
	if look.alert == on then
		return
	end
	look.alert = on
	for _, p in look.rim do
		p.Color = on and ALERT or CYAN
	end
	for _, p in look.levels[1] do
		p.Color = on and ALERT or PALE
	end
end

------------------------------------------------------------------ how long it stands
local left, frozen = 0, false -- seconds of match time, and whether that stands still
local center, radius, size = V(0, FLOOR, 0), 16, 0
local practice = false -- opened on the practice street, which has no server
local look: Look? = nil
local age = 0

local function close()
	left = 0
	local l = look
	if l then
		look = nil
		l.model:Destroy()
	end
end

-- The street of the skill preview keeps no state to send: there the time is counted here.
function SurgeonDome.Practice(at: Vector3, r: number, seconds: number)
	practice, frozen = true, false
	center, radius, left = V(at.X, FLOOR, at.Z), r, seconds
end

;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	if type(p) ~= "table" or (practice and CameraRig.Preview) then
		return
	end
	local d = p.State == "Playing" and p.Dome or nil
	practice = false
	if not d then
		left = 0
		return
	end
	frozen = p.Frozen == true
	center, radius, left = V(d.X, FLOOR, d.Z), d.R, d.Left
end)

RunService.RenderStepped:Connect(function(dt: number)
	if practice and not CameraRig.Preview then
		left, practice = 0, false
	end
	local scene = SkillShow.Active
	if left > 0 and not frozen and not (practice and scene) then
		left -= dt
	end
	if left <= 0 then
		if look then
			close()
			if not scene then -- it lets go: a ring runs outwards, nothing of the dome stays
				FX.Ring(center + V(0, 0.4, 0), radius * 0.9, radius * 1.15, PALE, 0.22, "FX_Ring").Material = Enum.Material.SmoothPlastic
				FX.Sound("pop", 0.8, 0.8)
			end
		end
		return
	end
	local l = look
	if not l then
		l = build()
		look, size, age = l, 0, 0
	end
	local now = l :: Look
	now.model.Parent = not scene and FX.Folder or nil -- never in the picture of a cutscene, and back the moment it is over
	if scene then
		size = radius -- it has unfolded meanwhile
		return
	end

	age += dt
	size += math.clamp(radius - size, -radius * dt / OPEN, radius * dt / OPEN)
	if math.abs(now.drawn - size) > 0.01 then
		now.drawn = size
		frame(now, center, size)
	end
	local warn = left < WARN
	local blink = warn and (left * 3.4) % 1 > 0.5 -- about five flashes, the last one ends with the dome
	recolor(now, blink)
	now.skin.Transparency = warn and (blink and 0.8 or 0.95) or 0.88
	now.plan.Transparency = warn and (blink and 0.62 or 0.9) or 0.78
	now.plan.Color = blink and ALERT or DEEP

	-- a heartbeat runs out over the floor, quicker at the end
	local b = (age * (warn and 2.6 or 1.2)) % 1
	draw(now.beat, ring(center + V(0, 0.26, 0), size * (0.12 + 0.86 * (1 - (1 - b) ^ 2))), math.max(0.05, 0.6 * (1 - b)), 0.1)
	for i, p in now.ticks do
		local w = age * 0.6 + i * TAU / 12
		local dir = V(math.cos(w), 0, math.sin(w))
		local long = i % 3 == 0 and 1.9 or 1
		p.Size, p.CFrame = V(i % 3 == 0 and 0.5 or 0.3, 0.14, long), CFrame.lookAt(center + V(0, 0.36, 0) + dir * (size - 0.4 - long / 2), center + V(0, 0.36, 0) + dir * size * 2)
	end
	for i, q in now.seals do
		local w = age * 0.6 + (i + 0.5) * TAU / #now.seals
		local cf = CFrame.new(center + V(math.cos(w) * size * 0.82, 0.42, math.sin(w) * size * 0.82)) * A(0, -w, 0)
		local s = 2.5 * size / 16
		q[1].Size, q[2].Size = V(s, 0.16, s * 0.34), V(s * 0.34, 0.18, s)
		q[1].CFrame, q[2].CFrame = cf, cf
	end
end)

return SurgeonDome
