--!strict
-- The emblem inside each round skill button, drawn from plain frames: flat cel colours over a dark ink silhouette, so
-- it reads at 50 pixels. Grey while the skill cannot be used. An uploaded picture may replace one, see Images.
local SkillArt = {}

SkillArt.Images = {} :: { [string]: string } -- skillId -> "rbxassetid://..."

-- Which emblem a skill wears. What is not listed goes by the words in its id, see emblemOf.
local EXACT: { [string]: string } = {
	Dash = "dash",
	TeamSync = "star",
	PositionSwap = "swap",
	PiercingZone = "room",
	LevitatingSlashZone = "sever",
	ToweringTornado = "tornado",
	TailwindRescue = "shield",
	GaleArrowDive = "arrow",
	ThreeSectionStaff = "staff",
	SoulCleavingBlade = "slash",
	RicochetBladeDance = "slash3",
	BandanaDashSlash = "slash3",
	SwordTornado = "tornado",
	NineSwordFist = "slash3",
	Mimic = "ring",
	MimicCopy = "ring",
	SwordDomain = "domain",
	RingVowBeam = "beam",
	GuardianSpiritRampage = "beam",
	BlazingHeelCrush = "flame",
	TimberSerpent = "slash3",
	CrimsonBurst = "flame",
	VioletErasure = "beam",
	StunGrenade = "flame",
	CrossChopAirburst = "slash3",
	CableHookLaunch = "arrow",
	SwiftStep = "dash",
	DanceOfLight = "slash3",
	CrimsonPowerSurge = "flame",
	KingsPressure = "shadow",
	SkySplittingDiagonal = "slash",
	PiercingFingerShot = "arrow",
	FrozenMoment = "ring",
	PhantomBarrage = "fist",
	PlantedEnergyMine = "orb",
	AbsoluteZeroField = "ice",
}
local WORDS: { { any } } = { -- the first row with a word that is in the id wins
	{ "tornado", "tornado", "cyclone", "spin", "whirl", "vortex" },
	{ "shield", "shield", "rescue", "guard", "barrier", "harden", "crystal", "domain", "room" },
	{ "arrow", "arrow", "snipe", "spear", "lance", "pierce", "dive" },
	{ "lightning", "lightning", "thunder", "bolt", "spark", "volt", "flash" },
	{ "flame", "flame", "fire", "blaze", "burn", "sun", "heat", "blast", "explod", "nova" },
	{ "ice", "ice", "frost", "snow", "freeze", "blizzard" },
	{ "beam", "beam", "cannon", "laser", "ray", "hollow", "purple", "wave" },
	{ "knife", "knife", "knives", "dagger", "fang", "claw" },
	{ "orb", "meteor", "orb", "sphere", "rasen", "wish", "moon", "gravity", "pull", "blue", "red" },
	{ "fist", "fist", "punch", "smash", "kick", "giant", "titan", "roller", "coloss" },
	{ "shadow", "shadow", "dark", "curse", "shrine", "eclipse", "clone" },
	{ "ring", "swap", "warp", "blink", "teleport", "time" },
	{ "slash", "slash", "blade", "sword", "cut", "cleave", "water", "crescent" },
}
local function emblemOf(skillId: string): string
	if EXACT[skillId] then
		return EXACT[skillId]
	end
	local s = string.lower(skillId)
	for _, row in WORDS do
		for i = 2, #row do
			if s:find(row[i], 1, true) then
				return row[1]
			end
		end
	end
	return "orb"
end

local INK, WHITE = Color3.fromRGB(20, 12, 28), Color3.fromRGB(246, 250, 255)
local CYAN, MINT = Color3.fromHex("5FE3F2"), Color3.fromHex("5CF0B0")
local LINE = 0.055 -- how far the ink stands out all round, as a share of the emblem

local function frame(parent: Instance, x: number, y: number, w: number, h: number, turn: number, round: number, color: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(x, y), UDim2.fromScale(w, h)
	f.Rotation, f.BackgroundColor3, f.BorderSizePixel, f.ZIndex = turn, color, 0, z
	if round > 0 then
		local c = Instance.new("UICorner")
		c.CornerRadius, c.Parent = UDim.new(round, 0), f
	end
	f.Parent = parent
	return f
end

type Pen = {
	bar: (x: number, y: number, w: number, h: number, turn: number, round: number, color: Color3, z: number?) -> (),
	line: (x0: number, y0: number, x1: number, y1: number, w: number, color: Color3, z: number?) -> (),
	arc: (x: number, y: number, r: number, from: number, to: number, w0: number, w1: number, color: Color3, z: number?, flat: number?) -> (),
	hoop: (x: number, y: number, size: number, w: number, color: Color3, z: number?) -> (),
	light: (x: number, y: number, w: number, h: number, turn: number, round: number, color: Color3, z: number?) -> (),
	tip: (x: number, y: number, size: number, way: number, color: Color3, z: number?) -> (),
}
-- Every stroke leaves a wider one in ink below all of them; together those are the outline.
local function penOn(o: Instance): Pen
	local pen = {} :: any
	function pen.light(x, y, w, h, turn, round, color, z) -- no ink: gloss and marks on top of a shape
		frame(o, x, y, w, h, turn, round, color, z or 6)
	end
	function pen.bar(x, y, w, h, turn, round, color, z)
		frame(o, x, y, w + LINE * 2, h + LINE * 2, turn, round, INK, 1)
		frame(o, x, y, w, h, turn, round, color, z or 3)
	end
	function pen.line(x0, y0, x1, y1, w, color, z)
		local dx, dy = x1 - x0, y1 - y0
		pen.bar((x0 + x1) / 2, (y0 + y1) / 2, math.sqrt(dx * dx + dy * dy) + w * 0.6, w, math.deg(math.atan2(dy, dx)), 0.5, color, z)
	end
	-- degrees, clockwise from the right; its width runs from w0 to w1; `flat` squeezes it from top to bottom
	function pen.arc(x, y, r, from, to, w0, w1, color, z, flat)
		local n = math.max(3, math.ceil(math.abs(to - from) / 24))
		local function at(i: number): (number, number)
			local a = math.rad(from + (to - from) * i / n)
			return x + math.cos(a) * r, y + math.sin(a) * r * (flat or 1)
		end
		for i = 1, n do
			local x0, y0 = at(i - 1)
			local x1, y1 = at(i)
			pen.line(x0, y0, x1, y1, w0 + (w1 - w0) * (i - 0.5) / n, color, z)
		end
	end
	function pen.hoop(x, y, size, w, color, z)
		pen.arc(x, y, size / 2, 0, 360, w, w, color, z)
	end
	-- an arrowhead at (x, y) pointing `way`
	function pen.tip(x, y, size, way, color, z)
		for _, side in { 140, -140 } do
			local a = math.rad(way + side)
			pen.line(x, y, x + math.cos(a) * size, y + math.sin(a) * size, size * 0.36, color, z)
		end
	end
	return pen
end

local draw: { [string]: (Pen, Color3, Color3, Color3, Color3, Color3) -> () } = {} -- pen, light, main, dark, core, and a second colour

function draw.swap(p, hi, _, _, core) -- two arrows chasing each other round a spark
	local ready = core == WHITE
	local cyan, mint = ready and CYAN or core, ready and MINT or hi
	p.arc(0.5, 0.5, 0.36, 196, 312, 0.05, 0.13, cyan, 3)
	p.tip(0.89, 0.4, 0.27, 56, cyan, 4)
	p.line(0.74, 0.26, 0.83, 0.33, 0.13, cyan, 4)
	p.arc(0.5, 0.5, 0.36, 16, 132, 0.05, 0.13, mint, 3)
	p.tip(0.11, 0.6, 0.27, 236, mint, 4)
	p.line(0.26, 0.74, 0.17, 0.67, 0.13, mint, 4)
	p.bar(0.5, 0.5, 0.42, 0.06, 0, 0.5, core, 5)
	p.bar(0.5, 0.5, 0.06, 0.42, 0, 0.5, core, 5)
	p.bar(0.5, 0.5, 0.18, 0.18, 45, 0.15, core, 6)
	p.light(0.5, 0.5, 0.09, 0.09, 45, 0.15, cyan, 7)
end

function draw.room(p, hi, main, dark, core, second) -- a dome with its grid, and the cross that heals inside
	p.light(0.5, 0.5, 0.82, 0.74, 0, 0.5, dark, 2)
	p.light(0.42, 0.4, 0.5, 0.42, -30, 0.5, main:Lerp(dark, 0.45), 3)
	p.arc(0.5, 0.76, 0.41, 180, 360, 0.07, 0.07, hi, 5, 1.6)
	p.arc(0.5, 0.76, 0.17, 180, 360, 0.025, 0.025, main, 4, 3.7)
	p.light(0.5, 0.4, 0.64, 0.028, 0, 0, main, 4)
	p.light(0.5, 0.58, 0.76, 0.028, 0, 0, main, 4)
	p.arc(0.5, 0.78, 0.42, 0, 360, 0.055, 0.055, hi, 6, 0.24)
	p.bar(0.5, 0.52, 0.36, 0.13, 0, 0.2, second, 7)
	p.bar(0.5, 0.52, 0.13, 0.36, 0, 0.2, second, 8)
	p.light(0.5, 0.52, 0.34, 0.12, 0, 0.2, second, 9)
	p.light(0.47, 0.42, 0.04, 0.11, 0, 0.5, core, 10)
	p.light(0.27, 0.3, 0.17, 0.055, -56, 0.5, core, 8)
end

function draw.sever(p, hi, main, dark, core, second) -- one stroke, and the dome slides apart in two halves
	for _, s in { -1, 1 } do
		local x, y = 0.5 + s * 0.1, 0.5 + s * 0.1
		p.bar(x, y, 0.62, 0.62, 0, 0.5, s < 0 and main or dark, 2)
		p.light(x - 0.03, y - 0.03, 0.5, 0.5, 0, 0.5, s < 0 and hi or main, 3)
		p.arc(x, y, 0.19, s < 0 and 135 or -45, s < 0 and 315 or 135, 0.03, 0.03, dark, 4) -- what is left of its grid
	end
	p.light(0.27, 0.24, 0.16, 0.06, -45, 0.5, core, 5)
	p.light(0.5, 0.5, 1.02, 0.25, -45, 0.2, INK, 6) -- the gap
	p.light(0.44, 0.56, 0.62, 0.05, -45, 0.5, second, 7)
	p.light(0.56, 0.44, 0.62, 0.05, -45, 0.5, second, 7)
	p.line(0.03, 0.97, 0.97, 0.03, 0.05, core, 8)
	p.light(0.5, 0.5, 0.86, 0.12, -45, 0.5, core, 8)
	for _, q in { { 0.73, 0.1, 0.62, 0.02 }, { 0.92, 0.3, 1, 0.42 }, { 0.27, 0.9, 0.38, 0.98 }, { 0.08, 0.7, 0, 0.58 } } do
		p.line(q[1], q[2], q[3], q[4], 0.045, core, 7)
	end
end

function draw.dash(p, hi, main, _, core)
	for i, x in { 0.34, 0.6 } do
		local c = i == 2 and core or hi
		p.line(x - 0.12, 0.22, x + 0.14, 0.5, 0.13, c, 2 + i)
		p.line(x + 0.14, 0.5, x - 0.12, 0.78, 0.13, i == 2 and hi or main, 2 + i)
	end
	p.line(0.04, 0.5, 0.24, 0.5, 0.06, main, 2)
end

function draw.star(p, hi, main, _, core)
	for _, turn in { 45, -45 } do
		p.bar(0.5, 0.5, 0.62, 0.13, turn, 0.5, main, 2)
	end
	for _, turn in { 0, 90 } do
		p.bar(0.5, 0.5, 0.9, 0.12, turn, 0.5, hi, 3)
		p.light(0.5, 0.5, 0.5, 0.2, turn, 0.5, hi, 4)
	end
	p.light(0.5, 0.5, 0.26, 0.26, 45, 0.2, core, 6)
end

function draw.tornado(p, hi, main, dark, core)
	for i, b in { { 0.5, 0.2, 0.42 }, { 0.53, 0.38, 0.32 }, { 0.47, 0.56, 0.23 }, { 0.52, 0.72, 0.15 }, { 0.49, 0.86, 0.07 } } do
		local c = i == 1 and core or i == 2 and hi or i < 5 and main or dark
		p.arc(b[1], b[2], b[3], 200, -20, 0.05, 0.11, c, 8 - i, 0.26)
	end
	p.arc(0.5, 0.2, 0.42, 200, 340, 0.04, 0.04, hi, 2, 0.26)
	p.light(0.36, 0.42, 0.14, 0.03, 12, 0.5, WHITE:Lerp(core, 0.5), 9)
end

function draw.shield(p, hi, main, dark, core)
	p.bar(0.5, 0.36, 0.64, 0.44, 0, 0.18, main, 2)
	p.bar(0.5, 0.56, 0.45, 0.45, 45, 0.2, main, 2)
	p.light(0.66, 0.38, 0.27, 0.42, 0, 0.12, dark, 3) -- its far side lies in shade
	p.light(0.5, 0.17, 0.62, 0.06, 0, 0.4, hi, 4)
	p.bar(0.5, 0.46, 0.27, 0.27, 45, 0.18, core, 5)
	p.light(0.5, 0.46, 0.14, 0.14, 45, 0.2, hi, 6)
	p.light(0.27, 0.36, 0.05, 0.24, 0, 0.5, core, 6)
end

function draw.arrow(p, hi, main, _, core)
	p.arc(0.4, 0.6, 0.42, -128, 38, 0.04, 0.1, main, 2) -- the bow
	p.line(0.12, 0.88, 0.8, 0.2, 0.09, core, 4)
	p.tip(0.9, 0.1, 0.3, -45, hi, 5)
	p.line(0.12, 0.88, 0.1, 0.68, 0.06, hi, 3)
	p.line(0.12, 0.88, 0.32, 0.9, 0.06, hi, 3)
end

-- a cut: thin at both ends, a white edge with colour behind it
local function cut(p: Pen, x: number, y: number, long: number, wide: number, edge: Color3, tail: Color3, z: number)
	local d = long * 0.35
	p.line(x - d, y + d, x + d, y - d, wide * 0.5, tail, z)
	p.line(x - d * 0.62, y + d * 0.62, x + d * 0.62, y - d * 0.62, wide, tail, z)
	p.light(x - wide * 0.14, y - wide * 0.14, long * 0.78, wide * 0.42, -45, 0.5, edge, z + 1)
end
function draw.slash3(p, hi, main, _, core)
	cut(p, 0.28, 0.4, 0.68, 0.13, core, main, 2)
	cut(p, 0.72, 0.6, 0.68, 0.13, core, main, 2)
	cut(p, 0.5, 0.5, 1.12, 0.17, core, hi, 4)
end
function draw.slash(p, hi, main, dark, core)
	p.arc(0.34, 0.34, 0.5, -32, 122, 0.04, 0.04, dark, 2)
	p.arc(0.36, 0.36, 0.42, -28, 45, 0.04, 0.2, main, 3) -- a crescent, thickest in the middle
	p.arc(0.36, 0.36, 0.42, 118, 45, 0.04, 0.2, main, 3)
	p.arc(0.38, 0.38, 0.44, -14, 104, 0.05, 0.05, core, 5)
	p.line(0.14, 0.14, 0.42, 0.42, 0.05, hi, 4)
end

function draw.staff(p, hi, main, _, core)
	p.line(0.08, 0.78, 0.32, 0.68, 0.12, main, 3)
	p.line(0.38, 0.62, 0.6, 0.4, 0.12, hi, 4)
	p.line(0.68, 0.34, 0.92, 0.24, 0.12, main, 3)
	p.hoop(0.35, 0.65, 0.09, 0.05, core, 5)
	p.hoop(0.64, 0.37, 0.09, 0.05, core, 5)
	for i = 0, 2 do
		local a = math.rad(-95 + i * 42)
		p.line(0.78 + math.cos(a) * 0.17, 0.32 + math.sin(a) * 0.17, 0.78 + math.cos(a) * 0.29, 0.32 + math.sin(a) * 0.29, 0.05, core, 5)
	end
end

function draw.lightning(p, hi, main, _, core)
	p.line(0.64, 0.06, 0.34, 0.5, 0.17, hi, 3)
	p.line(0.3, 0.5, 0.7, 0.46, 0.13, hi, 4)
	p.line(0.66, 0.48, 0.34, 0.94, 0.14, main, 3)
	p.light(0.46, 0.28, 0.4, 0.05, -56, 0.5, core, 6)
	p.light(0.53, 0.66, 0.32, 0.045, -56, 0.5, core, 6)
	p.line(0.14, 0.3, 0.22, 0.42, 0.045, main, 2)
	p.line(0.82, 0.66, 0.9, 0.78, 0.045, main, 2)
end

function draw.flame(p, hi, main, dark, core, second)
	p.bar(0.5, 0.64, 0.6, 0.56, 0, 0.5, dark, 2)
	p.line(0.26, 0.62, 0.2, 0.3, 0.16, dark, 2) -- three tongues
	p.line(0.76, 0.62, 0.82, 0.36, 0.14, dark, 2)
	p.line(0.52, 0.5, 0.56, 0.1, 0.22, main, 3)
	p.light(0.5, 0.64, 0.5, 0.48, 0, 0.5, main, 4)
	p.light(0.5, 0.68, 0.34, 0.36, 0, 0.5, second, 5)
	p.light(0.52, 0.5, 0.2, 0.2, 45, 0.15, second, 5)
	p.light(0.5, 0.76, 0.17, 0.19, 0, 0.5, core, 6)
	p.light(0.5, 0.2, 0.05, 0.16, 8, 0.5, hi, 6)
end

function draw.ice(p, hi, main, _, core)
	for i = 0, 5 do
		local a = math.rad(i * 60 - 90)
		local x, y = math.cos(a), math.sin(a)
		p.line(0.5, 0.5, 0.5 + x * 0.42, 0.5 + y * 0.42, 0.075, i % 2 == 0 and core or hi, 4)
		for _, s in { 50, -50 } do
			local b = a + math.rad(s)
			p.line(0.5 + x * 0.25, 0.5 + y * 0.25, 0.5 + x * 0.25 + math.cos(b) * 0.13, 0.5 + y * 0.25 + math.sin(b) * 0.13, 0.05, main, 3)
		end
	end
	p.bar(0.5, 0.5, 0.2, 0.2, 45, 0.15, core, 6)
end

function draw.beam(p, hi, main, _, core)
	p.line(0.3, 0.5, 0.96, 0.5, 0.32, main, 2)
	p.light(0.66, 0.5, 0.7, 0.2, 0, 0.3, hi, 4)
	p.light(0.66, 0.5, 0.72, 0.08, 0, 0.5, core, 5)
	p.arc(0.27, 0.5, 0.25, 0, 360, 0.07, 0.07, hi, 6)
	p.light(0.27, 0.5, 0.32, 0.32, 0, 0.5, core, 6)
	p.line(0.5, 0.18, 0.8, 0.1, 0.045, main, 2)
	p.line(0.5, 0.82, 0.8, 0.9, 0.045, main, 2)
end

function draw.knife(p, hi, main, dark, core)
	for i, a in { -122, -58, -90 } do
		local r = math.rad(a)
		local x, y = math.cos(r), math.sin(r)
		local c = i == 3 and core or hi
		p.line(0.5 + x * 0.2, 0.86 + y * 0.2, 0.5 + x * 0.72, 0.86 + y * 0.72, 0.12, c, 2 + i)
		p.line(0.5 + x * 0.6, 0.86 + y * 0.6, 0.5 + x * 0.8, 0.86 + y * 0.8, 0.06, c, 2 + i)
		p.line(0.5 + x * 0.02, 0.86 + y * 0.02, 0.5 + x * 0.16, 0.86 + y * 0.16, 0.09, dark, 2 + i)
		p.line(0.5 + x * 0.2 - y * 0.1, 0.86 + y * 0.2 + x * 0.1, 0.5 + x * 0.2 + y * 0.1, 0.86 + y * 0.2 - x * 0.1, 0.06, main, 3 + i)
	end
end

function draw.fist(p, hi, main, dark, core) -- coming straight at you
	for i = 0, 4 do -- the blow
		local a = math.rad(-170 + i * 40)
		p.line(0.5 + math.cos(a) * 0.42, 0.52 + math.sin(a) * 0.42, 0.5 + math.cos(a) * 0.5, 0.52 + math.sin(a) * 0.5, 0.06, core, 2)
	end
	p.bar(0.52, 0.84, 0.34, 0.22, 0, 0.2, dark, 2) -- wrist
	p.bar(0.5, 0.52, 0.64, 0.5, 0, 0.3, main, 3)
	for i = 0, 3 do
		p.light(0.265 + i * 0.157, 0.42, 0.135, 0.32, 0, 0.4, hi, 5)
		p.light(0.265 + i * 0.157, 0.33, 0.08, 0.07, 0, 0.5, core, 6)
		if i > 0 then
			p.light(0.186 + i * 0.157, 0.42, 0.03, 0.32, 0, 0, INK, 6)
		end
	end
	p.light(0.44, 0.65, 0.48, 0.19, -8, 0.5, INK, 7)
	p.light(0.43, 0.65, 0.4, 0.12, -8, 0.5, hi, 8) -- thumb
end

function draw.domain(p, hi, main, dark, core)
	p.arc(0.5, 0.78, 0.44, 0, 360, 0.06, 0.06, main, 2, 0.34)
	for i, x in { 0.22, 0.78, 0.5 } do
		local y = i == 3 and 0.1 or 0.24
		p.line(x, y + 0.06, x, 0.74, 0.1, i == 3 and core or hi, 2 + i)
		p.light(x + 0.022, 0.5, 0.03, 0.4, 0, 0.5, main, 3 + i)
		p.line(x - 0.1, y + 0.16, x + 0.1, y + 0.16, 0.06, dark, 4 + i)
		p.line(x, y, x, y + 0.1, 0.06, dark, 4 + i)
	end
end

function draw.ring(p, hi, main, _, core)
	p.arc(0.38, 0.42, 0.26, 0, 360, 0.09, 0.09, main, 2)
	p.arc(0.62, 0.58, 0.26, 0, 360, 0.09, 0.09, hi, 3)
	p.arc(0.38, 0.42, 0.26, -30, 50, 0.09, 0.09, main, 4) -- and over it here: linked
	p.arc(0.38, 0.42, 0.27, 190, 250, 0.035, 0.035, core, 6)
	p.bar(0.8, 0.2, 0.22, 0.05, 0, 0.5, core, 6)
	p.bar(0.8, 0.2, 0.05, 0.22, 0, 0.5, core, 6)
end

function draw.shadow(p, hi, main, dark, core)
	p.bar(0.5, 0.5, 0.74, 0.74, 0, 0.5, hi, 2)
	p.light(0.56, 0.52, 0.66, 0.66, 0, 0.5, dark, 3) -- all that is left of the light is a sickle
	p.line(0.2, 0.7, 0.12, 0.9, 0.1, main, 2)
	p.line(0.5, 0.82, 0.5, 0.96, 0.1, main, 2)
	p.line(0.8, 0.7, 0.88, 0.9, 0.1, main, 2)
	p.bar(0.42, 0.5, 0.19, 0.08, 20, 0.4, core, 6)
	p.bar(0.7, 0.5, 0.19, 0.08, -20, 0.4, core, 6)
end

function draw.orb(p, hi, main, dark, core)
	p.arc(0.5, 0.5, 0.45, -35, 145, 0.04, 0.06, hi, 6, 0.34) -- the ring passes in front below, behind above
	p.arc(0.5, 0.5, 0.45, 145, 325, 0.06, 0.04, main, 1, 0.34)
	p.bar(0.5, 0.5, 0.56, 0.56, 0, 0.5, dark, 3)
	p.light(0.47, 0.46, 0.46, 0.46, 0, 0.5, main, 4)
	p.light(0.42, 0.4, 0.27, 0.27, 0, 0.5, hi, 5)
	p.light(0.38, 0.35, 0.12, 0.09, -35, 0.5, core, 7)
	p.bar(0.84, 0.24, 0.09, 0.09, 45, 0.15, core, 6)
end

-- the two or three colours a cel painter would use for `accent`
local SECOND: { [string]: Color3 } = { room = MINT, sever = Color3.fromHex("B99BFF"), flame = Color3.fromHex("FFD75A") }
local BASE: { [string]: Color3 } = { room = CYAN, sever = CYAN } -- his theatre is cyan on the road too, see SurgeonDome

-- Builds (or rebuilds) the emblem inside `holder`.
function SkillArt.Draw(holder: Frame, skillId: string, accent: Color3, ready: boolean)
	holder:ClearAllChildren()
	local img = SkillArt.Images[skillId]
	if img and img ~= "" then
		local il = Instance.new("ImageLabel")
		il.BackgroundTransparency, il.Size, il.AnchorPoint, il.Position = 1, UDim2.fromScale(0.84, 0.84), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
		il.Image, il.ImageColor3, il.ScaleType, il.ZIndex = img, ready and WHITE or Color3.fromRGB(108, 112, 122), Enum.ScaleType.Fit, 3
		il.Parent = holder
		return
	end
	local kind = emblemOf(skillId)
	local pen = penOn(holder)
	if not ready then
		local g = Color3.fromRGB
		draw[kind](pen, g(168, 173, 184), g(124, 128, 140), g(78, 81, 92), g(204, 208, 216), g(168, 173, 184))
		return
	end
	local main = BASE[kind] or accent
	local _, _, v = main:ToHSV()
	if v < 0.62 then -- a dark accent would drown in the ink
		main = main:Lerp(WHITE, 0.32)
	end
	draw[kind](pen, main:Lerp(WHITE, 0.5), main, main:Lerp(INK, 0.45), WHITE, SECOND[kind] or main:Lerp(WHITE, 0.5))
end

return SkillArt
