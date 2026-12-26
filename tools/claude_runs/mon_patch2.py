"""mon_patch2.py : monetization final - LobbyShow, HUDController, ShopUI, InventoryUI, notice batching (src only)."""
from mon_patch1 import patch
patch('src/Server/PlayerDataManager.luau',[
 ('local awakenBusy: {','local gifts: { [number]: { string } } = {} -- daily gifts not yet announced: both perks answer within a moment, one toast tells of both\nlocal awakenBusy: {'),
 ('\tawakenBusy[userId], restricted[userId] = nil, nil\n','\tawakenBusy[userId], restricted[userId], gifts[userId] = nil, nil, nil\n'),
 ('\t\tsay(player, "รับแล้ว! " .. table.concat(got, " · "))\n','''		local waiting = gifts[userId]
		if waiting then
			table.move(got, 1, #got, #waiting + 1, waiting)
			return
		end
		gifts[userId] = got
		task.delay(3, function()
			if gifts[userId] == got then
				gifts[userId] = nil
				say(player, "รับแล้ว! " .. table.concat(got, " · "))
			end
		end)
'''),
])
auto1='''			if opts.auto then
				opts.stop()
				return
			end
'''
patch('src/Client/LobbyShow.luau',[
 ('local again = button(card, rich and string.format("สุ่มอีกครั้ง (%d)", cost) or "+ เติมเหรียญ",','local again = button(card, opts.auto and "หยุดสุ่ม" or cost == 0 and "สุ่มอีกครั้ง (ตั๋ว)" or rich and string.format("สุ่มอีกครั้ง (%d)", cost) or "+ เติมเหรียญ",'),
 ('''	again.MouseButton1Click:Connect(function()
		if rich then
			rich = false
			opts.again()
		else
			local ev = player:FindFirstChild("OpenShopEvent")
			if ev and ev:IsA("BindableEvent") then
				ev:Fire("Coins", "เหรียญไม่พอสุ่ม! เติมเหรียญเพิ่มได้เลย")
			end
		end
	end)
	equip.Mouse''','''	again.MouseButton1Click:Connect(function()
		if opts.auto then
			opts.stop()
		elseif rich then
			rich = false
			opts.again()
		else
			local ev = player:FindFirstChild("OpenShopEvent")
			if ev and ev:IsA("BindableEvent") then
				ev:Fire("Coins", "เหรียญไม่พอสุ่ม! เติมเหรียญเพิ่มได้เลย")
			end
		end
	end)
	if opts.shown then
		opts.shown()
	end
	equip.Mouse'''),
 ('function LobbyShow.PlayGacha(heroId: string, res: any, opts: { cost: number?, equipped: () -> string, equip: (string) -> boolean, again: () -> (), close: () -> () })',
  '-- `auto`: one of many, the card offers to stop instead of another one; `shown` runs once the card is up.\nfunction LobbyShow.PlayGacha(heroId: string, res: any, opts: { cost: number?, equipped: () -> string, equip: (string) -> boolean, again: () -> (), close: () -> (), auto: boolean?, stop: (() -> ())?, shown: (() -> ())? })'),
])
H=[]; a=H.append
a(('local COMIC = Font.new(','''local GachaPanel = require(script.Parent:WaitForChild("GachaPanel"))
-- what the summon panel knows besides coins, and the automatic summon. One table: this script is close to its limit of locals
local shrine: any = { Targets = {}, Guaranteed = {}, Pity = pity, Tickets = 0, stopAt = 1, run = nil, note = nil }
shrine.STOPS = { { Rank = GameConfig.RarityRank.Legendary, Text = "Legendary+" }, { Rank = GameConfig.RarityRank.Mythic, Text = "Mythic+" }, { Rank = GameConfig.RarityRank.Prism, Text = "Prism" }, { Rank = math.huge, Text = "จนเหรียญหมด" } }
local COMIC = Font.new('''))
a(('gachaModal.Size = UDim2.new(0, 540, 0, 440)','gachaModal.Size = UDim2.new(0, 540, 0, 484)'))
a(('local function drawRates(banner: any)\n\tlocal list = table.clone(banner.Odds)\n','''local function drawRates(banner: any)
	local top = 0
	if banner.Id == "Standard" then
		GachaPanel.Targets(bannerView, shrine, function(rarity: string)
			shrine.pick(rarity)
		end)
		top = 82
	end
	local list = GachaPanel.Odds(banner, shrine)
'''))
a(('\tscroll.Size = UDim2.fromScale(1, 1)\n\tscroll.ClipsDescendants = true\n','\tscroll.Position, scroll.Size = UDim2.fromOffset(0, top), UDim2.new(1, 0, 1, -top)\n\tscroll.ClipsDescendants = true\n'))
a(('\tfor _, o in banner.Odds do\n\t\tif o.Hero == h then','\tfor _, o in GachaPanel.Odds(banner, shrine) do\n\t\tif o.Hero == h then'))
a(('gachaResultBanner.TextTruncate = Enum.TextTruncate.AtEnd\n','gachaResultBanner.TextTruncate = Enum.TextTruncate.AtEnd\ngachaResultBanner.TextWrapped = true\n'))
a(('local rollGachaBtn = makeButton({','''-- the row above the summon buttons: all chances and rules, and the automatic summon with what it stops at
shrine.details = makeButton({
	Name = "DetailsBtn", Text = "รายละเอียดโอกาส", Size = UDim2.fromOffset(150, 34), Position = UDim2.fromOffset(18, 368),
	BgColor = COLORS.BgCard, StrokeColor = COLORS.Gold, TextSize = 14, Parent = gachaModal,
})
shrine.autoBtn = makeButton({
	Name = "AutoBtn", Text = "สุ่มอัตโนมัติ (AUTO)", Size = UDim2.fromOffset(178, 34), Position = UDim2.fromOffset(176, 368),
	BgColor = COLORS.BgCard, StrokeColor = COLORS.Cyan, TextSize = 14, Parent = gachaModal,
})
shrine.stopBtn = makeButton({
	Name = "AutoStopAtBtn", Text = "", Size = UDim2.fromOffset(160, 34), Position = UDim2.fromOffset(362, 368),
	BgColor = COLORS.BgCard, StrokeColor = COLORS.StrokeSubtle, TextSize = 13, Parent = gachaModal,
})
-- stays on screen while the panel is away for the show
shrine.bar = Instance.new("Frame")
shrine.bar.Name, shrine.bar.Visible, shrine.bar.ZIndex = "AutoBar", false, 40
shrine.bar.AnchorPoint, shrine.bar.Position, shrine.bar.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 16), UDim2.fromOffset(430, 48)
shrine.bar.BackgroundColor3, shrine.bar.BackgroundTransparency = COLORS.BgDark, 0.06
shrine.bar.Parent = screenGui
addCorner(shrine.bar, 12)
addStroke(shrine.bar, COLORS.Cyan, 2, 0.1)
lobbyScale(shrine.bar, 700, 0.9)
shrine.barText = Instance.new("TextLabel")
shrine.barText.BackgroundTransparency, shrine.barText.Position, shrine.barText.Size = 1, UDim2.fromOffset(16, 0), UDim2.new(1, -126, 1, 0)
shrine.barText.Font, shrine.barText.TextSize, shrine.barText.TextColor3 = Enum.Font.GothamBlack, 14, COLORS.TextMain
shrine.barText.TextXAlignment, shrine.barText.TextTruncate = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
shrine.barText.Parent = shrine.bar
shrine.barStop = makeButton({
	Name = "AutoStopBtn", Text = "หยุด", Size = UDim2.fromOffset(92, 34), Position = UDim2.new(1, -8, 0.5, 0), AnchorPoint = Vector2.new(1, 0.5),
	BgColor = COLORS.Crimson, StrokeColor = COLORS.Crimson, TextSize = 15, Parent = shrine.bar,
})

local rollGachaBtn = makeButton({'''))
a(('\tif not isRollingGacha then\n\t\tlocal free = heroTab and firstFree\n','''	shrine.draw()
	if not isRollingGacha then
		local free = heroTab and firstFree
		local ticket = heroTab and not free and shrine.ticket()
'''))
a(('\t\trollGachaBtn.Text = free and "สุ่มฟรี" or string.format("สุ่ม   %d", cost)\n','\t\trollGachaBtn.Text = free and "สุ่มฟรี" or ticket and "สุ่มฟรีด้วยตั๋ว" or string.format("สุ่ม   %d", cost)\n'))
a(('''heroTab and string.format("%d เหรียญ   |   %s", profileCoins, pityText(GameConfig.BannerById[gachaTab]))''','''heroTab and string.format("%d เหรียญ   |   ตั๋วสุ่ม %d ใบ\\n%s", profileCoins, shrine.Tickets, pityText(GameConfig.BannerById[gachaTab]))'''))
a(('''"สุ่มตัวแรกฟรี!   |   " .. pityText(GameConfig.BannerById[gachaTab])
		end
		gachaResultBanner.TextColor3 = if profileCoins >= cost then COLORS.Gold else COLORS.TextMuted
''','''"สุ่มตัวแรกฟรี!\\n" .. pityText(GameConfig.BannerById[gachaTab])
		end
		if shrine.note then
			gachaResultBanner.Text = shrine.note .. "\\n" .. string.format("%d เหรียญ", profileCoins)
		end
		gachaResultBanner.TextColor3 = if ticket or profileCoins >= cost then COLORS.Gold else COLORS.TextMuted
'''))
a(('\t\tpity = data.Pity\n\tend\n','''		pity = data.Pity
		shrine.Pity = pity
	end
	if type(data.BannerTarget) == "table" and type(data.TargetGuaranteed) == "table" then
		shrine.Targets, shrine.Guaranteed = data.BannerTarget, data.TargetGuaranteed
	end
	shrine.Tickets = tonumber(data.HeroTickets) or shrine.Tickets
'''))
a(('local function updateProfileUI()\n','''-- whether the next single summon is paid with a ticket. Those come from the subscription: not where that is restricted
function shrine.ticket(): boolean
	return shrine.Tickets > 0 and localPlayer:GetAttribute("PaidRandomRestricted") == false
end
function shrine.draw()
	local run = shrine.run
	local stop = shrine.STOPS[shrine.stopAt].Text
	shrine.autoBtn.Text = run and "หยุดสุ่มอัตโนมัติ" or "สุ่มอัตโนมัติ (AUTO)"
	shrine.autoBtn.BackgroundColor3 = run and COLORS.Crimson or COLORS.BgCard
	shrine.stopBtn.Text = shrine.stopAt == #shrine.STOPS and stop or "หยุดเมื่อ " .. stop
	shrine.bar.Visible = run ~= nil and not gachaModal.Visible and not LobbyShow.InMatch
	if run then
		shrine.barText.Text = string.format("สุ่มอัตโนมัติ ครั้งที่ %d · %s", run.n, shrine.stopBtn.Text)
	end
end

local function updateProfileUI()
'''))
a(('local function fetchProfileAsync()','local fetchProfileAsync: () -> ()\nfunction fetchProfileAsync()'))
a(('local function leaveScene()\n\tcloseAllModals()\n','local function leaveScene()\n\tshrine.stop()\n\tcloseAllModals()\n'))
a(('local function closeAllModals()\n\tgachaModal.Visible = false\n','''-- `note` says why, in place of the coins, until the next summon
function shrine.stop(note: string?)
	local was = shrine.run ~= nil
	shrine.run = nil
	shrine.note = was and note or nil
	GachaPanel.Close(gachaModal)
	shrine.draw()
end
local function closeAllModals()
	gachaModal.Visible = false
'''))
a(('local function openHeroModal()\n','local function openHeroModal()\n\tshrine.stop()\n'))
a(('local function openLoadoutModal()\n','local function openLoadoutModal()\n\tshrine.stop()\n'))
a(('function openHeroPage(heroId: string?)\n','function openHeroPage(heroId: string?)\n\tshrine.stop()\n'))
a(('function previewSkill(heroId: string, key: string)\n\tif isRollingGacha then\n\t\treturn\n\tend\n','function previewSkill(heroId: string, key: string)\n\tif isRollingGacha then\n\t\treturn\n\tend\n\tshrine.stop()\n'))
a(('''local function openCoinShop(message: string?)
	local ev = localPlayer:FindFirstChild("OpenShopEvent")
	if ev and ev:IsA("BindableEvent") then
		ev:Fire("Coins", message or "")''','''local function openCoinShop(message: string?, tab: string?)
	local ev = localPlayer:FindFirstChild("OpenShopEvent")
	if ev and ev:IsA("BindableEvent") then
		ev:Fire(tab or "Coins", message or "")'''))
src=open('src/Client/HUDController.client.luau',encoding='utf-8',newline='').read().replace('\r\n','\n')
i=src.index('local function rollGacha(count: number)'); j=src.index('rollGachaBtn.MouseButton1Click:Connect(function()\n\trollGacha(1)')
a((src[i:j],'''-- What one press costs right now.
function shrine.cost(count: number): number
	if gachaTab == "Orb" then
		return count * GameConfig.GachaPool.ROLL_COST
	end
	return if count == 1 and (firstFree or shrine.ticket()) then 0 else count * GameConfig.HeroBanner.ROLL_COST
end
-- Asks the server for a summon. Returns its answer when it worked, or what to tell the player.
function shrine.ask(count: number, auto: boolean?): (any, string?, any)
	local bannerId = gachaTab
	isRollingGacha = true
	local ok, res = pcall(function()
		if bannerId ~= "Orb" then
			return RollHero:InvokeServer(bannerId, count, auto)
		end
		return RollGacha:InvokeServer(count, auto)
	end)
	isRollingGacha = false
	if ok and type(res) == "table" and res.Success == true then
		applyProfileData(res.Profile or res)
		return res, nil, res
	end
	updateProfileUI()
	return nil, ok and type(res) == "table" and tostring(res.Message or "เหรียญไม่พอ") or "สุ่มไม่สำเร็จ ลองใหม่อีกครั้ง", type(res) == "table" and res or {}
end
function shrine.options(count: number): any
	local heroRoll = gachaTab ~= "Orb"
	return {
		cost = shrine.cost(count),
		equipped = function(): string
			return heroRoll and equippedHeroId or equippedStyleId
		end,
		equip = heroRoll and equipHero or equipStyle,
		close = leaveScene,
	}
end

local function rollGacha(count: number)
	if isRollingGacha then
		return
	end
	shrine.stop()
	if profileCoins < shrine.cost(count) then
		gachaResultBanner.Text = "เหรียญไม่พอสุ่ม! เติมเหรียญเพิ่มได้เลย"
		gachaResultBanner.TextColor3 = COLORS.Crimson
		openCoinShop("เหรียญไม่พอสุ่ม! เติมเหรียญเพิ่มได้เลย")
		return
	end
	local roller = performer() -- a first ball is put on at once: it must not give the prize away
	local pressed = count > 1 and rollTenBtn or rollGachaBtn
	pressed.Text = "กำลังสุ่ม..."
	local res, msg, answer = shrine.ask(count)
	if res then
		if LobbyShow.InMatch then
			return
		end
		gachaModal.Visible = false
		local opts = shrine.options(count)
		opts.again = function()
			rollGacha(count)
		end
		LobbyShow.PlayGacha(roller, res, opts)
	else
		gachaResultBanner.Text = msg :: string
		gachaResultBanner.TextColor3 = COLORS.Crimson
		if not answer.Region and not answer.Busy and answer.Success == false and string.find(msg :: string, "เหรียญ") then
			openCoinShop("เหรียญไม่พอสุ่ม! เติมเหรียญเพิ่มได้เลย")
		end
		LobbyShow.Pop(gachaModal)
	end
end

-- The automatic summon: one after the other until the wished rarity comes, the coins run out, or the player has enough.
-- With the show switched off the panel stays open and tells the results; otherwise every ball gets its show.
function shrine.start()
	if shrine.run or isRollingGacha then
		return
	end
	if localPlayer:GetAttribute("Pass_AutoSummon") ~= true then
		openCoinShop("ต้องมีพาส 'สุ่มไว / อัตโนมัติ' ก่อน", "Passes")
		return
	end
	GachaPanel.Close(gachaModal)
	local run = { n = 0 }
	shrine.run, shrine.note = run, nil
	shrine.draw()
	task.spawn(function()
		local busy = 0
		while shrine.run == run do
			if LobbyShow.InMatch or LobbyShow.Kind ~= "Gacha" then
				shrine.stop() -- closed, or a raid has begun
				return
			end
			if profileCoins < shrine.cost(1) then
				break
			end
			local roller = performer()
			local res, msg, answer = shrine.ask(1, true)
			if not res then
				busy = answer.Busy and busy + 1 or 99
				if busy > 5 then
					shrine.stop(msg)
					openGachaModal()
					return
				end
				task.wait(0.5)
				continue
			end
			busy = 0
			run.n += 1
			local prize = res.HeroId and GameConfig.HeroById[res.HeroId] or GameConfig.GachaPool.ById[res.StyleId]
			local hit = GameConfig.RarityRank[res.Rarity] >= shrine.STOPS[shrine.stopAt].Rank
			local told = string.format("ครั้งที่ %d: %s (%s)", run.n, prize.Name, res.Rarity)
			if shrine.run ~= run then -- stopped while the server was drawing: it still tells what came
				if gachaModal.Visible then
					shrine.note = told
					updateProfileUI()
				end
				return
			end
			if LobbyShow.InMatch or LobbyShow.Kind ~= "Gacha" then
				shrine.stop()
				return
			end
			if hit then
				shrine.stop()
				gachaModal.Visible = false
				local opts = shrine.options(1)
				opts.again = function()
					rollGacha(1)
				end
				LobbyShow.PlayGacha(roller, res, opts)
				return
			elseif LobbyShow.SkipGachaCutscene then
				if not gachaModal.Visible then
					openGachaModal() -- the show was switched off on the way
				end
				shrine.note = told
				updateProfileUI()
				task.wait(0.65) -- the server allows 2.5 a second
			else
				gachaModal.Visible = false
				shrine.draw()
				local shown = false
				local opts = shrine.options(1)
				opts.auto = true
				opts.stop = function()
					shrine.stop(told)
					openGachaModal()
				end
				opts.again = opts.stop
				opts.shown = function()
					shown = true
				end
				LobbyShow.PlayGacha(roller, res, opts)
				local t0 = os.clock()
				while not shown and shrine.run == run and LobbyShow.Kind == "Gacha" and os.clock() - t0 < 60 do
					task.wait(0.1)
				end
				t0 = os.clock()
				while shrine.run == run and LobbyShow.Kind == "Gacha" and os.clock() - t0 < 1.8 do
					task.wait(0.1)
				end
			end
		end
		if shrine.run == run then
			shrine.stop(string.format("เหรียญหมดแล้ว สุ่มไป %d ครั้ง", run.n))
			openGachaModal()
		end
	end)
end
shrine.autoBtn.MouseButton1Click:Connect(function()
	if shrine.run then
		shrine.stop(gachaResultBanner.Text:match("^[^\\n]*"))
		updateProfileUI()
	else
		shrine.start()
	end
end)
shrine.barStop.MouseButton1Click:Connect(function()
	shrine.stop("หยุดสุ่มอัตโนมัติแล้ว")
	openGachaModal()
end)
shrine.stopBtn.MouseButton1Click:Connect(function()
	shrine.stopAt = shrine.stopAt % #shrine.STOPS + 1
	shrine.draw()
end)
shrine.details.MouseButton1Click:Connect(function()
	if not shrine.run then
		GachaPanel.Details(gachaModal, gachaTab, shrine)
	end
end)
function shrine.pick(rarity: string)
	if shrine.run or isRollingGacha then
		return
	end
	GachaPanel.Picker(gachaModal, rarity, shrine, unlockedHeroes, function(heroId: string): string?
		local ok, res = pcall(function()
			return (Remotes.SetBannerTarget :: RemoteFunction):InvokeServer(rarity, heroId)
		end)
		if ok and type(res) == "table" then
			if res.Profile then
				applyProfileData(res.Profile)
			end
			return if res.Success == true then nil else tostring(res.Message or "ลองใหม่อีกครั้ง")
		end
		return "ต่อเซิร์ฟเวอร์ไม่ได้ ลองใหม่อีกครั้ง"
	end)
end
-- a purchase or a daily gift arrived
localPlayer:GetAttributeChangedSignal("CopiesBought"):Connect(function()
	fetchProfileAsync()
end)
'''))
patch('src/Client/HUDController.client.luau',H)

# ShopUI
S=[]; a=S.append
a(('\tBallTrailPack = { Main = "ORB", Sub = "×3", OrbId = "FlameComet" },\n',''))
a(('local grid = Instance.new("UIGridLayout")','''-- where paid random items are restricted: says why there is nothing to buy here
local regionNote = Instance.new("TextLabel")
regionNote.Name = "RegionNotice"
regionNote.AnchorPoint = Vector2.new(0.5, 0.5)
regionNote.Position = UDim2.fromScale(0.5, 0.5)
regionNote.Size = UDim2.fromOffset(560, 150)
regionNote.BackgroundColor3 = CARD
regionNote.Font = Enum.Font.GothamBold
regionNote.TextColor3 = WHITE
regionNote.TextSize = 16
regionNote.TextWrapped = true
regionNote.Visible = false
regionNote.Parent = modal
corner(regionNote, 14)
stroke(regionNote, EDGE, 1.5, 0.2)

local grid = Instance.new("UIGridLayout")'''))
a(('local function render()\n','''-- Everything that turns Robux into summons is hidden unless the server knows this player may buy it.
local function mayBuyRandom(): boolean
	return player:GetAttribute("PaidRandomRestricted") == false
end

-- The first starter pack brings one orb style the player does not have. Which ones, and how likely each is.
local function showStarterOdds()
	local before = modal:FindFirstChild("StarterOdds")
	if before then
		before:Destroy()
	end
	local pageFrame = Instance.new("Frame")
	pageFrame.Name = "StarterOdds"
	pageFrame.Active = true
	pageFrame.Position = UDim2.fromOffset(20, 102)
	pageFrame.Size = UDim2.new(1, -40, 1, -138)
	pageFrame.BackgroundColor3 = CARD
	pageFrame.ZIndex = 20
	pageFrame.Parent = modal
	corner(pageFrame, 14)
	stroke(pageFrame, GOLD, 2, 0.1)
	local body = Instance.new("TextLabel")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(22, 16)
	body.Size = UDim2.new(1, -44, 1, -76)
	body.Font = Enum.Font.GothamBold
	body.TextColor3 = WHITE
	body.TextSize = 14
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.Text = "กำลังโหลด..."
	body.Parent = pageFrame
	local back = Instance.new("TextButton")
	back.AnchorPoint = Vector2.new(0.5, 1)
	back.Position = UDim2.new(0.5, 0, 1, -12)
	back.Size = UDim2.fromOffset(200, 36)
	back.BackgroundColor3 = GOLD
	back.Font = Enum.Font.GothamBlack
	back.Text = "ปิด"
	back.TextColor3 = INK
	back.TextSize = 15
	back.Parent = pageFrame
	corner(back, 8)
	back.Activated:Connect(function()
		pageFrame:Destroy()
	end)
	local ok, profile = pcall(function()
		return (Remotes.GetProfile :: RemoteFunction):InvokeServer()
	end)
	if not pageFrame.Parent then
		return
	end
	if not ok or type(profile) ~= "table" or type(profile.StarterStyles) ~= "table" then
		body.Text = "โหลดไม่สำเร็จ ปิดแล้วลองใหม่อีกครั้ง"
		return
	end
	local lines = { "แพ็กเริ่มต้น: รายละเอียดโอกาส", "", "ได้แน่นอน: 1,500 เหรียญ" }
	local styles = profile.StarterStyles :: { string }
	if #styles == 0 then
		table.insert(lines, string.format("คุณมีพลังบอล Rare/Epic ครบแล้ว จึงได้แน่นอน +%d เหรียญแทน", ShopConfig.STARTER_BONUS_COINS))
	else
		table.insert(lines, string.format("และพลังบอลที่ยังไม่มี 1 แบบ โอกาสของแต่ละแบบด้านล่าง: %.6g%%", 100 / #styles))
		table.insert(lines, "")
		for _, id in styles do
			local style = GameConfig.GachaPool.ById[id]
			if style then
				table.insert(lines, string.format("%s (%s)", style.Name, style.Rarity))
			end
		end
	end
	body.Text = table.concat(lines, "\\n")
end

local function render()
	local starterPage = modal:FindFirstChild("StarterOdds")
	if starterPage then
		starterPage:Destroy()
	end
	local allowed = mayBuyRandom()
	regionNote.Visible = activeTab == "Coins" and not allowed
	regionNote.Text = if player:GetAttribute("PaidRandomRestricted") == nil
		then "กำลังตรวจสอบสินค้าที่ขายได้ในภูมิภาคของคุณ..."
		else "แพ็กเหรียญ แพ็กเริ่มต้น และ Hero Pass รายเดือน ไม่เปิดขายในภูมิภาคของคุณ เพราะใช้สุ่มของได้\\n\\nคุณยังเก็บเหรียญจากการเล่นและภารกิจมาสุ่มได้ตามปกติ และซื้อเกมพาสที่ไม่เกี่ยวกับการสุ่มได้"
'''))
a(('local ShopConfig = require(','local GameConfig = require(Shared:WaitForChild("GameConfig"))\nlocal ShopConfig = require('))
a(('		for i, p in ipairs(ShopConfig.GamePasses) do\n			local owned = player:GetAttribute("Pass_" .. p.Id) == true\n','''		if not allowed and player:GetAttribute("PaidRandomRestricted") == true then
			notice.Text = "สินค้าที่ใช้สุ่มของได้ไม่เปิดขายในภูมิภาคของคุณ"
		end
		for i, p in ipairs(ShopConfig.GamePasses) do
			local owned = player:GetAttribute("Pass_" .. p.Id) == true
			if p.PaidRandom and not owned and not allowed then
				continue
			end
'''))
a(('		if sub and sub.SubscriptionId ~= "" then\n			local subActive = player:GetAttribute("Sub_MonthlyHeroPass") == true\n','''		local subActive = player:GetAttribute("Sub_MonthlyHeroPass") == true
		if sub and sub.SubscriptionId ~= "" and (allowed or subActive) then
'''))
a(('''				if subActive then
					return
				end
''','''				if subActive or not mayBuyRandom() then
					return
				end
'''))
a(('	else\n		for i, p in ipairs(ShopConfig.Products) do\n','''	elseif allowed then
		for i, p in ipairs(ShopConfig.Products) do
			local doubled = p.Coins ~= nil and not p.StarterPack and player:GetAttribute("FirstCoinBonusUsed") == false
			local bought = p.StarterPack == true and player:GetAttribute("StarterPackBought") == true
'''))
s=open('src/Client/ShopUI.client.luau',encoding='utf-8').read()
k=s.index('ipairs(ShopConfig.Products) do'); tail=s[k:k+4200]
def t(old,new):
    global tail
    assert tail.count(old)==1,(tail.count(old),old); tail=tail.replace(old,new)
orig=tail[tail.index('\t\t\tif p.Badge then'):tail.index('\t\t\t\tend\n\t\t\tend)\n\n\t\t\tbuy.Activated')if False else tail.index('buy.Activated:Connect(function()\n\t\t\t\tif p.ProductId > 0 then')]
tail=orig
t('if p.Badge then','local badge = if doubled then "ครั้งแรก x2!" else p.Badge\n\t\t\tif badge then')
t('b.Size = UDim2.fromOffset(54, 18)','b.Size = UDim2.fromOffset(doubled and 88 or 54, 18)')
t('b.BackgroundColor3 = p.Color','b.BackgroundColor3 = doubled and GREEN or p.Color')
t('b.Text = p.Badge\n','b.Text = badge\n'); t('b.TextSize = 10','b.TextSize = doubled and 12 or 10')
t('p.Badge and 28 or 14','badge and 28 or 14')
t('ds.Text = p.Desc','ds.Text = if doubled then string.format("ซื้อครั้งแรกรับ %d เหรียญ (ปกติ %d) ใช้ได้ครั้งเดียวกับแพ็กเหรียญใดก็ได้", (p.Coins or 0) * ShopConfig.FIRST_COIN_MULT, p.Coins or 0) else p.Desc')
t('buy.BackgroundColor3 = GOLD','buy.BackgroundColor3 = bought and GREEN or GOLD')
t('buy.Text = string.format("R$ %d", p.PriceHint)','buy.Text = bought and "ซื้อแล้ว" or string.format("R$ %d", p.PriceHint)\n\t\t\tbuy.Active = not bought')
t('if buy.Parent then','if buy.Parent and not bought then')
a((orig,tail+'''if p.StarterPack and not bought then
				buy.AnchorPoint = Vector2.new(0, 1)
				buy.Position = UDim2.new(0, 10, 1, -10)
				buy.Size = UDim2.new(1, -124, 0, 32)
				local info = Instance.new("TextButton")
				info.Name = "StarterDetails"
				info.AnchorPoint = Vector2.new(1, 1)
				info.Position = UDim2.new(1, -10, 1, -10)
				info.Size = UDim2.fromOffset(96, 32)
				info.BackgroundColor3 = CARD
				info.Font = Enum.Font.GothamBlack
				info.Text = "ดูโอกาส"
				info.TextColor3 = GOLD
				info.TextSize = 13
				info.Parent = card
				corner(info, 8)
				stroke(info, GOLD, 1.5, 0.2)
				info.Activated:Connect(showStarterOdds)
			end

			'''))
a(('buy.Activated:Connect(function()\n				if p.ProductId > 0 then','buy.Activated:Connect(function()\n				if bought or not mayBuyRandom() then\n					return\n				end\n				if p.ProductId > 0 then'))
a(('attrName == "StarterPackBought" then','attrName == "StarterPackBought" or attrName == "FirstCoinBonusUsed" or attrName == "PaidRandomRestricted" then'))
patch('src/Client/ShopUI.client.luau',S)
patch('src/Client/InventoryUI.client.luau',[
 ('(5 Game Passes + 1 Monthly Hero Pass)','(the Game Passes + 1 Monthly Hero Pass)'),
 ('''		local owned = player:GetAttribute("Pass_" .. p.Id) == true
		addPassRow(''','''		local owned = player:GetAttribute("Pass_" .. p.Id) == true
		if p.PaidRandom and not owned and player:GetAttribute("PaidRandomRestricted") ~= false then
			continue -- not on sale for them, see ShopUI
		end
		addPassRow('''),
 ('''		addPassRow(nextOrder, sub.Id,''','''		if not subOwned and player:GetAttribute("PaidRandomRestricted") ~= false then
			return
		end
		addPassRow(nextOrder, sub.Id,'''),
])
