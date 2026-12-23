--!strict
-- VFXController.client.luau (Zero-Neon Anime Cel-Shaded Edition)
-- Renders rich 2.5s 3D Cutscene Sequences using REAL Blender 3D meshes
-- (BajrangFist, 9x SantoryuKatana, HollowPurple), ParticleEmitters, and Highlight ink outlines.
-- Zero harsh Neon materials anywhere!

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
local BlenderWeapons = ReplicatedStorage:FindFirstChild("BlenderWeapons")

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

-- Zero-Neon Anime Cel-Shaded Part helper (SmoothPlastic + optional ink Highlight outline)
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

-- Anime ParticleEmitter burst (clean cel-shaded sparks / smoke / wind puffs, zero harsh bloom)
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

-- Jagged multi-segment Anime Lightning Bolt (no giant neon cylinder!)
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

--------------------------------------------------------------------------------
-- 2.5s 3D ANIME CUTSCENES (Real Blender Meshes + Cel-Shaded Outlines + Particles)
--------------------------------------------------------------------------------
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

		-- Clean Anime Cel-Shaded Hollow Purple Collapse + Ink Shockwave!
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

local function playCutsceneAsuraBlades(origin: Vector3, duration: number)
	local origAmbient = Lighting.Ambient
	local origBrightness = Lighting.Brightness
	TweenService:Create(Lighting, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Ambient = Color3.fromRGB(65, 38, 78),
		Brightness = math.max(0.9, origBrightness * 0.55),
	}):Play()
	task.delay(duration, function()
		TweenService:Create(Lighting, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Ambient = origAmbient,
			Brightness = origBrightness,
		}):Play()
	end)

	-- 9 REAL Sculpted Blender Santoryu Katanas fanning out in a demonic anime halo!
	local katanaTpl = BlenderWeapons and BlenderWeapons:FindFirstChild("SantoryuKatana")
	local haloCenter = origin + Vector3.new(0, 5.5, 2)

	for i = 1, 9 do
		local frac = (i - 5) / 4
		local angleZ = math.rad(frac * 76)
		local targetCF = CFrame.new(haloCenter) * CFrame.Angles(0, 0, angleZ) * CFrame.new(0, 8.5, 0)

		if katanaTpl and katanaTpl:IsA("Model") then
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

local function playCutsceneBajrangGun(_origin: Vector3, duration: number)
	local impactPos = Vector3.new(ARENA_ORIGIN.X, ARENA_ORIGIN.Y + 1, -12)
	local skyPos = Vector3.new(ARENA_ORIGIN.X, ARENA_ORIGIN.Y + 42, -12)

	-- 1. Puffy cel-shaded white/cream anime storm clouds (SmoothPlastic + soft outline, NO neon!)
	for i = 1, 9 do
		local ang = (i / 9) * math.pi * 2
		local rad = if i == 1 then 0 else (11 + (i % 2) * 5)
		local cloudPos = skyPos + Vector3.new(math.cos(ang) * rad, math.random(-2, 3), math.sin(ang) * rad)
		local cloud = makeAnimePart(
			"Gear5StormCloud",
			Vector3.new(4, 3, 4),
			CFrame.new(cloudPos),
			if i % 2 == 0 then Color3.fromRGB(246, 244, 240) else Color3.fromRGB(224, 222, 230),
			0,
			Enum.PartType.Ball,
			Color3.fromRGB(65, 62, 78)
		)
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

	-- 2. Jagged Anime Haki Red-Black Lightning Arcs from storm clouds
	for i = 1, 6 do
		task.delay(0.18 + i * 0.18, function()
			local lx = impactPos.X + (math.random() * 2 - 1) * 16
			local lz = impactPos.Z + (math.random() * 2 - 1) * 12
			spawnAnimeLightning(
				Vector3.new(lx, skyPos.Y, lz),
				Vector3.new(lx + (math.random() * 2 - 1) * 4, impactPos.Y + 1, lz + (math.random() * 2 - 1) * 4),
				if i % 2 == 0 then Color3.fromRGB(215, 38, 48) else Color3.fromRGB(250, 245, 230),
				6,
				0.28
			)
		end)
	end

	-- 3. REAL Sculpted 3D Blender Bajrang Fist descending & slamming the arena!
	local fistTpl = BlenderWeapons and BlenderWeapons:FindFirstChild("BajrangFist")
	if fistTpl and fistTpl:IsA("Model") then
		local fistModel = fistTpl:Clone()
		fistModel.Name = "CutsceneBajrangFist"
		local startCF = CFrame.new(skyPos + Vector3.new(0, 14, 0))
		local hoverCF = CFrame.new(skyPos + Vector3.new(0, -4, 0))
		local slamCF = CFrame.new(impactPos + Vector3.new(0, 10, 0))
		fistModel:PivotTo(startCF)
		fistModel.Parent = vfxFolder

		task.spawn(function()
			-- Charge / hover descent out of the storm clouds
			local t0 = os.clock()
			local hoverDur = duration * 0.48
			while os.clock() - t0 < hoverDur and fistModel.Parent do
				local p = math.clamp((os.clock() - t0) / hoverDur, 0, 1)
				fistModel:PivotTo(startCF:Lerp(hoverCF, 1 - (1 - p) ^ 2))
				RunService.RenderStepped:Wait()
			end
			-- Brief dramatic pause before slam
			task.wait(duration * 0.08)
			-- High-speed meteoric SLAM down!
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
				for _, d in ipairs(fistModel:GetDescendants()) do
					if d:IsA("BasePart") then
						TweenService:Create(d, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
					end
				end
			end
		end)
		Debris:AddItem(fistModel, duration + 0.5)
	end

	-- 4. Massive Anime Impact Dust Clouds + Ink Shockwave Ring!
	task.delay(duration * 0.77, function()
		local slamRing = makeAnimePart(
			"BajrangSlamRing",
			Vector3.new(0.8, 10, 10),
			CFrame.new(impactPos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(245, 238, 225),
			0.15,
			Enum.PartType.Cylinder,
			Color3.fromRGB(22, 16, 26)
		)
		TweenService:Create(slamRing, TweenInfo.new(0.75, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.3, 56, 56),
			Transparency = 1,
		}):Play()
		spawnParticleBurst(impactPos + Vector3.new(0, 3, 0), Color3.fromRGB(245, 242, 238), Color3.fromRGB(215, 42, 52), 48, NumberRange.new(22, 50), 3.4, 0.95)
		triggerCameraShake(3.0, 2.8)
		Debris:AddItem(slamRing, 0.8)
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
		playCutsceneBajrangGun(origin, duration)
	end
end)

--------------------------------------------------------------------------------
-- 9 UNIQUE BALL-TRANSFORM ANIME SKILL VFX (Zero Neon!)
--------------------------------------------------------------------------------
local function playBehaviorVFX(behavior: string, pos: Vector3, color: Color3, kanji: string?)
	if kanji and kanji ~= "" then
		spawnFloatingText(pos + Vector3.new(0, 6, -3), kanji, color, 30, 1.1)
	end

	if behavior == "GravityPull" then
		for i = 1, 3 do
			task.delay((i - 1) * 0.1, function()
				local ring = makeAnimePart(
					"GravityPullRing",
					Vector3.new(0.35, 28, 28),
					CFrame.new(pos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
					Color3.fromRGB(48, 145, 240),
					0.55,
					Enum.PartType.Cylinder,
					Color3.fromRGB(16, 38, 82)
				)
				TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Size = Vector3.new(0.2, 3, 3),
					Transparency = 0.1,
				}):Play()
				Debris:AddItem(ring, 0.6)
			end)
		end
		spawnParticleBurst(pos, Color3.fromRGB(55, 155, 245), Color3.fromRGB(20, 35, 75), 18, NumberRange.new(8, 18), 1.4, 0.55)
		triggerCameraZoom(0.38, 2.5)
		triggerCameraShake(0.85, 6)
	elseif behavior == "RepulsionBlast" then
		local ring = makeAnimePart("RepulsionBlastRing", Vector3.new(0.45, 4, 4), CFrame.new(pos + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(225, 48, 62), 0.2, Enum.PartType.Cylinder, Color3.fromRGB(25, 10, 16))
		TweenService:Create(ring, TweenInfo.new(0.55, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(0.2, 38, 38), Transparency = 1 }):Play()
		spawnParticleBurst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(230, 50, 65), Color3.fromRGB(250, 225, 220), 28, NumberRange.new(18, 38), 2.0, 0.65)
		Debris:AddItem(ring, 0.6)
		triggerCameraZoom(0.5, 2.4)
		triggerCameraShake(1.6, 4.5)
	elseif behavior == "BandanaDashSlash" then
		for _, angle in ipairs({ 42, -42 }) do
			local slash = makeAnimePart(
				"BandanaXSlash",
				Vector3.new(22, 0.55, 1.6),
				CFrame.new(pos + Vector3.new(0, 2.5, 0)) * CFrame.Angles(0, math.rad(angle), 0),
				Color3.fromRGB(42, 205, 118),
				0.1,
				Enum.PartType.Block,
				Color3.fromRGB(14, 38, 22)
			)
			TweenService:Create(slash, TweenInfo.new(0.45, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), {
				Size = Vector3.new(28, 0.15, 0.2),
				Transparency = 1,
			}):Play()
			Debris:AddItem(slash, 0.5)
		end
		spawnParticleBurst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(48, 215, 125), Color3.fromRGB(235, 250, 240), 20, NumberRange.new(14, 28), 1.3, 0.5)
		triggerCameraZoom(0.38, 2.6)
		triggerCameraShake(1.0, 6)
	elseif behavior == "SwordTornado" then
		for i = 1, 4 do
			local ring = makeAnimePart(
				"SwordTornadoRing",
				Vector3.new(0.35, 6 + i * 2.4, 6 + i * 2.4),
				CFrame.new(pos + Vector3.new(0, i * 2.4, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				if i % 2 == 0 then Color3.fromRGB(48, 205, 130) else Color3.fromRGB(220, 245, 232),
				0.3,
				Enum.PartType.Cylinder,
				Color3.fromRGB(16, 42, 26)
			)
			TweenService:Create(ring, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = CFrame.new(pos + Vector3.new(0, 7 + i * 3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
				Size = Vector3.new(0.18, 16 + i * 2.5, 16 + i * 2.5),
				Transparency = 1,
			}):Play()
			Debris:AddItem(ring, 0.8)
		end
		spawnParticleBurst(pos + Vector3.new(0, 3, 0), Color3.fromRGB(52, 215, 135), Color3.fromRGB(240, 250, 245), 22, NumberRange.new(10, 24), 1.5, 0.7)
		triggerCameraZoom(0.45, 2.2)
		triggerCameraShake(1.2, 5)
	elseif behavior == "RubberRicochet" then
		local stretch = makeAnimePart("RubberStretchRing", Vector3.new(0.35, 4, 4), CFrame.new(pos + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(246, 244, 240), 0.15, Enum.PartType.Cylinder, Color3.fromRGB(30, 26, 36))
		TweenService:Create(stretch, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(0.16, 18, 18), Transparency = 1 }):Play()
		spawnParticleBurst(pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(250, 248, 245), Color3.fromRGB(245, 205, 75), 16, NumberRange.new(12, 24), 1.4, 0.5)
		Debris:AddItem(stretch, 0.5)
		triggerCameraZoom(0.3, 2.8)
		triggerCameraShake(0.85, 7)
	elseif behavior == "GiantBalloon" then
		local cloudRing = makeAnimePart("GiantBalloonRing", Vector3.new(0.5, 6, 6), CFrame.new(pos + Vector3.new(0, 1.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(248, 244, 232), 0.2, Enum.PartType.Cylinder, Color3.fromRGB(45, 40, 52))
		TweenService:Create(cloudRing, TweenInfo.new(0.55, Enum.EasingStyle.Cubic, Enum.EasingDirection.Out), { Size = Vector3.new(0.2, 24, 24), Transparency = 1 }):Play()
		spawnParticleBurst(pos + Vector3.new(0, 2, 0), Color3.fromRGB(250, 248, 245), Color3.fromRGB(245, 215, 120), 22, NumberRange.new(12, 26), 2.0, 0.6)
		Debris:AddItem(cloudRing, 0.6)
		triggerCameraShake(1.1, 6)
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
	elseif effectType == "GravityPull" or effectType == "RepulsionBlast" or effectType == "BandanaDashSlash"
		or effectType == "SwordTornado" or effectType == "RubberRicochet" or effectType == "GiantBalloon" then
		playBehaviorVFX(effectType, pos, color, if data then data.Kanji else nil)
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
