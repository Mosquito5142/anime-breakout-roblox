--!strict
-- The pages laid over the summon panel: every chance with the rules behind it, and the choice of a target hero.
-- Pure display: the numbers come from Shared/BannerTarget and GameConfig, the choice goes to the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Awakening = require(Shared:WaitForChild("Awakening"))
local BannerTarget = require(Shared:WaitForChild("BannerTarget"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local StarterGift = require(Shared:WaitForChild("StarterGift"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))
local Thumb = require(script.Parent:WaitForChild("Thumb"))

local make, round, text = LobbyShow.UI.make, LobbyShow.UI.round, LobbyShow.UI.text
local INK, CARD, EDGE = Color3.fromRGB(18, 13, 28), Color3.fromRGB(34, 27, 50), Color3.fromRGB(94, 82, 124)
local WHITE, MUTED, GOLD = Color3.fromRGB(245, 248, 255), Color3.fromRGB(165, 178, 205), Color3.fromRGB(255, 210, 65)
local GREEN = Color3.fromRGB(45, 220, 130)
local BOLD, BLACK = Font.fromEnum(Enum.Font.GothamBold), Font.fromEnum(Enum.Font.GothamBlack)
local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local COLOR: { [string]: Color3 } = {}
for _, r in GameConfig.Rarities do
	COLOR[r.Id] = r.Color
end

local GachaPanel = {}

export type State = { Targets: BannerTarget.Targets, Guaranteed: BannerTarget.Guaranteed, Pity: { [string]: number }, Gift: boolean?, GiftTickets: number? }

function GachaPanel.Percent(n: number): string
	local s = string.format("%.6f", n)
	s = string.gsub(string.gsub(s, "0+$", ""), "%.$", "")
	return s .. "%"
end

function GachaPanel.Odds(banner: any, state: State): { BannerTarget.Odd }
	return BannerTarget.Effective(banner, state.Targets, state.Guaranteed, (state.Pity[banner.Id] or 0) + 1 >= banner.Pity)
end

-- An empty page over the whole summon panel. Closes itself with its X, and there is only ever one.
local function page(modal: GuiObject, title: string): (Frame, ScrollingFrame)
	GachaPanel.Close(modal)
	local root = make("Frame", { Name = "GachaPage", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK, Active = true, ZIndex = 30 }, modal)
	round(root, 16, EDGE, 1.5)
	text(root, title, 19, WHITE, UDim2.fromOffset(20, 12), UDim2.new(1, -80, 0, 36), { FontFace = BLACK })
	local close = LobbyShow.UI.button(root, "X", EDGE, UDim2.new(1, -14, 0, 12), UDim2.fromOffset(36, 36), Vector2.new(1, 0))
	close.Name = "PageClose"
	close.MouseButton1Click:Connect(function()
		root:Destroy()
	end)
	local list = make("ScrollingFrame", {
		Name = "PageList", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(18, 56), Size = UDim2.new(1, -30, 1, -70),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = EDGE,
	}, root)
	LobbyShow.Select(close)
	return root, list
end

function GachaPanel.Close(modal: Instance)
	local old = modal:FindFirstChild("GachaPage")
	if old then
		old:Destroy()
	end
end

------------------------------------------------------------------ chances and rules
function GachaPanel.Details(modal: GuiObject, tab: string, state: State)
	local banner = GameConfig.BannerById[tab]
	local _, list = page(modal, "รายละเอียดโอกาส: " .. (if tab == "Orb" then "พลังบอล" elseif tab == "Event" then "ตัวเด่น" else "ตัวละคร"))
	make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local n = 0
	local function line(str: string, size: number, color: Color3, props: { [string]: any }?): TextLabel
		n += 1
		local l = text(list, str, size, color, UDim2.new(), UDim2.new(1, -14, 0, 0), { FontFace = BOLD, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = n })
		for k, v in props or {} do
			(l :: any)[k] = v
		end
		return l
	end
	local function heading(str: string)
		line(str, 16, GOLD, { FontFace = BLACK })
	end
	local function row(name: string, value: string, color: Color3, strong: boolean, rarity: string?)
		n += 1
		local r = make("Frame", { Name = "Odds", Size = UDim2.new(1, -14, 0, strong and 26 or 22), BackgroundColor3 = strong and INK:Lerp(color, 0.25) or CARD, LayoutOrder = n }, list)
		round(r, 6)
		local l = text(r, name, strong and 14 or 13, strong and color or WHITE, UDim2.fromOffset(10, 0), UDim2.new(1, -170, 1, 0), { FontFace = strong and BLACK or BOLD, TextTruncate = Enum.TextTruncate.AtEnd })
		if rarity then
			LobbyShow.Rarity(l, rarity, "TextColor3")
		end
		text(r, value, strong and 14 or 13, GOLD, UDim2.new(1, -160, 0, 0), UDim2.new(0, 150, 1, 0), { FontFace = BLACK, TextXAlignment = RIGHT })
	end

	-- การสุ่มการันตีของขวัญ มีโอกาสของตัวเอง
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

	type Entry = { Name: string, Rarity: string, Chance: number }
	local entries: { Entry } = {}
	if banner then
		for _, o in GachaPanel.Odds(banner, state) do
			local aim = banner.Id == BannerTarget.BANNER and state.Targets[o.Hero.Rarity] == o.Hero.Id
			table.insert(entries, { Name = o.Hero.Name .. (if aim then "  (เป้าหมาย)" elseif o.Hero.Id == banner.Featured then "  (ตัวเด่น)" else ""), Rarity = o.Hero.Rarity, Chance = o.Chance })
		end
	else
		local weight = 0
		for _, s in GameConfig.GachaPool.BallStyles do
			weight += s.Weight or 0
		end
		for _, s in GameConfig.GachaPool.BallStyles do
			if (s.Weight or 0) > 0 then
				table.insert(entries, { Name = s.Name, Rarity = s.Rarity, Chance = s.Weight / weight * 100 })
			end
		end
	end

	local since = banner and (state.Pity[banner.Id] or 0) or 0
	local forced = banner ~= nil and since + 1 >= banner.Pity
	heading(if forced then "การสุ่มครั้งหน้าเป็นครั้งการันตี โอกาสจริงของครั้งหน้า" else "โอกาสจริงของการสุ่มครั้งหน้า")
	local total = 0
	for i = #GameConfig.Rarities, 1, -1 do
		local rarity = GameConfig.Rarities[i].Id
		local tier, mine = 0, {}
		for _, e in entries do
			if e.Rarity == rarity then
				tier += e.Chance
				table.insert(mine, e)
			end
		end
		total += tier
		if #mine > 0 then
			table.sort(mine, function(a, b)
				if math.abs(a.Chance - b.Chance) > 1e-9 then
					return a.Chance > b.Chance
				end
				return a.Name < b.Name
			end)
			row(string.upper(rarity), "รวม " .. GachaPanel.Percent(tier), COLOR[rarity], true, rarity)
			for _, e in mine do
				row(e.Name, GachaPanel.Percent(e.Chance), WHITE, false)
			end
		end
	end
	row("รวมทั้งหมด", GachaPanel.Percent(total), GREEN, true)
	line("ตัวเลขปัดเศษที่ทศนิยม 6 ตำแหน่ง ผลรวมของตัวเลขที่แสดงอาจไม่เท่ากับ 100% พอดี", 12, MUTED)
	if banner then
		heading("การันตี")
		line(if banner.Featured
			then `ถ้าสุ่มตู้นี้ติดกัน {banner.Pity - 1} ครั้งแล้วยังไม่ได้ {GameConfig.HeroById[banner.Featured].Name} ครั้งที่ {banner.Pity} จะได้แน่นอน ได้เมื่อไรเริ่มนับใหม่`
			else `ถ้าสุ่มตู้นี้ติดกัน {banner.Pity - 1} ครั้งแล้วยังไม่ได้ Legendary ขึ้นไป ครั้งที่ {banner.Pity} จะได้ Legendary, Mythic หรือ Prism แน่นอน ได้เมื่อไรเริ่มนับใหม่ การได้ Epic ไม่ทำให้ตัวนับนี้เริ่มใหม่`, 13, WHITE)
		line(`ตอนนี้นับได้ {since} ครั้ง เหลืออีก {banner.Pity - since} ครั้งถึงการันตี แต่ละตู้นับแยกกัน`, 13, GREEN)
		if banner.Id == BannerTarget.BANNER then
			heading("ตัวเป้าหมาย 50/50")
			line("เลือกตัวเป้าหมายได้ระดับละ 1 ตัว ใน Epic, Legendary, Mythic และ Prism โอกาสออกของแต่ละระดับเท่าเดิม ตัวเป้าหมายมีผลเมื่อสุ่มออกระดับนั้นแล้ว", 13, WHITE)
			line("เมื่อออกระดับที่ตั้งเป้าไว้ มีโอกาส 50% ได้ตัวเป้าหมาย อีก 50% ได้ตัวอื่นในระดับเดียวกัน (โอกาสเท่ากันทุกตัว) ถ้าพลาด ครั้งต่อไปที่ออกระดับนั้นจะได้ตัวเป้าหมายแน่นอน 100%", 13, WHITE)
			line("แต่ละระดับนับแยกกัน เปลี่ยนตัวเป้าหมายได้ตลอด ตัวนับการันตีและสิทธิ์ 100% ไม่หาย ย้ายไปใช้กับตัวใหม่ทันที ระดับที่มีตัวเดียวในตู้จะได้ตัวนั้นเสมอ", 13, WHITE)
			line("สุ่ม x10 คือสุ่มทีละครั้ง 10 ครั้ง ตัวเลขข้างบนคือครั้งแรก ครั้งถัดไปเปลี่ยนตามกติกานี้", 13, MUTED)
		end
		heading("ถ้าได้ตัวซ้ำ")
		line(`ได้สำเนา +1 ไว้ปลุกพลังตัวนั้น (A1 ถึง A{Awakening.MAX_LEVEL}) ถ้าปลุกเต็มแล้วจะได้เศษปลุกพลังแทน และถ้าไม่มีตัวไหนใช้เศษได้แล้ว ได้เหรียญเพิ่ม {Awakening.MAXED_COIN_REFUND}`, 13, WHITE)
	else
		heading("กติกา")
		line(`ตู้นี้ไม่มีการันตี โอกาสเท่าเดิมทุกครั้ง ถ้าได้พลังบอลที่มีแล้ว คืนให้ {GameConfig.GachaPool.DUPLICATE_REFUND} เหรียญ`, 13, WHITE)
	end
end

------------------------------------------------------------------ target heroes
-- The strip above the Standard banner: the four targets, and which of them are certain next time. 78 high.
function GachaPanel.Targets(parent: Instance, state: State, pick: (string) -> ())
	local strip = make("Frame", { Name = "TargetStrip", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 78) }, parent)
	text(strip, "เลือกตัวเป้าหมาย", 14, GOLD, UDim2.fromOffset(2, 0), UDim2.fromOffset(150, 18), { FontFace = BLACK })
	text(strip, "ออกระดับนั้น 50% ได้ตัวนี้ พลาดแล้วครั้งหน้าได้แน่นอน", 12, MUTED, UDim2.fromOffset(150, 0), UDim2.new(1, -158, 0, 18), { FontFace = BOLD, TextXAlignment = RIGHT })
	for i, rarity in BannerTarget.RARITIES do
		local want = state.Targets[rarity]
		local hero = want and GameConfig.HeroById[want]
		local sure = state.Guaranteed[rarity] == true
		local cell = make("TextButton", {
			Name = "Target" .. rarity, Text = "", AutoButtonColor = false, Position = UDim2.new((i - 1) / 4, 2, 0, 20), Size = UDim2.new(1 / 4, -8, 0, 54),
			BackgroundColor3 = INK:Lerp(COLOR[rarity], 0.22),
		}, strip)
		round(cell, 9, sure and GREEN or COLOR[rarity], sure and 2.5 or 1.5)
		local art = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 4), Size = UDim2.fromOffset(46, 46) }, cell)
		if hero then
			Thumb.Face(art, hero.Id)
		else
			text(art, "+", 32, COLOR[rarity], UDim2.new(), UDim2.fromScale(1, 1), { FontFace = BLACK, TextXAlignment = CENTER })
		end
		LobbyShow.Rarity(text(cell, rarity, 11, COLOR[rarity], UDim2.fromOffset(50, 5), UDim2.new(1, -52, 0, 13), { FontFace = BLACK }), rarity, "TextColor3")
		text(cell, hero and hero.Id or "กดเลือกตัว", 12, WHITE, UDim2.fromOffset(50, 18), UDim2.new(1, -54, 0, 15), { FontFace = BLACK, TextTruncate = Enum.TextTruncate.AtEnd })
		text(cell, if #BannerTarget.Pool(rarity) == 1 and hero then "ตัวเดียวในตู้" elseif sure then "ครั้งหน้า 100%" elseif hero then "50/50" else "ยังไม่ตั้ง", 11, sure and GREEN or MUTED, UDim2.fromOffset(50, 34), UDim2.new(1, -52, 0, 14), { FontFace = BLACK })
		LobbyShow.Juice(cell)
		cell.MouseButton1Click:Connect(function()
			pick(rarity)
		end)
	end
end

-- Every hero of one rarity. `choose` asks the server and returns what went wrong, or nil.
function GachaPanel.Picker(modal: GuiObject, rarity: string, state: State, owned: { [string]: boolean }, choose: (string) -> string?)
	local root, list = page(modal, "ตัวเป้าหมาย " .. rarity)
	local pool = BannerTarget.Pool(rarity)
	local note = text(root, "เปลี่ยนได้ตลอด ตัวนับการันตีและสิทธิ์ 100% ไม่หาย", 13, MUTED, UDim2.new(0, 20, 1, -34), UDim2.new(1, -40, 0, 22), { FontFace = BOLD })
	list.Size = UDim2.new(1, -30, 1, -96)
	make("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3) }, list) -- room for the outlines
	make("UIGridLayout", { CellSize = UDim2.fromOffset(158, 66), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	local busy = false
	for i, h in pool do
		local on = state.Targets[rarity] == h.Id
		local cell = make("TextButton", { Name = h.Id, Text = "", AutoButtonColor = false, LayoutOrder = i, BackgroundColor3 = INK:Lerp(COLOR[rarity], on and 0.4 or 0.15) }, list)
		round(cell, 10, on and GREEN or EDGE, on and 2.5 or 1)
		local art = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 6), Size = UDim2.fromOffset(54, 54) }, cell)
		Thumb.Face(art, h.Id)
		text(cell, h.Name, 12, WHITE, UDim2.fromOffset(60, 7), UDim2.new(1, -66, 0, 32), { FontFace = BLACK, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextTruncate = Enum.TextTruncate.AtEnd })
		text(cell, on and "เป้าหมายอยู่" or owned[h.Id] and "มีแล้ว" or "ยังไม่มี", 12, on and GREEN or MUTED, UDim2.fromOffset(60, 42), UDim2.new(1, -66, 0, 16), { FontFace = BOLD })
		LobbyShow.Juice(cell)
		cell.MouseButton1Click:Connect(function()
			if busy then
				return
			end
			busy = true
			note.Text = "กำลังบันทึก..."
			local problem = choose(h.Id)
			busy = false
			if not problem then
				root:Destroy()
			elseif note.Parent then
				note.Text = problem
			end
		end)
	end
end

return GachaPanel
