"""cs_patch.py : แพตช์ครั้งเดียวของงาน CoopStarter (ห้ามรันซ้ำ)"""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
def patch(rel,reps):
    p=R+'/src/'+rel; raw=open(p,'rb').read().decode('utf-8'); crlf='\r\n' in raw; s=raw.replace('\r\n','\n')
    for a,b in reps:
        assert s.count(a)==1,(rel,s.count(a),a[:90]); s=s.replace(a,b)
    open(p,'wb').write((s.replace('\n','\r\n') if crlf else s).encode('utf-8')); print(rel,len(reps))

patch('Shared/Remotes.luau',[('\t"SetBannerTarget",\n','\t"SetBannerTarget",\n\t"ClaimStarterPull",\n')])

patch('Server/PlayerDataManager.luau',[
('local ShopConfig = require(Shared:WaitForChild("ShopConfig"))\n','local ShopConfig = require(Shared:WaitForChild("ShopConfig"))\nlocal StarterGift = require(Shared:WaitForChild("StarterGift"))\n'),
('	AwakenVersion: number,\n}','	AwakenVersion: number,\n	StarterGiftV1: boolean, -- ได้ของขวัญผู้เล่นใหม่ไปแล้ว ให้ครั้งเดียวต่อบัญชี\n	StarterPull: boolean, -- สุ่มการันตีของขวัญที่ยังไม่ได้ใช้\n	GiftTickets: number, -- ตั๋วสุ่มฟรี (ตู้ Standard) ไม่ได้มาจากการซื้อ ทุกคนจึงใช้ได้\n}'),
('	SetBannerTarget = { burst = 6, rate = 3 },\n','	SetBannerTarget = { burst = 6, rate = 3 },\n	StarterGift = { burst = 5, rate = 1 }, -- เซิร์ฟเวอร์เรียกเองตอนเข้าเกม\n	ClaimStarterPull = { burst = 2, rate = 1 },\n'),
('		AwakenVersion = AWAKEN_VERSION,\n','		AwakenVersion = AWAKEN_VERSION,\n		StarterGiftV1 = false,\n		StarterPull = false,\n		GiftTickets = 0,\n'),
('	profile.HeroTickets = readCount(raw.HeroTickets)\n','	profile.HeroTickets = readCount(raw.HeroTickets)\n	profile.StarterGiftV1 = raw.StarterGiftV1 == true -- เซฟเก่าไม่มีช่องนี้ จึงได้ของขวัญย้อนหลัง\n	profile.StarterPull = profile.StarterGiftV1 and raw.StarterPull == true\n	profile.GiftTickets = readCount(raw.GiftTickets)\n'),
('		AwakenVersion = profile.AwakenVersion,\n','		AwakenVersion = profile.AwakenVersion,\n		StarterGiftV1 = profile.StarterGiftV1,\n		StarterPull = profile.StarterPull,\n		GiftTickets = profile.GiftTickets,\n'),
('''-- Tells an open screen to fetch the profile again.
local function refresh(player: Player)
	player:SetAttribute("CopiesBought", (player:GetAttribute("CopiesBought") or 0) + 1)
end

''',''),
('-- Per-player mutex + rate limiter','''-- Tells an open screen to fetch the profile again.
local function refresh(player: Player)
	player:SetAttribute("CopiesBought", (player:GetAttribute("CopiesBought") or 0) + 1)
end

-- Per-player mutex + rate limiter'''),
('function PlayerDataManager.RollHero(','''-- ให้ของขวัญผู้เล่นใหม่ ต้องเรียกข้างใน withMutationLock เท่านั้น: ธงกับของขวัญเปลี่ยนพร้อมกันและไม่มีจุด yield
-- เซฟที่โหลดไม่สำเร็จหรือเขียนไม่ได้ไม่ได้ของขวัญ (เข้าใหม่แล้วค่อยได้)
local function giveStarterGift(player: Player, profile: PlayerProfile)
	if profile.StarterGiftV1 or readOnly[player.UserId] then
		return
	end
	profile.StarterGiftV1 = true
	profile.StarterPull = true
	profile.GiftTickets += StarterGift.TICKETS
	requestSave(player.UserId)
	refresh(player)
end

-- ตอนเข้าเกม และทุกรอบ autosave เผื่อครั้งแรกชนกับคำสั่งอื่น
local function starterGiftOnJoin(player: Player)
	local profile = profiles[player.UserId]
	if not profile or profile.StarterGiftV1 or loading[player.UserId] or readOnly[player.UserId] then
		return
	end
	withMutationLock(player, "StarterGift", function(p)
		giveStarterGift(player, p)
		return { Success = true }
	end)
end

-- ส่วนท้ายของการสุ่มฮีโร่ทุกแบบ
local function finishHeroRoll(player: Player, profile: PlayerProfile, res: any): any
	profile.Coins += res.Refund
	if profile.EquippedHero == "" then
		profile.EquippedHero = res.HeroId
		publish(player, profile)
	end
	requestSave(player.UserId)
	res.Coins, res.Profile = profile.Coins, playerView(profile)
	return res
end

-- ใช้สิทธิ์สุ่มการันตี (อยู่ใน withMutationLock แล้ว) ไม่แตะตัวนับการันตีและไม่ใช้ตัวเป้าหมายของตู้
local function useStarterPull(player: Player, profile: PlayerProfile): any
	local hero = StarterGift.Roll(math.random)
	profile.StarterPull = false
	local res = draw(1, function()
		return receiveHero(profile, hero)
	end)
	res.UsedTicket, res.StarterPull = false, true
	return finishHeroRoll(player, profile, res)
end

-- ผู้เล่นกดรับการสุ่มการันตี ไม่มีพารามิเตอร์: ไคลเอนต์เลือกตู้หรือตัวละครไม่ได้
function PlayerDataManager.ClaimStarterPull(player: Player): { [string]: any }
	return withMutationLock(player, "ClaimStarterPull", function(profile)
		giveStarterGift(player, profile)
		if not profile.StarterPull or readOnly[player.UserId] then
			return { Success = false, Message = "ไม่มีการสุ่มของขวัญเหลืออยู่", Coins = profile.Coins, Profile = playerView(profile) }
		end
		return useStarterPull(player, profile)
	end)
end

function PlayerDataManager.RollHero('''),
('''		local free = #profile.UnlockedHeroes == 0 and n == 1 -- the first hero, and that one comes alone
''','''		local free = #profile.UnlockedHeroes == 0 and n == 1 -- the first hero, and that one comes alone
		giveStarterGift(player, profile) -- เผื่อกดสุ่มก่อนที่ของขวัญตอนเข้าเกมจะมาถึง
		if free and profile.StarterPull and not readOnly[player.UserId] then -- ตัวแรกฟรีคือการสุ่มการันตีของขวัญ
			return autoRefused(player, profile, auto) or useStarterPull(player, profile)
		end
		-- ตั๋วของขวัญใช้ก่อนตั๋วพาส เพราะใช้ได้แค่ตู้ Standard และใช้ได้ทุกภูมิภาค (ไม่ใช่ของที่ซื้อ) ปุ่ม x10 ไม่ใช้ตั๋ว
		local gift = not free and n == 1 and pool.Id == StarterGift.BANNER and profile.GiftTickets > 0
'''),
('		local ticket = not free and n == 1 and','		local ticket = not free and not gift and n == 1 and'),
('if free or ticket then 0 else','if free or gift or ticket then 0 else'),
('''		if ticket then
			profile.HeroTickets -= 1
		end
''','''		if gift then
			profile.GiftTickets -= 1
		elseif ticket then
			profile.HeroTickets -= 1
		end
'''),
('''		res.UsedTicket = ticket
		profile.Coins += res.Refund
		if profile.EquippedHero == "" then
			profile.EquippedHero = res.HeroId
			publish(player, profile)
		end
		requestSave(player.UserId)

		res.Coins, res.Profile = profile.Coins, playerView(profile)
		return res
''','''		res.UsedTicket, res.UsedGiftTicket = ticket, gift
		return finishHeroRoll(player, profile, res)
'''),
('''	Players.PlayerAdded:Connect(function(player: Player)
		local p = loadProfile(player)
		publish(player, p)
''','''	Players.PlayerAdded:Connect(function(player: Player)
		local p = loadProfile(player)
		publish(player, p)
		starterGiftOnJoin(player)
'''),
('''	for _, player in ipairs(Players:GetPlayers()) do
		local p = loadProfile(player)
		publish(player, p)
''','''	for _, player in ipairs(Players:GetPlayers()) do
		local p = loadProfile(player)
		publish(player, p)
		starterGiftOnJoin(player)
'''),
('				claimDaily(player) -- playing past midnight\n','				starterGiftOnJoin(player)\n				claimDaily(player) -- playing past midnight\n'),
('	;(Remotes.AwakenHero :: RemoteFunction).OnServerInvoke','	;(Remotes.ClaimStarterPull :: RemoteFunction).OnServerInvoke = function(player: Player)\n		return PlayerDataManager.ClaimStarterPull(player)\n	end\n	;(Remotes.AwakenHero :: RemoteFunction).OnServerInvoke'),
])

patch('Client/LobbyShow.luau',[
('cost == 0 and "สุ่มอีกครั้ง (ตั๋ว)"','cost == 0 and (opts.free or "สุ่มอีกครั้ง (ตั๋ว)")'),
('opts: { cost: number?, equipped','opts: { cost: number?, free: string?, equipped'),
])

patch('Client/LobbyDock.luau',[
('	ShowFirst: (first: boolean) -> (),\n}','	ShowFirst: (first: boolean) -> (),\n	ShowGift: (label: string?) -> (),\n}'),
('	gacha.ring.Color = GOLD\n','''	gacha.ring.Color = GOLD
	-- ป้ายเล็กบนปุ่มสุ่ม: ของขวัญหรือตั๋วฟรีที่ยังไม่ได้ใช้
	local badge = Instance.new("TextLabel")
	badge.Name, badge.Visible, badge.ZIndex = "GiftBadge", false, 3
	badge.AnchorPoint, badge.Position, badge.Size = V2(0.5, 0.5), UDim2.new(0.5, 0, 0, -4), UDim2.fromOffset(84, 22)
	badge.BackgroundColor3, badge.TextColor3 = GOLD, INK
	badge.Font, badge.TextSize = Enum.Font.GothamBlack, 13
	badge.Parent = gacha.btn
	corner(badge, UDim.new(0.5, 0))
	stroke(badge, INK, 2)
'''),
('		ShowFirst = function(','''		ShowGift = function(label: string?)
			badge.Visible = label ~= nil
			badge.Text = label or ""
		end,
		ShowFirst = function('''),
])

patch('Client/GachaPanel.luau',[
('local GameConfig = require(Shared:WaitForChild("GameConfig"))\n','local GameConfig = require(Shared:WaitForChild("GameConfig"))\nlocal StarterGift = require(Shared:WaitForChild("StarterGift"))\n'),
('Pity: { [string]: number } }','Pity: { [string]: number }, Gift: boolean?, GiftTickets: number? }'),
('''	type Entry = {''','''	-- การสุ่มการันตีของขวัญ มีโอกาสของตัวเอง
	if state.Gift and tab == StarterGift.BANNER then
		heading("สุ่มของขวัญผู้เล่นใหม่ (ฟรี 1 ครั้ง) โอกาสจริง")
		for i = #StarterGift.Tiers, 1, -1 do
			local t = StarterGift.Tiers[i]
			row(string.upper(t.Rarity), "รวม " .. GachaPanel.Percent(t.Chance), COLOR[t.Rarity], true, t.Rarity)
			for _, o in StarterGift.Odds do
				if o.Hero.Rarity == t.Rarity then
					row(o.Hero.Name, GachaPanel.Percent(o.Chance), WHITE, false)
				end
			end
		end
		line("ได้ Legendary ขึ้นไปแน่นอน ไม่รวมตัวอีเวนต์และตัวพรีเมียม ไม่เปลี่ยนตัวนับการันตี และไม่ใช้ตัวเป้าหมาย ข้างล่างคือโอกาสของการสุ่มปกติ", 13, WHITE)
	end
	if (state.GiftTickets or 0) > 0 and tab == StarterGift.BANNER then
		line(`มีตั๋วฟรี {state.GiftTickets} ใบ ใช้ทีละ 1 ครั้งที่ตู้นี้ โอกาสปกติและนับการันตีเหมือนใช้เหรียญ ปุ่ม x10 ไม่ใช้ตั๋ว`, 13, GREEN)
	end

	type Entry = {'''),
])

patch('Client/HUDController.client.luau',[
('Tickets = 0, stopAt = 1','Tickets = 0, Gift = false, GiftTickets = 0, stopAt = 1'),
('local HudIcons = require(script.Parent:WaitForChild("HudIcons"))\n','shrine.StarterGift = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("StarterGift"))\nshrine.Popup = require(script.Parent:WaitForChild("StarterPopup"))\nlocal HudIcons = require(script.Parent:WaitForChild("HudIcons"))\n'),
('''function shrine.draw()
''','''-- ครั้งหน้า (สุ่มเดี่ยวด้วยมือ) เป็นการสุ่มการันตีของขวัญไหม: ตู้ตัวละคร หรือตู้ฮีโร่ไหนก็ได้ถ้ายังไม่มีใครเลย
function shrine.gift(): boolean
	return shrine.Gift and gachaTab ~= "Orb" and (gachaTab == shrine.StarterGift.BANNER or firstFree)
end
-- ตั๋วของขวัญใช้ได้ทุกคน แต่เฉพาะตู้ตัวละคร
function shrine.giftTicket(): boolean
	return shrine.GiftTickets > 0 and gachaTab == shrine.StarterGift.BANNER
end
-- คำบนปุ่มเมื่อครั้งหน้าไม่เสียเหรียญ
function shrine.freeText(): string?
	return if shrine.gift() then "ของขวัญ Legendary+ ฟรี" elseif firstFree then "สุ่มฟรี" elseif shrine.giftTicket() then `ใช้ตั๋วฟรี (มี {shrine.GiftTickets})` else nil
end
function shrine.offer()
	if shrine.popup then
		shrine.popup.Update(profileKnown and shrine.Gift and lobbyContainer.Visible and not LobbyShow.Active and not LobbyShow.InMatch, shrine.GiftTickets)
	end
	dock.ShowGift(if shrine.Gift then "ของขวัญ!" elseif shrine.GiftTickets > 0 then `ตั๋วฟรี {shrine.GiftTickets}` else nil)
end
function shrine.draw()
'''),
('''		local ticket = heroTab and not free and shrine.ticket()
''','''		local gift = shrine.gift()
		local ticket = heroTab and not free and (gift or shrine.giftTicket() or shrine.ticket())
'''),
('rollGachaBtn.Text = free and "สุ่มฟรี" or ticket','rollGachaBtn.Text = shrine.freeText() or ticket'),
('string.format("%d เหรียญ   |   ตั๋วสุ่ม %d ใบ\\n%s", profileCoins, shrine.Tickets, pityText','string.format("%d เหรียญ | %s\\n%s", profileCoins, shrine.wallet(), pityText'),
('''			gachaResultBanner.Text = "สุ่มตัวแรกฟรี!\\n" .. pityText(GameConfig.BannerById[gachaTab])
		end
''','''			gachaResultBanner.Text = "สุ่มตัวแรกฟรี!\\n" .. pityText(GameConfig.BannerById[gachaTab])
		end
		if gift then
			gachaResultBanner.Text = `ของขวัญ: ได้ Legendary ขึ้นไปแน่นอน\\n{shrine.Popup.OddsText()}`
		end
'''),
('''local function updateProfileUI()
''','''-- ตั๋วที่มี: ตั๋วฟรีของขวัญแยกจากตั๋วของพาสรายเดือน
function shrine.wallet(): string
	if shrine.GiftTickets > 0 then
		return `ตั๋วฟรี {shrine.GiftTickets} ใบ` .. (shrine.Tickets > 0 and ` · พาส {shrine.Tickets}` or "")
	end
	return `ตั๋วสุ่ม {shrine.Tickets} ใบ`
end

local function updateProfileUI()
'''),
('''	dock.ShowFirst(profileKnown and heroCfg == nil)
''','''	dock.ShowFirst(profileKnown and heroCfg == nil)
	shrine.offer()
'''),
('''	shrine.Tickets = tonumber(data.HeroTickets) or shrine.Tickets
''','''	shrine.Tickets = tonumber(data.HeroTickets) or shrine.Tickets
	shrine.GiftTickets = tonumber(data.GiftTickets) or shrine.GiftTickets
	if type(data.StarterPull) == "boolean" then
		shrine.Gift = data.StarterPull
	end
'''),
('dock.Gacha.MouseButton1Click:Connect(openGachaModal)\n','''dock.Gacha.MouseButton1Click:Connect(function()
	if shrine.Gift or shrine.GiftTickets > 0 then
		gachaTab, gachaHero = shrine.StarterGift.BANNER, nil -- ของฟรีอยู่ที่ตู้นี้
	end
	openGachaModal()
end)
'''),
('''function shrine.cost(count: number): number
''','''function shrine.cost(count: number, auto: boolean?): number
'''),
('if count == 1 and (firstFree or shrine.ticket()) then','if count == 1 and (firstFree or shrine.giftTicket() or shrine.ticket() or not auto and shrine.gift()) then'),
('''	local bannerId = gachaTab
	isRollingGacha = true
	local ok, res = pcall(function()
''','''	local bannerId = gachaTab
	local gift = count == 1 and not auto and shrine.gift()
	isRollingGacha = true
	local ok, res = pcall(function()
		if gift then -- เซิร์ฟเวอร์เลือกเองทั้งหมด
			return (Remotes.ClaimStarterPull :: RemoteFunction):InvokeServer()
		end
'''),
('''	isRollingGacha = false
	if ok and type(res) == "table" and res.Success == true then
''','''	isRollingGacha = false
	if ok and type(res) == "table" and res.Success == true then
		if res.StarterPull then -- ต่อไปคือตั๋วฟรี ซึ่งใช้ที่ตู้นี้
			gachaTab, gachaHero = shrine.StarterGift.BANNER, nil
		end
'''),
('''		cost = shrine.cost(count),
''','''		cost = shrine.cost(count),
		free = count == 1 and shrine.freeText() or nil,
'''),
('			if profileCoins < shrine.cost(1) then','			if profileCoins < shrine.cost(1, true) then'),
('''-- The automatic summon: one after''','''-- จากป๊อปอัปของขวัญ: เปิดตู้ตัวละครแล้วสุ่มการันตีให้เลย
shrine.popup = shrine.Popup.new(playerGui, function()
	if LobbyShow.InMatch or not shrine.Gift then
		return
	end
	gachaTab, gachaHero = shrine.StarterGift.BANNER, nil
	openGachaModal()
	task.wait(0.4) -- ให้เห็นตู้ก่อน
	if gachaModal.Visible and shrine.gift() then
		rollGacha(1)
	end
end)
lobbyContainer:GetPropertyChangedSignal("Visible"):Connect(shrine.offer)
shrine.offer()

-- The automatic summon: one after'''),
])
