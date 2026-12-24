--!strict
-- VFXController.client.luau (Plan v3 — 16 Anime Heroes, Zero-Neon Cel-Shaded Edition)
-- Renders all 16 R 2.5s 3D Cutscenes using REAL Blender 3D meshes from ReplicatedStorage.BlenderWeapons
-- (BajrangFist, 9x SantoryuKatana, MalevolentShrine, TengaiMeteor, MahoragaWheel),
-- cel-shaded SmoothPlastic + Highlight ink outlines, ParticleEmitter bursts, and jagged lightning.
-- STRICT ZERO Enum.Material.Neon ANYWHERE!

local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local VFXEvent: RemoteEvent = Remotes.VFXEvent
local BossAttackWarning: RemoteEvent = Remotes.BossAttackWarning
local CutsceneEvent: RemoteEvent = Remotes.CutsceneEvent

local ARENA_ORIGIN: Vector3 = GameConfig.ARENA_ORIGIN
local PADDLE_Z: number = ARENA_ORIGIN.Z + GameConfig.PADDLE_Z
local LOSE_Z: number = ARENA_ORIGIN.Z + GameConfig.LOSE_Z
local BOSS_Z: number = ARENA_ORIGIN.Z + GameConfig.BOSS_Z
local BOSS_POS: Vector3 = GameConfig.Boss.ShadowShogun.Position

local vfxFolder: Folder = Workspace:FindFirstChild("ClientVFX") :: Folder
if not vfxFolder then
	vfxFolder = Instance.new("Folder")
	vfxFolder.Name = "ClientVFX"
	vfxFolder.Parent = Workspace
end

local function getBlenderAsset(assetName: string): Model?
	local folder = ReplicatedStorage:FindFirstChild("BlenderWeapons")
	if not folder then
		return nil
	end
	local asset = folder:FindFirstChild(assetName)
	if asset and asset:IsA("Model") then
		return asset
	end
	return nil
end

local shakeMagnitude: number = 0
local shakeDecayRate: number = 6
local zoomMagnitude: number = 0
local zoomDecayRate: number = 2.2

local function triggerCameraShake(intensity: number, decay: number?)
	shakeMagnitude = math.max(shakeMagnitude, intensity)
	shakeDecayRate = decay or 6
	localPlayer:SetAttribute("CameraShake", shakeMagnitude)
end

local function triggerCameraZoom(amount: number, decay: number?)
	zoomMagnitude = math.max(zoomMagnitude, amount)
	zoomDecayRate = decay or 2.2
	localPlayer:SetAttribute("CameraZoom", zoomMagnitude)
end

RunService.RenderStepped:Connect(function(dt: number)
	if shakeMagnitude > 0.01 then
		shakeMagnitude = math.max(0, shakeMagnitude - shakeMagnitude * shakeDecayRate * dt)
		localPlayer:SetAttribute("CameraShake", shakeMagnitude)
	elseif localPlayer:GetAttribute("CameraShake") ~= 0 then
		localPlayer:SetAttribute("CameraShake", 0)
	end

	if zoomMagnitude > 0.005 then
		zoomMagnitude = math.max(0, zoomMagnitude - zoomMagnitude * zoomDecayRate * dt)
		localPlayer:SetAttribute("CameraZoom", zoomMagnitude)
	elseif localPlayer:GetAttribute("CameraZoom") ~= 0 then
		localPlayer:SetAttribute("CameraZoom", 0)
	end
end)

-- Zero-Neon Cel-Shaded Part helper (SmoothPlastic + optional ink Highlight outline)
local function makeAnimePart(name: string, size: Vector3, cf: CFrame, color: Color3, transparency: number?, shape: Enum.PartType?, outlineColor: Color3?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Transparency = transparency or 0
	part.Size = size
	if shape then
		part.Shape = shape
	end
	part.CFrame = cf
	part.Parent = vfxFolder

	if outlineColor then
		local hl = Instance.new("Highlight")
		hl.FillTransparency = 1
		hl.OutlineColor = outlineColor
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = part
	end

	return part
end

-- Anime ParticleEmitter burst (clean cel-shaded sparks / smoke / wind puffs)
local function spawnParticleBurst(worldPos: Vector3, color1: Color3, color2: Color3, count: number, speedRange: NumberRange, sizeStart: number, lifetime: number)
	local anchor = Instance.new("Part")
	anchor.Name = "AnimeParticleAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.5, 0.5, 0.5)
	anchor.CFrame = CFrame.new(worldPos)
	anchor.Parent = vfxFolder

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(color1, color2)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, sizeStart),
		NumberSequenceKeypoint.new(0.5, sizeStart * 1.15),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.75, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Speed = speedRange
	emitter.Lifetime = NumberRange.new(lifetime * 0.7, lifetime)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 3.5
	emitter.LightEmission = 0.25
	emitter.LightInfluence = 0.6
	emitter.Rate = 0
	emitter.Parent = anchor

	emitter:Emit(count)
	Debris:AddItem(anchor, lifetime + 0.3)
end

-- Jagged multi-segment Anime Lightning Bolt
local function spawnAnimeLightning(startPos: Vector3, endPos: Vector3, color: Color3, segments: number, duration: number)
	local prev = startPos
	for s = 1, segments do
		local t = s / segments
		local nextPos = startPos:Lerp(endPos, t)
		if s < segments then
			nextPos += Vector3.new((math.random() * 2 - 1) * 3.5, (math.random() * 2 - 1) * 1.2, (math.random() * 2 - 1) * 3.5)
		end
		local diff = nextPos - prev
		local dist = diff.Magnitude
		if dist > 0.1 then
			local seg = makeAnimePart(
				"AnimeLightningSeg",
				Vector3.new(0.55, 0.55, dist),
				CFrame.lookAt(prev + diff * 0.5, nextPos),
				color,
				0,
				Enum.PartType.Block,
				Color3.fromRGB(18, 12, 22)
			)
			TweenService:Create(seg, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(0.08, 0.08, dist),
				Transparency = 1,
			}):Play()
			Debris:AddItem(seg, duration + 0.05)
		end
		prev = nextPos
	end
end

local function spawnFloatingText(worldPos: Vector3, text: string, color: Color3, textSize: number?, duration: number?)
	local life = duration or 0.95
	local anchor = Instance.new("Part")
	anchor.Name = "FloatingTextAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.CFrame = CFrame.new(worldPos)
	anchor.Parent = vfxFolder

	local billboard = Instance.new("BillboardGui")
	billboard.AlwaysOnTop = true
	billboard.Size = UDim2.fromOffset(320, 74)
	billboard.StudsOffset = Vector3.new(0, 2, 0)
	billboard.Adornee = anchor
	billboard.Parent = anchor

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.Text = text
	label.TextColor3 = color
	label.TextSize = textSize or 24
	label.TextStrokeColor3 = Color3.fromRGB(16, 12, 22)
	label.TextStrokeTransparency = 0
	label.Parent = billboard

	TweenService:Create(anchor, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		CFrame = CFrame.new(worldPos + Vector3.new(0, 5.5, 0)),
	}):Play()

	TweenService:Create(label, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()

	Debris:AddItem(anchor, life + 0.05)
end

local function tintLightingBriefly(ambient: Color3, brightnessScale: number, duration: number)
	local origAmbient = Lighting.Ambient
	local origBrightness = Lighting.Brightness
	TweenService:Create(Lighting, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Ambient = ambient,
		Brightness = math.max(0.75, origBrightness * brightnessScale),
	}):Play()
	task.delay(duration, function()
		TweenService:Create(Lighting, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Ambient = origAmbient,
			Brightness = origBrightness,
		}):Play()
	end)
end

local function fadeOutModel(model: Model, fadeTime: number)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			TweenService:Create(d, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Transparency = 1,
			}):Play()
		end
	end
end

--------------------------------------------------------------------------------
-- 16 FULL 2.5s 3D ANIME CUTSCENES (Real Blender Meshes + Zero-Neon Cel-Shading)
--------------------------------------------------------------------------------

-- 1. Gojo: Hollow Purple
local function playCutsceneHollowPurple(origin: Vector3, duration: number)
	local mergeCenter = origin + Vector3.new(0, 4.5, -6)
	local blueOrb = makeAnimePart("CutsceneBlueOrb", Vector3.new(4.2, 4.2, 4.2), CFrame.new(mergeCenter + Vector3.new(-10, 0, 0)), Color3.fromRGB(48, 145, 240), 0, Enum.PartType.Ball, Color3.fromRGB(15, 35, 85))
	local redOrb = makeAnimePart("CutsceneRedOrb", Vector3.new(4.2, 4.2, 4.2), CFrame.new(mergeCenter + Vector3.new(10, 0, 0)), Color3.fromRGB(225, 48, 65), 0, Enum.PartType.Ball, Color3.fromRGB(80, 12, 24))

	local orbitTime = duration * 0.62
	task.spawn(function()
		local t0 = os.clock()
		local nextSpark = 0
		while os.clock() - t0 < orbitTime and blueOrb.Parent and redOrb.Parent do
			local elapsed = os.clock() - t0
			local p = math.clamp(elapsed / orbitTime, 0, 1)
			local angle = p * math.pi * 6.5
			local rad = 11 * (1 - p * 0.92)
			local offset = Vector3.new(math.cos(angle) * rad, math.sin(angle * 2) * 1.6 * (1 - p), math.sin(angle) * rad)
			blueOrb.CFrame = CFrame.new(mergeCenter + offset)
			redOrb.CFrame = CFrame.new(mergeCenter - offset)
			if elapsed >= nextSpark then
				nextSpark = elapsed + 0.12
				spawnParticleBurst(mergeCenter + offset, Color3.fromRGB(70, 170, 255), Color3.fromRGB(220, 240, 255), 5, NumberRange.new(4, 10), 0.9, 0.35)
				spawnParticleBurst(mergeCenter - offset, Color3.fromRGB(235, 55, 75), Color3.fromRGB(255, 195, 200), 5, NumberRange.new(4, 10), 0.9, 0.35)
			end
			RunService.RenderStepped:Wait()
		end
		if blueOrb.Parent then blueOrb:Destroy() end
		if redOrb.Parent then redOrb:Destroy() end

		local purpleSphere = makeAnimePart("HollowCollisionSphere", Vector3.new(5, 5, 5), CFrame.new(mergeCenter), Color3.fromRGB(125, 42, 215), 0.1, Enum.PartType.Ball, Color3.fromRGB(20, 10, 32))
		local inkRing = makeAnimePart("HollowInkRing", Vector3.new(0.45, 7, 7), CFrame.new(mergeCenter) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(32, 16, 48), 0.15, Enum.PartType.Cylinder, Color3.fromRGB(165, 85, 245))
		TweenService:Create(purpleSphere, TweenInfo.new(0.9, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(36, 36, 36), Transparency = 1 }):Play()
		TweenService:Create(inkRing, TweenInfo.new(0.85, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(0.2, 48, 48), Transparency = 1 }):Play()
		spawnParticleBurst(mergeCenter, Color3.fromRGB(145, 55, 235), Color3.fromRGB(25, 15, 40), 36, NumberRange.new(18, 42), 2.0, 0.85)
		triggerCameraShake(2.4, 3.2)
		Debris:AddItem(purpleSphere, 0.95)
		Debris:AddItem(inkRing, 0.9)
	end)

	Debris:AddItem(blueOrb, duration + 0.2)
	Debris:AddItem(redOrb, duration + 0.2)
end

-- 2. Zoro: Asura 9-Sword (9x Real Blender SantoryuKatana)
local function playCutsceneAsuraBlades(origin: Vector3, duration: number)
	tintLightingBriefly(Color3.fromRGB(65, 38, 78), 0.55, duration)
	local katanaTpl = getBlenderAsset("SantoryuKatana")
	local haloCenter = origin + Vector3.new(0, 5.5, 2)

	for i = 1, 9 do
		local frac = (i - 5) / 4
		local angleZ = math.rad(frac * 76)
		local targetCF = CFrame.new(haloCenter) * CFrame.Angles(0, 0, angleZ) * CFrame.new(0, 8.5, 0)

		if katanaTpl then
			local bladeModel = katanaTpl:Clone()
			bladeModel.Name = "CutsceneAsuraKatana_" .. tostring(i)
			bladeModel:ScaleTo(bladeModel:GetScale() * 2.1)
			bladeModel:PivotTo(CFrame.new(haloCenter) * CFrame.Angles(0, 0, angleZ) * CFrame.new(0, 3.5, 0))
			bladeModel.Parent = vfxFolder

			task.spawn(function()
				local t0 = os.clock()
				local startCF = bladeModel:GetPivot()
				while os.clock() - t0 < 0.45 and bladeModel.Parent do
					local p = math.clamp((os.clock() - t0) / 0.45, 0, 1)
					bladeModel:PivotTo(startCF:Lerp(targetCF, 1 - (1 - p) ^ 3))
					RunService.RenderStepped:Wait()
				end
				task.wait(duration * 0.42)
				local launchStart = os.clock()
				local curCF = bladeModel:GetPivot()
				local flyCF = CFrame.new(haloCenter + Vector3.new(frac * 18, 4, -38)) * CFrame.Angles(math.rad(-75), 0, angleZ)
				while os.clock() - launchStart < 0.45 and bladeModel.Parent do
					local p = math.clamp((os.clock() - launchStart) / 0.45, 0, 1)
					bladeModel:PivotTo(curCF:Lerp(flyCF, p * p))
					RunService.RenderStepped:Wait()
				end
			end)
			Debris:AddItem(bladeModel, duration + 0.15)
		else
			local blade = makeAnimePart("CutsceneAsuraBlade" .. tostring(i), Vector3.new(0.65, 14, 0.3), targetCF, Color3.fromRGB(40, 195, 115), 0, Enum.PartType.Block, Color3.fromRGB(16, 22, 20))
			Debris:AddItem(blade, duration + 0.1)
		end
	end

	spawnParticleBurst(origin + Vector3.new(0, 3, 0), Color3.fromRGB(42, 205, 120), Color3.fromRGB(115, 45, 185), 32, NumberRange.new(10, 26), 1.8, 1.1)
	task.delay(duration * 0.68, function()
		triggerCameraShake(2.2, 3.2)
		spawnParticleBurst(BOSS_POS, Color3.fromRGB(45, 215, 125), Color3.fromRGB(230, 245, 235), 34, NumberRange.new(16, 36), 2.2, 0.8)
	end)
end

-- 3. Luffy Gear 5: Bajrang Gun (Real Blender BajrangFist) & 14. All Might: United States of Smash (Golden BajrangFist!)
local function playCutsceneGiantFistSlam(duration: number, isGoldenAllMight: boolean)
	local impactPos = Vector3.new(ARENA_ORIGIN.X, ARENA_ORIGIN.Y + 1, -12)
	local skyPos = Vector3.new(ARENA_ORIGIN.X, ARENA_ORIGIN.Y + 42, -12)

	-- Storm clouds / Heroic wind clouds
	for i = 1, 9 do
		local ang = (i / 9) * math.pi * 2
		local rad = if i == 1 then 0 else (11 + (i % 2) * 5)
		local cloudPos = skyPos + Vector3.new(math.cos(ang) * rad, math.random(-2, 3), math.sin(ang) * rad)
		local cloudColor = if isGoldenAllMight
			then (if i % 2 == 0 then Color3.fromRGB(255, 215, 70) else Color3.fromRGB(65, 145, 245))
			else (if i % 2 == 0 then Color3.fromRGB(246, 244, 240) else Color3.fromRGB(224, 222, 230))
		local cloud = makeAnimePart("SkyCloud_" .. tostring(i), Vector3.new(4, 3, 4), CFrame.new(cloudPos), cloudColor, 0, Enum.PartType.Ball, Color3.fromRGB(50, 48, 62))
		TweenService:Create(cloud, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = Vector3.new(16 + math.random(0, 6), 9.5, 16 + math.random(0, 6)),
		}):Play()
		task.delay(duration * 0.82, function()
			if cloud.Parent then
				TweenService:Create(cloud, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
			end
		end)
		Debris:AddItem(cloud, duration + 0.35)
	end

	-- Jagged lightning arcs
	for i = 1, 6 do
		task.delay(0.18 + i * 0.18, function()
			local lx = impactPos.X + (math.random() * 2 - 1) * 16
			local lz = impactPos.Z + (math.random() * 2 - 1) * 12
			local boltColor = if isGoldenAllMight
				then (if i % 2 == 0 then Color3.fromRGB(255, 215, 65) else Color3.fromRGB(70, 160, 255))
				else (if i % 2 == 0 then Color3.fromRGB(215, 38, 48) else Color3.fromRGB(250, 245, 230))
			spawnAnimeLightning(Vector3.new(lx, skyPos.Y, lz), Vector3.new(lx + (math.random() * 2 - 1) * 4, impactPos.Y + 1, lz + (math.random() * 2 - 1) * 4), boltColor, 6, 0.28)
		end)
	end

	local fistTpl = getBlenderAsset("BajrangFist")
	if fistTpl then
		local fistModel = fistTpl:Clone()
		fistModel.Name = if isGoldenAllMight then "CutsceneGoldenSmashFist" else "CutsceneBajrangFist"
		if isGoldenAllMight then
			for _, d in ipairs(fistModel:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Color = Color3.fromRGB(255, 205, 55)
					d.Material = Enum.Material.SmoothPlastic
				end
			end
		end
		local startCF = CFrame.new(skyPos + Vector3.new(0, 14, 0))
		local hoverCF = CFrame.new(skyPos + Vector3.new(0, -4, 0))
		local slamCF = CFrame.new(impactPos + Vector3.new(0, 10, 0))
		fistModel:PivotTo(startCF)
		fistModel.Parent = vfxFolder

		task.spawn(function()
			local t0 = os.clock()
			local hoverDur = duration * 0.48
			while os.clock() - t0 < hoverDur and fistModel.Parent do
				local p = math.clamp((os.clock() - t0) / hoverDur, 0, 1)
				fistModel:PivotTo(startCF:Lerp(hoverCF, 1 - (1 - p) ^ 2))
				RunService.RenderStepped:Wait()
			end
			task.wait(duration * 0.08)
			local t1 = os.clock()
			local slamDur = duration * 0.21
			while os.clock() - t1 < slamDur and fistModel.Parent do
				local p = math.clamp((os.clock() - t1) / slamDur, 0, 1)
				fistModel:PivotTo(hoverCF:Lerp(slamCF, p * p * p))
				RunService.RenderStepped:Wait()
			end
			if fistModel.Parent then
				fistModel:PivotTo(slamCF)
			end
		end)

		task.delay(duration * 0.92, function()
			if fistModel.Parent then
				fadeOutModel(fistModel, 0.4)
			end
		end)
		Debris:AddItem(fistModel, duration + 0.5)
	end

	task.delay(duration * 0.77, function()
		local ringColor = if isGoldenAllMight then Color3.fromRGB(255, 215, 70) else Color3.fromRGB(245, 238, 225)
		local pColor2 = if isGoldenAllMight then Color3.fromRGB(65, 145, 245) else Color3.fromRGB(215, 42, 52)
		local slamRing = makeAnimePart("GiantSlamRing", Vector3.new(0.8, 10, 10), CFrame.new(impactPos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), ringColor, 0.15, Enum.PartType.Cylinder, Color3.fromRGB(22, 16, 26))
		TweenService:Create(slamRing, TweenInfo.new(0.75, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(0.3, 58, 58), Transparency = 1 }):Play()
		spawnParticleBurst(impactPos + Vector3.new(0, 3, 0), ringColor, pColor2, 48, NumberRange.new(22, 50), 3.4, 0.95)
		triggerCameraShake(3.0, 2.8)
		Debris:AddItem(slamRing, 0.8)
	end)
end

-- 4. Sukuna: Malevolent Shrine (Real Blender MalevolentShrine + Cleave slashes!)
local function playCutsceneMalevolentShrine(duration: number)
	tintLightingBriefly(Color3.fromRGB(85, 18, 28), 0.48, duration)
	local shrinePos = Vector3.new(ARENA_ORIGIN.X, ARENA_ORIGIN.Y, -8)
	local shrineTpl = getBlenderAsset("MalevolentShrine")

	if shrineTpl then
		local shrine = shrineTpl:Clone()
		shrine.Name = "CutsceneMalevolentShrine"
		local startCF = CFrame.new(shrinePos + Vector3.new(0, -18, 0))
		local riseCF = CFrame.new(shrinePos + Vector3.new(0, 2, 0))
		shrine:PivotTo(startCF)
		shrine.Parent = vfxFolder

		task.spawn(function()
			local t0 = os.clock()
			while os.clock() - t0 < 0.7 and shrine.Parent do
				local p = math.clamp((os.clock() - t0) / 0.7, 0, 1)
				shrine:PivotTo(startCF:Lerp(riseCF, 1 - (1 - p) ^ 3))
				RunService.RenderStepped:Wait()
			end
		end)
		task.delay(duration * 0.88, function()
			if shrine.Parent then
				fadeOutModel(shrine, 0.45)
			end
		end)
		Debris:AddItem(shrine, duration + 0.5)
	end

	-- Rapid crimson Cleave / Dismantle slash lines across the entire arena!
	for i = 1, 14 do
		task.delay(0.45 + i * 0.11, function()
			local sx = ARENA_ORIGIN.X + (math.random() * 2 - 1) * 24
			local sz = ARENA_ORIGIN.Z + (math.random() * 2 - 1) * 26
			local slash = makeAnimePart(
				"ShrineCleaveSlash",
				Vector3.new(22, 0.45, 0.9),
				CFrame.new(sx, ARENA_ORIGIN.Y + 3 + math.random() * 8, sz) * CFrame.Angles(math.rad(math.random(-35, 35)), math.rad(math.random(0, 180)), 0),
				if i % 2 == 0 then Color3.fromRGB(220, 32, 48) else Color3.fromRGB(24, 14, 22),
				0.05,
				Enum.PartType.Block,
				Color3.fromRGB(255, 80, 95)
			)
			TweenService:Create(slash, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(30, 0.1, 0.1), Transparency = 1 }):Play()
			Debris:AddItem(slash, 0.35)
		end)
	end
	spawnParticleBurst(shrinePos + Vector3.new(0, 5, 0), Color3.fromRGB(195, 28, 45), Color3.fromRGB(25, 12, 18), 40, NumberRange.new(16, 36), 2.4, 1.0)
	triggerCameraShake(2.2, 2.6)
end

-- 5. Madara: Tengai Shinsei (Double Real Blender TengaiMeteor!)
local function playCutsceneTengaiShinsei(duration: number)
	tintLightingBriefly(Color3.fromRGB(75, 42, 32), 0.55, duration)
	local meteorTpl = getBlenderAsset("TengaiMeteor")
	local impactPos = Vector3.new(ARENA_ORIGIN.X, ARENA_ORIGIN.Y + 2, -10)

	local function dropMeteor(delaySec: number, scaleMult: number, xOffset: number)
		task.delay(delaySec, function()
			local startPos = impactPos + Vector3.new(xOffset, 52, -6)
			local endPos = impactPos + Vector3.new(xOffset, 4, 0)
			if meteorTpl then
				local m = meteorTpl:Clone()
				m.Name = "CutsceneTengaiMeteor"
				m:ScaleTo(m:GetScale() * scaleMult)
				m:PivotTo(CFrame.new(startPos))
				m.Parent = vfxFolder

				task.spawn(function()
					local t0 = os.clock()
					local fallDur = 0.85
					while os.clock() - t0 < fallDur and m.Parent do
						local p = math.clamp((os.clock() - t0) / fallDur, 0, 1)
						m:PivotTo(CFrame.new(startPos:Lerp(endPos, p * p)) * CFrame.Angles(p * 3, p * 2, 0))
						RunService.RenderStepped:Wait()
					end
					local ring = makeAnimePart("MeteorSlamRing", Vector3.new(0.8, 8, 8), CFrame.new(endPos.X, ARENA_ORIGIN.Y + 0.5, endPos.Z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(235, 105, 42), 0.15, Enum.PartType.Cylinder, Color3.fromRGB(24, 14, 12))
					TweenService:Create(ring, TweenInfo.new(0.7, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(0.3, 52, 52), Transparency = 1 }):Play()
					spawnParticleBurst(endPos, Color3.fromRGB(245, 115, 40), Color3.fromRGB(65, 48, 42), 42, NumberRange.new(20, 46), 3.0, 0.9)
					triggerCameraShake(2.8, 3.0)
					Debris:AddItem(ring, 0.75)
					task.delay(0.3, function()
						if m.Parent then fadeOutModel(m, 0.35) end
					end)
				end)
				Debris:AddItem(m, 1.65)
			else
				local rock = makeAnimePart("FallbackMeteor", Vector3.new(18, 18, 18), CFrame.new(startPos), Color3.fromRGB(85, 58, 48), 0, Enum.PartType.Ball, Color3.fromRGB(22, 14, 12))
				TweenService:Create(rock, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(endPos) }):Play()
				Debris:AddItem(rock, 1.3)
			end
		end)
	end

	dropMeteor(0.15, 1.0, -3)
	dropMeteor(0.95, 1.15, 4)
end

-- 6. Megumi: Mahoraga Wheel (Real Blender MahoragaWheel spinning above head!)
local function playCutsceneMahoragaWheel(origin: Vector3, duration: number)
	tintLightingBriefly(Color3.fromRGB(48, 52, 72), 0.65, duration)
	local wheelCenter = origin + Vector3.new(0, 9.5, -1)
	local wheelTpl = getBlenderAsset("MahoragaWheel")

	if wheelTpl then
		local wheel = wheelTpl:Clone()
		wheel.Name = "CutsceneMahoragaWheel"
		wheel:ScaleTo(wheel:GetScale() * 1.35)
		wheel:PivotTo(CFrame.new(wheelCenter))
		wheel.Parent = vfxFolder

		task.spawn(function()
			local t0 = os.clock()
			local nextPulse = 0.25
			while os.clock() - t0 < duration * 0.9 and wheel.Parent do
				local elapsed = os.clock() - t0
				local angle = elapsed * math.pi * 1.4
				wheel:PivotTo(CFrame.new(wheelCenter) * CFrame.Angles(0, angle, 0))
				if elapsed >= nextPulse then
					nextPulse += 0.55
					local ring = makeAnimePart("AdaptationRing", Vector3.new(0.4, 6, 6), CFrame.new(wheelCenter) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(245, 205, 75), 0.15, Enum.PartType.Cylinder, Color3.fromRGB(24, 18, 12))
					TweenService:Create(ring, TweenInfo.new(0.65, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(0.2, 44, 44), Transparency = 1 }):Play()
					spawnParticleBurst(wheelCenter, Color3.fromRGB(255, 220, 85), Color3.fromRGB(240, 244, 255), 20, NumberRange.new(14, 30), 1.8, 0.6)
					triggerCameraShake(1.6, 4.5)
					Debris:AddItem(ring, 0.7)
				end
				RunService.RenderStepped:Wait()
			end
			if wheel.Parent then fadeOutModel(wheel, 0.35) end
		end)
		Debris:AddItem(wheel, duration + 0.45)
	end
end

-- 7. Sanji: Ifrit Hell Memories
local function playCutsceneHellMemories(origin: Vector3, duration: number)
	tintLightingBriefly(Color3.fromRGB(75, 42, 24), 0.6, duration)
	for i = 1, 6 do
		local ring = makeAnimePart(
			"IfritFlamePillar_" .. tostring(i),
			Vector3.new(0.6, 8 + i * 3, 8 + i * 3),
			CFrame.new(origin.X, ARENA_ORIGIN.Y + i * 3.5, origin.Z - 4) * CFrame.Angles(0, 0, math.rad(90)),
			if i % 2 == 0 then Color3.fromRGB(60, 170, 255) else Color3.fromRGB(245, 110, 35),
			0.18,
			Enum.PartType.Cylinder,
			Color3.fromRGB(25, 16, 18)
		)
		TweenService:Create(ring, TweenInfo.new(duration * 0.75, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
			CFrame = CFrame.new(ARENA_ORIGIN.X, ARENA_ORIGIN.Y + 12 + i * 4, BOSS_Z + 8) * CFrame.Angles(0, 0, math.rad(90)),
			Size = Vector3.new(0.3, 28 + i * 4, 28 + i * 4),
			Transparency = 1,
		}):Play()
		Debris:AddItem(ring, duration * 0.8)
	end
	spawnParticleBurst(origin + Vector3.new(0, 4, -4), Color3.fromRGB(65, 175, 255), Color3.fromRGB(255, 120, 40), 46, NumberRange.new(18, 42), 2.5, 1.0)
	triggerCameraShake(2.2, 3.0)
end

-- 8. Ace: Dai Enkai Entei (Giant Blazing Sun Drop)
local function playCutsceneEnteiSun(duration: number)
	local skyPos = Vector3.new(ARENA_ORIGIN.X, ARENA_ORIGIN.Y + 38, -10)
	local impactPos = Vector3.new(ARENA_ORIGIN.X, ARENA_ORIGIN.Y + 6, -10)
	local sun = makeAnimePart("EnteiSunSphere", Vector3.new(6, 6, 6), CFrame.new(skyPos), Color3.fromRGB(255, 115, 30), 0, Enum.PartType.Ball, Color3.fromRGB(255, 215, 70))
	TweenService:Create(sun, TweenInfo.new(duration * 0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(28, 28, 28) }):Play()
	task.delay(duration * 0.55, function()
		if sun.Parent then
			TweenService:Create(sun, TweenInfo.new(duration * 0.25, Enum.EasingStyle.Exponential, Enum.EasingDirection.In), { CFrame = CFrame.new(impactPos) }):Play()
		end
	end)
	task.delay(duration * 0.8, function()
		if sun.Parent then
			TweenService:Create(sun, TweenInfo.new(0.45, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(44, 44, 44), Transparency = 1 }):Play()
		end
		spawnParticleBurst(impactPos, Color3.fromRGB(255, 125, 35), Color3.fromRGB(255, 220, 75), 50, NumberRange.new(22, 50), 3.2, 0.95)
		triggerCameraShake(3.0, 2.8)
	end)
	Debris:AddItem(sun, duration + 0.5)
end

-- 9. Naruto: Kurama Tailed Beast Bomb
local function playCutsceneTailedBeastBomb(origin: Vector3, duration: number)
	local chargePos = origin + Vector3.new(0, 5, -6)
	local bomb = makeAnimePart("TailedBeastBomb", Vector3.new(2, 2, 2), CFrame.new(chargePos), Color3.fromRGB(48, 20, 65), 0, Enum.PartType.Ball, Color3.fromRGB(255, 130, 35))
	TweenService:Create(bomb, TweenInfo.new(duration * 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(14, 14, 14) }):Play()
	spawnParticleBurst(chargePos, Color3.fromRGB(255, 145, 40), Color3.fromRGB(65, 25, 85), 32, NumberRange.new(10, 24), 2.0, 0.85)
	task.delay(duration * 0.6, function()
		if bomb.Parent then
			TweenService:Create(bomb, TweenInfo.new(duration * 0.28, Enum.EasingStyle.Cubic, Enum.EasingDirection.In), { CFrame = CFrame.new(BOSS_POS + Vector3.new(0, 6, 0)), Size = Vector3.new(18, 18, 18) }):Play()
		end
	end)
	task.delay(duration * 0.86, function()
		if bomb.Parent then
			TweenService:Create(bomb, TweenInfo.new(0.35, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(42, 42, 42), Transparency = 1 }):Play()
		end
		spawnParticleBurst(BOSS_POS + Vector3.new(0, 5, 0), Color3.fromRGB(255, 140, 35), Color3.fromRGB(95, 30, 120), 46, NumberRange.new(22, 48), 3.0, 0.9)
		triggerCameraShake(2.8, 2.8)
	end)
	Debris:AddItem(bomb, duration + 0.45)
end

-- 10. Sasuke: Susanoo Indra's Arrow
local function playCutsceneIndraArrow(origin: Vector3, duration: number)
	tintLightingBriefly(Color3.fromRGB(48, 28, 82), 0.55, duration)
	local startPos = origin + Vector3.new(0, 6, -4)
	for i = 1, 6 do
		task.delay(i * 0.16, function()
			spawnAnimeLightning(startPos, BOSS_POS + Vector3.new((math.random() * 2 - 1) * 10, 5, 0), if i % 2 == 0 then Color3.fromRGB(145, 95, 255) else Color3.fromRGB(95, 210, 255), 7, 0.35)
		end)
	end
	local arrow = makeAnimePart("IndraArrow", Vector3.new(2.2, 2.2, 22), CFrame.lookAt(startPos, BOSS_POS + Vector3.new(0, 5, 0)), Color3.fromRGB(130, 80, 255), 0, Enum.PartType.Block, Color3.fromRGB(220, 240, 255))
	task.delay(duration * 0.58, function()
		if arrow.Parent then
			TweenService:Create(arrow, TweenInfo.new(0.35, Enum.EasingStyle.Exponential, Enum.EasingDirection.In), { CFrame = CFrame.lookAt(BOSS_POS + Vector3.new(0, 5, 0), BOSS_POS + Vector3.new(0, 5, -10)) }):Play()
		end
		task.delay(0.32, function()
			spawnParticleBurst(BOSS_POS + Vector3.new(0, 5, 0), Color3.fromRGB(145, 90, 255), Color3.fromRGB(115, 225, 255), 44, NumberRange.new(20, 48), 2.8, 0.85)
			triggerCameraShake(2.7, 3.0)
		end)
	end)
	Debris:AddItem(arrow, duration + 0.25)
end

-- 11. Kakashi: Double MS Kamui Shuriken
local function playCutsceneKamuiShuriken(origin: Vector3, duration: number)
	for i = 1, 8 do
		task.delay(0.15 + i * 0.16, function()
			local sx = ARENA_ORIGIN.X + (math.random() * 2 - 1) * 20
			local sz = ARENA_ORIGIN.Z + (math.random() * 2 - 1) * 20
			local disc = makeAnimePart("KamuiShuriken_" .. tostring(i), Vector3.new(0.45, 9, 9), CFrame.new(origin + Vector3.new(0, 8, -4)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(45, 22, 55), 0.05, Enum.PartType.Cylinder, Color3.fromRGB(225, 45, 65))
			TweenService:Create(disc, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(sx, ARENA_ORIGIN.Y + 1.5, sz) * CFrame.Angles(0, 0, math.rad(90)) }):Play()
			task.delay(0.48, function()
				spawnParticleBurst(Vector3.new(sx, ARENA_ORIGIN.Y + 2, sz), Color3.fromRGB(185, 45, 85), Color3.fromRGB(30, 18, 42), 14, NumberRange.new(10, 22), 1.6, 0.5)
				triggerCameraShake(1.2, 6)
			end)
			Debris:AddItem(disc, 0.65)
		end)
	end
end

-- 12. Yuji: Soul Black Flash
local function playCutsceneSoulBlackFlash(origin: Vector3, duration: number)
	tintLightingBriefly(Color3.fromRGB(35, 14, 22), 0.45, duration)
	local center = origin + Vector3.new(0, 4, -8)
	for i = 1, 10 do
		task.delay(0.12 + i * 0.14, function()
			local ang = (i / 10) * math.pi * 2
			spawnAnimeLightning(center + Vector3.new(math.cos(ang) * 18, 6, math.sin(ang) * 18), center, if i % 2 == 0 then Color3.fromRGB(235, 35, 55) else Color3.fromRGB(18, 12, 22), 5, 0.35)
		end)
	end
	task.delay(duration * 0.68, function()
		local flash = makeAnimePart("BlackFlashBurst", Vector3.new(5, 5, 5), CFrame.new(center), Color3.fromRGB(20, 12, 22), 0.05, Enum.PartType.Ball, Color3.fromRGB(245, 40, 60))
		TweenService:Create(flash, TweenInfo.new(0.65, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(42, 42, 42), Transparency = 1 }):Play()
		spawnParticleBurst(center, Color3.fromRGB(240, 38, 58), Color3.fromRGB(15, 10, 18), 46, NumberRange.new(20, 46), 2.8, 0.85)
		triggerCameraShake(3.0, 2.8)
		Debris:AddItem(flash, 0.7)
	end)
end

-- 13. Deku: OFA 100% Detroit Smash
local function playCutsceneOfaFullSmash(origin: Vector3, duration: number)
	local center = origin + Vector3.new(0, 4, -4)
	for i = 1, 8 do
		task.delay(i * 0.14, function()
			local ang = (i / 8) * math.pi * 2
			spawnAnimeLightning(center + Vector3.new(math.cos(ang) * 12, 8, math.sin(ang) * 12), center, Color3.fromRGB(45, 225, 145), 5, 0.32)
		end)
	end
	task.delay(duration * 0.62, function()
		for i = 1, 4 do
			local ring = makeAnimePart("OfaWindRing_" .. tostring(i), Vector3.new(0.5, 8, 8), CFrame.new(center) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(60, 235, 165), 0.2, Enum.PartType.Cylinder, Color3.fromRGB(18, 42, 32))
			TweenService:Create(ring, TweenInfo.new(0.65, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
				CFrame = CFrame.new(BOSS_POS + Vector3.new(0, 4, 0)) * CFrame.Angles(0, math.rad(90), 0),
				Size = Vector3.new(0.3, 30 + i * 6, 30 + i * 6),
				Transparency = 1,
			}):Play()
			Debris:AddItem(ring, 0.7)
		end
		spawnParticleBurst(BOSS_POS + Vector3.new(0, 4, 0), Color3.fromRGB(48, 225, 150), Color3.fromRGB(220, 255, 240), 44, NumberRange.new(20, 46), 2.6, 0.85)
		triggerCameraShake(2.8, 2.8)
	end)
end

-- 15. Bakugo: Howitzer Impact
local function playCutsceneHowitzerImpact(duration: number)
	local impactPos = Vector3.new(ARENA_ORIGIN.X, ARENA_ORIGIN.Y + 2, -10)
	for i = 1, 7 do
		local ring = makeAnimePart("HowitzerRing_" .. tostring(i), Vector3.new(0.55, 8 + i * 3, 8 + i * 3), CFrame.new(impactPos + Vector3.new(0, 32 - i * 3.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), if i % 2 == 0 then Color3.fromRGB(255, 125, 35) else Color3.fromRGB(255, 210, 55), 0.18, Enum.PartType.Cylinder, Color3.fromRGB(28, 16, 12))
		TweenService:Create(ring, TweenInfo.new(duration * 0.68, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			CFrame = CFrame.new(impactPos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Size = Vector3.new(0.3, 4, 4),
		}):Play()
		Debris:AddItem(ring, duration * 0.72)
	end
	task.delay(duration * 0.72, function()
		local blast = makeAnimePart("HowitzerDetonation", Vector3.new(6, 6, 6), CFrame.new(impactPos + Vector3.new(0, 4, 0)), Color3.fromRGB(255, 110, 30), 0.08, Enum.PartType.Ball, Color3.fromRGB(255, 225, 70))
		TweenService:Create(blast, TweenInfo.new(0.7, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(48, 48, 48), Transparency = 1 }):Play()
		spawnParticleBurst(impactPos + Vector3.new(0, 4, 0), Color3.fromRGB(255, 125, 35), Color3.fromRGB(45, 38, 36), 52, NumberRange.new(24, 52), 3.2, 0.95)
		triggerCameraShake(3.1, 2.8)
		Debris:AddItem(blast, 0.75)
	end)
end

-- 16. Todoroki: Phosphor Glacial Aegir
local function playCutscenePhosphorNova(origin: Vector3, duration: number)
	local center = Vector3.new(ARENA_ORIGIN.X, ARENA_ORIGIN.Y + 2, -6)
	for i = 1, 8 do
		local ang = (i / 8) * math.pi * 2
		local spike = makeAnimePart(
			"PhosphorIceSpike_" .. tostring(i),
			Vector3.new(3.2, 2.0, 3.2),
			CFrame.new(center + Vector3.new(math.cos(ang) * 16, 0, math.sin(ang) * 16)) * CFrame.Angles(math.rad(15), ang, 0),
			if i % 2 == 0 then Color3.fromRGB(115, 225, 255) else Color3.fromRGB(55, 145, 255),
			0.1,
			Enum.PartType.Block,
			Color3.fromRGB(230, 250, 255)
		)
		TweenService:Create(spike, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = Vector3.new(3.6, 20, 3.6),
			CFrame = CFrame.new(center + Vector3.new(math.cos(ang) * 16, 9, math.sin(ang) * 16)) * CFrame.Angles(math.rad(15), ang, 0),
		}):Play()
		Debris:AddItem(spike, duration + 0.15)
	end
	task.delay(duration * 0.65, function()
		local nova = makeAnimePart("PhosphorNovaRing", Vector3.new(0.7, 8, 8), CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(95, 210, 255), 0.15, Enum.PartType.Cylinder, Color3.fromRGB(245, 95, 50))
		TweenService:Create(nova, TweenInfo.new(0.75, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(0.25, 54, 54), Transparency = 1 }):Play()
		spawnParticleBurst(center + Vector3.new(0, 4, 0), Color3.fromRGB(100, 220, 255), Color3.fromRGB(255, 95, 45), 48, NumberRange.new(20, 48), 2.8, 0.9)
		triggerCameraShake(2.6, 2.8)
		Debris:AddItem(nova, 0.8)
	end)
end

CutsceneEvent.OnClientEvent:Connect(function(data: any)
	if type(data) ~= "table" then
		return
	end
	local behavior = tostring(data.Behavior or data.SkillId or "HollowPurple")
	local duration = if type(data.Duration) == "number" then data.Duration else 2.5
	local origin = if typeof(data.HeroPosition) == "Vector3"
		then data.HeroPosition
		elseif typeof(data.Origin) == "Vector3" then data.Origin
		elseif typeof(data.BallPosition) == "Vector3" then data.BallPosition
		else Vector3.new(ARENA_ORIGIN.X, ARENA_ORIGIN.Y + 3, PADDLE_Z)

	if behavior == "HollowPurple" then
		playCutsceneHollowPurple(origin, duration)
	elseif behavior == "AsuraBlades" then
		playCutsceneAsuraBlades(origin, duration)
	elseif behavior == "BajrangGun" then
		playCutsceneGiantFistSlam(duration, false)
	elseif behavior == "UnitedStatesSmash" then
		playCutsceneGiantFistSlam(duration, true)
	elseif behavior == "MalevolentShrine" then
		playCutsceneMalevolentShrine(duration)
	elseif behavior == "TengaiShinsei" then
		playCutsceneTengaiShinsei(duration)
	elseif behavior == "MahoragaWheel" then
		playCutsceneMahoragaWheel(origin, duration)
	elseif behavior == "HellMemories" then
		playCutsceneHellMemories(origin, duration)
	elseif behavior == "EnteiSun" then
		playCutsceneEnteiSun(duration)
	elseif behavior == "TailedBeastBomb" then
		playCutsceneTailedBeastBomb(origin, duration)
	elseif behavior == "IndraArrow" then
		playCutsceneIndraArrow(origin, duration)
	elseif behavior == "KamuiShuriken" then
		playCutsceneKamuiShuriken(origin, duration)
	elseif behavior == "SoulBlackFlash" then
		playCutsceneSoulBlackFlash(origin, duration)
	elseif behavior == "OfaFullSmash" then
		playCutsceneOfaFullSmash(origin, duration)
	elseif behavior == "HowitzerImpact" then
		playCutsceneHowitzerImpact(duration)
	elseif behavior == "PhosphorNova" then
		playCutscenePhosphorNova(origin, duration)
	else
		-- Fallback cel-shaded shockwave
		spawnParticleBurst(origin + Vector3.new(0, 4, -6), if typeof(data.Color) == "Color3" then data.Color else Color3.fromRGB(255, 210, 65), Color3.fromRGB(245, 245, 255), 40, NumberRange.new(18, 42), 2.5, 0.9)
		triggerCameraShake(2.4, 3.0)
	end
end)

--------------------------------------------------------------------------------
-- CEL-SHADED Q/E BEHAVIOR VFX (All 16 Heroes, Zero Neon!)
--------------------------------------------------------------------------------
local function playBehaviorVFX(behavior: string, pos: Vector3, color: Color3, kanji: string?)
	if kanji and kanji ~= "" then
		spawnFloatingText(pos + Vector3.new(0, 6, -3), kanji, color, 30, 1.1)
	end

	local lowerB = string.lower(behavior)

	if behavior == "GravityPull" or string.find(lowerB, "pull") or string.find(lowerB, "kamui") or string.find(lowerB, "whip") then
		-- Imploding gravitational / Blackwhip / Kamui vortex rings
		for i = 1, 3 do
			task.delay((i - 1) * 0.1, function()
				local ring = makeAnimePart("PullVortexRing", Vector3.new(0.35, 28, 28), CFrame.new(pos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, 0.5, Enum.PartType.Cylinder, Color3.fromRGB(18, 16, 28))
				TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(0.2, 3, 3), Transparency = 0.1 }):Play()
				Debris:AddItem(ring, 0.6)
			end)
		end
		spawnParticleBurst(pos, color, Color3.fromRGB(20, 20, 35), 20, NumberRange.new(8, 18), 1.4, 0.55)
		triggerCameraZoom(0.38, 2.5)
		triggerCameraShake(0.9, 6)
	elseif string.find(lowerB, "chidori") or string.find(lowerB, "lightning") or string.find(lowerB, "blackflash") or string.find(lowerB, "nue") or string.find(lowerB, "raikiri") then
		-- Jagged anime lightning chain arcs
		for i = 1, 4 do
			local ang = (i / 4) * math.pi * 2
			spawnAnimeLightning(pos + Vector3.new(0, 3, 0), pos + Vector3.new(math.cos(ang) * 14, 2, math.sin(ang) * 14), color, 5, 0.32)
		end
		spawnParticleBurst(pos + Vector3.new(0, 2, 0), color, Color3.fromRGB(245, 248, 255), 22, NumberRange.new(14, 30), 1.4, 0.5)
		triggerCameraZoom(0.4, 2.6)
		triggerCameraShake(1.2, 5.5)
	elseif string.find(lowerB, "ice") or string.find(lowerB, "freeze") then
		-- Rising cel-shaded ice crystal spikes
		for i = 1, 5 do
			local ang = (i / 5) * math.pi * 2
			local spike = makeAnimePart("IceSpikeVFX", Vector3.new(2.2, 1.5, 2.2), CFrame.new(pos + Vector3.new(math.cos(ang) * 7, 0.5, math.sin(ang) * 7)) * CFrame.Angles(math.rad(14), ang, 0), Color3.fromRGB(115, 225, 255), 0.1, Enum.PartType.Block, Color3.fromRGB(230, 250, 255))
			TweenService:Create(spike, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(2.4, 11, 2.4), CFrame = CFrame.new(pos + Vector3.new(math.cos(ang) * 7, 5, math.sin(ang) * 7)) * CFrame.Angles(math.rad(14), ang, 0) }):Play()
			task.delay(0.65, function()
				if spike.Parent then TweenService:Create(spike, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play() end
			end)
			Debris:AddItem(spike, 1.0)
		end
		spawnParticleBurst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(120, 230, 255), Color3.fromRGB(240, 250, 255), 24, NumberRange.new(12, 26), 1.5, 0.55)
		triggerCameraShake(1.1, 6)
	elseif string.find(lowerB, "slash") or string.find(lowerB, "dismantle") or string.find(lowerB, "cross") then
		-- Giant cel-shaded X-Slash
		for _, angle in ipairs({ 42, -42 }) do
			local slash = makeAnimePart("AnimeXSlash", Vector3.new(22, 0.55, 1.6), CFrame.new(pos + Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, math.rad(angle), 0), color, 0.1, Enum.PartType.Block, Color3.fromRGB(18, 16, 26))
			TweenService:Create(slash, TweenInfo.new(0.45, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(28, 0.15, 0.2), Transparency = 1 }):Play()
			Debris:AddItem(slash, 0.5)
		end
		spawnParticleBurst(pos + Vector3.new(0, 2, 0), color, Color3.fromRGB(245, 248, 255), 20, NumberRange.new(14, 28), 1.3, 0.5)
		triggerCameraZoom(0.38, 2.6)
		triggerCameraShake(1.1, 6)
	elseif string.find(lowerB, "tornado") or string.find(lowerB, "rasen") or string.find(lowerB, "dragon") then
		-- Spinning vortex rings
		for i = 1, 4 do
			local ring = makeAnimePart("VortexRing", Vector3.new(0.35, 6 + i * 2.4, 6 + i * 2.4), CFrame.new(pos + Vector3.new(0, i * 2.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, 0.28, Enum.PartType.Cylinder, Color3.fromRGB(18, 22, 28))
			TweenService:Create(ring, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = CFrame.new(pos + Vector3.new(0, 7 + i * 3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				Size = Vector3.new(0.18, 16 + i * 2.5, 16 + i * 2.5),
				Transparency = 1,
			}):Play()
			Debris:AddItem(ring, 0.8)
		end
		spawnParticleBurst(pos + Vector3.new(0, 3, 0), color, Color3.fromRGB(245, 250, 248), 24, NumberRange.new(10, 24), 1.5, 0.7)
		triggerCameraZoom(0.45, 2.2)
		triggerCameraShake(1.2, 5)
	else
		-- Crisp expanding shockwave ring + colored particle burst (RepulsionBlast, Fire, Balloon, Grenade, etc.)
		local ring = makeAnimePart("SkillShockRing", Vector3.new(0.45, 4, 4), CFrame.new(pos + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, 0.18, Enum.PartType.Cylinder, Color3.fromRGB(22, 16, 26))
		TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(0.2, 34, 34), Transparency = 1 }):Play()
		spawnParticleBurst(pos + Vector3.new(0, 2, 0), color, Color3.fromRGB(250, 244, 230), 26, NumberRange.new(14, 34), 1.8, 0.6)
		Debris:AddItem(ring, 0.6)
		triggerCameraZoom(0.4, 2.5)
		triggerCameraShake(1.3, 5)
	end
end

local function playBlockBreak(pos: Vector3, color: Color3, damage: number?)
	spawnParticleBurst(pos, color, Color3.fromRGB(245, 240, 232), 12, NumberRange.new(10, 22), 1.15, 0.45)
	if damage and damage > 0 then
		spawnFloatingText(pos + Vector3.new(0, 1.5, 0), string.format("-%d", math.floor(damage + 0.5)), color, 24, 0.75)
	end
end

local function playAlleyOop(pos: Vector3)
	local ring = makeAnimePart("AlleyOopRing", Vector3.new(0.3, 2.5, 2.5), CFrame.new(pos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(245, 200, 60), 0.15, Enum.PartType.Cylinder, Color3.fromRGB(40, 28, 12))
	TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(0.18, 16, 16), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.6)
	spawnFloatingText(pos + Vector3.new(0, 3, 0), "ALLEY-OOP!", Color3.fromRGB(255, 220, 75), 30, 1.0)
	triggerCameraShake(0.6, 8)
end

local function playPerfectDodge(pos: Vector3)
	local ring = makeAnimePart("PerfectDodgeRing", Vector3.new(0.35, 3, 3), CFrame.new(pos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(245, 205, 65), 0.1, Enum.PartType.Cylinder, Color3.fromRGB(35, 24, 10))
	TweenService:Create(ring, TweenInfo.new(0.5, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(0.18, 20, 20), Transparency = 1 }):Play()
	spawnParticleBurst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 220, 80), Color3.fromRGB(255, 250, 235), 18, NumberRange.new(12, 24), 1.3, 0.5)
	Debris:AddItem(ring, 0.55)
	spawnFloatingText(pos + Vector3.new(0, 4.5, 0), "PERFECT DODGE! +25 EN", Color3.fromRGB(255, 225, 75), 28, 1.1)
	triggerCameraShake(0.8, 7)
end

local function playPlayerStunned(pos: Vector3)
	local ring = makeAnimePart("StunnedRing", Vector3.new(0.35, 3, 3), CFrame.new(pos + Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(215, 42, 65), 0.15, Enum.PartType.Cylinder, Color3.fromRGB(25, 10, 16))
	TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.18, 15, 15), Transparency = 1 }):Play()
	spawnParticleBurst(pos + Vector3.new(0, 2.5, 0), Color3.fromRGB(220, 45, 65), Color3.fromRGB(35, 20, 30), 16, NumberRange.new(8, 18), 1.2, 0.55)
	Debris:AddItem(ring, 0.6)
	spawnFloatingText(pos + Vector3.new(0, 4.5, 0), "STUNNED!", Color3.fromRGB(255, 75, 85), 30, 1.1)
	triggerCameraShake(1.2, 6)
end

local function playTeamSync(targetPos: Vector3?)
	local pos = targetPos or BOSS_POS
	local beamHeight = 90
	local beamCF = CFrame.new(pos + Vector3.new(0, beamHeight * 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local goldBeam = makeAnimePart("TeamSyncGoldBeam", Vector3.new(beamHeight, 2, 2), beamCF, Color3.fromRGB(245, 200, 65), 0.25, Enum.PartType.Cylinder, Color3.fromRGB(45, 30, 12))
	local shockRing = makeAnimePart("TeamSyncShockRing", Vector3.new(0.5, 6, 6), CFrame.new(Vector3.new(pos.X, ARENA_ORIGIN.Y + 0.6, pos.Z)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(250, 225, 110), 0.15, Enum.PartType.Cylinder, Color3.fromRGB(30, 22, 12))

	TweenService:Create(goldBeam, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(beamHeight, 14, 14) }):Play()
	TweenService:Create(shockRing, TweenInfo.new(0.85, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(0.25, 42, 42), Transparency = 1 }):Play()
	spawnParticleBurst(pos + Vector3.new(0, 4, 0), Color3.fromRGB(250, 210, 70), Color3.fromRGB(255, 250, 235), 40, NumberRange.new(18, 42), 2.5, 0.9)

	spawnFloatingText(pos + Vector3.new(0, 12, 0), "TEAM SYNC STRIKE!", Color3.fromRGB(255, 225, 80), 38, 1.4)
	triggerCameraShake(2.2, 3.0)
	triggerCameraZoom(0.6, 1.8)

	task.delay(0.85, function()
		if goldBeam.Parent then
			TweenService:Create(goldBeam, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = Vector3.new(beamHeight, 0.2, 0.2), Transparency = 1 }):Play()
		end
	end)
	Debris:AddItem(goldBeam, 1.35)
	Debris:AddItem(shockRing, 0.9)
end

local function playExplosion(pos: Vector3, radius: number?)
	local r = (radius or 10) * 1.25
	local sphere = makeAnimePart("BombExplosion", Vector3.new(2, 2, 2), CFrame.new(pos + Vector3.new(0, 1, 0)), Color3.fromRGB(235, 105, 42), 0.2, Enum.PartType.Ball, Color3.fromRGB(30, 14, 10))
	TweenService:Create(sphere, TweenInfo.new(0.45, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(r, r, r), Transparency = 1 }):Play()
	spawnParticleBurst(pos + Vector3.new(0, 1, 0), Color3.fromRGB(245, 125, 45), Color3.fromRGB(60, 50, 48), 20, NumberRange.new(12, 26), 1.8, 0.55)
	Debris:AddItem(sphere, 0.5)
	triggerCameraShake(0.9, 7)
end

local function playCircleTelegraph(centerPos: Vector3, radius: number, duration: number)
	local floorY = ARENA_ORIGIN.Y + 0.2
	local diameter = radius * 2
	local cf = CFrame.new(centerPos.X, floorY, centerPos.Z) * CFrame.Angles(0, 0, math.rad(90))
	local outerDisc = makeAnimePart("MeteorTelegraphOuter", Vector3.new(0.16, diameter, diameter), cf, Color3.fromRGB(195, 38, 48), 0.55, Enum.PartType.Cylinder, Color3.fromRGB(35, 10, 14))
	local fillDisc = makeAnimePart("MeteorTelegraphFill", Vector3.new(0.2, 0.5, 0.5), cf, Color3.fromRGB(225, 65, 65), 0.4, Enum.PartType.Cylinder)

	TweenService:Create(fillDisc, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = Vector3.new(0.2, diameter, diameter), Transparency = 0.25 }):Play()
	Debris:AddItem(outerDisc, duration + 0.05)
	Debris:AddItem(fillDisc, duration + 0.05)

	task.delay(duration, function()
		spawnParticleBurst(Vector3.new(centerPos.X, floorY + 2, centerPos.Z), Color3.fromRGB(215, 42, 55), Color3.fromRGB(45, 32, 42), 22, NumberRange.new(12, 26), 2.0, 0.6)
		triggerCameraShake(1.0, 7)
	end)
end

local function playLaneTelegraph(laneX: number, width: number, duration: number)
	local floorY = ARENA_ORIGIN.Y + 0.22
	local length = math.abs(LOSE_Z - BOSS_Z) + 4
	local midZ = (BOSS_Z + LOSE_Z) * 0.5
	local cf = CFrame.new(laneX, floorY, midZ)

	local warningLane = makeAnimePart("LaserTelegraphLane", Vector3.new(width, 0.16, length), cf, Color3.fromRGB(195, 35, 52), 0.6, Enum.PartType.Block)
	local fillLane = makeAnimePart("LaserTelegraphFill", Vector3.new(0.5, 0.2, length), cf, Color3.fromRGB(225, 62, 72), 0.35, Enum.PartType.Block)
	TweenService:Create(fillLane, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Size = Vector3.new(width, 0.2, length), Transparency = 0.2 }):Play()
	Debris:AddItem(warningLane, duration + 0.05)
	Debris:AddItem(fillLane, duration + 0.05)

	task.delay(duration, function()
		local slashBeam = makeAnimePart("ShadowSlashImpact", Vector3.new(width * 1.05, 3.6, length), CFrame.new(laneX, floorY + 1.8, midZ), Color3.fromRGB(145, 22, 45), 0.1, Enum.PartType.Block, Color3.fromRGB(20, 10, 18))
		TweenService:Create(slashBeam, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(width * 1.3, 0.2, length), Transparency = 1 }):Play()
		Debris:AddItem(slashBeam, 0.5)
		triggerCameraShake(1.3, 6)
	end)
end

VFXEvent.OnClientEvent:Connect(function(effectType: any, arg1: any, arg2: any, arg3: any)
	if type(effectType) ~= "string" then
		return
	end

	local data: { [string]: any }? = if type(arg1) == "table" then arg1 else nil
	local pos: Vector3 = if typeof(arg1) == "Vector3"
		then arg1
		elseif data and typeof(data.Position) == "Vector3" then data.Position
		elseif data and typeof(data.position) == "Vector3" then data.position
		elseif data and typeof(data.Origin) == "Vector3" then data.Origin
		elseif data and typeof(data.origin) == "Vector3" then data.origin
		elseif data and typeof(data.pos) == "Vector3" then data.pos
		else ARENA_ORIGIN

	local color: Color3 = if data and typeof(data.Color) == "Color3"
		then data.Color
		elseif typeof(arg2) == "Color3" then arg2
		else Color3.fromRGB(85, 195, 235)

	if effectType == "HeroUltimate" and data then
		local behavior = tostring(data.Behavior or data.SkillType or "")
		playBehaviorVFX(behavior, pos, color, data.Kanji)
	elseif effectType == "PerfectDodge" then
		playPerfectDodge(pos)
	elseif effectType == "PlayerStunned" then
		playPlayerStunned(pos)
	elseif effectType == "PaddleBounce" then
		local ring = makeAnimePart("BounceRing", Vector3.new(0.25, 3.0, 3.0), CFrame.new(pos + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, 0.25, Enum.PartType.Cylinder)
		TweenService:Create(ring, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.12, 8.5, 8.5), Transparency = 1 }):Play()
		spawnParticleBurst(pos, color, Color3.fromRGB(245, 245, 250), 8, NumberRange.new(8, 16), 0.9, 0.35)
		Debris:AddItem(ring, 0.3)
		triggerCameraShake(0.3, 10)
	elseif effectType == "BlockBreak" then
		local dmg = if type(arg3) == "number"
			then arg3
			elseif type(arg2) == "number" then arg2
			elseif data and type(data.Damage) == "number" then data.Damage
			elseif data and type(data.damage) == "number" then data.damage
			else nil
		playBlockBreak(pos, color, dmg)
		if data and (data.IsBomb == true or data.isBomb == true) then
			playExplosion(pos, GameConfig.BlockTypes.Bomb.BlastRadius or 10)
		end
	elseif effectType == "AlleyOop" then
		playAlleyOop(pos)
	elseif effectType == "TeamSync" then
		playTeamSync(if pos ~= ARENA_ORIGIN then pos else BOSS_POS)
	elseif effectType == "Explosion" or effectType == "BombExplosion" then
		local rad = if type(arg2) == "number" then arg2 elseif data and type(data.Radius) == "number" then data.Radius else 10
		playExplosion(pos, rad)
	elseif effectType == "BossHit" then
		local dmg = if type(arg2) == "number" then arg2 elseif data and type(data.Damage) == "number" then data.Damage else nil
		playBlockBreak(pos, Color3.fromRGB(225, 55, 72), dmg)
	elseif effectType == "GiantBalloon" or effectType == "DoubleImpact" or effectType == "BajrangImpact" or effectType == "CutsceneImpact" then
		playBehaviorVFX(effectType, pos, color, if data then data.Kanji else nil)
	elseif effectType == "BlockHit" then
		spawnParticleBurst(pos, color, Color3.fromRGB(235, 235, 240), 6, NumberRange.new(6, 14), 0.75, 0.3)
	elseif effectType == "Dash" then
		spawnParticleBurst(pos, color, Color3.fromRGB(240, 245, 255), 8, NumberRange.new(8, 16), 0.9, 0.3)
	elseif effectType == "HeartLost" then
		triggerCameraShake(1.4, 5)
	elseif effectType == "BossPhase2" then
		spawnFloatingText(BOSS_POS + Vector3.new(0, 12, 0), "PHASE 2 ENRAGE!", Color3.fromRGB(235, 50, 70), 34, 1.3)
		triggerCameraShake(1.8, 4)
	elseif effectType == "BossDefeated" then
		spawnParticleBurst(BOSS_POS + Vector3.new(0, 8, 0), Color3.fromRGB(255, 215, 70), Color3.fromRGB(245, 245, 255), 48, NumberRange.new(18, 44), 2.8, 1.0)
		triggerCameraShake(2.4, 3)
	end
end)

BossAttackWarning.OnClientEvent:Connect(function(attackType: any, arg1: any, arg2: any, arg3: any)
	local kind: string = if type(attackType) == "string" then attackType else "DarkMeteor"
	local data: { [string]: any }? = if type(arg1) == "table" then arg1 elseif type(attackType) == "table" then attackType else nil
	if data then
		local dType = data.Type or data.type or data.AttackType or data.attackType
		if type(dType) == "string" then
			kind = dType
		end
	end

	local lowerKind = string.lower(kind)
	if string.find(lowerKind, "laser") or string.find(lowerKind, "lane") or string.find(lowerKind, "slash") then
		local laneX = if type(arg1) == "number"
			then arg1
			elseif typeof(arg1) == "Vector3" then arg1.X
			elseif data and type(data.CenterX) == "number" then data.CenterX
			elseif data and type(data.X) == "number" then data.X
			elseif data and typeof(data.Position) == "Vector3" then data.Position.X
			else ARENA_ORIGIN.X
		local width = if type(arg2) == "number" then arg2 elseif data and type(data.Width) == "number" then data.Width else (GameConfig.Boss.ShadowShogun.LaserWidth or 10)
		local duration = if type(arg3) == "number" then arg3 elseif data and type(data.Duration) == "number" then data.Duration else (GameConfig.Boss.ShadowShogun.LaserWarningTime or 1.6)
		playLaneTelegraph(laneX, width, duration)
	else
		local radius = if type(arg2) == "number" then arg2 elseif data and type(data.Radius) == "number" then data.Radius else (GameConfig.Boss.ShadowShogun.MeteorRadius or 6.5)
		local duration = if type(arg3) == "number" then arg3 elseif data and type(data.Duration) == "number" then data.Duration else (GameConfig.Boss.ShadowShogun.MeteorWarningTime or 1.8)
		local positions = if data then (data.Positions or data.positions) else nil
		if type(positions) == "table" then
			for _, p in ipairs(positions) do
				if typeof(p) == "Vector3" then
					playCircleTelegraph(p, radius, duration)
				end
			end
		elseif typeof(arg1) == "Vector3" then
			playCircleTelegraph(arg1, radius, duration)
		elseif data and typeof(data.Position) == "Vector3" then
			playCircleTelegraph(data.Position, radius, duration)
		elseif type(arg1) == "number" then
			playCircleTelegraph(Vector3.new(arg1, ARENA_ORIGIN.Y, PADDLE_Z), radius, duration)
		end
	end
end)
