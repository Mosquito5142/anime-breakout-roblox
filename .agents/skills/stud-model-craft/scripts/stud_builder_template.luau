-- Stud Model Craft: Reusable Luau Builder Template
-- Execute via Roblox Studio MCP `execute_luau` (datamodel_type = "Edit")

local ChangeHistoryService = game:GetService("ChangeHistoryService")

local MODEL_NAME = "StudModel"
local ORIGIN = Vector3.new(0, 0, 0) -- Bottom-center ground position

local recording = ChangeHistoryService:TryBeginRecording("Create " .. MODEL_NAME)

-- Remove previous iteration if regenerating
local existing = workspace:FindFirstChild(MODEL_NAME)
if existing then
	existing:Destroy()
end

local model = Instance.new("Model")
model.Name = MODEL_NAME

-- Invisible grounded PrimaryPart for clean PivotTo placement
local root = Instance.new("Part")
root.Name = "Root"
root.Size = Vector3.new(1, 0.2, 1)
root.CFrame = CFrame.new(ORIGIN + Vector3.new(0, 0.1, 0))
root.Anchored = true
root.CanCollide = false
root.Transparency = 1
root.TopSurface = Enum.SurfaceType.Smooth
root.BottomSurface = Enum.SurfaceType.Smooth
root.Parent = model
model.PrimaryPart = root

local partCount = 0

local function makeFolder(name: string, parent: Instance?): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent or model
	return f
end

-- Core Stud Part helper
-- `pos` is relative to ORIGIN; `size` is Vector3; `rot` is optional Euler degrees Vector3
local function studPart(opts: {
	name: string?,
	parent: Instance?,
	size: Vector3,
	pos: Vector3,
	rot: Vector3?,
	color: Color3,
	material: Enum.Material?,
	transparency: number?,
	allStuds: boolean?,
	shape: Enum.PartType?,
	canCollide: boolean?,
}): Part
	local p = Instance.new("Part")
	p.Name = opts.name or "StudPart"
	p.Size = opts.size
	p.Color = opts.color
	p.Material = opts.material or Enum.Material.Plastic -- Plastic required to render classic studs!
	p.Transparency = opts.transparency or 0
	p.Anchored = true
	p.CanCollide = if opts.canCollide ~= nil then opts.canCollide else true
	if opts.shape then
		p.Shape = opts.shape
	end

	-- Surface setup
	local mat = p.Material
	if mat == Enum.Material.Plastic then
		p.TopSurface = Enum.SurfaceType.Studs
		p.BottomSurface = Enum.SurfaceType.Inlet
		local side = if opts.allStuds then Enum.SurfaceType.Studs else Enum.SurfaceType.Smooth
		p.FrontSurface = side
		p.BackSurface = side
		p.LeftSurface = side
		p.RightSurface = side
	else
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.FrontSurface = Enum.SurfaceType.Smooth
		p.BackSurface = Enum.SurfaceType.Smooth
		p.LeftSurface = Enum.SurfaceType.Smooth
		p.RightSurface = Enum.SurfaceType.Smooth
	end

	local cf = CFrame.new(ORIGIN + opts.pos)
	if opts.rot then
		cf = cf * CFrame.Angles(math.rad(opts.rot.X), math.rad(opts.rot.Y), math.rad(opts.rot.Z))
	end
	p.CFrame = cf
	p.Parent = opts.parent or model

	partCount += 1
	if partCount % 300 == 0 then
		task.wait()
	end
	return p
end

-- Wedge helper for roofs, slopes, bevels, ears, fins
local function studWedge(opts: {
	name: string?,
	parent: Instance?,
	size: Vector3,
	pos: Vector3,
	rot: Vector3?,
	color: Color3,
	material: Enum.Material?,
}): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = opts.name or "StudWedge"
	w.Size = opts.size
	w.Color = opts.color
	w.Material = opts.material or Enum.Material.Plastic
	w.Anchored = true
	w.TopSurface = Enum.SurfaceType.Studs
	w.BottomSurface = Enum.SurfaceType.Inlet

	local cf = CFrame.new(ORIGIN + opts.pos)
	if opts.rot then
		cf = cf * CFrame.Angles(math.rad(opts.rot.X), math.rad(opts.rot.Y), math.rad(opts.rot.Z))
	end
	w.CFrame = cf
	w.Parent = opts.parent or model

	partCount += 1
	if partCount % 300 == 0 then
		task.wait()
	end
	return w
end

-- Helper to add a warm glowing lantern/light accent
local function addGlowLight(parentPart: BasePart, color: Color3, brightness: number?, range: number?)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness or 1.5
	light.Range = range or 14
	light.Shadows = true
	light.Parent = parentPart
end

-- === BUILD MODEL PARTS HERE ===
-- Example folders:
-- local baseFolder = makeFolder("Base")
-- local bodyFolder = makeFolder("Body")
-- local detailFolder = makeFolder("Details")

model.Parent = workspace

if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end

-- Return bounding box info for automatic screen_capture framing
local cf, size = model:GetBoundingBox()
return string.format(
	"Created %s | Parts: %d | Center: (%.2f, %.2f, %.2f) | Size: (%.2f, %.2f, %.2f)",
	model.Name, partCount, cf.Position.X, cf.Position.Y, cf.Position.Z, size.X, size.Y, size.Z
)
