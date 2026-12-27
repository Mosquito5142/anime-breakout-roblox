--!strict
-- The screen between servers (on the way to the arena, waiting for the team, on the way home)
-- and short messages from the server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local INK, SIGN, TEXT = Color3.fromRGB(18, 13, 28), Color3.fromRGB(255, 205, 66), Color3.fromRGB(245, 248, 255)

local function screen(name: string, order: number): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name, g.ResetOnSpawn, g.IgnoreGuiInset, g.DisplayOrder = name, false, true, order
	return g
end
local function text(parent: Instance, size: number, color: Color3, y: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Font, l.TextSize, l.TextColor3 = 1, Enum.Font.GothamBold, size, color
	l.AnchorPoint, l.Position, l.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, y), UDim2.new(0.9, 0, 0, 40)
	l.TextWrapped = true
	l.Parent = parent
	return l
end

local cover = screen("Travel", 50)
cover.Enabled = false
local back = Instance.new("Frame")
back.Size, back.BackgroundColor3, back.BorderSizePixel, back.Active = UDim2.fromScale(1, 1), INK, 0, true
back.Parent = cover
local title = text(back, 30, SIGN, -20)
local sub = text(back, 18, TEXT, 24)
cover.Parent = playerGui

local shown = ""
local function show(a: string, b: string)
	local key = a .. b
	if key == shown then
		return
	end
	shown = key
	title.Text, sub.Text = a, b
	cover.Enabled = a ~= ""
	if a ~= "" then
		local copy = cover:Clone()
		copy.Name = "TravelScreen"
		TeleportService:SetTeleportGui(copy) -- the same picture while Roblox changes servers
	end
end

;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	if type(p) ~= "table" then
		return
	end
	if p.Travelling == "Raid" then
		show("ENTERING ARENA...", "Private instance for your squad")
	elseif p.Travelling == "Home" then
		show("RETURNING TO LOBBY...", "Bringing your squad back together")
	elseif p.Gathering then
		show("WAITING FOR SQUAD...", `Arrived: {p.Gathering.Here}/{p.Gathering.Of}`)
	else
		show("", "")
	end
end)

-- arriving for a raid: covered from the first moment, until the server says what is going on
local brought: any = TeleportService:GetLocalPlayerTeleportData()
if type(brought) == "table" and brought.Raid and shown == "" then
	show("WAITING FOR SQUAD...", "Loading...")
end

local toasts = screen("Notice", 60)
toasts.Parent = playerGui
local toast: TextLabel? = nil
;(Remotes.Notice :: RemoteEvent).OnClientEvent:Connect(function(message: any)
	if type(message) ~= "string" then
		return
	end
	if toast then
		toast:Destroy()
	end
	local l = text(toasts, 17, TEXT, 0)
	l.AnchorPoint, l.Position, l.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 74), UDim2.new(0.8, 0, 0, 0)
	l.AutomaticSize, l.Text = Enum.AutomaticSize.Y, message
	l.BackgroundColor3, l.BackgroundTransparency = INK, 0.05
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(520, 200)
	limit.Parent = l
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 12), UDim.new(0, 12), UDim.new(0, 16), UDim.new(0, 16)
	pad.Parent = l
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = l
	toast = l
	task.delay(6, function()
		if toast == l then
			toast = nil
			TweenService:Create(l, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
			task.wait(0.4)
			l:Destroy()
		end
	end)
end)
