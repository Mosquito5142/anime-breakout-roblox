--!strict
-- HUDController.client.luau (Plan v3 — 16 Anime Heroes across 4 Franchises)
-- Procedurally builds the stylized Anime ScreenGui ("AnimeBreakoutHUD"):
-- Lobby bar + 4-Tab HERO SELECT modal (ONE PIECE / NARUTO / JUJUTSU KAISEN / MY HERO),
-- Gacha & Loadout modals, narrow-viewport safe In-Match HUD (Boss HP / Hearts / Combo /
-- Energy / Team Sync / Dynamic Hero Q/E/R skill cards / Stunned badge),
-- Movie Letterbox Black Bars + Anime Cut-In Banner (hiding MatchHUD during 2.5s cutscenes),
-- and Victory / Defeat reward overlay.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local GameStateUpdate: RemoteEvent = Remotes.GameStateUpdate
local VFXEvent: RemoteEvent = Remotes.VFXEvent
local CutsceneEvent: RemoteEvent = Remotes.CutsceneEvent
local QuickStartSolo: RemoteEvent = Remotes.QuickStartSolo
local LeaveQueue: RemoteEvent = Remotes.LeaveQueue
local TriggerUltimate: RemoteEvent = Remotes.TriggerUltimate
local TriggerTeamSync: RemoteEvent = Remotes.TriggerTeamSync
local TriggerDash: RemoteEvent = Remotes.TriggerDash

local GetProfile: RemoteFunction = Remotes.GetProfile
local RollGacha: RemoteFunction = Remotes.RollGacha
local EquipBallStyle: RemoteFunction = Remotes.EquipBallStyle
local EquipHero: RemoteFunction = Remotes.EquipHero

local COLORS = {
	BgDark = Color3.fromRGB(13, 17, 28),
	BgCard = Color3.fromRGB(22, 28, 44),
	StrokeSubtle = Color3.fromRGB(65, 80, 115),
	Cyan = Color3.fromRGB(50, 215, 255),
	Gold = Color3.fromRGB(255, 210, 65),
	Crimson = Color3.fromRGB(235, 55, 75),
	Emerald = Color3.fromRGB(45, 220, 130),
	Purple = Color3.fromRGB(175, 75, 255),
	TextMain = Color3.fromRGB(245, 248, 255),
	TextMuted = Color3.fromRGB(165, 178, 205),
}

local RARITY_COLORS: { [string]: Color3 } = {
	Starter = Color3.fromRGB(80, 205, 245),
	Common = Color3.fromRGB(240, 120, 75),
	Rare = Color3.fromRGB(75, 150, 255),
	Epic = Color3.fromRGB(185, 85, 255),
	Mythic = Color3.fromRGB(255, 215, 65),
}

local DEFAULT_FRANCHISES = {
	{ Id = "OnePiece", Name = "ONE PIECE", Color = Color3.fromRGB(255, 195, 55) },
	{ Id = "Naruto", Name = "NARUTO", Color = Color3.fromRGB(255, 125, 45) },
	{ Id = "JujutsuKaisen", Name = "JUJUTSU KAISEN", Color = Color3.fromRGB(175, 75, 255) },
	{ Id = "MyHeroAcademia", Name = "MY HERO", Color = Color3.fromRGB(45, 220, 130) },
}

local franchises = GameConfig.Franchises or DEFAULT_FRANCHISES

local profileCoins: number = GameConfig.STARTING_COINS or 150
local unlockedSet: { [string]: boolean } = {
	[GameConfig.GachaPool.StarterId] = true,
}
local equippedStyleId: string = GameConfig.GachaPool.StarterId
local equippedHeroId: string = GameConfig.STARTER_HERO or "Santoryu"
local selectedFranchiseId: string = franchises[1].Id
local isRollingGacha: boolean = false
local lastState: string? = nil

local function addCorner(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
end

local function addStroke(parent: Instance, color: Color3, thickness: number, transparency: number?): UIStroke
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function makeButton(props: {
	Name: string,
	Text: string,
	Size: UDim2,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	BgColor: Color3,
	StrokeColor: Color3,
	TextSize: number?,
	Parent: Instance,
}): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = props.Name
	btn.Size = props.Size
	if props.Position then
		btn.Position = props.Position
	end
	if props.AnchorPoint then
		btn.AnchorPoint = props.AnchorPoint
	end
	btn.BackgroundColor3 = props.BgColor
	btn.AutoButtonColor = true
	btn.Font = Enum.Font.GothamBlack
	btn.Text = props.Text
	btn.TextColor3 = COLORS.TextMain
	btn.TextSize = props.TextSize or 16
	btn.Parent = props.Parent
	addCorner(btn, 10)
	addStroke(btn, props.StrokeColor, 2, 0.1)
	return btn
end

local existingGui = playerGui:FindFirstChild("AnimeBreakoutHUD")
if existingGui then
	existingGui:Destroy()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AnimeBreakoutHUD"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

--------------------------------------------------------------------------------
-- 1. LOBBY HUD
--------------------------------------------------------------------------------
local lobbyContainer = Instance.new("Frame")
lobbyContainer.Name = "LobbyHUD"
lobbyContainer.BackgroundTransparency = 1
lobbyContainer.Size = UDim2.fromScale(1, 1)
lobbyContainer.Visible = true
lobbyContainer.Parent = screenGui

local lobbyTopBar = Instance.new("Frame")
lobbyTopBar.Name = "TopBar"
lobbyTopBar.AnchorPoint = Vector2.new(0.5, 0)
lobbyTopBar.Position = UDim2.new(0.5, 0, 0, 52)
lobbyTopBar.Size = UDim2.new(0, 680, 0, 52)
lobbyTopBar.BackgroundColor3 = COLORS.BgDark
lobbyTopBar.BackgroundTransparency = 0.12
lobbyTopBar.Parent = lobbyContainer
addCorner(lobbyTopBar, 14)
addStroke(lobbyTopBar, COLORS.Cyan, 2, 0.25)

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "Title"
titleLabel.BackgroundTransparency = 1
titleLabel.Position = UDim2.new(0, 16, 0, 0)
titleLabel.Size = UDim2.new(0, 210, 1, 0)
titleLabel.Font = Enum.Font.GothamBlack
titleLabel.Text = "ANIME BREAKOUT"
titleLabel.TextColor3 = COLORS.TextMain
titleLabel.TextSize = 18
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = lobbyTopBar

local coinPill = Instance.new("Frame")
coinPill.Name = "CoinPill"
coinPill.AnchorPoint = Vector2.new(1, 0.5)
coinPill.Position = UDim2.new(1, -12, 0.5, 0)
coinPill.Size = UDim2.new(0, 134, 0, 34)
coinPill.BackgroundColor3 = COLORS.BgCard
coinPill.Parent = lobbyTopBar
addCorner(coinPill, 10)
addStroke(coinPill, COLORS.Gold, 1.5, 0.15)

local coinLabel = Instance.new("TextLabel")
coinLabel.Name = "CoinLabel"
coinLabel.BackgroundTransparency = 1
coinLabel.Size = UDim2.fromScale(1, 1)
coinLabel.Font = Enum.Font.GothamBlack
coinLabel.Text = "COINS: 150"
coinLabel.TextColor3 = COLORS.Gold
coinLabel.TextSize = 14
coinLabel.Parent = coinPill

local heroPill = Instance.new("Frame")
heroPill.Name = "HeroPill"
heroPill.AnchorPoint = Vector2.new(1, 0.5)
heroPill.Position = UDim2.new(1, -154, 0.5, 0)
heroPill.Size = UDim2.new(0, 166, 0, 34)
heroPill.BackgroundColor3 = COLORS.BgCard
heroPill.Parent = lobbyTopBar
addCorner(heroPill, 10)
local heroPillStroke = addStroke(heroPill, COLORS.Emerald, 1.5, 0.15)

local heroPillLabel = Instance.new("TextLabel")
heroPillLabel.Name = "Label"
heroPillLabel.BackgroundTransparency = 1
heroPillLabel.Position = UDim2.new(0, 10, 0, 0)
heroPillLabel.Size = UDim2.new(1, -20, 1, 0)
heroPillLabel.Font = Enum.Font.GothamBlack
heroPillLabel.Text = "Santoryu Swordsman"
heroPillLabel.TextColor3 = COLORS.Emerald
heroPillLabel.TextSize = 12
heroPillLabel.TextTruncate = Enum.TextTruncate.AtEnd
heroPillLabel.Parent = heroPill

local equippedPill = Instance.new("Frame")
equippedPill.Name = "EquippedPill"
equippedPill.AnchorPoint = Vector2.new(1, 0.5)
equippedPill.Position = UDim2.new(1, -328, 0.5, 0)
equippedPill.Size = UDim2.new(0, 136, 0, 34)
equippedPill.BackgroundColor3 = COLORS.BgCard
equippedPill.Parent = lobbyTopBar
addCorner(equippedPill, 10)
addStroke(equippedPill, COLORS.StrokeSubtle, 1.5, 0.2)

local equippedDot = Instance.new("Frame")
equippedDot.Name = "Dot"
equippedDot.AnchorPoint = Vector2.new(0, 0.5)
equippedDot.Position = UDim2.new(0, 8, 0.5, 0)
equippedDot.Size = UDim2.fromOffset(12, 12)
equippedDot.BackgroundColor3 = COLORS.Cyan
equippedDot.Parent = equippedPill
addCorner(equippedDot, 6)

local equippedLabel = Instance.new("TextLabel")
equippedLabel.Name = "Label"
equippedLabel.BackgroundTransparency = 1
equippedLabel.Position = UDim2.new(0, 26, 0, 0)
equippedLabel.Size = UDim2.new(1, -30, 1, 0)
equippedLabel.Font = Enum.Font.GothamBold
equippedLabel.Text = "Spiral Rasengan"
equippedLabel.TextColor3 = COLORS.TextMain
equippedLabel.TextSize = 11
equippedLabel.TextXAlignment = Enum.TextXAlignment.Left
equippedLabel.TextTruncate = Enum.TextTruncate.AtEnd
equippedLabel.Parent = equippedPill

local queueBanner = Instance.new("Frame")
queueBanner.Name = "QueueBanner"
queueBanner.AnchorPoint = Vector2.new(0.5, 0)
queueBanner.Position = UDim2.new(0.5, 0, 0, 114)
queueBanner.Size = UDim2.new(0, 360, 0, 42)
queueBanner.BackgroundColor3 = COLORS.BgDark
queueBanner.BackgroundTransparency = 0.1
queueBanner.Visible = false
queueBanner.Parent = lobbyContainer
addCorner(queueBanner, 10)
addStroke(queueBanner, COLORS.Emerald, 2, 0.15)

local queueText = Instance.new("TextLabel")
queueText.BackgroundTransparency = 1
queueText.Position = UDim2.new(0, 14, 0, 0)
queueText.Size = UDim2.new(1, -110, 1, 0)
queueText.Font = Enum.Font.GothamBold
queueText.Text = "RAID QUEUE: 1/4 (5s)"
queueText.TextColor3 = COLORS.Emerald
queueText.TextSize = 14
queueText.TextXAlignment = Enum.TextXAlignment.Left
queueText.Parent = queueBanner

local leaveQueueBtn = makeButton({
	Name = "LeaveQueueBtn",
	Text = "LEAVE",
	Size = UDim2.new(0, 84, 0, 28),
	Position = UDim2.new(1, -10, 0.5, 0),
	AnchorPoint = Vector2.new(1, 0.5),
	BgColor = Color3.fromRGB(115, 30, 45),
	StrokeColor = COLORS.Crimson,
	TextSize = 13,
	Parent = queueBanner,
})

local lobbyBottomBar = Instance.new("Frame")
lobbyBottomBar.Name = "BottomBar"
lobbyBottomBar.AnchorPoint = Vector2.new(0.5, 1)
lobbyBottomBar.Position = UDim2.new(0.5, 0, 1, -24)
lobbyBottomBar.Size = UDim2.new(0, 680, 0, 66)
lobbyBottomBar.BackgroundColor3 = COLORS.BgDark
lobbyBottomBar.BackgroundTransparency = 0.12
lobbyBottomBar.Parent = lobbyContainer
addCorner(lobbyBottomBar, 16)
addStroke(lobbyBottomBar, COLORS.StrokeSubtle, 2, 0.25)

local bottomLayout = Instance.new("UIListLayout")
bottomLayout.FillDirection = Enum.FillDirection.Horizontal
bottomLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
bottomLayout.VerticalAlignment = Enum.VerticalAlignment.Center
bottomLayout.Padding = UDim.new(0, 12)
bottomLayout.Parent = lobbyBottomBar

local startSoloBtn = makeButton({
	Name = "StartSoloBtn",
	Text = "START SOLO RAID",
	Size = UDim2.new(0, 195, 0, 46),
	BgColor = Color3.fromRGB(22, 130, 170),
	StrokeColor = COLORS.Cyan,
	TextSize = 15,
	Parent = lobbyBottomBar,
})

local openHeroesBtn = makeButton({
	Name = "OpenHeroesBtn",
	Text = "HEROES (16)",
	Size = UDim2.new(0, 155, 0, 46),
	BgColor = Color3.fromRGB(24, 125, 78),
	StrokeColor = COLORS.Emerald,
	TextSize = 15,
	Parent = lobbyBottomBar,
})

local openGachaBtn = makeButton({
	Name = "OpenGachaBtn",
	Text = "GACHA ROLL",
	Size = UDim2.new(0, 145, 0, 46),
	BgColor = Color3.fromRGB(125, 65, 185),
	StrokeColor = COLORS.Gold,
	TextSize = 15,
	Parent = lobbyBottomBar,
})

local openLoadoutBtn = makeButton({
	Name = "OpenLoadoutBtn",
	Text = "LOADOUT",
	Size = UDim2.new(0, 125, 0, 46),
	BgColor = COLORS.BgCard,
	StrokeColor = COLORS.Cyan,
	TextSize = 15,
	Parent = lobbyBottomBar,
})

--------------------------------------------------------------------------------
-- 2. HERO SELECT MODAL (760x470 with 4 Franchise Tabs × 4 Hero Cards)
--------------------------------------------------------------------------------
local heroModal = Instance.new("Frame")
heroModal.Name = "HeroSelectModal"
heroModal.AnchorPoint = Vector2.new(0.5, 0.5)
heroModal.Position = UDim2.fromScale(0.5, 0.52)
heroModal.Size = UDim2.new(0, 760, 0, 470)
heroModal.BackgroundColor3 = COLORS.BgDark
heroModal.BackgroundTransparency = 0.04
heroModal.Visible = false
heroModal.ZIndex = 22
heroModal.Parent = screenGui
addCorner(heroModal, 16)
local heroModalStroke = addStroke(heroModal, COLORS.Emerald, 2.5, 0.1)

local heroHeader = Instance.new("TextLabel")
heroHeader.BackgroundTransparency = 1
heroHeader.Position = UDim2.new(0, 20, 0, 10)
heroHeader.Size = UDim2.new(1, -80, 0, 32)
heroHeader.Font = Enum.Font.GothamBlack
heroHeader.Text = "CHOOSE YOUR ANIME HERO  (16 HEROES)"
heroHeader.TextColor3 = COLORS.Emerald
heroHeader.TextSize = 19
heroHeader.TextXAlignment = Enum.TextXAlignment.Left
heroHeader.Parent = heroModal

local heroCloseBtn = makeButton({
	Name = "CloseBtn",
	Text = "X",
	Size = UDim2.fromOffset(34, 34),
	Position = UDim2.new(1, -14, 0, 10),
	AnchorPoint = Vector2.new(1, 0),
	BgColor = Color3.fromRGB(120, 30, 45),
	StrokeColor = COLORS.Crimson,
	TextSize = 15,
	Parent = heroModal,
})

-- 4 Franchise Tabs Bar
local franchiseTabsBar = Instance.new("Frame")
franchiseTabsBar.Name = "FranchiseTabsBar"
franchiseTabsBar.BackgroundTransparency = 1
franchiseTabsBar.Position = UDim2.new(0, 18, 0, 48)
franchiseTabsBar.Size = UDim2.new(1, -36, 0, 38)
franchiseTabsBar.Parent = heroModal

local tabsLayout = Instance.new("UIListLayout")
tabsLayout.FillDirection = Enum.FillDirection.Horizontal
tabsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
tabsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
tabsLayout.Padding = UDim.new(0, 8)
tabsLayout.Parent = franchiseTabsBar

local heroCardsRow = Instance.new("Frame")
heroCardsRow.Name = "HeroCardsRow"
heroCardsRow.BackgroundTransparency = 1
heroCardsRow.Position = UDim2.new(0, 18, 0, 96)
heroCardsRow.Size = UDim2.new(1, -36, 1, -112)
heroCardsRow.Parent = heroModal

local heroCardsLayout = Instance.new("UIListLayout")
heroCardsLayout.FillDirection = Enum.FillDirection.Horizontal
heroCardsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
heroCardsLayout.Padding = UDim.new(0, 10)
heroCardsLayout.Parent = heroCardsRow

local franchiseTabButtons: { [string]: { Btn: TextButton, Stroke: UIStroke, Color: Color3 } } = {}
local heroSelectButtons: { [string]: TextButton } = {}
local heroCardStrokes: { [string]: UIStroke } = {}
local heroCardsById: { [string]: { Frame: Frame, Franchise: string } } = {}

local function selectFranchiseTab(franchiseId: string)
	selectedFranchiseId = franchiseId
	for fId, tabRef in pairs(franchiseTabButtons) do
		local active = fId == franchiseId
		if active then
			tabRef.Btn.BackgroundColor3 = Color3.fromRGB(32, 42, 68)
			tabRef.Btn.TextColor3 = tabRef.Color
			tabRef.Stroke.Color = tabRef.Color
			tabRef.Stroke.Thickness = 2.2
			tabRef.Stroke.Transparency = 0
			heroModalStroke.Color = tabRef.Color
			heroHeader.TextColor3 = tabRef.Color
		else
			tabRef.Btn.BackgroundColor3 = COLORS.BgCard
			tabRef.Btn.TextColor3 = COLORS.TextMuted
			tabRef.Stroke.Color = COLORS.StrokeSubtle
			tabRef.Stroke.Thickness = 1.2
			tabRef.Stroke.Transparency = 0.4
		end
	end

	for _, entry in pairs(heroCardsById) do
		entry.Frame.Visible = (entry.Franchise == franchiseId)
	end
end

for _, fr in ipairs(franchises) do
	local tabBtn = Instance.new("TextButton")
	tabBtn.Name = "Tab_" .. fr.Id
	tabBtn.Size = UDim2.new(0, 174, 0, 34)
	tabBtn.BackgroundColor3 = COLORS.BgCard
	tabBtn.AutoButtonColor = true
	tabBtn.Font = Enum.Font.GothamBlack
	tabBtn.Text = fr.Name
	tabBtn.TextColor3 = COLORS.TextMuted
	tabBtn.TextSize = 13
	tabBtn.Parent = franchiseTabsBar
	addCorner(tabBtn, 8)
	local tabStroke = addStroke(tabBtn, COLORS.StrokeSubtle, 1.5, 0.35)

	franchiseTabButtons[fr.Id] = {
		Btn = tabBtn,
		Stroke = tabStroke,
		Color = fr.Color or COLORS.Cyan,
	}

	tabBtn.MouseButton1Click:Connect(function()
		selectFranchiseTab(fr.Id)
	end)
end

--------------------------------------------------------------------------------
-- 3. GACHA & LOADOUT MODALS
--------------------------------------------------------------------------------
local gachaModal = Instance.new("Frame")
gachaModal.Name = "GachaModal"
gachaModal.AnchorPoint = Vector2.new(0.5, 0.5)
gachaModal.Position = UDim2.fromScale(0.5, 0.5)
gachaModal.Size = UDim2.new(0, 540, 0, 440)
gachaModal.BackgroundColor3 = COLORS.BgDark
gachaModal.BackgroundTransparency = 0.04
gachaModal.Visible = false
gachaModal.ZIndex = 20
gachaModal.Parent = screenGui
addCorner(gachaModal, 16)
addStroke(gachaModal, COLORS.Gold, 2.5, 0.1)

local gachaHeader = Instance.new("TextLabel")
gachaHeader.BackgroundTransparency = 1
gachaHeader.Position = UDim2.new(0, 20, 0, 12)
gachaHeader.Size = UDim2.new(1, -80, 0, 36)
gachaHeader.Font = Enum.Font.GothamBlack
gachaHeader.Text = "BALL STYLE GACHA SHRINE"
gachaHeader.TextColor3 = COLORS.Gold
gachaHeader.TextSize = 20
gachaHeader.TextXAlignment = Enum.TextXAlignment.Left
gachaHeader.Parent = gachaModal

local gachaCloseBtn = makeButton({
	Name = "CloseBtn",
	Text = "X",
	Size = UDim2.fromOffset(36, 36),
	Position = UDim2.new(1, -14, 0, 12),
	AnchorPoint = Vector2.new(1, 0),
	BgColor = Color3.fromRGB(120, 30, 45),
	StrokeColor = COLORS.Crimson,
	TextSize = 16,
	Parent = gachaModal,
})

local gachaList = Instance.new("Frame")
gachaList.Name = "OddsList"
gachaList.BackgroundTransparency = 1
gachaList.Position = UDim2.new(0, 18, 0, 56)
gachaList.Size = UDim2.new(1, -36, 0, 255)
gachaList.Parent = gachaModal

local gachaListLayout = Instance.new("UIListLayout")
gachaListLayout.Padding = UDim.new(0, 8)
gachaListLayout.Parent = gachaList

for _, style in ipairs(GameConfig.GachaPool.BallStyles) do
	local row = Instance.new("Frame")
	row.Name = style.Id
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundColor3 = COLORS.BgCard
	row.Parent = gachaList
	addCorner(row, 10)
	addStroke(row, RARITY_COLORS[style.Rarity] or COLORS.StrokeSubtle, 1.5, 0.35)

	local swatch = Instance.new("Frame")
	swatch.AnchorPoint = Vector2.new(0, 0.5)
	swatch.Position = UDim2.new(0, 12, 0.5, 0)
	swatch.Size = UDim2.fromOffset(24, 24)
	swatch.BackgroundColor3 = style.Color
	swatch.Parent = row
	addCorner(swatch, 12)
	addStroke(swatch, Color3.new(1, 1, 1), 1.5, 0.3)

	local nameLbl = Instance.new("TextLabel")
	nameLbl.BackgroundTransparency = 1
	nameLbl.Position = UDim2.new(0, 46, 0, 4)
	nameLbl.Size = UDim2.new(0, 240, 0, 20)
	nameLbl.Font = Enum.Font.GothamBlack
	nameLbl.Text = style.Name
	nameLbl.TextColor3 = COLORS.TextMain
	nameLbl.TextSize = 14
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.Parent = row

	local bonusLbl = Instance.new("TextLabel")
	bonusLbl.BackgroundTransparency = 1
	bonusLbl.Position = UDim2.new(0, 46, 0, 23)
	bonusLbl.Size = UDim2.new(0, 260, 0, 16)
	bonusLbl.Font = Enum.Font.GothamMedium
	bonusLbl.Text = style.BonusText or ""
	bonusLbl.TextColor3 = COLORS.TextMuted
	bonusLbl.TextSize = 12
	bonusLbl.TextXAlignment = Enum.TextXAlignment.Left
	bonusLbl.Parent = row

	local rarityBadge = Instance.new("TextLabel")
	rarityBadge.AnchorPoint = Vector2.new(1, 0.5)
	rarityBadge.Position = UDim2.new(1, -86, 0.5, 0)
	rarityBadge.Size = UDim2.new(0, 76, 0, 24)
	rarityBadge.BackgroundColor3 = RARITY_COLORS[style.Rarity] or COLORS.StrokeSubtle
	rarityBadge.Font = Enum.Font.GothamBlack
	rarityBadge.Text = string.upper(style.Rarity)
	rarityBadge.TextColor3 = Color3.fromRGB(14, 18, 28)
	rarityBadge.TextSize = 11
	rarityBadge.Parent = row
	addCorner(rarityBadge, 6)

	local oddsText = if style.DropRate and style.DropRate > 0
		then string.format("%d%%", math.floor(style.DropRate * 100 + 0.5))
		else "FREE"
	local oddsLbl = Instance.new("TextLabel")
	oddsLbl.AnchorPoint = Vector2.new(1, 0.5)
	oddsLbl.Position = UDim2.new(1, -12, 0.5, 0)
	oddsLbl.Size = UDim2.new(0, 64, 0, 24)
	oddsLbl.BackgroundTransparency = 1
	oddsLbl.Font = Enum.Font.GothamBlack
	oddsLbl.Text = oddsText
	oddsLbl.TextColor3 = COLORS.Gold
	oddsLbl.TextSize = 14
	oddsLbl.TextXAlignment = Enum.TextXAlignment.Right
	oddsLbl.Parent = row
end

local gachaResultBanner = Instance.new("TextLabel")
gachaResultBanner.Name = "ResultBanner"
gachaResultBanner.AnchorPoint = Vector2.new(0.5, 0)
gachaResultBanner.Position = UDim2.new(0.5, 0, 0, 322)
gachaResultBanner.Size = UDim2.new(1, -36, 0, 36)
gachaResultBanner.BackgroundColor3 = COLORS.BgCard
gachaResultBanner.Font = Enum.Font.GothamBold
gachaResultBanner.Text = "Roll with Coins to unlock powerful Anime Orbs!"
gachaResultBanner.TextColor3 = COLORS.TextMuted
gachaResultBanner.TextSize = 14
gachaResultBanner.Parent = gachaModal
addCorner(gachaResultBanner, 8)
addStroke(gachaResultBanner, COLORS.StrokeSubtle, 1, 0.3)

local rollGachaBtn = makeButton({
	Name = "RollBtn",
	Text = string.format("ROLL (%d COINS)", GameConfig.GachaPool.ROLL_COST),
	Size = UDim2.new(0, 250, 0, 48),
	Position = UDim2.new(0.5, 0, 1, -18),
	AnchorPoint = Vector2.new(0.5, 1),
	BgColor = Color3.fromRGB(165, 115, 20),
	StrokeColor = COLORS.Gold,
	TextSize = 17,
	Parent = gachaModal,
})

local loadoutModal = Instance.new("Frame")
loadoutModal.Name = "LoadoutModal"
loadoutModal.AnchorPoint = Vector2.new(0.5, 0.5)
loadoutModal.Position = UDim2.fromScale(0.5, 0.5)
loadoutModal.Size = UDim2.new(0, 520, 0, 380)
loadoutModal.BackgroundColor3 = COLORS.BgDark
loadoutModal.BackgroundTransparency = 0.04
loadoutModal.Visible = false
loadoutModal.ZIndex = 20
loadoutModal.Parent = screenGui
addCorner(loadoutModal, 16)
addStroke(loadoutModal, COLORS.Cyan, 2.5, 0.1)

local loadoutHeader = Instance.new("TextLabel")
loadoutHeader.BackgroundTransparency = 1
loadoutHeader.Position = UDim2.new(0, 20, 0, 12)
loadoutHeader.Size = UDim2.new(1, -80, 0, 36)
loadoutHeader.Font = Enum.Font.GothamBlack
loadoutHeader.Text = "BALL STYLE LOADOUT"
loadoutHeader.TextColor3 = COLORS.Cyan
loadoutHeader.TextSize = 20
loadoutHeader.TextXAlignment = Enum.TextXAlignment.Left
loadoutHeader.Parent = loadoutModal

local loadoutCloseBtn = makeButton({
	Name = "CloseBtn",
	Text = "X",
	Size = UDim2.fromOffset(36, 36),
	Position = UDim2.new(1, -14, 0, 12),
	AnchorPoint = Vector2.new(1, 0),
	BgColor = Color3.fromRGB(120, 30, 45),
	StrokeColor = COLORS.Crimson,
	TextSize = 16,
	Parent = loadoutModal,
})

local loadoutList = Instance.new("Frame")
loadoutList.Name = "LoadoutList"
loadoutList.BackgroundTransparency = 1
loadoutList.Position = UDim2.new(0, 18, 0, 58)
loadoutList.Size = UDim2.new(1, -36, 1, -74)
loadoutList.Parent = loadoutModal

local loadoutLayout = Instance.new("UIListLayout")
loadoutLayout.Padding = UDim.new(0, 10)
loadoutLayout.Parent = loadoutList

local loadoutRowButtons: { [string]: TextButton } = {}

--------------------------------------------------------------------------------
-- 4. IN-MATCH HUD (Narrow-viewport safe BossPanel 390x58 & HeartsPanel 152x38)
--------------------------------------------------------------------------------
local matchContainer = Instance.new("Frame")
matchContainer.Name = "MatchHUD"
matchContainer.BackgroundTransparency = 1
matchContainer.Size = UDim2.fromScale(1, 1)
matchContainer.Visible = false
matchContainer.Parent = screenGui

local bossPanel = Instance.new("Frame")
bossPanel.Name = "BossPanel"
bossPanel.AnchorPoint = Vector2.new(0.5, 0)
bossPanel.Position = UDim2.new(0.5, 0, 0, 52)
bossPanel.Size = UDim2.new(0, 390, 0, 58)
bossPanel.BackgroundColor3 = COLORS.BgDark
bossPanel.BackgroundTransparency = 0.12
bossPanel.Parent = matchContainer
addCorner(bossPanel, 12)
addStroke(bossPanel, COLORS.Crimson, 2, 0.2)

local bossNameLbl = Instance.new("TextLabel")
bossNameLbl.BackgroundTransparency = 1
bossNameLbl.Position = UDim2.new(0, 12, 0, 5)
bossNameLbl.Size = UDim2.new(0, 220, 0, 20)
bossNameLbl.Font = Enum.Font.GothamBlack
bossNameLbl.Text = "SHADOW SHOGUN"
bossNameLbl.TextColor3 = COLORS.TextMain
bossNameLbl.TextSize = 16
bossNameLbl.TextXAlignment = Enum.TextXAlignment.Left
bossNameLbl.Parent = bossPanel

local phaseBadge = Instance.new("TextLabel")
phaseBadge.Name = "PhaseBadge"
phaseBadge.AnchorPoint = Vector2.new(1, 0)
phaseBadge.Position = UDim2.new(1, -12, 0, 5)
phaseBadge.Size = UDim2.new(0, 112, 0, 20)
phaseBadge.BackgroundColor3 = Color3.fromRGB(45, 65, 110)
phaseBadge.Font = Enum.Font.GothamBlack
phaseBadge.Text = "PHASE 1"
phaseBadge.TextColor3 = COLORS.TextMain
phaseBadge.TextSize = 11
phaseBadge.Parent = bossPanel
addCorner(phaseBadge, 6)

local bossBarBg = Instance.new("Frame")
bossBarBg.Position = UDim2.new(0, 12, 0, 31)
bossBarBg.Size = UDim2.new(1, -24, 0, 18)
bossBarBg.BackgroundColor3 = Color3.fromRGB(32, 18, 26)
bossBarBg.Parent = bossPanel
addCorner(bossBarBg, 6)

local bossBarFill = Instance.new("Frame")
bossBarFill.Name = "Fill"
bossBarFill.Size = UDim2.fromScale(1, 1)
bossBarFill.BackgroundColor3 = COLORS.Crimson
bossBarFill.Parent = bossBarBg
addCorner(bossBarFill, 6)

local bossHpText = Instance.new("TextLabel")
bossHpText.BackgroundTransparency = 1
bossHpText.Size = UDim2.fromScale(1, 1)
bossHpText.Font = Enum.Font.GothamBlack
bossHpText.Text = "2500 / 2500 HP"
bossHpText.TextColor3 = COLORS.TextMain
bossHpText.TextSize = 11
bossHpText.TextStrokeTransparency = 0.4
bossHpText.ZIndex = 3
bossHpText.Parent = bossBarBg

local heartsPanel = Instance.new("Frame")
heartsPanel.Name = "HeartsPanel"
heartsPanel.Position = UDim2.new(0, 14, 0, 56)
heartsPanel.Size = UDim2.new(0, 152, 0, 38)
heartsPanel.BackgroundColor3 = COLORS.BgDark
heartsPanel.BackgroundTransparency = 0.14
heartsPanel.Parent = matchContainer
addCorner(heartsPanel, 10)
addStroke(heartsPanel, COLORS.Crimson, 1.5, 0.35)

local heartsLayout = Instance.new("UIListLayout")
heartsLayout.FillDirection = Enum.FillDirection.Horizontal
heartsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
heartsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
heartsLayout.Padding = UDim.new(0, 4)
heartsLayout.Parent = heartsPanel

local heartLabels: { TextLabel } = {}
for i = 1, GameConfig.TEAM_MAX_HEARTS do
	local h = Instance.new("TextLabel")
	h.Name = "Heart" .. tostring(i)
	h.BackgroundTransparency = 1
	h.Size = UDim2.fromOffset(22, 22)
	h.Font = Enum.Font.GothamBlack
	h.Text = "♥"
	h.TextColor3 = COLORS.Crimson
	h.TextSize = 20
	h.Parent = heartsPanel
	table.insert(heartLabels, h)
end

local comboBadge = Instance.new("TextLabel")
comboBadge.Name = "ComboBadge"
comboBadge.Position = UDim2.new(0, 14, 0, 100)
comboBadge.Size = UDim2.new(0, 138, 0, 30)
comboBadge.BackgroundColor3 = COLORS.BgDark
comboBadge.BackgroundTransparency = 0.15
comboBadge.Font = Enum.Font.GothamBlack
comboBadge.Text = "0x COMBO"
comboBadge.TextColor3 = COLORS.Gold
comboBadge.TextSize = 15
comboBadge.Visible = false
comboBadge.Parent = matchContainer
addCorner(comboBadge, 8)
addStroke(comboBadge, COLORS.Gold, 1.5, 0.2)

local stunnedBadge = Instance.new("TextLabel")
stunnedBadge.Name = "StunnedBadge"
stunnedBadge.AnchorPoint = Vector2.new(0.5, 1)
stunnedBadge.Position = UDim2.new(0.5, 0, 1, -146)
stunnedBadge.Size = UDim2.new(0, 220, 0, 36)
stunnedBadge.BackgroundColor3 = Color3.fromRGB(130, 18, 36)
stunnedBadge.BackgroundTransparency = 0.08
stunnedBadge.Font = Enum.Font.GothamBlack
stunnedBadge.Text = "STUNNED! (LOCKED)"
stunnedBadge.TextColor3 = COLORS.TextMain
stunnedBadge.TextSize = 16
stunnedBadge.Visible = false
stunnedBadge.Parent = matchContainer
addCorner(stunnedBadge, 10)
addStroke(stunnedBadge, COLORS.Crimson, 2, 0.05)

local combatDock = Instance.new("Frame")
combatDock.Name = "CombatDock"
combatDock.AnchorPoint = Vector2.new(0.5, 1)
combatDock.Position = UDim2.new(0.5, 0, 1, -14)
combatDock.Size = UDim2.new(0, 600, 0, 122)
combatDock.BackgroundColor3 = COLORS.BgDark
combatDock.BackgroundTransparency = 0.14
combatDock.Parent = matchContainer
addCorner(combatDock, 16)
addStroke(combatDock, COLORS.StrokeSubtle, 2, 0.25)

local barsRow = Instance.new("Frame")
barsRow.BackgroundTransparency = 1
barsRow.Position = UDim2.new(0, 14, 0, 10)
barsRow.Size = UDim2.new(1, -28, 0, 22)
barsRow.Parent = combatDock

local energyBarBg = Instance.new("Frame")
energyBarBg.Position = UDim2.fromScale(0, 0)
energyBarBg.Size = UDim2.new(0.58, -6, 1, 0)
energyBarBg.BackgroundColor3 = Color3.fromRGB(16, 30, 46)
energyBarBg.Parent = barsRow
addCorner(energyBarBg, 6)
addStroke(energyBarBg, COLORS.Cyan, 1, 0.4)

local energyBarFill = Instance.new("Frame")
energyBarFill.Size = UDim2.fromScale(0, 1)
energyBarFill.BackgroundColor3 = COLORS.Cyan
energyBarFill.Parent = energyBarBg
addCorner(energyBarFill, 6)

local energyText = Instance.new("TextLabel")
energyText.BackgroundTransparency = 1
energyText.Size = UDim2.fromScale(1, 1)
energyText.Font = Enum.Font.GothamBlack
energyText.Text = "ENERGY 0 / 100"
energyText.TextColor3 = COLORS.TextMain
energyText.TextSize = 11
energyText.TextStrokeTransparency = 0.4
energyText.ZIndex = 3
energyText.Parent = energyBarBg

local syncBarBg = Instance.new("Frame")
syncBarBg.Position = UDim2.new(0.58, 6, 0, 0)
syncBarBg.Size = UDim2.new(0.42, -6, 1, 0)
syncBarBg.BackgroundColor3 = Color3.fromRGB(40, 34, 16)
syncBarBg.Parent = barsRow
addCorner(syncBarBg, 6)
addStroke(syncBarBg, COLORS.Gold, 1, 0.4)

local syncBarFill = Instance.new("Frame")
syncBarFill.Size = UDim2.fromScale(0, 1)
syncBarFill.BackgroundColor3 = COLORS.Gold
syncBarFill.Parent = syncBarBg
addCorner(syncBarFill, 6)

local syncText = Instance.new("TextLabel")
syncText.BackgroundTransparency = 1
syncText.Size = UDim2.fromScale(1, 1)
syncText.Font = Enum.Font.GothamBlack
syncText.Text = "TEAM SYNC 0%"
syncText.TextColor3 = COLORS.TextMain
syncText.TextSize = 11
syncText.TextStrokeTransparency = 0.4
syncText.ZIndex = 3
syncText.Parent = syncBarBg

local skillsRow = Instance.new("Frame")
skillsRow.BackgroundTransparency = 1
skillsRow.Position = UDim2.new(0, 14, 0, 40)
skillsRow.Size = UDim2.new(1, -28, 0, 72)
skillsRow.Parent = combatDock

local skillsLayout = Instance.new("UIListLayout")
skillsLayout.FillDirection = Enum.FillDirection.Horizontal
skillsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
skillsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
skillsLayout.Padding = UDim.new(0, 8)
skillsLayout.Parent = skillsRow

type SkillCardRef = {
	Button: TextButton,
	Stroke: UIStroke,
	KeyBadge: TextLabel,
	NameLabel: TextLabel,
	CostLabel: TextLabel,
	Cost: number,
	UsesTeamGauge: boolean,
	Accent: Color3,
}

local skillCards: { [string]: SkillCardRef } = {}

local function createSkillCard(id: string, keyText: string, title: string, cost: number, accent: Color3, usesTeam: boolean, onClick: () -> ())
	local btn = Instance.new("TextButton")
	btn.Name = id .. "Card"
	btn.Size = UDim2.new(0, 108, 0, 68)
	btn.BackgroundColor3 = COLORS.BgCard
	btn.AutoButtonColor = true
	btn.Text = ""
	btn.Parent = skillsRow
	addCorner(btn, 10)
	local stroke = addStroke(btn, COLORS.StrokeSubtle, 2, 0.35)

	local keyBadge = Instance.new("TextLabel")
	keyBadge.Position = UDim2.new(0, 6, 0, 5)
	keyBadge.Size = UDim2.new(0, 32, 0, 18)
	keyBadge.BackgroundColor3 = accent
	keyBadge.Font = Enum.Font.GothamBlack
	keyBadge.Text = keyText
	keyBadge.TextColor3 = COLORS.BgDark
	keyBadge.TextSize = 11
	keyBadge.Parent = btn
	addCorner(keyBadge, 5)

	local costLbl = Instance.new("TextLabel")
	costLbl.AnchorPoint = Vector2.new(1, 0)
	costLbl.Position = UDim2.new(1, -6, 0, 5)
	costLbl.Size = UDim2.new(0, 58, 0, 18)
	costLbl.BackgroundTransparency = 1
	costLbl.Font = Enum.Font.GothamBold
	costLbl.Text = if cost > 0 then (if usesTeam then "100%" else tostring(cost) .. " EN") else "READY"
	costLbl.TextColor3 = COLORS.TextMuted
	costLbl.TextSize = 10
	costLbl.TextXAlignment = Enum.TextXAlignment.Right
	costLbl.Parent = btn

	local nameLbl = Instance.new("TextLabel")
	nameLbl.BackgroundTransparency = 1
	nameLbl.Position = UDim2.new(0, 5, 0, 26)
	nameLbl.Size = UDim2.new(1, -10, 0, 38)
	nameLbl.Font = Enum.Font.GothamBlack
	nameLbl.Text = title
	nameLbl.TextColor3 = COLORS.TextMain
	nameLbl.TextSize = 11
	nameLbl.TextWrapped = true
	nameLbl.Parent = btn

	btn.MouseButton1Click:Connect(onClick)

	skillCards[id] = {
		Button = btn,
		Stroke = stroke,
		KeyBadge = keyBadge,
		NameLabel = nameLbl,
		CostLabel = costLbl,
		Cost = cost,
		UsesTeamGauge = usesTeam,
		Accent = accent,
	}
end

createSkillCard("Q", "Q", "Bandana Oni Giri", 35, COLORS.Emerald, false, function()
	TriggerUltimate:FireServer("Q")
end)
createSkillCard("E", "E", "Dragon Twister", 55, COLORS.Cyan, false, function()
	TriggerUltimate:FireServer("E")
end)
createSkillCard("R", "R", "Asura: 9-Sword", 75, COLORS.Purple, false, function()
	TriggerUltimate:FireServer("R")
end)
createSkillCard("TeamSync", "F", "TEAM SYNC", GameConfig.Ultimates.TeamSync.Cost, COLORS.Gold, true, function()
	TriggerTeamSync:FireServer()
end)
createSkillCard("Dash", "SPC", "DASH", 0, COLORS.Emerald, false, function()
	TriggerDash:FireServer(0)
end)

local function refreshHeroSkillDock()
	local hero = GameConfig.HeroById[equippedHeroId] or GameConfig.Heroes[1]
	if not hero then
		return
	end
	for _, key in ipairs({ "Q", "E", "R" }) do
		local skill = hero.Skills[key]
		local card = skillCards[key]
		if skill and card then
			card.NameLabel.Text = skill.Name
			card.Cost = skill.Cost
			card.Accent = skill.Color
			card.KeyBadge.BackgroundColor3 = skill.Color
			card.CostLabel.Text = tostring(skill.Cost) .. " EN"
		end
	end
end

--------------------------------------------------------------------------------
-- 5. CINEMATIC MOVIE LETTERBOX BLACK BARS + DRAMATIC ANIME CUT-IN BANNER
--------------------------------------------------------------------------------
local LETTERBOX_HEIGHT = 86

local letterboxTop = Instance.new("Frame")
letterboxTop.Name = "LetterboxTop"
letterboxTop.Position = UDim2.new(0, 0, 0, -LETTERBOX_HEIGHT)
letterboxTop.Size = UDim2.new(1, 0, 0, LETTERBOX_HEIGHT)
letterboxTop.BackgroundColor3 = Color3.new(0, 0, 0)
letterboxTop.BorderSizePixel = 0
letterboxTop.ZIndex = 45
letterboxTop.Parent = screenGui

local letterboxBottom = Instance.new("Frame")
letterboxBottom.Name = "LetterboxBottom"
letterboxBottom.AnchorPoint = Vector2.new(0, 1)
letterboxBottom.Position = UDim2.new(0, 0, 1, LETTERBOX_HEIGHT)
letterboxBottom.Size = UDim2.new(1, 0, 0, LETTERBOX_HEIGHT)
letterboxBottom.BackgroundColor3 = Color3.new(0, 0, 0)
letterboxBottom.BorderSizePixel = 0
letterboxBottom.ZIndex = 45
letterboxBottom.Parent = screenGui

local cutInBanner = Instance.new("Frame")
cutInBanner.Name = "AnimeCutInBanner"
cutInBanner.AnchorPoint = Vector2.new(0.5, 0.5)
cutInBanner.Position = UDim2.new(-0.5, 0, 0.34, 0)
cutInBanner.Size = UDim2.new(1, 0, 0, 114)
cutInBanner.BackgroundColor3 = Color3.fromRGB(10, 12, 22)
cutInBanner.BackgroundTransparency = 0.08
cutInBanner.Visible = false
cutInBanner.ZIndex = 48
cutInBanner.Parent = screenGui

local cutInTopLine = Instance.new("Frame")
cutInTopLine.Size = UDim2.new(1, 0, 0, 4)
cutInTopLine.BackgroundColor3 = COLORS.Emerald
cutInTopLine.BorderSizePixel = 0
cutInTopLine.ZIndex = 49
cutInTopLine.Parent = cutInBanner

local cutInBottomLine = Instance.new("Frame")
cutInBottomLine.AnchorPoint = Vector2.new(0, 1)
cutInBottomLine.Position = UDim2.fromScale(0, 1)
cutInBottomLine.Size = UDim2.new(1, 0, 0, 4)
cutInBottomLine.BackgroundColor3 = COLORS.Emerald
cutInBottomLine.BorderSizePixel = 0
cutInBottomLine.ZIndex = 49
cutInBottomLine.Parent = cutInBanner

local cutInKanji = Instance.new("TextLabel")
cutInKanji.BackgroundTransparency = 1
cutInKanji.Position = UDim2.new(0, 0, 0, 8)
cutInKanji.Size = UDim2.new(1, 0, 0, 54)
cutInKanji.Font = Enum.Font.GothamBlack
cutInKanji.Text = "三刀流 • 鬼斬り"
cutInKanji.TextColor3 = COLORS.Emerald
cutInKanji.TextSize = 42
cutInKanji.TextStrokeColor3 = Color3.new(0, 0, 0)
cutInKanji.TextStrokeTransparency = 0.1
cutInKanji.ZIndex = 50
cutInKanji.Parent = cutInBanner

local cutInName = Instance.new("TextLabel")
cutInName.BackgroundTransparency = 1
cutInName.Position = UDim2.new(0, 0, 0, 62)
cutInName.Size = UDim2.new(1, 0, 0, 38)
cutInName.Font = Enum.Font.GothamBlack
cutInName.Text = "BANDANA ONI GIRI  //  SANTORYU SWORDSMAN"
cutInName.TextColor3 = COLORS.TextMain
cutInName.TextSize = 20
cutInName.TextStrokeColor3 = Color3.new(0, 0, 0)
cutInName.TextStrokeTransparency = 0.25
cutInName.ZIndex = 50
cutInName.Parent = cutInBanner

local cutInToken = 0
local isLetterboxActive = false

local function playAnimeCutIn(kanjiText: string, skillName: string, heroName: string, accentColor: Color3, holdDuration: number?, showLetterbox: boolean?)
	cutInToken += 1
	local myToken = cutInToken
	local hold = holdDuration or 1.2

	cutInTopLine.BackgroundColor3 = accentColor
	cutInBottomLine.BackgroundColor3 = accentColor
	cutInKanji.Text = if kanjiText ~= "" then kanjiText else string.upper(skillName)
	cutInKanji.TextColor3 = accentColor
	cutInName.Text = string.upper(skillName) .. "  //  " .. string.upper(heroName)

	local yScale = if showLetterbox then 0.24 else 0.34
	cutInBanner.Position = UDim2.new(-0.6, 0, yScale, 0)
	cutInBanner.Visible = true

	TweenService:Create(cutInBanner, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, yScale, 0),
	}):Play()

	if showLetterbox then
		isLetterboxActive = true
		matchContainer.Visible = false
		TweenService:Create(letterboxTop, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, 0, 0, 0),
		}):Play()
		TweenService:Create(letterboxBottom, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, 0, 1, 0),
		}):Play()
	end

	task.delay(hold, function()
		if myToken ~= cutInToken then
			return
		end
		local outTween = TweenService:Create(cutInBanner, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = UDim2.new(1.6, 0, cutInBanner.Position.Y.Scale, 0),
		})
		outTween:Play()
		outTween.Completed:Connect(function()
			if myToken == cutInToken then
				cutInBanner.Visible = false
			end
		end)

		if showLetterbox then
			isLetterboxActive = false
			if lastState == "Playing" then
				matchContainer.Visible = true
			end
			TweenService:Create(letterboxTop, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(0, 0, 0, -LETTERBOX_HEIGHT),
			}):Play()
			TweenService:Create(letterboxBottom, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.new(0, 0, 1, LETTERBOX_HEIGHT),
			}):Play()
		end
	end)
end

VFXEvent.OnClientEvent:Connect(function(effectType: any, data: any)
	if effectType ~= "HeroUltimate" or type(data) ~= "table" then
		return
	end
	local heroId = data.HeroId or equippedHeroId
	local heroCfg = GameConfig.HeroById[heroId]
	local skillKey = data.SkillKey or "Q"
	local skillCfg = if heroCfg then heroCfg.Skills[skillKey] else nil

	local kanji = data.Kanji or (if skillCfg then skillCfg.Kanji else "")
	local sName = data.Name or (if skillCfg then skillCfg.Name else "ANIME ULTIMATE")
	local hName = if heroCfg then heroCfg.Name else tostring(heroId)
	local accent = if typeof(data.Color) == "Color3" then data.Color elseif skillCfg then skillCfg.Color else COLORS.Gold

	playAnimeCutIn(kanji, sName, hName, accent, 1.15, false)
end)

CutsceneEvent.OnClientEvent:Connect(function(data: any)
	if type(data) ~= "table" then
		return
	end
	local heroId = data.HeroId or equippedHeroId
	local heroCfg = GameConfig.HeroById[heroId]
	local skillCfg = if heroCfg then heroCfg.Skills.R else nil

	local kanji = data.Kanji or (if skillCfg then skillCfg.Kanji else "")
	local sName = data.Name or (if skillCfg then skillCfg.Name else "AWAKENED ULTIMATE")
	local hName = if heroCfg then heroCfg.Name else tostring(heroId)
	local accent = if typeof(data.Color) == "Color3" then data.Color elseif skillCfg then skillCfg.Color else COLORS.Gold
	local dur = if type(data.Duration) == "number" then data.Duration else 2.5

	playAnimeCutIn(kanji, sName, hName, accent, math.max(1.5, dur - 0.15), true)
end)

--------------------------------------------------------------------------------
-- 6. VICTORY / DEFEAT BANNER OVERLAY
--------------------------------------------------------------------------------
local resultOverlay = Instance.new("Frame")
resultOverlay.Name = "ResultOverlay"
resultOverlay.AnchorPoint = Vector2.new(0.5, 0.5)
resultOverlay.Position = UDim2.fromScale(0.5, 0.45)
resultOverlay.Size = UDim2.new(0, 460, 0, 190)
resultOverlay.BackgroundColor3 = COLORS.BgDark
resultOverlay.BackgroundTransparency = 0.06
resultOverlay.Visible = false
resultOverlay.ZIndex = 30
resultOverlay.Parent = screenGui
addCorner(resultOverlay, 18)
local resultStroke = addStroke(resultOverlay, COLORS.Gold, 3, 0.05)

local resultTitle = Instance.new("TextLabel")
resultTitle.BackgroundTransparency = 1
resultTitle.Position = UDim2.new(0, 0, 0, 22)
resultTitle.Size = UDim2.new(1, 0, 0, 54)
resultTitle.Font = Enum.Font.GothamBlack
resultTitle.Text = "VICTORY!"
resultTitle.TextColor3 = COLORS.Gold
resultTitle.TextSize = 44
resultTitle.Parent = resultOverlay

local resultCoinsLbl = Instance.new("TextLabel")
resultCoinsLbl.BackgroundTransparency = 1
resultCoinsLbl.Position = UDim2.new(0, 0, 0, 86)
resultCoinsLbl.Size = UDim2.new(1, 0, 0, 36)
resultCoinsLbl.Font = Enum.Font.GothamBlack
resultCoinsLbl.Text = "+250 COINS EARNED"
resultCoinsLbl.TextColor3 = COLORS.TextMain
resultCoinsLbl.TextSize = 22
resultCoinsLbl.Parent = resultOverlay

local resultSubLbl = Instance.new("TextLabel")
resultSubLbl.BackgroundTransparency = 1
resultSubLbl.Position = UDim2.new(0, 0, 0, 134)
resultSubLbl.Size = UDim2.new(1, 0, 0, 26)
resultSubLbl.Font = Enum.Font.GothamMedium
resultSubLbl.Text = "Returning to Ninja Dojo..."
resultSubLbl.TextColor3 = COLORS.TextMuted
resultSubLbl.TextSize = 14
resultSubLbl.Parent = resultOverlay

--------------------------------------------------------------------------------
-- PROFILE & MODAL SYNC LOGIC
--------------------------------------------------------------------------------
local function updateProfileUI()
	coinLabel.Text = string.format("COINS: %d", profileCoins)

	local equippedCfg = GameConfig.GachaPool.ById[equippedStyleId] or GameConfig.GachaPool.BallStyles[1]
	if equippedCfg then
		equippedDot.BackgroundColor3 = equippedCfg.Color
		equippedLabel.Text = equippedCfg.Name
	end

	local heroCfg = GameConfig.HeroById[equippedHeroId] or GameConfig.Heroes[1]
	if heroCfg then
		heroPillLabel.Text = heroCfg.Name
		heroPillLabel.TextColor3 = heroCfg.Color
		heroPillStroke.Color = heroCfg.Color
	end

	for hId, btn in pairs(heroSelectButtons) do
		local isSelected = hId == equippedHeroId
		local hCfg = GameConfig.HeroById[hId]
		if isSelected then
			btn.Text = "SELECTED"
			btn.BackgroundColor3 = Color3.fromRGB(25, 115, 75)
			btn.Active = false
			if heroCardStrokes[hId] and hCfg then
				heroCardStrokes[hId].Thickness = 3
				heroCardStrokes[hId].Transparency = 0
			end
		else
			btn.Text = "SELECT HERO"
			btn.BackgroundColor3 = Color3.fromRGB(35, 55, 90)
			btn.Active = true
			if heroCardStrokes[hId] then
				heroCardStrokes[hId].Thickness = 1.5
				heroCardStrokes[hId].Transparency = 0.4
			end
		end
	end

	for styleId, btn in pairs(loadoutRowButtons) do
		local isUnlocked = unlockedSet[styleId] == true
		local isEquipped = styleId == equippedStyleId
		if isEquipped then
			btn.Text = "EQUIPPED"
			btn.BackgroundColor3 = Color3.fromRGB(25, 115, 75)
			btn.Active = false
		elseif isUnlocked then
			btn.Text = "EQUIP"
			btn.BackgroundColor3 = Color3.fromRGB(30, 115, 165)
			btn.Active = true
		else
			btn.Text = "LOCKED"
			btn.BackgroundColor3 = Color3.fromRGB(40, 44, 58)
			btn.Active = false
		end
	end

	refreshHeroSkillDock()
end

local function applyProfileData(data: any)
	if type(data) ~= "table" then
		return
	end
	local coins = data.Coins or data.coins
	if type(coins) == "number" then
		profileCoins = coins
	end

	local equipped = data.EquippedStyle or data.equippedStyle
	if type(equipped) == "string" and GameConfig.GachaPool.ById[equipped] then
		equippedStyleId = equipped
	end

	local hero = data.EquippedHero or data.equippedHero
	if type(hero) == "string" and GameConfig.HeroById[hero] then
		equippedHeroId = hero
	end

	local unlocked = data.UnlockedStyles or data.unlockedStyles
	if type(unlocked) == "table" then
		unlockedSet = { [GameConfig.GachaPool.StarterId] = true }
		for k, v in pairs(unlocked) do
			if type(k) == "number" and type(v) == "string" then
				unlockedSet[v] = true
			elseif type(k) == "string" and v == true then
				unlockedSet[k] = true
			end
		end
	end

	updateProfileUI()
end

local function fetchProfileAsync()
	task.spawn(function()
		local ok, result = pcall(function()
			return GetProfile:InvokeServer()
		end)
		if ok and type(result) == "table" then
			applyProfileData(result)
		end
	end)
end

-- Populate all 16 Hero Cards (filtered by Franchise tab — 4 side-by-side per tab)
for _, hero in ipairs(GameConfig.Heroes) do
	local card = Instance.new("Frame")
	card.Name = hero.Id .. "Card"
	card.Size = UDim2.new(0, 172, 1, 0)
	card.BackgroundColor3 = COLORS.BgCard
	card.Parent = heroCardsRow
	addCorner(card, 12)
	local cStroke = addStroke(card, hero.Color, 1.5, 0.35)
	heroCardStrokes[hero.Id] = cStroke
	heroCardsById[hero.Id] = {
		Frame = card,
		Franchise = hero.Franchise or franchises[1].Id,
	}

	local accentBar = Instance.new("Frame")
	accentBar.Size = UDim2.new(1, 0, 0, 5)
	accentBar.BackgroundColor3 = hero.Color
	accentBar.BorderSizePixel = 0
	accentBar.Parent = card
	addCorner(accentBar, 4)

	local hName = Instance.new("TextLabel")
	hName.BackgroundTransparency = 1
	hName.Position = UDim2.new(0, 8, 0, 11)
	hName.Size = UDim2.new(1, -16, 0, 22)
	hName.Font = Enum.Font.GothamBlack
	hName.Text = hero.Name
	hName.TextColor3 = hero.Color
	hName.TextSize = 13
	hName.TextTruncate = Enum.TextTruncate.AtEnd
	hName.Parent = card

	local hRef = Instance.new("TextLabel")
	hRef.BackgroundTransparency = 1
	hRef.Position = UDim2.new(0, 8, 0, 32)
	hRef.Size = UDim2.new(1, -16, 0, 16)
	hRef.Font = Enum.Font.GothamBold
	hRef.Text = hero.AnimeRef or ""
	hRef.TextColor3 = COLORS.TextMuted
	hRef.TextSize = 11
	hRef.TextTruncate = Enum.TextTruncate.AtEnd
	hRef.Parent = card

	local skillList = Instance.new("Frame")
	skillList.BackgroundTransparency = 1
	skillList.Position = UDim2.new(0, 8, 0, 54)
	skillList.Size = UDim2.new(1, -16, 0, 240)
	skillList.Parent = card

	local sLayout = Instance.new("UIListLayout")
	sLayout.Padding = UDim.new(0, 7)
	sLayout.Parent = skillList

	for _, key in ipairs({ "Q", "E", "R" }) do
		local sk = hero.Skills[key]
		if sk then
			local skBox = Instance.new("Frame")
			skBox.Size = UDim2.new(1, 0, 0, 72)
			skBox.BackgroundColor3 = COLORS.BgDark
			skBox.Parent = skillList
			addCorner(skBox, 8)
			addStroke(skBox, sk.Color, 1, 0.4)

			local skHead = Instance.new("TextLabel")
			skHead.BackgroundTransparency = 1
			skHead.Position = UDim2.new(0, 6, 0, 4)
			skHead.Size = UDim2.new(1, -12, 0, 16)
			skHead.Font = Enum.Font.GothamBlack
			skHead.Text = string.format("[%s] %d EN", key, sk.Cost)
			skHead.TextColor3 = sk.Color
			skHead.TextSize = 10
			skHead.TextXAlignment = Enum.TextXAlignment.Left
			skHead.Parent = skBox

			local skName = Instance.new("TextLabel")
			skName.BackgroundTransparency = 1
			skName.Position = UDim2.new(0, 6, 0, 20)
			skName.Size = UDim2.new(1, -12, 0, 26)
			skName.Font = Enum.Font.GothamBlack
			skName.Text = sk.Name
			skName.TextColor3 = COLORS.TextMain
			skName.TextSize = 11
			skName.TextWrapped = true
			skName.TextXAlignment = Enum.TextXAlignment.Left
			skName.Parent = skBox

			local skKanji = Instance.new("TextLabel")
			skKanji.BackgroundTransparency = 1
			skKanji.Position = UDim2.new(0, 6, 0, 49)
			skKanji.Size = UDim2.new(1, -12, 0, 18)
			skKanji.Font = Enum.Font.GothamBold
			skKanji.Text = sk.Kanji or ""
			skKanji.TextColor3 = COLORS.TextMuted
			skKanji.TextSize = 10
			skKanji.TextTruncate = Enum.TextTruncate.AtEnd
			skKanji.TextXAlignment = Enum.TextXAlignment.Left
			skKanji.Parent = skBox
		end
	end

	local selectBtn = makeButton({
		Name = "SelectHeroBtn",
		Text = "SELECT HERO",
		Size = UDim2.new(1, -16, 0, 36),
		Position = UDim2.new(0.5, 0, 1, -10),
		AnchorPoint = Vector2.new(0.5, 1),
		BgColor = Color3.fromRGB(35, 55, 90),
		StrokeColor = hero.Color,
		TextSize = 13,
		Parent = card,
	})
	heroSelectButtons[hero.Id] = selectBtn

	selectBtn.MouseButton1Click:Connect(function()
		if equippedHeroId == hero.Id then
			return
		end
		selectBtn.Text = "..."
		task.spawn(function()
			local ok, res = pcall(function()
				return EquipHero:InvokeServer(hero.Id)
			end)
			if ok then
				if type(res) == "table" then
					if res.success == true or res.Success == true then
						equippedHeroId = hero.Id
					end
					applyProfileData(res.profile or res.Profile or res)
				elseif res == true then
					equippedHeroId = hero.Id
				end
			end
			updateProfileUI()
		end)
	end)
end

-- Populate Loadout modal rows
for _, style in ipairs(GameConfig.GachaPool.BallStyles) do
	local row = Instance.new("Frame")
	row.Name = style.Id
	row.Size = UDim2.new(1, 0, 0, 50)
	row.BackgroundColor3 = COLORS.BgCard
	row.Parent = loadoutList
	addCorner(row, 10)
	addStroke(row, RARITY_COLORS[style.Rarity] or COLORS.StrokeSubtle, 1.5, 0.35)

	local swatch = Instance.new("Frame")
	swatch.AnchorPoint = Vector2.new(0, 0.5)
	swatch.Position = UDim2.new(0, 12, 0.5, 0)
	swatch.Size = UDim2.fromOffset(26, 26)
	swatch.BackgroundColor3 = style.Color
	swatch.Parent = row
	addCorner(swatch, 13)
	addStroke(swatch, Color3.new(1, 1, 1), 1.5, 0.3)

	local nameLbl = Instance.new("TextLabel")
	nameLbl.BackgroundTransparency = 1
	nameLbl.Position = UDim2.new(0, 48, 0, 6)
	nameLbl.Size = UDim2.new(0, 260, 0, 20)
	nameLbl.Font = Enum.Font.GothamBlack
	nameLbl.Text = style.Name
	nameLbl.TextColor3 = COLORS.TextMain
	nameLbl.TextSize = 14
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.Parent = row

	local bonusLbl = Instance.new("TextLabel")
	bonusLbl.BackgroundTransparency = 1
	bonusLbl.Position = UDim2.new(0, 48, 0, 26)
	bonusLbl.Size = UDim2.new(0, 270, 0, 16)
	bonusLbl.Font = Enum.Font.GothamMedium
	bonusLbl.Text = style.BonusText or ""
	bonusLbl.TextColor3 = COLORS.TextMuted
	bonusLbl.TextSize = 12
	bonusLbl.TextXAlignment = Enum.TextXAlignment.Left
	bonusLbl.Parent = row

	local equipBtn = makeButton({
		Name = "EquipBtn",
		Text = "LOCKED",
		Size = UDim2.new(0, 104, 0, 32),
		Position = UDim2.new(1, -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BgColor = Color3.fromRGB(40, 44, 58),
		StrokeColor = COLORS.Cyan,
		TextSize = 13,
		Parent = row,
	})

	loadoutRowButtons[style.Id] = equipBtn

	equipBtn.MouseButton1Click:Connect(function()
		if not unlockedSet[style.Id] or equippedStyleId == style.Id then
			return
		end
		equipBtn.Text = "..."
		task.spawn(function()
			local ok, res = pcall(function()
				return EquipBallStyle:InvokeServer(style.Id)
			end)
			if ok then
				if type(res) == "table" then
					if res.success == true or res.Success == true then
						equippedStyleId = style.Id
					end
					applyProfileData(res.profile or res.Profile or res)
				elseif res == true then
					equippedStyleId = style.Id
				end
			end
			updateProfileUI()
		end)
	end)
end

local function closeAllModals()
	heroModal.Visible = false
	gachaModal.Visible = false
	loadoutModal.Visible = false
end

local function openHeroModal()
	closeAllModals()
	local currentHero = GameConfig.HeroById[equippedHeroId]
	if currentHero and currentHero.Franchise and franchiseTabButtons[currentHero.Franchise] then
		selectFranchiseTab(currentHero.Franchise)
	else
		selectFranchiseTab(selectedFranchiseId)
	end
	heroModal.Visible = true
	fetchProfileAsync()
end

local function openGachaModal()
	closeAllModals()
	gachaModal.Visible = true
	fetchProfileAsync()
end

local function openLoadoutModal()
	closeAllModals()
	loadoutModal.Visible = true
	fetchProfileAsync()
end

openHeroesBtn.MouseButton1Click:Connect(openHeroModal)
openGachaBtn.MouseButton1Click:Connect(openGachaModal)
openLoadoutBtn.MouseButton1Click:Connect(openLoadoutModal)
heroCloseBtn.MouseButton1Click:Connect(closeAllModals)
gachaCloseBtn.MouseButton1Click:Connect(closeAllModals)
loadoutCloseBtn.MouseButton1Click:Connect(closeAllModals)

startSoloBtn.MouseButton1Click:Connect(function()
	closeAllModals()
	QuickStartSolo:FireServer()
end)

leaveQueueBtn.MouseButton1Click:Connect(function()
	LeaveQueue:FireServer()
end)

rollGachaBtn.MouseButton1Click:Connect(function()
	if isRollingGacha then
		return
	end
	isRollingGacha = true
	rollGachaBtn.Text = "ROLLING..."
	gachaResultBanner.Text = "Summoning Ninja Spirit Orb..."
	gachaResultBanner.TextColor3 = COLORS.Gold

	task.spawn(function()
		local ok, res = pcall(function()
			return RollGacha:InvokeServer()
		end)

		if ok and type(res) == "table" then
			local success = res.success == true or res.Success == true
			if success then
				local styleId = res.styleId or res.StyleId or (type(res.style) == "table" and res.style.Id) or (type(res.Style) == "table" and res.Style.Id)
				local styleCfg = if type(styleId) == "string" then GameConfig.GachaPool.ById[styleId] else nil
				local isDup = res.isDuplicate == true or res.IsDuplicate == true or res.duplicate == true
				local refund = res.refund or res.Refund or 50

				if type(styleId) == "string" then
					unlockedSet[styleId] = true
				end
				applyProfileData(res.profile or res.Profile or res)

				local displayName = if styleCfg then styleCfg.Name else tostring(styleId or "Orb")
				local rarity = if styleCfg then string.upper(styleCfg.Rarity) else ""
				if isDup then
					gachaResultBanner.Text = string.format("[%s] %s (DUPLICATE! +%d Coins)", rarity, displayName, refund)
					gachaResultBanner.TextColor3 = COLORS.Cyan
				else
					gachaResultBanner.Text = string.format("NEW! [%s] %s UNLOCKED!", rarity, displayName)
					gachaResultBanner.TextColor3 = if styleCfg then (RARITY_COLORS[styleCfg.Rarity] or COLORS.Gold) else COLORS.Gold
				end
			else
				local errMsg = res.message or res.Message or res.error or "Not enough Coins!"
				gachaResultBanner.Text = tostring(errMsg)
				gachaResultBanner.TextColor3 = COLORS.Crimson
			end
		else
			gachaResultBanner.Text = "Gacha roll failed — please try again."
			gachaResultBanner.TextColor3 = COLORS.Crimson
		end

		rollGachaBtn.Text = string.format("ROLL (%d COINS)", GameConfig.GachaPool.ROLL_COST)
		isRollingGacha = false
		updateProfileUI()
	end)
end)

--------------------------------------------------------------------------------
-- PROXIMITY PROMPT HOOKS
--------------------------------------------------------------------------------
task.spawn(function()
	local world = Workspace:WaitForChild("World", 15)
	if not world then
		return
	end
	local lobby = world:WaitForChild("Lobby", 15)
	if not lobby then
		return
	end

	local function bindPrompt(containerName: string, promptName: string, callback: () -> ())
		local target = lobby:WaitForChild(containerName, 10)
		if not target then
			return
		end
		local prompt = target:FindFirstChild(promptName, true)
		if not prompt then
			prompt = target:FindFirstChildWhichIsA("ProximityPrompt", true)
		end
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Triggered:Connect(function(triggerPlayer: Player)
				if triggerPlayer == localPlayer then
					callback()
				end
			end)
		end
	end

	bindPrompt("GachaShrine", "OpenGacha", openGachaModal)
	bindPrompt("LoadoutStand", "OpenLoadout", openLoadoutModal)
end)

--------------------------------------------------------------------------------
-- GAME STATE UPDATE LISTENER
--------------------------------------------------------------------------------
local function updateSkillCardGlow(energy: number, teamGauge: number, dashCooldown: number)
	for id, card in pairs(skillCards) do
		local ready = false
		if id == "Dash" then
			ready = dashCooldown <= 0.05
			card.CostLabel.Text = if ready then "READY" else string.format("%.1fs", dashCooldown)
		elseif card.UsesTeamGauge then
			ready = teamGauge >= card.Cost
		else
			ready = energy >= card.Cost
		end

		if ready then
			card.Stroke.Color = card.Accent
			card.Stroke.Transparency = 0
			card.Button.BackgroundTransparency = 0
			card.CostLabel.TextColor3 = card.Accent
		else
			card.Stroke.Color = COLORS.StrokeSubtle
			card.Stroke.Transparency = 0.45
			card.Button.BackgroundTransparency = 0.25
			card.CostLabel.TextColor3 = COLORS.TextMuted
		end
	end
end

GameStateUpdate.OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= "table" then
		return
	end

	local heroId = payload.HeroId or payload.heroId
	if type(heroId) == "string" and GameConfig.HeroById[heroId] and heroId ~= equippedHeroId then
		equippedHeroId = heroId
		updateProfileUI()
	end

	local state = payload.state or payload.State
	local stateChanged = type(state) == "string" and state ~= lastState
	if type(state) == "string" then
		lastState = state
	end

	if state == "Playing" then
		lobbyContainer.Visible = false
		closeAllModals()
		resultOverlay.Visible = false
		matchContainer.Visible = not isLetterboxActive
	elseif state == "Victory" or state == "Defeat" then
		matchContainer.Visible = false
		lobbyContainer.Visible = false
		closeAllModals()
		resultOverlay.Visible = true

		local isWin = state == "Victory"
		resultTitle.Text = if isWin then "VICTORY!" else "DEFEAT"
		resultTitle.TextColor3 = if isWin then COLORS.Gold else COLORS.Crimson
		resultStroke.Color = if isWin then COLORS.Gold else COLORS.Crimson

		local earned = payload.CoinsAwarded or payload.coinsAwarded or payload.coinsEarned or payload.CoinsEarned or payload.rewardCoins
			or (if isWin then GameConfig.Boss.ShadowShogun.RewardCoinsWin else GameConfig.Boss.ShadowShogun.RewardCoinsLoss)
		resultCoinsLbl.Text = string.format("+%d COINS EARNED", math.floor(earned))
		if stateChanged then
			fetchProfileAsync()
		end
	elseif state == "Lobby" or state == "Queue" then
		matchContainer.Visible = false
		resultOverlay.Visible = false
		lobbyContainer.Visible = true
		if stateChanged and state == "Lobby" then
			fetchProfileAsync()
		end
	end

	local queueCount = payload.QueueCount or payload.queueCount
	local queueTimer = payload.QueueCountdown or payload.queueCountdown
	local inQueue = payload.InQueue or payload.inQueue
	if state == "Queue" or (state == "Lobby" and (inQueue == true or (type(queueCount) == "number" and queueCount > 0 and type(queueTimer) == "number"))) then
		queueBanner.Visible = true
		queueText.Text = string.format(
			"RAID QUEUE: %d/%d (%ds)",
			queueCount or 1,
			GameConfig.QUEUE_MAX_PLAYERS,
			math.max(0, math.ceil(queueTimer or 0))
		)
	elseif state == "Lobby" then
		queueBanner.Visible = false
	end

	local bossHP = payload.bossHP or payload.BossHP
	local bossMaxHP = payload.bossMaxHP or payload.BossMaxHP or GameConfig.Boss.ShadowShogun.MaxHP
	if type(bossHP) == "number" and bossMaxHP > 0 then
		local ratio = math.clamp(bossHP / bossMaxHP, 0, 1)
		TweenService:Create(bossBarFill, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(ratio, 1),
		}):Play()
		bossHpText.Text = string.format("%d / %d HP", math.max(0, math.floor(bossHP + 0.5)), math.floor(bossMaxHP))
	end

	local phase = payload.phase or payload.Phase
	if type(phase) == "number" then
		if phase >= 2 then
			phaseBadge.Text = "PHASE 2 ENRAGE"
			phaseBadge.BackgroundColor3 = COLORS.Crimson
		else
			phaseBadge.Text = "PHASE 1"
			phaseBadge.BackgroundColor3 = Color3.fromRGB(45, 65, 110)
		end
	end

	local hearts = payload.hearts or payload.Hearts
	if type(hearts) == "number" then
		for i, lbl in ipairs(heartLabels) do
			lbl.TextColor3 = if i <= hearts then COLORS.Crimson else Color3.fromRGB(60, 65, 82)
		end
	end

	local combo = payload.combo or payload.Combo
	if type(combo) == "number" then
		if combo > 1 then
			comboBadge.Visible = true
			comboBadge.Text = string.format("%dx COMBO", combo)
		else
			comboBadge.Visible = false
		end
	end

	local uid = localPlayer.UserId
	local uidStr = tostring(uid)
	local personalEnergy = 0
	local dashCD = 0
	local stunnedFlag = false

	local energyField = if payload.Energy ~= nil then payload.Energy else payload.energy
	if type(energyField) == "number" then
		personalEnergy = energyField
	elseif type(energyField) == "table" then
		personalEnergy = energyField[uid] or energyField[uidStr] or 0
	end

	local dashField = if payload.DashCooldown ~= nil
		then payload.DashCooldown
		elseif payload.dashCooldown ~= nil then payload.dashCooldown
		elseif payload.DashCD ~= nil then payload.DashCD
		else payload.dashCD
	if type(dashField) == "number" then
		dashCD = dashField
	elseif type(dashField) == "table" then
		dashCD = dashField[uid] or dashField[uidStr] or 0
	end

	if payload.IsStunned == true or payload.isStunned == true then
		stunnedFlag = true
	end

	local playersField = payload.Players or payload.players
	if type(playersField) == "table" then
		local pData = playersField[uid] or playersField[uidStr]
		if type(pData) == "table" then
			if energyField == nil then
				personalEnergy = pData.Energy or pData.energy or personalEnergy
			end
			if dashField == nil then
				dashCD = pData.DashCooldown or pData.dashCooldown or pData.DashCD or pData.dashCD or dashCD
			end
			if pData.IsStunned == true or pData.isStunned == true then
				stunnedFlag = true
			end
		end
	end

	stunnedBadge.Visible = (state == "Playing") and stunnedFlag

	local teamGauge = payload.teamGauge or payload.TeamGauge or 0
	local energyRatio = math.clamp(personalEnergy / GameConfig.ENERGY_MAX, 0, 1)
	local syncRatio = math.clamp(teamGauge / GameConfig.TEAM_SYNC_MAX, 0, 1)

	energyBarFill.Size = UDim2.fromScale(energyRatio, 1)
	energyText.Text = string.format("ENERGY %d / %d", math.floor(personalEnergy), GameConfig.ENERGY_MAX)

	syncBarFill.Size = UDim2.fromScale(syncRatio, 1)
	syncText.Text = string.format("TEAM SYNC %d%%", math.floor(syncRatio * 100))

	updateSkillCardGlow(personalEnergy, teamGauge, dashCD)
end)

selectFranchiseTab(selectedFranchiseId)
updateProfileUI()
fetchProfileAsync()
