--!strict
-- MatchExitAndFocus.client.luau
-- 1) In-match Exit ("ออก") icon button with quick confirmation popup so players can leave cleanly for friends.
-- 2) Co-op: teammates' paddles and avatars turn grey on this screen only (their hero balls and skills keep full colour); the own one keeps its colours and a still golden rim.
-- Zero-Neon cel-shaded style.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = require(Shared:WaitForChild("Remotes"))
local MateGrey = require(script.Parent:WaitForChild("MateGrey"))
local MobileHud = require(script.Parent:WaitForChild("MobileHud"))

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
exitBtn.Text = "LEAVE"
exitBtn.TextColor3 = WHITE
exitBtn.TextSize = 15
exitBtn.AutoButtonColor = false
exitBtn.Visible = false
exitBtn.Parent = gui
corner(exitBtn, 12)
stroke(exitBtn, INK, 2.5, 0)
MobileHud.OnChange(function() -- จอมือถือ: เล็กลงและชิดปุ่มเสียง
	local k = MobileHud.Scale()
	MobileHud.Dress(exitBtn, MobileHud.IsCompact() and {
		Position = UDim2.new(1, -math.round(60 * k), 0, math.round(9 * k)),
		Size = UDim2.fromOffset(math.round(48 * k), math.round(38 * k)),
		TextSize = math.round(13 * k),
	} or nil)
end)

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
title.Text = "Leave match for lobby?"
title.TextColor3 = WHITE
title.TextSize = 19
title.Parent = box

local sub = Instance.new("TextLabel")
sub.BackgroundTransparency = 1
sub.Position = UDim2.fromOffset(18, 50)
sub.Size = UDim2.new(1, -36, 0, 36)
sub.Font = Enum.Font.GothamBold
sub.Text = "Leaving early forfeits all rewards for this match."
sub.TextColor3 = MUTED
sub.TextSize = 13
sub.TextWrapped = true
sub.Parent = box

local stayBtn = Instance.new("TextButton")
stayBtn.Position = UDim2.fromOffset(18, 106)
stayBtn.Size = UDim2.fromOffset(138, 42)
stayBtn.BackgroundColor3 = CARD
stayBtn.Font = Enum.Font.GothamBlack
stayBtn.Text = "STAY"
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
confirmBtn.Text = "LEAVE"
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

------------------------------------------------------------------ 2) โหมดทีม: ไม้ของเพื่อนเป็นสีเทา ไม้ของเราสีเดิม
-- เปลี่ยนเฉพาะที่เครื่องนี้ ไม่มีอะไรกะพริบ เล่นคนเดียวไม่มีไม้เทา
local MATE_BAR = Color3.fromRGB(150, 152, 158)
local MATE_GLOW = Color3.fromRGB(112, 114, 120)
local MATE_FADE = 0.3 -- จางลงเล็กน้อย
local PREFIX = "EnergyPaddle_"

local inMatch = false
local ownPaddleName = PREFIX .. tostring(player.UserId)
local ownHighlight: Highlight? = nil
local coat = MateGrey.Coat() -- ไม้ของเพื่อน
local avatars: { [Player]: { char: Model, coat: MateGrey.Coat } } = {} -- ตัวผู้เล่นของเพื่อนที่ยืนอยู่หลังไม้
local avatarsAt = 0
local mateTags: { [BasePart]: BillboardGui } = {}

local function paint(o: Instance, prop: string, value: any)
	MateGrey.Paint(coat, o, prop, value)
end

local function clearAvatars()
	for _, a in avatars do
		MateGrey.Clear(a.coat)
	end
	table.clear(avatars)
end

-- ตัวผู้เล่นของเพื่อนกับอาวุธที่ถือ: เทาเหมือนไม้ (ลูกบอลฮีโร่สีเต็ม) มีหลายชิ้นและแทบไม่เปลี่ยน จึงตรวจแค่ 4 ครั้งต่อวินาที
local function greyAvatars(fx: Instance)
	if not MateGrey.On() then -- คัตซีนได้สีจริง
		clearAvatars()
		avatarsAt = 0
		return
	end
	if os.clock() < avatarsAt then
		return
	end
	avatarsAt = os.clock() + 0.25
	for mate, a in avatars do
		if mate.Character ~= a.char or not fx:FindFirstChild(PREFIX .. mate.UserId) then
			MateGrey.Clear(a.coat)
			avatars[mate] = nil
		end
	end
	for _, mate in Players:GetPlayers() do
		local char = mate.Character
		if mate ~= player and char and fx:FindFirstChild(PREFIX .. mate.UserId) then
			local a = avatars[mate] or { char = char, coat = MateGrey.Coat() }
			avatars[mate] = a
			MateGrey.Model(a.coat, char)
		end
	end
end

local function clearFocusDecor()
	if ownHighlight then
		ownHighlight:Destroy()
		ownHighlight = nil
	end
	MateGrey.Clear(coat)
	clearAvatars()
	for _, tag in mateTags do
		tag:Destroy()
	end
	table.clear(mateTags)
end

-- ขอบทองนิ่งๆ บนไม้ที่เครื่องนี้วาดเอง (ไม้ของเซิร์ฟเวอร์ถูกซ่อนไว้)
local function outlineOwn()
	local fx = Workspace:FindFirstChild("ClientVFX")
	local mine = fx and fx:FindFirstChild("LocalPaddle")
	local target = mine and mine:FindFirstChild("Bar")
	if not target or ownHighlight and ownHighlight.Parent == target then
		return
	end
	if ownHighlight then
		ownHighlight:Destroy()
	end
	local hl = Instance.new("Highlight")
	hl.Name = "SelfPaddleHighlight"
	hl.FillTransparency = 1
	hl.OutlineColor = GOLD
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Adornee = target
	hl.Parent = target
	ownHighlight = hl
end

local function greyPart(p: BasePart, color: Color3)
	if p:IsA("MeshPart") then
		paint(p, "TextureID", "") -- สีของไม้อยู่ในรูปพื้นผิว
	end
	paint(p, "Material", Enum.Material.SmoothPlastic)
	paint(p, "Color", color)
	paint(p, "Transparency", MATE_FADE)
end

local function greyMate(paddle: BasePart)
	greyPart(paddle, MATE_BAR)
	for _, d in paddle:GetDescendants() do
		if d:IsA("BasePart") then
			greyPart(d, MATE_GLOW)
		elseif d:IsA("Light") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("ParticleEmitter") then
			paint(d, "Enabled", false)
		end
	end

	if not mateTags[paddle] then
		local uid = tonumber(string.sub(paddle.Name, #PREFIX + 1))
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

	-- เพื่อนออกจากแมตช์หรือไม้ถูกสร้างใหม่: ลืมชิ้นที่หายไปแล้ว
	for o in coat.looks do
		if not o:IsDescendantOf(fx) then
			coat.looks[o] = nil
		end
	end
	for paddle, tag in mateTags do
		if not paddle:IsDescendantOf(fx) then
			tag:Destroy()
			mateTags[paddle] = nil
		end
	end

	for _, child in fx:GetChildren() do
		if child:IsA("BasePart") and string.sub(child.Name, 1, #PREFIX) == PREFIX then
			if child.Name == ownPaddleName then
				outlineOwn()
			else
				greyMate(child)
			end
		end
	end
	greyAvatars(fx)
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
