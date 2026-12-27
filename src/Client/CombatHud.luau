--!strict
-- The top left of a match: hearts, the combo badge and the surgeon's heal gauge. Drawn from plain frames with an ink
-- edge, so they stay sharp at every size. The spectator's screen uses the hearts too.
local TweenService = game:GetService("TweenService")

local CombatHud = {}

local V2 = Vector2.new
local INK, PLATE, SOCKET, CRACK = Color3.fromHex("140C1C"), Color3.fromHex("251B38"), Color3.fromHex("4A4260"), Color3.fromHex("1C1428")
local WHITE = Color3.new(1, 1, 1)
local RED, WINE, BLUSH = Color3.fromHex("FF3B57"), Color3.fromHex("B5163A"), Color3.fromHex("FFC2CC")
local MINT, TEAL, REST = Color3.fromHex("63F2C4"), Color3.fromHex("2BB7C9"), Color3.fromHex("8A86A0")
local GOLD = Color3.fromHex("FFD042")
local COMIC = Font.new("rbxasset://fonts/families/Bangers.json")

local function piece(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, round: number?, turn: number?, z: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size = V2(0.5, 0.5), UDim2.fromScale(x, y), UDim2.fromScale(w, h)
	f.BackgroundColor3, f.BorderSizePixel, f.Rotation, f.ZIndex = color, 0, turn or 0, z or 1
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius, c.Parent = UDim.new(round, 0), f
	end
	f.Parent = parent
	return f
end
local function corner(o: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius, c.Parent = UDim.new(0, r), o
end
local function edge(o: Instance, color: Color3, w: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.ApplyStrokeMode, s.Parent = color, w, Enum.ApplyStrokeMode.Border, o
	return s
end
local function words(parent: Instance, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Font, l.TextSize, l.TextColor3 = 1, Enum.Font.GothamBlack, size, color
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Parent = INK, 2, l
	l.Parent = parent
	return l
end
local function cel(o: GuiObject, top: Color3, low: Color3, at: number, turn: number?): UIGradient -- one hard step, no soft fade
	local g = Instance.new("UIGradient")
	g.Rotation = turn or 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(at, top), ColorSequenceKeypoint.new(at + 0.01, low), ColorSequenceKeypoint.new(1, low),
	})
	o.BackgroundColor3 = WHITE
	g.Parent = o
	return g
end

------------------------------------------------------------------ hearts
-- two discs and a square on its corner, `grow` wider all round
local function heartShape(parent: Instance, color: Color3, grow: number, z: number): { Frame }
	return {
		piece(parent, 0.32, 0.38, 0.42 + grow, 0.42 + grow, color, 0.5, 0, z),
		piece(parent, 0.68, 0.38, 0.42 + grow, 0.42 + grow, color, 0.5, 0, z),
		piece(parent, 0.5, 0.52, 0.5 + grow * 0.86, 0.5 + grow * 0.86, color, 0.08, 45, z),
	}
end
type Heart = { root: Frame, full: Frame, empty: Frame, pop: UIScale }
local function newHeart(parent: Instance, order: number): Heart
	local root = Instance.new("Frame")
	root.Name, root.BackgroundTransparency, root.LayoutOrder = "Heart" .. order, 1, order
	root.Parent = parent
	local pop = Instance.new("UIScale")
	pop.Parent = root
	heartShape(root, INK, 0.2, 1)
	local function layer(name: string): Frame
		local f = Instance.new("Frame")
		f.Name, f.BackgroundTransparency, f.Size, f.ZIndex = name, 1, UDim2.fromScale(1, 1), 2
		f.Parent = root
		return f
	end
	local empty = layer("Empty")
	heartShape(empty, SOCKET, 0, 1)
	piece(empty, 0.47, 0.33, 0.08, 0.26, CRACK, nil, -24, 2) -- the crack runs down in three jags
	piece(empty, 0.53, 0.5, 0.08, 0.24, CRACK, nil, 32, 2)
	piece(empty, 0.48, 0.68, 0.08, 0.24, CRACK, nil, -20, 2)
	local full = layer("Full")
	heartShape(full, WINE, 0, 1)
	piece(full, 0.31, 0.36, 0.36, 0.36, RED, 0.5, 0, 2) -- the lit side: up and to the left
	piece(full, 0.66, 0.35, 0.34, 0.32, RED, 0.5, 0, 2)
	piece(full, 0.48, 0.48, 0.41, 0.41, RED, 0.08, 45, 2)
	piece(full, 0.27, 0.3, 0.19, 0.11, BLUSH, 0.5, -38, 3) -- gloss
	piece(full, 0.4, 0.25, 0.07, 0.07, WHITE, 0.5, 0, 3)
	return { root = root, full = full, empty = empty, pop = pop }
end

export type Hearts = { Panel: Frame, Set: (now: number, most: number) -> (), Pulse: (index: number) -> () }
function CombatHud.Hearts(parent: Instance, count: number): Hearts
	local panel = Instance.new("Frame")
	panel.Name, panel.Size = "HeartsPanel", UDim2.fromOffset(196, 46)
	panel.BackgroundColor3, panel.BackgroundTransparency, panel.BorderSizePixel = PLATE, 0.12, 0
	panel.Parent = parent
	corner(panel, 14)
	edge(panel, INK, 3)
	local row = Instance.new("UIListLayout")
	row.FillDirection, row.Wraps, row.SortOrder = Enum.FillDirection.Horizontal, true, Enum.SortOrder.LayoutOrder
	row.HorizontalAlignment, row.VerticalAlignment = Enum.HorizontalAlignment.Center, Enum.VerticalAlignment.Center
	row.Parent = panel
	local list: { Heart } = {}
	for i = 1, count do
		list[i] = newHeart(panel, i)
	end
	local shown, size = -1, -1
	local function pulse(i: number)
		local h = list[i]
		if h then
			h.pop.Scale = 1.55
			TweenService:Create(h.pop, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	return {
		Panel = panel,
		Pulse = pulse,
		Set = function(now: number, most: number)
			if most ~= size then
				size = most
				local small = most > 5 -- a full team's hearts take two rows
				local per = small and 22 or 33
				row.Padding = UDim.new(0, small and 5 or 3)
				panel.Size = UDim2.fromOffset(196, small and 54 or 46)
				for i, h in list do
					h.root.Visible = i <= most
					h.root.Size = UDim2.fromOffset(per, per)
				end
			end
			if now == shown then
				return
			end
			for i, h in list do
				h.full.Visible, h.empty.Visible = i <= now, i > now
			end
			if shown >= 0 then
				for i = math.min(now, shown) + 1, math.max(now, shown) do
					pulse(i)
				end
			end
			shown = now
		end,
	}
end

------------------------------------------------------------------ combo
local TIERS = { -- from, plate, its lower lip, the number
	{ 50, Color3.fromHex("FF3FA4"), Color3.fromHex("FFB52E"), Color3.fromHex("FFF3B0") },
	{ 25, Color3.fromHex("FF7A2E"), Color3.fromHex("D9481C"), Color3.fromHex("FFF1D6") },
	{ 10, Color3.fromHex("FFC93A"), Color3.fromHex("E08A14"), WHITE },
	{ 0, Color3.fromHex("4B7BE8"), Color3.fromHex("2F4FB0"), WHITE },
}
export type Combo = { Badge: Frame, Set: (n: number) -> () }
function CombatHud.Combo(parent: Instance): Combo
	local badge = Instance.new("Frame")
	badge.Name, badge.Size, badge.BackgroundTransparency, badge.Visible = "ComboBadge", UDim2.fromOffset(172, 42), 1, false
	badge.Parent = parent
	local pop = Instance.new("UIScale")
	pop.Parent = badge
	local plate = Instance.new("Frame") -- a slanted sticker
	plate.Name, plate.AnchorPoint, plate.Position, plate.Size = "Plate", V2(0.5, 0.5), UDim2.fromScale(0.5, 0.54), UDim2.new(1, -4, 0, 30)
	plate.Rotation, plate.BorderSizePixel, plate.Parent = -3, 0, badge
	corner(plate, 9)
	edge(plate, INK, 3)
	local wash = cel(plate, TIERS[4][2] :: Color3, TIERS[4][3] :: Color3, 0.64)
	for i = 0, 2 do -- speed strokes at the tail
		local s = piece(plate, 0.92 - i * 0.055, 0.5, 0.022, 0.74 - i * 0.16, WHITE, 0.5, 16)
		s.BackgroundTransparency = 0.45
	end
	local word = words(badge, 16, WHITE)
	word.Name, word.Position, word.Size, word.Rotation, word.Text, word.ZIndex = "Word", UDim2.fromOffset(12, 14), UDim2.fromOffset(58, 20), -3, "COMBO", 3
	word.TextXAlignment = Enum.TextXAlignment.Left
	local count = words(badge, 38, WHITE)
	count.Name, count.FontFace, count.Position, count.Size, count.Rotation, count.ZIndex = "Count", COMIC, UDim2.fromOffset(68, 0), UDim2.fromOffset(86, 42), -3, 3;
	(count:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 3
	count.TextXAlignment = Enum.TextXAlignment.Left
	local shown, tier = 0, 0
	return {
		Badge = badge,
		Set = function(n: number)
			badge.Visible = n > 1
			if n == shown then
				return
			end
			local up = n > shown
			shown = n
			count.Text = "x" .. n
			for i, t in TIERS do
				if n >= (t[1] :: number) then
					if tier ~= i then
						tier = i
						local top, low = t[2] :: Color3, t[3] :: Color3
						wash.Color = ColorSequence.new({
							ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(0.64, top), ColorSequenceKeypoint.new(0.65, low), ColorSequenceKeypoint.new(1, low),
						})
						count.TextColor3 = t[4] :: Color3
					end
					break
				end
			end
			if up then
				pop.Scale = n % 10 == 0 and 1.28 or 1.1
				TweenService:Create(pop, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		end,
	}
end

------------------------------------------------------------------ the surgeon's heart
export type Heal = { Panel: Frame, Set: (gauge: { Pct: number, Ready: boolean, Rest: number, RestMax: number }?) -> (), Healed: () -> () }
function CombatHud.Heal(parent: Instance): Heal
	local panel = Instance.new("Frame")
	panel.Name, panel.Size, panel.Visible = "SurgeonHealBadge", UDim2.fromOffset(196, 40), false
	panel.BackgroundColor3, panel.BackgroundTransparency, panel.BorderSizePixel = PLATE, 0.12, 0
	panel.Parent = parent
	corner(panel, 14)
	local rim = edge(panel, INK, 3)
	local sign = Instance.new("Frame") -- a heart with a cross in it
	sign.Name, sign.BackgroundTransparency, sign.Position, sign.Size = "Sign", 1, UDim2.fromOffset(5, 3), UDim2.fromOffset(34, 34)
	sign.Parent = panel
	heartShape(sign, INK, 0.2, 1)
	local body = heartShape(sign, TEAL, 0, 2)
	piece(sign, 0.5, 0.46, 0.4, 0.14, WHITE, 0.2, 0, 3)
	piece(sign, 0.5, 0.46, 0.14, 0.4, WHITE, 0.2, 0, 3)
	local groove = Instance.new("Frame")
	groove.Name, groove.Position, groove.Size = "Groove", UDim2.fromOffset(44, 18), UDim2.fromOffset(144, 14)
	groove.BackgroundColor3, groove.BorderSizePixel, groove.Parent = CRACK, 0, panel
	corner(groove, 7)
	edge(groove, INK, 2)
	local fill = Instance.new("Frame")
	fill.Name, fill.Size, fill.BorderSizePixel, fill.Parent = "Fill", UDim2.fromScale(0, 1), 0, groove
	corner(fill, 7)
	cel(fill, MINT, TEAL, 0.55)
	local flash = Instance.new("Frame")
	flash.Name, flash.Size, flash.BackgroundColor3, flash.BackgroundTransparency, flash.ZIndex, flash.Parent = "Flash", UDim2.fromScale(1, 1), WHITE, 1, 4, panel
	corner(flash, 14)
	local name = words(panel, 12, WHITE)
	name.Name, name.Position, name.Size, name.TextXAlignment = "Word", UDim2.fromOffset(46, 2), UDim2.fromOffset(100, 14), Enum.TextXAlignment.Left
	local pct = words(panel, 13, MINT)
	pct.Name, pct.Position, pct.Size, pct.TextXAlignment = "Pct", UDim2.fromOffset(120, 2), UDim2.fromOffset(68, 14), Enum.TextXAlignment.Right
	local shown = -1
	local healedAt = -9
	return {
		Panel = panel,
		Set = function(g)
			panel.Visible = g ~= nil
			if not g then
				shown = -1
				return
			end
			local resting = g.Rest > 0
			local share = resting and 1 - g.Rest / g.RestMax or g.Pct / 100
			if math.abs(share - shown) > 0.001 then
				local back = share < shown
				shown = share
				local size = UDim2.fromScale(math.clamp(share, 0, 1), 1)
				if back then
					fill.Size = size
				else
					TweenService:Create(fill, TweenInfo.new(0.15), { Size = size }):Play()
				end
			end
			fill.BackgroundColor3 = resting and REST or WHITE -- grey while it rests, the gradient tints the rest
			fill.Visible = share > 0.02
			for _, p in body do
				p.BackgroundColor3 = resting and REST or g.Ready and GOLD or TEAL
			end
			if os.clock() - healedAt < 1.6 then
				name.Text, name.TextColor3, pct.Text = "HEART BACK!", GOLD, "+1"
			elseif resting then
				name.Text, name.TextColor3, pct.Text = "COOLDOWN", Color3.fromHex("C9C4DC"), string.format("%ds", math.ceil(g.Rest))
			else
				name.Text, name.TextColor3, pct.Text = g.Ready and "HEAL READY" or "HEART HEAL", g.Ready and GOLD or WHITE, g.Pct .. "%"
			end
			pct.TextColor3 = resting and Color3.fromHex("C9C4DC") or g.Ready and GOLD or MINT
			rim.Color = g.Ready and not resting and Color3.fromHex("8A5A10") or INK
		end,
		Healed = function()
			healedAt = os.clock()
			flash.BackgroundColor3, flash.BackgroundTransparency = MINT, 0.1
			TweenService:Create(flash, TweenInfo.new(0.55, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
		end,
	}
end

return CombatHud
