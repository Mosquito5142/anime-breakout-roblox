-- Classic Stud 3D World Builder: Anime Breakout - Ninja Valley
-- Builds Workspace.World.Lobby, Workspace.World.Arena, and Workspace.World.Arena.ShadowShogun
-- Designed to be executed in Roblox Studio Edit mode via execute_luau.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local Lighting = game:GetService("Lighting")

local recording = ChangeHistoryService:TryBeginRecording("Build Anime Breakout World")

-- ============================================================================
-- 1. CLEANUP OLD CLUTTER & STYLE LIGHTING
-- ============================================================================
for _, child in ipairs(workspace:GetChildren()) do
	if child:IsA("Terrain") or child:IsA("Camera") or child:IsA("SpawnLocation") then
		continue
	end
	if child.Name == "Baseplate" then
		-- Keep Baseplate as requested, push it safely below the world so it never Z-fights
		if child:IsA("BasePart") then
			child.CFrame = CFrame.new(0, -16, 0)
			child.Color = Color3.fromRGB(28, 32, 42)
			child.Material = Enum.Material.Plastic
			child.TopSurface = Enum.SurfaceType.Studs
			child.Anchored = true
		end
		continue
	end
	child:Destroy()
end

-- Style Lighting for crisp anime dusk contrast (makes Neon VFX & Sakura pop)
Lighting.ClockTime = 16.6
Lighting.Brightness = 2.2
Lighting.Ambient = Color3.fromRGB(58, 60, 86)
Lighting.OutdoorAmbient = Color3.fromRGB(98, 94, 128)
Lighting.ColorShift_Top = Color3.fromRGB(255, 222, 192)
Lighting.ColorShift_Bottom = Color3.fromRGB(48, 44, 72)
Lighting.GlobalShadows = true
Lighting.FogEnd = 100000

for _, fx in ipairs(Lighting:GetChildren()) do
	if fx:IsA("Atmosphere") or fx:IsA("BloomEffect") or fx:IsA("ColorCorrectionEffect") or fx:IsA("SunRaysEffect") then
		fx:Destroy()
	end
end

local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = 0.24
atmosphere.Offset = 0.18
atmosphere.Color = Color3.fromRGB(168, 152, 202)
atmosphere.Decay = Color3.fromRGB(92, 76, 118)
atmosphere.Glare = 0.15
atmosphere.Haze = 1.2
atmosphere.Parent = Lighting

local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.45
bloom.Size = 20
bloom.Threshold = 1.1
bloom.Parent = Lighting

local colorCorr = Instance.new("ColorCorrectionEffect")
colorCorr.Brightness = 0.02
colorCorr.Contrast = 0.12
colorCorr.Saturation = 0.18
colorCorr.Parent = Lighting

-- ============================================================================
-- 2. STUD MODEL CRAFT HELPERS
-- ============================================================================
local totalParts = 0

local function makeFolder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function makeRoot(parent: Model, worldPos: Vector3): Part
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = Vector3.new(1, 0.2, 1)
	root.CFrame = CFrame.new(worldPos + Vector3.new(0, 0.1, 0))
	root.Anchored = true
	root.CanCollide = false
	root.Transparency = 1
	root.TopSurface = Enum.SurfaceType.Smooth
	root.BottomSurface = Enum.SurfaceType.Smooth
	root.Parent = parent
	parent.PrimaryPart = root
	return root
end

local function studPart(origin: Vector3, opts: {
	name: string?,
	parent: Instance,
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
	p.Material = opts.material or Enum.Material.Plastic
	p.Transparency = opts.transparency or 0
	p.Anchored = true
	p.CanCollide = if opts.canCollide ~= nil then opts.canCollide else true
	if opts.shape then
		p.Shape = opts.shape
	end

	if p.Material == Enum.Material.Plastic then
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

	local cf = CFrame.new(origin + opts.pos)
	if opts.rot then
		cf = cf * CFrame.Angles(math.rad(opts.rot.X), math.rad(opts.rot.Y), math.rad(opts.rot.Z))
	end
	p.CFrame = cf
	p.Parent = opts.parent

	totalParts += 1
	if totalParts % 300 == 0 then
		task.wait()
	end
	return p
end

local function studWedge(origin: Vector3, opts: {
	name: string?,
	parent: Instance,
	size: Vector3,
	pos: Vector3,
	rot: Vector3?,
	color: Color3,
	material: Enum.Material?,
	canCollide: boolean?,
}): WedgePart
	local w = Instance.new("WedgePart")
	w.Name = opts.name or "StudWedge"
	w.Size = opts.size
	w.Color = opts.color
	w.Material = opts.material or Enum.Material.Plastic
	w.Anchored = true
	w.CanCollide = if opts.canCollide ~= nil then opts.canCollide else true
	w.TopSurface = Enum.SurfaceType.Studs
	w.BottomSurface = Enum.SurfaceType.Inlet

	local cf = CFrame.new(origin + opts.pos)
	if opts.rot then
		cf = cf * CFrame.Angles(math.rad(opts.rot.X), math.rad(opts.rot.Y), math.rad(opts.rot.Z))
	end
	w.CFrame = cf
	w.Parent = opts.parent

	totalParts += 1
	if totalParts % 300 == 0 then
		task.wait()
	end
	return w
end

local function addLight(part: BasePart, color: Color3, brightness: number, range: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Shadows = false
	light.Parent = part
end

local function addBillboard(parent: BasePart, title: string, subtitle: string?, accentColor: Color3, offsetY: number?)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Label"
	bb.Size = UDim2.new(0, 260, 0, 74)
	bb.StudsOffset = Vector3.new(0, offsetY or 5, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 120
	bb.Parent = parent

	local bg = Instance.new("Frame")
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
	bg.BackgroundTransparency = 0.2
	bg.Parent = bb

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = bg

	local stroke = Instance.new("UIStroke")
	stroke.Color = accentColor
	stroke.Thickness = 2.5
	stroke.Parent = bg

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Size = UDim2.new(1, -12, 0.56, 0)
	titleLbl.Position = UDim2.new(0, 6, 0.04, 0)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Font = Enum.Font.GothamBlack
	titleLbl.Text = title
	titleLbl.TextColor3 = accentColor
	titleLbl.TextScaled = true
	titleLbl.Parent = bg

	if subtitle then
		local subLbl = Instance.new("TextLabel")
		subLbl.Size = UDim2.new(1, -12, 0.36, 0)
		subLbl.Position = UDim2.new(0, 6, 0.6, 0)
		subLbl.BackgroundTransparency = 1
		subLbl.Font = Enum.Font.GothamBold
		subLbl.Text = subtitle
		subLbl.TextColor3 = Color3.fromRGB(235, 238, 245)
		subLbl.TextScaled = true
		subLbl.Parent = bg
	end
end

-- Reusable Classic Stud Cherry Blossom Tree
local function buildCherryBlossomTree(parent: Instance, basePos: Vector3, scale: number)
	local tree = Instance.new("Model")
	tree.Name = "CherryBlossomTree"
	tree.Parent = parent

	local barkDark = Color3.fromRGB(88, 58, 42)
	local barkMid = Color3.fromRGB(112, 76, 54)
	local sakura1 = Color3.fromRGB(255, 154, 194)
	local sakura2 = Color3.fromRGB(242, 116, 166)
	local sakura3 = Color3.fromRGB(255, 198, 222)

	-- Stepped roots + trunk
	studPart(basePos, { parent = tree, size = Vector3.new(3.2, 1.0, 3.2) * scale, pos = Vector3.new(0, 0.5, 0) * scale, color = barkDark })
	studPart(basePos, { parent = tree, size = Vector3.new(2.0, 5.5, 2.0) * scale, pos = Vector3.new(0, 3.5, 0) * scale, color = barkMid })
	studPart(basePos, { parent = tree, size = Vector3.new(1.5, 3.5, 1.5) * scale, pos = Vector3.new(0.4, 7.2, -0.3) * scale, rot = Vector3.new(0, 0, -10), color = barkDark })

	-- Branches
	studPart(basePos, { parent = tree, size = Vector3.new(1.1, 3.0, 1.1) * scale, pos = Vector3.new(-1.8, 7.0, 0.8) * scale, rot = Vector3.new(15, 0, 35), color = barkMid })
	studPart(basePos, { parent = tree, size = Vector3.new(1.1, 3.0, 1.1) * scale, pos = Vector3.new(2.0, 7.4, -0.9) * scale, rot = Vector3.new(-15, 0, -35), color = barkMid })

	-- Layered Stud Sakura Canopy Clusters
	local clusters = {
		{ pos = Vector3.new(0, 10.2, 0), size = Vector3.new(7.5, 3.0, 7.5), col = sakura1 },
		{ pos = Vector3.new(-3.2, 9.0, 1.8), size = Vector3.new(5.0, 2.5, 5.0), col = sakura2 },
		{ pos = Vector3.new(3.4, 9.4, -1.6), size = Vector3.new(5.2, 2.6, 5.2), col = sakura2 },
		{ pos = Vector3.new(0.8, 12.2, 0.4), size = Vector3.new(5.0, 2.2, 5.0), col = sakura3 },
		{ pos = Vector3.new(-1.8, 11.4, -2.4), size = Vector3.new(4.2, 2.0, 4.2), col = sakura1 },
		{ pos = Vector3.new(2.4, 11.2, 2.4), size = Vector3.new(4.0, 2.0, 4.0), col = sakura3 },
	}
	for i, c in ipairs(clusters) do
		studPart(basePos, {
			name = "Canopy_" .. i,
			parent = tree,
			size = c.size * scale,
			pos = c.pos * scale,
			color = c.col,
		})
	end
end

-- Reusable Stone Lantern
local function buildStoneLantern(parent: Instance, basePos: Vector3, glowColor: Color3)
	local lantern = Instance.new("Model")
	lantern.Name = "StoneLantern"
	lantern.Parent = parent

	local stone = Color3.fromRGB(116, 122, 134)
	local stoneDark = Color3.fromRGB(78, 84, 96)

	studPart(basePos, { parent = lantern, size = Vector3.new(2.6, 0.8, 2.6), pos = Vector3.new(0, 0.4, 0), color = stoneDark })
	studPart(basePos, { parent = lantern, size = Vector3.new(1.2, 3.6, 1.2), pos = Vector3.new(0, 2.6, 0), color = stone })
	studPart(basePos, { parent = lantern, size = Vector3.new(2.2, 0.5, 2.2), pos = Vector3.new(0, 4.65, 0), color = stoneDark })
	local core = studPart(basePos, { parent = lantern, size = Vector3.new(1.4, 1.6, 1.4), pos = Vector3.new(0, 5.7, 0), color = glowColor, material = Enum.Material.Neon })
	addLight(core, glowColor, 1.4, 18)
	studPart(basePos, { parent = lantern, size = Vector3.new(2.8, 0.6, 2.8), pos = Vector3.new(0, 6.8, 0), color = stoneDark })
	studPart(basePos, { parent = lantern, size = Vector3.new(1.4, 0.6, 1.4), pos = Vector3.new(0, 7.4, 0), color = stone })
end

-- ============================================================================
-- 3. WORLD CONTAINER
-- ============================================================================
local worldFolder = makeFolder("World", workspace)

-- ============================================================================
-- 4. BUILD LOBBY ISLAND (Workspace.World.Lobby at X=-130, Y=0, Z=0)
-- ============================================================================
local LOBBY_ORIGIN = Vector3.new(-130, 0, 0)
local lobbyModel = Instance.new("Model")
lobbyModel.Name = "Lobby"
lobbyModel.Parent = worldFolder
makeRoot(lobbyModel, LOBBY_ORIGIN)

local lobbyBase = makeFolder("Base", lobbyModel)
local lobbyStruct = makeFolder("Structure", lobbyModel)
local lobbyDecor = makeFolder("Decor", lobbyModel)

-- Color Palette (Ninja Dojo Classic Stud)
local COL_STONE_DARK = Color3.fromRGB(58, 62, 74)
local COL_STONE_MID = Color3.fromRGB(118, 124, 136)
local COL_STONE_LIGHT = Color3.fromRGB(154, 158, 166)
local COL_WOOD_WARM = Color3.fromRGB(146, 96, 60)
local COL_WOOD_DARK = Color3.fromRGB(92, 60, 38)
local COL_TORII_RED = Color3.fromRGB(196, 48, 44)
local COL_GOLD = Color3.fromRGB(238, 190, 58)
local COL_ROOF_DARK = Color3.fromRGB(40, 46, 62)
local COL_CYAN_NEON = Color3.fromRGB(0, 224, 255)
local COL_WARM_GLOW = Color3.fromRGB(255, 212, 120)

-- Main Plaza Foundation (top surface at Y = 2.0)
studPart(LOBBY_ORIGIN, { name = "IslandSubBase", parent = lobbyBase, size = Vector3.new(78, 4, 78), pos = Vector3.new(0, -2, 0), color = COL_STONE_DARK })
studPart(LOBBY_ORIGIN, { name = "PlazaFloor", parent = lobbyBase, size = Vector3.new(72, 2, 72), pos = Vector3.new(0, 1, 0), color = COL_STONE_MID })
-- Inner Courtyard Walkway (slightly raised by 0.1 to prevent Z-fighting)
studPart(LOBBY_ORIGIN, { name = "CourtyardCenter", parent = lobbyBase, size = Vector3.new(44, 0.2, 48), pos = Vector3.new(0, 2.1, 2), color = COL_STONE_LIGHT })
studPart(LOBBY_ORIGIN, { name = "CentralPath", parent = lobbyBase, size = Vector3.new(12, 0.16, 52), pos = Vector3.new(0, 2.22, -2), color = COL_WOOD_WARM })

-- Perimeter Low Stud Parapet Walls with entrance gaps
local wallSegs = {
	{ size = Vector3.new(72, 2.0, 2), pos = Vector3.new(0, 3.0, 35) },
	{ size = Vector3.new(2, 2.0, 72), pos = Vector3.new(-35, 3.0, 0) },
	{ size = Vector3.new(2, 2.0, 72), pos = Vector3.new(35, 3.0, 0) },
	{ size = Vector3.new(26, 2.0, 2), pos = Vector3.new(-23, 3.0, -35) },
	{ size = Vector3.new(26, 2.0, 2), pos = Vector3.new(23, 3.0, -35) },
}
for i, seg in ipairs(wallSegs) do
	studPart(LOBBY_ORIGIN, { name = "Parapet_" .. i, parent = lobbyBase, size = seg.size, pos = seg.pos, color = COL_STONE_DARK })
end

-- Torii Gate at North Plaza (Z = -22)
local torii = Instance.new("Model")
torii.Name = "ToriiGate"
torii.Parent = lobbyStruct
-- Pillar stone bases
studPart(LOBBY_ORIGIN, { parent = torii, size = Vector3.new(3.4, 2.4, 3.4), pos = Vector3.new(-9, 3.2, -22), color = COL_STONE_DARK })
studPart(LOBBY_ORIGIN, { parent = torii, size = Vector3.new(3.4, 2.4, 3.4), pos = Vector3.new(9, 3.2, -22), color = COL_STONE_DARK })
-- Vermilion pillars
studPart(LOBBY_ORIGIN, { parent = torii, size = Vector3.new(2.2, 16, 2.2), pos = Vector3.new(-9, 12.4, -22), color = COL_TORII_RED })
studPart(LOBBY_ORIGIN, { parent = torii, size = Vector3.new(2.2, 16, 2.2), pos = Vector3.new(9, 12.4, -22), color = COL_TORII_RED })
-- Lower crossbeam (Nuki)
studPart(LOBBY_ORIGIN, { parent = torii, size = Vector3.new(24, 1.6, 1.8), pos = Vector3.new(0, 16.2, -22), color = COL_TORII_RED })
-- Upper lintel (Kasagi) + black cap + upturned wing wedges
studPart(LOBBY_ORIGIN, { parent = torii, size = Vector3.new(28, 2.0, 2.8), pos = Vector3.new(0, 20.4, -22), color = COL_TORII_RED })
studPart(LOBBY_ORIGIN, { parent = torii, size = Vector3.new(29.2, 0.9, 3.2), pos = Vector3.new(0, 21.85, -22), color = COL_ROOF_DARK })
studWedge(LOBBY_ORIGIN, { parent = torii, size = Vector3.new(3.2, 1.8, 3.0), pos = Vector3.new(-15.5, 22.3, -22), rot = Vector3.new(0, 90, 0), color = COL_ROOF_DARK })
studWedge(LOBBY_ORIGIN, { parent = torii, size = Vector3.new(3.2, 1.8, 3.0), pos = Vector3.new(15.5, 22.3, -22), rot = Vector3.new(0, -90, 0), color = COL_ROOF_DARK })
-- Center Dojo Plaque
local plaque = studPart(LOBBY_ORIGIN, { name = "DojoPlaque", parent = torii, size = Vector3.new(5.6, 3.6, 1.2), pos = Vector3.new(0, 18.2, -21.2), color = COL_ROOF_DARK })
studPart(LOBBY_ORIGIN, { parent = torii, size = Vector3.new(6.0, 4.0, 0.8), pos = Vector3.new(0, 18.2, -21.5), color = COL_GOLD })
local plaqueGui = Instance.new("SurfaceGui")
plaqueGui.Face = Enum.NormalId.Back
plaqueGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
plaqueGui.PixelsPerStud = 40
plaqueGui.Parent = plaque
local plaqueTxt = Instance.new("TextLabel")
plaqueTxt.Size = UDim2.fromScale(1, 1)
plaqueTxt.BackgroundTransparency = 1
plaqueTxt.Font = Enum.Font.GothamBlack
plaqueTxt.Text = "NINJA\nVALLEY"
plaqueTxt.TextColor3 = COL_GOLD
plaqueTxt.TextScaled = true
plaqueTxt.Parent = plaqueGui

-- Dojo Backdrop Pavilion behind Torii (Z = -31)
local dojo = Instance.new("Model")
dojo.Name = "DojoPavilion"
dojo.Parent = lobbyStruct
studPart(LOBBY_ORIGIN, { parent = dojo, size = Vector3.new(26, 1.4, 10), pos = Vector3.new(0, 2.7, -31), color = COL_WOOD_DARK })
studPart(LOBBY_ORIGIN, { parent = dojo, size = Vector3.new(22, 10, 7), pos = Vector3.new(0, 8.4, -31.5), color = Color3.fromRGB(235, 226, 206) })
-- Wood frame pillars on Dojo front
for _, xOff in ipairs({ -10.5, -4, 4, 10.5 }) do
	studPart(LOBBY_ORIGIN, { parent = dojo, size = Vector3.new(1.2, 10.2, 1.2), pos = Vector3.new(xOff, 8.4, -27.8), color = COL_WOOD_DARK })
end
-- Glowing Shoji Window Panels
for _, xOff in ipairs({ -7.2, 0, 7.2 }) do
	studPart(LOBBY_ORIGIN, { parent = dojo, size = Vector3.new(4.8, 5.4, 0.4), pos = Vector3.new(xOff, 8.8, -27.9), color = COL_WARM_GLOW, material = Enum.Material.Neon })
end
-- Tiered Overhanging Stud Roof
studPart(LOBBY_ORIGIN, { parent = dojo, size = Vector3.new(29, 1.6, 12.5), pos = Vector3.new(0, 14.2, -31), color = COL_ROOF_DARK })
studPart(LOBBY_ORIGIN, { parent = dojo, size = Vector3.new(24, 1.6, 9.5), pos = Vector3.new(0, 15.8, -31), color = COL_ROOF_DARK })
studPart(LOBBY_ORIGIN, { parent = dojo, size = Vector3.new(19, 1.4, 6.5), pos = Vector3.new(0, 17.3, -31), color = COL_ROOF_DARK })
studPart(LOBBY_ORIGIN, { parent = dojo, size = Vector3.new(20, 0.8, 1.4), pos = Vector3.new(0, 18.4, -31), color = COL_GOLD })

-- 4 Stud Cherry Blossom Trees in Plaza Corners
buildCherryBlossomTree(lobbyDecor, LOBBY_ORIGIN + Vector3.new(-26, 2, -24), 1.15)
buildCherryBlossomTree(lobbyDecor, LOBBY_ORIGIN + Vector3.new(26, 2, -24), 1.15)
buildCherryBlossomTree(lobbyDecor, LOBBY_ORIGIN + Vector3.new(-26, 2, 24), 1.0)
buildCherryBlossomTree(lobbyDecor, LOBBY_ORIGIN + Vector3.new(26, 2, 24), 1.0)

-- Stone Lanterns lining the central path
buildStoneLantern(lobbyDecor, LOBBY_ORIGIN + Vector3.new(-11, 2, -16), COL_WARM_GLOW)
buildStoneLantern(lobbyDecor, LOBBY_ORIGIN + Vector3.new(11, 2, -16), COL_WARM_GLOW)
buildStoneLantern(lobbyDecor, LOBBY_ORIGIN + Vector3.new(-11, 2, 12), COL_WARM_GLOW)
buildStoneLantern(lobbyDecor, LOBBY_ORIGIN + Vector3.new(11, 2, 12), COL_WARM_GLOW)

-- CO-OP RAID QUEUE PAD (Workspace.World.Lobby.QueuePad — exact name for MatchManager)
local queuePad = studPart(LOBBY_ORIGIN, {
	name = "QueuePad",
	parent = lobbyModel,
	size = Vector3.new(16, 0.6, 12),
	pos = Vector3.new(0, 2.5, -6),
	color = Color3.fromRGB(32, 42, 60),
	canCollide = true,
})
-- Glowing Cyan Neon Border around QueuePad
studPart(LOBBY_ORIGIN, { name = "QueueBorderN", parent = lobbyStruct, size = Vector3.new(17.2, 0.7, 0.8), pos = Vector3.new(0, 2.55, -12.2), color = COL_CYAN_NEON, material = Enum.Material.Neon })
studPart(LOBBY_ORIGIN, { name = "QueueBorderS", parent = lobbyStruct, size = Vector3.new(17.2, 0.7, 0.8), pos = Vector3.new(0, 2.55, 0.2), color = COL_CYAN_NEON, material = Enum.Material.Neon })
studPart(LOBBY_ORIGIN, { name = "QueueBorderW", parent = lobbyStruct, size = Vector3.new(0.8, 0.7, 12.8), pos = Vector3.new(-8.2, 2.55, -6), color = COL_CYAN_NEON, material = Enum.Material.Neon })
studPart(LOBBY_ORIGIN, { name = "QueueBorderE", parent = lobbyStruct, size = Vector3.new(0.8, 0.7, 12.8), pos = Vector3.new(8.2, 2.55, -6), color = COL_CYAN_NEON, material = Enum.Material.Neon })
addLight(queuePad, COL_CYAN_NEON, 1.5, 22)

-- QueuePad SurfaceGui + BillboardGui
local qSurf = Instance.new("SurfaceGui")
qSurf.Name = "QueueSurfaceGui"
qSurf.Face = Enum.NormalId.Top
qSurf.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
qSurf.PixelsPerStud = 36
qSurf.Parent = queuePad

local qSurfLbl = Instance.new("TextLabel")
qSurfLbl.Size = UDim2.fromScale(1, 1)
qSurfLbl.BackgroundTransparency = 1
qSurfLbl.Font = Enum.Font.GothamBlack
qSurfLbl.Text = "CO-OP RAID QUEUE\n(1-4 PLAYERS)"
qSurfLbl.TextColor3 = COL_CYAN_NEON
qSurfLbl.TextScaled = true
qSurfLbl.Parent = qSurf

addBillboard(queuePad, "CO-OP BOSS RAID", "Step on pad to join (1-4 Players)", COL_CYAN_NEON, 5.5)

-- GACHA SHRINE (Workspace.World.Lobby.GachaShrine with ProximityPrompt "OpenGacha")
local gachaShrine = Instance.new("Model")
gachaShrine.Name = "GachaShrine"
gachaShrine.Parent = lobbyModel
local gachaPos = LOBBY_ORIGIN + Vector3.new(-21, 2, 4)

local gachaBase = studPart(gachaPos, { name = "AltarBase", parent = gachaShrine, size = Vector3.new(10, 1.6, 10), pos = Vector3.new(0, 0.8, 0), color = COL_STONE_DARK })
gachaShrine.PrimaryPart = gachaBase
studPart(gachaPos, { parent = gachaShrine, size = Vector3.new(7, 1.4, 7), pos = Vector3.new(0, 2.3, 0), color = COL_TORII_RED })
studPart(gachaPos, { parent = gachaShrine, size = Vector3.new(3.6, 2.6, 3.6), pos = Vector3.new(0, 4.3, 0), color = COL_STONE_MID })
-- Corner shrine pillars + canopy roof
for _, dx in ipairs({ -4.2, 4.2 }) do
	for _, dz in ipairs({ -4.2, 4.2 }) do
		studPart(gachaPos, { parent = gachaShrine, size = Vector3.new(1.1, 9.2, 1.1), pos = Vector3.new(dx, 6.2, dz), color = COL_TORII_RED })
	end
end
studPart(gachaPos, { parent = gachaShrine, size = Vector3.new(12, 1.2, 12), pos = Vector3.new(0, 11.2, 0), color = COL_ROOF_DARK })
studPart(gachaPos, { parent = gachaShrine, size = Vector3.new(8.5, 1.2, 8.5), pos = Vector3.new(0, 12.4, 0), color = COL_ROOF_DARK })
studPart(gachaPos, { parent = gachaShrine, size = Vector3.new(2.2, 1.4, 2.2), pos = Vector3.new(0, 13.7, 0), color = COL_GOLD })
-- Floating glowing Spirit Orb centerpiece
local gachaOrb = studPart(gachaPos, {
	name = "GachaOrb",
	parent = gachaShrine,
	size = Vector3.new(3.2, 3.2, 3.2),
	pos = Vector3.new(0, 7.6, 0),
	color = Color3.fromRGB(185, 85, 255),
	material = Enum.Material.Neon,
	shape = Enum.PartType.Ball,
	canCollide = false,
})
addLight(gachaOrb, Color3.fromRGB(185, 85, 255), 2.0, 20)
addBillboard(gachaOrb, "ABILITY GACHA", "Roll Anime Ball Styles (100 Coins)", Color3.fromRGB(210, 130, 255), 4.5)

local gachaPrompt = Instance.new("ProximityPrompt")
gachaPrompt.Name = "OpenGacha"
gachaPrompt.ActionText = "Roll Gacha"
gachaPrompt.ObjectText = "Ability Gacha Shrine"
gachaPrompt.MaxActivationDistance = 14
gachaPrompt.HoldDuration = 0
gachaPrompt.Parent = gachaBase

-- LOADOUT STAND (Workspace.World.Lobby.LoadoutStand with ProximityPrompt "OpenLoadout")
local loadoutStand = Instance.new("Model")
loadoutStand.Name = "LoadoutStand"
loadoutStand.Parent = lobbyModel
local loadoutPos = LOBBY_ORIGIN + Vector3.new(21, 2, 4)

local loadoutCounter = studPart(loadoutPos, { name = "Counter", parent = loadoutStand, size = Vector3.new(11, 3.2, 5.5), pos = Vector3.new(0, 1.6, 0), color = COL_WOOD_WARM })
loadoutStand.PrimaryPart = loadoutCounter
studPart(loadoutPos, { parent = loadoutStand, size = Vector3.new(11.6, 0.5, 6.1), pos = Vector3.new(0, 3.45, 0), color = COL_WOOD_DARK })
-- Roof canopy posts
for _, dx in ipairs({ -4.8, 4.8 }) do
	for _, dz in ipairs({ -2.2, 2.2 }) do
		studPart(loadoutPos, { parent = loadoutStand, size = Vector3.new(0.9, 6.5, 0.9), pos = Vector3.new(dx, 6.9, dz), color = COL_WOOD_DARK })
	end
end
studPart(loadoutPos, { parent = loadoutStand, size = Vector3.new(13, 1.2, 8), pos = Vector3.new(0, 10.6, 0), color = Color3.fromRGB(48, 86, 152) })
studPart(loadoutPos, { parent = loadoutStand, size = Vector3.new(13.4, 0.5, 1.2), pos = Vector3.new(0, 11.4, 0), color = COL_GOLD })

-- 5 Mini Ball Style Display Orbs on the counter
local displayColors = {
	Color3.fromRGB(50, 210, 255),
	Color3.fromRGB(255, 90, 40),
	Color3.fromRGB(70, 145, 255),
	Color3.fromRGB(175, 70, 255),
	Color3.fromRGB(255, 215, 65),
}
for i, orbCol in ipairs(displayColors) do
	local xOff = -4 + (i - 1) * 2
	studPart(loadoutPos, { parent = loadoutStand, size = Vector3.new(1.0, 0.6, 1.0), pos = Vector3.new(xOff, 4.0, 0), color = COL_STONE_DARK })
	studPart(loadoutPos, {
		name = "DisplayOrb_" .. i,
		parent = loadoutStand,
		size = Vector3.new(1.1, 1.1, 1.1),
		pos = Vector3.new(xOff, 5.0, 0),
		color = orbCol,
		material = Enum.Material.Neon,
		shape = Enum.PartType.Ball,
		canCollide = false,
	})
end
addBillboard(loadoutCounter, "BALL LOADOUT", "Equip Unlocked Energy Orbs", COL_GOLD, 9.5)

local loadoutPrompt = Instance.new("ProximityPrompt")
loadoutPrompt.Name = "OpenLoadout"
loadoutPrompt.ActionText = "Open Loadout"
loadoutPrompt.ObjectText = "Ball Style Loadout"
loadoutPrompt.MaxActivationDistance = 14
loadoutPrompt.HoldDuration = 0
loadoutPrompt.Parent = loadoutCounter

-- Move (or create) SpawnLocation onto the Lobby Plaza facing the Torii Gate & QueuePad
local spawnLoc = workspace:FindFirstChildOfClass("SpawnLocation")
if not spawnLoc then
	spawnLoc = Instance.new("SpawnLocation")
	spawnLoc.Name = "SpawnLocation"
	spawnLoc.Parent = workspace
end
spawnLoc.Size = Vector3.new(8, 0.5, 8)
spawnLoc.CFrame = CFrame.new(LOBBY_ORIGIN + Vector3.new(0, 2.45, 18))
spawnLoc.Anchored = true
spawnLoc.CanCollide = true
spawnLoc.Neutral = true
spawnLoc.Duration = 0
spawnLoc.Material = Enum.Material.Plastic
spawnLoc.TopSurface = Enum.SurfaceType.Studs
spawnLoc.Color = Color3.fromRGB(64, 152, 224)

-- ============================================================================
-- 5. BUILD NINJA VALLEY ARENA (Workspace.World.Arena at X=0, Y=2, Z=0)
-- ============================================================================
local ARENA_ORIGIN = Vector3.new(0, 2, 0)
local arenaModel = Instance.new("Model")
arenaModel.Name = "Arena"
arenaModel.Parent = worldFolder
makeRoot(arenaModel, ARENA_ORIGIN)

-- Required Runtime Empty Folders directly under Workspace.World.Arena
makeFolder("Blocks", arenaModel)
makeFolder("Balls", arenaModel)
makeFolder("Effects", arenaModel)

local arenaGeo = makeFolder("Geometry", arenaModel)
local arenaScenic = makeFolder("ScenicValley", arenaModel)

-- Main 60x84 Playing Board (Top surface sits cleanly at Y = 2.0, which is ARENA_ORIGIN.Y)
studPart(ARENA_ORIGIN, {
	name = "ArenaSubFoundation",
	parent = arenaGeo,
	size = Vector3.new(68, 4, 92),
	pos = Vector3.new(0, -4, 0),
	color = Color3.fromRGB(26, 28, 38),
})
studPart(ARENA_ORIGIN, {
	name = "ArenaBoard",
	parent = arenaGeo,
	size = Vector3.new(60, 2, 84),
	pos = Vector3.new(0, -1, 0),
	color = Color3.fromRGB(36, 40, 52),
})

-- Subtle Lane Guide Strips (Y = +0.06 above board, non-colliding)
for _, laneX in ipairs({ -20, -10, 0, 10, 20 }) do
	studPart(ARENA_ORIGIN, {
		name = "LaneLine_" .. laneX,
		parent = arenaGeo,
		size = Vector3.new(0.4, 0.08, 72),
		pos = Vector3.new(laneX, 0.04, -2),
		color = Color3.fromRGB(50, 56, 74),
		canCollide = false,
	})
end

-- Glowing Neon Bumper Walls (Left X=-30, Right X=+30, Top Z=-42)
local wallColor = Color3.fromRGB(48, 52, 68)
local bumperNeon = Color3.fromRGB(0, 220, 255)
local dangerNeon = Color3.fromRGB(255, 48, 68)

-- Left Wall
studPart(ARENA_ORIGIN, { name = "WallLeft", parent = arenaGeo, size = Vector3.new(3, 5, 88), pos = Vector3.new(-31.5, 2.5, 0), color = wallColor })
studPart(ARENA_ORIGIN, { name = "BumperLeft", parent = arenaGeo, size = Vector3.new(0.5, 1.4, 84), pos = Vector3.new(-29.85, 1.4, 0), color = bumperNeon, material = Enum.Material.Neon })
-- Right Wall
studPart(ARENA_ORIGIN, { name = "WallRight", parent = arenaGeo, size = Vector3.new(3, 5, 88), pos = Vector3.new(31.5, 2.5, 0), color = wallColor })
studPart(ARENA_ORIGIN, { name = "BumperRight", parent = arenaGeo, size = Vector3.new(0.5, 1.4, 84), pos = Vector3.new(29.85, 1.4, 0), color = bumperNeon, material = Enum.Material.Neon })
-- Top Wall (behind Boss)
studPart(ARENA_ORIGIN, { name = "WallTop", parent = arenaGeo, size = Vector3.new(66, 6, 3), pos = Vector3.new(0, 3, -43.5), color = wallColor })
studPart(ARENA_ORIGIN, { name = "BumperTop", parent = arenaGeo, size = Vector3.new(60, 1.4, 0.5), pos = Vector3.new(0, 1.4, -41.85), color = Color3.fromRGB(220, 55, 85), material = Enum.Material.Neon })

-- Corner Ninja Pillars with Glowing Crimson Beacons
for _, cx in ipairs({ -32, 32 }) do
	for _, cz in ipairs({ -43, 43 }) do
		studPart(ARENA_ORIGIN, { parent = arenaGeo, size = Vector3.new(4.5, 11, 4.5), pos = Vector3.new(cx, 5.5, cz), color = COL_STONE_DARK })
		studPart(ARENA_ORIGIN, { parent = arenaGeo, size = Vector3.new(5.2, 1.0, 5.2), pos = Vector3.new(cx, 11.5, cz), color = COL_ROOF_DARK })
		local beacon = studPart(ARENA_ORIGIN, { parent = arenaGeo, size = Vector3.new(2.2, 2.2, 2.2), pos = Vector3.new(cx, 13.1, cz), color = dangerNeon, material = Enum.Material.Neon })
		addLight(beacon, dangerNeon, 1.2, 24)
	end
end

-- Bottom Paddle Rail Strip at Z = 34 (exact PADDLE_Z)
local paddleRail = studPart(ARENA_ORIGIN, {
	name = "PaddleRail",
	parent = arenaGeo,
	size = Vector3.new(58, 0.16, 1.4),
	pos = Vector3.new(0, 0.08, 34),
	color = bumperNeon,
	material = Enum.Material.Neon,
	canCollide = false,
})
addLight(paddleRail, bumperNeon, 0.8, 18)

-- Red Danger Strip at Z = 40 (exact LOSE_Z)
studPart(ARENA_ORIGIN, {
	name = "DangerStrip",
	parent = arenaGeo,
	size = Vector3.new(58, 0.16, 1.6),
	pos = Vector3.new(0, 0.08, 40),
	color = dangerNeon,
	material = Enum.Material.Neon,
	canCollide = false,
})
-- Subtle low safety curb at Z = 43 so avatars don't fall off back
studPart(ARENA_ORIGIN, { name = "BottomCurb", parent = arenaGeo, size = Vector3.new(66, 1.4, 2), pos = Vector3.new(0, 0.7, 43), color = COL_STONE_DARK })

-- Elevated Boss Throne at Z = -34 (exact BOSS_Z)
local throne = Instance.new("Model")
throne.Name = "BossThrone"
throne.Parent = arenaGeo
studPart(ARENA_ORIGIN, { name = "ThroneStep1", parent = throne, size = Vector3.new(26, 1.0, 14), pos = Vector3.new(0, 0.5, -34), color = Color3.fromRGB(44, 42, 56) })
studPart(ARENA_ORIGIN, { name = "ThroneStep2", parent = throne, size = Vector3.new(20, 1.0, 11), pos = Vector3.new(0, 1.5, -34), color = Color3.fromRGB(62, 34, 46) })
-- Throne Glowing Rim
studPart(ARENA_ORIGIN, { parent = throne, size = Vector3.new(20.4, 0.25, 0.4), pos = Vector3.new(0, 2.05, -28.4), color = dangerNeon, material = Enum.Material.Neon, canCollide = false })
-- Twin Dragon/Oni Throne Pillars + Braziers
for _, tx in ipairs({ -13, 13 }) do
	studPart(ARENA_ORIGIN, { parent = throne, size = Vector3.new(3.2, 12, 3.2), pos = Vector3.new(tx, 6, -37), color = Color3.fromRGB(36, 36, 48) })
	studPart(ARENA_ORIGIN, { parent = throne, size = Vector3.new(3.8, 1.2, 3.8), pos = Vector3.new(tx, 12.6, -37), color = COL_TORII_RED })
	local flame = studPart(ARENA_ORIGIN, { parent = throne, size = Vector3.new(2.0, 2.4, 2.0), pos = Vector3.new(tx, 14.4, -37), color = Color3.fromRGB(255, 70, 50), material = Enum.Material.Neon })
	addLight(flame, Color3.fromRGB(255, 75, 55), 1.6, 26)
end
-- Grand Shogun Banner Wall behind Throne
studPart(ARENA_ORIGIN, { parent = throne, size = Vector3.new(18, 14, 1.4), pos = Vector3.new(0, 8, -40.5), color = Color3.fromRGB(130, 28, 36) })
studPart(ARENA_ORIGIN, { parent = throne, size = Vector3.new(19.2, 1.0, 1.8), pos = Vector3.new(0, 15.2, -40.5), color = COL_GOLD })
studPart(ARENA_ORIGIN, { parent = throne, size = Vector3.new(4.0, 4.0, 0.4), pos = Vector3.new(0, 10.5, -39.6), color = COL_GOLD, material = Enum.Material.Neon, shape = Enum.PartType.Cylinder, rot = Vector3.new(0, 90, 0) })

-- Outer Ninja Valley Cliffs & Trees (framing the arena without blocking view)
for _, side in ipairs({ -1, 1 }) do
	local cx = side * 46
	studPart(ARENA_ORIGIN, { parent = arenaScenic, size = Vector3.new(22, 10, 90), pos = Vector3.new(cx, -1, 0), color = Color3.fromRGB(54, 60, 74) })
	studPart(ARENA_ORIGIN, { parent = arenaScenic, size = Vector3.new(18, 3, 84), pos = Vector3.new(cx + side * 2, 5.5, 0), color = Color3.fromRGB(68, 128, 72) })
	buildCherryBlossomTree(arenaScenic, ARENA_ORIGIN + Vector3.new(cx + side * 2, 7, -24), 1.05)
	buildCherryBlossomTree(arenaScenic, ARENA_ORIGIN + Vector3.new(cx + side * 2, 7, 16), 0.95)
end

-- ============================================================================
-- 6. BUILD SHADOW SHOGUN BOSS (Workspace.World.Arena.ShadowShogun, ~18 studs tall)
-- ============================================================================
-- Stands on top of BossThrone (ARENA_ORIGIN.Y + 2 = 4.0) at Z = -34, facing +Z
local BOSS_ORIGIN = Vector3.new(0, 4, -34)
local bossModel = Instance.new("Model")
bossModel.Name = "ShadowShogun"
bossModel.Parent = arenaModel
makeRoot(bossModel, BOSS_ORIGIN)

local bossLegs = makeFolder("Legs", bossModel)
local bossTorso = makeFolder("Torso", bossModel)
local bossArms = makeFolder("Arms", bossModel)
local bossHead = makeFolder("Head", bossModel)
local bossWeapons = makeFolder("Weapons", bossModel)

local COL_ARMOR_DARK = Color3.fromRGB(32, 34, 46)
local COL_ARMOR_MID = Color3.fromRGB(54, 58, 74)
local COL_CRIMSON = Color3.fromRGB(186, 34, 46)
local COL_EYE_NEON = Color3.fromRGB(255, 28, 52)
local COL_BLADE_NEON = Color3.fromRGB(215, 45, 255)

-- Feet & Armored Greaves (Y = 0 to 5.2)
for _, side in ipairs({ -1, 1 }) do
	local lx = side * 2.4
	studPart(BOSS_ORIGIN, { parent = bossLegs, size = Vector3.new(2.8, 1.2, 4.0), pos = Vector3.new(lx, 0.6, 0.4), color = COL_ARMOR_DARK })
	studPart(BOSS_ORIGIN, { parent = bossLegs, size = Vector3.new(2.6, 4.2, 2.8), pos = Vector3.new(lx, 3.3, 0), color = COL_ARMOR_MID })
	-- Gold knee & shin plates
	studPart(BOSS_ORIGIN, { parent = bossLegs, size = Vector3.new(2.8, 1.4, 0.5), pos = Vector3.new(lx, 4.2, 1.55), color = COL_GOLD })
	studPart(BOSS_ORIGIN, { parent = bossLegs, size = Vector3.new(2.2, 2.0, 0.4), pos = Vector3.new(lx, 2.2, 1.5), color = COL_CRIMSON })
end

-- Armored Skirt Plates (Kusazuri) + Waist Obi (Y = 5.2 to 7.2)
studPart(BOSS_ORIGIN, { parent = bossTorso, size = Vector3.new(7.4, 1.8, 4.0), pos = Vector3.new(0, 6.1, 0), color = COL_ARMOR_DARK })
studPart(BOSS_ORIGIN, { parent = bossTorso, size = Vector3.new(7.8, 1.0, 4.4), pos = Vector3.new(0, 7.2, 0), color = COL_CRIMSON })
studPart(BOSS_ORIGIN, { parent = bossTorso, size = Vector3.new(2.0, 1.4, 0.6), pos = Vector3.new(0, 7.2, 2.3), color = COL_GOLD })

-- Chest Cuirass (Do) (Y = 7.7 to 12.2)
studPart(BOSS_ORIGIN, { parent = bossTorso, size = Vector3.new(8.0, 4.6, 4.4), pos = Vector3.new(0, 10.0, 0), color = COL_ARMOR_DARK })
studPart(BOSS_ORIGIN, { parent = bossTorso, size = Vector3.new(6.8, 3.6, 0.6), pos = Vector3.new(0, 10.1, 2.3), color = COL_ARMOR_MID })
-- Glowing Crimson Chest Core
local chestCore = studPart(BOSS_ORIGIN, { name = "ChestCore", parent = bossTorso, size = Vector3.new(2.2, 2.2, 0.6), pos = Vector3.new(0, 10.2, 2.65), color = COL_EYE_NEON, material = Enum.Material.Neon })
addLight(chestCore, COL_EYE_NEON, 1.8, 22)

-- Twin Back War Banners (Sashimono) for iconic silhouette
for _, side in ipairs({ -1, 1 }) do
	studPart(BOSS_ORIGIN, { parent = bossTorso, size = Vector3.new(0.5, 11.0, 0.5), pos = Vector3.new(side * 3.4, 14.5, -2.5), rot = Vector3.new(-10, 0, side * -8), color = COL_ARMOR_DARK })
	studPart(BOSS_ORIGIN, { parent = bossTorso, size = Vector3.new(2.2, 6.5, 0.3), pos = Vector3.new(side * 4.2, 16.5, -3.0), rot = Vector3.new(-10, 0, side * -8), color = COL_CRIMSON })
end

-- Massive Layered Shoulder Pauldrons (Sode) + Arms + Twin Katanas
for _, side in ipairs({ -1, 1 }) do
	local sx = side * 5.6
	-- 3-Tier Shoulder Pauldrons
	studPart(BOSS_ORIGIN, { parent = bossArms, size = Vector3.new(3.6, 1.2, 4.8), pos = Vector3.new(sx, 12.2, 0), rot = Vector3.new(0, 0, side * -18), color = COL_CRIMSON })
	studPart(BOSS_ORIGIN, { parent = bossArms, size = Vector3.new(3.8, 1.2, 4.4), pos = Vector3.new(sx + side * 0.4, 10.9, 0), rot = Vector3.new(0, 0, side * -22), color = COL_ARMOR_DARK })
	studPart(BOSS_ORIGIN, { parent = bossArms, size = Vector3.new(3.6, 0.6, 4.6), pos = Vector3.new(sx + side * 0.2, 12.7, 0), rot = Vector3.new(0, 0, side * -18), color = COL_GOLD })

	-- Upper Arm + Forearm Gauntlet (angled forward)
	studPart(BOSS_ORIGIN, { parent = bossArms, size = Vector3.new(2.2, 4.0, 2.2), pos = Vector3.new(side * 5.4, 8.8, 0.6), rot = Vector3.new(-15, 0, side * -8), color = COL_ARMOR_MID })
	studPart(BOSS_ORIGIN, { parent = bossArms, size = Vector3.new(2.4, 2.4, 3.4), pos = Vector3.new(side * 5.8, 6.8, 2.4), color = COL_ARMOR_DARK })
	studPart(BOSS_ORIGIN, { parent = bossArms, size = Vector3.new(2.6, 0.6, 2.6), pos = Vector3.new(side * 5.8, 7.6, 2.6), color = COL_GOLD })

	-- Twin Katanas (held dramatically outward/forward)
	local hiltPos = Vector3.new(side * 6.2, 6.8, 4.0)
	local kRot = Vector3.new(24, side * 18, side * -16)
	studPart(BOSS_ORIGIN, { name = "KatanaHilt_" .. side, parent = bossWeapons, size = Vector3.new(0.7, 3.0, 0.7), pos = hiltPos, rot = kRot, color = COL_CRIMSON })
	studPart(BOSS_ORIGIN, { name = "KatanaGuard_" .. side, parent = bossWeapons, size = Vector3.new(1.8, 0.4, 1.8), pos = hiltPos + Vector3.new(side * 0.4, 1.5, 0.7), rot = kRot, color = COL_GOLD })
	-- Dark Steel Spine + Glowing Neon Energy Edge
	studPart(BOSS_ORIGIN, { name = "KatanaBlade_" .. side, parent = bossWeapons, size = Vector3.new(0.45, 11.0, 0.9), pos = hiltPos + Vector3.new(side * 1.9, 6.6, 3.2), rot = kRot, color = Color3.fromRGB(46, 50, 64), material = Enum.Material.SmoothPlastic })
	studPart(BOSS_ORIGIN, { name = "KatanaEdge_" .. side, parent = bossWeapons, size = Vector3.new(0.3, 11.2, 0.45), pos = hiltPos + Vector3.new(side * 1.9, 6.6, 3.7), rot = kRot, color = COL_BLADE_NEON, material = Enum.Material.Neon })
end

-- Head, Fierce Menpo Mask, Glowing Crimson Eyes & Horned Kabuto Helmet (Y = 12.4 to 18.6)
studPart(BOSS_ORIGIN, { parent = bossHead, size = Vector3.new(3.8, 3.8, 3.8), pos = Vector3.new(0, 14.3, 0.2), color = Color3.fromRGB(28, 30, 38), material = Enum.Material.SmoothPlastic })
-- Menpo (Samurai Face Mask)
studPart(BOSS_ORIGIN, { parent = bossHead, size = Vector3.new(4.0, 1.6, 1.0), pos = Vector3.new(0, 13.3, 2.0), color = COL_CRIMSON })
studPart(BOSS_ORIGIN, { parent = bossHead, size = Vector3.new(2.4, 0.5, 0.6), pos = Vector3.new(0, 13.1, 2.55), color = COL_GOLD })
-- Glowing Crimson Eyes
for _, side in ipairs({ -1, 1 }) do
	studPart(BOSS_ORIGIN, {
		name = "BossEye_" .. side,
		parent = bossHead,
		size = Vector3.new(1.1, 0.55, 0.4),
		pos = Vector3.new(side * 1.0, 14.7, 2.15),
		rot = Vector3.new(0, 0, side * 14),
		color = COL_EYE_NEON,
		material = Enum.Material.Neon,
	})
end
-- Kabuto Dome + Flared Neck Guard (Shikoro)
studPart(BOSS_ORIGIN, { parent = bossHead, size = Vector3.new(4.8, 2.0, 4.8), pos = Vector3.new(0, 16.4, 0.1), color = COL_ARMOR_DARK })
studPart(BOSS_ORIGIN, { parent = bossHead, size = Vector3.new(5.8, 1.2, 5.4), pos = Vector3.new(0, 15.2, -0.4), color = COL_CRIMSON })
studPart(BOSS_ORIGIN, { parent = bossHead, size = Vector3.new(6.4, 1.0, 5.8), pos = Vector3.new(0, 14.2, -0.7), color = COL_ARMOR_DARK })
-- Iconic Golden Horned Maedate Crest (reaches ~18.6 studs)
studPart(BOSS_ORIGIN, { parent = bossHead, size = Vector3.new(1.4, 1.4, 0.6), pos = Vector3.new(0, 16.6, 2.6), color = COL_GOLD })
for _, side in ipairs({ -1, 1 }) do
	studPart(BOSS_ORIGIN, {
		name = "KabutoHorn_" .. side,
		parent = bossHead,
		size = Vector3.new(0.8, 3.8, 0.6),
		pos = Vector3.new(side * 2.1, 17.8, 2.5),
		rot = Vector3.new(0, 0, side * -38),
		color = COL_GOLD,
		material = Enum.Material.Neon,
	})
end

if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end

local lobbyCF, lobbySize = lobbyModel:GetBoundingBox()
local arenaCF, arenaSize = arenaModel:GetBoundingBox()
local bossCF, bossSize = bossModel:GetBoundingBox()

return string.format(
	"Built World successfully | Total Parts: %d | Lobby: center=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f) | Arena: center=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f) | ShadowShogun: center=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f)",
	totalParts,
	lobbyCF.Position.X, lobbyCF.Position.Y, lobbyCF.Position.Z, lobbySize.X, lobbySize.Y, lobbySize.Z,
	arenaCF.Position.X, arenaCF.Position.Y, arenaCF.Position.Z, arenaSize.X, arenaSize.Y, arenaSize.Z,
	bossCF.Position.X, bossCF.Position.Y, bossCF.Position.Z, bossSize.X, bossSize.Y, bossSize.Z
)
