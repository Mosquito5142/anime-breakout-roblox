--!strict
-- InventoryUI.client.luau
-- Cel-shaded Lobby Inventory / Bag UI ("กระเป๋าเก็บของ"):
--   Tab 1: ฮีโร่ของฉัน (My Heroes) — 3D thumbnails, rarity, dupes, awakening level, equip button
--   Tab 2: พลังบอล (Ball Styles) — 3D orb thumbnails, rarity, bonus text, equip button
--   Tab 3: พาส & สถิติ (Passes & Stats) — coins, player stats, live Game Pass & Subscription status
-- Auto-hides in Playing state; syncs live via GetProfile, LobbyShow.ProfileChanged, and AttributeChanged.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Daily = require(Shared:WaitForChild("Daily"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))

local LobbyShow = require(script.Parent:WaitForChild("LobbyShow")) :: any
local HudIcons = require(script.Parent:WaitForChild("HudIcons"))
local Thumb = require(script.Parent:WaitForChild("Thumb"))

local GetProfile = Remotes.GetProfile :: RemoteFunction
local EquipHero = Remotes.EquipHero :: RemoteFunction
local EquipBallStyle = Remotes.EquipBallStyle :: RemoteFunction
local GameStateUpdate = Remotes.GameStateUpdate :: RemoteEvent

-- Palette matching ShopUI / HUDController (Zero-Neon cel-shaded dark theme)
local INK = Color3.fromRGB(18, 13, 28)
local CARD = Color3.fromRGB(34, 27, 50)
local CARD_DARK = Color3.fromRGB(25, 19, 39)
local EDGE = Color3.fromRGB(94, 82, 124)
local GOLD = Color3.fromRGB(255, 208, 66)
local CYAN = Color3.fromRGB(73, 216, 255)
local WHITE = Color3.fromRGB(245, 248, 255)
local MUTED = Color3.fromRGB(172, 180, 206)
local GREEN = Color3.fromRGB(58, 224, 138)
local PURPLE = Color3.fromRGB(185, 142, 255)
local RED = Color3.fromRGB(235, 72, 92)

local RARITY_COLORS: { [string]: Color3 } = {
	Starter = Color3.fromRGB(80, 205, 245),
}
local RARITY_RANK: { [string]: number } = {
	Starter = 0,
}
for i, r in ipairs(GameConfig.Rarities) do
	RARITY_COLORS[r.Id] = r.Color
	RARITY_RANK[r.Id] = i
end

-- Remove any previous instance on reload
local existing = playerGui:FindFirstChild("AnimeBreakoutInventory")
if existing then
	existing:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "AnimeBreakoutInventory"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 14
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

--------------------------------------------------------------------------------
-- UI Helpers
--------------------------------------------------------------------------------
local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function stroke(parent: Instance, color: Color3, thickness: number, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function formatNumber(n: number): string
	local rounded = math.floor(n + 0.5)
	local str = tostring(math.abs(rounded))
	local formatted = str:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	return rounded < 0 and ("-" .. formatted) or formatted
end

local function safeThumbHero(parent: Instance, heroId: string)
	local ok = pcall(function()
		Thumb.Face(parent, heroId)
	end)
	if not ok then
		local fallback = Instance.new("TextLabel")
		fallback.BackgroundTransparency = 1
		fallback.Size = UDim2.fromScale(1, 1)
		fallback.Font = Enum.Font.GothamBlack
		fallback.Text = "?"
		fallback.TextColor3 = MUTED
		fallback.TextSize = 28
		fallback.Parent = parent
	end
end

local function safeThumbOrb(parent: Instance, styleId: string)
	local ok = pcall(function()
		Thumb.Orb(parent, styleId)
	end)
	if not ok then
		local fallback = Instance.new("Frame")
		fallback.AnchorPoint = Vector2.new(0.5, 0.5)
		fallback.Position = UDim2.fromScale(0.5, 0.5)
		fallback.Size = UDim2.fromOffset(36, 36)
		fallback.BackgroundColor3 = CYAN
		fallback.Parent = parent
		corner(fallback, 18)
	end
end

--------------------------------------------------------------------------------
-- Cached Profile State
--------------------------------------------------------------------------------
type CachedProfile = {
	Coins: number,
	UnlockedHeroes: { string },
	EquippedHero: string,
	UnlockedStyles: { string },
	EquippedStyle: string,
	Awaken: { [string]: number },
	Dupes: { [string]: number },
	Shards: number,
	Best: { Solo: number, Team: number },
	Cleared: number,
	Daily: { Day: number, Earned: number, Progress: { [string]: number } }?,
}

local profile: CachedProfile = {
	Coins = GameConfig.STARTING_COINS or 150,
	UnlockedHeroes = {},
	EquippedHero = "",
	UnlockedStyles = { GameConfig.GachaPool.StarterId },
	EquippedStyle = GameConfig.GachaPool.StarterId,
	Awaken = {},
	Dupes = {},
	Shards = 0,
	Best = { Solo = 0, Team = 0 },
	Cleared = 0,
	Daily = nil,
}

local activeTab: string = "Heroes" -- "Heroes" | "Styles" | "Passes"
local isEquipping = false
local render: () -> ()

type VirtualThumb = {
	box: Frame,
	kind: string, -- "Hero" | "Orb"
	id: string,
	top: number,
	bottom: number,
	mounted: boolean,
}
local virtualThumbs: { VirtualThumb } = {}
local thumbMountGen = 0
local MODAL_W = 760
local MODAL_H = 500
local CONTENT_VIEW_H = MODAL_H - 138

local function clearVirtualThumbs()
	thumbMountGen += 1
	for _, vt in ipairs(virtualThumbs) do
		if vt.mounted then
			vt.mounted = false
			if vt.box.Parent then
				vt.box:ClearAllChildren()
			end
		end
	end
end

local function applyProfile(data: any)
	if type(data) ~= "table" then
		return
	end
	if type(data.Coins) == "number" then
		profile.Coins = data.Coins
	elseif type(data.coins) == "number" then
		profile.Coins = data.coins
	end

	if type(data.EquippedHero) == "string" then
		profile.EquippedHero = data.EquippedHero
	elseif type(data.equippedHero) == "string" then
		profile.EquippedHero = data.equippedHero
	end

	if type(data.EquippedStyle) == "string" and GameConfig.GachaPool.ById[data.EquippedStyle] then
		profile.EquippedStyle = data.EquippedStyle
	elseif type(data.equippedStyle) == "string" and GameConfig.GachaPool.ById[data.equippedStyle] then
		profile.EquippedStyle = data.equippedStyle
	end

	if type(data.UnlockedHeroes) == "table" then
		local list: { string } = {}
		local seen: { [string]: boolean } = {}
		for k, v in pairs(data.UnlockedHeroes) do
			local id = if type(k) == "number" and type(v) == "string" then v elseif type(k) == "string" and v == true then k else nil
			if id and GameConfig.HeroById[id] and not seen[id] then
				seen[id] = true
				table.insert(list, id)
			end
		end
		profile.UnlockedHeroes = list
	end

	local rawStyles = data.UnlockedStyles or data.unlockedStyles
	if type(rawStyles) == "table" then
		local list: { string } = {}
		local seen: { [string]: boolean } = {}
		local starterId = GameConfig.GachaPool.StarterId
		seen[starterId] = true
		table.insert(list, starterId)
		for k, v in pairs(rawStyles) do
			local id = if type(k) == "number" and type(v) == "string" then v elseif type(k) == "string" and v == true then k else nil
			if id and GameConfig.GachaPool.ById[id] and not seen[id] then
				seen[id] = true
				table.insert(list, id)
			end
		end
		profile.UnlockedStyles = list
	end

	if type(data.Awaken) == "table" then
		local map: { [string]: number } = {}
		for k, v in pairs(data.Awaken) do
			if type(k) == "string" and type(v) == "number" then
				map[k] = math.floor(v)
			end
		end
		profile.Awaken = map
	end

	if type(data.Dupes) == "table" then
		local map: { [string]: number } = {}
		for k, v in pairs(data.Dupes) do
			if type(k) == "string" and type(v) == "number" then
				map[k] = math.floor(v)
			end
		end
		profile.Dupes = map
	end

	if type(data.Shards) == "number" then
		profile.Shards = math.floor(data.Shards)
	end

	if type(data.Best) == "table" then
		profile.Best = {
			Solo = tonumber(data.Best.Solo) or 0,
			Team = tonumber(data.Best.Team) or 0,
		}
	end

	if type(data.Cleared) == "number" then
		profile.Cleared = math.floor(data.Cleared)
	end

	if type(data.Daily) == "table" then
		profile.Daily = data.Daily
	end
end

local function fetchProfileAsync(rerenderIfOpen: boolean)
	task.spawn(function()
		local ok, res = pcall(function()
			return GetProfile:InvokeServer()
		end)
		if ok and type(res) == "table" then
			applyProfile(res)
			if rerenderIfOpen then
				render()
			end
		end
	end)
end

--------------------------------------------------------------------------------
-- 1. The bag's picture button in the row along the top right, see HudIcons
--------------------------------------------------------------------------------
local openHolder, openBtn = HudIcons.Button(gui, "OpenInventoryBtn", Color3.fromHex("35D0FF"), "กระเป๋า")
HudIcons.Draw(openBtn, "Bag")
LobbyShow.Juice(openBtn)
HudIcons.OnResize(function()
	HudIcons.PlaceTop(openHolder, "Bag")
end)

--------------------------------------------------------------------------------
-- 2. Inventory Modal (Cel-Shaded Dark Theme)
--------------------------------------------------------------------------------
local dim = Instance.new("TextButton")
dim.Name = "InventoryModalBackdrop"
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 0.42
dim.Text = ""
dim.AutoButtonColor = false
dim.Visible = false
dim.Parent = gui

local modal = Instance.new("Frame")
modal.Name = "InventoryModal"
modal.AnchorPoint = Vector2.new(0.5, 0.5)
modal.Position = UDim2.fromScale(0.5, 0.5)
modal.Size = UDim2.fromOffset(MODAL_W, MODAL_H)
modal.BackgroundColor3 = INK
modal.BackgroundTransparency = 0.04
modal.Active = true
modal.Parent = dim
corner(modal, 18)
stroke(modal, GOLD, 2.5, 0.1)

-- Responsive UIScale matching ShopUI
local modalScale = Instance.new("UIScale")
modalScale.Parent = modal
local function fitModal()
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	modalScale.Scale = math.clamp(math.min(vp.X * 0.94 / MODAL_W, vp.Y * 0.9 / MODAL_H), 0.52, 1.15)
end
if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitModal)
end
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if Workspace.CurrentCamera then
		Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitModal)
		fitModal()
	end
end)
fitModal()

-- Header Title
local titleLbl = Instance.new("TextLabel")
titleLbl.Name = "Title"
titleLbl.BackgroundTransparency = 1
titleLbl.Position = UDim2.fromOffset(22, 14)
titleLbl.Size = UDim2.fromOffset(240, 34)
titleLbl.Font = Enum.Font.GothamBlack
titleLbl.Text = "กระเป๋าเก็บของ"
titleLbl.TextColor3 = GOLD
titleLbl.TextSize = 22
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.Parent = modal

-- Summary Header (right side of title bar, left of close button)
local summaryLbl = Instance.new("TextLabel")
summaryLbl.Name = "Summary"
summaryLbl.BackgroundTransparency = 1
summaryLbl.AnchorPoint = Vector2.new(1, 0)
summaryLbl.Position = UDim2.new(1, -62, 0, 18)
summaryLbl.Size = UDim2.fromOffset(320, 26)
summaryLbl.Font = Enum.Font.GothamBold
summaryLbl.Text = ""
summaryLbl.TextColor3 = CYAN
summaryLbl.TextSize = 15
summaryLbl.TextXAlignment = Enum.TextXAlignment.Right
summaryLbl.Parent = modal

-- Close Button
local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseBtn"
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.Position = UDim2.new(1, -14, 0, 14)
closeBtn.Size = UDim2.fromOffset(36, 36)
closeBtn.BackgroundColor3 = CARD
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.Text = "X"
closeBtn.TextColor3 = WHITE
closeBtn.TextSize = 16
closeBtn.AutoButtonColor = false
closeBtn.Parent = modal
corner(closeBtn, 10)
stroke(closeBtn, EDGE, 1.5, 0.2)

-- Footer Notice
local noticeLbl = Instance.new("TextLabel")
noticeLbl.Name = "Notice"
noticeLbl.BackgroundTransparency = 1
noticeLbl.AnchorPoint = Vector2.new(0.5, 1)
noticeLbl.Position = UDim2.new(0.5, 0, 1, -10)
noticeLbl.Size = UDim2.new(1, -40, 0, 22)
noticeLbl.Font = Enum.Font.GothamBold
noticeLbl.Text = ""
noticeLbl.TextColor3 = GOLD
noticeLbl.TextSize = 13
noticeLbl.Parent = modal

-- Tabs Row
local function makeTabBtn(name: string, labelText: string, x: number, width: number): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Position = UDim2.fromOffset(x, 58)
	btn.Size = UDim2.fromOffset(width, 34)
	btn.BackgroundColor3 = CARD
	btn.Font = Enum.Font.GothamBlack
	btn.Text = labelText
	btn.TextColor3 = MUTED
	btn.TextSize = 15
	btn.AutoButtonColor = false
	btn.Parent = modal
	corner(btn, 10)
	return btn
end

local tabHeroes = makeTabBtn("TabHeroes", "ฮีโร่ของฉัน", 22, 152)
local tabStyles = makeTabBtn("TabStyles", "พลังบอล", 184, 136)
local tabPasses = makeTabBtn("TabPasses", "พาส & สถิติ", 330, 152)

-- Scrollable Content Container
local content = Instance.new("ScrollingFrame")
content.Name = "Content"
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.Position = UDim2.fromOffset(20, 102)
content.Size = UDim2.new(1, -40, 1, -138)
content.CanvasSize = UDim2.new()
content.AutomaticCanvasSize = Enum.AutomaticSize.Y
content.ScrollBarThickness = 5
content.ScrollBarImageColor3 = EDGE
content.Parent = modal

local function syncVisibleThumbs()
	if not dim.Visible then
		clearVirtualThumbs()
		return
	end
	local viewTop = content.CanvasPosition.Y
	local viewBottom = viewTop + CONTENT_VIEW_H
	-- First unmount any cards scrolled out of view to free GPU ViewportFrame slots immediately
	for _, vt in ipairs(virtualThumbs) do
		local inView = vt.bottom >= (viewTop - 20) and vt.top <= (viewBottom + 20)
		if not inView and vt.mounted then
			vt.mounted = false
			if vt.box.Parent then
				vt.box:ClearAllChildren()
			end
		end
	end
	-- Collect visible unmounted cards and stagger mounting 1 per RenderStepped frame
	-- so we never exceed Roblox's per-frame ViewportFrame rasterization budget.
	local toMount: { VirtualThumb } = {}
	for _, vt in ipairs(virtualThumbs) do
		local inView = vt.bottom >= (viewTop - 20) and vt.top <= (viewBottom + 20)
		if inView and not vt.mounted and vt.box.Parent then
			table.insert(toMount, vt)
		end
	end
	if #toMount == 0 then
		return
	end
	thumbMountGen += 1
	local gen = thumbMountGen
	task.spawn(function()
		for i, vt in ipairs(toMount) do
			if i > 1 then
				RunService.RenderStepped:Wait()
			end
			if gen ~= thumbMountGen or not dim.Visible then
				return
			end
			if not vt.mounted and vt.box.Parent then
				vt.mounted = true
				if vt.kind == "Hero" then
					safeThumbHero(vt.box, vt.id)
				else
					safeThumbOrb(vt.box, vt.id)
				end
			end
		end
	end)
end

content:GetPropertyChangedSignal("CanvasPosition"):Connect(syncVisibleThumbs)

local function clearContent()
	thumbMountGen += 1
	table.clear(virtualThumbs)
	for _, child in content:GetChildren() do
		child:Destroy()
	end
	content.CanvasPosition = Vector2.zero
end

local function setNotice(text: string, color: Color3?)
	noticeLbl.Text = text
	noticeLbl.TextColor3 = color or GOLD
end

--------------------------------------------------------------------------------
-- Tab 1: ฮีโร่ของฉัน (My Heroes)
--------------------------------------------------------------------------------
local function renderHeroesTab()
	local totalHeroes = #GameConfig.Heroes
	local ownedCount = #profile.UnlockedHeroes
	summaryLbl.Text = string.format("สะสมแล้ว %d / %d ตัว", ownedCount, totalHeroes)

	if ownedCount == 0 then
		local empty = Instance.new("TextLabel")
		empty.Name = "EmptyState"
		empty.BackgroundTransparency = 1
		empty.Size = UDim2.new(1, 0, 0, 120)
		empty.Font = Enum.Font.GothamBold
		empty.Text = "ยังไม่มีฮีโร่ในกระเป๋า — ไปสุ่มที่แท่นกาชาในล็อบบี้ได้เลย!"
		empty.TextColor3 = MUTED
		empty.TextSize = 16
		empty.TextWrapped = true
		empty.Parent = content
		return
	end

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(170, 218)
	grid.CellPadding = UDim2.fromOffset(10, 12)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = content

	-- Sort highest rarity first, then awakening level descending, then name
	local sortedIds = table.clone(profile.UnlockedHeroes)
	table.sort(sortedIds, function(a: string, b: string): boolean
		local ha = GameConfig.HeroById[a]
		local hb = GameConfig.HeroById[b]
		local ra = ha and (RARITY_RANK[ha.Rarity] or 0) or 0
		local rb = hb and (RARITY_RANK[hb.Rarity] or 0) or 0
		if ra ~= rb then
			return ra > rb
		end
		local aa = profile.Awaken[a] or 0
		local ab = profile.Awaken[b] or 0
		if aa ~= ab then
			return aa > ab
		end
		local na = ha and ha.Name or a
		local nb = hb and hb.Name or b
		return na < nb
	end)

	local renderedIndex = 0
	for i, heroId in ipairs(sortedIds) do
		local hero = GameConfig.HeroById[heroId]
		if not hero then
			continue
		end
		renderedIndex += 1
		local rarityColor = RARITY_COLORS[hero.Rarity] or MUTED
		local isEquipped = profile.EquippedHero == heroId
		local awakenLv = profile.Awaken[heroId] or 0
		local dupes = profile.Dupes[heroId] or 0

		local card = Instance.new("Frame")
		card.Name = "Hero_" .. heroId
		card.LayoutOrder = i
		card.BackgroundColor3 = CARD:Lerp(rarityColor, 0.14)
		card.Parent = content
		corner(card, 12)
		local cardStroke = stroke(card, isEquipped and GREEN or rarityColor, isEquipped and 2.5 or 1.8, isEquipped and 0 or 0.12)
		if not isEquipped and hero.Rarity == "Prism" then
			pcall(function()
				LobbyShow.Rarity(cardStroke, hero.Rarity, "Color")
			end)
		end

		-- Rarity badge (top-left)
		local rarityBadge = Instance.new("TextLabel")
		rarityBadge.Name = "RarityBadge"
		rarityBadge.Position = UDim2.fromOffset(8, 8)
		rarityBadge.Size = UDim2.fromOffset(72, 20)
		rarityBadge.BackgroundColor3 = rarityColor
		rarityBadge.Font = Enum.Font.GothamBlack
		rarityBadge.Text = hero.Rarity
		rarityBadge.TextColor3 = INK
		rarityBadge.TextSize = 10
		rarityBadge.Parent = card
		corner(rarityBadge, 6)

		-- Awakening level badge (top-right)
		local awakenBadge = Instance.new("TextLabel")
		awakenBadge.Name = "AwakenBadge"
		awakenBadge.AnchorPoint = Vector2.new(1, 0)
		awakenBadge.Position = UDim2.new(1, -8, 0, 8)
		awakenBadge.Size = UDim2.fromOffset(38, 20)
		awakenBadge.BackgroundColor3 = awakenLv >= 6 and PURPLE or awakenLv > 0 and GOLD or CARD_DARK
		awakenBadge.Font = Enum.Font.GothamBlack
		awakenBadge.Text = "A" .. tostring(awakenLv)
		awakenBadge.TextColor3 = awakenLv >= 6 and WHITE or awakenLv > 0 and INK or MUTED
		awakenBadge.TextSize = 11
		awakenBadge.Parent = card
		corner(awakenBadge, 6)

		-- 3D Thumbnail (virtualized: only mounted when scrolled into view)
		local thumbBox = Instance.new("Frame")
		thumbBox.Name = "Thumb"
		thumbBox.AnchorPoint = Vector2.new(0.5, 0)
		thumbBox.Position = UDim2.new(0.5, 0, 0, 26)
		thumbBox.Size = UDim2.fromOffset(92, 92)
		thumbBox.BackgroundTransparency = 1
		thumbBox.Parent = card
		local rowIdx = math.floor((renderedIndex - 1) / 4)
		local cardTop = rowIdx * (218 + 12)
		table.insert(virtualThumbs, {
			box = thumbBox,
			kind = "Hero",
			id = heroId,
			top = cardTop,
			bottom = cardTop + 218,
			mounted = false,
		})

		-- Hero Name
		local nameLbl = Instance.new("TextLabel")
		nameLbl.Name = "HeroName"
		nameLbl.BackgroundTransparency = 1
		nameLbl.Position = UDim2.fromOffset(8, 120)
		nameLbl.Size = UDim2.new(1, -16, 0, 20)
		nameLbl.Font = Enum.Font.GothamBlack
		nameLbl.Text = hero.Name
		nameLbl.TextColor3 = WHITE
		nameLbl.TextSize = 13
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nameLbl.Parent = card

		-- Dupes + Equipped status row
		local infoRow = Instance.new("Frame")
		infoRow.Name = "InfoRow"
		infoRow.BackgroundTransparency = 1
		infoRow.Position = UDim2.fromOffset(8, 144)
		infoRow.Size = UDim2.new(1, -16, 0, 20)
		infoRow.Parent = card

		local dupeLbl = Instance.new("TextLabel")
		dupeLbl.Name = "Dupes"
		dupeLbl.BackgroundTransparency = 1
		dupeLbl.Size = UDim2.new(0.55, 0, 1, 0)
		dupeLbl.Font = Enum.Font.GothamBold
		dupeLbl.Text = string.format("ซ้ำ x%d", dupes)
		dupeLbl.TextColor3 = dupes > 0 and GOLD or MUTED
		dupeLbl.TextSize = 12
		dupeLbl.TextXAlignment = Enum.TextXAlignment.Left
		dupeLbl.Parent = infoRow

		if isEquipped then
			local eqBadge = Instance.new("TextLabel")
			eqBadge.Name = "EquippedBadge"
			eqBadge.AnchorPoint = Vector2.new(1, 0.5)
			eqBadge.Position = UDim2.new(1, 0, 0.5, 0)
			eqBadge.Size = UDim2.fromOffset(56, 18)
			eqBadge.BackgroundColor3 = GREEN
			eqBadge.Font = Enum.Font.GothamBlack
			eqBadge.Text = "ใช้อยู่"
			eqBadge.TextColor3 = INK
			eqBadge.TextSize = 10
			eqBadge.Parent = infoRow
			corner(eqBadge, 6)
		end

		-- Action Button
		local equipBtn = Instance.new("TextButton")
		equipBtn.Name = "EquipBtn"
		equipBtn.AnchorPoint = Vector2.new(0.5, 1)
		equipBtn.Position = UDim2.new(0.5, 0, 1, -10)
		equipBtn.Size = UDim2.new(1, -16, 0, 32)
		equipBtn.BackgroundColor3 = isEquipped and GREEN or GOLD
		equipBtn.Font = Enum.Font.GothamBlack
		equipBtn.Text = isEquipped and "ใช้อยู่" or "เลือกใช้"
		equipBtn.TextColor3 = INK
		equipBtn.TextSize = 14
		equipBtn.AutoButtonColor = false
		equipBtn.Active = not isEquipped
		equipBtn.Parent = card
		corner(equipBtn, 8)

		if not isEquipped then
			equipBtn.Activated:Connect(function()
				if isEquipping then
					return
				end
				isEquipping = true
				setNotice("กำลังเปลี่ยนฮีโร่...", MUTED)
				local ok, res = pcall(function()
					return EquipHero:InvokeServer(heroId)
				end)
				isEquipping = false
				if ok and type(res) == "table" then
					local updatedProfile = res.Profile or res.profile
					if updatedProfile then
						applyProfile(updatedProfile)
						LobbyShow.Profile = updatedProfile
						LobbyShow.ProfileChanged:Fire(updatedProfile)
					end
					if res.Success then
						profile.EquippedHero = heroId
						setNotice("เลือกใช้ " .. hero.Name .. " แล้ว!", GREEN)
					else
						setNotice(tostring(res.Message or "เปลี่ยนฮีโร่ไม่สำเร็จ"), RED)
					end
				else
					setNotice("ต่อเซิร์ฟเวอร์ไม่ได้ ลองใหม่อีกครั้ง", RED)
				end
				render()
			end)
		end
	end
end

--------------------------------------------------------------------------------
-- Tab 2: พลังบอล (Ball Styles)
--------------------------------------------------------------------------------
local function renderStylesTab()
	local totalStyles = #GameConfig.GachaPool.BallStyles
	local ownedCount = #profile.UnlockedStyles
	summaryLbl.Text = string.format("ปลดล็อกแล้ว %d / %d แบบ", ownedCount, totalStyles)

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(228, 168)
	grid.CellPadding = UDim2.fromOffset(10, 12)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = content

	local sortedIds = table.clone(profile.UnlockedStyles)
	table.sort(sortedIds, function(a: string, b: string): boolean
		local sa = GameConfig.GachaPool.ById[a]
		local sb = GameConfig.GachaPool.ById[b]
		local ra = sa and (RARITY_RANK[sa.Rarity] or 0) or 0
		local rb = sb and (RARITY_RANK[sb.Rarity] or 0) or 0
		if ra ~= rb then
			return ra > rb
		end
		local na = sa and sa.Name or a
		local nb = sb and sb.Name or b
		return na < nb
	end)

	local renderedIndex = 0
	for i, styleId in ipairs(sortedIds) do
		local style = GameConfig.GachaPool.ById[styleId]
		if not style then
			continue
		end
		renderedIndex += 1
		local rarityColor = RARITY_COLORS[style.Rarity] or style.Color or CYAN
		local isEquipped = profile.EquippedStyle == styleId

		local card = Instance.new("Frame")
		card.Name = "Style_" .. styleId
		card.LayoutOrder = i
		card.BackgroundColor3 = CARD:Lerp(rarityColor, 0.14)
		card.Parent = content
		corner(card, 12)
		stroke(card, isEquipped and GREEN or rarityColor, isEquipped and 2.5 or 1.8, isEquipped and 0 or 0.14)

		-- 3D Orb Thumbnail (virtualized: only mounted when scrolled into view)
		local orbBox = Instance.new("Frame")
		orbBox.Name = "OrbThumb"
		orbBox.Position = UDim2.fromOffset(10, 10)
		orbBox.Size = UDim2.fromOffset(62, 62)
		orbBox.BackgroundColor3 = CARD_DARK
		orbBox.Parent = card
		corner(orbBox, 10)
		stroke(orbBox, rarityColor, 1.5, 0.35)
		local rowIdx = math.floor((renderedIndex - 1) / 3)
		local cardTop = rowIdx * (168 + 12)
		table.insert(virtualThumbs, {
			box = orbBox,
			kind = "Orb",
			id = styleId,
			top = cardTop,
			bottom = cardTop + 168,
			mounted = false,
		})

		-- Rarity Badge
		local rBadge = Instance.new("TextLabel")
		rBadge.Name = "RarityBadge"
		rBadge.Position = UDim2.fromOffset(80, 10)
		rBadge.Size = UDim2.fromOffset(68, 18)
		rBadge.BackgroundColor3 = rarityColor
		rBadge.Font = Enum.Font.GothamBlack
		rBadge.Text = style.Rarity
		rBadge.TextColor3 = INK
		rBadge.TextSize = 10
		rBadge.Parent = card
		corner(rBadge, 6)

		-- Equipped Badge (top-right)
		if isEquipped then
			local eqBadge = Instance.new("TextLabel")
			eqBadge.Name = "EquippedBadge"
			eqBadge.AnchorPoint = Vector2.new(1, 0)
			eqBadge.Position = UDim2.new(1, -8, 0, 10)
			eqBadge.Size = UDim2.fromOffset(54, 18)
			eqBadge.BackgroundColor3 = GREEN
			eqBadge.Font = Enum.Font.GothamBlack
			eqBadge.Text = "ใช้อยู่"
			eqBadge.TextColor3 = INK
			eqBadge.TextSize = 10
			eqBadge.Parent = card
			corner(eqBadge, 6)
		end

		-- Style Name
		local nameLbl = Instance.new("TextLabel")
		nameLbl.Name = "StyleName"
		nameLbl.BackgroundTransparency = 1
		nameLbl.Position = UDim2.fromOffset(80, 32)
		nameLbl.Size = UDim2.new(1, -88, 0, 38)
		nameLbl.Font = Enum.Font.GothamBlack
		nameLbl.Text = style.Name
		nameLbl.TextColor3 = WHITE
		nameLbl.TextSize = 14
		nameLbl.TextWrapped = true
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextYAlignment = Enum.TextYAlignment.Top
		nameLbl.Parent = card

		-- Bonus Text
		local bonusLbl = Instance.new("TextLabel")
		bonusLbl.Name = "BonusText"
		bonusLbl.BackgroundTransparency = 1
		bonusLbl.Position = UDim2.fromOffset(10, 78)
		bonusLbl.Size = UDim2.new(1, -20, 0, 38)
		bonusLbl.Font = Enum.Font.GothamBold
		bonusLbl.Text = style.BonusText or ""
		bonusLbl.TextColor3 = MUTED
		bonusLbl.TextSize = 11
		bonusLbl.TextWrapped = true
		bonusLbl.TextXAlignment = Enum.TextXAlignment.Left
		bonusLbl.TextYAlignment = Enum.TextYAlignment.Top
		bonusLbl.Parent = card

		-- Equip Button
		local equipBtn = Instance.new("TextButton")
		equipBtn.Name = "EquipBtn"
		equipBtn.AnchorPoint = Vector2.new(0.5, 1)
		equipBtn.Position = UDim2.new(0.5, 0, 1, -10)
		equipBtn.Size = UDim2.new(1, -20, 0, 32)
		equipBtn.BackgroundColor3 = isEquipped and GREEN or GOLD
		equipBtn.Font = Enum.Font.GothamBlack
		equipBtn.Text = isEquipped and "ใช้อยู่" or "เลือกใช้"
		equipBtn.TextColor3 = INK
		equipBtn.TextSize = 14
		equipBtn.AutoButtonColor = false
		equipBtn.Active = not isEquipped
		equipBtn.Parent = card
		corner(equipBtn, 8)

		if not isEquipped then
			equipBtn.Activated:Connect(function()
				if isEquipping then
					return
				end
				isEquipping = true
				setNotice("กำลังเปลี่ยนพลังบอล...", MUTED)
				local ok, res = pcall(function()
					return EquipBallStyle:InvokeServer(styleId)
				end)
				isEquipping = false
				if ok and type(res) == "table" then
					local updatedProfile = res.Profile or res.profile
					if updatedProfile then
						applyProfile(updatedProfile)
						LobbyShow.Profile = updatedProfile
						LobbyShow.ProfileChanged:Fire(updatedProfile)
					end
					if res.Success then
						profile.EquippedStyle = styleId
						setNotice("เลือกใช้ " .. style.Name .. " แล้ว!", GREEN)
					else
						setNotice(tostring(res.Message or "เปลี่ยนพลังบอลไม่สำเร็จ"), RED)
					end
				else
					setNotice("ต่อเซิร์ฟเวอร์ไม่ได้ ลองใหม่อีกครั้ง", RED)
				end
				render()
			end)
		end
	end
end

--------------------------------------------------------------------------------
-- Tab 3: พาส & สถิติ (Passes & Stats)
--------------------------------------------------------------------------------
local function openShopPasses()
	dim.Visible = false
	local openShopEv = player:FindFirstChild("OpenShopEvent")
	if openShopEv and openShopEv:IsA("BindableEvent") then
		openShopEv:Fire("Passes", "")
	else
		-- Fallback: re-open inventory with a helpful message if ShopUI's event isn't ready
		dim.Visible = true
		setNotice("กดปุ่ม 'ร้านค้า' ด้านขวาบนเพื่อดูเกมพาสทั้งหมด", GOLD)
	end
end

local function renderPassesAndStatsTab()
	-- Count active passes (the Game Passes + 1 Monthly Hero Pass)
	local totalPasses = #ShopConfig.GamePasses + (ShopConfig.Subscription and 1 or 0)
	local activePasses = 0
	for _, p in ipairs(ShopConfig.GamePasses) do
		if player:GetAttribute("Pass_" .. p.Id) == true then
			activePasses += 1
		end
	end
	if ShopConfig.Subscription and player:GetAttribute("Sub_" .. ShopConfig.Subscription.Id) == true then
		activePasses += 1
	end
	summaryLbl.Text = string.format("พาสที่เปิดใช้งาน %d / %d", activePasses, totalPasses)

	local listLayout = Instance.new("UIListLayout")
	listLayout.FillDirection = Enum.FillDirection.Vertical
	listLayout.Padding = UDim.new(0, 12)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = content

	-- Section 1: Player Stats
	local statsHeader = Instance.new("TextLabel")
	statsHeader.Name = "StatsHeader"
	statsHeader.LayoutOrder = 1
	statsHeader.BackgroundTransparency = 1
	statsHeader.Size = UDim2.new(1, -8, 0, 22)
	statsHeader.Font = Enum.Font.GothamBlack
	statsHeader.Text = "สถิติและทรัพยากรของฉัน"
	statsHeader.TextColor3 = GOLD
	statsHeader.TextSize = 15
	statsHeader.TextXAlignment = Enum.TextXAlignment.Left
	statsHeader.Parent = content

	local statsGridFrame = Instance.new("Frame")
	statsGridFrame.Name = "StatsGrid"
	statsGridFrame.LayoutOrder = 2
	statsGridFrame.BackgroundTransparency = 1
	statsGridFrame.Size = UDim2.new(1, -8, 0, 136)
	statsGridFrame.Parent = content

	local statsGrid = Instance.new("UIGridLayout")
	statsGrid.CellSize = UDim2.fromOffset(226, 62)
	statsGrid.CellPadding = UDim2.fromOffset(10, 10)
	statsGrid.SortOrder = Enum.SortOrder.LayoutOrder
	statsGrid.Parent = statsGridFrame

	local dailyEarned = profile.Daily and profile.Daily.Earned or 0
	local bestSolo = math.max(profile.Best.Solo, tonumber(player:GetAttribute("BestSolo")) or 0)
	local bestTeam = math.max(profile.Best.Team, tonumber(player:GetAttribute("BestTeam")) or 0)

	local statEntries = {
		{ Label = "เหรียญที่มี", Value = formatNumber(profile.Coins) .. " C", Color = GOLD },
		{ Label = "ฮีโร่ที่สะสม", Value = string.format("%d / %d ตัว", #profile.UnlockedHeroes, #GameConfig.Heroes), Color = CYAN },
		{ Label = "ด่านที่ผ่านสูงสุด", Value = profile.Cleared > 0 and ("LV" .. tostring(profile.Cleared)) or "ยังไม่ผ่าน", Color = GREEN },
		{ Label = "คะแนนสูงสุด (เดี่ยว)", Value = formatNumber(bestSolo), Color = WHITE },
		{ Label = "คะแนนสูงสุด (ทีม)", Value = formatNumber(bestTeam), Color = WHITE },
		{ Label = "เศษปลุกพลัง / เงินวันนี้", Value = string.format("%s เศษ · %d/%d", formatNumber(profile.Shards), dailyEarned, Daily.MATCH_CAP), Color = PURPLE },
	}

	for idx, entry in ipairs(statEntries) do
		local tile = Instance.new("Frame")
		tile.Name = "Stat_" .. idx
		tile.LayoutOrder = idx
		tile.BackgroundColor3 = CARD
		tile.Parent = statsGridFrame
		corner(tile, 10)
		stroke(tile, EDGE, 1.5, 0.35)

		local lbl = Instance.new("TextLabel")
		lbl.BackgroundTransparency = 1
		lbl.Position = UDim2.fromOffset(12, 8)
		lbl.Size = UDim2.new(1, -24, 0, 18)
		lbl.Font = Enum.Font.GothamBold
		lbl.Text = entry.Label
		lbl.TextColor3 = MUTED
		lbl.TextSize = 12
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Parent = tile

		local val = Instance.new("TextLabel")
		val.BackgroundTransparency = 1
		val.Position = UDim2.fromOffset(12, 28)
		val.Size = UDim2.new(1, -24, 0, 26)
		val.Font = Enum.Font.GothamBlack
		val.Text = entry.Value
		val.TextColor3 = entry.Color
		val.TextSize = 16
		val.TextXAlignment = Enum.TextXAlignment.Left
		val.TextTruncate = Enum.TextTruncate.AtEnd
		val.Parent = tile
	end

	-- Section 2: Game Passes + Monthly Hero Pass
	local passesHeader = Instance.new("TextLabel")
	passesHeader.Name = "PassesHeader"
	passesHeader.LayoutOrder = 3
	passesHeader.BackgroundTransparency = 1
	passesHeader.Size = UDim2.new(1, -8, 0, 24)
	passesHeader.Font = Enum.Font.GothamBlack
	passesHeader.Text = "เกมพาส & สมาชิกรายเดือน"
	passesHeader.TextColor3 = GOLD
	passesHeader.TextSize = 15
	passesHeader.TextXAlignment = Enum.TextXAlignment.Left
	passesHeader.Parent = content

	local function addPassRow(order: number, id: string, name: string, desc: string, accentColor: Color3, owned: boolean, badgeText: string?)
		local row = Instance.new("Frame")
		row.Name = "PassRow_" .. id
		row.LayoutOrder = order
		row.Size = UDim2.new(1, -8, 0, 64)
		row.BackgroundColor3 = CARD:Lerp(accentColor, 0.14)
		row.Parent = content
		corner(row, 12)
		stroke(row, owned and GREEN or accentColor, owned and 2 or 1.5, owned and 0.15 or 0.3)

		local bar = Instance.new("Frame")
		bar.BorderSizePixel = 0
		bar.Position = UDim2.fromOffset(10, 12)
		bar.Size = UDim2.fromOffset(5, 40)
		bar.BackgroundColor3 = accentColor
		bar.Parent = row
		corner(bar, 3)

		local titleText = badgeText and string.format("%s  [%s]", name, badgeText) or name
		local nameLbl = Instance.new("TextLabel")
		nameLbl.BackgroundTransparency = 1
		nameLbl.Position = UDim2.fromOffset(24, 8)
		nameLbl.Size = UDim2.new(1, -210, 0, 22)
		nameLbl.Font = Enum.Font.GothamBlack
		nameLbl.Text = titleText
		nameLbl.TextColor3 = WHITE
		nameLbl.TextSize = 15
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nameLbl.Parent = row

		local descLbl = Instance.new("TextLabel")
		descLbl.BackgroundTransparency = 1
		descLbl.Position = UDim2.fromOffset(24, 30)
		descLbl.Size = UDim2.new(1, -210, 0, 28)
		descLbl.Font = Enum.Font.GothamBold
		descLbl.Text = desc
		descLbl.TextColor3 = MUTED
		descLbl.TextSize = 11
		descLbl.TextWrapped = true
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.TextYAlignment = Enum.TextYAlignment.Top
		descLbl.Parent = row

		if owned then
			local activePill = Instance.new("TextLabel")
			activePill.Name = "ActiveStatus"
			activePill.AnchorPoint = Vector2.new(1, 0.5)
			activePill.Position = UDim2.new(1, -12, 0.5, 0)
			activePill.Size = UDim2.fromOffset(116, 32)
			activePill.BackgroundColor3 = GREEN
			activePill.Font = Enum.Font.GothamBlack
			activePill.Text = "เปิดใช้งาน"
			activePill.TextColor3 = INK
			activePill.TextSize = 13
			activePill.Parent = row
			corner(activePill, 8)
		else
			local notOwnedLbl = Instance.new("TextLabel")
			notOwnedLbl.Name = "NotOwnedLabel"
			notOwnedLbl.BackgroundTransparency = 1
			notOwnedLbl.AnchorPoint = Vector2.new(1, 0.5)
			notOwnedLbl.Position = UDim2.new(1, -112, 0.5, 0)
			notOwnedLbl.Size = UDim2.fromOffset(66, 24)
			notOwnedLbl.Font = Enum.Font.GothamBold
			notOwnedLbl.Text = "ยังไม่มี"
			notOwnedLbl.TextColor3 = MUTED
			notOwnedLbl.TextSize = 12
			notOwnedLbl.TextXAlignment = Enum.TextXAlignment.Right
			notOwnedLbl.Parent = row

			local goShopBtn = Instance.new("TextButton")
			goShopBtn.Name = "GoShopBtn"
			goShopBtn.AnchorPoint = Vector2.new(1, 0.5)
			goShopBtn.Position = UDim2.new(1, -12, 0.5, 0)
			goShopBtn.Size = UDim2.fromOffset(92, 32)
			goShopBtn.BackgroundColor3 = GOLD
			goShopBtn.Font = Enum.Font.GothamBlack
			goShopBtn.Text = "ไปร้านค้า"
			goShopBtn.TextColor3 = INK
			goShopBtn.TextSize = 13
			goShopBtn.AutoButtonColor = false
			goShopBtn.Parent = row
			corner(goShopBtn, 8)

			goShopBtn.Activated:Connect(openShopPasses)
		end
	end

	local nextOrder = 4
	for _, p in ipairs(ShopConfig.GamePasses) do
		local owned = player:GetAttribute("Pass_" .. p.Id) == true
		if p.PaidRandom and not owned and player:GetAttribute("PaidRandomRestricted") ~= false then
			continue -- not on sale for them, see ShopUI
		end
		local less = p.DescRestricted and player:GetAttribute("PaidRandomRestricted") ~= false
		addPassRow(nextOrder, p.Id, p.Name, less and p.DescRestricted or p.Desc, p.Color, owned, p.Badge)
		nextOrder += 1
	end

	local sub = ShopConfig.Subscription
	if sub then
		local subOwned = player:GetAttribute("Sub_" .. sub.Id) == true
		if not subOwned and player:GetAttribute("PaidRandomRestricted") ~= false then
			return
		end
		addPassRow(nextOrder, sub.Id, sub.Name, sub.Desc, sub.Color, subOwned, "รายเดือน")
	end
end

--------------------------------------------------------------------------------
-- Master Render & Event Wiring
--------------------------------------------------------------------------------
render = function()
	tabHeroes.BackgroundColor3 = activeTab == "Heroes" and WHITE or CARD
	tabHeroes.TextColor3 = activeTab == "Heroes" and INK or MUTED
	tabStyles.BackgroundColor3 = activeTab == "Styles" and WHITE or CARD
	tabStyles.TextColor3 = activeTab == "Styles" and INK or MUTED
	tabPasses.BackgroundColor3 = activeTab == "Passes" and WHITE or CARD
	tabPasses.TextColor3 = activeTab == "Passes" and INK or MUTED

	clearContent()
	if activeTab == "Heroes" then
		renderHeroesTab()
		syncVisibleThumbs()
	elseif activeTab == "Styles" then
		renderStylesTab()
		syncVisibleThumbs()
	else
		renderPassesAndStatsTab()
	end
end

openBtn.Activated:Connect(function()
	setNotice("")
	if LobbyShow.Profile then
		applyProfile(LobbyShow.Profile)
	end
	dim.Visible = true
	render()
	fetchProfileAsync(true)
end)

closeBtn.Activated:Connect(function()
	dim.Visible = false
	clearVirtualThumbs()
end)

dim.Activated:Connect(function()
	dim.Visible = false
	clearVirtualThumbs()
end)

tabHeroes.Activated:Connect(function()
	if activeTab ~= "Heroes" then
		activeTab = "Heroes"
		setNotice("")
		render()
	end
end)

tabStyles.Activated:Connect(function()
	if activeTab ~= "Styles" then
		activeTab = "Styles"
		setNotice("")
		render()
	end
end)

tabPasses.Activated:Connect(function()
	if activeTab ~= "Passes" then
		activeTab = "Passes"
		setNotice("")
		render()
	end
end)

--------------------------------------------------------------------------------
-- 3. Live Sync (ProfileChanged, AttributeChanged, GameStateUpdate)
--------------------------------------------------------------------------------
if LobbyShow.Profile then
	applyProfile(LobbyShow.Profile)
end

LobbyShow.ProfileChanged.Event:Connect(function(updated: any)
	applyProfile(updated)
	if dim.Visible then
		render()
	end
end)

player.AttributeChanged:Connect(function(attrName: string)
	if attrName == "Hero" then
		local h = player:GetAttribute("Hero")
		if type(h) == "string" and GameConfig.HeroById[h] then
			profile.EquippedHero = h
		end
	elseif attrName == "Style" then
		local s = player:GetAttribute("Style")
		if type(s) == "string" and GameConfig.GachaPool.ById[s] then
			profile.EquippedStyle = s
		end
	end

	if dim.Visible then
		if string.sub(attrName, 1, 5) == "Pass_"
			or string.sub(attrName, 1, 4) == "Sub_"
			or attrName == "Hero"
			or attrName == "Style"
			or attrName == "BestSolo"
			or attrName == "BestTeam"
		then
			render()
		end
	end
end)

local lastState: any = nil -- the lobby repeats its state many times a second; a fetch each time used up the limit for every screen
local function showOpen() -- with the rest of the lobby: not during a match, its result, or a scene such as the summon
	openHolder.Visible = (lastState == "Lobby" or lastState == "Queue" or lastState == nil) and not LobbyShow.Active
end
LobbyShow.Changed.Event:Connect(showOpen)
GameStateUpdate.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local state = payload.State or payload.state
	local inMatch = state == "Playing"
	local changed = state ~= lastState
	lastState = state
	showOpen()
	if inMatch then
		dim.Visible = false
		clearVirtualThumbs()
	elseif changed and (state == "Lobby" or state == "Victory" or state == "Defeat") then
		fetchProfileAsync(dim.Visible)
	end
end)

-- Initial background profile fetch so cache is warm before first click
fetchProfileAsync(false)
