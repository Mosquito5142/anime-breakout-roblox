import sys; sys.path.insert(0,'tools/claude_runs')
from aw1_patch_server import F
r=F('src/Shared/Remotes.luau')
r.R('	"EquipHero",\n','	"EquipHero",\n	"AwakenHero",\n	"ConvertDupeToShards",\n	"BuyPremiumAwakenItem",\n'); r.save()
g=F('src/Shared/GameConfig.luau')
g.R('	ROLL_COST = 150,\n	DUPLICATE_REFUND = 20,\n','	ROLL_COST = 150, -- a hero they already have becomes a copy to awaken them with, see Shared/Awakening\n'); g.save()
p=F('src/Server/PlayerDataManager.luau')
p.R('local Daily = require(','local Awakening = require(Shared:WaitForChild("Awakening"))\nlocal Daily = require(')
p.R(''' -- Earned: from matches, on that day
}''',''' -- Earned: from matches, on that day
	Awaken: { [string]: number }, -- hero id to level, 1 to 6; not listed = 0
	Dupes: { [string]: number }, -- hero id to copies not yet spent
	Shards: number, -- from copies nobody needed; one stands in for a copy
	ShardTier: number, -- the highest rarity rank they ever came from: they work for that rank and below
	PremiumAwakenItems: number, -- each stands in for a copy of a premium hero
	AwakenVersion: number,
}''')
p.R('local LOAD_TRIES = 5\n','local LOAD_TRIES = 5\nlocal AWAKEN_VERSION = 1\nlocal AWAKEN_PAUSE = 0.4 -- seconds between two awakenings, conversions or purchases of one player\n')
p.R('''Earned = 0, Progress = {} },
	}
end

local function readAudio''','''Earned = 0, Progress = {} },
		Awaken = {},
		Dupes = {},
		Shards = 0,
		ShardTier = 0,
		PremiumAwakenItems = 0,
		AwakenVersion = AWAKEN_VERSION,
	}
end

local function readAudio''')
p.R('''	profile.UnlockedHeroes = unlockedHeroes
''','''	profile.UnlockedHeroes = unlockedHeroes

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
	profile.PremiumAwakenItems = readCount(raw.PremiumAwakenItems)
''')
p.R('''Progress = table.clone(profile.Daily.Progress) },
	}''','''Progress = table.clone(profile.Daily.Progress) },
		Awaken = table.clone(profile.Awaken),
		Dupes = table.clone(profile.Dupes),
		Shards = profile.Shards,
		ShardTier = profile.ShardTier,
		PremiumAwakenItems = profile.PremiumAwakenItems,
		AwakenVersion = profile.AwakenVersion,
	}''')
p.R('''	local all, best, refund = {}, nil :: any, 0
''','''	local all, best, refund = {}, nil :: any, 0
	local copies, shards = 0, 0 -- heroes only
''')
p.R('''		refund += r.Refund
''','''		refund += r.Refund
		copies += r.DupeAdded or 0
		shards += r.ShardsAdded or 0
''')
p.R('''		res.Rolls, res.Refund = all, refund
''','''		res.Rolls, res.Refund = all, refund
		if res.HeroId then
			res.DupeAdded, res.ShardsAdded, res.CoinRefund = copies, shards, refund
		end
''')
p.R('''PlayerDataManager._Roll = rollWeightedHero -- odds test hook
''','''PlayerDataManager._Roll = rollWeightedHero -- odds test hook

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
''')
p.R('''		local isDuplicate = table.find(profile.UnlockedHeroes, hero.Id) ~= nil
		if not isDuplicate then
			table.insert(profile.UnlockedHeroes, hero.Id)
		end
		return { HeroId = hero.Id, Rarity = hero.Rarity, IsDuplicate = isDuplicate, Refund = isDuplicate and banner.DUPLICATE_REFUND or 0 }
''','''		return receiveHero(profile, hero)
''')
p.R('''function PlayerDataManager.Init()
''','''------------------------------------------------------------------ awakening
function PlayerDataManager.GetAwakenLevel(player: Player, heroId: string): number
	local profile = profiles[player.UserId] or loadProfile(player)
	return Awakening.IsReleased(heroId) and profile.Awaken[heroId] or 0
end

-- One at a time for each player, and not faster than the button can sensibly be pressed.
local awakenBusy: { [number]: number } = {}
local function awakening(player: Player, change: (PlayerProfile) -> (string?, { [string]: any }?)): { [string]: any }
	local profile = profiles[player.UserId] or loadProfile(player)
	local now = os.clock()
	if now < (awakenBusy[player.UserId] or 0) then
		return { Success = false, Busy = true, Message = "รอสักครู่", Profile = playerView(profile) }
	end
	awakenBusy[player.UserId] = now + AWAKEN_PAUSE
	local problem, res = change(profile) -- never yields: nothing else can touch the profile in between
	if problem then
		return { Success = false, Message = problem, Profile = playerView(profile) }
	end
	dirtyFlags[player.UserId] = true
	task.spawn(saveProfile, player.UserId)
	local answer: { [string]: any } = res or {}
	answer.Success, answer.Profile = true, playerView(profile)
	return answer
end

function PlayerDataManager.AwakenHero(player: Player, heroId: any): { [string]: any }
	return awakening(player, function(profile)
		local hero = type(heroId) == "string" and GameConfig.HeroById[heroId]
		if not hero then
			return "ไม่พบตัวละครนี้"
		elseif not Awakening.IsReleased(heroId) then
			return "ตัวละครนี้ยังปลุกพลังไม่ได้"
		elseif not mayUse(profile.UnlockedHeroes, heroId, GameConfig.HeroById) then
			return "ยังไม่มีตัวละครนี้"
		end
		local level = profile.Awaken[heroId] or 0
		local cost = Awakening.CostForNext(hero.Rarity, level)
		if level >= Awakening.MAX_LEVEL or not cost then
			return "ปลุกพลังเต็มแล้ว"
		end
		-- copies first, then the premium item, then shards
		local have = profile.Dupes[heroId] or 0
		local copies = math.min(have, cost)
		local items = hero.Premium and math.min(profile.PremiumAwakenItems, cost - copies) or 0
		local shards = cost - copies - items
		if shards > 0 and (not Awakening.CanUseShards(profile.ShardTier, hero.Rarity) or profile.Shards < shards) then
			local usable = Awakening.CanUseShards(profile.ShardTier, hero.Rarity) and profile.Shards or 0
			return string.format("ขาดอีก %d ชิ้น", shards - usable)
		end
		profile.Dupes[heroId] = have > copies and have - copies or nil
		profile.PremiumAwakenItems -= items
		profile.Shards -= shards
		profile.Awaken[heroId] = level + 1
		return nil, { HeroId = heroId, Level = level + 1, UsedDupes = copies, UsedItems = items, UsedShards = shards }
	end)
end

function PlayerDataManager.ConvertDupeToShards(player: Player, heroId: any, count: any): { [string]: any }
	return awakening(player, function(profile)
		local hero = type(heroId) == "string" and GameConfig.HeroById[heroId]
		if not hero then
			return "ไม่พบตัวละครนี้"
		end
		local n = type(count) == "number" and count or 0
		if n ~= n or n < 1 or n % 1 ~= 0 then
			return "จำนวนไม่ถูกต้อง"
		end
		local have = profile.Dupes[heroId] or 0
		if n > have then
			return "สำเนาไม่พอ"
		end
		local shards = n * Awakening.ShardValue[hero.Rarity]
		profile.Dupes[heroId] = have > n and have - n or nil
		profile.Shards += shards
		profile.ShardTier = math.max(profile.ShardTier, GameConfig.RarityRank[hero.Rarity])
		return nil, { HeroId = heroId, ShardsAdded = shards }
	end)
end

function PlayerDataManager.BuyPremiumAwakenItem(player: Player): { [string]: any }
	return awakening(player, function(profile)
		if profile.Coins < Awakening.PREMIUM_ITEM_COST then
			return string.format("ต้องมี %d เหรียญ", Awakening.PREMIUM_ITEM_COST)
		end
		profile.Coins -= Awakening.PREMIUM_ITEM_COST
		profile.PremiumAwakenItems += 1
		return nil, { Coins = profile.Coins, Items = profile.PremiumAwakenItems }
	end)
end

function PlayerDataManager.Init()
''')
p.R('''nil, nil, nil, nil
end
''','''nil, nil, nil, nil
	PlayerDataManager._Forgotten(userId)
end
''')
p.R('''local function forget(userId: number)''','''function PlayerDataManager._Forgotten(_userId: number) end -- see awakenBusy
local function forget(userId: number)''')
p.R('''		return PlayerDataManager.EquipHero(player, heroId)
	end
''','''		return PlayerDataManager.EquipHero(player, heroId)
	end

	;(Remotes.AwakenHero :: RemoteFunction).OnServerInvoke = function(player: Player, heroId: any)
		return PlayerDataManager.AwakenHero(player, heroId)
	end
	;(Remotes.ConvertDupeToShards :: RemoteFunction).OnServerInvoke = function(player: Player, heroId: any, count: any)
		return PlayerDataManager.ConvertDupeToShards(player, heroId, count)
	end
	;(Remotes.BuyPremiumAwakenItem :: RemoteFunction).OnServerInvoke = function(player: Player)
		return PlayerDataManager.BuyPremiumAwakenItem(player)
	end
''')
# simpler: the busy table lives with the other per-player tables
p.R('function PlayerDataManager._Forgotten(_userId: number) end -- see awakenBusy\n','')
p.R('	PlayerDataManager._Forgotten(userId)\n','	awakenBusy[userId] = nil\n')
p.R('local awakenBusy: { [number]: number } = {}\n','')
p.R('local initialized = false\n','local awakenBusy: { [number]: number } = {} -- no awakening before this moment\nlocal initialized = false\n')
p.save()
