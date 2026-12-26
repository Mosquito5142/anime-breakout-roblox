"""sec2_patch.py : red-team pass 2, exact replacements in src. Nothing is written unless every one of them fits."""
import re
files={}
def load(p):
    b=open(p,encoding='utf-8',newline='').read(); files[p]=[b.replace('\r\n','\n'),'\r\n' in b]
def rep(p,a,b,n=1):
    if p not in files: load(p)
    s=files[p][0]; assert s.count(a)==n,(p,s.count(a),a[:90]); files[p][0]=s.replace(a,b)
P='src/Server/PlayerDataManager.luau'; M='src/Server/MatchManager.luau'
# ---------------------------------------------------------------- PlayerDataManager
rep(P,'local DATASTORE_NAME = "AnimeBreakout_PlayerData_v1"\n','''-- Saves of the testing phase (99999 coins, everything unlocked) stay in their own store: launch starts clean.
local DATASTORE_NAME = if GameConfig.TEST_MODE == true then "AnimeBreakout_PlayerData_v1" else "AnimeBreakout_PlayerData_Live1"
''')
rep(P,'local AUTOSAVE = 90\n','local AUTOSAVE = 90\nlocal SAVE_GAP = 8 -- seconds between two saves of one player: pressing buttons quickly must not use up the server\'s share\n')
rep(P,'local released: { [number]: boolean } = {} -- handed over to the next server\n','''local releasing: { [number]: any } = {} -- being handed over right now
local released: { [number]: boolean } = {} -- handed over to the next server
local leavingNow: { [number]: boolean } = {} -- left, and their last save is still on its way
local lastSave: { [number]: number } = {}
local saveDue: { [number]: any } = {}
local perks: { [number]: { [string]: boolean } } = {} -- passes and subscription as Roblox confirmed them; attributes only show them
''')
rep(P,'''	profile.StarterPackBought = raw.StarterPackBought == true

	local eqHero''','''	profile.StarterPackBought = raw.StarterPackBought == true

	local eqHero''')
rep(P,'''	dirtyFlags[userId] = false
	local lost = false
	local ok, err = pcall(function()
		(playerStore :: DataStore):UpdateAsync("Player_" .. userId, function(old: any)
			local lock = type(old) == "table" and old.Lock
			lost = type(lock) == "table" and lock.Id ~= sessionId
			if lost then
				return nil
			end
			-- read only now: of two saves on their way, the later one never brings back an older state
			local payload: any = cloneProfile(profile)
			payload.Lock = not release and { Id = sessionId, At = os.time() } or nil
			return payload
		end)
	end)
''','''	if not release and (releasing[userId] or leavingNow[userId]) then
		return true, false -- the save that hands them over takes everything along; this one would lock them in again
	end

	local token = nil :: any
	if release then
		token = releasing[userId] or {}
		releasing[userId] = token
	end
	dirtyFlags[userId] = false
	lastSave[userId] = os.clock()
	local lost, late = false, false
	local ok, err = pcall(function()
		(playerStore :: DataStore):UpdateAsync("Player_" .. userId, function(old: any)
			late = not release and (releasing[userId] ~= nil or released[userId] == true or leavingNow[userId] == true)
			if late then
				return nil
			end
			-- Without a lock it may still be another server's: they played there and left again. Its save is the newer one.
			local lock = type(old) == "table" and old.Lock
			local owner = type(old) == "table" and old.Owner
			lost = type(lock) == "table" and lock.Id ~= sessionId or type(owner) == "string" and owner ~= sessionId
			if lost then
				return nil
			end
			-- read only now: of two saves on their way, the later one never brings back an older state
			local payload: any = cloneProfile(profile)
			payload.Owner = sessionId
			local letGo = release and (releasing[userId] == token or released[userId] == true or leavingNow[userId] == true)
			payload.Lock = not letGo and { Id = sessionId, At = os.time() } or nil
			return payload
		end)
	end)
''')
rep(P,'''	if lost then
		readOnly[userId] = true -- they are playing on another server now; that one has the newer save
	elseif release and profiles[userId] == profile then
		released[userId] = true
	end
	return true, not lost
end
''','''	if lost then
		readOnly[userId] = true -- they are playing on another server now; that one has the newer save
		releasing[userId] = nil
	elseif release and profiles[userId] == profile and releasing[userId] == token then
		released[userId], releasing[userId] = true, nil
	end
	return true, not lost and not late
end

-- For everything that happens at the press of a button: the first save goes out at once, the ones after it together.
local function requestSave(userId: number)
	dirtyFlags[userId] = true
	if saveDue[userId] then
		return
	end
	local due = {}
	saveDue[userId] = due
	task.delay(math.max(0, SAVE_GAP - (os.clock() - (lastSave[userId] or -SAVE_GAP))), function()
		if saveDue[userId] == due then
			saveDue[userId] = nil
			saveProfile(userId)
		end
	end)
end

-- Their save is on its way to another server. What they did here now would be lost, or kept only if they liked it.
local function away(userId: number): boolean
	return releasing[userId] ~= nil or released[userId] == true or leavingNow[userId] == true
end
''')
rep(P,'''	profiles[userId], dirtyFlags[userId], readOnly[userId], released[userId] = nil, nil, nil, nil
''','''	profiles[userId], dirtyFlags[userId], readOnly[userId], released[userId] = nil, nil, nil, nil
	releasing[userId], leavingNow[userId], lastSave[userId], saveDue[userId], perks[userId] = nil, nil, nil, nil, nil
''')
rep(P,'''	while loading[userId] do
		task.wait(0.05)
	end
	if profiles[userId] then
		return profiles[userId]
	end
''','''	while loading[userId] or leavingNow[userId] do -- back at once: the old visit is put away first
		task.wait(0.05)
	end
	if profiles[userId] then
		return profiles[userId]
	end
''')
rep(P,'''	local profile = sanitizeProfile(data)
	profiles[userId] = profile
	dirtyFlags[userId] = false
	readOnly[userId] = not safe or nil
	loading[userId] = nil
	if player.Parent ~= Players then -- gone before it arrived
		saveProfile(userId, true)
		forget(userId)
	elseif''','''	local readable, profile = pcall(sanitizeProfile, data)
	if not readable then -- never leave them waiting, and never write over what could not be understood
		warn(string.format("[PlayerDataManager] could not understand the save of %d: %s", userId, tostring(profile)))
		profile, safe = createDefaultProfile(), false
	end
	profiles[userId] = profile
	dirtyFlags[userId] = false
	readOnly[userId] = not safe or nil
	if player.Parent ~= Players then -- gone before it arrived
		saveProfile(userId, true)
		forget(userId)
	end
	loading[userId] = nil
	if player.Parent == Players and''')
rep(P,'if player.Parent == Players and not safe and not RunService:IsStudio() then','if player.Parent == Players and not safe and not RunService:IsStudio() then')
rep(P,'''-- Everyone in the plaza sees each other's hero''','''local function profileOf(player: Player): PlayerProfile
	local userId = player.UserId
	return not leavingNow[userId] and not loading[userId] and profiles[userId] or loadProfile(player)
end

-- Everyone in the plaza sees each other's hero''')
rep(P,'''		local profile = profiles[userId] or loadProfile(player)
		return fn(profile)
	end)''','''		local profile = profileOf(player)
		if away(userId) or player.Parent ~= Players then
			return { Success = false, Busy = true, Message = "กำลังย้ายสนาม รอสักครู่" }
		end
		return fn(profile)
	end)''')
rep(P,'''	return profiles[player.UserId] ~= nil
end''','''	return profiles[player.UserId] ~= nil and not leavingNow[player.UserId]
end''')
rep(P,'''	if released[player.UserId] then
		released[player.UserId] = nil
		saveProfile(player.UserId)
	end''','''	local userId = player.UserId
	if (released[userId] or releasing[userId]) and not leavingNow[userId] then
		released[userId], releasing[userId] = nil, nil -- also when the hand-over is still on its way: it keeps the lock then
		saveProfile(userId)
	end''')
s=files[P][0]
old='''	local profile = profiles[player.UserId]
	if not profile then
		profile = loadProfile(player)
	end
'''
assert s.count(old)==3; s=s.replace(old,'	local profile = profileOf(player)\n')
assert s.count('profiles[player.UserId] or loadProfile(player)')>=5
s=s.replace('(profiles[player.UserId] or loadProfile(player)).Cleared','profileOf(player).Cleared').replace('profiles[player.UserId] or loadProfile(player)','profileOf(player)')
n=s.count('task.spawn(saveProfile, player.UserId)'); assert n==7,n
s=re.sub(r'(\t+)dirtyFlags\[player\.UserId\] = true\n\t+task\.spawn\(saveProfile, player\.UserId\)',r'\1requestSave(player.UserId)',s)
s=s.replace('task.spawn(saveProfile, player.UserId)','requestSave(player.UserId)')
files[P][0]=s
for a in ('EquipBallStyle','EquipHero'):
    rep(P,f'''	if not allowRate(player.UserId, "{a}") then
		return {{ Success = false, Busy = true, Message = "ช้าลงหน่อย รอสักครู่" }}
	end
	local profile = profileOf(player)
''',f'''	if not allowRate(player.UserId, "{a}") then
		return {{ Success = false, Busy = true, Message = "ช้าลงหน่อย รอสักครู่" }}
	end
	local profile = profileOf(player)
	if away(player.UserId) then
		return {{ Success = false, Busy = true, Message = "กำลังย้ายสนาม รอสักครู่" }}
	end
''')
rep(P,'''	local mult = 1.0
	if player:GetAttribute("Pass_DoubleCoins") == true then
		mult *= 2.0
	end
	if player:GetAttribute("Pass_VIP") == true then
		mult *= 1.10
	end
	if player:GetAttribute("Sub_MonthlyHeroPass") == true then''','''	local capped = paid < coins
	local mult = 1.0
	local has = perks[player.UserId] or {}
	if has.DoubleCoins then
		mult *= 2.0
	end
	if has.VIP then
		mult *= 1.10
	end
	if has.MonthlyHeroPass then''')
rep(P,'Capped = paid < coins,','Capped = capped,')
rep(P,'''local function applyGamePass(player: Player, profile: PlayerProfile, pass: ShopConfig.GamePassEntry)
''','''local function grantPerk(player: Player, id: string, on: boolean)
	local mine = perks[player.UserId] or {}
	perks[player.UserId] = mine
	mine[id] = on or nil
end

local function applyGamePass(player: Player, profile: PlayerProfile, pass: ShopConfig.GamePassEntry)
	if profiles[player.UserId] ~= profile or player.Parent ~= Players or away(player.UserId) then
		return -- on their way out: every arrival asks Roblox again
	end
	grantPerk(player, pass.Id, true)
''')
rep(P,'''	if changed then
		saveProfile(player.UserId)
''','''	if changed then
		requestSave(player.UserId)
''')
rep(P,'''local function syncGamePasses(player: Player, profile: PlayerProfile)
	task.spawn(function()
		for _, pass in ipairs(ShopConfig.GamePasses) do
			if pass.PassId > 0 then
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.PassId)
				end)
				if ok and owns and player.Parent then
					applyGamePass(player, profile, pass)
				end
			end
		end
	end)
end
''','''-- Whether Roblox itself says they own it. Asks again when the answer does not come, and with `expected` also when it is no.
local function ownsPass(player: Player, pass: ShopConfig.GamePassEntry, expected: boolean?): boolean
	for try = 1, 4 do
		local ok, owns = pcall(function()
			return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.PassId)
		end)
		if ok and (owns or not expected) then
			return owns == true
		end
		task.wait(try * 2)
		if player.Parent ~= Players then
			return false
		end
	end
	return false
end

local function syncGamePasses(player: Player, profile: PlayerProfile)
	task.spawn(function()
		for _, pass in ipairs(ShopConfig.GamePasses) do
			if pass.PassId > 0 and ownsPass(player, pass) then
				applyGamePass(player, profile, pass)
			end
		end
	end)
end
''')
rep(P,'''			player:SetAttribute("Sub_MonthlyHeroPass", isSubscribed)
''','''			grantPerk(player, "MonthlyHeroPass", isSubscribed)
			player:SetAttribute("Sub_MonthlyHeroPass", isSubscribed)
''')
rep(P,'or readOnly[userId] or released[userId] then\n		return NOT_YET -- no save','or readOnly[userId] or away(userId) then\n		return NOT_YET -- no save')
rep(P,'''		if shopProd.StarterPack and profile.StarterPackBought then
			warn(string.format("[PlayerDataManager] Refusing duplicate StarterPack grant for user %d (purchase %s)", userId, purchase))
			return NOT_YET
		end
''','''		-- The shop offers the starter pack once, but a second purchase that got through was paid for with Robux and Roblox
		-- does not give those back: it gets its coins like any other pack.
''')
rep(P,'''		local pass = ShopConfig.PassByPassId[passId]
		local profile = profiles[player.UserId]
		if pass and profile then
			applyGamePass(player, profile, pass)
		end
''','''		local pass = ShopConfig.PassByPassId[passId]
		local key = pass and `{player.UserId}_{passId}`
		if not pass or asking[key] then
			return
		end
		asking[key] = true
		-- the signal alone is no proof of a purchase. Studio's test purchases are never owned, so there it has to do
		if RunService:IsStudio() or ownsPass(player, pass, true) then
			local profile = profiles[player.UserId]
			if profile then
				applyGamePass(player, profile, pass)
			end
		end
		asking[key] = nil
''')
rep(P,'	MarketplaceService.PromptGamePassPurchaseFinished:Connect(','	local asking: { [string]: boolean } = {}\n	MarketplaceService.PromptGamePassPurchaseFinished:Connect(')
rep(P,'''		leaving += 1
		for try = 1, 3 do
			if saveProfile(player.UserId, true) then
				break
			end
			task.wait(try)
		end
		if not Players:GetPlayerByUserId(player.UserId) then
			forget(player.UserId)
		end
		leaving -= 1
''','''		local userId = player.UserId
		if leavingNow[userId] or loading[userId] then
			return -- whoever is saving or loading it sees that they are gone
		end
		leaving += 1
		leavingNow[userId] = true
		for try = 1, 3 do
			if saveProfile(userId, true) then
				break
			end
			task.wait(try)
		end
		forget(userId) -- always: somebody back within a second gets a fresh one, not this one that can no longer be written
		leaving -= 1
''')
# test hooks: same style as the ones already there
rep(P,'PlayerDataManager._SanitizeProfile = sanitizeProfile -- migration test hook\n','''PlayerDataManager._SanitizeProfile = sanitizeProfile -- migration test hook
function PlayerDataManager._UseStore(store: any) -- save test hook: a pretend data store
	playerStore = store
	table.clear(readOnly)
end
''')
# ---------------------------------------------------------------- MatchManager
rep(M,'local PADDLE_RATE_BURST = 8\n','''local PADDLE_RATE_BURST = 8
local PADDLE_PACE = 1.6 -- times rules.PaddleSpeed a shield may go for long: dragging with a finger is x1.5, keys are x1
local PADDLE_BURST = 0.35 -- seconds of that saved up at most, for packets that arrive late and together
''')
rep(M,'''		dashAllowance = 0,
		lastInputAt = os.clock(),
''','''		dashAllowance = 0,
		moveBudget = 0,
		lastInputAt = os.clock(),
''')
rep(M,'''		local elapsed = math.clamp(clockNow - (pState.lastInputAt or clockNow), 0, 0.2)
		pState.lastInputAt = clockNow

		local speedCap = if now < pState.slowUntil then rules.PaddleSpeed * 1.0 else rules.PaddleSpeed * 2.6
		local maxDelta = speedCap * elapsed
''','''		local elapsed = math.clamp(clockNow - (pState.lastInputAt or clockNow), 0, PADDLE_BURST)
		pState.lastInputAt = clockNow

		local buff = currentEngine and clockNow < (currentEngine.paddleBuffUntil or 0) and currentEngine.paddleBuffMult or 1
		local speedCap = rules.PaddleSpeed * (if now < pState.slowUntil then 1.0 else PADDLE_PACE) * buff
		-- a budget and not a cap for each packet: late packets lose nothing, and sending more of them gains nothing
		local maxDelta = math.min((pState.moveBudget or 0) + speedCap * elapsed, speedCap * PADDLE_BURST)
		local budget = maxDelta
''')
rep(M,'''		pState.x = math.clamp(pState.x + appliedDelta, -reach, reach)

		if type(isDashing) == "boolean" then
			pState.isDashing = isDashing and (now < pState.dashIFramesUntil)
		end
''','''		pState.moveBudget = math.max(0, budget - math.abs(appliedDelta))
		pState.x = math.clamp(pState.x + appliedDelta, -reach, reach)
		pState.isDashing = isDashing == true and now < pState.dashIFramesUntil
''')
rep(M,'''		if matchState ~= "Playing" or not currentEngine or not activePlayers[player] then
			return
		end
		currentEngine:TriggerTeamSync(player)''','''		local pState = activePlayers[player]
		if matchState ~= "Playing" or not currentEngine or not pState or matchNow() < pState.stunUntil then
			return
		end
		currentEngine:TriggerTeamSync(player)''')
rep(M,'''		if GameConfig.TEST_MODE ~= true then
			warn(`[Security] TestEnergy blocked for {player.Name} (TEST_MODE is disabled)`)
			return
		end
		if not allowRemote(player, "TestEnergy", 0.2) then
			return
		end
''','''		if GameConfig.TEST_MODE ~= true or not allowRemote(player, "TestEnergy", 0.2) then
			return -- silent: a warning for every call would let anybody flood the log
		end
''')
rep(M,'''			warn(`[Security] TestEnergy invalid argument type from {player.Name}: {typeof(on)}`)
''','')
rep(M,'	local quickStartRemote = Remotes.QuickStartSolo :: RemoteEvent\n','''	-- Spoken by the server only. Without a listener, whatever a client sends into them piles up in a queue.
	for _, name in { "GameStateUpdate", "VFXEvent", "BossAttackWarning", "CutsceneEvent", "Notice" } do
		(Remotes[name] :: RemoteEvent).OnServerEvent:Connect(function() end)
	end

	local quickStartRemote = Remotes.QuickStartSolo :: RemoteEvent
''')
# a match that fails to start must not hold the arena for ever
rep(M,'local function startMatch(squad: { Player }, stage: number, circleAt: Vector3?)\n	if matchState ~= "Lobby" or #squad == 0 then\n		return\n	end\n','local function setUpMatch(squad: { Player }, stage: number, circleAt: Vector3?)\n')
rep(M,'''-- Without a hero there is nobody to fight as.''','''-- One that breaks while it is being set up is taken down again, or nobody could ever play on this server.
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

-- Without a hero there is nobody to fight as.''')
rep(M,'''	if mine.started then
		return
	end
	local here''','''	if mine.started or matchState ~= "Lobby" then
		return
	end
	local here''')
rep(M,'local CIRCLE_POLL = 0.2\n','''local CIRCLE_POLL = 0.2
local BODIES = "PlayerBodies" -- characters walk through each other: nobody is flung about or pushed out of a circle
''')
rep(M,'function MatchManager.Init(pdm: any)\n','''local function keepApart(player: Player)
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
''')
rep(M,'	Leaderboard.Init()\n','''	Leaderboard.Init()
	if not PhysicsService:IsCollisionGroupRegistered(BODIES) then
		PhysicsService:RegisterCollisionGroup(BODIES)
	end
	PhysicsService:CollisionGroupSetCollidable(BODIES, BODIES, false)
	Players.PlayerAdded:Connect(keepApart)
	for _, player in Players:GetPlayers() do
		keepApart(player)
	end
''')
rep(M,'local Players = game:GetService("Players")\n','local PhysicsService = game:GetService("PhysicsService")\nlocal Players = game:GetService("Players")\n')
# ---------------------------------------------------------------- the rest
rep('src/Server/BossAI.luau','	if pState.isDashing or now < pState.dashIFramesUntil then','	if now < pState.dashIFramesUntil then -- the server\'s own clock, never what the client says about its dash')
R='src/Server/RaidServers.luau'
rep(R,'''	local data = player:GetJoinData().TeleportData
	return type(data) == "table" and data or {}''','''	local join = player:GetJoinData()
	if not RunService:IsStudio() and join.SourcePlaceId ~= game.PlaceId then
		return {} -- another experience can send people here with whatever it likes
	end
	return type(join.TeleportData) == "table" and join.TeleportData or {}''')
rep('src/Shared/MatchClock.luau','''	for _, t in due do
		t.fn()
	end''','''	for _, t in due do
		-- one that breaks, say because somebody left mid-scene, must not take the others of this moment with it
		local ok, err = xpcall(t.fn, debug.traceback)
		if not ok then
			warn("[MatchClock] " .. tostring(err))
		end
	end''')
rep('src/Shared/HeroPowers.luau','''	fx(c, "speedbuff", 0, GameConfig.PADDLE_Z, { Duration = aw(c).SwiftTime or 8, Mult = aw(c).TeamSpeed or 1.3 })''','''	c.e.paddleBuffMult = aw(c).TeamSpeed or 1.3 -- so that the server lets the shields go that fast
	c.e.paddleBuffUntil = os.clock() + (aw(c).SwiftTime or 8) + 1 -- the screens count it in real time, too
	fx(c, "speedbuff", 0, GameConfig.PADDLE_Z, { Duration = aw(c).SwiftTime or 8, Mult = aw(c).TeamSpeed or 1.3 })''')
for p,(s,crlf) in files.items():
    open(p,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if crlf else s); print('patched',p)
