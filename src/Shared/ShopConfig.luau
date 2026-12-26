--!strict
-- ShopConfig.luau
-- Central monetization catalog with LIVE Roblox Creator Dashboard IDs (from docs/MONETIZATION_PLAN.md §12).
-- UniverseId: 10793132297 / PlaceId: 135855008121793

local ShopConfig = {}

export type GamePassEntry = {
	Id: string,
	PassId: number,
	Name: string,
	Desc: string,
	PriceHint: number,
	Color: Color3,
	IconFile: string,
	Badge: string?,
	DescRestricted: string?, -- shown instead of Desc where paid random items are restricted
	PaidRandom: boolean?, -- buys coins for summoning: not offered where PolicyService restricts paid random items
}

export type ProductEntry = {
	Id: string,
	ProductId: number,
	Name: string,
	Desc: string,
	PriceHint: number,
	Color: Color3,
	IconFile: string,
	Coins: number?,
	StarterPack: boolean?,
	Badge: string?,
}

local hex = Color3.fromHex

ShopConfig.GamePasses = {
	{
		Id = "HauntedSwordsman",
		PassId = 2133782486,
		Name = "Haunted Ring Swordsman",
		Desc = "ปลดล็อกฮีโร่พรีเมียมระดับ PRISM ถาวร (ก๊อป 70 สกิล + เขตแดนดาบ)",
		PriceHint = 799,
		Color = hex("B98EFF"),
		IconFile = "1_pass_haunted_ring_swordsman.png",
		Badge = "PRISM",
	},
	{
		Id = "DoubleCoins",
		PassId = 2133598637,
		Name = "2x เหรียญถาวร",
		Desc = "รับเหรียญจากการเล่นด่านและเควสรายวันคูณ 2 เท่าถาวร",
		PriceHint = 399,
		Color = hex("FFD23B"),
		IconFile = "2_pass_2x_coins.png",
		PaidRandom = true,
		Badge = "ฮิต!",
	},
	{
		Id = "VIP",
		PassId = 2133493586,
		Name = "VIP Pass",
		Desc = "เหรียญฟรี 100 ทุกวัน + โบนัสเหรียญ +10% + ป้าย [VIP] สีทองเหนือหัวในล็อบบี้",
		DescRestricted = "ในภูมิภาคของคุณได้เฉพาะป้าย [VIP] สีทองเหนือหัวในล็อบบี้ ไม่มีเหรียญรายวันและโบนัสเหรียญ +10%",
		PriceHint = 299,
		Color = hex("FFAE33"),
		IconFile = "3_pass_vip.png",
		Badge = "VIP",
	},
	{
		Id = "AutoSummon",
		PassId = 2133726388,
		Name = "สุ่มไว / อัตโนมัติ",
		Desc = "สุ่มต่อเนื่องอัตโนมัติ เลือกให้หยุดเมื่อได้ระดับที่ต้องการ กดหยุดเองได้ทุกเมื่อ",
		PriceHint = 149,
		Color = hex("78E6FF"),
		IconFile = "4_pass_auto_summon.png",
	},
} :: { GamePassEntry }

ShopConfig.Products = {
	{
		Id = "StarterPack",
		ProductId = 3752623351,
		Name = "แพ็กเริ่มต้นสุดคุ้ม",
		Desc = "1,500 เหรียญ + พลังบอล Rare/Epic ที่ยังไม่มี 1 แบบ (มีครบแล้วรับ +150 เหรียญแทน) ซื้อได้ 1 ครั้ง",
		PriceHint = 79,
		Color = hex("49D8FF"),
		IconFile = "11_dev_starter_pack.png",
		Coins = 1500,
		StarterPack = true,
		Badge = "คุ้มสุด!",
	},
	{
		Id = "Coins1",
		ProductId = 3752622817,
		Name = "Coin Pack S (750)",
		Desc = "รับ 750 เหรียญ (สุ่มฮีโร่ได้ 5 ครั้ง)",
		PriceHint = 49,
		Color = hex("FFD23B"),
		IconFile = "6_dev_coins_1.png",
		Coins = 750,
	},
	{
		Id = "Coins2",
		ProductId = 3752623044,
		Name = "Coin Pack M (1,650)",
		Desc = "รับ 1,650 เหรียญ (สุ่มฮีโร่ x10 + 1 ครั้ง)",
		PriceHint = 99,
		Color = hex("FFD23B"),
		IconFile = "7_dev_coins_2.png",
		Coins = 1650,
		Badge = "+10%",
	},
	{
		Id = "Coins3",
		ProductId = 3752623119,
		Name = "Coin Pack L (3,600)",
		Desc = "รับ 3,600 เหรียญ (สุ่มฮีโร่ x10 ได้ 2 รอบกว่า)",
		PriceHint = 199,
		Color = hex("FFBE3B"),
		IconFile = "8_dev_coins_3.png",
		Coins = 3600,
		Badge = "+20%",
	},
	{
		Id = "Coins4",
		ProductId = 3752623187,
		Name = "Coin Pack XL (7,800)",
		Desc = "รับ 7,800 เหรียญ (สุ่มฮีโร่ x10 ได้ 5 รอบกว่า)",
		PriceHint = 399,
		Color = hex("FFA62B"),
		IconFile = "9_dev_coins_4.png",
		Coins = 7800,
		Badge = "+30%",
	},
	{
		Id = "Coins5",
		ProductId = 3752623302,
		Name = "Coin Pack XXL (16,500)",
		Desc = "รับ 16,500 เหรียญ (สุ่มฮีโร่ x10 ได้ 11 รอบเต็ม!)",
		PriceHint = 799,
		Color = hex("FF8822"),
		IconFile = "10_dev_coins_5.png",
		Coins = 16500,
		Badge = "+40%",
	},
} :: { ProductEntry }

ShopConfig.Subscription = {
	Id = "MonthlyHeroPass",
	SubscriptionId = "EXP-6555774495018320361",
	Name = "Hero Pass รายเดือน",
	Desc = "ตั๋วสุ่มฮีโร่ฟรีวันละ 1 ใบ + เหรียญ +25% (คู่กับ 2x เป็น x2.5) + ป้าย [HERO] เหนือหัวในล็อบบี้",
	PriceHint = 199,
	Color = hex("FF5B7D"),
	IconFile = "12_sub_monthly_hero_pass.png",
}

ShopConfig.FIRST_COIN_MULT = 2 -- the first coin pack of an account
ShopConfig.VIP_DAILY_COINS = 100
ShopConfig.STARTER_BONUS_RARITIES = table.freeze({ Rare = true, Epic = true }) -- the orb style in the first starter pack
ShopConfig.STARTER_BONUS_COINS = 150 -- instead of it, when none is left

ShopConfig.PassById = {} :: { [string]: GamePassEntry }
ShopConfig.PassByPassId = {} :: { [number]: GamePassEntry }
for _, p in ShopConfig.GamePasses do
	table.freeze(p)
	ShopConfig.PassById[p.Id] = p
	if p.PassId > 0 then
		ShopConfig.PassByPassId[p.PassId] = p
	end
end

ShopConfig.ProductById = {} :: { [string]: ProductEntry }
ShopConfig.ProductByProductId = {} :: { [number]: ProductEntry }
for _, p in ShopConfig.Products do
	table.freeze(p)
	ShopConfig.ProductById[p.Id] = p
	if p.ProductId > 0 then
		ShopConfig.ProductByProductId[p.ProductId] = p
	end
end

table.freeze(ShopConfig.GamePasses)
table.freeze(ShopConfig.Products)
table.freeze(ShopConfig.Subscription)
table.freeze(ShopConfig.PassById)
table.freeze(ShopConfig.PassByPassId)
table.freeze(ShopConfig.ProductById)
table.freeze(ShopConfig.ProductByProductId)

return table.freeze(ShopConfig)
