--!strict
-- Manages player Coins, Unlocked Ball Styles, Equipped Ball Style, Heroes, and Gacha rolls.
-- Uses DataStoreService keyed by "Player_" .. UserId with Studio-safe in-memory fallback.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local PlayerDataManager = {}

export type PlayerProfile = {
	Coins: number,
	UnlockedStyles: { string },
	EquippedStyle: string,
	UnlockedHeroes: { string },
	EquippedHero: string,
	Pity: { [string]: number }, -- per banner: summons since the last guaranteed-class hero
}

local DATASTORE_NAME = "AnimeBreakout_PlayerData_v1"
local STARTING_COINS = 250
local DUPLICATE_REFUND = 50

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
local initialized = false

local function getDefaultUnlockedHeroes(): { string }
	local list: { string } = {}
	for _, hero in ipairs(GameConfig.Heroes) do
		if hero.UnlockedByDefault then
			table.insert(list, hero.Id)
		end
	end
	if #list == 0 then
		table.insert(list, GameConfig.STARTER_HERO)
	end
	return list
end

local function createDefaultProfile(): PlayerProfile
	return {
		Coins = STARTING_COINS,
		UnlockedStyles = { GameConfig.GachaPool.StarterId },
		EquippedStyle = GameConfig.GachaPool.StarterId,
		UnlockedHeroes = getDefaultUnlockedHeroes(),
		EquippedHero = GameConfig.STARTER_HERO,
		Pity = {},
	}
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

	-- Ball Styles
	local unlocked: { string } = {}
	local seen: { [string]: boolean } = {}

	local starterId = GameConfig.GachaPool.StarterId
	seen[starterId] = true
	table.insert(unlocked, starterId)

	if type(raw.UnlockedStyles) == "table" then
		for _, styleId in ipairs(raw.UnlockedStyles) do
			if type(styleId) == "string" and GameConfig.GachaPool.ById[styleId] and not seen[styleId] then
				seen[styleId] = true
				table.insert(unlocked, styleId)
			end
		end
	end
	profile.UnlockedStyles = unlocked

	if type(raw.EquippedStyle) == "string" and seen[raw.EquippedStyle] then
		profile.EquippedStyle = raw.EquippedStyle
	else
		profile.EquippedStyle = starterId
	end

	-- Heroes (always ensure all UnlockedByDefault heroes are unlocked)
	local unlockedHeroes: { string } = {}
	local seenHero: { [string]: boolean } = {}

	for _, hero in ipairs(GameConfig.Heroes) do
		if hero.UnlockedByDefault and not seenHero[hero.Id] then
			seenHero[hero.Id] = true
			table.insert(unlockedHeroes, hero.Id)
		end
	end

	if type(raw.UnlockedHeroes) == "table" then
		for _, heroId in ipairs(raw.UnlockedHeroes) do
			if type(heroId) == "string" and GameConfig.HeroById[heroId] and not seenHero[heroId] then
				seenHero[heroId] = true
				table.insert(unlockedHeroes, heroId)
			end
		end
	end
	profile.UnlockedHeroes = unlockedHeroes

	if type(raw.EquippedHero) == "string" and seenHero[raw.EquippedHero] then
		profile.EquippedHero = raw.EquippedHero
	else
		profile.EquippedHero = GameConfig.STARTER_HERO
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
	}
end

local function loadProfile(player: Player): PlayerProfile
	local userId = player.UserId
	if profiles[userId] then
		return profiles[userId]
	end

	local loadedData: any = nil
	if playerStore then
		local key = "Player_" .. tostring(userId)
		local ok, result = pcall(function()
			return (playerStore :: DataStore):GetAsync(key)
		end)
		if ok then
			loadedData = result
		else
			warn(string.format("[PlayerDataManager] GetAsync failed for %s (%d): %s", player.Name, userId, tostring(result)))
		end
	end

	local profile = sanitizeProfile(loadedData)
	profiles[userId] = profile
	dirtyFlags[userId] = false
	return profile
end

local function saveProfile(userId: number)
	local profile = profiles[userId]
	if not profile or not playerStore then
		return
	end

	local key = "Player_" .. tostring(userId)
	local payload = cloneProfile(profile)
	local ok, err = pcall(function()
		(playerStore :: DataStore):SetAsync(key, payload)
	end)
	if ok then
		dirtyFlags[userId] = false
	else
		warn(string.format("[PlayerDataManager] SetAsync failed for %d: %s", userId, tostring(err)))
	end
end

-- Everyone in the plaza sees each other's hero and orb style, so publish them on the Player.
local function publish(player: Player, profile: PlayerProfile)
	player:SetAttribute("Hero", profile.EquippedHero)
	player:SetAttribute("Style", profile.EquippedStyle)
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

function PlayerDataManager.GetProfile(player: Player): PlayerProfile
	local profile = profiles[player.UserId]
	if not profile then
		profile = loadProfile(player)
	end
	return cloneProfile(profile)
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

function PlayerDataManager.GetEquippedHero(player: Player): any
	local profile = profiles[player.UserId]
	if not profile then
		profile = loadProfile(player)
	end
	local hero = GameConfig.HeroById[profile.EquippedHero]
	if not hero then
		hero = GameConfig.HeroById[GameConfig.STARTER_HERO]
	end
	return hero
end

function PlayerDataManager.AddCoins(player: Player, amount: number): number
	if type(amount) ~= "number" or amount == 0 then
		local current = profiles[player.UserId] or loadProfile(player)
		return current.Coins
	end

	local profile = profiles[player.UserId] or loadProfile(player)
	profile.Coins = math.max(0, math.floor(profile.Coins + amount))
	dirtyFlags[player.UserId] = true
	return profile.Coins
end

function PlayerDataManager.RollGacha(player: Player): { [string]: any }
	local profile = profiles[player.UserId] or loadProfile(player)
	local cost = GameConfig.GachaPool.ROLL_COST

	if profile.Coins < cost then
		return {
			Success = false,
			Message = string.format("Need %d Coins to roll!", cost),
			Coins = profile.Coins,
			Profile = cloneProfile(profile),
		}
	end

	profile.Coins -= cost
	local rolledStyle = rollWeightedStyle()
	local isDuplicate = table.find(profile.UnlockedStyles, rolledStyle.Id) ~= nil
	local refund = 0

	if isDuplicate then
		refund = DUPLICATE_REFUND
		profile.Coins += refund
	else
		table.insert(profile.UnlockedStyles, rolledStyle.Id)
	end

	dirtyFlags[player.UserId] = true
	task.spawn(saveProfile, player.UserId)

	return {
		Success = true,
		StyleId = rolledStyle.Id,
		StyleName = rolledStyle.Name,
		Rarity = rolledStyle.Rarity,
		Style = rolledStyle,
		IsDuplicate = isDuplicate,
		Refund = refund,
		Coins = profile.Coins,
		Profile = cloneProfile(profile),
	}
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

function PlayerDataManager.RollHero(player: Player, bannerId: any): { [string]: any }
	local pool = type(bannerId) == "string" and GameConfig.BannerById[bannerId] or GameConfig.BannerById.Standard
	local profile = profiles[player.UserId] or loadProfile(player)
	local banner = GameConfig.HeroBanner
	if profile.Coins < banner.ROLL_COST then
		return {
			Success = false,
			Message = string.format("Need %d Coins to summon!", banner.ROLL_COST),
			Coins = profile.Coins,
			Profile = cloneProfile(profile),
		}
	end

	profile.Coins -= banner.ROLL_COST
	local count = (profile.Pity[pool.Id] or 0) + 1
	local hero = rollWeightedHero(pool, count >= pool.Pity)
	profile.Pity[pool.Id] = meetsPity(pool, hero) and 0 or math.min(count, pool.Pity - 1)
	local isDuplicate = table.find(profile.UnlockedHeroes, hero.Id) ~= nil
	local refund = 0
	if isDuplicate then
		refund = banner.DUPLICATE_REFUND
		profile.Coins += refund
	else
		table.insert(profile.UnlockedHeroes, hero.Id)
	end
	dirtyFlags[player.UserId] = true
	task.spawn(saveProfile, player.UserId)

	return {
		Success = true,
		HeroId = hero.Id,
		Rarity = hero.Rarity,
		IsDuplicate = isDuplicate,
		Refund = refund,
		Coins = profile.Coins,
		Profile = cloneProfile(profile),
	}
end

function PlayerDataManager.EquipBallStyle(player: Player, styleId: any): { [string]: any }
	local profile = profiles[player.UserId] or loadProfile(player)

	if type(styleId) ~= "string" then
		return {
			Success = false,
			Message = "Invalid Ball Style ID.",
			Profile = cloneProfile(profile),
		}
	end

	local styleCfg = GameConfig.GachaPool.ById[styleId]
	if not styleCfg then
		return {
			Success = false,
			Message = "Unknown Ball Style.",
			Profile = cloneProfile(profile),
		}
	end

	if table.find(profile.UnlockedStyles, styleId) == nil then
		return {
			Success = false,
			Message = "Ball Style is locked.",
			Profile = cloneProfile(profile),
		}
	end

	profile.EquippedStyle = styleId
	publish(player, profile)
	dirtyFlags[player.UserId] = true
	task.spawn(saveProfile, player.UserId)

	return {
		Success = true,
		EquippedStyle = styleId,
		Profile = cloneProfile(profile),
	}
end

function PlayerDataManager.EquipHero(player: Player, heroId: any): { [string]: any }
	local profile = profiles[player.UserId] or loadProfile(player)

	if type(heroId) ~= "string" then
		return {
			Success = false,
			Message = "Invalid Hero ID.",
			Profile = cloneProfile(profile),
		}
	end

	local heroCfg = GameConfig.HeroById[heroId]
	if not heroCfg then
		return {
			Success = false,
			Message = "Unknown Hero.",
			Profile = cloneProfile(profile),
		}
	end

	if table.find(profile.UnlockedHeroes, heroId) == nil then
		return {
			Success = false,
			Message = "Hero is locked.",
			Profile = cloneProfile(profile),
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
		Profile = cloneProfile(profile),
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

	Players.PlayerRemoving:Connect(function(player: Player)
		local userId = player.UserId
		if dirtyFlags[userId] then
			saveProfile(userId)
		end
		profiles[userId] = nil
		dirtyFlags[userId] = nil
	end)

	for _, player in ipairs(Players:GetPlayers()) do
		publish(player, loadProfile(player))
	end

	game:BindToClose(function()
		for userId, isDirty in pairs(dirtyFlags) do
			if isDirty then
				saveProfile(userId)
			end
		end
	end)

	local getProfileFn = Remotes.GetProfile :: RemoteFunction
	getProfileFn.OnServerInvoke = function(player: Player)
		return PlayerDataManager.GetProfile(player)
	end

	local rollGachaFn = Remotes.RollGacha :: RemoteFunction
	rollGachaFn.OnServerInvoke = function(player: Player)
		return PlayerDataManager.RollGacha(player)
	end

	local rollHeroFn = Remotes.RollHero :: RemoteFunction
	rollHeroFn.OnServerInvoke = function(player: Player, bannerId: any)
		return PlayerDataManager.RollHero(player, bannerId)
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
