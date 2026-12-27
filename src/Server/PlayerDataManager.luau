--!strict
-- Manages player Coins, Unlocked Ball Styles, Equipped Ball Style, Heroes, and Gacha rolls.
-- Uses DataStoreService keyed by "Player_" .. UserId with Studio-safe in-memory fallback.
-- A save belongs to one server at a time (the Lock inside it). Moving to a raid server and back, the old
-- server lets go before the new one reads, and a server that lost the lock never writes again.
-- A save that could not be read is never written over.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Awakening = require(Shared:WaitForChild("Awakening"))
local BannerTarget = require(Shared:WaitForChild("BannerTarget"))
local Daily = require(Shared:WaitForChild("Daily"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
local StarterGift = require(Shared:WaitForChild("StarterGift"))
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
	Awaken: { [string]: number }, -- hero id to level, 1 to 6; not listed = 0
	Dupes: { [string]: number }, -- hero id to copies not yet spent
	Shards: number, -- from copies nobody needed; one stands in for a copy
	ShardTier: number, -- the highest rarity rank they ever came from: they work for that rank and below
	Receipts: { string }, -- the last purchases already handed out, oldest first
	StarterPackBought: boolean, -- one-time purchase guard persisted across sessions
	FirstCoinBonusUsed: boolean, -- the first coin pack of the account was doubled
	PaidCoins: number, -- how many of the Coins were bought: those may not be gambled where paid random items are restricted
	VipDay: string, -- UTC day of the last daily coins, "" = never
	HeroTickets: number, -- each is one free hero summon
	HeroTicketDay: string, -- UTC day of the last ticket
	BannerTarget: { [string]: string }, -- rarity to the hero aimed for on the Standard banner
	TargetGuaranteed: { [string]: boolean }, -- rarity to: missed the target last time. Outlives a change of target
	AwakenVersion: number,
	StarterGiftV1: boolean, -- ได้ของขวัญผู้เล่นใหม่ไปแล้ว ให้ครั้งเดียวต่อบัญชี
	StarterPull: boolean, -- สุ่มการันตีของขวัญที่ยังไม่ได้ใช้
	GiftTickets: number, -- ตั๋วสุ่มฟรี (ตู้ Standard) ไม่ได้มาจากการซื้อ ทุกคนจึงใช้ได้
}

-- Saves of the testing phase (99999 coins, everything unlocked) stay in their own store: launch starts clean.
local DATASTORE_NAME = if GameConfig.TEST_MODE == true then "AnimeBreakout_PlayerData_v1" else "AnimeBreakout_PlayerData_Live1"
local STARTING_COINS = if GameConfig.TEST_MODE == true then 99999 else 250
local MANY = 10 -- summons in the big button
local AUDIO_KEYS = { "Master", "Music", "Effects" }
local AUDIO_KEY_SET: { [string]: boolean } = { Master = true, Music = true, Effects = true }
local MAX_ID_LEN = 64
local MAX_SAFE_COUNT = 1e12
local LOCK_STALE = 240 -- seconds without a sign of life before another server's lock is ignored
local AUTOSAVE = 90
local SAVE_GAP = 8 -- seconds between two saves of one player: pressing buttons quickly must not use up the server's share
local LOAD_TRIES = 5
local AWAKEN_VERSION = 1
local AWAKEN_PAUSE = 0.4 -- seconds between two awakenings or conversions of one player
local RECEIPTS_KEPT = 100
local sessionId = HttpService:GenerateGUID(false)

type RateConfig = { burst: number, rate: number }
type RateBucket = { tokens: number, last: number }

local RATE_LIMITS: { [string]: RateConfig } = {
	GetProfile = { burst = 40, rate = 5 }, -- only reads; the screens ask a dozen times between them while they start
	RollGacha = { burst = 2, rate = 2.5 },
	RollHero = { burst = 2, rate = 2.5 },
	EquipBallStyle = { burst = 6, rate = 3 },
	EquipHero = { burst = 6, rate = 3 },
	AwakenHero = { burst = 3, rate = 2.5 },
	ConvertDupeToShards = { burst = 3, rate = 2.5 },
	SetBannerTarget = { burst = 6, rate = 3 },
	StarterGift = { burst = 5, rate = 1 }, -- เซิร์ฟเวอร์เรียกเองตอนเข้าเกม
	ClaimStarterPull = { burst = 2, rate = 1 },
	SetAudio = { burst = 6, rate = 2 },
}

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
local releasing: { [number]: any } = {} -- being handed over right now
local released: { [number]: boolean } = {} -- handed over to the next server
local leavingNow: { [number]: boolean } = {} -- left, and their last save is still on its way
local lastSave: { [number]: number } = {}
local saveDue: { [number]: any } = {}
local perks: { [number]: { [string]: boolean } } = {} -- passes and subscription as Roblox confirmed them; attributes only show them
local restricted: { [number]: boolean } = {} -- may not take part in paid random items, says PolicyService; nil = not known yet
local gifts: { [number]: { string } } = {} -- daily gifts not yet announced: both perks answer within a moment, one toast tells of both
local awakenBusy: { [number]: number } = {} -- no awakening before this moment
local inFlight: { [number]: boolean } = {} -- per-player mutex on mutating economy remotes
local rateBuckets: { [number]: { [string]: RateBucket } } = {}
local initialized = false

local function isFiniteNumber(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

local function isValidId(v: any): boolean
	return type(v) == "string" and #v > 0 and #v <= MAX_ID_LEN
end

local function isExactRollCount(v: any): boolean
	return type(v) == "number" and (v == 1 or v == MANY)
end

local function allowRate(userId: number, action: string): boolean
	local cfg = RATE_LIMITS[action]
	if not cfg then
		return true
	end
	local now = os.clock()
	local userBuckets = rateBuckets[userId]
	if not userBuckets then
		userBuckets = {}
		rateBuckets[userId] = userBuckets
	end
	local b = userBuckets[action]
	if not b then
		userBuckets[action] = { tokens = cfg.burst - 1, last = now }
		return true
	end
	local elapsed = math.max(0, now - b.last)
	local tokens = math.min(cfg.burst, b.tokens + elapsed * cfg.rate)
	if tokens < 1 then
		b.tokens = tokens
		b.last = now
		return false
	end
	b.tokens = tokens - 1
	b.last = now
	return true
end

local function createDefaultProfile(): PlayerProfile
	return {
		Coins = STARTING_COINS,
		UnlockedStyles = { GameConfig.GachaPool.StarterId },
		EquippedStyle = GameConfig.GachaPool.StarterId,
		UnlockedHeroes = {},
		EquippedHero = if GameConfig.TEST_MODE == true then GameConfig.STARTER_HERO else "",
		Pity = {},
		Audio = {},
		Best = { Solo = 0, Team = 0 },
		Cleared = 0,
		Daily = { Day = Daily.Today(os.time()), Earned = 0, Progress = {} },
		Awaken = {},
		Dupes = {},
		Shards = 0,
		ShardTier = 0,
		Receipts = {},
		StarterPackBought = false,
		FirstCoinBonusUsed = false,
		PaidCoins = 0,
		VipDay = "",
		HeroTickets = 0,
		HeroTicketDay = "",
		BannerTarget = {},
		TargetGuaranteed = {},
		AwakenVersion = AWAKEN_VERSION,
		StarterGiftV1 = false,
		StarterPull = false,
		GiftTickets = 0,
	}
end

local function readAudio(raw: any): { [string]: number }
	local audio: { [string]: number } = {}
	if type(raw) == "table" then
		for _, k in AUDIO_KEYS do
			local v = raw[k]
			if isFiniteNumber(v) then
				audio[k] = math.clamp(v, 0, 1)
			end
		end
	end
	return audio
end

-- Strict validator for client SetAudio RemoteEvent payloads: rejects unknown keys, giant tables, NaN/Inf, and bad types.
local function parseAudioEvent(raw: any): { [string]: number }?
	if type(raw) ~= "table" then
		return nil
	end
	local audio: { [string]: number } = {}
	local count = 0
	for k, v in raw do
		count += 1
		if count > #AUDIO_KEYS or type(k) ~= "string" or not AUDIO_KEY_SET[k] then
			return nil
		end
		if type(v) == "boolean" then
			audio[k] = if v then 1 else 0
		elseif isFiniteNumber(v) then
			audio[k] = math.clamp(v, 0, 1)
		else
			return nil
		end
	end
	return audio
end

local function readCount(v: any): number
	return isFiniteNumber(v) and v > 0 and v < MAX_SAFE_COUNT and math.floor(v) or 0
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

local function readDay(v: any): string
	return type(v) == "string" and string.match(v, "^%d%d%d%d%-%d%d%-%d%d$") or ""
end

local function sanitizeProfile(raw: any): PlayerProfile
	local profile = createDefaultProfile()
	if type(raw) ~= "table" then
		return profile
	end

	if isFiniteNumber(raw.Coins) and raw.Coins >= 0 and raw.Coins < MAX_SAFE_COUNT then
		profile.Coins = math.floor(raw.Coins)
	end
	if type(raw.Pity) == "table" then
		for _, b in ipairs(GameConfig.Banners) do
			local n = raw.Pity[b.Id]
			if isFiniteNumber(n) then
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
	if eqStyle and (seen[eqStyle] or (GameConfig.TEST_MODE == true and GameConfig.GachaPool.ById[eqStyle])) then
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

	-- Awakening. Ids go through the same migration; should an old and a new name both be there, nothing is lost
	if type(raw.Awaken) == "table" then
		for rawHeroId, level in raw.Awaken do
			local heroId = migrateHeroId(rawHeroId)
			local n = math.min(readCount(level), Awakening.MAX_LEVEL)
			if heroId and n > 0 then
				profile.Awaken[heroId] = math.max(profile.Awaken[heroId] or 0, n)
			end
		end
	end
	if type(raw.Dupes) == "table" then
		for rawHeroId, count in raw.Dupes do
			local heroId = migrateHeroId(rawHeroId)
			local n = readCount(count)
			if heroId and n > 0 then
				profile.Dupes[heroId] = (profile.Dupes[heroId] or 0) + n
			end
		end
	end
	profile.Shards = readCount(raw.Shards)
	profile.ShardTier = math.min(readCount(raw.ShardTier), #GameConfig.Rarities)
	if type(raw.Receipts) == "table" then
		for _, id in ipairs(raw.Receipts) do
			if type(id) == "string" and #id <= 128 and #profile.Receipts < RECEIPTS_KEPT then
				table.insert(profile.Receipts, id)
			end
		end
	end
	profile.StarterPackBought = raw.StarterPackBought == true
	profile.FirstCoinBonusUsed = raw.FirstCoinBonusUsed == true
	profile.PaidCoins = math.min(readCount(raw.PaidCoins), profile.Coins)
	profile.VipDay, profile.HeroTicketDay = readDay(raw.VipDay), readDay(raw.HeroTicketDay)
	profile.HeroTickets = readCount(raw.HeroTickets)
	profile.StarterGiftV1 = raw.StarterGiftV1 == true -- เซฟเก่าไม่มีช่องนี้ จึงได้ของขวัญย้อนหลัง
	profile.StarterPull = profile.StarterGiftV1 and raw.StarterPull == true
	profile.GiftTickets = readCount(raw.GiftTickets)
	for _, rarity in BannerTarget.RARITIES do
		local want = type(raw.BannerTarget) == "table" and migrateHeroId(raw.BannerTarget[rarity])
		if want and BannerTarget.IsValid(rarity, want) then -- not when they left the banner, say for the event
			profile.BannerTarget[rarity] = want
		end
		if type(raw.TargetGuaranteed) == "table" and raw.TargetGuaranteed[rarity] == true then
			profile.TargetGuaranteed[rarity] = true
		end
	end

	local eqHero = migrateHeroId(raw.EquippedHero)
	if eqHero and (seenHero[eqHero] or (GameConfig.TEST_MODE == true and GameConfig.HeroById[eqHero])) then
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
		Awaken = table.clone(profile.Awaken),
		Dupes = table.clone(profile.Dupes),
		Shards = profile.Shards,
		ShardTier = profile.ShardTier,
		Receipts = table.clone(profile.Receipts),
		StarterPackBought = profile.StarterPackBought,
		FirstCoinBonusUsed = profile.FirstCoinBonusUsed,
		PaidCoins = profile.PaidCoins,
		VipDay = profile.VipDay,
		HeroTickets = profile.HeroTickets,
		HeroTicketDay = profile.HeroTicketDay,
		BannerTarget = table.clone(profile.BannerTarget),
		TargetGuaranteed = table.clone(profile.TargetGuaranteed),
		AwakenVersion = profile.AwakenVersion,
		StarterGiftV1 = profile.StarterGiftV1,
		StarterPull = profile.StarterPull,
		GiftTickets = profile.GiftTickets,
	}
end

-- May they use it? While testing, everything that exists; `owned` itself stays what they really have.
local function mayUse(owned: { string }, id: string, all: { [string]: any }): boolean
	return table.find(owned, id) ~= nil or (GameConfig.TEST_MODE == true and all[id] ~= nil)
end

-- The player's day, begun afresh when midnight has passed.
local function today(profile: PlayerProfile): any
	local now = Daily.Today(os.time())
	if profile.Daily.Day ~= now then
		profile.Daily = { Day = now, Earned = 0, Progress = {} }
	end
	return profile.Daily
end

-- The orb styles the first starter pack can still bring, all equally likely.
local function starterStyles(profile: PlayerProfile): { string }
	local list = {}
	for _, style in ipairs(GameConfig.GachaPool.BallStyles) do
		if ShopConfig.STARTER_BONUS_RARITIES[style.Rarity] and not table.find(profile.UnlockedStyles, style.Id) then
			table.insert(list, style.Id)
		end
	end
	return list
end

-- What the player's screen is told. Never written to a save.
local function playerView(profile: PlayerProfile): any
	today(profile)
	local view: any = cloneProfile(profile)
	view.Receipts = nil -- the server's own business
	view.FirstFree = #profile.UnlockedHeroes == 0
	view.StarterStyles = starterStyles(profile) -- the shop prints their odds
	if GameConfig.TEST_MODE == true then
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
				data.Owner = sessionId -- stays when the lock is let go: whoever had it before may not write any more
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

-- Returns whether everything the player has is safely stored, and whether this call really wrote it. `release`: they are
-- leaving this server.
local function saveProfile(userId: number, release: boolean?): (boolean, boolean)
	local profile = profiles[userId]
	if not profile or not playerStore or readOnly[userId] or released[userId] then
		return true, false -- nothing here that may be written
	end

	if not release and (releasing[userId] or leavingNow[userId]) then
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
	if not ok then
		if profiles[userId] then
			dirtyFlags[userId] = true
		end
		warn(string.format("[PlayerDataManager] could not save %d: %s", userId, tostring(err)))
		return false, false
	end
	if lost then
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

local function forget(userId: number)
	profiles[userId], dirtyFlags[userId], readOnly[userId], released[userId] = nil, nil, nil, nil
	releasing[userId], leavingNow[userId], lastSave[userId], saveDue[userId], perks[userId] = nil, nil, nil, nil, nil
	awakenBusy[userId], restricted[userId], gifts[userId] = nil, nil, nil
	inFlight[userId] = nil
	rateBuckets[userId] = nil
end

local function loadProfile(player: Player): PlayerProfile
	local userId = player.UserId
	while loading[userId] or leavingNow[userId] do -- back at once: the old visit is put away first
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
	local readable, profile = pcall(sanitizeProfile, data)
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
	if player.Parent == Players and not safe and not RunService:IsStudio() then
		(Remotes.Notice :: RemoteEvent):FireClient(player, "Failed to load save data. Progress this session won't be saved (your old data is safe). Please rejoin.")
	end
	return profile
end

local function profileOf(player: Player): PlayerProfile
	local userId = player.UserId
	return not leavingNow[userId] and not loading[userId] and profiles[userId] or loadProfile(player)
end

-- Everyone in the plaza sees each other's hero, orb style and best score, so publish them on the Player.
local function publish(player: Player, profile: PlayerProfile)
	player:SetAttribute("Hero", profile.EquippedHero ~= "" and profile.EquippedHero or nil)
	player:SetAttribute("Style", profile.EquippedStyle)
	player:SetAttribute("Best", math.max(profile.Best.Solo, profile.Best.Team))
	player:SetAttribute("BestSolo", profile.Best.Solo)
	player:SetAttribute("BestTeam", profile.Best.Team)
	if profile.StarterPackBought then
		player:SetAttribute("StarterPackBought", true)
	end
	player:SetAttribute("FirstCoinBonusUsed", profile.FirstCoinBonusUsed)
end

-- Tells an open screen to fetch the profile again.
local function refresh(player: Player)
	player:SetAttribute("CopiesBought", (player:GetAttribute("CopiesBought") or 0) + 1)
end

-- Per-player mutex + rate limiter for mutating economy actions (prevents double-spend / dupe races).
local function withMutationLock(player: Player, action: string, fn: (PlayerProfile) -> { [string]: any }): { [string]: any }
	local userId = player.UserId
	if not allowRate(userId, action) then
		return { Success = false, Busy = true, Message = "Slow down! Please wait a moment." }
	end
	if inFlight[userId] then
		return { Success = false, Busy = true, Message = "Please wait..." }
	end
	inFlight[userId] = true
	local ok, result = pcall(function()
		local profile = profileOf(player)
		if away(userId) or player.Parent ~= Players then
			return { Success = false, Busy = true, Message = "Teleporting to arena, please wait..." }
		end
		return fn(profile)
	end)
	inFlight[userId] = nil
	if not ok then
		warn(string.format("[PlayerDataManager] %s failed for %d: %s", action, userId, tostring(result)))
		return { Success = false, Message = "Something went wrong. Please try again." }
	end
	return result
end

-- Takes the price of a summon. Returns the answer for the player when they cannot pay it. Bought coins go first, except
-- where paid random items are restricted (or while that is not known yet): there only earned coins count.
local function pay(player: Player, profile: PlayerProfile, cost: number): { [string]: any }?
	local free = restricted[player.UserId] == false
	if profile.Coins < cost then
		return { Success = false, Message = string.format("Need %d Coins", cost), Coins = profile.Coins, Profile = playerView(profile) }
	elseif not free and profile.Coins - profile.PaidCoins < cost then
		return { Success = false, Region = true, Message = "Paid summons aren't available in your region. You can still use earned Coins!", Coins = profile.Coins, Profile = playerView(profile) }
	end
	profile.Coins -= cost
	if free then
		profile.PaidCoins = math.max(0, profile.PaidCoins - cost)
	end
	return nil
end

-- The automatic summon belongs to its pass. The client only repeats single summons, so this is all there is to check.
local function autoRefused(player: Player, profile: PlayerProfile, auto: any): { [string]: any }?
	if auto == true and not (perks[player.UserId] or {}).AutoSummon then
		return { Success = false, NeedPass = true, Message = "Requires the 'Fast / Auto Summon' pass", Coins = profile.Coins, Profile = playerView(profile) }
	end
	return nil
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
	return profiles[player.UserId] ~= nil and not leavingNow[player.UserId]
end

-- Before a move to another server: store everything and let go of the save. False: do not move them yet.
function PlayerDataManager.Release(player: Player): boolean
	while loading[player.UserId] do
		task.wait(0.05)
	end
	return (saveProfile(player.UserId, true))
end

-- The move did not happen: this server looks after the save again.
function PlayerDataManager.Reclaim(player: Player)
	local userId = player.UserId
	if (released[userId] or releasing[userId]) and not leavingNow[userId] then
		released[userId], releasing[userId] = nil, nil -- also when the hand-over is still on its way: it keeps the lock then
		saveProfile(userId)
	end
end

function PlayerDataManager.GetProfile(player: Player): PlayerProfile
	local profile = profileOf(player)
	return playerView(profile)
end

function PlayerDataManager.GetEquippedStyle(player: Player): any
	local profile = profileOf(player)
	local style = GameConfig.GachaPool.ById[profile.EquippedStyle]
	if not style then
		style = GameConfig.GachaPool.ById[GameConfig.GachaPool.StarterId]
	end
	return style
end

-- nil while they have not summoned anybody yet: such a player cannot fight.
function PlayerDataManager.GetEquippedHero(player: Player): any
	local profile = profileOf(player)
	return GameConfig.HeroById[profile.EquippedHero]
end

function PlayerDataManager.Cleared(player: Player): number
	return profileOf(player).Cleared
end

-- A match that counts is over. Returns whether the score beats their best of that kind (alone or in a team).
function PlayerDataManager.RecordScore(player: Player, score: number, team: boolean, cleared: number): boolean
	if not isFiniteNumber(score) or score < 0 or score >= MAX_SAFE_COUNT then
		return false
	end
	if not isFiniteNumber(cleared) or cleared < 0 or cleared >= MAX_SAFE_COUNT then
		cleared = 0
	end
	score = math.floor(score)
	cleared = math.floor(cleared)
	local profile = profileOf(player)
	local kind = team and "Team" or "Solo"
	local better = score > profile.Best[kind]
	if better then
		profile.Best[kind] = score
	end
	if better or cleared > profile.Cleared then
		profile.Cleared = math.max(profile.Cleared, cleared)
		publish(player, profile)
		requestSave(player.UserId)
	end
	return better
end

-- Pays for a match that counted: its own coins up to the daily cap, and every quest it finished.
function PlayerDataManager.FinishMatch(player: Player, coins: number, deeds: Daily.Deeds): { Coins: number, Capped: boolean, Quests: number, QuestCoins: number }
	if not isFiniteNumber(coins) or coins < 0 then
		coins = 0
	else
		coins = math.min(math.floor(coins), MAX_SAFE_COUNT)
	end
	local profile = profileOf(player)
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

	local capped = paid < coins
	local mult = 1.0
	local has = perks[player.UserId] or {}
	if has.DoubleCoins then
		mult *= 2.0
	end
	if has.VIP and restricted[player.UserId] == false then -- where paid random items are restricted VIP is only the tag
		mult *= 1.10
	end
	if has.MonthlyHeroPass then
		mult *= 1.25
	end
	if mult > 1.0 then
		paid = math.floor(paid * mult + 0.5)
		questCoins = math.floor(questCoins * mult + 0.5)
	end

	profile.Coins += paid + questCoins
	dirtyFlags[player.UserId] = true
	if quests > 0 then
		requestSave(player.UserId)
	end
	return { Coins = paid, Capped = capped, Quests = quests, QuestCoins = questCoins }
end

-- Draws `n` times. The answer describes the best of them, and lists all of them when there are several.
local function draw(n: number, once: () -> any): any
	local all, best, refund = {}, nil :: any, 0
	local copies, shards = 0, 0 -- heroes only
	for i = 1, n do
		local r = once()
		all[i] = r
		refund += r.Refund
		copies += r.DupeAdded or 0
		shards += r.ShardsAdded or 0
		local rank, top = GameConfig.RarityRank[r.Rarity] or 0, best and GameConfig.RarityRank[best.Rarity] or -1
		if rank > top or rank == top and best.IsDuplicate and not r.IsDuplicate then
			best = r
		end
	end
	local res = table.clone(best)
	res.Success = true
	if n > 1 then
		res.Rolls, res.Refund = all, refund
		if res.HeroId then
			res.DupeAdded, res.ShardsAdded, res.CoinRefund = copies, shards, refund
		end
	end
	return res
end

function PlayerDataManager.RollGacha(player: Player, count: any, auto: any): { [string]: any }
	return withMutationLock(player, "RollGacha", function(profile)
		if not isExactRollCount(count) then
			return {
				Success = false,
				Message = "Invalid summon count",
				Coins = profile.Coins,
				Profile = playerView(profile),
			}
		end

		local n = count :: number
		local problem = autoRefused(player, profile, auto) or pay(player, profile, GameConfig.GachaPool.ROLL_COST * n)
		if problem then
			return problem
		end

		local res = draw(n, function()
			local style = rollWeightedStyle()
			local isDuplicate = table.find(profile.UnlockedStyles, style.Id) ~= nil
			if not isDuplicate then
				table.insert(profile.UnlockedStyles, style.Id)
			end
			return { StyleId = style.Id, Rarity = style.Rarity, IsDuplicate = isDuplicate, Refund = isDuplicate and GameConfig.GachaPool.DUPLICATE_REFUND or 0 }
		end)
		profile.Coins += res.Refund
		requestSave(player.UserId)

		res.Coins, res.Profile = profile.Coins, playerView(profile)
		return res
	end)
end

local meetsPity = BannerTarget.MeetsPity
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

-- One pull of a hero: a new one joins, a known one leaves a copy, and a copy of a finished one breaks into shards.
local function receiveHero(profile: PlayerProfile, hero: any): any
	local r = { HeroId = hero.Id, Rarity = hero.Rarity, IsDuplicate = false, IsDupe = false, DupeAdded = 0, ShardsAdded = 0, CoinRefund = 0, Refund = 0 }
	if not table.find(profile.UnlockedHeroes, hero.Id) then
		table.insert(profile.UnlockedHeroes, hero.Id)
		return r
	end
	r.IsDuplicate, r.IsDupe = true, true
	if (profile.Awaken[hero.Id] or 0) < Awakening.MAX_LEVEL then
		profile.Dupes[hero.Id] = (profile.Dupes[hero.Id] or 0) + 1
		r.DupeAdded = 1
		return r
	end
	local rank = GameConfig.RarityRank[hero.Rarity]
	r.ShardsAdded = Awakening.ShardValue[hero.Rarity]
	profile.Shards += r.ShardsAdded
	profile.ShardTier = math.max(profile.ShardTier, rank)
	for _, id in profile.UnlockedHeroes do
		if GameConfig.RarityRank[GameConfig.HeroById[id].Rarity] <= rank and (profile.Awaken[id] or 0) < Awakening.MAX_LEVEL then
			return r -- somebody can still use the shards
		end
	end
	r.CoinRefund, r.Refund = Awakening.MAXED_COIN_REFUND, Awakening.MAXED_COIN_REFUND
	return r
end
PlayerDataManager._ReceiveHero = receiveHero -- summon test hook
PlayerDataManager._SanitizeProfile = sanitizeProfile -- migration test hook

-- One summon on a banner: the draw, the player's target, the guarantee.
local function summon(profile: PlayerProfile, pool: any, random: () -> number): any
	local since = (profile.Pity[pool.Id] or 0) + 1
	local hero = rollWeightedHero(pool, since >= pool.Pity)
	if pool.Id == BannerTarget.BANNER then
		hero = BannerTarget.Resolve(hero, profile.BannerTarget, profile.TargetGuaranteed, random) -- same rarity: the guarantee below sees no difference
	end
	profile.Pity[pool.Id] = meetsPity(pool, hero) and 0 or math.min(since, pool.Pity - 1)
	return hero
end
PlayerDataManager._Summon = summon -- target test hook

-- ให้ของขวัญผู้เล่นใหม่ ต้องเรียกข้างใน withMutationLock เท่านั้น: ธงกับของขวัญเปลี่ยนพร้อมกันและไม่มีจุด yield
-- เซฟที่โหลดไม่สำเร็จหรือเขียนไม่ได้ไม่ได้ของขวัญ (เข้าใหม่แล้วค่อยได้)
local function giveStarterGift(player: Player, profile: PlayerProfile)
	if profile.StarterGiftV1 or readOnly[player.UserId] then
		return
	end
	profile.StarterGiftV1 = true
	profile.StarterPull = true
	profile.GiftTickets += StarterGift.TICKETS
	requestSave(player.UserId)
	refresh(player)
end

-- ตอนเข้าเกม และทุกรอบ autosave เผื่อครั้งแรกชนกับคำสั่งอื่น
local function starterGiftOnJoin(player: Player)
	local profile = profiles[player.UserId]
	if not profile or profile.StarterGiftV1 or loading[player.UserId] or readOnly[player.UserId] then
		return
	end
	withMutationLock(player, "StarterGift", function(p)
		giveStarterGift(player, p)
		return { Success = true }
	end)
end

-- ส่วนท้ายของการสุ่มฮีโร่ทุกแบบ
local function finishHeroRoll(player: Player, profile: PlayerProfile, res: any): any
	profile.Coins += res.Refund
	if profile.EquippedHero == "" then
		profile.EquippedHero = res.HeroId
		publish(player, profile)
	end
	requestSave(player.UserId)
	res.Coins, res.Profile = profile.Coins, playerView(profile)
	return res
end

-- ใช้สิทธิ์สุ่มการันตี (อยู่ใน withMutationLock แล้ว) ไม่แตะตัวนับการันตีและไม่ใช้ตัวเป้าหมายของตู้
local function useStarterPull(player: Player, profile: PlayerProfile): any
	local hero = StarterGift.Roll(math.random)
	profile.StarterPull = false
	local res = draw(1, function()
		return receiveHero(profile, hero)
	end)
	res.UsedTicket, res.StarterPull = false, true
	return finishHeroRoll(player, profile, res)
end

-- ผู้เล่นกดรับการสุ่มการันตี ไม่มีพารามิเตอร์: ไคลเอนต์เลือกตู้หรือตัวละครไม่ได้
function PlayerDataManager.ClaimStarterPull(player: Player): { [string]: any }
	return withMutationLock(player, "ClaimStarterPull", function(profile)
		giveStarterGift(player, profile)
		if not profile.StarterPull or readOnly[player.UserId] then
			return { Success = false, Message = "No starter gift summon remaining", Coins = profile.Coins, Profile = playerView(profile) }
		end
		return useStarterPull(player, profile)
	end)
end

function PlayerDataManager.RollHero(player: Player, bannerId: any, count: any, auto: any): { [string]: any }
	return withMutationLock(player, "RollHero", function(profile)
		if not isValidId(bannerId) then
			return {
				Success = false,
				Message = "Banner not found",
				Coins = profile.Coins,
				Profile = playerView(profile),
			}
		end
		local pool = GameConfig.BannerById[bannerId :: string]
		if not pool then
			return {
				Success = false,
				Message = "Banner not found",
				Coins = profile.Coins,
				Profile = playerView(profile),
			}
		end
		if not isExactRollCount(count) then
			return {
				Success = false,
				Message = "Invalid summon count",
				Coins = profile.Coins,
				Profile = playerView(profile),
			}
		end

		local banner = GameConfig.HeroBanner
		local n = count :: number
		local free = #profile.UnlockedHeroes == 0 and n == 1 -- the first hero, and that one comes alone
		giveStarterGift(player, profile) -- เผื่อกดสุ่มก่อนที่ของขวัญตอนเข้าเกมจะมาถึง
		if free and profile.StarterPull and not readOnly[player.UserId] then -- ตัวแรกฟรีคือการสุ่มการันตีของขวัญ
			return autoRefused(player, profile, auto) or useStarterPull(player, profile)
		end
		-- ตั๋วของขวัญใช้ก่อนตั๋วพาส เพราะใช้ได้แค่ตู้ Standard และใช้ได้ทุกภูมิภาค (ไม่ใช่ของที่ซื้อ) ปุ่ม x10 ไม่ใช้ตั๋ว
		local gift = not free and n == 1 and pool.Id == StarterGift.BANNER and profile.GiftTickets > 0
		-- a ticket is bought with the subscription, so it counts as a paid random item too
		local ticket = not free and not gift and n == 1 and profile.HeroTickets > 0 and restricted[player.UserId] == false
		local problem = autoRefused(player, profile, auto) or pay(player, profile, if free or gift or ticket then 0 else banner.ROLL_COST * n)
		if problem then
			return problem
		end
		if gift then
			profile.GiftTickets -= 1
		elseif ticket then
			profile.HeroTickets -= 1
		end
		local res = draw(n, function()
			return receiveHero(profile, summon(profile, pool, math.random))
		end)
		res.UsedTicket, res.UsedGiftTicket = ticket, gift
		return finishHeroRoll(player, profile, res)
	end)
end

-- Whom to aim for on the Standard banner. Neither the guarantee counter nor a missed 50/50 is touched: both carry over.
function PlayerDataManager.SetBannerTarget(player: Player, rarity: any, heroId: any): { [string]: any }
	return withMutationLock(player, "SetBannerTarget", function(profile)
		if not isValidId(rarity) or not isValidId(heroId) or not BannerTarget.IsValid(rarity, heroId) then
			return { Success = false, Message = "Cannot target this hero", Profile = playerView(profile) }
		end
		if profile.BannerTarget[rarity] ~= heroId then
			profile.BannerTarget[rarity] = heroId
			requestSave(player.UserId)
		end
		return { Success = true, Profile = playerView(profile) }
	end)
end

function PlayerDataManager.EquipBallStyle(player: Player, styleId: any): { [string]: any }
	if not allowRate(player.UserId, "EquipBallStyle") then
		return { Success = false, Busy = true, Message = "Slow down! Please wait a moment." }
	end
	local profile = profileOf(player)
	if away(player.UserId) then
		return { Success = false, Busy = true, Message = "Teleporting to arena, please wait..." }
	end

	if not isValidId(styleId) then
		return {
			Success = false,
			Message = "Ball style not found",
			Profile = playerView(profile),
		}
	end

	local id = styleId :: string
	local styleCfg = GameConfig.GachaPool.ById[id]
	if not styleCfg then
		return {
			Success = false,
			Message = "Ball style not found",
			Profile = playerView(profile),
		}
	end

	if not mayUse(profile.UnlockedStyles, id, GameConfig.GachaPool.ById) then
		return {
			Success = false,
			Message = "You don't own this ball style",
			Profile = playerView(profile),
		}
	end

	profile.EquippedStyle = id
	publish(player, profile)
	requestSave(player.UserId)

	return {
		Success = true,
		EquippedStyle = id,
		Profile = playerView(profile),
	}
end

function PlayerDataManager.EquipHero(player: Player, heroId: any): { [string]: any }
	if not allowRate(player.UserId, "EquipHero") then
		return { Success = false, Busy = true, Message = "Slow down! Please wait a moment." }
	end
	local profile = profileOf(player)
	if away(player.UserId) then
		return { Success = false, Busy = true, Message = "Teleporting to arena, please wait..." }
	end

	if not isValidId(heroId) then
		return {
			Success = false,
			Message = "Hero not found",
			Profile = playerView(profile),
		}
	end

	local id = heroId :: string
	local heroCfg = GameConfig.HeroById[id]
	if not heroCfg then
		return {
			Success = false,
			Message = "Hero not found",
			Profile = playerView(profile),
		}
	end

	if not mayUse(profile.UnlockedHeroes, id, GameConfig.HeroById) then
		return {
			Success = false,
			Message = "You don't own this hero",
			Profile = playerView(profile),
		}
	end

	profile.EquippedHero = id
	publish(player, profile)
	requestSave(player.UserId)

	return {
		Success = true,
		EquippedHero = id,
		Hero = heroCfg,
		Profile = playerView(profile),
	}
end

------------------------------------------------------------------ awakening
function PlayerDataManager.GetAwakenLevel(player: Player, heroId: string): number
	local profile = profileOf(player)
	return Awakening.IsReleased(heroId) and profile.Awaken[heroId] or 0
end

-- One at a time for each player, and not faster than the button can sensibly be pressed.
local function awakening(player: Player, action: string, change: (PlayerProfile) -> (string?, { [string]: any }?)): { [string]: any }
	return withMutationLock(player, action, function(profile)
		local now = os.clock()
		if now < (awakenBusy[player.UserId] or 0) then
			return { Success = false, Busy = true, Message = "Please wait...", Profile = playerView(profile) }
		end
		awakenBusy[player.UserId] = now + AWAKEN_PAUSE
		local problem, res = change(profile) -- never yields: nothing else can touch the profile in between
		if problem then
			return { Success = false, Message = problem, Profile = playerView(profile) }
		end
		requestSave(player.UserId)
		local answer: { [string]: any } = res or {}
		answer.Success, answer.Profile = true, playerView(profile)
		return answer
	end)
end

function PlayerDataManager.AwakenHero(player: Player, heroId: any): { [string]: any }
	return awakening(player, "AwakenHero", function(profile)
		if not isValidId(heroId) then
			return "Hero not found"
		end
		local id = heroId :: string
		local hero = GameConfig.HeroById[id]
		if not hero then
			return "Hero not found"
		elseif not Awakening.IsReleased(id) then
			return "This hero cannot be awakened yet"
		elseif not mayUse(profile.UnlockedHeroes, id, GameConfig.HeroById) then
			return "You don't own this hero"
		end
		local level = profile.Awaken[id] or 0
		local cost = Awakening.CostForNext(hero.Rarity, level)
		if level >= Awakening.MAX_LEVEL or not cost or cost <= 0 then
			return "Already max awakened"
		end
		-- copies first, then shards. Nothing else pays for it
		local have = math.max(0, profile.Dupes[id] or 0)
		local copies = math.min(have, cost)
		local shards = cost - copies
		if shards > 0 and (not Awakening.CanUseShards(profile.ShardTier, hero.Rarity) or profile.Shards < shards) then
			local usable = Awakening.CanUseShards(profile.ShardTier, hero.Rarity) and profile.Shards or 0
			return string.format("Need %d more shards", shards - usable)
		end
		local remainingDupes = have - copies
		profile.Dupes[id] = if remainingDupes > 0 then remainingDupes else nil
		profile.Shards = math.max(0, profile.Shards - shards)
		profile.Awaken[id] = level + 1
		return nil, { HeroId = id, Level = level + 1, UsedDupes = copies, UsedShards = shards }
	end)
end

function PlayerDataManager.ConvertDupeToShards(player: Player, heroId: any, count: any): { [string]: any }
	return awakening(player, "ConvertDupeToShards", function(profile)
		if not isValidId(heroId) then
			return "Hero not found"
		end
		local id = heroId :: string
		local hero = GameConfig.HeroById[id]
		if not hero then
			return "Hero not found"
		end
		if not isFiniteNumber(count) or count < 1 or count > 1e9 or count ~= math.floor(count) then
			return "Invalid amount"
		end
		local n = count :: number
		if not Awakening.IsReleased(id) then
			return "This hero cannot be awakened yet"
		elseif (profile.Awaken[id] or 0) < Awakening.MAX_LEVEL then
			return "Reach A6 first to convert dupes into shards"
		end
		local have = math.max(0, profile.Dupes[id] or 0)
		if n > have then
			return "Not enough dupes"
		end
		local shardVal = Awakening.ShardValue[hero.Rarity]
		if type(shardVal) ~= "number" or shardVal <= 0 then
			return "Invalid amount"
		end
		local shards = n * shardVal
		if profile.Shards + shards >= MAX_SAFE_COUNT then
			return "Shard limit reached"
		end
		local remainingDupes = have - n
		profile.Dupes[id] = if remainingDupes > 0 then remainingDupes else nil
		profile.Shards += shards
		profile.ShardTier = math.max(profile.ShardTier, GameConfig.RarityRank[hero.Rarity])
		return nil, { HeroId = id, ShardsAdded = shards }
	end)
end

------------------------------------------------------------------ monetization (game passes, subscriptions, developer products)
local NOT_YET, GRANTED = Enum.ProductPurchaseDecision.NotProcessedYet, Enum.ProductPurchaseDecision.PurchaseGranted

local function grantPerk(player: Player, id: string, on: boolean)
	local mine = perks[player.UserId] or {}
	perks[player.UserId] = mine
	mine[id] = on or nil
end

local function say(player: Player, message: string)
	(Remotes.Notice :: RemoteEvent):FireClient(player, message)
end

-- The daily gifts of VIP and of the subscription, once per UTC day each. Called on arrival, when a perk comes, and every
-- now and then for whoever plays past midnight. Days compare as text; never pays for a day before the last one paid.
local function claimDaily(player: Player)
	local userId = player.UserId
	local profile, has = profiles[userId], perks[userId]
	if not profile or not has or loading[userId] or readOnly[userId] or away(userId) or player.Parent ~= Players then
		return
	end
	local day = os.date("!%Y-%m-%d") :: string
	local got = {}
	if has.VIP and profile.VipDay < day and restricted[userId] == false then
		profile.VipDay = day
		profile.Coins += ShopConfig.VIP_DAILY_COINS
		table.insert(got, string.format("VIP Daily +%d Coins", ShopConfig.VIP_DAILY_COINS))
	end
	if has.MonthlyHeroPass and profile.HeroTicketDay < day and restricted[userId] == false then
		profile.HeroTicketDay = day
		profile.HeroTickets += 1
		table.insert(got, "Hero Pass Daily +1 Hero Ticket")
	end
	if #got > 0 then
		requestSave(userId)
		refresh(player)
		local waiting = gifts[userId]
		if waiting then
			table.move(got, 1, #got, #waiting + 1, waiting)
			return
		end
		gifts[userId] = got
		task.delay(3, function()
			if gifts[userId] == got then
				gifts[userId] = nil
				say(player, "Claimed! " .. table.concat(got, " · "))
			end
		end)
	end
end

-- Asks Roblox whether this player may take part in paid random items. No answer counts as "may not", until one comes.
local function syncPolicy(player: Player)
	task.spawn(function()
		local userId = player.UserId
		local try = 0
		while player.Parent == Players do
			try += 1
			local ok, info = pcall(function()
				return PolicyService:GetPolicyInfoForPlayerAsync(player)
			end)
			if player.Parent ~= Players then
				return
			end
			local known = ok and type(info) == "table" and type(info.ArePaidRandomItemsRestricted) == "boolean"
			if known or try >= 3 then
				restricted[userId] = if known then info.ArePaidRandomItemsRestricted else true
				player:SetAttribute("PaidRandomRestricted", restricted[userId])
			end
			if known then
				claimDaily(player)
				return
			end
			task.wait(if try < 3 then try * 2 else 60)
		end
	end)
end

local function applyGamePass(player: Player, profile: PlayerProfile, pass: ShopConfig.GamePassEntry)
	if profiles[player.UserId] ~= profile or player.Parent ~= Players or away(player.UserId) then
		return -- on their way out: every arrival asks Roblox again
	end
	grantPerk(player, pass.Id, true)
	player:SetAttribute("Pass_" .. pass.Id, true)
	local changed = false
	if pass.Id == "HauntedSwordsman" then
		if not table.find(profile.UnlockedHeroes, "HauntedSwordsman") then
			table.insert(profile.UnlockedHeroes, "HauntedSwordsman")
			changed = true
		end
	end
	if changed then
		requestSave(player.UserId)
		refresh(player)
	end
	claimDaily(player)
end

-- Whether Roblox itself says they own it. Asks again when the answer does not come, and with `expected` also when it is no.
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

local function syncSubscription(player: Player)
	local sub = ShopConfig.Subscription
	if not sub or sub.SubscriptionId == "" then
		return
	end
	task.spawn(function()
		for try = 1, 3 do
			local ok, status = pcall(function()
				return MarketplaceService:GetUserSubscriptionStatusAsync(player, sub.SubscriptionId)
			end)
			if player.Parent ~= Players then
				return
			end
			if ok then
				local isSubscribed = type(status) == "table" and status.IsSubscribed == true
				grantPerk(player, "MonthlyHeroPass", isSubscribed)
				player:SetAttribute("Sub_MonthlyHeroPass", isSubscribed)
				claimDaily(player)
				return
			end
			task.wait(try * 2)
		end
	end)
end

-- Roblox asks this for every purchase until it hears PurchaseGranted, also after a rejoin or on another server.
-- All products in ShopConfig.Products are handled idempotently by PurchaseId.
function PlayerDataManager.ProcessReceipt(receipt: any): Enum.ProductPurchaseDecision
	if type(receipt) ~= "table" then
		return NOT_YET
	end
	local prodId = tonumber(receipt.ProductId)
	if not prodId or not isFiniteNumber(prodId) or prodId <= 0 or prodId ~= math.floor(prodId) then
		return NOT_YET
	end
	local shopProd = ShopConfig.ProductByProductId[prodId]
	if not shopProd then
		return NOT_YET -- nothing we know how to hand out
	end
	local userId = receipt.PlayerId
	if not isFiniteNumber(userId) or userId <= 0 or userId ~= math.floor(userId) then
		return NOT_YET
	end
	if receipt.PurchaseId == nil then
		return NOT_YET
	end
	local purchase = tostring(receipt.PurchaseId)
	if purchase == "" or #purchase > 128 then
		return NOT_YET
	end
	local player, profile = Players:GetPlayerByUserId(userId), profiles[userId]
	if not player or not profile or loading[userId] or readOnly[userId] or away(userId) then
		return NOT_YET -- no save to put it in: asked again when they come back
	end
	if not table.find(profile.Receipts, purchase) then
		-- The shop offers the starter pack once, but a second purchase that got through was paid for with Robux and Roblox
		-- does not give those back: it gets its coins like any other pack.
		table.insert(profile.Receipts, purchase)
		while #profile.Receipts > RECEIPTS_KEPT do
			table.remove(profile.Receipts, 1)
		end
		if restricted[userId] ~= false then -- the shop does not offer it to them. Paid is paid: they get it, but cannot gamble it
			warn(string.format("[PlayerDataManager] %d bought %s although paid random items are restricted", userId, shopProd.Id))
		end
		local coins, message = shopProd.Coins or 0, ""
		if shopProd.StarterPack then
			if not profile.StarterPackBought then
				local styles = starterStyles(profile)
				if #styles > 0 then
					local style = GameConfig.GachaPool.ById[styles[math.random(#styles)]]
					table.insert(profile.UnlockedStyles, style.Id)
					message = string.format(" + %s Ball (%s)", style.Name, style.Rarity)
				else
					coins += ShopConfig.STARTER_BONUS_COINS
				end
			end
			profile.StarterPackBought = true
			player:SetAttribute("StarterPackBought", true)
		elseif coins > 0 and not profile.FirstCoinBonusUsed then
			coins *= ShopConfig.FIRST_COIN_MULT
			profile.FirstCoinBonusUsed = true
			player:SetAttribute("FirstCoinBonusUsed", true)
			message = " (First-Time 2x!)"
		end
		profile.Coins += coins
		profile.PaidCoins += coins
		refresh(player)
		say(player, string.format("Thank you! Received %d Coins%s", coins, message))
	end
	local _, stored = saveProfile(userId)
	return stored and GRANTED or NOT_YET
end

function PlayerDataManager.Init()
	if initialized then
		return
	end
	initialized = true

	Players.PlayerAdded:Connect(function(player: Player)
		local p = loadProfile(player)
		publish(player, p)
		starterGiftOnJoin(player)
		syncPolicy(player)
		syncGamePasses(player, p)
		syncSubscription(player)
	end)

	pcall(function()
		Players.UserSubscriptionStatusChanged:Connect(function(player: Player, subscriptionId: string)
			local sub = ShopConfig.Subscription
			if sub and subscriptionId == sub.SubscriptionId then
				syncSubscription(player)
			end
		end)
	end)

	local asking: { [string]: boolean } = {}
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, passId: number, purchased: boolean)
		if not purchased then
			return
		end
		local pass = ShopConfig.PassByPassId[passId]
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
	end)

	local leaving = 0
	Players.PlayerRemoving:Connect(function(player: Player)
		local userId = player.UserId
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
	end)

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for _, player in Players:GetPlayers() do
				starterGiftOnJoin(player)
				claimDaily(player) -- playing past midnight
			end
			for userId in table.clone(profiles) do
				saveProfile(userId) -- also shows other servers that this one is alive
			end
		end
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		local p = loadProfile(player)
		publish(player, p)
		starterGiftOnJoin(player)
		syncPolicy(player)
		syncGamePasses(player, p)
		syncSubscription(player)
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
		if not allowRate(player.UserId, "SetAudio") then
			return
		end
		local profile = profiles[player.UserId]
		if not profile then
			return
		end
		local parsed = parseAudioEvent(raw)
		if parsed then
			profile.Audio = parsed
			dirtyFlags[player.UserId] = true
		end
	end)

	local getProfileFn = Remotes.GetProfile :: RemoteFunction
	getProfileFn.OnServerInvoke = function(player: Player)
		if not allowRate(player.UserId, "GetProfile") then
			return nil
		end
		return PlayerDataManager.GetProfile(player)
	end

	local rollGachaFn = Remotes.RollGacha :: RemoteFunction
	rollGachaFn.OnServerInvoke = function(player: Player, count: any, auto: any)
		return PlayerDataManager.RollGacha(player, count, auto)
	end

	local rollHeroFn = Remotes.RollHero :: RemoteFunction
	rollHeroFn.OnServerInvoke = function(player: Player, bannerId: any, count: any, auto: any)
		return PlayerDataManager.RollHero(player, bannerId, count, auto)
	end

	local equipFn = Remotes.EquipBallStyle :: RemoteFunction
	equipFn.OnServerInvoke = function(player: Player, styleId: any)
		return PlayerDataManager.EquipBallStyle(player, styleId)
	end

	local equipHeroFn = Remotes.EquipHero :: RemoteFunction
	equipHeroFn.OnServerInvoke = function(player: Player, heroId: any)
		return PlayerDataManager.EquipHero(player, heroId)
	end

	;(Remotes.ClaimStarterPull :: RemoteFunction).OnServerInvoke = function(player: Player)
		return PlayerDataManager.ClaimStarterPull(player)
	end
	;(Remotes.AwakenHero :: RemoteFunction).OnServerInvoke = function(player: Player, heroId: any)
		return PlayerDataManager.AwakenHero(player, heroId)
	end
	;(Remotes.SetBannerTarget :: RemoteFunction).OnServerInvoke = function(player: Player, rarity: any, heroId: any)
		return PlayerDataManager.SetBannerTarget(player, rarity, heroId)
	end
	;(Remotes.ConvertDupeToShards :: RemoteFunction).OnServerInvoke = function(player: Player, heroId: any, count: any)
		return PlayerDataManager.ConvertDupeToShards(player, heroId, count)
	end
	MarketplaceService.ProcessReceipt = PlayerDataManager.ProcessReceipt -- the only place in the game that sets it
end

return PlayerDataManager
