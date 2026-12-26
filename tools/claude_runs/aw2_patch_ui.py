"""Awakening round 2: one-time patch of the pages (already applied - do not rerun)"""
import re
src=open('tools/claude_runs/aw2_patch.py',encoding='utf8').read().split("\na=F(")[0]; __file__='tools/claude_runs/aw2_patch.py'; exec(src)
l=F('Client/LobbyShow.luau'); l.r(' .. (st.Items > 0 and ` · ไอเทม {st.Items}` or "")',''); l.w()
u=F('Client/AwakeningUI.luau')
u.r('local GuiService = game:GetService("GuiService")\n','local GuiService = game:GetService("GuiService")\nlocal MarketplaceService = game:GetService("MarketplaceService")\nlocal Players = game:GetService("Players")\n')
i=u.t.index('	local function buy()\n'); j=u.t.index('	-------------------------------------------------------------- parts of the page')
u.t=u.t[:i]+'''	-- one more copy for Robux. The server hands it out when Roblox reports the purchase, and the page hears of it below
	local function buy()
		local st = Awakening.StatusOf(LobbyShow.Profile, heroId)
		local product = Awakening.HAUNTED_COPY_PRODUCT_ID
		noticeColor = MUTED
		if not unlocked[heroId] then
			notice = "ต้องสุ่มได้ตัวนี้ก่อน ถึงจะซื้อสำเนาเพิ่มได้"
		elseif st.Dupes >= Awakening.CostToTop(hero.Rarity, st.Level) then
			notice = "มีสำเนาพอปลุกถึง A6 แล้ว ไม่ต้องซื้อเพิ่ม"
		elseif product <= 0 then
			notice = "ยังไม่เปิดขายตอนนี้ รอเปิดขายเร็วๆ นี้"
		else
			notice = ""
			local ok = pcall(function()
				MarketplaceService:PromptProductPurchase(Players.LocalPlayer, product)
			end)
			if not ok then
				notice, noticeColor = "เปิดหน้าซื้อไม่สำเร็จ ลองใหม่อีกครั้ง", hex("FF7A8A")
			end
		end
		draw()
	end

'''+u.t[j:]
u.r('''		if hero.Premium then
			table.insert(list, { "ไอเทมปลุก", `{st.Items}`, hex("FF8CF0") })
		end
''','')
u.r('i <= st.Dupes and "สำเนา" or i <= st.Dupes + st.Items and "ไอเทม" or i','i <= st.Dupes and "สำเนา" or i')
u.r('GOLD or what == "ไอเทม" and hex("FF8CF0") or what','GOLD or what')
i=u.t.index('		local two = hero.Premium == true\n'); j=u.t.index('	local function names(')
u.t=u.t[:i]+'''		local top = st.Cost == nil -- only copies nobody needs any more become shards
		local sold = heroId == Awakening.HAUNTED_ID and not top
		local can = top and st.Dupes > 0
		local swap = button(row, top and "แลกสำเนาเป็นเศษ" or "แลกเศษได้เมื่อถึง A6", can and hex("8FD8FF") or SLATE, UDim2.fromScale(sold and 0.5 or 0, 0) + UDim2.fromOffset(sold and 4 or 0, 0), UDim2.new(sold and 0.5 or 1, sold and -4 or 0, 1, 0))
		swap.Name, swap.TextSize, swap.Active = "ConvertBtn", sold and 15 or 16, can
		swap.TextColor3 = can and WHITE or hex("8C84A6")
		swap.Activated:Connect(function()
			if can and not busy then
				convert()
			end
		end)
		if sold then
			local more = button(row, "ซื้อเพิ่ม", hex("FF8CF0"), UDim2.new(), UDim2.new(0.5, -4, 1, 0))
			more.Name, more.TextSize = "BuyCopyBtn", 18
			more.Activated:Connect(function()
				if not busy then
					buy()
				end
			end)
		end
	end
'''+u.t[j:]
# the look of every level, not only of A6
u.r('local aura = AwakeningFX.Still(vf, hero.Id, V(0, -2.35, 0), 1.75)\n	return','local aura = AwakeningFX.Still(vf, hero.Id, V(0, -2.35, 0), 1.75, level)\n	return')
u.r('local aura = AwakeningFX.Still(vf, hero.Id, V(0, -2.35, 0), 1.75)\n','local aura = AwakeningFX.Still(vf, hero.Id, V(0, -2.35, 0), 1.75, level)\n')
u.r('aura(t, grand and back(seg(t, HIT, HIT + 0.4)) or 0)','aura(t, back(seg(t, HIT, HIT + 0.4)))')
u.r('aura(t, full and 1 or 0)','aura(t, awake and 1 or 0)'); u.r('aura: (number, number) -> (), full: boolean)','aura: (number, number) -> (), awake: boolean)')
u.r('living(cam, aura, full)','living(cam, aura, st.Level > 0)',3)
u.r('''	draw()
	root:GetPropertyChangedSignal''','''	draw()
	local mine = Players.LocalPlayer:GetAttributeChangedSignal("CopiesBought"):Connect(function() -- a purchase went through
		local ok, p = pcall(function()
			return (Remotes.GetProfile :: RemoteFunction):InvokeServer()
		end)
		if ok and type(p) == "table" and root.Parent then
			LobbyShow.Profile = p
			LobbyShow.ProfileChanged:Fire(p)
			notice, noticeColor = "ได้สำเนา +1 แล้ว", GOLD
			FX.Sound("chime", 1.3, 0.8)
			draw()
		end
	end)
	root:GetPropertyChangedSignal''')
u.r('		idle:Disconnect()\n','		idle:Disconnect()\n		mine:Disconnect()\n')
u.w()

b=F('Client/BallView.client.luau')
b.r("			v.trail.Trail.Lifetime = striking and 0.7 or 0.42\n","			v.trail.Trail.Lifetime = (striking and 0.7 or 0.42) * AwakeningFX.Trail(part, v.trail.Trail)\n")
b.r('''			SkillShow.Play(data, rig)
			look()''','''			AwakeningFX.Scene(data, rig)
			SkillShow.Play(data, rig)
			look()''')
b.r('''			rig:SetForm(data.HeroId)
		end
		SkillShow.Play(data, rig)''','''			rig:SetForm(data.HeroId)
		end
		AwakeningFX.Scene(data, rig)
		SkillShow.Play(data, rig)''')
b.w()

# ---- AwakeningFX
x=F('Client/AwakeningFX.luau')
x.r('''-- What a fully awakened hero (A6) looks like in play: a quiet aura round the ball, and the marks of the A6 skills on the
-- street. Drawn on top of what is already there - no scene and no timing is touched. Matte cel colours only, never Neon.
''','''-- What an awakened hero looks like, A1 to A6: the aura and the trail of the ball, the extra layers on every skill that
-- lands (in play and in its scene), and the marks of the A6 skills on the street.
-- Two tables say all of it: TIERS, what a level adds, and LOOKS, how that is drawn for one hero. A hero of a later wave
-- needs one line in LOOKS (without it: his own colours and sparks).
-- Everything is drawn on top of what is already there: no scene is changed or gets longer. Matte cel colours, never Neon.
''')
x.r('local Shared = ReplicatedStorage','local CameraRig = require(script.Parent:WaitForChild("CameraRig"))\nlocal Shared = ReplicatedStorage')
x.r('local rng = Random.new()\n','''local rng = Random.new()
local INK = Color3.fromHex("140E1E")

------------------------------------------------------------------ the data
export type Tier = {
	Rings: number, -- layers of the aura under the ball
	Motes: number, -- what circles in it
	Trail: number, -- length and width of the ribbon
	Waves: number, -- painted rings when a skill lands
	Shards: number, -- painted strokes flying out of it
	Size: number, -- of all that
	Sharp: number?, -- an impact frame, and how hard it and the camera hit (0 to 1)
	Ghosts: number?, -- seconds between the shapes the ball leaves behind
	Awake: boolean?, -- the colours of A6, and the great ending of R
}
AwakeningFX.Tiers = {
	{ Rings = 1, Motes = 0, Trail = 1.15, Waves = 1, Shards = 0, Size = 0.9 },
	{ Rings = 1, Motes = 0, Trail = 1.25, Waves = 1, Shards = 0, Size = 1.05 },
	{ Rings = 2, Motes = 2, Trail = 1.4, Waves = 2, Shards = 8, Size = 1.1, Sharp = 0.3 },
	{ Rings = 2, Motes = 3, Trail = 1.5, Waves = 3, Shards = 12, Size = 1.2, Sharp = 0.45 },
	{ Rings = 2, Motes = 4, Trail = 1.7, Waves = 3, Shards = 20, Size = 1.3, Sharp = 0.75, Ghosts = 0.09 },
	{ Rings = 3, Motes = 6, Trail = 1.9, Waves = 4, Shards = 28, Size = 1.45, Sharp = 1, Ghosts = 0.065, Awake = true },
} :: { Tier }
-- Shape: "flame", "spark" or "spirit". Main / Core: A1 to A5; those of A6 stand in Shared/Awakening. Finish: see `finish`.
export type Look = { Shape: string, Main: Color3?, Core: Color3?, Finish: string }
AwakeningFX.Looks = {
	FlameChef = { Shape = "flame", Main = Color3.fromHex("2FD6B4"), Core = Color3.fromHex("E8FFF8"), Finish = "pyre" },
	PinkBrawler = { Shape = "spark", Main = Color3.fromHex("F0567E"), Core = Color3.fromHex("FFE3EA"), Finish = "blackflash" },
	BlazingBrother = { Shape = "flame", Main = Color3.fromHex("FF9A2E"), Core = Color3.fromHex("FFF0C2"), Finish = "sun" },
	GreenHeir = { Shape = "spark", Main = Color3.fromHex("46C985"), Core = Color3.fromHex("E9FFF1"), Finish = "gale" },
	MaskedNinja = { Shape = "spark", Main = Color3.fromHex("6FC4F2"), Core = Color3.fromHex("F2FBFF"), Finish = "warp" },
	HauntedSwordsman = { Shape = "spirit", Main = Color3.fromHex("A98BE0"), Core = Color3.fromHex("F0F2FA"), Finish = "oath" },
} :: { [string]: Look }

type Style = { tier: Tier, shape: string, main: Color3, core: Color3, finish: string }
-- nil when there is nothing to add
local function styleOf(hero: any, level: any): Style?
	local n = math.clamp(math.floor(tonumber(level) or 0), 0, Awakening.MAX_LEVEL)
	if n < 1 or type(hero) ~= "string" or not Awakening.IsReleased(hero) then
		return nil
	end
	local tier, spec, own = AwakeningFX.Tiers[n], Awakening.Heroes[hero], GameConfig.HeroById[hero]
	local look: Look = AwakeningFX.Looks[hero] or { Shape = spec.Style, Finish = "pyre" }
	return {
		tier = tier, shape = look.Shape, finish = look.Finish,
		main = tier.Awake and spec.Color or look.Main or own.Color, core = tier.Awake and spec.Core or look.Core or WHITE,
	}
end
AwakeningFX.StyleOf = styleOf

------------------------------------------------------------------ strokes
''')
x.r('local function ring(at: Vector3, r0','local function ring(at: Vector3 | CFrame, r0')
i=x.t.index('------------------------------------------------------------------ the aura'); j=x.t.index('------------------------------------------------------------------ A6 skills on the street')
x.t=x.t[:i]+'''local RING, FLAME = base("FX_Ring"), base("FX_Flame")
-- A plane that faces the lens (its Y axis points there), a little behind `at` so that nobody is covered.
local function facing(at: Vector3, behind: number): CFrame
	local eye = (workspace.CurrentCamera :: Camera).CFrame.Position
	local d = at - eye
	d = d.Magnitude > 0.1 and d.Unit or V(0, 0, -1)
	return CFrame.lookAt(at + d * behind, eye) * CFrame.Angles(-math.pi / 2, 0, 0)
end
-- Painted strokes flying outwards in the plane of `cf`. They stay solid and grow thin, like a drawn frame.
local function shards(cf: CFrame, r: number, n: number, s: Style, t: number)
	for i = 1, n do
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
		local out = cf * CFrame.Angles(0, a, 0)
		local color = i % 3 == 0 and s.core or i % 3 == 1 and s.main or s.main:Lerp(INK, 0.35)
		local long = r * rng:NextNumber(0.35, 0.7)
		local from, p = out * CFrame.new(0, 0, -r * 0.45), nil :: any
		local w = r * 0.045
		if s.shape == "flame" then
			p = mesh("FX_Flame", from * CFrame.Angles(-math.pi / 2, 0, 0), V(w * 1.7, long * 0.55, w * 1.7), color, 0)
			FX.Fade(p, t, { CFrame = p.CFrame + out.LookVector * r * 0.6, Size = FLAME * V(0.02, long * 0.2, 0.02), Transparency = 0 }, "Quad", "In")
		else
			local lean = s.shape == "spirit" and 0 or (i % 2 == 0 and 0.35 or -0.35)
			p = box(from * CFrame.Angles(0, lean, 0), V(w * (s.shape == "spirit" and 1.5 or 1), w * 0.4, long), color)
			FX.Fade(p, t, { CFrame = p.CFrame + out.LookVector * r * 0.6, Size = V(0.02, 0.02, long * 0.5), Transparency = 0 }, "Quad", "In")
		end
	end
end
-- What a level adds to one landing: rings, one after another, and strokes.
local function burst(cf: CFrame, r: number, s: Style)
	r *= s.tier.Size
	for i = 1, s.tier.Waves do
		task.delay((i - 1) * 0.05, function()
			ring(cf * CFrame.new(0, i * 0.12, 0), r * 0.15, r * (1.12 - i * 0.17), i % 2 == 1 and s.main or s.core, 0.34 + i * 0.06)
		end)
	end
	if s.tier.Shards > 0 then
		ring(cf, r * 0.2, r * 1.2, INK, 0.42) -- the dark line round a painted blast
		shards(cf, r, s.tier.Shards, s, 0.4)
	end
end

------------------------------------------------------------------ the aura
type Mote = { a: BasePart, b: BasePart }
type Aura = { hero: string, level: number, s: Style, rings: { BasePart }, motes: { Mote }, shown: boolean, ghostAt: number }
local auras: { [Instance]: Aura } = {}

local function mote(style: string, color: Color3, core: Color3): Mote
	if style == "flame" then
		return { a = mesh("FX_Flame", AWAY, 0.1, color, 0.1), b = mesh("FX_Flame", AWAY, 0.1, core, 0) }
	elseif style == "spirit" then -- small silver rings standing on edge
		return { a = mesh("FX_Ring", AWAY, 0.1, color, 0), b = mesh("FX_Ring", AWAY, 0.1, core, 0) }
	end
	return { a = box(AWAY, V(0.16, 1.1, 0.16), color), b = box(AWAY, V(0.16, 0.9, 0.16), core) }
end
local function build(hero: string, level: number): Aura
	local s = styleOf(hero, level) :: Style
	local a: Aura = { hero = hero, level = level, s = s, shown = true, motes = {}, rings = {}, ghostAt = 0 }
	for i = 1, s.tier.Rings do
		a.rings[i] = mesh("FX_Ring", AWAY, 1, i == 2 and s.core or i == 3 and s.main:Lerp(INK, 0.4) or s.main, 0.05)
	end
	for i = 1, s.tier.Motes do
		a.motes[i] = mote(s.shape, s.main, s.core)
	end
	return a
end
local function each(a: Aura, fn: (BasePart) -> ())
	for _, p in a.rings do
		fn(p)
	end
	for _, m in a.motes do
		fn(m.a)
		fn(m.b)
	end
end
local function hide(a: Aura)
	if a.shown then
		a.shown = false
		each(a, function(p)
			p.CFrame = AWAY
		end)
	end
end
local function scrap(a: Aura)
	each(a, function(p)
		p:Destroy()
	end)
end

function AwakeningFX.Drop(part: Instance)
	local a = auras[part]
	if a then
		auras[part] = nil
		scrap(a)
	end
end

-- one frame of it: `floor` is the ground under the hero, `radius` the size of the ball
local WIDE = { 1, 0.86, 1.24 }
local function draw(a: Aura, floor: Vector3, radius: number, t: number)
	local r = radius * (1.62 + 0.05 * math.sin(t * 5))
	for i, p in a.rings do
		local w = r * WIDE[i] * (i == 3 and 1 + 0.04 * math.sin(t * 3) or 1)
		p.Size = RING * V(w, 1, w)
		p.CFrame = CFrame.new(floor + V(0, 0.23 + i * 0.03, 0))
	end
	local n = #a.motes
	for i, m in a.motes do
		local turn = t * 2.2 + i / n * math.pi * 2
		local spot = CFrame.new(floor) * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0, -r * 1.02)
		if a.s.shape == "flame" then
			local h = radius * (0.5 + 0.14 * math.sin(t * 13 + i * 2))
			m.a.Size, m.b.Size = FLAME * V(0.3 * radius, h, 0.3 * radius), FLAME * V(0.17 * radius, h * 0.62, 0.17 * radius)
			m.a.CFrame, m.b.CFrame = spot * CFrame.new(0, 0.3, 0), spot * CFrame.new(0, 0.34, -0.05)
		elseif a.s.shape == "spirit" then
			local s = radius * 0.24
			local up = spot * CFrame.new(0, 1.1 + 0.5 * math.sin(t * 3 + i * 1.6), 0) * CFrame.Angles(math.pi / 2, 0, t * 2)
			m.a.Size, m.b.Size = RING * V(s, 1, s), RING * V(s * 0.7, 1, s * 0.7)
			m.a.CFrame, m.b.CFrame = up, up
		else -- two strokes of a spark; it jumps to a new pose a few times a second, like a drawn one
			local step = math.floor(t * 9 + i * 0.37)
			local lean = ((step * 7 + i * 3) % 5 - 2) * 0.3
			local on = (step + i) % 4 ~= 0
			local low = spot * CFrame.new(0, 0.75, 0) * CFrame.Angles(0, 0, 0.5 + lean)
			m.a.CFrame = on and low or AWAY
			m.b.CFrame = on and low * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, -1.1) * CFrame.new(0, 0.4, 0) or AWAY
		end
	end
end
-- the shapes a ball of A5 and A6 leaves in the air
local function ghost(at: Vector3, radius: number, s: Style)
	local cf = CFrame.new(at + V(rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.5, 0.6), rng:NextNumber(-0.4, 0.4)) * radius)
	local color = rng:NextNumber() < 0.35 and s.core or s.main
	local p: BasePart
	if s.shape == "flame" then
		p = mesh("FX_Flame", cf, V(0.34, 0.5, 0.34) * radius, color, 0)
	elseif s.shape == "spirit" then
		p = mesh("FX_Ring", cf * CFrame.Angles(rng:NextNumber(0, 3), 0, rng:NextNumber(0, 3)), V(0.3 * radius, 1, 0.3 * radius), color, 0)
	else
		p = box(cf * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0), V(0.18, 0.18, radius * 0.9), color)
	end
	FX.Fade(p, 0.42, { Size = V(0.03, 0.03, 0.03), CFrame = p.CFrame + V(0, 1.2, 0), Transparency = 0 }, "Quad", "In")
end

-- Called every frame for every ball with a hero in it, by BallView.
function AwakeningFX.Follow(part: BasePart, at: Vector3, radius: number, show: boolean)
	local hero, level = part:GetAttribute("Hero"), part:GetAttribute("Awaken") or 0
	local a = auras[part]
	if a and (a.hero ~= hero or a.level ~= level) then
		AwakeningFX.Drop(part)
		a = nil :: any
	end
	if not a then
		if not styleOf(hero, level) then
			return
		end
		a = build(hero, level)
		auras[part] = a
	end
	if not show or SkillShow.Active then
		hide(a)
		return
	end
	local now = os.clock()
	a.shown = true
	draw(a, V(at.X, FLOOR, at.Z), radius, now)
	local gap = a.s.tier.Ghosts
	if gap and now >= a.ghostAt then
		a.ghostAt = now + gap
		ghost(at, radius, a.s)
	end
end

-- Dyes the ball's ribbon and says how much longer it is. The colour of the equipped orb stays at its head.
local dyed: { [Trail]: string } = setmetatable({}, { __mode = "k" }) :: any
function AwakeningFX.Trail(part: BasePart, trail: Trail): number
	local s = styleOf(part:GetAttribute("Hero"), part:GetAttribute("Awaken"))
	local key = s and `{part:GetAttribute("Hero")}{part:GetAttribute("Awaken")}` or ""
	if (dyed[trail] or "") ~= key then
		dyed[trail] = key
		if s then
			trail.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, part.Color:Lerp(s.main, s.tier.Awake and 0.75 or 0.3)), ColorSequenceKeypoint.new(0.35, s.main), ColorSequenceKeypoint.new(1, s.tier.Awake and s.core or s.main:Lerp(s.core, 0.5)) })
			trail.WidthScale = NumberSequence.new(s.tier.Trail, 0)
		else
			trail.Color, trail.WidthScale = ColorSequence.new(part.Color, WHITE), NumberSequence.new(1, 0)
		end
	end
	return s and s.tier.Trail or 1
end

-- The same aura inside a ViewportFrame, for the awakening page. Returns what draws one frame; it goes with `parent`.
function AwakeningFX.Still(parent: Instance, hero: string, floor: Vector3, radius: number, level: number): (t: number, size: number) -> ()
	if not styleOf(hero, level) then
		return function() end
	end
	local a = build(hero, level)
	each(a, function(p)
		p.Parent = parent
	end)
	return function(t, size)
		if size <= 0.02 then
			hide(a)
		else
			a.shown = true
			draw(a, floor, radius * size, t)
		end
	end
end

------------------------------------------------------------------ inside a scene
-- The great ending of an awakened R, at the place it hits. `cf`: the ground there.
local finish: { [string]: (CFrame, Style) -> () } = {}
local function flameUp(cf: CFrame, w: number, h: number, color: Color3, t: number)
	local p = mesh("FX_Flame", cf, V(w, 0.2, w), color, 0)
	p.CFrame += V(0, 0.4, 0)
	FX.Tween(p, t * 0.35, { Size = FLAME * V(w, h, w), CFrame = p.CFrame + V(0, h, 0) }, "Back")
	task.delay(t * 0.55, function()
		FX.Fade(p, t * 0.45, { Size = FLAME * V(0.05, h * 1.2, 0.05), Transparency = 0 }, "Quad", "In")
	end)
end
local function around(cf: CFrame, n: number, r: number, fn: (CFrame, number) -> ())
	for i = 1, n do
		fn(cf * CFrame.Angles(0, i / n * math.pi * 2, 0) * CFrame.new(0, 0, -r), i)
	end
end
function finish.pyre(cf, s) -- a crown of fire
	around(cf, 9, 10, function(at, i)
		task.delay(i * 0.025, flameUp, at, 1.5, i % 2 == 0 and 5.5 or 8, i % 3 == 0 and s.core or s.main, 0.95)
	end)
end
function finish.sun(cf, s) -- fire bent into a corona
	around(cf, 12, 9, function(at, i)
		flameUp(at * CFrame.Angles(-0.75, 0, 0), 1.4, i % 2 == 0 and 4 or 6.5, i % 2 == 0 and s.core or s.main, 0.95)
	end)
end
function finish.blackflash(cf, s) -- black and crimson bolts out of the point of the blow
	local heart = (cf * CFrame.new(0, 7, 0)).Position
	around(cf, 10, 17, function(at, i)
		bolt(heart, at.Position + V(0, rng:NextNumber(1, 18), 0), i % 2 == 0 and s.core or s.main, 0.7, i % 2 == 0 and 0.55 or 0.8)
	end)
end
function finish.gale(cf, s) -- the wind of the fist, stacked
	for i = 0, 5 do
		task.delay(i * 0.05, function()
			ring(cf * CFrame.new(0, 1 + i * 3, 0), 2, 15 - i * 1.6, i % 2 == 0 and s.main or s.core, 0.7)
		end)
	end
	around(cf, 6, 9, function(at, i)
		bolt(at.Position, at.Position + V(0, 15, 0), i % 2 == 0 and s.core or s.main, 0.7, 0.5)
	end)
end
function finish.warp(cf, s) -- space falls in, and out again
	local mid = facing((cf * CFrame.new(0, 9, 0)).Position, 5)
	for i = 0, 4 do
		ring(mid * CFrame.new(0, i * 0.2, 0), 15 - i * 2, 0.4, i % 2 == 0 and s.main or s.core, 0.3 + i * 0.04)
		task.delay(0.3 + i * 0.06, function()
			ring(mid * CFrame.new(0, i * 0.2, 0), 0.6, 17 - i * 2.4, i % 2 == 0 and s.core or s.main, 0.55)
		end)
	end
end
function finish.oath(cf, s) -- the rings of the vow rise, blades of light stand in a circle
	around(cf, 10, 11, function(at, i)
		if i % 2 == 0 then
			local b = box(at * CFrame.new(0, 16, 0), V(0.9, 9, 0.35), s.core)
			FX.Tween(b, 0.18, { CFrame = at * CFrame.new(0, 4.4, 0) }, "Quad", "In")
			task.delay(0.6, function()
				FX.Fade(b, 0.35, { Size = V(0.05, 10, 0.05), Transparency = 0 }, "Quad", "In")
			end)
		else
			local m = mesh("FX_Ring", at * CFrame.new(0, 1.5, 0) * CFrame.Angles(math.pi / 2, 0, 0), V(1.7, 3, 1.7), s.main, 0)
			FX.Fade(m, 0.95, { CFrame = m.CFrame + V(0, 13, 0) }, "Quad")
		end
	end)
end

-- Called right before SkillShow.Play, with what the scene is called with: draws beside it until it ends. It only ever
-- looks at the clock and the hero's pose, so the scene keeps its length and its cuts.
function AwakeningFX.Scene(data: any, rig: any)
	local s = styleOf(data.AwakenHero, data.Awaken)
	if not s or data.Fusion then
		return
	end
	local tier = s.tier
	local grand = tier.Awake and data.SkillKey == "R" and not data.Mimic
	local t0 = os.clock() - (data.Elapsed or 0)
	local hitAt: number = data.HitAt or data.Duration or 1
	task.spawn(function()
		RunService.RenderStepped:Wait()
		local aura = build(data.AwakenHero, data.Awaken)
		local punched, landed, pulse = false, false, 0
		while SkillShow.Active and not data.Stop do
			local t = os.clock() - t0
			local size = rig.pose.scale / 0.77
			local feet = rig.pose.cf.Position - V(0, size, 0)
			draw(aura, feet, size, t)
			if grand and t > hitAt - 0.9 and t < hitAt - 0.1 and t > pulse then -- the power runs together before the blow
				pulse = t + 0.13
				ring(feet + V(0, 0.4, 0), size * 5, size * 0.6, pulse * 100 % 2 < 1 and s.main or s.core, 0.3)
			end
			if tier.Sharp and not punched and t >= hitAt - 0.03 then
				punched = true
				FX.ImpactFrame(s.main, tier.Sharp)
			end
			if not landed and t >= hitAt + 0.02 and not CameraRig.Held() then
				landed = true
				local boss: Vector3 = data.BossPosition
				local from: Vector3 = data.BallPosition
				local spot = V(data.AimPosition.X, FLOOR, data.AimPosition.Z)
				burst(facing(V(boss.X, FLOOR + 10, boss.Z), 6), data.SkillKey == "R" and 15 or 11, s)
				burst(CFrame.new(from.X, feet.Y + 0.35, from.Z), size * 2.2, s)
				if tier.Sharp then
					FX.Shake(0.8 + tier.Sharp)
				end
				if tier.Ghosts then
					FX.SpeedLines(0.3 + (grand and 0.35 or 0), s.core)
				end
				if grand then
					finish[s.finish](CFrame.new(spot), s)
					FX.Sound("blastBig", 0.8, 1.1)
					task.delay(0.22, function()
						if SkillShow.Active then
							burst(facing(V(boss.X, FLOOR + 10, boss.Z), 7), 20, s)
						end
					end)
				end
			end
			RunService.RenderStepped:Wait()
		end
		scrap(aura)
	end)
end

'''+x.t[j:]
# landing layers in play
x.r('''	for kind, radius in { sworddomain = 24''','''	-- every landing of an awakened hero's skill. Not each of a storm of them: the eye takes about eight a second
	local nextAt = 0
	local function layer(at: Vector3, r: number, s: Style, flat: boolean)
		if os.clock() >= nextAt then
			nextAt = os.clock() + 0.12
			burst(flat and CFrame.new(at.X, FLOOR + 0.42, at.Z) or facing(at, 3), r, s)
		end
	end
	for kind, plain in table.clone(powers) do
		if not kinds[kind] then
			powers[kind] = function(at: Vector3, color: Color3, d: any)
				local s = d and d.Awaken and styleOf(d.AwakenHero, d.Awaken)
				if s and s.tier.Awake and not d.Mimic and kind ~= "sworddomain" and kind ~= "guardian" then
					d = table.clone(d)
					d.Color, color = s.main, s.main
				end
				plain(at, color, d)
				if s and typeof(at) == "Vector3" and not (d.Launch and SkillShow.Active) then
					layer(typeof(d.To) == "Vector3" and d.To or at, math.clamp(d.Radius or 5, 4, 9), s, true)
				end
			end
		end
	end
	local world = (FX :: any).World
	for _, kind in world and { "SkillLaunch", "SkillStrike", "TeamCast" } or {} do
		local plain = world[kind]
		world[kind] = function(d: any, at: Vector3)
			local s = styleOf(d.AwakenHero, d.Awaken)
			if not s then
				plain(d, at)
				return
			end
			if s.tier.Awake then
				d = table.clone(d)
				d.Color = s.main
			end
			local hit = kind == "SkillStrike"
			if hit and s.tier.Sharp then
				FX.ImpactFrame(s.main, s.tier.Sharp) -- the one inside has to wait its turn
			end
			plain(d, at)
			if hit then
				burst(facing(at + V(0, 2, 0), 2), 9, s)
				if s.tier.Sharp then
					FX.Shake(2 + 0.6 * s.tier.Sharp)
				end
			else
				burst(CFrame.new(at.X, FLOOR + 0.42, at.Z), 5, s)
			end
		end
	end
	for kind, radius in { sworddomain = 24''')
x.r('	while not (FX :: any).Powers and os.clock()','	while not ((FX :: any).Powers and (FX :: any).World) and os.clock()')
x.w()
