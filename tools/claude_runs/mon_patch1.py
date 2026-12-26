"""mon_patch1.py : monetization final - Remotes, ShopConfig, PlayerDataManager, ScoreTag (src only)."""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
def patch(rel,subs):
    b=open(R+'/'+rel,'rb').read().decode('utf-8'); crlf='\r\n' in b; s=b.replace('\r\n','\n')
    for a,c in subs:
        assert s.count(a)==1,(rel,s.count(a),a[:90]); s=s.replace(a,c)
    open(R+'/'+rel,'wb').write((s.replace('\n','\r\n') if crlf else s).encode('utf-8')); print('ok',rel)
if __name__=='__main__':
    patch('src/Shared/Remotes.luau',[('\t"ConvertDupeToShards",\n','\t"ConvertDupeToShards",\n\t"SetBannerTarget",\n')])
    s=open(R+'/src/Shared/ShopConfig.luau',encoding='utf-8',newline='').read()
    i=s.index('\t{\n\t\tId = "BallTrailPack"'); j=s.index('} :: { GamePassEntry }'); s=s[:i]+s[j:]
    open(R+'/src/Shared/ShopConfig.luau','w',encoding='utf-8',newline='').write(s)
    patch('src/Shared/ShopConfig.luau',[
     ('\tPriceHint: number,\n\tColor: Color3,\n\tIconFile: string,\n\tBadge: string?,\n}\n\nexport type ProductEntry','\tPriceHint: number,\n\tColor: Color3,\n\tIconFile: string,\n\tBadge: string?,\n\tPaidRandom: boolean?, -- buys coins for summoning: not offered where PolicyService restricts paid random items\n}\n\nexport type ProductEntry'),
     ('\t\tIconFile = "2_pass_2x_coins.png",\n','\t\tIconFile = "2_pass_2x_coins.png",\n\t\tPaidRandom = true,\n'),
     ('โบนัสเหรียญ +10% ทุกตา + ป้ายชื่อ VIP สีทองในล็อบบี้','เหรียญฟรี 100 ทุกวัน + โบนัสเหรียญ +10% + ป้าย [VIP] สีทองเหนือหัวในล็อบบี้'),
     ('ปลดล็อกโหมดสุ่มกาชาต่อเนื่องไวขึ้นแบบไม่ต้องกดทีละครั้ง','สุ่มต่อเนื่องอัตโนมัติ เลือกให้หยุดเมื่อได้ระดับที่ต้องการ กดหยุดเองได้ทุกเมื่อ'),
     ('1,500 เหรียญ (สุ่มฮีโร่ x10 ทันที!) + เทรลพิเศษ — ซื้อได้ 1 ครั้ง','1,500 เหรียญ + พลังบอล Rare/Epic ที่ยังไม่มี 1 แบบ (มีครบแล้วรับ +150 เหรียญแทน) ซื้อได้ 1 ครั้ง'),
     ('รับตั๋วสุ่มวันละ 1 + โบนัสเหรียญ +25% ทุกตา (คูณร่วมกับ 2x Coins เป็น x2.5!)','ตั๋วสุ่มฮีโร่ฟรีวันละ 1 ใบ + เหรียญ +25% (คู่กับ 2x เป็น x2.5) + ป้าย [HERO] เหนือหัวในล็อบบี้'),
     ('\tIconFile = "12_sub_monthly_hero_pass.png",\n}','\tIconFile = "12_sub_monthly_hero_pass.png",\n}\n\nShopConfig.FIRST_COIN_MULT = 2 -- the first coin pack of an account\nShopConfig.VIP_DAILY_COINS = 100\nShopConfig.STARTER_BONUS_RARITIES = table.freeze({ Rare = true, Epic = true }) -- the orb style in the first starter pack\nShopConfig.STARTER_BONUS_COINS = 150 -- instead of it, when none is left'),
    ])
    P=[]
    a=P.append
    a(('local Players = game:GetService("Players")\n','local Players = game:GetService("Players")\nlocal PolicyService = game:GetService("PolicyService")\n'))
    a(('local Awakening = require(Shared:WaitForChild("Awakening"))\n','local Awakening = require(Shared:WaitForChild("Awakening"))\nlocal BannerTarget = require(Shared:WaitForChild("BannerTarget"))\n'))
    a(('\tStarterPackBought: boolean, -- one-time purchase guard persisted across sessions\n','''\tStarterPackBought: boolean, -- one-time purchase guard persisted across sessions
	FirstCoinBonusUsed: boolean, -- the first coin pack of the account was doubled
	PaidCoins: number, -- how many of the Coins were bought: those may not be gambled where paid random items are restricted
	VipDay: string, -- UTC day of the last daily coins, "" = never
	HeroTickets: number, -- each is one free hero summon
	HeroTicketDay: string, -- UTC day of the last ticket
	BannerTarget: { [string]: string }, -- rarity to the hero aimed for on the Standard banner
	TargetGuaranteed: { [string]: boolean }, -- rarity to: missed the target last time. Outlives a change of target
'''))
    a(('\tConvertDupeToShards = { burst = 3, rate = 2.5 },\n','\tConvertDupeToShards = { burst = 3, rate = 2.5 },\n\tSetBannerTarget = { burst = 6, rate = 3 },\n'))
    a(('local awakenBusy: {','local restricted: { [number]: boolean } = {} -- may not take part in paid random items, says PolicyService; nil = not known yet\nlocal awakenBusy: {'))
    a(('\t\tStarterPackBought = false,\n','''\t\tStarterPackBought = false,
		FirstCoinBonusUsed = false,
		PaidCoins = 0,
		VipDay = "",
		HeroTickets = 0,
		HeroTicketDay = "",
		BannerTarget = {},
		TargetGuaranteed = {},
'''))
    a(('local function sanitizeProfile(','''local function readDay(v: any): string
	return type(v) == "string" and string.match(v, "^%d%d%d%d%-%d%d%-%d%d$") or ""
end

local function sanitizeProfile('''))
    a(('\tprofile.StarterPackBought = raw.StarterPackBought == true\n','''\tprofile.StarterPackBought = raw.StarterPackBought == true
	profile.FirstCoinBonusUsed = raw.FirstCoinBonusUsed == true
	profile.PaidCoins = math.min(readCount(raw.PaidCoins), profile.Coins)
	profile.VipDay, profile.HeroTicketDay = readDay(raw.VipDay), readDay(raw.HeroTicketDay)
	profile.HeroTickets = readCount(raw.HeroTickets)
	for _, rarity in BannerTarget.RARITIES do
		local want = type(raw.BannerTarget) == "table" and migrateHeroId(raw.BannerTarget[rarity])
		if want and BannerTarget.IsValid(rarity, want) then -- not when they left the banner, say for the event
			profile.BannerTarget[rarity] = want
		end
		if type(raw.TargetGuaranteed) == "table" and raw.TargetGuaranteed[rarity] == true then
			profile.TargetGuaranteed[rarity] = true
		end
	end
'''))
    a(('\t\tStarterPackBought = profile.StarterPackBought,\n','''\t\tStarterPackBought = profile.StarterPackBought,
		FirstCoinBonusUsed = profile.FirstCoinBonusUsed,
		PaidCoins = profile.PaidCoins,
		VipDay = profile.VipDay,
		HeroTickets = profile.HeroTickets,
		HeroTicketDay = profile.HeroTicketDay,
		BannerTarget = table.clone(profile.BannerTarget),
		TargetGuaranteed = table.clone(profile.TargetGuaranteed),
'''))
    a(('-- What the player\'s screen is told.','''-- The orb styles the first starter pack can still bring, all equally likely.
local function starterStyles(profile: PlayerProfile): { string }
	local list = {}
	for _, style in ipairs(GameConfig.GachaPool.BallStyles) do
		if ShopConfig.STARTER_BONUS_RARITIES[style.Rarity] and not table.find(profile.UnlockedStyles, style.Id) then
			table.insert(list, style.Id)
		end
	end
	return list
end

-- What the player's screen is told.'''))
    a(('\tview.FirstFree = #profile.UnlockedHeroes == 0\n','\tview.FirstFree = #profile.UnlockedHeroes == 0\n\tview.StarterStyles = starterStyles(profile) -- the shop prints their odds\n'))
    a(('\tawakenBusy[userId] = nil\n','\tawakenBusy[userId], restricted[userId] = nil, nil\n'))
    a(('\t\tplayer:SetAttribute("StarterPackBought", true)\n\tend\nend\n','\t\tplayer:SetAttribute("StarterPackBought", true)\n\tend\n\tplayer:SetAttribute("FirstCoinBonusUsed", profile.FirstCoinBonusUsed)\nend\n'))
    a(('local function rollWeightedStyle(): any\n','''-- Takes the price of a summon. Returns the answer for the player when they cannot pay it. Bought coins go first, except
-- where paid random items are restricted (or while that is not known yet): there only earned coins count.
local function pay(player: Player, profile: PlayerProfile, cost: number): { [string]: any }?
	local free = restricted[player.UserId] == false
	if profile.Coins < cost then
		return { Success = false, Message = string.format("ต้องมี %d เหรียญ", cost), Coins = profile.Coins, Profile = playerView(profile) }
	elseif not free and profile.Coins - profile.PaidCoins < cost then
		return { Success = false, Region = true, Message = "ภูมิภาคของคุณสุ่มด้วยของที่ซื้อไม่ได้ ใช้เหรียญจากการเล่นได้ตามปกติ", Coins = profile.Coins, Profile = playerView(profile) }
	end
	profile.Coins -= cost
	if free then
		profile.PaidCoins = math.max(0, profile.PaidCoins - cost)
	end
	return nil
end

-- The automatic summon belongs to its pass. The client only repeats single summons, so this is all there is to check.
local function autoRefused(player: Player, profile: PlayerProfile, auto: any): { [string]: any }?
	if auto == true and not (perks[player.UserId] or {}).AutoSummon then
		return { Success = false, NeedPass = true, Message = "ต้องมีพาส 'สุ่มไว / อัตโนมัติ' ก่อน", Coins = profile.Coins, Profile = playerView(profile) }
	end
	return nil
end

local function rollWeightedStyle(): any
'''))
    a(('function PlayerDataManager.RollGacha(player: Player, count: any): { [string]: any }','function PlayerDataManager.RollGacha(player: Player, count: any, auto: any): { [string]: any }'))
    a(('''		local cost = GameConfig.GachaPool.ROLL_COST * n

		if profile.Coins < cost then
			return {
				Success = false,
				Message = string.format("ต้องมี %d เหรียญ", cost),
				Coins = profile.Coins,
				Profile = playerView(profile),
			}
		end

		profile.Coins -= cost
''','''		local problem = autoRefused(player, profile, auto) or pay(player, profile, GameConfig.GachaPool.ROLL_COST * n)
		if problem then
			return problem
		end

'''))
    a(('''-- What the banner's guarantee promises: the featured hero, or anything of PityRank and up.
local function meetsPity(banner: any, hero: any): boolean
	if banner.Featured then
		return hero.Id == banner.Featured
	end
	return GameConfig.RarityRank[hero.Rarity] >= banner.PityRank
end
''','local meetsPity = BannerTarget.MeetsPity\n'))
    a(('function PlayerDataManager.RollHero(player: Player, bannerId: any, count: any): { [string]: any }','''-- One summon on a banner: the draw, the player's target, the guarantee.
local function summon(profile: PlayerProfile, pool: any, random: () -> number): any
	local since = (profile.Pity[pool.Id] or 0) + 1
	local hero = rollWeightedHero(pool, since >= pool.Pity)
	if pool.Id == BannerTarget.BANNER then
		hero = BannerTarget.Resolve(hero, profile.BannerTarget, profile.TargetGuaranteed, random) -- same rarity: the guarantee below sees no difference
	end
	profile.Pity[pool.Id] = meetsPity(pool, hero) and 0 or math.min(since, pool.Pity - 1)
	return hero
end
PlayerDataManager._Summon = summon -- target test hook

function PlayerDataManager.RollHero(player: Player, bannerId: any, count: any, auto: any): { [string]: any }'''))
    a(('''		local cost = if free then 0 else banner.ROLL_COST * n
		if profile.Coins < cost then
			return {
				Success = false,
				Message = string.format("ต้องมี %d เหรียญ", cost),
				Coins = profile.Coins,
				Profile = playerView(profile),
			}
		end

		profile.Coins -= cost
		local res = draw(n, function()
			local since = (profile.Pity[pool.Id] or 0) + 1
			local hero = rollWeightedHero(pool, since >= pool.Pity)
			profile.Pity[pool.Id] = meetsPity(pool, hero) and 0 or math.min(since, pool.Pity - 1)
			return receiveHero(profile, hero)
		end)
''','''		-- a ticket is bought with the subscription, so it counts as a paid random item too
		local ticket = not free and n == 1 and profile.HeroTickets > 0 and restricted[player.UserId] == false
		local problem = autoRefused(player, profile, auto) or pay(player, profile, if free or ticket then 0 else banner.ROLL_COST * n)
		if problem then
			return problem
		end
		if ticket then
			profile.HeroTickets -= 1
		end
		local res = draw(n, function()
			return receiveHero(profile, summon(profile, pool, math.random))
		end)
		res.UsedTicket = ticket
'''))
    a(('function PlayerDataManager.EquipBallStyle(','''-- Whom to aim for on the Standard banner. Neither the guarantee counter nor a missed 50/50 is touched: both carry over.
function PlayerDataManager.SetBannerTarget(player: Player, rarity: any, heroId: any): { [string]: any }
	return withMutationLock(player, "SetBannerTarget", function(profile)
		if not isValidId(rarity) or not isValidId(heroId) or not BannerTarget.IsValid(rarity, heroId) then
			return { Success = false, Message = "เลือกตัวนี้เป็นเป้าหมายไม่ได้", Profile = playerView(profile) }
		end
		if profile.BannerTarget[rarity] ~= heroId then
			profile.BannerTarget[rarity] = heroId
			requestSave(player.UserId)
		end
		return { Success = true, Profile = playerView(profile) }
	end)
end

function PlayerDataManager.EquipBallStyle('''))
    a(('''	mine[id] = on or nil
end
''','''	mine[id] = on or nil
end

-- Tells an open screen to fetch the profile again.
local function refresh(player: Player)
	player:SetAttribute("CopiesBought", (player:GetAttribute("CopiesBought") or 0) + 1)
end

local function say(player: Player, message: string)
	(Remotes.Notice :: RemoteEvent):FireClient(player, message)
end

-- The daily gifts of VIP and of the subscription, once per UTC day each. Called on arrival, when a perk comes, and every
-- now and then for whoever plays past midnight. Days compare as text; never pays for a day before the last one paid.
local function claimDaily(player: Player)
	local userId = player.UserId
	local profile, has = profiles[userId], perks[userId]
	if not profile or not has or loading[userId] or readOnly[userId] or away(userId) or player.Parent ~= Players then
		return
	end
	local day = os.date("!%Y-%m-%d") :: string
	local got = {}
	if has.VIP and profile.VipDay < day then
		profile.VipDay = day
		profile.Coins += ShopConfig.VIP_DAILY_COINS
		table.insert(got, string.format("VIP รายวัน +%d เหรียญ", ShopConfig.VIP_DAILY_COINS))
	end
	if has.MonthlyHeroPass and profile.HeroTicketDay < day and restricted[userId] == false then
		profile.HeroTicketDay = day
		profile.HeroTickets += 1
		table.insert(got, "Hero Pass รายวัน +1 ตั๋วสุ่มฮีโร่")
	end
	if #got > 0 then
		requestSave(userId)
		refresh(player)
		say(player, "รับแล้ว! " .. table.concat(got, " · "))
	end
end

-- Asks Roblox whether this player may take part in paid random items. No answer counts as "may not", until one comes.
local function syncPolicy(player: Player)
	task.spawn(function()
		local userId = player.UserId
		local try = 0
		while player.Parent == Players do
			try += 1
			local ok, info = pcall(function()
				return PolicyService:GetPolicyInfoForPlayerAsync(player)
			end)
			if player.Parent ~= Players then
				return
			end
			local known = ok and type(info) == "table" and type(info.ArePaidRandomItemsRestricted) == "boolean"
			if known or try >= 3 then
				restricted[userId] = if known then info.ArePaidRandomItemsRestricted else true
				player:SetAttribute("PaidRandomRestricted", restricted[userId])
			end
			if known then
				claimDaily(player)
				return
			end
			task.wait(if try < 3 then try * 2 else 60)
		end
	end)
end
'''))
    a(('''	elseif pass.Id == "BallTrailPack" then
		local bonus = { "FlameComet", "VoidRift", "LightningArc" }
		for _, sid in ipairs(bonus) do
			if GameConfig.GachaPool.ById[sid] and not table.find(profile.UnlockedStyles, sid) then
				table.insert(profile.UnlockedStyles, sid)
				changed = true
			end
		end
	end
	if changed then
		requestSave(player.UserId)
		player:SetAttribute("CopiesBought", (player:GetAttribute("CopiesBought") or 0) + 1)
	end
''','''	end
	if changed then
		requestSave(player.UserId)
		refresh(player)
	end
	claimDaily(player)
'''))
    a(('''		local ok, status = pcall(function()
			return MarketplaceService:GetUserSubscriptionStatusAsync(player, sub.SubscriptionId)
		end)
		if ok and player.Parent then
			local isSubscribed = type(status) == "table" and status.IsSubscribed == true
			grantPerk(player, "MonthlyHeroPass", isSubscribed)
			player:SetAttribute("Sub_MonthlyHeroPass", isSubscribed)
		end
''','''		for try = 1, 3 do
			local ok, status = pcall(function()
				return MarketplaceService:GetUserSubscriptionStatusAsync(player, sub.SubscriptionId)
			end)
			if player.Parent ~= Players then
				return
			end
			if ok then
				local isSubscribed = type(status) == "table" and status.IsSubscribed == true
				grantPerk(player, "MonthlyHeroPass", isSubscribed)
				player:SetAttribute("Sub_MonthlyHeroPass", isSubscribed)
				claimDaily(player)
				return
			end
			task.wait(try * 2)
		end
'''))
    a(('''		if shopProd.Coins and shopProd.Coins > 0 then
			profile.Coins += shopProd.Coins
		end
		if shopProd.StarterPack then
			profile.StarterPackBought = true
			player:SetAttribute("StarterPackBought", true)
		end
		player:SetAttribute("CopiesBought", (player:GetAttribute("CopiesBought") or 0) + 1)
''','''		if restricted[userId] ~= false then -- the shop does not offer it to them. Paid is paid: they get it, but cannot gamble it
			warn(string.format("[PlayerDataManager] %d bought %s although paid random items are restricted", userId, shopProd.Id))
		end
		local coins, message = shopProd.Coins or 0, ""
		if shopProd.StarterPack then
			if not profile.StarterPackBought then
				local styles = starterStyles(profile)
				if #styles > 0 then
					local style = GameConfig.GachaPool.ById[styles[math.random(#styles)]]
					table.insert(profile.UnlockedStyles, style.Id)
					message = string.format(" + พลังบอล %s (%s)", style.Name, style.Rarity)
				else
					coins += ShopConfig.STARTER_BONUS_COINS
				end
			end
			profile.StarterPackBought = true
			player:SetAttribute("StarterPackBought", true)
		elseif coins > 0 and not profile.FirstCoinBonusUsed then
			coins *= ShopConfig.FIRST_COIN_MULT
			profile.FirstCoinBonusUsed = true
			player:SetAttribute("FirstCoinBonusUsed", true)
			message = " (ซื้อครั้งแรก x2!)"
		end
		profile.Coins += coins
		profile.PaidCoins += coins
		refresh(player)
		say(player, string.format("ขอบคุณ! ได้รับ %d เหรียญ%s", coins, message))
'''))
    s0='''		publish(player, p)
		syncGamePasses(player, p)
		syncSubscription(player)
'''
    a(('Players.PlayerAdded:Connect(function(player: Player)\n\t\tlocal p = loadProfile(player)\n'+s0,'Players.PlayerAdded:Connect(function(player: Player)\n\t\tlocal p = loadProfile(player)\n'+s0.replace('\t\tsyncGame','\t\tsyncPolicy(player)\n\t\tsyncGame')))
    a(('ipairs(Players:GetPlayers()) do\n\t\tlocal p = loadProfile(player)\n'+s0,'ipairs(Players:GetPlayers()) do\n\t\tlocal p = loadProfile(player)\n'+s0.replace('\t\tsyncGame','\t\tsyncPolicy(player)\n\t\tsyncGame')))
    a(('''			for userId in table.clone(profiles) do
				saveProfile(userId) -- also''','''			for _, player in Players:GetPlayers() do
				claimDaily(player) -- playing past midnight
			end
			for userId in table.clone(profiles) do
				saveProfile(userId) -- also'''))
    a(('''function(player: Player, count: any)
		return PlayerDataManager.RollGacha(player, count)''','''function(player: Player, count: any, auto: any)
		return PlayerDataManager.RollGacha(player, count, auto)'''))
    a(('''function(player: Player, bannerId: any, count: any)
		return PlayerDataManager.RollHero(player, bannerId, count)''','''function(player: Player, bannerId: any, count: any, auto: any)
		return PlayerDataManager.RollHero(player, bannerId, count, auto)'''))
    a(('\t;(Remotes.ConvertDupeToShards :: RemoteFunction)','''\t;(Remotes.SetBannerTarget :: RemoteFunction).OnServerInvoke = function(player: Player, rarity: any, heroId: any)
		return PlayerDataManager.SetBannerTarget(player, rarity, heroId)
	end
	;(Remotes.ConvertDupeToShards :: RemoteFunction)'''))
    patch('src/Server/PlayerDataManager.luau',P)
    patch('src/Client/ScoreTag.client.luau',[
     ("-- Everybody's best score of a single match, over their head. Nobody has one before their first win.\n","-- Over everybody's head: the best score of a single match (nobody has one before their first win), and above it the\n-- [VIP] and [HERO] tags of those who bought them. The tags are for the lobby only.\n"),
     ('local GOLD, INK','local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))\n\nlocal GOLD, INK'),
     ('local function wear(','''local inMatch = false
local redraw = Instance.new("BindableEvent")
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(payload: any)
	local state = type(payload) == "table" and (payload.State or payload.state)
	if state and (state == "Playing") ~= inMatch then
		inMatch = state == "Playing"
		redraw:Fire()
	end
end)

local function wearTags(player: Player, head: Instance)
	local board = Instance.new("BillboardGui")
	board.Name, board.MaxDistance, board.LightInfluence = "PerkTag", SEEN_FROM, 0
	board.Size, board.StudsOffsetWorldSpace = UDim2.fromScale(7, 1.1), Vector3.new(0, 4.25, 0) -- above the score
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency, text.Size = 1, UDim2.fromScale(1, 1)
	text.Font, text.TextScaled, text.TextColor3, text.RichText = Enum.Font.GothamBlack, true, GOLD, true
	text.Parent = board
	local edge = Instance.new("UIStroke")
	edge.Thickness, edge.Color = 2, INK
	edge.Parent = text
	local function draw()
		local tags = {}
		if player:GetAttribute("Pass_VIP") == true then
			table.insert(tags, "[VIP]")
		end
		if player:GetAttribute("Sub_MonthlyHeroPass") == true then
			table.insert(tags, '<font color="#FF7D98">[HERO]</font>')
		end
		text.Text = table.concat(tags, " ")
		board.Enabled = #tags > 0 and not inMatch
	end
	draw()
	local watch = {
		player:GetAttributeChangedSignal("Pass_VIP"):Connect(draw),
		player:GetAttributeChangedSignal("Sub_MonthlyHeroPass"):Connect(draw),
		redraw.Event:Connect(draw),
	}
	board.Destroying:Connect(function()
		for _, c in watch do
			c:Disconnect()
		end
	end)
	board.Parent = head
end

local function wear('''),
     ('\tboard.Parent = head\nend\n\nlocal function follow','\tboard.Parent = head\n\twearTags(player, head)\nend\n\nlocal function follow'),
    ])
