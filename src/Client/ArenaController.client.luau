--!strict
-- Arena camera, bottom-rail movement (A/D, arrows, touch drag), dash and skill hotkeys, 30 Hz input.
-- During skill cutscenes SkillShow drives the camera through CameraRig and movement is locked.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))

local PaddleInput: RemoteEvent = Remotes.PaddleInput
local TriggerDash: RemoteEvent = Remotes.TriggerDash
local TriggerUltimate: RemoteEvent = Remotes.TriggerUltimate
local TriggerTeamSync: RemoteEvent = Remotes.TriggerTeamSync
local GameStateUpdate: RemoteEvent = Remotes.GameStateUpdate
local CutsceneEvent: RemoteEvent = Remotes.CutsceneEvent

-- Constants from GameConfig
local ARENA_ORIGIN: Vector3 = GameConfig.ARENA_ORIGIN
local PADDLE_Z: number = ARENA_ORIGIN.Z + GameConfig.PADDLE_Z
local reachX: number = require(Shared:WaitForChild("TeamRules")).For(1).ReachX -- the server sends the match's own value
local moveSpeed: number = GameConfig.PADDLE_MOVE_SPEED -- so is this one
local speedBuffUntil: number = 0
local speedBuffMult: number = 1.0
local DASH_COOLDOWN: number = GameConfig.DASH_COOLDOWN or 2.5
local DASH_DURATION: number = GameConfig.DASH_DURATION or 0.2
local DASH_DISTANCE: number = GameConfig.DASH_DISTANCE or 10

local CAMERA_POS: Vector3 = ARENA_ORIGIN + Vector3.new(0, 64, 55)
local CAMERA_LOOK: Vector3 = ARENA_ORIGIN + Vector3.new(0, 0, 5)
local TARGET_CAMERA_CFRAME: CFrame = CFrame.lookAt(CAMERA_POS, CAMERA_LOOK)

local SEND_INTERVAL = 1 / 30
local PLAY_FOV = 60
local baseCamera: CFrame = TARGET_CAMERA_CFRAME

-- State
local isInArena: boolean = false
local stickX = 0 -- gamepad steering, -1..1
local equippedHeroId: string = GameConfig.STARTER_HERO or "TriplePirate"

local currentX: number = ARENA_ORIGIN.X
local targetX: number = ARENA_ORIGIN.X
local lastMoveDir: number = 0
local useTouchTarget: boolean = false
local smoothedLean: number = 0

local isDashing: boolean = false
local dashEndTime: number = 0
local dashCooldownEnd: number = 0
local slowMultiplier: number = 1.0
local ice: { X: number, Width: number }? = nil -- slippery stretch of the players' line (LV2)
local slide = 0 -- studs per second: on ice the shield keeps its momentum
local ICE_GRIP = 2.6
local isStunned: boolean = false
local mirrored = false -- left is right (LV3)
local tied = false -- vines around the shield until a dash (LV3)
local VINE_SPEED = 0.35

local cutsceneActive: boolean = false
local cutsceneUntil: number = 0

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

-- Native Roblox mobile thumbstick (ControlModule) so mobile players steer with their familiar joystick
local controlModule: any = nil
task.spawn(function()
	local ps = localPlayer:WaitForChild("PlayerScripts", 10)
	if not ps then
		return
	end
	local mod = ps:WaitForChild("PlayerModule", 10)
	if not mod or not mod:IsA("ModuleScript") then
		return
	end
	local ok, pm = pcall(require, mod)
	if ok and type(pm) == "table" and type(pm.GetControls) == "function" then
		controlModule = pm:GetControls()
	end
end)

local function setTouchJumpVisible(visible: boolean)
	local pg = localPlayer:FindFirstChildOfClass("PlayerGui")
	local tg = pg and pg:FindFirstChild("TouchGui")
	local frame = tg and tg:FindFirstChild("TouchControlFrame")
	local jb = frame and frame:FindFirstChild("JumpButton")
	if jb and jb:IsA("GuiObject") then
		jb.Visible = visible
	end
end

-- What the player is steering towards, -1, 0 or 1.
local function steering(): number
	local dir = 0
	local touchX = 0
	if controlModule and controlModule.GetMoveVector then
		local mv = controlModule:GetMoveVector()
		if typeof(mv) == "Vector3" then
			touchX = mv.X
		end
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) or stickX < -0.25 or touchX < -0.22 then
		dir -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) or stickX > 0.25 or touchX > 0.22 then
		dir += 1
	end
	return mirrored and -dir or dir
end

local function clampPaddleX(x: number): number
	return math.clamp(x, ARENA_ORIGIN.X - reachX, ARENA_ORIGIN.X + reachX)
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
	return clampPaddleX(mirrored and 2 * ARENA_ORIGIN.X - hitPoint.X or hitPoint.X)
end

-- The local player's shield is drawn locally so it tracks input with no network lag.
local localPaddle: Model? = nil
local serverPaddle: BasePart? = nil
local function updateLocalPaddle()
	if not serverPaddle or not serverPaddle.Parent then
		serverPaddle = nil
		if localPaddle then
			localPaddle:Destroy()
			localPaddle = nil
		end
		local arena = Workspace.World:FindFirstChild("Arena")
		local fx = arena and arena:FindFirstChild("Effects")
		local found = fx and fx:FindFirstChild("EnergyPaddle_" .. tostring(localPlayer.UserId))
		if not (found and found:IsA("BasePart") and found:FindFirstChild("Glow")) then
			return
		end
		serverPaddle = found
		local m = Instance.new("Model")
		m.Name = "LocalPaddle"
		local copy = found:Clone()
		copy.LocalTransparencyModifier = 0
		copy.Name = "Bar"
		m.PrimaryPart = copy
		copy.Parent = m
		m.Parent = Workspace:WaitForChild("ClientVFX")
		localPaddle = m
	end
	local s = serverPaddle :: BasePart
	s.LocalTransparencyModifier = 1
	local g = s:FindFirstChild("Glow")
	if g and g:IsA("BasePart") then
		g.LocalTransparencyModifier = 1
	end
	if localPaddle and localPaddle.PrimaryPart then
		local bar = localPaddle.PrimaryPart
		if bar.Size ~= s.Size then -- cut short, or whole again
			bar.Size = s.Size
			local mine = bar:FindFirstChild("Glow")
			if mine and mine:IsA("BasePart") and g and g:IsA("BasePart") then
				mine.Size = g.Size
			end
		end
		localPaddle.PrimaryPart.CFrame = CFrame.new(currentX, ARENA_ORIGIN.Y + 1.4, PADDLE_Z - 1.2)
			* CFrame.Angles(0, 0, -smoothedLean * 0.35) * CFrame.Angles(0, math.pi, 0)
	end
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
	local char, _, hum = getCharacterParts()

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
		camera.FieldOfView = 70
		if hum then
			camera.CameraSubject = hum
		end
		-- open on the station front, not on the overhead angle left from the arena
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			camera.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, 4, 13), root.Position + Vector3.new(0, 2.5, 0))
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
	setTouchJumpVisible(false)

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
	restoreLobbyState()
	setTouchJumpVisible(true)
end

local function performDash()
	if not isInArena or isStunned or cutsceneActive then
		return
	end
	local now = os.clock()
	if now < dashCooldownEnd then
		if tied then -- tears the vines even while the dash itself is not ready
			TriggerDash:FireServer(0)
		end
		return
	end

	local moveDir = steering()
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

	if type(payload.ReachX) == "number" then
		reachX = payload.ReachX
	end
	if type(payload.PaddleSpeed) == "number" then
		moveSpeed = payload.PaddleSpeed
	end
	ice = payload.Ice
	mirrored, tied = payload.Mirror == true, payload.Vines == true

	local state = payload.state or payload.State
	if type(state) == "string" then
		if state == "Playing" and not payload.Spectating then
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

;(Remotes.VFXEvent :: RemoteEvent).OnClientEvent:Connect(function(kind: any, d: any)
	if isInArena and kind == "Power" and type(d) == "table" and d.Kind == "speedbuff" then
		speedBuffUntil = math.max(speedBuffUntil, os.clock() + (tonumber(d.Duration) or 8))
		speedBuffMult = tonumber(d.Mult) or 1.3
	end
end)

CutsceneEvent.OnClientEvent:Connect(function(data: any)
	if type(data) == "table" and isInArena then
		local now, duration = os.clock(), tonumber(data.Duration) or 2
		cutsceneActive = true
		cutsceneUntil = now + duration
		if dashCooldownEnd > now then
			dashCooldownEnd += duration -- the server's cooldown waits through the scene too
		end
	end
end)

localPlayer.CharacterAdded:Connect(function()
	task.defer(function()
		if isInArena then
			applyArenaCharacterLock()
	setTouchJumpVisible(false)
		else
			restoreLobbyState()
	setTouchJumpVisible(true)
		end
	end)
end)

-- Keyboard & Touch inputs (NO MouseMovement hijacking!)
-- controllers: left stick or d-pad moves, A dashes, X / Y / B are the skills, R1 is the team attack
local PAD: { [Enum.KeyCode]: () -> () } = {
	[Enum.KeyCode.ButtonA] = function()
		performDash()
	end,
	[Enum.KeyCode.ButtonX] = function()
		TriggerUltimate:FireServer("Q")
	end,
	[Enum.KeyCode.ButtonY] = function()
		TriggerUltimate:FireServer("E")
	end,
	[Enum.KeyCode.ButtonB] = function()
		TriggerUltimate:FireServer("R")
	end,
	[Enum.KeyCode.ButtonR1] = function()
		TriggerTeamSync:FireServer()
	end,
	[Enum.KeyCode.DPadLeft] = function()
		stickX = -1
	end,
	[Enum.KeyCode.DPadRight] = function()
		stickX = 1
	end,
}
UserInputService.InputEnded:Connect(function(input: InputObject)
	local key = input.KeyCode
	if key == Enum.KeyCode.Thumbstick1 or key == Enum.KeyCode.DPadLeft or key == Enum.KeyCode.DPadRight then
		stickX = 0
	end
end)
UserInputService.InputChanged:Connect(function(input: InputObject)
	if input.KeyCode == Enum.KeyCode.Thumbstick1 then
		stickX = input.Position.X
	end
end)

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
	elseif PAD[input.KeyCode] then
		PAD[input.KeyCode]()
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

-- Main render loop
RunService.RenderStepped:Connect(function(dt: number)
	if not isInArena then
		return
	end

	local now = os.clock()
	if isDashing and now >= dashEndTime then
		isDashing = false
	end
	if cutsceneActive and now >= cutsceneUntil then
		cutsceneActive = false
	end

	-- 1. Camera update (Cutscene 3D swoop OR angled Top-Down + zoom + shake)
	local camera = Workspace.CurrentCamera
	if camera then
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end

		CameraRig.Trauma = math.max(0, CameraRig.Trauma - dt * (1.6 + CameraRig.Trauma * 2.2))
		local tr = CameraRig.Trauma
		local shake = CFrame.new(math.noise(now * 22, 1) * tr * 1.3, math.noise(now * 22, 7) * tr * 1.3, 0)
			* CFrame.Angles(0, 0, math.noise(now * 18, 13) * tr * 0.035)
		if isStunned then
			shake *= CFrame.new(math.sin(now * 35) * 0.35, math.cos(now * 28) * 0.2, 0)
		end

		if CameraRig.Override then
			baseCamera = CameraRig.Override
			camera.CFrame = baseCamera * shake
			camera.FieldOfView = CameraRig.Fov
		else
			local k = 1 - math.exp(-dt * 6)
			baseCamera = baseCamera:Lerp(TARGET_CAMERA_CFRAME + Vector3.new((currentX - ARENA_ORIGIN.X) * 0.12, 0, 0), k)
			camera.CFrame = baseCamera * shake
			camera.FieldOfView += (PLAY_FOV - camera.FieldOfView) * k
		end
	end
	updateLocalPaddle()

	-- 2. Horizontal movement (locked during Stun or Cutscene; pure A/D + Arrows + Touch drag)
	local moveVelocityDir = 0
	if not isStunned and not cutsceneActive then
		local keyDir = 0
		if not UserInputService:GetFocusedTextBox() then
			keyDir = steering()
		end

		local speedBoost = if os.clock() < speedBuffUntil then speedBuffMult else 1.0
		local effectiveSpeed = moveSpeed * (tied and VINE_SPEED or slowMultiplier) * speedBoost
		if isDashing then
			effectiveSpeed *= 2.5
		end

		if ice and math.abs(currentX - ice.X) <= ice.Width / 2 and not isDashing then
			-- slow to get going, slow to stop; a dash cuts through it
			local want = keyDir * effectiveSpeed
			if keyDir ~= 0 then
				useTouchTarget, lastMoveDir = false, keyDir
			elseif useTouchTarget then
				want = math.clamp((targetX - currentX) * 5, -effectiveSpeed * 1.5, effectiveSpeed * 1.5)
			end
			slide += (want - slide) * math.min(1, ICE_GRIP * dt)
			currentX = clampPaddleX(currentX + slide * dt)
			moveVelocityDir = math.clamp(slide / effectiveSpeed, -1, 1)
			if not useTouchTarget then
				targetX = currentX
			end
		elseif keyDir ~= 0 then
			useTouchTarget = false
			slide = keyDir * effectiveSpeed
			lastMoveDir = keyDir
			moveVelocityDir = keyDir
			currentX = clampPaddleX(currentX + keyDir * effectiveSpeed * dt)
			targetX = currentX
		else
			slide = 0
			currentX = clampPaddleX(currentX) -- the reach changes with the length of the shield
			local diff = clampPaddleX(targetX) - currentX
			local maxStep = effectiveSpeed * (if useTouchTarget then 1.5 else 2.2) * dt
			if math.abs(diff) <= maxStep then
				currentX += diff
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

	-- 3. Lock local avatar along bottom rail with strafe lean and stun wobble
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
		hrp.CFrame = lookCF * leanCF * stunCF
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
