--!strict
-- Shared game configuration for Anime Breakout: Ninja Valley (Phase 1 MVP)

local GameConfig = {}

-- World & Arena Geometry
GameConfig.ARENA_ORIGIN = Vector3.new(0, 2, 0)
GameConfig.ARENA_WIDTH = 60
GameConfig.ARENA_DEPTH = 84
GameConfig.PADDLE_Z = 34
GameConfig.LOSE_Z = 40
GameConfig.BOSS_Z = -34
GameConfig.LOBBY_ORIGIN = Vector3.new(-130, 0, 0)

-- Camera (Angled Top-Down)
GameConfig.CAMERA_POSITION = Vector3.new(0, 68, 58)
GameConfig.CAMERA_LOOK_AT = Vector3.new(0, 2, -2)

-- Core Gameplay & Co-op Tuning (Bigger, Slower, Cinematic Anime Pacing)
GameConfig.TEAM_MAX_HEARTS = 5
GameConfig.BALL_BASE_SPEED = 24
GameConfig.BALL_MAX_SPEED = 40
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
GameConfig.QUEUE_MAX_PLAYERS = 4
GameConfig.QUEUE_COUNTDOWN = 5
GameConfig.STARTING_COINS = 150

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
		Name = "Team Sync Strike",
		Key = "F",
		Cost = 100,
		UsesTeamGauge = true,
		BossDamage = 350,
		Description = "Full-team burst attack when Team Sync hits 100%",
	},
}

-- Boss Configuration (World 1: Ninja Valley)
GameConfig.Boss = {
	ShadowShogun = {
		Id = "ShadowShogun",
		Name = "Shadow Shogun",
		Title = "Dark Samurai Overlord",
		MaxHP = 2500,
		Phase2Threshold = 0.5,
		Position = Vector3.new(0, 2, -34),
		HitboxSize = Vector3.new(16, 18, 10),
		Phase1Cadence = 5.5,
		Phase2Cadence = 4.2,
		SlashWaveSpeed = 38,
		SlashWaveWidth = 10,
		StunDuration = 1.5,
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
		RewardCoinsWin = 250,
		RewardCoinsLoss = 60,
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
		Weight = 60,
		DropRate = 0.60,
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
		Weight = 12,
		DropRate = 0.12,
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
		Weight = 3,
		DropRate = 0.03,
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
	StarterId = "SpiralRasengan",
	BallStyles = ballStyles,
	ById = ballStylesById,
}

-- Anime Hero Kits (1 Match = 1 Chosen Hero with 3 Signature Skills Q/E/R)
GameConfig.STARTER_HERO = "Santoryu"

local heroes = {
	{
		Id = "Santoryu",
		Name = "Santoryu Swordsman",
		AnimeRef = "3-Sword Style",
		Color = Color3.fromRGB(45, 225, 115),
		SecondaryColor = Color3.fromRGB(16, 110, 58),
		WeaponType = "ThreeKatanas",
		UnlockedByDefault = true,
		Skills = {
			Q = {
				Key = "Q",
				Id = "OniGiri",
				Name = "Bandana Oni Giri",
				Kanji = "三刀流 • 鬼斬り",
				Cost = 35,
				Behavior = "BandanaDashSlash",
				DashHits = 3,
				Duration = 4.5,
				Color = Color3.fromRGB(45, 225, 115),
			},
			E = {
				Key = "E",
				Id = "DragonTwister",
				Name = "Dragon Twister",
				Kanji = "黒縄 • 大龍巻",
				Cost = 55,
				Behavior = "SwordTornado",
				Radius = 6.0,
				Duration = 4.5,
				Color = Color3.fromRGB(60, 255, 165),
			},
			R = {
				Key = "R",
				Id = "AsuraNineBlades",
				Name = "Asura: 9-Sword",
				Kanji = "鬼気九刀流 • 阿修羅",
				Cost = 75,
				Behavior = "AsuraBlades",
				CutsceneDuration = 2.5,
				Duration = 6.5,
				DamageMult = 3.2,
				Piercing = true,
				Color = Color3.fromRGB(155, 75, 255),
			},
		},
	},
	{
		Id = "Infinity",
		Name = "Infinity Sorcerer",
		AnimeRef = "Limitless Cursed Energy",
		Color = Color3.fromRGB(165, 70, 255),
		SecondaryColor = Color3.fromRGB(60, 170, 255),
		WeaponType = "CursedOrbs",
		UnlockedByDefault = true,
		Skills = {
			Q = {
				Key = "Q",
				Id = "LapseBlue",
				Name = "Lapse: Blue (Pull)",
				Kanji = "術式順転「蒼」",
				Cost = 35,
				Behavior = "GravityPull",
				PullRadius = 16,
				Duration = 4.5,
				Color = Color3.fromRGB(55, 165, 255),
			},
			E = {
				Key = "E",
				Id = "ReversalRed",
				Name = "Reversal: Red (Blast)",
				Kanji = "術式反転「赫」",
				Cost = 55,
				Behavior = "RepulsionBlast",
				BlastRadius = 18,
				PushForce = 14,
				Color = Color3.fromRGB(255, 55, 65),
			},
			R = {
				Key = "R",
				Id = "HollowPurple",
				Name = "Hollow Purple",
				Kanji = "虚式「茈」",
				Cost = 80,
				Behavior = "HollowPurple",
				CutsceneDuration = 2.5,
				Duration = 7.0,
				RadiusMult = 2.8,
				DamageMult = 3.8,
				Piercing = true,
				Color = Color3.fromRGB(175, 65, 255),
			},
		},
	},
	{
		Id = "SunGod",
		Name = "Gear 5 Sun God",
		AnimeRef = "Rubber Awakening",
		Color = Color3.fromRGB(245, 245, 255),
		SecondaryColor = Color3.fromRGB(255, 215, 75),
		WeaponType = "Gear5Clouds",
		UnlockedByDefault = true,
		Skills = {
			Q = {
				Key = "Q",
				Id = "RubberRicochet",
				Name = "Gomu Rubber Whip",
				Kanji = "ゴムゴムの鞭",
				Cost = 35,
				Behavior = "RubberRicochet",
				ChainHits = 6,
				Duration = 4.5,
				Color = Color3.fromRGB(245, 245, 255),
			},
			E = {
				Key = "E",
				Id = "GiantBalloon",
				Name = "Gum-Gum Giant",
				Kanji = "ゴムゴムの巨人",
				Cost = 55,
				Behavior = "GiantBalloon",
				RadiusMult = 2.4,
				ShockRadius = 11,
				Duration = 5.0,
				Color = Color3.fromRGB(255, 230, 120),
			},
			R = {
				Key = "R",
				Id = "BajrangGun",
				Name = "Bajrang Gun",
				Kanji = "ゴムゴムの猿神銃",
				Cost = 80,
				Behavior = "BajrangGun",
				CutsceneDuration = 2.5,
				BossDamage = 480,
				Color = Color3.fromRGB(255, 65, 55),
			},
		},
	},
}

local heroById = {}
for _, hero in ipairs(heroes) do
	heroById[hero.Id] = hero
end

GameConfig.Heroes = heroes
GameConfig.HeroById = heroById

return GameConfig
