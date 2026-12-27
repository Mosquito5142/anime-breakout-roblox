--!strict
-- Hero awakening (docs/AWAKENING_DESIGN.md): what every level costs and gives. Pure data and small helpers, read by the
-- server (saves, match) and the client (pages, practice street). A new wave = its heroes in HEROES and WAVE raised.
-- Rarities are never written here: they always come from the roster.
local GameConfig = require(script.Parent:WaitForChild("GameConfig"))

export type Level = { Kind: string, Title: string, Desc: string, Dmg: number?, Mods: { [string]: any }? }
export type HeroSpec = { Wave: number, A0: number?, Base: { [string]: any }?, Color: Color3, Core: Color3, Style: string, Levels: { Level } }

local Awakening = {}

Awakening.WAVE = 5
Awakening.MAX_LEVEL = 6

-- copies needed for A1 .. A6. Copies (and shards) are the whole price: no coins, no Robux
Awakening.Costs = {
	Common = { 2, 2, 4, 4, 6, 6 },
	Rare = { 2, 2, 2, 4, 4, 6 },
	Epic = { 1, 1, 1, 2, 2, 2 },
	Legendary = { 1, 1, 1, 1, 2, 2 },
	Mythic = { 1, 1, 1, 1, 1, 2 },
	Prism = { 1, 1, 1, 1, 1, 1 },
} :: { [string]: { number } }
Awakening.ShardValue = { Common = 1, Rare = 2, Epic = 3, Legendary = 5, Mythic = 8, Prism = 12 } :: { [string]: number }
-- skill damage only, and only for heroes whose wave is out
Awakening.A0Nerf = { Common = -0.05, Rare = -0.06, Epic = -0.07, Legendary = -0.08, Mythic = -0.08, Prism = -0.10 } :: { [string]: number }
Awakening.MAXED_COIN_REFUND = 10 -- a copy of a finished hero, when nobody of that rarity or below is left to awaken
Awakening.FUSION_PER_LEVEL = 0.015

local hex = Color3.fromHex
local function stat(title: string, desc: string, dmg: number, mods: { [string]: any }?): Level
	return { Kind = "Stat", Title = title, Desc = desc, Dmg = dmg, Mods = mods }
end
local function ability(title: string, desc: string, mods: { [string]: any }): Level
	return { Kind = "Ability", Title = title, Desc = desc, Mods = mods }
end
local function awakened(title: string, desc: string, mods: { [string]: any }): Level
	return { Kind = "Awakened", Title = title, Desc = desc, Mods = mods }
end

-- Dmg is the total so far, not a step (A3 "+10%" already holds A1's 5%). Mods of a later level replace earlier ones.
-- Color / Core / Style: the aura of A6, drawn by Client/AwakeningFX.
Awakening.Heroes = {
	FlameChef = {
		Wave = 1, Color = hex("3D4FE0"), Core = hex("EEF1FF"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5% · Q กว้างขึ้น", "ดาเมจสกิลรวม +5% · Q กว้าง 2.4 → 2.8", 0.05, { KickWidth = 2.8 }),
			ability("E ระเบิด +2 จุด", "E ระเบิดวน 7 → 9 จุด", { SpinBursts = 9 }),
			stat("ดาเมจ +10% · E ใหญ่ขึ้น", "ดาเมจสกิลรวม +10% · E รัศมี 5 → 5.8", 0.10, { SpinRadius = 5.8 }),
			ability("R เสาไฟ +1 ต้น", "R เสาไฟ 5 → 6 ต้น", { Pillars = 6 }),
			stat("ดาเมจ +15% · R ใหญ่ขึ้น", "ดาเมจสกิลรวม +15% · R รัศมีเสาไฟ +1", 0.15, { PillarRadius = 1 }),
			awakened("เปลวไฟสีคราม", "บล็อกที่โดน Q/E/R ติดไฟต่อ 2 วิ ดาเมจ 1 ต่อวินาที", { BlockBurn = 2, FxColor = hex("3D4FE0"), FxCore = hex("EEF1FF") }),
		},
	},
	PinkBrawler = {
		Wave = 1, Color = hex("B3122B"), Core = hex("12060C"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 6 → 6.5 วิ", 0.05, { EchoTime = 6.5 }),
			ability("E ต่อย +1 ครั้ง", "E ต่อย 4 → 5 ครั้ง", { ComboHits = 5 }),
			stat("ดาเมจ +10% · Q แรงขึ้น", "ดาเมจสกิลรวม +10% · ดาเมจร่าง Q ×1.4 → ×1.5", 0.10, { EchoMult = 1.5 }),
			ability("หมัดสะท้อนโดนเพิ่ม 1 ก้อน", "หมัดสะท้อนของ Q ลามไปบล็อกข้างเคียงอีก 1 ก้อน", { EchoSplash = 1 }),
			stat("ดาเมจ +15% · R ใหญ่ขึ้น", "ดาเมจสกิลรวม +15% · R รัศมีระเบิด 13 → 15", 0.15, { StrikeRadius = 15 }),
			awakened("ประกายดำสมบูรณ์แบบ", "ระหว่าง Q ทุกหมัดที่ 4 เป็นประกายดำ ดาเมจ ×2.5", { FlashEvery = 4, FlashMult = 2.5 }),
		},
	},
	BlazingBrother = {
		Wave = 1, Color = hex("F2541B"), Core = hex("FFF6E4"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5% · Q ใหญ่ขึ้น", "ดาเมจสกิลรวม +5% · Q รัศมีระเบิด 8 → 9", 0.05, { FistRadius = 9 }),
			ability("E กระสุนไฟ +2 ลูก", "E กระสุนไฟ 8 → 10 ลูก", { Bullets = 10 }),
			stat("ดาเมจ +10% · E นานขึ้น", "ดาเมจสกิลรวม +10% · E กระสุนอยู่ 5 → 6 วิ", 0.10, { BulletTime = 6 }),
			ability("R เผาต่อ +1 รอบ", "R เผาต่อหลังระเบิด 3 → 4 รอบ", { SunBurns = 4 }),
			stat("ดาเมจ +15% · R กว้างขึ้น", "ดาเมจสกิลรวม +15% · R รัศมีวงนอก 30 → 33", 0.15, { SunOuter = 33 }),
			awakened("ดวงอาทิตย์ดวงที่สอง", "R ทิ้งดวงอาทิตย์เล็กกลางสนาม 4 วิ เผารัศมี 8 ดาเมจ 1 ต่อวินาที", { SecondSun = 4, SecondSunRadius = 8 }),
		},
	},
	GreenHeir = {
		Wave = 1, Color = hex("1FBF6B"), Core = hex("E9FFF1"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q ใหญ่ขึ้น", "ดาเมจสกิลรวม +5% · Q รัศมีระเบิด 9 → 10", 0.05, { TendrilRadius = 10 }),
			ability("Q ดึงบล็อก +2 ก้อน", "Q ดึงบล็อก 7 → 9 ก้อน", { TendrilPull = 9 }),
			stat("ดาเมจ +10% · E กว้างขึ้น", "ดาเมจสกิลรวม +10% · E แต่ละครั้งกว้างขึ้น 0.5", 0.10, { FlickWiden = 0.5 }),
			ability("E ดีดนิ้ว +1 ครั้ง", "E ดีดนิ้ว 3 → 4 ครั้ง", { Flicks = 4 }),
			stat("ดาเมจ +15% · R กว้างขึ้น", "ดาเมจสกิลรวม +15% · R ลมกว้าง 9 → 10.5", 0.15, { GaleWidth = 10.5 }),
			awakened("พลังเต็มร้อย", "หลัง R บอลเป็นหมัดเต็มพลัง 3 วิ ดาเมจ ×1.5", { FullPowerTime = 3, FullPowerMult = 1.5 }),
		},
	},
	MaskedNinja = {
		Wave = 1, Color = hex("2E9BE6"), Core = hex("F2FBFF"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { DashTime = 5.5 }),
			ability("Q ทะลุ +2 ครั้ง", "Q ทะลุได้ 6 → 8 ครั้ง", { DashHits = 8 }),
			stat("ดาเมจ +11% · E ดูดเพิ่ม", "ดาเมจสกิลรวม +11% · E ดูดบล็อก 9 → 11 ก้อน", 0.11, { VoidPull = 11 }),
			ability("R ดาวกระจาย +2 ครั้ง", "R ดาวกระจาย 8 → 10 ครั้ง", { Shuriken = 10 }),
			stat("ดาเมจ +16% · R ใหญ่ขึ้น", "ดาเมจสกิลรวม +16% · R รัศมี 6 → 7", 0.16, { ShurikenRadius = 7 }),
			awakened("วาร์ปสายฟ้า", "เมื่อ Q จบ บอลวาร์ปไปหน้าบอสแล้วพุ่งชนอีก 1 ครั้ง", { WarpStrike = true }),
		},
	},
	HauntedSwordsman = {
		-- the design gives him -8% of his own, whatever tier he stands in
		Wave = 1, A0 = -0.08, Color = hex("8A5BD6"), Core = hex("E4E8F2"), Style = "spirit",
		Base = { DomainFirst = 4, DomainCap = 6, DomainMax = 10, DomainTime = 20, SwordGap = 0.6, SwordQueue = 3 },
		Levels = {
			stat("ดาเมจ +5% · E นานขึ้น", "ดาเมจสกิลรวม +5% · E อาณาเขต 20 → 22 วิ", 0.05, { DomainTime = 22 }),
			ability("ดาบเริ่มต้น +2 เล่ม", "E ดาบเริ่มต้น 4 → 6 เล่ม", { DomainFirst = 6 }),
			stat("ดาเมจ +11% · ใช้ท่าถี่ขึ้น", "ดาเมจสกิลรวม +11% · ท่าจากดาบห่างกัน 0.6 → 0.5 วิ", 0.11, { SwordGap = 0.5 }),
			ability("ดาบสูงสุด +2 เล่ม", "E ดาบสูงสุด 6 → 8 เล่ม (ทีม 12) · คิวรอ 3 → 4 ท่า", { DomainCap = 8, DomainMax = 12, SwordQueue = 4 }),
			stat("ดาเมจ +16% · E นานขึ้น", "ดาเมจสกิลรวม +16% · E อาณาเขต 22 → 25 วิ", 0.16, { DomainTime = 25 }),
			awakened("แหวนคำสาปตื่น", "E ดาบเริ่ม 8 สูงสุด 10 เล่ม (ทีม 14) · Q ก๊อป 2 ท่าติดกัน ท่าที่สองแรง 60%", { DomainFirst = 8, DomainCap = 10, DomainMax = 14, SecondCopy = 0.6 }),
		},
	},
	---------------------------------------------------------------- wave 2: Sea Rovers and Leaf Village
	RubberCaptain = {
		Wave = 2, Color = hex("FFD765"), Core = hex("FFFFFF"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q/E นานขึ้น", "ดาเมจสกิลรวม +5% · ร่างของ Q และ E นานขึ้น 0.5 วิ", 0.05, { FormTime = 0.5 }),
			ability("Q ต่อย +2 ครั้ง", "Q ต่อยต่อเนื่อง 9 → 11 ครั้ง", { PunchHits = 11 }),
			stat("ดาเมจ +11% · E ใหญ่ขึ้น", "ดาเมจสกิลรวม +11% · E ขนาด ×2.4 → ×2.55", 0.11, { GiantSize = 2.55 }),
			ability("E คลื่นกระแทก +30%", "คลื่นกระแทกของร่างยักษ์กว้างขึ้น 30% และผลักบล็อกที่เหลือกระเด็นออก", { GiantShock = 1.3 }),
			stat("ดาเมจ +16% · R ใหญ่ขึ้น", "ดาเมจสกิลรวม +16% · R รัศมี 20 → 23", 0.16, { SkyRadius = 23 }),
			awakened("ร่างหัวเราะตื่น", "หลัง R บอลคงร่างยักษ์ต่ออีก 3 วิ ทุกครั้งที่ชนบล็อกมีคลื่นกระแทกรัศมี 6", { LaughTime = 3, LaughShock = 6 }),
		},
	},
	TriplePirate = {
		Wave = 2, Color = hex("A6F5B8"), Core = hex("F1FFF4"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { SlashTime = 5.5 }),
			ability("Q ทะลุ +3 ครั้ง", "Q ทะลุได้ 9 → 12 ครั้ง", { SlashHits = 12 }),
			stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E รัศมีหมุน 6 → 7", 0.11, { CycloneRadius = 7 }),
			ability("R ร่างแยกดาบ +2 ลูก", "R ร่างแยกดาบ 6 → 8 ลูก", { BladeClones = 8 }),
			stat("ดาเมจ +16% · R นานขึ้น", "ดาเมจสกิลรวม +16% · R ร่างแยกอยู่ 4.5 → 5 วิ", 0.16, { BladeTime = 5 }),
			awakened("เก้าดาบตื่น", "หลัง R จบ ดาบเงา 3 เล่มฟันลงใส่กลุ่มบล็อกที่หนาที่สุด ดาเมจ 3 ต่อเล่ม", { ShadowBlades = 3 }),
		},
	},
	SpottedSurgeon = { -- Q and E only help the team: his damage is R
		Wave = 2, Color = hex("B9A6F0"), Core = hex("5FE0A8"), Style = "spirit",
		Levels = {
			stat("ดาเมจ R +6% · Q กันสตั้นนานขึ้น", "ดาเมจสกิลรวม +6% · Q กันสตั้นทั้งทีม 2 → 2.5 วิ", 0.06, { CleanseTime = 2.5 }),
			ability("Q เร็วขึ้น คืนพลังงานเพิ่ม", "Q บอลที่สลับเร็ว ×1.25 → ×1.35 · คืนพลังงาน 10 → 14", { SwapSpeed = 1.35, SwapEnergy = 14 }),
			stat("ดาเมจ R +12% · E นานขึ้น", "ดาเมจสกิลรวม +12% · โดม E 8.5 → 9.5 วิ", 0.12, { DomeTime = 9.5 }),
			ability("E เด้ง +1 ครั้ง · ฮีลไวขึ้น", "บอลในโดม E เด้งกลับ 4 → 5 ครั้ง · เกจฮีลเพิ่มไวขึ้น 15%", { DomeBounces = 5, HealGain = 1.15 }),
			stat("ดาเมจ R +18% · ฮีลถี่ขึ้น", "ดาเมจสกิลรวม +18% · พักฮีลหัวใจ 35 → 28 วิ", 0.18, { HealCooldown = 28 }),
			awakened("ห้องผ่าตัดไร้พ่าย", "เมื่อ E ฮีลหัวใจ +1 ทั้งทีมได้พลังงาน +20 และกันสตั้น 3 วิ", { HealEnergy = 20, HealImmune = 3 }),
		},
	},
	CrimsonCaptain = {
		Wave = 2, Color = hex("C4202A"), Core = hex("FFE3DC"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { PressureTime = 5.5 }),
			ability("E คลื่นดาบเส้นที่ 3", "E เพิ่มคลื่นดาบเส้นกลาง ดาเมจ 2", { CenterWave = 2 }),
			stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E คลื่นกว้าง 3 → 3.5", 0.11, { WaveWidth = 3.5 }),
			ability("R โบนัสบอสแรงขึ้น", "R โบนัสเมื่อแนวฟันผ่านบอส ×1.2 → ×1.35", { LineBonus = 1.35 }),
			stat("ดาเมจ +16% · Q นานขึ้น", "ดาเมจสกิลรวม +16% · Q นาน 5.5 → 6.5 วิ", 0.16, { PressureTime = 6.5 }),
			awakened("แรงกดดันราชัน", "ระหว่าง Q บอสรับดาเมจจากทุกคน +10%", { PressureVuln = 0.1 }),
		},
	},
	CrimsonAvenger = {
		Wave = 2, Color = hex("D8202E"), Core = hex("1C0A14"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5%", "ดาเมจสกิลรวม +5%", 0.05),
			ability("Q สายฟ้า +2 บล็อก", "Q สายฟ้าลูกโซ่ 10 → 12 บล็อก", { ChainBlocks = 12 }),
			stat("ดาเมจ +11% · E เผานานขึ้น", "ดาเมจสกิลรวม +11% · E เผา 6 → 7 รอบ", 0.11, { BurnTicks = 7 }),
			ability("E เผา +2 บล็อก", "E เผาบล็อก 9 → 11 บล็อก", { BurnBlocks = 11 }),
			stat("ดาเมจ +16% · R กว้างขึ้น", "ดาเมจสกิลรวม +16% · R กว้าง 4.4 → 5.2", 0.16, { ArrowWidth = 5.2 }),
			awakened("เนตรเพลิงดำ", "บล็อกที่โดน Q หรือ E รับดาเมจจากทุกแหล่ง +20% นาน 3 วิ", { BlackEye = 3, BlackEyeMult = 1.2 }),
		},
	},
	FoxRascal = {
		Wave = 2, Color = hex("FF9A1F"), Core = hex("FFE9A8"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q ร่างแยกอยู่ 7 → 7.5 วิ", 0.05, { CloneTime = 7.5 }),
			ability("Q ร่างแยก +2 ลูก", "Q ร่างแยก 8 → 10 ลูก", { Clones = 10 }),
			stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E รัศมีวงนอก 13 → 15", 0.11, { SpiralWiden = 2 }),
			ability("R ระเบิดใหญ่ขึ้น", "R ระเบิดที่บอส รัศมี 14 → 17", { FoxBlast = 17 }),
			stat("ดาเมจ +16% · Q นานขึ้น", "ดาเมจสกิลรวม +16% · Q ร่างแยกอยู่ 7.5 → 8.5 วิ", 0.16, { CloneTime = 8.5 }),
			awakened("จิ้งจอกเก้าหางจำแลง", "ร่างแยกของ Q ที่หมดเวลาจะพุ่งชนบอส ตัวละ 8 ดาเมจ", { CloneRush = 8 }),
		},
	},
	CrimsonMoon = {
		Wave = 2, Color = hex("D92B3A"), Core = hex("FFD9C9"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5%", "ดาเมจสกิลรวม +5%", 0.05),
			ability("E จิ้งจอกสวมเกราะ +2 ดาบ", "E จิ้งจอกเก้าหางสวมเกราะฟัน 8 → 10 ครั้ง", { SerpentParts = 10 }),
			stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E จิ้งจอกเก้าหางสวมเกราะ รัศมีดาบ 4.6 → 5.4", 0.11, { SerpentRadius = 5.4 }),
			ability("R อุกกาบาตแยกสอง", "R อุกกาบาตลูกที่สองแยกเป็น 2 ลูก ลงขนาบบอส (ดาเมจบอสรวมเท่าเดิม)", { SplitMeteor = 9 }),
			stat("ดาเมจ +16% · R ใหญ่ขึ้น", "ดาเมจสกิลรวม +16% · R รัศมี 14 → 16", 0.16, { MeteorRadius = 16 }),
			awakened("จันทราสีเลือด", "หลัง R อุกกาบาตเล็ก 3 ลูกตกใส่กลุ่มบล็อกที่เหลือ รัศมี 6 ดาเมจ 3", { MiniMeteors = 3 }),
		},
	},
	---------------------------------------------------------------- wave 3: Curse Wardens and Hero Academy
	BlindfoldMage = {
		Wave = 3, Color = hex("2E8BFF"), Core = hex("FF3347"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 3.4 → 3.9 วิ", 0.05, { VortexTime = 3.9 }),
			ability("Q บีบบอส +1 ครั้ง", "Q บอสถูกบีบ 5 → 6 ครั้ง", { VortexCrush = 6 }),
			stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E รัศมีผลัก 18 → 20", 0.11, { PushRadius = 20 }),
			ability("R ลบกว้างขึ้น", "R ความกว้างแนวลบ 10 → 12", { ErasureWidth = 12 }),
			stat("ดาเมจ +16% · Q ใหญ่ขึ้น", "ดาเมจสกิลรวม +16% · Q รัศมี 16 → 18", 0.16, { VortexRadius = 18 }),
			awakened("ไร้ขีดจำกัด", "ใช้ E ภายใน 6 วิหลัง Q พลังสีฟ้าจากหลุมกับสีแดงจากตัวเขาชนกันตรงกลาง ระเบิดรัศมี 12 ดาเมจ 4", { Limitless = 6, LimitlessRadius = 12, LimitlessDmg = 4 }),
		},
	},
	ShadowSummoner = {
		Wave = 3, Color = hex("7A4BD6"), Core = hex("1C1030"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5% · Q ใหญ่ขึ้น", "ดาเมจสกิลรวม +5% · Q รัศมี 3.6 → 4.2", 0.05, { WolfRadius = 4.2 }),
			ability("Q หมาป่า +1 ก้าว", "Q หมาป่าก้าวตัวละ 5 → 6 ก้าว", { WolfSteps = 6 }),
			stat("ดาเมจ +10% · E ใหญ่ขึ้น", "ดาเมจสกิลรวม +10% · E รัศมี 5 → 5.8", 0.10, { BirdRadius = 5.8 }),
			ability("R กงล้อ +2 รอบ", "R กงล้อ 8 → 10 รอบ (ดาเมจบอสรวมเท่าเดิม)", { WheelTurns = 10 }),
			stat("ดาเมจ +15% · R ใหญ่ขึ้น", "ดาเมจสกิลรวม +15% · R รัศมีรอบสุดท้าย +2", 0.15, { WheelLast = 2 }),
			awakened("อสูรเงาตัวที่สาม", "Q เรียกหมาป่าเงาเพิ่มเป็น 3 ตัว ตัวที่สามวิ่งผ่ากลางถนน", { ThirdBeast = true }),
		},
	},
	CurseTyrant = {
		Wave = 3, Color = hex("D3142C"), Core = hex("1A060C"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5%", "ดาเมจสกิลรวม +5%", 0.05),
			ability("Q ฟันไขว้ชุดที่สอง", "Q เพิ่มรอยฟันไขว้อีก 1 ชุดที่ 60% ของทางไปบอส", { SecondCross = 0.6 }),
			stat("ดาเมจ +11% · E ใหญ่ขึ้น", "ดาเมจสกิลรวม +11% · E รัศมีระเบิด 15 → 17", 0.11, { ArrowBlast = 17 }),
			ability("R รอยฟันลงถนน +4", "R รอยฟันลงถนน 14 → 18 ครั้ง (ดาเมจบอสรวมเท่าเดิม)", { ShrineMarch = 18 }),
			stat("ดาเมจ +16% · R กว้างขึ้น", "ดาเมจสกิลรวม +16% · R ความกว้างรอยฟัน 1.2 → 1.5", 0.16, { ShrineWidth = 1.5 }),
			awakened("ศาลเจ้าต้องสาปเปิดเต็ม", "หลัง R จบ ฟันต่ออีก 6 ครั้งใส่บล็อกที่เหลือ ดาเมจ 2 ต่อครั้ง", { ShrineAfter = 6 }),
		},
	},
	PolearmFighter = {
		Wave = 3, Color = hex("C24A30"), Core = hex("F2E3D6"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 2.5 → 3 วิ", 0.05, { StaffTime = 3 }),
			ability("Q แรงกระแทก", "Q บอลชนบล็อกแรกแล้วเกิดแรงกระแทกรัศมี 4 ดาเมจ 1", { StaffShock = 4 }),
			stat("ดาเมจ +10% · R นานขึ้น", "ดาเมจสกิลรวม +10% · R นาน 5 → 5.5 วิ", 0.10, { DanceTime = 5.5 }),
			ability("E ฟันเพิ่ม 1 แถว", "E ฟันแถวที่หนาแน่นรองลงมาอีก 1 แถว ดาเมจ 2", { SecondRow = 2 }),
			stat("ดาเมจ +15% · R แรงขึ้น", "ดาเมจสกิลรวม +15% · R ดาเมจ ×1.5 → ×1.65", 0.15, { DanceMult = 1.65 }),
			awakened("ร่างตื่นสามอาวุธ", "ระหว่าง R บอลเหวี่ยงไปถึงขอบถนน ทุกครั้งที่ดีดจากผนังมีใบมีดพุ่งหาบล็อกใกล้สุด ดาเมจ 2", { WallBlades = 2 }),
		},
	},
	BlastHothead = {
		Wave = 3, Color = hex("FF7A1C"), Core = hex("2A1D18"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5% · Q กว้างขึ้น", "ดาเมจสกิลรวม +5% · Q กว้าง 1.8 → 2.2", 0.05, { PierceWidth = 2.2 }),
			ability("Q ระเบิดเล็ก +2 จุด", "Q ระเบิดเล็กระหว่างทาง 4 → 6 จุด", { PierceBursts = 6 }),
			stat("ดาเมจ +10% · E ใหญ่ขึ้น", "ดาเมจสกิลรวม +10% · E รัศมี 11 → 12.5", 0.10, { GrenadeRadius = 12.5 }),
			ability("E ระเบิด +1 จุด", "E ระเบิด 2 → 3 จุด (จุดที่สามอยู่กลางทาง)", { MidGrenade = 0.55 }),
			stat("ดาเมจ +15% · R ใหญ่ขึ้น", "ดาเมจสกิลรวม +15% · R รัศมีระเบิดใหญ่ 15 → 17", 0.15, { DiveRadius = 17 }),
			awakened("ระเบิดต่อเนื่อง", "บล็อกที่แตกด้วย Q/E/R ระเบิดต่อรัศมี 3 ดาเมจ 1 (ไม่ต่อลูกโซ่)", { ChainBurst = 3 }),
		},
	},
	FrostfireProdigy = {
		Wave = 3, Color = hex("63D2FF"), Core = hex("FF7A2A"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5%", "ดาเมจสกิลรวม +5%", 0.05),
			ability("Q แช่แข็ง +4 บล็อก", "Q แช่แข็ง 16 → 20 บล็อก", { IceBlocks = 20 }),
			stat("ดาเมจ +10% · E แรงขึ้น", "ดาเมจสกิลรวม +10% · E ดาเมจบล็อกแข็ง 5 → 6", 0.10, { HeatDmg = 6 }),
			ability("R แช่แข็งทั้งสนาม", "R แช่แข็ง 24 บล็อก → ทั้งสนาม", { FreezeAll = true }),
			stat("ดาเมจ +15% · R ใหญ่ขึ้น", "ดาเมจสกิลรวม +15% · R รัศมีระเบิด 13 → 15", 0.15, { FlashRadius = 15 }),
			awakened("สองขั้วหลอมรวม", "บล็อกที่ E หรือ R จุดไฟ ระเบิดความเย็นต่อรัศมี 4 ดาเมจ 1 และแช่แข็งบล็อกข้างเคียง", { FrostBurst = 4 }),
		},
	},
	GoldenChampion = {
		Wave = 3, Color = hex("FFC21A"), Core = hex("FFF8DC"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q กว้างขึ้น", "ดาเมจสกิลรวม +5% · Q ลมกว้าง 6 → 7", 0.05, { GustWidth = 7 }),
			ability("E ระเบิดใหญ่ขึ้น", "E ระเบิดหลังฟันไขว้ รัศมี 8 → 10", { ChopBlast = 10 }),
			stat("ดาเมจ +11% · E กว้างขึ้น", "ดาเมจสกิลรวม +11% · E เส้นฟันกว้าง 2.4 → 2.8", 0.11, { ChopWidth = 2.8 }),
			ability("R คลื่นกระแทกใหญ่ขึ้น", "R คลื่นกระแทกหลังหมัด รัศมี 14 → 17", { SmashRadius = 17 }),
			stat("ดาเมจ +16% · R กว้างขึ้น", "ดาเมจสกิลรวม +16% · R ลมกว้าง 12 → 14", 0.16, { SmashWidth = 14 }),
			awakened("รอยยิ้มสุดท้าย", "R ให้พลังงาน +15 กับทุกคนในทีม", { SmileEnergy = 15 }),
		},
	},
	---------------------------------------------------------------- wave 4: Blade Corps, Orb Seekers, Grimoire Knights, Phantom Brawlers
	CheckeredBlade = {
		Wave = 4, Color = hex("D9772B"), Core = hex("FFE3A0"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { WaterTime = 5.5 }),
			ability("E วงไฟ +1 วง", "E วงไฟสูงสุด 4 → 5 วง", { SunRings = 5 }),
			stat("ดาเมจ +11% · E นานขึ้น", "ดาเมจสกิลรวม +11% · E วงไฟอยู่ 3 → 3.5 วิ", 0.11, { SunRingTime = 3.5 }),
			ability("E วงไฟใหญ่ขึ้น", "E วงไฟรัศมี 4.5 → 5.5", { SunRingRadius = 5.5 }),
			stat("ดาเมจ +16% · R นานขึ้น", "ดาเมจสกิลรวม +16% · R นาน 4.5 → 5 วิ", 0.16, { WyrmTime = 5 }),
			awakened("ระบำเพลิงสุริยัน", "ระหว่าง R ทุกครึ่งรอบของเลข 8 ทิ้งวงไฟแบบ E ไว้ 1 วง", { SunDance = true }),
		},
	},
	SleepyThunder = {
		Wave = 4, Color = hex("FFD21F"), Core = hex("FFFBD6"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q ไกลขึ้น", "ดาเมจสกิลรวม +5% · Q ระยะพุ่ง 22 → 25", 0.05, { DashRange = 25 }),
			ability("E พุ่ง +1 ครั้ง", "E พุ่ง 6 → 7 ครั้ง", { Dashes = 7 }),
			stat("ดาเมจ +10% · E ไกลขึ้น", "ดาเมจสกิลรวม +10% · E ระยะพุ่งแต่ละครั้ง 14 → 16", 0.10, { DashLength = 16 }),
			ability("R ชนบอส +1 ครั้ง", "R ชนบอสได้สูงสุด 3 → 4 ครั้ง (ครั้งที่ 4 แรง 35%)", { WyrmHits = 4 }),
			stat("ดาเมจ +15% · R นานขึ้น", "ดาเมจสกิลรวม +15% · R นาน 3.5 → 4 วิ", 0.15, { WyrmTime = 4 }),
			awakened("อัสนีเทพเจ้าสายฟ้า", "Q พุ่งถึงปลายทางแล้วผ่าสายฟ้าลงบล็อกใกล้สุด 2 ก้อน ดาเมจ 3", { Thunderbolts = 2 }),
		},
	},
	OrangeFighter = {
		Wave = 4, Color = hex("E01436"), Core = hex("FFD0C4"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { SurgeTime = 5.5 }),
			ability("E กว้างขึ้น", "E รัศมีรอบจุดวาร์ป 5 → 7", { BlinkRadius = 7 }),
			stat("ดาเมจ +11% · Q แรงขึ้น", "ดาเมจสกิลรวม +11% · Q ดาเมจร่าง ×1.5 → ×1.65", 0.11, { SurgeMult = 1.65 }),
			ability("R กว้างขึ้น", "R ความกว้างแถบ 16 → 19", { OrbWidth = 19 }),
			stat("ดาเมจ +16% · R พลังทีมแรงขึ้น", "ดาเมจสกิลรวม +16% · R โบนัสทีมสูงสุด ×1.3 → ×1.4", 0.16, { WishMax = 1.4 }),
			awakened("พลังเทพสีชาด", "ระหว่างร่าง Q บอลทะลุบล็อก", { GodPierce = true }),
		},
	},
	RoyalPrince = {
		Wave = 4, Color = hex("8E3BFF"), Core = hex("FFD94A"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · E นานขึ้น", "ดาเมจสกิลรวม +5% · E ลูกพลังอยู่ 8 → 9 วิ", 0.05, { MineTime = 9 }),
			ability("E ลูกพลัง +1 ลูก", "E ลูกพลัง 3 → 4 ลูก (ระเบิดต่อกันได้ครบทุกลูก)", { Mines = 4 }),
			stat("ดาเมจ +10% · E ใหญ่ขึ้น", "ดาเมจสกิลรวม +10% · E รัศมีระเบิด 7 → 8", 0.10, { MineBlast = 8 }),
			ability("Q จุดไขว้ใหญ่ขึ้น", "Q จุดไขว้ระเบิดรัศมี 6 → 8", { CrossBlast = 8 }),
			stat("ดาเมจ +15% · R กว้างขึ้น", "ดาเมจสกิลรวม +15% · R กว้าง 14 → 16", 0.15, { BeamWidth = 16 }),
			awakened("ลำแสงราชวงศ์", "หลังลำแสงทองของ R มีลำแสงม่วงกว้าง 8 ยิงซ้ำแนวเดิม ดาเมจบอส +15%", { VioletBeam = 8, VioletShare = 0.15 }),
		},
	},
	AntiMagicBoy = {
		Wave = 4, Color = hex("E3192F"), Core = hex("150E16"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { BladeTime = 5.5 }),
			ability("E สะท้อน +1 ลูก", "E สะท้อนได้สูงสุด 3 → 4 ลูก", { Reflects = 4 }),
			stat("ดาเมจ +10% · E นานขึ้น", "ดาเมจสกิลรวม +10% · E นาน 5 → 6 วิ", 0.10, { ReflectTime = 6 }),
			ability("E สะท้อนไกลขึ้น", "E รัศมีสะท้อน 8 → 10", { ReflectRadius = 10 }),
			stat("ดาเมจ +15% · R กว้างขึ้น", "ดาเมจสกิลรวม +15% · R กว้าง 6 → 7", 0.15, { ChargeWidth = 7 }),
			awakened("ดาบสังหารเวท", "R ลดโล่รูน 50% → 70% ของที่เหลือ และบล็อกหินรูนที่โดนแตกทันที", { RuneCut = 0.7 }),
		},
	},
	WindProdigy = {
		Wave = 4, Color = hex("7FF0BE"), Core = hex("F6FFFA"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5% · R นานขึ้น", "ดาเมจสกิลรวม +5% · R บอลตามลูกธนู 4 → 4.5 วิ", 0.05, { FollowTime = 4.5 }),
			ability("Q วงกว้างขึ้น", "Q วนรอบจุดรัศมี 8 → 9.5", { OrbitRadius = 9.5 }),
			stat("ดาเมจ +10% · E นานขึ้น", "ดาเมจสกิลรวม +10% · E ม่านลมอยู่ 20 → 24 วิ", 0.10, { GuardTime = 24 }),
			ability("E ช่วยบอล +1 ครั้ง", "E ช่วยบอลได้ 1 → 2 ครั้งต่อการร่าย (ทีละครั้งต่อการหลุด)", { GuardSaves = 2 }),
			stat("ดาเมจ +15% · E ใช้พลังน้อยลง", "ดาเมจสกิลรวม +15% · E ใช้พลังงาน 75 → 68", 0.15, { CostE = 68 }),
			awakened("ภูตลมพิทักษ์", "บอลที่ม่านลม E ช่วยไว้ เร็ว ×1.3 นาน 2 วิ", { GuardSpeed = 1.3, GuardSpeedTime = 2 }),
		},
	},
	StarDelinquent = {
		Wave = 4, Color = hex("C9FFF6"), Core = hex("10202B"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5%", "ดาเมจสกิลรวม +5%", 0.05),
			ability("Q ต่อย +2 หมัด", "Q ต่อยรัว 8 → 10 หมัด", { RushHits = 10 }),
			stat("ดาเมจ +11% · Q ไกลขึ้น", "ดาเมจสกิลรวม +11% · Q รัศมีหาเป้า 8 → 9.5", 0.11, { RushReach = 9.5 }),
			ability("R หยุดเวลานานขึ้น", "R หยุดเวลา 3 → 3.5 วิ", { StopTime = 3.5 }),
			stat("ดาเมจ +16% · E กว้างขึ้น", "ดาเมจสกิลรวม +16% · E กว้าง 1.8 → 2.4", 0.16, { FingerWidth = 2.4 }),
			awakened("ช่วงเวลาที่หยุดนิ่ง", "เวลาหยุดของ R จบ หมัดที่ค้างอยู่ลงพร้อมกัน ดาเมจบอส +15%", { StoredFists = 0.15 }),
		},
	},
	GoldenNightLord = {
		Wave = 4, Color = hex("FFCB2E"), Core = hex("7D45D6"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5%", "ดาเมจสกิลรวม +5%", 0.05),
			ability("Q มีด +2 เล่ม", "Q ขว้างมีด 5 → 7 เล่ม", { Knives = 7 }),
			stat("ดาเมจ +10% · E แรงขึ้น", "ดาเมจสกิลรวม +10% · E ดาเมจหมัด 3 → 4", 0.10, { BarrageDmg = 4 }),
			ability("R มีดลอย +3 เล่ม", "R มีดลอย 12 → 15 เล่ม", { FrozenKnives = 15 }),
			stat("ดาเมจ +15% · R หยุดเวลานานขึ้น", "ดาเมจสกิลรวม +15% · R หยุดเวลา 2.5 → 3 วิ", 0.15, { StopTime = 3 }),
			awakened("โลกหยุดหมุน", "มีดของ R ที่ไม่มีบล็อกให้ปัก พุ่งใส่บอสแทน เล่มละ 10 ดาเมจ", { SpareKnife = 10 }),
		},
	},
	---------------------------------------------------------------- wave 5: Soul Wardens, Wall Scouts, Trial Hunters, Shadow Risers
	OrangeReaper = {
		Wave = 5, Color = hex("2B49C8"), Core = hex("E5243F"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5% · Q กว้างขึ้น", "ดาเมจสกิลรวม +5% · Q กว้าง 5 → 6", 0.05, { WaveWidth = 6 }),
			ability("E วาร์ป +1 ครั้ง", "E วาร์ป 3 → 4 ครั้ง", { Blinks = 4 }),
			stat("ดาเมจ +11% · E ไกลขึ้น", "ดาเมจสกิลรวม +11% · E วาร์ปครั้งละ 9 → 10", 0.11, { BlinkStep = 10 }),
			ability("R กว้างขึ้น", "R กว้าง 9 → 11", { EclipseWidth = 11 }),
			stat("ดาเมจ +16% · Q แรงขึ้น", "ดาเมจสกิลรวม +16% · Q ดาเมจเส้น 3 → 4", 0.16, { WaveDmg = 4 }),
			awakened("จันทราคราสดับ", "หลัง R คลื่นเสี้ยวจันทร์เล็ก 2 ลูกแยกออกซ้ายขวาจากจุดที่ R จบ กว้าง 4 ดาเมจ 3", { TwinCrescents = 4 }),
		},
	},
	SnowMaiden = {
		Wave = 5, Color = hex("8FD8FF"), Core = hex("FFFFFF"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5% · Q เปราะนานขึ้น", "ดาเมจสกิลรวม +5% · Q บล็อกเปราะ 6 → 7 วิ", 0.05, { RingBrittle = 7 }),
			ability("Q วงกว้างขึ้น", "Q รัศมีวง 9 → 11", { RingRadius = 11 }),
			stat("ดาเมจ +10% · E เปราะนานขึ้น", "ดาเมจสกิลรวม +10% · E บล็อกเปราะ 6 → 7 วิ", 0.10, { WaveBrittle = 7 }),
			ability("E กว้างขึ้น", "E ความกว้าง 4 → 5", { WaveWidth = 5 }),
			stat("ดาเมจ +15% · R เปราะนานขึ้น", "ดาเมจสกิลรวม +15% · R บล็อกเปราะ 8 → 9 วิ", 0.15, { FieldBrittle = 9 }),
			awakened("ระบำศูนย์สัมบูรณ์", "บล็อกที่เปราะจากสกิลของเธอรับดาเมจ ×1.5 → ×1.75", { BrittleMult = 1.75 }),
		},
	},
	SpinningCaptain = {
		Wave = 5, Color = hex("AEBBCB"), Core = hex("FFFFFF"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · E นานขึ้น", "ดาเมจสกิลรวม +5% · E นาน 5 → 5.5 วิ", 0.05, { SpinTime = 5.5 }),
			ability("Q ดีดตัวนานขึ้น", "Q สายเคเบิลดีดตัวได้นานสุด 1.2 → 1.6 วิ", { HookTime = 1.6 }),
			stat("ดาเมจ +11% · E แรงขึ้น", "ดาเมจสกิลรวม +11% · E ดาเมจ ×1.4 → ×1.55", 0.11, { SpinMult = 1.55 }),
			ability("R ฟันบอสแรงขึ้น", "R ฟันบอสระหว่างหมุน 10% → 12% ต่อครั้ง", { BossSlice = 0.12 }),
			stat("ดาเมจ +16% · R นานขึ้น", "ดาเมจสกิลรวม +16% · R นาน 4.5 → 5 วิ", 0.16, { BarrageTime = 5 }),
			awakened("ใบมีดคู่หมุน", "ระหว่าง E และ R ใบมีดเงาหมุนรอบบอล เฉี่ยวบล็อกในรัศมี 4 ดาเมจ 1 ทุก 0.5 วิ", { TwinBlades = 4 }),
		},
	},
	WallBreaker = {
		Wave = 5, Color = hex("FFC93A"), Core = hex("FFF6DC"), Style = "flame",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { GiantTime = 5.5 }),
			ability("E รอยร้าว +1 ก้อน", "E รอยร้าวลามข้างละ 3 → 4 ก้อน", { CrackSpread = 4 }),
			stat("ดาเมจ +11% · E นานขึ้น", "ดาเมจสกิลรวม +11% · E นาน 6 → 7 วิ", 0.11, { HardenTime = 7 }),
			ability("R ยักษ์ +1 ก้าว", "R ยักษ์ก้าวตัวละ 4 → 5 ก้าว (ดาเมจบอสรวมเท่าเดิม)", { ColossusSteps = 5 }),
			stat("ดาเมจ +16% · Q ใหญ่ขึ้น", "ดาเมจสกิลรวม +16% · Q ขนาด ×1.35 → ×1.45", 0.16, { GiantSize = 1.45 }),
			awakened("เสียงคำรามทลายกำแพง", "R ยักษ์ตัวที่ 4 เดินตามมากลางถนน เหยียบช่องว่างที่ตัวอื่นข้าม (ดาเมจบอสรวมเท่าเดิม แบ่งเป็น 4 ตัว)", { FourthColossus = true }),
		},
	},
	SpikyAngler = {
		Wave = 5, Color = hex("5CC94A"), Core = hex("FFE27A"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 2 → 2.5 วิ", 0.05, { RockTime = 2.5 }),
			ability("E กรรไกรยาวขึ้น", "E เส้นตัดยาว 18 → 22", { ScissorsLength = 22 }),
			stat("ดาเมจ +10% · Q แรงขึ้น", "ดาเมจสกิลรวม +10% · Q ดาเมจ ×1.6 → ×1.75", 0.10, { RockMult = 1.75 }),
			ability("R กว้างขึ้น", "R แถบกว้าง 8 → 10", { PaperWidth = 10 }),
			stat("ดาเมจ +15% · R ระเบิดใหญ่ขึ้น", "ดาเมจสกิลรวม +15% · R รัศมีระเบิด 14 → 16", 0.15, { PaperBlast = 16 }),
			awakened("เป่ายิ้งฉุบครบสามตา", "ใช้ Q, E และ R ครบทั้งสามท่าในแมตช์ (ไม่ต้องติดกัน) สกิลถัดไป \"ชนะเกม\" ดาเมจสกิล +25% แล้วเริ่มนับใหม่", { WinGame = 1.25 }),
		},
	},
	SilverAssassin = {
		Wave = 5, Color = hex("A77BFF"), Core = hex("EEF2FF"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 5 → 5.5 วิ", 0.05, { ClawTime = 5.5 }),
			ability("Q กรงเล็บลามต่อ", "Q ฉีกบล็อกติดกันแล้วลามต่ออีก 1 ชั้น ดาเมจ 1", { ClawChain = 1 }),
			stat("ดาเมจ +10% · E นานขึ้น", "ดาเมจสกิลรวม +10% · E นาน 4.5 → 5 วิ", 0.10, { ReflexTime = 5 }),
			ability("R เลี้ยวถี่ขึ้น", "R เลี้ยวหาบล็อกทุก 0.35 → 0.28 วิ", { RushGap = 0.28 }),
			stat("ดาเมจ +15% · R นานขึ้น", "ดาเมจสกิลรวม +15% · R นาน 4 → 4.5 วิ", 0.15, { RushTime = 4.5 }),
			awakened("สายฟ้านักฆ่า", "ระหว่าง R ทุกครั้งที่บอลเลี้ยว สายฟ้าฟาดบล็อกที่เพิ่งผ่าน (ถ้าแตกแล้ว ฟาดก้อนที่ใกล้ที่สุดตรงนั้น) ดาเมจ 1", { AssassinBolt = 1 }),
		},
	},
	ShadowSovereign = {
		Wave = 5, Color = hex("6A35D9"), Core = hex("B79BFF"), Style = "spirit",
		Levels = {
			stat("ดาเมจ +5% · Q นานขึ้น", "ดาเมจสกิลรวม +5% · Q นาน 6 → 6.5 วิ", 0.05, { StepTime = 6.5 }),
			ability("E ทหารเงา +1 ตน", "E ทหารเงา 3 → 4 ตน", { Soldiers = 4 }),
			stat("ดาเมจ +11% · E นานขึ้น", "ดาเมจสกิลรวม +11% · E นาน 7 → 8 วิ", 0.11, { SoldierTime = 8 }),
			ability("R กองทัพเงา +2 ตน", "R กองทัพเงา 8 → 10 ตน (ดาเมจบอสรวมเท่าเดิม)", { Army = 10 }),
			stat("ดาเมจ +16% · Q เงาเพิ่ม", "ดาเมจสกิลรวม +16% · Q เงาสูงสุด 8 → 10 จุด", 0.16, { Shadows = 10 }),
			awakened("จอมราชันเงา", "ทหารเงาจาก E และ R เมื่อถึงบอสจะระเบิดเงา รัศมี 5 ดาเมจบล็อก 2", { ShadowBurst = 5 }),
		},
	},
	GoldenDancer = {
		Wave = 5, Color = hex("FFD23F"), Core = hex("FFFBE6"), Style = "spark",
		Levels = {
			stat("ดาเมจ +5% · Q กว้างขึ้น", "ดาเมจสกิลรวม +5% · Q รัศมี 7 → 8", 0.05, { DanceRadius = 8 }),
			ability("E ทีมเดินเร็วขึ้นอีก", "E ทั้งทีมเดินเร็วขึ้น 30% → 40%", { TeamSpeed = 1.4 }),
			stat("ดาเมจ +10% · E นานขึ้น", "ดาเมจสกิลรวม +10% · E นาน 8 → 9 วิ", 0.10, { SwiftTime = 9 }),
			ability("R เส้นแสงค้างนานขึ้น", "R เส้นแสงค้าง 1.5 → 2 วิ", { TrailHold = 2 }),
			stat("ดาเมจ +15% · R นานขึ้น", "ดาเมจสกิลรวม +15% · R นาน 5 → 5.5 วิ", 0.15, { LightTime = 5.5 }),
			awakened("ระบำแสงทอง", "เส้นแสงของ R เมื่อหมดเวลา สะท้อนเป็นเส้นที่สองตั้งฉาก ดาเมจ 2", { LightCross = 2 }),
		},
	},
} :: { [string]: HeroSpec }

function Awakening.IsReleased(heroId: string): boolean
	local spec = Awakening.Heroes[heroId]
	return spec ~= nil and spec.Wave <= Awakening.WAVE and GameConfig.HeroById[heroId] ~= nil
end

local NEUTRAL: { [string]: any } = table.freeze({ SkillDmgMult = 1 })
local cache: { [string]: { [string]: any } } = {}
-- Everything a hero has at this level. Heroes of a later wave play exactly as before. Read only.
function Awakening.GetMods(heroId: string, level: number): { [string]: any }
	if not Awakening.IsReleased(heroId) then
		return NEUTRAL
	end
	local lvl = math.clamp(math.floor(tonumber(level) or 0), 0, Awakening.MAX_LEVEL)
	local key = heroId .. lvl
	if not cache[key] then
		local spec = Awakening.Heroes[heroId]
		local mods: { [string]: any } = table.clone(spec.Base or {})
		local dmg = 0
		for i = 1, lvl do
			local l = spec.Levels[i]
			dmg = l.Dmg or dmg
			for k, v in l.Mods or {} do
				mods[k] = v
			end
		end
		local nerf = spec.A0 or Awakening.A0Nerf[GameConfig.HeroById[heroId].Rarity] or 0
		mods.SkillDmgMult = math.floor((1 + nerf + dmg) * 1e4 + 0.5) / 1e4
		mods.Level, mods.Awake = lvl, lvl >= Awakening.MAX_LEVEL
		cache[key] = table.freeze(mods)
	end
	return cache[key]
end

-- The energy a skill takes from a hero of this level: the server asks here, and so does every screen that shows the price.
function Awakening.SkillCost(heroId: string, level: number, skill: any): number
	return Awakening.GetMods(heroId, level)["Cost" .. tostring(skill.Key)] or skill.Cost
end

-- What two heroes' levels add to the boss damage of their fusion: at most +9%.
function Awakening.FusionBonus(levelA: number, levelB: number): number
	local top = Awakening.MAX_LEVEL
	return 1 + Awakening.FUSION_PER_LEVEL * (math.clamp(levelA, 0, top) + math.clamp(levelB, 0, top)) * 0.5
end

-- Copies the next level takes; nil when there is none.
function Awakening.CostForNext(rarity: string, currentLevel: number): number?
	local costs = Awakening.Costs[rarity]
	return costs and costs[currentLevel + 1] or nil
end

function Awakening.CanUseShards(shardTier: number, rarity: string): boolean
	local rank = GameConfig.RarityRank[rarity]
	return rank ~= nil and shardTier >= rank
end

-- Copies from here all the way to A6.
function Awakening.CostToTop(rarity: string, currentLevel: number): number
	local n = 0
	for i = currentLevel + 1, Awakening.MAX_LEVEL do
		n += (Awakening.Costs[rarity] or {})[i] or 0
	end
	return n
end

export type Status = { Level: number, Cost: number?, Dupes: number, Shards: number, Have: number, Lack: number }
-- Where a player stands with one hero, from the profile the server sent. Shards: only what this hero may use.
function Awakening.StatusOf(profile: any, heroId: string): Status
	local hero = GameConfig.HeroById[heroId]
	local p = profile or {}
	local level = p.Awaken and p.Awaken[heroId] or 0
	local cost = Awakening.CostForNext(hero.Rarity, level)
	local dupes = p.Dupes and p.Dupes[heroId] or 0
	local shards = Awakening.CanUseShards(p.ShardTier or 0, hero.Rarity) and p.Shards or 0
	local have = dupes + shards
	return { Level = level, Cost = cost, Dupes = dupes, Shards = shards, Have = have, Lack = math.max(0, (cost or 0) - have) }
end

return Awakening
