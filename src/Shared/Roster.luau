--!strict
-- Every hero in the game. All of them come from summoning; nobody starts with one.
-- Rarer means stronger; drop rates live in GameConfig.Banners.
-- RubberCaptain, TriplePirate and BlindfoldMage are the three the game was built on, so they are Mythic.
-- Every skill is its own thing: the Id picks its effect (HeroPowers) and its cutscene (Client/AnimeScenes).
-- The first three keep their scenes in Client/SkillShow, where Behavior picks them.
local hex = Color3.fromHex

export type Skill = { [string]: any }

-- Per-rarity power: how hard ultimates hit the boss and how much everything else scales.
-- Smooth geometric curve so each tier feels clearly stronger at A0 while leaving room for
-- Awakened Common/Rare/Epic heroes to catch up to higher tiers later.
local POWER: { [string]: { Boss: number, Mult: number } } = {
	Common = { Boss = 240, Mult = 1.00 },
	Rare = { Boss = 345, Mult = 1.18 },
	Epic = { Boss = 430, Mult = 1.32 },
	Legendary = { Boss = 540, Mult = 1.52 },
	Mythic = { Boss = 670, Mult = 1.75 },
	Prism = { Boss = 800, Mult = 2.00 },
}

local CREWS = {
	{ Id = "SeaRovers", Name = "Sea Rovers", Kanji = "海賊", Color = hex("FFC337") },
	{ Id = "LeafVillage", Name = "Leaf Village", Kanji = "忍", Color = hex("FF8723") },
	{ Id = "CurseWardens", Name = "Curse Wardens", Kanji = "呪", Color = hex("A54BFF") },
	{ Id = "HeroAcademy", Name = "Hero Academy", Kanji = "英雄", Color = hex("32D787") },
	{ Id = "WallScouts", Name = "Wall Scouts", Kanji = "翼", Color = hex("6B7A3A") },
	{ Id = "TrialHunters", Name = "Trial Hunters", Kanji = "狩", Color = hex("3FA34D") },
	{ Id = "ShadowRisers", Name = "Shadow Risers", Kanji = "影", Color = hex("5B3FA8") },
	{ Id = "OrbSeekers", Name = "Orb Seekers", Kanji = "珠", Color = hex("F28C28") },
	{ Id = "PhantomBrawlers", Name = "Phantom Brawlers", Kanji = "ジョ", Color = hex("7B4BC4") },
	{ Id = "BladeCorps", Name = "Blade Corps", Kanji = "鬼", Color = hex("2E8B6E") },
	{ Id = "SoulWardens", Name = "Soul Wardens", Kanji = "卍", Color = hex("2B2B2B") },
	{ Id = "GrimoireKnights", Name = "Grimoire Knights", Kanji = "魔導", Color = hex("3A3A3A") },
}

local COST = { Q = 35, E = 55, R = 80 }

local function hero(id: string, crew: string, rarity: string, name: string, kanji: string, tagline: string, c1: string, c2: string, skills: { [string]: Skill })
	local power = POWER[rarity]
	for key, sk in skills do
		sk.Key = key
		sk.Behavior = sk.Behavior or sk.Id
		sk.Cost = sk.Cost or COST[key]
		sk.CastTime, sk.HitAt = sk.Cast, sk.Hit
		sk.Color = hex(sk.Color)
		sk.Power = power.Mult
		if key == "R" then
			sk.BossDamage = sk.BossDamage or power.Boss
		end
	end
	return {
		Id = id, Crew = crew, Rarity = rarity,
		Name = name, Kanji = kanji, Tagline = tagline,
		Color = hex(c1), SecondaryColor = hex(c2),
		Skills = skills,
	}
end

-- Marked for the premium shop. Still in the normal gacha pools for now.
local function premium(h: any): any
	h.Premium = true
	return h
end

local HEROES = {
	------------------------------------------------------------------ Sea Rovers
	hero("RubberCaptain", "SeaRovers", "Mythic", "Rubber Laugh Captain", "伸笑船長", "Laugh, stretch, and win", "F5F5FF", "FFD74B", {
		Q = { Id = "StretchPunchChain", Behavior = "StretchPunchChain", Name = "Stretch Punch Chain", Kanji = "伸縮連打", Cast = 2, Hit = 2, Color = "FF8896", Blurb = "Pumps steam until glowing red, then warp-punches nonstop for 4s" },
		E = { Id = "InflatedGiantForm", Behavior = "InflatedGiantForm", Name = "Inflated Giant Form", Kanji = "膨張巨人", Cast = 2.9, Hit = 2.9, Color = "FFE678", RadiusMult = 2.4, Blurb = "Bite, blow, and grow into a towering giant" },
		R = { Id = "SkyfallGiantFist", Behavior = "SkyfallGiantFist", Name = "Skyfall Giant Fist", Kanji = "天降巨拳", Cast = 5.2, Hit = 4.35, Color = "FF4137", Blurb = "A colossal fist crashes down from the sky" },
	}),
	hero("TriplePirate", "SeaRovers", "Legendary", "Triple Blade Pirate", "三剣海賊", "Three blades, zero hesitation", "2DE173", "106E3A", {
		Q = { Id = "BandanaTripleSlash", Behavior = "BandanaDashSlash", Name = "Bandana Triple Slash", Kanji = "鉢巻三連斬", Cast = 1.7, Hit = 1.7, Color = "2DE173", Blurb = "Draws three blades, slashes three targets, then drops back to your paddle" },
		E = { Id = "BladeCyclone", Behavior = "SwordTornado", Name = "Blade Cyclone", Kanji = "剣旋風", Cast = 2.1, Hit = 2.1, Color = "3CFFA5", Blurb = "Spins into a razor cyclone shredding everything" },
		R = { Id = "PhantomNineBlade", Behavior = "PhantomNineBlades", Name = "Phantom Nine-Blade", Kanji = "幻影九剣", Cast = 5.0, Hit = 4.25, Color = "9B4BFF", Blurb = "Nine phantom blades unleashing six relentless slashes" },
	}),
	hero("FlameChef", "SeaRovers", "Common", "Flame Kick Chef", "青炎脚", "A chef never fights with his hands", "2ED1A0", "9AF5D6", {
		Q = { Id = "BlazingHeelCrush", Name = "Blazing Heel Crush", Kanji = "炎踵砕", Cast = 1.6, Hit = 1.25, Color = "2ED1A0", Blurb = "Drops a blazing heel strike all the way to the boss" },
		E = { Id = "BlueFlameSpinKick", Name = "Blue Flame Spin Kick", Kanji = "蒼炎回転脚", Cast = 1.8, Hit = 1.4, Color = "4FE0B4", Blurb = "Emerald flames spiral outward step by step" },
		R = { Id = "BlueFirestormPillar", Name = "Blue Firestorm Pillar", Kanji = "蒼炎柱", Cast = 4.6, Hit = 3.6, Color = "2ED1A0", Blurb = "An emerald firestorm pillar marches straight at the boss" },
	}),
	hero("BlazingBrother", "SeaRovers", "Rare", "Blazing Fist Brother", "炎拳兄弟", "Burning brightest at the very end", "FF6923", "FFC837", {
		Q = { Id = "BlazingFist", Name = "Blazing Fist", Kanji = "炎拳兄弟", Cast = 1.6, Hit = 1.2, Color = "FF6E23", Blurb = "A sweeping flame fist across the entire lane" },
		E = { Id = "FlameBulletVolley", Name = "Flame Bullet Volley", Kanji = "焔弾連射", Cast = 1.7, Hit = 1.4, Color = "FFA52D", Blurb = "Eight fire bolts curve straight toward the boss" },
		R = { Id = "MiniSunDrop", Name = "Mini Sun Drop", Kanji = "小太陽落下", Cast = 4.8, Hit = 3.6, Color = "FF5519", Blurb = "Drops a miniature sun right onto the street" },
	}),
	------------------------------------------------------------------ Leaf Village
	hero("MaskedNinja", "LeafVillage", "Epic", "Masked Book Ninja", "仮面読者", "A thousand arts in one hand", "4BBEFF", "C8E1F5", {
		Q = { Id = "LightningBladeDash", Name = "Lightning Blade Dash", Kanji = "雷刃疾走", Cast = 1.9, Hit = 1.35, Color = "5AD7FF", Blurb = "Dashes with a lightning blade into the boss, then lands three zigzag strikes" },
		E = { Id = "SpiralVoidPull", Name = "Spiral Void Pull", Kanji = "螺旋虚空", Cost = 75, Cast = 2.0, Hit = 1.4, Color = "7D55DC", Blurb = "Pulls blocks + sets a 20s warp rift behind paddles; 1 dropped ball warps into the boss" },
		R = { Id = "WarpingGiantShuriken", Name = "Warping Giant Shuriken", Kanji = "歪曲大手裏剣", Cast = 5.2, Hit = 3.8, Color = "55BEFF", Blurb = "A winged azure warrior hurls eight giant warping shurikens" },
	}),
	hero("CrimsonAvenger", "LeafVillage", "Epic", "Crimson Eye Avenger", "紅眼復讐", "Lightning sharp enough to cleave even gods", "9146F5", "46B4FF", {
		Q = { Id = "ChainLightningArc", Name = "Chain Lightning Arc", Kanji = "連鎖電弧", Cast = 1.6, Hit = 1.2, Color = "50C3FF", Blurb = "Chain lightning leaps across ten blocks" },
		E = { Id = "EverblackFlame", Name = "Everblack Flame", Kanji = "不滅黒炎", Cast = 1.8, Hit = 1.4, Color = "7A3CC8", Blurb = "Ever-burning black flames that never go out" },
		R = { Id = "StormforgedArrow", Name = "Stormforged Arrow", Kanji = "雷嵐の矢", Cast = 4.9, Hit = 3.8, Color = "9B5FFF", Blurb = "A single stormforged arrow that pierces everything" },
	}),
	hero("FoxRascal", "LeafVillage", "Legendary", "Fox Spirit Rascal", "狐霊童子", "Never goes back on his word", "FFB923", "FF5F19", {
		Q = { Id = "MirrorCloneRush", Name = "Mirror Clone Rush", Kanji = "鏡像分身", Cast = 2.1, Hit = 1.62, Color = "FFC332", Blurb = "Clones form a spiraling wind orb, slamming the boss before rushing out" },
		E = { Id = "SpiralBladeBurst", Name = "Spiral Blade Burst", Kanji = "螺旋刃爆", Cast = 2.5, Hit = 1.3, Color = "73EBFF", Blurb = "Three clones craft a four-bladed wind shuriken, hurling it before diving into the vortex" },
		R = { Id = "FoxSpiritOrb", Name = "Fox Spirit Orb", Kanji = "狐霊玉", Cast = 5.9, Hit = 4.85, Color = "FF7823", Blurb = "The nine-tailed fox charges a dark spirit orb and blasts it straight down the lane" },
	}),
	hero("CrimsonMoon", "LeafVillage", "Legendary", "Crimson Moon Legend", "紅月伝説", "Legend of the crimson gaze", "C32D37", "D9A93A", {
		Q = { Id = "GreatFireWave", Name = "Great Fire Wave", Kanji = "大火炎波", Cast = 2.1, Hit = 1.3, Color = "FF501E", Blurb = "Unleashes a fire wave straight at the boss, leaving flames that spread to nearby blocks" },
		E = { Id = "TimberSerpent", Name = "Armored Nine-Tailed Fox", Kanji = "鎧九尾狐", Cast = 2.8, Hit = 1.75, Color = "2D5BFF", Blurb = "Summons an armored nine-tailed fox to dual-slash and charge down the lane into the boss" },
		R = { Id = "TwinMeteorFall", Name = "Twin Meteor Fall", Kanji = "双隕石落", Cast = 5.9, Hit = 2.5, Color = "DC4B2D", Blurb = "A first meteor crushes the lane, followed by an even larger second meteor onto the boss" },
	}),
	------------------------------------------------------------------ Curse Wardens
	hero("BlindfoldMage", "CurseWardens", "Mythic", "Blindfold Sorcerer", "眼帯術師", "No one can ever get close", "A546FF", "3CAAFF", {
		Q = { Id = "AzureVortex", Behavior = "GravityPull", Name = "Azure Vortex (Pull)", Kanji = "蒼渦吸引", Cast = 1.75, Hit = 1.75, Color = "37A5FF", Blurb = "An azure vortex pulls blocks and the boss in to crush them" },
		E = { Id = "CrimsonBurst", Behavior = "RepulsionBlast", Name = "Crimson Burst (Blast)", Kanji = "紅爆反発", Cast = 2.0, Hit = 1.5, Color = "FF3741", Blurb = "A crimson repulsion blast sends everything flying back" },
		R = { Id = "VioletErasure", Behavior = "VioletErasure", Name = "Violet Erasure", Kanji = "紫滅", Cast = 5.9, Hit = 5.2, Color = "AF41FF", Blurb = "Erases the entire lane — including the boss" },
	}),
	hero("PinkBrawler", "CurseWardens", "Common", "Pink Fist Brawler", "桜拳", "Punch first, then hit twice", "E62D46", "2A7CFF", {
		Q = { Id = "DelayedEchoPunch", Name = "Delayed Echo Punch", Kanji = "遅延反響拳", Cast = 1.6, Hit = 1.25, Color = "41A5F5", Blurb = "Every punch lands a second delayed echo impact" },
		E = { Id = "DarkSparkCombo", Name = "Dark Spark Combo", Kanji = "黒光連撃", Cast = 1.8, Hit = 1.35, Color = "EB2337", Blurb = "Four Dark Spark strikes, each hitting harder than the last" },
		R = { Id = "PerfectDarkStrike", Name = "Perfect Dark Strike", Kanji = "完璧黒撃", Cast = 4.5, Hit = 3.5, Color = "DC192D", Blurb = "One perfected dark strike that splits the whole street" },
	}),
	hero("ShadowSummoner", "CurseWardens", "Common", "Shadow Beast Summoner", "影獣召喚", "Summons beasts from his own shadow", "3E7A62", "EBC34B", {
		Q = { Id = "TwinShadowWolves", Name = "Twin Shadow Wolves", Kanji = "双影狼", Cast = 1.7, Hit = 1.3, Color = "8CA0DC", Blurb = "Twin shadow wolves carve a path straight ahead" },
		E = { Id = "ThunderbirdStrike", Name = "Thunderbird Strike", Kanji = "雷鳥撃", Cast = 1.8, Hit = 1.4, Color = "FFB937", Blurb = "A thunderbird strikes lightning all the way down the lane" },
		R = { Id = "EightTurnWheelGuardian", Name = "Eight-Turn Wheel Guardian", Kanji = "八転法輪", Cast = 4.9, Hit = 3.4, Color = "F0C84B", Blurb = "The wheel turns eight times, growing stronger with every spin" },
	}),
	hero("CurseTyrant", "CurseWardens", "Mythic", "Tattooed Curse Tyrant", "刺青呪王", "Know your place", "E12837", "2D141E", {
		Q = { Id = "InvisibleCrossCut", Name = "Invisible Cross Cut", Kanji = "見えぬ十字斬", Cast = 1.6, Hit = 1.2, Color = "EB2D3C", Blurb = "Invisible cross-cuts slice right in front of the ball" },
		E = { Id = "FlameArrowBlast", Name = "Flame Arrow Blast", Kanji = "炎矢爆", Cast = 1.9, Hit = 1.5, Color = "FF7323", Blurb = "A blazing flame arrow that detonates on impact" },
		R = { Id = "CursedShrine", Name = "Cursed Shrine Domain", Kanji = "呪祠領域", Cast = 5.2, Hit = 3.7, Color = "D71E2D", Blurb = "A cursed shrine rises and slashes relentlessly" },
	}),
	------------------------------------------------------------------ Hero Academy
	hero("GreenHeir", "HeroAcademy", "Common", "Green Spark Heir", "緑光継承", "Keep smiling, then swing hard", "2DE191", "E9ECEF", {
		Q = { Id = "DarkTendrilPull", Name = "Dark Tendril Pull", Kanji = "黒触手", Cast = 1.8, Hit = 1.3, Color = "23C391", Blurb = "Dark tendrils yank blocks together and crush them" },
		E = { Id = "StoredPowerFingerFlick", Name = "Stored-Power Finger Flick", Kanji = "蓄力指弾", Cast = 1.7, Hit = 1.3, Color = "55F5AF", Blurb = "One finger flick unleashes a gale-force shockwave" },
		R = { Id = "FullPowerGalePunch", Name = "Full-Power Gale Punch", Kanji = "全力烈風拳", Cast = 4.7, Hit = 3.6, Color = "32EB9B", Blurb = "100% full power — the wind pressure alone shatters blocks" },
	}),
	hero("BlastHothead", "HeroAcademy", "Common", "Blast Palm Hothead", "掌爆", "Loud, louder, loudest", "FF7823", "FFD741", {
		Q = { Id = "ArmorPiercingBlast", Name = "Armor-Piercing Blast", Kanji = "貫通爆弾", Cast = 1.5, Hit = 1.15, Color = "FFA52D", Blurb = "An armor-piercing blast fired dead straight" },
		E = { Id = "StunGrenade", Name = "Stun Grenade", Kanji = "閃光弾", Cast = 1.6, Hit = 1.3, Color = "FFE15F", Blurb = "Twin flash blasts — one right here, one at the boss" },
		R = { Id = "SpinningFirestormDive", Name = "Spinning Firestorm Dive", Kanji = "回転炎嵐落", Cast = 4.7, Hit = 3.6, Color = "FF5F19", Blurb = "Spins into a blazing firestorm and dives straight down" },
	}),
	hero("FrostfireProdigy", "HeroAcademy", "Rare", "Frostfire Prodigy", "氷炎", "His own power, both halves", "7FD3F7", "E8782A", {
		Q = { Id = "SkywardIceSpikes", Name = "Skyward Ice Spikes", Kanji = "昇天氷槍", Cast = 1.7, Hit = 1.2, Color = "73E1FF", Blurb = "Freezes blocks so shattering them hits adjacent blocks too" },
		E = { Id = "SuddenHeatBurst", Name = "Sudden Heat Burst", Kanji = "急熱爆", Cast = 1.9, Hit = 1.4, Color = "E8782A", Blurb = "A sudden heat burst shatters every frozen block" },
		R = { Id = "FrostFlameFlash", Name = "Frost and Flame Flash", Kanji = "氷炎一閃", Cast = 4.9, Hit = 3.7, Color = "55CDFF", Blurb = "Ice and fire collide in a single blinding flash" },
	}),
	hero("GoldenChampion", "HeroAcademy", "Epic", "Golden Smile Champion", "黄金微笑", "Have no fear, for he is here!", "FFCD37", "D8434B", {
		Q = { Id = "UpdraftPunch", Name = "Updraft Punch", Kanji = "上昇風拳", Cast = 1.5, Hit = 1.2, Color = "FFD746", Blurb = "One punch sends pure wind pressure roaring upward" },
		E = { Id = "CrossChopAirburst", Name = "Cross Chop Airburst", Kanji = "十字空裂", Cast = 1.7, Hit = 1.35, Color = "F0605A", Blurb = "A midair cross-chop that triggers an explosive airburst" },
		R = { Id = "AllOutFinalPunch", Name = "All-Out Final Punch", Kanji = "渾身最終拳", Cast = 5.0, Hit = 3.9, Color = "FFC82D", Blurb = "Everything he's got packed into one final punch" },
	}),
	------------------------------------------------------------------ Wall Scouts
	hero("SpinningCaptain", "WallScouts", "Epic", "Spinning Blade Captain", "回転刃", "Humanity's strongest soldier", "7C8BA6", "8E1B2C", {
		Q = { Id = "CableHookLaunch", Name = "Cable Hook Launch", Kanji = "鋼線射出", Cast = 1.9, Hit = 1.35, Color = "C5CBD1", Blurb = "Fires twin grapple cables and corkscrew-zips down the wire into the boss" },
		E = { Id = "SpinningSlash", Name = "Spinning Slash", Kanji = "回転斬り", Cast = 2.1, Hit = 1.5, Color = "DDE3E8", Blurb = "Zips wall-to-wall on steel cables, firing live wires on every bounce" },
		R = { Id = "SpinningSlashBarrage", Name = "Spinning Slash Barrage", Kanji = "回転斬り", Cast = 5.2, Hit = 3.8, Color = "9FB0BC", Blurb = "Hooks buildings and boss shoulders to shred down the cable in a razor storm" },
	}),
	hero("WallBreaker", "WallScouts", "Epic", "Roaring Wall Breaker", "咆哮巨壁", "I will keep moving forward", "4F5A32", "FFD040", {
		Q = { Id = "LightningGiantForm", Name = "Lightning Giant Form", Kanji = "雷光巨化", Cast = 2.2, Hit = 1.55, Color = "F5D64A", RadiusMult = 1.35, Blurb = "Transforms into a lightning giant to smash the boss, enlarging the ball for heavier hits" },
		E = { Id = "Hardening", Name = "Hardening", Kanji = "硬質化", Cast = 2.4, Hit = 1.65, Color = "C9A27E", Blurb = "Hurls a giant boulder at the boss + hardened armor spreads cracks across the row" },
		R = { Id = "ColossusMarch", Name = "Colossus March", Kanji = "巨人群行進", Cast = 4.55, Hit = 2.98, Color = "D8B39A", Blurb = "Wall colossi march in formation, trampling the entire street" },
	}),
	------------------------------------------------------------------ Trial Hunters
	hero("SpikyAngler", "TrialHunters", "Rare", "Green Spiky Angler", "緑棘釣人", "Rock, Paper, Scissors!", "E07A2A", "FFB02E", {
		Q = { Id = "FistGameRock", Name = "Fist Game: Rock", Kanji = "拳勝負 石", Cast = 1.6, Hit = 1.2, Color = "FFB02E", Blurb = "A rock-hard punch launches the ball forward with extra force" },
		E = { Id = "FistGameScissors", Name = "Fist Game: Scissors", Kanji = "拳勝負 鋏", Cast = 1.7, Hit = 1.3, Color = "FFC65A", Blurb = "Scissor energy blades slice diagonally in an X" },
		R = { Id = "FistGamePaper", Name = "Fist Game: Paper", Kanji = "拳勝負 紙", Cast = 4.9, Hit = 3.7, Color = "FFD98A", Blurb = "Unleashes his grown form to fire a massive aura blast at the boss" },
	}),
	hero("SilverAssassin", "TrialHunters", "Rare", "Silver Hair Heir Assassin", "銀髪暗殺", "I only need one best friend", "E6E8EE", "A87CFF", {
		Q = { Id = "AssassinsClaw", Name = "Assassin's Claw", Kanji = "爪", Cast = 1.6, Hit = 1.2, Color = "C9CED6", Blurb = "Razor claws tear into adjacent blocks on every hit" },
		E = { Id = "LightningReflex", Name = "Lightning Reflex", Kanji = "銀髪暗殺", Cast = 1.7, Hit = 1.3, Color = "A87CFF", Blurb = "Blinding speed with sharp zigzag rebounds" },
		R = { Id = "LightningCrownRush", Name = "Lightning Crown Rush", Kanji = "雷冠疾走", Cast = 4.6, Hit = 3.4, Color = "7B4DE0", Blurb = "Turns the ball into pure lightning, zigzagging across blocks arena-wide" },
	}),
	------------------------------------------------------------------ Shadow Risers
	hero("ShadowSovereign", "ShadowRisers", "Legendary", "Shadow Army Sovereign", "影軍団", "Arise", "1C2440", "8E5CFF", {
		Q = { Id = "ShadowStep", Name = "Shadow Step", Kanji = "影歩", Cast = 1.6, Hit = 1.2, Color = "5B3FA8", Blurb = "Leaves shadow afterimages along the trail that dash and strike blocks again" },
		E = { Id = "RiseShadows", Name = "Rise, Shadows", Kanji = "影よ起て", Cast = 1.9, Hit = 1.4, Color = "8E5CFF", Blurb = "Raises three shadow soldiers to hunt down remaining blocks" },
		R = { Id = "ShadowArmyMarch", Name = "Shadow Army March", Kanji = "影軍団", Cast = 5.0, Hit = 3.8, Color = "3B2566", Blurb = "A shadow army erupts from the floor and charges the boss together" },
	}),
	hero("GoldenDancer", "ShadowRisers", "Common", "Golden Sword Dancer", "金剣舞", "The fastest blade alive", "D6E6F2", "B5653A", {
		Q = { Id = "SwordDance", Name = "Sword Dance", Kanji = "剣舞", Cast = 1.6, Hit = 1.2, Color = "FFE9A8", Blurb = "Carves sweeping blade arcs around the ball" },
		E = { Id = "SwiftStep", Name = "Swift Step", Kanji = "疾走", Cast = 1.6, Hit = 1.1, Color = "FFF4CC", Blurb = "Boosts the whole team's move speed to catch far-corner rebounds" },
		R = { Id = "DanceOfLight", Name = "Dance of Light", Kanji = "光の舞", Cast = 4.7, Hit = 3.5, Color = "D9A23A", Blurb = "Leaves radiant light trails that slice right through blocks" },
	}),
	------------------------------------------------------------------ Orb Seekers
	hero("OrangeFighter", "OrbSeekers", "Mythic", "Orange Gi Martial Artist", "橙衣武道家", "Everyone's energy, forged into one", "3FB8E6", "F07C1E", {
		Q = { Id = "CrimsonPowerSurge", Name = "Crimson Power Surge", Kanji = "紅蓮増幅", Cast = 1.8, Hit = 1.2, Color = "E0312B", Blurb = "Ignites a crimson aura + fires 5 energy punches sweeping blocks, boosting speed & power" },
		E = { Id = "BlinkStep", Name = "Blink Step", Kanji = "瞬間跳躍", Cast = 2.2, Hit = 1.05, Color = "BFEFFF", Blurb = "Charges a beam, blinks in front of the boss, and blasts point-blank across nearby blocks" },
		R = { Id = "GatheredWishesOrb", Name = "Gathered Wishes Orb", Kanji = "橙衣武道家", Cast = 5.85, Hit = 3.9, Color = "8FE0F7", Blurb = "A colossal spirit orb rolls straight up the lane — stronger with more teammates" },
	}),
	------------------------------------------------------------------ Sea Rovers (เพิ่มชุดที่ 2)
	hero("CrimsonCaptain", "SeaRovers", "Legendary", "Crimson Hair Captain", "紅髪船長", "One surge of presence silences everything", "B5292A", "1F2A4A", {
		Q = { Id = "KingsPressure", Name = "King's Pressure", Kanji = "王者の威圧", Cast = 2.0, Hit = 1.4, Color = "7A0F14", Blurb = "Unleashes a sovereign glare shattering weak blocks, hitting the boss + all blocks take 2x DMG" },
		E = { Id = "TwinCrescentSlash", Name = "Twin Crescent Slash", Kanji = "双月牙斬", Cast = 2.1, Hit = 1.45, Color = "F1EEE6", Blurb = "Twin crimson-black slash waves curve inward and explode in an X before the boss" },
		R = { Id = "SkySplittingDiagonal", Name = "Sky-Splitting Diagonal", Kanji = "裂天斜斬", Cast = 5.6, Hit = 4.15, Color = "C4202A", Blurb = "A lightning-clad diagonal slash splits the sky and entire arena in one stroke" },
	}),
	hero("SpottedSurgeon", "SeaRovers", "Prism", "Spotted Hat Surgeon", "手術空間", "Inside this ring, I make the rules", "7C8A3A", "B9A6F0", {
		Q = { Id = "PositionSwap", Name = "Position Swap", Kanji = "位置入替", Cast = 1.6, Hit = 1.2, Color = "B9A6F0", CastWhileStunned = true, Blurb = "Clears stun & debuffs team-wide, warping 1 falling ball straight up into the boss" },
		E = { Id = "PiercingZone", Name = "手術空間", Kanji = "貫通領域", Cost = 65, Cast = 1.8, Hit = 1.3, Color = "C9BAF5", Blurb = "Traps the boss in an 8.5s dome for rapid rebounds + opens a +1 Heart heal gauge (no time limit)" },
		R = { Id = "LevitatingSlashZone", Name = "浮遊斬域", Kanji = "浮遊斬域", BossDamage = 440, Cast = 4.8, Hit = 3.6, Color = "9F88E6", Blurb = "3-stage arena-wide slashes + leaves a 6s surgical dome and makes the boss take +20% DMG" },
	}),
	------------------------------------------------------------------ Curse Wardens (เพิ่มชุดที่ 2)
	premium(hero("HauntedSwordsman", "CurseWardens", "Prism", "Haunted Ring Swordsman", "憑霊指輪", "Lend me your strength, guardian spirit", "9474DC", "D5DBE3", {
		Q = { Id = "MimicCopy", Name = "Mimic", Kanji = "模倣", Cast = 0.75, Hit = 0.35, Color = "D5DBE3", Blurb = "Randomly copies another hero's Q or E skill" },
		E = { Id = "SwordDomain", Name = "Sword Domain", Kanji = "憑剣領域", Cast = 1.6, Hit = 0.8, Color = "B9A2EC", Blurb = "Deploys a Sword Domain; balls hitting swords unleash copied skills" },
		R = { Id = "GuardianSpiritRampage", Name = "Ring Vow: Guardian Spirit Rampage", Kanji = "守護霊暴走", Cast = 2.5, Hit = 1.5, Color = "A9A3E0", Blurb = "Slips on the ring to summon the guardian spirit's devastating beam" },
	})),
	hero("PolearmFighter", "CurseWardens", "Common", "Spectacles Polearm Fighter", "眼鏡武闘", "Zero cursed power needed to be unstoppable", "6B3A2A", "3B3F46", {
		Q = { Id = "ThreeSectionStaff", Name = "Three-Section Staff", Kanji = "三節棍", Cast = 1.9, Hit = 1.2, Color = "C8D0C0", Blurb = "Whips the ball through the densest block cluster straight into the boss" },
		E = { Id = "SoulCleavingBlade", Name = "Soul-Cleaving Blade", Kanji = "眼鏡武闘", Cast = 1.8, Hit = 1.4, Color = "E6E6EA", Blurb = "Cleaves horizontally across the row with the most blocks left" },
		R = { Id = "RicochetBladeDance", Name = "Ricochet Blade Dance", Kanji = "跳刃乱舞", Cast = 4.6, Hit = 3.5, Color = "A8746A", Blurb = "Spinning blades launch at the boss and ricochet wildly all around" },
	}),
	------------------------------------------------------------------ Phantom Brawlers
	hero("StarDelinquent", "PhantomBrawlers", "Epic", "Star Cap Delinquent", "星帽不良", "What a drag", "3A3D45", "2F8F8A", {
		Q = { Id = "PhantomRushPunches", Name = "Phantom Rush Punches", Kanji = "幻影連打", Cast = 1.7, Hit = 1.3, Color = "55B3AC", Blurb = "A phantom brawler unleashes a flurry of punches on blocks around the ball" },
		E = { Id = "PiercingFingerShot", Name = "Piercing Finger Shot", Kanji = "貫通指弾", Cast = 1.7, Hit = 1.3, Color = "9ED9D3", Blurb = "Extends a piercing finger shot in a straight line to the boss" },
		R = { Id = "FrozenMoment", Name = "Frozen Moment", Kanji = "停止の刻", Cast = 5.0, Hit = 3.8, Color = "2F8F8A", Blurb = "Freezes time — the boss stops cold while the ball pierces everything" },
	}),
	hero("GoldenNightLord", "PhantomBrawlers", "Rare", "Golden Night Lord", "黄金夜帝", "You are merely mortal", "6E2230", "7A66B4", {
		Q = { Id = "KnifeThrow", Name = "Knife Throw", Kanji = "ナイフ", Cast = 1.6, Hit = 1.2, Color = "C9CED6", Blurb = "Throws five knives in a fan, pinning the first blocks hit" },
		E = { Id = "PhantomBarrage", Name = "Phantom Barrage", Kanji = "幻影乱打", Cast = 1.8, Hit = 1.4, Color = "7A66B4", Blurb = "A phantom brawler pummels every block in the way" },
		R = { Id = "StoppedTimeRoadRoller", Name = "Stopped-Time Road Roller", Kanji = "黄金夜帝", Cast = 5.0, Hit = 3.8, Color = "E8C24A", Blurb = "Stops time, rains knives, and slams a road roller onto the boss" },
	}),
	------------------------------------------------------------------ Orb Seekers (ต่อ)
	hero("RoyalPrince", "OrbSeekers", "Rare", "Proud Royal Prince", "傲慢王子", "A prince never bows to anyone", "B87333", "9B4DFF", {
		Q = { Id = "VioletCrossBeam", Name = "Violet Cross Beam", Kanji = "紫十字光線", Cast = 1.6, Hit = 1.25, Color = "9B4DFF", Blurb = "Twin violet beams cross-cut right down the center of the lane" },
		E = { Id = "PlantedEnergyMine", Name = "Planted Energy Mine", Kanji = "設置気弾", Cast = 1.8, Hit = 1.4, Color = "B06CFF", Blurb = "Plants energy mines on blocks that detonate when struck by the ball" },
		R = { Id = "GoldenWideBeam", Name = "Golden Wide Beam", Kanji = "黄金広域光線", Cast = 4.9, Hit = 3.8, Color = "FFD23A", Blurb = "A massive golden beam sweeps the full width of the street" },
	}),
	------------------------------------------------------------------ Blade Corps
	hero("CheckeredBlade", "BladeCorps", "Epic", "Checkered Scar Swordsman", "市松流水", "A mind calm as water, a flame fierce as the sun", "1F6F78", "FF7A2A", {
		Q = { Id = "RipplingWaterSlash", Name = "Rippling Water Slash", Kanji = "波紋水斬", Cast = 1.7, Hit = 1.3, Color = "3FA9F5", Blurb = "The ball surges in water waves, grazing a wider swath of blocks" },
		E = { Id = "SunfireCircleDance", Name = "Sunfire Circle Dance", Kanji = "陽炎円舞", Cast = 2.0, Hit = 1.45, Color = "FF7A2A", Blurb = "Slashes the boss with a sunfire ring + leaves burning rings and buffs allies x1.25" },
		R = { Id = "FigureEightFlameWyrm", Name = "Figure-Eight Flame Wyrm", Kanji = "八字炎龍", Cast = 5.2, Hit = 3.85, Color = "FFC04A", Blurb = "Summons a sunfire wyrm to dive the boss, then weave in a piercing figure-eight" },
	}),
	hero("SleepyThunder", "BladeCorps", "Rare", "Sleepy Thunder Blade", "眠雷", "Strongest when fast asleep", "E8872B", "FFE45C", {
		Q = { Id = "LightningLineDash", Name = "Lightning Line Dash", Kanji = "雷光直線", Cast = 1.5, Hit = 1.15, Color = "FFE45C", Blurb = "Dashes straight up toward the boss, piercing blocks in line" },
		E = { Id = "SixfoldLightningDash", Name = "Sixfold Lightning Dash", Kanji = "雷光六連", Cast = 1.8, Hit = 1.4, Color = "FFD23A", Blurb = "Six straight lightning dashes, each locking onto the densest block clusters" },
		R = { Id = "ThunderWyrmZigzag", Name = "Thunder Wyrm Zigzag", Kanji = "雷龍稲妻", Cast = 4.6, Hit = 3.4, Color = "F29A1F", Blurb = "A thunder wyrm zips up and down in straight streaks, piercing everything" },
	}),
	------------------------------------------------------------------ Soul Wardens
	hero("OrangeReaper", "SoulWardens", "Legendary", "Orange Spike Soul Reaper", "橙髪死神", "If I don't protect them, who will?", "F07A1E", "1F2A4A", {
		Q = { Id = "CrescentMoonWave", Name = "Crescent Moon Wave", Kanji = "弦月斬波", Cast = 1.95, Hit = 1.45, Color = "56C8FF", Blurb = "A crescent blade wave surges straight toward the boss" },
		E = { Id = "TripleBlinkDash", Name = "Triple Blink Dash", Kanji = "三連瞬移", Cast = 2.2, Hit = 1.7, Color = "E8E8EE", Blurb = "Light-speed triple blink leaving afterimages, firing 3 blade waves at the boss" },
		R = { Id = "BlackMoonEclipseSlash", Name = "Black Moon Eclipse Slash", Kanji = "黒月蝕斬", Cast = 5.9, Hit = 4.2, Color = "2C4FC4", Blurb = "Dons the spirit mask to unleash a giant indigo-crimson eclipse wave splitting the lane" },
	}),
	hero("SnowMaiden", "SoulWardens", "Common", "Snow Dance Soul Maiden", "雪舞", "Dance, blade of white snow", "C4E4F7", "7A5AA8", {
		Q = { Id = "FrostRingDance", Name = "Frost Ring Dance", Kanji = "霜輪の舞", Cast = 1.7, Hit = 1.3, Color = "DDF4FF", Blurb = "A frost ring turns blocks inside brittle" },
		E = { Id = "GlacierWaveDance", Name = "Glacier Wave Dance", Kanji = "氷河波の舞", Cast = 1.8, Hit = 1.4, Color = "C4ECFF", Blurb = "A glacier wave surges to the boss, turning blocks along the line brittle" },
		R = { Id = "AbsoluteZeroField", Name = "Absolute Zero Field", Kanji = "絶対零度域", Cast = 4.8, Hit = 3.6, Color = "EEF9FF", Blurb = "Freezes the whole arena, turning every block brittle" },
	}),
	------------------------------------------------------------------ Grimoire Knights
	hero("AntiMagicBoy", "GrimoireKnights", "Rare", "Shouting Anti-Magic Boy", "叫喚黒剣", "Never giving up is my magic", "3A3D45", "B82938", {
		Q = { Id = "ArmorBreakingBlackBlade", Name = "Armor-Breaking Black Blade", Kanji = "砕鎧黒剣", Cast = 1.6, Hit = 1.2, Color = "2B2B30", Blurb = "A black blade that shatters block armor instantly" },
		E = { Id = "ReturnStrikeBlackBlade", Name = "Return-Strike Black Blade", Kanji = "返撃黒剣", Cast = 1.8, Hit = 1.4, Color = "8E1B1B", Blurb = "Deflects nearby boss attacks right back at the boss" },
		R = { Id = "GiantBlackBladeCharge", Name = "Giant Black Blade Charge", Kanji = "巨大黒剣突進", Cast = 4.9, Hit = 3.7, Color = "3A0F12", Blurb = "A giant black blade charges the boss, stripping armor and rune shields" },
	}),
	hero("WindProdigy", "GrimoireKnights", "Common", "Wind Spirit Prodigy", "風精霊", "I will become the Magic Emperor", "CFE3F0", "A8E0B0", {
		Q = { Id = "ToweringTornado", Name = "Towering Tornado", Kanji = "昇塔竜巻", Cast = 1.7, Hit = 1.3, Color = "DFF5E1", Blurb = "A tornado spirals the ball around, then flings it up at the boss" },
		E = { Id = "TailwindRescue", Name = "Tailwind Rescue", Kanji = "追い風救助", Cost = 75, Cast = 1.7, Hit = 1.2, Color = "A8E0B0", Blurb = "Sets a 13s wind barrier that gusts 1 falling ball safely back upward" },
		R = { Id = "GaleArrowDive", Name = "Gale Arrow Dive", Kanji = "烈風矢", Cast = 4.7, Hit = 3.5, Color = "7FBF8A", Blurb = "A straight gale arrow that the ball trails to pierce blocks" },
	}),
}

local crewById = {}
for _, c in CREWS do
	crewById[c.Id] = c
end

return { Heroes = HEROES, Crews = CREWS, CrewById = crewById }
