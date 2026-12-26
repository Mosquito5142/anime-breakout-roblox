--!strict
-- The day's quests: a button in the lobby and its panel. Rewards are paid by the server when a match ends,
-- there is nothing to collect here.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Daily = require(Shared:WaitForChild("Daily"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local HudIcons = require(script.Parent:WaitForChild("HudIcons"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))

local INK, CARD, EDGE = Color3.fromRGB(18, 13, 28), Color3.fromRGB(44, 36, 64), Color3.fromRGB(94, 82, 124)
local SIGN, TEXT, MUTED = Color3.fromRGB(255, 205, 66), Color3.fromRGB(245, 248, 255), Color3.fromRGB(165, 178, 205)
local DONE = Color3.fromRGB(45, 220, 130)
local WIDE, ROW = 440, 58

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset, gui.DisplayOrder, gui.Enabled = "Quests", false, true, 6, false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function round(o: Instance, r: number, stroke: Color3?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
	if stroke then
		local s = Instance.new("UIStroke")
		s.Color, s.Thickness, s.ApplyStrokeMode = stroke, 2, Enum.ApplyStrokeMode.Border
		s.Parent = o
	end
end
local function label(parent: Instance, x: number, y: number, w: number, size: number, color: Color3, right: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.TextSize, l.TextColor3, l.Font, l.Text = 1, size, color, Enum.Font.GothamBold, ""
	l.Position, l.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, 24)
	l.TextXAlignment = right and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end
local function scaled(o: GuiObject, w: number, h: number, most: number)
	local s = Instance.new("UIScale")
	s.Parent = o
	local function bind(cam: Camera)
		local function fit()
			local v = cam.ViewportSize
			s.Scale = math.clamp(math.min(v.X * 0.94 / w, v.Y * 0.9 / h), 0.5, most)
		end
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
		fit()
	end
	if Workspace.CurrentCamera then
		bind(Workspace.CurrentCamera)
	else
		task.spawn(function()
			while not Workspace.CurrentCamera do
				Workspace:GetPropertyChangedSignal("CurrentCamera"):Wait()
			end
			bind(Workspace.CurrentCamera)
		end)
	end
end

local openHolder, open, openWord = HudIcons.Button(gui, "Open", Color3.fromHex("FF8A3D"), "เควส")
HudIcons.Draw(open, "Quest")
LobbyShow.Juice(open)
HudIcons.OnResize(function()
	openHolder.Position = UDim2.fromOffset(20, HudIcons.LeftTop())
	HudIcons.Fit(openHolder).Scale = HudIcons.Scale()
end)

local HEIGHT = 58 + 5 * ROW + 48
local panel = Instance.new("Frame")
panel.Name, panel.AnchorPoint, panel.Position, panel.Size = "Panel", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(WIDE, HEIGHT)
panel.BackgroundColor3, panel.Visible, panel.Active = INK, false, true
panel.Parent = gui
round(panel, 16, SIGN)
scaled(panel, WIDE, HEIGHT, 1.15)
label(panel, 20, 16, 200, 22, TEXT).Text = "เควสวันนี้"
local clock = label(panel, 170, 17, 200, 15, MUTED, true)
local close = Instance.new("TextButton")
close.Name, close.AnchorPoint, close.Position, close.Size = "Close", Vector2.new(1, 0), UDim2.new(1, -12, 0, 10), UDim2.fromOffset(38, 38)
close.BackgroundColor3, close.Font, close.TextSize, close.TextColor3, close.Text = CARD, Enum.Font.GothamBold, 18, TEXT, "X"
close.Parent = panel
round(close, 10)

type Row = { text: TextLabel, count: TextLabel, coins: TextLabel, fill: Frame }
local rows: { Row } = {}
for i = 1, 5 do
	local f = Instance.new("Frame")
	f.Name, f.Position, f.Size = "Row" .. i, UDim2.fromOffset(16, 58 + (i - 1) * ROW), UDim2.fromOffset(WIDE - 32, ROW - 8)
	f.BackgroundColor3 = CARD
	f.Parent = panel
	round(f, 10)
	local groove = Instance.new("Frame")
	groove.Position, groove.Size, groove.BackgroundColor3 = UDim2.new(0, 14, 1, -13), UDim2.new(1, -120, 0, 6), INK
	groove.Parent = f
	round(groove, 3)
	local fill = Instance.new("Frame")
	fill.Size, fill.BackgroundColor3 = UDim2.fromScale(0, 1), SIGN
	fill.Parent = groove
	round(fill, 3)
	rows[i] = { text = label(f, 14, 8, 220, 17, TEXT), count = label(f, 202, 8, 100, 15, MUTED, true), coins = label(f, 306, 13, 90, 18, SIGN, true), fill = fill }
end
local quota = label(panel, 20, HEIGHT - 38, WIDE - 40, 15, MUTED)

local function show(row: Row, text: string, have: number, goal: number, coins: number)
	local done = have >= goal
	row.text.Text, row.count.Text = text, done and "สำเร็จ" or `{have}/{goal}`
	row.count.TextColor3, row.coins.TextColor3 = done and DONE or MUTED, done and MUTED or SIGN
	row.coins.Text = `+{coins}`
	row.fill.Size, row.fill.BackgroundColor3 = UDim2.fromScale(math.clamp(have / goal, 0, 1), 1), done and DONE or SIGN
end
local function refresh()
	local ok, profile = pcall(function()
		return (Remotes.GetProfile :: RemoteFunction):InvokeServer()
	end)
	if not ok or type(profile) ~= "table" or type(profile.Daily) ~= "table" then
		return
	end
	local day = profile.Daily
	local list = Daily.Quests(day.Day)
	local done = 0
	for i, q in list do
		local have = day.Progress[q.Id] or 0
		done += have >= q.Goal and 1 or 0
		show(rows[i], q.Text, have, q.Goal, q.Coins)
	end
	show(rows[#list + 1], "ทำเควสครบทุกอย่าง", done, #list, Daily.BONUS)
	quota.Text = `เงินจากการเล่นด่านวันนี้  {day.Earned}/{Daily.MATCH_CAP}`
	openWord.Text = `เควส {done}/{#list}`
	openWord.TextColor3 = done >= #list and DONE or TEXT
end

local state = ""
local function place()
	gui.Enabled = state == "Lobby" and not LobbyShow.Active
	if not gui.Enabled then
		panel.Visible = false
	end
end
open.MouseButton1Click:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		local left = Daily.SecondsLeft(os.time())
		clock.Text = `เริ่มใหม่ใน {left // 3600} ชม. {left % 3600 // 60} นาที`
		refresh()
	end
end)
close.MouseButton1Click:Connect(function()
	panel.Visible = false
end)
LobbyShow.Changed.Event:Connect(place)
;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	if type(p) == "table" and p.State ~= state then
		state = p.State
		place()
		if state == "Lobby" then
			refresh()
		end
	end
end)
