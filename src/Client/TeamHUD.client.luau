--!strict
-- What a team raid adds to the screen:
--   friend cards: who is who, how charged they are, whether their ball is in play (hidden during cutscenes)
--   whose technique plays next, and how long the chain is (shown during cutscenes too)
--   a small portrait in the corner whenever somebody uses Q or E
--   the call to press F too, while a fusion is open for joining
--   the question of a wish (WishBeam), for whoever plays alone too
--   the table of who did what, on the end screen
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Fusion = require(Shared:WaitForChild("Fusion"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))
local TeamRules = require(Shared:WaitForChild("TeamRules"))
local HudIcons = require(script.Parent:WaitForChild("HudIcons"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow"))
local MobileHud = require(script.Parent:WaitForChild("MobileHud"))
local Thumb = require(script.Parent:WaitForChild("Thumb"))

local player = Players.LocalPlayer
local hud = player:WaitForChild("PlayerGui"):WaitForChild("AnimeBreakoutHUD"):WaitForChild("MatchHUD")
local INK = Color3.fromRGB(18, 13, 28)

local list = Instance.new("Frame")
list.Name = "TeamCards"
list.BackgroundTransparency, list.Position, list.Size = 1, UDim2.fromOffset(18, 150), UDim2.fromOffset(190, 220)
list.Visible = false
list.Parent = hud
local layout = Instance.new("UIListLayout")
layout.Padding, layout.SortOrder = UDim.new(0, 6), Enum.SortOrder.LayoutOrder
layout.Parent = list

local function label(parent: Instance, x: number, y: number, w: number, h: number, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Position, l.Size = 1, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	l.Font, l.TextSize, l.TextColor3 = Enum.Font.GothamBold, size, color
	l.TextXAlignment, l.TextTruncate = Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

type Card = { frame: Frame, name: TextLabel, info: TextLabel, fill: Frame }
local cards: { Card } = {}
for seat, look in TeamRules.Seats do
	local f = Instance.new("Frame")
	f.Name, f.LayoutOrder, f.Size, f.Visible = look.Tag, seat, UDim2.fromOffset(190, 48), false
	f.BackgroundColor3, f.BackgroundTransparency = INK, 0.14
	f.Parent = list
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = f
	local tag = label(f, 8, 6, 28, 28, 15, INK)
	tag.Text, tag.TextXAlignment, tag.Font = look.Tag, Enum.TextXAlignment.Center, Enum.Font.GothamBlack
	tag.BackgroundTransparency, tag.BackgroundColor3 = 0, look.Color
	corner:Clone().Parent = tag
	local bar = Instance.new("Frame")
	bar.Position, bar.Size, bar.BorderSizePixel = UDim2.fromOffset(8, 39), UDim2.fromOffset(174, 4), 0
	bar.BackgroundColor3 = Color3.fromRGB(60, 52, 82)
	bar.Parent = f
	local fill = Instance.new("Frame")
	fill.Size, fill.BorderSizePixel, fill.BackgroundColor3 = UDim2.fromScale(0, 1), 0, look.Color
	fill.Parent = bar
	cards[seat] = {
		frame = f,
		name = label(f, 44, 4, 140, 16, 14, Color3.new(1, 1, 1)),
		info = label(f, 44, 20, 140, 14, 12, Color3.fromRGB(165, 178, 205)),
		fill = fill,
	}
end

------------------------------------------------------------------ up next
local ABOVE_BARS = 49 -- the cutscene's black bars are at 45
local screen = hud.Parent :: ScreenGui
local nextUp = Instance.new("TextLabel")
nextUp.Name = "UpNext"
nextUp.AnchorPoint, nextUp.Position, nextUp.Size = Vector2.new(1, 0), UDim2.new(1, -18, 0, 76), UDim2.fromOffset(0, 26)
nextUp.AutomaticSize, nextUp.RichText, nextUp.ZIndex, nextUp.Visible = Enum.AutomaticSize.X, true, ABOVE_BARS, false
nextUp.BackgroundColor3, nextUp.BackgroundTransparency = INK, 0.14
nextUp.Font, nextUp.TextSize, nextUp.TextColor3 = Enum.Font.GothamBold, 14, Color3.new(1, 1, 1)
nextUp.Parent = screen
local pad = Instance.new("UIPadding")
pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 14), UDim.new(0, 14)
pad.Parent = nextUp
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(1, 0)
round.Parent = nextUp

local function showNext(queue: { any })
	local names = {}
	for i, e in queue do
		if e.Fusion then
			names[i] = `<font color="#FFD75A">ท่ารวม</font>`
			continue
		end
		local hero = GameConfig.HeroById[e.HeroId]
		names[i] = `<font color="#{TeamRules.Seats[e.Seat].Color:ToHex()}">{hero and hero.Name or e.HeroId}</font>`
	end
	nextUp.Visible = #names > 0
	nextUp.Text = "ถัดไป: " .. table.concat(names, " → ")
end

local chainText = Instance.new("TextLabel")
chainText.Name = "Chain"
chainText.BackgroundTransparency, chainText.ZIndex, chainText.Visible = 1, ABOVE_BARS, false
chainText.AnchorPoint, chainText.Position, chainText.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 10), UDim2.fromOffset(420, 46)
chainText.FontFace, chainText.TextSize = Font.new("rbxasset://fonts/families/Bangers.json"), 38
chainText.TextColor3 = Color3.fromHex("FFCF4A")
chainText.Parent = screen
local chainShown = 0
;(Remotes.CutsceneEvent :: RemoteEvent).OnClientEvent:Connect(function(d: any)
	if not LobbyShow.InMatch or type(d) ~= "table" then
		return
	end
	chainShown += 1
	local mine = chainShown
	local n = d.Chain or 1
	chainText.Visible = n > 1
	if n > 1 then
		chainText.Text = `ต่อเนื่อง x{n}   +{15 * (math.min(n, 4) - 1)}%`
		task.delay(d.Duration or 2, function()
			if mine == chainShown then
				chainText.Visible = false
			end
		end)
	end
end)

------------------------------------------------------------------ Q and E portraits
local pops = Instance.new("Frame")
pops.Name = "Casts"
pops.BackgroundTransparency, pops.AnchorPoint = 1, Vector2.new(1, 0)
pops.Position, pops.Size = UDim2.new(1, -18, 0, 110), UDim2.fromOffset(230, 240)
pops.Parent = hud
local popLayout = layout:Clone()
popLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
popLayout.Parent = pops
-- A hero's meshes load the first time a portrait draws them. A speck of each teammate's hero, drawn from
-- the start of the match, has them ready before the first cast.
local warm = Instance.new("Frame")
warm.Name = "Warm"
warm.BackgroundTransparency, warm.Size = 1, UDim2.fromOffset(3, 3)
warm.Parent = hud
local warmed: { [string]: boolean } = {}
local function warmUp(heroId: string)
	if not warmed[heroId] then
		warmed[heroId] = true
		Thumb.Face(warm, heroId)
	end
end

local popped = 0
;(Remotes.VFXEvent :: RemoteEvent).OnClientEvent:Connect(function(kind: any, d: any)
	if not LobbyShow.InMatch or kind ~= "TeamCast" then
		return
	end
	popped += 1
	local color = TeamRules.Seats[d.Seat].Color
	local f = Instance.new("CanvasGroup")
	f.LayoutOrder, f.Size, f.BackgroundColor3, f.BackgroundTransparency = popped, UDim2.fromOffset(230, 54), INK, 0.14
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = f
	local face = Instance.new("Frame")
	face.Size, face.BackgroundColor3, face.BorderSizePixel = UDim2.fromOffset(54, 54), color, 0
	face.Parent = f
	Thumb.Face(face, d.HeroId)
	local hero = GameConfig.HeroById[d.HeroId]
	label(f, 64, 8, 160, 20, 16, Color3.new(1, 1, 1)).Text = d.Name
	label(f, 64, 29, 160, 16, 12, color).Text = `{TeamRules.Seats[d.Seat].Tag} {hero and hero.Name or ""}`
	f.Parent = pops
	task.delay(1.2, function()
		TweenService:Create(f, TweenInfo.new(0.2), { GroupTransparency = 1 }):Play()
		task.wait(0.2)
		f:Destroy()
	end)
end)

------------------------------------------------------------------ press F too (slim bottom pill right above energy rail, in paddle gaze)
local GOLD = Color3.fromHex("FFD75A")
local CALL_W, CALL_H = 304, 38
local call = Instance.new("TextButton") -- a tap on it counts as F
call.Name, call.Text, call.AutoButtonColor, call.Visible = "FusionCall", "", false, false
call.AnchorPoint, call.Position, call.Size = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -28), UDim2.fromOffset(CALL_W, CALL_H)
call.BackgroundColor3, call.BackgroundTransparency = INK, 0.14
call.ClipsDescendants = true
call.Parent = hud
local callCorner = Instance.new("UICorner")
callCorner.CornerRadius = UDim.new(0, 19)
callCorner.Parent = call
local callEdge = Instance.new("UIStroke")
callEdge.ApplyStrokeMode, callEdge.Color, callEdge.Thickness = Enum.ApplyStrokeMode.Border, GOLD, 2.5
callEdge.Parent = call

local fBadge = Instance.new("TextLabel")
fBadge.Name = "KeyBadge"
fBadge.AnchorPoint, fBadge.Position, fBadge.Size = Vector2.new(0, 0.5), UDim2.new(0, 8, 0.5, -1), UDim2.fromOffset(26, 26)
fBadge.BackgroundColor3, fBadge.Font, fBadge.Text, fBadge.TextSize, fBadge.TextColor3 = GOLD, Enum.Font.GothamBlack, "F", 15, INK
fBadge.Parent = call
local fBadgeCorner = Instance.new("UICorner")
fBadgeCorner.CornerRadius = UDim.new(1, 0)
fBadgeCorner.Parent = fBadge

local callText = label(call, 42, 0, 182, CALL_H - 4, 16, GOLD)
callText.TextXAlignment = Enum.TextXAlignment.Left

local seats: { Frame } = {}
for seat, _ in TeamRules.Seats do
	local dot = Instance.new("Frame")
	dot.Name = "SeatDot" .. tostring(seat)
	dot.AnchorPoint, dot.Size = Vector2.new(0.5, 0.5), UDim2.fromOffset(12, 12)
	dot.BackgroundColor3, dot.Visible = Color3.fromRGB(70, 62, 92), false
	dot.Parent = call
	local dc = Instance.new("UICorner")
	dc.CornerRadius = UDim.new(1, 0)
	dc.Parent = dot
	local ds = Instance.new("UIStroke")
	ds.Color, ds.Thickness = INK, 1.5
	ds.Parent = dot
	seats[seat] = dot
end

local timeBar = Instance.new("Frame")
timeBar.AnchorPoint, timeBar.Position, timeBar.Size = Vector2.new(0, 1), UDim2.new(0, 14, 1, -2), UDim2.fromOffset(CALL_W - 28, 3)
timeBar.BorderSizePixel, timeBar.BackgroundColor3 = 0, GOLD
timeBar.Parent = call
call.Activated:Connect(function()
	(Remotes.TriggerTeamSync :: RemoteEvent):FireServer()
end)

local pulseConn: RBXScriptConnection? = nil
local needMe = false
local function setPulse(on: boolean)
	needMe = on
	if on and not pulseConn then
		pulseConn = RunService.RenderStepped:Connect(function()
			if not call.Visible or not needMe then
				callEdge.Thickness = 2.5
				fBadge.Size = UDim2.fromOffset(26, 26)
				return
			end
			local s = 0.5 + 0.5 * math.sin(os.clock() * 9.5)
			callEdge.Thickness = 2.2 + s * 1.8
			local sz = math.round(25 + s * 4)
			fBadge.Size = UDim2.fromOffset(sz, sz)
		end)
	elseif not on and pulseConn then
		pulseConn:Disconnect()
		pulseConn = nil
		callEdge.Thickness = 2.5
		fBadge.Size = UDim2.fromOffset(26, 26)
	end
end

local function showCall(p: any)
	local f = p.Fusion
	if f and not call.Visible then
		call.Size = UDim2.fromOffset(CALL_W - 44, CALL_H - 6)
		TweenService:Create(call, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(CALL_W, CALL_H) }):Play()
	end
	call.Visible = f ~= nil
	if not f then
		setPulse(false)
		return
	end
	local joined = table.find(f.Joined, p.Seat) ~= nil
	setPulse(not joined)
	callText.Text = joined and "รอเพื่อนกด F..." or "กด F ร่วมท่าผสาน!"
	callText.TextColor3 = joined and Color3.fromRGB(220, 232, 255) or GOLD
	fBadge.BackgroundColor3 = joined and Color3.fromRGB(92, 224, 156) or GOLD
	callEdge.Color = joined and Color3.fromRGB(92, 224, 156) or GOLD
	TweenService:Create(timeBar, TweenInfo.new(0.12, Enum.EasingStyle.Linear), { Size = UDim2.fromOffset((CALL_W - 28) * math.clamp(f.Left / Fusion.WINDOW, 0, 1), 3) }):Play()
	local here = {}
	for _, d in p.Players do
		table.insert(here, d.Seat)
	end
	table.sort(here)
	for seat, dot in seats do
		local i = table.find(here, seat)
		dot.Visible = i ~= nil
		if i then
			local isIn = table.find(f.Joined, seat) ~= nil
			local x = CALL_W - 16 - (#here - i) * 16
			dot.Position = UDim2.new(0, x, 0.5, -1)
			dot.BackgroundColor3 = isIn and TeamRules.Seats[seat].Color or Color3.fromRGB(68, 60, 90)
		end
	end
end

------------------------------------------------------------------ what shall it be?
-- Never in the way: no answer is an answer too (energy, see FusionSpecials), and play goes on meanwhile.
local WISH_W, WISH_LOW = 372, 182 -- below the call to press F when both are up
local CHOICES = {
	{ id = "Heart", icon = "❤", color = Color3.fromHex("FF6B7E"), key = Enum.KeyCode.One, name = "1", pad = Enum.KeyCode.DPadUp, padName = "▲" },
	{ id = "Energy", icon = "⚡", color = Color3.fromHex("FFD23A"), key = Enum.KeyCode.Two, name = "2", pad = Enum.KeyCode.DPadDown, padName = "▼" },
}
local wish = Instance.new("Frame")
wish.Name, wish.Visible, wish.AnchorPoint, wish.Size = "FusionWish", false, Vector2.new(0.5, 0), UDim2.fromOffset(WISH_W, 86)
wish.BackgroundColor3, wish.BackgroundTransparency = INK, 0.08
wish.Parent = hud
callCorner:Clone().Parent = wish
callEdge:Clone().Parent = wish
local wishTitle = label(wish, 0, 3, WISH_W, 21, 15, GOLD)
wishTitle.Text, wishTitle.TextXAlignment = "ขอพรให้ทีม เลือก 1 อย่าง", Enum.TextXAlignment.Center
local wishTime = timeBar:Clone()
wishTime.Position, wishTime.Size = UDim2.fromOffset(14, 77), UDim2.fromOffset(WISH_W - 28, 4)
wishTime.Parent = wish
local answers: { [string]: { button: TextButton, edge: UIStroke, text: TextLabel, votes: TextLabel } } = {}
local function ask(id: string)
	if wish.Visible and hud.Visible then
		(Remotes.FusionVote :: RemoteEvent):FireServer(id)
	end
end
for i, choice in CHOICES do
	local b = Instance.new("TextButton")
	b.Name, b.Text, b.AutoButtonColor = choice.id, "", false
	b.Position, b.Size = UDim2.fromOffset(14 + (i - 1) * 176, 26), UDim2.fromOffset(168, 46)
	b.BackgroundColor3, b.Parent = choice.color, wish
	callCorner:Clone().Parent = b
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode, edge.Color, edge.Thickness, edge.Parent = Enum.ApplyStrokeMode.Border, choice.color, 2, b
	local text, votes = label(b, 10, 0, 130, 46, 15, choice.color), label(b, 132, 0, 28, 46, 15, choice.color)
	votes.TextXAlignment = Enum.TextXAlignment.Right
	answers[choice.id] = { button = b, edge = edge, text = text, votes = votes }
	b.Activated:Connect(function()
		ask(choice.id)
	end)
end
UserInputService.InputBegan:Connect(function(input, typed)
	if typed then
		return
	end
	for _, choice in CHOICES do
		if input.KeyCode == choice.key or input.KeyCode == choice.pad then
			ask(choice.id)
		end
	end
end)

local function showWish(w: any)
	wish.Visible = w ~= nil
	if not w then
		return
	end
	if MobileHud.IsCompact() then
		wish.Position = UDim2.new(0.5, 0, 0, MobileHud.UnderBoss())
	else
		wish.Position = UDim2.new(0.5, 0, 0, 72)
	end
	wishTime.Size = UDim2.fromOffset((WISH_W - 28) * math.clamp(w.Left / 5, 0, 1), 4)
	local input = UserInputService.PreferredInput
	for _, choice in CHOICES do
		local a, mine = answers[choice.id], w.Mine == choice.id
		local hint = input == Enum.PreferredInput.KeyboardAndMouse and `[{choice.name}] ` or input == Enum.PreferredInput.Gamepad and `[{choice.padName}] ` or ""
		a.text.Text = `{hint}{choice.icon} ` .. (choice.id == "Heart" and "หัวใจทีม +1" or `พลังงาน +{w.Gain}`)
		a.votes.Text = w[choice.id] > 0 and `x{w[choice.id]}` or ""
		a.button.BackgroundTransparency = mine and 0 or 0.82
		a.text.TextColor3, a.votes.TextColor3 = mine and INK or choice.color, mine and INK or choice.color
	end
end

------------------------------------------------------------------ จอมือถือ: ทุกอย่างของทีมเล็กลง
MobileHud.OnChange(function()
	local compact, k = MobileHud.IsCompact(), MobileHud.Scale()
	for o, small in { [list] = 0.6, [pops] = 0.6, [call] = 0.74, [wish] = 0.74, [nextUp] = 0.75, [chainText] = 0.7 } :: { [GuiObject]: number } do
		HudIcons.Fit(o).Scale = compact and small * k or 1
	end
	MobileHud.Dress(nextUp, compact and { Position = UDim2.new(1, -10, 0, math.round(66 * k)) } or nil)
	MobileHud.Dress(pops, compact and { Position = UDim2.new(1, -10, 0, math.round(90 * k)) } or nil)
	MobileHud.Dress(call, compact and { Position = UDim2.new(0.5, 0, 1, -24) } or nil)
end)

------------------------------------------------------------------ the end screen
local overlay = (hud.Parent :: Instance):WaitForChild("ResultOverlay") :: Frame
local overlaySub = overlay:WaitForChild("Sub") :: TextLabel
local soloSize, soloSub = overlay.Size, overlaySub.Position
local ROW, WIDE, TOP = 40, 580, 148
local MUTED = Color3.fromRGB(165, 178, 205)
local resultTable: Frame? = nil

local function showResults(rows: { any }?)
	if not rows then
		if resultTable then
			resultTable:Destroy()
			resultTable = nil
			overlay.Size, overlaySub.Position = soloSize, soloSub
		end
		return
	end
	if resultTable then
		return -- the numbers are final
	end
	local t = Instance.new("Frame")
	t.Name, t.BackgroundTransparency = "TeamTable", 1
	t.Position, t.Size = UDim2.fromOffset(20, TOP), UDim2.fromOffset(WIDE - 40, 26 + #rows * (ROW + 6))
	t.Parent = overlay
	resultTable = t
	overlay.Size = UDim2.fromOffset(WIDE, TOP + t.Size.Y.Offset + 44)
	overlaySub.Position = UDim2.fromOffset(0, TOP + t.Size.Y.Offset + 10)
	local columns = { { "ดาเมจ", 300, 80 }, { "รับให้เพื่อน", 380, 90 }, { "เซฟ", 470, 60 } }
	for _, col in columns do
		local head = label(t, col[2] :: number, 0, col[3] :: number, 22, 16, MUTED)
		head.Text, head.TextXAlignment = col[1] :: string, Enum.TextXAlignment.Center
	end
	for i, r in rows do
		local look = TeamRules.Seats[r.Seat]
		local row = Instance.new("Frame")
		row.Position, row.Size = UDim2.fromOffset(0, 26 + (i - 1) * (ROW + 6)), UDim2.fromOffset(WIDE - 40, ROW)
		row.BackgroundColor3, row.BackgroundTransparency = r.Mvp and GOLD or Color3.fromRGB(70, 62, 92), r.Mvp and 0.78 or 0.6
		row.Parent = t
		callCorner:Clone().Parent = row
		local tag = label(row, 8, 7, 34, 26, 14, INK)
		tag.Text, tag.TextXAlignment = look.Tag, Enum.TextXAlignment.Center
		tag.BackgroundTransparency, tag.BackgroundColor3 = 0, look.Color
		callCorner:Clone().Parent = tag
		label(row, 52, 0, r.Mvp and 160 or 240, ROW, 17, Color3.new(1, 1, 1)).Text = r.Name
		if r.Mvp then
			label(row, 218, 0, 80, ROW, 17, GOLD).Text = "★ MVP"
		end
		for k, value in { r.Damage, r.Passes, r.Saves } do
			local cell = label(row, columns[k][2] :: number, 0, columns[k][3] :: number, ROW, 18, r.Mvp and GOLD or Color3.new(1, 1, 1))
			cell.Text, cell.TextXAlignment = tostring(value), Enum.TextXAlignment.Center
		end
	end
	for _, d in t:GetDescendants() do -- the overlay sits on layer 30
		if d:IsA("GuiObject") then
			d.ZIndex = 31
		end
	end
end

;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
	if type(p) ~= "table" then
		return
	end
	showResults(p.Results)
	local on = p.State == "Playing" and p.Team == true and not p.Spectating and type(p.Players) == "table"
	list.Visible = on
	list.Position = MobileHud.IsCompact() and UDim2.fromOffset(8, MobileHud.CardsTop(p.Heal ~= nil))
		or UDim2.fromOffset(18, p.Heal and 208 or 160) -- below the combo, and below the heal gauge while there is one
	showNext(on and p.UpNext or {})
	if on then
		showCall(p)
	else
		call.Visible = false
	end
	showWish(p.State == "Playing" and p.Wish or nil)
	if not on then
		return
	end
	local here: { [number]: any } = {}
	for id, d in p.Players do
		warmUp(d.HeroId)
		if id ~= tostring(player.UserId) then
			here[d.Seat] = d
		end
	end
	for seat, card in cards do
		local d = here[seat]
		card.frame.Visible = d ~= nil
		if d then
			local hero = GameConfig.HeroById[d.HeroId]
			card.name.Text = d.Name
			card.info.Text = d.BallIn > 0 and `บอลกลับมาใน {math.ceil(d.BallIn)} วิ` or (hero and hero.Name or "")
			card.fill.Size = UDim2.fromScale(math.clamp(d.Energy / GameConfig.ENERGY_MAX, 0, 1), 1)
		end
	end
end)
