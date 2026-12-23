--!strict
-- ArenaController.client.luau
-- Manages angled top-down Arena camera (with 2.5s 3D Cutscene swoops, Ultimate zoom-in,
-- and camera shake), pure A/D + Arrow keys + Touch drag bottom-rail movement,
-- character strafe lean, Stunned state lock, procedural Anime Hero skill poses
-- (Santoryu / Infinity / SunGod Gear 5), Dash, Ultimate hotkeys (Q/E/R/F), and 30Hz PaddleInput.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local PaddleInput: RemoteEvent = Remotes.PaddleInput
local TriggerDash: RemoteEvent = Remotes.TriggerDash
local TriggerUltimate: RemoteEvent = Remotes.TriggerUltimate
local TriggerTeamSync: RemoteEvent = Remotes.TriggerTeamSync
local GameStateUpdate: RemoteEvent = Remotes.GameStateUpdate
local VFXEvent: RemoteEvent = Remotes.VFXEvent
local CutsceneEvent: RemoteEvent = Remotes.CutsceneEvent

-- Constants from GameConfig
local ARENA_ORIGIN: Vector3 = GameConfig.ARENA_ORIGIN
local PADDLE_Z: number = ARENA_ORIGIN.Z + GameConfig.PADDLE_Z
local PADDLE_MIN_X: number = ARENA_ORIGIN.X + GameConfig.PADDLE_MIN_X
local PADDLE_MAX_X: number = ARENA_ORIGIN.X + GameConfig.PADDLE_MAX_X
local PADDLE_MOVE_SPEED: number = GameConfig.PADDLE_MOVE_SPEED or 24
local DASH_COOLDOWN: number = GameConfig.DASH_COOLDOWN or 2.5
local DASH_DURATION: number = GameConfig.DASH_DURATION or 0.2
local DASH_DISTANCE: number = GameConfig.DASH_DISTANCE or 10

local CAMERA_POS: Vector3 = ARENA_ORIGIN + Vector3.new(0, 68, 56)
local CAMERA_LOOK: Vector3 = ARENA_ORIGIN + Vector3.new(0, 0, -2)
local TARGET_CAMERA_CFRAME: CFrame = CFrame.lookAt(CAMERA_POS, CAMERA_LOOK)

local SEND_INTERVAL = 1 / 30

-- State
local isInArena: boolean = false
local equippedHeroId: string = GameConfig.STARTER_HERO or "Santoryu"

local currentX: number = ARENA_ORIGIN.X
local targetX: number = ARENA_ORIGIN.X
local lastMoveDir: number = 0
local useTouchTarget: boolean = false
local smoothedLean: number = 0

local isDashing: boolean = false
local dashEndTime: number = 0
local dashCooldownEnd: number = 0
local slowMultiplier: number = 1.0
local isStunned: boolean = false

-- 2.5s 3D Cutscene Camera State
local cutsceneActive: boolean = false
local cutsceneStart: number = 0
local cutsceneDuration: number = 2.5
local cutsceneBehavior: string = ""
local cutsceneOrigin: Vector3 = ARENA_ORIGIN

-- Procedural Anime Skill Pose State
local activePoseHero: string = ""
local activePoseSkill: string = ""
local poseStartTime: number = 0
local poseDuration: number = 0

local sendAccumulator: number = 0
local savedWalkSpeed: number = 16
local savedJumpPower: number = 50
local savedJumpHeight: number = 7.2
local savedAutoRotate: boolean = true
local hasSavedHumanoidState: boolean = false

local function getCharacterParts(): (Model?, BasePart?, Humanoid?)
	local char = localPlayer.Character
	if not char then
		return nil, nil, nil
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hrp and hrp:IsA("BasePart") then
		return char, hrp, hum
	end
	return char, nil, hum
end

local function clampPaddleX(x: number): number
	return math.clamp(x, PADDLE_MIN_X, PADDLE_MAX_X)
end

local function screenPointToArenaX(screenX: number, screenY: number): number?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local unitRay = camera:ViewportPointToRay(screenX, screenY)
	local dirY = unitRay.Direction.Y
	if math.abs(dirY) < 1e-4 then
		return nil
	end
	local planeY = ARENA_ORIGIN.Y + 1
	local t = (planeY - unitRay.Origin.Y) / dirY
	if t <= 0 then
		return nil
	end
	local hitPoint = unitRay.Origin + unitRay.Direction * t
	return clampPaddleX(hitPoint.X)
end

-- Spawn brief spectral aura props on local character for signature R ultimates
local function spawnLocalPoseProps(heroId: string, skillKey: string)
	local char, hrp = getCharacterParts()
	if not char or not hrp then
		return
	end

	local vfxParent = Workspace:FindFirstChild("ClientVFX") or Workspace

	if heroId == "Santoryu" and skillKey == "R" then
		local fanFolder = Instance.new("Folder")
		fanFolder.Name = "AsuraSpectralBlades"
		fanFolder.Parent = vfxParent

		for i = 1, 6 do
			local side = if i <= 3 then -1 else 1
			local idx = if i <= 3 then i else (i - 3)
			local blade = Instance.new("Part")
			blade.Name = "SpectralBlade" .. tostring(i)
			blade.Anchored = false
			blade.CanCollide = false
			blade.CanQuery = false
			blade.CanTouch = false
			blade.Massless = true
			blade.Material = Enum.Material.Neon
			blade.Color = if i % 2 == 0 then Color3.fromRGB(60, 255, 165) else Color3.fromRGB(160, 80, 255)
			blade.Transparency = 0.2
			blade.Size = Vector3.new(0.28, 0.5, 5.8)
			blade.Parent = fanFolder

			local weld = Instance.new("Weld")
			weld.Part0 = hrp
			weld.Part1 = blade
			local angleZ = math.rad(side * (20 + idx * 18))
			local angleY = math.rad(side * (15 + idx * 10))
			weld.C0 = CFrame.new(side * (1.2 + idx * 0.45), 0.5 + idx * 0.35, 0.8)
				* CFrame.Angles(math.rad(-15), angleY, angleZ)
			weld.Parent = blade
		end

		Debris:AddItem(fanFolder, 2.8)
	elseif heroId == "SunGod" and skillKey == "R" then
		local halo = Instance.new("Part")
		halo.Name = "Gear5PoseHalo"
		halo.Shape = Enum.PartType.Cylinder
		halo.Anchored = false
		halo.CanCollide = false
		halo.Massless = true
		halo.Material = Enum.Material.Neon
		halo.Color = Color3.fromRGB(250, 250, 255)
		halo.Transparency = 0.2
		halo.Size = Vector3.new(0.4, 6.5, 6.5)
		halo.Parent = vfxParent

		local weld = Instance.new("Weld")
		weld.Part0 = hrp
		weld.Part1 = halo
		weld.C0 = CFrame.new(0, 1.5, 0.6) * CFrame.Angles(0, math.rad(90), 0)
		weld.Parent = halo

		Debris:AddItem(halo, 2.6)
	end
end

local function triggerHeroPose(heroId: string, skillKey: string, overrideDuration: number?)
	activePoseHero = heroId
	activePoseSkill = skillKey
	poseStartTime = os.clock()
	poseDuration = overrideDuration or (if skillKey == "R" then 2.5 elseif skillKey == "E" then 0.95 else 0.6)
	spawnLocalPoseProps(heroId, skillKey)
end

-- Compute procedural pose CFrame offset (position + rotation) for the local avatar
local function getActivePoseOffset(now: number): CFrame
	if poseDuration <= 0 or (now - poseStartTime) >= poseDuration then
		return CFrame.identity
	end
	local t = math.clamp((now - poseStartTime) / poseDuration, 0, 1)
	local env = math.sin(t * math.pi)

	if activePoseHero == "Santoryu" then
		if activePoseSkill == "Q" then
			return CFrame.new(0, -0.85 * env, -2.4 * env) * CFrame.Angles(math.rad(-22 * env), math.rad(28 * env), 0)
		elseif activePoseSkill == "E" then
			return CFrame.new(0, 0.5 * env, 0) * CFrame.Angles(0, t * math.pi * 4, 0)
		else
			return CFrame.new(0, 1.8 * env, -0.6 * env) * CFrame.Angles(math.rad(12 * env), 0, 0)
		end
	elseif activePoseHero == "Infinity" then
		if activePoseSkill == "Q" then
			return CFrame.new(0, 1.1 * env, 0) * CFrame.Angles(math.rad(8 * env), math.rad(-18 * env), 0)
		elseif activePoseSkill == "E" then
			return CFrame.new(0, 1.2 * env, -1.6 * env) * CFrame.Angles(math.rad(-12 * env), 0, 0)
		else
			return CFrame.new(0, 2.8 * env, 0) * CFrame.Angles(math.rad(14 * env), 0, 0)
		end
	elseif activePoseHero == "SunGod" then
		if activePoseSkill == "Q" then
			-- Gomu Rubber Whip: bouncy cartoon hop + whip twist
			return CFrame.new(0, 1.4 * env, -1.6 * env) * CFrame.Angles(math.rad(-15 * env), math.rad(65 * env), math.rad(-15 * env))
		elseif activePoseSkill == "E" then
			-- Gum-Gum Giant: buoyant puffy float + cheerful spin
			return CFrame.new(0, 2.0 * env, 0) * CFrame.Angles(0, t * math.pi * 2, math.sin(t * math.pi * 4) * 0.2)
		else
			-- Bajrang Gun: soaring Gear 5 sky-leap
			return CFrame.new(0, 3.2 * env, -0.8 * env) * CFrame.Angles(math.rad(18 * env), 0, 0)
		end
	end

	return CFrame.identity
end

local function applyArenaCharacterLock()
	local _, hrp, hum = getCharacterParts()
	if hum then
		if not hasSavedHumanoidState then
			savedWalkSpeed = if hum.WalkSpeed > 0 then hum.WalkSpeed else 16
			savedJumpPower = if hum.JumpPower > 0 then hum.JumpPower else 50
			savedJumpHeight = if hum.JumpHeight > 0 then hum.JumpHeight else 7.2
			savedAutoRotate = hum.AutoRotate
			hasSavedHumanoidState = true
		end
		hum.WalkSpeed = 0
		hum.JumpPower = 0
		hum.JumpHeight = 0
		hum.AutoRotate = false
	end
	if hrp then
		currentX = clampPaddleX(hrp.Position.X)
		targetX = currentX
	else
		currentX = ARENA_ORIGIN.X
		targetX = ARENA_ORIGIN.X
	end
end

local function restoreLobbyState()
	local camera = Workspace.CurrentCamera
	local _, _, hum = getCharacterParts()

	if hum then
		hum.WalkSpeed = if hasSavedHumanoidState then savedWalkSpeed else 16
		hum.JumpPower = if hasSavedHumanoidState then savedJumpPower else 50
		hum.JumpHeight = if hasSavedHumanoidState then savedJumpHeight else 7.2
		hum.AutoRotate = if hasSavedHumanoidState then savedAutoRotate else true
		hum.CameraOffset = Vector3.zero
	end
	hasSavedHumanoidState = false

	if camera then
		camera.CameraType = Enum.CameraType.Custom
		if hum then
			camera.CameraSubject = hum
		end
	end
end

local function enterArenaMode()
	if isInArena then
		return
	end
	isInArena = true
	useTouchTarget = false
	isDashing = false
	isStunned = false
	cutsceneActive = false
	dashEndTime = 0
	slowMultiplier = 1.0
	smoothedLean = 0
	applyArenaCharacterLock()

	local camera = Workspace.CurrentCamera
	if camera then
		camera.CameraType = Enum.CameraType.Scriptable
	end
end

local function exitArenaMode()
	if not isInArena then
		return
	end
	isInArena = false
	useTouchTarget = false
	isDashing = false
	isStunned = false
	cutsceneActive = false
	poseDuration = 0
	restoreLobbyState()
end

local function performDash()
	if not isInArena or isStunned or cutsceneActive then
		return
	end
	local now = os.clock()
	if now < dashCooldownEnd then
		return
	end

	local moveDir = 0
	if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
		moveDir -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
		moveDir += 1
	end
	if moveDir == 0 then
		if math.abs(targetX - currentX) > 0.5 then
			moveDir = if targetX > currentX then 1 else -1
		else
			moveDir = lastMoveDir
		end
	end

	isDashing = true
	dashEndTime = now + DASH_DURATION
	dashCooldownEnd = now + DASH_COOLDOWN

	if moveDir ~= 0 then
		targetX = clampPaddleX(currentX + moveDir * DASH_DISTANCE)
		useTouchTarget = false
		lastMoveDir = moveDir
	end

	TriggerDash:FireServer(moveDir)
end

-- Listen to GameStateUpdate from server
GameStateUpdate.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= "table" then
		return
	end

	local heroId = payload.HeroId or payload.heroId
	if type(heroId) == "string" and GameConfig.HeroById[heroId] then
		equippedHeroId = heroId
	end

	local state = payload.state or payload.State
	if type(state) == "string" then
		if state == "Playing" then
			enterArenaMode()
		elseif state == "Lobby" or state == "Queue" then
			exitArenaMode()
		end
	end

	local uid = localPlayer.UserId
	local uidStr = tostring(uid)
	local playerData = nil
	if type(payload.Players) == "table" then
		playerData = payload.Players[uid] or payload.Players[uidStr]
	elseif type(payload.players) == "table" then
		playerData = payload.players[uid] or payload.players[uidStr]
	end

	-- Slow sync
	local slowed: any = payload.IsSlowed
	if slowed == nil then
		slowed = payload.isSlowed
	end
	if slowed == nil and type(playerData) == "table" then
		slowed = if playerData.IsSlowed ~= nil then playerData.IsSlowed else playerData.isSlowed
	end
	if slowed == true then
		slowMultiplier = GameConfig.Boss.ShadowShogun.SlowMultiplier or 0.5
	elseif slowed == false then
		slowMultiplier = 1.0
	end

	-- Stun sync (locks paddle movement while stunned)
	local stunned: any = payload.IsStunned
	if stunned == nil then
		stunned = payload.isStunned
	end
	if stunned == nil and type(playerData) == "table" then
		stunned = if playerData.IsStunned ~= nil then playerData.IsStunned else playerData.isStunned
	end
	if type(stunned) == "boolean" then
		isStunned = stunned
	end
end)

-- Listen to 2.5s 3D CutsceneEvent for dramatic camera swoops
CutsceneEvent.OnClientEvent:Connect(function(data: any)
	if type(data) ~= "table" then
		return
	end
	cutsceneActive = true
	cutsceneStart = os.clock()
	cutsceneDuration = if type(data.Duration) == "number" then data.Duration else 2.5
	cutsceneBehavior = tostring(data.Behavior or data.SkillId or "HollowPurple")
	cutsceneOrigin = if typeof(data.HeroPosition) == "Vector3"
		then data.HeroPosition
		elseif typeof(data.Origin) == "Vector3" then data.Origin
		elseif typeof(data.BallPosition) == "Vector3" then data.BallPosition
		else Vector3.new(currentX, ARENA_ORIGIN.Y + 3, PADDLE_Z)

	local casterId = data.UserId or data.PlayerUserId
	if casterId == nil or casterId == localPlayer.UserId then
		local hId = data.HeroId or equippedHeroId
		triggerHeroPose(hId, "R", cutsceneDuration)
	end
end)

-- Trigger procedural Hero Pose when server confirms Q/E/R HeroUltimate VFX
VFXEvent.OnClientEvent:Connect(function(effectType: any, data: any)
	if effectType ~= "HeroUltimate" or type(data) ~= "table" then
		return
	end
	local casterId = data.UserId or data.PlayerUserId or data.CasterUserId
	if casterId == nil or casterId == localPlayer.UserId then
		local hId = data.HeroId or equippedHeroId
		local sKey = data.SkillKey or "Q"
		triggerHeroPose(hId, sKey)
	end
end)

localPlayer.CharacterAdded:Connect(function()
	task.defer(function()
		if isInArena then
			applyArenaCharacterLock()
		else
			restoreLobbyState()
		end
	end)
end)

-- Keyboard & Touch inputs (NO MouseMovement hijacking!)
UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	if gameProcessed or not isInArena then
		return
	end

	if input.UserInputType == Enum.UserInputType.Keyboard then
		local key = input.KeyCode
		if key == Enum.KeyCode.Space or key == Enum.KeyCode.LeftShift or key == Enum.KeyCode.RightShift then
			performDash()
		elseif key == Enum.KeyCode.Q then
			TriggerUltimate:FireServer("Q")
		elseif key == Enum.KeyCode.E then
			TriggerUltimate:FireServer("E")
		elseif key == Enum.KeyCode.R then
			TriggerUltimate:FireServer("R")
		elseif key == Enum.KeyCode.F then
			TriggerTeamSync:FireServer()
		end
	elseif input.UserInputType == Enum.UserInputType.Touch and not isStunned and not cutsceneActive then
		local projectedX = screenPointToArenaX(input.Position.X, input.Position.Y)
		if projectedX then
			targetX = projectedX
			useTouchTarget = true
		end
	end
end)

UserInputService.InputChanged:Connect(function(input: InputObject, gameProcessed: boolean)
	if not isInArena or isStunned or cutsceneActive then
		return
	end

	if input.UserInputType == Enum.UserInputType.Touch and not gameProcessed then
		local projectedX = screenPointToArenaX(input.Position.X, input.Position.Y)
		if projectedX then
			targetX = projectedX
			useTouchTarget = true
		end
	end
end)

-- Compute dramatic 3D camera CFrame during 2.5s R-Ultimate cutscenes
local function getCutsceneCameraCFrame(now: number): CFrame
	local t = math.clamp((now - cutsceneStart) / math.max(0.1, cutsceneDuration), 0, 1)
	local origin = cutsceneOrigin

	if cutsceneBehavior == "BajrangGun" then
		-- Tilt dramatically up toward Gear 5 storm clouds & descending giant fist, then snap to impact
		if t < 0.7 then
			local p = t / 0.7
			local camPos = Vector3.new(origin.X * 0.4 + math.sin(p * 1.4) * 14, ARENA_ORIGIN.Y + 12 + p * 6, PADDLE_Z + 12)
			local lookTarget = Vector3.new(0, ARENA_ORIGIN.Y + 26 - p * 8, -10)
			return CFrame.lookAt(camPos, lookTarget)
		else
			local camPos = Vector3.new(0, ARENA_ORIGIN.Y + 34, PADDLE_Z + 22)
			local lookTarget = Vector3.new(0, ARENA_ORIGIN.Y + 4, -14)
			return CFrame.lookAt(camPos, lookTarget)
		end
	else
		-- Dramatic close-up 3D orbit around the casting Hero (HollowPurple / AsuraBlades)
		local angle = math.rad(-55 + t * 110)
		local radius = 16 - math.sin(t * math.pi) * 3.5
		local height = 6.5 + math.sin(t * math.pi) * 3.0
		local camPos = origin + Vector3.new(math.sin(angle) * radius, height, math.cos(angle) * radius)
		local lookTarget = origin + Vector3.new(0, 2.2, -3.5)
		return CFrame.lookAt(camPos, lookTarget)
	end
end

-- Main render loop
RunService.RenderStepped:Connect(function(dt: number)
	if not isInArena then
		return
	end

	local now = os.clock()
	if isDashing and now >= dashEndTime then
		isDashing = false
	end
	if cutsceneActive and (now - cutsceneStart) >= cutsceneDuration then
		cutsceneActive = false
	end

	-- 1. Camera update (Cutscene 3D swoop OR angled Top-Down + zoom + shake)
	local camera = Workspace.CurrentCamera
	if camera then
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end

		local shakeOffset = Vector3.zero
		local shakeAmount = localPlayer:GetAttribute("CameraShake")
		if type(shakeAmount) == "number" and shakeAmount > 0.01 then
			shakeOffset = Vector3.new(
				(math.random() * 2 - 1) * shakeAmount,
				(math.random() * 2 - 1) * shakeAmount * 0.6,
				(math.random() * 2 - 1) * shakeAmount
			)
		elseif isStunned then
			shakeOffset = Vector3.new(math.sin(now * 35) * 0.35, math.cos(now * 28) * 0.2, 0)
		end

		local baseCF: CFrame
		if cutsceneActive then
			baseCF = getCutsceneCameraCFrame(now)
		else
			local zoomAlpha = 0
			local zoomAttr = localPlayer:GetAttribute("CameraZoom")
			if type(zoomAttr) == "number" and zoomAttr > 0.005 then
				zoomAlpha = math.clamp(zoomAttr, 0, 1)
			end
			baseCF = TARGET_CAMERA_CFRAME
			if zoomAlpha > 0 then
				local focusPos = Vector3.new(currentX * 0.45, ARENA_ORIGIN.Y + 4, PADDLE_Z - 14)
				local zoomedCamPos = Vector3.new(currentX * 0.45, ARENA_ORIGIN.Y + 44, PADDLE_Z + 14)
				local zoomedCF = CFrame.lookAt(zoomedCamPos, focusPos)
				baseCF = TARGET_CAMERA_CFRAME:Lerp(zoomedCF, zoomAlpha * 0.65)
			end
		end

		local desiredCF = baseCF + shakeOffset
		local lerpSpeed = if cutsceneActive then 7 else 8
		camera.CFrame = camera.CFrame:Lerp(desiredCF, math.clamp(dt * lerpSpeed, 0, 1))
	end

	-- 2. Horizontal movement (locked during Stun or Cutscene; pure A/D + Arrows + Touch drag)
	local moveVelocityDir = 0
	if not isStunned and not cutsceneActive then
		local keyDir = 0
		if not UserInputService:GetFocusedTextBox() then
			if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
				keyDir -= 1
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
				keyDir += 1
			end
		end

		local effectiveSpeed = PADDLE_MOVE_SPEED * slowMultiplier
		if isDashing then
			effectiveSpeed *= 2.5
		end

		if keyDir ~= 0 then
			useTouchTarget = false
			lastMoveDir = keyDir
			moveVelocityDir = keyDir
			currentX = clampPaddleX(currentX + keyDir * effectiveSpeed * dt)
			targetX = currentX
		else
			local diff = targetX - currentX
			local maxStep = effectiveSpeed * (if useTouchTarget then 1.5 else 2.2) * dt
			if math.abs(diff) <= maxStep then
				currentX = targetX
			else
				local dir = if diff > 0 then 1 else -1
				lastMoveDir = dir
				moveVelocityDir = dir
				currentX = clampPaddleX(currentX + dir * maxStep)
			end
		end
	else
		targetX = currentX
	end

	local targetLean = moveVelocityDir * math.rad(if isDashing then 22 else 13)
	smoothedLean += (targetLean - smoothedLean) * math.clamp(dt * 12, 0, 1)

	-- 3. Lock local avatar along bottom rail with strafe lean, dizzy stun wobble, & Hero Skill Pose
	local _, hrp, hum = getCharacterParts()
	if hrp then
		local railY = ARENA_ORIGIN.Y + 3.2
		if hum and hum.HipHeight > 0 then
			railY = ARENA_ORIGIN.Y + hum.HipHeight + hrp.Size.Y * 0.5 + 0.2
		end
		local basePos = Vector3.new(currentX, railY, PADDLE_Z)
		local lookCF = CFrame.lookAt(basePos, Vector3.new(currentX, railY, PADDLE_Z - 10))
		local leanCF = CFrame.Angles(0, 0, -smoothedLean)
		local stunCF = if isStunned
			then CFrame.Angles(math.sin(now * 24) * 0.14, math.sin(now * 28) * 0.25, math.cos(now * 22) * 0.2)
			else CFrame.identity
		local poseCF = getActivePoseOffset(now)
		hrp.CFrame = lookCF * leanCF * stunCF * poseCF
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
	end

	-- 4. Stream PaddleInput to server at ~30Hz
	sendAccumulator += dt
	if sendAccumulator >= SEND_INTERVAL then
		sendAccumulator = 0
		PaddleInput:FireServer(currentX, isDashing)
	end
end)
