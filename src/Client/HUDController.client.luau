--!strict
-- HUDController.client.luau
-- Procedurally builds the stylized Anime ScreenGui ("AnimeBreakoutHUD"):
-- Lobby bar + HERO SELECT modal (TriplePirate / BlindfoldMage / Rubber Laugh Captain),
-- Gacha & Loadout modals, In-Match Boss HP / Hearts / Combo / Energy / Team Sync /
-- Dynamic Hero Ultimate skill cards (Q/E/R/F/Space), Stunned badge,
-- Dramatic Anime Cut-In Banner + Movie Letterbox Black Bars on 2.5s R Cutscenes,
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
local CutsceneEvent: RemoteEvent = Remotes.CutsceneEvent
local QuickStartSolo: RemoteEvent = Remotes.QuickStartSolo
local LeaveQueue: RemoteEvent = Remotes.LeaveQueue
local SetCircleSize: RemoteEvent = Remotes.SetCircleSize
local Stages = require(ReplicatedStorage.Shared:WaitForChild("Stages"))
local StagePicker = require(script.Parent:WaitForChild("StagePicker"))
local play = { stage = 1, cleared = 0 } -- the stage picked for playing alone, and the highest one won
local MOST_HEARTS: number = require(ReplicatedStorage.Shared:WaitForChild("TeamRules")).For(4).Hearts
local TriggerUltimate: RemoteEvent = Remotes.TriggerUltimate
local TriggerTeamSync: RemoteEvent = Remotes.TriggerTeamSync
local TriggerDash: RemoteEvent = Remotes.TriggerDash

local GetProfile: RemoteFunction = Remotes.GetProfile
local RollGacha: RemoteFunction = Remotes.RollGacha
local RollHero: RemoteFunction = Remotes.RollHero
local EquipBallStyle: RemoteFunction = Remotes.EquipBallStyle
local EquipHero: RemoteFunction = Remotes.EquipHero

local COLORS = {
	BgDark = Color3.fromRGB(18, 13, 28), -- the ink every page is printed on
	BgCard = Color3.fromRGB(34, 27, 50),
	StrokeSubtle = Color3.fromRGB(94, 82, 124),
	Sign = Color3.fromRGB(255, 205, 66), -- street-sign yellow: the one thing to press next
	Ink = Color3.fromRGB(24, 14, 22),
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
}
for _, r in GameConfig.Rarities do
	RARITY_COLORS[r.Id] = r.Color
end

local profileCoins: number = GameConfig.STARTING_COINS or 150
local unlockedSet: { [string]: boolean } = {
	[GameConfig.GachaPool.StarterId] = true,
}
local unlockedHeroes: { [string]: boolean } = {}
local profileKnown = false -- the server has told us what we own
local firstFree = false -- nobody summoned yet: the first one costs nothing
local gachaTab = "Event" -- which banner the shrine shows: a GameConfig.Banners id, or "Orb"
local gachaHero: string? = GameConfig.Banners[1].Featured -- the hero page open on that banner; nil = the list with every chance
local pity: { [string]: number } = {}
local equippedStyleId: string = GameConfig.GachaPool.StarterId
local equippedHeroId: string = "" -- "" = nobody yet
-- who stands in the shop and by the lockers: our own ball, or the featured one before we have any
local function performer(): string
	return equippedHeroId ~= "" and equippedHeroId or GameConfig.Banners[1].Featured or GameConfig.STARTER_HERO
end
local isRollingGacha: boolean = false
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))
local shownCoins: number? = nil
local Thumb = require(script.Parent:WaitForChild("Thumb"))
local SkillArt = require(script.Parent:WaitForChild("SkillArt"))
local COMIC = Font.new("rbxasset://fonts/families/Bangers.json")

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
	addStroke(btn, props.StrokeColor, 1.5, 0.45)
	btn.AutoButtonColor = false
	LobbyShow.Juice(btn)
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

-- Everything in the lobby scales together, so it reads the same on a phone and on a monitor.
local function lobbyScale(target: GuiObject, w: number, share: number)
	local sc = Instance.new("UIScale")
	sc.Name = "FitScale"
	sc.Parent = target
	local cam = Workspace.CurrentCamera
	local function fit()
		local vp = cam.ViewportSize
		sc.Scale = math.clamp(math.min(vp.X * share / w, vp.Y / 620), 0.5, 1.25)
	end
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	fit()
end

local coinHolder = Instance.new("Frame") -- keeps its fit scale apart from the pop of the pill inside
coinHolder.Name, coinHolder.BackgroundTransparency = "TopBar", 1
coinHolder.AnchorPoint, coinHolder.Position, coinHolder.Size = Vector2.new(1, 0), UDim2.new(1, -20, 0, 16), UDim2.fromOffset(150, 44)
coinHolder.Parent = lobbyContainer
lobbyScale(coinHolder, 700, 0.9)
local coinPill = Instance.new("Frame")
coinPill.Name = "CoinPill"
coinPill.AnchorPoint, coinPill.Position, coinPill.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
coinPill.BackgroundColor3, coinPill.BackgroundTransparency = COLORS.BgDark, 0.1
coinPill.Parent = coinHolder
addCorner(coinPill, 22)
do
	local coin = Instance.new("TextLabel")
	coin.AnchorPoint, coin.Position, coin.Size = Vector2.new(0, 0.5), UDim2.new(0, 6, 0.5, 0), UDim2.fromOffset(32, 32)
	coin.BackgroundColor3, coin.FontFace, coin.Text, coin.TextSize, coin.TextColor3 = COLORS.Sign, COMIC, "C", 24, Color3.fromRGB(150, 92, 14)
	coin.Parent = coinPill
	addCorner(coin, 16)
	addStroke(coin, Color3.fromRGB(196, 128, 22), 2.5, 0)
end

local coinLabel = Instance.new("TextLabel")
coinLabel.Name = "CoinLabel"
coinLabel.BackgroundTransparency = 1
coinLabel.Position, coinLabel.Size = UDim2.fromOffset(46, 0), UDim2.new(1, -62, 1, 0)
coinLabel.Font = Enum.Font.GothamBlack
coinLabel.Text = "150"
coinLabel.TextColor3 = COLORS.TextMain
coinLabel.TextSize = 20
coinLabel.TextXAlignment = Enum.TextXAlignment.Right
coinLabel.Parent = coinPill

local queueBanner = Instance.new("Frame")
queueBanner.Name = "QueueBanner"
queueBanner.AnchorPoint = Vector2.new(0.5, 0)
queueBanner.Position = UDim2.new(0.5, 0, 0, 72) -- below the buttons along the top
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
queueText.Text = ""
queueText.TextColor3 = COLORS.Emerald
queueText.TextSize = 16
queueText.TextXAlignment = Enum.TextXAlignment.Left
queueText.Parent = queueBanner

local leaveQueueBtn = makeButton({
	Name = "LeaveQueueBtn",
	Text = "ออกจากวง",
	Size = UDim2.new(0, 84, 0, 28),
	Position = UDim2.new(1, -10, 0.5, 0),
	AnchorPoint = Vector2.new(1, 0.5),
	BgColor = Color3.fromRGB(115, 30, 45),
	StrokeColor = COLORS.Crimson,
	TextSize = 13,
	Parent = queueBanner,
})

-- Whoever stepped in first says how many may join.
local sizeRow = Instance.new("Frame")
sizeRow.Name = "SizeRow"
sizeRow.Position, sizeRow.Size = UDim2.new(0, 0, 1, 8), UDim2.new(1, 0, 0, 44)
sizeRow.BackgroundColor3, sizeRow.BackgroundTransparency, sizeRow.Visible = COLORS.BgDark, 0.1, false
sizeRow.Parent = queueBanner
addCorner(sizeRow, 10)
local sizeLabel = queueText:Clone()
sizeLabel.Text, sizeLabel.TextColor3, sizeLabel.TextSize = "รับกี่คน", COLORS.TextMain, 18
sizeLabel.Parent = sizeRow
local sizeBtns: { TextButton } = {}
for n = 1, 4 do
	sizeBtns[n] = makeButton({
		Name = "Size" .. n,
		Text = tostring(n),
		Size = UDim2.fromOffset(48, 32),
		Position = UDim2.new(1, -10 - (4 - n) * 56, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BgColor = COLORS.BgCard,
		StrokeColor = COLORS.Emerald,
		Parent = sizeRow,
	})
	sizeBtns[n].MouseButton1Click:Connect(function()
		SetCircleSize:FireServer(n)
	end)
end

local stageRow = Instance.new("Frame")
stageRow.Name = "StageRow"
stageRow.Position, stageRow.Size = UDim2.new(0, 0, 1, 58), UDim2.new(1, 0, 0, 56)
stageRow.BackgroundColor3, stageRow.BackgroundTransparency, stageRow.Visible = COLORS.BgDark, 0.1, false
stageRow.Parent = queueBanner
addCorner(stageRow, 10)
do
	local l = sizeLabel:Clone()
	l.Text = "เลือกด่าน"
	l.Parent = stageRow
end
local circlePicker = StagePicker.new(stageRow, UDim2.fromOffset(96, 7), 254, function(n: number)
	Remotes.SetCircleStage:FireServer(n)
end)

-- The dock: three pictures of what you have, and the one button that starts the fight.
local lobbyDock = Instance.new("Frame")
lobbyDock.Name = "BottomBar"
lobbyDock.AnchorPoint = Vector2.new(0.5, 1)
lobbyDock.Position = UDim2.new(0.5, 0, 1, -20)
lobbyDock.Size = UDim2.fromOffset(748, 128)
lobbyDock.BackgroundTransparency = 1
lobbyDock.Parent = lobbyContainer
lobbyScale(lobbyDock, 748, 0.94)

type DockCard = { btn: TextButton, art: Frame, name: TextLabel, bar: Frame, wash: UIGradient, shows: string }
local function dockCard(name: string, label: string, x: number): DockCard
	local btn = Instance.new("TextButton")
	btn.Name, btn.Text, btn.AutoButtonColor = name, "", false
	btn.Position, btn.Size = UDim2.fromOffset(x, 0), UDim2.fromOffset(152, 128)
	btn.BackgroundColor3 = Color3.new(1, 1, 1)
	btn.Parent = lobbyDock
	addCorner(btn, 14)
	local wash = Instance.new("UIGradient")
	wash.Rotation = 90
	wash.Parent = btn
	local art = Instance.new("Frame")
	art.Name, art.BackgroundTransparency = "Art", 1
	art.AnchorPoint, art.Position, art.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, -30), UDim2.fromOffset(118, 118)
	art.Parent = btn
	local bar = Instance.new("Frame")
	bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(0, 1), UDim2.new(0, 14, 1, -10), UDim2.fromOffset(4, 30)
	bar.BorderSizePixel = 0
	bar.Parent = btn
	addCorner(bar, 2)
	local cap = Instance.new("TextLabel")
	cap.BackgroundTransparency, cap.Position, cap.Size = 1, UDim2.new(0, 25, 1, -44), UDim2.new(1, -32, 0, 16)
	cap.Font, cap.Text, cap.TextSize, cap.TextColor3 = Enum.Font.GothamBold, label, 14, COLORS.TextMuted
	cap.TextXAlignment = Enum.TextXAlignment.Left
	cap.Parent = btn
	local nameLbl = Instance.new("TextLabel")
	nameLbl.BackgroundTransparency, nameLbl.Position, nameLbl.Size = 1, UDim2.new(0, 25, 1, -28), UDim2.new(1, -32, 0, 18)
	nameLbl.Font, nameLbl.TextSize, nameLbl.TextColor3 = Enum.Font.GothamBlack, 15, COLORS.TextMain
	nameLbl.TextXAlignment, nameLbl.TextTruncate = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
	nameLbl.Parent = btn
	LobbyShow.Juice(btn)
	return { btn = btn, art = art, name = nameLbl, bar = bar, wash = wash, shows = "" }
end
local function dockShow(card: DockCard, key: string, name: string, color: Color3, draw: (Instance, string) -> any)
	if card.shows == key then
		return
	end
	card.shows = key
	card.name.Text, card.bar.BackgroundColor3 = name, color
	card.wash.Color = ColorSequence.new(COLORS.BgDark:Lerp(color, 0.42), COLORS.BgDark)
	card.art:ClearAllChildren()
	draw(card.art, key)
end
local ballCard = dockCard("OpenHeroesBtn", "ตัวละคร", 0)
local powerCard = dockCard("OpenLoadoutBtn", "พลังบอล", 164)
local summonCard = dockCard("OpenGachaBtn", "สุ่มตัวใหม่", 328)
dockShow(summonCard, GameConfig.Banners[1].Featured or GameConfig.STARTER_HERO, "สุ่ม", COLORS.Purple, Thumb.Hero)

local startSoloBtn = Instance.new("TextButton")
startSoloBtn.Name, startSoloBtn.Text, startSoloBtn.AutoButtonColor = "StartSoloBtn", "", false
startSoloBtn.Position, startSoloBtn.Size = UDim2.fromOffset(500, 0), UDim2.fromOffset(248, 128)
startSoloBtn.BackgroundColor3 = COLORS.Sign
startSoloBtn.Parent = lobbyDock
addCorner(startSoloBtn, 14)
local fightBig, fightSub = Instance.new("TextLabel"), Instance.new("TextLabel")
do
	local big = fightBig
	big.BackgroundTransparency, big.Position, big.Size = 1, UDim2.fromOffset(0, 16), UDim2.new(1, 0, 0, 70)
	big.FontFace, big.Text, big.TextSize, big.TextColor3 = Font.fromEnum(Enum.Font.GothamBlack), "สู้เลย!", 50, COLORS.Ink
	big.Rotation = -3
	local bold = Instance.new("UIStroke") -- Thai letters come out thin
	bold.Color, bold.Thickness, bold.Parent = COLORS.Ink, 1.6, big
	big.Parent = startSoloBtn
	local sub = fightSub
	sub.BackgroundTransparency, sub.Position, sub.Size = 1, UDim2.new(0, 0, 1, -34), UDim2.new(1, 0, 0, 18)
	sub.Name = "Sub"
	sub.Font, sub.Text, sub.TextSize, sub.TextColor3 = Enum.Font.GothamBlack, "บอส: YOMIGURA", 13, COLORS.Ink
	sub.Parent = startSoloBtn
end
LobbyShow.Juice(startSoloBtn)
local soloPicker: StagePicker.Picker
local function showStage()
	soloPicker.show(play.stage, play.cleared)
	fightSub.Text = `LV{play.stage} • {string.upper(Stages.List[play.stage].Name)}`
end
soloPicker = StagePicker.new(lobbyDock, UDim2.fromOffset(500, -50), 248, function(n: number)
	play.stage = n
	showStage()
end)

--------------------------------------------------------------------------------
-- 3. GACHA & LOADOUT MODALS
--------------------------------------------------------------------------------
local gachaModal = Instance.new("Frame")
gachaModal.Name = "GachaModal"
gachaModal.AnchorPoint = Vector2.new(1, 0.5)
gachaModal.Position = UDim2.new(1, -28, 0.5, 0)
gachaModal.Size = UDim2.new(0, 540, 0, 440)
gachaModal.BackgroundColor3 = COLORS.BgDark
gachaModal.BackgroundTransparency = 0.04
gachaModal.Visible = false
gachaModal.ZIndex = 20
gachaModal.Parent = screenGui
addCorner(gachaModal, 16)
addStroke(gachaModal, COLORS.StrokeSubtle, 1.5, 0.4)

local gachaCloseBtn = makeButton({
	Name = "CloseBtn",
	Text = "X",
	Size = UDim2.fromOffset(36, 36),
	Position = UDim2.new(1, -14, 0, 12),
	AnchorPoint = Vector2.new(1, 0),
	BgColor = COLORS.BgCard,
	StrokeColor = COLORS.StrokeSubtle,
	TextSize = 16,
	Parent = gachaModal,
})

local gachaList = Instance.new("ScrollingFrame")
gachaList.Name = "OddsList"
gachaList.BackgroundTransparency = 1
gachaList.BorderSizePixel = 0
gachaList.Position = UDim2.new(0, 18, 0, 56)
gachaList.Size = UDim2.new(1, -36, 0, 255)
gachaList.CanvasSize = UDim2.new(0, 0, 0, 0)
gachaList.AutomaticCanvasSize = Enum.AutomaticSize.Y
gachaList.ScrollBarThickness = 5
gachaList.ScrollBarImageColor3 = COLORS.StrokeSubtle
gachaList.Parent = gachaModal

local gachaListLayout = Instance.new("UIListLayout")
gachaListLayout.Padding = UDim.new(0, 7)
gachaListLayout.Parent = gachaList

local sortedOrbStyles = table.clone(GameConfig.GachaPool.BallStyles)
table.sort(sortedOrbStyles, function(a, b)
	local ra = GameConfig.RarityRank[a.Rarity] or 0
	local rb = GameConfig.RarityRank[b.Rarity] or 0
	if ra ~= rb then
		return ra > rb
	end
	return a.Name < b.Name
end)

for _, style in ipairs(sortedOrbStyles) do
	local row = Instance.new("Frame")
	row.Name = style.Id
	row.Size = UDim2.new(1, -8, 0, 44)
	row.BackgroundColor3 = COLORS.BgCard
	row.Parent = gachaList
	addCorner(row, 10)

	local swatch = Instance.new("Frame")
	swatch.AnchorPoint = Vector2.new(0, 0.5)
	swatch.Position = UDim2.new(0, 2, 0.5, 0)
	swatch.Size = UDim2.fromOffset(42, 42)
	swatch.BackgroundTransparency = 1
	swatch.Parent = row
	Thumb.Orb(swatch, style.Id)

	local nameLbl = Instance.new("TextLabel")
	nameLbl.BackgroundTransparency = 1
	nameLbl.Position = UDim2.new(0, 46, 0, 4)
	nameLbl.Size = UDim2.new(0, 240, 0, 20)
	nameLbl.Font = Enum.Font.GothamBlack
	nameLbl.Text = style.Name
	nameLbl.TextColor3 = COLORS.TextMain
	nameLbl.TextSize = 14
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nameLbl.Parent = row

	local bonusLbl = Instance.new("TextLabel")
	bonusLbl.BackgroundTransparency = 1
	bonusLbl.Position = UDim2.new(0, 46, 0, 23)
	bonusLbl.Size = UDim2.new(0, 275, 0, 16)
	bonusLbl.Font = Enum.Font.GothamMedium
	bonusLbl.Text = style.BonusText or ""
	bonusLbl.TextColor3 = COLORS.TextMuted
	bonusLbl.TextSize = 11
	bonusLbl.TextXAlignment = Enum.TextXAlignment.Left
	bonusLbl.TextTruncate = Enum.TextTruncate.AtEnd
	bonusLbl.Parent = row

	local rarityBadge = Instance.new("TextLabel")
	rarityBadge.AnchorPoint = Vector2.new(1, 0.5)
	rarityBadge.Position = UDim2.new(1, -78, 0.5, 0)
	rarityBadge.Size = UDim2.new(0, 78, 0, 24)
	rarityBadge.BackgroundColor3 = RARITY_COLORS[style.Rarity] or COLORS.StrokeSubtle
	rarityBadge.Font = Enum.Font.GothamBlack
	rarityBadge.Text = string.upper(style.Rarity)
	rarityBadge.TextColor3 = Color3.fromRGB(14, 18, 28)
	rarityBadge.TextSize = 10
	rarityBadge.Parent = row
	addCorner(rarityBadge, 6)
	if GameConfig.RarityRank[style.Rarity] then
		LobbyShow.Rarity(rarityBadge, style.Rarity, "BackgroundColor3")
	end

	local oddsText = if style.DropRate and style.DropRate > 0
		then string.format("%.3g%%", style.DropRate * 100)
		else "ฟรี"
	local oddsLbl = Instance.new("TextLabel")
	oddsLbl.AnchorPoint = Vector2.new(1, 0.5)
	oddsLbl.Position = UDim2.new(1, -10, 0.5, 0)
	oddsLbl.Size = UDim2.new(0, 62, 0, 24)
	oddsLbl.BackgroundTransparency = 1
	oddsLbl.Font = Enum.Font.GothamBlack
	oddsLbl.Text = oddsText
	oddsLbl.TextColor3 = COLORS.Gold
	oddsLbl.TextSize = 13
	oddsLbl.TextXAlignment = Enum.TextXAlignment.Right
	oddsLbl.Parent = row
end

-- Hero banners. Every chance shown comes from GameConfig.Banners, the same list the server rolls on.
local bannerView = Instance.new("Frame")
bannerView.Name = "BannerView"
bannerView.BackgroundTransparency = 1
bannerView.Position, bannerView.Size = gachaList.Position, gachaList.Size
bannerView.Parent = gachaModal
local function chanceText(n: number): string
	return string.format("%.4g%%", n)
end
local function bannerLabel(parent: Instance, str: string, x: number, y: number, w: number, h: number, size: number, color: Color3, right: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	l.Font, l.Text, l.TextSize, l.TextColor3 = Enum.Font.GothamBlack, str, size, color
	l.TextXAlignment = right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end
local openHeroPage: (string?) -> ()
local previewSkill: (string, string) -> ()

local function drawRates(banner: any)
	local list = table.clone(banner.Odds)
	table.sort(list, function(a, b)
		local ra, rb = GameConfig.RarityRank[a.Hero.Rarity], GameConfig.RarityRank[b.Hero.Rarity]
		if ra ~= rb then
			return ra > rb
		end
		return a.Chance > b.Chance
	end)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "RatesScroll"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.ClipsDescendants = true
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = COLORS.StrokeSubtle
	scroll.CanvasSize = UDim2.fromOffset(0, math.ceil(#list / 4) * 64 + 4)
	scroll.Parent = bannerView
	for i, o in ipairs(list) do
		local h = o.Hero
		local cell = Instance.new("TextButton")
		cell.Name, cell.Text, cell.AutoButtonColor = h.Id, "", false
		cell.Position = UDim2.new(((i - 1) % 4) / 4, 2, 0, math.floor((i - 1) / 4) * 64)
		cell.Size = UDim2.new(1 / 4, -8, 0, 58)
		cell.BackgroundColor3 = COLORS.BgCard:Lerp(RARITY_COLORS[h.Rarity], 0.12)
		cell.Parent = scroll
		addCorner(cell, 9)
		local art = Instance.new("Frame")
		art.BackgroundTransparency, art.Position, art.Size = 1, UDim2.fromOffset(1, 4), UDim2.fromOffset(50, 50)
		art.Parent = cell
		Thumb.Face(art, h.Id)
		bannerLabel(cell, h.Id, 52, 7, 64, 16, 13, unlockedHeroes[h.Id] and COLORS.Emerald or COLORS.TextMain)
		LobbyShow.Rarity(bannerLabel(cell, h.Rarity, 52, 23, 64, 13, 10, COLORS.TextMain), h.Rarity, "TextColor3")
		bannerLabel(cell, chanceText(o.Chance), 52, 37, 64, 15, 13, COLORS.Gold)
		LobbyShow.Juice(cell)
		cell.MouseButton1Click:Connect(function()
			openHeroPage(h.Id)
		end)
	end
end
local function drawHero(banner: any, heroId: string)
	local h = GameConfig.HeroById[heroId]
	local chance = 0
	for _, o in banner.Odds do
		if o.Hero == h then
			chance = o.Chance
		end
	end
	bannerLabel(bannerView, h.Kanji, 2, 0, 120, 44, #h.Kanji > 6 and 34 or 38, h.Color)
	bannerLabel(bannerView, h.Name, 126, 1, 262, 24, 19, COLORS.TextMain)
	LobbyShow.Rarity(bannerLabel(bannerView, string.upper(h.Rarity), 126, 24, 100, 18, 14, COLORS.TextMain), h.Rarity, "TextColor3")
	if unlockedHeroes[h.Id] then
		bannerLabel(bannerView, "มีแล้ว", 230, 24, 80, 18, 14, COLORS.Emerald)
	end
	bannerLabel(bannerView, chanceText(chance), 384, 0, 120, 28, 24, COLORS.Gold, true)
	bannerLabel(bannerView, h.Id == banner.Featured and "โอกาสได้ตัวเด่น" or "โอกาสต่อครั้ง", 354, 27, 150, 16, 13, COLORS.TextMuted, true)
	for i, k in ipairs({ "Q", "E", "R" }) do
		local sk = h.Skills[k]
		local row = Instance.new("TextButton") -- press a technique to watch it
		row.Name, row.Text, row.AutoButtonColor = "Watch" .. k, "", false
		row.Position, row.Size = UDim2.new(0, 0, 0, 52 + (i - 1) * 56), UDim2.new(1, 0, 0, 50)
		row.BackgroundColor3 = COLORS.BgCard
		row.Parent = bannerView
		addCorner(row, 10)
		local badge = bannerLabel(row, k, 8, 8, 34, 34, 18, COLORS.BgDark)
		badge.BackgroundTransparency, badge.BackgroundColor3, badge.TextXAlignment = 0, sk.Color, Enum.TextXAlignment.Center
		addCorner(badge, 8)
		bannerLabel(row, sk.Name, 52, 6, 330, 20, 15, COLORS.TextMain)
		local info = bannerLabel(row, sk.Blurb or "", 52, 26, 336, 20, 15, COLORS.TextMuted)
		info.Font = Enum.Font.GothamBold
		local tri = bannerLabel(row, "\u{25B6}", 0, 0, 40, 50, 30, sk.Color, true)
		tri.AnchorPoint, tri.Position = Vector2.new(1, 0), UDim2.new(1, -14, 0, 0)
		LobbyShow.Juice(row)
		row.MouseButton1Click:Connect(function()
			previewSkill(h.Id, k)
		end)
	end
	local rates = makeButton({
		Name = "RatesBtn", Text = "ดูตัวละครและโอกาสทั้งหมด", Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromOffset(0, 221),
		BgColor = COLORS.BgCard, StrokeColor = COLORS.StrokeSubtle, TextSize = 13, Parent = bannerView,
	})
	rates.MouseButton1Click:Connect(function()
		openHeroPage(nil)
	end)
end
local function drawBanner()
	bannerView:ClearAllChildren()
	local banner = GameConfig.BannerById[gachaTab]
	if banner then
		if gachaHero then
			drawHero(banner, gachaHero)
		else
			drawRates(banner)
		end
	end
end
-- what the banner promises, in plain words
local function pityText(banner: any): string
	local left = banner.Pity - (pity[banner.Id] or 0)
	local who = banner.Featured and GameConfig.HeroById[banner.Featured].Id or banner.PityText and "Legendary ขึ้นไป" or ""
	return left <= 1 and "สุ่มครั้งหน้าได้ " .. who .. " แน่นอน" or string.format("ได้ %s แน่นอนภายใน %d ครั้ง", who, left)
end

local gachaResultBanner = Instance.new("TextLabel")
gachaResultBanner.Name = "ResultBanner"
gachaResultBanner.AnchorPoint = Vector2.new(0, 0)
gachaResultBanner.Position = UDim2.new(0, 18, 0, 322)
gachaResultBanner.Size = UDim2.new(1, -162, 0, 36)
gachaResultBanner.BackgroundTransparency = 1
gachaResultBanner.Font = Enum.Font.GothamBold
gachaResultBanner.Text = "ใช้เหรียญสุ่มพลังบอลใหม่"
gachaResultBanner.TextColor3 = COLORS.TextMuted
gachaResultBanner.TextSize = 14
gachaResultBanner.TextXAlignment = Enum.TextXAlignment.Left
gachaResultBanner.TextTruncate = Enum.TextTruncate.AtEnd
gachaResultBanner.Parent = gachaModal
addCorner(gachaResultBanner, 8)

-- Checkbox toggle for players who prefer to skip Legendary+ summon cutscenes
local skipCutBtn = Instance.new("TextButton")
skipCutBtn.Name = "SkipCutsceneToggle"
skipCutBtn.AnchorPoint = Vector2.new(1, 0)
skipCutBtn.Position = UDim2.new(1, -18, 0, 326)
skipCutBtn.Size = UDim2.fromOffset(122, 28)
skipCutBtn.BackgroundColor3 = COLORS.BgCard
skipCutBtn.AutoButtonColor = false
skipCutBtn.Text = ""
skipCutBtn.Parent = gachaModal
addCorner(skipCutBtn, 8)
local skipCutStroke = addStroke(skipCutBtn, COLORS.StrokeSubtle, 1.5, 0.3)

local skipBox = Instance.new("TextLabel")
skipBox.AnchorPoint = Vector2.new(0, 0.5)
skipBox.Position = UDim2.new(0, 7, 0.5, 0)
skipBox.Size = UDim2.fromOffset(16, 16)
skipBox.BackgroundColor3 = COLORS.BgDark
skipBox.Font = Enum.Font.GothamBlack
skipBox.Text = ""
skipBox.TextColor3 = COLORS.Ink
skipBox.TextSize = 12
skipBox.Parent = skipCutBtn
addCorner(skipBox, 4)
local skipBoxStroke = addStroke(skipBox, COLORS.StrokeSubtle, 1.5, 0)

local skipTxt = Instance.new("TextLabel")
skipTxt.BackgroundTransparency = 1
skipTxt.Position = UDim2.new(0, 28, 0, 0)
skipTxt.Size = UDim2.new(1, -32, 1, 0)
skipTxt.Font = Enum.Font.GothamBold
skipTxt.Text = "ข้ามคัตซีน"
skipTxt.TextColor3 = COLORS.TextMuted
skipTxt.TextSize = 13
skipTxt.TextXAlignment = Enum.TextXAlignment.Left
skipTxt.Parent = skipCutBtn

local function refreshSkipCutToggle()
	local on = LobbyShow.SkipGachaCutscene
	skipBox.Text = on and "✓" or ""
	skipBox.BackgroundColor3 = on and COLORS.Gold or COLORS.BgDark
	skipBoxStroke.Color = on and COLORS.Gold or COLORS.StrokeSubtle
	skipCutStroke.Color = on and COLORS.Gold or COLORS.StrokeSubtle
	skipTxt.TextColor3 = on and COLORS.Gold or COLORS.TextMuted
end
skipCutBtn.MouseButton1Click:Connect(function()
	LobbyShow.SkipGachaCutscene = not LobbyShow.SkipGachaCutscene
	refreshSkipCutToggle()
end)
LobbyShow.Juice(skipCutBtn)
refreshSkipCutToggle()

local rollGachaBtn = makeButton({
	Name = "RollBtn",
	Text = string.format("สุ่ม   %d", GameConfig.GachaPool.ROLL_COST),
	Size = UDim2.new(0, 246, 0, 48),
	Position = UDim2.new(0, 18, 1, -18),
	AnchorPoint = Vector2.new(0, 1),
	BgColor = COLORS.Sign,
	StrokeColor = COLORS.Gold,
	TextSize = 17,
	Parent = gachaModal,
})

rollGachaBtn.TextColor3 = COLORS.Ink
local rollTenBtn = makeButton({
	Name = "RollTenBtn",
	Text = "สุ่ม x10",
	Size = UDim2.new(0, 246, 0, 48),
	Position = UDim2.new(1, -18, 1, -18),
	AnchorPoint = Vector2.new(1, 1),
	BgColor = COLORS.Purple,
	StrokeColor = COLORS.Purple,
	TextSize = 17,
	Parent = gachaModal,
})
local gachaTabs: { [string]: TextButton } = {}
for i, tab in ipairs({ { "Event", "ตัวเด่น" }, { "Standard", "ตัวละคร" }, { "Orb", "พลังบอล" } }) do
	gachaTabs[tab[1]] = makeButton({
		Name = tab[1] .. "Tab",
		Text = tab[2],
		Size = UDim2.fromOffset(142, 34),
		Position = UDim2.fromOffset(18 + (i - 1) * 150, 12),
		BgColor = COLORS.BgCard,
		StrokeColor = COLORS.StrokeSubtle,
		TextSize = 14,
		Parent = gachaModal,
	})
end

local loadoutModal = Instance.new("Frame")
loadoutModal.Name = "LoadoutModal"
loadoutModal.AnchorPoint = Vector2.new(1, 0.5)
loadoutModal.Position = UDim2.new(1, -28, 0.5, 0)
loadoutModal.Size = UDim2.new(0, 520, 0, 380)
loadoutModal.BackgroundColor3 = COLORS.BgDark
loadoutModal.BackgroundTransparency = 0.04
loadoutModal.Visible = false
loadoutModal.ZIndex = 20
loadoutModal.Parent = screenGui
addCorner(loadoutModal, 16)
addStroke(loadoutModal, COLORS.StrokeSubtle, 1.5, 0.4)

local loadoutHeader = Instance.new("TextLabel")
loadoutHeader.BackgroundTransparency = 1
loadoutHeader.Position = UDim2.new(0, 20, 0, 12)
loadoutHeader.Size = UDim2.new(1, -80, 0, 36)
loadoutHeader.Font = Enum.Font.GothamBlack
loadoutHeader.Text = "เลือกพลังบอล"
loadoutHeader.TextColor3 = COLORS.TextMain
loadoutHeader.TextSize = 20
loadoutHeader.TextXAlignment = Enum.TextXAlignment.Left
loadoutHeader.Parent = loadoutModal

local loadoutCloseBtn = makeButton({
	Name = "CloseBtn",
	Text = "X",
	Size = UDim2.fromOffset(36, 36),
	Position = UDim2.new(1, -14, 0, 12),
	AnchorPoint = Vector2.new(1, 0),
	BgColor = COLORS.BgCard,
	StrokeColor = COLORS.StrokeSubtle,
	TextSize = 16,
	Parent = loadoutModal,
})

local loadoutList = Instance.new("ScrollingFrame")
loadoutList.Name = "LoadoutList"
loadoutList.BackgroundTransparency = 1
loadoutList.BorderSizePixel = 0
loadoutList.Position = UDim2.new(0, 18, 0, 58)
loadoutList.Size = UDim2.new(1, -36, 1, -74)
loadoutList.CanvasSize = UDim2.new(0, 0, 0, 0)
loadoutList.AutomaticCanvasSize = Enum.AutomaticSize.Y
loadoutList.ScrollBarThickness = 5
loadoutList.ScrollBarImageColor3 = COLORS.StrokeSubtle
loadoutList.Parent = loadoutModal

local loadoutLayout = Instance.new("UIListLayout")
loadoutLayout.Padding = UDim.new(0, 8)
loadoutLayout.Parent = loadoutList

local loadoutRowButtons: { [string]: TextButton } = {}

--------------------------------------------------------------------------------
-- 4. IN-MATCH HUD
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
bossPanel.Position = UDim2.new(0.5, 0, 0, 6)
bossPanel.Size = UDim2.new(0, 460, 0, 62)
bossPanel.BackgroundColor3 = COLORS.BgDark
bossPanel.BackgroundTransparency = 0.12
bossPanel.Parent = matchContainer
addCorner(bossPanel, 12)
addStroke(bossPanel, COLORS.Crimson, 2, 0.2)

local bossNameLbl = Instance.new("TextLabel")
bossNameLbl.BackgroundTransparency = 1
bossNameLbl.Position = UDim2.new(0, 14, 0, 6)
bossNameLbl.Size = UDim2.new(0, 260, 0, 22)
bossNameLbl.Font = Enum.Font.GothamBlack
bossNameLbl.Text = "YOMIGURA"
bossNameLbl.TextColor3 = COLORS.TextMain
bossNameLbl.TextSize = 17
bossNameLbl.TextXAlignment = Enum.TextXAlignment.Left
bossNameLbl.Parent = bossPanel

local phaseBadge = Instance.new("TextLabel")
phaseBadge.Name = "PhaseBadge"
phaseBadge.AnchorPoint = Vector2.new(1, 0)
phaseBadge.Position = UDim2.new(1, -14, 0, 6)
phaseBadge.Size = UDim2.new(0, 118, 0, 22)
phaseBadge.BackgroundColor3 = Color3.fromRGB(45, 65, 110)
phaseBadge.Font = Enum.Font.GothamBlack
phaseBadge.Text = "ช่วงที่ 1"
phaseBadge.TextColor3 = COLORS.TextMain
phaseBadge.TextSize = 12
phaseBadge.Parent = bossPanel
addCorner(phaseBadge, 6)

local bossBarBg = Instance.new("Frame")
bossBarBg.Position = UDim2.new(0, 14, 0, 34)
bossBarBg.Size = UDim2.new(1, -28, 0, 18)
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
bossHpText.Text = "เลือด 2500 / 2500"
bossHpText.TextColor3 = COLORS.TextMain
bossHpText.TextSize = 12
bossHpText.TextStrokeTransparency = 0.4
bossHpText.ZIndex = 3
bossHpText.Parent = bossBarBg

local heartsPanel = Instance.new("Frame")
heartsPanel.Name = "HeartsPanel"
heartsPanel.Position = UDim2.new(0, 18, 0, 56)
heartsPanel.Size = UDim2.new(0, 190, 0, 44)
heartsPanel.BackgroundColor3 = COLORS.BgDark
heartsPanel.BackgroundTransparency = 0.14
heartsPanel.Parent = matchContainer
addCorner(heartsPanel, 12)
addStroke(heartsPanel, COLORS.Crimson, 1.5, 0.35)

local heartsLayout = Instance.new("UIListLayout")
heartsLayout.FillDirection = Enum.FillDirection.Horizontal
heartsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
heartsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
heartsLayout.Padding = UDim.new(0, 6)
heartsLayout.Parent = heartsPanel

local heartLabels: { TextLabel } = {}
heartsLayout.Wraps = true -- a full team's hearts take two rows
for i = 1, MOST_HEARTS do
	local h = Instance.new("TextLabel")
	h.Name = "Heart" .. tostring(i)
	h.BackgroundTransparency = 1
	h.Size = UDim2.fromOffset(28, 28)
	h.Font = Enum.Font.GothamBlack
	h.Text = "♥"
	h.TextColor3 = COLORS.Crimson
	h.TextSize = 24
	h.Parent = heartsPanel
	h.LayoutOrder = i
	h.Visible = i <= GameConfig.TEAM_MAX_HEARTS
	table.insert(heartLabels, h)
end

local comboBadge = Instance.new("TextLabel")
comboBadge.Name = "ComboBadge"
comboBadge.Position = UDim2.new(0, 18, 0, 108)
comboBadge.Size = UDim2.new(0, 150, 0, 32)
comboBadge.BackgroundColor3 = COLORS.BgDark
comboBadge.BackgroundTransparency = 0.15
comboBadge.Font = Enum.Font.GothamBlack
comboBadge.Text = "คอมโบ x0"
comboBadge.TextColor3 = COLORS.Gold
comboBadge.TextSize = 16
comboBadge.Visible = false
comboBadge.Parent = matchContainer
addCorner(comboBadge, 8)
addStroke(comboBadge, COLORS.Gold, 1.5, 0.2)

-- Persistent Surgical Heal Gauge badge (visible once SpottedSurgeon opens E dome)
local surgeonHealBadge = Instance.new("TextLabel")
surgeonHealBadge.Name = "SurgeonHealBadge"
surgeonHealBadge.Position = UDim2.new(0, 18, 0, 146)
surgeonHealBadge.Size = UDim2.new(0, 174, 0, 30)
surgeonHealBadge.BackgroundColor3 = COLORS.BgDark
surgeonHealBadge.BackgroundTransparency = 0.12
surgeonHealBadge.Font = Enum.Font.GothamBlack
surgeonHealBadge.Text = "✚ ฮีลหัวใจ 0%"
surgeonHealBadge.TextColor3 = Color3.fromRGB(130, 245, 190)
surgeonHealBadge.TextSize = 14
surgeonHealBadge.Visible = false
surgeonHealBadge.Parent = matchContainer
addCorner(surgeonHealBadge, 8)
local surgeonHealStroke = addStroke(surgeonHealBadge, Color3.fromRGB(185, 166, 240), 1.5, 0.1)

-- Stunned Warning Badge
local stunnedBadge = Instance.new("TextLabel")
stunnedBadge.Name = "StunnedBadge"
stunnedBadge.AnchorPoint = Vector2.new(0.5, 1)
stunnedBadge.Position = UDim2.new(0.5, 0, 1, -146)
stunnedBadge.Size = UDim2.new(0, 220, 0, 36)
stunnedBadge.BackgroundColor3 = Color3.fromRGB(130, 18, 36)
stunnedBadge.BackgroundTransparency = 0.08
stunnedBadge.Font = Enum.Font.GothamBlack
stunnedBadge.Text = "ติดสตั้น! ขยับไม่ได้"
stunnedBadge.TextColor3 = COLORS.TextMain
stunnedBadge.TextSize = 16
stunnedBadge.Visible = false
stunnedBadge.Parent = matchContainer
addCorner(stunnedBadge, 10)
addStroke(stunnedBadge, COLORS.Crimson, 2, 0.05)

-- Bottom-edge ultra-slim Energy & Team Sync rail (leaves center arena & paddle 100% open!)
local barsRow = Instance.new("Frame")
barsRow.Name = "BottomGaugeRail"
barsRow.BackgroundTransparency = 1
barsRow.AnchorPoint = Vector2.new(0.5, 1)
barsRow.Position = UDim2.new(0.5, 0, 1, -4)
barsRow.Size = UDim2.new(1, -16, 0, 18)
barsRow.Parent = matchContainer

local energyBarBg = Instance.new("Frame")
energyBarBg.Position = UDim2.fromScale(0, 0)
energyBarBg.Size = UDim2.new(0.5, -4, 1, 0)
energyBarBg.BackgroundColor3 = Color3.fromRGB(16, 26, 40)
energyBarBg.BackgroundTransparency = 0.12
energyBarBg.Parent = barsRow
addCorner(energyBarBg, 6)
addStroke(energyBarBg, COLORS.Ink, 2, 0)

local energyBarFill = Instance.new("Frame")
energyBarFill.Size = UDim2.fromScale(0, 1)
energyBarFill.BackgroundColor3 = COLORS.Cyan
energyBarFill.Parent = energyBarBg
addCorner(energyBarFill, 6)

local energyText = Instance.new("TextLabel")
energyText.BackgroundTransparency = 1
energyText.Size = UDim2.fromScale(1, 1)
energyText.Font = Enum.Font.GothamBlack
energyText.Text = "พลังงาน 0"
energyText.TextColor3 = COLORS.TextMain
energyText.TextSize = 13
energyText.TextStrokeColor3 = COLORS.Ink
energyText.TextStrokeTransparency = 0.15
energyText.ZIndex = 3
energyText.Parent = energyBarBg

local syncBarBg = Instance.new("Frame")
syncBarBg.Position = UDim2.new(0.5, 4, 0, 0)
syncBarBg.Size = UDim2.new(0.5, -4, 1, 0)
syncBarBg.BackgroundColor3 = Color3.fromRGB(36, 30, 16)
syncBarBg.BackgroundTransparency = 0.12
syncBarBg.Parent = barsRow
addCorner(syncBarBg, 6)
addStroke(syncBarBg, COLORS.Ink, 2, 0)

local syncBarFill = Instance.new("Frame")
syncBarFill.Size = UDim2.fromScale(0, 1)
syncBarFill.BackgroundColor3 = COLORS.Gold
syncBarFill.Parent = syncBarBg
addCorner(syncBarFill, 6)

local syncText = Instance.new("TextLabel")
syncText.BackgroundTransparency = 1
syncText.Size = UDim2.fromScale(1, 1)
syncText.Font = Enum.Font.GothamBlack
syncText.Text = "ท่ารวม 0%"
syncText.TextColor3 = COLORS.TextMain
syncText.TextSize = 13
syncText.TextStrokeColor3 = COLORS.Ink
syncText.TextStrokeTransparency = 0.15
syncText.ZIndex = 3
syncText.Parent = syncBarBg

-- Floating circular skill cluster in the bottom-right corner (no modal box; Dash is the biggest prime corner orb!)
local isTouchDevice = game:GetService("UserInputService").TouchEnabled
local skillCluster = Instance.new("Frame")
skillCluster.Name = "SkillCluster"
skillCluster.BackgroundTransparency = 1
skillCluster.AnchorPoint = Vector2.new(1, 1)
skillCluster.Position = UDim2.new(1, -18, 1, -30)
skillCluster.Size = UDim2.fromOffset(200, 270)
skillCluster.Parent = matchContainer
lobbyScale(skillCluster, 1050, 0.96)

local SKILL_BLURB: { [string]: string } = {}
for _, h in GameConfig.Heroes do
	for _, sk in h.Skills do
		SKILL_BLURB[sk.Behavior] = sk.Blurb
	end
end

-- Positions anchored from bottom-right corner of skillCluster: Dash (SPC) is the largest primary orb!
local ORB_LAYOUT: { [string]: { Size: number, X: number, Y: number } } = {
	Dash     = { Size = 88, X = 0,    Y = 0 },
	Q        = { Size = 68, X = -104, Y = -6 },
	E        = { Size = 68, X = -96,  Y = -90 },
	R        = { Size = 72, X = -4,   Y = -104 },
	TeamSync = { Size = 62, X = -6,   Y = -190 },
}

type SkillCardRef = {
	Button: TextButton,
	Stroke: UIStroke,
	KeyBadge: TextLabel,
	KeyStroke: UIStroke,
	IconHolder: Frame,
	CostPill: Frame,
	CostStroke: UIStroke,
	CostLabel: TextLabel,
	Cost: number,
	UsesTeamGauge: boolean,
	Accent: Color3,
	SkillId: string,
	LastReady: boolean?,
}

local skillCards: { [string]: SkillCardRef } = {}

local function createSkillOrb(id: string, keyText: string, skillId: string, cost: number, accent: Color3, usesTeam: boolean, onClick: () -> ())
	local spec = ORB_LAYOUT[id] or { Size = 68, X = 0, Y = 0 }
	local sz = spec.Size

	local btn = Instance.new("TextButton")
	btn.Name = id .. "Orb"
	btn.AnchorPoint = Vector2.new(1, 1)
	btn.Position = UDim2.new(1, spec.X, 1, spec.Y)
	btn.Size = UDim2.fromOffset(sz, sz)
	btn.BackgroundColor3 = COLORS.BgDark
	btn.BackgroundTransparency = 0.08
	btn.AutoButtonColor = false
	btn.Text = ""
	btn.ZIndex = 4
	btn.Parent = skillCluster
	addCorner(btn, sz)
	local stroke = addStroke(btn, accent, 3.5, 0)
	LobbyShow.Juice(btn)

	-- Inner dark backing ring for crisp ink contrast
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.AnchorPoint = Vector2.new(0.5, 0.5)
	inner.Position = UDim2.fromScale(0.5, 0.5)
	inner.Size = UDim2.new(1, -6, 1, -6)
	inner.BackgroundTransparency = 1
	inner.ZIndex = 4
	inner.Parent = btn
	addCorner(inner, sz)
	addStroke(inner, COLORS.Ink, 2, 0.25)

	local iconHolder = Instance.new("Frame")
	iconHolder.Name = "Icon"
	iconHolder.BackgroundTransparency = 1
	iconHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	iconHolder.Position = UDim2.fromScale(0.5, 0.48)
	iconHolder.Size = UDim2.fromScale(0.76, 0.76)
	iconHolder.ZIndex = 5
	iconHolder.Parent = btn

	local keyBadge = Instance.new("TextLabel")
	keyBadge.Name = "KeyBadge"
	keyBadge.AnchorPoint = Vector2.new(0.5, 0.5)
	keyBadge.Position = UDim2.new(0.14, 0, 0.14, 0)
	keyBadge.Size = UDim2.fromOffset(if #keyText >= 3 then 34 else 24, 18)
	keyBadge.BackgroundColor3 = COLORS.BgDark
	keyBadge.Font = Enum.Font.GothamBlack
	keyBadge.Text = keyText
	keyBadge.TextColor3 = COLORS.TextMain
	keyBadge.TextSize = 11
	keyBadge.ZIndex = 8
	keyBadge.Visible = not isTouchDevice
	keyBadge.Parent = btn
	addCorner(keyBadge, 6)
	local keyStroke = addStroke(keyBadge, accent, 2, 0)

	local costPill = Instance.new("Frame")
	costPill.Name = "CostPill"
	costPill.AnchorPoint = Vector2.new(0.5, 0.5)
	costPill.Position = UDim2.new(0.5, 0, 0.96, 0)
	costPill.Size = UDim2.fromOffset(44, 18)
	costPill.BackgroundColor3 = COLORS.BgDark
	costPill.ZIndex = 8
	costPill.Parent = btn
	addCorner(costPill, 9)
	local costStroke = addStroke(costPill, accent, 2, 0)

	local costLbl = Instance.new("TextLabel")
	costLbl.BackgroundTransparency = 1
	costLbl.Size = UDim2.fromScale(1, 1)
	costLbl.Font = Enum.Font.GothamBlack
	costLbl.Text = if cost > 0 then (if usesTeam then "100%" else tostring(cost)) else "พร้อม"
	costLbl.TextColor3 = COLORS.TextMain
	costLbl.TextSize = 11
	costLbl.ZIndex = 9
	costLbl.Parent = costPill

	btn.Activated:Connect(onClick)

	SkillArt.Draw(iconHolder, skillId, accent, false)

	skillCards[id] = {
		Button = btn,
		Stroke = stroke,
		KeyBadge = keyBadge,
		KeyStroke = keyStroke,
		IconHolder = iconHolder,
		CostPill = costPill,
		CostStroke = costStroke,
		CostLabel = costLbl,
		Cost = cost,
		UsesTeamGauge = usesTeam,
		Accent = accent,
		SkillId = skillId,
		LastReady = nil,
	}
end

createSkillOrb("Q", "Q", "BandanaDashSlash", 35, COLORS.Emerald, false, function()
	TriggerUltimate:FireServer("Q")
end)
createSkillOrb("E", "E", "SwordTornado", 55, COLORS.Cyan, false, function()
	TriggerUltimate:FireServer("E")
end)
createSkillOrb("R", "R", "NineSwordFist", 80, COLORS.Purple, false, function()
	TriggerUltimate:FireServer("R")
end)
createSkillOrb("TeamSync", "F", "TeamSync", GameConfig.Ultimates.TeamSync.Cost, COLORS.Gold, true, function()
	TriggerTeamSync:FireServer()
end)
createSkillOrb("Dash", "SPC", "Dash", 0, COLORS.Emerald, false, function()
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
			card.Cost = skill.Cost
			card.Accent = skill.Color
			card.SkillId = skill.Id or skill.Behavior or key
			card.CostLabel.Text = tostring(skill.Cost)
			card.LastReady = nil -- force icon redraw with new hero theme
		end
	end
end

--------------------------------------------------------------------------------
-- 5. CINEMATIC MOVIE LETTERBOX BLACK BARS + DRAMATIC ANIME CUT-IN BANNER
--------------------------------------------------------------------------------
local LETTERBOX_HEIGHT = 64
local inMatch = false
local inCutscene = false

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

-- Technique title card: a slanted ink stroke low on the screen, clear of the character's face.
local cutIn = Instance.new("CanvasGroup")
cutIn.Name = "CutIn"
cutIn.AnchorPoint = Vector2.new(0, 1)
cutIn.Position = UDim2.new(-0.7, 0, 1, -14)
cutIn.Size = UDim2.fromOffset(520, 96)
cutIn.BackgroundTransparency = 1
cutIn.Rotation = -3
cutIn.Visible = false
cutIn.ZIndex = 48
cutIn.Parent = screenGui

local cutInInk = Instance.new("Frame")
cutInInk.Size = UDim2.fromScale(1, 1)
cutInInk.BackgroundColor3 = Color3.fromRGB(10, 8, 16)
cutInInk.BorderSizePixel = 0
cutInInk.Parent = cutIn
local inkFade = Instance.new("UIGradient")
inkFade.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.6, 0.25), NumberSequenceKeypoint.new(1, 1) })
inkFade.Parent = cutInInk
local cutInEdge = Instance.new("Frame")
cutInEdge.Size = UDim2.new(0, 10, 1, 0)
cutInEdge.BorderSizePixel = 0
cutInEdge.Parent = cutIn

local cutInKanji = Instance.new("TextLabel")
cutInKanji.BackgroundTransparency = 1
cutInKanji.Position = UDim2.new(0, 28, 0, 6)
cutInKanji.Size = UDim2.new(1, -40, 0, 54)
cutInKanji.Font = Enum.Font.GothamBlack
cutInKanji.TextColor3 = Color3.new(1, 1, 1)
cutInKanji.TextSize = 44
cutInKanji.TextXAlignment = Enum.TextXAlignment.Left
cutInKanji.Parent = cutIn
local cutInName = Instance.new("TextLabel")
cutInName.BackgroundTransparency = 1
cutInName.Position = UDim2.new(0, 30, 0, 60)
cutInName.Size = UDim2.new(1, -40, 0, 30)
cutInName.FontFace = Font.new("rbxasset://fonts/families/Bangers.json")
cutInName.TextSize = 24
cutInName.TextXAlignment = Enum.TextXAlignment.Left
cutInName.Parent = cutIn

local cutInToken = 0
-- `titles`: a fusion names several techniques in a row, { At, Kanji, Name, Color } each; the first replaces the others.
local function playCutIn(kanji: string, skillName: string, accent: Color3, duration: number, titles: { any }?)
	cutInToken += 1
	local mine = cutInToken
	local function write(k: string, name: string, color: Color3)
		cutInKanji.Text = (string.gsub(k, "%s*•%s*", "・"))
		cutInName.Text = string.upper(name)
		cutInName.TextColor3 = color
		cutInEdge.BackgroundColor3 = color
	end
	local first = titles and titles[1]
	write(first and first.Kanji or kanji, first and first.Name or skillName, first and first.Color or accent)
	cutIn.GroupTransparency = 0
	cutIn.Position = UDim2.new(-0.7, 0, 1, -14)
	inCutscene = true
	matchContainer.Visible = false
	local slide = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	TweenService:Create(letterboxTop, slide, { Position = UDim2.new(0, 0, 0, 0) }):Play()
	TweenService:Create(letterboxBottom, slide, { Position = UDim2.new(0, 0, 1, 0) }):Play()
	for i, t in titles or {} do
		if i > 1 then
			task.delay(t.At, function()
				if mine == cutInToken then
					write(t.Kanji, t.Name, t.Color)
					cutIn.Position = UDim2.new(-0.4, 0, 1, -14)
					TweenService:Create(cutIn, slide, { Position = UDim2.new(0, 48, 1, -14) }):Play()
				end
			end)
		end
	end
	task.delay(titles and 0.1 or math.min(0.5, duration * 0.3), function()
		if mine == cutInToken then
			cutIn.Visible = true
			TweenService:Create(cutIn, slide, { Position = UDim2.new(0, 48, 1, -14) }):Play()
			TweenService:Create(cutIn, TweenInfo.new(duration, Enum.EasingStyle.Linear), { Rotation = -4 }):Play()
		end
	end)
	task.delay(titles and duration - 0.25 or math.min(duration - 0.25, 2.4), function()
		if mine == cutInToken then
			TweenService:Create(cutIn, TweenInfo.new(0.22), { GroupTransparency = 1, Position = UDim2.new(0, 120, 1, -14) }):Play()
		end
	end)
	task.delay(duration, function()
		if mine ~= cutInToken then
			return
		end
		cutIn.Visible = false
		cutIn.Rotation = -3
		inCutscene = false
		matchContainer.Visible = inMatch
		local back = TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(letterboxTop, back, { Position = UDim2.new(0, 0, 0, -LETTERBOX_HEIGHT) }):Play()
		TweenService:Create(letterboxBottom, back, { Position = UDim2.new(0, 0, 1, LETTERBOX_HEIGHT) }):Play()
	end)
end

CutsceneEvent.OnClientEvent:Connect(function(data: any)
	if type(data) == "table" and inMatch then
		playCutIn(data.Kanji or "", data.Name or "", typeof(data.Color) == "Color3" and data.Color or COLORS.Gold, tonumber(data.Duration) or 2, data.Titles)
	end
end)

--------------------------------------------------------------------------------
-- 6. VICTORY / DEFEAT BANNER OVERLAY
--------------------------------------------------------------------------------
local resultOverlay = Instance.new("Frame")
resultOverlay.Name = "ResultOverlay"
resultOverlay.AnchorPoint = Vector2.new(0.5, 0.5)
resultOverlay.Position = UDim2.fromScale(0.5, 0.45)
resultOverlay.Size = UDim2.new(0, 460, 0, 204)
resultOverlay.BackgroundColor3 = COLORS.BgDark
resultOverlay.BackgroundTransparency = 0.06
resultOverlay.Visible = false
resultOverlay.ZIndex = 30
resultOverlay.Parent = screenGui
addCorner(resultOverlay, 18)
local resultStroke = addStroke(resultOverlay, COLORS.Gold, 3, 0.05)

local resultTitle = Instance.new("TextLabel")
resultTitle.BackgroundTransparency = 1
resultTitle.Position = UDim2.new(0, 0, 0, 16)
resultTitle.Size = UDim2.new(1, 0, 0, 54)
resultTitle.Font = Enum.Font.GothamBlack
resultTitle.Text = "ชนะแล้ว!"
resultTitle.TextColor3 = COLORS.Gold
resultTitle.TextSize = 44
resultTitle.Parent = resultOverlay

local resultCoinsLbl = Instance.new("TextLabel")
resultCoinsLbl.BackgroundTransparency = 1
resultCoinsLbl.Position = UDim2.new(0, 0, 0, 112)
resultCoinsLbl.Size = UDim2.new(1, 0, 0, 28)
resultCoinsLbl.Font = Enum.Font.GothamBlack
resultCoinsLbl.Text = "+250 เหรียญ"
resultCoinsLbl.TextColor3 = COLORS.TextMain
resultCoinsLbl.TextSize = 18
resultCoinsLbl.Parent = resultOverlay

local resultScoreLbl = resultCoinsLbl:Clone()
resultScoreLbl.Name = "Score"
resultScoreLbl.Position, resultScoreLbl.Size, resultScoreLbl.TextSize = UDim2.fromOffset(0, 74), UDim2.new(1, 0, 0, 36), 26
resultScoreLbl.Parent = resultOverlay

local resultSubLbl = Instance.new("TextLabel")
resultSubLbl.Name = "Sub" -- TeamHUD moves it below a team's table
resultSubLbl.BackgroundTransparency = 1
resultSubLbl.Position = UDim2.new(0, 0, 0, 158)
resultSubLbl.Size = UDim2.new(1, 0, 0, 26)
resultSubLbl.Font = Enum.Font.GothamMedium
resultSubLbl.Text = "กำลังกลับสถานี..."
resultSubLbl.TextColor3 = COLORS.TextMuted
resultSubLbl.TextSize = 14
resultSubLbl.Parent = resultOverlay

--------------------------------------------------------------------------------
-- PROFILE & MODAL SYNC LOGIC
--------------------------------------------------------------------------------
local function updateProfileUI()
	if shownCoins == nil or shownCoins == profileCoins or not lobbyContainer.Visible then
		coinLabel.Text = tostring(shownCoins or profileCoins)
		if lobbyContainer.Visible then
			shownCoins = profileCoins
		end
	else
		LobbyShow.CountCoins(coinLabel, shownCoins :: number, profileCoins)
		shownCoins = profileCoins
	end
	local heroTab = gachaTab ~= "Orb"
	bannerView.Visible, gachaList.Visible = heroTab, not heroTab
	if gachaModal.Visible then
		drawBanner()
	end
	for id, b in gachaTabs do
		local on = id == gachaTab
		b.BackgroundColor3 = on and COLORS.TextMain or COLORS.BgCard
		b.TextColor3 = on and COLORS.BgDark or COLORS.TextMuted
	end
	if not isRollingGacha then
		local free = heroTab and firstFree
		local cost = free and 0 or heroTab and GameConfig.HeroBanner.ROLL_COST or GameConfig.GachaPool.ROLL_COST
		rollGachaBtn.Text = free and "สุ่มฟรี" or string.format("สุ่ม   %d", cost)
		rollGachaBtn.Size = UDim2.new(0, free and 504 or 246, 0, 48) -- the free one comes alone
		rollTenBtn.Visible = not free
		rollTenBtn.Text = string.format("สุ่ม x10   %d", cost * 10)
		rollTenBtn.BackgroundColor3 = profileCoins >= cost * 10 and COLORS.Purple or COLORS.BgCard
		gachaResultBanner.Text = heroTab and string.format("%d เหรียญ   |   %s", profileCoins, pityText(GameConfig.BannerById[gachaTab])) or string.format("มี %d เหรียญ", profileCoins)
		if free then
			gachaResultBanner.Text = "สุ่มตัวแรกฟรี!   |   " .. pityText(GameConfig.BannerById[gachaTab])
		end
		gachaResultBanner.TextColor3 = if profileCoins >= cost then COLORS.Gold else COLORS.TextMuted
	end

	local equippedCfg = GameConfig.GachaPool.ById[equippedStyleId] or GameConfig.GachaPool.BallStyles[1]
	dockShow(powerCard, equippedCfg.Id, equippedCfg.Name, equippedCfg.Color, Thumb.Orb)
	local heroCfg = GameConfig.HeroById[equippedHeroId]
	if heroCfg then
		dockShow(ballCard, heroCfg.Id, heroCfg.Id, heroCfg.Color, Thumb.Hero)
	else
		dockShow(ballCard, profileKnown and "None" or "Loading", profileKnown and "ยังไม่มีตัวละคร" or "...", COLORS.TextMuted, function(art)
			local q = Instance.new("TextLabel")
			q.BackgroundTransparency, q.Size, q.FontFace, q.Text = 1, UDim2.fromScale(1, 1), COMIC, "?"
			q.TextSize, q.TextColor3 = 64, COLORS.TextMuted
			q.Parent = art
			return q
		end)
	end
	local noHero = profileKnown and heroCfg == nil
	fightBig.Text, fightBig.TextSize = noHero and "สุ่มฟรี" or "สู้เลย!", noHero and 44 or 50
	showStage()
	soloPicker.frame.Visible = not noHero
	if noHero then
		fightSub.Text = "ตัวละครตัวแรกฟรี"
	end

	for styleId, btn in pairs(loadoutRowButtons) do
		local isUnlocked = unlockedSet[styleId] == true
		local isEquipped = styleId == equippedStyleId
		if isEquipped then
			btn.Text = "ใช้อยู่"
			btn.BackgroundColor3 = Color3.fromRGB(25, 115, 75)
			btn.Active = false
		elseif isUnlocked then
			btn.Text = "ใช้"
			btn.BackgroundColor3 = Color3.fromRGB(150, 98, 14)
			btn.Active = true
		else
			btn.Text = "ยังไม่มี"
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
	if type(hero) == "string" and (hero == "" or GameConfig.HeroById[hero]) then
		equippedHeroId = hero
	end
	if type(data.FirstFree) == "boolean" then
		profileKnown, firstFree = true, data.FirstFree
	end

	if type(data.Pity) == "table" then
		pity = data.Pity
	end
	play.cleared = tonumber(data.Cleared) or play.cleared

	if type(data.UnlockedHeroes) == "table" then
		table.clear(unlockedHeroes)
		for _, id in data.UnlockedHeroes do
			unlockedHeroes[id] = true
		end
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

-- Populate Loadout modal rows (sorted highest rarity first, Starter at bottom)
for _, style in ipairs(sortedOrbStyles) do
	local row = Instance.new("Frame")
	row.Name = style.Id
	row.Size = UDim2.new(1, -8, 0, 54)
	row.BackgroundColor3 = COLORS.BgCard
	row.Parent = loadoutList
	addCorner(row, 10)

	local swatch = Instance.new("Frame")
	swatch.AnchorPoint = Vector2.new(0, 0.5)
	swatch.Position = UDim2.new(0, 4, 0.5, 0)
	swatch.Size = UDim2.fromOffset(48, 48)
	swatch.BackgroundTransparency = 1
	swatch.Parent = row
	Thumb.Orb(swatch, style.Id)

	local nameLbl = Instance.new("TextLabel")
	nameLbl.BackgroundTransparency = 1
	nameLbl.Position = UDim2.new(0, 58, 0, 6)
	nameLbl.Size = UDim2.new(0, 195, 0, 20)
	nameLbl.Font = Enum.Font.GothamBlack
	nameLbl.Text = style.Name
	nameLbl.TextColor3 = COLORS.TextMain
	nameLbl.TextSize = 14
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
	nameLbl.Parent = row

	local rTag = Instance.new("TextLabel")
	rTag.Position = UDim2.new(0, 256, 0, 7)
	rTag.Size = UDim2.new(0, 76, 0, 18)
	rTag.BackgroundColor3 = RARITY_COLORS[style.Rarity] or COLORS.StrokeSubtle
	rTag.Font = Enum.Font.GothamBlack
	rTag.Text = string.upper(style.Rarity)
	rTag.TextColor3 = Color3.fromRGB(14, 18, 28)
	rTag.TextSize = 10
	rTag.Parent = row
	addCorner(rTag, 5)
	if GameConfig.RarityRank[style.Rarity] then
		LobbyShow.Rarity(rTag, style.Rarity, "BackgroundColor3")
	end

	local bonusLbl = Instance.new("TextLabel")
	bonusLbl.BackgroundTransparency = 1
	bonusLbl.Position = UDim2.new(0, 58, 0, 28)
	bonusLbl.Size = UDim2.new(0, 290, 0, 18)
	bonusLbl.Font = Enum.Font.GothamMedium
	bonusLbl.Text = style.BonusText or ""
	bonusLbl.TextColor3 = COLORS.TextMuted
	bonusLbl.TextSize = 11
	bonusLbl.TextXAlignment = Enum.TextXAlignment.Left
	bonusLbl.TextTruncate = Enum.TextTruncate.AtEnd
	bonusLbl.Parent = row

	local equipBtn = makeButton({
		Name = "EquipBtn",
		Text = "ยังไม่มี",
		Size = UDim2.new(0, 104, 0, 32),
		Position = UDim2.new(1, -12, 0.5, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BgColor = Color3.fromRGB(40, 44, 58),
		StrokeColor = COLORS.Cyan,
		TextSize = 13,
		Parent = row,
	})

	loadoutRowButtons[style.Id] = equipBtn
	row.Active = true
	row.MouseEnter:Connect(function()
		LobbyShow.PreviewStyle(style.Id)
	end)
	row.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			LobbyShow.PreviewStyle(style.Id)
		end
	end)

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
			if equippedStyleId == style.Id then
				LobbyShow.EquipParty(style.Id)
			end
		end)
	end)
end

local lastState: string? = nil
local function closeAllModals()
	gachaModal.Visible = false
	loadoutModal.Visible = false
end
local function leaveScene()
	closeAllModals()
	LobbyShow.Abort()
end
LobbyShow.Changed.Event:Connect(function()
	if lastState == "Lobby" or lastState == "Queue" or lastState == nil then
		lobbyContainer.Visible = not LobbyShow.Active
		updateProfileUI()
	end
end)

local function equipHero(heroId: string): boolean
	local ok, res = pcall(function()
		return EquipHero:InvokeServer(heroId)
	end)
	local good = ok and type(res) == "table" and (res.Success == true or res.success == true)
	if good then
		equippedHeroId = heroId
		applyProfileData(res.Profile or res.profile or res)
	end
	return good
end
local function openHeroModal()
	closeAllModals()
	LobbyShow.HeroSelect(equippedHeroId, SKILL_BLURB, unlockedHeroes, equipHero, leaveScene)
end

local function openGachaModal()
	closeAllModals()
	local star = gachaTab ~= "Orb" and gachaHero or nil
	LobbyShow.GachaIdle(star or performer(), star ~= nil)
	gachaModal.Visible = true
	updateProfileUI()
	LobbyShow.Pop(gachaModal)
	fetchProfileAsync()
end
-- the hero whose page is open waits next to the machine
function openHeroPage(heroId: string?)
	gachaHero = heroId
	LobbyShow.GachaIdle(heroId or performer(), heroId ~= nil)
	updateProfileUI()
end
function previewSkill(heroId: string, key: string)
	if isRollingGacha then
		return
	end
	LobbyShow.PreviewSkill(heroId, key, openGachaModal)
	task.delay(0.3, function()
		gachaModal.Visible = false -- the curtain is closed by now
	end)
end

local function openLoadoutModal()
	closeAllModals()
	LobbyShow.LoadoutScene(performer(), equippedStyleId)
	loadoutModal.Visible = true
	LobbyShow.Pop(loadoutModal)
	fetchProfileAsync()
end

ballCard.btn.MouseButton1Click:Connect(openHeroModal)
summonCard.btn.MouseButton1Click:Connect(openGachaModal)
powerCard.btn.MouseButton1Click:Connect(openLoadoutModal)
gachaCloseBtn.MouseButton1Click:Connect(leaveScene)
loadoutCloseBtn.MouseButton1Click:Connect(leaveScene)

startSoloBtn.MouseButton1Click:Connect(function()
	if profileKnown and equippedHeroId == "" then
		gachaTab, gachaHero = "Standard", nil -- every ball and its chance
		openGachaModal()
		return
	end
	closeAllModals()
	LobbyShow.Cover("เริ่มสู้!", 0.3)
	QuickStartSolo:FireServer(play.stage)
	task.delay(1.6, function()
		if not LobbyShow.InMatch then
			LobbyShow.Reveal(0.4)
		end
	end)
end)

leaveQueueBtn.MouseButton1Click:Connect(function()
	LeaveQueue:FireServer()
end)

local function equipStyle(styleId: string): boolean
	local ok, res = pcall(function()
		return EquipBallStyle:InvokeServer(styleId)
	end)
	local good = ok and type(res) == "table" and (res.Success == true or res.success == true)
	if good then
		equippedStyleId = styleId
		applyProfileData(res.Profile or res.profile or res)
	end
	return good
end

local function rollGacha(count: number)
	if isRollingGacha then
		return
	end
	isRollingGacha = true
	local bannerId = gachaTab
	local heroRoll = bannerId ~= "Orb"
	local roller = performer() -- a first ball is put on at once: it must not give the prize away
	local pressed = count > 1 and rollTenBtn or rollGachaBtn
	pressed.Text = "กำลังสุ่ม..."
	local ok, res = pcall(function()
		if heroRoll then
			return RollHero:InvokeServer(bannerId, count)
		end
		return RollGacha:InvokeServer(count)
	end)
	isRollingGacha = false
	updateProfileUI()
	if ok and type(res) == "table" and res.Success == true then
		applyProfileData(res.Profile or res)
		if LobbyShow.InMatch then
			return
		end
		gachaModal.Visible = false
		LobbyShow.PlayGacha(roller, res, {
			cost = count * (heroRoll and GameConfig.HeroBanner or GameConfig.GachaPool).ROLL_COST,
			equipped = function(): string
				return heroRoll and equippedHeroId or equippedStyleId
			end,
			equip = heroRoll and equipHero or equipStyle,
			again = function()
				rollGacha(count)
			end,
			close = leaveScene,
		})
	else
		gachaResultBanner.Text = ok and type(res) == "table" and tostring(res.Message or "เหรียญไม่พอ") or "สุ่มไม่สำเร็จ ลองใหม่อีกครั้ง"
		gachaResultBanner.TextColor3 = COLORS.Crimson
		LobbyShow.Pop(gachaModal)
	end
end
rollGachaBtn.MouseButton1Click:Connect(function()
	rollGacha(1)
end)
rollTenBtn.MouseButton1Click:Connect(function()
	rollGacha(10)
end)
for id, b in gachaTabs do
	b.MouseButton1Click:Connect(function()
		if gachaTab ~= id then
			gachaTab = id
			local banner = GameConfig.BannerById[id]
			openHeroPage(banner and banner.Featured or nil)
		end
	end)
end

--------------------------------------------------------------------------------
-- PROXIMITY PROMPT HOOKS
--------------------------------------------------------------------------------
-- Listened for by name so it works no matter when the machines stream in
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt: ProximityPrompt)
	if prompt.Name == "OpenGacha" then
		openGachaModal()
	elseif prompt.Name == "OpenLoadout" then
		openLoadoutModal()
	end
end)

--------------------------------------------------------------------------------
-- GAME STATE UPDATE LISTENER
--------------------------------------------------------------------------------
local GREY_RING = Color3.fromRGB(96, 100, 112)
local GREY_BG = Color3.fromRGB(36, 38, 46)
local GREY_TXT = Color3.fromRGB(142, 146, 158)

local function updateSkillCardGlow(energy: number, teamGauge: number, dashCooldown: number)
	for id, card in pairs(skillCards) do
		local ready = false
		if id == "Dash" then
			ready = dashCooldown <= 0.05
			card.CostLabel.Text = if ready then "พร้อม" else string.format("%.1fs", dashCooldown)
		elseif card.UsesTeamGauge then
			ready = teamGauge >= card.Cost
			card.CostLabel.Text = if ready then "100%" else string.format("%d%%", math.floor(teamGauge))
		else
			ready = energy >= card.Cost
			card.CostLabel.Text = tostring(card.Cost)
		end

		if card.LastReady ~= ready then
			card.LastReady = ready
			SkillArt.Draw(card.IconHolder, card.SkillId, card.Accent, ready)
		end

		if ready then
			card.Stroke.Color = card.Accent
			card.Stroke.Transparency = 0
			card.Button.BackgroundColor3 = COLORS.BgDark:Lerp(card.Accent, 0.16)
			card.Button.BackgroundTransparency = 0.06
			card.KeyStroke.Color = card.Accent
			card.KeyBadge.TextColor3 = COLORS.TextMain
			card.CostStroke.Color = card.Accent
			card.CostLabel.TextColor3 = COLORS.TextMain
		else
			-- Crisp greyscale when unavailable so player never has to stare at the energy bar
			card.Stroke.Color = GREY_RING
			card.Stroke.Transparency = 0.25
			card.Button.BackgroundColor3 = GREY_BG
			card.Button.BackgroundTransparency = 0.22
			card.KeyStroke.Color = GREY_RING
			card.KeyBadge.TextColor3 = GREY_TXT
			card.CostStroke.Color = GREY_RING
			card.CostLabel.TextColor3 = GREY_TXT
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
		inMatch = state == "Playing"
	end

	if state == "Playing" then
		lobbyContainer.Visible = false
		closeAllModals()
		resultOverlay.Visible = false
		matchContainer.Visible = not inCutscene
	elseif state == "Victory" or state == "Defeat" then
		matchContainer.Visible = false
		lobbyContainer.Visible = false
		closeAllModals()
		resultOverlay.Visible = true

		local isWin = state == "Victory"
		resultTitle.Text = if isWin then "ชนะแล้ว!" else "แพ้แล้ว"
		resultTitle.TextColor3 = if isWin then COLORS.Gold else COLORS.Crimson
		resultStroke.Color = if isWin then COLORS.Gold else COLORS.Crimson
		if payload.Endless then -- nobody wins this one: it is about how far they got
			resultTitle.Text = `เลเวล {payload.Endless.Level}`
			resultTitle.TextColor3, resultStroke.Color = COLORS.Gold, COLORS.Gold
		end

		local earned = payload.Earned or { Coins = 0, Quests = 0, QuestCoins = 0 }
		resultCoinsLbl.Text = `+{earned.Coins} เหรียญ`
			.. (earned.Capped and "  วันนี้เก็บเงินจากด่านครบแล้ว" or "")
		resultSubLbl.Text = earned.Quests > 0 and `เควสสำเร็จ {earned.Quests} อย่าง  +{earned.QuestCoins} เหรียญ` or "กำลังกลับสถานี..."
		resultSubLbl.TextColor3 = earned.Quests > 0 and COLORS.Emerald or COLORS.TextMuted
		resultSubLbl.TextSize = earned.Quests > 0 and 18 or 14
		local score = payload.Score or 0
		resultScoreLbl.TextColor3 = score > 0 and COLORS.Gold or COLORS.TextMuted
		if payload.NotCounted then
			resultScoreLbl.Text = "ใช้พลังเต็มตลอด ตานี้ไม่นับคะแนน"
		elseif score > 0 then
			resultScoreLbl.Text = `{Stages.Points(score)} คะแนน` .. (payload.NewBest and "  สถิติใหม่!" or "")
		else
			resultScoreLbl.Text = payload.Endless and "ยังไม่ได้คะแนน ตีบอสให้โดนก่อนนะ" or "ยังไม่ได้คะแนน ชนะบอสก่อนนะ"
		end
		resultScoreLbl.TextSize = score > 0 and 26 or 18
		if stateChanged then
			fetchProfileAsync()
		end
	elseif state == "Lobby" or state == "Queue" then
		matchContainer.Visible = false
		resultOverlay.Visible = false
		lobbyContainer.Visible = not LobbyShow.Active
		if stateChanged and state == "Lobby" then
			fetchProfileAsync()
		end
	end

	local circle = state == "Queue" and payload.Circles and payload.Circles[payload.Circle]
	queueBanner.Visible = circle ~= nil and circle ~= false
	if circle then
		queueText.Text = `LV{circle.Stage} • ทีม {circle.Count}/{circle.Size} • เริ่มใน {circle.Left} วิ`
		sizeRow.Visible = payload.Leads == true
		stageRow.Visible = payload.Leads == true
		circlePicker.show(circle.Stage, play.cleared)
		for n, btn in sizeBtns do
			btn.BackgroundColor3 = n == circle.Size and COLORS.Emerald or COLORS.BgCard
			btn.TextTransparency = n < circle.Count and 0.6 or 0
		end
	end

	if payload.Stage then
		bossNameLbl.Text = string.upper(Stages.List[payload.Stage].Name)
	end
	local bossHP = payload.bossHP or payload.BossHP
	local bossMaxHP = payload.bossMaxHP or payload.BossMaxHP or GameConfig.Boss.ShadowShogun.MaxHP
	local endless = payload.Endless
	if endless then
		TweenService:Create(bossBarFill, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(endless.Shield or endless.Share, 1),
		}):Play()
		bossHpText.Text = endless.Shield and `โล่รูน ตีให้แตกก่อน  •  {Stages.Points(endless.Dealt)} คะแนน` or `{Stages.Points(endless.Dealt)} คะแนน`
	elseif type(bossHP) == "number" and bossMaxHP > 0 then
		local ratio = math.clamp(bossHP / bossMaxHP, 0, 1)
		TweenService:Create(bossBarFill, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(ratio, 1),
		}):Play()
		bossHpText.Text = string.format("เลือด %d / %d", math.max(0, math.floor(bossHP + 0.5)), math.floor(bossMaxHP))
	end

	local phase = payload.phase or payload.Phase
	if endless then
		phaseBadge.Text = `เลเวล {endless.Level}`
		phaseBadge.BackgroundColor3 = if endless.Level >= 2 then COLORS.Crimson else Color3.fromRGB(45, 65, 110)
	elseif type(phase) == "number" then
		if phase >= 2 then
			phaseBadge.Text = "ช่วงที่ 2 คลั่ง"
			phaseBadge.BackgroundColor3 = COLORS.Crimson
		else
			phaseBadge.Text = "ช่วงที่ 1"
			phaseBadge.BackgroundColor3 = Color3.fromRGB(45, 65, 110)
		end
	end

	local hearts = payload.hearts or payload.Hearts
	if type(hearts) == "number" then
		local most = payload.MaxHearts or GameConfig.TEAM_MAX_HEARTS
		local small = most > 5
		heartsLayout.Padding = UDim.new(0, small and 3 or 6)
		for i, lbl in ipairs(heartLabels) do
			lbl.Visible = i <= most
			lbl.Size = small and UDim2.fromOffset(26, 19) or UDim2.fromOffset(28, 28)
			lbl.TextSize = small and 19 or 24
			lbl.TextColor3 = if i <= hearts then COLORS.Crimson else Color3.fromRGB(60, 65, 82)
		end
	end

	local combo = payload.combo or payload.Combo
	if type(combo) == "number" then
		if combo > 1 then
			comboBadge.Visible = true
			comboBadge.Text = string.format("คอมโบ x%d", combo)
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
	if state ~= "Playing" then
		surgeonHealBadge.Visible = false
	end

	local teamGauge = payload.teamGauge or payload.TeamGauge or 0
	local energyRatio = math.clamp(personalEnergy / GameConfig.ENERGY_MAX, 0, 1)
	local syncRatio = math.clamp(teamGauge / GameConfig.TEAM_SYNC_MAX, 0, 1)

	energyBarFill.Size = UDim2.fromScale(energyRatio, 1)
	energyText.Text = string.format("พลังงาน %d", math.floor(personalEnergy))

	syncBarFill.Size = UDim2.fromScale(syncRatio, 1)
	syncText.Text = string.format("ท่ารวม %d%%", math.floor(syncRatio * 100))

	updateSkillCardGlow(personalEnergy, teamGauge, dashCD)
end)

;(Remotes.VFXEvent :: RemoteEvent).OnClientEvent:Connect(function(kind: string, data: any)
	if kind == "SurgeonHeal" and type(data) == "table" then
		surgeonHealBadge.Visible = true
		if data.Ready then
			surgeonHealBadge.Text = "✚ ฮีลพร้อม! (100%)"
			surgeonHealBadge.TextColor3 = COLORS.Gold
			surgeonHealStroke.Color = COLORS.Emerald
		else
			surgeonHealBadge.Text = string.format("✚ ฮีลหัวใจ %d%%", tonumber(data.Pct) or 0)
			surgeonHealBadge.TextColor3 = Color3.fromRGB(130, 245, 190)
			surgeonHealStroke.Color = Color3.fromRGB(185, 166, 240)
		end
	elseif kind == "HeartRestored" and type(data) == "table" then
		surgeonHealBadge.Visible = true
		surgeonHealBadge.Text = "♥ ผ่าตัดฟื้นหัวใจ +1!"
		surgeonHealBadge.TextColor3 = COLORS.Emerald
		surgeonHealStroke.Color = COLORS.Gold
		local hearts = data.Hearts
		if type(hearts) == "number" then
			local most = data.MaxHearts or GameConfig.TEAM_MAX_HEARTS
			for i, lbl in ipairs(heartLabels) do
				lbl.Visible = i <= most
				lbl.TextColor3 = if i <= hearts then COLORS.Crimson else Color3.fromRGB(60, 65, 82)
			end
		end
	end
end)

updateProfileUI()
fetchProfileAsync()
