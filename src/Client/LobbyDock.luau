--!strict
-- Along the bottom of the lobby: three round pictures (hero, ball style, summon) and the button that starts the fight,
-- with the stages above it. Everything keeps to the edges so the street and the player's own character stay in view.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Stages = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Stages"))
local HudIcons = require(script.Parent:WaitForChild("HudIcons"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))
local StagePicker = require(script.Parent:WaitForChild("StagePicker"))
local Thumb = require(script.Parent:WaitForChild("Thumb"))

local LobbyDock = {}

local INK, GOLD = HudIcons.Ink, Color3.fromHex("FFD042")
local MUTED = Color3.fromRGB(165, 178, 205)
local CIRCLE, GAP, EDGE = 64, 18, 20
local DOCK_W, DOCK_H = CIRCLE * 3 + GAP * 2, CIRCLE + 4 + HudIcons.LABEL
local PLAY_W, PLAY_H, PILL_H = 184, 60, 30
local V2 = Vector2.new

type Circle = { btn: TextButton, art: Frame, ring: UIStroke, wash: UIGradient, shows: string }
export type Dock = {
	Hero: TextButton, Ball: TextButton, Gacha: TextButton, Play: TextButton,
	ShowHero: (id: string?, known: boolean) -> (),
	ShowBall: (id: string, color: Color3) -> (),
	ShowStage: (selected: number, cleared: number) -> (),
	ShowFirst: (first: boolean) -> (),
	ShowGift: (label: string?) -> (),
}

local function corner(o: Instance, r: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = r
	c.Parent = o
end
local function stroke(o: Instance, color: Color3, w: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.ApplyStrokeMode = color, w, Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end

local function circle(parent: Instance, name: string, word: string, at: number): Circle
	local holder = Instance.new("Frame") -- the word stays still while the button hops
	holder.Name, holder.BackgroundTransparency = name .. "Holder", 1
	holder.Position, holder.Size = UDim2.fromOffset((at - 1) * (CIRCLE + GAP), 0), UDim2.fromOffset(CIRCLE, CIRCLE)
	holder.Parent = parent
	local btn = Instance.new("TextButton")
	btn.Name, btn.Text, btn.AutoButtonColor = name, "", false
	btn.AnchorPoint, btn.Position, btn.Size = V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	btn.BackgroundColor3 = Color3.new(1, 1, 1)
	btn.Parent = holder
	corner(btn, UDim.new(0.5, 0))
	stroke(btn, INK, 6) -- ink outside, the colour inside it
	local wash = Instance.new("UIGradient")
	wash.Rotation = 90
	wash.Parent = btn
	local rim = Instance.new("Frame")
	rim.Name, rim.BackgroundTransparency, rim.Size = "Rim", 1, UDim2.fromScale(1, 1)
	rim.Parent = btn
	corner(rim, UDim.new(0.5, 0))
	local ring = stroke(rim, MUTED, 3)
	local art = Instance.new("Frame")
	art.Name, art.BackgroundTransparency = "Art", 1
	art.AnchorPoint, art.Position, art.Size = V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.98, 0.98)
	art.Parent = btn
	HudIcons.Caption(holder, word, 14, CIRCLE + 6)
	LobbyShow.Juice(btn)
	return { btn = btn, art = art, ring = ring, wash = wash, shows = "" }
end

local function show(c: Circle, key: string, color: Color3, draw: (Instance) -> ())
	if c.shows == key then
		return
	end
	c.shows = key
	c.ring.Color = color
	local top, low = INK:Lerp(color, 0.62), INK:Lerp(color, 0.3)
	c.wash.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(0.62, top), ColorSequenceKeypoint.new(0.63, low), ColorSequenceKeypoint.new(1, low),
	})
	c.art:ClearAllChildren()
	draw(c.art)
end

function LobbyDock.new(parent: Instance, heroColor: (string) -> Color3, pick: (number) -> ()): Dock
	local bar = Instance.new("Frame")
	bar.Name, bar.BackgroundTransparency, bar.Size = "BottomBar", 1, UDim2.fromOffset(DOCK_W, DOCK_H)
	bar.Parent = parent
	local hero = circle(bar, "OpenHeroesBtn", "ฮีโร่", 1)
	local ball = circle(bar, "OpenLoadoutBtn", "พลังบอล", 2)
	local gacha = circle(bar, "OpenGachaBtn", "สุ่ม", 3)
	show(gacha, "Gacha", Color3.fromHex("A94BFF"), function(art)
		HudIcons.Draw(art, "Gacha")
	end)
	gacha.ring.Color = GOLD
	-- ป้ายเล็กบนปุ่มสุ่ม: ของขวัญหรือตั๋วฟรีที่ยังไม่ได้ใช้
	local badge = Instance.new("TextLabel")
	badge.Name, badge.Visible, badge.ZIndex = "GiftBadge", false, 3
	badge.AnchorPoint, badge.Position, badge.Size = V2(0.5, 0.5), UDim2.new(0.5, 0, 0, -4), UDim2.fromOffset(84, 22)
	badge.BackgroundColor3, badge.TextColor3 = GOLD, INK
	badge.Font, badge.TextSize = Enum.Font.GothamBlack, 13
	badge.Parent = gacha.btn
	corner(badge, UDim.new(0.5, 0))
	stroke(badge, INK, 2)

	local playCorner = Instance.new("Frame")
	playCorner.Name, playCorner.BackgroundTransparency, playCorner.Size = "PlayCorner", 1, UDim2.fromOffset(PLAY_W, PILL_H + 10 + PLAY_H)
	playCorner.Parent = parent
	local play = Instance.new("TextButton")
	play.Name, play.Text, play.AutoButtonColor = "StartSoloBtn", "", false
	play.AnchorPoint, play.Position, play.Size = V2(0.5, 0.5), UDim2.new(0.5, 0, 1, -PLAY_H / 2), UDim2.fromOffset(PLAY_W, PLAY_H)
	play.Parent = playCorner
	corner(play, UDim.new(0.5, 0))
	stroke(play, INK, 3)
	HudIcons.Bands(play, GOLD, Color3.fromHex("E79A1C"), 0.86)
	local disc = Instance.new("Frame")
	disc.Name, disc.BackgroundColor3 = "Disc", INK
	disc.AnchorPoint, disc.Position, disc.Size = V2(0, 0.5), UDim2.new(0, 7, 0.5, -2), UDim2.fromOffset(44, 44)
	disc.Parent = play
	corner(disc, UDim.new(0.5, 0))
	local playArt = HudIcons.Draw(disc, "Play")
	local giftArt = Instance.new("Frame")
	giftArt.Name, giftArt.BackgroundTransparency, giftArt.Size, giftArt.Visible = "Gift", 1, UDim2.fromScale(1, 1), false
	giftArt.Parent = disc
	HudIcons.Draw(giftArt, "Gacha")
	local function line(name: string, y: number, h: number, size: number): TextLabel
		local l = Instance.new("TextLabel")
		l.Name, l.BackgroundTransparency, l.Position, l.Size = name, 1, UDim2.fromOffset(54, y), UDim2.new(1, -66, 0, h)
		l.Font, l.TextSize, l.TextColor3 = Enum.Font.GothamBlack, size, INK
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.Parent = play
		return l
	end
	local big, sub = line("Big", 5, 32, 30), line("Sub", 34, 16, 11)
	LobbyShow.Juice(play)

	local shown, said = 1, 0
	local first = false
	local function tell()
		sub.TextSize = first and 14 or 11 -- Thai letters come out smaller
		sub.Text = first and "ตัวละครตัวแรกฟรี" or `LV{shown} · {string.upper(Stages.List[shown].Name)}`
	end
	local picker = StagePicker.new(playCorner, UDim2.fromOffset(0, 0), PLAY_W, pick, {
		Height = PILL_H,
		Refused = function(why: string) -- a closed stage says why, for a moment
			said += 1
			local mine = said
			sub.Text, sub.TextSize = why, 14
			task.delay(2, function()
				if mine == said then
					tell()
				end
			end)
		end,
	})

	-- On a touch screen the jump button has the right corner and the thumb stick the left one.
	local function fit()
		local vp, s = (Workspace.CurrentCamera :: Camera).ViewportSize, HudIcons.Scale()
		HudIcons.Fit(bar).Scale, HudIcons.Fit(playCorner).Scale = s, s
		local dockW, playW = DOCK_W * s, PLAY_W * s
		local left, right, up = EDGE, EDGE, EDGE
		if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
			local small = math.min(vp.X, vp.Y) <= 500 -- the sizes Roblox gives its jump button
			local jump = small and 95 or 170
			local free = vp.X - jump - 12 - playW
			if free - 16 - dockW >= EDGE then
				right = jump + 12
				left = math.max(EDGE, math.min((vp.X - dockW) / 2, free - 16 - dockW))
			else
				up = (small and 90 or 140) + 14
			end
		end
		bar.AnchorPoint, bar.Position = V2(0, 1), UDim2.new(0, left, 1, -EDGE + 4)
		playCorner.AnchorPoint, playCorner.Position = V2(1, 1), UDim2.new(1, -right, 1, -up)
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(fit)
	HudIcons.OnResize(fit)

	return {
		Hero = hero.btn, Ball = ball.btn, Gacha = gacha.btn, Play = play,
		ShowHero = function(id: string?, known: boolean)
			if id then
				show(hero, id, heroColor(id), function(art)
					Thumb.Face(art, id)
				end)
				return
			end
			show(hero, known and "None" or "Loading", MUTED, function(art)
				local q = Instance.new("TextLabel")
				q.BackgroundTransparency, q.Size, q.Font, q.Text = 1, UDim2.fromScale(1, 1), Enum.Font.GothamBlack, known and "?" or "..."
				q.TextSize, q.TextColor3 = 34, Color3.new(1, 1, 1)
				q.Parent = art
			end)
		end,
		ShowBall = function(id: string, color: Color3)
			show(ball, id, color, function(art)
				Thumb.Orb(art, id)
			end)
		end,
		ShowStage = function(selected: number, cleared: number)
			shown = selected
			said += 1
			picker.show(selected, cleared)
			tell()
		end,
		ShowGift = function(label: string?)
			badge.Visible = label ~= nil
			badge.Text = label or ""
		end,
		ShowFirst = function(isFirst: boolean) -- nobody summoned yet: the button leads to the free summon
			first = isFirst
			big.Text = isFirst and "สุ่มฟรี" or "สู้เลย!"
			playArt.Visible, giftArt.Visible = not isFirst, isFirst
			picker.frame.Visible = not isFirst
			said += 1
			tell()
		end,
	}
end

return LobbyDock
