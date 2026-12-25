--!strict
-- Manages player Coins, Unlocked Ball Styles, Equipped Ball Style, Heroes, and Gacha rolls.
-- Uses DataStoreService keyed by "Player_" .. UserId with Studio-safe in-memory fallback.
-- A save belongs to one server at a time (the Lock inside it). Moving to a raid server and back, the old
-- server lets go before the new one reads, and a server that lost the lock never writes again.
-- A save that could not be read is never written over.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Daily = require(Shared:WaitForChild("Daily"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local PlayerDataManager = {}

export type PlayerProfile = {
	Coins: number,
	UnlockedStyles: { string },
	EquippedStyle: string,
	UnlockedHeroes: { string },
	EquippedHero: string, -- "" until the first summon
	Pity: { [string]: number }, -- per banner: summons since the last guaranteed-class hero
	Audio: { [string]: number }, -- sound sliders, 0 to 1; empty until the player moves one
	Best: { Solo: number, Team: number }, -- highest score of a single match
	Cleared: number, -- highest stage won
	Daily: { Day: number, Earned: number, Progress: { [string]: number } }, -- Earned: from matches, on that day
}

local DATASTORE_NAME = "AnimeBreakout_PlayerData_v1"
local STARTING_COINS = if GameConfig.TEST_MODE then 99999 else 250
local MANY = 10 -- summons in the big button
local AUDIO_KEYS = { "Master", "Music", "Effects" }
local LOCK_STALE = 240 -- seconds without a sign of life before another server's lock is ignored
local AUTOSAVE = 90
local LOAD_TRIES = 5
local sessionId = HttpService:GenerateGUID(false)

local playerStore: DataStore? = nil
do
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(DATASTORE_NAME)
	end)
	if ok and store then
		playerStore = store
	else
		warn("[PlayerDataManager] DataStore unavailable (Studio API Services may be off). Using in-memory fallback.")
	end
end

local profiles: { [number]: PlayerProfile } = {}
local dirtyFlags: { [number]: boolean } = {}
local loading: { [number]: boolean } = {}
local readOnly: { [number]: boolean } = {} -- could not be read: play on, but never write
local released: { [number]: boolean } = {} -- handed over to the next server
local initialized = false

local function createDefaultProfile(): PlayerProfile
	return {
		Coins = STARTING_COINS,
		UnlockedStyles = { GameConfig.GachaPool.StarterId },
		EquippedStyle = GameConfig.GachaPool.StarterId,
		UnlockedHeroes = {},
		EquippedHero = GameConfig.TEST_MODE and GameConfig.STARTER_HERO or "",
		Pity = {},
		Audio = {},
		Best = { Solo = 0, Team = 0 },
		Cleared = 0,
		Daily = { Day = Daily.Today(os.time()), Earned = 0, Progress = {} },
	}
end

local function readAudio(raw: any): { [string]: number }
	local audio: { [string]: number } = {}
	if type(raw) == "table" then
		for _, k in AUDIO_KEYS do
			local v = raw[k]
			if type(v) == "number" and v == v then
				audio[k] = math.clamp(v, 0, 1)
			end
		end
	end
	return audio
end

local function readCount(v: any): number
	return type(v) == "number" and v == v and v > 0 and v < 1e12 and math.floor(v) or 0
end

-- Legacy save migration: maps retired save keys to current IDs via 32-bit FNV-1a hash
local function legacyHash(s: string): number
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		-- 32-bit multiply by 16777619 (0x01000193) without float53 overflow
		local lo = bit32.band(h, 0xFFFF) * 16777619
		local hi = bit32.band(bit32.rshift(h, 16) * 16777619, 0xFFFF)
		h = bit32.band(lo + bit32.lshift(hi, 16), 0xFFFFFFFF)
	end
	return h
end

local LEGACY_HERO_HASH: { [number]: string } = {
	[57017206] = "GoldenDancer",
	[106473830] = "GoldenChampion",
	[285191439] = "BlastHothead",
	[296996291] = "SleepyThunder",
	[899697985] = "ShadowSovereign",
	[924132652] = "HauntedSwordsman",
	[933364345] = "ShadowSummoner",
	[970336940] = "TriplePirate",
	[1028343960] = "WindProdigy",
	[1227157472] = "FoxRascal",
	[1282143259] = "PolearmFighter",
	[1394187059] = "GoldenNightLord",
	[1405375201] = "GreenHeir",
	[1505569420] = "CurseTyrant",
	[1529117830] = "CheckeredBlade",
	[1782392950] = "PinkBrawler",
	[2004620088] = "CrimsonMoon",
	[2072216879] = "OrangeFighter",
	[2074102800] = "MaskedNinja",
	[2134079942] = "BlazingBrother",
	[2405103033] = "RubberCaptain",
	[2568141880] = "OrangeReaper",
	[2641288197] = "WallBreaker",
	[2695243487] = "SpikyAngler",
	[2786096782] = "AntiMagicBoy",
	[2905420307] = "RoyalPrince",
	[2946397607] = "SpinningCaptain",
	[2984971435] = "SpottedSurgeon",
	[3069970728] = "CrimsonAvenger",
	[3255856266] = "FrostfireProdigy",
	[3319842144] = "FlameChef",
	[3547235086] = "StarDelinquent",
	[3562875467] = "SnowMaiden",
	[3879786905] = "BlindfoldMage",
	[3915989599] = "CrimsonCaptain",
	[4241095583] = "SilverAssassin",
}

local LEGACY_STYLE_HASH: { [number]: string } = {
	[1041696805] = "ThunderSparkOrb",
	[3538923357] = "SpiralOrb",
	[4263116831] = "VoidSpiralStar",
}

local function migrateHeroId(id: any): string?
	if type(id) ~= "string" or id == "" then return nil end
	if GameConfig.HeroById[id] then return id end
	local mapped = LEGACY_HERO_HASH[legacyHash(id)]
	if mapped and GameConfig.HeroById[mapped] then return mapped end
	return nil
end

local function migrateStyleId(id: any): string?
	if type(id) ~= "string" or id == "" then return nil end
	if GameConfig.GachaPool.ById[id] then return id end
	local mapped = LEGACY_STYLE_HASH[legacyHash(id)]
	if mapped and GameConfig.GachaPool.ById[mapped] then return mapped end
	return nil
end

local function sanitizeProfile(raw: any): PlayerProfile
	local profile = createDefaultProfile()
	if type(raw) ~= "table" then
		return profile
	end

	if type(raw.Coins) == "number" and raw.Coins >= 0 then
		profile.Coins = math.floor(raw.Coins)
	end
	if type(raw.Pity) == "table" then
		for _, b in ipairs(GameConfig.Banners) do
			local n = raw.Pity[b.Id]
			if type(n) == "number" and n == n then
				profile.Pity[b.Id] = math.clamp(math.floor(n), 0, b.Pity - 1)
			end
		end
	end

	profile.Audio = readAudio(raw.Audio)
	if type(raw.Best) == "table" then
		profile.Best = { Solo = readCount(raw.Best.Solo), Team = readCount(raw.Best.Team) }
	end
	profile.Cleared = readCount(raw.Cleared)
	local day = raw.Daily
	if type(day) == "table" and day.Day == profile.Daily.Day then -- yesterday's is forgotten
		profile.Daily.Earned = readCount(day.Earned)
		for _, q in Daily.Quests(day.Day) do
			profile.Daily.Progress[q.Id] = type(day.Progress) == "table" and math.min(readCount(day.Progress[q.Id]), q.Goal) or 0
		end
	end

	-- Ball Styles
	local unlocked: { string } = {}
	local seen: { [string]: boolean } = {}

	local starterId = GameConfig.GachaPool.StarterId
	seen[starterId] = true
	table.insert(unlocked, starterId)

	if type(raw.UnlockedStyles) == "table" then
		for _, rawStyleId in ipairs(raw.UnlockedStyles) do
			local styleId = migrateStyleId(rawStyleId)
			if styleId and not seen[styleId] then
				seen[styleId] = true
				table.insert(unlocked, styleId)
			end
		end
	end
	profile.UnlockedStyles = unlocked

	local eqStyle = migrateStyleId(raw.EquippedStyle)
	if eqStyle and (seen[eqStyle] or GameConfig.TEST_MODE and GameConfig.GachaPool.ById[eqStyle]) then
		profile.EquippedStyle = eqStyle
	else
		profile.EquippedStyle = starterId
	end

	-- Heroes
	local unlockedHeroes: { string } = {}
	local seenHero: { [string]: boolean } = {}

	if type(raw.UnlockedHeroes) == "table" then
		for _, rawHeroId in ipairs(raw.UnlockedHeroes) do
			local heroId = migrateHeroId(rawHeroId)
			if heroId and not seenHero[heroId] then
				seenHero[heroId] = true
				table.insert(unlockedHeroes, heroId)
			end
		end
	end
	profile.UnlockedHeroes = unlockedHeroes

	local eqHero = migrateHeroId(raw.EquippedHero)
	if eqHero and (seenHero[eqHero] or GameConfig.TEST_MODE and GameConfig.HeroById[eqHero]) then
		profile.EquippedHero = eqHero
	elseif unlockedHeroes[1] then
		profile.EquippedHero = unlockedHeroes[1]
	end

	return profile
end

local function cloneProfile(profile: PlayerProfile): PlayerProfile
	return {
		Coins = profile.Coins,
		UnlockedStyles = table.clone(profile.UnlockedStyles),
		EquippedStyle = profile.EquippedStyle,
		UnlockedHeroes = table.clone(profile.UnlockedHeroes),
		EquippedHero = profile.EquippedHero,
		Pity = table.clone(profile.Pity),
		Audio = table.clone(profile.Audio),
		Best = table.clone(profile.Best),
		Cleared = profile.Cleared,
		Daily = { Day = profile.Daily.Day, Earned = profile.Daily.Earned, Progress = table.clone(profile.Daily.Progress) },
	}
end

-- May they use it? While testing, everything that exists; `owned` itself stays what they really have.
local function mayUse(owned: { string }, id: string, all: { [string]: any }): boolean
	return table.find(owned, id) ~= nil or (GameConfig.TEST_MODE and all[id] ~= nil)
end

-- The player's day, begun afresh when midnight has passed.
local function today(profile: PlayerProfile): any
	local now = Daily.Today(os.time())
	if profile.Daily.Day ~= now then
		profile.Daily = { Day = now, Earned = 0, Progress = {} }
	end
	return profile.Daily
end

-- What the player's screen is told. Never written to a save.
local function playerView(profile: PlayerProfile): any
	today(profile)
	local view: any = cloneProfile(profile)
	view.FirstFree = #profile.UnlockedHeroes == 0
	if GameConfig.TEST_MODE then
		table.clear(view.UnlockedHeroes)
		table.clear(view.UnlockedStyles)
		for _, h in GameConfig.Heroes do
			table.insert(view.UnlockedHeroes, h.Id)
		end
		for _, s in GameConfig.GachaPool.BallStyles do
			table.insert(view.UnlockedStyles, s.Id)
		end
	end
	return view
end

-- Reads the save and takes its lock. Waits a moment for the server the player came from to let go.
local function claim(userId: number): (boolean, any)
	for try = 1, LOAD_TRIES do
		local held = false
		local ok, result = pcall(function()
			return (playerStore :: DataStore):UpdateAsync("Player_" .. userId, function(old: any)
				local data = type(old) == "table" and old or {}
				local lock = data.Lock
				held = type(lock) == "table" and lock.Id ~= sessionId and os.time() - (tonumber(lock.At) or 0) < LOCK_STALE and try < LOAD_TRIES
				if held then
					return nil
				end
				data.Lock = { Id = sessionId, At = os.time() }
				return data
			end)
		end)
		if ok and not held then
			return true, result
		end
		if not ok then
			warn(string.format("[PlayerDataManager] could not read %d: %s", userId, tostring(result)))
			if RunService:IsStudio() then
				break -- saves are switched off in Studio: no point in asking again
			end
		end
		task.wait(2)
	end
	return false, nil
end

-- Returns whether everything the player has is safely stored. `release`: they are leaving this server.
local function saveProfile(userId: number, release: boolean?): boolean
	local profile = profiles[userId]
	if not profile or not playerStore or readOnly[userId] or released[userId] then
		return true -- nothing here that may be written
	end

	local payload: any = cloneProfile(profile)
	payload.Lock = not release and { Id = sessionId, At = os.time() } or nil
	dirtyFlags[userId] = false
	local lost = false
	local ok, err = pcall(function()
		(playerStore :: DataStore):UpdateAsync("Player_" .. userId, function(old: any)
			local lock = type(old) == "table" and old.Lock
			lost = type(lock) == "table" and lock.Id ~= sessionId
			if lost then
				return nil
			end
			return payload
		end)
	end)
	if not ok then
		if profiles[userId] then
			dirtyFlags[userId] = true
		end
		warn(string.format("[PlayerDataManager] could not save %d: %s", userId, tostring(err)))
		return false
	end
	if lost then
		readOnly[userId] = true -- they are playing on another server now; that one has the newer save
	elseif release and profiles[userId] == profile then
		released[userId] = true
	end
	return true
end

local function forget(userId: number)
	profiles[userId], dirtyFlags[userId], readOnly[userId], released[userId] = nil, nil, nil, nil
end

local function loadProfile(player: Player): PlayerProfile
	local userId = player.UserId
	while loading[userId] do
		task.wait(0.05)
	end
	if profiles[userId] then
		return profiles[userId]
	end

	loading[userId] = true
	local safe, data = false, nil
	if playerStore then
		safe, data = claim(userId)
	end
	local profile = sanitizeProfile(data)
	profiles[userId] = profile
	dirtyFlags[userId] = false
	readOnly[userId] = not safe or nil
	loading[userId] = nil
	if player.Parent ~= Players then -- gone before it arrived
		saveProfile(userId, true)
		forget(userId)
	elseif not safe and not RunService:IsStudio() then
		(Remotes.Notice :: RemoteEvent):FireClient(player, "โหลดข้อมูลไม่สำเร็จ เกมรอบนี้จะไม่ถูกบันทึก ของเดิมยังอยู่ครบ ลองเข้าเกมใหม่")
	end
	return profile
end

-- Everyone in the plaza sees each other's hero, orb style and best score, so publish them on the Player.
local function publish(player: Player, profile: PlayerProfile)
	player:SetAttribute("Hero", profile.EquippedHero ~= "" and profile.EquippedHero or nil)
	player:SetAttribute("Style", profile.EquippedStyle)
	player:SetAttribute("Best", math.max(profile.Best.Solo, profile.Best.Team))
	player:SetAttribute("BestSolo", profile.Best.Solo)
	player:SetAttribute("BestTeam", profile.Best.Team)
end

local function rollWeightedStyle(): any
	local totalWeight = 0
	for _, style in ipairs(GameConfig.GachaPool.BallStyles) do
		if style.Weight and style.Weight > 0 then
			totalWeight += style.Weight
		end
	end

	local roll = math.random() * totalWeight
	local cumulative = 0
	local fallback = GameConfig.GachaPool.BallStyles[1]
	for _, style in ipairs(GameConfig.GachaPool.BallStyles) do
		if style.Weight and style.Weight > 0 then
			fallback = style
			cumulative += style.Weight
			if roll <= cumulative then
				return style
			end
		end
	end

	return fallback
end

function PlayerDataManager.IsLoaded(player: Player): boolean
	return profiles[player.UserId] ~= nil
end

-- Before a move to another server: store everything and let go of the save. False: do not move them yet.
function PlayerDataManager.Release(player: Player): boolean
	while loading[player.UserId] do
		task.wait(0.05)
	end
	return saveProfile(player.UserId, true)
end

-- The move did not happen: this server looks after the save again.
function PlayerDataManager.Reclaim(player: Player)
	if released[player.UserId] then
		released[player.UserId] = nil
		saveProfile(player.UserId)
	end
end

function PlayerDataManager.GetProfile(player: Player): PlayerProfile
	local profile = profiles[player.UserId]
	if not profile then
		profile = loadProfile(player)
	end
	return playerView(profile)
end

function PlayerDataManager.GetEquippedStyle(player: Player): any
	local profile = profiles[player.UserId]
	if not profile then
		profile = loadProfile(player)
	end
	local style = GameConfig.GachaPool.ById[profile.EquippedStyle]
	if not style then
		style = GameConfig.GachaPool.ById[GameConfig.GachaPool.StarterId]
	end
	return style
end

-- nil while they have not summoned anybody yet: such a player cannot fight.
function PlayerDataManager.GetEquippedHero(player: Player): any
	local profile = profiles[player.UserId]
	if not profile then
		profile = loadProfile(player)
	end
	return GameConfig.HeroById[profile.EquippedHero]
end

function PlayerDataManager.Cleared(player: Player): number
	return (profiles[player.UserId] or loadProfile(player)).Cleared
end

-- A match that counts is over. Returns whether the score beats their best of that kind (alone or in a team).
function PlayerDataManager.RecordScore(player: Player, score: number, team: boolean, cleared: number): boolean
	local profile = profiles[player.UserId] or loadProfile(player)
	local kind = team and "Team" or "Solo"
	local better = score > profile.Best[kind]
	if better then
		profile.Best[kind] = score
	end
	if better or cleared > profile.Cleared then
		profile.Cleared = math.max(profile.Cleared, cleared)
		publish(player, profile)
		dirtyFlags[player.UserId] = true
		task.spawn(saveProfile, player.UserId)
	end
	return better
end

-- Pays for a match that counted: its own coins up to the daily cap, and every quest it finished.
function PlayerDataManager.FinishMatch(player: Player, coins: number, deeds: Daily.Deeds): { Coins: number, Capped: boolean, Quests: number, QuestCoins: number }
	local profile = profiles[player.UserId] or loadProfile(player)
	local day = today(profile)
	local paid = math.clamp(coins, 0, math.max(0, Daily.MATCH_CAP - day.Earned))
	day.Earned += paid

	local quests, questCoins, open = 0, 0, 0
	for _, q in Daily.Quests(day.Day) do
		local was = day.Progress[q.Id] or 0
		local now = math.min(q.Goal, was + (deeds[q.Id] or 0))
		day.Progress[q.Id] = now
		if now < q.Goal then
			open += 1
		elseif was < q.Goal then
			quests += 1
			questCoins += q.Coins
		end
	end
	if quests > 0 and open == 0 then
		questCoins += Daily.BONUS
	end

	profile.Coins += paid + questCoins
	dirtyFlags[player.UserId] = true
	if quests > 0 then
		task.spawn(saveProfile, player.UserId)
	end
	return { Coins = paid, Capped = paid < coins, Quests = quests, QuestCoins = questCoins }
end

-- Draws `n` times. The answer describes the best of them, and lists all of them when there are several.
local function draw(n: number, once: () -> any): any
	local all, best, refund = {}, nil :: any, 0
	for i = 1, n do
		local r = once()
		all[i] = r
		refund += r.Refund
		local rank, top = GameConfig.RarityRank[r.Rarity] or 0, best and GameConfig.RarityRank[best.Rarity] or -1
		if rank > top or rank == top and best.IsDuplicate and not r.IsDuplicate then
			best = r
		end
	end
	local res = table.clone(best)
	res.Success = true
	if n > 1 then
		res.Rolls, res.Refund = all, refund
	end
	return res
end

function PlayerDataManager.RollGacha(player: Player, count: any): { [string]: any }
	local profile = profiles[player.UserId] or loadProfile(player)
	local n = count == MANY and MANY or 1
	local cost = GameConfig.GachaPool.ROLL_COST * n

	if profile.Coins < cost then
		return {
			Success = false,
			Message = string.format("ต้องมี %d เหรียญ", cost),
			Coins = profile.Coins,
			Profile = playerView(profile),
		}
	end

	profile.Coins -= cost
	local res = draw(n, function()
		local style = rollWeightedStyle()
		local isDuplicate = table.find(profile.UnlockedStyles, style.Id) ~= nil
		if not isDuplicate then
			table.insert(profile.UnlockedStyles, style.Id)
		end
		return { StyleId = style.Id, Rarity = style.Rarity, IsDuplicate = isDuplicate, Refund = isDuplicate and GameConfig.GachaPool.DUPLICATE_REFUND or 0 }
	end)
	profile.Coins += res.Refund
	dirtyFlags[player.UserId] = true
	task.spawn(saveProfile, player.UserId)

	res.Coins, res.Profile = profile.Coins, playerView(profile)
	return res
end

-- What the banner's guarantee promises: the featured hero, or anything of PityRank and up.
local function meetsPity(banner: any, hero: any): boolean
	if banner.Featured then
		return hero.Id == banner.Featured
	end
	return GameConfig.RarityRank[hero.Rarity] >= banner.PityRank
end
local function rollWeightedHero(banner: any, forced: boolean): any
	local total = 0
	for _, o in ipairs(banner.Odds) do
		if not forced or meetsPity(banner, o.Hero) then
			total += o.Chance
		end
	end
	local roll = math.random() * total
	local last = banner.Odds[1].Hero
	for _, o in ipairs(banner.Odds) do
		if not forced or meetsPity(banner, o.Hero) then
			last = o.Hero
			roll -= o.Chance
			if roll <= 0 then
				break
			end
		end
	end
	return last
end
PlayerDataManager._Roll = rollWeightedHero -- odds test hook
PlayerDataManager._SanitizeProfile = sanitizeProfile -- migration test hook

function PlayerDataManager.RollHero(player: Player, bannerId: any, count: any): { [string]: any }
	local pool = type(bannerId) == "string" and GameConfig.BannerById[bannerId] or GameConfig.BannerById.Standard
	local profile = profiles[player.UserId] or loadProfile(player)
	local banner = GameConfig.HeroBanner
	local free = #profile.UnlockedHeroes == 0 -- the first hero, and that one comes alone
	local n = count == MANY and not free and MANY or 1
	local cost = free and 0 or banner.ROLL_COST * n
	if profile.Coins < cost then
		return {
			Success = false,
			Message = string.format("ต้องมี %d เหรียญ", cost),
			Coins = profile.Coins,
			Profile = playerView(profile),
		}
	end

	profile.Coins -= cost
	local res = draw(n, function()
		local since = (profile.Pity[pool.Id] or 0) + 1
		local hero = rollWeightedHero(pool, since >= pool.Pity)
		profile.Pity[pool.Id] = meetsPity(pool, hero) and 0 or math.min(since, pool.Pity - 1)
		local isDuplicate = table.find(profile.UnlockedHeroes, hero.Id) ~= nil
		if not isDuplicate then
			table.insert(profile.UnlockedHeroes, hero.Id)
		end
		return { HeroId = hero.Id, Rarity = hero.Rarity, IsDuplicate = isDuplicate, Refund = isDuplicate and banner.DUPLICATE_REFUND or 0 }
	end)
	profile.Coins += res.Refund
	if profile.EquippedHero == "" then
		profile.EquippedHero = res.HeroId
		publish(player, profile)
	end
	dirtyFlags[player.UserId] = true
	task.spawn(saveProfile, player.UserId)

	res.Coins, res.Profile = profile.Coins, playerView(profile)
	return res
end

function PlayerDataManager.EquipBallStyle(player: Player, styleId: any): { [string]: any }
	local profile = profiles[player.UserId] or loadProfile(player)

	if type(styleId) ~= "string" then
		return {
			Success = false,
			Message = "ไม่พบพลังบอลนี้",
			Profile = playerView(profile),
		}
	end

	local styleCfg = GameConfig.GachaPool.ById[styleId]
	if not styleCfg then
		return {
			Success = false,
			Message = "ไม่พบพลังบอลนี้",
			Profile = playerView(profile),
		}
	end

	if not mayUse(profile.UnlockedStyles, styleId, GameConfig.GachaPool.ById) then
		return {
			Success = false,
			Message = "ยังไม่มีพลังบอลนี้",
			Profile = playerView(profile),
		}
	end

	profile.EquippedStyle = styleId
	publish(player, profile)
	dirtyFlags[player.UserId] = true
	task.spawn(saveProfile, player.UserId)

	return {
		Success = true,
		EquippedStyle = styleId,
		Profile = playerView(profile),
	}
end

function PlayerDataManager.EquipHero(player: Player, heroId: any): { [string]: any }
	local profile = profiles[player.UserId] or loadProfile(player)

	if type(heroId) ~= "string" then
		return {
			Success = false,
			Message = "ไม่พบตัวละครนี้",
			Profile = playerView(profile),
		}
	end

	local heroCfg = GameConfig.HeroById[heroId]
	if not heroCfg then
		return {
			Success = false,
			Message = "ไม่พบตัวละครนี้",
			Profile = playerView(profile),
		}
	end

	if not mayUse(profile.UnlockedHeroes, heroId, GameConfig.HeroById) then
		return {
			Success = false,
			Message = "ยังไม่มีตัวละครนี้",
			Profile = playerView(profile),
		}
	end

	profile.EquippedHero = heroId
	publish(player, profile)
	dirtyFlags[player.UserId] = true
	task.spawn(saveProfile, player.UserId)

	return {
		Success = true,
		EquippedHero = heroId,
		Hero = heroCfg,
		Profile = playerView(profile),
	}
end

function PlayerDataManager.Init()
	if initialized then
		return
	end
	initialized = true

	Players.PlayerAdded:Connect(function(player: Player)
		publish(player, loadProfile(player))
	end)

	local leaving = 0
	Players.PlayerRemoving:Connect(function(player: Player)
		leaving += 1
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
	end)

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for userId in table.clone(profiles) do
				saveProfile(userId) -- also shows other servers that this one is alive
			end
		end
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		publish(player, loadProfile(player))
	end

	game:BindToClose(function()
		for userId in table.clone(profiles) do
			leaving += 1
			task.spawn(function()
				saveProfile(userId, true)
				leaving -= 1
			end)
		end
		local t0 = os.clock()
		while leaving > 0 and os.clock() - t0 < 20 do
			task.wait(0.1)
		end
	end)

	;(Remotes.SetAudio :: RemoteEvent).OnServerEvent:Connect(function(player: Player, raw: any)
		local profile = profiles[player.UserId]
		if profile then
			profile.Audio = readAudio(raw)
			dirtyFlags[player.UserId] = true
		end
	end)

	local getProfileFn = Remotes.GetProfile :: RemoteFunction
	getProfileFn.OnServerInvoke = function(player: Player)
		return PlayerDataManager.GetProfile(player)
	end

	local rollGachaFn = Remotes.RollGacha :: RemoteFunction
	rollGachaFn.OnServerInvoke = function(player: Player, count: any)
		return PlayerDataManager.RollGacha(player, count)
	end

	local rollHeroFn = Remotes.RollHero :: RemoteFunction
	rollHeroFn.OnServerInvoke = function(player: Player, bannerId: any, count: any)
		return PlayerDataManager.RollHero(player, bannerId, count)
	end

	local equipFn = Remotes.EquipBallStyle :: RemoteFunction
	equipFn.OnServerInvoke = function(player: Player, styleId: any)
		return PlayerDataManager.EquipBallStyle(player, styleId)
	end

	local equipHeroFn = Remotes.EquipHero :: RemoteFunction
	equipHeroFn.OnServerInvoke = function(player: Player, heroId: any)
		return PlayerDataManager.EquipHero(player, heroId)
	end
end

return PlayerDataManager
