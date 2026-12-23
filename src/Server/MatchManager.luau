--!strict
-- Manages Lobby Queue Pad, QuickStartSolo, Hero 3D Weapon Props (Santoryu/Infinity/SunGod),
-- Energy Shield Paddles, BreakoutEngine + BossAI lifecycle, 10Hz GameStateUpdate, and Rewards.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local BreakoutEngine = require(script.Parent:WaitForChild("BreakoutEngine"))
local BossAI = require(script.Parent:WaitForChild("BossAI"))

local MatchManager = {}

local STATE_BROADCAST_INTERVAL = 0.1
local END_SCREEN_DURATION = 4.0

local playerDataManager: any = nil
local initialized = false

local matchState: "Lobby" | "Playing" | "Victory" | "Defeat" = "Lobby"
local queue: { Player } = {}
local queueCountdown: number = 0
local queueTimerActive = false

local activePlayers: { [Player]: any } = {}
local currentEngine: any = nil
local currentBossAI: any = nil
local lastOutcomeCoins: { [number]: number } = {}

local function getEffectsFolder(): Folder
	local world = Workspace:FindFirstChild("World")
	if not world then
		world = Instance.new("Folder")
		world.Name = "World"
		world.Parent = Workspace
	end
	local arena = world:FindFirstChild("Arena")
	if not arena then
		arena = Instance.new("Folder")
		arena.Name = "Arena"
		arena.Parent = world
	end
	local effects = arena:FindFirstChild("Effects")
	if effects and effects:IsA("Folder") then
		return effects
	end
	local folder = Instance.new("Folder")
	folder.Name = "Effects"
	folder.Parent = arena
	return folder
end

local function makePropPart(name: string, size: Vector3, color: Color3, material: Enum.Material, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = material
	part.Anchored = false
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function weldPartTo(part: BasePart, anchor: BasePart, offset: CFrame)
	part.CFrame = anchor.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = anchor
	weld.Part1 = part
	weld.Parent = part
end

local function buildKatanaOnto(model: Model, anchor: BasePart, rootOffset: CFrame, hiltColor: Color3, bladeColor: Color3, edgeColor: Color3, namePrefix: string)
	local hilt = makePropPart(namePrefix .. "_Hilt", Vector3.new(0.26, 0.26, 1.15), hiltColor, Enum.Material.Plastic, model)
	weldPartTo(hilt, anchor, rootOffset * CFrame.new(0, 0, 0.25))

	local tsuba = makePropPart(namePrefix .. "_Tsuba", Vector3.new(0.55, 0.55, 0.14), Color3.fromRGB(235, 190, 65), Enum.Material.Metal, model)
	weldPartTo(tsuba, anchor, rootOffset * CFrame.new(0, 0, -0.35))

	local blade = makePropPart(namePrefix .. "_Blade", Vector3.new(0.14, 0.28, 3.6), bladeColor, Enum.Material.Metal, model)
	weldPartTo(blade, anchor, rootOffset * CFrame.new(0, 0, -2.2))

	local edge = makePropPart(namePrefix .. "_Edge", Vector3.new(0.08, 0.12, 3.55), edgeColor, Enum.Material.Neon, model)
	weldPartTo(edge, anchor, rootOffset * CFrame.new(0, -0.14, -2.2))
end

local function attachHeroWeapons(player: Player, hero: any): Model?
	local char = player.Character
	if not char then
		return nil
	end

	local existing = char:FindFirstChild("HeroWeaponProps")
	if existing then
		existing:Destroy()
	end

	local rightHand = (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")) :: BasePart?
	local leftHand = (char:FindFirstChild("LeftHand") or char:FindFirstChild("Left Arm")) :: BasePart?
	local head = char:FindFirstChild("Head") :: BasePart?
	local torso = (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")) :: BasePart?

	local model = Instance.new("Model")
	model.Name = "HeroWeaponProps"
	model.Parent = char

	local weaponType = hero and hero.WeaponType or "ThreeKatanas"

	if weaponType == "ThreeKatanas" then
		-- Zoro 3-Sword Style: Right hand, Left hand, AND Mouth katana
		if rightHand and rightHand:IsA("BasePart") then
			buildKatanaOnto(
				model,
				rightHand,
				CFrame.new(0, -0.35, -0.2) * CFrame.Angles(math.rad(-10), math.rad(-12), 0),
				Color3.fromRGB(22, 95, 50),
				Color3.fromRGB(215, 225, 235),
				Color3.fromRGB(45, 235, 120),
				"RightKatana"
			)
		end
		if leftHand and leftHand:IsA("BasePart") then
			buildKatanaOnto(
				model,
				leftHand,
				CFrame.new(0, -0.35, -0.2) * CFrame.Angles(math.rad(-10), math.rad(12), 0),
				Color3.fromRGB(95, 25, 45),
				Color3.fromRGB(210, 220, 230),
				Color3.fromRGB(60, 255, 165),
				"LeftKatana"
			)
		end
		if head and head:IsA("BasePart") then
			buildKatanaOnto(
				model,
				head,
				CFrame.new(0.25, -0.32, -0.62) * CFrame.Angles(0, math.rad(90), 0),
				Color3.fromRGB(245, 245, 250),
				Color3.fromRGB(235, 242, 250),
				Color3.fromRGB(165, 255, 210),
				"MouthKatana"
			)
		end
	elseif weaponType == "CursedOrbs" then
		-- Gojo Limitless: Orbiting Blue (left) & Red (right) Cursed Energy spheres
		if torso and torso:IsA("BasePart") then
			local blueOrb = makePropPart("LapseBlueOrb", Vector3.new(1.5, 1.5, 1.5), Color3.fromRGB(55, 165, 255), Enum.Material.Neon, model)
			blueOrb.Shape = Enum.PartType.Ball
			weldPartTo(blueOrb, torso, CFrame.new(-2.4, 1.2, -0.5))
			local blueLight = Instance.new("PointLight")
			blueLight.Color = Color3.fromRGB(55, 165, 255)
			blueLight.Range = 14
			blueLight.Brightness = 2.2
			blueLight.Parent = blueOrb

			local redOrb = makePropPart("ReversalRedOrb", Vector3.new(1.5, 1.5, 1.5), Color3.fromRGB(255, 55, 65), Enum.Material.Neon, model)
			redOrb.Shape = Enum.PartType.Ball
			weldPartTo(redOrb, torso, CFrame.new(2.4, 1.2, -0.5))
			local redLight = Instance.new("PointLight")
			redLight.Color = Color3.fromRGB(255, 55, 65)
			redLight.Range = 14
			redLight.Brightness = 2.2
			redLight.Parent = redOrb
		end
	elseif weaponType == "Gear5Clouds" then
		-- Luffy Gear 5 Sun God: White Neon floating hagoromo cloud scarf ring around shoulders/back + white aura light
		if torso and torso:IsA("BasePart") then
			local cloudOffsets = {
				{ pos = Vector3.new(-2.0, 0.8, 0.2), size = 1.15 },
				{ pos = Vector3.new(-1.8, 1.7, 0.7), size = 1.35 },
				{ pos = Vector3.new(-0.9, 2.35, 1.05), size = 1.45 },
				{ pos = Vector3.new(0.0, 2.55, 1.15), size = 1.55 },
				{ pos = Vector3.new(0.9, 2.35, 1.05), size = 1.45 },
				{ pos = Vector3.new(1.8, 1.7, 0.7), size = 1.35 },
				{ pos = Vector3.new(2.0, 0.8, 0.2), size = 1.15 },
				{ pos = Vector3.new(-1.5, 0.2, -0.45), size = 0.95 },
				{ pos = Vector3.new(1.5, 0.2, -0.45), size = 0.95 },
			}
			for idx, c in ipairs(cloudOffsets) do
				local puff = makePropPart("Gear5Cloud_" .. tostring(idx), Vector3.new(c.size, c.size, c.size), Color3.fromRGB(245, 248, 255), Enum.Material.Neon, model)
				puff.Shape = Enum.PartType.Ball
				puff.Transparency = 0.08
				weldPartTo(puff, torso, CFrame.new(c.pos))
				if idx == 4 then
					local auraLight = Instance.new("PointLight")
					auraLight.Color = Color3.fromRGB(255, 245, 210)
					auraLight.Range = 18
					auraLight.Brightness = 2.6
					auraLight.Parent = puff
				end
			end
		end
	end

	return model
end

local function createEnergyPaddle(player: Player, hero: any, style: any, x: number): BasePart
	local effectsFolder = getEffectsFolder()
	local origin = GameConfig.ARENA_ORIGIN
	local color = (hero and hero.Color) or (style and style.Color) or Color3.fromRGB(50, 210, 255)

	local paddle = Instance.new("Part")
	paddle.Name = "EnergyPaddle_" .. tostring(player.UserId)
	paddle.Size = Vector3.new(GameConfig.PADDLE_WIDTH, GameConfig.PADDLE_HEIGHT, GameConfig.PADDLE_DEPTH)
	paddle.Anchored = true
	paddle.CanCollide = false
	paddle.CanTouch = false
	paddle.CanQuery = false
	paddle.Material = Enum.Material.Neon
	paddle.Color = color
	paddle.Transparency = 0.15
	paddle.CFrame = CFrame.new(origin.X + x, origin.Y + 1.4, origin.Z + GameConfig.PADDLE_Z - 1.2)
	paddle.Parent = effectsFolder

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 16
	light.Brightness = 2.0
	light.Parent = paddle

	return paddle
end

local function teleportCharacter(player: Player, targetCFrame: CFrame)
	local char = player.Character
	if not char then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.AssemblyAngularVelocity = Vector3.zero
		hrp.CFrame = targetCFrame
	end
end

local function teleportToLobby(player: Player)
	local lobbyOrigin = GameConfig.LOBBY_ORIGIN
	local offsetX = math.random(-6, 6)
	local offsetZ = math.random(-6, 6)
	teleportCharacter(player, CFrame.new(lobbyOrigin.X + offsetX, lobbyOrigin.Y + 5, lobbyOrigin.Z + offsetZ))
end

local function addPlayerToMatch(player: Player, slotIndex: number, totalSlots: number)
	if activePlayers[player] then
		return
	end

	local style = playerDataManager and playerDataManager.GetEquippedStyle(player)
		or GameConfig.GachaPool.ById[GameConfig.GachaPool.StarterId]
	local hero = playerDataManager and playerDataManager.GetEquippedHero(player)
		or GameConfig.HeroById[GameConfig.STARTER_HERO]

	local spacing = 12
	local startX = -((totalSlots - 1) * spacing) * 0.5
	local initialX = math.clamp(startX + (slotIndex - 1) * spacing, GameConfig.PADDLE_MIN_X, GameConfig.PADDLE_MAX_X)

	local paddlePart = createEnergyPaddle(player, hero, style, initialX)

	local origin = GameConfig.ARENA_ORIGIN
	local spawnPos = Vector3.new(origin.X + initialX, origin.Y + 3.2, origin.Z + GameConfig.PADDLE_Z + 1.5)
	local lookAtBoss = Vector3.new(origin.X + initialX, origin.Y + 3.2, origin.Z + GameConfig.BOSS_Z)
	teleportCharacter(player, CFrame.lookAt(spawnPos, lookAtBoss))

	local weaponModel = attachHeroWeapons(player, hero)

	activePlayers[player] = {
		player = player,
		x = initialX,
		z = GameConfig.PADDLE_Z,
		width = GameConfig.PADDLE_WIDTH,
		depth = GameConfig.PADDLE_DEPTH,
		energy = 0,
		isDashing = false,
		dashIFramesUntil = 0,
		dashCooldownUntil = 0,
		slowUntil = 0,
		stunUntil = 0,
		style = style,
		heroId = hero.Id,
		hero = hero,
		paddlePart = paddlePart,
		weaponModel = weaponModel,
	}
end

local function removePlayerFromQueue(player: Player)
	local idx = table.find(queue, player)
	if idx then
		table.remove(queue, idx)
	end
	if #queue == 0 then
		queueTimerActive = false
		queueCountdown = 0
	end
end

local function cleanupMatchObjects()
	if currentBossAI then
		currentBossAI:Stop()
		currentBossAI = nil
	end
	if currentEngine then
		currentEngine:Stop()
		currentEngine = nil
	end
	for _, pState in pairs(activePlayers) do
		if pState.paddlePart then
			pState.paddlePart:Destroy()
			pState.paddlePart = nil
		end
		if pState.weaponModel then
			pState.weaponModel:Destroy()
			pState.weaponModel = nil
		end
	end
end

local function endMatch(victory: boolean)
	if matchState ~= "Playing" then
		return
	end

	matchState = victory and "Victory" or "Defeat"
	local bossCfg = GameConfig.Boss.ShadowShogun
	local reward = victory and bossCfg.RewardCoinsWin or bossCfg.RewardCoinsLoss

	table.clear(lastOutcomeCoins)
	local finishedPlayers: { Player } = {}

	for player, _ in pairs(activePlayers) do
		table.insert(finishedPlayers, player)
		if player.Parent == Players and playerDataManager then
			playerDataManager.AddCoins(player, reward)
			lastOutcomeCoins[player.UserId] = reward
		end
	end

	cleanupMatchObjects()
	MatchManager.BroadcastState()

	task.delay(END_SCREEN_DURATION, function()
		table.clear(activePlayers)
		table.clear(lastOutcomeCoins)
		matchState = "Lobby"

		for _, player in ipairs(finishedPlayers) do
			if player.Parent == Players then
				teleportToLobby(player)
			end
		end

		MatchManager.BroadcastState()
	end)
end

local function startMatch(squad: { Player })
	if matchState ~= "Lobby" or #squad == 0 then
		return
	end

	local validSquad: { Player } = {}
	for _, p in ipairs(squad) do
		if p.Parent == Players and table.find(validSquad, p) == nil then
			table.insert(validSquad, p)
		end
	end
	if #validSquad == 0 then
		return
	end

	table.clear(queue)
	queueTimerActive = false
	queueCountdown = 0
	table.clear(activePlayers)
	table.clear(lastOutcomeCoins)

	matchState = "Playing"

	for i, player in ipairs(validSquad) do
		addPlayerToMatch(player, i, #validSquad)
	end

	currentEngine = BreakoutEngine.new(activePlayers, {
		onBossDamaged = function(damage: number, attacker: Player?, hitPos: Vector3)
			if currentBossAI then
				currentBossAI:TakeDamage(damage, attacker, hitPos)
			end
		end,
		onDefeat = function()
			endMatch(false)
		end,
	})

	currentBossAI = BossAI.new(currentEngine, activePlayers, {
		onBossDefeated = function()
			endMatch(true)
		end,
	})

	currentEngine:Start()
	currentBossAI:Start()
	MatchManager.BroadcastState()
end

local function startQueueCountdown()
	if queueTimerActive then
		return
	end
	queueTimerActive = true
	queueCountdown = GameConfig.QUEUE_COUNTDOWN

	task.spawn(function()
		while queueTimerActive and #queue > 0 and matchState == "Lobby" do
			if queueCountdown <= 0 then
				local squadCopy = table.clone(queue)
				startMatch(squadCopy)
				break
			end
			task.wait(1)
			if queueTimerActive and #queue > 0 and matchState == "Lobby" then
				queueCountdown = math.max(0, queueCountdown - 1)
			end
		end
		queueTimerActive = false
	end)
end

local function joinQueue(player: Player)
	if matchState ~= "Lobby" then
		return
	end
	if table.find(queue, player) ~= nil then
		return
	end
	if #queue >= GameConfig.QUEUE_MAX_PLAYERS then
		return
	end

	table.insert(queue, player)
	startQueueCountdown()
	MatchManager.BroadcastState()
end

function MatchManager.BroadcastState()
	local stateRemote = Remotes.GameStateUpdate :: RemoteEvent
	local now = os.clock()
	local bossCfg = GameConfig.Boss.ShadowShogun

	local bossHP = currentBossAI and currentBossAI.hp or bossCfg.MaxHP
	local bossMaxHP = currentBossAI and currentBossAI.maxHP or bossCfg.MaxHP
	local phase = currentBossAI and currentBossAI.phase or 1
	local hearts = currentEngine and currentEngine.hearts or GameConfig.TEAM_MAX_HEARTS
	local maxHearts = currentEngine and currentEngine.maxHearts or GameConfig.TEAM_MAX_HEARTS
	local combo = currentEngine and currentEngine.combo or 0
	local teamGauge = currentEngine and currentEngine.teamGauge or 0

	local perPlayerSummary: { [number]: any } = {}
	for p, pState in pairs(activePlayers) do
		perPlayerSummary[p.UserId] = {
			Name = p.Name,
			HeroId = pState.heroId,
			Energy = math.floor(pState.energy),
			DashCD = math.max(0, pState.dashCooldownUntil - now),
			IsStunned = now < pState.stunUntil,
			X = pState.x,
		}
	end

	for _, player in ipairs(Players:GetPlayers()) do
		local pState = activePlayers[player]
		if pState then
			stateRemote:FireClient(player, {
				State = matchState,
				HeroId = pState.heroId,
				BossName = bossCfg.Name,
				BossHP = bossHP,
				BossMaxHP = bossMaxHP,
				Phase = phase,
				Hearts = hearts,
				MaxHearts = maxHearts,
				Combo = combo,
				TeamGauge = math.floor(teamGauge),
				TeamGaugeMax = GameConfig.TEAM_SYNC_MAX,
				Energy = math.floor(pState.energy),
				EnergyMax = GameConfig.ENERGY_MAX,
				DashCooldown = math.max(0, pState.dashCooldownUntil - now),
				DashMaxCooldown = GameConfig.DASH_COOLDOWN,
				IsSlowed = now < pState.slowUntil,
				IsStunned = now < pState.stunUntil,
				CoinsAwarded = lastOutcomeCoins[player.UserId] or 0,
				Players = perPlayerSummary,
			})
		else
			local isQueued = table.find(queue, player) ~= nil
			local equippedHero = playerDataManager and playerDataManager.GetEquippedHero(player)
			stateRemote:FireClient(player, {
				State = isQueued and "Queue" or "Lobby",
				HeroId = equippedHero and equippedHero.Id or GameConfig.STARTER_HERO,
				QueueCount = #queue,
				QueueMax = GameConfig.QUEUE_MAX_PLAYERS,
				QueueCountdown = queueCountdown,
				MatchInProgress = matchState == "Playing",
			})
		end
	end
end

local function hookQueuePad()
	task.spawn(function()
		local world = Workspace:WaitForChild("World", 15)
		if not world then
			return
		end
		local lobby = world:WaitForChild("Lobby", 15)
		if not lobby then
			return
		end
		local queuePad = lobby:WaitForChild("QueuePad", 15)
		if not queuePad then
			return
		end

		local padPart: BasePart? = nil
		if queuePad:IsA("BasePart") then
			padPart = queuePad
		elseif queuePad:IsA("Model") then
			padPart = queuePad.PrimaryPart or queuePad:FindFirstChildWhichIsA("BasePart")
		end

		if not padPart then
			return
		end

		padPart.Touched:Connect(function(hit: BasePart)
			local char = hit.Parent
			if not char then
				return
			end
			local player = Players:GetPlayerFromCharacter(char)
			if player then
				joinQueue(player)
			end
		end)
	end)
end

function MatchManager.Init(pdm: any)
	if initialized then
		return
	end
	initialized = true
	playerDataManager = pdm

	hookQueuePad()

	local quickStartRemote = Remotes.QuickStartSolo :: RemoteEvent
	quickStartRemote.OnServerEvent:Connect(function(player: Player)
		if matchState == "Lobby" then
			startMatch({ player })
		elseif matchState == "Playing" then
			local count = 0
			for _ in pairs(activePlayers) do
				count += 1
			end
			if count < GameConfig.QUEUE_MAX_PLAYERS and not activePlayers[player] then
				addPlayerToMatch(player, count + 1, count + 1)
				MatchManager.BroadcastState()
			end
		end
	end)

	local leaveQueueRemote = Remotes.LeaveQueue :: RemoteEvent
	leaveQueueRemote.OnServerEvent:Connect(function(player: Player)
		removePlayerFromQueue(player)
		MatchManager.BroadcastState()
	end)

	local paddleInputRemote = Remotes.PaddleInput :: RemoteEvent
	paddleInputRemote.OnServerEvent:Connect(function(player: Player, targetX: any, isDashing: any)
		if matchState ~= "Playing" then
			return
		end
		local pState = activePlayers[player]
		if not pState then
			return
		end
		if type(targetX) ~= "number" or targetX ~= targetX then
			return
		end

		local now = os.clock()
		-- Block paddle movement while stunned by Boss attack or during R Cutscene freeze
		if now < pState.stunUntil then
			pState.isDashing = false
			return
		end
		if currentEngine and currentEngine:IsFrozen() then
			return
		end

		local clampedX = math.clamp(targetX, GameConfig.PADDLE_MIN_X, GameConfig.PADDLE_MAX_X)

		if now < pState.slowUntil then
			local maxDelta = 1.0
			local delta = math.clamp(clampedX - pState.x, -maxDelta, maxDelta)
			pState.x = math.clamp(pState.x + delta, GameConfig.PADDLE_MIN_X, GameConfig.PADDLE_MAX_X)
		else
			pState.x = clampedX
		end

		if type(isDashing) == "boolean" then
			pState.isDashing = isDashing and (now < pState.dashIFramesUntil)
		end

		if pState.paddlePart then
			local origin = GameConfig.ARENA_ORIGIN
			pState.paddlePart.CFrame = CFrame.new(origin.X + pState.x, origin.Y + 1.4, origin.Z + GameConfig.PADDLE_Z - 1.2)
		end
	end)

	local triggerDashRemote = Remotes.TriggerDash :: RemoteEvent
	triggerDashRemote.OnServerEvent:Connect(function(player: Player)
		if matchState ~= "Playing" then
			return
		end
		local pState = activePlayers[player]
		if not pState then
			return
		end

		local now = os.clock()
		if now < pState.stunUntil or now < pState.dashCooldownUntil then
			return
		end
		if currentEngine and currentEngine:IsFrozen() then
			return
		end

		pState.dashCooldownUntil = now + GameConfig.DASH_COOLDOWN
		pState.dashIFramesUntil = now + GameConfig.DASH_IFRAMES
		pState.isDashing = true

		local origin = GameConfig.ARENA_ORIGIN
		local vfxEvent = Remotes.VFXEvent :: RemoteEvent
		vfxEvent:FireAllClients("Dash", {
			Position = Vector3.new(origin.X + pState.x, origin.Y + 2, origin.Z + GameConfig.PADDLE_Z),
			HeroId = pState.heroId,
			Color = pState.hero and pState.hero.Color or nil,
			PlayerName = player.Name,
		})
	end)

	local triggerUltRemote = Remotes.TriggerUltimate :: RemoteEvent
	triggerUltRemote.OnServerEvent:Connect(function(player: Player, skillKeyOrId: any)
		if matchState ~= "Playing" or not currentEngine then
			return
		end
		if type(skillKeyOrId) ~= "string" then
			return
		end
		currentEngine:TriggerUltimate(player, skillKeyOrId)
	end)

	local triggerSyncRemote = Remotes.TriggerTeamSync :: RemoteEvent
	triggerSyncRemote.OnServerEvent:Connect(function(player: Player)
		if matchState ~= "Playing" or not currentEngine then
			return
		end
		currentEngine:TriggerTeamSync(player)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		removePlayerFromQueue(player)
		local pState = activePlayers[player]
		if pState then
			if pState.paddlePart then
				pState.paddlePart:Destroy()
			end
			if pState.weaponModel then
				pState.weaponModel:Destroy()
			end
			activePlayers[player] = nil

			if matchState == "Playing" then
				local remaining = 0
				for _ in pairs(activePlayers) do
					remaining += 1
				end
				if remaining == 0 then
					cleanupMatchObjects()
					matchState = "Lobby"
				end
			end
		end
	end)

	local accum = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accum += dt
		if accum >= STATE_BROADCAST_INTERVAL then
			accum = 0
			MatchManager.BroadcastState()
		end
	end)
end

return MatchManager
