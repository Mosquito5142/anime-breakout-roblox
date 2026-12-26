--!strict
-- A ball style as a living orb: shared energy core plus one gimmick per style. Set(pos, diameter) every frame.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FX = require(script.Parent:WaitForChild("FX"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Kit = ReplicatedStorage:WaitForChild("Kit")

local V, A, sin, pi = Vector3.new, CFrame.Angles, math.sin, math.pi
local WHITE = Color3.new(1, 1, 1)

local StyleOrb = {}
StyleOrb.__index = StyleOrb

local PLAIN: { [string]: Color3 } = { Blue = Color3.fromHex("2F8CFF"), Red = Color3.fromHex("FF2A3C"), Purple = Color3.fromHex("9A35FF") }
-- extra meshes per style: { kit name, scale, transparency, spin (x, y, z), tilt, whitened }
local GIMMICK: { [string]: { any } } = {
	SpiralOrb = { { "FX_Swirl", 0.62, 0.35, V(3, 11, 2), V(0, 0, 0), 0.6 }, { "FX_Swirl", 0.75, 0.6, V(-2, -8, 1), V(1, 0, 0), 0 }, { "FX_Ring", 0.95, 0.35, V(0, 6, 0), V(0.5, 0, 0.3), 0.3 } },
	-- Common
	CrimsonFireball = { { "FX_Flame", 0.62, 0.25, V(0, 3, 0), V(0, 0, 0), 0 }, { "FX_Flame", 0.46, 0.1, V(0, -4, 0), V(0, 1, 0), 0.45 } },
	GaleBreezeOrb = { { "FX_Swirl", 0.72, 0.3, V(0, 12, 0), V(0.3, 0, 0), 0.5 }, { "FX_Ring", 0.95, 0.45, V(0, -9, 0), V(-0.6, 0, 0.4), 0.2 } },
	IronGuardOrb = { { "FX_Ring", 0.92, 0.15, V(0, 4, 0), V(0.2, 0, 0.2), 0.35 }, { "FX_Ring", 0.92, 0.25, V(0, -4, 0), V(1.3, 0, -0.2), 0.1 } },
	AquaFlowOrb = { { "FX_Swirl", 0.68, 0.28, V(2, 9, -2), V(0.2, 0, 0), 0.55 }, { "FX_Shock", 0.85, 0.45, V(0, -6, 0), V(0.8, 0, 0.3), 0.25 } },
	-- Rare
	ThunderSparkOrb = { { "FX_Star", 0.75, 0.35, V(0, 14, 0), V(pi / 2, 0, 0), 0.6 }, { "FX_Swirl", 0.6, 0.6, V(9, 5, 7), V(0, 0, 0), 0.4 } },
	EmeraldPulseOrb = { { "FX_Ring", 1.0, 0.25, V(0, 7, 0), V(0.6, 0, 0.5), 0.45 }, { "FX_Star", 0.68, 0.3, V(0, -10, 0), V(pi / 2, 0, 0), 0.3 } },
	MagmaCoreOrb = { { "FX_Flame", 0.7, 0.2, V(0, 4, 0), V(0, 0, 0), 0.1 }, { "FX_Shock", 0.92, 0.35, V(0, -5, 0), V(0.4, 0, 0.2), 0.5 } },
	FrostShardOrb = { { "FX_Star", 0.85, 0.22, V(0, 8, 0), V(pi / 2, 0, 0), 0.65 }, { "FX_Star", 0.72, 0.32, V(0, -8, 0), V(0.2, 0, 0.5), 0.3 } },
	-- Epic
	VoidSpiralStar = {
		{ "FX_Slash", 0.95, 0.1, V(0, 12, 0), V(1.05, 0, 0), 0.5, 1.0 }, { "FX_Slash", 0.95, 0.1, V(0, 12, 0), V(1.05, pi / 2, 0), 0.5, 1.0 },
		{ "FX_Slash", 0.95, 0.1, V(0, 12, 0), V(1.05, pi, 0), 0.5, 1.0 }, { "FX_Slash", 0.95, 0.1, V(0, 12, 0), V(1.05, -pi / 2, 0), 0.5, 1.0 },
	},
	SolarFlareOrb = { { "FX_Flame", 0.78, 0.18, V(0, 6, 0), V(0, 0, 0), 0.2 }, { "FX_Ring", 1.12, 0.2, V(0, -8, 0), V(0.9, 0, 0.4), 0.55 }, { "FX_Star", 0.72, 0.25, V(0, 11, 0), V(pi / 2, 0, 0), 0.7 } },
	PlasmaVoltOrb = { { "FX_Swirl", 0.78, 0.25, V(8, 14, 4), V(0, 0, 0), 0.5 }, { "FX_Ring", 1.05, 0.25, V(0, -12, 0), V(1.1, 0, 0.6), 0.35 }, { "FX_Star", 0.7, 0.3, V(0, 16, 0), V(pi / 2, 0, 0), 0.7 } },
	ShadowVortexOrb = { { "FX_Swirl", 0.85, 0.2, V(-4, 13, 3), V(0.4, 0, 0), 0.15 }, { "FX_Slash", 0.95, 0.15, V(0, -11, 0), V(0.8, 0, 0), 0.4, 0.9 }, { "FX_Slash", 0.95, 0.15, V(0, -11, 0), V(0.8, pi, 0), 0.4, 0.9 } },
	-- Legendary
	DragonEmberOrb = { { "FX_Flame", 0.85, 0.15, V(0, 5, 0), V(0, 0, 0), 0.15 }, { "FX_Slash", 1.02, 0.12, V(0, 10, 0), V(0.9, 0, 0), 0.5, 0.95 }, { "FX_Slash", 1.02, 0.12, V(0, 10, 0), V(0.9, pi, 0), 0.5, 0.95 }, { "FX_Ring", 1.15, 0.22, V(0, -6, 0), V(0.5, 0, -0.5), 0.4 } },
	TempestCrownOrb = { { "FX_Tornado", 0.65, 0.32, V(0, 15, 0), V(0.15, 0, 0), 0.4 }, { "FX_Ring", 1.15, 0.18, V(0, -9, 0), V(0.8, 0, 0.4), 0.55 }, { "FX_Ring", 1.0, 0.24, V(0, 11, 0), V(-0.9, 0, 0.3), 0.2 } },
	StarlightAegisOrb = { { "FX_Ring", 1.12, 0.14, V(0, 5, 0), V(1.0, 0, 0.2), 0.5 }, { "FX_Ring", 1.22, 0.22, V(0, -4, 0), V(-0.8, 0, 0.9), 0.25 }, { "FX_Star", 0.9, 0.18, V(0, 12, 0), V(pi / 2, 0, 0), 0.75 } },
	-- Mythic
	GoldenSpiritOrb = { { "FX_Ring", 1.0, 0.1, V(0, 2, 0), V(1.1, 0, 0), 0.4 }, { "FX_Ring", 1.18, 0.25, V(0, -1.6, 0), V(-0.9, 0, 0.7), 0.1 }, { "FX_Swirl", 0.6, 0.45, V(2, 5, 1), V(0, 0, 0), 0.7 } },
	EclipseNovaOrb = { { "FX_Ring", 1.12, 0.1, V(0, 8, 0), V(1.1, 0, 0.3), 0.3 }, { "FX_Slash", 1.08, 0.1, V(0, -13, 0), V(1.0, 0, 0), 0.5, 1.05 }, { "FX_Slash", 1.08, 0.1, V(0, -13, 0), V(1.0, 2 * pi / 3, 0), 0.5, 1.05 }, { "FX_Slash", 1.08, 0.1, V(0, -13, 0), V(1.0, 4 * pi / 3, 0), 0.5, 1.05 } },
	-- Prism
	PrismaticInfinityOrb = { { "FX_Ring", 1.08, 0.1, V(0, 6, 0), V(1.05, 0, 0.2), 0.5 }, { "FX_Ring", 1.24, 0.16, V(0, -5, 0), V(-0.95, 0, 0.8), 0.25 }, { "FX_Star", 0.88, 0.18, V(0, 13, 0), V(pi / 2, 0, 0), 0.7 }, { "FX_Swirl", 0.72, 0.35, V(4, 10, 3), V(0, 0, 0), 0.55 } },
}

function StyleOrb.new(styleId: string, small: boolean?)
	local cfg = GameConfig.GachaPool.ById[styleId]
	local color: Color3 = cfg and cfg.Color or PLAIN[styleId] or WHITE
	local self = setmetatable({}, StyleOrb)
	local far = V(0, -80, 0)
	self.id, self.color, self.small = styleId, color, small == true
	self.core = FX.Ball(far, 1, WHITE:Lerp(color, 0.15), 0)
	self.glow = FX.Ball(far, 1, color, 0.45)
	self.halo = FX.Ball(far, 1, color, 0.82)
	self.extras = {}
	for _, g in GIMMICK[styleId] or { { "FX_Swirl", 0.55, 0.6, V(5, 9, 3), V(0, 0, 0), 0 } } do
		local src = Kit:WaitForChild(g[1]) :: BasePart
		table.insert(self.extras, { p = FX.Mesh(g[1], CFrame.new(far), 0.1, color:Lerp(WHITE, g[6]), g[3]), base = src.Size, scale = g[2], spin = g[4], tilt = g[5], off = g[7] })
	end
	local m = Instance.new("ParticleEmitter")
	m.Texture = styleId == "CrimsonFireball" and "rbxasset://textures/particles/fire_main.dds" or "rbxasset://textures/particles/sparkles_main.dds"
	m.Color, m.LightEmission, m.LightInfluence = ColorSequence.new(WHITE, color), 1, 0
	m.Lifetime, m.Rate, m.Drag = NumberRange.new(0.2, 0.45), small and 12 or 42, 2
	m.SpreadAngle = Vector2.new(180, 180)
	if styleId == "CrimsonFireball" then
		m.Acceleration = V(0, 9, 0)
	end
	m.Parent = self.core
	self.motes = m
	local l = Instance.new("PointLight")
	l.Color, l.Brightness = color, small and 0.7 or 1.2
	l.Parent = self.core
	self.light = l
	self.zap = 0
	self.last = -1
	return self
end

function StyleOrb:Set(pos: Vector3, d: number)
	local t = os.clock()
	d = math.max(d, 0.05)
	self.core.Size, self.core.CFrame = V(d, d, d) * (0.52 + 0.03 * sin(t * 31)), CFrame.new(pos)
	self.glow.Size, self.glow.CFrame = V(d, d, d), CFrame.new(pos)
	self.halo.Size, self.halo.CFrame = V(d, d, d) * (1.4 + 0.08 * sin(t * 13)), CFrame.new(pos)
	for _, e in self.extras do
		local w = e.spin * t
		e.p.Size = e.base * d * e.scale
		local lift = self.id == "CrimsonFireball" and d * 0.18 or 0
		e.p.CFrame = CFrame.new(pos + V(0, lift, 0)) * A(e.tilt.X, 0, e.tilt.Z) * A(w.X, w.Y + e.tilt.Y, w.Z) * CFrame.new(0, 0, -(e.off or 0) * d * 0.62)
	end
	if math.abs(self.last - d) > 0.03 then -- sequences are only rebuilt when the size really changes
		self.last = d
		self.motes.Size = NumberSequence.new(d * 0.3, 0)
		self.motes.Speed = NumberRange.new(d * 1.1, d * 2.4)
		self.light.Range = 6 + d * 6
	end
	if self.id == "PrismaticInfinityOrb" then
		local rc = Color3.fromHSV((t * 0.28) % 1, 0.65, 1)
		self.glow.Color = rc
		self.halo.Color = rc
		self.light.Color = rc
		for i, e in self.extras do
			e.p.Color = Color3.fromHSV(((t * 0.28) + i * 0.18) % 1, 0.55, 1)
		end
	end
	if (self.id == "ThunderSparkOrb" or self.id == "PlasmaVoltOrb") and t > self.zap then
		self.zap = t + (self.small and 0.35 or 0.09)
		local r = FX.Rng
		local dir = V(r:NextNumber(-1, 1), r:NextNumber(-1, 1), r:NextNumber(-1, 1))
		if dir.Magnitude > 0.1 then
			FX.Bolt(pos, pos + dir.Unit * d * r:NextNumber(0.9, 1.5), self.color, 0.14, d * 0.22, d * 0.09)
		end
	end
end

function StyleOrb:Destroy()
	self.core:Destroy()
	self.glow:Destroy()
	self.halo:Destroy()
	for _, e in self.extras do
		e.p:Destroy()
	end
end

return StyleOrb
