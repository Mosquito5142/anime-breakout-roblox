--!strict
-- SkillArt.luau
-- Renders crisp, cel-shaded anime skill emblems inside circular HUD skill orbs,
-- mapped to each hero skill's theme & supporting instant greyscale when not ready.
-- Also supports optional Image asset overrides in SkillArt.Images[skillId].

local SkillArt = {}

-- Optional future custom decal overrides (skillId -> "rbxassetid://...")
SkillArt.Images = {} :: { [string]: string }

-- Keyword-to-archetype mapping covering all 36 heroes (108 skills) + Dash + TeamSync
local EXACT: { [string]: string } = {
	Dash = "dash",
	TeamSync = "star",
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
	BlazingHeelCrush = "flame",
	TimberSerpent = "staff",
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
	PiercingZone = "shield",
	PiercingFingerShot = "arrow",
	FrozenMoment = "ring",
	PhantomBarrage = "fist",
	PlantedEnergyMine = "orb",
	AbsoluteZeroField = "ice",
}

local function pickArchetype(skillId: string): string
	if EXACT[skillId] then
		return EXACT[skillId]
	end
	local s = string.lower(skillId)
	if s:find("tornado") or s:find("cyclone") or s:find("spin") or s:find("whirl") or s:find("vortex") then
		return "tornado"
	elseif s:find("shield") or s:find("rescue") or s:find("guard") or s:find("barrier") or s:find("harden") or s:find("crystal") or s:find("domain") or s:find("room") then
		return "shield"
	elseif s:find("arrow") or s:find("snipe") or s:find("spear") or s:find("lance") or s:find("pierce") or s:find("dive") then
		return "arrow"
	elseif s:find("lightning") or s:find("thunder") or s:find("bolt") or s:find("spark") or s:find("volt") or s:find("flash") then
		return "lightning"
	elseif s:find("flame") or s:find("fire") or s:find("blaze") or s:find("burn") or s:find("sun") or s:find("heat") or s:find("blast") or s:find("explod") or s:find("nova") then
		return "flame"
	elseif s:find("ice") or s:find("frost") or s:find("snow") or s:find("freeze") or s:find("blizzard") then
		return "ice"
	elseif s:find("beam") or s:find("cannon") or s:find("laser") or s:find("ray") or s:find("hollow") or s:find("purple") or s:find("wave") then
		return "beam"
	elseif s:find("knife") or s:find("knives") or s:find("dagger") or s:find("fang") or s:find("claw") then
		return "knife"
	elseif s:find("meteor") or s:find("orb") or s:find("sphere") or s:find("rasen") or s:find("wish") or s:find("moon") or s:find("gravity") or s:find("pull") or s:find("blue") or s:find("red") then
		return "orb"
	elseif s:find("fist") or s:find("punch") or s:find("smash") or s:find("kick") or s:find("giant") or s:find("titan") or s:find("roller") or s:find("coloss") then
		return "fist"
	elseif s:find("shadow") or s:find("dark") or s:find("curse") or s:find("shrine") or s:find("eclipse") or s:find("clone") then
		return "shadow"
	elseif s:find("swap") or s:find("warp") or s:find("blink") or s:find("teleport") or s:find("time") then
		return "ring"
	elseif s:find("slash") or s:find("blade") or s:find("sword") or s:find("cut") or s:find("cleave") or s:find("water") or s:find("crescent") then
		return "slash"
	end
	return "orb"
end

local function part(parent: Instance, x: number, y: number, w: number, h: number, rot: number, round: number, col: Color3, z: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.Rotation = rot
	f.BackgroundColor3 = col
	f.BorderSizePixel = 0
	f.ZIndex = z or 3
	f.Parent = parent
	if round > 0 then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(round >= 0.5 and 1 or round, 0)
		c.Parent = f
	end
	return f
end

local function ring(parent: Instance, x: number, y: number, sz: number, thick: number, col: Color3, z: number?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(sz, sz)
	f.BackgroundTransparency = 1
	f.ZIndex = z or 3
	f.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = f
	local st = Instance.new("UIStroke")
	st.Color = col
	st.Thickness = thick
	st.Parent = f
	return f
end

local WHITE = Color3.fromRGB(246, 250, 255)
local GREY_HI = Color3.fromRGB(165, 170, 180)
local GREY_LO = Color3.fromRGB(108, 112, 122)

-- Builds (or rebuilds) the icon artwork inside `holder` for `skillId` with `accent` color (or greyscale if not ready).
function SkillArt.Draw(holder: Frame, skillId: string, accent: Color3, ready: boolean)
	holder:ClearAllChildren()
	local hi = ready and accent:Lerp(WHITE, 0.45) or GREY_HI
	local main = ready and accent or GREY_LO
	local core = ready and WHITE or GREY_HI

	local img = SkillArt.Images[skillId]
	if img and img ~= "" then
		local il = Instance.new("ImageLabel")
		il.BackgroundTransparency = 1
		il.Size = UDim2.fromScale(0.84, 0.84)
		il.AnchorPoint = Vector2.new(0.5, 0.5)
		il.Position = UDim2.fromScale(0.5, 0.5)
		il.Image = img
		il.ImageColor3 = ready and WHITE or GREY_LO
		il.ScaleType = Enum.ScaleType.Fit
		il.ZIndex = 3
		il.Parent = holder
		return
	end

	local kind = pickArchetype(skillId)
	if kind == "dash" then
		-- Double speed chevrons >>
		for _, dx in { -0.14, 0.14 } do
			part(holder, 0.5 + dx, 0.38, 0.34, 0.10, 40, 0.5, core, 4)
			part(holder, 0.5 + dx, 0.62, 0.34, 0.10, -40, 0.5, main, 3)
		end
	elseif kind == "star" then
		-- Radiant 4-point fusion star + inner core
		part(holder, 0.5, 0.5, 0.68, 0.18, 0, 0.5, main, 3)
		part(holder, 0.5, 0.5, 0.18, 0.68, 0, 0.5, main, 3)
		part(holder, 0.5, 0.5, 0.44, 0.14, 45, 0.5, hi, 4)
		part(holder, 0.5, 0.5, 0.44, 0.14, -45, 0.5, hi, 4)
		part(holder, 0.5, 0.5, 0.22, 0.22, 0, 0.5, core, 5)
	elseif kind == "tornado" then
		-- Stacked tapering cyclone bands
		part(holder, 0.50, 0.28, 0.66, 0.11, -6, 0.5, core, 4)
		part(holder, 0.52, 0.43, 0.52, 0.10, 5, 0.5, hi, 4)
		part(holder, 0.48, 0.58, 0.38, 0.09, -6, 0.5, main, 3)
		part(holder, 0.50, 0.72, 0.22, 0.08, 4, 0.5, main, 3)
	elseif kind == "shield" then
		-- Crest shield + wind/spirit core orb
		ring(holder, 0.5, 0.5, 0.68, 3, main, 3)
		part(holder, 0.5, 0.48, 0.44, 0.48, 0, 0.28, main, 3)
		part(holder, 0.5, 0.46, 0.24, 0.24, 0, 0.5, core, 5)
	elseif kind == "arrow" then
		-- Diagonal bow arc + piercing arrow shaft
		ring(holder, 0.44, 0.56, 0.58, 3, main, 3)
		part(holder, 0.50, 0.50, 0.68, 0.10, -45, 0.5, core, 4)
		part(holder, 0.68, 0.32, 0.28, 0.09, 0, 0.5, hi, 5)
		part(holder, 0.68, 0.32, 0.09, 0.28, 0, 0.5, hi, 5)
	elseif kind == "slash3" then
		-- Triple parallel katana slash marks
		part(holder, 0.34, 0.44, 0.56, 0.09, -42, 0.5, main, 3)
		part(holder, 0.50, 0.50, 0.70, 0.11, -42, 0.5, core, 4)
		part(holder, 0.66, 0.56, 0.56, 0.09, -42, 0.5, hi, 3)
	elseif kind == "slash" then
		-- Sweeping crescent blade arc
		part(holder, 0.50, 0.50, 0.74, 0.12, -35, 0.5, core, 4)
		part(holder, 0.46, 0.58, 0.58, 0.08, -35, 0.5, main, 3)
		part(holder, 0.54, 0.42, 0.46, 0.07, -35, 0.5, hi, 3)
	elseif kind == "staff" then
		-- Three-section articulated polearm + impact ring
		part(holder, 0.28, 0.66, 0.26, 0.09, -28, 0.5, main, 3)
		part(holder, 0.50, 0.50, 0.28, 0.10, -45, 0.5, core, 4)
		part(holder, 0.72, 0.32, 0.26, 0.09, -18, 0.5, hi, 4)
		ring(holder, 0.68, 0.36, 0.34, 2.5, hi, 3)
	elseif kind == "lightning" then
		-- Jagged thunderbolt
		part(holder, 0.54, 0.30, 0.38, 0.12, -55, 0.3, core, 4)
		part(holder, 0.50, 0.49, 0.34, 0.11, 14, 0.3, hi, 4)
		part(holder, 0.46, 0.68, 0.38, 0.12, -55, 0.3, main, 3)
	elseif kind == "flame" then
		-- Layered rising flame crest
		part(holder, 0.50, 0.58, 0.46, 0.46, 45, 0.25, main, 3)
		part(holder, 0.50, 0.44, 0.34, 0.42, 45, 0.3, hi, 4)
		part(holder, 0.50, 0.56, 0.20, 0.24, 45, 0.35, core, 5)
	elseif kind == "ice" then
		-- 6-point frost snowflake crystal
		for _, rot in { 0, 60, 120 } do
			part(holder, 0.5, 0.5, 0.66, 0.09, rot, 0.5, rot == 0 and core or hi, 4)
		end
		ring(holder, 0.5, 0.5, 0.32, 2.5, main, 5)
	elseif kind == "beam" then
		-- Horizontal energy cannon beam + muzzle ring
		ring(holder, 0.26, 0.50, 0.36, 3, hi, 4)
		part(holder, 0.56, 0.50, 0.62, 0.22, 0, 0.5, main, 3)
		part(holder, 0.56, 0.50, 0.62, 0.10, 0, 0.5, core, 5)
	elseif kind == "knife" then
		-- Fan of 3 throwing blades
		for i, rot in { -28, 0, 28 } do
			part(holder, 0.5 + (i - 2) * 0.16, 0.5, 0.11, 0.58, rot, 0.5, i == 2 and core or hi, 4)
		end
	elseif kind == "fist" then
		-- Heavy impact fist + shockwave ring
		ring(holder, 0.5, 0.5, 0.72, 2.5, hi, 3)
		part(holder, 0.5, 0.52, 0.44, 0.36, 0, 0.25, main, 4)
		part(holder, 0.5, 0.38, 0.38, 0.14, 0, 0.3, core, 5)
	elseif kind == "domain" then
		-- Planted spectral swords circle
		ring(holder, 0.5, 0.56, 0.64, 2.5, main, 3)
		for _, dx in { -0.20, 0, 0.20 } do
			part(holder, 0.5 + dx, 0.46, 0.08, 0.48, 0, 0.5, dx == 0 and core or hi, 4)
			part(holder, 0.5 + dx, 0.34, 0.18, 0.06, 0, 0.5, main, 5)
		end
	elseif kind == "ring" then
		-- Interlocking warp / vow rings
		ring(holder, 0.43, 0.46, 0.48, 3, core, 4)
		ring(holder, 0.57, 0.54, 0.48, 3, main, 3)
	elseif kind == "shadow" then
		-- Dark eclipse crescent + glowing eyes
		part(holder, 0.5, 0.5, 0.56, 0.56, 0, 0.5, main, 3)
		ring(holder, 0.5, 0.5, 0.64, 2.5, hi, 4)
		part(holder, 0.40, 0.48, 0.14, 0.08, 12, 0.5, core, 5)
		part(holder, 0.60, 0.48, 0.14, 0.08, -12, 0.5, core, 5)
	else
		-- Radiant energy orb + orbit ring
		ring(holder, 0.5, 0.5, 0.68, 2.5, hi, 3)
		part(holder, 0.5, 0.5, 0.44, 0.44, 0, 0.5, main, 4)
		part(holder, 0.45, 0.44, 0.18, 0.18, 0, 0.5, core, 5)
	end
end

return SkillArt
