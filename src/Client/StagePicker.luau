--!strict
-- The row of LV1 to LV3 buttons: above FIGHT for one player, and in the panel of whoever leads a circle.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Stages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stages"))
local HudIcons = require(script.Parent:WaitForChild("HudIcons"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))

local INK, CARD, EDGE = Color3.fromRGB(18, 13, 28), Color3.fromRGB(34, 27, 50), Color3.fromRGB(94, 82, 124)
local SIGN, TEXT, MUTED = Color3.fromRGB(255, 205, 66), Color3.fromRGB(245, 248, 255), Color3.fromRGB(165, 178, 205)
local GAP = 6

local StagePicker = {}

-- `Low`: only LV and a padlock, `Refused` tells why a closed stage cannot be picked.
export type Low = { Height: number, Refused: (string) -> () }
export type Picker = { frame: Frame, show: (selected: number, cleared: number) -> () }

local function line(parent: Instance, y: number, h: number, size: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, h)
	l.Font, l.TextSize = Enum.Font.GothamBlack, size
	l.Parent = parent
	return l
end

function StagePicker.new(parent: Instance, position: UDim2, width: number, pick: (number) -> (), low: Low?): Picker
	local high = low and low.Height or 42
	local frame = Instance.new("Frame")
	frame.Name, frame.BackgroundTransparency = "Stages", 1
	frame.Position, frame.Size = position, UDim2.fromOffset(width, high)
	frame.Parent = parent
	local each = (width - GAP * (#Stages.List - 1)) / #Stages.List
	local chips: { any } = {}
	for i, stage in Stages.List do
		local b = Instance.new("TextButton")
		b.Name, b.Text, b.AutoButtonColor = "LV" .. i, "", false
		b.Position, b.Size = UDim2.fromOffset((i - 1) * (each + GAP), 0), UDim2.fromOffset(each, high)
		b.Parent = frame
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, low and high / 2 or 10)
		corner.Parent = b
		local stroke = Instance.new("UIStroke")
		stroke.Thickness, stroke.ApplyStrokeMode = low and 2.5 or 1.5, Enum.ApplyStrokeMode.Border
		stroke.Parent = b
		local big, small = line(b, low and 0 or 5, low and high or 18, 16), line(b, 23, 14, 11)
		big.Text = "LV" .. i
		small.Visible = low == nil
		local lock: Frame? = nil
		if low then
			local l = Instance.new("Frame")
			l.Name, l.BackgroundTransparency, l.AnchorPoint = "Lock", 1, Vector2.new(0.5, 0.5)
			l.Position, l.Size = UDim2.new(1, -13, 0.5, 0), UDim2.fromOffset(16, 20)
			l.Parent = b
			HudIcons.Draw(l, "Lock")
			lock = l
		end
		b.MouseButton1Click:Connect(function()
			if chips[i].open then
				pick(i)
			elseif low then
				low.Refused(chips[i].small.Text)
			end
		end)
		LobbyShow.Juice(b)
		chips[i] = { b = b, stroke = stroke, big = big, small = small, name = stage.Name, lock = lock, open = false }
	end

	local function show(selected: number, cleared: number)
		for i, c in chips do
			local access = Stages.Access(i, cleared)
			local open, on = access == "Open", i == selected
			c.b.Active, c.open = open or low ~= nil, open
			if c.lock then
				c.lock.Visible = not open
				c.big.Size = UDim2.new(1, open and 0 or -14, 0, high)
			end
			c.b.BackgroundColor3, c.b.BackgroundTransparency = on and SIGN or open and CARD or INK, (open or low) and 0 or 0.35
			c.stroke.Color = low and INK or on and SIGN or EDGE
			c.big.TextColor3 = on and INK or open and TEXT or MUTED
			c.small.TextColor3 = on and INK or MUTED
			c.small.TextSize = open and 11 or 15 -- Thai letters come out smaller
			c.small.Text = access == "Soon" and "เร็วๆ นี้" or access == "Locked" and `ชนะ LV{i - 1} ก่อน` or c.name
		end
	end
	show(1, 0)
	return { frame = frame, show = show }
end

return StagePicker
