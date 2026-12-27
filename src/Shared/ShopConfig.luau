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
		Desc = "Permanently unlock the premium PRISM hero (copies 70 skills + Sword Domain)",
		PriceHint = 799,
		Color = hex("B98EFF"),
		IconFile = "1_pass_haunted_ring_swordsman.png",
		Badge = "PRISM",
	},
	{
		Id = "DoubleCoins",
		PassId = 2133598637,
		Name = "Permanent 2x Coins",
		Desc = "Permanently earn 2x Coins from stage clears and daily quests",
		PriceHint = 399,
		Color = hex("FFD23B"),
		IconFile = "2_pass_2x_coins.png",
		PaidRandom = true,
		Badge = "HOT!",
	},
	{
		Id = "VIP",
		PassId = 2133493586,
		Name = "VIP Pass",
		Desc = "100 free daily Coins + 10% Coin bonus + golden [VIP] tag in lobby",
		DescRestricted = "In your region, includes only the golden [VIP] lobby tag (no daily Coins or +10% Coin bonus)",
		PriceHint = 299,
		Color = hex("FFAE33"),
		IconFile = "3_pass_vip.png",
		Badge = "VIP",
	},
	{
		Id = "AutoSummon",
		PassId = 2133726388,
		Name = "Fast / Auto Summon",
		Desc = "Auto-roll summons continuously with rarity stop filters — pause anytime",
		PriceHint = 149,
		Color = hex("78E6FF"),
		IconFile = "4_pass_auto_summon.png",
	},
} :: { GamePassEntry }

ShopConfig.Products = {
	{
		Id = "StarterPack",
		ProductId = 3752623351,
		Name = "Starter Value Pack",
		Desc = "1,500 Coins + 1 unowned Rare/Epic Orb style (+150 Coins if all owned). One-time purchase.",
		PriceHint = 79,
		Color = hex("49D8FF"),
		IconFile = "11_dev_starter_pack.png",
		Coins = 1500,
		StarterPack = true,
		Badge = "BEST VALUE!",
	},
	{
		Id = "Coins1",
		ProductId = 3752622817,
		Name = "Coin Pack S (750)",
		Desc = "Get 750 Coins (5 Hero Summons)",
		PriceHint = 49,
		Color = hex("FFD23B"),
		IconFile = "6_dev_coins_1.png",
		Coins = 750,
	},
	{
		Id = "Coins2",
		ProductId = 3752623044,
		Name = "Coin Pack M (1,650)",
		Desc = "Get 1,650 Coins (10x Summon + 1)",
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
		Desc = "Get 3,600 Coins (24 Hero Summons)",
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
		Desc = "Get 7,800 Coins (52 Hero Summons)",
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
		Desc = "Get 16,500 Coins (Eleven full 10x Summons!)",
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
	Name = "Monthly Hero Pass",
	Desc = "1 free Hero Summon Ticket daily + 25% Coins (2.5x with 2x Pass) + [HERO] lobby tag",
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
