--!strict
-- Runs the lobby's gathering circles, QuickStartSolo, hero props on avatars,
-- Energy Shield Paddles, BreakoutEngine + BossAI lifecycle, 10Hz GameStateUpdate, and Rewards.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Kit = ReplicatedStorage:WaitForChild("Kit")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local Daily = require(Shared:WaitForChild("Daily"))
local Stages = require(Shared:WaitForChild("Stages"))
local TeamRules = require(Shared:WaitForChild("TeamRules"))

local HeroPowers = require(Shared:WaitForChild("HeroPowers"))
local BreakoutEngine = require(script.Parent:WaitForChild("BreakoutEngine"))
local FusionSpecials = require(script.Parent:WaitForChild("FusionSpecials"))
local MatchStats = require(script.Parent:WaitForChild("MatchStats"))
local BOSSES: { [string]: any } = { -- by Stages.Boss
	ShadowShogun = require(script.Parent:WaitForChild("BossAI")),
	Shirogane = require(script.Parent:WaitForChild("Shirogane")),
	Verdan = require(script.Parent:WaitForChild("Verdan")),
}
local Leaderboard = require(script.Parent:WaitForChild("Leaderboard"))
local PartyCircles = require(script.Parent:WaitForChild("PartyCircles"))
local RaidServers = require(script.Parent:WaitForChild("RaidServers"))

local MatchManager = {}

local STATE_BROADCAST_INTERVAL = 0.1
local END_SCREEN_DURATION = 4.0
local TEAM_END_SCREEN_DURATION = 8.0 -- there is a table to read

-- Anti-cheat & rate-limit constants
local PADDLE_RATE_HZ = 75
local PADDLE_RATE_BURST = 8
local PADDLE_PACE = 1.6 -- times rules.PaddleSpeed a shield may go for long: dragging with a finger is x1.5, keys are x1
local PADDLE_BURST = 0.35 -- seconds of that saved up at most, for packets that arrive late and together
local VALID_SKILL_SLOTS: { [string]: boolean } = { Q = true, E = true, R = true }
local VALID_FUSION_VOTES: { [string]: boolean } = { Heart = true, Energy = true }

type RateBucket = { tokens: number, lastAt: number }
local paddleRateBuckets: { [Player]: RateBucket } = {}
local remoteCooldowns: { [Player]: { [string]: number } } = {}

local function isFiniteNumber(v: any): boolean
	return type(v) == "number" and v == v and math.abs(v) ~= math.huge
end

local function isIntInRange(v: any, minVal: number, maxVal: number): boolean
	return isFiniteNumber(v) and v == math.floor(v) and v >= minVal and v <= maxVal
end

local function allowPaddleInput(player: Player, nowClock: number): boolean
	local bucket = paddleRateBuckets[player]
	if not bucket then
		paddleRateBuckets[player] = { tokens = PADDLE_RATE_BURST - 1, lastAt = nowClock }
		return true
	end
	local dt = math.max(0, nowClock - bucket.lastAt)
	bucket.lastAt = nowClock
	bucket.tokens = math.min(PADDLE_RATE_BURST, bucket.tokens + dt * PADDLE_RATE_HZ)
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

local function allowRemote(player: Player, action: string, minInterval: number): boolean
	local nowClock = os.clock()
	local map = remoteCooldowns[player]
	if not map then
		map = {}
		remoteCooldowns[player] = map
	end
	local last = map[action]
	if last and (nowClock - last) < minInterval then
		return false
	end
	map[action] = nowClock
	return true
end

local playerDataManager: any = nil
local initialized = false

local matchState: "Lobby" | "Playing" | "Victory" | "Defeat" = "Lobby"
local stats = MatchStats.new()
local results: { MatchStats.Row }? = nil -- a team's table, while its end screen is up
local circles = PartyCircles.new(GameConfig.PARTY_CIRCLES)
local CIRCLE_POLL = 0.2
local BODIES = "PlayerBodies" -- characters walk through each other: nobody is flung about or pushed out of a circle

-- A server is a lobby, or the private arena of the one team that was sent to it.
local ARRIVE_WAIT = 30 -- seconds the first to arrive waits for the rest
local HOME_TRIES = 5
local raid: { ticket: RaidServers.Ticket, waitUntil: number, started: boolean }? = nil
local travelling: { [Player]: string } = {} -- on their way out: "Raid" or "Home"

local endless: { [Player]: boolean } = {} -- testing only: energy and the fusion gauge stay full
local helped = false -- somebody used that in the running match, so it scores nothing
local activePlayers: { [Player]: any } = {}
local spectators: { [Player]: boolean } = {} -- in the lobby, looking on at the running match because they asked to
local currentEngine: any = nil
local currentBossAI: any = nil
local rules = TeamRules.For(1) -- of the running match, fixed when it starts
local earned: { [Player]: any } = {} -- what the last match paid, see PlayerDataManager.FinishMatch
local outcome: { score: number, dealt: number, best: { [Player]: boolean } }? = nil -- while the end screen is up

-- Match time (see MatchClock). Keeps its last value on the end screen, when the engine is already gone.
local lastMatchNow = 0
local function matchNow(): number
	if currentEngine then
		lastMatchNow = currentEngine.clock:Now()
	end
	return lastMatchNow
end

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

-- Weld a kit mesh onto a body part. `offset` is the pose of the model's own origin (front = -Z).
local function wear(name: string, model: Model, anchor: BasePart?, offset: CFrame, scale: number)
	if not anchor then
		return
	end
	local src = Kit:WaitForChild(name) :: BasePart
	local p = src:Clone()
	p.Anchored, p.CanCollide, p.Massless = false, false, true
	p.Size = src.Size * scale
	p.CFrame = anchor.CFrame * offset * CFrame.new((src:GetAttribute("C") :: Vector3) * scale) * CFrame.Angles(0, math.pi, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = anchor, p
	weld.Parent = p
	p.Parent = model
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
	local torso = (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")) :: BasePart?

	local model = Instance.new("Model")
	model.Name = "HeroWeaponProps"
	model.Parent = char
	if hero.Id == "TriplePirate" then
		wear("Katana_Red", model, rightHand, CFrame.new(0, -0.2, -0.1) * CFrame.Angles(math.rad(20), math.rad(-12), 0), 1.15)
		wear("Katana_Green", model, leftHand, CFrame.new(0, -0.2, -0.1) * CFrame.Angles(math.rad(20), math.rad(12), 0), 1.15)
		wear("Katana_White", model, head, CFrame.new(0, -0.3, -0.62) * CFrame.Angles(0, math.rad(-90), 0), 1.0)
	elseif hero.Id == "RubberCaptain" then
		wear("Sun5_Cloud", model, torso, CFrame.new(0, 0.3, 0), 1.0)
	else
		for _, o in { { "LeftHand", Color3.fromRGB(47, 140, 255), leftHand }, { "RightHand", Color3.fromRGB(255, 42, 60), rightHand } } do
			local hand = o[3] :: BasePart?
			if hand then
				local a = Instance.new("Attachment")
				a.Name = "TechniqueGlow"
				a.Parent = hand
				local e = Instance.new("ParticleEmitter")
				e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				e.Color = ColorSequence.new(o[2] :: Color3)
				e.LightEmission, e.Rate, e.Lifetime, e.Speed = 1, 26, NumberRange.new(0.3, 0.6), NumberRange.new(0.5, 1.5)
				e.Size = NumberSequence.new(0.9, 0)
				e.SpreadAngle = Vector2.new(180, 180)
				e.Parent = a
				-- lives with the props model so match cleanup removes it
				model.Destroying:Connect(function()
					a:Destroy()
				end)
			end
		end
	end
	return model
end

local PADDLE_FLIP = CFrame.Angles(0, math.pi, 0)
local function createEnergyPaddle(player: Player, hero: any, style: any, x: number, seat: number): BasePart
	local origin = GameConfig.ARENA_ORIGIN
	local color = (hero and hero.Color) or (style and style.Color) or Color3.fromRGB(50, 210, 255)
	if rules.Team then
		color = TeamRules.Seats[seat].Color
	end
	local stretch = Vector3.new(rules.PaddleWidth / GameConfig.PADDLE_WIDTH, 1, 1) -- the mesh is modelled PADDLE_WIDTH wide

	local src = Kit:WaitForChild("ShieldBar") :: BasePart
	local paddle = src:Clone()
	paddle.Name = "EnergyPaddle_" .. tostring(player.UserId)
	paddle.Anchored = true
	paddle.CanCollide = false
	paddle.CanTouch = false
	paddle.CanQuery = false
	paddle.Size = src.Size * stretch
	paddle:SetAttribute("Seat", seat)
	paddle.CFrame = CFrame.new(origin.X + x, origin.Y + 1.4, origin.Z + GameConfig.PADDLE_Z - 1.2) * PADDLE_FLIP

	local glowSrc = Kit:WaitForChild("ShieldBar_Glow") :: BasePart
	local glow = glowSrc:Clone()
	glow.Name = "Glow"
	glow.Color = color
	glow.Size = glowSrc.Size * stretch
	glow.Anchored, glow.CanCollide, glow.CanTouch, glow.CanQuery, glow.Massless = false, false, false, false, true
	glow.CFrame = paddle.CFrame * PADDLE_FLIP * CFrame.new(((glowSrc:GetAttribute("C") :: Vector3) - (src:GetAttribute("C") :: Vector3)) * stretch) * PADDLE_FLIP
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = paddle, glow
	weld.Parent = glow
	glow.Parent = paddle

	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 16
	light.Brightness = 1.6
	light.Parent = paddle
	paddle.Parent = getEffectsFolder()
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

-- A team comes back beside the circle it left from, one step outside so that no new countdown starts.
local function besideCircle(at: Vector3, slot: number): CFrame
	local spot = at + Vector3.new((slot - 2.5) * 3.5, 4, PartyCircles.RADIUS + 4)
	return CFrame.lookAt(spot, Vector3.new(spot.X, spot.Y, at.Z))
end

local function teleportToLobby(player: Player, pState: any?)
	if pState and pState.circleAt then
		teleportCharacter(player, besideCircle(pState.circleAt, pState.seat))
		return
	end
	local lobbyOrigin = GameConfig.LOBBY_ORIGIN
	local offsetX = math.random(-6, 6)
	local offsetZ = math.random(-4, 6)
	teleportCharacter(player, CFrame.new(lobbyOrigin.X + offsetX, lobbyOrigin.Y + 5, lobbyOrigin.Z + offsetZ))
end

-- How far the middle of somebody's shield can go: a shortened one still covers the corners.
local function reachOf(pState: any): number
	return TeamRules.EDGE_X - pState.width / 2
end

-- What a spectator's client keeps loaded: the arena, 900 studs from where they stand.
local function spectateFocus(): BasePart
	local arena = getEffectsFolder().Parent :: Instance
	local p = arena:FindFirstChild("SpectateFocus")
	if p and p:IsA("BasePart") then
		return p
	end
	local n = Instance.new("Part")
	n.Name, n.Anchored, n.CanCollide, n.CanTouch, n.CanQuery, n.Transparency = "SpectateFocus", true, false, false, false, 1
	n.Size, n.Position = Vector3.one, GameConfig.ARENA_ORIGIN
	n.Parent = arena
	return n
end
local function setSpectating(player: Player, on: boolean)
	if on == (spectators[player] == true) then
		return
	end
	spectators[player] = on or nil
	if player.Parent == Players then
		player.ReplicationFocus = on and spectateFocus() or nil
	end
end

local function addPlayerToMatch(player: Player, slotIndex: number, totalSlots: number, circleAt: Vector3?)
	if activePlayers[player] then
		return
	end
	setSpectating(player, false)

	local style = playerDataManager and playerDataManager.GetEquippedStyle(player)
		or GameConfig.GachaPool.ById[GameConfig.GachaPool.StarterId]
	local hero = playerDataManager and playerDataManager.GetEquippedHero(player)
		or GameConfig.HeroById[GameConfig.STARTER_HERO]

	local spacing = 12
	local startX = -((totalSlots - 1) * spacing) * 0.5
	local initialX = math.clamp(startX + (slotIndex - 1) * spacing, -rules.ReachX, rules.ReachX)

	local paddlePart = createEnergyPaddle(player, hero, style, initialX, slotIndex)

	local origin = GameConfig.ARENA_ORIGIN
	local spawnPos = Vector3.new(origin.X + initialX, origin.Y + 3.2, origin.Z + GameConfig.PADDLE_Z + 1.5)
	local lookAtBoss = Vector3.new(origin.X + initialX, origin.Y + 3.2, origin.Z + GameConfig.BOSS_Z)
	teleportCharacter(player, CFrame.lookAt(spawnPos, lookAtBoss))

	local weaponModel = attachHeroWeapons(player, hero)

	activePlayers[player] = {
		player = player,
		seat = slotIndex,
		circleAt = circleAt,
		x = initialX,
		z = GameConfig.PADDLE_Z,
		width = rules.PaddleWidth,
		depth = GameConfig.PADDLE_DEPTH,
		energy = 0,
		isDashing = false,
		dashIFramesUntil = 0,
		dashCooldownUntil = 0,
		dashAllowance = 0,
		moveBudget = 0,
		lastInputAt = os.clock(),
		slowUntil = 0,
		stunUntil = 0,
		style = style,
		heroId = hero.Id,
		awakenLevel = playerDataManager and playerDataManager.GetAwakenLevel(player, hero.Id) or 0,
		hero = hero,
		paddlePart = paddlePart,
		weaponModel = weaponModel,
	}
end

local function cleanupMatchObjects()
	for player in table.clone(spectators) do -- nothing left to look at
		setSpectating(player, false)
	end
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

local function notice(player: Player, text: string)
	(Remotes.Notice :: RemoteEvent):FireClient(player, text)
end

-- The raid is over: everybody goes back to a lobby together.
local function goHome(team: { Player }, try: number?)
	local mine = raid
	if not mine or #team == 0 then
		return
	end
	local n = try or 1
	local function stuck(player: Player)
		if player.Parent ~= Players then
			return
		elseif n >= HOME_TRIES then
			player:Kick("Failed to return to lobby. Please rejoin!")
		else
			task.delay(4 * n, goHome, { player }, n + 1)
		end
	end
	for _, p in team do
		travelling[p] = "Home"
	end
	task.spawn(function()
		if not RaidServers.ToLobby(team, mine.ticket, stuck) then
			for _, p in team do
				stuck(p)
			end
		end
	end)
end

local function endMatch(victory: boolean)
	if matchState ~= "Playing" then
		return
	end

	matchState = victory and "Victory" or "Defeat"
	local reward: number, score: number, won: boolean
	if rules.Stage.Step then -- no end: the damage is the score, and the first whole step is as good as a win
		score = currentBossAI and currentBossAI.dealt or 0
		won = score >= rules.Step
		reward = math.floor(rules.Stage.Coins * score / rules.Step + 0.5)
	else
		local bossGone = currentBossAI and 1 - currentBossAI.hp / currentBossAI.maxHP or 0
		score, won = victory and rules.Stage.Score or 0, victory
		reward = victory and rules.Stage.Coins or math.floor(rules.Stage.Coins * Daily.LOSS_SHARE * bossGone + 0.5)
	end
	local dealt = score
	if helped then
		score = 0
	end

	table.clear(earned)
	results = rules.Team and stats:Rows(activePlayers) or nil
	local best: { [Player]: boolean } = {}
	outcome = { score = score, dealt = dealt, best = best }
	local finishedPlayers: { [Player]: any } = {}
	local scored: { Player } = {}

	for player, pState in pairs(activePlayers) do
		finishedPlayers[player] = pState
		if player.Parent == Players and playerDataManager then
			if not helped then
				local did = stats:Of(player)
				-- somebody who left the game running did nothing, and is paid nothing
				local tookPart = did.damage >= rules.Step / rules.Players * Daily.TOOK_PART or did.passes >= 3
				earned[player] = playerDataManager.FinishMatch(player, tookPart and reward or 0, {
					Play = tookPart and 1 or 0, Win = won and tookPart and 1 or 0,
					Damage = math.floor(did.damage), Casts = did.casts, Dodges = did.dodges, Blocks = did.blocks,
				})
			end
			if score > 0 then
				table.insert(scored, player)
				best[player] = playerDataManager.RecordScore(player, score, rules.Team, victory and rules.Stage.Id or 0)
			end
		end
	end

	Leaderboard.Submit(scored, rules.Team, score)
	cleanupMatchObjects()
	MatchManager.BroadcastState()

	task.delay(rules.Team and TEAM_END_SCREEN_DURATION or END_SCREEN_DURATION, function()
		results, outcome = nil, nil
		table.clear(activePlayers)
		table.clear(earned)
		matchState = "Lobby"

		if raid then
			goHome(Players:GetPlayers())
			MatchManager.BroadcastState()
			return
		end
		for player, pState in pairs(finishedPlayers) do
			if player.Parent == Players then
				teleportToLobby(player, pState)
			end
		end

		MatchManager.BroadcastState()
	end)
end

local function setUpMatch(squad: { Player }, stage: number, circleAt: Vector3?)

	local validSquad: { Player } = {}
	for _, p in ipairs(squad) do
		if p.Parent == Players and table.find(validSquad, p) == nil and #validSquad < TeamRules.MAX_PLAYERS then
			table.insert(validSquad, p)
		end
	end
	if #validSquad == 0 then
		return
	end

	table.clear(activePlayers)
	table.clear(earned)

	matchState = "Playing"
	rules = TeamRules.For(#validSquad, stage)
	helped = false
	stats = MatchStats.new()

	for i, player in ipairs(validSquad) do
		addPlayerToMatch(player, i, #validSquad, circleAt)
	end

	currentEngine = BreakoutEngine.new(activePlayers, {
		onBossDamaged = function(damage: number, attacker: Player?, hitPos: Vector3, team: { Player }?)
			local takes = HeroPowers.BossTakes(currentEngine)
			if takes ~= 1 then
				damage = math.floor(damage * takes + 0.5)
			end
			if currentBossAI and currentBossAI.Absorb then
				damage = currentBossAI:Absorb(math.floor(damage))
			end
			if currentBossAI and damage > 0 then
				-- first, because the last blow ends the match inside TakeDamage
				stats:Damage(math.min(math.floor(damage), currentBossAI.hp), team or { attacker })
				currentBossAI:TakeDamage(damage, attacker, hitPos)
			end
		end,
		onPass = function(player: Player, ownerDistance: number)
			stats:Pass(player, ownerDistance)
		end,
		bossHP = function(): number
			-- in what a blow is worth before BossTakes: a fusion holds its last point back by this
			return currentBossAI and math.floor(currentBossAI.hp / HeroPowers.BossTakes(currentEngine)) or math.huge
		end,
		onCount = function(player: Player, what: string)
			stats:Count(player, what)
		end,
		onDefeat = function()
			endMatch(false)
		end,
	}, rules)

	currentEngine.watchers = spectators
	currentBossAI = BOSSES[rules.Stage.Boss].new(currentEngine, activePlayers, {
		onBossDefeated = function()
			endMatch(true)
		end,
		onDodge = function(player: Player)
			stats:Count(player, "dodges")
		end,
	})

	currentEngine:Start()
	currentEngine:FreezeForCutscene(GameConfig.RAID_INTRO)
	currentBossAI:Start()
	MatchManager.BroadcastState()
end

-- One that breaks while it is being set up is taken down again, or nobody could ever play on this server.
local function startMatch(squad: { Player }, stage: number, circleAt: Vector3?)
	if matchState ~= "Lobby" or #squad == 0 then
		return
	end
	local ok, err = pcall(setUpMatch, squad, stage, circleAt)
	if ok then
		return
	end
	warn("[MatchManager] the match could not start: " .. tostring(err))
	local team = {}
	for player in activePlayers do
		table.insert(team, player)
	end
	pcall(cleanupMatchObjects)
	currentEngine, currentBossAI = nil, nil
	table.clear(activePlayers)
	matchState = "Lobby"
	if raid then
		goHome(Players:GetPlayers())
		return
	end
	for _, player in team do
		teleportToLobby(player)
	end
end

-- Without a hero there is nobody to fight as. Says so now and then, and returns false.
local toldAt: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local function hasHero(player: Player): boolean
	if playerDataManager.GetEquippedHero(player) then
		return true
	end
	if os.clock() - (toldAt[player] or -99) > 6 then
		toldAt[player] = os.clock()
		notice(player, "Summon your first hero first — it's FREE! Tap SUMMON below.")
	end
	return false
end

-- Where everybody who could join a circle stands.
local function whereabouts(): { [Player]: Vector3 }
	local where: { [Player]: Vector3 } = {}
	for _, player in Players:GetPlayers() do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and root:IsA("BasePart") and hum and hum.Health > 0 and not activePlayers[player] and not travelling[player] and playerDataManager.IsLoaded(player) then
			if circles:Covers(root.Position) and hasHero(player) then
				where[player] = root.Position
			end
		end
	end
	return where
end

-- Off to a server of their own. If none of them gets there they play right here, as long as the arena is free.
local function sendOff(team: { Player }, stage: number, circle: PartyCircles.Circle?)
	for _, p in team do
		travelling[p] = "Raid"
		setSpectating(p, false)
	end
	local stayers: { Player } = {}
	local function undecided(): boolean
		for _, p in team do
			if p.Parent == Players and not table.find(stayers, p) then
				return true
			end
		end
		return false
	end
	local function stayed(player: Player)
		table.insert(stayers, player)
		if #stayers > 1 then
			return -- the first one is already waiting for news of the others
		end
		while undecided() do
			task.wait(0.2)
		end
		local playHere = #stayers == #team and matchState == "Lobby"
		for _, p in stayers do
			travelling[p] = nil
			if not playHere and p.Parent == Players then
				notice(p, "Failed to enter arena. Please try again!")
			end
		end
		if playHere then
			startMatch(team, stage, circle and circle.at)
		end
	end
	task.spawn(function()
		if not RaidServers.ToRaid(team, circle and circle.id or 0, stage, stayed) then
			for _, p in team do
				task.spawn(stayed, p)
			end
		end
	end)
end

local function stepCircles(dt: number)
	local ready = circles:Step(dt, whereabouts())
	for player in table.clone(spectators) do
		if circles:Of(player) then -- they walked into a circle: their own match comes first
			setSpectating(player, false)
		end
	end
	if ready then
		sendOff(table.clone(ready.members), ready.stage, ready)
	end
end

-- Members of the raid's team who are here and have finished loading, the leader first.
local function arrived(squad: { number }): { Player }
	local here = {}
	for _, id in squad do
		local p = Players:GetPlayerByUserId(id)
		local char = p and p.Character
		if p and char and char:FindFirstChild("HumanoidRootPart") and p.Presence == Enum.PlayerPresence.Connected and playerDataManager.IsLoaded(p) then
			table.insert(here, p)
		end
	end
	return here
end

local function stepRaid(mine: any)
	if mine.started or matchState ~= "Lobby" then
		return
	end
	local here = arrived(mine.ticket.Squad)
	if #here > 0 and (#here >= #mine.ticket.Squad or os.clock() > mine.waitUntil) then
		mine.started = true
		startMatch(here, mine.ticket.Stage)
	end
end

local function greet(player: Player)
	local ticket = RaidServers.TicketOf(player)
	if ticket then
		if not raid then
			raid = { ticket = ticket, waitUntil = os.clock() + ARRIVE_WAIT, started = false }
		elseif raid.started then
			notice(player, "Your squad already started! Returning to lobby...")
			goHome({ player })
		end
		return
	end
	local at = GameConfig.PARTY_CIRCLES[RaidServers.HomeOf(player) or 0]
	if at then -- back from a raid: beside the circle they left from
		local char = player.Character or player.CharacterAdded:Wait()
		char:WaitForChild("HumanoidRootPart", 10)
		task.wait(0.2) -- the spawn has the last word before this
		if not activePlayers[player] then
			teleportCharacter(player, besideCircle(at, math.random(1, 4)))
		end
	end
end

local function circleSummary(): { any }
	local list = {}
	for i, c in circles.circles do
		local names = {}
		for k, p in c.members do
			names[k] = p.DisplayName
		end
		list[i] = { Count = #c.members, Size = c.size, Stage = c.stage, Left = math.ceil(c.left - 0.001), Names = names }
	end
	return list
end

function MatchManager.BroadcastState()
	local stateRemote = Remotes.GameStateUpdate :: RemoteEvent
	local now = matchNow()

	local bossHP = currentBossAI and currentBossAI.hp or rules.BossHP
	local bossMaxHP = currentBossAI and currentBossAI.maxHP or rules.BossHP
	local phase = currentBossAI and currentBossAI.phase or 1
	local noEnd: any = nil -- a boss without an end shows the score and the way to the next step instead
	if rules.Stage.Step then
		local ai = currentBossAI
		local dealt = ai and ai.dealt or outcome and outcome.dealt or 0
		bossHP, bossMaxHP = 0, rules.Step
		noEnd = { Dealt = dealt, Level = dealt // rules.Step, Share = dealt % rules.Step / rules.Step, Shield = ai and ai.shield and ai.shield.HP / ai.shield.Max }
	end
	local hearts = currentEngine and currentEngine.hearts or rules.Hearts
	local maxHearts = rules.Hearts
	local combo = currentEngine and currentEngine.combo or 0
	local teamGauge = currentEngine and currentEngine.teamGauge or 0

	local perPlayerSummary: { [string]: any } = {}
	for p, pState in pairs(activePlayers) do
		local ballAt = currentEngine and currentEngine.pendingBalls[p]
		-- string keys: a table with gaps between number keys does not survive a remote
		perPlayerSummary[tostring(p.UserId)] = {
			Name = p.DisplayName,
			Seat = pState.seat,
			BallIn = ballAt and math.max(0, ballAt - now) or 0, -- seconds until their ball is back, 0 while it is in play
			HeroId = pState.heroId,
			Energy = math.floor(pState.energy),
			DashCD = math.max(0, pState.dashCooldownUntil - now),
			IsStunned = now < pState.stunUntil,
			X = pState.x,
		}
	end

	local upNext = {} -- booked techniques, in the order they will play
	local fusion: any = nil -- the open "press F too" window
	if currentEngine then
		for i, e in currentEngine.queue.list do
			local pState = e.player and activePlayers[e.player]
			upNext[i] = pState and { Seat = pState.seat, HeroId = pState.heroId } or { Fusion = true }
		end
		local f = currentEngine.fusion
		if f.untilT then
			local seats = {}
			for _, p in f.joined do
				local ps = activePlayers[p]
				if ps then
					table.insert(seats, ps.seat)
				end
			end
			fusion = { Left = math.max(0, f.untilT - now), Joined = seats }
		end
	end

	local circleList = circleSummary()
	local frozen = currentEngine ~= nil and currentEngine:IsFrozen()
	local dome = currentEngine and HeroPowers.SurgeonDome(currentEngine)
	local watching: any = nil -- the same for every spectator, and nothing of anybody's own
	if next(spectators) and matchState == "Playing" then
		local scene = frozen and currentEngine.scene or nil
		watching = {
			State = matchState,
			Spectating = true,
			Team = rules.Team,
			Stage = rules.Stage.Id,
			Ice = currentBossAI and currentBossAI.ice,
			BossHP = bossHP,
			BossMaxHP = bossMaxHP,
			Phase = phase,
			Hearts = hearts,
			MaxHearts = maxHearts,
			Combo = combo,
			Endless = noEnd,
			Frozen = frozen,
			Dome = dome,
			Scene = scene and scene.Name and { Name = scene.Name, Color = scene.Color } or nil,
			Players = perPlayerSummary,
		}
	end
	local gathering: any = nil
	if raid and not raid.started then
		gathering = { Here = #arrived(raid.ticket.Squad), Of = #raid.ticket.Squad }
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local pState = activePlayers[player]
		if pState then
			stateRemote:FireClient(player, {
				State = matchState,
				HeroId = pState.heroId,
				Team = rules.Team,
				Seat = pState.seat,
				ReachX = reachOf(pState),
				Ice = currentBossAI and currentBossAI.ice,
				PaddleSpeed = rules.PaddleSpeed,
				Stage = rules.Stage.Id,
				BossHP = bossHP,
				BossMaxHP = bossMaxHP,
				Phase = phase,
				Hearts = hearts,
				MaxHearts = maxHearts,
				Combo = combo,
				Frozen = frozen,
				Dome = dome,
				Heal = currentEngine and HeroPowers.HealGauge(currentEngine),
				TeamGauge = math.floor(teamGauge),
				TeamGaugeMax = GameConfig.TEAM_SYNC_MAX,
				Energy = math.floor(pState.energy),
				EnergyMax = GameConfig.ENERGY_MAX,
				DashCooldown = math.max(0, pState.dashCooldownUntil - now),
				DashMaxCooldown = GameConfig.DASH_COOLDOWN,
				Endless = noEnd,
				Mirror = now < (pState.mirrorUntil or 0),
				Vines = pState.vineUntil ~= nil,
				IsSlowed = now < pState.slowUntil,
				IsStunned = now < pState.stunUntil,
				Earned = earned[player],
				Players = perPlayerSummary,
				UpNext = upNext,
				Fusion = fusion,
				Wish = currentEngine and FusionSpecials.OpenVote(currentEngine, player),
				Results = results,
				Score = outcome and outcome.score,
				NewBest = outcome and outcome.best[player],
				NotCounted = outcome ~= nil and helped,
			})
		elseif watching and spectators[player] then
			stateRemote:FireClient(player, watching)
		else
			local mine = circles:Of(player)
			local equippedHero = playerDataManager.IsLoaded(player) and playerDataManager.GetEquippedHero(player)
			stateRemote:FireClient(player, {
				State = mine and "Queue" or "Lobby",
				HeroId = equippedHero and equippedHero.Id,
				Circles = circleList,
				Circle = mine and mine.id,
				Leads = mine ~= nil and mine.members[1] == player,
				Travelling = travelling[player],
				MatchRunning = matchState == "Playing",
				Gathering = gathering,
			})
		end
	end
end

local function keepApart(player: Player)
	local function part(d: Instance)
		if d:IsA("BasePart") then
			d.CollisionGroup = BODIES
		end
	end
	local function body(char: Model)
		char.DescendantAdded:Connect(part)
		for _, d in char:GetDescendants() do
			part(d)
		end
	end
	player.CharacterAdded:Connect(body)
	if player.Character then
		body(player.Character)
	end
end

function MatchManager.Init(pdm: any)
	if initialized then
		return
	end
	initialized = true
	playerDataManager = pdm
	RaidServers.Init(pdm)
	Leaderboard.Init()
	if not PhysicsService:IsCollisionGroupRegistered(BODIES) then
		PhysicsService:RegisterCollisionGroup(BODIES)
	end
	PhysicsService:CollisionGroupSetCollidable(BODIES, BODIES, false)
	Players.PlayerAdded:Connect(keepApart)
	for _, player in Players:GetPlayers() do
		keepApart(player)
	end
	Players.PlayerAdded:Connect(greet)
	for _, player in Players:GetPlayers() do
		task.spawn(greet, player)
	end

	-- Spoken by the server only. Without a listener, whatever a client sends into them piles up in a queue.
	for _, name in { "GameStateUpdate", "VFXEvent", "BossAttackWarning", "CutsceneEvent", "Notice" } do
		(Remotes[name] :: RemoteEvent).OnServerEvent:Connect(function() end)
	end

	local quickStartRemote = Remotes.QuickStartSolo :: RemoteEvent
	local function mayPlay(player: Player, stage: any): boolean
		return isIntInRange(stage, 1, #Stages.List) and pdm.IsLoaded(player) and Stages.Access(stage, pdm.Cleared(player)) == "Open"
	end
	local function isStandingInOwnCircle(player: Player): boolean
		if activePlayers[player] or travelling[player] then
			return false
		end
		local mine = circles:Of(player)
		if not mine or mine.members[1] ~= player then
			return false
		end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			return false
		end
		return circles:IsStandingIn(mine, root.Position)
	end

	quickStartRemote.OnServerEvent:Connect(function(player: Player, stage: any)
		if not allowRemote(player, "QuickStartSolo", 1.5) then
			return
		end
		if raid or travelling[player] or activePlayers[player] or not mayPlay(player, stage) or not hasHero(player) then
			return
		end
		if matchState == "Lobby" then
			startMatch({ player }, stage) -- no trip needed while this server's arena is free
		else
			sendOff({ player }, stage)
		end
	end)

	;(Remotes.ToggleSpectate :: RemoteEvent).OnServerEvent:Connect(function(player: Player, on: any)
		if type(on) ~= "boolean" or not allowRemote(player, "ToggleSpectate", 0.3) then
			return
		end
		if not on then
			setSpectating(player, false)
		elseif matchState == "Playing" and currentEngine and not activePlayers[player] and not travelling[player] and not circles:Of(player) then
			setSpectating(player, true)
		end
	end)

	;(Remotes.LeaveMatch :: RemoteEvent).OnServerEvent:Connect(function(player: Player)
		if not allowRemote(player, "LeaveMatch", 1.0) then
			return
		end
		local pState = activePlayers[player]
		if matchState ~= "Playing" or not pState then
			return
		end
		if pState.paddlePart then
			pState.paddlePart:Destroy()
		end
		if pState.weaponModel then
			pState.weaponModel:Destroy()
		end
		activePlayers[player] = nil
		endless[player] = nil
		if currentEngine then
			currentEngine:RemovePlayer(player)
		end

		local remaining = 0
		local noticeRemote = Remotes.Notice :: RemoteEvent
		for mate in pairs(activePlayers) do
			remaining += 1
			if mate.Parent == Players then
				noticeRemote:FireClient(mate, player.DisplayName .. " left the match")
			end
		end

		if raid then
			goHome({ player })
		else
			teleportToLobby(player, pState)
			local stateRemote = Remotes.GameStateUpdate :: RemoteEvent
			stateRemote:FireClient(player, {
				State = "Lobby",
				MatchRunning = remaining > 0,
			})
		end

		if remaining == 0 then
			cleanupMatchObjects()
			matchState = "Lobby"
			results, outcome = nil, nil
			table.clear(earned)
			if raid then
				goHome(Players:GetPlayers())
			end
		end
		MatchManager.BroadcastState()
	end)

	local leaveQueueRemote = Remotes.LeaveQueue :: RemoteEvent
	leaveQueueRemote.OnServerEvent:Connect(function(player: Player)
		if not allowRemote(player, "LeaveQueue", 0.5) then
			return
		end
		if activePlayers[player] or travelling[player] then
			return
		end
		local mine = circles:Of(player)
		if mine then -- leaving is walking out: the button does the walking
			teleportCharacter(player, besideCircle(mine.at, table.find(mine.members, player) or 1))
		end
	end)

	local sizeRemote = Remotes.SetCircleSize :: RemoteEvent
	sizeRemote.OnServerEvent:Connect(function(player: Player, size: any)
		if not allowRemote(player, "SetCircleSize", 0.25) then
			return
		end
		if not isIntInRange(size, 1, PartyCircles.MAX) then
			return
		end
		if not isStandingInOwnCircle(player) then
			return
		end
		circles:SetSize(player, size)
	end)

	;(Remotes.SetCircleStage :: RemoteEvent).OnServerEvent:Connect(function(player: Player, stage: any)
		if not allowRemote(player, "SetCircleStage", 0.25) then
			return
		end
		if not mayPlay(player, stage) then
			return
		end
		if not isStandingInOwnCircle(player) then
			return
		end
		circles:SetStage(player, stage)
	end)

	local paddleInputRemote = Remotes.PaddleInput :: RemoteEvent
	paddleInputRemote.OnServerEvent:Connect(function(player: Player, targetX: any, isDashing: any)
		local clockNow = os.clock()
		if not allowPaddleInput(player, clockNow) then
			return
		end
		if matchState ~= "Playing" then
			return
		end
		local pState = activePlayers[player]
		if not pState then
			return
		end
		if not isFiniteNumber(targetX) then
			return
		end

		local now = matchNow()
		-- Block paddle movement while stunned by Boss attack or during R Cutscene freeze
		if now < pState.stunUntil then
			pState.isDashing = false
			pState.lastInputAt = clockNow
			return
		end
		if currentEngine and currentEngine:IsFrozen() then
			pState.lastInputAt = clockNow
			return
		end

		local reach = reachOf(pState)
		local clampedX = math.clamp(targetX, -reach, reach)

		-- Server-side movement speed & delta cap (prevents instant cross-arena teleportation while preserving Dash & touch/keyboard movement)
		local elapsed = math.clamp(clockNow - (pState.lastInputAt or clockNow), 0, PADDLE_BURST)
		pState.lastInputAt = clockNow

		local buff = currentEngine and clockNow < (currentEngine.paddleBuffUntil or 0) and currentEngine.paddleBuffMult or 1
		local speedCap = rules.PaddleSpeed * (if now < pState.slowUntil then 1.0 else PADDLE_PACE) * buff
		-- a budget and not a cap for each packet: late packets lose nothing, and sending more of them gains nothing
		local maxDelta = math.min((pState.moveBudget or 0) + speedCap * elapsed, speedCap * PADDLE_BURST)
		local budget = maxDelta
		local rawDelta = clampedX - pState.x
		local absDelta = math.abs(rawDelta)

		if now < pState.dashIFramesUntil + 0.25 then
			local allowance = pState.dashAllowance or 0
			if absDelta > maxDelta and allowance > 0 then
				local extraUsed = math.min(absDelta - maxDelta, allowance)
				pState.dashAllowance = allowance - extraUsed
				maxDelta += extraUsed
			end
		else
			pState.dashAllowance = 0
		end

		local appliedDelta = math.clamp(rawDelta, -maxDelta, maxDelta)
		pState.moveBudget = math.max(0, budget - math.abs(appliedDelta))
		pState.x = math.clamp(pState.x + appliedDelta, -reach, reach)
		pState.isDashing = isDashing == true and now < pState.dashIFramesUntil

		if pState.paddlePart then
			local origin = GameConfig.ARENA_ORIGIN
			pState.paddlePart.CFrame = CFrame.new(origin.X + pState.x, origin.Y + 1.4, origin.Z + GameConfig.PADDLE_Z - 1.2) * PADDLE_FLIP
		end
	end)

	local triggerDashRemote = Remotes.TriggerDash :: RemoteEvent
	triggerDashRemote.OnServerEvent:Connect(function(player: Player)
		if not allowRemote(player, "TriggerDash", 0.15) then
			return
		end
		if matchState ~= "Playing" or not currentEngine then
			return
		end
		local pState = activePlayers[player]
		if not pState then
			return
		end

		local now = matchNow()
		if now < pState.stunUntil or currentEngine:IsFrozen() then
			return
		end
		if currentBossAI and currentBossAI.TearVines then
			currentBossAI:TearVines(player, pState)
		end
		if now < pState.dashCooldownUntil then
			return
		end

		pState.dashCooldownUntil = now + GameConfig.DASH_COOLDOWN
		pState.dashIFramesUntil = now + GameConfig.DASH_IFRAMES
		pState.dashAllowance = GameConfig.DASH_DISTANCE + 3
		pState.isDashing = true

		local origin = GameConfig.ARENA_ORIGIN
		currentEngine:FireMatch(Remotes.VFXEvent, "Dash", {
			Position = Vector3.new(origin.X + pState.x, origin.Y + 2, origin.Z + GameConfig.PADDLE_Z),
			HeroId = pState.heroId,
			Color = pState.hero and pState.hero.Color or nil,
			PlayerName = player.Name,
		})
	end)

	local triggerUltRemote = Remotes.TriggerUltimate :: RemoteEvent
	triggerUltRemote.OnServerEvent:Connect(function(player: Player, skillKeyOrId: any)
		if not allowRemote(player, "TriggerUltimate", 0.12) then
			return
		end
		if matchState ~= "Playing" or not currentEngine or not activePlayers[player] then
			return
		end
		if type(skillKeyOrId) ~= "string" or not VALID_SKILL_SLOTS[skillKeyOrId] then
			return
		end
		currentEngine:TriggerUltimate(player, skillKeyOrId)
	end)

	;(Remotes.TestEnergy :: RemoteEvent).OnServerEvent:Connect(function(player: Player, on: any)
		if GameConfig.TEST_MODE ~= true or not allowRemote(player, "TestEnergy", 0.2) then
			return -- silent: a warning for every call would let anybody flood the log
		end
		if type(on) ~= "boolean" then
			return
		end
		endless[player] = on == true or nil
	end)

	;(Remotes.FusionVote :: RemoteEvent).OnServerEvent:Connect(function(player: Player, choice: any)
		if not allowRemote(player, "FusionVote", 0.2) then
			return
		end
		if matchState ~= "Playing" or not currentEngine or not activePlayers[player] then
			return
		end
		if type(choice) ~= "string" or not VALID_FUSION_VOTES[choice] then
			return
		end
		FusionSpecials.CastVote(currentEngine, player, choice)
	end)

	local triggerSyncRemote = Remotes.TriggerTeamSync :: RemoteEvent
	triggerSyncRemote.OnServerEvent:Connect(function(player: Player)
		if not allowRemote(player, "TriggerTeamSync", 0.2) then
			return
		end
		local pState = activePlayers[player]
		if matchState ~= "Playing" or not currentEngine or not pState or matchNow() < pState.stunUntil then
			return
		end
		currentEngine:TriggerTeamSync(player)
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		travelling[player], endless[player] = nil, nil
		paddleRateBuckets[player] = nil
		remoteCooldowns[player] = nil
		toldAt[player] = nil
		spectators[player] = nil
		circles:Remove(player)
		local pState = activePlayers[player]
		if pState then
			if pState.paddlePart then
				pState.paddlePart:Destroy()
			end
			if pState.weaponModel then
				pState.weaponModel:Destroy()
			end
			activePlayers[player] = nil
			if currentEngine then
				currentEngine:RemovePlayer(player)
			end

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

	local accum, circleAccum = 0, 0
	RunService.Heartbeat:Connect(function(dt: number)
		if GameConfig.TEST_MODE == true then
			for player in endless do
				if currentEngine and activePlayers[player] then
					activePlayers[player].energy = GameConfig.ENERGY_MAX
					currentEngine.teamGauge = GameConfig.TEAM_SYNC_MAX
					helped = true
				end
			end
		end
		circleAccum += dt
		if circleAccum >= CIRCLE_POLL then
			if raid then
				stepRaid(raid)
			else
				stepCircles(circleAccum)
			end
			circleAccum = 0
		end
		accum += dt
		if accum >= STATE_BROADCAST_INTERVAL then
			accum = 0
			MatchManager.BroadcastState()
		end
	end)
end

return MatchManager
