--!strict
-- Fills the two Top 10 boards beside the station gate (World.Lobby.TopBoards, parts Solo and Team) with what
-- Server/Leaderboard publishes. The player's own rows are gold, and their best is at the bottom.
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Stages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stages"))

local player = Players.LocalPlayer
local hex = Color3.fromHex
local INK, ROW, ROW2, TEXT, MUTED, GOLD = hex("120D1C"), hex("221A36"), hex("1B142C"), hex("F5F8FF"), hex("8F88AC"), hex("FFCD42")
local MEDAL = { GOLD, hex("D5DEEA"), hex("E0935A") }
local TITLES: { [string]: { string } } = { Solo = { "TOP 10 เดี่ยว", "38D6FF" }, Team = { "TOP 10 ทีม", "2BE58E" } }
local COUNT, HEAD, LINE = 10, 78, 43

local scores = ReplicatedStorage:WaitForChild("TopScores")
local boards = Workspace:WaitForChild("World"):WaitForChild("Lobby"):WaitForChild("TopBoards")

local function label(parent: Instance, x: number, w: number, size: number, align: Enum.TextXAlignment, scaleToFit: boolean?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.new(x, 0, 0, 0), UDim2.fromScale(w, 1)
	l.Font, l.TextSize, l.TextColor3, l.TextXAlignment = Enum.Font.GothamBold, size, TEXT, align
	l.TextTruncate, l.Text = Enum.TextTruncate.AtEnd, ""
	if scaleToFit then
		l.TextScaled = true
		local constraint = Instance.new("UITextSizeConstraint")
		constraint.MaxTextSize = size
		constraint.MinTextSize = 14
		constraint.Parent = l
	end
	l.Parent = parent
	return l
end
local function bar(parent: Instance, y: number, h: number, color: Color3): Frame
	local f = Instance.new("Frame")
	f.BackgroundColor3, f.BorderSizePixel = color, 0
	f.Position, f.Size = UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, h)
	f.Parent = parent
	return f
end

for kind, title in TITLES do
	local part = boards:WaitForChild(kind) :: BasePart
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Face, gui.SizingMode, gui.PixelsPerStud = "Top" .. kind, Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50
	gui.LightInfluence, gui.MaxDistance, gui.Adornee = 0, 160, part
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local back = Instance.new("Frame")
	back.BackgroundColor3, back.BorderSizePixel, back.Size = INK, 0, UDim2.fromScale(1, 1)
	back.Parent = gui
	local head = bar(back, 0, HEAD, hex(title[2]))
	local big = label(head, 0.03, 0.94, 50, Enum.TextXAlignment.Center, true)
	big.Font, big.TextColor3, big.Text = Enum.Font.GothamBlack, INK, title[1]
	local lines = {}
	for i = 1, COUNT do
		local f = bar(back, HEAD + (i - 1) * LINE, LINE, i % 2 == 1 and ROW or ROW2)
		lines[i] = {
			place = label(f, 0.02, 0.1, 30, Enum.TextXAlignment.Center),
			name = label(f, 0.13, 0.54, 28, Enum.TextXAlignment.Left),
			score = label(f, 0.69, 0.28, 30, Enum.TextXAlignment.Right, true),
		}
		lines[i].place.Font, lines[i].score.Font = Enum.Font.GothamBlack, Enum.Font.GothamBlack
	end
	local foot = bar(back, HEAD + COUNT * LINE, 42, INK)
	local mine = label(foot, 0.04, 0.92, 24, Enum.TextXAlignment.Center, true)

	local function draw()
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(scores:GetAttribute(kind) :: any or "[]")
		end)
		local list = (ok and type(decoded) == "table") and decoded or {}
		local at: number? = nil
		for i, l in lines do
			local r = list[i]
			local own = r ~= nil and type(r.Ids) == "table" and table.find(r.Ids, player.UserId) ~= nil
			at = at or own and i or nil
			l.place.Text, l.name.Text, l.score.Text = tostring(i), r and r.Name or "—", r and Stages.Points(r.Score) or ""
			l.place.TextColor3 = MEDAL[i] or MUTED
			l.name.TextColor3 = own and GOLD or r and TEXT or MUTED
			l.score.TextColor3 = own and GOLD or TEXT
		end
		local best = player:GetAttribute("Best" .. kind) :: number? or 0
		mine.Text = at and `คุณอยู่อันดับ {at}` or best > 0 and `ดีที่สุดของคุณ {Stages.Points(best)}` or "ยังไม่มีคะแนน ลองเล่นดูสักตา"
		mine.TextColor3 = at and GOLD or MUTED
	end
	draw()
	scores:GetAttributeChangedSignal(kind):Connect(draw)
	player:GetAttributeChangedSignal("Best" .. kind):Connect(draw)
end
