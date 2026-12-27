--!strict
-- The awakening shrine: how far a hero is, what the next level gives, and the button that takes the copies.
-- Side by side on a wide screen, one scrolling column on a phone. Everything is drawn again after every answer of the server.
-- The celebration is one timeline: every frame is worked out from a single number, so skipping it is only a jump of that
-- number, and closing it only destroys one frame. The real camera, the lights and the lobby are never touched.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local AwakeningFX = require(script.Parent:WaitForChild("AwakeningFX"))
local FX = require(script.Parent:WaitForChild("FX"))
local LobbyShow = require(script.Parent:WaitForChild("LobbyShow")) :: any
local Thumb = require(script.Parent:WaitForChild("Thumb"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Awakening = require(Shared:WaitForChild("Awakening"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local Remotes = require(Shared:WaitForChild("Remotes"))

local make, round, text, button = LobbyShow.UI.make, LobbyShow.UI.round, LobbyShow.UI.text, LobbyShow.UI.button
local hex = Color3.fromHex
local V = Vector3.new
local WHITE, INK, GOLD = Color3.new(1, 1, 1), hex("0E0B16"), hex("FFD23B")
local BG, CARD, EDGE, MUTED, SOFT = Color3.fromRGB(18, 13, 28), Color3.fromRGB(34, 27, 50), Color3.fromRGB(94, 82, 124), hex("B9B2CC"), hex("DDD7EA")
local TORII, WOOD, SLATE, SHADE, GREY = hex("B5302F"), hex("5A2A24"), hex("4A4360"), hex("171024"), hex("8A84A0")
local BOLD, BLACK = Font.fromEnum(Enum.Font.GothamBold), Font.fromEnum(Enum.Font.GothamBlack)
local CENTER, LEFT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Left
local MID = Vector2.new(0.5, 0.5)
local STAR = "\u{2605}"
local TOP = Awakening.MAX_LEVEL
local NARROW, LOW, TOUCH = 900, 500, 46

local KIND: { [string]: { label: string, color: Color3 } } = {
	Stat = { label = "STAT BOOST", color = hex("6FD0FF") },
	Ability = { label = "ABILITY", color = hex("6BF0A8") },
	Awakened = { label = "MAX AWAKEN", color = hex("FF8A5C") },
}

local AwakeningUI = {}

------------------------------------------------------------------ pieces
local function panel(parent: Instance, pos: UDim2, size: UDim2, edge: Color3, w: number?): Frame
	local f = make("Frame", { Position = pos, Size = size, BackgroundColor3 = CARD:Lerp(BG, 0.35), BorderSizePixel = 0 }, parent)
	round(f, 14, edge, w or 2)
	return f
end
local function flow(parent: Instance, gap: number, direction: Enum.FillDirection?): UIListLayout
	return make("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = direction or Enum.FillDirection.Vertical }, parent)
end
local function pad(parent: Instance, x: number, y: number)
	make("UIPadding", { PaddingLeft = UDim.new(0, x), PaddingRight = UDim.new(0, x), PaddingTop = UDim.new(0, y), PaddingBottom = UDim.new(0, y) }, parent)
end
-- as tall as its words need: Thai marks above and below the line are never cut
local function paragraph(parent: Instance, str: string, size: number, color: Color3, order: number, props: { [string]: any }?): TextLabel
	local l = text(parent, str, size, color, UDim2.new(), UDim2.new(1, 0, 0, 0), { FontFace = BOLD, TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, LineHeight = 1.12, LayoutOrder = order, TextYAlignment = Enum.TextYAlignment.Top })
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	return l
end
local function scroller(parent: Instance, pos: UDim2, size: UDim2): ScrollingFrame
	return make("ScrollingFrame", {
		Position = pos, Size = size, BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 5, ScrollBarImageColor3 = EDGE,
	}, parent)
end
local function badge(parent: Instance, kind: string, pos: UDim2, anchor: Vector2?): TextLabel
	local k = KIND[kind]
	local l = text(parent, k.label, 14, INK, pos, UDim2.fromOffset(0, 24), { Name = "Badge", AnchorPoint = anchor or Vector2.zero, AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = k.color, TextXAlignment = CENTER })
	round(l, 7)
	make("UIPadding", { PaddingLeft = UDim.new(0, 9), PaddingRight = UDim.new(0, 9) }, l)
	return l
end
-- one stop of the way: a cel badge, filled once it is reached
local function node(parent: Instance, level: number, state: string, pos: UDim2, size: number): Frame
	local done, next = state == "done", state == "next"
	local f = make("Frame", { Name = "Node" .. level, AnchorPoint = MID, Position = pos, Size = UDim2.fromOffset(size, size), BackgroundColor3 = done and GOLD or next and INK:Lerp(GOLD, 0.2) or SHADE, BorderSizePixel = 0, ZIndex = 3 }, parent)
	round(f, size, done and hex("9A6A10") or next and GOLD or SLATE, 3)
	if done then -- the hard edge of a cel shadow
		local shade = make("Frame", { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.8), BackgroundColor3 = hex("FFE58A"), BorderSizePixel = 0, ZIndex = 3 }, f)
		round(shade, size)
	end
	text(f, STAR, size * 0.62, done and hex("8A5A08") or next and GOLD or SLATE, UDim2.fromScale(0, -0.03), UDim2.fromScale(1, 1), { TextXAlignment = CENTER, ZIndex = 4 })
	return f
end
-- the hero himself in front of a sun disc and a shrine gate. Returns the frame, the camera and the aura of A6
local function shrine(parent: Instance, hero: any, level: number, props: { [string]: any }): (Frame, Camera, ((number, number) -> ()), ViewportFrame)
	local spec = Awakening.Heroes[hero.Id]
	local f = make("Frame", { Name = "Shrine", BackgroundColor3 = INK:Lerp(hero.Color, 0.16), BorderSizePixel = 0, ClipsDescendants = true }, parent)
	for k, v in props do
		(f :: any)[k] = v
	end
	round(f, 12, WHITE, 3)
	LobbyShow.Rarity(f:FindFirstChildOfClass("UIStroke"), hero.Rarity, "Color")
	for i, d in { { 0.94, level >= TOP and spec.Color or hero.Color, 0.45 }, { 0.72, level >= TOP and spec.Core or hero.Color, level >= TOP and 0.25 or 0.62 } } do
		local disc = make("Frame", { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(d[1], d[1]), BackgroundColor3 = INK:Lerp(d[2], 1 - d[3]), BorderSizePixel = 0, ZIndex = 1 }, f)
		make("UIAspectRatioConstraint", {}, disc)
		round(disc, 999)
		disc.Name = "Disc" .. i
	end
	local gate = make("Frame", { Name = "Gate", BackgroundTransparency = 1, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.08, 1.08), ZIndex = 2 }, f)
	make("UIAspectRatioConstraint", {}, gate)
	for _, g in { { 0.5, 0.13, 0.98, 0.055, TORII }, { 0.5, 0.178, 0.92, 0.028, WOOD }, { 0.5, 0.29, 0.8, 0.036, TORII }, { 0.18, 0.62, 0.055, 0.88, TORII }, { 0.82, 0.62, 0.055, 0.88, TORII } } do
		make("Frame", { AnchorPoint = MID, Position = UDim2.fromScale(g[1], g[2]), Size = UDim2.fromScale(g[3], g[4]), BackgroundColor3 = g[5]:Lerp(INK, 0.25), BorderSizePixel = 0, ZIndex = 2 }, gate)
	end
	local vf = Thumb.Hero(f, hero.Id)
	vf.ZIndex = 3
	local aura = AwakeningFX.Still(vf, hero.Id, V(0, -2.35, 0), 1.75, level)
	return f, vf.CurrentCamera :: Camera, aura, vf
end

------------------------------------------------------------------ the celebration
local function seg(t: number, a: number, b: number): number
	return math.clamp((t - a) / (b - a), 0, 1)
end
local function out(k: number): number
	return 1 - (1 - k) ^ 3
end
local function back(k: number): number -- overshoots, then sits
	return 1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2
end

-- Plays over everything on `root`; `done` runs exactly once, when the player leaves it (or it leaves by itself).
local function celebrate(root: Frame, hero: any, level: number, done: () -> ())
	local spec = Awakening.Heroes[hero.Id]
	local now = spec.Levels[level]
	local grand = level >= TOP
	local HIT = grand and 1.05 or 0.38 -- the moment the star fills
	local CARD_AT = grand and 1.75 or 0.8
	local STAY = grand and 9 or 5 -- leaves by itself after this
	local main, core = grand and spec.Color or hero.Color, grand and spec.Core or WHITE

	local ov = make("TextButton", { Name = "Celebration", Text = "", AutoButtonColor = false, Modal = true, BackgroundColor3 = INK, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 50, ClipsDescendants = true }, root)
	local px = root.AbsoluteSize
	local tall = px.Y > px.X
	local low = not tall and px.Y < LOW -- a phone held sideways: everything closer together, so that the words stay large
	local cw, ch = tall and 480 or low and 900 or 1100, tall and 900 or low and 580 or 680
	local fit = math.min(px.X / cw, px.Y / ch)
	local c = make("Frame", { BackgroundTransparency = 1, AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(cw, ch) }, ov)
	make("UIScale", { Scale = fit }, c)
	local heroY = tall and 0.40 or grand and 0.385 or 0.42
	local big = (grand and not tall and 0.84 or 1) * (low and 0.86 or 1) -- room for the title below, with the aura still in sight
	local at = UDim2.fromScale(0.5, heroY)

	local rays = {}
	for i = 1, grand and 14 or 10 do
		rays[i] = make("Frame", { AnchorPoint = MID, Position = at, BackgroundColor3 = i % 2 == 0 and core:Lerp(main, 0.3) or main, BackgroundTransparency = 0.55, BorderSizePixel = 0, ZIndex = 1 }, c)
	end
	local rings = {}
	for i = 1, grand and 4 or 2 do
		local r = make("Frame", { AnchorPoint = MID, Position = at, BackgroundTransparency = 1, ZIndex = 2 }, c)
		round(r, 9999, i % 2 == 0 and core or main, 8)
		rings[i] = r
	end
	local disc = make("Frame", { AnchorPoint = MID, Position = at, BackgroundColor3 = INK:Lerp(main, 0.75), BorderSizePixel = 0, ZIndex = 2 }, c)
	round(disc, 9999, core, 6)
	local box = make("Frame", { BackgroundTransparency = 1, AnchorPoint = MID, Position = at, Size = UDim2.fromOffset(680, 680), ZIndex = 3 }, c) -- far larger than he is: nothing is cut off while the camera is close
	local vf = Thumb.Hero(box, hero.Id)
	vf.ZIndex = 3
	local cam = vf.CurrentCamera :: Camera
	cam.FieldOfView = 50.5
	local aura = AwakeningFX.Still(vf, hero.Id, V(0, -2.35, 0), 1.75, level)
	local ambient, light = vf.Ambient, vf.LightColor

	-- the row of stars
	local starY, gap = tall and 0.10 or 0.075, tall and 66 or 74
	local stars = {}
	for i = 1, TOP do
		local x = UDim2.new(0.5, (i - 3.5) * gap, starY, 0)
		if i < TOP then
			make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = x, Size = UDim2.fromOffset(gap, 6), BackgroundColor3 = i < level and GOLD or SLATE, BorderSizePixel = 0, ZIndex = 4 }, c)
		end
		node(c, i, i < level and "done" or "locked", x, 46).ZIndex = 5
		if i == level then
			local s = node(c, i, "done", x, 46)
			s.ZIndex = 6
			stars.scale = make("UIScale", { Scale = 0 }, s)
			stars.at = x
		end
	end
	local shards = {}
	for i = 1, grand and 26 or 14 do
		local s = make("Frame", { AnchorPoint = MID, BackgroundColor3 = i % 3 == 0 and WHITE or i % 3 == 1 and GOLD or main, BorderSizePixel = 0, ZIndex = 7, Visible = false }, c)
		shards[i] = { f = s, a = i / (grand and 26 or 14) * math.pi * 2 + FX.Rng:NextNumber(-0.2, 0.2), d = FX.Rng:NextNumber(70, grand and 330 or 170), s = FX.Rng:NextNumber(9, 18), star = i % 2 == 0 }
	end

	-- the title of an awakened hero, on a stroke of ink
	local title: Frame? = nil
	local titleScale: UIScale? = nil
	if grand then
		local t = make("Frame", { Name = "TitleCard", BackgroundTransparency = 1, AnchorPoint = MID, Position = UDim2.fromScale(0.5, tall and 0.655 or 0.68), Size = UDim2.fromOffset(tall and 460 or 760, tall and 116 or 106), ZIndex = 8 }, c)
		for i, b in { { main:Lerp(INK, 0.35), 1, 0, -3 }, { INK, 0.96, 0, -3 } } do
			make("Frame", { AnchorPoint = MID, Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(b[2] :: number, 0, i == 1 and 0.86 or 0.7, 0), BackgroundColor3 = b[1], BorderSizePixel = 0, Rotation = b[4], ZIndex = 8 }, t)
		end
		local words = text(t, now.Title, 60, core.R + core.G + core.B > 1 and core or WHITE, UDim2.fromScale(0.5, 0.42), UDim2.fromScale(0.86, 0.62), { Name = "A6Title", AnchorPoint = MID, TextXAlignment = CENTER, TextScaled = true, Rotation = -3, ZIndex = 9 })
		make("UITextSizeConstraint", { MaxTextSize = 56 }, words)
		make("UIStroke", { Color = main:Lerp(INK, 0.45), Thickness = 3 }, words)
		text(t, `{hero.Name}  ·  FULLY AWAKENED A6`, 17, GOLD, UDim2.fromScale(0.5, 0.78), UDim2.fromScale(0.9, 0.24), { AnchorPoint = MID, TextXAlignment = CENTER, Rotation = -3, ZIndex = 9, TextTruncate = Enum.TextTruncate.AtEnd })
		titleScale = make("UIScale", { Scale = 0 }, t)
		title = t
	end

	-- what was won
	local kind = KIND[now.Kind]
	local cardW = tall and 450 or 640
	local CARD_Y = tall and 0.845 or 0.88
	local card = make("Frame", { Name = "RevealCard", AnchorPoint = MID, Position = UDim2.fromScale(0.5, 1.4), Size = UDim2.fromOffset(cardW, 134), BackgroundColor3 = CARD:Lerp(INK, 0.4), BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 10 }, c)
	round(card, 16, grand and main or GOLD, 4)
	local seal = text(card, "A" .. level, 40, INK, UDim2.fromOffset(16, 22), UDim2.fromOffset(90, 90), { BackgroundTransparency = 0, BackgroundColor3 = GOLD, TextXAlignment = CENTER, ZIndex = 11 })
	round(seal, 14)
	badge(card, now.Kind, UDim2.fromOffset(122, 14)).ZIndex = 11
	local hint = text(card, "UNLOCKED!", 15, GOLD, UDim2.new(1, -16, 0, 14), UDim2.fromOffset(160, 24), { AnchorPoint = Vector2.new(1, 0), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 11 })
	local head = text(card, now.Title, 26, WHITE, UDim2.fromOffset(122, 42), UDim2.new(1, -138, 0, 34), { TextScaled = true, ZIndex = 11 })
	make("UITextSizeConstraint", { MaxTextSize = 26 }, head)
	text(card, now.Desc, 19, SOFT, UDim2.fromOffset(122, 78), UDim2.new(1, -138, 0, 48), { FontFace = BOLD, TextWrapped = true, LineHeight = 1.1, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 11 })
	local shine = make("Frame", { AnchorPoint = MID, BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, BorderSizePixel = 0, Rotation = 18, Size = UDim2.new(0, 46, 2.4, 0), ZIndex = 12 }, card)

	local flash = make("Frame", { BackgroundColor3 = core, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, ov)
	local skip = button(ov, "SKIP", GREY, UDim2.new(1, -16, 0, 62), UDim2.fromOffset(110, TOUCH), Vector2.new(1, 0))
	skip.Name, skip.ZIndex = "SkipAwaken", 22

	local t0 = os.clock()
	local over = false
	local fired: { [string]: boolean } = {}
	local conns: { RBXScriptConnection } = {}
	local function leave()
		if over then
			return
		end
		over = true
		for _, x in conns do
			x:Disconnect()
		end
		ov:Destroy()
		if root.Parent then
			done()
		end
	end
	local function beat(name: string, when: number, t: number, fn: () -> ())
		if t >= when and not fired[name] then
			fired[name] = true
			if t < when + 0.4 then -- jumped over: no late bang
				fn()
			end
		end
	end
	local function step()
		local t = os.clock() - t0
		if t > STAY then
			leave()
			return
		end
		local hit = seg(t, HIT, HIT + 0.45)
		local gather = seg(t, 0, HIT)
		ov.BackgroundTransparency = 1 - 0.93 * seg(t, 0, 0.16)
		-- the hero: pushed in while the power gathers, thrown wide on the hit
		local push = t < HIT and 3.4 * gather ^ 2 or 3.4 * (1 - out(seg(t, HIT, HIT + 0.35)))
		local tremble = t < HIT and grand and math.sin(t * 70) * 0.05 * gather or 0
		cam.CFrame = CFrame.lookAt(V(tremble, 0.7, -13 + push), V(tremble, -0.15, 0))
		box.Size = UDim2.fromOffset(680 * big, 680 * big):Lerp(UDim2.fromOffset(750 * big, 750 * big), out(hit))
		local glow = t < HIT and gather * (0.5 + 0.5 * math.sin(t * 26)) or 1 - hit
		vf.Ambient, vf.LightColor = ambient:Lerp(WHITE, glow), light:Lerp(main:Lerp(WHITE, 0.5), glow)
		-- before an awakening he is only a shape in the dark
		vf.ImageColor3 = grand and t < HIT and WHITE:Lerp(INK:Lerp(main, 0.35), math.min(1, gather * 2.2)) or WHITE
		aura(t, back(seg(t, HIT, HIT + 0.4)))
		local dk = grand and (t < HIT and 0.5 + 0.12 * math.sin(t * 20) * gather or 0.5 + 0.5 * back(hit)) or 0.86 + 0.14 * back(hit)
		disc.Size = UDim2.fromOffset(380 * dk * big, 380 * dk * big)
		for i, r in rays do
			local a = i / #rays * 180 + t * (grand and 16 or 10)
			local len = 2400
			r.Size = UDim2.fromOffset(len * out(hit), (i % 2 == 0 and 16 or 34) * (grand and 1.25 or 1))
			r.Rotation = a
			r.BackgroundTransparency = 0.5 + 0.3 * seg(t, HIT + 0.3, HIT + 1)
		end
		for i, r in rings do
			local k = grand and t < HIT and 1 - (t * 1.6 + i / #rings) % 1 or seg(t, HIT + (i - 1) * 0.09, HIT + 0.55 + (i - 1) * 0.09)
			local d = t < HIT and grand and 200 + 420 * k or 260 + (grand and 1000 or 560) * out(k)
			r.Size = UDim2.fromOffset(d, d)
			local st = r:FindFirstChildOfClass("UIStroke") :: UIStroke
			st.Transparency = t < HIT and (grand and k or 1) or k
			st.Thickness = t < HIT and 5 or 16 * (1 - k) + 1
		end
		stars.scale.Scale = t < HIT and 0 or 1 + 1.6 * (1 - out(seg(t, HIT, HIT + 0.25)))
		for _, s in shards do
			local k = seg(t, HIT, HIT + (grand and 0.95 or 0.6))
			s.f.Visible = k > 0 and k < 1
			local from = s.star and stars.at or at
			local d = s.d * out(k)
			s.f.Position = from + UDim2.fromOffset(math.cos(s.a) * d, math.sin(s.a) * d + 60 * k * k)
			local z = s.s * (1 - k)
			s.f.Size, s.f.Rotation = UDim2.fromOffset(z, z), 45 + k * 200
		end
		if title and titleScale then
			titleScale.Scale = t < HIT + 0.2 and 0 or 1 + 1.4 * (1 - out(seg(t, HIT + 0.2, HIT + 0.42)))
		end
		card.Position = UDim2.fromScale(0.5, 1.4 - (1.4 - CARD_Y) * back(seg(t, CARD_AT - 0.35, CARD_AT)))
		shine.Position = UDim2.fromScale(-0.2 + 1.5 * seg(t, CARD_AT, CARD_AT + 0.5), 0.5)
		flash.BackgroundTransparency = t < HIT and 1 or 0.12 + 0.88 * out(seg(t, HIT, HIT + (grand and 0.5 or 0.28)))
		hint.Text = t > CARD_AT + 0.9 and "Tap to continue" or "UNLOCKED!"
		skip.Text = t > CARD_AT and "CLOSE" or "SKIP"
		beat("gather", 0, t, function()
			FX.Sound("charge", grand and 0.8 or 1.25, 0.8)
		end)
		beat("hit", HIT, t, function()
			FX.Sound("chime", grand and 0.85 or 1.15 + level * 0.06, 1.1)
			FX.Sound(grand and "boom" or "pop", grand and 0.9 or 1.1, grand and 1 or 0.9)
		end)
		if grand then
			beat("title", HIT + 0.36, t, function()
				FX.Sound("land", 0.8, 1)
			end)
		end
		beat("card", CARD_AT - 0.1, t, function()
			FX.Sound("draw", 1.3, 0.7)
		end)
	end
	-- the first press shows the card at once, the next one leaves
	local function press()
		if os.clock() - t0 < CARD_AT then
			t0 = os.clock() - CARD_AT - 0.5
		else
			leave()
		end
	end
	step()
	table.insert(conns, RunService.RenderStepped:Connect(step))
	table.insert(conns, ov.Activated:Connect(press))
	table.insert(conns, skip.Activated:Connect(leave))
	table.insert(conns, UserInputService.InputBegan:Connect(function(input)
		local k = input.KeyCode
		if k == Enum.KeyCode.Space or k == Enum.KeyCode.Return then
			press()
		elseif k == Enum.KeyCode.ButtonB or k == Enum.KeyCode.Backspace then
			leave()
		end
	end))
	table.insert(conns, root.Destroying:Connect(leave))
	LobbyShow.Select(skip)
end
AwakeningUI._Celebrate = celebrate -- test hook

------------------------------------------------------------------ the page
-- `unlocked`: the heroes this player has. `onClose` gets the hero back.
function AwakeningUI.Open(heroId: string, unlocked: { [string]: boolean }, onClose: (string) -> ())
	local hero = GameConfig.HeroById[heroId]
	if not hero or not Awakening.IsReleased(heroId) then
		return
	end
	local spec = Awakening.Heroes[heroId]
	local root: Frame = LobbyShow.Page("AwakeningUI")
	root.BackgroundTransparency, root.BackgroundColor3, root.BorderSizePixel, root.Active = 0, BG, 0, true
	local stage: Frame? = nil
	local busy = false
	local notice, noticeColor = "", MUTED
	local pose: ((number) -> ())? = nil
	local place = 0 -- where the list was scrolled to
	local draw: () -> ()

	-- asks the server; whatever it answers is what the page shows
	local function ask(remote: string, ...: any): any
		if busy then
			return nil
		end
		busy, notice = true, ""
		local args = table.pack(...)
		local ok, res = pcall(function()
			return (Remotes[remote] :: RemoteFunction):InvokeServer(table.unpack(args, 1, args.n))
		end)
		busy = false
		if not ok or type(res) ~= "table" then
			notice, noticeColor = "Connection error. Please try again.", hex("FF7A8A")
			return nil
		end
		if res.Profile then
			LobbyShow.Profile = res.Profile
			LobbyShow.ProfileChanged:Fire(res.Profile)
		end
		if not res.Success then
			notice, noticeColor = tostring(res.Message or "Action failed"), hex("FF7A8A")
		end
		return res
	end
	local function awakenNow()
		local res = ask("AwakenHero", heroId)
		if not root.Parent then
			return
		end
		if res and res.Success then
			celebrate(root, hero, res.Level, function()
				draw()
			end)
			draw() -- the page behind it is already the new one
		else
			FX.Sound("tick", 0.6, 1)
			draw()
		end
	end

	-- a question in front of the page. With `max` the player also chooses how many.
	local function confirm(title: string, words: (number) -> string, yes: string, max: number?, act: (number) -> ())
		local veil = make("TextButton", { Name = "Confirm", Text = "", AutoButtonColor = false, Modal = true, BackgroundColor3 = INK, BackgroundTransparency = 0.25, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 40 }, root)
		local px = root.AbsoluteSize
		local w = math.min(460, px.X - 24)
		local d = make("Frame", { AnchorPoint = MID, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = CARD, BorderSizePixel = 0, ZIndex = 41 }, veil)
		round(d, 16, GOLD, 3)
		pad(d, 18, 16)
		flow(d, 12)
		if px.Y < 380 then
			make("UIScale", { Scale = px.Y / 380 }, d)
		end
		paragraph(d, title, 21, GOLD, 1, { FontFace = BLACK, TextXAlignment = CENTER })
		local n = 1
		local info = paragraph(d, words(n), 16, SOFT, 3, { TextXAlignment = CENTER, RichText = true })
		if max and max > 1 then
			local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = 2 }, d)
			local count = text(row, "1", 26, WHITE, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(80, 40), { AnchorPoint = MID, TextXAlignment = CENTER })
			local function set(v: number)
				n = math.clamp(v, 1, max)
				count.Text, info.Text = `{n}`, words(n)
			end
			local less = button(row, "−", GREY, UDim2.new(0.5, -104, 0, 0), UDim2.fromOffset(56, 48))
			local moreBtn = button(row, "+", GREY, UDim2.new(0.5, 48, 0, 0), UDim2.fromOffset(56, 48))
			local all = button(row, "ALL", GREY, UDim2.new(1, 0, 0, 0), UDim2.fromOffset(84, 48), Vector2.new(1, 0))
			less.Name, moreBtn.Name, all.Name = "Less", "More", "All"
			less.Activated:Connect(function() set(n - 1) end)
			moreBtn.Activated:Connect(function() set(n + 1) end)
			all.Activated:Connect(function() set(max) end)
		end
		local row = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 50), LayoutOrder = 4 }, d)
		local no = button(row, "Cancel", GREY, UDim2.new(), UDim2.new(0.5, -6, 1, 0))
		local go = button(row, yes, GOLD, UDim2.fromScale(1, 0), UDim2.new(0.5, -6, 1, 0), Vector2.new(1, 0))
		no.Name, go.Name = "ConfirmNo", "ConfirmYes"
		no.Activated:Connect(function()
			veil:Destroy()
		end)
		go.Activated:Connect(function()
			if veil.Parent then
				veil:Destroy()
				act(n)
			end
		end)
		LobbyShow.Select(no)
	end
	local function convert()
		local have = Awakening.StatusOf(LobbyShow.Profile, heroId).Dupes
		local each = Awakening.ShardValue[hero.Rarity]
		confirm("Convert Dupes to Shards", function(n)
			return `{n} Dupe(s) → <font color="#{GOLD:ToHex()}">{n * each} Shards</font>\nShards can awaken {hero.Rarity} or lower heroes.\nThis hero's dupes always awaken them. Conversion is permanent.`
		end, "Convert", have, function(n)
			local res = ask("ConvertDupeToShards", heroId, n)
			if res and res.Success then
				notice, noticeColor = `+{res.ShardsAdded} Awakening Shards`, GOLD
				FX.Sound("chime", 1.3, 0.8)
			end
			if root.Parent then
				draw()
			end
		end)
	end

	-------------------------------------------------------------- parts of the page
	local function chips(parent: Instance, st: any, order: number, h: number)
		local row = make("Frame", { Name = "Stock", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h), LayoutOrder = order }, parent)
		local tier = LobbyShow.Profile and LobbyShow.Profile.ShardTier or 0
		local list: { any } = { { "Dupes", `{st.Dupes}`, WHITE } }
		table.insert(list, { "Usable Shards", `{st.Shards}`, tier > 0 and GameConfig.Rarities[tier].Color or MUTED })
		for i, e in list do
			local f = make("Frame", { Position = UDim2.new((i - 1) / #list, i > 1 and 4 or 0, 0, 0), Size = UDim2.new(1 / #list, i > 1 and -4 or 0, 1, 0), BackgroundColor3 = SHADE, BorderSizePixel = 0 }, row)
			round(f, 10, EDGE, 2)
			text(f, e[2], 22, e[3], UDim2.fromScale(0, 0.06), UDim2.fromScale(1, 0.5), { TextXAlignment = CENTER })
			text(f, e[1], 15, MUTED, UDim2.fromScale(0, 0.54), UDim2.fromScale(1, 0.4), { TextXAlignment = CENTER, FontFace = BOLD })
		end
	end
	local function track(parent: Instance, st: any, w: number, order: number)
		local size = math.clamp(w / 9.5, 38, 58)
		local f = make("Frame", { Name = "Track", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size + 34), LayoutOrder = order }, parent)
		local gap = (w - size - 8) / (TOP - 1)
		for i = 1, TOP do
			local x = size / 2 + 4 + (i - 1) * gap
			if i < TOP then
				local line = make("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(x, size / 2 + 4), Size = UDim2.fromOffset(gap, 8), BackgroundColor3 = i < st.Level and GOLD or SLATE, BorderSizePixel = 0, ZIndex = 2 }, f)
				make("UIStroke", { Color = INK, Thickness = 2 }, line)
			end
			local state = i <= st.Level and "done" or i == st.Level + 1 and "next" or "locked"
			node(f, i, state, UDim2.fromOffset(x, size / 2 + 4), size)
			text(f, "A" .. i, 15, state == "locked" and hex("7C7494") or GOLD, UDim2.fromOffset(x - 24, size + 10), UDim2.fromOffset(48, 22), { TextXAlignment = CENTER })
		end
	end
	-- what the next level gives, in numbers
	local function nextCard(parent: Instance, st: any, order: number)
		local full = st.Level >= TOP
		local l = spec.Levels[full and TOP or st.Level + 1]
		local edge = full and spec.Color:Lerp(WHITE, 0.15) or GOLD
		local f = make("Frame", { Name = "NextLevel", BackgroundColor3 = INK:Lerp(edge, 0.13), BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, parent)
		round(f, 14, edge, 3)
		pad(f, 16, 13)
		flow(f, 7)
		local top = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 25), LayoutOrder = 1 }, f)
		text(top, full and "AWAKENED POWER" or "NEXT LEVEL BONUS", 16, edge, UDim2.new(), UDim2.new(0.6, 0, 1, 0), {})
		badge(top, l.Kind, UDim2.fromScale(1, 0), Vector2.new(1, 0))
		paragraph(f, `A{full and TOP or st.Level + 1}: {l.Title}`, 23, WHITE, 2, { Name = "NextTitle", FontFace = BLACK })
		paragraph(f, l.Desc, 17, SOFT, 3)
		if not full then
			-- one box for every copy it takes, filled in the order they will be spent
			local cost = make("Frame", { Name = "Cost", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 30), LayoutOrder = 4 }, f)
			flow(cost, 7, Enum.FillDirection.Horizontal).VerticalAlignment = Enum.VerticalAlignment.Center
			text(cost, "Cost", 15, MUTED, UDim2.new(), UDim2.fromOffset(0, 28), { AutomaticSize = Enum.AutomaticSize.X, FontFace = BOLD, LayoutOrder = 0 })
			for i = 1, st.Cost do
				local what = i <= st.Dupes and "Dupe" or i <= st.Have and "Shard" or nil
				local pip = text(cost, what or "Need", 15, what and INK or hex("8C84A6"), UDim2.new(), UDim2.fromOffset(60, 29), { LayoutOrder = i, TextXAlignment = CENTER, BackgroundTransparency = 0, BackgroundColor3 = what == "Dupe" and GOLD or what and hex("8FD8FF") or SHADE })
				round(pip, 7, what and INK or SLATE, 2)
			end
			text(cost, `Have {st.Have}/{st.Cost}`, 16, st.Lack == 0 and GOLD or hex("FF7A8A"), UDim2.new(), UDim2.fromOffset(0, 28), { Name = "Have", AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = 9 })
		end
	end
	local function levels(parent: Instance, st: any, order: number)
		for i, l in spec.Levels do
			local done, next = i <= st.Level, i == st.Level + 1
			local kind = KIND[l.Kind]
			local f = make("Frame", { Name = "Level" .. i, BackgroundColor3 = next and INK:Lerp(GOLD, 0.14) or done and INK:Lerp(hero.Color, 0.16) or SHADE, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order + i }, parent)
			round(f, 12, next and GOLD or done and hero.Color:Lerp(INK, 0.35) or SLATE, next and 3 or 2)
			pad(f, 12, 9)
			local mark = text(f, done and "✓" or "A" .. i, done and 22 or 16, done and INK or next and GOLD or hex("8C84A6"), UDim2.fromOffset(0, 1), UDim2.fromOffset(40, 40), { TextXAlignment = CENTER, BackgroundTransparency = 0, BackgroundColor3 = done and GOLD or INK })
			round(mark, 10, done and hex("9A6A10") or next and GOLD or SLATE, 2)
			local col = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(52, 0), Size = UDim2.new(1, -52, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, f)
			flow(col, 2)
			local dim = done or next
			paragraph(col, `<font color="#{kind.color:Lerp(INK, dim and 0 or 0.35):ToHex()}">{kind.label}</font>{done and `  <font color="#{GOLD:ToHex()}">A{i} UNLOCKED</font>` or ""}`, 15, WHITE, 1, { RichText = true })
			paragraph(col, l.Title, 18, dim and WHITE or hex("A49CBC"), 2, { FontFace = BLACK })
			paragraph(col, l.Desc, 16, dim and SOFT or hex("8C84A6"), 3)
		end
	end
	local function mainButton(parent: Instance, st: any, pos: UDim2, size: UDim2, anchor: Vector2?): TextButton
		local owned = unlocked[heroId] == true
		local ready = owned and st.Cost ~= nil and st.Lack == 0
		local label = not owned and "Summon Hero First" or not st.Cost and "MAX AWAKENED" or st.Lack > 0 and `Need {st.Lack} More` or `AWAKEN A{st.Level + 1}`
		local b = button(parent, label, ready and GOLD or SLATE, pos, size, anchor)
		b.Name, b.TextSize = "AwakenNow", 21
		b.BackgroundColor3 = ready and GOLD or hex("2A2438")
		b.TextColor3 = ready and INK or not st.Cost and GOLD or hex("9E96B4")
		b.Active = ready
		if ready then
			local shade = make("Frame", { Name = "Cel", BackgroundColor3 = hex("E0A41F"), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 4, 1, -3), Size = UDim2.new(1, -8, 0, 7), ZIndex = 0 }, b)
			round(shade, 5)
		end
		b.Activated:Connect(function()
			if ready and not busy then
				b.Text = "..."
				awakenNow()
			elseif not ready then
				FX.Sound("tick", 0.6, 1)
			end
		end)
		return b
	end
	-- the buttons beside the main one
	local function extras(parent: Instance, st: any, order: number, h: number)
		local row = make("Frame", { Name = "Extras", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, h), LayoutOrder = order }, parent)
		local top = st.Cost == nil -- only copies nobody needs any more become shards
		local can = top and st.Dupes > 0
		local swap = button(row, top and "Convert Dupes to Shards" or "Unlocks Conversion at A6", can and hex("8FD8FF") or SLATE, UDim2.new(), UDim2.fromScale(1, 1))
		swap.Name, swap.TextSize, swap.Active = "ConvertBtn", 16, can
		swap.TextColor3 = can and WHITE or hex("8C84A6")
		swap.Activated:Connect(function()
			if can and not busy then
				convert()
			end
		end)
	end
	local function names(parent: Instance, st: any, pos: UDim2, size: UDim2, align: Enum.TextXAlignment)
		local f = make("Frame", { Name = "Names", BackgroundTransparency = 1, Position = pos, Size = size }, parent)
		local n = text(f, hero.Name, 22, WHITE, UDim2.new(), UDim2.new(1, 0, 0, 30), { TextXAlignment = align, TextScaled = true })
		make("UITextSizeConstraint", { MaxTextSize = 22 }, n)
		LobbyShow.Rarity(text(f, `{string.upper(hero.Rarity)}  ·  A{st.Level}`, 16, WHITE, UDim2.fromOffset(0, 31), UDim2.new(1, 0, 0, 22), { TextXAlignment = align }), hero.Rarity, "TextColor3")
	end
	local function said(parent: Instance, order: number)
		if notice ~= "" then
			paragraph(parent, notice, 16, noticeColor, order, { Name = "Notice", TextXAlignment = CENTER })
		end
	end
	local function living(cam: Camera, aura: (number, number) -> (), awake: boolean)
		pose = function(t)
			local a = math.sin(t * 0.7) * 0.16
			cam.CFrame = CFrame.lookAt(V(math.sin(a) * 14.6, 0.9, -math.cos(a) * 14.6), V(0, 0.05, 0))
			aura(t, awake and 1 or 0)
		end
	end
	local function remember(list: ScrollingFrame)
		list.CanvasPosition = Vector2.new(0, place)
		task.defer(function()
			if list.Parent then
				list.CanvasPosition = Vector2.new(0, place)
			end
		end)
		list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
			if stage and list:IsDescendantOf(stage) then
				place = list.CanvasPosition.Y
			end
		end)
	end

	-------------------------------------------------------------- the frame around it
	function draw()
		local old = stage
		stage, pose = nil, nil
		if old then
			old:Destroy()
		end
		local px = root.AbsoluteSize
		if px.X < 1 then
			return
		end
		local phone = px.X < NARROW or px.Y < LOW
		local scale = phone and 1 or math.clamp(math.min(px.X / 1280, px.Y / 720), 0.7, 1.6)
		local w, h = px.X / scale, px.Y / scale
		local s: Frame = make("Frame", { Name = "Stage", BackgroundTransparency = 1, Size = UDim2.fromOffset(w, h) }, root)
		stage = s
		make("UIScale", { Scale = scale }, s)
		local st = Awakening.StatusOf(LobbyShow.Profile, heroId)
		local full = st.Level >= TOP
		local edge = full and spec.Color:Lerp(WHITE, 0.1) or hero.Color

		-- on a low screen the heading shares the row of the Roblox buttons, otherwise it stands below them
		local inset = GuiService.TopbarInset
		local beside = phone and h < LOW and w - inset.Min.X > 420
		local left = beside and inset.Min.X + 12 or phone and 12 or 28
		local top = beside and 6 or 62 / scale
		local headH = phone and TOUCH or 48
		if not beside then
			make("Frame", { BackgroundColor3 = WOOD, BorderSizePixel = 0, Position = UDim2.fromOffset(0, top + headH + 5), Size = UDim2.new(1, 0, 0, 7) }, s)
			make("Frame", { BackgroundColor3 = TORII, BorderSizePixel = 0, Position = UDim2.fromOffset(0, top + headH + 5), Size = UDim2.new(1, 0, 0, 4) }, s)
		end
		local exit = button(s, "Back", GREY, UDim2.fromOffset(left, top), UDim2.fromOffset(phone and 84 or 116, headH))
		exit.Name = "AwakenBack"
		exit.Activated:Connect(function()
			if not busy then
				onClose(heroId)
			end
		end)
		LobbyShow.Select(exit)
		local tx = left + (phone and 98 or 134)
		text(s, "AWAKEN", phone and 21 or 26, GOLD, UDim2.fromOffset(tx, top), UDim2.fromOffset(130, headH), {})
		if not phone then
			text(s, "Use hero dupes to awaken step by step up to A6", 17, MUTED, UDim2.fromOffset(tx + 126, top + 1), UDim2.new(1, -tx - 330, 0, headH), { FontFace = BOLD, TextTruncate = Enum.TextTruncate.AtEnd })
		end
		local coins = LobbyShow.Profile and LobbyShow.Profile.Coins or 0
		local purse = text(s, `{coins} Coins`, 16, GOLD, beside and UDim2.fromOffset(tx + 106, top + headH / 2) or UDim2.new(1, phone and -12 or -28, 0, top + headH / 2), UDim2.fromOffset(0, 34), { Name = "Coins", AnchorPoint = Vector2.new(beside and 0 or 1, 0.5), -- the sound button has the right end of a low screen
			 AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = SHADE, TextXAlignment = CENTER })
		round(purse, 17, hex("B97A12"), 2)
		pad(purse, 14, 0)

		local y = top + headH + (beside and 8 or 20)
		local H = h - y - (phone and 10 or 24)
		if phone then
			local W = w - 24
			local wide = W > H * 1.25 -- a phone held sideways: the hero and the button stay on the left
			local FOOT = 56
			local body = panel(s, UDim2.fromOffset(12, y), UDim2.fromOffset(W, H), edge)
			body.Name = "Body"
			local col = wide and math.clamp(W * 0.38, 220, 330) or W
			local list = scroller(body, wide and UDim2.fromOffset(col, 4) or UDim2.fromOffset(0, 4), wide and UDim2.new(1, -col - 4, 1, -8) or UDim2.new(1, 0, 1, -FOOT - 22))
			list.Name = "Page"
			pad(list, 14, 10)
			flow(list, 12)
			local inner = (wide and W - col - 4 or W) - 28
			if wide then
				local foot = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 10), Size = UDim2.new(0, col - 18, 1, -20) }, body)
				local faceH = H - 20 - 58 - 58 - FOOT - 8
				local f, cam, aura = shrine(foot, hero, st.Level, { Size = UDim2.new(1, 0, 0, math.max(60, faceH)) })
				f.Name = "Shrine"
				living(cam, aura, st.Level > 0)
				names(foot, st, UDim2.new(0, 0, 1, -FOOT - 58 - 60), UDim2.new(1, 0, 0, 54), CENTER)
				chips(make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 1, -FOOT - 60), Size = UDim2.new(1, 0, 0, 52) }, foot), st, 1, 52)
				mainButton(foot, st, UDim2.fromScale(0, 1), UDim2.new(1, 0, 0, FOOT), Vector2.new(0, 1))
			else
				local head = make("Frame", { Name = "Head", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 132), LayoutOrder = 1 }, list)
				local _, cam, aura = shrine(head, hero, st.Level, { Size = UDim2.fromOffset(132, 132) })
				living(cam, aura, st.Level > 0)
				names(head, st, UDim2.fromOffset(146, 4), UDim2.new(1, -146, 0, 56), LEFT)
				chips(make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(146, 72), Size = UDim2.new(1, -146, 0, 60) }, head), st, 1, 60)
				mainButton(body, st, UDim2.new(0.5, 0, 1, -10), UDim2.new(1, -28, 0, FOOT), Vector2.new(0.5, 1))
			end
			track(list, st, inner, 2)
			said(list, 3)
			nextCard(list, st, 4)
			extras(list, st, 5, 48)
			text(list, "ALL LEVELS", 17, MUTED, UDim2.new(), UDim2.new(1, 0, 0, 26), { LayoutOrder = 6 })
			levels(list, st, 10)
			remember(list)
			return
		end

		local W = math.min(w - 56, 1320)
		local x0, gap = (w - W) / 2, 18
		local a = math.floor(W * 0.36)
		local b = W - a - gap
		local one = panel(s, UDim2.fromOffset(x0, y), UDim2.fromOffset(a, H), edge)
		one.Name = "HeroSide"
		local LOW_PART = 58 + 64 + 12 + 50 + 16
		local _, cam, aura = shrine(one, hero, st.Level, { Position = UDim2.fromOffset(16, 16), Size = UDim2.new(1, -32, 1, -LOW_PART - 32) })
		living(cam, aura, st.Level > 0)
		names(one, st, UDim2.new(0, 16, 1, -LOW_PART - 6), UDim2.new(1, -32, 0, 56), CENTER)
		local under = make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 16, 1, -64 - 12 - 50 - 16), Size = UDim2.new(1, -32, 0, 126) }, one)
		flow(under, 12)
		chips(under, st, 1, 64)
		extras(under, st, 2, 50)

		local two = panel(s, UDim2.fromOffset(x0 + a + gap, y), UDim2.fromOffset(b, H), GOLD:Lerp(INK, 0.35))
		two.Name = "PathSide"
		local upper = make("Frame", { Name = "Upper", BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 14), Size = UDim2.new(1, -40, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, two)
		flow(upper, 10)
		track(upper, st, b - 40, 1)
		nextCard(upper, st, 2)
		local press = make("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), LayoutOrder = 3 }, upper)
		mainButton(press, st, UDim2.new(), UDim2.fromScale(1, 1))
		said(upper, 4)
		local list = scroller(two, UDim2.fromOffset(14, 0), UDim2.new(1, -24, 0, 0))
		list.Name = "Levels"
		make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 6) }, list)
		flow(list, 8)
		levels(list, st, 1)
		local function under2() -- the list takes what the upper part leaves
			local used = upper.AbsoluteSize.Y / scale + 24
			list.Position, list.Size = UDim2.fromOffset(14, used), UDim2.new(1, -24, 0, math.max(40, H - used - 12))
		end
		under2()
		upper:GetPropertyChangedSignal("AbsoluteSize"):Connect(under2)
		remember(list)
	end

	draw()
	local mine = Players.LocalPlayer:GetAttributeChangedSignal("CopiesBought"):Connect(function() -- a purchase went through
		local ok, p = pcall(function()
			return (Remotes.GetProfile :: RemoteFunction):InvokeServer()
		end)
		if ok and type(p) == "table" and root.Parent then
			LobbyShow.Profile = p
			LobbyShow.ProfileChanged:Fire(p)
			draw()
		end
	end)
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		draw()
	end)
	local idle = RunService.RenderStepped:Connect(function()
		if pose then
			pose(os.clock())
		end
	end)
	local keys = UserInputService.InputBegan:Connect(function(input, typed)
		if not typed and input.KeyCode == Enum.KeyCode.ButtonB and not root:FindFirstChild("Celebration") and not root:FindFirstChild("Confirm") and not busy then
			onClose(heroId)
		end
	end)
	root.Destroying:Once(function()
		idle:Disconnect()
		mine:Disconnect()
		keys:Disconnect()
	end)
	if not LobbyShow.Profile then -- opened before the first profile came
		task.spawn(function()
			local ok, p = pcall(function()
				return (Remotes.GetProfile :: RemoteFunction):InvokeServer()
			end)
			if ok and type(p) == "table" and root.Parent then
				LobbyShow.Profile = p
				draw()
			end
		end)
	end
end

return AwakeningUI
