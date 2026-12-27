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
	hero("RubberCaptain", "SeaRovers", "Mythic", "Rubber Laugh Captain", "伸笑船長", "หัวเราะ ยืด แล้วก็ชนะ", "F5F5FF", "FFD74B", {
		Q = { Id = "StretchPunchChain", Behavior = "StretchPunchChain", Name = "Stretch Punch Chain", Kanji = "伸縮連打", Cast = 2, Hit = 2, Color = "FF8896", Blurb = "ปั๊มไอน้ำจนตัวแดง แล้ววาร์ปชกไม่หยุด 4 วิ" },
		E = { Id = "InflatedGiantForm", Behavior = "InflatedGiantForm", Name = "Inflated Giant Form", Kanji = "膨張巨人", Cast = 2.9, Hit = 2.9, Color = "FFE678", RadiusMult = 2.4, Blurb = "กัด เป่า แล้วตัวใหญ่ยักษ์" },
		R = { Id = "SkyfallGiantFist", Behavior = "SkyfallGiantFist", Name = "Skyfall Giant Fist", Kanji = "天降巨拳", Cast = 5.2, Hit = 4.35, Color = "FF4137", Blurb = "หมัดยักษ์ลงมาจากฟ้า" },
	}),
	hero("TriplePirate", "SeaRovers", "Legendary", "Triple Blade Pirate", "三剣海賊", "สามดาบ ไม่มีลังเล", "2DE173", "106E3A", {
		Q = { Id = "BandanaTripleSlash", Behavior = "BandanaDashSlash", Name = "Bandana Triple Slash", Kanji = "鉢巻三連斬", Cast = 1.7, Hit = 1.7, Color = "2DE173", Blurb = "ชักดาบสามเล่ม ไล่ฟันไม่หยุด" },
		E = { Id = "BladeCyclone", Behavior = "SwordTornado", Name = "Blade Cyclone", Kanji = "剣旋風", Cast = 2.1, Hit = 2.1, Color = "3CFFA5", Blurb = "หมุนเป็นพายุดาบฉีกทุกอย่าง" },
		R = { Id = "PhantomNineBlade", Behavior = "PhantomNineBlades", Name = "Phantom Nine-Blade", Kanji = "幻影九剣", Cast = 5.0, Hit = 4.25, Color = "9B4BFF", Blurb = "ดาบเก้าเล่ม และหกคมที่ฟันต่อเนื่อง" },
	}),
	hero("FlameChef", "SeaRovers", "Common", "Flame Kick Chef", "青炎脚", "พ่อครัวไม่ใช้มือสู้", "2ED1A0", "9AF5D6", {
		Q = { Id = "BlazingHeelCrush", Name = "Blazing Heel Crush", Kanji = "炎踵砕", Cast = 1.6, Hit = 1.25, Color = "2ED1A0", Blurb = "ส้นเท้าไฟฟาดลงมาตามทางจนถึงบอส" },
		E = { Id = "BlueFlameSpinKick", Name = "Blue Flame Spin Kick", Kanji = "蒼炎回転脚", Cast = 1.8, Hit = 1.4, Color = "4FE0B4", Blurb = "ไฟสีมรกตหมุนกระจายออกทีละก้าว" },
		R = { Id = "BlueFirestormPillar", Name = "Blue Firestorm Pillar", Kanji = "蒼炎柱", Cast = 4.6, Hit = 3.6, Color = "2ED1A0", Blurb = "เสาไฟสีมรกตเดินหน้าเข้าหาบอส" },
	}),
	hero("BlazingBrother", "SeaRovers", "Rare", "Blazing Fist Brother", "炎拳兄弟", "ลุกโชนที่สุดในตอนท้าย", "FF6923", "FFC837", {
		Q = { Id = "BlazingFist", Name = "Blazing Fist", Kanji = "炎拳兄弟", Cast = 1.6, Hit = 1.2, Color = "FF6E23", Blurb = "หมัดไฟกว้างเต็มทาง" },
		E = { Id = "FlameBulletVolley", Name = "Flame Bullet Volley", Kanji = "焔弾連射", Cast = 1.7, Hit = 1.4, Color = "FFA52D", Blurb = "กระสุนไฟแปดนัดโค้งเข้าหาบอส" },
		R = { Id = "MiniSunDrop", Name = "Mini Sun Drop", Kanji = "小太陽落下", Cast = 4.8, Hit = 3.6, Color = "FF5519", Blurb = "ทิ้งดวงอาทิตย์ลูกเล็กลงกลางถนน" },
	}),
	------------------------------------------------------------------ Leaf Village
	hero("MaskedNinja", "LeafVillage", "Epic", "Masked Book Ninja", "仮面読者", "พันวิชาในมือเดียว", "4BBEFF", "C8E1F5", {
		Q = { Id = "LightningBladeDash", Name = "Lightning Blade Dash", Kanji = "雷刃疾走", Cast = 1.9, Hit = 1.35, Color = "5AD7FF", Blurb = "พุ่งตัดสายฟ้าอัดบอสก่อน แล้วบอลทะลุซิกแซ็กต่อ" },
		E = { Id = "SpiralVoidPull", Name = "Spiral Void Pull", Kanji = "螺旋虚空", Cost = 75, Cast = 2.0, Hit = 1.4, Color = "7D55DC", Blurb = "ดูดบล็อก + กางม่านมิติหลังแป้น 20 วิ พอบอลหลุดจะวาร์ปขึ้นอัดหน้าบอส 1 ครั้ง" },
		R = { Id = "WarpingGiantShuriken", Name = "Warping Giant Shuriken", Kanji = "歪曲大手裏剣", Cast = 5.2, Hit = 3.8, Color = "55BEFF", Blurb = "นักรบเกราะฟ้ามีปีกขว้างดาวกระจายมิติยักษ์แปดอัน" },
	}),
	hero("CrimsonAvenger", "LeafVillage", "Epic", "Crimson Eye Avenger", "紅眼復讐", "สายฟ้าที่ฟันแม้แต่เทพ", "9146F5", "46B4FF", {
		Q = { Id = "ChainLightningArc", Name = "Chain Lightning Arc", Kanji = "連鎖電弧", Cast = 1.6, Hit = 1.2, Color = "50C3FF", Blurb = "สายฟ้ากระโดดใส่สิบบล็อก" },
		E = { Id = "EverblackFlame", Name = "Everblack Flame", Kanji = "不滅黒炎", Cast = 1.8, Hit = 1.4, Color = "7A3CC8", Blurb = "ไฟดำที่ไม่มีวันดับ" },
		R = { Id = "StormforgedArrow", Name = "Stormforged Arrow", Kanji = "雷嵐の矢", Cast = 4.9, Hit = 3.8, Color = "9B5FFF", Blurb = "ธนูดอกเดียว ทะลุทุกอย่าง" },
	}),
	hero("FoxRascal", "LeafVillage", "Legendary", "Fox Spirit Rascal", "狐霊童子", "พูดแล้วไม่คืนคำ", "FFB923", "FF5F19", {
		Q = { Id = "MirrorCloneRush", Name = "Mirror Clone Rush", Kanji = "鏡像分身", Cast = 2.1, Hit = 1.62, Color = "FFC332", Blurb = "ร่างแยกช่วยปั้นลูกลมเกลียวใส่มือขวา แล้วพุ่งกระแทกบอส ก่อนปล่อยร่างแยกออกลุย" },
		E = { Id = "SpiralBladeBurst", Name = "Spiral Blade Burst", Kanji = "螺旋刃爆", Cast = 2.5, Hit = 1.3, Color = "73EBFF", Blurb = "สามร่างปั้นกงจักรลมสี่คม ขว้างใส่ก่อน แล้วพุ่งตามเข้ากลางโดมลม" },
		R = { Id = "FoxSpiritOrb", Name = "Fox Spirit Orb", Kanji = "狐霊玉", Cast = 5.9, Hit = 4.85, Color = "FF7823", Blurb = "จิ้งจอกเก้าหางอ้าปากอัดพลังเก้าหางเป็นลูกทมิฬ แล้วพ่นถล่มไปตามถนน" },
	}),
	hero("CrimsonMoon", "LeafVillage", "Legendary", "Crimson Moon Legend", "紅月伝説", "ตำนานแห่งเนตรสีชาด", "C32D37", "D9A93A", {
		Q = { Id = "GreatFireWave", Name = "Great Fire Wave", Kanji = "大火炎波", Cast = 2.1, Hit = 1.3, Color = "FF501E", Blurb = "พ่นคลื่นเพลิงเป็นทางตรงเข้าหาบอส ทิ้งไฟเผาไหม้ที่ค่อยๆ ลามไปยังบล็อกข้างเคียง" },
		E = { Id = "TimberSerpent", Name = "Armored Nine-Tailed Fox", Kanji = "鎧九尾狐", Cast = 2.8, Hit = 1.75, Color = "2D5BFF", Blurb = "อัญเชิญจิ้งจอกเก้าหางสวมเกราะ ฟันดาบคู่แล้วพุ่งทะลวงถนนใส่บอส" },
		R = { Id = "TwinMeteorFall", Name = "Twin Meteor Fall", Kanji = "双隕石落", Cast = 5.9, Hit = 2.5, Color = "DC4B2D", Blurb = "อุกกาบาตลูกแรกถล่มถนน แล้วลูกที่สองที่ใหญ่กว่าตกทับบอส" },
	}),
	------------------------------------------------------------------ Curse Wardens
	hero("BlindfoldMage", "CurseWardens", "Mythic", "Blindfold Sorcerer", "眼帯術師", "ไม่มีใครเข้าใกล้ได้", "A546FF", "3CAAFF", {
		Q = { Id = "AzureVortex", Behavior = "GravityPull", Name = "Azure Vortex (Pull)", Kanji = "蒼渦吸引", Cast = 1.75, Hit = 1.75, Color = "37A5FF", Blurb = "หลุมสีน้ำเงินดูดบล็อกและบอสมาบดขยี้" },
		E = { Id = "CrimsonBurst", Behavior = "RepulsionBlast", Name = "Crimson Burst (Blast)", Kanji = "紅爆反発", Cast = 2.0, Hit = 1.5, Color = "FF3741", Blurb = "แรงระเบิดสีแดงผลักทุกอย่างกระเด็น" },
		R = { Id = "VioletErasure", Behavior = "VioletErasure", Name = "Violet Erasure", Kanji = "紫滅", Cast = 5.9, Hit = 5.2, Color = "AF41FF", Blurb = "ลบทั้งทางให้หายไป รวมถึงบอส" },
	}),
	hero("PinkBrawler", "CurseWardens", "Common", "Pink Fist Brawler", "桜拳", "ชกก่อน และชกซ้ำ", "E62D46", "2A7CFF", {
		Q = { Id = "DelayedEchoPunch", Name = "Delayed Echo Punch", Kanji = "遅延反響拳", Cast = 1.6, Hit = 1.25, Color = "41A5F5", Blurb = "ทุกหมัดโดนซ้ำอีกหนึ่งครั้ง" },
		E = { Id = "DarkSparkCombo", Name = "Dark Spark Combo", Kanji = "黒光連撃", Cast = 1.8, Hit = 1.35, Color = "EB2337", Blurb = "ประกายดำสี่ครั้ง แรงขึ้นทุกครั้ง" },
		R = { Id = "PerfectDarkStrike", Name = "Perfect Dark Strike", Kanji = "完璧黒撃", Cast = 4.5, Hit = 3.5, Color = "DC192D", Blurb = "หมัดเดียวสมบูรณ์แบบ ผ่าถนนทั้งสาย" },
	}),
	hero("ShadowSummoner", "CurseWardens", "Common", "Shadow Beast Summoner", "影獣召喚", "เรียกพวกมันจากเงาตัวเอง", "3E7A62", "EBC34B", {
		Q = { Id = "TwinShadowWolves", Name = "Twin Shadow Wolves", Kanji = "双影狼", Cast = 1.7, Hit = 1.3, Color = "8CA0DC", Blurb = "หมาป่าเงาสองตัวเปิดทางให้" },
		E = { Id = "ThunderbirdStrike", Name = "Thunderbird Strike", Kanji = "雷鳥撃", Cast = 1.8, Hit = 1.4, Color = "FFB937", Blurb = "นกสายฟ้าฟาดลงไปตลอดทาง" },
		R = { Id = "EightTurnWheelGuardian", Name = "Eight-Turn Wheel Guardian", Kanji = "八転法輪", Cast = 4.9, Hit = 3.4, Color = "F0C84B", Blurb = "วงล้อหมุนแปดครั้ง ยิ่งหมุนยิ่งแกร่ง" },
	}),
	hero("CurseTyrant", "CurseWardens", "Mythic", "Tattooed Curse Tyrant", "刺青呪王", "จงรู้ที่ของตัวเอง", "E12837", "2D141E", {
		Q = { Id = "InvisibleCrossCut", Name = "Invisible Cross Cut", Kanji = "見えぬ十字斬", Cast = 1.6, Hit = 1.2, Color = "EB2D3C", Blurb = "คมมองไม่เห็นไขว้กันหน้าบอล" },
		E = { Id = "FlameArrowBlast", Name = "Flame Arrow Blast", Kanji = "炎矢爆", Cast = 1.9, Hit = 1.5, Color = "FF7323", Blurb = "ธนูไฟที่จบด้วยระเบิด" },
		R = { Id = "CursedShrine", Name = "Cursed Shrine Domain", Kanji = "呪祠領域", Cast = 5.2, Hit = 3.7, Color = "D71E2D", Blurb = "ศาลเจ้าผุดขึ้น แล้วฟันไม่หยุด" },
	}),
	------------------------------------------------------------------ Hero Academy
	hero("GreenHeir", "HeroAcademy", "Common", "Green Spark Heir", "緑光継承", "ยิ้มไว้ แล้วค่อยต่อย", "2DE191", "E9ECEF", {
		Q = { Id = "DarkTendrilPull", Name = "Dark Tendril Pull", Kanji = "黒触手", Cast = 1.8, Hit = 1.3, Color = "23C391", Blurb = "แส้ดึงบล็อกมารวมกันแล้วบดขยี้" },
		E = { Id = "StoredPowerFingerFlick", Name = "Stored-Power Finger Flick", Kanji = "蓄力指弾", Cast = 1.7, Hit = 1.3, Color = "55F5AF", Blurb = "ดีดนิ้วครั้งเดียว ลมแรงดั่งพายุ" },
		R = { Id = "FullPowerGalePunch", Name = "Full-Power Gale Punch", Kanji = "全力烈風拳", Cast = 4.7, Hit = 3.6, Color = "32EB9B", Blurb = "พลังเต็มร้อย แค่แรงลมก็พังบล็อก" },
	}),
	hero("BlastHothead", "HeroAcademy", "Common", "Blast Palm Hothead", "掌爆", "ดัง ดังกว่า ดังที่สุด", "FF7823", "FFD741", {
		Q = { Id = "ArmorPiercingBlast", Name = "Armor-Piercing Blast", Kanji = "貫通爆弾", Cast = 1.5, Hit = 1.15, Color = "FFA52D", Blurb = "กระสุนเจาะเกราะ พุ่งตรงไม่มีเบี้ยว" },
		E = { Id = "StunGrenade", Name = "Stun Grenade", Kanji = "閃光弾", Cast = 1.6, Hit = 1.3, Color = "FFE15F", Blurb = "ระเบิดแสงสองลูก ที่นี่กับที่บอส" },
		R = { Id = "SpinningFirestormDive", Name = "Spinning Firestorm Dive", Kanji = "回転炎嵐落", Cast = 4.7, Hit = 3.6, Color = "FF5F19", Blurb = "หมุนเป็นพายุไฟแล้วพุ่งลงไป" },
	}),
	hero("FrostfireProdigy", "HeroAcademy", "Rare", "Frostfire Prodigy", "氷炎", "พลังของเขาเอง ทั้งสองซีก", "7FD3F7", "E8782A", {
		Q = { Id = "SkywardIceSpikes", Name = "Skyward Ice Spikes", Kanji = "昇天氷槍", Cast = 1.7, Hit = 1.2, Color = "73E1FF", Blurb = "แช่แข็งบล็อก แตกแล้วโดนตัวข้างๆ ด้วย" },
		E = { Id = "SuddenHeatBurst", Name = "Sudden Heat Burst", Kanji = "急熱爆", Cast = 1.9, Hit = 1.4, Color = "E8782A", Blurb = "ร้อนฉับพลัน ของที่แข็งอยู่ระเบิดหมด" },
		R = { Id = "FrostFlameFlash", Name = "Frost and Flame Flash", Kanji = "氷炎一閃", Cast = 4.9, Hit = 3.7, Color = "55CDFF", Blurb = "น้ำแข็งกับไฟพร้อมกันในแวบเดียว" },
	}),
	hero("GoldenChampion", "HeroAcademy", "Epic", "Golden Smile Champion", "黄金微笑", "ไม่ต้องกลัวแล้ว เพราะเขามาแล้ว!", "FFCD37", "D8434B", {
		Q = { Id = "UpdraftPunch", Name = "Updraft Punch", Kanji = "上昇風拳", Cast = 1.5, Hit = 1.2, Color = "FFD746", Blurb = "หมัดเดียว ลมล้วนๆ พุ่งขึ้นไป" },
		E = { Id = "CrossChopAirburst", Name = "Cross Chop Airburst", Kanji = "十字空裂", Cast = 1.7, Hit = 1.35, Color = "F0605A", Blurb = "สับไขว้กลางอากาศแล้วระเบิด" },
		R = { Id = "AllOutFinalPunch", Name = "All-Out Final Punch", Kanji = "渾身最終拳", Cast = 5.0, Hit = 3.9, Color = "FFC82D", Blurb = "แรงทั้งหมดที่มี ในหมัดเดียว" },
	}),
	------------------------------------------------------------------ Wall Scouts
	hero("SpinningCaptain", "WallScouts", "Epic", "Spinning Blade Captain", "回転刃", "ทหารที่แข็งแกร่งที่สุดของมนุษยชาติ", "7C8BA6", "8E1B2C", {
		Q = { Id = "CableHookLaunch", Name = "Cable Hook Launch", Kanji = "鋼線射出", Cast = 1.6, Hit = 1.2, Color = "C5CBD1", Blurb = "ยิงสายเคเบิลเกาะบล็อกที่ไกลที่สุด แล้วดีดตัวไป" },
		E = { Id = "SpinningSlash", Name = "Spinning Slash", Kanji = "回転斬り", Cast = 1.8, Hit = 1.4, Color = "DDE3E8", Blurb = "บอลหมุนเป็นใบมีด ชนผนังแล้วเลี้ยวไปหาบล็อกที่ใกล้ที่สุด" },
		R = { Id = "SpinningSlashBarrage", Name = "Spinning Slash Barrage", Kanji = "回転斬り", Cast = 4.8, Hit = 3.6, Color = "9FB0BC", Blurb = "หมุนเป็นลูกข่าง ไล่ฟันบล็อกทั่วสนาม" },
	}),
	hero("WallBreaker", "WallScouts", "Epic", "Roaring Wall Breaker", "咆哮巨壁", "ฉันจะเดินหน้าต่อไป", "4F5A32", "FFD040", {
		Q = { Id = "LightningGiantForm", Name = "Lightning Giant Form", Kanji = "雷光巨化", Cast = 2.2, Hit = 1.55, Color = "F5D64A", RadiusMult = 1.35, Blurb = "แปลงร่างไททันต่อยบอสเต็มแรง แล้วบอลขยายใหญ่ชนแรงขึ้น" },
		E = { Id = "Hardening", Name = "Hardening", Kanji = "硬質化", Cast = 2.4, Hit = 1.65, Color = "C9A27E", Blurb = "แปลงร่างไททันยกหินยักษ์ทุ่มใส่บอส + เกราะแข็งรอยร้าวลามทั้งแถว" },
		R = { Id = "ColossusMarch", Name = "Colossus March", Kanji = "巨人群行進", Cast = 5.2, Hit = 3.9, Color = "D8B39A", Blurb = "ร่างยักษ์ในกำแพงเดินเป็นแถว เหยียบทั้งถนน" },
	}),
	------------------------------------------------------------------ Trial Hunters
	hero("SpikyAngler", "TrialHunters", "Rare", "Green Spiky Angler", "緑棘釣人", "เป่ายิ้งฉุบ! ค้อน กรรไกร กระดาษ!", "E07A2A", "FFB02E", {
		Q = { Id = "FistGameRock", Name = "Fist Game: Rock", Kanji = "拳勝負 石", Cast = 1.6, Hit = 1.2, Color = "FFB02E", Blurb = "หมัดค้อนต่อยบอลให้พุ่งแรงขึ้น" },
		E = { Id = "FistGameScissors", Name = "Fist Game: Scissors", Kanji = "拳勝負 鋏", Cast = 1.7, Hit = 1.3, Color = "FFC65A", Blurb = "ใบมีดกรรไกรตัดเฉียงไขว้กัน" },
		R = { Id = "FistGamePaper", Name = "Fist Game: Paper", Kanji = "拳勝負 紙", Cast = 4.9, Hit = 3.7, Color = "FFD98A", Blurb = "ร่างผู้ใหญ่ ปล่อยลูกพลังใส่บอส" },
	}),
	hero("SilverAssassin", "TrialHunters", "Rare", "Silver Hair Heir Assassin", "銀髪暗殺", "เพื่อนของฉันมีแค่คนเดียว", "E6E8EE", "A87CFF", {
		Q = { Id = "AssassinsClaw", Name = "Assassin's Claw", Kanji = "爪", Cast = 1.6, Hit = 1.2, Color = "C9CED6", Blurb = "กรงเล็บ ชนบล็อกแล้วฉีกบล็อกข้างเคียง" },
		E = { Id = "LightningReflex", Name = "Lightning Reflex", Kanji = "銀髪暗殺", Cast = 1.7, Hit = 1.3, Color = "A87CFF", Blurb = "เร็วขึ้นมาก เด้งเป็นมุมคมแบบซิกแซก" },
		R = { Id = "LightningCrownRush", Name = "Lightning Crown Rush", Kanji = "雷冠疾走", Cast = 4.6, Hit = 3.4, Color = "7B4DE0", Blurb = "บอลเป็นสายฟ้า ซิกแซกไล่บล็อกทั่วสนาม" },
	}),
	------------------------------------------------------------------ Shadow Risers
	hero("ShadowSovereign", "ShadowRisers", "Legendary", "Shadow Army Sovereign", "影軍団", "จงลุกขึ้น", "1C2440", "8E5CFF", {
		Q = { Id = "ShadowStep", Name = "Shadow Step", Kanji = "影歩", Cast = 1.6, Hit = 1.2, Color = "5B3FA8", Blurb = "บอลทิ้งเงาไว้ตามทาง เงาวิ่งตามและชนบล็อกซ้ำ" },
		E = { Id = "RiseShadows", Name = "Rise, Shadows", Kanji = "影よ起て", Cast = 1.9, Hit = 1.4, Color = "8E5CFF", Blurb = "ปลุกทหารเงาสามตน ไปตีบล็อกที่เหลือ" },
		R = { Id = "ShadowArmyMarch", Name = "Shadow Army March", Kanji = "影軍団", Cast = 5.0, Hit = 3.8, Color = "3B2566", Blurb = "กองทัพเงาโผล่จากพื้น บุกขึ้นไปหาบอสพร้อมกัน" },
	}),
	hero("GoldenDancer", "ShadowRisers", "Common", "Golden Sword Dancer", "金剣舞", "ดาบที่เร็วที่สุด", "D6E6F2", "B5653A", {
		Q = { Id = "SwordDance", Name = "Sword Dance", Kanji = "剣舞", Cast = 1.6, Hit = 1.2, Color = "FFE9A8", Blurb = "ฟันเป็นวงโค้งรอบบอล" },
		E = { Id = "SwiftStep", Name = "Swift Step", Kanji = "疾走", Cast = 1.6, Hit = 1.1, Color = "FFF4CC", Blurb = "ทั้งทีมเดินเร็วขึ้น ช่วยรับบอลที่ไปมุมไกล" },
		R = { Id = "DanceOfLight", Name = "Dance of Light", Kanji = "光の舞", Cast = 4.7, Hit = 3.5, Color = "D9A23A", Blurb = "บอลทิ้งเส้นแสงตามทาง เส้นแสงตัดบล็อก" },
	}),
	------------------------------------------------------------------ Orb Seekers
	hero("OrangeFighter", "OrbSeekers", "Mythic", "Orange Gi Martial Artist", "橙衣武道家", "พลังของทุกคน รวมเป็นลูกเดียว", "3FB8E6", "F07C1E", {
		Q = { Id = "CrimsonPowerSurge", Name = "Crimson Power Surge", Kanji = "紅蓮増幅", Cast = 1.8, Hit = 1.2, Color = "E0312B", Blurb = "เปิดออร่าแดงเพลิง + ยิงหมัดพลัง 5 นัดกวาดบล็อก ร่างเร็วและแรงขึ้น" },
		E = { Id = "BlinkStep", Name = "Blink Step", Kanji = "瞬間跳躍", Cast = 2.2, Hit = 1.05, Color = "BFEFFF", Blurb = "ชาร์จลำแสงแล้ววาร์ปโผล่จ่อหน้าบอส ยิงคลื่นพลังเผาขนกวาดบล็อกรอบหน้าบอส" },
		R = { Id = "GatheredWishesOrb", Name = "Gathered Wishes Orb", Kanji = "橙衣武道家", Cast = 5.85, Hit = 3.9, Color = "8FE0F7", Blurb = "ลูกพลังยักษ์กลิ้งขึ้นไปบดทั้งแถบ ยิ่งมีเพื่อนยิ่งแรง" },
	}),
	------------------------------------------------------------------ Sea Rovers (เพิ่มชุดที่ 2)
	hero("CrimsonCaptain", "SeaRovers", "Legendary", "Crimson Hair Captain", "紅髪船長", "แค่ปล่อยพลังข่ม ทุกอย่างก็เงียบ", "B5292A", "1F2A4A", {
		Q = { Id = "KingsPressure", Name = "King's Pressure", Kanji = "王者の威圧", Cast = 1.7, Hit = 1.3, Color = "7A0F14", Blurb = "บล็อกทั้งสนามรับดาเมจสองเท่าชั่วขณะ" },
		E = { Id = "TwinCrescentSlash", Name = "Twin Crescent Slash", Kanji = "双月牙斬", Cast = 1.8, Hit = 1.4, Color = "F1EEE6", Blurb = "คลื่นดาบโค้งสองเส้นไปบรรจบหน้าบอส" },
		R = { Id = "SkySplittingDiagonal", Name = "Sky-Splitting Diagonal", Kanji = "裂天斜斬", Cast = 5.0, Hit = 3.8, Color = "C4202A", Blurb = "ฟันครั้งเดียวเป็นแนวทแยงกว้างทั้งสนาม" },
	}),
	hero("SpottedSurgeon", "SeaRovers", "Prism", "Spotted Hat Surgeon", "手術空間", "ในวงนี้ ฉันคือกฎ", "7C8A3A", "B9A6F0", {
		Q = { Id = "PositionSwap", Name = "Position Swap", Kanji = "位置入替", Cast = 1.6, Hit = 1.2, Color = "B9A6F0", CastWhileStunned = true, Blurb = "กดหลุดสตั้น+ล้างดีบัฟทั้งทีม วาร์ปบอล 1 ลูกที่ใกล้ตกขึ้นไปอัดบอสตรง ๆ" },
		E = { Id = "PiercingZone", Name = "手術空間", Kanji = "貫通領域", Cost = 65, Cast = 1.8, Hit = 1.3, Color = "C9BAF5", Blurb = "โดมครอบบอส 8.5 วิ เร่งบอลเด้งรัวรอบบอส + เปิดเกจฮีลหัวใจ +1 (ไม่จำกัดเวลา)" },
		R = { Id = "LevitatingSlashZone", Name = "浮遊斬域", Kanji = "浮遊斬域", BossDamage = 440, Cast = 4.8, Hit = 3.6, Color = "9F88E6", Blurb = "ฟันทั้งสนาม 3 จังหวะ + ทิ้งโดมผ่าตัด 6 วิ และบอสรับดาเมจ +20%" },
	}),
	------------------------------------------------------------------ Curse Wardens (เพิ่มชุดที่ 2)
	premium(hero("HauntedSwordsman", "CurseWardens", "Prism", "Haunted Ring Swordsman", "憑霊指輪", "ช่วยฉันหน่อย วิญญาณผู้พิทักษ์", "9474DC", "D5DBE3", {
		Q = { Id = "MimicCopy", Name = "Mimic", Kanji = "模倣", Cast = 0.75, Hit = 0.35, Color = "D5DBE3", Blurb = "สุ่มใช้ท่า Q หรือ E ของฮีโร่ตัวอื่น" },
		E = { Id = "SwordDomain", Name = "Sword Domain", Kanji = "憑剣領域", Cast = 1.6, Hit = 0.8, Color = "B9A2EC", Blurb = "กางเขตดาบ บอลโดนดาบแล้วได้ใช้ท่าที่คัดลอก" },
		R = { Id = "GuardianSpiritRampage", Name = "Ring Vow: Guardian Spirit Rampage", Kanji = "守護霊暴走", Cast = 2.5, Hit = 1.5, Color = "A9A3E0", Blurb = "สวมแหวน เรียกวิญญาณยิงลำแสงใส่บอส" },
	})),
	hero("PolearmFighter", "CurseWardens", "Common", "Spectacles Polearm Fighter", "眼鏡武闘", "ไม่ต้องมีพลังคำสาป ก็แข็งแกร่งได้", "6B3A2A", "3B3F46", {
		Q = { Id = "ThreeSectionStaff", Name = "Three-Section Staff", Kanji = "三節棍", Cast = 1.9, Hit = 1.2, Color = "C8D0C0", Blurb = "หวดบอลผ่านกลุ่มบล็อกที่หนาที่สุด แล้วพุ่งใส่บอส" },
		E = { Id = "SoulCleavingBlade", Name = "Soul-Cleaving Blade", Kanji = "眼鏡武闘", Cast = 1.8, Hit = 1.4, Color = "E6E6EA", Blurb = "ฟันแนวนอนทั้งแถวที่บล็อกเหลือมากที่สุด" },
		R = { Id = "RicochetBladeDance", Name = "Ricochet Blade Dance", Kanji = "跳刃乱舞", Cast = 4.6, Hit = 3.5, Color = "A8746A", Blurb = "ใบมีดหมุนพุ่งใส่บอส แล้วดีดเฉือนไปมารอบตัว" },
	}),
	------------------------------------------------------------------ Phantom Brawlers
	hero("StarDelinquent", "PhantomBrawlers", "Epic", "Star Cap Delinquent", "星帽不良", "น่าเบื่อชะมัด", "3A3D45", "2F8F8A", {
		Q = { Id = "PhantomRushPunches", Name = "Phantom Rush Punches", Kanji = "幻影連打", Cast = 1.7, Hit = 1.3, Color = "55B3AC", Blurb = "นักสู้เงาต่อยรัวใส่บล็อกรอบบอล" },
		E = { Id = "PiercingFingerShot", Name = "Piercing Finger Shot", Kanji = "貫通指弾", Cast = 1.7, Hit = 1.3, Color = "9ED9D3", Blurb = "นิ้วยืดเป็นเส้นตรงทะลุไปหาบอส" },
		R = { Id = "FrozenMoment", Name = "Frozen Moment", Kanji = "停止の刻", Cast = 5.0, Hit = 3.8, Color = "2F8F8A", Blurb = "หยุดเวลา บอสหยุดนิ่ง บอลทะลุทุกอย่าง" },
	}),
	hero("GoldenNightLord", "PhantomBrawlers", "Rare", "Golden Night Lord", "黄金夜帝", "เจ้าก็แค่ปุถุชน", "6E2230", "7A66B4", {
		Q = { Id = "KnifeThrow", Name = "Knife Throw", Kanji = "ナイフ", Cast = 1.6, Hit = 1.2, Color = "C9CED6", Blurb = "มีดห้าเล่มพุ่งเป็นพัด ปักบล็อกแรกที่โดน" },
		E = { Id = "PhantomBarrage", Name = "Phantom Barrage", Kanji = "幻影乱打", Cast = 1.8, Hit = 1.4, Color = "7A66B4", Blurb = "นักสู้เงาต่อยรัวใส่บล็อกที่ขวางทาง" },
		R = { Id = "StoppedTimeRoadRoller", Name = "Stopped-Time Road Roller", Kanji = "黄金夜帝", Cast = 5.0, Hit = 3.8, Color = "E8C24A", Blurb = "หยุดเวลา โปรยมีด แล้วทิ้งรถบดถนนใส่บอส" },
	}),
	------------------------------------------------------------------ Orb Seekers (ต่อ)
	hero("RoyalPrince", "OrbSeekers", "Rare", "Proud Royal Prince", "傲慢王子", "เจ้าชายไม่ยอมแพ้ใคร", "B87333", "9B4DFF", {
		Q = { Id = "VioletCrossBeam", Name = "Violet Cross Beam", Kanji = "紫十字光線", Cast = 1.6, Hit = 1.25, Color = "9B4DFF", Blurb = "ลำแสงม่วงสองเส้นไขว้กันกลางถนน" },
		E = { Id = "PlantedEnergyMine", Name = "Planted Energy Mine", Kanji = "設置気弾", Cast = 1.8, Hit = 1.4, Color = "B06CFF", Blurb = "ลูกพลังติดบนบล็อก ระเบิดเมื่อบอลชน" },
		R = { Id = "GoldenWideBeam", Name = "Golden Wide Beam", Kanji = "黄金広域光線", Cast = 4.9, Hit = 3.8, Color = "FFD23A", Blurb = "ลำแสงทองกว้างเต็มถนน" },
	}),
	------------------------------------------------------------------ Blade Corps
	hero("CheckeredBlade", "BladeCorps", "Epic", "Checkered Scar Swordsman", "市松流水", "ใจที่นิ่งเหมือนน้ำ ไฟที่ลุกเหมือนตะวัน", "1F6F78", "FF7A2A", {
		Q = { Id = "RipplingWaterSlash", Name = "Rippling Water Slash", Kanji = "波紋水斬", Cast = 1.7, Hit = 1.3, Color = "3FA9F5", Blurb = "บอลวิ่งเป็นคลื่นน้ำ เฉี่ยวบล็อกข้างทางได้กว้างขึ้น" },
		E = { Id = "SunfireCircleDance", Name = "Sunfire Circle Dance", Kanji = "陽炎円舞", Cast = 1.8, Hit = 1.4, Color = "FF7A2A", Blurb = "ทุกครั้งที่บอลชน จะทิ้งวงไฟไว้บนถนน" },
		R = { Id = "FigureEightFlameWyrm", Name = "Figure-Eight Flame Wyrm", Kanji = "八字炎龍", Cast = 4.8, Hit = 3.6, Color = "FFC04A", Blurb = "มังกรไฟพาบอลบินเป็นเลขแปดทะลุทุกอย่าง" },
	}),
	hero("SleepyThunder", "BladeCorps", "Rare", "Sleepy Thunder Blade", "眠雷", "หลับเมื่อไร เก่งที่สุดเมื่อนั้น", "E8872B", "FFE45C", {
		Q = { Id = "LightningLineDash", Name = "Lightning Line Dash", Kanji = "雷光直線", Cast = 1.5, Hit = 1.15, Color = "FFE45C", Blurb = "พุ่งเป็นเส้นตรงขึ้นไปหาบอส ทะลุบล็อกในแนว" },
		E = { Id = "SixfoldLightningDash", Name = "Sixfold Lightning Dash", Kanji = "雷光六連", Cast = 1.8, Hit = 1.4, Color = "FFD23A", Blurb = "พุ่งตรงหกครั้ง แต่ละครั้งเล็งไปทางที่บล็อกหนาแน่น" },
		R = { Id = "ThunderWyrmZigzag", Name = "Thunder Wyrm Zigzag", Kanji = "雷龍稲妻", Cast = 4.6, Hit = 3.4, Color = "F29A1F", Blurb = "มังกรสายฟ้าวิ่งขึ้นลงเป็นเส้นตรง ทะลุทุกอย่าง" },
	}),
	------------------------------------------------------------------ Soul Wardens
	hero("OrangeReaper", "SoulWardens", "Legendary", "Orange Spike Soul Reaper", "橙髪死神", "ถ้าฉันไม่ปกป้อง ก็ไม่มีใครปกป้อง", "F07A1E", "1F2A4A", {
		Q = { Id = "CrescentMoonWave", Name = "Crescent Moon Wave", Kanji = "弦月斬波", Cast = 1.95, Hit = 1.45, Color = "56C8FF", Blurb = "คลื่นดาบเสี้ยวจันทร์วิ่งตรงไปหาบอส" },
		E = { Id = "TripleBlinkDash", Name = "Triple Blink Dash", Kanji = "三連瞬移", Cast = 2.2, Hit = 1.7, Color = "E8E8EE", Blurb = "วาร์ปความเร็วแสงทิ้งเงาติดตา ฟันคลื่นดาบ 3 จังหวะพุ่งหาบอส" },
		R = { Id = "BlackMoonEclipseSlash", Name = "Black Moon Eclipse Slash", Kanji = "黒月蝕斬", Cast = 5.9, Hit = 4.2, Color = "2C4FC4", Blurb = "สวมหน้ากากวิญญาณปลดปล่อยพลัง ฟาดคลื่นจันทร์เสี้ยวสีคราม-แดงยักษ์ผ่าถนน" },
	}),
	hero("SnowMaiden", "SoulWardens", "Common", "Snow Dance Soul Maiden", "雪舞", "จงเต้นรำ ดาบหิมะขาว", "C4E4F7", "7A5AA8", {
		Q = { Id = "FrostRingDance", Name = "Frost Ring Dance", Kanji = "霜輪の舞", Cast = 1.7, Hit = 1.3, Color = "DDF4FF", Blurb = "วงน้ำแข็ง ทำให้บล็อกในวงเปราะ" },
		E = { Id = "GlacierWaveDance", Name = "Glacier Wave Dance", Kanji = "氷河波の舞", Cast = 1.8, Hit = 1.4, Color = "C4ECFF", Blurb = "คลื่นน้ำแข็งวิ่งตรงไปหาบอส ทำบล็อกเป็นแนวให้เปราะ" },
		R = { Id = "AbsoluteZeroField", Name = "Absolute Zero Field", Kanji = "絶対零度域", Cast = 4.8, Hit = 3.6, Color = "EEF9FF", Blurb = "ทั้งสนามเป็นน้ำแข็ง บล็อกเปราะทั้งสนาม" },
	}),
	------------------------------------------------------------------ Grimoire Knights
	hero("AntiMagicBoy", "GrimoireKnights", "Rare", "Shouting Anti-Magic Boy", "叫喚黒剣", "ไม่ยอมแพ้ คือเวทมนตร์ของฉัน", "3A3D45", "B82938", {
		Q = { Id = "ArmorBreakingBlackBlade", Name = "Armor-Breaking Black Blade", Kanji = "砕鎧黒剣", Cast = 1.6, Hit = 1.2, Color = "2B2B30", Blurb = "ดาบดำ ทะลุเกราะของบล็อกทันที" },
		E = { Id = "ReturnStrikeBlackBlade", Name = "Return-Strike Black Blade", Kanji = "返撃黒剣", Cast = 1.8, Hit = 1.4, Color = "8E1B1B", Blurb = "ตีการโจมตีของบอสที่ผ่านใกล้บอล กลับไปหาบอส" },
		R = { Id = "GiantBlackBladeCharge", Name = "Giant Black Blade Charge", Kanji = "巨大黒剣突進", Cast = 4.9, Hit = 3.7, Color = "3A0F12", Blurb = "ดาบดำยักษ์พุ่งไปหาบอส ลบเกราะและโล่รูน" },
	}),
	hero("WindProdigy", "GrimoireKnights", "Common", "Wind Spirit Prodigy", "風精霊", "ฉันจะเป็นจักรพรรดิเวท", "CFE3F0", "A8E0B0", {
		Q = { Id = "ToweringTornado", Name = "Towering Tornado", Kanji = "昇塔竜巻", Cast = 1.7, Hit = 1.3, Color = "DFF5E1", Blurb = "ลมหมุนพาบอลโค้งเป็นวง แล้วเหวี่ยงขึ้นไปหาบอส" },
		E = { Id = "TailwindRescue", Name = "Tailwind Rescue", Kanji = "追い風救助", Cost = 75, Cast = 1.7, Hit = 1.2, Color = "A8E0B0", Blurb = "กางม่านลม 20 วิ ช่วยพัดบอลที่กำลังจะหลุดกลับขึ้นไป 1 ครั้ง" },
		R = { Id = "GaleArrowDive", Name = "Gale Arrow Dive", Kanji = "烈風矢", Cast = 4.7, Hit = 3.5, Color = "7FBF8A", Blurb = "ธนูลมเส้นตรง บอลตามไปทะลุบล็อก" },
	}),
}

local crewById = {}
for _, c in CREWS do
	crewById[c.Id] = c
end

return { Heroes = HEROES, Crews = CREWS, CrewById = crewById }
