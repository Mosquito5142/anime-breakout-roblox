--!strict
-- Shared game configuration for Anime Breakout: Shibuya Incident

local GameConfig = {}

-- The testing phase: everybody may pick every hero and every ball power, and fill their energy at will.
-- Saves do not record any of it as owned. Set to false before the game opens to the public.
GameConfig.TEST_MODE = true

-- World & Arena Geometry
GameConfig.ARENA_ORIGIN = Vector3.new(0, 2, 0)
GameConfig.ARENA_WIDTH = 60
GameConfig.ARENA_DEPTH = 84
GameConfig.PADDLE_Z = 34
GameConfig.LOSE_Z = 40
GameConfig.BOSS_Z = -34
GameConfig.LOBBY_ORIGIN = Vector3.new(-900, 0, 20)

-- Camera (Angled Top-Down)
GameConfig.CAMERA_POSITION = Vector3.new(0, 68, 58)
GameConfig.CAMERA_LOOK_AT = Vector3.new(0, 2, -2)

-- Core Gameplay & Co-op Tuning (Bigger, Slower, Cinematic Anime Pacing)
GameConfig.TEAM_MAX_HEARTS = 5
GameConfig.BALL_BASE_SPEED = 24
GameConfig.BALL_MAX_SPEED = 58
GameConfig.BALL_PACE_PER_SEC = 0.4 -- every second of rally adds this much speed
GameConfig.BALL_PACE_KEEP = 0.5 -- share of that pace kept after losing a heart
GameConfig.BALL_RADIUS = 2.6
GameConfig.BALL_BASE_DAMAGE = 25

GameConfig.HITSTOP_BOUNCE = 0.06
GameConfig.HITSTOP_ULTIMATE = 0.45

GameConfig.PADDLE_WIDTH = 12
GameConfig.PADDLE_DEPTH = 1.8
GameConfig.PADDLE_HEIGHT = 2.4
GameConfig.PADDLE_MIN_X = -23
GameConfig.PADDLE_MAX_X = 23
GameConfig.PADDLE_MOVE_SPEED = 24

GameConfig.DASH_COOLDOWN = 2.5
GameConfig.DASH_DISTANCE = 10
GameConfig.DASH_DURATION = 0.2
GameConfig.DASH_IFRAMES = 0.35

GameConfig.ALLEY_OOP_SPEED_MULT = 1.35
GameConfig.ALLEY_OOP_DMG_MULT = 1.5
GameConfig.ALLEY_OOP_DURATION = 4.0

GameConfig.ENERGY_MAX = 100
GameConfig.TEAM_SYNC_MAX = 100
GameConfig.PARTY_CIRCLES = { Vector3.new(-924, 0.03, -1), Vector3.new(-900, 0.03, -1), Vector3.new(-876, 0.03, -1) } -- lobby gathering spots
GameConfig.STARTING_COINS = 150
-- Cars the boss hurls into the open middle of the street. They stay there as obstacles until broken.
GameConfig.CAR_MAX = 5 -- on the street at once
GameConfig.CAR_MIN_Z, GameConfig.CAR_MAX_Z = 5, 17 -- between the blocks and the paddles
GameConfig.CAR_SCALE = 0.72
GameConfig.RAID_INTRO = 3.2 -- seconds the match holds still behind the boss title card

-- Anime Ultimates
GameConfig.Ultimates = {
	ShadowClone = {
		Id = "ShadowClone",
		Name = "Shadow Clone Barrage",
		Key = "Q",
		Cost = 50,
		MaxClones = 40,
		Duration = 12,
		Description = "Splits active orbs into up to 40 rapid clone orbs",
	},
	Kamehameha = {
		Id = "Kamehameha",
		Name = "Kamehameha Beam",
		Key = "E",
		Cost = 60,
		Duration = 1.8,
		Width = 6,
		DamagePerTick = 35,
		TickRate = 0.15,
		Description = "Fires a piercing vertical Neon laser beam",
	},
	GiantSpiritBomb = {
		Id = "GiantSpiritBomb",
		Name = "Giant Spirit Bomb",
		Key = "R",
		Cost = 75,
		Duration = 5.0,
		RadiusMult = 4.0,
		DamageMult = 2.5,
		Piercing = true,
		Description = "Enlarges primary orb 4x with piercing power for 5s",
	},
	TeamSync = {
		Id = "TeamSync",
		Name = "Fusion",
		Key = "F",
		Cost = 100,
		UsesTeamGauge = true,
		Description = "Everybody who joins becomes one attack once the gauge is full, see Shared/Fusion",
	},
}

-- One entry per stage, see Stages.Boss. All of them stand on the same spot with the same hitbox, so skills and
-- cameras may go on using ShadowShogun's (that key is Yomigura; it stays for save/script compatibility).
GameConfig.Boss = {
	ShadowShogun = {
		Id = "ShadowShogun",
		Name = "Yomigura",
		Title = "Special-Grade Street Curse",
		MaxHP = 2500,
		Phase2Threshold = 0.5,
		Position = Vector3.new(0, 2, -34),
		HitboxSize = Vector3.new(16, 18, 10),
		Phase1Cadence = 5.5,
		Phase2Cadence = 4.2,
		SlashWaveSpeed = 38,
		SlashWaveWidth = 10,
		StunDuration = 1.5,
		LaserStunDuration = 0.6,
		StunGrace = 1.0, -- seconds after a stun in which nothing can stun again
		EnergyDrain = 15,
		PerfectDodgeEnergy = 25,
		MeteorCountP1 = 2,
		MeteorCountP2 = 3,
		MeteorWarningTime = 1.8,
		MeteorRadius = 6.5,
		LaserWarningTime = 1.6,
		LaserWidth = 10,
		SlowDuration = 1.5,
		SlowMultiplier = 0.5,
	},
	Shirogane = {
		Id = "Shirogane",
		Name = "Shirogane",
		Title = "The Demon King in White",
		Phase2Threshold = 0.5,
		Position = Vector3.new(0, 2, -34),
		HitboxSize = Vector3.new(16, 18, 10),
		Phase1Cadence = 4.8,
		Phase2Cadence = 3.7,
		StunDuration = 1.4,
		LaserStunDuration = 0.6,
		StunGrace = 1.0,
		EnergyDrain = 15,
		PerfectDodgeEnergy = 25,
		SlamWidth = 13, -- a grown fist coming down
		SlamWarning = 1.4,
		SweepWarning = 1.5, -- a grown arm wiping one side of the street
		SweepTime = 0.35,
		SweepWalk = 12, -- studs the furthest player has to walk to get out of it
		LaserLook = "ArmLance", -- the arm shot straight ahead; this one takes a heart
		LaserWarningTime = 1.5,
		LaserWidth = 9,
		HelperGap = 7, -- seconds of peace after a helper has fallen
		ShortShield = 0.65, -- what Utsuro's cut leaves of a shield
		ShortTime = 8,
		IceWidth = 22,
		IceTime = 6,
	},
	Verdan = {
		Id = "Verdan",
		Name = "Verdan",
		Title = "The Sorcerer Beneath the Leaves",
		Position = Vector3.new(0, 2, -34),
		HitboxSize = Vector3.new(16, 18, 10),
		Cadence = 4.6, -- seconds between attacks at the start
		CadenceStep = 0.92, -- times this for every step of damage
		CadenceMin = 1.9,
		RuneHP = 200, -- his shield at every step, against one player
		StunDuration = 1.3,
		LaserStunDuration = 0.6,
		StunGrace = 1.0,
		EnergyDrain = 15,
		PerfectDodgeEnergy = 25,
		Bolts = 2,
		BoltWidth = 7,
		BoltSpeed = 52,
		BoltWarning = 0.6, -- before they leave; the flight takes another second
		LaserLook = "Thorns", -- roots bursting out of one lane; this one takes a heart
		LaserWarningTime = 1.5,
		LaserWidth = 10,
		GateRadius = 4,
		GateWarning = 1.2,
		GateTime = 10,
		HelperGap = 7,
		SpellWarning = 1.1,
		SpellSpeed = 38,
		MirrorTime = 4, -- left is right
		VineTime = 4, -- or until a dash
		Drain = 25,
		Ghosts = 2,
		GhostSpeed = 26,
		GhostDrain = 12,
	},
}

-- Destructible Block Types
GameConfig.BlockTypes = {
	Normal = {
		Id = "Normal",
		MaxHP = 1,
		Color = Color3.fromRGB(220, 95, 75),
		AccentColor = Color3.fromRGB(255, 150, 120),
		Score = 10,
		EnergyGain = 4,
		TeamSyncGain = 2,
		Size = Vector3.new(5.5, 2.2, 2.6),
	},
	Armored = {
		Id = "Armored",
		MaxHP = 3,
		Color = Color3.fromRGB(92, 102, 122),
		AccentColor = Color3.fromRGB(165, 180, 205),
		Score = 30,
		EnergyGain = 8,
		TeamSyncGain = 4,
		Size = Vector3.new(5.5, 2.5, 2.6),
	},
	Bomb = {
		Id = "Bomb",
		MaxHP = 1,
		Color = Color3.fromRGB(235, 65, 45),
		AccentColor = Color3.fromRGB(255, 205, 60),
		Score = 25,
		EnergyGain = 6,
		TeamSyncGain = 5,
		BlastRadius = 10,
		BlastDamage = 2,
		Size = Vector3.new(5.5, 2.4, 2.6),
	},
	Car = { -- thrown by the boss, never part of the opening layout
		Id = "Car",
		Obstacle = true,
		MaxHP = 3,
		Color = Color3.fromRGB(240, 180, 60),
		AccentColor = Color3.fromRGB(255, 225, 140),
		Score = 40,
		EnergyGain = 12,
		TeamSyncGain = 6,
		Size = Vector3.new(7.4, 3.3, 3.6), -- parked sideways
	},
	-- Actor: the block is only the body that balls and skills hit, the stage's script on the client draws who it is.
	-- Obstacle: counts towards CAR_MAX.
	IcePillar = {
		Id = "IcePillar",
		MaxHP = 2,
		Color = Color3.fromRGB(170, 230, 255),
		AccentColor = Color3.fromRGB(225, 250, 255),
		Score = 0,
		EnergyGain = 6,
		TeamSyncGain = 3,
		Actor = true,
		Obstacle = true,
		Size = Vector3.new(5, 9, 3.6),
	},
	Utsuro = {
		Id = "Utsuro",
		MaxHP = 6,
		Color = Color3.fromRGB(120, 70, 170),
		AccentColor = Color3.fromRGB(255, 212, 90),
		Score = 0,
		EnergyGain = 22,
		TeamSyncGain = 12,
		Actor = true,
		Size = Vector3.new(5.5, 11, 4.4),
	},
	Yukihana = {
		Id = "Yukihana",
		MaxHP = 6,
		Color = Color3.fromRGB(170, 230, 255),
		AccentColor = Color3.fromRGB(255, 225, 130),
		Score = 0,
		EnergyGain = 22,
		TeamSyncGain = 12,
		Actor = true,
		Size = Vector3.new(5.5, 14, 4.4),
	},
	Dondoro = {
		Id = "Dondoro",
		MaxHP = 7,
		Color = Color3.fromRGB(70, 150, 230),
		AccentColor = Color3.fromRGB(255, 120, 160),
		Score = 0,
		EnergyGain = 22,
		TeamSyncGain = 12,
		Actor = true,
		Punch = true, -- sends the ball back faster
		Size = Vector3.new(6, 12, 4.4),
	},
	Carmine = {
		Id = "Carmine",
		MaxHP = 6,
		Color = Color3.fromRGB(190, 40, 50),
		AccentColor = Color3.fromRGB(255, 140, 110),
		Score = 0,
		EnergyGain = 22,
		TeamSyncGain = 12,
		Actor = true,
		Size = Vector3.new(5.5, 12, 4.4),
	},
	Mauve = {
		Id = "Mauve",
		MaxHP = 6,
		Color = Color3.fromRGB(110, 60, 170),
		AccentColor = Color3.fromRGB(230, 170, 255),
		Score = 0,
		EnergyGain = 22,
		TeamSyncGain = 12,
		Actor = true,
		Size = Vector3.new(5.5, 12, 4.4),
	},
	Fern = {
		Id = "Fern",
		MaxHP = 7,
		Color = Color3.fromRGB(50, 110, 60),
		AccentColor = Color3.fromRGB(215, 255, 125),
		Score = 0,
		EnergyGain = 22,
		TeamSyncGain = 12,
		Actor = true,
		Size = Vector3.new(5.5, 12, 4.4),
	},
	Energy = {
		Id = "Energy",
		MaxHP = 1,
		Color = Color3.fromRGB(45, 215, 255),
		AccentColor = Color3.fromRGB(185, 250, 255),
		Score = 20,
		EnergyGain = 18,
		TeamSyncGain = 8,
		Size = Vector3.new(5.5, 2.4, 2.6),
	},
}

-- Gacha Pool & Ball Styles (Free In-Game Coins, Transparent Odds)
local ballStyles = {
	{
		Id = "SpiralRasengan",
		Name = "Spiral Rasengan",
		Rarity = "Starter",
		Weight = 0,
		DropRate = 0,
		Color = Color3.fromRGB(50, 210, 255),
		TrailColor = Color3.fromRGB(140, 240, 255),
		BlockDmgMult = 1.0,
		BossDmgMult = 1.0,
		SpeedMult = 1.0,
		EnergyGainMult = 1.0,
		BonusText = "Balanced Starter Orb",
	},
	{
		Id = "CrimsonFireball",
		Name = "Crimson Fireball",
		Rarity = "Common",
		Weight = 64,
		DropRate = 0.64,
		Color = Color3.fromRGB(255, 90, 40),
		TrailColor = Color3.fromRGB(255, 170, 50),
		BlockDmgMult = 1.10,
		BossDmgMult = 1.0,
		SpeedMult = 1.0,
		EnergyGainMult = 1.0,
		BonusText = "+10% Block Damage",
	},
	{
		Id = "ThunderChidori",
		Name = "Thunder Chidori",
		Rarity = "Rare",
		Weight = 25,
		DropRate = 0.25,
		Color = Color3.fromRGB(70, 145, 255),
		TrailColor = Color3.fromRGB(175, 225, 255),
		BlockDmgMult = 1.0,
		BossDmgMult = 1.0,
		SpeedMult = 1.15,
		EnergyGainMult = 1.0,
		BonusText = "+15% Ball Speed",
	},
	{
		Id = "VoidRasenshuriken",
		Name = "Void Rasenshuriken",
		Rarity = "Epic",
		Weight = 9,
		DropRate = 0.09,
		Color = Color3.fromRGB(175, 70, 255),
		TrailColor = Color3.fromRGB(220, 150, 255),
		BlockDmgMult = 1.0,
		BossDmgMult = 1.25,
		SpeedMult = 1.0,
		EnergyGainMult = 1.0,
		BonusText = "+25% Boss Damage",
	},
	{
		Id = "GoldenSpiritOrb",
		Name = "Golden Spirit Orb",
		Rarity = "Mythic",
		Weight = 2,
		DropRate = 0.02,
		Color = Color3.fromRGB(255, 215, 65),
		TrailColor = Color3.fromRGB(255, 248, 210),
		BlockDmgMult = 1.25,
		BossDmgMult = 1.25,
		SpeedMult = 1.05,
		EnergyGainMult = 1.20,
		BonusText = "+20% Energy Gain & +25% Damage",
	},
}

local ballStylesById = {}
for _, style in ipairs(ballStyles) do
	ballStylesById[style.Id] = style
end

GameConfig.GachaPool = {
	ROLL_COST = 100,
	DUPLICATE_REFUND = 15,
	StarterId = "SpiralRasengan",
	BallStyles = ballStyles,
	ById = ballStylesById,
}

-- Stands in wherever some hero has to be shown. Nobody is given it: the first hero comes from the first, free summon.
GameConfig.STARTER_HERO = "Santoryu"

local Roster = require(script.Parent:WaitForChild("Roster"))
local heroes = Roster.Heroes

local heroById = {}
for _, hero in ipairs(heroes) do
	heroById[hero.Id] = hero
end

GameConfig.Heroes = heroes
GameConfig.HeroById = heroById
-- Six rarities, weakest first. Colours are shared by the shop, the capsule and the hero pages.
GameConfig.Rarities = {
	{ Id = "Common", Color = Color3.fromHex("4AA8FF"), Kanji = "並" }, -- blue
	{ Id = "Rare", Color = Color3.fromHex("46D67A"), Kanji = "稀" }, -- green
	{ Id = "Epic", Color = Color3.fromHex("B04BFF"), Kanji = "極" }, -- purple
	{ Id = "Legendary", Color = Color3.fromHex("FFC62E"), Kanji = "伝" }, -- gold
	{ Id = "Mythic", Color = Color3.fromHex("FF3B4E"), Kanji = "神" }, -- red
	{ Id = "Prism", Color = Color3.fromHex("FF8CF0"), Kanji = "虹", Rainbow = true },
}
GameConfig.RarityRank = {}
for i, r in ipairs(GameConfig.Rarities) do
	GameConfig.RarityRank[r.Id] = i
end

GameConfig.HeroBanner = {
	ROLL_COST = 150,
	DUPLICATE_REFUND = 20,
	Crews = Roster.Crews,
	CrewById = Roster.CrewById,
}

-- The newest hero gets the event banner. Naming the next one here is all it takes: the previous hero
-- then drops from the standard banner like everybody else.
local EVENT_HERO = "KingOfCurses"

-- Turns tier chances (percent, adding up to 100) into the exact chance of every hero. The server rolls on
-- this very list and the shop prints it, so the odds on screen are always the real ones.
local function odds(tiers: { [string]: number }, featured: string?, featuredChance: number?)
	local list = {}
	for _, tier in ipairs(GameConfig.Rarities) do
		local members = {}
		for _, h in ipairs(Roster.Heroes) do
			if h.Rarity == tier.Id and h.Id ~= EVENT_HERO then
				table.insert(members, h)
			end
		end
		for _, h in ipairs(members) do
			table.insert(list, { Hero = h, Chance = (tiers[tier.Id] or 0) / #members })
		end
	end
	if featured then
		table.insert(list, { Hero = heroById[featured], Chance = featuredChance or 0 })
	end
	return list
end
GameConfig.Banners = {
	{
		Id = "Event", Name = "NEW HERO", Featured = EVENT_HERO, Pity = 80, PityText = "guaranteed",
		Odds = odds({ Common = 47.6, Rare = 32, Epic = 14, Legendary = 3.4, Mythic = 1.7, Prism = 0.3 }, EVENT_HERO, 1),
	},
	{
		Id = "Standard", Name = "ALL HEROES", Pity = 40, PityRank = 4, PityText = "Legendary or better guaranteed",
		Odds = odds({ Common = 47.6, Rare = 32, Epic = 14, Legendary = 4, Mythic = 2, Prism = 0.4 }),
	},
}
GameConfig.BannerById = {}
for _, b in ipairs(GameConfig.Banners) do
	GameConfig.BannerById[b.Id] = b
end

return GameConfig
