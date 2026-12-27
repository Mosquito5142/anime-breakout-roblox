--!strict
-- The Fusion Codex: which hero has a fusion of their own with whom, what it does and what it looks like.
-- Hero -> partners -> card. Side by side on a wide screen, one page after the other on a phone.
-- Everything is drawn again whenever something is chosen; the choice itself lives in `view`.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local LobbyShow = require(script.Parent:WaitForChild("LobbyShow")) :: any
local Thumb = require(script.Parent:WaitForChild("Thumb"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Awakening = require(Shared:WaitForChild("Awakening"))
local Fusion = require(Shared:WaitForChild("Fusion"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local make, round, text, button = LobbyShow.UI.make, LobbyShow.UI.round, LobbyShow.UI.text, LobbyShow.UI.button
local hex = Color3.fromHex
local WHITE, INK, GOLD = Color3.new(1, 1, 1), hex("0E0B16"), hex("FFD23B")
local BG, CARD, EDGE, MUTED, SOFT = Color3.fromRGB(18, 13, 28), Color3.fromRGB(34, 27, 50), Color3.fromRGB(94, 82, 124), hex("B9B2CC"), hex("DDD7EA")
local TORII, WOOD = hex("B5302F"), hex("5A2A24")
local GREY, SHADE = hex("8A84A0"), hex("171024")
local BOLD, BLACK, COMIC = Font.fromEnum(Enum.Font.GothamBold), Font.fromEnum(Enum.Font.GothamBlack), Font.new("rbxasset://fonts/families/Bangers.json")
local CENTER, LEFT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Left

local KIND: { [string]: { label: string, color: Color3 } } = {
	ArmorBreak = { label = "Armor Break", color = hex("FF9A4A") },
	Refund = { label = "Energy Refund", color = hex("6FD0FF") },
	Field = { label = "Field", color = hex("D77BFF") },
	TeamBuff = { label = "Team Buff", color = hex("FFD746") },
	BossDebuff = { label = "Boss Debuff", color = hex("FF6A7C") },
}
local NARROW, LOW = 900, 500 -- below either of these the pages come one at a time
local TOUCH = 44

local FusionCodex = {}

type View = {
	hero: string,
	pair: string?,
	filter: string, -- "Pairs", "All" or the id of a crew
	page: string, -- phones only: "Hero", "Partners" or "Card"
}

local function heroOf(id: string): any
	return GameConfig.HeroById[id]
end
local function partnerIn(pair: Fusion.FusionPair, heroId: string): string
	return pair.A == heroId and pair.B or pair.A
end

------------------------------------------------------------------ pieces
local function panel(parent: Instance, pos: UDim2, size: UDim2, edge: Color3): Frame
	local f = make("Frame", { Position = pos, Size = size, BackgroundColor3 = CARD:Lerp(BG, 0.35), BorderSizePixel = 0 }, parent)
	round(f, 14, edge, 2)
	return f
end

-- A small padlock, painted out of two shapes.
local function padlock(parent: Instance, pos: UDim2, size: number, anchor: Vector2?)
	local f = make("Frame", { Name = "Lock", BackgroundTransparency = 1, Position = pos, Size = UDim2.fromOffset(size, size), AnchorPoint = anchor or Vector2.zero, ZIndex = 4 }, parent)
	local bow = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.08), Size = UDim2.fromScale(0.5, 0.62), ZIndex = 4 }, f)
	round(bow, size, SOFT, math.max(2, size * 0.11))
	local body = make("Frame", { BackgroundColor3 = GOLD, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(0.82, 0.56), ZIndex = 5 }, f)
	round(body, math.ceil(size * 0.14), INK, 2)
	local hole = make("Frame", { BackgroundColor3 = INK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.2, 0.5), ZIndex = 6 }, body)
	round(hole, size)
end

-- A hero in a frame of their rarity; somebody you do not have is a shadow behind a padlock.
local function portrait(parent: Instance, heroId: string, pos: UDim2, size: number, owned: boolean, anchor: Vector2?): Frame
	local h = heroOf(heroId)
	local f = make("Frame", { Name = "Portrait", Position = pos, Size = UDim2.fromOffset(size, size), AnchorPoint = anchor or Vector2.zero, BackgroundColor3 = INK:Lerp(h.Color, owned and 0.34 or 0.1), BorderSizePixel = 0 }, parent)
	round(f, math.ceil(size * 0.12), WHITE, size > 90 and 3 or 2)
	LobbyShow.Rarity(f:FindFirstChildOfClass("UIStroke"), h.Rarity, "Color")
	local face = Thumb.Face(f, heroId)
	if not owned then
		face.ImageColor3, face.ImageTransparency = hex("2A2140"), 0.1
		padlock(f, UDim2.new(1, -size * 0.06, 1, -size * 0.06), math.max(16, size * 0.24), Vector2.one)
	elseif Awakening.IsReleased(heroId) then -- how far they are awakened
		local level = Awakening.StatusOf(LobbyShow.Profile, heroId).Level
		local th = math.clamp(math.floor(size * 0.2), 18, 28)
		local badge = text(f, "A" .. level, th - 5, level > 0 and INK or SOFT, UDim2.new(0, -4, 0, -4), UDim2.fromOffset(math.floor(th * 1.7), th), { Name = "AwakenBadge", TextXAlignment = CENTER, BackgroundTransparency = 0, BackgroundColor3 = level > 0 and GOLD or hex("4A4360"), ZIndex = 4 })
		round(badge, 7, INK, 2)
	end
	return f
end

local function flow(parent: Instance, gap: number, direction: Enum.FillDirection?): UIListLayout
	return make("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = direction or Enum.FillDirection.Vertical }, parent)
end
-- Text as tall as it needs to be: Thai marks above and below the line are never cut.
local function paragraph(parent: Instance, str: string, size: number, color: Color3, order: number, props: { [string]: any }?): TextLabel
	local l = text(parent, str, size, color, UDim2.new(), UDim2.new(1, 0, 0, 0), { FontFace = BOLD, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, LineHeight = 1.12, LayoutOrder = order, TextYAlignment = Enum.TextYAlignment.Top })
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	return l
end
local function scroller(parent: Instance, pos: UDim2, size: UDim2): ScrollingFrame
	return make("ScrollingFrame", {
		Position = pos, Size = size, BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = EDGE,
	}, parent)
end
-- a rounded tag as wide as its word
local function tag(parent: Instance, str: string, color: Color3, order: number)
	local l = text(parent, str, 13, color:Lerp(WHITE, 0.25), UDim2.new(), UDim2.fromOffset(0, 20), { FontFace = BOLD, AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = order, BackgroundTransparency = 0, BackgroundColor3 = INK:Lerp(color, 0.22), TextXAlignment = CENTER })
	round(l, 6)
	make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, l)
end

------------------------------------------------------------------ the page
-- `unlocked`: the heroes this player has. `onClose` gets the hero who was open last. `pairId` and `page` reopen the
-- Codex where it was left for a preview.
function FusionCodex.Open(heroId: string, unlocked: { [string]: boolean }, onClose: (string) -> (), pairId: string?, page: string?)
	local view: View = { hero = heroId, pair = pairId, filter = #Fusion.PartnersOf(heroId) > 0 and "Pairs" or "All", page = page or "Hero" }
	local root: Frame = LobbyShow.Page("FusionCodex")
	root.BackgroundTransparency, root.BackgroundColor3, root.BorderSizePixel, root.Active = 0, BG, 0, true
	local stage: Frame? = nil
	local draw: () -> ()

	local function owns(id: string): boolean
		return unlocked[id] == true
	end
	local function listed(): { any }
		local list = {}
		for _, h in GameConfig.Heroes do
			if view.filter == "All" or view.filter == h.Crew or view.filter == "Pairs" and #Fusion.PartnersOf(h.Id) > 0 then
				table.insert(list, h)
			end
		end
		return list
	end
	local function choose(id: string)
		view.hero, view.pair = id, nil
		draw()
	end
	local function step(by: number)
		local list = listed()
		local at = 0
		for i, h in list do
			if h.Id == view.hero then
				at = i
			end
		end
		if #list > 0 then
			choose(list[at == 0 and 1 or (at - 1 + by) % #list + 1].Id)
		end
	end
	local function filter(id: string)
		view.filter = id
		local list = listed()
		for _, h in list do
			if h.Id == view.hero then
				draw()
				return
			end
		end
		choose(list[1].Id)
	end
	local function current(): Fusion.FusionPair?
		local pairs_ = Fusion.PartnersOf(view.hero)
		for _, p in pairs_ do
			if p.Id == view.pair then
				return p
			end
		end
		return pairs_[1]
	end
	local function small(): boolean
		local s = root.AbsoluteSize
		return s.X < NARROW or s.Y < LOW
	end
	local function back()
		if small() and view.page ~= "Hero" then
			view.page = view.page == "Card" and "Partners" or "Hero"
			draw()
		else
			onClose(view.hero)
		end
	end

	-------------------------------------------------------------- 1: the hero
	-- `wide`: portrait on the left, the rest beside it (a phone held sideways)
	local function heroPanel(parent: Frame, w: number, h: number, wide: boolean, phone: boolean)
		local hero = heroOf(view.hero)
		local count = #Fusion.PartnersOf(view.hero)
		local COLS = 6
		local rowW = wide and w - 32 - math.min(h - 120, 190) - 20 or w - 32
		local pill = phone and math.max(TOUCH, math.min(52, math.floor((rowW - (COLS - 1) * 6) / COLS))) or 38
		if phone then
			COLS = math.max(1, math.min(12, (rowW + 6) // (TOUCH + 6)))
		end
		local crews = GameConfig.HeroBanner.Crews
		local filterH = 24 + (pill + 6) * (1 + math.ceil(#crews / COLS))
		local face = wide and math.min(h - 120, 190) or math.clamp(h - filterH - (phone and 246 or 196), 96, 230)

		portrait(parent, view.hero, wide and UDim2.fromOffset(16, 16) or UDim2.new(0.5, 0, 0, 18), face, owns(view.hero), wide and Vector2.zero or Vector2.new(0.5, 0))
		-- everything else hangs from this column
		local x = wide and 36 + face or 16
		local y = wide and 16 or 26 + face
		local align = wide and LEFT or CENTER
		local col = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.new(1, -x - 16, 1, -y - 12) }, parent)
		text(col, hero.Name, 20, WHITE, UDim2.new(), UDim2.new(1, 0, 0, 28), { TextXAlignment = align, TextTruncate = Enum.TextTruncate.AtEnd, TextScaled = true })
		make("UITextSizeConstraint", { MaxTextSize = 20, MinTextSize = 12 }, col:FindFirstChildOfClass("TextLabel"))
		LobbyShow.Rarity(text(col, string.upper(hero.Rarity), 16, WHITE, UDim2.fromOffset(0, 28), UDim2.new(1, 0, 0, 20), { TextXAlignment = align, FontFace = COMIC }), hero.Rarity, "TextColor3")
		local has = text(col, count > 0 and `{count} Fusion(s)` or "No unique fusion yet", 16, count > 0 and GOLD or MUTED, UDim2.fromOffset(0, 52), UDim2.new(1, 0, 0, 30), { TextXAlignment = align })
		has.Name = "PairCount"

		local arrowH = phone and 48 or 44
		local top = 88
		local prev = button(col, "\u{25C0}", GREY, UDim2.fromOffset(0, top), UDim2.new(phone and 0.24 or 0.5, -4, 0, arrowH))
		local next = button(col, "\u{25B6}", GREY, UDim2.new(1, 0, 0, top), UDim2.new(phone and 0.24 or 0.5, -4, 0, arrowH), Vector2.new(1, 0))
		prev.Name, next.Name = "PrevHero", "NextHero"
		prev.MouseButton1Click:Connect(function()
			step(-1)
		end)
		next.MouseButton1Click:Connect(function()
			step(1)
		end)
		if phone then
			local open = button(col, count > 0 and `Partners ({count})` or "Partners", GOLD, UDim2.new(0.5, 0, 0, top), UDim2.new(0.52, -8, 0, arrowH), Vector2.new(0.5, 0))
			open.Name = "OpenPartners"
			open.MouseButton1Click:Connect(function()
				view.page = "Partners"
				draw()
			end)
		end

		-- filters: at the foot of the panel, or right below on a phone
		local crew = GameConfig.HeroBanner.CrewById[view.filter]
		local box = make("Frame", { Name = "Filters", BackgroundTransparency = 1, Position = phone and UDim2.fromOffset(0, top + arrowH + 10) or UDim2.new(0, 0, 1, -filterH), Size = UDim2.new(1, 0, 0, filterH) }, col)
		text(box, crew and `Crew: {crew.Name}` or view.filter == "Pairs" and "Showing Fusion Heroes" or "Showing All Heroes", 15, MUTED, UDim2.new(), UDim2.new(1, 0, 0, 20), { FontFace = BOLD, TextXAlignment = align })
		local function pillBtn(id: string, label: string, color: Color3, pos: UDim2, size: UDim2)
			local on = view.filter == id
			local b = button(box, label, on and color:Lerp(WHITE, 0.25) or EDGE, pos, size)
			b.Name, b.TextSize = "Filter" .. id, 14
			b.BackgroundColor3 = on and color:Lerp(INK, 0.3) or SHADE
			b.TextColor3 = on and WHITE or MUTED
			b.MouseButton1Click:Connect(function()
				filter(id)
			end)
		end
		pillBtn("Pairs", "Fusions", GOLD, UDim2.fromOffset(0, 24), UDim2.new(0.5, -3, 0, pill))
		pillBtn("All", "All", hex("6FD0FF"), UDim2.new(0.5, 3, 0, 24), UDim2.new(0.5, -3, 0, pill))
		for i, c in crews do
			local r = (i - 1) // COLS + 1
			-- six columns that always fill the row, whatever its width
			pillBtn(c.Id, c.Kanji, c.Color, UDim2.new((i - 1) % COLS / COLS, (i - 1) % COLS * 6 / COLS, 0, 24 + r * (pill + 6)), UDim2.new(1 / COLS, -6 * (COLS - 1) / COLS, 0, pill))
		end
	end

	-------------------------------------------------------------- 2: the partners
	local function partnerPanel(parent: Frame, phone: boolean)
		local hero = heroOf(view.hero)
		text(parent, phone and `{hero.Name}'s Partners` or "Partners", 18, WHITE, UDim2.fromOffset(16, 10), UDim2.new(1, -32, 0, 28), { TextTruncate = Enum.TextTruncate.AtEnd })
		local list = scroller(parent, UDim2.fromOffset(10, 44), UDim2.new(1, -20, 1, -54))
		list.Name = "Partners"
		flow(list, 10)
		make("UIPadding", { PaddingTop = UDim.new(0, 3), PaddingLeft = UDim.new(0, 3), PaddingRight = UDim.new(0, 9), PaddingBottom = UDim.new(0, 4) }, list)
		local found = Fusion.PartnersOf(view.hero)
		local chosen = current()
		for i, pair in found do
			local id = partnerIn(pair, view.hero)
			local mate = heroOf(id)
			local kind = KIND[pair.Special.Kind]
			local on = chosen == pair and not phone
			local row = make("TextButton", { Name = pair.Id, Text = "", AutoButtonColor = false, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 108), BackgroundColor3 = on and INK:Lerp(pair.Color, 0.28) or SHADE }, list)
			round(row, 12, on and pair.Color or EDGE, 2)
			LobbyShow.Juice(row)
			portrait(row, id, UDim2.new(0, 12, 0.5, 0), 82, owns(id), Vector2.new(0, 0.5))
			text(row, mate.Name, 16, WHITE, UDim2.fromOffset(106, 10), UDim2.new(1, -118, 0, 24), { TextTruncate = Enum.TextTruncate.AtEnd })
			text(row, `{pair.NameEn}  {pair.Kanji}`, 16, pair.Color, UDim2.fromOffset(106, 36), UDim2.new(1, -118, 0, 26), { FontFace = BOLD, TextTruncate = Enum.TextTruncate.AtEnd })
			local tags = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(106, 72), Size = UDim2.new(1, -118, 0, 20) }, row)
			flow(tags, 6, Enum.FillDirection.Horizontal)
			tag(tags, mate.Rarity, GameConfig.Rarities[GameConfig.RarityRank[mate.Rarity]].Color, 1)
			tag(tags, kind.label, kind.color, 2)
			row.MouseButton1Click:Connect(function()
				view.pair, view.page = pair.Id, "Card"
				draw()
			end)
		end
		if #found == 0 then
			local none = make("Frame", { Name = "Empty", BackgroundColor3 = SHADE, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, list)
			round(none, 12, EDGE, 2)
			make("UIPadding", { PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, 18), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, none)
			flow(none, 14)
			paragraph(none, "No unique fusion in this wave yet (Standard Duo: 600 DMG)", 16, SOFT, 1, { TextXAlignment = CENTER })
			local jump = button(none, "View Fusion Heroes", GOLD, UDim2.new(), UDim2.new(1, 0, 0, 46))
			jump.Name, jump.LayoutOrder = "ShowPairs", 2
			jump.MouseButton1Click:Connect(function()
				view.page = "Hero"
				filter("Pairs")
			end)
		end
	end

	-------------------------------------------------------------- 3: the card
	local function cardPanel(parent: Frame, w: number, h: number)
		local pair = current()
		if not pair then
			text(parent, "合", 150, EDGE, UDim2.fromScale(0, 0.18), UDim2.fromScale(1, 0.34), { TextXAlignment = CENTER, TextTransparency = 0.6, AutoLocalize = false })
			paragraph(parent, `Any two heroes can press F together!\nStandard Duo deals {Fusion.DUO_BOSS} Boss DMG`, 16, MUTED, 1, { Position = UDim2.fromScale(0.08, 0.58), Size = UDim2.fromScale(0.84, 0), TextXAlignment = CENTER })
			return
		end
		parent.ClipsDescendants = true
		-- the kanji stands behind the title, as on the title card of the scene
		local seal = text(parent, pair.Kanji, 120, pair.Color, UDim2.new(1, -8, 0, -14), UDim2.new(0.86, 0, 0, 150), { AnchorPoint = Vector2.new(1, 0), TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 0.84, TextScaled = true, Rotation = -5, AutoLocalize = false })
		seal.Name = "Backdrop"

		local body = scroller(parent, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 1, -12))
		body.Name = "CardBody"
		local gap = math.clamp((h - 540) / 11 + 10, 10, 20)
		flow(body, gap)
		make("UIPadding", { PaddingTop = UDim.new(0, 14), PaddingBottom = UDim.new(0, 14), PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, body)

		local head = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 66), LayoutOrder = 1 }, body)
		local en = text(head, pair.NameEn, 32, WHITE, UDim2.new(), UDim2.new(1, 0, 0, 36), { FontFace = BLACK, TextScaled = true })
		make("UITextSizeConstraint", { MaxTextSize = 30 }, en)
		text(head, pair.Kanji, 19, pair.Color, UDim2.fromOffset(0, 37), UDim2.new(1, 0, 0, 29), { FontFace = BOLD, AutoLocalize = false })

		-- the two of them, with the key that brings them together in between
		local size = math.clamp(math.min((w - 40 - 84) / 2, 112 + (h - 574) * 0.4), 96, 176)
		local duo = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size + 28), LayoutOrder = 2 }, body)
		local missing = {}
		for i, id in { view.hero, partnerIn(pair, view.hero) } do
			local off = (i * 2 - 3) * (size / 2 + 34)
			portrait(duo, id, UDim2.new(0.5, off, 0, 3), size, owns(id), Vector2.new(0.5, 0))
			text(duo, heroOf(id).Name, 13, SOFT, UDim2.new(0.5, off, 0, size + 7), UDim2.fromOffset(size + 58, 21), { AnchorPoint = Vector2.new(0.5, 0), FontFace = BOLD, TextXAlignment = CENTER, TextTruncate = Enum.TextTruncate.AtEnd })
			if not owns(id) then
				table.insert(missing, heroOf(id).Name)
			end
		end
		local f = text(duo, "F", 30, INK, UDim2.new(0.5, 0, 0, size / 2 + 3), UDim2.fromOffset(50, 50), { AnchorPoint = Vector2.new(0.5, 0.5), TextXAlignment = CENTER, BackgroundTransparency = 0, BackgroundColor3 = GOLD })
		round(f, 25, INK, 3)

		paragraph(body, pair.Desc, 17, SOFT, 3)

		local kind = KIND[pair.Special.Kind]
		local box = make("Frame", { Name = "Special", BackgroundColor3 = INK:Lerp(kind.color, 0.1), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4 }, body)
		round(box, 12, kind.color, 2)
		make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, box)
		local icon = text(box, pair.Special.Icon, 28, INK, UDim2.fromOffset(0, 2), UDim2.fromOffset(46, 46), { TextXAlignment = CENTER, BackgroundTransparency = 0, BackgroundColor3 = kind.color, AutoLocalize = false })
		round(icon, 10)
		local words = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -58, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, box)
		flow(words, 2)
		paragraph(words, `SPECIAL · {kind.label}`, 16, kind.color, 1, { FontFace = BLACK })
		paragraph(words, pair.Special.Text, 16, WHITE, 2)

		-- with the awakening this player has given the two of them
		local levels = {}
		for i, id in { pair.A, pair.B } do
			levels[i] = owns(id) and Awakening.IsReleased(id) and Awakening.StatusOf(LobbyShow.Profile, id).Level or 0
		end
		local more = Awakening.FusionBonus(levels[1], levels[2])
		local boss = math.floor((Fusion.PAIR_BOSS + pair.Bonus) * more + 0.5)
		local extra = more > 1 and ` <font color="#{GOLD:ToHex()}">+{string.format("%.3g", (more - 1) * 100)}% Awaken</font>` or ""
		local dmg = make("Frame", { Name = "Damage", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = 5 }, body)
		text(dmg, "Boss DMG", 16, MUTED, UDim2.new(), UDim2.fromOffset(84, 30), { FontFace = BOLD })
		text(dmg, `<font size="24" color="#{pair.Color:Lerp(WHITE, 0.2):ToHex()}">{boss}</font>{extra} (Std Duo {Fusion.DUO_BOSS})`, 15, SOFT, UDim2.fromOffset(88, 0), UDim2.new(1, -88, 0, 30), { RichText = true, FontFace = BOLD })
		-- how much more that is, drawn: 1000 fills the bar
		local bar = make("Frame", { BackgroundColor3 = SHADE, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 35), Size = UDim2.new(1, 0, 0, 10) }, dmg)
		round(bar, 5)
		for i, share in { boss / 1000, Fusion.DUO_BOSS / 1000 } do
			round(make("Frame", { BackgroundColor3 = i == 1 and pair.Color or GREY, BorderSizePixel = 0, Size = UDim2.fromScale(share, 1), ZIndex = i + 1 }, bar), 5)
		end

		paragraph(body, "Team Mode · Full Team Gauge · Both press F within 3s", 16, MUTED, 6, { Name = "Rule" })
		if GameConfig.TEST_MODE then
			local watch = button(body, "▶ Preview Fusion (DEV)", pair.Color, UDim2.new(), UDim2.new(1, 0, 0, 44))
			watch.Name = "PreviewFusionDev"
			watch.LayoutOrder = 7
			watch.MouseButton1Click:Connect(function()
				LobbyShow.PreviewFusion(pair, function()
					FusionCodex.Open(view.hero, unlocked, onClose, pair.Id, view.page)
				end)
			end)
		else
			paragraph(body, "Team up with a friend and press F together in battle to unleash this fusion!", 15, pair.Color:Lerp(WHITE, 0.35), 7, { Name = "DiscoverHint" })
		end
		if #missing > 0 then
			local lack = make("Frame", { Name = "Missing", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 8 }, body)
			padlock(lack, UDim2.fromOffset(0, 1), 18)
			paragraph(lack, `Missing: {table.concat(missing, " & ")}`, 16, GOLD, 1, { Position = UDim2.fromOffset(26, 0), Size = UDim2.new(1, -26, 0, 0) })
		end
	end

	-------------------------------------------------------------- the frame around it
	function draw()
		if stage then
			stage:Destroy()
		end
		local px = root.AbsoluteSize
		if px.X < 1 then
			return
		end
		local phone = small()
		-- a computer or tablet sees the same page everywhere, only bigger or smaller
		local scale = phone and 1 or math.clamp(math.min(px.X / 1280, px.Y / 720), 0.7, 1.6)
		local w, h = px.X / scale, px.Y / scale
		local s: Frame = make("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromOffset(w, h) }, root)
		stage = s
		make("UIScale", { Scale = scale }, s)

		-- on a low screen the heading shares the row of the Roblox buttons, otherwise it stands below them
		local inset = GuiService.TopbarInset
		local beside = phone and h < LOW and w - inset.Min.X > 420
		local left = beside and inset.Min.X + 12 or phone and 12 or 28
		local top = beside and 6 or 62 / scale
		local headH = phone and TOUCH or 48
		-- a beam of the shrine gate
		if not beside then
			make("Frame", { BackgroundColor3 = WOOD, BorderSizePixel = 0, Position = UDim2.fromOffset(0, top + headH + 5), Size = UDim2.new(1, 0, 0, 7) }, s)
			make("Frame", { BackgroundColor3 = TORII, BorderSizePixel = 0, Position = UDim2.fromOffset(0, top + headH + 5), Size = UDim2.new(1, 0, 0, 4) }, s)
		end
		local exit = button(s, "Back", GREY, UDim2.fromOffset(left, top), UDim2.fromOffset(phone and 84 or 116, headH))
		exit.Name = "CodexBack"
		exit.MouseButton1Click:Connect(back)
		LobbyShow.Select(exit)
		local tx = left + (phone and 98 or 134)
		text(s, "DUO", phone and 21 or 26, GOLD, UDim2.fromOffset(tx, top), UDim2.new(0, 100, 0, headH), {})
		if not phone then
			text(s, "Two heroes, one ultimate — press F together in Team Mode", 17, MUTED, UDim2.fromOffset(tx + 60, top + 1), UDim2.new(1, -tx - 130, 0, headH), { FontFace = BOLD, TextTruncate = Enum.TextTruncate.AtEnd })
		end

		local color = heroOf(view.hero).Color
		local y = top + headH + (beside and 8 or 20)
		local H = h - y - (phone and 10 or 24)
		if phone then
			local W = w - 24
			local p = panel(s, UDim2.fromOffset(12, y), UDim2.fromOffset(W, H), EDGE)
			p.Name = view.page
			if view.page == "Card" then
				cardPanel(p, W, H)
			elseif view.page == "Partners" then
				partnerPanel(p, true)
			else
				-- on a very low phone the filters may not fit: the page scrolls then
				local sideways = W > H
				local need = sideways and 330 or 560
				local list = scroller(p, UDim2.new(), UDim2.fromScale(1, 1))
				heroPanel(make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, math.max(H - 4, need)) }, list), W, sideways and H or math.max(H - 4, need), sideways, true)
			end
			return
		end
		local W = math.min(w - 56, 1480)
		local x0, gap = (w - W) / 2, 16
		local a, b = (W - 2 * gap) * 0.25, (W - 2 * gap) * 0.30
		local c = W - 2 * gap - a - b
		local one = panel(s, UDim2.fromOffset(x0, y), UDim2.fromOffset(a, H), color)
		local two = panel(s, UDim2.fromOffset(x0 + a + gap, y), UDim2.fromOffset(b, H), EDGE)
		local pair = current()
		local three = panel(s, UDim2.fromOffset(x0 + a + b + 2 * gap, y), UDim2.fromOffset(c, H), pair and pair.Color or EDGE)
		one.Name, two.Name, three.Name = "HeroPanel", "PartnerPanel", "CardPanel"
		heroPanel(one, a, H, false, false)
		partnerPanel(two, false)
		cardPanel(three, c, H)
	end

	draw()
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		draw()
	end)
	local keys = UserInputService.InputBegan:Connect(function(input, typed)
		if typed or LobbyShow.IsCovered() then
			return
		end
		local k = input.KeyCode
		if k == Enum.KeyCode.A or k == Enum.KeyCode.Left or k == Enum.KeyCode.ButtonL1 then
			step(-1)
		elseif k == Enum.KeyCode.D or k == Enum.KeyCode.Right or k == Enum.KeyCode.ButtonR1 then
			step(1)
		elseif k == Enum.KeyCode.ButtonB then
			back()
		end
	end)
	root.Destroying:Once(function()
		keys:Disconnect()
	end)
end

return FusionCodex
