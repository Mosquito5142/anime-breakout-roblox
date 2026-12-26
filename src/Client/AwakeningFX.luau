--!strict
-- What an awakened hero looks like, A1 to A6: the aura and the trail of the ball, the extra layers on every skill that
-- lands (in play and in its scene), and the marks of the A6 skills on the street.
-- Two tables say all of it: TIERS, what a level adds, and LOOKS, how that is drawn for one hero. A hero of a later wave
-- needs one line in LOOKS (without it: his own colours and sparks).
-- Everything is drawn on top of what is already there: no scene is changed or gets longer. Matte cel colours, never Neon.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Awakening = require(Shared:WaitForChild("Awakening"))
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local FX = require(script.Parent:WaitForChild("FX"))
local MateGrey = require(script.Parent:WaitForChild("MateGrey"))
local SkillShow = require(script.Parent:WaitForChild("SkillShow"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local AwakeningFX = {}

local V, WHITE = Vector3.new, Color3.new(1, 1, 1)
local MATTE = Enum.Material.SmoothPlastic
local FLOOR = GameConfig.ARENA_ORIGIN.Y
local AWAY = CFrame.new(0, -90, 0)
local rng = Random.new()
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
-- Sign: what only this hero carries at A6, see `signs`. Keep: his effects are drawn by their own colours, never dyed.
export type Look = { Shape: string, Main: Color3?, Core: Color3?, Finish: string, Sign: string?, Keep: boolean? }
AwakeningFX.Looks = {
	FlameChef = { Shape = "flame", Main = Color3.fromHex("2FD6B4"), Core = Color3.fromHex("E8FFF8"), Finish = "pyre" },
	PinkBrawler = { Shape = "spark", Main = Color3.fromHex("F0567E"), Core = Color3.fromHex("FFE3EA"), Finish = "blackflash" },
	BlazingBrother = { Shape = "flame", Main = Color3.fromHex("FF9A2E"), Core = Color3.fromHex("FFF0C2"), Finish = "sun" },
	GreenHeir = { Shape = "spark", Main = Color3.fromHex("46C985"), Core = Color3.fromHex("E9FFF1"), Finish = "gale" },
	MaskedNinja = { Shape = "spark", Main = Color3.fromHex("6FC4F2"), Core = Color3.fromHex("F2FBFF"), Finish = "warp" },
	HauntedSwordsman = { Shape = "spirit", Main = Color3.fromHex("A98BE0"), Core = Color3.fromHex("F0F2FA"), Finish = "oath" },
	RubberCaptain = { Shape = "spark", Main = Color3.fromHex("F2B93B"), Core = Color3.fromHex("FFF6DA"), Finish = "laugh", Sign = "cloud" },
	TriplePirate = { Shape = "spark", Main = Color3.fromHex("3FCB7A"), Core = Color3.fromHex("E6FFEE"), Finish = "nineblades", Sign = "blades" },
	SpottedSurgeon = { Shape = "spirit", Main = Color3.fromHex("9F88E6"), Core = Color3.fromHex("EDE6FF"), Finish = "theatre", Sign = "halo", Keep = true },
	CrimsonCaptain = { Shape = "spark", Main = Color3.fromHex("9E2A2F"), Core = Color3.fromHex("F1EEE6"), Finish = "pressure", Sign = "pressure", Keep = true },
	CrimsonAvenger = { Shape = "flame", Main = Color3.fromHex("8A4FE0"), Core = Color3.fromHex("BFE0FF"), Finish = "blackfire", Sign = "eye", Keep = true },
	FoxRascal = { Shape = "flame", Main = Color3.fromHex("FF7B2E"), Core = Color3.fromHex("FFE3A6"), Finish = "foxes", Sign = "tails" },
	CrimsonMoon = { Shape = "spirit", Main = Color3.fromHex("E0603A"), Core = Color3.fromHex("FFE0B0"), Finish = "bloodmoon", Sign = "moon" },
	BlindfoldMage = { Shape = "spirit", Main = Color3.fromHex("8F5CF2"), Core = Color3.fromHex("D6EBFF"), Finish = "limitless", Sign = "poles", Keep = true },
	ShadowSummoner = { Shape = "spirit", Main = Color3.fromHex("56B58E"), Core = Color3.fromHex("F3E3A0"), Finish = "wheel", Sign = "beast", Keep = true },
	CurseTyrant = { Shape = "spark", Main = Color3.fromHex("EB5562"), Core = Color3.fromHex("FFE2DE"), Finish = "shrine", Sign = "gate" },
	PolearmFighter = { Shape = "spark", Main = Color3.fromHex("C98F78"), Core = Color3.fromHex("F4ECE2"), Finish = "threearms", Sign = "arms", Keep = true },
	BlastHothead = { Shape = "flame", Main = Color3.fromHex("FFAE36"), Core = Color3.fromHex("FFF1C4"), Finish = "barrage", Sign = "smoke" },
	FrostfireProdigy = { Shape = "flame", Main = Color3.fromHex("A2E4F8"), Core = Color3.fromHex("FFBE8C"), Finish = "twopoles", Sign = "halves", Keep = true },
	GoldenChampion = { Shape = "spark", Main = Color3.fromHex("FFD45C"), Core = Color3.fromHex("FFF7D6"), Finish = "smile", Sign = "smile" },
	-- wave 4. Keep: PowerFX knows these heroes by the colours of their skills
	CheckeredBlade = { Shape = "flame", Main = Color3.fromHex("3FA9F5"), Core = Color3.fromHex("DFF3FF"), Finish = "sundance", Sign = "sunwheel", Keep = true },
	SleepyThunder = { Shape = "spark", Main = Color3.fromHex("F29A1F"), Core = Color3.fromHex("FFF1B0"), Finish = "thundergod", Sign = "drums", Keep = true },
	OrangeFighter = { Shape = "spark", Main = Color3.fromHex("F07C1E"), Core = Color3.fromHex("CFF1FF"), Finish = "redgod", Sign = "aura", Keep = true },
	RoyalPrince = { Shape = "spark", Main = Color3.fromHex("FFD23A"), Core = Color3.fromHex("E3CCFF"), Finish = "royal", Sign = "crown", Keep = true },
	AntiMagicBoy = { Shape = "spark", Main = Color3.fromHex("A8323C"), Core = Color3.fromHex("D9CFCB"), Finish = "runebreak", Sign = "runes", Keep = true },
	WindProdigy = { Shape = "spirit", Main = Color3.fromHex("8FCFA0"), Core = Color3.fromHex("EDFBEF"), Finish = "cyclone", Sign = "wisp" },
	StarDelinquent = { Shape = "spark", Main = Color3.fromHex("2F9F98"), Core = Color3.fromHex("D5F2EE"), Finish = "starfall", Sign = "star", Keep = true },
	GoldenNightLord = { Shape = "spark", Main = Color3.fromHex("7A66B4"), Core = Color3.fromHex("EFE6C8"), Finish = "clock", Sign = "knives", Keep = true },
	-- wave 5
	OrangeReaper = { Shape = "spirit", Main = Color3.fromHex("56C8FF"), Core = Color3.fromHex("F07A1E"), Finish = "eclipse", Sign = "crescents", Keep = true },
	SnowMaiden = { Shape = "spirit", Main = Color3.fromHex("A9CDEB"), Core = Color3.fromHex("C9B4EC"), Finish = "snowfall", Sign = "snow", Keep = true },
	SpinningCaptain = { Shape = "spark", Main = Color3.fromHex("7C8BA6"), Core = Color3.fromHex("C24455"), Finish = "bladestorm", Sign = "cables", Keep = true },
	WallBreaker = { Shape = "flame", Main = Color3.fromHex("C9A27E"), Core = Color3.fromHex("F5D64A"), Finish = "wallbreak", Sign = "steam", Keep = true },
	SpikyAngler = { Shape = "spark", Main = Color3.fromHex("FFB02E"), Core = Color3.fromHex("FFF0C0"), Finish = "threehands", Sign = "hands", Keep = true },
	SilverAssassin = { Shape = "spark", Main = Color3.fromHex("BFC7D6"), Core = Color3.fromHex("A87CFF"), Finish = "thunderclaw", Sign = "arcs", Keep = true },
	ShadowSovereign = { Shape = "spirit", Main = Color3.fromHex("5B3FA8"), Core = Color3.fromHex("D9CCFF"), Finish = "throne", Sign = "shade", Keep = true },
	GoldenDancer = { Shape = "spark", Main = Color3.fromHex("E8C98A"), Core = Color3.fromHex("FFFFFF"), Finish = "lightdance", Sign = "glitter", Keep = true },
} :: { [string]: Look }

type Style = { tier: Tier, shape: string, main: Color3, core: Color3, finish: string, sign: string?, keep: boolean? }
-- nil when there is nothing to add
local function styleOf(hero: any, level: any): Style?
	local n = math.clamp(math.floor(tonumber(level) or 0), 0, Awakening.MAX_LEVEL)
	if n < 1 or type(hero) ~= "string" or not Awakening.IsReleased(hero) then
		return nil
	end
	local tier, spec, own = AwakeningFX.Tiers[n], Awakening.Heroes[hero], GameConfig.HeroById[hero]
	local look: Look = AwakeningFX.Looks[hero] or { Shape = spec.Style, Finish = "pyre" }
	return {
		tier = tier, shape = look.Shape, finish = look.Finish, sign = tier.Awake and look.Sign or nil, keep = look.Keep,
		main = tier.Awake and spec.Color or look.Main or own.Color, core = tier.Awake and spec.Core or look.Core or WHITE,
	}
end
AwakeningFX.StyleOf = styleOf
-- โหมดทีม: เอฟเฟกต์ของเพื่อนใช้สีซีดลง (d.Mate มาจาก MateGrey.Cast)
local function dull(s: Style?, mate: any): Style?
	if s and mate then
		s.main, s.core = MateGrey.Tone(s.main), MateGrey.Tone(s.core)
	end
	return s
end
-- What this ball's hero has at its level, for a picture that has to be as large as the skill.
function AwakeningFX.Mods(part: BasePart): { [string]: any }
	return Awakening.GetMods(part:GetAttribute("Hero") or "", part:GetAttribute("Awaken") or 0)
end

------------------------------------------------------------------ strokes

local function base(name: string): Vector3
	return (Kit:WaitForChild(name) :: BasePart).Size
end
-- Flat cel colour: everything of one colour stands in one Model whose Highlight fills it, so it is as bright in the night
-- of the arena as it was picked, without any Neon. The Highlight is only on while something is in there, and it only takes
-- parts with no transparency at all.
local pots: { [string]: Model } = {}
local function paint(p: BasePart, color: Color3)
	local key = color:ToHex()
	local pot = pots[key]
	if not pot or not pot.Parent then
		pot = Instance.new("Model")
		pot.Name = "AwakenPaint"
		local h = Instance.new("Highlight")
		h.FillColor, h.FillTransparency, h.OutlineTransparency = color, 0.12, 1
		h.DepthMode, h.Enabled, h.Parent = Enum.HighlightDepthMode.Occluded, false, pot
		local n = 0
		pot.ChildAdded:Connect(function()
			n += 1
			h.Enabled = n > 0
		end)
		pot.ChildRemoved:Connect(function()
			n -= 1
			h.Enabled = n > 0
		end)
		pot.Parent = FX.Folder
		pots[key] = pot
	end
	p.Parent = pot
end
local function mesh(name: string, cf: CFrame, size: number | Vector3, color: Color3, clear: number?): BasePart
	local p = FX.Mesh(name, cf, size, color, clear)
	p.Material = MATTE
	p:SetAttribute("AwakenFX", true) -- for the checks: none of these may ever be Neon
	paint(p, color)
	return p
end
local function box(cf: CFrame, size: Vector3, color: Color3): Part
	local p = FX.Box(cf, size, color, 0)
	p.Material = MATTE
	p:SetAttribute("AwakenFX", true)
	paint(p, color)
	return p
end
local function orb(at: Vector3, d: number, color: Color3): Part
	local p = FX.Ball(at, d, color, 0, MATTE)
	p:SetAttribute("AwakenFX", true)
	paint(p, color)
	return p
end
local function ring(at: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number, solid: boolean?)
	if solid then -- drawn in flat paint: it does not fade, it is wiped away
		local cf = typeof(at) == "CFrame" and at or CFrame.new(at :: Vector3)
		local q = mesh("FX_Ring", cf * CFrame.Angles(0, rng:NextNumber(0, 6), 0), V(r0, 1, r0), color, 0)
		FX.Fade(q, t, { Size = base("FX_Ring") * V(r1, 1, r1), Transparency = 0 }, "Quart")
		return
	end
	local p = FX.Ring(at, r0, r1, color, t, "FX_Ring")
	p.Material = MATTE
	p:SetAttribute("AwakenFX", true)
end
-- a jagged line of flat strokes
local function bolt(a: Vector3, b: Vector3, color: Color3, t: number, width: number)
	local n = math.clamp(math.floor((b - a).Magnitude / 2.2), 2, 9)
	local from = a
	for i = 1, n do
		local to = a:Lerp(b, i / n)
		if i < n then
			to += V(rng:NextNumber(-1, 1), rng:NextNumber(-0.6, 0.6), rng:NextNumber(-1, 1)) * width * 3
		end
		local s = box(CFrame.lookAt((from + to) / 2, to), V(width, width, (to - from).Magnitude + width * 0.6), color)
		FX.Fade(s, t, { Size = V(0.02, 0.02, s.Size.Z) }, "Quad", "In")
		from = to
	end
end

local RING, FLAME, SLASH = base("FX_Ring"), base("FX_Flame"), base("FX_Slash")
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
			ring(cf * CFrame.new(0, i * 0.12, 0), r * 0.15, r * (1.12 - i * 0.17), i % 2 == 1 and s.main or s.core, i == 1 and 0.26 or 0.3 + i * 0.05, i == 1)
		end)
	end
	if s.tier.Shards > 0 then
		ring(cf, r * 0.2, r * 1.2, INK, 0.42) -- the dark line round a painted blast
		shards(cf, r, s.tier.Shards, s, 0.4)
		FX.Glow(cf * V(0, 4, 0), s.main:Lerp(WHITE, 0.55), r * 1.8, 0.45) -- matte paint needs light to stand out of the night
	end
end

------------------------------------------------------------------ the signs of A6
-- One figure for each hero that only his last awakening wears. `make` builds the parts once, `draw` poses them every
-- frame: `at` stands on the ground under him and looks where he goes, r is his size, t the time.
-- Stage: how much larger it is in a scene, where it stands behind a head as wide as the street.
type Sign = { Stage: number?, make: (Style) -> { BasePart }, draw: ({ BasePart }, CFrame, number, number) -> () }
local signs: { [string]: Sign } = {}
local function deep(s: Style): Color3 -- the one shade between his colour and the ink; one more colour is one more Highlight
	return s.main:Lerp(INK, 0.35)
end
-- Where the lens is, seen from him: in play it hangs above the shields, a scene takes it anywhere.
local PLAY_LENS = V(0, 0, 1)
local lens, staged = PLAY_LENS, false
-- upright, its Y axis to the lens, `back` behind him
local function screen(at: CFrame, up: number, back: number): CFrame
	return CFrame.lookAt(at.Position, at.Position + lens) * CFrame.new(0, up, back) * CFrame.Angles(math.rad(staged and -84 or -58), 0, 0)
end

signs.cloud = { -- a scarf of white cloud that never stops bubbling, gold beneath
	Stage = 1.55,
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 9 do
			list[i] = orb(AWAY.Position, 1, s.core)
			list[9 + i] = orb(AWAY.Position, 1, s.main)
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 1, 9 do
			local a = (i - 5) * 0.52
			local tail = math.abs(i - 5) / 4 -- its two ends stream away behind him
			local p = at * CFrame.Angles(0, a, 0) * CFrame.new(0, r * (1.5 + 0.5 * tail + 0.12 * math.sin(t * 7 + i * 1.9)), r * (1.25 + tail * 0.5))
			local d = r * (0.62 - 0.26 * tail) * (1 + 0.12 * math.sin(t * 9 + i * 2.3))
			list[i].Size, list[i].CFrame = V(d, d, d), p
			list[9 + i].Size, list[9 + i].CFrame = V(d, d, d) * 0.9, p * CFrame.new(0, -d * 0.42, d * 0.12)
		end
	end,
}
signs.blades = { -- three swords made of shadow, a fan behind him
	Stage = 1.6,
	make = function(s)
		local list: { BasePart } = {}
		for _ = 1, 3 do
			table.insert(list, box(AWAY, V(1, 1, 1), s.main))
			table.insert(list, box(AWAY, V(1, 1, 1), s.core))
			table.insert(list, box(AWAY, V(1, 1, 1), deep(s)))
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 1, 3 do
			local k = i - 2
			local sway = math.sin(t * 4 + i * 1.7) * 0.07
			local hilt = at * CFrame.new(k * r * 0.35, r * 0.95, r * 0.9) * CFrame.Angles(0.42 + sway, -k * 0.5, 0) -- Z runs on to the point
			local n = (i - 1) * 3
			list[n + 1].Size, list[n + 1].CFrame = V(r * 0.34, r * 0.07, r * 2), hilt * CFrame.new(0, 0, r * 1.1)
			list[n + 2].Size, list[n + 2].CFrame = V(r * 0.1, r * 0.1, r * 1.9), hilt * CFrame.new(r * 0.12, 0.02, r * 1.05)
			list[n + 3].Size, list[n + 3].CFrame = V(r * 0.62, r * 0.12, r * 0.12), hilt
		end
	end,
}
signs.halo = { -- a surgeon's lamp of a halo, and two green crosses that keep watch
	make = function(s)
		local list: { BasePart } = { mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0) }
		for _ = 1, 4 do
			table.insert(list, box(AWAY, V(1, 1, 1), s.core))
		end
		return list
	end,
	draw = function(list, at, r, t)
		local over = screen(at, r * 2.75 + 0.1 * math.sin(t * 2.4), r * 0.3) * CFrame.Angles(-0.35, 0, 0)
		list[1].Size, list[1].CFrame = RING * V(r * 0.95, 1.5, r * 0.95), over
		list[2].Size, list[2].CFrame = RING * V(r * 0.62, 1.5, r * 0.62), over * CFrame.new(0, 0.06, 0)
		for i = 0, 1 do
			local p = CFrame.new(at.Position) * CFrame.Angles(0, t * 1.5 + i * math.pi, 0) * CFrame.new(0, 0, r * 1.7)
			local face = screen(p, r * (1 + 0.15 * math.sin(t * 3 + i)), 0)
			list[3 + i * 2].Size, list[3 + i * 2].CFrame = V(r * 0.62, r * 0.12, r * 0.2), face
			list[4 + i * 2].Size, list[4 + i * 2].CFrame = V(r * 0.2, r * 0.13, r * 0.62), face
		end
	end,
}
signs.pressure = { -- waves that roll out of him over the street, one after another
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 4 do
			list[i] = mesh("FX_Ring", AWAY, 1, i % 2 == 0 and deep(s) or s.main, 0)
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i, p in list do
			local k = (t * 0.55 + i / 4) % 1
			local w = r * (1.5 + (staged and 1 or 2) * (1 - (1 - k) ^ 2)) -- a low lens would see nothing but the edge of a wide one
			p.Size = RING * V(w, 1, w)
			p.CFrame = k < 0.93 and CFrame.new(at.Position + V(0, 0.42 - k * 0.2, 0)) or AWAY
		end
	end,
}
signs.eye = { -- a crimson eye that stands open over him, and blinks
	make = function(s)
		return { mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.main, 0), box(AWAY, V(1, 1, 1), s.core), mesh("FX_Flame", AWAY, 0.1, s.main, 0), mesh("FX_Flame", AWAY, 0.1, s.main, 0), orb(AWAY.Position, 1, s.main) }
	end,
	draw = function(list, at, r, t)
		local lid = t % 3.4
		local open = lid < 0.16 and math.max(0.08, math.abs(lid - 0.08) / 0.08) or 1
		local face = screen(at, r * 2.7, r * 0.5)
		list[1].Size, list[1].CFrame = RING * V(r * 1.15, 1.5, r * 0.66 * open), face
		list[2].Size, list[2].CFrame = RING * V(r * 0.5, 1.5, r * 0.5 * open), face * CFrame.new(0, 0.04, 0)
		list[3].Size, list[3].CFrame = V(r * 0.17, r * 0.2, r * 0.72 * open), face * CFrame.new(0, 0.1, 0)
		list[6].Size, list[6].CFrame = V(1, 1, 1) * r * 0.55 * open, face * CFrame.new(0, -r * 0.2, 0)
		for i = 0, 1 do -- its corners burn
			local side = i == 0 and -1 or 1
			local h = r * (0.42 + 0.08 * math.sin(t * 13 + i * 2))
			list[4 + i].Size = FLAME * V(r * 0.13, h * 0.5, r * 0.13)
			list[4 + i].CFrame = face * CFrame.new(side * r * 1.3, 0, -r * 0.18) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, 0, -side * 0.7)
		end
	end,
}
local TAIL = 6
signs.tails = { -- three foxtails, orange with a golden tip
	Stage = 1.6,
	make = function(s)
		local list: { BasePart } = {}
		for _ = 1, 3 do
			for j = 1, TAIL do
				table.insert(list, orb(AWAY.Position, 1, j >= TAIL - 1 and s.core or s.main))
			end
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 1, 3 do
			local k = i - 2
			for j = 1, TAIL do
				local u = j / TAIL
				local swing = math.sin(t * 5 - u * 2.6 + i * 1.3) * 0.5 * u
				local p = at * CFrame.Angles(0, k * 0.62 + swing * 0.6, 0) * CFrame.new(0, r * (0.6 + 1.75 * u * u), r * (0.75 + 1.5 * u))
				local d = r * (0.34 + 0.52 * math.sin(math.pi * math.min(1, u * 0.86 + 0.06)))
				list[(i - 1) * TAIL + j].Size, list[(i - 1) * TAIL + j].CFrame = V(d, d, d), p
			end
		end
	end,
}
signs.moon = { -- the red crescent hangs behind him and lights three petals of ash
	Stage = 1.7,
	make = function(s)
		return { mesh("FX_Slash", AWAY, 1, s.main, 0), mesh("FX_Slash", AWAY, 1, s.core, 0), orb(AWAY.Position, 1, deep(s)), orb(AWAY.Position, 1, s.main), orb(AWAY.Position, 1, deep(s)) }
	end,
	draw = function(list, at, r, t)
		local face = screen(at, r * 2.2, r * 0.9) * CFrame.Angles(0, 0.9 + 0.12 * math.sin(t * 1.3), 0)
		list[1].Size, list[1].CFrame = SLASH * V(r * 1.5, 2, r * 1.5), face
		list[2].Size, list[2].CFrame = SLASH * V(r * 1.2, 2, r * 0.8), face * CFrame.new(0, 0.08, -r * 0.22)
		for i = 1, 3 do
			local d = r * (0.24 + 0.05 * math.sin(t * 5 + i))
			list[2 + i].Size = V(d, d, d)
			list[2 + i].CFrame = CFrame.new(at.Position) * CFrame.Angles(0, t * 1.1 + i * 2.1, 0) * CFrame.new(0, r * (1.2 + 0.4 * math.sin(t * 1.9 + i * 2)), r * 1.5)
		end
	end,
}

---- wave 3
signs.poles = { -- the blue pull and the red push circle him and take turns
	Stage = 1.3,
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 2 do
			local color = i == 1 and s.main or s.core
			table.insert(list, orb(AWAY.Position, 1, color))
			table.insert(list, mesh("FX_Ring", AWAY, 1, color, 0))
			table.insert(list, mesh("FX_Ring", AWAY, 1, color, 0))
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 1, 2 do
			local swell = 0.5 + 0.5 * math.sin(t * 4.2 + i * math.pi) -- one grows while the other shrinks
			local p = CFrame.new(at.Position) * CFrame.Angles(0, t * 2.4 + i * math.pi, 0) * CFrame.new(0, r * (1.1 + 0.35 * math.sin(t * 2 + i * math.pi)), r * 1.55)
			local d = r * (0.42 + 0.5 * swell)
			local n = (i - 1) * 3
			list[n + 1].Size, list[n + 1].CFrame = V(d, d, d), p
			list[n + 2].Size, list[n + 2].CFrame = RING * V(d * 0.95, 1, d * 0.95), p * CFrame.Angles(0.6, 0, t * 6)
			local w = r * (1.75 + 0.55 * swell) -- and so do their fields on the ground
			list[n + 3].Size, list[n + 3].CFrame = RING * V(w, 1, w), CFrame.new(at.Position + V(0, 0.33 + i * 0.03, 0))
		end
	end,
}
-- A wolf of shadow, 13 parts, its paws on the ground at `at`; r is as high as its back. Also the third beast of Q.
local PALE = Color3.fromHex("E9DCFF")
local function wolfParts(s: Style): { BasePart }
	local list: { BasePart } = { box(AWAY, V(1, 1, 1), s.main), orb(AWAY.Position, 1, s.main), orb(AWAY.Position, 1, s.main), box(AWAY, V(1, 1, 1), s.main) }
	for i = 5, 8 do
		list[i] = box(AWAY, V(1, 1, 1), s.main)
	end
	list[9], list[10] = mesh("FX_Flame", AWAY, 0.1, s.core, 0), mesh("FX_Flame", AWAY, 0.1, s.core, 0)
	list[11] = mesh("FX_Flame", AWAY, 0.1, s.core, 0)
	list[12], list[13] = orb(AWAY.Position, 1, PALE), orb(AWAY.Position, 1, PALE)
	return list
end
local function wolfPose(list: { BasePart }, at: CFrame, r: number, t: number)
	local function put(i: number, size: Vector3, cf: CFrame)
		list[i].Size, list[i].CFrame = size * r, at * CFrame.new(cf.Position * r) * cf.Rotation
	end
	local gait = math.sin(t * 14)
	local bob = 0.08 * math.cos(t * 14)
	put(1, V(0.5, 0.5, 1.3), CFrame.new(0, 0.78 + bob, 0))
	put(2, V(0.78, 0.78, 0.78), CFrame.new(0, 0.86 + bob, -0.5)) -- the chest
	put(3, V(0.66, 0.66, 0.66), CFrame.new(0, 1.22 + bob, -1.02))
	put(4, V(0.26, 0.24, 0.5), CFrame.new(0, 1.12 + bob, -1.42))
	for i = 0, 3 do
		local front = i < 2 and -1 or 1
		local swing = (i % 2 == 0 and gait or -gait) * 0.7
		put(5 + i, V(0.17, 0.74, 0.19), CFrame.new(i % 2 == 0 and -0.2 or 0.2, 0.6, front * 0.5) * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -0.24, 0))
	end
	for i = 0, 1 do
		local side = i == 0 and -1 or 1
		put(9 + i, FLAME * V(0.11, 0.24, 0.11), CFrame.new(side * 0.2, 1.62 + bob, -0.92) * CFrame.Angles(0.25, 0, -side * 0.2))
		put(12 + i, V(0.15, 0.15, 0.15), CFrame.new(side * 0.17, 1.34 + bob, -1.3))
	end
	put(11, FLAME * V(0.16, 0.5, 0.16), CFrame.new(0, 1.05 + bob, 0.95) * CFrame.Angles(1.1 + 0.25 * gait, 0, 0))
end
signs.beast = { -- it runs round him, never far
	Stage = 1.3,
	make = wolfParts,
	draw = function(list, at, r, t)
		wolfPose(list, CFrame.new(at.Position) * CFrame.Angles(0, t * 1.7, 0) * CFrame.new(r * 2.1, 0.1, 0), r * 1.2, t)
	end,
}
-- A torii seen from the front, 6 parts: `face` stands in the middle of its foot, X across, Z up (see `screen`).
local function gateParts(s: Style): { BasePart }
	local list: { BasePart } = {}
	for i = 1, 6 do
		list[i] = box(AWAY, V(1, 1, 1), (i == 4 or i == 6) and s.core or s.main)
	end
	return list
end
local function gatePose(list: { BasePart }, face: CFrame, w: number, h: number)
	local th = w * 0.1
	local function put(i: number, size: Vector3, x: number, up: number, lean: number?)
		list[i].Size, list[i].CFrame = size, face * CFrame.new(x, 0, up) * CFrame.Angles(0, lean or 0, 0)
	end
	put(1, V(th, th, h), -w * 0.36, h / 2, 0.05)
	put(2, V(th, th, h), w * 0.36, h / 2, -0.05)
	put(3, V(w * 1.08, th, th), 0, h * 0.94)
	put(4, V(w * 1.26, th * 1.3, th * 0.8), 0, h * 0.94 + th * 0.9) -- the black ridge
	put(5, V(w * 0.86, th * 0.8, th * 0.7), 0, h * 0.7)
	put(6, V(th * 1.3, th * 1.2, h * 0.2), 0, h * 0.82) -- its tablet
end
signs.gate = { -- the shrine stands behind him, two cuts hang in the air
	Stage = 1.5,
	make = function(s)
		local list = gateParts(s)
		for i = 7, 10 do
			list[i] = mesh("FX_Slash", AWAY, 1, i % 2 == 0 and s.core or s.main, 0)
		end
		return list
	end,
	draw = function(list, at, r, t)
		gatePose(list, screen(at, r * 0.55, r * 1.25), r * 2.5, r * 2.1)
		for i = 0, 1 do
			local p = CFrame.new(at.Position) * CFrame.Angles(0, t * 1.9 + i * math.pi, 0) * CFrame.new(0, r * (0.9 + 0.25 * math.sin(t * 3 + i * 2)), r * 1.7) * CFrame.Angles(0, 0, i == 0 and 0.5 or -0.5)
			list[7 + i * 2].Size, list[7 + i * 2].CFrame = SLASH * V(r * 0.85, 1.5, r * 0.62), p
			list[8 + i * 2].Size, list[8 + i * 2].CFrame = SLASH * V(r * 0.6, 1.5, r * 0.34), p * CFrame.new(0, 0.05, 0)
		end
	end,
}
-- One of the three arms along Z, its point at -Z: 1 a staff in three sections, 2 a sword, 3 a spear. 3 parts each.
local function armParts(s: Style, kind: number): { BasePart }
	if kind == 1 then
		return { box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.main) }
	elseif kind == 2 then
		return { box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), deep(s)) }
	end
	return { box(AWAY, V(1, 1, 1), s.main), mesh("FX_Flame", AWAY, 0.1, s.core, 0), box(AWAY, V(1, 1, 1), deep(s)) }
end
local function armPose(list: { BasePart }, kind: number, cf: CFrame, long: number, t: number)
	local w = long * 0.06
	if kind == 1 then
		for i = 1, 3 do -- it folds and opens
			local bend = (i - 2) * (0.35 + 0.25 * math.sin(t * 5))
			list[i].Size, list[i].CFrame = V(w * 1.5, w * 1.5, long * 0.31), cf * CFrame.new(0, 0, (i - 2) * long * 0.32) * CFrame.Angles(0, bend, 0)
		end
	elseif kind == 2 then
		list[1].Size, list[1].CFrame = V(w * 2, w * 0.6, long * 0.7), cf * CFrame.new(0, 0, -long * 0.15)
		list[2].Size, list[2].CFrame = V(w * 1.1, w * 1.1, long * 0.24), cf * CFrame.new(0, 0, long * 0.36)
		list[3].Size, list[3].CFrame = V(w * 4.6, w * 1.2, w), cf * CFrame.new(0, 0, long * 0.22)
	else
		list[1].Size, list[1].CFrame = V(w, w, long * 0.8), cf * CFrame.new(0, 0, long * 0.1)
		list[2].Size, list[2].CFrame = FLAME * V(w * 1.5, long * 0.17, w * 0.8), cf * CFrame.new(0, 0, -long * 0.4) * CFrame.Angles(-math.pi / 2, 0, 0)
		list[3].Size, list[3].CFrame = V(w * 2.4, w * 2.4, w * 1.6), cf * CFrame.new(0, 0, -long * 0.27)
	end
end
signs.arms = { -- staff, sword and spear wheel round him
	Stage = 1.35,
	make = function(s)
		local list: { BasePart } = {}
		for kind = 1, 3 do
			table.move(armParts(s, kind), 1, 3, #list + 1, list)
		end
		return list
	end,
	draw = function(list, at, r, t)
		for kind = 1, 3 do
			local p = CFrame.new(at.Position) * CFrame.Angles(0, -t * 2.6 + kind * math.pi * 2 / 3, 0) * CFrame.new(r * 1.75, r * (0.75 + 0.2 * math.sin(t * 3 + kind)), 0) * CFrame.Angles(0, 0, 0.35)
			armPose({ list[kind * 3 - 2], list[kind * 3 - 1], list[kind * 3] }, kind, p, r * 1.9, t)
		end
	end,
}
signs.smoke = { -- black smoke rolls off his shoulders, sparks snap in it
	Stage = 1.4,
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 9 do
			list[i] = orb(AWAY.Position, 1, i % 3 == 0 and deep(s) or s.core)
		end
		for i = 10, 15 do
			list[i] = box(AWAY, V(1, 1, 1), s.main)
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 1, 9 do
			local k = (t * 0.75 + i / 9) % 1
			local side = (i % 3 - 1) * 0.75
			local d = r * 1.05 * math.sin(math.pi * (0.12 + 0.88 * k)) + 0.02
			list[i].Size = V(d, d, d)
			list[i].CFrame = at * CFrame.new(r * (side + 0.25 * math.sin(t * 2 + i * 2.4)), r * (0.5 + 1.9 * k), r * (0.85 + 0.7 * k))
		end
		for i = 1, 6 do -- each in a new place a few times a second
			local beat = math.floor(t * 9 + i * 0.37)
			local a, up = beat * 2.4 + i * 1.7, (beat * 0.37 + i * 0.29) % 1
			local on = (beat + i) % 3 ~= 0
			list[9 + i].Size = V(r * 0.09, r * 0.09, r * (0.3 + 0.35 * up))
			list[9 + i].CFrame = on and CFrame.new(at.Position) * CFrame.Angles(0, a, 0) * CFrame.new(0, r * (0.4 + 1.9 * up), r * 1.5) * CFrame.Angles(a, 0.6, 0) or AWAY
		end
	end,
}
signs.halves = { -- ice on the one side of him, fire on the other
	Stage = 1.3,
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 5 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and WHITE or s.main)
			list[5 + i] = mesh("FX_Flame", AWAY, 0.1, i % 2 == 0 and Color3.fromHex("FFD27A") or s.core, 0)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local front = CFrame.lookAt(at.Position, at.Position + lens) -- the halves stay left and right for whoever looks
		for i = 1, 5 do
			local a = (i - 3) * 0.5
			local tall = 1 - 0.16 * math.abs(i - 3)
			local ice = front * CFrame.Angles(0, math.pi / 2 + a, 0) * CFrame.new(0, 0, -r * 1.5)
			local h = r * 1.35 * tall * (1 + 0.03 * math.sin(t * 2 + i))
			list[i].Size = V(r * 0.3, h, r * 0.3)
			list[i].CFrame = ice * CFrame.new(0, h * 0.42, 0) * CFrame.Angles(-0.35, 0, 0) * CFrame.Angles(0, math.pi / 4, 0)
			local fire = front * CFrame.Angles(0, -math.pi / 2 + a, 0) * CFrame.new(0, 0, -r * 1.5)
			local f = r * (0.62 + 0.16 * math.sin(t * 15 + i * 2)) * tall
			list[5 + i].Size = FLAME * V(r * 0.36, f, r * 0.36)
			list[5 + i].CFrame = fire * CFrame.new(0, f * 0.9, 0) * CFrame.Angles(-0.25, t * 5 + i, 0)
		end
	end,
}
-- A smile, 6 parts: `face` is its middle, X across, Z up, Y to the lens. `shine`: where the glint stands, 0 to 1.
local function smileParts(s: Style): { BasePart }
	return { mesh("FX_Slash", AWAY, 1, s.main, 0), mesh("FX_Slash", AWAY, 1, s.core, 0), mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.main, 0), box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.core) }
end
local function smilePose(list: { BasePart }, face: CFrame, w: number, shine: number)
	list[1].Size, list[1].CFrame = SLASH * V(w * 0.9, 2, w * 1.45), face * CFrame.new(0, 0, -w * 0.12) * FX.FLIP
	list[2].Size, list[2].CFrame = SLASH * V(w * 0.72, 2, w * 0.85), face * CFrame.new(0, w * 0.05, -w * 0.04) * FX.FLIP
	for i = 0, 1 do -- eyes shut with laughing: the upper half of a ring is enough at that size
		list[3 + i].Size, list[3 + i].CFrame = RING * V(w * 0.26, 2, w * 0.13), face * CFrame.new((i == 0 and -1 or 1) * w * 0.5, 0, w * 0.62)
	end
	local glint = face * CFrame.new(w * (0.95 - 0.25 * shine), w * 0.12, w * (-0.1 + 0.3 * shine)) * CFrame.Angles(0, shine * 2, 0)
	local g = w * (0.15 + 0.5 * math.sin(math.pi * shine))
	list[5].Size, list[5].CFrame = V(g, w * 0.07, g * 0.16), glint
	list[6].Size, list[6].CFrame = V(g * 0.16, w * 0.07, g), glint
end
signs.smile = {
	Stage = 0.62, -- his R ends on the great one, this must not stand in front of it
	make = smileParts,
	draw = function(list, at, r, t)
		smilePose(list, screen(at, r * (3.5 + 0.08 * math.sin(t * 3)), r * 0.3), r * 0.95, (t * 0.8) % 1)
	end,
}

---- wave 4
local SHOCK, SPIKE, SWIRL, FISTS = base("FX_Shock"), base("IceSpike"), base("FX_Swirl"), base("GiantFist")
signs.sunwheel = { -- a wheel of fire stands behind him, tongues lick round its rim
	Stage = 1.3,
	make = function(s)
		local list: { BasePart } = { mesh("FX_Shock", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0) }
		for i = 1, 7 do
			list[2 + i] = mesh("FX_Flame", AWAY, 0.1, i % 2 == 0 and s.core or s.main, 0)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local face = screen(at, r * 1.5, r * 0.95)
		local w = r * (1.75 + 0.06 * math.sin(t * 6))
		list[1].Size, list[1].CFrame = SHOCK * V(w, 1.5, w), face * CFrame.Angles(0, t * 1.4, 0)
		list[2].Size, list[2].CFrame = RING * V(w * 0.66, 1.5, w * 0.66), face * CFrame.new(0, 0.05, 0)
		for i = 1, 7 do -- a fan of flames over the upper half
			local a = (i - 4) * 0.44
			local h = r * (0.42 + 0.14 * math.sin(t * 14 + i * 2.1))
			list[2 + i].Size = FLAME * V(r * 0.24, h, r * 0.24)
			list[2 + i].CFrame = face * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0, w * 0.96 + h * 0.8) * CFrame.Angles(math.pi / 2, 0, 0)
		end
	end,
}
signs.drums = { -- the thunder god's drums: a bow of six behind him, struck one after another
	Stage = 1.35,
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 6 do
			table.insert(list, orb(AWAY.Position, 1, s.core))
			table.insert(list, mesh("FX_Ring", AWAY, 1, s.main, 0))
		end
		for i = 13, 16 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and s.core or s.main)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local face = screen(at, r * 1.15, r * 0.9)
		local beat = t * 7 % 6
		local x0, z0 = 0, 0
		for i = 1, 6 do
			local a = (i - 3.5) * 0.52
			local x, z = math.sin(a) * r * 1.75, math.cos(a) * r * 1.75
			local on = math.max(0, 1 - math.abs(beat - (i - 0.5)) * 1.3)
			local d = r * (0.5 + 0.22 * on)
			local spot = face * CFrame.new(x, 0, z)
			list[i * 2 - 1].Size, list[i * 2 - 1].CFrame = V(d, d * 0.3, d), spot
			list[i * 2].Size, list[i * 2].CFrame = RING * V(d * 0.66, 2.5, d * 0.66), spot * CFrame.new(0, 0.03, 0)
			if on > 0.45 then
				x0, z0 = x, z
			end
		end
		local step = math.floor(t * 14)
		local from = face * CFrame.new(x0, 0.1, z0) -- a bolt leaps out of the one just struck
		for i = 1, 4 do
			local lean = ((step * 5 + i * 3) % 5 - 2) * 0.32 + (i % 2 == 0 and 0.5 or -0.5)
			local long = r * 0.42
			local bar = from * CFrame.Angles(0, lean + math.atan2(x0, z0), 0) * CFrame.new(0, 0, long / 2)
			list[12 + i].Size, list[12 + i].CFrame = V(r * 0.1, r * 0.1, long), (x0 ~= 0 or z0 ~= 0) and bar or AWAY
			from = bar * CFrame.new(0, 0, long / 2) * CFrame.Angles(0, -lean - math.atan2(x0, z0), 0)
		end
	end,
}
signs.aura = { -- the red of the gods burns straight up round him, sparks run through it
	Stage = 1.25,
	make = function(s)
		local list: { BasePart } = {}
		for i = 1, 11 do
			list[i] = mesh("FX_Flame", AWAY, 0.1, i % 3 == 0 and deep(s) or s.main, 0)
		end
		for i = 12, 14 do -- his hair stands up and glows
			list[i] = mesh("FX_Flame", AWAY, 0.1, s.core, 0)
		end
		for i = 15, 20 do
			list[i] = box(AWAY, V(1, 1, 1), s.core)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local front = CFrame.lookAt(at.Position, at.Position + lens)
		for i = 1, 11 do -- a wall round his back, highest in the middle
			local a = (i - 6) * 0.36
			local h = r * (1.15 - 0.13 * math.abs(i - 6)) * (1 + 0.22 * math.sin(t * 17 + i * 2.7))
			list[i].Size = FLAME * V(r * 0.36, h, r * 0.3)
			list[i].CFrame = front * CFrame.Angles(0, math.pi + a, 0) * CFrame.new(0, h * 0.95, -r * 1.25) * CFrame.Angles(0.12, 0, 0)
		end
		for i = 1, 3 do
			local h = r * (0.4 + 0.1 * math.sin(t * 19 + i * 2))
			list[11 + i].Size = FLAME * V(r * 0.17, h, r * 0.17)
			list[11 + i].CFrame = front * CFrame.new((i - 2) * r * 0.34, r * 2.1 + h * 0.6, r * 0.5) * CFrame.Angles(0, 0, -(i - 2) * 0.35)
		end
		for i = 1, 6 do
			local beat = math.floor(t * 11 + i * 0.4)
			local a, up = beat * 2.4 + i * 1.3, (beat * 0.41 + i * 0.23) % 1
			list[14 + i].Size = V(r * 0.09, r * 0.09, r * (0.35 + 0.3 * up))
			list[14 + i].CFrame = (beat + i) % 3 ~= 0 and CFrame.new(at.Position) * CFrame.Angles(0, a, 0) * CFrame.new(0, r * (0.4 + 1.6 * up), r * 1.45) * CFrame.Angles(a, 0.7, 0) or AWAY
		end
	end,
}
-- A crown, 12 parts, `w` across, standing on `cf`.
local function crownParts(s: Style): { BasePart }
	local list: { BasePart } = { mesh("FX_Ring", AWAY, 1, s.core, 0), mesh("FX_Ring", AWAY, 1, s.main, 0) }
	for i = 1, 5 do
		table.insert(list, mesh("IceSpike", AWAY, 0.1, s.core, 0))
		table.insert(list, orb(AWAY.Position, 1, s.main))
	end
	return list
end
local function crownPose(list: { BasePart }, cf: CFrame, w: number, t: number)
	list[1].Size, list[1].CFrame = RING * V(w * 0.5, w * 3.2, w * 0.5), cf * CFrame.new(0, w * 0.06, 0)
	list[2].Size, list[2].CFrame = RING * V(w * 0.53, w * 1.1, w * 0.53), cf * CFrame.new(0, w * 0.06, 0)
	for i = 1, 5 do
		local p = cf * CFrame.Angles(0, t + i * math.pi * 0.4, 0) * CFrame.new(0, 0, -w * 0.44)
		local h = w * 0.62
		list[1 + i * 2].Size, list[1 + i * 2].CFrame = V(w * 0.34, h, w * 0.12), p * CFrame.new(0, h * 0.5, 0) * CFrame.Angles(0.14, 0, 0)
		local d = w * 0.17
		list[2 + i * 2].Size, list[2 + i * 2].CFrame = V(d, d, d), p * CFrame.new(0, h * 1.02, -h * 0.12)
	end
end
signs.crown = { -- his crown, and two golden beams in a violet edge that circle him like guards
	Stage = 1.05,
	make = function(s)
		local list = crownParts(s)
		for i = 13, 16 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and s.core or s.main)
		end
		return list
	end,
	draw = function(list, at, r, t)
		crownPose(list, CFrame.new(at.Position + V(0, r * (2.35 + 0.05 * math.sin(t * 3)), 0)), r * 1.15, t * 0.9)
		for i = 0, 1 do
			local p = CFrame.new(at.Position) * CFrame.Angles(0, t * 2.3 + i * math.pi, 0) * CFrame.new(r * 1.7, r * (0.95 + 0.2 * math.sin(t * 3 + i * 2)), 0) * CFrame.Angles(0.2, 0, 0)
			list[13 + i * 2].Size, list[13 + i * 2].CFrame = V(r * 0.3, r * 0.16, r * 1.7), p
			list[14 + i * 2].Size, list[14 + i * 2].CFrame = V(r * 0.13, r * 0.24, r * 1.8), p
		end
	end,
}
-- The black blade, point up along Z of `face` (see `screen`), 11 parts: three pieces with a red rune each. `apart`: 0 whole, 1 in pieces.
local function swordParts(s: Style): { BasePart }
	local list: { BasePart } = {}
	for i = 1, 3 do
		list[i] = box(AWAY, V(1, 1, 1), s.core)
	end
	list[4], list[5] = box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), s.core)
	for i = 6, 11 do
		list[i] = box(AWAY, V(1, 1, 1), s.main)
	end
	return list
end
local function swordPose(list: { BasePart }, face: CFrame, long: number, apart: number, t: number)
	local w = long * 0.2
	local seg = long * 0.27
	for i = 1, 3 do
		local drift = apart * (i == 2 and 1 or -1) * w
		local p = face * CFrame.new(drift * 0.7, 0, long * 0.16 + (i - 0.5) * seg * (1 + 0.3 * apart)) * CFrame.Angles(0, drift * 0.35 / w * (1 + 0.2 * math.sin(t * 3 + i)), 0)
		list[i].Size, list[i].CFrame = V(w * (i == 3 and 0.72 or 1), w * 0.24, seg * 0.97), p
		-- its rune: an upright and a slanted stroke
		list[4 + i * 2].Size, list[4 + i * 2].CFrame = V(w * 0.13, w * 0.34, seg * 0.62), p * CFrame.new(-w * 0.1, 0, 0)
		list[5 + i * 2].Size, list[5 + i * 2].CFrame = V(w * 0.13, w * 0.36, seg * 0.42), p * CFrame.new(w * 0.1, 0, i % 2 == 0 and seg * 0.1 or -seg * 0.08) * CFrame.Angles(0, i % 2 == 0 and 0.7 or -0.7, 0)
	end
	list[4].Size, list[4].CFrame = V(w * 1.9, w * 0.4, w * 0.3), face * CFrame.new(0, 0, long * 0.13)
	list[5].Size, list[5].CFrame = V(w * 0.3, w * 0.3, long * 0.15), face * CFrame.new(0, 0, long * 0.05)
end
signs.runes = { -- the black blade hangs behind him, breaks and closes again; splinters of its runes circle
	Stage = 1.4,
	make = function(s)
		local list = swordParts(s)
		for i = 12, 17 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and s.main or s.core)
		end
		return list
	end,
	draw = function(list, at, r, t)
		swordPose(list, screen(at, r * 0.35, r * 1.15) * CFrame.Angles(0, 0.45, 0), r * 2.9, math.max(0, math.sin(t * 2.2)) ^ 2, t)
		for i = 1, 6 do
			local p = CFrame.new(at.Position) * CFrame.Angles(0, t * 1.9 + i * math.pi / 3, 0) * CFrame.new(0, r * (0.8 + 0.45 * math.sin(t * 2.6 + i * 1.9)), r * 1.6)
			list[11 + i].Size, list[11 + i].CFrame = V(r * 0.13, r * 0.3, r * 0.22), p * CFrame.Angles(t * 3 + i, i, 0.6)
		end
	end,
}
signs.wisp = { -- two ribbons of wind climb round him, a small spirit rides on them
	Stage = 1.25,
	make = function(s)
		local list: { BasePart } = { orb(AWAY.Position, 1, s.core), mesh("FX_Swirl", AWAY, 0.1, s.main, 0) }
		for i = 3, 4 do
			list[i] = mesh("FX_Slash", AWAY, 0.1, s.core, 0)
		end
		for i = 5, 12 do
			list[i] = mesh("FX_Slash", AWAY, 0.1, i % 2 == 0 and s.core or s.main, 0)
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 0, 7 do -- each crescent a quarter of a turn, every ribbon four of them, rising
			local ribbon, n = i % 2, i // 2
			local k = (t * 0.6 + n / 4) % 1
			local size = math.sin(math.pi * k)
			local wide = r * (1.55 - 0.35 * k)
			list[5 + i].Size = SLASH * V(wide * 0.95, 1.5, wide * 0.5 * size + 0.02)
			list[5 + i].CFrame = CFrame.new(at.Position) * CFrame.Angles(0, t * 4.2 + ribbon * math.pi + n * 1.57, 0) * CFrame.new(0, r * (0.15 + 1.9 * k), wide * 0.75) * CFrame.Angles(0.15, 0, 0)
		end
		local p = CFrame.new(at.Position) * CFrame.Angles(0, -t * 1.7, 0) * CFrame.new(r * 1.75, r * (1.45 + 0.25 * math.sin(t * 3)), 0)
		list[1].Size, list[1].CFrame = V(0.3, 0.36, 0.3) * r, p
		list[2].Size, list[2].CFrame = SWIRL * r * 0.26, p * CFrame.Angles(t * 5, t * 7, 0)
		for i = 0, 1 do
			local side = i == 0 and -1 or 1
			list[3 + i].Size = SLASH * V(r * 0.4, 1.5, r * 0.34)
			list[3 + i].CFrame = p * CFrame.new(side * r * 0.3, r * 0.12, r * 0.1) * CFrame.Angles(0, side * 0.9, side * (0.5 + 0.55 * math.sin(t * 22)))
		end
	end,
}
-- A star with five points, 10 parts: a wide one in one colour, a smaller one in the other in front of it.
local function starParts(s: Style): { BasePart }
	local list: { BasePart } = {}
	for i = 1, 10 do
		list[i] = mesh("IceSpike", AWAY, 0.1, i <= 5 and s.main or s.core, 0)
	end
	return list
end
-- `face`: X across, Z up, Y to the lens. `flip`: the two colours change places, like a negative.
local function starPose(list: { BasePart }, face: CFrame, r: number, flip: boolean, turn: number)
	for i = 0, 9 do
		local wide = (i < 5) ~= flip
		local k = wide and 1 or 0.6
		local p = face * CFrame.new(0, wide and 0 or r * 0.12, 0) * CFrame.Angles(0, turn + i * math.pi * 0.4, 0)
		list[i + 1].Size = V(r * 0.8 * k, r * k, r * 0.16)
		list[i + 1].CFrame = p * CFrame.new(0, 0, r * k * 0.48) * CFrame.Angles(math.pi / 2, 0, 0)
	end
end
signs.star = { -- the star of his cap over his head, the picture turns to its negative with every beat
	Stage = 1.1,
	make = function(s)
		local list = starParts(s)
		for i = 11, 14 do
			list[i] = mesh("FX_Star", AWAY, 0.1, i % 2 == 0 and s.core or s.main, 0)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local beat = t * 1.6
		local pop = math.max(0, 1 - (beat % 1) * 5) * 0.22 -- it jumps when it turns over
		starPose(list, screen(at, r * (2.8 + 0.06 * math.sin(t * 3)), r * 0.4), r * (0.92 + pop), beat % 2 >= 1, 0)
		for i = 1, 4 do
			local p = CFrame.new(at.Position) * CFrame.Angles(0, t * 2 + i * math.pi / 2, 0) * CFrame.new(0, 0, r * 1.65)
			local d = r * (0.24 + 0.1 * math.sin(t * 9 + i * 1.7))
			list[10 + i].Size, list[10 + i].CFrame = V(d * 2, 0.08, d * 2), screen(p, r * (0.8 + 0.3 * math.sin(t * 2.7 + i)), 0) * CFrame.Angles(0, t * 3, 0)
		end
	end,
}
-- A throwing knife along Z, its point at -Z, 4 parts, one of them its violet shadow a little beside it.
local function knifeParts(s: Style): { BasePart }
	return { mesh("IceSpike", AWAY, 0.1, s.main, 0), box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), deep(s)), mesh("IceSpike", AWAY, 0.1, s.core, 0) }
end
local function knifePose(list: { BasePart }, cf: CFrame, long: number, shade: Vector3)
	local w = long * 0.2
	list[1].Size, list[1].CFrame = V(w, long * 0.66, w * 0.4), cf * CFrame.new(0, 0, -long * 0.17) * CFrame.Angles(-math.pi / 2, 0, 0)
	list[2].Size, list[2].CFrame = V(w * 1.7, w * 0.6, w * 0.4), cf * CFrame.new(0, 0, long * 0.17)
	list[3].Size, list[3].CFrame = V(w * 0.55, w * 0.55, long * 0.32), cf * CFrame.new(0, 0, long * 0.33)
	list[4].Size, list[4].CFrame = V(w * 1.25, long * 1.05, w * 0.35), (cf + shade) * CFrame.Angles(-math.pi / 2, 0, 0)
end
signs.knives = { -- eight knives stand round him like the hours of a clock, and move only when it ticks
	Stage = 1.3,
	make = function(s)
		local list: { BasePart } = {}
		for _ = 1, 8 do
			table.move(knifeParts(s), 1, 4, #list + 1, list)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local tick = t * 1.5
		local turn = (math.floor(tick) + math.min(1, tick % 1 * 7)) * math.pi / 8
		local face = screen(at, r * 1.45, r * 0.9)
		for i = 0, 7 do
			local p = face * CFrame.Angles(0, turn + i * math.pi / 4, 0) * CFrame.new(0, 0, -r * 1.75)
			knifePose({ list[i * 4 + 1], list[i * 4 + 2], list[i * 4 + 3], list[i * 4 + 4] }, p, r * 0.95, face.UpVector * -r * 0.12 + face.RightVector * r * 0.1)
		end
	end,
}

---- wave 5
local function many(n: number, make: (number) -> BasePart): { BasePart }
	local list: { BasePart } = {}
	for i = 1, n do
		list[i] = make(i)
	end
	return list
end
-- A sickle moon in the plane of `face` (X and Z), 18 parts: its own colour in front of an edge of the core colour.
-- `turn`: 0 = the belly to +Z.
local HORN = 9
local function moonParts(s: Style): { BasePart }
	return many(HORN * 2, function(i)
		return box(AWAY, V(1, 1, 1), i <= HORN and s.main or s.core)
	end)
end
local function moonPose(list: { BasePart }, face: CFrame, r: number, turn: number)
	for i = 0, HORN - 1 do
		local u = i / (HORN - 1) * 2 - 1
		local fat = math.sqrt(math.max(0.012, 1 - u * u))
		local arm = face * CFrame.Angles(0, turn + u * 1.95, 0)
		local long = r * 3.9 / (HORN - 1) * 1.18
		list[i + 1].Size, list[i + 1].CFrame = V(long, r * 0.12, r * 0.42 * fat), arm * CFrame.new(0, r * 0.04, r * (0.8 + 0.1 * fat))
		list[HORN + i + 1].Size, list[HORN + i + 1].CFrame = V(long * 1.12, r * 0.08, r * 0.3 * fat), arm * CFrame.new(0, 0, r * (0.86 + 0.3 * fat))
	end
end
signs.crescents = { -- the black moon stands behind him with a red edge, two small ones chase each other round his feet
	Stage = 1.35,
	make = function(s)
		local list = moonParts(s)
		table.move(moonParts(s), 1, HORN * 2, #list + 1, list)
		table.move(moonParts(s), 1, HORN * 2, #list + 1, list)
		return list
	end,
	draw = function(list, at, r, t)
		moonPose(table.move(list, 1, 18, 1, {}), screen(at, r * 2.45, r * 0.6), r * 1.15, math.pi * 0.62 + 0.12 * math.sin(t * 2.2))
		for i = 1, 2 do
			local p = CFrame.new(at.Position + V(0, r * (0.42 + 0.12 * math.sin(t * 4 + i)), 0)) * CFrame.Angles(0, -t * 3.4 + i * math.pi, 0) * CFrame.new(0, 0, r * 1.15) * CFrame.Angles(0.25, 0, 0)
			moonPose(table.move(list, i * 18 + 1, i * 18 + 18, 1, {}), p, r * 0.75, 0)
		end
	end,
}
-- A snow crystal in the plane of `face`, 15 parts.
local function flakeParts(s: Style): { BasePart }
	return many(15, function(i)
		return box(AWAY, V(1, 1, 1), i <= 3 and s.core or i % 2 == 0 and s.main or s.core)
	end)
end
local function flakePose(list: { BasePart }, face: CFrame, r: number, turn: number)
	for i = 1, 3 do
		list[i].Size, list[i].CFrame = V(r * 0.13, r * 0.1, r * 2), face * CFrame.Angles(0, turn + i * math.pi / 3, 0)
	end
	for i = 0, 5 do
		local tip = face * CFrame.Angles(0, turn + i * math.pi / 3, 0) * CFrame.new(0, r * 0.02, r * 0.52)
		for j = 0, 1 do
			local lean = j == 0 and 0.85 or -0.85
			list[4 + i * 2 + j].Size, list[4 + i * 2 + j].CFrame = V(r * 0.1, r * 0.09, r * 0.46), tip * CFrame.Angles(0, lean, 0) * CFrame.new(0, 0, r * 0.22)
		end
	end
end
signs.snow = { -- one great crystal turns behind her, small ones come down round her
	Stage = 1.3,
	make = function(s)
		local list = flakeParts(s)
		for i = 16, 33 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and s.main or s.core)
		end
		return list
	end,
	draw = function(list, at, r, t)
		flakePose(list, screen(at, r * 1.75, r * 1), r * (1.55 + 0.05 * math.sin(t * 3)), t * 0.5)
		for i = 0, 5 do
			local k = (t * 0.45 + i / 6) % 1
			local a = i * 2.4 + t * 0.7
			local d = r * 0.5 * math.min(1, k * 6, (1 - k) * 6)
			local spot = screen(CFrame.new(at.Position + V(math.sin(a), 0, math.cos(a)) * r * 1.55), r * 2.5 * (1 - k) + r * 0.15, 0)
			for j = 1, 3 do
				local q = list[15 + i * 3 + j]
				q.Size, q.CFrame = V(d * 0.2, r * 0.05, math.max(0.02, d)), spot * CFrame.Angles(0, t * 1.6 + i + j * math.pi / 3, 0)
			end
		end
	end,
}
-- One of his blades along Z, its point at -Z, 3 parts.
local function bladeParts(s: Style): { BasePart }
	return { box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), deep(s)) }
end
local function bladePose(list: { BasePart }, cf: CFrame, long: number)
	list[1].Size, list[1].CFrame = V(long * 0.05, long * 0.07, long * 0.72), cf * CFrame.new(-long * 0.06, 0, -long * 0.14)
	list[2].Size, list[2].CFrame = V(long * 0.13, long * 0.05, long * 0.7), cf * CFrame.new(long * 0.02, 0, -long * 0.12)
	list[3].Size, list[3].CFrame = V(long * 0.1, long * 0.09, long * 0.26), cf * CFrame.new(0, 0, long * 0.36)
end
signs.cables = { -- steel cable wound round him like a gyroscope, two blades of shadow ride on it
	Stage = 1.2,
	make = function(s)
		local list = many(4, function(i)
			return mesh("FX_Ring", AWAY, 1, i % 2 == 0 and s.core or s.main, 0)
		end)
		table.move(bladeParts(s), 1, 3, 5, list)
		table.move(bladeParts(s), 1, 3, 8, list)
		return list
	end,
	draw = function(list, at, r, t)
		local mid = CFrame.new(at.Position + V(0, r * 1.05, 0))
		for i = 1, 4 do
			local w = r * (1.62 + 0.07 * i)
			list[i].Size = RING * V(w, 1, w)
			list[i].CFrame = mid * CFrame.Angles(0, t * (i % 2 == 0 and 3 or -2.4) + i * 1.57, 0) * CFrame.Angles(0.5 + i * 0.17, 0, 0)
		end
		for i = 0, 1 do
			local p = mid * CFrame.Angles(0, -t * 7 + i * math.pi, 0) * CFrame.new(r * 2, -r * 0.35, 0) * CFrame.Angles(0, 0.35, -0.25)
			bladePose({ list[5 + i * 3], list[6 + i * 3], list[7 + i * 3] }, p, r * 1.75)
		end
	end,
}
signs.steam = { -- golden steam boils off him in two thick plumes, lightning runs through it
	Stage = 1.25,
	make = function(s)
		local list = many(14, function(i)
			return orb(AWAY.Position, 1, i % 3 == 0 and s.core or i % 3 == 1 and s.main or deep(s))
		end)
		for i = 15, 20 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and s.core or s.main)
		end
		return list
	end,
	draw = function(list, at, r, t)
		local front = CFrame.lookAt(at.Position, at.Position + lens)
		for i = 1, 14 do -- off his two shoulders, wider as it climbs
			local side = i % 2 == 0 and 1 or -1
			local k = (t * 0.75 + i / 14) % 1
			local d = r * (0.3 + 0.62 * k) * math.min(1, (1 - k) * 4) * (1 + 0.1 * math.sin(t * 11 + i * 2))
			list[i].Size = V(d, d, d)
			list[i].CFrame = front * CFrame.new(side * r * (0.75 + 0.85 * k + 0.12 * math.sin(t * 5 + i)), r * (0.5 + 2.7 * k), r * (0.85 + 0.35 * k))
		end
		for i = 1, 6 do
			local beat = math.floor(t * 10 + i * 0.5)
			local a, up = beat * 1.9 + i * 1.05, (beat * 0.37 + i * 0.29) % 1
			list[14 + i].Size = V(r * 0.09, r * 0.09, r * (0.4 + 0.35 * up))
			list[14 + i].CFrame = (beat + i) % 3 ~= 0 and CFrame.new(at.Position) * CFrame.Angles(0, a, 0) * CFrame.new(0, r * (0.3 + 1.3 * up), r * 1.4) * CFrame.Angles(a, 0.8, 0) or AWAY
		end
	end,
}
-- The three hands of the game as emblems `w` across, in the plane of `face` (Y to the lens, Z up). 1 rock, 2 scissors, 3 paper.
local function handParts(s: Style, kind: number): { BasePart }
	if kind == 1 then
		return { mesh("GiantFist", AWAY, 0.1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0) }
	elseif kind == 2 then
		return { box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.core), mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.main, 0) }
	end
	return { box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), s.main), box(AWAY, V(1, 1, 1), s.main) }
end
local FIST_WIDE = math.max(FISTS.X, FISTS.Y)
local function handPose(list: { BasePart }, kind: number, face: CFrame, w: number, t: number)
	if kind == 1 then
		list[1].Size, list[1].CFrame = FISTS * (w * 0.72 / FIST_WIDE), face * CFrame.Angles(math.pi / 2, 0, 0) * FX.FLIP
		list[2].Size, list[2].CFrame = RING * V(w * 0.6, 1.2, w * 0.6), face * CFrame.new(0, -w * 0.2, 0)
	elseif kind == 2 then
		local open = 0.3 + 0.2 * math.sin(t * 9) -- it snips
		for i = 1, 2 do
			local arm = face * CFrame.new(0, i * w * 0.05, -w * 0.05) * CFrame.Angles(0, i == 1 and open or -open, 0)
			list[i].Size, list[i].CFrame = V(w * 0.15, w * 0.08, w * 0.8), arm * CFrame.new(0, 0, w * 0.18)
			list[2 + i].Size, list[2 + i].CFrame = RING * V(w * 0.17, 1.5, w * 0.17), arm * CFrame.new(0, 0, -w * 0.36)
		end
	else
		local leaf = face * CFrame.Angles(0, 0.12 * math.sin(t * 4), 0)
		list[1].Size, list[1].CFrame = V(w * 0.72, w * 0.06, w * 0.92), leaf
		for i = 1, 3 do
			list[1 + i].Size, list[1 + i].CFrame = V(w * (i == 3 and 0.3 or 0.5), w * 0.08, w * 0.09), leaf * CFrame.new(i == 3 and w * 0.1 or 0, w * 0.02, w * (0.5 - i * 0.25))
		end
	end
end
signs.hands = { -- rock, scissors and paper float round him, the next one always on top
	Stage = 1.15,
	make = function(s)
		local list = handParts(s, 1)
		table.move(handParts(s, 2), 1, 4, 3, list)
		table.move(handParts(s, 3), 1, 4, 7, list)
		return list
	end,
	draw = function(list, at, r, t)
		local face = screen(at, r * 1.35, r * 0.85)
		local game = t * 0.55
		local turn = (math.floor(game) + math.clamp(game % 1 * 4 - 3, 0, 1)) * math.pi * 2 / 3 -- waits, then moves on
		for i, first in { 1, 3, 7 } do
			local a = turn + (i - 1) * math.pi * 2 / 3
			local top = (1 + math.cos(a)) / 2
			local p = face * CFrame.new(math.sin(a) * r * 1.9, 0, math.cos(a) * r * 0.7 + r * 0.75)
			handPose(table.move(list, first, first == 1 and 2 or first + 3, 1, {}), i, p, r * (0.85 + 0.42 * top), t)
		end
	end,
}
signs.arcs = { -- lightning stands in his hair and jumps round him from claw to claw
	Stage = 1.25,
	make = function(s)
		return many(24, function(i)
			return box(AWAY, V(1, 1, 1), i % 3 == 0 and s.core or i > 15 and s.core or s.main)
		end)
	end,
	draw = function(list, at, r, t)
		local step = math.floor(t * 13)
		local face = screen(at, r * 1.25, r * 0.85)
		for i = 1, 5 do -- five spikes of it, a new shape thirteen times a second
			local from = face * CFrame.Angles(0, (i - 3) * 0.5, 0) * CFrame.new(0, 0, r * 0.85)
			for j = 1, 3 do
				local lean = ((step * 7 + i * 5 + j * 3) % 7 - 3) * 0.13 + (j % 2 == 0 and 0.55 or -0.55)
				local long = r * (0.62 - 0.08 * math.abs(i - 3)) * (1.1 - j * 0.12)
				local bar = from * CFrame.Angles(0, lean, 0) * CFrame.new(0, 0, long / 2)
				local q = list[(i - 1) * 3 + j]
				q.Size, q.CFrame = V(r * (0.2 - j * 0.045), r * 0.08, long * 1.1), bar
				from = bar * CFrame.new(0, 0, long / 2) * CFrame.Angles(0, -lean, 0)
			end
		end
		for i = 0, 2 do -- and three arcs along the ground
			local a0 = step * 0.9 + i * 2.1
			for j = 1, 3 do
				local a, b = a0 + (j - 1) * 0.42, a0 + j * 0.42
				local w1, w2 = r * (1.55 + 0.3 * ((step + j + i) % 2)), r * (1.55 + 0.3 * ((step + j + 1 + i) % 2))
				local p, q = at.Position + V(math.sin(a) * w1, r * 0.55, math.cos(a) * w1), at.Position + V(math.sin(b) * w2, r * 0.55, math.cos(b) * w2)
				list[15 + i * 3 + j].Size, list[15 + i * 3 + j].CFrame = V(r * 0.1, r * 0.1, (q - p).Magnitude * 1.1), CFrame.lookAt((p + q) / 2, q)
			end
		end
	end,
}
signs.shade = { -- his shadow lies on the street like a pool, reaches out, and two eyes look out of the dark behind him
	Stage = 1.2,
	make = function(s)
		local list: { BasePart } = { orb(AWAY.Position, 1, INK), orb(AWAY.Position, 1, deep(s)) }
		for i = 3, 12 do
			list[i] = mesh("FX_Flame", AWAY, 0.1, i % 2 == 0 and INK or deep(s), 0)
		end
		for i = 13, 19 do
			list[i] = mesh("FX_Flame", AWAY, 0.1, i % 2 == 0 and s.main or deep(s), 0)
		end
		list[20], list[21] = box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.core)
		return list
	end,
	draw = function(list, at, r, t)
		local floor = CFrame.new(at.Position)
		local wide = r * (staged and 3.6 or 5) * (1 + 0.05 * math.sin(t * 2.4))
		list[1].Size, list[1].CFrame = V(wide, 0.16, wide), floor * CFrame.new(0, 0.1, 0)
		list[2].Size, list[2].CFrame = V(wide * 0.8, 0.16, wide * 0.8), floor * CFrame.new(0, 0.15, 0)
		for i = 1, 10 do -- tongues of it creep over the ground
			local h = r * (0.85 + 0.45 * math.sin(t * 3.1 + i * 2.3))
			list[2 + i].Size = FLAME * V(r * 0.36, h, r * 0.06)
			list[2 + i].CFrame = floor * CFrame.Angles(0, i * math.pi / 5 + 0.25 * math.sin(t * 1.3 + i), 0) * CFrame.new(0, 0.18, -wide * 0.44 - h * 0.7) * CFrame.Angles(-math.pi / 2, 0, 0)
		end
		local front = CFrame.lookAt(at.Position, at.Position + lens)
		for i = 1, 7 do -- the cloak behind him
			local h = r * (1.15 - 0.17 * math.abs(i - 4)) * (1 + 0.14 * math.sin(t * 6 + i * 1.9))
			list[12 + i].Size = FLAME * V(r * 0.42, h, r * 0.3)
			list[12 + i].CFrame = front * CFrame.new((i - 4) * r * 0.42, h * 0.95, r * 1.25)
		end
		local blink = t % 3.1 < 0.12 and 0.15 or 1
		for i = -1, 1, 2 do
			local eye = screen(at, r * 2.05, r * 0.95) * CFrame.new(i * r * 0.34, r * 0.3, 0) * CFrame.Angles(0, i * 0.35, 0)
			list[i == -1 and 20 or 21].Size, list[i == -1 and 20 or 21].CFrame = V(r * 0.42, r * 0.1, r * 0.15 * blink), eye
		end
	end,
}
signs.glitter = { -- a ribbon of light sweeps round her, and stars of four points flash up in it
	Stage = 1.15,
	make = function(s)
		local list = many(16, function(i)
			return box(AWAY, V(1, 1, 1), i % 4 < 2 and s.core or s.main)
		end)
		for i = 17, 30 do
			list[i] = box(AWAY, V(1, 1, 1), i % 2 == 0 and s.main or s.core)
		end
		return list
	end,
	draw = function(list, at, r, t)
		for i = 0, 7 do -- a star is two crossed strokes; each has its own moment
			local life = t * 0.9 + i * 0.37
			local n, k = math.floor(life), life % 1
			local a, up = n * 2.4 + i * 0.79, (n * 0.31 + i * 0.27) % 1
			local d = r * (0.95 + 0.4 * (i % 2)) * math.sin(k * math.pi)
			local p = screen(CFrame.new(at.Position + V(math.sin(a), 0, math.cos(a)) * r * 1.6), r * (0.35 + 2.1 * up), 0)
			list[i * 2 + 1].Size, list[i * 2 + 1].CFrame = V(d * 0.13, r * 0.07, math.max(0.02, d)), p
			list[i * 2 + 2].Size, list[i * 2 + 2].CFrame = V(math.max(0.02, d * 0.7), r * 0.07, d * 0.13), p
		end
		for i = 0, 13 do -- two arms of seven pieces, thin at the end
			local arm, j = i % 2, i // 2
			local function spot(k: number): Vector3
				local a = -t * 4.2 + arm * math.pi + k * 0.34
				return at.Position + V(math.sin(a) * r * 1.75, r * (0.95 + 0.6 * math.sin(a + t)), math.cos(a) * r * 1.75)
			end
			local p, q = spot(j), spot(j + 1)
			local w = r * 0.2 * (1 - j / 7.5)
			list[17 + i].Size, list[17 + i].CFrame = V(w * 0.4, w, (q - p).Magnitude * 1.12), CFrame.lookAt((p + q) / 2, q)
		end
	end,
}

------------------------------------------------------------------ the aura
type Mote = { a: BasePart, b: BasePart }
type Aura = { hero: string, level: number, s: Style, rings: { BasePart }, motes: { Mote }, sign: { BasePart }, last: Vector3?, way: Vector3, shown: boolean, ghostAt: number }
local auras: { [Instance]: Aura } = {}

local function mote(style: string, color: Color3, core: Color3): Mote
	if style == "flame" then
		return { a = mesh("FX_Flame", AWAY, 0.1, color, 0), b = mesh("FX_Flame", AWAY, 0.1, core, 0) }
	elseif style == "spirit" then -- small silver rings standing on edge
		return { a = mesh("FX_Ring", AWAY, 0.1, color, 0), b = mesh("FX_Ring", AWAY, 0.1, core, 0) }
	end
	return { a = box(AWAY, V(0.16, 1.1, 0.16), color), b = box(AWAY, V(0.16, 0.9, 0.16), core) }
end
local function build(hero: string, level: number): Aura
	local s = styleOf(hero, level) :: Style
	local a: Aura = { hero = hero, level = level, s = s, shown = true, motes = {}, rings = {}, sign = s.sign and signs[s.sign].make(s) or {}, way = V(0, 0, -1), ghostAt = 0 }
	for i = 1, s.tier.Rings do
		a.rings[i] = mesh("FX_Ring", AWAY, 1, i == 2 and s.core or i == 3 and s.main:Lerp(INK, 0.35) or s.main, 0)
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
	for _, p in a.sign do
		fn(p)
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
	if a.s.sign then
		local d = a.last and floor - a.last or V(0, 0, 0)
		a.last = floor
		if d.Magnitude > 0.02 and d.Magnitude < 8 then
			local way = a.way:Lerp(V(d.X, 0, d.Z).Unit, 0.16)
			a.way = way.Magnitude > 0.2 and way.Unit or V(d.X, 0, d.Z).Unit
		end
		local sign = signs[a.s.sign]
		sign.draw(a.sign, CFrame.lookAt(floor, floor + (staged and lens or a.way)), radius * (staged and sign.Stage or 1), t)
		if staged then -- nothing of it passes between the lens and his face
			for _, p in a.sign do
				if p.Position.Y > floor.Y + radius * 0.4 and (p.Position - floor):Dot(lens) > radius * -0.1 then
					p.CFrame = AWAY
				end
			end
		end
	end
	local n = #a.motes
	for i, m in a.motes do
		local turn = t * 2.2 + i / n * math.pi * 2
		local spot = CFrame.new(floor) * CFrame.Angles(0, turn, 0) * CFrame.new(0, 0, -r * 1.02)
		if a.s.shape == "flame" then
			local h = radius * (0.5 + 0.14 * math.sin(t * 13 + i * 2))
			m.a.Size, m.b.Size = FLAME * V(0.3 * radius, h, 0.3 * radius), FLAME * V(0.17 * radius, h * 0.5, 0.17 * radius)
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

-- The colour of an A6 hero's flight at the boss; nil for everybody else.
function AwakeningFX.Tint(part: BasePart): Color3?
	local s = styleOf(part:GetAttribute("Hero"), part:GetAttribute("Awaken"))
	return s and s.tier.Awake and s.main or nil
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
-- No stroke stands right before the lens, wherever a scene takes it: the longer it is, the further off it has to be.
local function clearLens()
	local eye = (workspace.CurrentCamera :: Camera).CFrame.Position
	for _, pot in pots do
		for _, p in pot:GetChildren() do
			if p:IsA("BasePart") and p.Name ~= "FX_Ring" then
				p.LocalTransparencyModifier = (p.Position - eye).Magnitude < 2.5 + p.Size.Magnitude * 1.2 and 1 or 0
			end
		end
	end
end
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
function finish.laugh(cf, s) -- cloud boils up all round, and laughs in rings
	around(cf, 14, 6, function(at, i)
		local p = orb((at * CFrame.new(0, 1.5, 0)).Position, 1, i % 3 == 0 and s.main or s.core)
		FX.Tween(p, 0.4, { Size = V(1, 1, 1) * (i % 2 == 0 and 5 or 3.6), CFrame = at * CFrame.new(0, i % 2 == 0 and 3 or 7, -6) }, "Back")
		task.delay(0.55, function()
			FX.Fade(p, 0.4, { Size = V(0.05, 0.05, 0.05), CFrame = p.CFrame + V(0, 4, 0), Transparency = 0 }, "Quad", "In")
		end)
	end)
	for i = 0, 3 do
		task.delay(i * 0.09, ring, cf * CFrame.new(0, 0.5 + i * 0.3, 0), 2, 17 - i * 2, i % 2 == 0 and s.main or s.core, 0.5)
	end
end
function finish.nineblades(cf, s) -- nine swords, one after the other, points down
	around(cf, 9, 9, function(at, i)
		task.delay(i * 0.035, function()
			local lean = CFrame.Angles(0.22, 0, 0)
			local b = box(at * lean * CFrame.new(0, 24, 0), V(1.3, 11, 0.3), i % 3 == 0 and s.core or s.main)
			local g = box(at * lean * CFrame.new(0, 29, 0), V(3, 0.5, 0.6), deep(s))
			FX.Tween(b, 0.14, { CFrame = at * lean * CFrame.new(0, 5, 0) }, "Quad", "In")
			FX.Tween(g, 0.14, { CFrame = at * lean * CFrame.new(0, 10, 0) }, "Quad", "In")
			task.delay(0.55, function()
				FX.Fade(b, 0.3, { Size = V(0.04, 12, 0.04), Transparency = 0 }, "Quad", "In")
				FX.Fade(g, 0.3, { Size = V(0.04, 0.04, 0.04), Transparency = 0 }, "Quad", "In")
			end)
		end)
	end)
end
-- a cross of two strokes that rises and is gone
local function cross(cf: CFrame, size: number, up: number, color: Color3, t: number)
	for i = 1, 2 do
		local p = box(cf, i == 1 and V(size, size * 0.2, size * 0.3) or V(size * 0.3, size * 0.21, size), color)
		FX.Fade(p, t, { CFrame = cf + V(0, up, 0), Size = p.Size * 0.05, Transparency = 0 }, "Quad", "In")
	end
end
function finish.theatre(cf, s) -- the operating room lights up
	for i = 0, 2 do
		ring(cf * CFrame.new(0, 0.5 + i * 0.2, 0), 1, 18 - i * 5, i == 1 and s.core or s.main, 0.8 - i * 0.1, i == 1)
	end
	for i = -3, 3 do -- its grid
		for _, turn in { 0, math.pi / 2 } do
			local b = box(cf * CFrame.Angles(0, turn, 0) * CFrame.new(i * 4, 0.45, 0), V(0.22, 0.1, 2 * math.sqrt(170 - 16 * i * i)), s.main)
			FX.Fade(b, 0.9, { Size = V(0.02, 0.1, b.Size.Z), Transparency = 0 }, "Quad", "In")
		end
	end
	around(cf, 6, 9, function(at, i)
		cross(screen(at, 2 + i % 2 * 2, 0), 3.4, 9, s.core, 0.95)
	end)
end
function finish.pressure(cf, s) -- the air itself gives way
	for i = 0, 4 do
		task.delay(i * 0.06, ring, cf * CFrame.new(0, 0.5 + i * 1.4, 0), 2, 19 - i * 2.4, i % 2 == 0 and s.main or deep(s), 0.55, i == 0)
	end
	around(cf, 8, 15, function(at, i)
		bolt((cf * CFrame.new(0, 2, 0)).Position, at.Position + V(0, i % 2 == 0 and 3 or 10, 0), i % 2 == 0 and s.core or s.main, 0.6, i % 2 == 0 and 0.3 or 0.65)
	end)
end
function finish.blackfire(cf, s) -- black fire in a crimson edge
	around(cf, 8, 9, function(at, i)
		task.delay(i * 0.02, function()
			flameUp(at, 1.7, i % 2 == 0 and 5 or 7.5, s.main, 0.95)
			flameUp(at * CFrame.new(0, 0, 0.8), 1.1, i % 2 == 0 and 4 or 6, s.core, 0.95)
		end)
	end)
end
function finish.foxes(cf, s) -- nine tails fan out behind the blow
	for i = 1, 9 do
		local lean = (i - 5) * 0.24
		task.delay(math.abs(i - 5) * 0.03, function()
			for j = 1, 5 do
				local u = j / 5
				local spot = cf * CFrame.new(0, 1, -3) * CFrame.Angles(0, 0, -lean * (0.7 + 0.5 * u)) * CFrame.new(0, 17 * u, 0)
				local p = orb((cf * CFrame.new(0, 1, -3)).Position, 0.6, j == 5 and s.core or s.main)
				FX.Tween(p, 0.3, { CFrame = spot, Size = V(1, 1, 1) * (1.4 + 2.6 * math.sin(math.pi * u * 0.88)) }, "Back")
				task.delay(0.6, function()
					FX.Fade(p, 0.32, { Size = V(0.05, 0.05, 0.05), Transparency = 0 }, "Quad", "In")
				end)
			end
		end)
	end
end
function finish.bloodmoon(cf, s) -- the moon turns once over the boss
	local mid = facing((cf * CFrame.new(0, 13, 0)).Position, 8)
	for i = 0, 2 do
		local m = mesh("FX_Slash", mid * CFrame.new(0, i * 0.25, 0), V(1, 2, 1), i == 1 and s.core or i == 0 and s.main or deep(s), 0)
		local r = 12 - i * 2.6
		FX.Tween(m, 0.4, { Size = SLASH * V(r, 2, r), CFrame = mid * CFrame.new(0, i * 0.25, 0) * CFrame.Angles(0, 2.2 + i * 0.3, 0) * FX.FLIP }, "Back")
		task.delay(0.6, function()
			FX.Fade(m, 0.35, { Size = SLASH * V(r * 1.1, 2, 0.02), Transparency = 0 }, "Quad", "In")
		end)
	end
	around(cf, 7, 11, function(at, i)
		flameUp(at, 1.1, i % 2 == 0 and 4 or 6, i % 2 == 0 and s.core or s.main, 0.9)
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
	if tier.Awake and not data.Mimic and not s.keep then
		data.Color = s.main -- the scene paints its own fire, wind and light with this
		for i, key in { "FlameA", "FlameB", "FlameC" } do -- and the flames at his hand or foot
			rig:_dye(key, s.main:Lerp(s.core, (i - 1) * 0.5))
		end
	end
	local grand = tier.Awake and data.SkillKey == "R" and not data.Mimic
	local t0 = os.clock() - (data.Elapsed or 0)
	local hitAt: number = data.HitAt or data.Duration or 1
	task.spawn(function()
		RunService.RenderStepped:Wait()
		local aura = build(data.AwakenHero, data.Awaken)
		local punched, landed, pulse = false, false, 0
		local ground: number? = nil
		while SkillShow.Active and not data.Stop do
			local t = os.clock() - t0
			local size = rig.pose.scale / 0.77
			local feet = rig.pose.cf.Position - V(0, size, 0)
			ground = ground or feet.Y
			if math.abs(feet.Y - (ground :: number)) < 1.6 then -- it lies on the street, it does not fly along
				aura.shown = true
				local eye = (workspace.CurrentCamera :: Camera).CFrame.Position - feet
				local flat = V(eye.X, 0, eye.Z)
				lens, staged = flat.Magnitude > 0.1 and flat.Unit or PLAY_LENS, true
				draw(aura, feet, size, t)
				lens, staged = PLAY_LENS, false
			else
				hide(aura)
			end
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
			clearLens()
			RunService.RenderStepped:Wait()
		end
		scrap(aura)
	end)
end

------------------------------------------------------------------ A6 skills on the street
local kinds: { [string]: (Vector3, Color3, any) -> () } = {}

-- runs `each(age)` until `time` is over, not during somebody's scene; then `done`
local function play(time: number, each: (number, boolean) -> (), done: () -> ())
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local age = os.clock() - t0
		if age >= time then
			conn:Disconnect()
			done()
		else
			each(age, not SkillShow.Active)
		end
	end)
end

---- the endings of wave 3: figures that move, posed frame by frame
-- comes out of nothing, stands, and is wiped away: 0 to 1 to 0
local function swell(age: number, time: number): number
	return math.clamp(age / 0.22, 0.01, 1) * math.clamp((time - age) / 0.25, 0.01, 1)
end
local function figure(list: { BasePart }, time: number, pose: (number, number) -> ())
	pose(0, 0.01)
	play(time, function(age)
		pose(age, swell(age, time))
	end, function()
		for _, p in list do
			p:Destroy()
		end
	end)
end
local VIOLET = Color3.fromHex("A44BFF")
function finish.limitless(cf, s) -- blue and red run into each other and are violet
	local mid = (cf * CFrame.new(0, 10, 0)).Position
	local blue, red, both = orb(mid, 1, s.main), orb(mid, 1, s.core), orb(mid, 0.1, VIOLET)
	figure({ blue, red, both }, 1.15, function(age, k)
		local near = math.clamp(age / 0.34, 0, 1)
		for i, p in { blue, red } do
			local d = 5 * k * (1 - 0.75 * near)
			p.Size = V(d, d, d)
			p.CFrame = CFrame.new(mid) * CFrame.Angles(0, 0, near * 4 + i * math.pi) * CFrame.new(12 * (1 - near), 0, 0)
		end
		local d = age < 0.3 and 0.1 or 9 * k * (1 + 0.05 * math.sin(age * 40))
		both.Size = V(d, d, d)
	end)
	task.delay(0.34, function()
		local plane = facing(mid, 4)
		for i = 0, 3 do
			ring(plane * CFrame.new(0, i * 0.2, 0), 1, 20 - i * 3.4, i == 0 and VIOLET or i % 2 == 0 and s.main or s.core, 0.5 + i * 0.07, i == 0)
		end
	end)
end
function finish.wheel(cf, s) -- the wheel with eight handles turns, notch by notch
	local mid = facing((cf * CFrame.new(0, 11, 0)).Position, 7)
	local gold = Color3.fromHex("E9B93C")
	local list: { BasePart } = { mesh("FX_Ring", AWAY, 1, gold, 0), mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0) }
	for i = 1, 8 do
		table.insert(list, box(AWAY, V(1, 1, 1), gold))
		table.insert(list, orb(AWAY.Position, 1, i % 2 == 0 and s.main or gold))
	end
	figure(list, 1.2, function(age, k)
		local step = age * 6
		local turn = (math.floor(step) + math.min(1, step % 1 * 2.2)) * math.pi / 4 -- it jumps and rests
		local r = 10 * k
		for i, w in { 1, 0.62, 1.16 } do
			list[i].Size, list[i].CFrame = RING * V(r * w, 2, r * w), mid * CFrame.new(0, i * 0.1, 0)
		end
		for i = 1, 8 do
			local out = mid * CFrame.Angles(0, turn + i * math.pi / 4, 0)
			list[2 + i * 2].Size, list[2 + i * 2].CFrame = V(0.7 * k, 0.5, r * 1.12), out * CFrame.new(0, 0.2, -r * 0.66)
			list[3 + i * 2].Size, list[3 + i * 2].CFrame = V(1.7, 1.7, 1.7) * k, out * CFrame.new(0, 0.2, -r * 1.24)
		end
	end)
end
function finish.shrine(cf, s) -- the gate rises over the boss, then he is cut through it
	local list = gateParts(s)
	local face = facing(cf.Position, 9)
	figure(list, 1.2, function(age, k)
		gatePose(list, face * CFrame.new(0, 0, -14 * (1 - math.clamp(age / 0.2, 0, 1))), 24 * math.min(1, k * 1.3), 19 * k)
	end)
	local plane = facing((cf * CFrame.new(0, 9, 0)).Position, 0)
	for i = 1, 8 do
		task.delay(0.12 + i * 0.05, function()
			local c = box(plane * CFrame.new(rng:NextNumber(-5, 5), 0, rng:NextNumber(-5, 5)) * CFrame.Angles(0, i * 1.9, 0), V(i % 3 == 0 and 0.9 or 0.5, 0.2, 26), i % 3 == 0 and s.core or s.main)
			FX.Fade(c, 0.3, { Size = V(0.02, 0.1, 32), Transparency = 0 }, "Quad", "In")
		end)
	end
end
function finish.threearms(cf, s) -- staff, sword and spear come down together
	for kind = 1, 3 do
		local list = armParts(s, kind)
		local at = cf * CFrame.Angles(0, (kind - 2) * 1.1, 0) * CFrame.new(0, 0, 3) * CFrame.Angles(-math.pi / 2 - 0.3, 0, 0) -- points down, leans in
		figure(list, 0.95 + kind * 0.08, function(age, k)
			local fall = math.clamp((age - kind * 0.05) / 0.16, 0, 1)
			armPose(list, kind, at * CFrame.new(0, 0, 26 * (1 - fall) + 9), 18 * math.min(1, k * 1.4), 0)
		end)
		task.delay(0.16 + kind * 0.05, ring, cf * CFrame.new((kind - 2) * 5, 0.5, 0), 1, 9, kind == 2 and s.core or s.main, 0.42)
	end
	around(cf, 9, 13, function(at, i)
		bolt((cf * CFrame.new(0, 2, 0)).Position, at.Position + V(0, i % 2 == 0 and 2 or 9, 0), i % 3 == 0 and s.core or s.main, 0.55, 0.45)
	end)
end
-- one painted explosion: a ball of fire that turns to smoke
local function pop(at: Vector3, r: number, s: Style)
	local fire = orb(at, r * 0.4, s.main)
	FX.Fade(fire, 0.2, { Size = V(1, 1, 1) * r * 1.7, Transparency = 0 }, "Quart")
	ring(CFrame.new(at.X, FLOOR + 0.45, at.Z), r * 0.3, r, s.main, 0.32)
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2 + at.X
		local puff = orb(at + V(math.cos(a), 0, math.sin(a)) * r * 0.4, r * 0.5, i == 1 and deep(s) or s.core)
		FX.Tween(puff, 0.16, { Size = V(1, 1, 1) * r * 0.95 }, "Quad")
		task.delay(0.17, FX.Fade, puff, 0.34, { Size = V(0.05, 0.05, 0.05), CFrame = puff.CFrame + V(math.cos(a), 1.6, math.sin(a)) * r * 0.5, Transparency = 0 }, "Quad", "In")
	end
end
function finish.barrage(cf, s) -- one after the other, all round him, and the last one on top
	around(cf, 8, 8, function(at, i)
		task.delay(i * 0.045, pop, at.Position + V(0, i % 2 == 0 and 3 or 8, 0), i % 2 == 0 and 5 or 6.5, s)
	end)
	task.delay(0.42, pop, (cf * CFrame.new(0, 9, 2)).Position, 10, s)
end
-- a crystal that shoots out of the ground, stands and breaks off thin
local function crystal(cf: CFrame, w: number, h: number, color: Color3, t: number)
	local c = box(cf * CFrame.Angles(0, math.pi / 4, 0), V(w, 0.2, w), color)
	FX.Tween(c, 0.13, { Size = V(w, h, w), CFrame = cf * CFrame.new(0, h * 0.45, 0) * CFrame.Angles(0, math.pi / 4, 0) }, "Back")
	task.delay(t * 0.6, FX.Fade, c, t * 0.4, { Size = V(0.04, h * 1.1, 0.04), Transparency = 0 }, "Quad", "In")
end
local EMBER = Color3.fromHex("FFD27A")
function finish.twopoles(cf, s) -- a wall of ice on the left, a wall of fire on the right
	for i = 1, 7 do
		task.delay(i * 0.025, function()
			local x, z = 2 + i * 1.7, (i % 3 - 1) * 2.4
			local h = (i % 2 == 0 and 8 or 12) + i * 0.3
			crystal(cf * CFrame.new(-x, 0.2, z) * CFrame.Angles(0, 0, 0.12 + i * 0.05), 1.9, h, i % 3 == 0 and WHITE or s.main, 1.1)
			flameUp(cf * CFrame.new(x, 0, z) * CFrame.Angles(0, 0, -0.1 - i * 0.03), 1.8, h * 0.62, i % 3 == 0 and EMBER or s.core, 1.1)
		end)
	end
	ring(cf * CFrame.new(-1, 0.5, 0), 1, 17, s.main, 0.6)
	ring(cf * CFrame.new(1, 0.8, 0), 1, 14, s.core, 0.6)
end
function finish.smile(cf, s) -- the last thing the villain sees
	local list = smileParts(s)
	local face = facing((cf * CFrame.new(0, 13, 0)).Position, 6)
	figure(list, 1.25, function(age, k)
		smilePose(list, face * CFrame.new(0, 0, -1), 9.5 * k, math.clamp((age - 0.3) / 0.6, 0, 1))
	end)
	for i = 1, 16 do -- and the sun behind it
		local out = face * CFrame.new(0, -3, 0) * CFrame.Angles(0, i / 16 * math.pi * 2, 0)
		local ray = box(out * CFrame.new(0, 0, -11), V(i % 2 == 0 and 1.6 or 0.8, 0.2, 1), i % 2 == 0 and s.main or s.core)
		FX.Tween(ray, 0.25, { Size = V(ray.Size.X, 0.2, i % 2 == 0 and 13 or 8), CFrame = out * CFrame.new(0, 0, -19) }, "Back")
		task.delay(0.65, FX.Fade, ray, 0.35, { Size = V(0.03, 0.1, 15), Transparency = 0 }, "Quad", "In")
	end
end

---- the endings of wave 4
function finish.sundance(cf, s) -- fire runs along a figure of eight, and the sun stands over it
	for i = 1, 18 do
		local a = i / 18 * math.pi * 2
		task.delay(i * 0.022, function()
			flameUp(cf * CFrame.new(math.sin(a) * 13, 0, math.sin(a * 2) * 5.5), 1.4, 3.6 + 1.6 * math.abs(math.sin(a * 2)), i % 3 == 0 and s.core or s.main, 1)
		end)
	end
	local mid = facing((cf * CFrame.new(0, 13, 0)).Position, 8)
	local list = { mesh("FX_Shock", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0), mesh("FX_Shock", AWAY, 1, deep(s), 0) }
	figure(list, 1.25, function(age, k)
		for i, w in { 9, 5.4, 11.5 } do
			local base3 = i == 2 and RING or SHOCK
			list[i].Size, list[i].CFrame = base3 * V(w * k, 2, w * k), mid * CFrame.new(0, i == 3 and -0.3 or i * 0.1, 0) * CFrame.Angles(0, age * (i == 3 and -2 or 2), 0)
		end
	end)
end
function finish.thundergod(cf, s) -- the sky comes down in eight bolts, the last one as thick as a tree
	for i = 1, 7 do
		task.delay(i * 0.04, function()
			local a = i / 7 * math.pi * 2
			local foot = (cf * CFrame.new(math.sin(a) * 11, 0.5, math.cos(a) * 7)).Position
			bolt(foot + V(rng:NextNumber(-3, 3), 30, 0), foot, i % 2 == 0 and s.core or s.main, 0.55, 0.45)
			ring(foot, 0.5, 5, s.main, 0.35)
		end)
	end
	task.delay(0.3, function()
		local foot = (cf * CFrame.new(0, 0.5, 0)).Position
		bolt(foot + V(1, 36, -1), foot, s.main, 0.7, 1.5)
		bolt(foot + V(1, 36, 0), foot + V(0, 0, 1), s.core, 0.6, 0.7)
		for i = 0, 2 do
			ring(foot + V(0, i * 0.3, 0), 1, 17 - i * 4, i == 1 and s.core or s.main, 0.5 + i * 0.08, i == 0)
		end
		FX.Sound("zap", 0.6, 1.2)
	end)
end
function finish.redgod(cf, s) -- a pillar of crimson that tears the street up with it
	around(cf, 12, 7, function(at, i)
		task.delay(i % 3 * 0.05, flameUp, at * CFrame.Angles(0.1, 0, 0), 2.1, i % 3 == 0 and 11 or i % 2 == 0 and 7.5 or 9, i % 3 == 0 and s.core or i % 3 == 1 and s.main or deep(s), 1.1)
	end)
	for i = 0, 4 do
		task.delay(i * 0.09, ring, cf * CFrame.new(0, 0.6 + i * 4, 0), 3, 14 - i * 1.4, i % 2 == 0 and s.main or s.core, 0.5, i == 0)
	end
	around(cf, 9, 15, function(at, i)
		bolt((cf * CFrame.new(0, 3, 0)).Position, at.Position + V(0, i % 3 * 6 + 2, 0), i % 2 == 0 and s.core or s.main, 0.65, 0.45)
	end)
end
function finish.royal(cf, s) -- three pillars of gold in violet edges, and the crown comes down on them
	for i = -1, 1 do
		task.delay(math.abs(i) * 0.09, function()
			local foot = cf * CFrame.new(i * 8, 0, i == 0 and -2 or 0) * CFrame.Angles(0, 0, -i * 0.16)
			for j, look in { { s.main, i == 0 and 4 or 2.6 }, { s.core, i == 0 and 2.4 or 1.4 } } do
				local w = look[2] :: number
				local p = box(foot * CFrame.new(0, 0.5, j * 0.5), V(w, 0.4, w), look[1] :: Color3)
				FX.Tween(p, 0.16, { Size = V(w, 34, w), CFrame = foot * CFrame.new(0, 17, j * 0.5) }, "Quad")
				task.delay(0.62, FX.Fade, p, 0.3, { Size = V(0.04, 36, 0.04), Transparency = 0 }, "Quad", "In")
			end
			ring(foot * CFrame.new(0, 0.5, 0), 1, i == 0 and 15 or 8, i == 0 and s.main or s.core, 0.5, i == 0)
		end)
	end
	local crown = crownParts(s)
	figure(crown, 1.25, function(age, k)
		crownPose(crown, cf * CFrame.new(0, 13 + 14 * (1 - math.clamp(age / 0.25, 0, 1)), 3) * CFrame.Angles(0.35, 0, 0), 11 * k, age * 1.6)
	end)
end
-- red runes torn out of something, spinning off in the plane of `cf`
local function runeBits(cf: CFrame, r: number, n: number, s: Style, t: number)
	for i = 1, n do
		local out = cf * CFrame.Angles(0, i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2), 0)
		local w = r * rng:NextNumber(0.07, 0.12)
		for j = 1, 2 do
			local p = box(out * CFrame.new(0, j * 0.1, -r * 0.25) * CFrame.Angles(0, j == 1 and 0.3 or 1.3, 0), j == 1 and V(w, 0.24, w * 4) or V(w, 0.26, w * 2.6), i % 3 == 0 and s.core or s.main)
			FX.Fade(p, t * rng:NextNumber(0.8, 1.15), { CFrame = out * CFrame.new(0, j * 0.1, -r * rng:NextNumber(0.85, 1.2)) * CFrame.Angles(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), 0), Size = V(0.03, 0.03, w * 1.4), Transparency = 0 }, "Quad")
		end
	end
end
function finish.runebreak(cf, s) -- the black blade falls out of the sky and everything written breaks
	local sword = swordParts(s)
	local face = facing((cf * CFrame.new(0, 1, 0)).Position, 5) * CFrame.Angles(0, math.pi, 0) -- point down
	figure(sword, 1.15, function(age, k)
		local fall = math.clamp(age / 0.17, 0, 1) ^ 2
		swordPose(sword, face * CFrame.new(0, 0, -25 - 24 * (1 - fall)), 25 * math.min(1, k * 1.5), math.clamp((age - 0.5) / 0.4, 0, 1) * 1.2, age)
	end)
	task.delay(0.17, function()
		runeBits(facing((cf * CFrame.new(0, 8, 0)).Position, 4), 17, 14, s, 0.75)
		for i = 0, 2 do
			ring(cf * CFrame.new(0, 0.5 + i * 0.25, 0), 1, 18 - i * 4.5, i == 1 and s.core or s.main, 0.45 + i * 0.08, i == 0)
		end
		around(cf, 8, 14, function(at, i) -- the street cracks
			bolt((cf * CFrame.new(0, 0.6, 0)).Position, at.Position + V(0, 0.6, 0), i % 2 == 0 and s.core or s.main, 0.7, 0.4)
		end)
	end)
end
function finish.cyclone(cf, s) -- a tower of wind, wider and wider, with the spirit's ribbons in it
	local list: { BasePart } = {}
	for i = 1, 9 do
		list[i] = mesh("FX_Ring", AWAY, 1, i % 2 == 0 and s.core or s.main, 0)
	end
	for i = 10, 17 do
		list[i] = mesh("FX_Slash", AWAY, 1, i % 2 == 0 and s.core or deep(s), 0)
	end
	figure(list, 1.3, function(age, k)
		for i = 1, 9 do
			local w = (2.2 + i * 1.05) * k
			list[i].Size = RING * V(w, 2.5, w)
			list[i].CFrame = cf * CFrame.new(math.sin(age * 9 + i * 0.7) * 0.9, i * 2.3 * k, math.cos(age * 9 + i * 0.7) * 0.9) * CFrame.Angles(0.12 * math.sin(age * 11 + i), age * 9, 0.12)
		end
		for i = 1, 8 do
			local up = (i / 8 + age * 0.7) % 1
			local w = (4 + 8 * up) * k
			list[9 + i].Size = SLASH * V(w, 2, w * 0.6)
			list[9 + i].CFrame = cf * CFrame.Angles(0, age * 13 + i * 2.4, 0) * CFrame.new(0, 21 * up * k, w * 0.8)
		end
	end)
end
-- One great fist, 2 parts: knuckles to -Z of `cf`, a dark one behind the bright one.
local function fistPose(list: { BasePart }, cf: CFrame, size: number)
	list[1].Size, list[1].CFrame = FISTS * size, cf * FX.FLIP
	list[2].Size, list[2].CFrame = FISTS * size * 0.92, cf * CFrame.new(size * 0.5, -size * 0.4, size * 1.5) * FX.FLIP
end
local function fistParts(s: Style, swap: boolean?): { BasePart }
	return { mesh("GiantFist", AWAY, 0.1, swap and s.core or s.main, 0), mesh("GiantFist", AWAY, 0.1, swap and s.main or s.core, 0) }
end
function finish.starfall(cf, s) -- his star behind the boss, turning to its negative and back, fists out of every point
	local list = starParts(s)
	local mid = facing((cf * CFrame.new(0, 12, 0)).Position, 7)
	figure(list, 1.25, function(age, k)
		starPose(list, mid, 14 * math.min(1, k * 1.2), math.floor(age * 6) % 2 == 1, 0.25 * (1 - math.clamp(age / 0.3, 0, 1)))
	end)
	for i = 0, 4 do
		task.delay(0.1 + i * 0.05, function()
			local out = mid * CFrame.Angles(0, i * math.pi * 0.4, 0) * CFrame.new(0, 1.2, 15)
			local hit = (mid * CFrame.new(0, 1.2, 0)).Position
			local fist = fistParts(s, i % 2 == 1)
			figure(fist, 0.5, function(age, k)
				local go = math.clamp(age / 0.16, 0, 1) ^ 2
				fistPose(fist, CFrame.lookAt(out.Position:Lerp(hit, go * 0.7), hit), 0.95 * math.min(1, k * 1.5))
			end)
		end)
	end
	for i = 0, 2 do
		task.delay(0.26 + i * 0.07, ring, mid * CFrame.new(0, 0.6, 0), 2, 19 - i * 4, i == 1 and s.core or s.main, 0.45, i == 0)
	end
end
function finish.clock(cf, s) -- a clock as large as the boss. It stops; twelve knives go to the middle
	local mid = facing((cf * CFrame.new(0, 12, 0)).Position, 7)
	local list: { BasePart } = { mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0), box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.main) }
	for i = 5, 16 do
		list[i] = box(AWAY, V(1, 1, 1), i % 3 == 2 and s.core or s.main)
	end
	figure(list, 1.3, function(age, k)
		local r = 12.5 * k
		local run = 1 - (1 - math.clamp(age / 0.5, 0, 1)) ^ 3 -- the hands race and stand still
		list[1].Size, list[1].CFrame = RING * V(r, 2, r), mid
		list[2].Size, list[2].CFrame = RING * V(r * 0.88, 2, r * 0.88), mid * CFrame.new(0, 0.1, 0)
		for i, hand in { { 0.5, 1, 1.1 }, { 0.78, 12, 0.6 } } do
			local l = r * hand[1]
			list[2 + i].Size, list[2 + i].CFrame = V(hand[3] * k, 0.4, l), mid * CFrame.new(0, 0.3 + i * 0.1, 0) * CFrame.Angles(0, run * hand[2] * 0.55 + (i == 1 and 0.6 or 0), 0) * CFrame.new(0, 0, l * 0.45)
		end
		for i = 1, 12 do
			local big = i % 3 == 0
			list[4 + i].Size = V((big and 0.9 or 0.45) * k, 0.3, (big and 2.4 or 1.4) * k)
			list[4 + i].CFrame = mid * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, i * math.pi / 6, 0) * CFrame.new(0, 0, r * 0.76)
		end
	end)
	for i = 1, 12 do
		local knife = knifeParts(s)
		local out = mid * CFrame.new(0, 1, 0) * CFrame.Angles(0, i * math.pi / 6 + 0.26, 0)
		figure(knife, 1, function(age, k)
			local go = math.clamp((age - 0.5 - i * 0.012) / 0.12, 0, 1) ^ 2
			knifePose(knife, out * CFrame.new(0, 0, 16 - 13 * go), 5 * math.min(1, k * 1.4), mid.RightVector * 0.5 - mid.UpVector * 0.4)
		end)
	end
	task.delay(0.64, function()
		ring(mid * CFrame.new(0, 1.2, 0), 1, 16, s.main, 0.4, true)
		ring(mid * CFrame.new(0, 1.3, 0), 1, 11, s.core, 0.45)
	end)
end

---- the endings of wave 5
function finish.eclipse(cf, s) -- a black sun with a burning edge, and the moon that covered it breaks in two
	local mid = facing((cf * CFrame.new(0, 13, 0)).Position, 8)
	local list = { orb(AWAY.Position, 1, INK), mesh("FX_Shock", AWAY, 1, s.core, 0), mesh("FX_Ring", AWAY, 1, s.core, 0) }
	figure(list, 1.3, function(age, k)
		list[1].Size, list[1].CFrame = V(19, 1, 19) * k, mid * CFrame.new(0, -0.4, 0)
		list[2].Size, list[2].CFrame = SHOCK * V(12.5 * k, 2, 12.5 * k), mid * CFrame.new(0, -0.9, 0) * CFrame.Angles(0, age * 0.8, 0)
		list[3].Size, list[3].CFrame = RING * V(10.4 * k, 3, 10.4 * k), mid
	end)
	for side = -1, 1, 2 do
		local moon = moonParts(s)
		figure(moon, 1.1, function(age, k)
			local go = 1 - (1 - math.clamp((age - 0.28) / 0.6, 0, 1)) ^ 2
			moonPose(moon, mid * CFrame.new(side * 17 * go, 1.2, -3 * go), 10 * math.min(1, k * 1.3) * (1 - 0.35 * go), side * (math.pi / 2 + 0.7 * go))
		end)
	end
	task.delay(0.28, function()
		ring(cf * CFrame.new(0, 0.5, 0), 2, 19, s.main, 0.5, true)
		ring(cf * CFrame.new(0, 0.8, 0), 1, 14, s.core, 0.55)
	end)
end
function finish.snowfall(cf, s) -- the largest crystal of all, and the street freezes up round the boss
	local mid = facing((cf * CFrame.new(0, 13, 0)).Position, 6)
	local list = flakeParts(s)
	figure(list, 1.3, function(age, k)
		flakePose(list, mid, 14 * k, 0.9 * (1 - math.clamp(age / 0.45, 0, 1)) ^ 2)
	end)
	around(cf, 12, 13, function(at, i)
		task.delay(i % 4 * 0.05, crystal, at * CFrame.Angles(-0.25, 0, 0), 1.7, i % 3 == 0 and 11 or i % 2 == 0 and 5.5 or 8, i % 3 == 0 and s.core or s.main, 1.15)
	end)
	for i = 0, 2 do
		ring(mid * CFrame.new(0, 0.5 + i * 0.2, 0), 2, 18 - i * 4, i == 1 and s.core or s.main, 0.5 + i * 0.09, i == 0)
	end
end
function finish.bladestorm(cf, s) -- fourteen cuts from every side in half a second, inside three hoops of cable
	local mid = facing((cf * CFrame.new(0, 11, 0)).Position, -3)
	for i = 1, 14 do
		task.delay(i * 0.032, function()
			local cut = mid * CFrame.new(rng:NextNumber(-4, 4), i * 0.06, rng:NextNumber(-4, 4)) * CFrame.Angles(0, i * 2.4, 0)
			local w = i % 3 == 0 and 1.1 or 0.65
			local p = box(cut, V(w, 0.2, 4), i % 3 == 0 and s.core or i % 3 == 1 and s.main or INK)
			FX.Tween(p, 0.09, { Size = V(w, 0.2, 27) }, "Quad")
			task.delay(0.16, FX.Fade, p, 0.3, { Size = V(0.03, 0.1, 32), Transparency = 0 }, "Quad", "In")
		end)
	end
	local list = many(3, function(i)
		return mesh("FX_Ring", AWAY, 1, i == 2 and s.core or s.main, 0)
	end)
	local blades = { bladeParts(s), bladeParts(s) }
	figure(list, 1.2, function(age, k)
		for i = 1, 3 do
			local w = (10 + i * 1.6) * k
			list[i].Size, list[i].CFrame = RING * V(w, 3, w), cf * CFrame.new(0, 11, 0) * CFrame.Angles(0, age * (i % 2 == 0 and 7 or -6) + i, 0) * CFrame.Angles(0.5 + i * 0.3, 0, 0)
		end
	end)
	for i, blade in blades do -- and the pair of them stays standing, crossed
		figure(blade, 1.2, function(age, k)
			local side = i == 1 and 1 or -1
			local fall = 1 - math.clamp((age - 0.4) / 0.14, 0, 1)
			bladePose(blade, mid * CFrame.Angles(0, side * 0.75, 0) * CFrame.new(0, 1.4 + i * 0.3, 18 * fall), 23 * math.min(1, k * 1.3) * (age < 0.35 and 0.01 or 1))
		end)
	end
end
function finish.wallbreak(cf, s) -- a wall rises behind the boss, somebody roars, and there is no wall
	local mid = facing((cf * CFrame.new(0, 11, 0)).Position, 7)
	for row = -2, 2 do
		for col = -3, 3 do
			local spot = mid * CFrame.new(col * 4.6 + (row % 2 == 0 and 1.15 or -1.15), 0, row * 3.6)
			local color = (row * 3 + col) % 4 == 0 and s.core or (row + col) % 2 == 0 and s.main or deep(s)
			local p = box(spot * CFrame.new(0, 0, -16), V(4.3, 1.4, 3.3), color)
			FX.Tween(p, 0.16, { CFrame = spot }, "Quad")
			task.delay(0.36 + rng:NextNumber(0, 0.05), function()
				local out = V(col * 4.6, 0, row * 3.6)
				local way = out.Magnitude > 1 and out.Unit or V(0, 0, 1)
				FX.Fade(p, rng:NextNumber(0.5, 0.75), { CFrame = spot * CFrame.new(way * rng:NextNumber(12, 20) + V(0, rng:NextNumber(2, 9), 0)) * CFrame.Angles(rng:NextNumber(-4, 4), rng:NextNumber(-4, 4), 0), Size = V(0.3, 0.2, 0.3), Transparency = 0 }, "Quad")
			end)
		end
	end
	task.delay(0.34, function()
		for i = 0, 4 do -- the roar
			task.delay(i * 0.07, ring, mid * CFrame.new(0, 1.8 + i * 0.2, 0), 1.5, 21 - i * 2, i % 2 == 0 and s.main or s.core, 0.5, i == 0)
		end
		around(cf, 8, 9, function(at, i)
			flameUp(at, 2.6, i % 2 == 0 and 8 or 5.5, i % 2 == 0 and s.core or s.main, 0.95)
		end)
		FX.Shake(1.4)
	end)
end
function finish.threehands(cf, s) -- rock! scissors! paper! each larger than the last
	local mid = facing((cf * CFrame.new(0, 12, 0)).Position, 0)
	for i = 1, 3 do
		task.delay((i - 1) * 0.17, function()
			local list = handParts(s, i)
			local spot = mid * CFrame.new((2 - i) * 13, 2, i == 2 and 5 or 0)
			local w = 10 + i
			figure(list, 1.35 - i * 0.12, function(age, k)
				handPose(list, i, spot * CFrame.new(0, 14 * (1 - math.clamp(age / 0.12, 0, 1)), 0), w * k, age)
			end)
			task.delay(0.1, function()
				ring(spot, 1, 9, i % 2 == 0 and s.core or s.main, 0.4, true)
				shards(spot, 8, 9, s, 0.4)
				FX.Sound("punch", 0.8 + i * 0.15, 0.8)
			end)
		end)
	end
end
function finish.thunderclaw(cf, s) -- five claws of lightning tear down across the boss, then five back
	local mid = facing((cf * CFrame.new(0, 11, 0)).Position, -3)
	for pass = 0, 1 do
		task.delay(pass * 0.2, function()
			local side = pass == 0 and 1 or -1
			for i = -2, 2 do
				local bow = 12 - math.abs(i) * 1.4
				local a = (mid * CFrame.new(side * bow + i * 3, 0.5, bow)).Position
				local b = (mid * CFrame.new(-side * bow + i * 3, 0.5, -bow)).Position
				bolt(a, b, pass == 0 and s.main or s.core, 0.75, 0.75 - math.abs(i) * 0.1)
			end
			ring(mid, 2, 17, pass == 0 and s.core or s.main, 0.4, pass == 1)
			FX.Sound("zap", 0.9 + pass * 0.3, 1.1)
		end)
	end
	local foot = (cf * CFrame.new(0, 0.6, 0)).Position
	task.delay(0.36, function()
		around(cf, 10, 16, function(at, i)
			bolt(foot, at.Position + V(0, i % 2 * 3, 0), i % 2 == 0 and s.core or s.main, 0.6, 0.4)
		end)
	end)
end
function finish.throne(cf, s) -- the street turns to shadow, his army stands up out of it, and over them the king
	local pool = { orb(AWAY.Position, 1, INK), orb(AWAY.Position, 1, deep(s)) }
	figure(pool, 1.35, function(_, k)
		pool[1].Size, pool[1].CFrame = V(42 * k, 0.5, 34 * k), cf * CFrame.new(0, 0.2, 2)
		pool[2].Size, pool[2].CFrame = V(35 * k, 0.5, 27 * k), cf * CFrame.new(0, 0.32, 2)
	end)
	around(cf, 10, 13, function(at, i)
		local man = { mesh("FX_Flame", AWAY, 0.1, i % 2 == 0 and deep(s) or INK, 0), box(AWAY, V(1, 1, 1), s.core), box(AWAY, V(1, 1, 1), s.core) }
		figure(man, 1.2, function(age, k)
			local h = 3.6 * math.clamp((age - i % 3 * 0.05) / 0.2, 0.01, 1) * k
			local spot = cf * CFrame.new(cf:PointToObjectSpace(at.Position))
			man[1].Size, man[1].CFrame = FLAME * V(1.5 * k, h, 1.2 * k), spot * CFrame.new(0, h, 0)
			for j = 1, 2 do
				man[1 + j].Size, man[1 + j].CFrame = V(0.75, 0.28, 0.3) * k, spot * CFrame.new(j == 1 and 0.6 or -0.6, h * 1.05, 1.9)
			end
		end)
	end)
	local king = facing((cf * CFrame.new(0, 13, 0)).Position, 7)
	local body = many(7, function(i)
		return mesh("FX_Flame", AWAY, 0.1, i % 2 == 0 and s.main or deep(s), 0)
	end)
	figure(body, 1.3, function(age, k)
		for i = 1, 7 do
			local h = (9.5 - 1.6 * math.abs(i - 4)) * k * (1 + 0.07 * math.sin(age * 16 + i * 2))
			body[i].Size, body[i].CFrame = FLAME * V(2.6 * k, h, 1), king * CFrame.new((i - 4) * 4, 0, h - 13) * CFrame.Angles(math.pi / 2, 0, 0)
		end
	end)
	local eyes = many(2, function()
		return box(AWAY, V(1, 1, 1), s.core)
	end)
	figure(eyes, 1.25, function(age, k)
		for i = 1, 2 do
			local side = i == 1 and 1 or -1
			eyes[i].Size, eyes[i].CFrame = V(4.2 * k, 0.4, 1.3 * k * math.clamp((age - 0.25) / 0.12, 0.02, 1)), king * CFrame.new(side * 3.6, 3.5, 2) * CFrame.Angles(0, side * 0.35, 0)
		end
	end)
end
-- a star of four points, `d` high, in the plane of `face`; wiped away by itself
local function glint(face: CFrame, d: number, color: Color3, t: number)
	for i = 1, 2 do
		local long = i == 1 and d or d * 0.66
		local p = box(face * CFrame.Angles(0, i == 1 and 0 or math.pi / 2, 0), V(d * 0.13, 0.12, d * 0.1), color)
		FX.Tween(p, t * 0.3, { Size = V(d * 0.13, 0.12, long) }, "Back")
		task.delay(t * 0.5, FX.Fade, p, t * 0.5, { Size = V(0.02, 0.08, long * 1.15), Transparency = 0 }, "Quad", "In")
	end
end
function finish.lightdance(cf, s) -- line after line of light, each across the one before, until the boss stands in a lattice
	local mid = facing((cf * CFrame.new(0, 12, 0)).Position, -2)
	for i = 0, 7 do
		task.delay(i * 0.05, function()
			local line = mid * CFrame.Angles(0, (i % 2 == 0 and 0.785 or -0.785), 0) * CFrame.new((i // 2 - 1.5) * 5.6, i * 0.05, 0)
			local p = box(line * CFrame.new(0, 0, -15), V(0.9, 0.24, 1), i % 2 == 0 and s.main or s.core)
			FX.Tween(p, 0.13, { Size = V(0.9, 0.24, 31), CFrame = line }, "Quad")
			task.delay(0.66 - i * 0.03, FX.Fade, p, 0.3, { Size = V(0.03, 0.1, 35), Transparency = 0 }, "Quad", "In")
		end)
	end
	task.delay(0.42, function()
		glint(mid * CFrame.new(0, 1.2, 0), 27, s.core, 0.7)
		for i = 1, 12 do
			task.delay(i * 0.025, glint, mid * CFrame.new(rng:NextNumber(-15, 15), 1.5, rng:NextNumber(-10, 10)), rng:NextNumber(3, 7), i % 2 == 0 and s.main or s.core, 0.6)
		end
		ring(cf * CFrame.new(0, 0.5, 0), 2, 18, s.main, 0.5, true)
		ring(cf * CFrame.new(0, 0.8, 0), 1, 13, s.core, 0.55)
	end)
end

function kinds.awburn(_, color, d) -- indigo fire that stays on a block
	local list = {}
	for i, p in d.Points do
		if i > 24 then
			break
		end
		local cf = CFrame.new(p.X, FLOOR + 2.4, p.Z)
		table.insert(list, { cf = cf, a = mesh("FX_Flame", cf, 0.1, color, 0), b = mesh("FX_Flame", cf, 0.1, d.Core, 0), n = rng:NextNumber(0, 6) })
	end
	play(d.Time or 2, function(age, on)
		local size = math.min(1, age * 6) * math.min(1, ((d.Time or 2) - age) * 4)
		for _, f in list do
			local h = size * (0.8 + 0.18 * math.sin(age * 17 + f.n))
			f.a.Size, f.b.Size = FLAME * V(0.75 * size, h, 0.75 * size), FLAME * V(0.42 * size, h * 0.62, 0.42 * size)
			local cf = on and f.cf * CFrame.Angles(0, age * 5 + f.n, 0) or AWAY
			f.a.CFrame, f.b.CFrame = cf, cf
		end
	end, function()
		for _, f in list do
			f.a:Destroy()
			f.b:Destroy()
		end
	end)
	FX.Sound("charge", 1.5, 0.35)
end

function kinds.awflash(at, _, d) -- the perfect black flash
	local spec = Awakening.Heroes.PinkBrawler
	local p = V(at.X, FLOOR + 2.4, at.Z)
	ring(p, 0.5, d.Radius, spec.Color, 0.3)
	ring(p + V(0, 0.2, 0), 0.3, d.Radius * 0.7, spec.Core, 0.36)
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local out = V(math.cos(a), rng:NextNumber(0.05, 0.5), math.sin(a)) * d.Radius
		bolt(p, p + out, i % 2 == 0 and spec.Core or spec.Color, 0.32, 0.34)
	end
	FX.Sound("slash", 0.7, 0.9)
	FX.Shake(0.5)
end

function kinds.awsun(at, _, d) -- the second sun
	local spec = Awakening.Heroes.BlazingBrother
	local spot = V(at.X, FLOOR + 8, at.Z)
	local ball = FX.Ball(spot, 1, spec.Color, 0, MATTE)
	local core = FX.Ball(spot, 1, spec.Core, 0, MATTE)
	local edge = mesh("FX_Ring", AWAY, 1, spec.Color, 0.1)
	local tongues = {}
	for i = 1, 7 do
		tongues[i] = mesh("FX_Flame", AWAY, 0.1, i % 2 == 0 and Color3.fromHex("FFC24A") or spec.Color, 0)
	end
	local beat = 0
	play(d.Duration, function(age, on)
		local size = math.min(1, age * 4) * math.min(1, (d.Duration - age) * 4)
		local throb = 1 + 0.05 * math.sin(age * 9)
		ball.Size, core.Size = V(1, 1, 1) * 4.4 * size * throb, V(1, 1, 1) * 3 * size * throb
		-- the white heart shows as a disc: it leans out of the ball towards the camera
		local eye = (workspace.CurrentCamera :: Camera).CFrame.Position
		ball.CFrame = on and CFrame.new(spot) or AWAY
		core.CFrame = on and CFrame.new(spot + (eye - spot).Unit * 1.1 * size) or AWAY
		edge.Size = RING * V(d.Radius * size, 1, d.Radius * size)
		edge.CFrame = on and CFrame.new(spot.X, FLOOR + 0.3, spot.Z) or AWAY
		for i, f in tongues do
			local w = size * (0.55 + 0.1 * math.sin(age * 15 + i))
			f.Size = FLAME * V(w, w * 1.25, w)
			f.CFrame = on and CFrame.new(spot) * CFrame.Angles(0, age * 1.6, 0) * CFrame.Angles(0, 0, i / 7 * math.pi * 2) * CFrame.new(0, 1.7 * size, 0) or AWAY
		end
		if on and math.floor(age) > beat then
			beat = math.floor(age)
			ring(V(spot.X, FLOOR + 0.4, spot.Z), 1, d.Radius, spec.Core, 0.45)
		end
	end, function()
		for _, x in { ball, core, edge } :: { BasePart } do
			x:Destroy()
		end
		for _, f in tongues do
			f:Destroy()
		end
	end)
	FX.Sound("charge", 0.8, 0.7)
end

function kinds.awfist(at, _, d) -- a hundred percent, for a moment
	local spec = Awakening.Heroes.GreenHeir
	local p = V(at.X, FLOOR + 1.6, at.Z)
	ring(p, 0.6, d.Radius, spec.Color, 0.4)
	ring(p + V(0, 0.3, 0), 0.4, d.Radius * 0.6, spec.Core, 0.45)
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2
		bolt(p, p + V(math.cos(a), 0.45, math.sin(a)) * d.Radius * 0.9, i % 3 == 0 and spec.Core or spec.Color, 0.4, 0.3)
	end
	FX.Sound("charge", 1.1, 0.8)
	FX.Shake(0.6)
end

function kinds.awwarp(at, _, d) -- out here, in there
	local spec = Awakening.Heroes.MaskedNinja
	local a, b = V(at.X, FLOOR + 2, at.Z), V(d.To.X, FLOOR + 2, d.To.Z)
	for i, p in { a, b } do
		ring(p, i == 1 and 4.5 or 0.5, i == 1 and 0.4 or 5.5, spec.Color, 0.35)
		ring(p + V(0, 0.2, 0), i == 1 and 3 or 0.3, i == 1 and 0.3 or 3.6, spec.Core, 0.3)
	end
	bolt(a, b, spec.Color, 0.35, 0.42)
	bolt(a, b, spec.Core, 0.28, 0.2)
	FX.Sound("slash", 1.4, 0.8)
end

-- the ring's silver-violet edge, on top of what the domain and the spirit already draw
local function cursed(at: Vector3, radius: number)
	local spec = Awakening.Heroes.HauntedSwordsman
	ring(V(at.X, FLOOR + 0.45, at.Z), 1, radius, spec.Core, 0.7)
	ring(V(at.X, FLOOR + 0.6, at.Z), 0.6, radius * 0.86, spec.Color, 0.85)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		local p = V(at.X, FLOOR + 1, at.Z) + V(math.cos(a), 0, math.sin(a)) * radius * 0.8
		local m = mesh("FX_Ring", CFrame.new(p) * CFrame.Angles(math.pi / 2, 0, a), 0.7, i % 2 == 0 and spec.Core or spec.Color, 0)
		FX.Fade(m, 1.1, { CFrame = m.CFrame + V(0, 6, 0) }, "Quad")
	end
end
---- wave 2
local ofMate = false -- เอฟเฟกต์ที่กำลังเริ่มวาดเป็นของเพื่อน
local function own(hero: string): Style
	return dull(styleOf(hero, Awakening.MAX_LEVEL), ofMate) :: Style
end
local function on(at: Vector3, up: number): Vector3
	return V(at.X, FLOOR + up, at.Z)
end

function kinds.awlaugh(at, _, d) -- he does not shrink back, he laughs
	local s = own("RubberCaptain")
	for i = 0, 2 do
		task.delay(i * 0.1, ring, on(at, 0.4 + i * 0.15), 1, d.Radius * (1.5 - i * 0.25), i % 2 == 0 and s.main or s.core, 0.45)
	end
	for i = 1, 10 do
		local a = i / 10 * math.pi * 2
		local p = orb(on(at, 1.4), 0.8, i % 3 == 0 and s.main or s.core)
		FX.Fade(p, 0.6, { CFrame = CFrame.new(on(at, 2 + i % 3) + V(math.cos(a), 0, math.sin(a)) * d.Radius), Size = V(1, 1, 1) * 0.1, Transparency = 0 }, "Quad")
	end
	FX.Sound("jump", 0.5, 1.3)
	FX.Shake(0.8)
end

function kinds.awblade(at, _, d) -- one of the three swords of shadow
	local s = own("TriplePirate")
	local spot, turn = on(at, 0), CFrame.Angles(0, (d.Index or 1) * 2.1, 0)
	local lean = CFrame.new(spot) * turn * CFrame.Angles(0.45, 0, 0)
	local parts = { { box(AWAY, V(1.1, 8, 0.28), s.main), 4.2 }, { box(AWAY, V(0.35, 7.6, 0.34), s.core), 4.2 }, { box(AWAY, V(2.6, 0.45, 0.6), deep(s)), 8.2 } }
	for _, p in parts do
		local b = p[1] :: Part
		b.CFrame = lean * CFrame.new(0, (p[2] :: number) + 17, 0)
		FX.Tween(b, d.Time, { CFrame = lean * CFrame.new(0, p[2] :: number, 0) }, "Quad", "In")
	end
	task.delay(d.Time, function()
		for i = -1, 1, 2 do -- the cut it leaves, corner to corner
			local out = (CFrame.new(spot) * turn * CFrame.Angles(0, i * 0.8, 0)).LookVector * d.Radius
			local cut = box(CFrame.lookAt(spot + V(0, 1.6, 0), spot + V(0, 1.6, 0) + out), V(0.7, 0.16, d.Radius * 2), i == 1 and s.main or s.core)
			FX.Fade(cut, 0.34, { Size = V(0.02, 0.1, d.Radius * 2.5), Transparency = 0 }, "Quad", "In")
		end
		ring(spot + V(0, 0.4, 0), 1, d.Radius, s.main, 0.4)
		FX.Sound("slash", 0.85 + 0.12 * (d.Index or 1), 1.1)
		FX.Shake(0.7)
		task.delay(0.18, function()
			for _, p in parts do
				local b = p[1] :: Part
				FX.Fade(b, 0.25, { Size = V(0.03, b.Size.Y, 0.03), Transparency = 0 }, "Quad", "In")
			end
		end)
	end)
end

function kinds.awheal(at, _, d) -- a heart is back: the lamp comes down over everybody
	local s = own("SpottedSurgeon")
	ring(on(at, 0.4), 0.6, d.Radius, s.core, 0.6)
	ring(on(at, 0.55), 0.4, d.Radius * 0.75, s.main, 0.75)
	for i = 0, 2 do
		local h = mesh("FX_Ring", CFrame.new(on(at, 7 + i * 1.6)), V(2.6 - i * 0.6, 2, 2.6 - i * 0.6), i % 2 == 0 and s.main or s.core, 0)
		FX.Fade(h, 0.7 + i * 0.12, { CFrame = CFrame.new(on(at, 0.5)), Transparency = 0, Size = RING * V(3.4, 0.5, 3.4) }, "Quad", "In")
	end
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		cross(screen(CFrame.new(on(at, 0) + V(math.cos(a), 0, math.sin(a)) * d.Radius * 0.6), 1 + i % 2, 0), 1.7, 6, s.core, 1.1)
	end
	FX.Sound("chime", 1.2, 0.9)
end

local function ballOf(id: any): BasePart?
	for part in auras do
		if part:GetAttribute("BallId") == id then
			return part :: BasePart
		end
	end
	return nil
end
function kinds.awpressure(at, _, d) -- as long as he stares, wave after wave goes out from him, up to the boss
	local s = own("CrimsonCaptain")
	local nextAt, n = 0, 0
	play(d.Duration, function(age, free)
		if age < nextAt or not free then
			return
		end
		nextAt, n = age + 0.55, n + 1
		local ball = ballOf(d.BallId)
		if ball then
			local spot = on(ball.Position, 0.35)
			ring(spot, 2, 13, n % 2 == 0 and s.main or deep(s), 0.6)
			ring(spot + V(0, 0.15, 0), 1.5, 9, s.core, 0.4)
		end
		local boss = GameConfig.Boss.ShadowShogun.Position
		ring(on(boss, 0.5), 9, 3, s.main, 0.5) -- and closes round him
		for i = -1, 1, 2 do
			local side = on(boss, 11) + V(i * 6, 0, 5)
			bolt(side, side + V(-i * 1.5, -9, 1), n % 2 == 0 and s.main or s.core, 0.3, 0.3)
		end
	end, function() end)
	FX.Sound("sub", 0.8, 0.9)
end

function kinds.awcrescent(at, _, d) -- the third wave, straight up the middle
	if SkillShow.Active then
		return
	end
	local s = own("CrimsonCaptain")
	local a, b = on(at, 3.1), on(d.To, 3.1)
	local cf = CFrame.lookAt(a, b)
	for i, look in { { deep(s), 1.25 }, { s.main, 1 }, { s.core, 0.55 } } do
		local w = d.Width * (look[2] :: number)
		local m = mesh("FX_Slash", cf * CFrame.new(0, i * 0.1, 0), V(w, 1.5, w), look[1] :: Color3, 0)
		FX.Tween(m, 0.34, { CFrame = CFrame.new(b) * cf.Rotation * CFrame.new(0, i * 0.1, 0) * FX.FLIP }, "Quad", "In")
		task.delay(0.34, function()
			FX.Fade(m, 0.22, { Size = SLASH * V(w * 2, 1, 0.02), Transparency = 0 }, "Quad")
		end)
	end
end

function kinds.aweye(at, _, d) -- black fire with a crimson rim: who burns in it is hurt more by everybody
	local s = own("CrimsonAvenger")
	kinds.awburn(at, s.main, { Points = d.Points, Time = d.Time, Core = s.core })
	for i, p in d.Points do
		if i > 24 then
			break
		end
		ring(on(p, 0.4), 3.4, 1.2, s.main, 0.35)
		local lid = mesh("FX_Ring", screen(CFrame.new(on(p, 0)), 4.4, 0), V(0.2, 1.5, 0.05), s.main, 0)
		local slit = box(lid.CFrame * CFrame.new(0, 0.1, 0), V(0.26, 0.2, 0.05), s.core)
		FX.Tween(lid, 0.16, { Size = RING * V(1.5, 1.5, 0.85) }, "Back") -- an eye opens over it
		FX.Tween(slit, 0.16, { Size = V(0.26, 0.2, 1.3) }, "Back")
		task.delay(0.6, function()
			FX.Fade(lid, 0.16, { Size = RING * V(1.7, 1.5, 0.03), Transparency = 0 }, "Quad", "In")
			FX.Fade(slit, 0.16, { Size = V(0.2, 0.2, 0.03), Transparency = 0 }, "Quad", "In")
		end)
	end
end

function kinds.awfox(at, _, d) -- a clone throws itself at the boss as a fox of fire
	local s = own("FoxRascal")
	local a = on(at, 1.8)
	local b = d.To + V(rng:NextNumber(-3, 3), rng:NextNumber(0, 5), 3)
	local cf = CFrame.lookAt(a, b)
	local head = orb(a, 1.7, s.main)
	local snout = orb(a, 0.9, s.core)
	local ears = { mesh("FX_Flame", AWAY, V(0.3, 0.55, 0.3), s.main, 0), mesh("FX_Flame", AWAY, V(0.3, 0.55, 0.3), s.main, 0) }
	local tail = {}
	for i = 1, 4 do
		tail[i] = orb(a, 1.5 - i * 0.25, i >= 3 and s.core or s.main)
	end
	ring(on(at, 0.4), 0.5, 3.4, s.main, 0.3)
	local function way(k: number): Vector3
		return a:Lerp(b, k) + V(0, math.sin(k * math.pi) * 5, 0)
	end
	play(d.Time, function(age)
		local k = math.clamp(age / d.Time, 0, 1) ^ 1.6
		local p = CFrame.new(way(k)) * cf.Rotation
		head.CFrame, snout.CFrame = p, p * CFrame.new(0, -0.2, -0.9)
		for i, e in ears do
			e.CFrame = p * CFrame.new(i == 1 and -0.55 or 0.55, 1.05, 0.1)
		end
		for i, e in tail do
			e.CFrame = CFrame.new(way(math.max(0, k - i * 0.045))) * cf.Rotation * CFrame.new(0, 0, 0.6 + i * 0.55)
		end
	end, function()
		for _, list in { { head, snout }, ears, tail } :: { { BasePart } } do
			for _, p in list do
				p:Destroy()
			end
		end
		burst(facing(b, 1), 3.4, s)
		FX.Sound("slash", 1.3, 0.5)
	end)
end

function kinds.awmeteor(at, _, d) -- a splinter of the red moon
	local s = own("CrimsonMoon")
	local spot = on(at, 0.8)
	local from = spot + V(10, 30, -12)
	local rock, glow = orb(from, 3.2, deep(s)), orb(from, 2.5, s.main)
	local fire = {}
	for i = 1, 3 do
		fire[i] = mesh("FX_Flame", AWAY, V(1.5 - i * 0.3, 2.6 - i * 0.4, 1.5 - i * 0.3), i == 3 and s.core or s.main, 0)
	end
	local back = CFrame.lookAt(spot, from) * CFrame.Angles(-math.pi / 2, 0, 0) -- Y points back up its way
	ring(on(at, 0.35), d.Radius, d.Radius * 0.9, s.main, d.Time + 0.1) -- where it will hit
	play(d.Time, function(age)
		local p = from:Lerp(spot, math.clamp(age / d.Time, 0, 1) ^ 1.4)
		rock.CFrame, glow.CFrame = CFrame.new(p), CFrame.new(p + (spot - from).Unit * 0.6)
		for i, e in fire do
			e.CFrame = CFrame.new(p) * back.Rotation * CFrame.new(0, 2.2 + i * 0.5, 0) * CFrame.Angles(0, age * 14 + i, 0)
		end
	end, function()
		rock:Destroy()
		glow:Destroy()
		for _, e in fire do
			e:Destroy()
		end
		burst(CFrame.new(on(at, 0.42)), d.Radius * 0.8, s)
		for i = 1, 5 do
			local a = i / 5 * math.pi * 2
			flameUp(CFrame.new(on(at, 0.3) + V(math.cos(a), 0, math.sin(a)) * d.Radius * 0.55), 0.7, 2 + i % 2, i % 2 == 0 and s.core or s.main, 0.6)
		end
		FX.Rubble(on(at, 0.3), 7, 9, deep(s))
		FX.Sound("blastBig", 1.3, 0.7)
		FX.Shake(0.9)
	end)
end
---- wave 3
function kinds.awlimit(at, _, d) -- blue from the vortex, red from his hand, and in the middle nothing is left
	local s = own("BlindfoldMage")
	local red, blue, mid = on(d.From, 3), on(d.To, 3), on(at, 3)
	local a, b = orb(blue, 2.6, s.main), orb(red, 2.6, s.core)
	ring(on(d.To, 0.4), 6, 1, s.main, d.Time)
	ring(on(d.From, 0.4), 6, 1, s.core, d.Time)
	ring(on(at, 0.35), d.Radius, d.Radius * 0.92, VIOLET, d.Time + 0.1) -- where it will be
	play(d.Time, function(age)
		local k = (age / d.Time) ^ 1.7
		a.CFrame, b.CFrame = CFrame.new(blue:Lerp(mid, k)), CFrame.new(red:Lerp(mid, k))
	end, function()
		a:Destroy()
		b:Destroy()
		local core = orb(mid, 2, VIOLET)
		FX.Tween(core, 0.14, { Size = V(1, 1, 1) * d.Radius * 1.05 }, "Back")
		task.delay(0.2, FX.Fade, core, 0.28, { Size = V(0.05, 0.05, 0.05), Transparency = 0 }, "Quad", "In")
		burst(CFrame.new(on(at, 0.45)), d.Radius * 0.72, s)
		for i = 0, 2 do
			ring(on(at, 0.6 + i * 0.2), 1, d.Radius * (1 - i * 0.18), i == 1 and s.core or i == 0 and VIOLET or s.main, 0.4 + i * 0.1, i == 0)
		end
		FX.ImpactFrame(VIOLET, 0.6)
		FX.Sound("void", 1.2, 1)
		FX.Sound("blastBig", 1, 1)
		FX.Shake(1.8)
	end)
end

function kinds.awwolf(_, _, d) -- the third beast: out of his shadow, leap after leap, up to the boss
	local s = own("ShadowSummoner")
	local wolf = wolfParts(s)
	local points: { Vector3 } = d.Points
	local n, landed = #points - 1, 0
	ring(on(points[1], 0.4), 4.5, 0.6, s.core, 0.3)
	play(d.Step * n, function(age)
		local u = math.clamp(age / d.Step, 0, n - 0.001)
		local i = math.floor(u) + 1
		local a, b = on(points[i], 0), on(points[i + 1], 0)
		local p = a:Lerp(b, u % 1) + V(0, math.sin((u % 1) * math.pi) * 2.6, 0)
		wolfPose(wolf, CFrame.lookAt(p, p + (b - a)), 2.7, age)
		ghost(p + V(0, 2, 0), 2, s)
		if i - 1 > landed then
			landed = i - 1
			ring(on(a, 0.4), 1, d.Radius, landed % 2 == 0 and s.core or s.main, 0.32)
			FX.Sound("land", 1 + landed * 0.08, 0.9)
			FX.Shake(0.4)
		end
	end, function()
		for _, p in wolf do
			p:Destroy()
		end
		burst(facing(on(points[n + 1], 5), 2), 5, s)
		FX.Sound("slash", 0.8, 1)
	end)
end

function kinds.awdomain(_, _, d) -- the shrine's sign lies on the street for as long as he cuts
	local s = own("CurseTyrant")
	local mid = CFrame.new(V(GameConfig.ARENA_ORIGIN.X, FLOOR + 0.3, GameConfig.ARENA_ORIGIN.Z - 6))
	local lines: { { p: BasePart, size: Vector3, cf: CFrame } } = {}
	local function line(x: number, z: number, w: number, l: number, turn: number, color: Color3)
		local cf = mid * CFrame.new(x, color == s.core and 0.02 or 0.06, z) * CFrame.Angles(0, turn, 0)
		table.insert(lines, { p = box(AWAY, V(w, 0.06, l), color), size = V(w, 0.06, l), cf = cf })
	end
	for i, k in { 1.35, 0.7 } do -- a torii drawn flat, crimson on a wider black
		local color = i == 1 and s.core or s.main
		line(-9, 2, 2 * k, 26, 0, color)
		line(9, 2, 2 * k, 26, 0, color)
		line(0, -12, 2.6 * k, 31, math.pi / 2, color)
		line(0, -5.5, 1.8 * k, 22, math.pi / 2, color)
		line(0, -8.8, 1.8 * k, 5, 0, color)
	end
	for i = 0, 7 do -- eight strokes stand round it
		local a = i / 8 * math.pi * 2 + math.pi / 8
		line(math.sin(a) * 22, math.cos(a) * 22, 1.1, 8, a + math.pi / 2, i % 2 == 0 and s.main or deep(s))
	end
	local rims = { mesh("FX_Ring", AWAY, 1, s.main, 0), mesh("FX_Ring", AWAY, 1, s.core, 0) }
	play(d.Duration, function(age, free)
		local k = math.min(1, age * 5) * math.clamp((d.Duration - age) * 4, 0.01, 1)
		for _, l in lines do
			l.p.Size = V(l.size.X * k, 0.06, l.size.Z * math.min(1, k * 1.4))
			l.p.CFrame = free and l.cf or AWAY
		end
		for i, p in rims do
			local w = (i == 1 and 26 or 24.4) * (0.7 + 0.3 * k)
			p.Size, p.CFrame = RING * V(w, 1, w), free and mid * CFrame.Angles(0, age * (i == 1 and 0.5 or -0.5), 0) or AWAY
		end
	end, function()
		for _, l in lines do
			l.p:Destroy()
		end
		for _, p in rims do
			p:Destroy()
		end
	end)
	FX.Sound("sub", 0.7, 0.9)
end
function kinds.awshrine(at, _, d) -- one more cut, and one across it
	local s = own("CurseTyrant")
	task.delay(d.Time, function()
		local turn = (d.Index or 1) * 2.2
		for i = 0, 1 do
			local cf = CFrame.new(on(at, 2.2 + i * 0.3)) * CFrame.Angles(0, turn + i * 1.25, 0)
			for j, look in { { s.core, 1.5 }, { s.main, 0.8 } } do
				local c = box(cf * CFrame.new(0, j * 0.12, 0), V(look[2] :: number, 0.16, d.Radius * 3), look[1] :: Color3)
				FX.Fade(c, 0.24 + j * 0.06, { Size = V(0.02, 0.1, d.Radius * 3.7), Transparency = 0 }, "Quad", "In")
			end
		end
		ring(on(at, 0.5), 0.6, d.Radius, s.main, 0.28)
		FX.Sound("slash", 0.8 + 0.09 * (d.Index or 1), 0.9)
		FX.Shake(0.5)
	end)
end

function kinds.awstaff(at, _, d) -- the blow of the staff goes on into the neighbours
	local s = own("PolearmFighter")
	local spot = on(at, 1.2)
	ring(on(at, 0.45), 0.8, d.Radius, s.main, 0.34, true)
	ring(on(at, 0.7), 0.5, d.Radius * 0.7, s.core, 0.4)
	for i = 1, 6 do
		local out = CFrame.new(spot) * CFrame.Angles(0, i / 6 * math.pi * 2, 0)
		local p = box(out * CFrame.new(0, 0, -1.4), V(0.45, 0.35, 1.6), i % 2 == 0 and s.core or s.main)
		FX.Fade(p, 0.32, { CFrame = out * CFrame.new(0, 0, -d.Radius), Size = V(0.04, 0.04, 2.4), Transparency = 0 }, "Quart")
	end
	FX.Sound("rock", 1.3, 0.8)
	FX.Shake(0.6)
end
function kinds.awknife(at, _, d) -- off the rail, and one of the three arms flies on alone
	local s = own("PolearmFighter")
	local a, b = on(at, 2.2), on(d.To, 2.2)
	local kind = rng:NextInteger(2, 3)
	local arm = armParts(s, kind)
	local aim = CFrame.lookAt(a, b + V(0, 0, 0.001)).Rotation
	ring(on(at, 0.45), 0.6, 4.5, s.main, 0.3)
	for i = -1, 1 do -- sparks where he struck the rail
		bolt(a, a + V(a.X > 0 and -2.5 or 2.5, 1.5 + i, i * 2.5), i == 0 and s.core or s.main, 0.25, 0.22)
	end
	play(d.Time, function(age)
		local p = a:Lerp(b, math.clamp(age / d.Time, 0, 1))
		armPose(arm, kind, CFrame.new(p) * aim * CFrame.Angles(0, 0, age * 30), 5, 0)
		ghost(p, 1.6, s)
	end, function()
		for _, p in arm do
			p:Destroy()
		end
		for i = 1, 2 do
			local c = box(CFrame.new(b) * CFrame.Angles(0, i * 1.6 + 0.4, 0), V(0.6, 0.2, 7), i == 1 and s.main or s.core)
			FX.Fade(c, 0.28, { Size = V(0.02, 0.1, 9), Transparency = 0 }, "Quad", "In")
		end
		FX.Sound("slash", 1.35, 0.9)
		FX.Shake(0.4)
	end)
end

function kinds.awpop(_, _, d) -- what he has broken goes off as well, a chain of small ones down the street
	local s = own("BlastHothead")
	local points = table.clone(d.Points)
	table.sort(points, function(a, b)
		return a.Z > b.Z
	end)
	local gap = math.max(1, #points / 14) -- fourteen tell the story of forty
	local n = 0
	for i = 1, #points, gap do
		n += 1
		task.delay(n * 0.035, pop, on(points[math.floor(i)], 1.6), d.Radius * 1.35, s)
	end
	for i = 0, math.min(3, math.floor(n / 4)) do
		task.delay(0.035 + i * 0.12, FX.Sound, "blastBig", 1.5 - i * 0.1, 0.5)
	end
	FX.Shake(0.5 + n * 0.08)
end

function kinds.awfrost(_, _, d) -- fire goes in, cold comes out
	local s = own("FrostfireProdigy")
	for i, p in d.Points do
		if i > 18 then
			break
		end
		task.delay(i % 6 * 0.03, function()
			ring(on(p, 0.45), 0.5, d.Radius + 1, i % 2 == 0 and s.core or s.main, 0.36)
			for j = 1, 4 do
				local a = j / 4 * math.pi * 2 + i
				crystal(CFrame.new(on(p, 0.2) + V(math.cos(a), 0, math.sin(a)) * 1.7) * CFrame.Angles(math.sin(a) * 0.5, 0, -math.cos(a) * 0.5), 0.6, 2.4 + j % 2, j == 1 and WHITE or s.main, 0.7)
			end
			flameUp(CFrame.new(on(p, 0.2)), 0.8, 1.6, s.core, 0.55)
		end)
	end
	FX.Sound("chime", 0.8, 0.9)
	FX.Shake(0.8)
end

function kinds.awsmile(at, _, d) -- to everybody on the team: it will be all right
	local s = own("GoldenChampion")
	local list = smileParts(s)
	local spot = CFrame.new(on(at, 0))
	figure(list, 1.2, function(age, k)
		smilePose(list, screen(spot, 5 + age * 1.6, 0), 2.3 * k, math.clamp((age - 0.2) / 0.6, 0, 1))
	end)
	ring(on(at, 0.4), 0.8, d.Radius, s.main, 0.5)
	ring(on(at, 0.6), 0.5, d.Radius * 0.7, s.core, 0.6)
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		local p = box(CFrame.new(on(at, 0.8) + V(math.cos(a), 0, math.sin(a)) * d.Radius * 0.7), V(0.24, 1.6, 0.24), i % 2 == 0 and s.core or s.main)
		FX.Fade(p, 0.75, { CFrame = p.CFrame + V(0, 6, 0), Size = V(0.03, 2.4, 0.03), Transparency = 0 }, "Quad")
	end
	FX.Sound("chime", 1.4, 0.9)
end
---- wave 4
function kinds.awdance(at, _, d) -- half a round of the eight: the wyrm leaves its ring in a crown of copper fire
	local s = own("CheckeredBlade")
	around(CFrame.new(on(at, 0.2)) * CFrame.Angles(0, (d.Index or 1) * 0.5, 0), 8, d.Radius * 0.9, function(spot, i)
		task.delay(i * 0.018, flameUp, spot * CFrame.Angles(0.25, 0, 0), 0.75, i % 2 == 0 and 1.7 or 2.5, i % 3 == 0 and s.core or s.main, 0.8)
	end)
	local wheel = mesh("FX_Shock", CFrame.new(on(at, 0.55)), V(1, 1, 1), s.core, 0)
	FX.Fade(wheel, 0.5, { Size = SHOCK * V(d.Radius * 1.15, 1, d.Radius * 1.15), CFrame = wheel.CFrame * CFrame.Angles(0, 1.4, 0), Transparency = 0 }, "Quart")
	FX.Sound("fireWhoosh", 0.8, 0.8)
	FX.Shake(0.5)
end

function kinds.awthunder(at, _, d) -- where his dash ends the sky answers, once for each of the two
	local s = own("SleepyThunder")
	ring(on(at, 0.45), 0.6, 6, s.core, 0.3)
	for i, p in d.Points do
		local foot = on(p, 0.6)
		local sky = foot + V(rng:NextNumber(-4, 4), 24, rng:NextNumber(-3, 1))
		ring(on(p, 0.4), 4.5, 1, s.main, d.Time) -- the mark
		task.delay(d.Time, function()
			bolt(sky, foot, s.main, 0.42, 0.95)
			bolt(sky + V(0, 0, 0.7), foot + V(0, 0, 0.7), s.core, 0.36, 0.45)
			ring(on(p, 0.5), 0.6, 5.5, s.main, 0.4, true)
			for j = 1, 5 do
				local a = j / 5 * math.pi * 2 + i
				bolt(foot, foot + V(math.cos(a) * 4, rng:NextNumber(0.3, 2.4), math.sin(a) * 4), j % 2 == 0 and s.core or s.main, 0.32, 0.22)
			end
			FX.Sound("zap", 0.75 + i * 0.12, 1)
			FX.Shake(0.9)
		end)
	end
end

function kinds.awgod(_, _, d) -- nothing on the street stops him: crimson sparks tear off him as he goes through
	local s = own("OrangeFighter")
	local nextAt, n = 0, 0
	play(d.Duration, function(age, free)
		if age < nextAt or not free then
			return
		end
		nextAt, n = age + 0.16, n + 1
		local ball = ballOf(d.BallId)
		if not ball then
			return
		end
		local mid = ball.Position + V(0, 0.8, 0)
		for i = 1, 2 do
			local a = n * 2.4 + i * math.pi
			local out = V(math.cos(a), 0.45, math.sin(a))
			bolt(mid + out * 1.4, mid + out * 4.6, i == 1 and s.core or s.main, 0.26, 0.24)
		end
		if n % 3 == 0 then
			ring(on(mid, 0.4), 1.2, 5.5, n % 2 == 0 and s.main or s.core, 0.35)
		end
		flameUp(CFrame.new(on(mid, 0.2) + V(rng:NextNumber(-1, 1), 0, rng:NextNumber(0, 1.4))), 0.6, 1.8, s.main, 0.45)
	end, function() end)
	FX.Sound("charge", 0.8, 1)
	FX.Shake(0.8)
end

function kinds.awroyal(at, _, d) -- the violet beam in the wake of the gold: an edge of violet, a heart of gold
	local s = own("RoyalPrince")
	local a, b = on(at, 3), on(d.To, 3)
	local way = CFrame.lookAt(a, b)
	local long = (b - a).Magnitude
	for i, look in { { deep(s), d.Width, 0 }, { s.main, d.Width * 0.82, 0.25 }, { s.core, d.Width * 0.24, 0.5 } } do
		local w, up = look[2] :: number, look[3] :: number
		local p = box(way * CFrame.new(0, up, -0.5), V(w, 0.5 + i * 0.4, 1), look[1] :: Color3)
		FX.Tween(p, d.Time, { Size = V(w, 0.5 + i * 0.4, long), CFrame = way * CFrame.new(0, up, -long / 2) }, "Quad", "In")
		task.delay(d.Time + 0.16, FX.Fade, p, 0.3, { Size = V(0.04, 0.1, long), Transparency = 0 }, "Quad", "In")
	end
	for i = 1, 5 do -- rings run along it
		task.delay(d.Time * i / 5, ring, CFrame.new(a:Lerp(b, i / 5)) * way.Rotation * CFrame.Angles(math.pi / 2, 0, 0), d.Width * 0.3, d.Width * 0.85, i % 2 == 0 and s.core or s.main, 0.32)
	end
	task.delay(d.Time, function()
		local crown = crownParts(s)
		figure(crown, 0.8, function(age, k)
			crownPose(crown, CFrame.new(b + V(0, 9 + age * 3, 3)) * CFrame.Angles(0.4, 0, 0), 6 * k, age * 3)
		end)
		burst(facing(b + V(0, 5, 0), 3), 9, s)
		FX.ImpactFrame(s.main, 0.6)
		FX.Shake(1.8)
	end)
	FX.Sound("energyBlast", 0.75, 1.2)
end

function kinds.awrune(_, _, d) -- what is written on the street comes off it in red splinters, along the whole cut
	local s = own("AntiMagicBoy")
	local a, b = on(d.From, 1.4), on(d.To, 1.4)
	for i = 1, 6 do
		task.delay(i * 0.035, function()
			local p = a:Lerp(b, (i - 0.5) / 6)
			runeBits(CFrame.new(p), d.Width * 1.05, 5, s, 0.6)
			local c = box(CFrame.lookAt(p, b), V(d.Width * 0.24, 0.2, (b - a).Magnitude / 5), i % 2 == 0 and s.main or s.core)
			FX.Fade(c, 0.45, { Size = V(0.03, 0.1, c.Size.Z), Transparency = 0 }, "Quad", "In")
		end)
	end
	for _, p in d.Points do -- the rune stones under it
		ring(on(p, 0.5), 0.6, 7, s.main, 0.45, true)
		ring(on(p, 0.7), 0.5, 5, s.core, 0.5)
		runeBits(CFrame.new(on(p, 2)), 7, 9, s, 0.8)
	end
	task.delay(0.22, function() -- and his shield
		runeBits(facing(b + V(0, 7, 2), 0), 11, 10, s, 0.7)
		ring(facing(b + V(0, 7, 0), 2), 2, 12, s.main, 0.4, true)
	end)
	FX.Sound("steel", 0.6, 1)
	FX.Sound("rock", 1.2, 0.9)
	FX.Shake(1.2)
end

function kinds.awgale(at, _, d) -- the spirit stays on the ball she has caught
	local s = own("WindProdigy")
	local list: { BasePart } = {}
	for i = 1, 6 do
		list[i] = mesh("FX_Slash", AWAY, 0.1, i % 2 == 0 and s.core or s.main, 0)
	end
	list[7] = mesh("FX_Swirl", AWAY, 0.1, s.main, 0)
	play(d.Duration, function(age, free)
		local ball = free and ballOf(d.BallId)
		local k = math.min(1, age * 7) * math.clamp((d.Duration - age) * 5, 0.01, 1)
		for i = 1, 6 do
			local r = (2.4 + 0.5 * (i % 3)) * k
			list[i].Size = SLASH * V(r, 1.5, r * 0.6)
			list[i].CFrame = ball and CFrame.new(ball.Position + V(0, (i - 2) * 0.6, 0)) * CFrame.Angles(0.3 * math.sin(i), age * 15 + i * 2.1, 0.3 * math.cos(i * 2)) * CFrame.new(0, 0, r * 0.7) or AWAY
		end
		list[7].Size, list[7].CFrame = SWIRL * 2.6 * k, ball and CFrame.new(ball.Position) * CFrame.Angles(age * 6, age * 11, 0) or AWAY
	end, function()
		for _, p in list do
			p:Destroy()
		end
	end)
	ring(on(at, 0.45), 1, 9, s.main, 0.45, true)
	ring(on(at, 0.7), 0.8, 6, s.core, 0.5)
	FX.Sound("wind", 1.7, 1, 0.6)
end

-- Fists thrown while time stood still: they hang round the boss until `awstar`, or their own time, lets them go.
local hanging: { { list: { BasePart }, from: Vector3, big: number, done: boolean? } } = {}
local HANG = 10
function kinds.awstop(at, _, d)
	local s = own("StarDelinquent")
	local mid = on(at, 9)
	for i = 1, HANG do
		task.delay(d.Duration * 0.8 * (i - 1) / HANG, function()
			local a = (i * 0.618 % 1 - 0.5) * 2.7 -- a half circle on the side of the street
			local from = mid + V(math.sin(a) * 13, (i * 0.37 % 1) * 11 - 4, math.cos(a) * 10 + 3)
			local fist = { list = fistParts(s, i % 2 == 0), from = from, big = 0.62 + 0.12 * (i % 3) }
			table.insert(hanging, fist :: any)
			local t0 = os.clock()
			local look = CFrame.lookAt(from, mid)
			local conn: RBXScriptConnection
			conn = RunService.RenderStepped:Connect(function()
				local age = os.clock() - t0
				if (fist :: any).done or age > d.Duration + 1.5 then
					conn:Disconnect()
					for _, p in fist.list do
						p:Destroy()
					end
					local n = table.find(hanging, fist :: any)
					if n then
						table.remove(hanging, n)
					end
				else -- dead still once it is there
					fistPose(fist.list, SkillShow.Active and AWAY or look, fist.big * math.min(1, age / 0.1))
				end
			end)
			ring(look * CFrame.Angles(math.pi / 2, 0, 0), 0.5, 3.6, i % 2 == 0 and s.main or s.core, 0.25)
			FX.Sound("tick", 1.2 + i * 0.05, 0.6)
		end)
	end
end
function kinds.awstar(at, _, d) -- time runs again: all of them at once, and his star over it
	local s = own("StarDelinquent")
	local mid = on(at, 9)
	for i, h in table.clone(hanging) do
		h.done = true
		local fist = fistParts(s, i % 2 == 0)
		figure(fist, 0.42, function(age, k)
			local go = math.clamp(age / 0.11, 0, 1) ^ 2
			fistPose(fist, CFrame.lookAt(h.from:Lerp(mid, go * 0.72), mid), h.big * 1.25 * math.min(1, k * 1.6))
		end)
	end
	task.delay(0.1, function()
		local face = facing(mid + V(0, 1, 0), -2)
		local star = starParts(s)
		figure(star, 0.95, function(age, k)
			starPose(star, face, d.Radius * k, math.floor(age * 9) % 2 == 1, age * 0.5)
		end)
		for i = 0, 3 do
			ring(face * CFrame.new(0, -i * 0.3, 0), 1, d.Radius * (1.5 - i * 0.25), i % 2 == 0 and s.main or s.core, 0.38 + i * 0.07, i == 0)
		end
		shards(face, d.Radius * 1.2, 22, s, 0.45)
		ring(on(at, 0.5), 2, 18, s.main, 0.5)
		FX.ImpactFrame(s.main, 1)
		FX.Sound("blastBig", 0.9, 1.2)
		FX.Sound("punch", 0.7, 1.3)
		FX.Shake(2.4)
	end)
end

function kinds.awspare(at, _, d) -- knives with nothing left to stick in turn round, one after another, to the boss
	local s = own("GoldenNightLord")
	local mid = on(at, 8)
	for i, p in d.Points do
		task.delay((i - 1) * d.Gap, function()
			local from, to = on(p, 3.4), mid + V(rng:NextNumber(-5, 5), rng:NextNumber(-4, 5), 4)
			local look = CFrame.lookAt(from, to)
			local knife = knifeParts(s)
			ring(on(p, 0.5), 2.4, 0.5, s.core, 0.2)
			figure(knife, d.Time + 0.35, function(age, k)
				local go = math.clamp(age / d.Time, 0, 1) ^ 1.6
				knifePose(knife, CFrame.new(from:Lerp(to, go)) * look.Rotation, 4.4 * math.min(1, k * 1.8), look.LookVector * -2.2 * go + V(0.3, -0.3, 0))
			end)
			task.delay(d.Time, function()
				if i % 2 == 1 then
					ring(look.Rotation * CFrame.Angles(math.pi / 2, 0, 0) + to, 0.5, 4, s.main, 0.26)
				end
				bolt(to, to + V(rng:NextNumber(-3, 3), rng:NextNumber(-2, 3), 1.5), i % 2 == 0 and s.core or s.main, 0.25, 0.25)
				FX.Sound("steel", 1.2 + i * 0.03, 0.5)
			end)
		end)
	end
	task.delay(d.Time + d.Gap * #d.Points, FX.Shake, 0.6 + 0.1 * #d.Points)
end

---- wave 5
function kinds.awmoons(at, _, d) -- the moon breaks on the boss, one half goes left and one goes right
	local s = own("OrangeReaper")
	ring(on(at, 0.5), 1, 8, s.core, 0.35, true)
	for i, p in d.Points do
		local a, b = on(at, 2.4), on(p, 2.4)
		local way = CFrame.lookAt(a, b).Rotation * CFrame.Angles(0, math.pi, 0) -- its belly goes ahead
		local moon = moonParts(s)
		local puff = 0
		play(d.Time + 0.18, function(age, free)
			local go = math.min(1, age / d.Time)
			local size = d.Width * 0.72 * math.min(1, 0.4 + age * 6) * math.clamp((d.Time + 0.18 - age) / 0.18, 0.01, 1)
			local spot = a:Lerp(b, go)
			moonPose(moon, free and CFrame.new(spot) * way or AWAY, size, 0)
			if free and age > puff then
				puff = age + 0.05
				local cut = box(CFrame.new(spot.X, FLOOR + 0.5, spot.Z) * way, V(d.Width * 0.5, 0.14, 1.9), i % 2 == 0 and s.main or s.core)
				FX.Fade(cut, 0.4, { Size = V(0.04, 0.1, 2.6), Transparency = 0 }, "Quad", "In")
			end
		end, function()
			for _, q in moon do
				q:Destroy()
			end
			ring(on(p, 0.5), 0.6, 5, s.main, 0.35)
		end)
	end
	FX.Sound("slash", 0.6, 1.1)
	FX.Shake(0.9)
end

function kinds.awsnow(_, _, d) -- it snows on the whole street for as long as the ice holds
	local s = own("SnowMaiden")
	local o = GameConfig.ARENA_ORIGIN
	local flakes = {}
	for i = 1, 16 do
		flakes[i] = { x = (i * 0.618 % 1 - 0.5) * 52, z = (i * 0.414 % 1 - 0.5) * 50 - 4, n = i * 0.37, size = 0.8 + i % 3 * 0.35, bars = many(3, function(j)
			return box(AWAY, V(1, 1, 1), (i + j) % 3 == 0 and s.main or s.core)
		end) }
	end
	play(d.Duration, function(age, free)
		free = free and ballOf(d.BallId) ~= nil -- not after the match, nor once she has left the practice street
		local k = math.clamp(age * 2, 0, 1) * math.clamp((d.Duration - age) * 1.5, 0, 1)
		for i, f in flakes do
			local fall = (age * 0.32 + f.n) % 1
			local size = math.max(0.02, f.size * k * math.min(1, (1 - fall) * 7, fall * 7))
			local spot = CFrame.new(o + V(f.x + 1.6 * math.sin(age * 1.7 + i), 13 * (1 - fall) + 0.6, f.z)) * CFrame.Angles(math.rad(32), 0, 0)
			for j, p in f.bars do
				p.Size = V(size * 0.2, 0.08, size * 2)
				p.CFrame = free and spot * CFrame.Angles(0, age * (i % 2 == 0 and 1.4 or -1.4) + j * math.pi / 3, 0) or AWAY
			end
		end
	end, function()
		for _, f in flakes do
			for _, p in f.bars do
				p:Destroy()
			end
		end
	end)
	FX.Sound("chime", 0.7, 0.8)
end

function kinds.awtwin(_, _, d) -- two blades of shadow go round the ball for as long as he spins
	local s = own("SpinningCaptain")
	local blades = { bladeParts(s), bladeParts(s) }
	local mode, beat, over = nil :: any, 0, false
	play(d.Duration + 1.6, function(age, free) -- his opening flight at the boss comes on top of the form
		local ball = ballOf(d.BallId)
		local now = ball and ball:GetAttribute("Mode") or ""
		mode = mode or (now ~= "" and now) or nil
		over = over or (mode ~= nil and now ~= mode) or not ball
		local show = ball and free and not over
		for i, blade in blades do
			local turn = -age * 13 + i * math.pi
			local mid = show and CFrame.new(on((ball :: BasePart).Position, 1.6)) or AWAY
			bladePose(blade, mid * CFrame.Angles(0, turn, 0) * CFrame.new(d.Radius * 0.86, 0, 0) * CFrame.Angles(0, 0.3, 0), 4.2)
		end
		if show and age - beat >= 0.5 then
			beat = age
			local at = (ball :: BasePart).Position
			ring(on(at, 0.45), d.Radius * 0.5, d.Radius + 0.6, s.main, 0.28)
			for i = 1, 3 do
				local out = CFrame.new(on(at, 1.4)) * CFrame.Angles(0, age * 5 + i * 2.1, 0) * CFrame.new(0, 0, -d.Radius * 0.9)
				local cut = box(out, V(3.6, 0.14, 0.4), i == 1 and s.core or s.main)
				FX.Fade(cut, 0.24, { Size = V(5, 0.06, 0.03), Transparency = 0 }, "Quad", "In")
			end
		end
	end, function()
		for _, blade in blades do
			for _, p in blade do
				p:Destroy()
			end
		end
	end)
	FX.Sound("steel", 0.9, 0.9)
end

function kinds.awcolossus(at, _, d) -- the fourth one: he steps out of golden steam
	local s = own("WallBreaker")
	around(CFrame.new(on(at, 0.2)), 8, d.Radius * 0.75, function(spot, i)
		flameUp(spot * CFrame.Angles(-0.2, 0, 0), 1.3, i % 2 == 0 and 3.6 or 2.4, i % 2 == 0 and s.main or s.core, 0.6)
	end)
	ring(on(at, 0.45), 1, d.Radius * 1.15, s.main, 0.4, true)
	ring(on(at, 0.7), 1, d.Radius * 0.8, s.core, 0.45)
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		bolt(on(at, 0.7), on(at, 0.7) + V(math.cos(a), 0, math.sin(a)) * d.Radius, i % 2 == 0 and s.core or deep(s), 0.4, 0.3)
	end
	FX.Sound("land", 0.4, 1.2)
	FX.Shake(1.1)
end

local HAND = { Q = 1, E = 2, R = 3 }
function kinds.awhands(at, _, d) -- the hand he has just thrown; all three together win the game
	local s = own("SpikyAngler")
	local spot = CFrame.new(on(at, 0))
	local all = d.Won or d.Ready
	for i = 1, 3 do
		if all or i == HAND[d.Key] then
			local list = handParts(s, i)
			figure(list, all and 1.1 or 0.8, function(age, k)
				local close = d.Won and math.clamp((age - 0.45) / 0.25, 0, 1) ^ 2 or 0 -- won: they run into one another
				local face = screen(spot, 4.6 + age, 0) * CFrame.new(all and (2 - i) * 3.4 * (1 - close) or 0, 0, all and i == 2 and 1.2 * (1 - close) or 0)
				handPose(list, i, face, (all and 2.9 or 3.4) * k, age)
			end)
		end
	end
	ring(on(at, 0.45), 1, 6, s.main, 0.4, true)
	if d.Won then
		task.delay(0.68, function()
			local face = screen(spot, 5.4, 0)
			for i = 0, 2 do
				ring(face * CFrame.new(0, i * 0.2, 0), 0.6, 8 - i * 1.7, i == 1 and s.core or s.main, 0.4 + i * 0.07, i == 0)
			end
			shards(face, 7, 16, s, 0.45)
			FX.Sound("blastBig", 1.3, 0.9)
			FX.Shake(1.1)
		end)
		FX.Sound("chime", 1.5, 1)
	else
		FX.Sound(d.Ready and "chime" or "tick", d.Ready and 1.1 or 1.2, 0.7)
	end
end

function kinds.awclaw(at, _, d) -- the tear goes on: three short claws on every block it reaches
	local s = own("SilverAssassin")
	for i, p in d.Points do
		if i > 8 then
			break
		end
		local way = CFrame.lookAt(on(at, 2), on(p, 2) + V(0, 0, 0.001)).Rotation
		for j = -1, 1 do
			local c = box(CFrame.new(on(p, 2.2)) * way * CFrame.new(j * 0.8, 0, 0), V(0.26, 0.14, 0.8), j == 0 and s.core or s.main)
			FX.Tween(c, 0.08, { Size = V(0.26, 0.14, 3.4) }, "Quad")
			task.delay(0.1, FX.Fade, c, 0.22, { Size = V(0.02, 0.06, 4), Transparency = 0 }, "Quad", "In")
		end
	end
end

function kinds.awbolt(at, _, d) -- he has turned already when the block behind him is struck
	local s = own("SilverAssassin")
	local foot = on(d.To, 1.4)
	bolt(foot + V(rng:NextNumber(-2.5, 2.5), 13, rng:NextNumber(-2, 1)), foot, s.main, 0.3, 0.55)
	bolt(on(at, 1.8), foot + V(0, 0.6, 0), s.core, 0.24, 0.26)
	ring(on(d.To, 0.5), 0.5, 3.6, s.main, 0.28)
	for i = 1, 3 do
		local a = i * 2.1 + rng:NextNumber(0, 2)
		bolt(foot, foot + V(math.cos(a) * 2.6, rng:NextNumber(0.4, 1.8), math.sin(a) * 2.6), s.core, 0.24, 0.17)
	end
	FX.Sound("zap", 1.4, 0.5)
end

function kinds.awshade(at, _, d) -- a soldier who has reached the boss goes up in shadow
	local s = own("ShadowSovereign")
	local pool = orb(on(at, 0.3), 1, INK)
	pool.Size = V(1, 0.3, 1)
	FX.Tween(pool, 0.16, { Size = V(d.Radius * 2, 0.3, d.Radius * 2) }, "Quad")
	task.delay(0.3, FX.Fade, pool, 0.35, { Size = V(0.1, 0.1, 0.1), Transparency = 0 }, "Quad", "In")
	around(CFrame.new(on(at, 0.2)), 7, d.Radius * 0.55, function(spot, i)
		flameUp(spot * CFrame.Angles(-0.35, 0, 0), 1.1, i % 2 == 0 and 3.4 or 2.3, i % 3 == 0 and s.core or i % 2 == 0 and deep(s) or s.main, 0.55)
	end)
	ring(on(at, 0.5), 0.8, d.Radius, s.main, 0.36, true)
	ring(on(at, 0.7), 0.5, d.Radius * 0.7, s.core, 0.42)
	FX.Sound("sub", 1.3, 0.6)
	FX.Shake(0.5)
end

function kinds.awlight(at, _, d) -- a line of light breaks, and shines on across itself
	local s = own("GoldenDancer")
	local a, b = on(at, 2.2), on(d.To, 2.2)
	local mid = a:Lerp(b, 0.5)
	local way = CFrame.lookAt(mid, b)
	local long = (b - a).Magnitude
	for i, look in { { s.main, 0.95, 0 }, { s.core, 0.36, 0.12 } } do
		local w = look[2] :: number
		local p = box(way * CFrame.new(0, look[3] :: number, 0), V(w, 0.16, 0.6), look[1] :: Color3)
		FX.Tween(p, d.Time, { Size = V(w, 0.16, long) }, "Quad")
		task.delay(d.Time + 0.05, FX.Fade, p, 0.26, { Size = V(0.03, 0.1, long * 1.2), Transparency = 0 }, "Quad", "In")
	end
	for i, p in { mid, a, b } do
		task.delay(i == 1 and 0 or d.Time * 0.8, glint, screen(CFrame.new(p), 0.9, 0), i == 1 and 4.6 or 2.8, i == 1 and s.core or s.main, 0.5)
	end
	FX.Sound("chime", 1.9, 0.3)
end

-- PowerFX owns the table of effects and is still building it when this module loads.
task.spawn(function()
	local t0 = os.clock()
	while not ((FX :: any).Powers and (FX :: any).World) and os.clock() - t0 < 60 do
		task.wait(0.1)
	end
	local powers = (FX :: any).Powers
	if not powers then
		return
	end
	for kind, fn in kinds do
		powers[kind] = function(at: Vector3, color: Color3, d: any)
			if SkillShow.Active and d.Launch then -- sent as the scene ends, may arrive a frame before it has
				task.spawn(function()
					local from = os.clock()
					while SkillShow.Active and os.clock() - from < 1.2 do
						task.wait()
					end
					ofMate = d.Mate == true
					fn(at, color, d)
				end)
			else
				ofMate = d.Mate == true
				fn(at, color, d)
			end
		end
	end
	-- every landing of an awakened hero's skill. Not each of a storm of them: the eye takes about eight a second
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
				local s = d and d.Awaken and dull(styleOf(d.AwakenHero, d.Awaken), d.Mate)
				if s and s.tier.Awake and not s.keep and not d.Mimic and kind ~= "sworddomain" and kind ~= "guardian" then
					d = table.clone(d)
					d.Color, color = s.main, s.main
				end
				plain(at, color, d)
				if s and typeof(at) == "Vector3" and kind ~= "piercezone" and not (d.Launch and SkillShow.Active) then
					layer(typeof(d.To) == "Vector3" and d.To or at, math.clamp(d.Radius or 5, 4, 9), s, true)
				end
			end
		end
	end
	local world = (FX :: any).World
	for _, kind in world and { "SkillLaunch", "SkillStrike", "TeamCast" } or {} do
		local plain = world[kind]
		world[kind] = function(d: any, at: Vector3)
			local s = dull(styleOf(d.AwakenHero, d.Awaken), d.Mate)
			if not s then
				plain(d, at)
				return
			end
			if s.tier.Awake and not s.keep then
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
	for kind, radius in { sworddomain = 24, guardian = 9 } do
		local plain = powers[kind]
		powers[kind] = function(at: Vector3, color: Color3, d: any)
			plain(at, color, d)
			if d.Awake and d.Op ~= "close" and not SkillShow.Active then
				cursed(at, radius)
			end
		end
	end
end)

return AwakeningFX
