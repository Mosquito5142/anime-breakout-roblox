--!strict
-- The lobby's picture buttons, drawn from plain frames so they stay sharp at every size: a child who cannot read yet
-- still knows the bag from the shop. Also the one place that says where the buttons along the top right go, because
-- each of them belongs to another script.
local GuiService = game:GetService("GuiService")
local Workspace = game:GetService("Workspace")

local HudIcons = {}

local INK = Color3.fromRGB(24, 14, 34)
local WHITE = Color3.fromRGB(250, 248, 255)
local CREAM = Color3.fromRGB(255, 244, 214)
local GOLD, GOLD_DARK = Color3.fromHex("FFD042"), Color3.fromHex("C98612")
local RED = Color3.fromHex("F0475A")
local V2 = Vector2.new

HudIcons.Ink = INK
HudIcons.SIZE = 52 -- one button along the top
HudIcons.COIN_WIDTH = 158
HudIcons.LABEL = 18 -- the word below a button
local GAP, EDGE, TOP = 16, 20, 12

--------------------------------------------------------------------------------
-- Drawing
--------------------------------------------------------------------------------
local function round(o: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function edge(o: Instance, color: Color3, w: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.ApplyStrokeMode = color, w, Enum.ApplyStrokeMode.Border
	s.Parent = o
	return s
end
-- One piece, placed by its middle, measured from the middle of the icon.
local function piece(parent: Instance, x: number, y: number, w: number, h: number, color: Color3?, r: number?, line: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size = V2(0.5, 0.5), UDim2.new(0.5, x, 0.5, y), UDim2.fromOffset(w, h)
	f.BorderSizePixel = 0
	if color then
		f.BackgroundColor3 = color
	else
		f.BackgroundTransparency = 1
	end
	f.Parent = parent
	if r then
		round(f, r)
	end
	if line then
		edge(f, INK, line)
	end
	return f
end
-- A triangle or a cone lying on its side: thin columns from height `h0` on the left to `h1` on the right.
local function wedge(parent: Instance, x: number, y: number, w: number, h0: number, h1: number, color: Color3)
	for i = 0, w - 1 do
		piece(parent, x - w / 2 + i + 0.5, y, 1.6, h0 + (h1 - h0) * (i + 0.5) / w, color)
	end
end
-- Hard steps, no soft fade: the look of a cel.
local function bands(o: Instance, top: Color3, bottom: Color3, at: number)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, top), ColorSequenceKeypoint.new(at, top),
		ColorSequenceKeypoint.new(math.min(at + 0.01, 0.99), bottom), ColorSequenceKeypoint.new(1, bottom),
	})
	g.Parent = o
	if o:IsA("GuiObject") then
		o.BackgroundColor3 = Color3.new(1, 1, 1)
	end
end
HudIcons.Bands = bands

local function star(parent: Instance, x: number, y: number, size: number, color: Color3)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.AnchorPoint, l.Position, l.Size = 1, V2(0.5, 0.5), UDim2.new(0.5, x, 0.5, y), UDim2.fromOffset(size * 1.4, size * 1.4)
	l.Font, l.Text, l.TextSize, l.TextColor3 = Enum.Font.GothamBlack, "★", size, color
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness = INK, 2
	s.Parent = l
	l.Parent = parent
end

local draw: { [string]: (Instance) -> () } = {}

function draw.Bag(o)
	piece(o, 0, -14, 12, 10, nil, 5, 3) -- handle
	piece(o, -14, 6, 7, 13, Color3.fromHex("FF9A3D"), 3, 2) -- side pockets
	piece(o, 14, 6, 7, 13, Color3.fromHex("FF9A3D"), 3, 2)
	bands(piece(o, 0, 1, 25, 27, WHITE, 9, 2.5), WHITE, Color3.fromHex("D3E4F2"), 0.72)
	piece(o, 0, 7, 17, 11, Color3.fromHex("FF9A3D"), 4, 2)
	piece(o, 0, 5, 17, 2, INK)
	piece(o, 0, 7, 4, 5, GOLD, 1, 1.5)
	piece(o, 0, -6, 13, 3, INK, 1)
end

function draw.Shop(o)
	piece(o, 0, 8, 28, 18, CREAM, 2, 2.5)
	piece(o, -6, 10, 9, 14, Color3.fromHex("7A4A2B"), 2, 1.5) -- door
	piece(o, 7, 8, 9, 8, Color3.fromHex("8FE3FF"), 2, 1.5) -- window
	for i = 0, 3 do -- the striped roof
		local color = i % 2 == 0 and RED or WHITE
		piece(o, -13.5 + i * 9, -4, 9, 11, color, 4, 2)
	end
	for i = 0, 3 do
		piece(o, -13.5 + i * 9, -9, 9, 9, i % 2 == 0 and RED or WHITE)
	end
	piece(o, 0, -14, 38, 4, INK, 2)
end

function draw.Coin(o)
	piece(o, 0, 0, 30, 30, GOLD, 15, 2.5)
	local ring = piece(o, 0, 0, 21, 21, Color3.fromHex("FFE58A"), 11)
	edge(ring, GOLD_DARK, 2)
	piece(o, 0, 0, 5, 12, GOLD_DARK, 2)
end

function draw.Gacha(o) -- a prize capsule, tipped over: clear lid with a star inside, golden cup
	local tip = piece(o, 0, 0, 40, 40)
	tip.Rotation = -18
	bands(piece(tip, 0, -2, 31, 40, WHITE, 15, 3), Color3.fromHex("BDF3FF"), GOLD, 0.56)
	piece(tip, 0, 4, 37, 7, Color3.fromHex("FF9A2E"), 3, 2.5)
	piece(tip, -9, -11, 4, 10, WHITE, 2)
	star(tip, 2, -9, 18, Color3.fromHex("FF5FA8"))
	star(o, 19, -16, 13, GOLD)
	star(o, -19, 14, 11, GOLD)
end

function draw.Quest(o)
	piece(o, 0, 0, 24, 30, CREAM, 3, 2.5)
	for i = 0, 2 do
		piece(o, 4, -8 + i * 8, 11, 3, Color3.fromHex("9A7B57"), 1)
		piece(o, -7, -8 + i * 8, 5, 5, i < 2 and Color3.fromHex("2FCB7C") or WHITE, 2, 1.5)
	end
	piece(o, 0, -15, 30, 6, Color3.fromHex("E8B66A"), 3, 2.5)
	piece(o, 0, 15, 30, 6, Color3.fromHex("E8B66A"), 3, 2.5)
end

function draw.Watch(o) -- an eye, wide open
	local lid = Color3.fromHex("CFEFFF")
	piece(o, 0, 0, 25, 25, INK, 5).Rotation = 45
	piece(o, 0, 0, 40, 22, INK, 11)
	piece(o, 0, 0, 20, 20, WHITE, 3).Rotation = 45
	bands(piece(o, 0, 0, 34, 16, WHITE, 8), lid, WHITE, 0.3)
	piece(o, 0, 0, 17, 17, Color3.fromHex("2E9BE6"), 9, 2.5)
	piece(o, 0, 0, 8, 8, INK, 4)
	piece(o, 3, -4, 5, 5, WHITE, 3)
end

function draw.Play(o)
	wedge(o, 2, 0, 18, 22, 0, GOLD)
end

function draw.Lock(o)
	edge(piece(o, 0, -4, 7, 9, nil, 4), WHITE, 2)
	piece(o, 0, 3, 13, 10, GOLD, 3)
	piece(o, 0, 3, 2, 4, INK)
end

-- Draws `name` in the middle of `parent`. The pieces are made for a button of 52 (64 for Gacha).
function HudIcons.Draw(parent: Instance, name: string): Frame
	local o = Instance.new("Frame")
	o.Name, o.BackgroundTransparency, o.Size, o.Active = "Icon", 1, UDim2.fromScale(1, 1), false
	o.Parent = parent
	draw[name](o)
	return o
end

-- The loudspeaker can go silent, so it comes with a switch.
function HudIcons.Speaker(parent: Instance): (boolean) -> ()
	local o = Instance.new("Frame")
	o.Name, o.BackgroundTransparency, o.Size = "Icon", 1, UDim2.fromScale(1, 1)
	o.Parent = parent
	local function body(name: string, color: Color3): Frame
		local b = Instance.new("Frame")
		b.Name, b.BackgroundTransparency, b.Size = name, 1, UDim2.fromScale(1, 1)
		b.Parent = o
		piece(b, -13, 0, 9, 12, color, 2)
		wedge(b, -5, 0, 10, 11, 27, color)
		return b
	end
	local on, off = body("On", GOLD), body("Off", Color3.fromRGB(150, 140, 172))
	for i = 1, 2 do -- the right half of two rings
		local ring = piece(on, 3, 0, i * 12, i * 13, nil, 20)
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.64, 1), NumberSequenceKeypoint.new(0.65, 0), NumberSequenceKeypoint.new(1, 0),
		})
		g.Parent = edge(ring, WHITE, 3)
	end
	for _, turn in { 45, -45 } do
		piece(off, 11, 0, 15, 3.5, RED, 2).Rotation = turn
	end
	return function(loud: boolean)
		on.Visible, off.Visible = loud, not loud
	end
end

-- White words that read on any background.
function HudIcons.Caption(parent: Instance, text: string, size: number, y: number): TextLabel
	local l = Instance.new("TextLabel")
	l.Name, l.BackgroundTransparency, l.AnchorPoint = "Caption", 1, V2(0.5, 0)
	l.Position, l.Size = UDim2.new(0.5, 0, 0, y), UDim2.new(1, 24, 0, HudIcons.LABEL)
	l.Font, l.Text, l.TextSize, l.TextColor3 = Enum.Font.GothamBlack, text, size, WHITE
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness = INK, 2
	s.Parent = l
	l.Parent = parent
	return l
end

-- A rounded square with a darker lower lip. The frame returned holds the button and the word below it.
function HudIcons.Button(parent: Instance, name: string, color: Color3, word: string): (Frame, TextButton, TextLabel)
	local size = HudIcons.SIZE
	local holder = Instance.new("Frame")
	holder.Name, holder.BackgroundTransparency, holder.Size = name .. "Holder", 1, UDim2.fromOffset(size, size)
	holder.Parent = parent
	local b = Instance.new("TextButton")
	b.Name, b.Text, b.AutoButtonColor = name, "", false
	b.AnchorPoint, b.Position, b.Size = V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	b.Parent = holder
	round(b, 17)
	edge(b, INK, 3)
	bands(b, color, color:Lerp(INK, 0.28), 0.86)
	return holder, b, HudIcons.Caption(holder, word, 13, size + 3)
end

--------------------------------------------------------------------------------
-- Placing
--------------------------------------------------------------------------------
-- The whole lobby grows and shrinks as one. Never so small that a thumb misses: 52 stays 44 or more.
function HudIcons.Scale(): number
	local vp = (Workspace.CurrentCamera :: Camera).ViewportSize
	return math.clamp(math.min(vp.X / 460, vp.Y / 640), 0.85, 1.2)
end

local ORDER = { Coin = 0, Audio = 1, Shop = 2, Bag = 3 } -- from the right
local function rowWidth(): number
	return HudIcons.COIN_WIDTH + 3 * (HudIcons.SIZE + GAP)
end
-- Where the row starts. On a narrow screen it would lie under Roblox's own buttons, so it goes below them.
local function rowTop(): (number, boolean)
	local vp = (Workspace.CurrentCamera :: Camera).ViewportSize
	local bar = GuiService.TopbarInset
	if bar.Width > 0 and vp.X - EDGE - rowWidth() * HudIcons.Scale() < bar.Min.X + 8 then
		return bar.Max.Y + 8, true
	end
	return TOP, false
end
function HudIcons.RowBottom(): number
	return math.ceil((rowTop()) + (HudIcons.SIZE + HudIcons.LABEL + 6) * HudIcons.Scale())
end
-- The quest button on the left: below Roblox's own buttons, and below the row where that spans the screen.
function HudIcons.LeftTop(): number
	local _, dropped = rowTop()
	return dropped and HudIcons.RowBottom() + 8 or 72
end
-- Panels in the middle of the top. On a narrow screen they pass below the quest button too.
function HudIcons.BannerTop(width: number): number
	local vp = (Workspace.CurrentCamera :: Camera).ViewportSize
	local besideQuest = (vp.X - width) / 2 > EDGE + 80 * HudIcons.Scale()
	return besideQuest and HudIcons.RowBottom() + 8 or HudIcons.LeftTop() + math.ceil(78 * HudIcons.Scale()) + 8
end

-- Runs `fit` now and whenever the screen changes.
function HudIcons.OnResize(fit: () -> ())
	local cam = Workspace.CurrentCamera :: Camera
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	fit()
end

function HudIcons.Fit(o: GuiObject): UIScale
	local sc = o:FindFirstChild("FitScale") :: UIScale? or Instance.new("UIScale")
	sc.Name = "FitScale"
	sc.Parent = o
	return sc
end

-- Puts `holder` in its place in the row. `alone`: nothing else of the row is there, so it takes the corner.
function HudIcons.PlaceTop(holder: GuiObject, slot: string, alone: boolean?)
	local s, n = HudIcons.Scale(), ORDER[slot]
	local x = EDGE
	if n > 0 and not alone then
		x += math.ceil((HudIcons.COIN_WIDTH + GAP + (n - 1) * (HudIcons.SIZE + GAP)) * s)
	end
	holder.AnchorPoint, holder.Position = V2(1, 0), UDim2.new(1, -x, 0, alone and TOP or (rowTop()))
	HudIcons.Fit(holder).Scale = s
end

return HudIcons
