--!strict
-- The sound button in the top right corner and its panel: everything, music, effects.
-- Also decides which music plays. What the player sets is kept with their save.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local Audio = require(script.Parent:WaitForChild("Audio"))
local SkillShow = require(script.Parent:WaitForChild("SkillShow"))

local INK, CARD, EDGE = Color3.fromRGB(18, 13, 28), Color3.fromRGB(44, 36, 64), Color3.fromRGB(94, 82, 124)
local SIGN, TEXT, MUTED = Color3.fromRGB(255, 205, 66), Color3.fromRGB(245, 248, 255), Color3.fromRGB(165, 178, 205)

local gui = Instance.new("ScreenGui")
gui.Name = "SoundSettings"
gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder = false, true, 20
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function round(o: Instance, r: number)
	local c = o:FindFirstChildWhichIsA("UICorner") or Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function edge(o: Instance, color: Color3, w: number)
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.ApplyStrokeMode = color, w, Enum.ApplyStrokeMode.Border
	s.Parent = o
end
local function button(parent: Instance, name: string, text: string, size: UDim2, pos: UDim2, anchor: Vector2): TextButton
	local b = Instance.new("TextButton")
	b.Name, b.Text, b.Size, b.Position, b.AnchorPoint = name, text, size, pos, anchor
	b.BackgroundColor3, b.TextColor3, b.Font, b.TextSize = CARD, TEXT, Enum.Font.GothamBold, 18
	b.Parent = parent
	round(b, 10)
	return b
end

local open = button(gui, "Open", "", UDim2.fromOffset(44, 44), UDim2.new(1, -20, 0, 16), Vector2.new(1, 0))
open.BackgroundColor3, open.BackgroundTransparency = INK, 0.1
round(open, 22)
edge(open, EDGE, 2)
local openScale = Instance.new("UIScale")
openScale.Parent = open
local waves: { Frame } = {} -- a small speaker with bars: it goes grey when everything is off
for i, h in { 10, 20, 14, 7 } do
	local bar = Instance.new("Frame")
	bar.BorderSizePixel, bar.BackgroundColor3 = 0, SIGN
	bar.AnchorPoint, bar.Position, bar.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, (i - 2.5) * 6, 0.5, 0), UDim2.fromOffset(3, h)
	bar.Parent = open
	round(bar, 2)
	waves[i] = bar
end

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.AnchorPoint, panel.Position, panel.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(400, 268)
panel.BackgroundColor3, panel.Visible, panel.Active = INK, false, true
panel.Parent = gui
round(panel, 16)
edge(panel, SIGN, 2)
local panelScale = Instance.new("UIScale")
panelScale.Parent = panel

local function label(text: string, x: number, y: number, w: number, size: number, color: Color3, right: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Text, l.TextSize, l.TextColor3, l.Font = 1, text, size, color, Enum.Font.GothamBold
	l.Position, l.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, 26)
	l.TextXAlignment = right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
	l.Parent = panel
	return l
end
label("ตั้งค่าเสียง", 22, 16, 250, 22, TEXT)
local close = button(panel, "Close", "X", UDim2.fromOffset(40, 40), UDim2.new(1, -12, 0, 10), Vector2.new(1, 0))

local saveAt: number? = nil
local draws: { () -> () } = {}
local function change(name: string, v: number)
	Audio.Set(name, v)
	saveAt = os.clock() + 0.8
	for _, d in draws do
		d()
	end
end

local levels = Audio.Levels :: any
local usual = table.clone(levels) -- what "on" goes back to
local ROWS = { { "Master", "เสียงรวม" }, { "Music", "เพลง" }, { "Effects", "เอฟเฟกต์" } }
local dragging: ((number) -> ())? = nil

for i, r in ROWS do
	local name, y = r[1], 66 + (i - 1) * 64
	label(r[2], 22, y, 120, 17, TEXT)
	local pct = label("", 150, y, 146, 15, MUTED, true)
	local toggle = button(panel, name .. "Toggle", "", UDim2.fromOffset(66, 44), UDim2.new(1, -20, 0, y + 4), Vector2.new(1, 0))
	toggle.TextSize = 16

	local track = Instance.new("TextButton") -- taller than it looks, so a thumb can grab it
	track.Name, track.Text, track.BackgroundTransparency, track.AutoButtonColor = name .. "Track", "", 1, false
	track.Position, track.Size = UDim2.fromOffset(22, y + 24), UDim2.fromOffset(274, 32)
	track.Parent = panel
	local groove = Instance.new("Frame")
	groove.AnchorPoint, groove.Position, groove.Size, groove.BackgroundColor3 = Vector2.new(0, 0.5), UDim2.fromScale(0, 0.5), UDim2.new(1, 0, 0, 8), CARD
	groove.Parent = track
	round(groove, 4)
	local fill = groove:Clone()
	fill.BackgroundColor3 = SIGN
	fill.Parent = track
	local knob = Instance.new("Frame")
	knob.AnchorPoint, knob.Size, knob.BackgroundColor3 = Vector2.new(0.5, 0.5), UDim2.fromOffset(20, 20), TEXT
	knob.Parent = track
	round(knob, 10)

	local function draw()
		local v = levels[name]
		fill.Size = UDim2.new(v, 0, 0, 8)
		knob.Position = UDim2.fromScale(v, 0.5)
		pct.Text = v > 0 and `{math.round(v * 100)}%` or "ปิดอยู่"
		toggle.Text = v > 0 and "เปิด" or "ปิด"
		toggle.BackgroundColor3 = v > 0 and SIGN or CARD
		toggle.TextColor3 = v > 0 and INK or MUTED
	end
	table.insert(draws, draw)
	draw()

	local function slide(x: number)
		local v = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		v = math.round(v * 20) / 20
		if v ~= levels[name] then
			if v > 0 then
				usual[name] = v
			end
			change(name, v)
			if name ~= "Music" then
				Audio.Play("tick", 1.2)
			end
		end
	end
	track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = slide
			slide(input.Position.X)
		end
	end)
	toggle.Activated:Connect(function()
		change(name, levels[name] > 0 and 0 or usual[name])
		Audio.Play("tick", 1.2)
	end)
end
table.insert(draws, function()
	local on = levels.Master > 0 and (levels.Music > 0 or levels.Effects > 0)
	for _, b in waves do
		b.BackgroundColor3 = on and SIGN or EDGE
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		dragging(input.Position.X)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		dragging = nil
	end
end)
open.Activated:Connect(function()
	panel.Visible = not panel.Visible
	Audio.Play("tick", 1)
end)
close.Activated:Connect(function()
	panel.Visible = false
	Audio.Play("tick", 0.8)
end)

local inMatch = false
local function fit()
	local vp = (Workspace.CurrentCamera :: Camera).ViewportSize
	local s = math.clamp(math.min(vp.X * 0.9 / 700, vp.Y / 620), 0.5, 1.25) -- the same rule as the coin counter beside it
	openScale.Scale = math.max(s, 0.75)
	open.Position = UDim2.new(1, inMatch and -20 or -math.ceil(32 + 150 * s), 0, 16)
	panelScale.Scale = math.clamp(math.min(vp.X * 0.94 / 400, vp.Y * 0.9 / 268), 0.6, 1.15)
end
(Workspace.CurrentCamera :: Camera):GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	local now = p.State == "Playing" or p.State == "Victory" or p.State == "Defeat"
	if now ~= inMatch then
		inMatch = now
		fit()
	end
	Audio.Music(now and "Match" or "Lobby")
end)

RunService.Heartbeat:Connect(function()
	open.Visible = not SkillShow.Active
	if saveAt and os.clock() > saveAt and not dragging then
		saveAt = nil
		;(Remotes.SetAudio :: RemoteEvent):FireServer(table.clone(levels))
	end
end)

local ok, profile = pcall(function()
	return (Remotes.GetProfile :: RemoteFunction):InvokeServer()
end)
if ok and type(profile) == "table" and type(profile.Audio) == "table" and not saveAt then
	for _, r in ROWS do
		local v = profile.Audio[r[1]]
		if type(v) == "number" then
			Audio.Set(r[1], v)
			if v > 0 then
				usual[r[1]] = v
			end
		end
	end
	for _, d in draws do
		d()
	end
end
