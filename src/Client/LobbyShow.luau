--!strict
-- Lobby director: gacha capsule scene, rooftop hero select, loadout preview, screen wipes and UI juice.
-- One scene ("session") runs at a time; Abort() is always safe and hands the camera back.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local Thumb = require(script.Parent:WaitForChild("Thumb"))
local OrbHero = require(script.Parent:WaitForChild("OrbHero"))
local SkillPreview = require(script.Parent:WaitForChild("SkillPreview"))
local StyleOrb = require(script.Parent:WaitForChild("StyleOrb"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Awakening = require(ReplicatedStorage.Shared:WaitForChild("Awakening"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local player = Players.LocalPlayer
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi, clamp = math.rad, math.sin, math.cos, math.pi, math.clamp
local hex = Color3.fromHex
local WHITE, INK, GOLD = Color3.new(1, 1, 1), hex("0E0B16"), hex("FFD23B")
local rng = FX.Rng

local RARITY: { any } = {}
for i, r in GameConfig.Rarities do
	RARITY[i] = { id = r.Id, color = r.Color, jp = r.Kanji, rainbow = r.Rainbow }
end
-- the colour of a tier right now: the top one runs through the rainbow
local function tierColor(tier: any): Color3
	return tier.rainbow and Color3.fromHSV(os.clock() * 0.35 % 1, 0.55, 1) or tier.color
end
local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, hex("FF5A6E")), ColorSequenceKeypoint.new(0.2, hex("FFB84A")), ColorSequenceKeypoint.new(0.4, hex("7CF07A")),
	ColorSequenceKeypoint.new(0.6, hex("54D8FF")), ColorSequenceKeypoint.new(0.8, hex("B07CFF")), ColorSequenceKeypoint.new(1, hex("FF6EC8")),
})
-- the first three heroes stand and show off in their own way, everybody else like their crew
local OWN_POSE: { [string]: boolean } = {
	TriplePirate = true,
	BlindfoldMage = true,
	RubberCaptain = true,
}

local function jpOf(h: any): { string }
	return { h.Kanji, h.Tagline }
end

local LobbyShow = {
	Active = false,
	Kind = "" :: string,
	Changed = Instance.new("BindableEvent"), -- fires whenever a scene starts or ends
	InMatch = false,
	Busy = false, -- a preview is being set up
	Profile = nil :: any, -- the newest profile from the server, see HUDController
	ProfileChanged = Instance.new("BindableEvent"), -- a page got a newer one from the server: hands it to HUDController
	SkipGachaCutscene = false, -- user toggle on gacha modal to skip full gacha animation & cutscenes
}

------------------------------------------------------------------ small maths
local function out(k: number, n: number?): number
	return 1 - (1 - clamp(k, 0, 1)) ^ (n or 3)
end
local function smooth(k: number): number
	k = clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function seg(k: number, a: number, b: number): number
	return clamp((k - a) / (b - a), 0, 1)
end
local function reach(x: number, y: number, z: number, rx: number?, ry: number?, rz: number?): CFrame
	return CFrame.new(x, y, z) * A(rad(rx or 0), rad(ry or 0), rad(rz or 0))
end

------------------------------------------------------------------ UI helpers
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "LobbyShow", true, false, 6
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class: string, props: { [string]: any }, parent: Instance): any
	local i = Instance.new(class)
	for k, v in props do
		(i :: any)[k] = v
	end
	i.Parent = parent
	return i
end
local function round(parent: Instance, r: number, stroke: Color3?, w: number?)
	make("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
	if stroke then
		make("UIStroke", { Color = stroke, Thickness = w or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
	end
end
local BLACK, BOLD, COMIC = Font.fromEnum(Enum.Font.GothamBlack), Font.fromEnum(Enum.Font.GothamBold), Font.new("rbxasset://fonts/families/Bangers.json")
local function text(parent: Instance, str: string, size: number, color: Color3, pos: UDim2, box: UDim2, props: { [string]: any }?): TextLabel
	local l = make("TextLabel", {
		BackgroundTransparency = 1, Text = str, TextSize = size, TextColor3 = color, Position = pos, Size = box,
		FontFace = BLACK, TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	for k, v in props or {} do
		l[k] = v
	end
	return l
end

-- Paints a label, stroke or frame in its rarity: a flat colour, or a rainbow gradient for the top tier.
function LobbyShow.Rarity(target: any, id: string, prop: string)
	local r = GameConfig.Rarities[GameConfig.RarityRank[id] or 1]
	local g = target:FindFirstChild("RainbowGradient") :: UIGradient?
	target[prop] = r.Rainbow and WHITE or r.Color
	if r.Rainbow and not g then
		make("UIGradient", { Name = "RainbowGradient", Color = RAINBOW, Rotation = 20 }, target)
	elseif not r.Rainbow and g then
		(g :: UIGradient):Destroy()
	end
end

-- Fits panels designed for a 720 px tall window onto phones.
local function uiFit(max: number?): number
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	return clamp(math.min(vp.Y / 640, vp.X / 1080), 0.5, max or 1)
end
LobbyShow.Fit = uiFit
-- As large as one panel can be on this screen, given the share of it the panel may cover: text stays readable on phones.
local function panelFit(w: number, h: number, shareX: number, shareY: number): number
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	return clamp(math.min(vp.X * shareX / w, vp.Y * shareY / h), 0.45, 1)
end

-- Hover, press and click feedback for any button.
function LobbyShow.Juice(btn: TextButton)
	local sc = make("UIScale", {}, btn)
	local over = false
	local function to(s: number, t: number, style: string)
		FX.Tween(sc, t, { Scale = s }, style)
	end
	btn.MouseEnter:Connect(function()
		over = true
		if btn.Active then
			to(1.045, 0.12, "Back")
			FX.Sound("tick", 1.5, 0.35)
		end
	end)
	btn.MouseLeave:Connect(function()
		over = false
		to(1, 0.12, "Quad")
	end)
	btn.MouseButton1Down:Connect(function()
		to(0.94, 0.05, "Quad")
	end)
	btn.MouseButton1Up:Connect(function()
		to(over and 1.045 or 1, 0.18, "Back")
	end)
	btn.MouseButton1Click:Connect(function()
		FX.Sound("tick", 0.9, 0.9)
	end)
end

local function button(parent: Instance, label: string, color: Color3, pos: UDim2, size: UDim2, anchor: Vector2?): TextButton
	local b = make("TextButton", {
		Text = label, FontFace = BLACK, TextSize = 17, TextColor3 = WHITE, AutoButtonColor = false,
		BackgroundColor3 = color:Lerp(INK, 0.35), Position = pos, Size = size, AnchorPoint = anchor or Vector2.zero,
	}, parent)
	round(b, 10, color, 2)
	LobbyShow.Juice(b)
	return b
end

-- for pages in modules of their own, see FusionCodex
LobbyShow.UI = { make = make, round = round, text = text, button = button }

-- With a controller in hand, a freshly opened page starts with something selected.
function LobbyShow.Select(btn: Instance?)
	local kind = UserInputService:GetLastInputType().Name
	if btn and kind:match("^Gamepad") then
		GuiService.SelectedObject = btn :: GuiObject
	end
end

-- Panels spring open and shrink to fit small screens.
function LobbyShow.Pop(panel: GuiObject)
	local sc = panel:FindFirstChild("PopScale") :: UIScale?
	if not sc then
		sc = make("UIScale", { Name = "PopScale" }, panel)
	end
	local fit = panelFit(panel.Size.X.Offset, panel.Size.Y.Offset, 0.62, 0.92)
	;(sc :: UIScale).Scale = fit * 0.86
	FX.Tween(sc :: UIScale, 0.24, { Scale = fit }, "Back")
	LobbyShow.Select(panel:FindFirstChildWhichIsA("TextButton"))
	FX.Sound("jump", 1.7, 0.35)
end

-- Rolls a coin counter to its new value and pops the pill it sits in.
local countToken = 0
function LobbyShow.CountCoins(label: TextLabel, from: number, to: number)
	countToken += 1
	local mine = countToken
	local pill = label.Parent :: GuiObject
	local sc = pill:FindFirstChildOfClass("UIScale") or make("UIScale", {}, pill)
	local base = label.TextColor3
	task.spawn(function()
		local t0 = os.clock()
		local span = math.min(0.9, 0.25 + math.abs(to - from) / 400)
		while mine == countToken do
			local k = clamp((os.clock() - t0) / span, 0, 1)
			label.Text = string.format("%d", math.floor(from + (to - from) * out(k, 2) + 0.5));
			(sc :: UIScale).Scale = 1 + 0.12 * sin(k * pi)
			if k >= 1 then
				break
			end
			FX.Sound("tick", (to > from and 1.5 or 1.1) + k * 0.5, 0.25)
			task.wait(0.045)
		end
		label.TextColor3 = base
	end)
	if to > from then
		-- coins hop out of the pill
		for i = 1, math.clamp(math.floor((to - from) / 20), 3, 10) do
			local c = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = GOLD, Position = UDim2.fromScale(0.5, 0.5), ZIndex = 0 }, pill)
			round(c, 7, hex("B97A12"), 2)
			FX.Tween(c, 0.35 + i * 0.03, { Position = UDim2.new(0.5, rng:NextInteger(-90, 90), 0.5, rng:NextInteger(30, 80)) }, "Quad")
			task.delay(0.35 + i * 0.03, function()
				FX.Tween(c, 0.25, { BackgroundTransparency = 1, Size = UDim2.fromOffset(4, 4) })
				task.wait(0.26)
				c:Destroy()
			end)
		end
	end
end

-- One big beat of the raid countdown.
function LobbyShow.Count(n: number, color: Color3)
	local l = text(gui, tostring(n), 100, WHITE, UDim2.fromScale(0.5, 0.36), UDim2.fromScale(0.3, 0.26), {
		AnchorPoint = Vector2.new(0.5, 0.5), TextXAlignment = Enum.TextXAlignment.Center, FontFace = COMIC, TextScaled = true, Rotation = -5,
	})
	local st = make("UIStroke", { Color = color, Thickness = 6 }, l)
	FX.Tween(make("UIScale", { Scale = 2 }, l), 0.18, { Scale = 1 }, "Back")
	task.delay(0.6, function()
		FX.Tween(l, 0.25, { TextTransparency = 1 })
		FX.Tween(st, 0.25, { Transparency = 1 })
		task.wait(0.3)
		l:Destroy()
	end)
end

------------------------------------------------------------------ screen wipe (lobby <-> raid)
local wipeGui = Instance.new("ScreenGui")
wipeGui.Name, wipeGui.IgnoreGuiInset, wipeGui.ResetOnSpawn, wipeGui.DisplayOrder, wipeGui.Enabled = "LobbyWipe", true, false, 60, false
wipeGui.ScreenInsets = Enum.ScreenInsets.None -- เต็มกระจกจริงบนมือถือที่มีรอยบาก
wipeGui.Parent = player.PlayerGui
local SLATS = 7
local slats: { Frame } = {}
for i = 1, SLATS do
	local f = make("Frame", { BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 12, BackgroundColor3 = i % 2 == 0 and hex("191327") or INK }, wipeGui)
	make("Frame", { BorderSizePixel = 0, Size = UDim2.new(0, 5, 1, 0), BackgroundColor3 = hex("FF3B52") }, f)
	table.insert(slats, f)
end
local wipeText = make("TextLabel", {
	BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.8, 0.2),
	FontFace = COMIC, TextColor3 = WHITE, TextScaled = true, ZIndex = 3, Text = "",
}, wipeGui)
make("UIStroke", { Color = hex("FF3B52"), Thickness = 4 }, wipeText)
local wipeSub = make("TextLabel", {
	BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.64), Size = UDim2.fromScale(0.7, 0.05),
	FontFace = BLACK, TextColor3 = hex("FFB3BD"), TextScaled = true, ZIndex = 3, Text = "",
}, wipeGui)
local wipePunch = make("UIScale", {}, wipeText)
local wipeToken, covered = 0, false
-- Swap the words on a closed wipe with a punch, e.g. the boss title card.
function LobbyShow.Title(big: string, small: string)
	if not covered then
		return
	end
	wipeText.Text, wipeSub.Text = big, small
	wipeSub.TextTransparency = 1
	FX.Tween(wipeSub, 0.35, { TextTransparency = 0 })
	wipePunch.Scale = 1.7
	FX.Tween(wipePunch, 0.2, { Scale = 1 }, "Back")
	FX.Sound("boom", 0.9, 0.7)
end
local function layout(k: number, dir: number) -- k = 1 closed, 0 open
	-- the slats lean 12 degrees, so the row must overhang both sides or the corners show through (most on tall phones)
	local view = workspace.CurrentCamera.ViewportSize
	local span = 1.06 + view.Y * math.tan(math.rad(12)) / math.max(view.X, 1)
	for i, f in slats do
		local e = smooth(clamp(k * 1.5 - (dir > 0 and i - 1 or SLATS - i) / SLATS * 0.5, 0, 1))
		f.Size = UDim2.fromScale(span / SLATS + 0.03, 1.7)
		f.Position = UDim2.fromScale(0.5 + ((i - 0.5) / SLATS - 0.5) * span, 0.5 + (1 - e) * (i % 2 == 0 and 1.55 or -1.55))
	end
end
function LobbyShow.Cover(label: string, seconds: number)
	wipeToken += 1
	local mine = wipeToken
	covered = true
	wipeGui.Enabled = true
	wipeText.Text, wipeSub.Text = label, ""
	wipeText.TextTransparency = 0
	local t0 = os.clock()
	FX.Sound("wind", 2.2, 0.5, 0.5)
	repeat
		local k = seconds > 0 and (os.clock() - t0) / seconds or 1
		layout(clamp(k, 0, 1), 1)
		if k >= 1 then
			break
		end
		RunService.RenderStepped:Wait()
	until mine ~= wipeToken
	-- never leave a player behind a closed curtain
	task.delay(4, function()
		if mine == wipeToken and covered then
			LobbyShow.Reveal(0.4)
		end
	end)
end
function LobbyShow.Reveal(seconds: number)
	if not covered then
		return
	end
	wipeToken += 1
	local mine = wipeToken
	covered = false
	FX.Sound("lunge", 0.8, 0.6)
	local t0 = os.clock()
	while mine == wipeToken do
		local k = clamp((os.clock() - t0) / seconds, 0, 1)
		layout(1 - k, -1)
		wipeText.TextTransparency, wipeSub.TextTransparency = k * 1.6, k * 1.6
		if k >= 1 then
			wipeGui.Enabled = false
			break
		end
		RunService.RenderStepped:Wait()
	end
end
function LobbyShow.IsCovered(): boolean
	return covered
end

------------------------------------------------------------------ session
type Session = {
	kind: string, trash: { any }, rigs: { any }, threads: { thread }, undo: { () -> () },
	step: ((number, number) -> ())?, -- (dt, seconds since start) every frame
	t0: number, data: any,
}
local session: Session? = nil
local want: CFrame = CFrame.identity
local shown: CFrame? = nil
local wantFov, blend = 60, 6
local savedCam: CFrame? = nil

local function look(from: Vector3, to: Vector3, fov: number?, speed: number?, roll: number?)
	want = CFrame.lookAt(from, to) * A(0, 0, rad(roll or 0))
	wantFov = fov or 60
	blend = speed or 6
end
local function cut() -- next frame jumps straight to the wanted shot
	shown = nil
end

local controls: any = nil
local function setControls(on: boolean)
	if not controls then
		local ps = player:FindFirstChild("PlayerScripts")
		local pm = ps and ps:FindFirstChild("PlayerModule")
		if pm then
			local ok, res = pcall(function()
				return (require :: any)(pm):GetControls()
			end)
			controls = ok and res or nil
		end
	end
	if controls then
		if on then
			controls:Enable()
		else
			controls:Disable()
		end
	end
end
local function setCharacters(hidden: boolean)
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			for _, d in pl.Character:GetDescendants() do
				if d:IsA("BasePart") or d:IsA("Decal") then
					(d :: any).LocalTransparencyModifier = hidden and 1 or 0
				end
			end
		end
	end
end

local function clearSession()
	local s = session
	if not s then
		return
	end
	session = nil
	for _, th in s.threads do
		if th ~= coroutine.running() and coroutine.status(th) ~= "dead" then
			pcall(task.cancel, th)
		end
	end
	for _, r in s.rigs do
		r:Destroy()
	end
	for _, t in s.trash do
		t:Destroy()
	end
	for _, u in s.undo do
		u()
	end
	FX.Mood(nil, 0, 0.2)
end

local function begin(kind: string): Session
	clearSession()
	local cam = Workspace.CurrentCamera
	if not LobbyShow.Active then
		savedCam = cam.CFrame
		shown = cam.CFrame
		setControls(false)
		ProximityPromptService.Enabled = false
	end
	local s: Session = { kind = kind, trash = {}, rigs = {}, threads = {}, undo = {}, step = nil, t0 = os.clock(), data = {} }
	session = s
	LobbyShow.Active, LobbyShow.Kind = true, kind
	cam.CameraType = Enum.CameraType.Scriptable
	LobbyShow.Changed:Fire()
	return s
end
local function keep(s: Session, i: any): any
	table.insert(s.trash, i)
	return i
end
local function rigFor(s: Session, heroId: string, scale: number): any
	local r = OrbHero.new(heroId)
	r.puppet = true
	r.pose.scale = scale
	table.insert(s.rigs, r)
	return r
end
local function go(s: Session, fn: () -> ())
	table.insert(s.threads, task.spawn(fn))
end

-- Ends any scene. While a raid is on, the arena owns the camera, so leave it alone.
function LobbyShow.Abort()
	if not LobbyShow.Active then
		return
	end
	clearSession()
	LobbyShow.Active, LobbyShow.Kind = false, ""
	ProximityPromptService.Enabled = true
	setControls(true)
	setCharacters(false)
	local cam = Workspace.CurrentCamera
	if not LobbyShow.InMatch then
		cam.CameraType = Enum.CameraType.Custom
		cam.FieldOfView = 70
		if savedCam then
			cam.CFrame = savedCam
		end
	end
	savedCam, shown = nil, nil
	LobbyShow.Changed:Fire()
end

RunService:BindToRenderStep("LobbyShow", Enum.RenderPriority.Camera.Value + 5, function(dt: number)
	local s = session
	if not s or LobbyShow.InMatch then
		return
	end
	if s.step then
		(s.step :: any)(dt, os.clock() - s.t0)
	end
	if session ~= s then
		return
	end
	setCharacters(true)
	local cam = Workspace.CurrentCamera
	local prev = shown or want
	local k = 1 - math.exp(-dt * blend)
	if s.data.direct and s.data.direct() then -- a cutscene is cutting its own shots
		want, wantFov, k = CameraRig.Override or want, CameraRig.Fov, 1
	end
	shown = prev:Lerp(want, k)
	CameraRig.Trauma = math.max(0, CameraRig.Trauma - dt * (1.6 + CameraRig.Trauma * 2.2))
	local tr, now = GuiService.ReducedMotionEnabled and 0 or CameraRig.Trauma, os.clock()
	cam.CFrame = (shown :: CFrame) * CFrame.new(math.noise(now * 22, 1) * tr * 0.4, math.noise(now * 22, 7) * tr * 0.4, 0)
	cam.FieldOfView += (wantFov - cam.FieldOfView) * k
end)

-- Drive fn(k, seconds) for `span` seconds from a scene thread.
local function run(span: number, fn: (number, number) -> ())
	local t0 = os.clock()
	while true do
		RunService.RenderStepped:Wait()
		local t = os.clock() - t0
		local k = clamp(t / span, 0, 1)
		fn(k, t)
		if k >= 1 then
			break
		end
	end
end

------------------------------------------------------------------ hero posing
local function stand(p: any, pos: Vector3, yaw: number, t: number, hop: number?, lean: number?)
	local b = sin(t * 2.6) * 0.022
	local h = hop or 0
	p.squash = V(1 - b, 1 + b, 1 - b)
	p.cf = CFrame.new(pos + V(0, (OrbHero.STAND + b) * p.scale + h, 0)) * A(0, yaw, 0) * A(lean or 0, 0, 0)
	local tuck = clamp(h * 0.4, 0, 0.25)
	p.rf, p.lf = CFrame.new(0.42, -1.45 + tuck, -tuck), CFrame.new(-0.42, -1.45 + tuck * 0.6, tuck)
	p.point, p.fold, p.swords, p.eyes, p.mouth, p.limb, p.armWidth = false, 0, 0, "EyesOpen", "MouthSmirk", 1, 0.13
	p.fire, p.fist, p.boot = 0, 1, 1
end
-- Signature idle: how each hero waits.
local function attitude(rig: any, heroId: string, t: number)
	local p = rig.pose
	local s = sin(t * 2.6) * 0.04
	local cfg = GameConfig.HeroById[heroId]
	if cfg and not OWN_POSE[heroId] then
		-- each crew has its own way of standing around
		if cfg.Crew == "Tide" then
			p.mouth = "MouthGrin"
			p.rh, p.lh = reach(1.2, -0.45 + s, -0.15, 0, -60, 0), reach(-1.2, -0.45 + s, -0.15, 0, 60, 0)
		elseif cfg.Crew == "Veil" then
			p.rh, p.lh = reach(0.2, -0.4 + s, -1.22, 60, 0, 0), reach(-0.2, -0.4 + s, -1.22, 60, 0, 0)
		elseif cfg.Crew == "Wind" then
			p.rh, p.lh = reach(1.35, 0.15 + s, -0.3), reach(-1.0, -0.2 - s, -0.95)
		elseif cfg.Crew == "Star" then
			p.rh, p.lh = reach(1.4, 0.35 + s * 2, -0.1), reach(-1.4, 0.35 + s * 2, -0.1)
		elseif cfg.Crew == "Van" then -- one fist up, burning
			p.mouth = "MouthGrin"
			p.rh, p.lh = reach(1.4, 0.45 + s, -0.75, 12, 8), reach(-1.3, -0.35 - s, -0.15, 0, 40)
			p.fire, p.flow, p.fist = 0.85, V(0, 1, 0), 1.1
		else
			p.rh, p.lh = reach(0.95, -0.35 + s, -0.95, 20, -30, 0), reach(-1.25, -0.5, 0.2)
		end
	elseif heroId == "TriplePirate" then
		rig.bandana = false
		p.swords = 2
		p.rh, p.lh = reach(1.36, -0.12 + s, -0.32, 0, -42, 0), reach(-1.36, -0.12 + s, -0.32, 0, 42, 0)
		p.bladeR, p.bladeL = A(rad(35), 0, 0), A(rad(35), 0, 0)
	elseif heroId == "BlindfoldMage" then
		p.point = true
		p.rh = reach(0.92, 0.12 + s, -1.02, 78, 0, 0)
		p.lh = reach(-1.16, -0.62, -0.12, 0, 20, 0)
	else
		p.mouth = "MouthGrin"
		p.rh = reach(1.18, 0.86 + s, -0.5, 20, 0, 0) -- holds his hat
		p.lh = reach(-1.3, -0.34 + s, -0.1, 0, 60, 0)
	end
end
local function cheer(p: any, t: number)
	local w = sin(t * 11) * 0.14
	p.eyes, p.mouth, p.swords, p.point = "EyesHappy", "MouthGrin", 0, false
	p.rh, p.lh = reach(1.3, 0.95 + w, -0.2), reach(-1.3, 0.95 - w, -0.2)
end

------------------------------------------------------------------ GACHA
local lobby = Workspace:WaitForChild("World"):WaitForChild("Lobby")
local function frameOf(modelName: string): (CFrame, BasePart)
	local part = (lobby:WaitForChild(modelName) :: Model).PrimaryPart :: BasePart
	local c = ((Kit:WaitForChild(modelName == "GachaShrine" and "Gasha" or "Lockers") :: BasePart):GetAttribute("C") :: Vector3)
	return part.CFrame * FX.FLIP * CFrame.new(-c), part
end

local function capsule(s: Session)
	local parts = {}
	for _, n in { "Capsule_Top", "Capsule_Base" } do
		local src = Kit:WaitForChild(n) :: BasePart
		local p = keep(s, src:Clone())
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = FX.Folder
		parts[n] = { p = p, size = src.Size, c = src:GetAttribute("C") :: Vector3 }
	end
	local glow = Instance.new("PointLight")
	glow.Range, glow.Brightness = 14, 0
	glow.Parent = parts.Capsule_Base.p
	return function(cf: CFrame, r: number, lid: Color3, light: number, open: CFrame?)
		for n, e in parts do
			e.p.Size = e.size * r
			local at = n == "Capsule_Top" and open and cf * open or cf
			e.p.CFrame = at * CFrame.new(e.c * r) * FX.FLIP
		end
		parts.Capsule_Top.p.Color = lid:Lerp(INK, 0.16) -- a touch under full so the plastic keeps its shading
		parts.Capsule_Base.p.Color = hex("C9C3D6")
		glow.Color, glow.Brightness = lid, light * 0.3
	end
end

-- Street lights next to a close-up wash the actors out; turn them down for the length of the scene.
local function dim(s: Session, around: Vector3, k: number)
	for _, d in lobby:GetDescendants() do
		if d:IsA("PointLight") and d.Parent then
			local at = d.Parent:IsA("Attachment") and d.Parent.WorldPosition or d.Parent:IsA("BasePart") and d.Parent.Position or nil
			if at and (at - around).Magnitude < 30 then
				local was = d.Brightness
				d.Brightness = was * k
				table.insert(s.undo, function()
					d.Brightness = was
				end)
			end
		end
	end
end

-- Idle shot: the equipped hero waits by the machine while the menu is open.
function LobbyShow.GachaIdle(heroId: string, onShow: boolean?)
	local s = begin("Gacha")
	local M, part = frameOf("GachaShrine")
	local rig = rigFor(s, heroId, 0.95)
	s.data = { M = M, part = part, home = part.CFrame, rig = rig, hero = heroId }
	table.insert(s.undo, function()
		part.CFrame = s.data.home
	end)
	keep(s, FX.Ball((M * CFrame.new(1, 9, -10)).Position, 0.1, WHITE, 1))
	local lamp = Instance.new("PointLight")
	lamp.Range, lamp.Brightness, lamp.Color = 26, 0.45, hex("FFE2C4")
	lamp.Parent = s.trash[1]
	dim(s, M.Position, 0.55)
	local _, yaw = M:ToOrientation()
	s.data.yaw = yaw
	s.step = function(_, t)
		-- hops from foot to foot, eyeing the capsules
		local hop = math.max(0, sin(t * 3.2)) ^ 6 * 0.5
		if onShow then -- the star of an open hero page turns to the customer
			local turn = (1 - out(t / 0.7)) * pi * 2
			stand(rig.pose, (M * CFrame.new(3.1, 0, -5)).Position, yaw - 0.3 + turn + sin(t * 0.8) * 0.12, t, t < 0.7 and sin(t / 0.7 * pi) * 1.1 or 0)
		else
			stand(rig.pose, (M * CFrame.new(3.4, 0, -4.2)).Position, yaw + pi + 0.9 + sin(t * 0.9) * 0.25, t, hop)
		end
		attitude(rig, heroId, t)
		rig:Render()
		look((M * CFrame.new(1.4 + sin(t * 0.4) * 0.4, 4.2, -14.5)).Position, (M * CFrame.new(-2.2, 3.9, 0)).Position, 52, 5)
	end
end

local skipRequested = false
local function rarityIndex(name: string): number
	for i, r in RARITY do
		if r.id == name then
			return i
		end
	end
	return 1
end

-- What a hero who was already there left behind.
local function copyText(r: any): string
	if (r.ShardsAdded or 0) > 0 then
		return `+{r.ShardsAdded} Shards` .. ((r.CoinRefund or 0) > 0 and ` · +{r.CoinRefund} Coins` or "")
	end
	return `Duplicate +{r.DupeAdded or 1}`
end

local function resultCard(s: Session, style: any, res: any, opts: any)
	local tier = RARITY[rarityIndex(style.Rarity)]
	local card = keep(s, make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 260), Size = UDim2.fromOffset(620, 218), BackgroundColor3 = INK, BackgroundTransparency = 0.08 }, gui))
	round(card, 18, tier.color, 3)
	LobbyShow.Rarity(card:FindFirstChildOfClass("UIStroke"), tier.id, "Color")
	make("UIScale", { Scale = uiFit() }, card)
	local seal = text(card, tier.jp, 84, tier.color, UDim2.fromOffset(18, 16), UDim2.fromOffset(108, 118), { TextXAlignment = Enum.TextXAlignment.Center, FontFace = Font.fromEnum(Enum.Font.GothamBlack), AutoLocalize = false })
	seal.BackgroundTransparency, seal.BackgroundColor3 = 0.82, tier.color
	round(seal, 14)
	LobbyShow.Rarity(text(card, string.upper(style.Rarity), 24, tier.color, UDim2.fromOffset(146, 14), UDim2.fromOffset(120, 28), { FontFace = COMIC }), tier.id, "TextColor3")
	text(card, style.Name, 30, WHITE, UDim2.fromOffset(146, 42), UDim2.fromOffset(450, 40), { TextTruncate = Enum.TextTruncate.AtEnd })
	text(card, style.BonusText or style.Tagline or "", 17, hex("C9C2DC"), UDim2.fromOffset(146, 82), UDim2.fromOffset(450, 24), { FontFace = BOLD })
	text(card, res.IsDuplicate and (res.HeroId and copyText(res) or string.format("Owned — Refunded %d Coins", res.Refund or 50)) or style.Crew and "Joined your roster!" or "Added to your Bag!", 16, res.IsDuplicate and GOLD or hex("6BF0A8"), UDim2.fromOffset(146, 107), UDim2.fromOffset(450, 24), { FontFace = BOLD })
	local cost = opts.cost or GameConfig.GachaPool.ROLL_COST
	local rich = (res.Coins or 0) >= cost
	local again = button(card, opts.auto and "STOP AUTO" or cost == 0 and (opts.free or "SUMMON (TICKET)") or rich and string.format("AGAIN (%d)", cost) or "+ Coins", rich and GOLD or hex("F5B82E"), UDim2.fromOffset(18, 152), UDim2.fromOffset(220, 48))
	local equip = button(card, "Equip", hex("2FB8FF"), UDim2.fromOffset(250, 152), UDim2.fromOffset(170, 48))
	local close = button(card, "Done", hex("8A84A0"), UDim2.fromOffset(432, 152), UDim2.fromOffset(170, 48))
	if opts.equipped() == style.Id then
		equip.Text, equip.Active = "Equipped", false
	end
	again.MouseButton1Click:Connect(function()
		if opts.auto then
			opts.stop()
		elseif rich then
			rich = false
			opts.again()
		else
			local ev = player:FindFirstChild("OpenShopEvent")
			if ev and ev:IsA("BindableEvent") then
				ev:Fire("Coins", "Not enough coins! Top up in the Shop.")
			end
		end
	end)
	if opts.shown then
		opts.shown()
	end
	equip.MouseButton1Click:Connect(function()
		if equip.Active then
			equip.Active, equip.Text = false, "..."
			local ok = opts.equip(style.Id)
			if equip.Parent then
				equip.Text = ok and "Equipped" or "Retry"
				equip.Active = not ok
				if ok and s.data.orb then
					FX.Burst(s.data.orbPos, "spark", 40, WHITE, style.Color, 26, 1.2, 0.6)
					FX.Sound("draw", 1.4)
				end
			end
		end
	end)
	close.MouseButton1Click:Connect(function()
		opts.close()
	end)
	FX.Tween(card, 0.45, { Position = UDim2.new(0.5, 0, 1, -28) }, "Back")
	LobbyShow.Select(close)
	if not res.IsDuplicate then
		local new = text(card, "NEW!", 44, GOLD, UDim2.new(1, -120, 0, -26), UDim2.fromOffset(130, 52), { FontFace = COMIC, Rotation = 9, TextXAlignment = Enum.TextXAlignment.Center })
		make("UIStroke", { Color = INK, Thickness = 4 }, new)
		local sc = make("UIScale", { Scale = 3 }, new)
		new.Visible = false
		task.delay(0.35, function()
			new.Visible = true
			FX.Tween(sc, 0.22, { Scale = 1 }, "Back")
			FX.Sound("land", 1.4)
		end)
	end
end

-- Ten at once: everything that came out, the best first.
local function manyCard(s: Session, res: any, opts: any)
	local Thumb = require(script.Parent:WaitForChild("Thumb")) :: any
	local card = keep(s, make("Frame", { Name = "ManyCard", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 460), Size = UDim2.fromOffset(640, 372), BackgroundColor3 = INK, BackgroundTransparency = 0.06 }, gui))
	round(card, 18, GOLD, 3)
	make("UIScale", { Scale = panelFit(640, 372, 0.95, 0.72) }, card)
	local rolls = table.clone(res.Rolls)
	local order = {}
	for i, r in rolls do
		order[r] = i
	end
	table.sort(rolls, function(a, b)
		local ra, rb = rarityIndex(a.Rarity), rarityIndex(b.Rarity)
		if ra ~= rb then
			return ra > rb
		end
		return order[a] < order[b]
	end)
	local fresh = 0
	for i, r in rolls do
		local tier = RARITY[rarityIndex(r.Rarity)]
		local cell = make("Frame", { Name = "Roll" .. i, Position = UDim2.fromOffset(18 + (i - 1) % 5 * 122, 50 + (i - 1) // 5 * 124), Size = UDim2.fromOffset(116, 118), BackgroundColor3 = INK:Lerp(tier.color, 0.22) }, card)
		round(cell, 12, tier.color, 2)
		LobbyShow.Rarity(cell:FindFirstChildOfClass("UIStroke"), tier.id, "Color")
		local art = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 2), Size = UDim2.fromOffset(80, 80) }, cell)
		if r.HeroId then
			Thumb.Face(art, r.HeroId)
		else
			Thumb.Orb(art, r.StyleId)
		end
		local hero = r.HeroId and GameConfig.HeroById[r.HeroId]
		local name = r.HeroId and (hero and hero.Name or r.HeroId) or GameConfig.GachaPool.ById[r.StyleId].Name
		text(cell, name, 13, WHITE, UDim2.fromOffset(4, 80), UDim2.new(1, -8, 0, 16), { TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
		LobbyShow.Rarity(text(cell, r.Rarity, 12, tier.color, UDim2.fromOffset(4, 97), UDim2.new(1, -8, 0, 15), { TextXAlignment = Enum.TextXAlignment.Center }), tier.id, "TextColor3")
		if not r.IsDuplicate then
			fresh += 1
			local new = text(cell, "NEW!", 22, GOLD, UDim2.new(1, -46, 0, -8), UDim2.fromOffset(52, 24), { FontFace = COMIC, Rotation = 9, TextXAlignment = Enum.TextXAlignment.Center })
			make("UIStroke", { Color = INK, Thickness = 3 }, new)
		elseif r.HeroId then
			local got = text(cell, (r.ShardsAdded or 0) > 0 and `Shards +{r.ShardsAdded}` or "Dupe +1", 12, INK, UDim2.new(1, -5, 0, 5), UDim2.fromOffset(0, 19), { AnchorPoint = Vector2.new(1, 0), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Center })
			round(got, 6)
			make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, got)
		end
	end
	text(card, `{fresh} New!`, 20, WHITE, UDim2.fromOffset(20, 12), UDim2.fromOffset(300, 28), { FontFace = BOLD })
	local back = `Dupes Refunded: +{res.Refund} Coins`
	if res.HeroId then
		local got = {}
		for _, g in { { "Dupes", res.DupeAdded }, { "Shards", res.ShardsAdded }, { "Coins", res.CoinRefund } } do
			if (g[2] or 0) > 0 then
				table.insert(got, `{g[1]} +{g[2]}`)
			end
		end
		back = table.concat(got, " · ")
	end
	text(card, back, 18, GOLD, UDim2.new(1, -320, 0, 12), UDim2.fromOffset(300, 28), { FontFace = BOLD, TextXAlignment = Enum.TextXAlignment.Right })
	local rich = (res.Coins or 0) >= opts.cost
	local again = button(card, rich and `SUMMON x{#rolls} ({opts.cost})` or "+ Coins", rich and GOLD or hex("F5B82E"), UDim2.fromOffset(18, 308), UDim2.fromOffset(296, 48))
	again.Name = "Again"
	again.MouseButton1Click:Connect(function()
		if rich then
			rich = false
			opts.again()
		else
			local ev = player:FindFirstChild("OpenShopEvent")
			if ev and ev:IsA("BindableEvent") then
				ev:Fire("Coins", "Not enough coins! Top up in the Shop.")
			end
		end
	end)
	local close = button(card, "Done", hex("8A84A0"), UDim2.fromOffset(326, 308), UDim2.fromOffset(296, 48))
	close.Name = "Done"
	close.MouseButton1Click:Connect(function()
		opts.close()
	end)
	FX.Tween(card, 0.45, { Position = UDim2.new(0.5, 0, 1, -20) }, "Back")
	LobbyShow.Select(close)
end

-- res is the server's answer to RollGacha; the show only dresses up what was already decided. Of ten, the
-- machine hands out the best one, and the card shows them all.
-- `auto`: one of many, the card offers to stop instead of another one; `shown` runs once the card is up.
function LobbyShow.PlayGacha(heroId: string, res: any, opts: { cost: number?, free: string?, equipped: () -> string, equip: (string) -> boolean, again: () -> (), close: () -> (), auto: boolean?, stop: (() -> ())?, shown: (() -> ())? })
	-- the prize is an orb style or, on the hero banner, a whole character
	local prize: any = res.HeroId and GameConfig.HeroById[res.HeroId]
	local style = prize or res.Style or GameConfig.GachaPool.ById[res.StyleId]
	LobbyShow.GachaIdle(heroId)
	local s = session :: Session
	local d = s.data
	local M: CFrame, part: BasePart, rig: any = d.M, d.part, d.rig
	local yaw: number = d.yaw
	local idx = rarityIndex(style.Rarity)
	local put = capsule(s)
	put(CFrame.new(0, -80, 0), 0.5, WHITE, 0)
	local coin = keep(s, FX.Prop("Coin", CFrame.new(0, -80, 0), 0.42))
	local function at(x: number, y: number, z: number): Vector3
		return (M * CFrame.new(x, y, z)).Position
	end
	local CRANK, CHUTE = at(0.95, 1.7, -1.3), at(1.95, 1.35, -1.2)
	local HERO, SHOW = at(0.7, 0, -3.5), at(2.4, 3.3, -8.6)
	s.step = nil
	skipRequested = false

	local previewStage: any = nil
	local function closePreviewStage()
		if previewStage then
			local st = previewStage
			previewStage = nil
			s.data.direct = nil
			pcall(st.Close)
		end
	end
	table.insert(s.undo, closePreviewStage)

	local revealed = false
	local function reveal(instant: boolean?)
		closePreviewStage()
		revealed = true
		local tier = RARITY[idx]
		coin.Transparency = 1
		part.CFrame = d.home
		local face = yaw -- machine front, towards the camera
		local back = at(5.4, 0, -5.4)
		local big, pow = idx >= 4, math.min(idx, 4) -- the particles stop growing so phones keep up
		FX.Flash(tier.color:Lerp(WHITE, 0.5), 0.32 + pow * 0.04, 0.35)
		FX.Sound("boom", 1.5 - idx * 0.11, 0.6 + idx * 0.1)
		FX.Sound("draw", 1.6)
		FX.Shake(0.8 + pow * 0.5)
		FX.Burst(SHOW, "spark", 30 + pow * 30, WHITE, tier.color, 26 + pow * 8, 1.4, 0.9)
		FX.Ring(CFrame.new(SHOW) * M.Rotation * A(pi / 2, 0, 0), 0.6, 4 + pow * 1.6, tier.color, 0.5, "FX_Ring")
		if idx >= 2 then
			FX.SpeedLines(0.3 + pow * 0.12, tier.color:Lerp(WHITE, 0.5))
		end
		FX.Mood(hex("7A6CB8"), -0.3, 0.3, 0.05)
		local rays = {}
		for i = 1, 2 do -- sun rays turn behind the prize
			rays[i] = keep(s, FX.Mesh("FX_Star", CFrame.new(SHOW), 0.1, i == 1 and tier.color:Lerp(INK, 0.3) or tier.color, i == 1 and 0.62 or 0.8))
		end
		local raySize = (Kit:WaitForChild("FX_Star") :: BasePart).Size
		local orb: any
		if prize then
			local star = rigFor(s, prize.Id, 0.05)
			local born = os.clock()
			orb = {
				Set = function(_, pos: Vector3, d2: number)
					local e2 = os.clock() - born
					star.pose.scale = d2 * 0.72
					stand(star.pose, pos - V(0, OrbHero.STAND * star.pose.scale + 0.1, 0), yaw + 0.1 + out(e2 / 0.9) * pi * 4, e2, 0)
					if e2 < 1.6 then
						cheer(star.pose, e2)
					else
						attitude(star, prize.Id, e2)
					end
					star:Render()
				end,
				Destroy = function() end, -- the session owns the rig
			}
		else
			orb = StyleOrb.new(style.Id)
			orb.light.Brightness = 0.35 -- the hero stands right next to it
		end
		keep(s, orb)
		d.orb, d.orbPos = orb, SHOW
		local t0 = os.clock()
		local nextSpark = 0
		s.step = function(_, t)
			local e = os.clock() - t0
			local o = out(e / 0.5)
			local pos = SHOW + V(0, sin(t * 2) * 0.12, 0)
			orb:Set(pos, 1.7 * o + 0.35 * math.max(0, 1 - e / 0.3))
			for i, r in rays do
				local sz = (3.2 + i * 0.9 + pow * 0.7) * o
				if tier.rainbow then
					r.Color = Color3.fromHSV((t * 0.4 + i * 0.3) % 1, 0.6, 1)
				end
				r.Size = raySize * V(sz, 0.5, sz)
				r.CFrame = CFrame.new(SHOW) * M.Rotation * CFrame.new(0, 0, 2.6 + i * 0.2) * A(pi / 2, 0, 0) * A(0, t * (i == 1 and 0.5 or -0.35), 0)
			end
			if not instant then
				-- the two shells tumble away
				local g = e * e * 9
				put(CFrame.new(SHOW) * M.Rotation * CFrame.new(-e * 7, e * 3 - g, 1) * A(-e * 7, 0, e * 5), 0.9, tier.color, 0,
					CFrame.new(e * 14, e * 7, 0) * A(e * 4, 0, -e * 12))
			end
			if big and t > nextSpark then
				nextSpark = t + 0.35
				local a = rng:NextNumber(0, 2 * pi)
				FX.Star(CFrame.new(SHOW) * M.Rotation * CFrame.new(cos(a) * 3.4, sin(a) * 2.2, 0.6), 0.9, tierColor(tier):Lerp(WHITE, 0.4), 0.45)
			end
			local hop = math.abs(sin(t * (big and 7 or 4))) * (0.35 + pow * 0.22)
			stand(rig.pose, back, face + 0.35, t, hop)
			cheer(rig.pose, t)
			rig:Render()
			look(SHOW + M:VectorToWorldSpace(V(1.0, 0.1, -9 - 0.5 * o)), SHOW + M:VectorToWorldSpace(V(1.0, -0.9, 0)), 50, 9)
		end
		if instant then
			if res.Rolls then
				manyCard(s, res, opts)
			else
				resultCard(s, style, res, opts)
			end
		else
			task.delay(0.55, function()
				if session == s then
					if res.Rolls then
						manyCard(s, res, opts)
					else
						resultCard(s, style, res, opts)
					end
				end
			end)
		end
	end

	-- Full animation skip: bypass character walk, machine crank, capsule bounce, and R cutscenes completely
	if LobbyShow.SkipGachaCutscene then
		cut()
		reveal(true)
		return
	end

	local intro: thread
	intro = task.spawn(function()
		-- 1. runs up with a coin over his head
		run(0.62, function(k, t)
			local from = at(8.5, 0, -7)
			local pos = from:Lerp(HERO, smooth(k))
			local p = rig.pose
			stand(p, pos, yaw + pi + 0.55 * (1 - k), t, math.abs(sin(k * pi * 3)) * 0.4)
			p.mouth = "MouthGrin"
			p.rh, p.lh = reach(0.9, 1.25, -0.4), reach(-1.25, -0.2, -0.3)
			rig:Render()
			coin.CFrame = CFrame.new(rig:HandWorld().Position + V(0, 0.55, 0)) * A(0, t * 9, 0)
			look(at(6.6, 3.6, -11), at(1.2, 2.2, -1.5), 48, 7)
		end)
		-- 2. flips it into the slot
		local start = coin.Position
		FX.Sound("tick", 1.9, 1)
		run(0.4, function(k, t)
			local p = rig.pose
			stand(p, HERO, yaw + pi, t)
			p.rh = reach(1.0, 0.7 - k * 0.6, -1.0)
			p.lh = reach(-1.25, -0.3, -0.2)
			rig:Render()
			coin.CFrame = CFrame.new(start:Lerp(CRANK + V(0, 0.25, 0), k) + V(0, sin(k * pi) * 1.6, 0)) * A(k * 22, 0, 0)
			look(at(6, 3.2, -9.5), at(1.1, 2.0, -1.2), 44, 7)
		end)
		coin.Transparency = 1
		FX.Sound("land", 2, 0.7)
		FX.Star(CFrame.new(CRANK) * M.Rotation * CFrame.new(0, 0, -0.3), 1.1, GOLD, 0.3)
		-- 3. two hard turns of the crank; the whole wall of machines rattles
		local lastTurn = 0
		run(1.05, function(k, t)
			local ang = smooth(k) * pi * 4
			local rim = M:VectorToWorldSpace(V(cos(ang), sin(ang), 0)) * 0.42
			local p = rig.pose
			stand(p, HERO, yaw + pi, t, 0, rad(-8))
			p.eyes, p.mouth = k > 0.5 and "EyesShut" or "EyesOpen", "MouthGrin"
			local h = p.cf:PointToObjectSpace(CRANK + rim) / p.scale
			p.rh = CFrame.new(h) * A(0, 0, -ang)
			p.lh = reach(-1.2, 0.1, -0.7)
			p.squash = V(1 + sin(ang) * 0.05, 1 - sin(ang) * 0.05, 1)
			rig:Render()
			local sh = 0.05 + k * 0.13
			part.CFrame = d.home * CFrame.new(rng:NextNumber(-sh, sh), rng:NextNumber(0, sh), 0) * A(0, 0, rng:NextNumber(-sh, sh) * 0.06)
			if math.floor(ang / 0.8) ~= lastTurn then
				lastTurn = math.floor(ang / 0.8)
				FX.Sound("tick", 0.7 + k * 0.6, 0.9)
			end
			look(at(5.2 - k, 3.0, -8.4), at(1.3, 1.9, -1.2), 42 - k * 4, 6)
		end)
		part.CFrame = d.home
		-- 4. pop! the capsule bounces out to the camera
		FX.Sound("jump", 1.3, 1)
		FX.Puffs(CHUTE, 5, 1.6, 0.35, WHITE, 0.45)
		FX.Shake(0.8)
		local lid = hex("F2EEF8")
		run(0.85, function(k, t)
			local hopY = math.abs(cos(k * pi * 2.5)) * (1 - k) * 1.7
			local pos = CHUTE:Lerp(V(SHOW.X, M.Y + 0.6, SHOW.Z), out(k, 1.6))
			put(CFrame.new(pos.X, M.Y + 0.55 + hopY + (1 - k) * 0.3, pos.Z) * M.Rotation * A(-k * 9, k * 2, 0), 0.55, lid, 0)
			for i, at0 in { 0.2, 0.6, 0.92 } do
				if k >= at0 and not s.data["b" .. i] then
					s.data["b" .. i] = true
					FX.Sound("land", 1.5 + i * 0.2, 0.7 / i)
				end
			end
			local p = rig.pose
			local j = sin(clamp(k * 1.6, 0, 1) * pi) * 1.1
			stand(p, HERO:Lerp(at(5.4, 0, -5.4), smooth(k)), yaw + pi - smooth(k) * (pi - 0.35), t, j)
			p.mouth = "MouthOpen"
			p.rh, p.lh = reach(1.35, 0.5, -0.4), reach(-1.35, 0.5, -0.4)
			rig:Render()
			look(at(3.6, 3.2, -15.5), at(2.6, 1.9, -5), 46, 6)
		end)
		-- 5. rises, rattles, and climbs through the rarities it is entitled to
		run(0.45, function(k, t)
			local e = smooth(k)
			put(CFrame.new(V(SHOW.X, M.Y + 0.6, SHOW.Z):Lerp(SHOW, e)) * M.Rotation * A(0, e * pi * 2, 0), 0.55 + 0.35 * e, lid, e)
			stand(rig.pose, at(5.4, 0, -5.4), yaw + 0.35, t)
			rig.pose.mouth = "MouthOpen"
			rig:Render()
			FX.Mood(hex("8A7CC8"), -0.16, 0.3, -0.1)
			look(SHOW + M:VectorToWorldSpace(V(0.6, 0.4, -7.2)), SHOW, 46, 7)
		end)
		for i = 1, idx do
			local tier = RARITY[i]
			local before = lid
			lid = tier.color
			FX.Sound("draw", 0.8 + i * 0.22, 0.9)
			FX.Sound("tick", 1 + i * 0.3)
			FX.Ring(CFrame.new(SHOW) * M.Rotation * A(pi / 2, 0, 0), 0.5, 1.8 + i * 0.7, lid, 0.4, "FX_Ring")
			FX.Burst(SHOW, "spark", 10 + i * 7, WHITE, lid, 14 + i * 3, 0.8, 0.5)
			FX.Shake(0.3 + i * 0.25)
			run((idx > 3 and 0.34 or 0.42) + (i == idx and 0.3 or 0), function(k, t)
				if tier.rainbow then
					lid = Color3.fromHSV(k, 0.6, 1)
				end
				local shake = (0.05 + i * 0.035) * (0.4 + k)
				put(CFrame.new(SHOW) * M.Rotation * A(0, 0, sin(t * 42) * shake * 1.8) * CFrame.new(rng:NextNumber(-shake, shake), rng:NextNumber(-shake, shake), 0),
					0.9 + 0.1 * sin(k * pi) + (i == idx and k * 0.12 or 0), before:Lerp(lid, out(k * 4)), 1 + i * 0.8, CFrame.new(0, i == idx and k * k * 0.3 or 0.02, 0))
				stand(rig.pose, at(5.4, 0, -5.4), yaw + 0.35, t)
				rig.pose.mouth = "MouthOpen"
				rig.pose.rh, rig.pose.lh = reach(0.85, -0.05, -1.05), reach(-0.85, -0.05, -1.05)
				rig:Render()
				look(SHOW + M:VectorToWorldSpace(V(0.6, 0.4, -7.2 + i * 0.35)), SHOW, 46 - i * 1.6, 8)
			end)
		end
		-- Legendary / Mythic / Prism hero pull: tease each unique Legendary+ hero's R Ultimate cutscene BEFORE revealing!
		local teasers: { any } = {}
		if not LobbyShow.SkipGachaCutscene then
			local seen: { [string]: boolean } = {}
			if res.Rolls then
				for _, r in res.Rolls do
					local h = r.HeroId and GameConfig.HeroById[r.HeroId]
					if h and rarityIndex(h.Rarity) >= 4 and not seen[h.Id] then
						seen[h.Id] = true
						table.insert(teasers, h)
					end
				end
				-- Sort ascending by rarity so the rarest hero plays LAST as the grand finale!
				table.sort(teasers, function(a, b)
					return rarityIndex(a.Rarity) < rarityIndex(b.Rarity)
				end)
			elseif prize and idx >= 4 then
				table.insert(teasers, prize)
			end
		end
		if #teasers > 0 and not skipRequested and session == s then
			pcall(function()
				player:RequestStreamAroundAsync(GameConfig.ARENA_ORIGIN, 2)
			end)
			for _, h in ipairs(teasers) do
				if session ~= s or skipRequested then
					break
				end
				local tier = RARITY[rarityIndex(h.Rarity)]
				FX.Flash(tier.color:Lerp(WHITE, 0.55), 0.35, 0.4)
				FX.Sound("boom", 1.15, 0.95)
				local st = SkillPreview.Open(h.Id)
				if st then
					previewStage = st
					s.data.direct = st.InCutscene
					local origin = GameConfig.ARENA_ORIGIN
					s.step = function(_, t)
						if not st.InCutscene() then
							look(origin + V(sin(t * 0.3) * 2, 42, 45), origin + V(0, 0, 1), 58, 7)
						end
					end
					st.Cast("R")
					local rSkill = h.Skills and h.Skills.R
					local waitDur = (rSkill and rSkill.CastTime or 4.5) + 0.45
					local tStart = os.clock()
					while session == s and not skipRequested and os.clock() - tStart < waitDur do
						task.wait(0.05)
					end
					closePreviewStage()
				end
			end
		end
		reveal()
	end)
	table.insert(s.threads, intro)

	-- tap / click / Space skips to the reveal
	local hint = keep(s, text(gui, "Tap to Skip", 14, WHITE, UDim2.new(1, -24, 1, -20), UDim2.fromOffset(160, 24), { AnchorPoint = Vector2.new(1, 1), TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 0.35 }))
	local conn: RBXScriptConnection
	local armed = os.clock() + 0.35 -- not the click that started the roll
	conn = UserInputService.InputBegan:Connect(function(input)
		local ty = input.UserInputType
		if os.clock() > armed and (ty == Enum.UserInputType.MouseButton1 or ty == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.Space) then
			if session == s and not revealed then
				skipRequested = true
				pcall(task.cancel, intro)
				cut()
				reveal()
			end
		end
	end)
	table.insert(s.undo, function()
		conn:Disconnect()
	end)
	go(s, function()
		repeat
			task.wait(0.1)
		until revealed
		hint.Visible = false
		conn:Disconnect()
	end)
end

------------------------------------------------------------------ SKILL PREVIEW
-- Closes the curtain and opens the practice street behind it. `play` gets the session and the street, both ready but
-- still covered. Without a street `back` runs instead.
local function openStreet(label: string, heroId: string, partnerId: string?, back: () -> (), play: (Session, any) -> ())
	if LobbyShow.InMatch or LobbyShow.Busy then
		return
	end
	LobbyShow.Busy = true
	task.spawn(function()
		LobbyShow.Cover(label, 0.3)
		-- low-memory devices may not hold the arena yet; give it a moment behind the curtain
		local ready = false
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(GameConfig.ARENA_ORIGIN, 3)
			end)
			ready = true
		end)
		local t0 = os.clock()
		while not ready and os.clock() - t0 < 3 do
			task.wait()
		end
		LobbyShow.Busy = false
		if LobbyShow.InMatch then
			return
		end
		local stage = SkillPreview.Open(heroId, partnerId, not partnerId and Awakening.StatusOf(LobbyShow.Profile, heroId).Level or 0)
		if not stage then
			back()
			LobbyShow.Reveal(0.35)
			return
		end
		local s = begin("Preview")
		table.insert(s.undo, stage.Close)
		s.data.stage = stage
		s.data.direct = stage.InCutscene
		local origin = GameConfig.ARENA_ORIGIN
		s.step = function(_, t)
			if not stage.InCutscene() then
				look(origin + V(sin(t * 0.3) * 2, 42, 45), origin + V(0, 0, 1), 58, 7)
			end
		end
		play(s, stage)
	end)
end
-- Back to the page the preview came from, behind the curtain. `lights`: seconds the lobby needs to be itself again.
local function leaveStreet(s: Session, back: () -> (), lights: number)
	LobbyShow.Cover("", 0.28)
	if session == s then
		cut()
		back()
		task.wait(lights)
	end
	LobbyShow.Reveal(0.35)
end

-- A practice street where any hero's skills can be tried before summoning. `back` reopens the page it came from.
function LobbyShow.PreviewSkill(heroId: string, key: string, back: () -> ())
	local hero = GameConfig.HeroById[heroId]
	openStreet(string.upper(hero.Id), heroId, nil, back, function(s, stage)
		local root = keep(s, make("Frame", { Name = "PreviewBar", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui))
		local bar = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(820, 126), BackgroundColor3 = INK, BackgroundTransparency = 0.1 }, root)
		round(bar, 16, hero.Color, 2)
		make("UIScale", { Scale = panelFit(820, 126, 0.92, 0.27) }, bar)
		local title = text(bar, "", 20, WHITE, UDim2.fromOffset(18, 8), UDim2.fromOffset(470, 26), {})
		local blurb = text(bar, "", 14, hex("C9C2DC"), UDim2.fromOffset(18, 34), UDim2.fromOffset(560, 20), { FontFace = BOLD })
		local score = text(bar, "", 14, GOLD, UDim2.new(1, -258, 0, 10), UDim2.fromOffset(240, 40), { TextXAlignment = Enum.TextXAlignment.Right, FontFace = BOLD })
		local buttons: { [string]: TextButton } = {}
		local now = key
		local function cast(k: string)
			if stage.Cast(k) then
				now = k
				local sk = hero.Skills[k]
				title.Text = string.format("%s   %s", sk.Name, sk.Kanji)
				title.TextColor3 = sk.Color
				blurb.Text = sk.Blurb or ""
			end
		end
		for i, k in { "Q", "E", "R" } do
			local sk = hero.Skills[k]
			local b = button(bar, k .. "   " .. sk.Name, sk.Color, UDim2.fromOffset(18 + (i - 1) * 212, 64), UDim2.fromOffset(204, 48))
			b.TextSize, b.Name, b.TextTruncate = 14, "Try" .. k, Enum.TextTruncate.AtEnd
			b.MouseButton1Click:Connect(function()
				cast(k)
			end)
			buttons[k] = b
		end
		local exit = button(bar, "Back", hex("8A84A0"), UDim2.fromOffset(660, 64), UDim2.fromOffset(142, 48))
		exit.Name = "PreviewBack"
		LobbyShow.Select(exit)
		local leaving = false
		exit.MouseButton1Click:Connect(function()
			if leaving then
				return
			end
			leaving = true
			leaveStreet(s, back, 1.6) -- same wait for the lobby lights
		end)
		go(s, function()
			while true do
				local busy = stage.InCutscene()
				local e = stage.Engine
				score.Text = string.format("Blocks Broken: %d\nBoss Damage: %d", e.broken, e.bossDamage)
				for k, b in buttons do
					b.Active = not busy
					b.BackgroundTransparency = busy and 0.6 or k == now and 0 or 0.3
				end
				task.wait(0.1)
			end
		end)
		cut()
		task.wait(2.6) -- the engine relights the street behind the curtain
		if session ~= s then
			return
		end
		LobbyShow.Reveal(0.35)
		if session == s then
			cast(key)
		end
	end)
end

-- The scene of a pair's fusion on the practice street, once. Goes back by itself when it is over.
function LobbyShow.PreviewFusion(pair: any, back: () -> ())
	openStreet(string.upper(pair.NameEn), pair.A, pair.B, back, function(s, stage)
		local root = keep(s, make("Frame", { Name = "FusionPreview", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui))
		local bar = make("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(620, 72), BackgroundColor3 = INK, BackgroundTransparency = 0.1 }, root)
		round(bar, 16, pair.Color, 2)
		make("UIScale", { Scale = math.max(panelFit(620, 72, 0.92, 0.2), 0.56) }, bar)
		text(bar, `{pair.NameEn}   {pair.Kanji}`, 20, pair.Color, UDim2.fromOffset(20, 10), UDim2.fromOffset(410, 26), { TextTruncate = Enum.TextTruncate.AtEnd })
		text(bar, `{GameConfig.HeroById[pair.A].Name}  ×  {GameConfig.HeroById[pair.B].Name}`, 16, hex("C9C2DC"), UDim2.fromOffset(20, 36), UDim2.fromOffset(410, 26), { FontFace = BOLD })
		local exit = button(bar, "Skip / Back", hex("8A84A0"), UDim2.new(1, -12, 0.5, 0), UDim2.fromOffset(160, 52), Vector2.new(1, 0.5))
		exit.Name = "PreviewBack"
		LobbyShow.Select(exit)
		local leaving = false
		local function leave()
			if not leaving and session == s then
				leaving = true
				leaveStreet(s, back, 0.3)
			end
		end
		exit.MouseButton1Click:Connect(leave)
		cut()
		task.wait(2.6) -- the engine relights the street behind the curtain
		if session ~= s or leaving then
			return
		end
		task.spawn(LobbyShow.Reveal, 0.35)
		stage.Fuse(pair, function()
			task.wait(0.25)
			leave()
		end)
	end)
end

-- An empty full-screen page for a module of its own to draw on. It goes when the next scene starts.
function LobbyShow.Page(kind: string): Frame
	local s = begin(kind)
	return keep(s, make("Frame", { Name = kind, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui))
end

------------------------------------------------------------------ LOADOUT
function LobbyShow.LoadoutScene(heroId: string, styleId: string)
	local s = begin("Loadout")
	local M = frameOf("LoadoutStand")
	local _, yaw = M:ToOrientation()
	dim(s, M.Position, 0.3)
	FX.Mood(hex("8E90C8"), -0.16, 0.3, 0.05)
	local rig = rigFor(s, heroId, 1.25)
	local spot = (M * CFrame.new(3.2, 0, -5.4)).Position
	local ring = keep(s, FX.Mesh("FX_Ring", CFrame.new(spot + V(0, 0.08, 0)), 1.9, WHITE, 0.1))
	local ringSize = ring.Size
	local d = s.data
	d.orb, d.style, d.swap, d.party = StyleOrb.new(styleId), styleId, -9, -9
	d.orb.light.Brightness = 0.4
	table.insert(s.undo, function()
		d.orb:Destroy()
	end)
	s.step = function(_, t)
		local cfg = GameConfig.GachaPool.ById[d.style]
		local party = t - d.party
		local pop = out((t - d.swap) / 0.35)
		local hop = party < 1 and math.abs(sin(party * pi * 2)) * 1.2 or 0
		stand(rig.pose, spot, yaw + 0.25 + sin(t * 0.7) * 0.12 + (party < 0.6 and smooth(party / 0.6) * pi * 2 or 0), t, hop)
		local p = rig.pose
		if party < 1.4 then
			cheer(p, t)
		else
			p.mouth = "MouthGrin"
			p.lh = reach(-1.25, -0.35, -0.2)
		end
		p.rh = reach(1.15, 0.55, -0.75, 0, 0, 0) -- palm up under the orb
		rig:Render()
		local pos = rig:HandWorld().Position + V(0, 1.25 + sin(t * 2.4) * 0.12, 0)
		d.orb:Set(pos, 1.25 * (0.4 + 0.6 * pop) + (party < 0.5 and sin(party * 2 * pi) * 0.5 or 0))
		d.pos = pos
		ring.Color = cfg.Color
		ring.Size = ringSize * V(1 + sin(t * 3) * 0.04, 1, 1 + sin(t * 3) * 0.04)
		look((M * CFrame.new(1.2, 4.0, -15.5)).Position, (M * CFrame.new(-0.4, 3.0, -4)).Position, 50, 5)
	end
end
function LobbyShow.PreviewStyle(styleId: string)
	local s = session
	if not s or s.kind ~= "Loadout" or s.data.style == styleId then
		return
	end
	s.data.orb:Destroy()
	s.data.orb, s.data.style, s.data.swap = StyleOrb.new(styleId), styleId, os.clock() - s.t0
	s.data.orb.light.Brightness = 0.4
	local cfg = GameConfig.GachaPool.ById[styleId]
	if s.data.pos then
		FX.Burst(s.data.pos, "spark", 16, WHITE, cfg.Color, 12, 0.7, 0.4)
	end
	FX.Sound("tick", 1.3, 0.7)
end
function LobbyShow.EquipParty(styleId: string)
	LobbyShow.PreviewStyle(styleId)
	local s = session
	if not s or s.kind ~= "Loadout" then
		return
	end
	s.data.party = os.clock() - s.t0
	local cfg = GameConfig.GachaPool.ById[styleId]
	local pos: Vector3 = s.data.pos or V(0, -80, 0)
	FX.Burst(pos, "spark", 60, WHITE, cfg.Color, 28, 1.2, 0.7)
	FX.Ring(V(pos.X, 0.15, pos.Z), 1, 6, cfg.Color, 0.55)
	FX.Star(CFrame.new(pos), 2, cfg.Color:Lerp(WHITE, 0.4), 0.4)
	FX.Sound("draw", 1.3)
	FX.Sound("jump", 1.2)
	FX.Shake(0.7)
end

------------------------------------------------------------------ HERO SELECT (rooftop)
local ROOF = CFrame.new(GameConfig.LOBBY_ORIGIN.X, 52, 0)
function LobbyShow.HeroSelect(equipped: string, blurbs: { [string]: string }, unlocked: { [string]: boolean }, choose: (string) -> boolean, close: () -> (), start: string?)
	local s = begin("Heroes")
	local pages: { { name: string, color: Color3, list: { any } } } = {}
	local pageOf: { [string]: number } = {}
	for i, crew in GameConfig.HeroBanner.Crews do
		pages[i] = { name = string.upper(crew.Name), color = crew.Color, list = {} }
		pageOf[crew.Id] = i
	end
	local page, focus = 1, 1
	for _, h in GameConfig.Heroes do
		local at = pageOf[h.Crew]
		table.insert(pages[at].list, h)
		if h.Id == (start or equipped) then
			page, focus = at, #pages[at].list
		end
	end
	local heroes = pages[page].list
	local n = #heroes
	FX.Flash(INK, 0.45, 0.35)
	for _, name in { "RoofStage", "RoofStage_Glow" } do
		local src = Kit:WaitForChild(name) :: BasePart
		local p = keep(s, src:Clone())
		p.CFrame = ROOF * CFrame.new(src:GetAttribute("C") :: Vector3) * FX.FLIP
		p.Parent = FX.Folder
	end
	local function lamp(pos: Vector3, color: Color3, range: number, bright: number): PointLight
		local b = keep(s, FX.Ball((ROOF * CFrame.new(pos)).Position, 0.1, WHITE, 1))
		return make("PointLight", { Range = range, Brightness = bright, Color = color }, b)
	end
	lamp(V(0, 10, 10), hex("FFC98A"), 34, 0.9)
	local key = lamp(V(0, 9, -9), WHITE, 30, 0.6)

	local rigs, spin, weight = {}, {}, {}
	local function build()
		for _, r in rigs do
			r:Destroy()
		end
		table.clear(rigs)
		table.clear(s.rigs)
		for i, h in heroes do
			rigs[i] = rigFor(s, h.Id, 1.9)
			weight[i] = i == focus and 1 or 0
			spin[i] = i == focus and 0 or 9
		end
	end
	build()
	local ring = keep(s, FX.Mesh("FX_Ring", ROOF, 2.7, WHITE, 0))
	local ringSize = ring.Size
	local acting: number? = nil -- set from the moment SELECT is pressed
	local performing = false -- the server agreed, the signature move is playing
	local orbs: { any } = {}

	-- UI ------------------------------------------------------------
	local root = keep(s, make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, gui))
	local panel = make("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -28, 0.47, 0), Size = UDim2.fromOffset(400, 470), BackgroundColor3 = INK, BackgroundTransparency = 0.12 }, root)
	round(panel, 18, WHITE, 2)
	local panelScale = make("UIScale", { Scale = panelFit(400, 470, 0.33, 0.8) }, panel)
	local stroke = panel:FindFirstChildOfClass("UIStroke") :: UIStroke
	local jp = text(panel, "", 46, WHITE, UDim2.fromOffset(22, 14), UDim2.fromOffset(356, 54), { AutoLocalize = false })
	local name = text(panel, "", 22, WHITE, UDim2.fromOffset(22, 66), UDim2.fromOffset(356, 28), { TextTruncate = Enum.TextTruncate.AtEnd })
	local line = text(panel, "", 14, hex("B9B2CC"), UDim2.fromOffset(22, 94), UDim2.fromOffset(356, 20), { FontFace = BOLD })
	local rows = {}
	for i, k in { "Q", "E", "R" } do
		local r = make("Frame", { Position = UDim2.fromOffset(18, 126 + (i - 1) * 86), Size = UDim2.fromOffset(364, 78), BackgroundColor3 = hex("1D1830") }, panel)
		round(r, 12)
		local badge = text(r, k, 26, INK, UDim2.fromOffset(12, 14), UDim2.fromOffset(50, 50), { TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = 0 })
		round(badge, 10)
		rows[k] = {
			card = r, y = 126 + (i - 1) * 86,
			badge = badge,
			name = text(r, "", 16, WHITE, UDim2.fromOffset(76, 9), UDim2.fromOffset(220, 20), { TextTruncate = Enum.TextTruncate.AtEnd }),
			jp = text(r, "", 13, WHITE, UDim2.fromOffset(76, 29), UDim2.fromOffset(280, 18), { FontFace = BOLD, AutoLocalize = false }),
			info = text(r, "", 16, hex("B9B2CC"), UDim2.fromOffset(76, 48), UDim2.fromOffset(284, 22), { FontFace = BOLD, TextScaled = true }),
			cost = text(r, "", 14, GOLD, UDim2.new(1, -120, 0, 9), UDim2.fromOffset(64, 20), { TextXAlignment = Enum.TextXAlignment.Right }),
			watch = button(r, "\u{25B6}", hex("8A84A0"), UDim2.new(1, -48, 0, 8), UDim2.fromOffset(40, 34)),
		}
		rows[k].watch.TextSize, rows[k].watch.Name = 13, "Watch" .. k
	end
	-- stars, copies and the way to the awakening page; only for heroes whose wave is out
	local AWAKEN_H = 62
	local shrine = make("Frame", { Name = "AwakenRow", Position = UDim2.fromOffset(18, 120), Size = UDim2.fromOffset(364, 60), BackgroundColor3 = hex("1D1830") }, panel)
	round(shrine, 12, GOLD, 2)
	local stars: { TextLabel } = {}
	for i = 1, Awakening.MAX_LEVEL do
		stars[i] = text(shrine, "\u{2605}", 24, WHITE, UDim2.fromOffset(10 + (i - 1) * 27, 5), UDim2.fromOffset(27, 26), { Name = "Star" .. i, TextXAlignment = Enum.TextXAlignment.Center })
	end
	local copies = text(shrine, "", 14, hex("DDD7EA"), UDim2.fromOffset(13, 32), UDim2.fromOffset(206, 23), { Name = "Copies", FontFace = BOLD })
	local awaken = button(shrine, "Awaken", GOLD, UDim2.new(1, -8, 0.5, 0), UDim2.fromOffset(130, 46), Vector2.new(1, 0.5))
	awaken.Name = "AwakenBtn"
	-- the whole row opens the page: easier to hit on a phone
	local rowTap = make("TextButton", { Name = "AwakenRowTap", Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, -140, 1, 0), ZIndex = 2 }, shrine)
	local duo = button(panel, "Fusions", GOLD, UDim2.new(0, 18, 1, -20), UDim2.fromOffset(116, 54), Vector2.new(0, 1))
	duo.Name = "FusionBtn"
	local pick = button(panel, "Select", WHITE, UDim2.new(1, -18, 1, -20), UDim2.fromOffset(238, 54), Vector2.new(1, 1))
	pick.TextSize = 20
	pick.Name, panel.Name, root.Name = "PickBtn", "HeroPanel", "HeroSelect"
	LobbyShow.Select(pick)
	-- below the 58 px strip that holds the Roblox menu and chat icons
	local back = button(root, "Back", hex("8A84A0"), UDim2.fromOffset(28, 72), UDim2.fromOffset(120, 44))
	back.Name = "BackBtn"
	local all: { any } = {}
	for i, pg in pages do
		for j, h in pg.list do
			table.insert(all, { hero = h, page = i, at = j })
		end
	end
	local TILE = 62
	-- two rows; three where two would have to run in under the panel (phones)
	local ROWS = Workspace.CurrentCamera.ViewportSize.X * 0.58 / (math.ceil(#all / 2) * TILE) < 0.45 and 3 or 2
	local COLS = math.ceil(#all / ROWS)
	local strip = make("Frame", { Name = "BallGrid", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 28, 1, -22), Size = UDim2.fromOffset(COLS * TILE, ROWS * TILE) }, root)
	make("UIScale", { Scale = panelFit(COLS * TILE, ROWS * TILE, ROWS == 3 and 0.55 or 0.58, ROWS == 3 and 0.3 or 0.26) }, strip)
	local tiles: { [string]: { btn: TextButton, stroke: UIStroke } } = {}
	for i, a in all do
		local h = a.hero
		local b = make("TextButton", {
			Name = h.Id, Text = "", AutoButtonColor = false, BackgroundColor3 = INK:Lerp(h.Color, unlocked[h.Id] and 0.38 or 0.1),
			Position = UDim2.fromOffset(((i - 1) % COLS) * TILE, (i - 1) // COLS * TILE), Size = UDim2.fromOffset(TILE - 6, TILE - 6),
		}, strip)
		round(b, 12, WHITE, 3)
		local face = Thumb.Face(b, h.Id)
		if not unlocked[h.Id] then
			face.ImageColor3, face.ImageTransparency = hex("4A4262"), 0.25 -- not yours yet
		end
		LobbyShow.Juice(b)
		tiles[h.Id] = { btn = b, stroke = b:FindFirstChildOfClass("UIStroke") }
	end

	local function podium(i: number): Vector3
		return V(((n + 1) / 2 - i) * 8, 0.73, 0)
	end
	local function show()
		local h = heroes[focus]
		local j = jpOf(h)
		local owned = unlocked[h.Id] == true
		jp.Text, jp.TextColor3 = j[1], h.Color
		name.Text = h.Name
		line.Text = string.format("%s  -  %s", string.upper(h.Rarity), j[2])
		LobbyShow.Rarity(line, h.Rarity, "TextColor3")
		stroke.Color, key.Color = h.Color, h.Color:Lerp(WHITE, 0.7)
		for k, r in rows do
			local sk = h.Skills[k]
			r.badge.BackgroundColor3 = sk.Color
			r.name.Text, r.jp.Text, r.jp.TextColor3 = sk.Name, sk.Kanji, sk.Color
			r.info.Text, r.cost.Text = blurbs[sk.Behavior] or "", Awakening.SkillCost(h.Id, Awakening.StatusOf(LobbyShow.Profile, h.Id).Level, sk) .. " EN"
		end
		local out = Awakening.IsReleased(h.Id)
		shrine.Visible = out
		for _, r in rows do
			r.card.Position = UDim2.fromOffset(18, r.y + (out and AWAKEN_H or 0))
		end
		panel.Size = UDim2.fromOffset(400, 470 + (out and AWAKEN_H or 0))
		panelScale.Scale = out and panelFit(400, 470 + AWAKEN_H, 0.33, 0.9) or panelFit(400, 470, 0.33, 0.8)
		if out then
			local st = Awakening.StatusOf(LobbyShow.Profile, h.Id)
			for i, star in stars do
				star.TextColor3 = i <= st.Level and GOLD or hex("4A4360")
			end
			copies.Text = not st.Cost and "MAX AWAKENED" or `Dupes {st.Dupes}/{st.Cost}` .. (st.Shards > 0 and ` · Shards {st.Shards}` or "")
			copies.TextColor3 = (not st.Cost or st.Lack == 0) and GOLD or hex("DDD7EA")
		end
		pick.Text = not owned and "LOCKED" or h.Id == equipped and "Equipped" or "Equip"
		pick.Active = owned
		pick.BackgroundColor3 = h.Color:Lerp(INK, (h.Id == equipped or not owned) and 0.75 or 0.4)
		for id, tile in tiles do
			tile.stroke.Enabled = id == h.Id
		end
		local mid = out and 0.5 or 0.47 -- the taller one stays clear of the sound button
		panel.Position = UDim2.new(1, 20, mid, 0)
		FX.Tween(panel, 0.3, { Position = UDim2.new(1, -28, mid, 0) }, "Back")
	end
	local function toPage(pg: number, at: number)
		if acting then
			return
		end
		page = (pg - 1) % #pages + 1
		heroes = pages[page].list
		n = #heroes
		focus = clamp(at, 1, n)
		build()
		FX.Flash(INK, 0.35, 0.25)
		FX.Sound("lunge", 1.1, 0.7)
		show()
	end
	local function to(i: number)
		if acting or i == focus then
			return
		end
		if i < 1 then
			toPage(page - 1, 99)
			return
		elseif i > n then
			toPage(page + 1, 1)
			return
		end
		focus = i
		spin[i] = 0
		FX.Sound("lunge", 1.3, 0.6)
		FX.Ring((ROOF * CFrame.new(podium(i) + V(0, 0.1, 0))).Position, 1, 4.6, heroes[i].Color, 0.45)
		show()
	end

	local function finish()
		task.wait(1.75)
		if session == s then
			close()
		end
	end
	local function confirm()
		local h = heroes[focus]
		if acting then
			return
		end
		if not unlocked[h.Id] then
			FX.Sound("tick", 0.6, 1)
			return
		end
		if h.Id == equipped then
			close()
			return
		end
		acting = os.clock()
		pick.Text = "..."
		go(s, function()
			local ok = choose(h.Id)
			if not ok then
				acting = nil
				pick.Text = "Retry"
				return
			end
			equipped = h.Id
			acting, performing = os.clock(), true
			root.Visible = false
			finish()
		end)
		return
	end
	for k, r in rows do
		r.watch.MouseButton1Click:Connect(function()
			local id = heroes[focus].Id
			if not acting then
				LobbyShow.PreviewSkill(id, k, function()
					LobbyShow.HeroSelect(equipped, blurbs, unlocked, choose, close, id)
				end)
			end
		end)
	end
	for _, a in all do
		tiles[a.hero.Id].btn.MouseButton1Click:Connect(function()
			if a.page == page then
				to(a.at)
			else
				toPage(a.page, a.at)
			end
		end)
	end
	pick.MouseButton1Click:Connect(confirm)
	duo.MouseButton1Click:Connect(function()
		if not acting then
			-- asked for here: the Codex itself builds on this module
			local codex = (require :: any)(script.Parent:WaitForChild("FusionCodex"))
			codex.Open(heroes[focus].Id, unlocked, function(heroId: string)
				LobbyShow.HeroSelect(equipped, blurbs, unlocked, choose, close, heroId)
			end)
		end
	end)
	local function openAwakening()
		if not acting then
			local page = (require :: any)(script.Parent:WaitForChild("AwakeningUI")) -- builds on this module too
			page.Open(heroes[focus].Id, unlocked, function(heroId: string)
				LobbyShow.HeroSelect(equipped, blurbs, unlocked, choose, close, heroId)
			end)
		end
	end
	awaken.MouseButton1Click:Connect(openAwakening)
	rowTap.MouseButton1Click:Connect(openAwakening)
	back.MouseButton1Click:Connect(function()
		if not acting then
			close()
		end
	end)
	local conn = UserInputService.InputBegan:Connect(function(input, typed)
		if typed or not root.Visible then
			return
		end
		local kc = input.KeyCode
		if kc == Enum.KeyCode.A or kc == Enum.KeyCode.Left then
			to(focus - 1)
		elseif kc == Enum.KeyCode.D or kc == Enum.KeyCode.Right then
			to(focus + 1)
		elseif kc == Enum.KeyCode.Return then
			confirm()
		end
	end)
	table.insert(s.undo, function()
		conn:Disconnect()
		for _, o in orbs do
			o:Destroy()
		end
	end)

	-- signature move played when the hero is chosen; e = seconds
	local fired: { [string]: boolean } = {}
	local function once(k: string): boolean
		if fired[k] then
			return false
		end
		fired[k] = true
		return true
	end
	local function splash(h: any)
		local ink = h.Color:Lerp(WHITE, 0.15)
		if h.Color.R > 0.9 and h.Color.G > 0.9 and h.Color.B > 0.8 then
			ink = GOLD -- white on a white burst would vanish
		end
		local l = keep(s, text(gui, jpOf(h)[1], 100, ink, UDim2.fromScale(0.78, 0.3), UDim2.fromScale(0.4, 0.36), { AnchorPoint = Vector2.new(0.5, 0.5), TextXAlignment = Enum.TextXAlignment.Center, Rotation = -7, TextScaled = true, AutoLocalize = false }))
		make("UIStroke", { Color = INK, Thickness = 7 }, l)
		FX.Tween(make("UIScale", { Scale = 2.4 }, l), 0.2, { Scale = 1 }, "Back")
	end
	local function signature(rig: any, h: any, e: number, floor: Vector3, yaw: number, t: number)
		local p = rig.pose
		local world = ROOF * CFrame.new(floor)
		local front = ROOF.LookVector -- towards the camera
		if not OWN_POSE[h.Id] then
			-- leaps, hangs in the air with the crew's power gathering, then lands it
			local up, down = out(seg(e, 0.05, 0.45)), seg(e, 0.6, 0.8) ^ 2
			stand(p, world.Position, yaw + smooth(seg(e, 0.05, 0.6)) * pi * 2, t, (up - down) * 2.2, rad(-10) * down)
			p.mouth = e > 0.6 and "MouthOpen" or "MouthGrin"
			local w = up - down
			p.rh, p.lh = reach(1.25, -0.2 + w * 1.2, -0.4 - down * 0.7), reach(-1.25, -0.2 + w * 1.2, -0.4 - down * 0.7)
			if e > 0.8 then
				cheer(p, t)
				if once("land") then
					local at = p.cf.Position
					FX.Ring(world.Position + V(0, 0.15, 0), 1, 9, h.Color, 0.6)
					FX.Burst(at, "spark", 90, WHITE, h.Color, 44, 1.8, 0.8)
					FX.Burst(at, "spark", 40, h.SecondaryColor, h.Color, 26, 1.4, 1)
					FX.Star(CFrame.new(at - front * 2.5), 5, h.SecondaryColor, 0.5)
					FX.Flash(h.Color, 0.35, 0.3)
					FX.Sound("boom", 1.2, 0.9)
					FX.Sound("draw", 1.2)
					FX.Shake(1.5)
					FX.SpeedLines(0.35)
					splash(h)
				end
			end
		elseif h.Id == "TriplePirate" then
			local k = seg(e, 0.45, 0.8)
			stand(p, world.Position + front * out(k) * 1.4, yaw + smooth(k) * pi * 2, t, sin(k * pi) * 1.2, rad(-14) * sin(k * pi))
			rig.bandana = true
			p.swords = 3
			local w = out(seg(e, 0, 0.35))
			p.rh = reach(1.4, -0.1 + w * 0.5, 0.1 - k * 1.3, 0, -90 + k * 120, 0)
			p.lh = reach(-1.4, -0.1 + w * 0.5, 0.1 - k * 1.3, 0, 90 - k * 120, 0)
			if e > 0.55 and once("cut") then
				for i = -1, 1 do
					FX.Slash(CFrame.lookAt(p.cf.Position + front * 1.5, p.cf.Position + front * 10) * A(0, 0, rad(i * 38)), 5, i == 0 and WHITE or h.Color, 0.4, 5)
				end
				FX.Sound("slash", 0.9)
				FX.Sound("slash", 1.2)
				FX.Shake(1.6)
				FX.SpeedLines(0.35)
				splash(h)
			end
		elseif h.Id == "BlindfoldMage" then
			stand(p, world.Position, yaw, t, 0.5 * smooth(e / 0.5))
			p.fold = smooth(seg(e, 0.05, 0.4))
			local c = smooth(seg(e, 0.4, 0.75))
			p.rh, p.lh = reach(1.7 - c * 1.1, 0.2 - c * 0.85, -0.9 - c * 0.35), reach(-1.7 + c * 1.1, 0.2 - c * 0.85, -0.9 - c * 0.35)
			if #orbs == 0 then
				orbs[1], orbs[2] = StyleOrb.new("Blue"), StyleOrb.new("Red")
			end
			local r, l = rig:HandWorld().Position + front * 0.9, rig:HandWorld(true).Position + front * 0.9
			local mid = (r + l) / 2
			if e < 0.75 then
				orbs[1]:Set(l, 0.4 + e * 1.4)
				orbs[2]:Set(r, 0.4 + e * 1.4)
			else
				if once("purple") then
					orbs[1]:Destroy()
					orbs[2]:Destroy()
					orbs = { StyleOrb.new("Purple") }
					FX.Burst(mid, "spark", 80, WHITE, hex("9A35FF"), 40, 1.8, 0.8)
					FX.Ring(CFrame.new(mid) * A(pi / 2, 0, 0), 1, 7, hex("B45CFF"), 0.55, "FX_Ring")
					FX.Sound("boom", 1.3, 0.8)
					FX.Flash(hex("B45CFF"), 0.35, 0.35)
					FX.Shake(1.6)
					splash(h)
				end
				orbs[1]:Set(mid + front * 0.3, 1.75 + sin(t * 9) * 0.12)
			end
		else
			local k = seg(e, 0.35, 0.95)
			if e > 0.35 and once("five") then
				rig:SetForm("RubberAwakened")
				FX.Puffs(world.Position + V(0, 2, 0), 7, 6, 1.2, WHITE, 0.6, 1.5)
				FX.Flash(WHITE, 0.4, 0.3)
				FX.Sound("jump", 0.8, 1.2)
				FX.Sound("boom", 1.7, 0.6)
				FX.Shake(1.2)
				splash(h)
			end
			stand(p, world.Position, yaw, t, math.abs(sin(k * pi * 2)) * 1.6 * (1 - k * 0.5))
			cheer(p, t)
			if e < 0.35 then
				p.mouth = "MouthOpen"
				p.squash = V(1 + e * 0.6, 1 - e * 0.7, 1 + e * 0.6)
			elseif k >= 1 then
				-- giddy punch at the lens
				local z = sin(clamp((e - 0.95) / 0.5, 0, 1) * pi)
				p.rh = reach(0.5, 0.3, -1 - z * 2.6)
			end
		end
	end

	s.step = function(dt, t)
		local e = performing and acting and os.clock() - acting or nil
		for i, h in heroes do
			local on = i == focus
			weight[i] += ((on and 1 or 0) - weight[i]) * (1 - math.exp(-dt * 9))
			spin[i] += dt
			local w = weight[i]
			local rig = rigs[i]
			local floor = podium(i) + V(0, 0, -w * 0.6)
			local yaw = (i - focus) * -0.12
			if on and e then
				signature(rig, h, e, floor, yaw, t)
			else
				local hopK = seg(spin[i], 0, 0.45)
				stand(rig.pose, (ROOF * CFrame.new(floor)).Position, yaw + out(hopK) * pi * 2, t + i, on and hopK < 1 and sin(hopK * pi) * 1.5 or 0)
				attitude(rig, h.Id, t + i)
			end
			rig:Render()
			if rig.highlight then -- the others wait in the dark
				rig.highlight.FillColor = hex("120C22")
				-- heroes you do not own yet are only a silhouette with a hint of colour
				rig.highlight.FillTransparency = unlocked[h.Id] and 1 - 0.5 * (1 - w) or 0.12 + 0.34 * w
			end
		end
		local f = podium(focus)
		local rp = (ROOF * CFrame.new(f + V(0, 0.06, -0.3 * weight[focus]))).Position
		ring.Color = heroes[focus].Color
		ring.CFrame = CFrame.new(ring.Position:Lerp(rp, 1 - math.exp(-dt * 12))) * A(0, t * 1.4, 0)
		ring.Size = ringSize * V(1 + sin(t * 4) * 0.03, 1, 1 + sin(t * 4) * 0.03);
		(key.Parent :: BasePart).Position = (ROOF * CFrame.new(f.X, 9, -9)).Position
		if e then
			local zoom = out(e / 0.5)
			look((ROOF * CFrame.new(f.X * 0.9 + 1.5, 4.2 - zoom, -15 + zoom * 1.5)).Position, (ROOF * CFrame.new(f.X, 4.1, 0)).Position, 48, 8, -4 * zoom)
		else
			look((ROOF * CFrame.new(f.X * 0.72 - 1.2 + sin(t * 0.35) * 0.5, 5.4, -18)).Position, (ROOF * CFrame.new(f.X - 3.4, 4.5, 0)).Position, 46, 6)
		end
	end
	ring.CFrame = ROOF * CFrame.new(podium(focus))
	show()
	look((ROOF * CFrame.new(-6, 13, -30)).Position, (ROOF * CFrame.new(0, 4, 0)).Position, 55, 6)
	shown = want
	-- developer / test hooks
	s.data.to, s.data.confirm, s.data.toPage = to, confirm, toPage
end

-- used by automated tests
function LobbyShow._Session(): any
	return session
end

return LobbyShow
