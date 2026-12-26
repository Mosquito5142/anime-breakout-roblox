--!strict
-- The hero a player aims for on the Standard banner, one per rarity. A target never changes how often a rarity comes:
-- it only decides who it is once that rarity was drawn. The server draws with Resolve and the shop prints Effective,
-- so the odds on screen are the ones really in force.
local GameConfig = require(script.Parent:WaitForChild("GameConfig"))

local BannerTarget = {}

export type Targets = { [string]: string } -- rarity to hero id
export type Guaranteed = { [string]: boolean } -- rarity to: missed last time, so the next one is certain
export type Odd = { Hero: any, Chance: number }

BannerTarget.BANNER = "Standard"
BannerTarget.RARITIES = { "Epic", "Legendary", "Mythic", "Prism" }
BannerTarget.CHANCE = 0.5

-- Taken from the banner itself, so the event hero can never be among them.
local pools: { [string]: { any } } = {}
for _, rarity in BannerTarget.RARITIES do
	pools[rarity] = {}
end
for _, o in GameConfig.BannerById[BannerTarget.BANNER].Odds do
	local pool = pools[o.Hero.Rarity]
	if pool and o.Chance > 0 then
		table.insert(pool, o.Hero)
	end
end
for _, pool in pools do
	table.freeze(pool)
end
table.freeze(BannerTarget.RARITIES)

function BannerTarget.Pool(rarity: string): { any }
	return pools[rarity] or {}
end

function BannerTarget.IsValid(rarity: any, heroId: any): boolean
	if type(rarity) ~= "string" or type(heroId) ~= "string" then
		return false
	end
	for _, h in pools[rarity] or {} do
		if h.Id == heroId then
			return true
		end
	end
	return false
end

-- Who joins once `rolled`'s rarity was drawn. Updates `guaranteed`. `random` gives 0 up to 1.
function BannerTarget.Resolve(rolled: any, targets: Targets, guaranteed: Guaranteed, random: () -> number): any
	local rarity = rolled.Rarity
	local want = targets[rarity]
	if not want or not BannerTarget.IsValid(rarity, want) then
		return rolled
	end
	local target = GameConfig.HeroById[want]
	local others = {}
	for _, h in pools[rarity] do
		if h ~= target then
			table.insert(others, h)
		end
	end
	if guaranteed[rarity] or #others == 0 then
		guaranteed[rarity] = nil
		return target
	end
	if random() < BannerTarget.CHANCE then
		return target
	end
	guaranteed[rarity] = true
	return others[math.min(#others, math.floor(random() * #others) + 1)]
end

-- What the banner's guarantee promises: the featured hero, or anything of PityRank and up.
function BannerTarget.MeetsPity(banner: any, hero: any): boolean
	if banner.Featured then
		return hero.Id == banner.Featured
	end
	return GameConfig.RarityRank[hero.Rarity] >= banner.PityRank
end

-- The chance of every hero, in percent, for the very next summon. `forced`: that one is the guaranteed one.
function BannerTarget.Effective(banner: any, targets: Targets, guaranteed: Guaranteed, forced: boolean): { Odd }
	local total = 0
	for _, o in banner.Odds do
		if not forced or BannerTarget.MeetsPity(banner, o.Hero) then
			total += o.Chance
		end
	end
	local tier: { [string]: number } = {}
	local list: { Odd } = {}
	for _, o in banner.Odds do
		local chance = if not forced or BannerTarget.MeetsPity(banner, o.Hero) then o.Chance / total * 100 else 0
		tier[o.Hero.Rarity] = (tier[o.Hero.Rarity] or 0) + chance
		table.insert(list, { Hero = o.Hero, Chance = chance })
	end
	if banner.Id == BannerTarget.BANNER then
		for _, o in list do
			local rarity = o.Hero.Rarity
			local want = targets[rarity]
			if want and BannerTarget.IsValid(rarity, want) then
				local others = #pools[rarity] - 1
				local share = if guaranteed[rarity] or others == 0 then 1 else BannerTarget.CHANCE
				o.Chance = tier[rarity] * (if o.Hero.Id == want then share else (1 - share) / others)
			end
		end
	end
	return list
end

return table.freeze(BannerTarget)
