--!strict
-- MatchExitAndFocus.client.luau
-- 1) In-match Exit ("ออก") icon button with quick confirmation popup so players can leave cleanly for friends.
-- 2) Co-op Self-Paddle Focus: golden rim + bouncing "▼ คุณ" marker on own paddle, subtly dimming teammates' paddles.
-- Zero-Neon cel-shaded style.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))

local INK = Color3.fromRGB(18, 13, 28)
local CARD = Color3.fromRGB(34, 27, 50)
local RED = Color3.fromRGB(238, 72, 92)
local GOLD = Color3.fromRGB(255, 214, 72)
local WHITE = Color3.fromRGB(246, 248, 255)
local MUTED = Color3.fromRGB(178, 186, 212)

local old = playerGui:FindFirstChild("MatchExitAndFocus")
if old then
	old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "MatchExitAndFocus"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 16
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function corner(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end

local function stroke(p: Instance, col: Color3, thick: number, tr: number?)
	local s = Instance.new("UIStroke")
	s.Color = col
	s.Thickness = thick
	s.Transparency = tr or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

------------------------------------------------------------------ 1) In-match "ออก" button + confirmation modal
local exitBtn = Instance.new("TextButton")
exitBtn.Name = "LeaveMatchBtn"
exitBtn.AnchorPoint = Vector2.new(1, 0)
exitBtn.Position = UDim2.new(1, -82, 0, 14) -- sits cleanly to the left of the Sound button in matches
exitBtn.Size = UDim2.fromOffset(66, 42)
exitBtn.BackgroundColor3 = RED
exitBtn.Font = Enum.Font.GothamBlack
exitBtn.Text = "ออก"
exitBtn.TextColor3 = WHITE
exitBtn.TextSize = 15
exitBtn.AutoButtonColor = false
exitBtn.Visible = false
exitBtn.Parent = gui
corner(exitBtn, 12)
stroke(exitBtn, INK, 2.5, 0)

local confirmDim = Instance.new("TextButton")
confirmDim.Name = "ConfirmLeaveBackdrop"
confirmDim.Size = UDim2.fromScale(1, 1)
confirmDim.BackgroundColor3 = Color3.new(0, 0, 0)
confirmDim.BackgroundTransparency = 0.48
confirmDim.Text = ""
confirmDim.AutoButtonColor = false
confirmDim.Visible = false
confirmDim.Parent = gui

local box = Instance.new("Frame")
box.AnchorPoint = Vector2.new(0.5, 0.5)
box.Position = UDim2.fromScale(0.5, 0.5)
box.Size = UDim2.fromOffset(330, 168)
box.BackgroundColor3 = INK
box.Parent = confirmDim
corner(box, 16)
stroke(box, GOLD, 2.5, 0.05)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(18, 18)
title.Size = UDim2.new(1, -36, 0, 28)
title.Font = Enum.Font.GothamBlack
title.Text = "ออกจากแมตช์กลับล็อบบี้?"
title.TextColor3 = WHITE
title.TextSize = 19
title.Parent = box

local sub = Instance.new("TextLabel")
sub.BackgroundTransparency = 1
sub.Position = UDim2.fromOffset(18, 50)
sub.Size = UDim2.new(1, -36, 0, 36)
sub.Font = Enum.Font.GothamBold
sub.Text = "หากออกก่อนจบด่านจะไม่ได้รับรางวัลในตานี้"
sub.TextColor3 = MUTED
sub.TextSize = 13
sub.TextWrapped = true
sub.Parent = box

local stayBtn = Instance.new("TextButton")
stayBtn.Position = UDim2.fromOffset(18, 106)
stayBtn.Size = UDim2.fromOffset(138, 42)
stayBtn.BackgroundColor3 = CARD
stayBtn.Font = Enum.Font.GothamBlack
stayBtn.Text = "อยู่ต่อ"
stayBtn.TextColor3 = WHITE
stayBtn.TextSize = 15
stayBtn.Parent = box
corner(stayBtn, 10)
stroke(stayBtn, Color3.fromRGB(94, 82, 124), 2, 0)

local confirmBtn = Instance.new("TextButton")
confirmBtn.AnchorPoint = Vector2.new(1, 0)
confirmBtn.Position = UDim2.new(1, -18, 0, 106)
confirmBtn.Size = UDim2.fromOffset(138, 42)
confirmBtn.BackgroundColor3 = RED
confirmBtn.Font = Enum.Font.GothamBlack
confirmBtn.Text = "ยืนยันออก"
confirmBtn.TextColor3 = WHITE
confirmBtn.TextSize = 15
confirmBtn.Parent = box
corner(confirmBtn, 10)
stroke(confirmBtn, INK, 2, 0)

local lastFire = 0
exitBtn.Activated:Connect(function()
	confirmDim.Visible = true
end)
stayBtn.Activated:Connect(function()
	confirmDim.Visible = false
end)
confirmDim.Activated:Connect(function()
	confirmDim.Visible = false
end)
confirmBtn.Activated:Connect(function()
	confirmDim.Visible = false
	if os.clock() - lastFire < 1.0 then
		return
	end
	lastFire = os.clock()
	local leaveRemote = Remotes.LeaveMatch :: RemoteEvent?
	if leaveRemote then
		leaveRemote:FireServer()
	end
end)

------------------------------------------------------------------ 2) Co-op Self-Paddle Focus
local inMatch = false
local ownPaddleName = "EnergyPaddle_" .. tostring(player.UserId)
local ownHighlight: Highlight? = nil
local ownMarker: BillboardGui? = nil
local markerArrow: TextLabel? = nil
local dimmedParts: { [BasePart]: number } = {}
local mateTags: { [BasePart]: BillboardGui } = {}

local function clearFocusDecor()
	if ownHighlight then
		ownHighlight:Destroy()
		ownHighlight = nil
	end
	if ownMarker then
		ownMarker:Destroy()
		ownMarker = nil
		markerArrow = nil
	end
	for part, origTr in pairs(dimmedParts) do
		if part.Parent then
			part.Transparency = origTr
		end
	end
	table.clear(dimmedParts)
	for _, tag in pairs(mateTags) do
		if tag.Parent then
			tag:Destroy()
		end
	end
	table.clear(mateTags)
end

local function ensureOwnDecor(paddle: BasePart, showArrow: boolean)
	if not ownHighlight or ownHighlight.Parent ~= paddle then
		if ownHighlight then
			ownHighlight:Destroy()
		end
		local hl = Instance.new("Highlight")
		hl.Name = "SelfPaddleHighlight"
		hl.FillTransparency = 1
		hl.OutlineColor = GOLD
		hl.OutlineTransparency = 0
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Adornee = paddle
		hl.Parent = paddle
		ownHighlight = hl
	end

	if showArrow then
		if not ownMarker or ownMarker.Parent ~= paddle then
			if ownMarker then
				ownMarker:Destroy()
			end
			local bb = Instance.new("BillboardGui")
			bb.Name = "SelfPaddleMarker"
			bb.Size = UDim2.fromOffset(72, 42)
			bb.StudsOffset = Vector3.new(0, 3.6, 0)
			bb.AlwaysOnTop = true
			bb.Adornee = paddle
			bb.Parent = paddle

			local pill = Instance.new("TextLabel")
			pill.AnchorPoint = Vector2.new(0.5, 0)
			pill.Position = UDim2.new(0.5, 0, 0, 0)
			pill.Size = UDim2.fromOffset(52, 20)
			pill.BackgroundColor3 = GOLD
			pill.Font = Enum.Font.GothamBlack
			pill.Text = "คุณ"
			pill.TextColor3 = INK
			pill.TextSize = 13
			pill.Parent = bb
			corner(pill, 10)
			stroke(pill, INK, 2, 0)

			local arr = Instance.new("TextLabel")
			arr.BackgroundTransparency = 1
			arr.AnchorPoint = Vector2.new(0.5, 1)
			arr.Position = UDim2.new(0.5, 0, 1, 0)
			arr.Size = UDim2.fromOffset(26, 20)
			arr.Font = Enum.Font.GothamBlack
			arr.Text = "▼"
			arr.TextColor3 = GOLD
			arr.TextStrokeColor3 = INK
			arr.TextStrokeTransparency = 0
			arr.TextSize = 16
			arr.Parent = bb

			ownMarker = bb
			markerArrow = arr
		end
		if ownMarker then
			local bob = math.sin(os.clock() * 6.5) * 0.45
			ownMarker.StudsOffset = Vector3.new(0, 3.5 + bob, 0)
		end
	elseif ownMarker then
		ownMarker:Destroy()
		ownMarker = nil
		markerArrow = nil
	end
end

local function dimTeammatePaddle(paddle: BasePart)
	if dimmedParts[paddle] == nil then
		dimmedParts[paddle] = paddle.Transparency
	end
	paddle.Transparency = math.clamp(dimmedParts[paddle] + 0.40, 0.35, 0.72)

	local glow = paddle:FindFirstChild("Glow")
	if glow and glow:IsA("BasePart") then
		if dimmedParts[glow] == nil then
			dimmedParts[glow] = glow.Transparency
		end
		glow.Transparency = math.clamp(dimmedParts[glow] + 0.42, 0.42, 0.78)
	end

	if not mateTags[paddle] or mateTags[paddle].Parent ~= paddle then
		local uid = tonumber(string.match(paddle.Name, "^EnergyPaddle_(%-?%d+)$"))
		local mate = uid and Players:GetPlayerByUserId(uid)
		if mate then
			local bb = Instance.new("BillboardGui")
			bb.Name = "TeammateTag"
			bb.Size = UDim2.fromOffset(96, 20)
			bb.StudsOffset = Vector3.new(0, -1.7, 0.8)
			bb.AlwaysOnTop = true
			bb.Adornee = paddle
			bb.Parent = paddle

			local lbl = Instance.new("TextLabel")
			lbl.BackgroundTransparency = 1
			lbl.Size = UDim2.fromScale(1, 1)
			lbl.Font = Enum.Font.GothamBold
			lbl.Text = mate.DisplayName
			lbl.TextColor3 = WHITE
			lbl.TextTransparency = 0.25
			lbl.TextStrokeColor3 = INK
			lbl.TextStrokeTransparency = 0.2
			lbl.TextSize = 12
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.Parent = bb

			mateTags[paddle] = bb
		end
	end
end

RunService.RenderStepped:Connect(function()
	if not inMatch then
		return
	end
	local world = Workspace:FindFirstChild("World")
	local arena = world and world:FindFirstChild("Arena")
	local fx = (arena and arena:FindFirstChild("Effects")) or Workspace:FindFirstChild("Effects")
	if not fx then
		return
	end

	local ownPaddle: BasePart? = nil
	local mates: { BasePart } = {}
	for _, child in fx:GetChildren() do
		if child:IsA("BasePart") and string.sub(child.Name, 1, 13) == "EnergyPaddle_" then
			if child.Name == ownPaddleName then
				ownPaddle = child
			else
				table.insert(mates, child)
			end
		end
	end

	local isTeam = #mates > 0
	if ownPaddle then
		ensureOwnDecor(ownPaddle, isTeam)
	end
	if isTeam then
		for _, mp in mates do
			dimTeammatePaddle(mp)
		end
	end
end)

;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local state = payload.State or payload.state
	local spectating = payload.Spectating == true
	local nowInMatch = (state == "Playing") and not spectating
	if nowInMatch ~= inMatch then
		inMatch = nowInMatch
		exitBtn.Visible = inMatch
		if not inMatch then
			confirmDim.Visible = false
			clearFocusDecor()
		end
	end
end)
