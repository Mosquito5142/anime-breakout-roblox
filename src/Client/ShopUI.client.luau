--!strict
-- ShopUI.client.luau
-- Clean cel-shaded Lobby Shop UI for Game Passes, Subscriptions & Coin Packs (reads directly from Shared/ShopConfig).
-- Automatically hidden while in a match; prompts Roblox MarketplaceService when IDs > 0.
-- Exposes BindableEvent `OpenShopEvent` on LocalPlayer for cross-UI triggers (e.g. Gacha insufficient coins).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local ShopConfig = require(Shared:WaitForChild("ShopConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local HudIcons = require(script.Parent:WaitForChild("HudIcons"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow")) :: any

local Thumb: any = nil
do
	local mod = script.Parent and script.Parent:FindFirstChild("Thumb")
	if mod and mod:IsA("ModuleScript") then
		local ok, res = pcall(require, mod)
		if ok then
			Thumb = res
		end
	end
end

local INK = Color3.fromRGB(18, 13, 28)
local CARD = Color3.fromRGB(34, 27, 50)
local EDGE = Color3.fromRGB(94, 82, 124)
local GOLD = Color3.fromRGB(255, 208, 66)
local WHITE = Color3.fromRGB(245, 248, 255)
local MUTED = Color3.fromRGB(172, 180, 206)
local GREEN = Color3.fromRGB(58, 224, 138)

local old = playerGui:FindFirstChild("AnimeBreakoutShop")
if old then
	old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "AnimeBreakoutShop"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 10 -- raised to 25 while ShopModal is open so OpenShopBtn stays behind other modals
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function corner(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end

local function stroke(p: Instance, col: Color3, thick: number, tr: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = thick
	s.Transparency = tr or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
	return s
end

-- Cross-UI contract: BindableEvent `OpenShopEvent` on LocalPlayer
local openShopEvent: BindableEvent
do
	local existing = player:FindFirstChild("OpenShopEvent")
	if existing and existing:IsA("BindableEvent") then
		openShopEvent = existing
	else
		local ev = Instance.new("BindableEvent")
		ev.Name = "OpenShopEvent"
		ev.Parent = player
		openShopEvent = ev
	end
end

-- Async MarketplaceService product info cache (IconImageAssetId + regional PriceInRobux)
type CachedInfo = {
	IconId: number?,
	Price: number?,
}
local infoCache: { [string]: CachedInfo } = {}
local infoPending: { [string]: { (CachedInfo) -> () } } = {}

local function fetchProductInfo(assetId: number, infoType: Enum.InfoType, onReady: (CachedInfo) -> ())
	if assetId <= 0 then
		return
	end
	local key = string.format("%s:%d", infoType.Name, assetId)
	local cached = infoCache[key]
	if cached then
		onReady(cached)
		return
	end
	local waiters = infoPending[key]
	if waiters then
		table.insert(waiters, onReady)
		return
	end
	infoPending[key] = { onReady }
	task.spawn(function()
		local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, assetId, infoType)
		local result: CachedInfo = {}
		if ok and type(info) == "table" then
			local iconId = tonumber(info.IconImageAssetId)
			if iconId and iconId > 0 then
				result.IconId = iconId
			end
			local price = tonumber(info.PriceInRobux)
			if price and price > 0 then
				result.Price = price
			end
		end
		infoCache[key] = result
		local cbs = infoPending[key]
		infoPending[key] = nil
		if cbs then
			for _, cb in ipairs(cbs) do
				cb(result)
			end
		end
	end)
end

-- Styled cel-shaded fallback badge data for every catalog item
type FallbackStyle = {
	Main: string,
	Sub: string,
	HeroId: string?,
	OrbId: string?,
}
local FALLBACK_STYLES: { [string]: FallbackStyle } = {
	HauntedSwordsman = { Main = "HR", Sub = "PRISM", HeroId = "HauntedSwordsman" },
	DoubleCoins = { Main = "2×", Sub = "COINS" },
	VIP = { Main = "VIP", Sub = "TAG" },
	AutoSummon = { Main = "AUTO", Sub = "ROLL" },
	MonthlyHeroPass = { Main = "HERO", Sub = "PASS" },
	StarterPack = { Main = "★", Sub = "START" },
	Coins1 = { Main = "750", Sub = "COINS" },
	Coins2 = { Main = "1.6K", Sub = "COINS" },
	Coins3 = { Main = "3.6K", Sub = "COINS" },
	Coins4 = { Main = "7.8K", Sub = "COINS" },
	Coins5 = { Main = "16.5K", Sub = "COINS" },
}

-- Builds a 64x64 cel-shaded product icon frame with fallback + async MarketplaceService image swap
local function buildIconBox(parent: Instance, itemId: string, themeColor: Color3, assetId: number?, infoType: Enum.InfoType?, onPrice: ((number) -> ())?): Frame
	local box = Instance.new("Frame")
	box.Name = "IconBox"
	box.Position = UDim2.fromOffset(10, 10)
	box.Size = UDim2.fromOffset(64, 64)
	box.BackgroundColor3 = INK:Lerp(themeColor, 0.24)
	box.BorderSizePixel = 0
	box.ClipsDescendants = true
	box.Parent = parent
	corner(box, 12)
	stroke(box, themeColor, 2, 0.12)

	-- Fallback container (hidden automatically once real Roblox icon loads)
	local fallback = Instance.new("Frame")
	fallback.Name = "Fallback"
	fallback.Size = UDim2.fromScale(1, 1)
	fallback.BackgroundTransparency = 1
	fallback.Parent = box

	local style = FALLBACK_STYLES[itemId] or { Main = "★", Sub = "SHOP" }
	local rendered3D = false
	if Thumb and style.HeroId then
		local ok = pcall(function()
			local disc = Instance.new("Frame")
			disc.AnchorPoint = Vector2.new(0.5, 0.5)
			disc.Position = UDim2.fromScale(0.5, 0.5)
			disc.Size = UDim2.fromScale(0.86, 0.86)
			disc.BackgroundColor3 = INK:Lerp(themeColor, 0.42)
			disc.BorderSizePixel = 0
			disc.Parent = fallback
			corner(disc, 999)
			local vf = Thumb.Face(fallback, style.HeroId)
			vf.ZIndex = 2
		end)
		rendered3D = ok
	elseif Thumb and style.OrbId then
		local ok = pcall(function()
			local disc = Instance.new("Frame")
			disc.AnchorPoint = Vector2.new(0.5, 0.5)
			disc.Position = UDim2.fromScale(0.5, 0.5)
			disc.Size = UDim2.fromScale(0.84, 0.84)
			disc.BackgroundColor3 = INK:Lerp(themeColor, 0.36)
			disc.BorderSizePixel = 0
			disc.Parent = fallback
			corner(disc, 999)
			local vf = Thumb.Orb(fallback, style.OrbId)
			vf.ZIndex = 2
		end)
		rendered3D = ok
	end

	if not rendered3D then
		-- Cel-shaded emblem: inner disc + top highlight band + bold monogram & sub-label
		local disc = Instance.new("Frame")
		disc.AnchorPoint = Vector2.new(0.5, 0.5)
		disc.Position = UDim2.fromScale(0.5, 0.46)
		disc.Size = UDim2.fromOffset(48, 48)
		disc.BackgroundColor3 = themeColor
		disc.BorderSizePixel = 0
		disc.Parent = fallback
		corner(disc, 999)
		stroke(disc, INK, 2, 0.15)

		local shine = Instance.new("Frame")
		shine.AnchorPoint = Vector2.new(0.5, 0)
		shine.Position = UDim2.new(0.5, 0, 0, 4)
		shine.Size = UDim2.fromOffset(30, 12)
		shine.BackgroundColor3 = WHITE
		shine.BackgroundTransparency = 0.65
		shine.BorderSizePixel = 0
		shine.Parent = disc
		corner(shine, 999)

		local mainLbl = Instance.new("TextLabel")
		mainLbl.BackgroundTransparency = 1
		mainLbl.AnchorPoint = Vector2.new(0.5, 0.5)
		mainLbl.Position = UDim2.fromScale(0.5, 0.5)
		mainLbl.Size = UDim2.new(1, -6, 0, 26)
		mainLbl.Font = Enum.Font.GothamBlack
		mainLbl.Text = style.Main
		mainLbl.TextColor3 = INK
		mainLbl.TextScaled = true
		mainLbl.ZIndex = 2
		mainLbl.Parent = disc
		local lim = Instance.new("UITextSizeConstraint")
		lim.MaxTextSize = 20
		lim.Parent = mainLbl

		local subPill = Instance.new("TextLabel")
		subPill.AnchorPoint = Vector2.new(0.5, 1)
		subPill.Position = UDim2.new(0.5, 0, 1, -3)
		subPill.Size = UDim2.fromOffset(50, 14)
		subPill.BackgroundColor3 = INK
		subPill.Font = Enum.Font.GothamBlack
		subPill.Text = style.Sub
		subPill.TextColor3 = themeColor
		subPill.TextSize = 9
		subPill.ZIndex = 3
		subPill.Parent = fallback
		corner(subPill, 6)
		stroke(subPill, themeColor, 1, 0.25)
	end

	-- Real Roblox Marketplace icon (shown once fetched if IconImageAssetId > 0)
	local img = Instance.new("ImageLabel")
	img.Name = "ProductIcon"
	img.Size = UDim2.fromScale(1, 1)
	img.BackgroundTransparency = 1
	img.ScaleType = Enum.ScaleType.Fit
	img.Visible = false
	img.ZIndex = 4
	img.Parent = box
	corner(img, 10)

	if assetId and assetId > 0 and infoType then
		fetchProductInfo(assetId, infoType, function(info: CachedInfo)
			if not box.Parent then
				return
			end
			if info.IconId and info.IconId > 0 then
				img.Image = "rbxassetid://" .. tostring(info.IconId)
				img.Visible = true
				fallback.Visible = false
			end
			if info.Price and info.Price > 0 and onPrice then
				onPrice(info.Price)
			end
		end)
	end

	return box
end

-- The shop's picture button in the row along the top right, see HudIcons
local openHolder, openBtn = HudIcons.Button(gui, "OpenShopBtn", GOLD, "Shop")
HudIcons.Draw(openBtn, "Shop")
LobbyShow.Juice(openBtn)
HudIcons.OnResize(function()
	HudIcons.PlaceTop(openHolder, "Shop")
end)

-- Modal backdrop
local dim = Instance.new("TextButton")
dim.Name = "ShopModalBackdrop"
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 0.42
dim.Text = ""
dim.AutoButtonColor = false
dim.Visible = false
dim.Parent = gui

local modal = Instance.new("Frame")
modal.Name = "ShopModal"
modal.AnchorPoint = Vector2.new(0.5, 0.5)
modal.Position = UDim2.fromScale(0.5, 0.5)
modal.Size = UDim2.fromOffset(720, 490)
modal.BackgroundColor3 = INK
modal.BackgroundTransparency = 0.04
modal.Parent = dim
corner(modal, 18)
stroke(modal, GOLD, 2.5, 0.1)

local scale = Instance.new("UIScale")
scale.Parent = modal
local cam = Workspace.CurrentCamera
local function fit()
	local vp = cam.ViewportSize
	scale.Scale = math.clamp(math.min(vp.X * 0.94 / 720, vp.Y * 0.9 / 490), 0.52, 1.15)
end
cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(22, 14)
title.Size = UDim2.fromOffset(260, 34)
title.Font = Enum.Font.GothamBlack
title.Text = "SHOP & COINS"
title.TextColor3 = GOLD
title.TextSize = 22
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = modal

local notice = Instance.new("TextLabel")
notice.BackgroundTransparency = 1
notice.AnchorPoint = Vector2.new(0.5, 1)
notice.Position = UDim2.new(0.5, 0, 1, -10)
notice.Size = UDim2.new(1, -36, 0, 22)
notice.Font = Enum.Font.GothamBold
notice.Text = ""
notice.TextColor3 = GOLD
notice.TextSize = 13
notice.Parent = modal

local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.Position = UDim2.new(1, -14, 0, 14)
closeBtn.Size = UDim2.fromOffset(36, 36)
closeBtn.BackgroundColor3 = CARD
closeBtn.Font = Enum.Font.GothamBlack
closeBtn.Text = "X"
closeBtn.TextColor3 = WHITE
closeBtn.TextSize = 16
closeBtn.Parent = modal
corner(closeBtn, 10)
stroke(closeBtn, EDGE, 1.5, 0.2)

local activeTab = "Passes"
local tabPasses = Instance.new("TextButton")
tabPasses.Position = UDim2.fromOffset(22, 58)
tabPasses.Size = UDim2.fromOffset(156, 34)
tabPasses.Font = Enum.Font.GothamBlack
tabPasses.Text = "Game Passes"
tabPasses.TextSize = 15
tabPasses.Parent = modal
corner(tabPasses, 10)

local tabCoins = Instance.new("TextButton")
tabCoins.Position = UDim2.fromOffset(188, 58)
tabCoins.Size = UDim2.fromOffset(156, 34)
tabCoins.Font = Enum.Font.GothamBlack
tabCoins.Text = "Coins & Packs"
tabCoins.TextSize = 15
tabCoins.Parent = modal
corner(tabCoins, 10)

local list = Instance.new("ScrollingFrame")
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(20, 102)
list.Size = UDim2.new(1, -40, 1, -138)
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.ScrollBarThickness = 5
list.ScrollBarImageColor3 = EDGE
list.Parent = modal

-- where paid random items are restricted: says why there is nothing to buy here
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

local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.fromOffset(216, 168)
grid.CellPadding = UDim2.fromOffset(12, 12)
grid.SortOrder = Enum.SortOrder.LayoutOrder
grid.Parent = list

-- Everything that turns Robux into summons is hidden unless the server knows this player may buy it.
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
	body.Text = "Loading..."
	body.Parent = pageFrame
	local back = Instance.new("TextButton")
	back.AnchorPoint = Vector2.new(0.5, 1)
	back.Position = UDim2.new(0.5, 0, 1, -12)
	back.Size = UDim2.fromOffset(200, 36)
	back.BackgroundColor3 = GOLD
	back.Font = Enum.Font.GothamBlack
	back.Text = "Close"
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
		body.Text = "Failed to load. Close and try again."
		return
	end
	local lines = { "Starter Pack: Drop Rates", "", "Guaranteed: 1,500 Coins" }
	local styles = profile.StarterStyles :: { string }
	if #styles == 0 then
		table.insert(lines, string.format("You already own all Rare/Epic Ball Powers — guaranteed +%d bonus Coins instead!", ShopConfig.STARTER_BONUS_COINS))
	else
		table.insert(lines, string.format("Plus 1 unowned Ball Power — equal rate per style below: %.6g%%", 100 / #styles))
		table.insert(lines, "")
		for _, id in styles do
			local style = GameConfig.GachaPool.ById[id]
			if style then
				table.insert(lines, string.format("%s (%s)", style.Name, style.Rarity))
			end
		end
	end
	body.Text = table.concat(lines, "\n")
end

local function render()
	local starterPage = modal:FindFirstChild("StarterOdds")
	if starterPage then
		starterPage:Destroy()
	end
	local allowed = mayBuyRandom()
	regionNote.Visible = activeTab == "Coins" and not allowed
	regionNote.Text = if player:GetAttribute("PaidRandomRestricted") == nil
		then "Checking available items in your region..."
		else "Coin Packs, Starter Pack, and Monthly Hero Pass are unavailable in your region due to paid random item rules.\n\nYou can still earn Coins from matches and quests to summon as normal, and purchase non-random Game Passes."
	for _, c in list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	tabPasses.BackgroundColor3 = activeTab == "Passes" and WHITE or CARD
	tabPasses.TextColor3 = activeTab == "Passes" and INK or MUTED
	tabCoins.BackgroundColor3 = activeTab == "Coins" and WHITE or CARD
	tabCoins.TextColor3 = activeTab == "Coins" and INK or MUTED

	if activeTab == "Passes" then
		if not allowed and player:GetAttribute("PaidRandomRestricted") == true then
			notice.Text = "Paid random items are unavailable in your region."
		end
		for i, p in ipairs(ShopConfig.GamePasses) do
			local owned = player:GetAttribute("Pass_" .. p.Id) == true
			if p.PaidRandom and not owned and not allowed then
				continue
			end
			local less = p.DescRestricted ~= nil and not allowed -- part of this pass is not given here
			local card = Instance.new("Frame")
			card.Name = p.Id
			card.LayoutOrder = i
			card.BackgroundColor3 = CARD:Lerp(p.Color, 0.14)
			card.Parent = list
			corner(card, 12)
			stroke(card, p.Color, 2, owned and 0.4 or 0.1)

			if p.Badge then
				local b = Instance.new("TextLabel")
				b.AnchorPoint = Vector2.new(1, 0)
				b.Position = UDim2.new(1, -8, 0, 8)
				b.Size = UDim2.fromOffset(54, 18)
				b.BackgroundColor3 = p.Color
				b.Font = Enum.Font.GothamBlack
				b.Text = p.Badge
				b.TextColor3 = INK
				b.TextSize = 10
				b.ZIndex = 5
				b.Parent = card
				corner(b, 6)
			end

			local nm = Instance.new("TextLabel")
			nm.BackgroundTransparency = 1
			nm.Position = UDim2.fromOffset(82, p.Badge and 28 or 14)
			nm.Size = UDim2.new(1, -90, 0, 44)
			nm.Font = Enum.Font.GothamBlack
			nm.Text = p.Name
			nm.TextColor3 = WHITE
			nm.TextSize = 14
			nm.TextWrapped = true
			nm.TextXAlignment = Enum.TextXAlignment.Left
			nm.TextYAlignment = Enum.TextYAlignment.Top
			nm.TextTruncate = Enum.TextTruncate.AtEnd
			nm.Parent = card

			local ds = Instance.new("TextLabel")
			ds.BackgroundTransparency = 1
			ds.Position = UDim2.fromOffset(10, 80)
			ds.Size = UDim2.new(1, -20, 0, 42)
			ds.Font = Enum.Font.GothamBold
			ds.Text = less and p.DescRestricted or p.Desc
			ds.TextColor3 = less and GOLD or MUTED
			ds.TextSize = 11
			ds.TextWrapped = true
			ds.TextXAlignment = Enum.TextXAlignment.Left
			ds.TextYAlignment = Enum.TextYAlignment.Top
			ds.TextTruncate = Enum.TextTruncate.AtEnd
			ds.Parent = card

			local buy = Instance.new("TextButton")
			buy.AnchorPoint = Vector2.new(0.5, 1)
			buy.Position = UDim2.new(0.5, 0, 1, -10)
			buy.Size = UDim2.new(1, -20, 0, 32)
			buy.BackgroundColor3 = owned and GREEN or GOLD
			buy.Font = Enum.Font.GothamBlack
			buy.Text = owned and "Owned" or string.format("R$ %d", p.PriceHint)
			buy.TextColor3 = INK
			buy.TextSize = 14
			buy.Active = not owned
			buy.Parent = card
			corner(buy, 8)

			buildIconBox(card, p.Id, p.Color, p.PassId, Enum.InfoType.GamePass, function(price: number)
				if not owned and buy.Parent then
					buy.Text = string.format("R$ %d", price)
				end
			end)

			buy.Activated:Connect(function()
				if owned then
					return
				end
				if p.PassId > 0 then
					MarketplaceService:PromptGamePassPurchase(player, p.PassId)
				else
					notice.Text = string.format("Missing Game Pass ID for '%s' in Shared/ShopConfig", p.Name)
				end
			end)
		end

		-- Monthly Hero Pass Subscription card
		local sub = ShopConfig.Subscription
		local subActive = player:GetAttribute("Sub_MonthlyHeroPass") == true
		if sub and sub.SubscriptionId ~= "" and (allowed or subActive) then
			local card = Instance.new("Frame")
			card.LayoutOrder = #ShopConfig.GamePasses + 1
			card.BackgroundColor3 = CARD:Lerp(sub.Color, 0.16)
			card.Parent = list
			corner(card, 12)
			stroke(card, sub.Color, 2, subActive and 0.4 or 0.1)

			local b = Instance.new("TextLabel")
			b.AnchorPoint = Vector2.new(1, 0)
			b.Position = UDim2.new(1, -8, 0, 8)
			b.Size = UDim2.fromOffset(54, 18)
			b.BackgroundColor3 = sub.Color
			b.Font = Enum.Font.GothamBlack
			b.Text = "MONTHLY"
			b.TextColor3 = INK
			b.TextSize = 10
			b.ZIndex = 5
			b.Parent = card
			corner(b, 6)

			buildIconBox(card, sub.Id, sub.Color, nil, nil, nil)

			local nm = Instance.new("TextLabel")
			nm.BackgroundTransparency = 1
			nm.Position = UDim2.fromOffset(82, 28)
			nm.Size = UDim2.new(1, -90, 0, 44)
			nm.Font = Enum.Font.GothamBlack
			nm.Text = sub.Name
			nm.TextColor3 = WHITE
			nm.TextSize = 14
			nm.TextWrapped = true
			nm.TextXAlignment = Enum.TextXAlignment.Left
			nm.TextYAlignment = Enum.TextYAlignment.Top
			nm.TextTruncate = Enum.TextTruncate.AtEnd
			nm.Parent = card

			local ds = Instance.new("TextLabel")
			ds.BackgroundTransparency = 1
			ds.Position = UDim2.fromOffset(10, 80)
			ds.Size = UDim2.new(1, -20, 0, 42)
			ds.Font = Enum.Font.GothamBold
			ds.Text = sub.Desc
			ds.TextColor3 = MUTED
			ds.TextSize = 11
			ds.TextWrapped = true
			ds.TextXAlignment = Enum.TextXAlignment.Left
			ds.TextYAlignment = Enum.TextYAlignment.Top
			ds.TextTruncate = Enum.TextTruncate.AtEnd
			ds.Parent = card

			local buy = Instance.new("TextButton")
			buy.AnchorPoint = Vector2.new(0.5, 1)
			buy.Position = UDim2.new(0.5, 0, 1, -10)
			buy.Size = UDim2.new(1, -20, 0, 32)
			buy.BackgroundColor3 = subActive and GREEN or sub.Color
			buy.Font = Enum.Font.GothamBlack
			buy.Text = subActive and "ACTIVE" or string.format("R$ %d / mo", sub.PriceHint)
			buy.TextColor3 = subActive and INK or WHITE
			buy.TextSize = 14
			buy.Active = not subActive
			buy.Parent = card
			corner(buy, 8)

			buy.Activated:Connect(function()
				if subActive or not mayBuyRandom() then
					return
				end
				pcall(function()
					MarketplaceService:PromptSubscriptionPurchase(player, sub.SubscriptionId)
				end)
			end)
		end
	elseif allowed then
		for i, p in ipairs(ShopConfig.Products) do
			local doubled = p.Coins ~= nil and not p.StarterPack and player:GetAttribute("FirstCoinBonusUsed") == false
			local bought = p.StarterPack == true and player:GetAttribute("StarterPackBought") == true
			local card = Instance.new("Frame")
			card.LayoutOrder = i
			card.BackgroundColor3 = CARD:Lerp(p.Color, 0.14)
			card.Parent = list
			corner(card, 12)
			stroke(card, p.Color, 2, 0.12)

			local badge = if doubled then "1ST BUY x2!" else p.Badge
			if badge then
				local b = Instance.new("TextLabel")
				b.AnchorPoint = Vector2.new(1, 0)
				b.Position = UDim2.new(1, -8, 0, 8)
				b.Size = UDim2.fromOffset(doubled and 88 or 54, 18)
				b.BackgroundColor3 = doubled and GREEN or p.Color
				b.Font = Enum.Font.GothamBlack
				b.Text = badge
				b.TextColor3 = INK
				b.TextSize = doubled and 12 or 10
				b.ZIndex = 5
				b.Parent = card
				corner(b, 6)
			end

			local nm = Instance.new("TextLabel")
			nm.BackgroundTransparency = 1
			nm.Position = UDim2.fromOffset(82, badge and 28 or 14)
			nm.Size = UDim2.new(1, -90, 0, 44)
			nm.Font = Enum.Font.GothamBlack
			nm.Text = p.Name
			nm.TextColor3 = WHITE
			nm.TextSize = 14
			nm.TextWrapped = true
			nm.TextXAlignment = Enum.TextXAlignment.Left
			nm.TextYAlignment = Enum.TextYAlignment.Top
			nm.TextTruncate = Enum.TextTruncate.AtEnd
			nm.Parent = card

			local ds = Instance.new("TextLabel")
			ds.BackgroundTransparency = 1
			ds.Position = UDim2.fromOffset(10, 80)
			ds.Size = UDim2.new(1, -20, 0, 42)
			ds.Font = Enum.Font.GothamBold
			ds.Text = if doubled then string.format("First purchase grants %d Coins (normally %d)! One-time bonus on any Coin Pack.", (p.Coins or 0) * ShopConfig.FIRST_COIN_MULT, p.Coins or 0) else p.Desc
			ds.TextColor3 = MUTED
			ds.TextSize = 11
			ds.TextWrapped = true
			ds.TextXAlignment = Enum.TextXAlignment.Left
			ds.TextYAlignment = Enum.TextYAlignment.Top
			ds.TextTruncate = Enum.TextTruncate.AtEnd
			ds.Parent = card

			local buy = Instance.new("TextButton")
			buy.AnchorPoint = Vector2.new(0.5, 1)
			buy.Position = UDim2.new(0.5, 0, 1, -10)
			buy.Size = UDim2.new(1, -20, 0, 32)
			buy.BackgroundColor3 = bought and GREEN or GOLD
			buy.Font = Enum.Font.GothamBlack
			buy.Text = bought and "Owned" or string.format("R$ %d", p.PriceHint)
			buy.Active = not bought
			buy.TextColor3 = INK
			buy.TextSize = 14
			buy.Parent = card
			corner(buy, 8)

			buildIconBox(card, p.Id, p.Color, p.ProductId, Enum.InfoType.Product, function(price: number)
				if buy.Parent and not bought then
					buy.Text = string.format("R$ %d", price)
				end
			end)

			if p.StarterPack and not bought then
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
				info.Text = "Drop Rates"
				info.TextColor3 = GOLD
				info.TextSize = 13
				info.Parent = card
				corner(info, 8)
				stroke(info, GOLD, 1.5, 0.2)
				info.Activated:Connect(showStarterOdds)
			end

			buy.Activated:Connect(function()
				if bought or not mayBuyRandom() then
					return
				end
				if p.ProductId > 0 then
					MarketplaceService:PromptProductPurchase(player, p.ProductId)
				else
					notice.Text = string.format("Missing Product ID for '%s' in Shared/ShopConfig", p.Name)
				end
			end)
		end
	end
end

local function setShopOpen(isOpen: boolean)
	dim.Visible = isOpen
	gui.DisplayOrder = isOpen and 25 or 10
end

dim:GetPropertyChangedSignal("Visible"):Connect(function()
	gui.DisplayOrder = dim.Visible and 25 or 10
end)

openBtn.Activated:Connect(function()
	notice.Text = ""
	setShopOpen(true)
	render()
end)
closeBtn.Activated:Connect(function()
	setShopOpen(false)
end)
dim.Activated:Connect(function()
	setShopOpen(false)
end)
tabPasses.Activated:Connect(function()
	activeTab = "Passes"
	render()
end)
tabCoins.Activated:Connect(function()
	activeTab = "Coins"
	render()
end)

-- Cross-UI OpenShop trigger (e.g. from Gacha when coins are insufficient)
openShopEvent.Event:Connect(function(tabName: string?, noticeText: string?)
	if tabName == "Coins" or tabName == "Passes" then
		activeTab = tabName
	end
	notice.Text = if type(noticeText) == "string" then noticeText else ""
	setShopOpen(true)
	render()
end)

-- Live refresh when Game Pass / Subscription attributes change (updates to "มีแล้ว" / "ใช้งานอยู่" immediately)
player.AttributeChanged:Connect(function(attrName: string)
	if not dim.Visible then
		return
	end
	if string.sub(attrName, 1, 5) == "Pass_" or attrName == "Sub_MonthlyHeroPass" or attrName == "StarterPackBought" or attrName == "FirstCoinBonusUsed" or attrName == "PaidRandomRestricted" then
		render()
	end
end)

local lobbyState: any = "Lobby"
local function showOpen() -- with the rest of the lobby: not during a match, its result, or a scene such as the summon
	openHolder.Visible = (lobbyState == "Lobby" or lobbyState == "Queue") and not LobbyShow.Active
end
LobbyShow.Changed.Event:Connect(showOpen)
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local state = payload.State or payload.state
	lobbyState = state
	showOpen()
	if state == "Playing" then
		setShopOpen(false)
	end
end)
