--!strict
-- In-play visuals for the roster powers (server: HeroPowers). One entry per visual kind.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local SkillShow = require(script.Parent:WaitForChild("SkillShow"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Remotes = require(ReplicatedStorage.Shared:WaitForChild("Remotes"))

local V, A = Vector3.new, CFrame.Angles
local WHITE = Color3.new(1, 1, 1)
local INK = Color3.fromHex("1A1430")
local rng = FX.Rng
local Kit = ReplicatedStorage:WaitForChild("Kit")
local FLOOR = GameConfig.ARENA_ORIGIN.Y
local arena = Workspace:WaitForChild("World"):WaitForChild("Arena")

-- runs fn(progress, seconds) every frame for t seconds, then cleans up
local function play(t: number, fn: (number, number) -> (), done: (() -> ())?)
	local t0 = os.clock()
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		local e = os.clock() - t0
		fn(math.min(1, e / t), e)
		if e >= t then
			conn:Disconnect()
			if done then
				done()
			end
		end
	end)
end
local function span(p: BasePart, a: Vector3, b: Vector3, w: number, h: number?)
	local len = math.max(0.1, (b - a).Magnitude)
	p.Size = V(w, h or w, len)
	p.CFrame = CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.001))
end
local function up(p: Vector3, y: number): Vector3
	return V(p.X, FLOOR + y, p.Z)
end

local kinds: { [string]: (Vector3, Color3, any) -> () } = {}

function kinds.boom(at, color, d)
	local r = d.Radius or 6
	local core = FX.Ball(up(at, 1.5), 1, WHITE:Lerp(color, 0.25), 0)
	FX.Fade(core, 0.3, { Size = V(r, r, r) * 1.5 })
	FX.Ring(up(at, 0.4), 1, r, color, 0.4)
	FX.Puffs(up(at, 1), 5, r * 0.8, 1.6, INK:Lerp(color, 0.35), 0.6, 3)
	FX.Burst(up(at, 1.5), "spark", 18, WHITE, color, 36, 1.4, 0.45)
	FX.Rubble(up(at, 0.2), 5, r * 0.9, INK:Lerp(color, 0.3))
	FX.Scorch(up(at, 0.15), r * 0.55, color)
	FX.Sound("blast", 1.2 + rng:NextNumber(0, 0.4), 0.6)
	FX.Shake(0.7)
end
function kinds.ring(at, color, d)
	FX.Ring(up(at, 0.5), 1, d.Radius, color, 0.25 + d.Radius * 0.014)
	FX.Ring(up(at, 0.8), 0.5, d.Radius * 0.8, WHITE, 0.25 + d.Radius * 0.01, "FX_Ring")
	if d.Radius > 6 then
		FX.Sound("sub", 1, 0.5)
		FX.Shake(0.4 + d.Radius * 0.02)
	end
end
local function streak(at: Vector3, to: Vector3, color: Color3, w: number, t: number, y: number)
	local a, b = up(at, y), up(to, y)
	local outer, inner = FX.Box(CFrame.new(a), V(w, 0.4, 1), color, 0.25), FX.Box(CFrame.new(a), V(w * 0.4, 0.6, 1), WHITE, 0)
	span(outer, a, b, w * 1.6, 0.4)
	span(inner, a, b, w * 0.6, 0.6)
	FX.Fade(outer, t, { Size = V(0.1, 0.2, outer.Size.Z) })
	FX.Fade(inner, t * 0.7, { Size = V(0.05, 0.2, inner.Size.Z) })
end
function kinds.line(at, color, d)
	streak(at, d.To, color, d.Width, 0.4, 2)
	FX.Sound("slash", 0.8, 0.4)
end
function kinds.cut(at, color, d)
	streak(at, d.To, color, d.Width, 0.35, 2.4)
	FX.Sound("slash", 1 + rng:NextNumber(0, 0.3), 1)
	FX.Shake(0.5)
end
function kinds.slay(at, color, d) -- blades out of nowhere across the boss's body; the last pair is the big one
	local n = d.Last and 2 or 3
	for i = 1, n do
		local p = up(at, d.Last and 9 or rng:NextNumber(3, 15)) + V(d.Last and 0 or rng:NextNumber(-7, 7), 0, 1)
		local tilt = d.Last and (i == 1 and 0.7 or -0.7) or rng:NextNumber(-1.3, 1.3)
		FX.Cut(CFrame.new(p) * A(-0.5, 0, tilt), d.Last and 40 or rng:NextNumber(13, 24), i == 1 and WHITE or color, d.Last and 0.6 or 0.26, d.Last and 2 or 0.8)
	end
	FX.Sound(d.Last and "cleave" or "slash", d.Last and 0.7 or rng:NextNumber(0.8, 1.6), d.Last and 1.4 or 0.6)
	FX.Shake(d.Last and 2 or 0.7)
	if d.Last then
		FX.Ring(up(at, 0.5), 1, 22, color, 0.5)
		FX.Flash(color, 0.35, 0.3)
	end
end
function kinds.kick(at, color, d)
	local ball = FX.Ball(up(at, 2), 2.2, color:Lerp(WHITE, 0.4), 0)
	FX.Fade(ball, 0.16, { CFrame = CFrame.new(up(d.To, 2)) }, "Linear")
	streak(at, d.To, color, 1, 0.3, 2)
	FX.Star(CFrame.new(up(d.To, 2.5)) * A(-1, 0, 0), 4, WHITE, 0.25)
	FX.Sound("punch", 1.2, 0.8)
	FX.Shake(0.5)
end
function kinds.echo(at, color, d)
	for i = 0, 2 do
		task.delay(i * 0.05, function()
			FX.Ring(CFrame.new(up(at:Lerp(d.To, i / 2.5), 2.5)) * A(math.pi / 2, 0, 0), 1, 5 - i, color, 0.4, "FX_Ring")
		end)
	end
	streak(at, d.To, color, d.Width, 0.45, 2)
	FX.Sound("tick", 0.7, 1.5)
	FX.Sound("energyBlast", 1.1, 0.7)
	FX.Shake(0.9)
end
function kinds.crack(at, color, d)
	local a: Vector3 = up(at, 0.35)
	local b: Vector3 = up(d.To, 0.35)
	local last = a
	for i = 1, 6 do -- a jagged split in the street
		local p = a:Lerp(b, i / 6) + V(i < 6 and rng:NextNumber(-2, 2) or 0, 0, 0)
		local gap = FX.Box(CFrame.new(a), V(1, 1, 1), INK, 0)
		span(gap, last, p, 1.8 - i * 0.2, 0.3)
		task.delay(0.7, FX.Fade, gap, 0.5)
		FX.Puffs(p, 1, 2, 1.6, color:Lerp(INK, 0.5), 0.6, 4)
		last = p
	end
	FX.Sound("rock", 0.8, 0.9)
	FX.Shake(1)
end
function kinds.flame(at, color)
	local f = FX.Mesh("FX_Flame", CFrame.new(up(at, 0.2)), 2.4, color, 0.15)
	FX.Fade(f, 0.7, { Size = f.Size * V(0.5, 1.7, 0.5) })
	FX.Burst(up(at, 1), "spark", 8, Color3.fromHex("FFE08A"), color, 14, 1.2, 0.6, V(0, 20, 0))
	FX.Sound("fireWhoosh", 1.2, 0.4)
end
function kinds.frost(at, color)
	FX.Sound("ice", 1.3, 0.3)
	for i = 1, 3 do
		local s = FX.Box(CFrame.new(up(at, 1.6)) * A(rng:NextNumber(-0.5, 0.5), i, rng:NextNumber(-0.5, 0.5)), V(0.5, 0.2, 0.5), color, 0.1)
		FX.Fade(s, 0.9, { Size = V(0.7, rng:NextNumber(3, 5), 0.7) })
	end
end
function kinds.bolt(at, color, d)
	FX.Bolt(d.Sky and up(at, 15) or up(at, 2), d.Sky and up(at, 0.5) or up(d.To, 2), color, 0.28, 1.4, 0.7)
	FX.Sound("zap", 1 + rng:NextNumber(0, 0.4), 0.6)
	FX.Shake(0.25)
end
function kinds.sky(at, color, d)
	for i = -1, 1 do
		FX.Bolt(up(at, 46) + V(i * 3, 0, 0), up(at, 0.3), i == 0 and WHITE or color, 0.4, 2, 0.6 + d.Radius * 0.12)
	end
	FX.Ring(up(at, 0.4), 1, d.Radius, color, 0.45)
	FX.Burst(up(at, 1), "spark", 24, WHITE, color, 44, 1.6, 0.5)
	FX.Rubble(up(at, 0.2), 6, d.Radius, INK:Lerp(color, 0.25))
	FX.Scorch(up(at, 0.15), d.Radius * 0.6, color)
	FX.Sound("thunder", 1.7 - d.Radius * 0.06, 1)
	FX.Shake(d.Radius * 0.13)
end

function kinds.breaker(at, color, d)
	local r = d.Radius
	for i = 1, 3 do
		task.delay((i - 1) * 0.07, function()
			FX.Ring(up(at, 0.4 + i * 0.3), 1, r * (0.7 + i * 0.25), i == 2 and color or WHITE, 0.4 + i * 0.1)
		end)
	end
	for i = 1, 9 do -- slabs of the street jump
		local a = i / 9 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local dir = V(math.cos(a), 0, math.sin(a))
		local p = FX.Box(CFrame.new(up(at, 0) + dir * 3), V(2.2, 1, 1.6), INK:Lerp(color, 0.25), 0)
		p.Material = Enum.Material.Slate
		play(0.7, function(k)
			p.CFrame = CFrame.new(up(at, math.sin(k * math.pi) * 6 - 0.4) + dir * (3 + k * r * 0.9)) * A(k * 7 + i, k * 5, i)
		end, function()
			p:Destroy()
		end)
	end
	FX.Burst(up(at, 1.5), "spark", 40, WHITE, color, 60, 2, 0.5)
	FX.Puffs(up(at, 1), 9, r * 0.8, 2.6, INK:Lerp(WHITE, 0.65), 0.9, 3)
	FX.Flash(WHITE, 0.4, 0.2)
	FX.Sound("rock", 0.7, 1.4)
	FX.Shake(2.4)
end
function kinds.inferno(at, color, d) -- a wall of fire runs from the player to the boss
	local hot = Color3.fromHex("FFE27A")
	local flames = {}
	for i = 1, 9 do
		local x = (i - 5) * 6.2
		flames[i] = { p = FX.Mesh("FX_Flame", CFrame.new(x, FLOOR, 8), 1, i % 2 == 0 and hot or color, 0.12), x = x, s = rng:NextNumber(0.8, 1.25) }
		flames[i].base = flames[i].p.Size
	end
	play(d.Time, function(k, t)
		local z = 8 - k * 46
		for i, f in flames do
			local s = f.s * (3.4 + math.sin(t * 24 + i) * 0.4) * math.min(1, k * 6)
			f.p.Size = f.base * V(s, s * 1.5, s)
			f.p.CFrame = CFrame.new(f.x, FLOOR + s * 1.1, z + math.abs(f.x) * 0.22) * A(0, t * (i % 2 == 0 and 9 or -8), 0)
		end
		if rng:NextNumber() < 0.5 then
			FX.Burst(V(rng:NextNumber(-26, 26), FLOOR + 2, z + 3), "spark", 6, hot, color, 24, 1.6, 0.6, V(0, 18, 0))
		end
	end, function()
		for _, f in flames do
			FX.Fade(f.p, 0.35, { Size = f.p.Size * 1.3 })
		end
	end)
	FX.Ring(V(0, FLOOR + 0.5, 8), 4, 40, color, 0.9)
	FX.Sound("fireBlast", 0.6, 1.8)
	FX.Sound("fireWhoosh", 0.7, 1.4)
	FX.Shake(2.6)
end


-- a modelled thing thrown from one spot to another: wolves, shuriken, fists, the dragon's head
function kinds.prop(at, color, d)
	local src = Kit:WaitForChild(d.Mesh) :: BasePart
	local from, to = up(at, d.High or 2.2), up(d.To, d.Low or 2.2)
	local p = src:Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = src.Size * d.Size
	if d.Tint then
		if p:IsA("MeshPart") then
			p.TextureID = ""
		end
		p.Color, p.Material = d.Tint, d.Glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
	end
	p.Parent = FX.Folder
	local turn = d.Flip and FX.FLIP or CFrame.new()
	local dir = CFrame.lookAt(from, to + V(0, 0, 0.001)).Rotation
	local lastPuff = 0
	play(d.Time, function(k, t)
		local pos = from:Lerp(to, k) + V(0, math.sin(k * math.pi) * (d.Leap or 0), 0)
		p.CFrame = CFrame.new(pos) * (d.Spin and A(0.25, t * d.Spin, 0) or dir * turn)
		if t - lastPuff > 0.04 then
			lastPuff = t
			if d.Fire then
				FX.Burst(pos, "spark", 8, Color3.fromHex("FFE27A"), color, 20, 2.4, 0.4, V(0, 14, 0))
			elseif d.Body then -- the neck stays where the head has been
				local ring = FX.Ball(pos, 3.2, Color3.fromHex("8A5E30"), 0, Enum.Material.Wood)
				task.delay(0.45, FX.Fade, ring, 0.4, { Size = V(0.3, 0.3, 0.3) })
			elseif d.Mesh ~= "P_Thunderbird" then
				FX.Fade(FX.Ball(pos, 1.8, color, 0.5), 0.25, { Size = V(0.1, 0.1, 0.1) })
			end
		end
	end, function()
		FX.Fade(p, 0.14, { Size = p.Size * 1.15 })
		FX.Star(CFrame.new(to + V(0, 1, 0)) * A(-1, 0, 0), 3.5, WHITE:Lerp(color, 0.4), 0.22)
		FX.Sound("land", 0.9 + rng:NextNumber(0, 0.4), 0.9)
		FX.Shake(0.4)
	end)
end
function kinds.beam(at, color, d) -- a solid bar of light from the ball to the boss
	local a, b = up(at, 2.6), up(d.To, 4)
	local w = d.Width
	for i, l in { { 1.9, color, 0.55 }, { 1.2, color:Lerp(WHITE, 0.35), 0.2 }, { 0.6, WHITE, 0 } } do
		local p = FX.Box(CFrame.new(a), V(1, 1, 1), l[2], l[3])
		p.Shape = Enum.PartType.Cylinder
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b) * A(0, math.pi / 2, 0)
		p.Size, p.CFrame = V(len, w * l[1], w * l[1]), cf
		task.delay(0.1 + i * 0.04, FX.Fade, p, 0.3, { Size = V(len, 0.05, 0.05) })
	end
	for i = 1, 4 do
		FX.Ring(CFrame.lookAt(a:Lerp(b, i / 4.5), b) * A(math.pi / 2, 0, 0), w * 0.5, w * 2.2, color, 0.3 + i * 0.05, "FX_Ring")
	end
	FX.Flash(color, 0.35, 0.2)
	FX.Sound("energyBlast", 0.9, 1.1)
	FX.Sound("lunge", 0.6, 1)
	FX.Shake(1.4)
end
function kinds.nova(at, color, d) -- the big one: a dome that swells, pops, and rolls dust down the street
	local r = d.Radius
	local dome = FX.Ball(up(at, 2), 2, color, 0.35)
	local core = FX.Ball(up(at, 2), 1.5, WHITE, 0)
	FX.Fade(dome, 0.55, { Size = V(r, r, r) * 1.5 }, "Quint")
	FX.Fade(core, 0.35, { Size = V(r, r, r) * 0.9 }, "Quint")
	for i = 1, 3 do
		FX.Ring(up(at, 0.3 + i * 0.4), 1, r * (0.6 + i * 0.25), i == 2 and WHITE or color, 0.35 + i * 0.12)
	end
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local f = FX.Mesh("FX_Flame", CFrame.new(up(at, 0.5) + V(math.cos(a), 0, math.sin(a)) * r * 0.3), r * 0.09, i % 2 == 0 and WHITE:Lerp(color, 0.4) or color, 0.1)
		FX.Fade(f, 0.5, { Size = f.Size * V(1.6, 2.4, 1.6), CFrame = f.CFrame + V(math.cos(a), 0.4, math.sin(a)) * r * 0.35 })
	end
	FX.Burst(up(at, 2), "spark", 30 + r, WHITE, color, 30 + r * 2, 2.2, 0.7)
	FX.Puffs(up(at, 1), 9, r * 0.9, 1.4 + r * 0.08, INK:Lerp(color, 0.45), 0.9, 4)
	FX.Flash(color, 0.4, 0.25)
	FX.Rubble(up(at, 0.2), 10, r * 0.9, INK:Lerp(color, 0.3))
	FX.Scorch(up(at, 0.15), r * 0.7, color, 2)
	FX.Sound("blastBig", 1.15 - r * 0.02, 1.5)
	FX.Shake(0.8 + r * 0.07)
end
function kinds.pillar(at, color, d) -- fire that stands up out of the asphalt
	local r = d.Radius
	for i = 1, 3 do
		local f = FX.Mesh("FX_Flame", CFrame.new(up(at, 0)), r * 0.34, i == 1 and WHITE or i == 2 and color or color:Lerp(INK, 0.3), 0.1 * i)
		local base = f.Size
		play(0.75, function(k, t)
			local e = math.min(1, k * 5) * (1 - math.max(0, k - 0.6) / 0.4)
			f.Size = V(math.max(0.05, base.X * (0.5 + i * 0.28) * e), math.max(0.05, base.Y * (5.4 - i) * e), math.max(0.05, base.Z * (0.5 + i * 0.28) * e))
			f.CFrame = CFrame.new(up(at, f.Size.Y * 0.48)) * A(0, t * (i % 2 == 0 and 14 or -11) + i, 0)
		end, function()
			f:Destroy()
		end)
	end
	FX.Ring(up(at, 0.4), 1, r, color, 0.4)
	FX.Burst(up(at, 2), "spark", 24, WHITE, color, 38, 1.8, 0.7, V(0, 30, 0))
	FX.Scorch(up(at, 0.15), r * 0.7, color, 1.8)
	FX.Sound("fireBlast", 0.9, 1)
	FX.Shake(1.1)
end
function kinds.vortex(at, color, d) -- space wound up like a drain
	local r = d.Radius
	local hole = FX.Ball(up(at, 2.5), 1, INK, 0, Enum.Material.SmoothPlastic)
	local arms = {}
	for i = 1, 3 do
		arms[i] = FX.Mesh("FX_Tornado", CFrame.new(up(at, 2.5)), 1, i == 2 and WHITE or color, 0.15 * i)
	end
	local base = arms[1].Size
	play(d.Time, function(k, t)
		local e = math.sin(math.min(1, k * 1.25) * math.pi * 0.5) * (k > 0.85 and (1 - k) / 0.15 or 1)
		hole.Size = V(1, 1, 1) * math.max(0.05, r * 0.5 * e)
		for i, p in arms do
			local s = math.max(0.03, r * 0.55 * e * (0.6 + i * 0.25))
			p.Size = base * V(s, 0.7, s)
			p.CFrame = CFrame.new(up(at, 2.4 + i * 0.15)) * A(0, -t * (20 - i * 3), 0)
		end
	end, function()
		hole:Destroy()
		for _, p in arms do
			p:Destroy()
		end
		FX.Ring(up(at, 1), r, 0.5, color, 0.2)
		FX.Star(CFrame.new(up(at, 3)) * A(-1, 0, 0), 6, WHITE, 0.25)
		FX.Sound("charge", 0.6, 1.2)
	end)
	FX.Sound("void", 0.7, 1.4, d.Time)
	FX.Shake(0.8)
end
function kinds.darkspark(at, color, d) -- space distorts: ink-black lightning with a red edge
	local r = d.Radius
	local centre = up(at, 3)
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local tip = centre + V(math.cos(a) * r, rng:NextNumber(-1.5, 5), math.sin(a) * r)
		FX.Bolt(centre, tip, i % 2 == 0 and color or Color3.fromHex("FF5060"), 0.35, 1.6, 0.9)
		local ink = FX.Box(CFrame.lookAt((centre + tip) / 2, tip), V(0.5, 0.5, (tip - centre).Magnitude), Color3.new(0, 0, 0), 0)
		ink.Material = Enum.Material.SmoothPlastic
		FX.Fade(ink, 0.3, { Size = V(0.05, 0.05, ink.Size.Z * 1.2) })
	end
	FX.Star(CFrame.new(centre) * A(-0.9, 0, 0), r * 0.8, WHITE, 0.22)
	FX.Ring(up(at, 0.4), 1, r * 1.1, color, 0.35)
	FX.ImpactFrame(color)
	FX.Sound("punch", 0.9, 1.2)
	FX.Sound("zap", 0.8, 1)
	FX.Shake(0.6 + r * 0.1)
end
function kinds.gale(at, color, d) -- a punch's worth of wind: rings and dust tearing up the lane
	local a, b = up(at, 3), up(d.To, 4)
	for i = 0, 6 do
		task.delay(i * 0.035, function()
			local cf = CFrame.lookAt(a:Lerp(b, i / 6), b + V(0, 0, 0.001)) * A(math.pi / 2, 0, 0)
			FX.Ring(cf, d.Width * 0.25, d.Width * (0.8 + i * 0.08), i % 2 == 0 and WHITE or color, 0.38, "FX_Ring")
			FX.Puffs(up(a:Lerp(b, i / 6), 0.6), 3, d.Width * 0.9, 1.5, Color3.fromHex("E4DCE8"), 0.6, 2)
		end)
	end
	for i = -2, 2 do
		streak(at + V(i * d.Width * 0.22, 0, 0), d.To + V(i * d.Width * 0.3, 0, 0), i == 0 and color or WHITE, 0.4, 0.35, 2 + math.abs(i))
	end
	FX.Sound("wind", 1.3, 1.6, 0.6)
	FX.Sound("sub", 1, 1)
	FX.Shake(1.4)
end
function kinds.spike(at, color, d) -- a cluster of ice shoots out of the ground
	for i = 1, 5 do
		local a = i * 1.26 + rng:NextNumber(-0.3, 0.3)
		local lean = i == 1 and 0 or 0.45
		local h = d.Radius * (i == 1 and 2.3 or rng:NextNumber(1.1, 1.7))
		local root = CFrame.new(up(at, 0)) * A(0, a, 0) * A(-lean, 0, 0)
		local p = Instance.new("WedgePart")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Transparency = Enum.Material.Glass, color:Lerp(WHITE, i % 2 * 0.35), 0.12
		p.Size, p.CFrame = V(1.2, 0.2, 1.2), root
		p.Parent = FX.Folder
		FX.Tween(p, 0.12, { Size = V(d.Radius * 0.42, h, d.Radius * 0.42), CFrame = root * CFrame.new(0, h * 0.45, 0) }, "Back")
		task.delay(0.75 + i * 0.04, FX.Fade, p, 0.35, { Size = V(0.1, h * 0.4, 0.1) })
	end
	FX.Burst(up(at, 1.5), "spark", 12, WHITE, color, 24, 1.3, 0.5)
	FX.Sound("ice", 1 + rng:NextNumber(0, 0.4), 0.8)
	FX.Shake(0.45)
end


-- เอฟเฟกต์เสริมสำหรับฮีโร่ชุดใหม่ 6 ตัวแรก (Zero-Neon cel-shaded)
function kinds.wire(at, color, d) -- สายเคเบิลคู่ตึงเปรี๊ยะ ควันแก๊สขาว และรอยฟันกากบาทที่เป้า (SpinningCaptain)
	local a, b = up(at, 2.2), up(d.To or at, 2.2)
	if (b - a).Magnitude < 0.5 then
		b = a - V(0, 0, 0.5)
	end
	local cf, life = CFrame.lookAt(a, b), d.Time or 0.45
	local function steel(size: Vector3, c: Color3): Part
		local p = FX.Box(CFrame.new(0, -120, 0), size, c, 0)
		p.Material = Enum.Material.SmoothPlastic
		return p
	end
	local dark = color:Lerp(INK, 0.5)
	local lines = {}
	for i, side in { 1, -1 } do
		lines[i] = { from = cf * V(side * 0.9, 0, 0), to = cf * V(side * 0.45, 0, -(b - a).Magnitude), ink = steel(V(1, 1, 1), INK), rope = steel(V(1, 1, 1), color), hook = steel(V(0.8, 0.24, 0.8), dark) }
	end
	play(life, function(k, t) -- shoots out, hums while taut, thins away
		local shot, w = math.min(1, t / 0.07), 0.2 * (1 - math.max(0, (k - 0.6) / 0.4)) + 0.02
		for _, l in lines do
			local tip = l.from:Lerp(l.to, shot)
			local hum = V(0, math.sin(t * 90) * 0.12 * (1 - k), 0)
			span(l.rope, l.from + hum, tip, w)
			span(l.ink, l.from + hum - V(0, 0.12, 0), tip - V(0, 0.12, 0), w * 2.1, w)
			l.hook.CFrame = CFrame.lookAt(tip, tip + cf.LookVector) * A(0, math.pi / 4, 0)
		end
	end, function()
		for _, l in lines do
			l.rope:Destroy()
			l.ink:Destroy()
			l.hook:Destroy()
		end
	end)
	-- gas kicks out behind him, away from the pull
	for _, side in { 1, -1 } do
		FX.Puffs(cf * V(side * 1.5, -0.7, 1.6), 3, 2.2, 0.95, WHITE, 0.42, 1)
	end
	FX.Burst(cf * V(0, -0.5, 1.4), "smoke", 8, WHITE, color, 14, 2.2, 0.4, V(0, 3, 0))
	task.delay(0.07, function() -- the hooks bite: two crossed cuts, an ink rim under each
		for i, turn in { 0.75, -0.75 } do
			for layer = 0, 1 do
				local c = CFrame.new(b + V(0, 0.5 - layer * 0.12, 0)) * A(0, turn, 0)
				local p = steel(V(layer == 0 and 0.34 or 0.8, 0.1, 1), layer == 1 and INK or i == 1 and WHITE or color)
				p.CFrame = c
				FX.Tween(p, 0.07, { Size = V(p.Size.X, 0.1, 6.4 + layer * 0.5) }, "Quad")
				task.delay(0.09, FX.Fade, p, 0.2, { Size = V(0.03, 0.06, 7.6), Transparency = 0.1 }, "Quad", "In")
			end
		end
		local ring = FX.Ring(b - V(0, 1.4, 0), 0.5, 3.4, color, 0.28)
		ring.Material = Enum.Material.SmoothPlastic
		FX.Burst(b, "spark", 8, WHITE, color, 24, 0.8, 0.28)
		FX.Sound("draw", 1.6, 0.6)
	end)
	FX.Sound("slash", 1.8, 0.9)
	FX.Sound("wind", 1.5, 0.7, 0.35)
end
-- Shadow soldiers in play. The server only says "one of them is here now" a few times a second; each report is
-- matched to the soldier that should be about there, so it runs on instead of blinking. Painted, never lit.
local SH_INK, SH_SMOKE, SH_DEEP, SH_LILAC = Color3.fromHex("120C1E"), Color3.fromHex("2A1B3D"), Color3.fromHex("5B3FA8"), Color3.fromHex("C9B3FF")
local SH_BODY, SH_PLATE, SH_EYE = Color3.fromHex("14141C"), Color3.fromHex("4A4170"), Color3.fromHex("5CFFB0")
-- { shape, colour, size, where, stays flat on the street } for a soldier about 5.5 studs tall, front = -Z
local SH_PARTS: { any } = {
	{ "disc", SH_DEEP, V(3.9, 0.06, 3.9), CFrame.new(0, 0.1, 0), true }, { "disc", SH_INK, V(3.4, 0.06, 3.4), CFrame.new(0, 0.15, 0), true },
	{ "ball", SH_BODY, V(0.8, 1.9, 0.9), CFrame.new(0.5, 0.95, 0) }, { "ball", SH_BODY, V(0.8, 1.9, 0.9), CFrame.new(-0.5, 0.95, 0) },
	{ "ball", SH_BODY, V(1.9, 2.6, 1.4), CFrame.new(0, 2.3, 0) }, { "ball", SH_PLATE, V(1.5, 1.3, 0.9), CFrame.new(0, 2.7, -0.4) },
	{ "ball", SH_PLATE, V(1.2, 0.95, 1.2), CFrame.new(1.25, 3.4, 0) }, { "ball", SH_PLATE, V(1.2, 0.95, 1.2), CFrame.new(-1.25, 3.4, 0) },
	{ "ball", SH_BODY, V(1.25, 1.35, 1.35), CFrame.new(0, 4.4, -0.15) }, { "box", SH_DEEP, V(0.22, 0.5, 1.3), CFrame.new(0, 5.0, 0.05) * A(0.25, 0, 0) },
	{ "box", SH_EYE, V(0.36, 0.2, 0.2), CFrame.new(0.28, 4.55, -0.78) * A(0, 0, 0.25) }, { "box", SH_EYE, V(0.36, 0.2, 0.2), CFrame.new(-0.28, 4.55, -0.78) * A(0, 0, -0.25) },
	{ "box", SH_DEEP, V(0.5, 0.2, 3.6), CFrame.new(1.7, 2.9, -2.1) }, { "box", SH_LILAC, V(0.24, 0.26, 3.4), CFrame.new(1.7, 2.9, -2.2) },
}
type Shade = { set: { any }, at: Vector3, from: Vector3, vel: Vector3, stamp: number, dies: number, born: number, yaw: number }
local SH_SIDE = GameConfig.ARENA_WIDTH / 2 - 1.5
local troop: { Shade } = {}
local troopModel: Model? = nil
local onStage = false
local function shadeTick(dt: number): boolean -- false once the last one has gone
	local now = os.clock()
	local list, cfs = {}, {}
	if SkillShow.Active ~= onStage then
		onStage = SkillShow.Active
		if onStage then -- a cutscene starts: whoever is still about leaves the picture (the next report calls him back)
			for _, s in troop do s.dies = now end
		end
	end
	for i = #troop, 1, -1 do
		local s = troop[i]
		if now >= s.dies then
			for _, q in s.set do q.p:Destroy() end
			table.remove(troop, i)
			continue
		end
		s.at = s.at:Lerp(s.from + s.vel * math.min(now - s.stamp, 0.4), 1 - math.exp(-dt * 16))
		s.at = V(math.clamp(s.at.X, -SH_SIDE, SH_SIDE), s.at.Y, s.at.Z) -- never over the railings
		local up = 1 - (1 - math.min(1, (now - s.born) / 0.35)) ^ 3
		local sink = 1 - math.clamp((s.dies - now) / 0.22, 0, 1)
		if s.vel.Magnitude > 4 then
			local want = math.atan2(-s.vel.X, -s.vel.Z)
			s.yaw += ((want - s.yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 12)
		end
		local running = s.vel.Magnitude > 4
		local base = CFrame.new(s.at) * A(0, s.yaw, 0)
		local frame = base * CFrame.new(0, (running and math.abs(math.sin(now * 15 + i)) * 0.45 or 0) - 6 * (1 - up) - 6 * sink, 0) * A(running and -0.3 or -0.05, 0, running and math.sin(now * 15 + i) * 0.08 or 0)
		for _, q in s.set do
			if q.flat then
				local z = math.max(0.05, up * (1 - sink)) * (1 + 0.05 * math.sin(now * 6 + i))
				q.p.Size = V(q.size.Y, q.size.X * z, q.size.Z * z)
				table.insert(cfs, base * q.cf * A(0, 0, math.pi / 2))
			else
				table.insert(cfs, frame * q.cf)
			end
			table.insert(list, q.p)
		end
	end
	Workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	return #troop > 0
end
local function shadeJoin(at: Vector3, life: number)
	local home = troopModel
	if not home then
		local m = Instance.new("Model")
		m.Name = "ShadowTroop"
		local hl = Instance.new("Highlight")
		hl.FillTransparency, hl.OutlineColor, hl.DepthMode, hl.Parent = 1, Color3.fromHex("8E5CFF"), Enum.HighlightDepthMode.Occluded, m
		m.Parent = FX.Folder
		troopModel, home = m, m
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function(dt)
			if not shadeTick(dt) then
				conn:Disconnect()
				m:Destroy()
				troopModel = nil
			end
		end)
	end
	local set = {}
	for _, l in SH_PARTS do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Size, p.CFrame = Enum.Material.SmoothPlastic, l[2], l[3], CFrame.new(0, -120, 0)
		if l[1] == "disc" then
			p.Shape = Enum.PartType.Cylinder
		elseif l[1] == "ball" then
			local mesh = Instance.new("SpecialMesh")
			mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, p
		end
		p.Parent = home
		table.insert(set, { p = p, size = l[3], cf = l[4], flat = l[5] })
	end
	local now = os.clock()
	table.insert(troop, { set = set, at = at, from = at, vel = Vector3.zero, stamp = now, born = now, dies = now + life, yaw = 0 })
end
local function shadeReport(at: Vector3)
	local now = os.clock()
	local best: Shade?, near = nil, 9
	for _, s in troop do
		local gap = now - s.stamp
		local d = (s.from + s.vel * math.min(gap, 0.6) - at).Magnitude
		if gap > 0.08 and d < near then
			best, near = s, d
		end
	end
	if not best then
		if #troop < 24 then shadeJoin(at, 0.7) end
		return
	end
	local step = at - best.from
	if step.Magnitude > 0.5 then -- shadow torn off behind it
		local tail = FX.Box(CFrame.lookAt((best.at + at) / 2 + V(0, 0.9, 0), at + V(0, 0.9, 0)), V(1.7, 0.12, math.max(1, (at - best.at).Magnitude)), SH_SMOKE, 0.15)
		tail.Material = Enum.Material.SmoothPlastic
		FX.Fade(tail, 0.3, { Size = V(0.1, 0.05, tail.Size.Z) })
	end
	local vel = step / math.clamp(now - best.stamp, 0.2, 1)
	best.vel = vel.Magnitude > 45 and vel.Unit * 45 or vel
	best.from, best.stamp, best.dies = at, now, math.max(best.dies, now + 0.7)
end
function kinds.shadow(at, color, d) -- เงาและทหารเงาสีดำม่วง (ShadowSovereign Q/E/R)
	local r = d.Radius or 2.4
	local ground = up(at, 0)
	local function hoop(r0: number, r1: number, c: Color3, t: number)
		FX.Ring(up(at, 0.3), r0 * 1.08, r1 * 1.08, SH_INK, t * 1.1).Material = Enum.Material.SmoothPlastic
		FX.Ring(up(at, 0.38), r0, r1, c, t).Material = Enum.Material.SmoothPlastic
	end
	if r >= 3 then -- a soldier gets up (E and R)
		shadeJoin(ground, 1.6)
		hoop(0.8, r * 2.1, color, 0.42)
		FX.Puffs(up(at, 0.6), 4, r * 1.2, 1, SH_SMOKE, 0.5, 2)
	elseif r > 1.95 and r < 2.5 then -- one of them is on the move
		shadeReport(ground)
	else -- the shadow that follows the ball (Q)
		local t = d.Time or 0.45
		for i, l in { { SH_DEEP, 1.15 }, { SH_INK, 1 } } do
			local disc = FX.Box(CFrame.new(up(at, 0.06 + i * 0.05)) * A(0, 0, math.pi / 2), V(0.06, r * 2 * l[2], r * 2 * l[2]), l[1], 0)
			disc.Shape, disc.Material = Enum.PartType.Cylinder, Enum.Material.SmoothPlastic
			FX.Fade(disc, t * 1.5, { Size = V(0.06, 0.2, 0.2), Transparency = 0.1 }, "Quad", "In")
		end
		for i, l in { { SH_DEEP, 1.12, 0.45 }, { SH_SMOKE, 0.95, 0.1 } } do
			local orb = FX.Ball(up(at, r * 0.75), r * 1.5 * l[2], l[1], l[3], Enum.Material.SmoothPlastic)
			FX.Fade(orb, t * (1 + i * 0.15), { Size = V(1, 1, 1) * r * 0.25, CFrame = CFrame.new(up(at, r * 1.3)), Transparency = 0.6 }, "Quad", "In")
		end
		hoop(0.6, r * 1.7, color, 0.34)
		FX.Puffs(up(at, 0.6), 3, r, 0.8, SH_SMOKE, 0.45, 1.6)
	end
	if not d.Quiet then
		FX.Sound("void", 1.3, 0.45, 0.25)
	end
end
function kinds.stomp(at, color, d) -- ฝีเท้าร่างยักษ์ยักษ์สั่นสะเทือน (WallBreaker R)
	local r = d.Radius or 7
	local pillar = FX.Box(CFrame.new(up(at, 4.5)), V(r * 0.75, 9, r * 0.75), color:Lerp(INK, 0.35), 0.15, Enum.Material.SmoothPlastic)
	FX.Fade(pillar, 0.5, { Size = V(r * 0.9, 0.4, r * 0.9), CFrame = CFrame.new(up(at, 0.3)) })
	FX.Ring(up(at, 0.3), 1.5, r * 1.35, color, 0.45)
	FX.Puffs(up(at, 0.8), 7, r * 0.95, 1.6, Color3.fromHex("D8C8B4"), 0.75, 3)
	FX.Rubble(up(at, 0.2), 6, r * 0.85, color:Lerp(INK, 0.4))
	FX.Sound("land", 0.55, 1.1)
	FX.Shake(0.9)
end


-- เอฟเฟกต์ชุดที่ 2 (Zero-Neon: ใช้ SmoothPlastic / Metal เท่านั้น)
function kinds.warp(at, color, d) -- วาร์ปพริบตา (SpottedSurgeon Q / E)
	local a = up(at, 2.2)
	local b = d.To and up(d.To, 2.2) or a
	FX.Ring(a, 0.8, 7.5, WHITE, 0.28)
	FX.Ring(a, 1.2, 6.0, color, 0.34)
	FX.Burst(a, "spark", 12, WHITE, color, 28, 1.0, 0.32)
	if (b - a).Magnitude > 1 then
		FX.Ring(b, 0.8, 8.5, color, 0.35)
		FX.Ring(b, 0.5, 5.5, WHITE, 0.28)
		FX.Burst(b, "spark", 14, WHITE, color, 32, 1.2, 0.38)
	end
	FX.Sound("zap", 1.7, 0.85)
end

-- StarDelinquent's own effects: painted fists, hoops and beams with an ink outline, no Neon anywhere.
-- His colours are his alone, so the kinds he shares with other heroes branch on them.
local PHANTOM_INK, PHANTOM_DEEP, PHANTOM_MINT, PHANTOM_PALE = Color3.fromHex("0C1F20"), Color3.fromHex("2F8F8A"), Color3.fromHex("55B3AC"), Color3.fromHex("E0F5F2")
local function celRing(cf: CFrame, r0: number, r1: number, color: Color3, t: number)
	FX.Ring(cf, r0 * 1.07, r1 * 1.07, PHANTOM_INK, t * 1.1).Material = Enum.Material.SmoothPlastic
	FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t).Material = Enum.Material.SmoothPlastic
end
local function celStar(at: Vector3, size: number, color: Color3)
	local p = FX.Mesh("FX_Star", CFrame.new(at) * A(math.pi / 4, 0, 0), V(0.1, 1, 0.1) * size, color, 0)
	p.Material = Enum.Material.SmoothPlastic
	FX.Fade(p, 0.24, { Size = p.Size * V(10, 1, 10), CFrame = p.CFrame * A(0, 1.1, 0), Transparency = 0.1 }, "Quint")
end
local function inkGroup(life: number): Model -- everything inside shares one outline, and goes when it is over
	local m = Instance.new("Model")
	m.Name, m.Parent = "PhantomFX", FX.Folder
	local hl = Instance.new("Highlight")
	hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = 1, PHANTOM_INK, 0, Enum.HighlightDepthMode.Occluded, m
	task.delay(life, m.Destroy, m)
	return m
end
local function phantomFist(at: Vector3, r: number)
	local big = r >= 4 -- aimed at the boss: chest height, not street height
	local c = up(at, big and rng:NextNumber(5, 11) or 2.4)
	local from = c + V(rng:NextNumber(-2.4, 2.4), rng:NextNumber(0.8, 2.4), 5.5 + r * 0.4)
	local dir = CFrame.lookAt(from, c)
	local group = inkGroup(0.34)
	local src = Kit:WaitForChild("GiantFist") :: MeshPart
	local fists = {}
	for i, color in { WHITE:Lerp(PHANTOM_PALE, 0.5), PHANTOM_PALE:Lerp(PHANTOM_MINT, 0.5), PHANTOM_MINT } do -- the blow and two afterimages dragging behind it
		local p = src:Clone()
		p.TextureID, p.Material, p.Color, p.CastShadow = "", Enum.Material.SmoothPlastic, color, false
		p.Size, p.CFrame, p.Parent = src.Size * 0.05, dir * FX.FLIP, group
		fists[i] = p
	end
	local far, size = (c - from).Magnitude, r * 0.36
	play(0.3, function(_, t)
		for i, p in fists do
			local k = math.clamp((t - (i - 1) * 0.022) / 0.075, 0, 1)
			local thin = 1 - math.clamp((t - 0.13 - (3 - i) * 0.02) / 0.13, 0, 1)
			local side = (i - 1) * 0.5 * (i % 2 == 0 and 1 or -1)
			p.CFrame = dir * CFrame.new(side, (i - 1) * 0.3, 1.1 * size - (far - 0.4 - (i - 1) * 1.1) * k * k) * FX.FLIP
			p.Size = src.Size * size * (1 - (i - 1) * 0.14) * V(thin, thin, 0.6 + 0.4 * thin + 0.25 * (1 - k)) + V(0.02, 0.02, 0.02)
		end
	end)
	task.delay(0.07, function()
		local across = dir.Rotation * A(-math.pi / 2, 0, 0) + c
		celRing(across, 0.5, r * 1.05, PHANTOM_PALE, 0.22)
		celRing(across * CFrame.new(0, 0.5, 0), 0.4, r * 0.7, PHANTOM_MINT, 0.28)
		if not big then
			celRing(CFrame.new(up(at, 0.35)), 0.6, r * 1.1, PHANTOM_DEEP, 0.3)
		end
		celStar(c + V(0, 0.6, 0.8), r * 0.8, WHITE)
		FX.Burst(c, "spark", 7, WHITE, PHANTOM_MINT, 24, 0.8, 0.22)
		FX.Sound("punch", 1.3 + rng:NextNumber(0, 0.3), 0.6)
		FX.Shake(big and 0.6 or 0.35)
	end)
end
-- the two-finger line: a clear shell, two pale cores, bursts of air along the way
local function fingerLine(at: Vector3, to: Vector3, w: number)
	local a, b = up(at, 3), up(to, 8)
	local cf, len = CFrame.lookAt((a + b) / 2, b), (b - a).Magnitude
	local group, tubes = inkGroup(0.42), {}
	-- in the cutscene the Phantom Fighter's own fingers are the line
	for i, l in SkillShow.Active and {} or { { 0, 1.5, PHANTOM_MINT, 0.5 }, { -0.27, 0.46, WHITE, 0 }, { 0.27, 0.46, PHANTOM_PALE, 0 } } do
		local p = FX.Box(CFrame.new(0, -120, 0), V(1, 1, 1), l[3] :: Color3, l[4] :: number)
		p.Material, p.Shape, p.Parent = Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, group
		tubes[i] = { p = p, x = (l[1] :: number) * w, w = (l[2] :: number) * w }
	end
	play(0.36, function(k)
		local thin = 1 - math.clamp((k - 0.3) / 0.7, 0, 1) ^ 2
		for _, q in tubes do
			q.p.Size = V(len, math.max(q.w * thin, 0.03), math.max(q.w * thin, 0.03))
			q.p.CFrame = cf * CFrame.new(q.x * thin, 0, 0) * A(0, math.pi / 2, 0)
		end
	end)
	local n = math.clamp(math.floor(len / 6), 2, 7)
	for i = 1, n do
		celRing(CFrame.lookAt(a:Lerp(b, i / n), b + cf.LookVector) * A(-math.pi / 2, 0, 0), w * 0.5, w * (1.6 + i * 0.25), i % 2 == 0 and PHANTOM_PALE or PHANTOM_MINT, 0.26 + i * 0.03)
	end
	celStar(b + V(0, 0, 1.5), 6, WHITE)
	FX.Burst(b, "spark", 12, WHITE, PHANTOM_MINT, 34, 1.1, 0.35)
	FX.Sound("energyBlast", 1.1, 0.8)
	FX.Shake(1.2)
end
local sharedBeam = kinds.beam
function kinds.beam(at, color, d)
	if color:ToHex() == "9ed9d3" then
		fingerLine(at, d.To, d.Width)
	else
		sharedBeam(at, color, d)
	end
end
-- Stopped time while the ball is in play. Match time stands still until the cutscene lets go, so the colour waits for that too.
local phantomStop = 0
local function phantomTimeStop(at: Vector3, dur: number)
	phantomStop += 1
	local mine = phantomStop
	local waited = os.clock()
	while SkillShow.Active and os.clock() - waited < 2.5 do
		task.wait()
	end
	if mine ~= phantomStop then
		return
	end
	local Lighting = game:GetService("Lighting")
	local old = Lighting:FindFirstChild("PhantomTimeStop")
	if old then
		old:Destroy()
	end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name, cc.Parent = "PhantomTimeStop", Lighting
	Debris:AddItem(cc, dur + 0.4) -- gone on time whatever happens below
	FX.Tween(cc, 0.18, { TintColor = Color3.fromHex("BDE6E3"), Saturation = -0.55, Contrast = 0.24, Brightness = -0.03 }, "Quad")
	for i = 1, 3 do
		celRing(CFrame.new(up(at, 0.4 + i * 0.12)), 2, 18 + i * 11, i == 2 and PHANTOM_PALE or PHANTOM_DEEP, 0.4 + i * 0.08)
	end
	FX.Sound("void", 0.7, 0.9, 0.5)
	task.wait(dur)
	if cc.Parent then
		FX.Tween(cc, 0.25, { TintColor = WHITE, Saturation = 0, Contrast = 0, Brightness = 0 }, "Quad")
	end
	celRing(CFrame.new(up(at, 0.6)), 34, 2, PHANTOM_MINT, 0.35)
	FX.Sound("tick", 0.8, 1.2)
	FX.Sound("sub", 1.1, 0.8)
end

function kinds.timestop(at, _, d) -- หยุดเวลา (StarDelinquent R; Golden Night Lord R has his own below)
	phantomTimeStop(at, d.Duration or 2.5)
end

function kinds.rushPunch(at, color, d) -- หมัดรัว Phantom Fighter (StarDelinquent Q/R)
	local r = d.Radius or 3.5
	local tint = color:ToHex()
	if tint == "55b3ac" or tint == "2f8f8a" then
		phantomFist(at, r)
		return
	end
	local c = up(at, 2.2)
	local fist = FX.Ball(c + V(rng:NextNumber(-1.4, 1.4), rng:NextNumber(-0.5, 1.0), rng:NextNumber(-1.4, 1.4)), r * 0.55, color, 0.12, Enum.Material.SmoothPlastic)
	FX.Fade(fist, 0.18, { Size = V(r * 1.3, r * 1.3, r * 1.3) })
	FX.Ring(c, 0.6, r * 1.1, WHITE, 0.2)
	FX.Burst(c, "spark", 8, WHITE, color, 26, 0.9, 0.24)
	FX.Sound("hit", 1.35 + rng:NextNumber(0, 0.35), 0.75)
end

-- The Snow Dance Soul Maiden in play: the frost seal and the faceted ice of her cutscenes, painted, no Neon anywhere.
-- These kinds are only hers; what lands during a cutscene is already in that picture.
do
	local P = (require(script.Parent:WaitForChild("AnimeScenesSnowMaiden")) :: any).Props
	-- runs fn(seconds) for t seconds with a bag of props of its own, then throws the bag away
	local function staged(t: number, make: (any) -> ((number) -> ()))
		local bag = { trash = {} }
		local fn = make(bag)
		local function clear()
			for _, q in bag.trash do q:Destroy() end
			table.clear(bag.trash)
		end
		play(t, function(_, e)
			if SkillShow.Active then -- the next picture has begun: off the stage
				clear()
			elseif #bag.trash > 0 then
				fn(e)
			end
		end, clear)
	end
	local function part(e: number, a: number, b: number): number return math.clamp((e - a) / (b - a), 0, 1) end
	local function rise(k: number): number return k <= 0 and 0 or 1 - (1 - k) ^ 3 * math.cos(k * 7) end
	-- crystals that stand up one after another, hold, and break: list = { { u = when, s = spire } }
	local function stand(bag: any, list: { any }, up: number, snap: number, power: number): (number) -> ()
		local ice = P.crystals(bag, #list)
		local load, splinter = P.shards(bag, math.min(60, #list * 3))
		local all = {}
		for i, q in list do all[i] = q.s end
		load(all, power)
		local broken = false
		return function(e)
			for i, q in list do ice(i, q.s, e < snap and rise(part(e, q.u * up, q.u * up + 0.16)) or 0) end
			splinter(e > snap and e - snap or nil, 0.4)
			if e > snap and not broken then
				broken = true
				FX.Sound("iceCrack", 1.4, 0.8)
			end
		end
	end

	function kinds.icering(at, _, d) -- Q
		if SkillShow.Active then
			return
		end
		local r = d.Radius or 9
		local c = up(at, 0.3)
		local list = {}
		for i = 1, 15 do
			local a = i / 15 * math.pi * 2
			local way = V(math.cos(a), 0, math.sin(a))
			list[i] = { u = (i % 3) * 0.4, s = P.spire(c + way * r * rng:NextNumber(0.88, 1), rng:NextNumber(2.6, 5), rng:NextNumber(1.2, 1.8), way * rng:NextNumber(0.2, 0.5)) }
		end
		staged(1.05, function(bag)
			local seal, ice = P.seal(bag), stand(bag, list, 0.08, 0.6, 14)
			return function(e)
				seal(CFrame.new(c), r, part(e, 0, 0.25), part(e, 0.6, 1), 0)
				ice(e)
			end
		end)
		P.gust(c, r * 1.3, 0.4)
		P.spark(up(at, 2), 3)
		FX.Sound("ice", 0.9, 1)
		FX.Shake(0.8)
	end

	function kinds.icewave(at, _, d) -- E
		if SkillShow.Active then
			return
		end
		local a = up(at, 0.2)
		local b = d.To and up(d.To, 0.2) or (a + V(0, 0, -24))
		local way = b - a
		if way.Magnitude < 1 then
			return
		end
		local dir, w = way.Unit, (d.Width or 4) / 2
		local side = V(-dir.Z, 0, dir.X)
		local n = math.clamp(math.floor(way.Magnitude / 2.4), 4, 18)
		local list = {}
		for i = 0, n do
			local u = i / n
			local h = 3 + 3.5 * u
			table.insert(list, { u = u, s = P.spire(a:Lerp(b, u), h * rng:NextNumber(0.85, 1.2), 1.6, dir * 0.3) })
			table.insert(list, { u = u, s = P.spire(a:Lerp(b, u) + side * (i % 2 == 0 and w or -w), h * 0.55, 1.2, dir * 0.2 + side * (i % 2 == 0 and 0.45 or -0.45)) })
		end
		staged(1.15, function(bag)
			return stand(bag, list, 0.32, 0.7, 14)
		end)
		P.gust(a, 6, 0.32)
		task.delay(0.32, P.spark, b + V(0, 4, 2), 4)
		FX.Sound("ice", 0.8, 1.2)
		FX.Sound("slash", 1.1, 0.8)
		FX.Shake(1)
	end

	function kinds.icefield(at, _, d) -- R
		if SkillShow.Active then
			return
		end
		local r = d.Radius or 36
		local c = up(at, 0.3)
		local list = {}
		for i = 1, 34 do
			local k = math.sqrt(i / 34)
			local way = V(math.cos(i * 2.4), 0, math.sin(i * 2.4))
			list[i] = { u = k, s = P.spire(c + way * V(math.min(r, 27), 0, r * 0.94) * k, rng:NextNumber(3.5, 8), rng:NextNumber(1.6, 2.8), way * rng:NextNumber(0.1, 0.5)) }
		end
		staged(1.5, function(bag)
			local seal, ice = P.seal(bag, 2.4), stand(bag, list, 0.25, 0.95, 20)
			return function(e)
				seal(CFrame.new(c), math.min(r, 27), part(e, 0, 0.35), part(e, 0.95, 1.4), 0)
				ice(e)
			end
		end)
		P.gust(c, r, 0.7)
		FX.Sound("ice", 0.6, 1.6)
		FX.Sound("blast", 1.1, 1)
		FX.Shake(2)
	end
end

-- The Wind Spirit Prodigy in play: the ribbons, the spirit and the arrow of his cutscenes, painted, no Neon anywhere.
-- These kinds are only his; what lands during a cutscene of his own is already in that picture.
do
	local P = (require(script.Parent:WaitForChild("AnimeScenesWindProdigy")) :: any).Props
	local AWAY = CFrame.new(0, -120, 0)
	local MINT, DUST = Color3.fromHex("DFF5E1"), Color3.fromHex("DCE8DE")
	-- runs fn(progress, seconds) for t seconds with a bag of props of its own, then throws the bag away
	local function staged(t: number, make: (any) -> ((number, number) -> ()))
		local bag = { trash = {} }
		local fn = make(bag)
		local function clear()
			for _, q in bag.trash do q:Destroy() end
			table.clear(bag.trash)
		end
		play(t, function(k, e)
			if SkillShow.Active then -- the next picture has begun: off the stage
				clear()
			elseif #bag.trash > 0 then
				fn(k, e)
			end
		end, clear)
	end
	local function fade(k: number, from: number): number return math.clamp((k - from) / (1 - from), 0, 1) end

	function kinds.windloop(at, _, d) -- Q: the ball goes round inside it; the small one at the end throws it out
		local r, life = d.Radius or 8, d.Duration
		local c = up(at, 0.3)
		task.spawn(function()
			local waited = os.clock()
			while SkillShow.Active and os.clock() - waited < 4 do -- the ball only starts its round when the picture is over
				task.wait()
			end
			if not life then
				P.gust(c, r * 1.3, 0.38)
				P.spark(up(at, 2.5), 3)
			end
			FX.Sound("wind", life and 1.1 or 1.5, 0.9, life or 0.5)
			staged(life and life + 0.25 or 0.5, function(bag)
				local w = P.paints(bag)
				local storm, fly = P.tornado(bag, w), P.leaves(bag, life and 14 or 8, 0.6)
				local rim = P.ribbon(w, 30)
				return function(k, e)
					local grow, gone = math.min(1, e / 0.18), fade(k, 0.72)
					storm(CFrame.new(c), (life and 9 or 6) * grow, r * 0.5 * grow, e * 16, gone)
					rim(P.circle(CFrame.new(c), r * grow), V(0, 1, 0), 0.9, -e * 1.4, -e * 1.4 + 0.8, gone)
					fly(P.around(c, r * 0.4, r, 7, e), 1 - gone)
				end
			end)
		end)
	end

	local tailwindGuards: { () -> () } = {}

	function kinds.tailwind(at, _, d) -- E: the spirit shows herself where she catches the ball, plus a persistent guard line
		if d.Save then
			local stop = table.remove(tailwindGuards, 1)
			if stop then
				stop()
			end
		end
		if SkillShow.Active and d.Save then
			return
		end
		local r = d.Radius or 6.5
		local c = up(at, 0.3)
		if not SkillShow.Active then
			P.gust(c, math.min(r, 9) * 1.2, 0.45)
		end
		if d.Save then
			P.spark(up(at, 3), 4)
			FX.Puffs(up(at, 0.5), 6, r * 0.8, 1, DUST, 0.45, 2)
			FX.Shake(0.6)
		end
		if not SkillShow.Active then
			staged(0.85, function(bag)
				local w = P.paints(bag)
				local her, fly = P.spirit(bag), P.leaves(bag, 10, 0.6)
				local wall, rises = P.ribbon(w, 22), {}
				for i = 1, 5 do rises[i] = P.ribbon(w, 9) end
				return function(k, e)
					local gone = fade(k, 0.6)
					local y = 1.4 + 6 * (1 - (1 - k) ^ 3)
					her(CFrame.new(up(at, y + 1)) * A(0, e * 7, 0), 2.6 * math.min(1, e / 0.12) * (1 - fade(k, 0.75)), { arms = 1, flap = 40 })
					wall(function(u: number): Vector3
						return up(at, 1.8 + 0.4 * math.sin(u * 8 - e * 9)) + V((u - 0.5) * 2 * math.min(r, 9), 0, 0.6 * math.cos(u * 8 - e * 9))
					end, V(0, 0, 1), 3, 0, math.min(1, e / 0.15), gone)
					for i, q in rises do
						local s = math.min(1, e / 0.4)
						q(function(u: number): Vector3
							return up(at, 0.3 + 9 * u) + V((i - 3) * math.min(r, 9) * 0.36 + 0.5 * math.sin(u * 5 + i), 0, 0)
						end, V(0, 0, 1), 0.7, s * 0.45, s, gone)
					end
					fly(P.around(c, 1, math.min(r, 9), 7, e), 1 - gone)
				end
			end)
			FX.Sound("wind", 1.5, 1.1, 0.7)
			FX.Sound("chime", 1.4, 0.8)
		end
		if not d.Save and d.Duration and d.Duration > 1 then
			local cancelled = false
			local stopFn: () -> ()
			stopFn = function()
				cancelled = true
			end
			table.insert(tailwindGuards, stopFn)
			-- Draw the wind guard right at the save line behind the paddle (Z = 37.5, visible now that the bottom modal is gone)
			local guardCenter = at
			local dur = d.Duration
			task.spawn(function()
				local waitStart = os.clock()
				while SkillShow.Active and os.clock() - waitStart < 3 do
					task.wait()
				end
				if cancelled then
					return
				end
				local bag = { trash = {} }
				local w = P.paints(bag)
				local line1, line2 = P.ribbon(w, 26), P.ribbon(w, 20)
				local her, fly = P.spirit(bag), P.leaves(bag, 12, 0.8)
				local span = math.max(15, r)
				local function clear()
					for _, q in bag.trash do
						if q and q.Parent then
							q:Destroy()
						end
					end
					table.clear(bag.trash)
					local idx = table.find(tailwindGuards, stopFn)
					if idx then
						table.remove(tailwindGuards, idx)
					end
				end
				play(dur, function(k, e)
					if cancelled then
						clear()
						return
					end
					if #bag.trash == 0 then
						return
					end
					if SkillShow.Active then
						-- Hide cleanly during another hero's cutscene, then reappear when play resumes
						line1(nil)
						line2(nil)
						her(nil)
						fly(nil)
						return
					end
					local gone = fade(k, 0.93)
					local fadeIn = math.min(1, e / 0.25)
					-- Double wavy emerald-mint wind ribbon clearly visible above the skill bar
					line1(function(u: number): Vector3
						return up(guardCenter, 1.8 + 0.35 * math.sin(u * 10 - e * 6.5)) + V((u - 0.5) * 2 * span, 0, 0.45 * math.cos(u * 10 - e * 6.5))
					end, V(0, 1, 0.35).Unit, 2.2 * fadeIn, 0, 1, gone)
					line2(function(u: number): Vector3
						return up(guardCenter, 3.2 + 0.35 * math.cos(u * 8 + e * 5.5)) + V((u - 0.5) * 2 * span, 0, 0.4 * math.sin(u * 8 + e * 5.5))
					end, V(0, 0.8, 0.6).Unit, 1.25 * fadeIn, 0, 1, gone)
					-- Patrolling Wind Spirit gliding along the guard line so players instantly know the 20s shield is active
					local px = math.sin(e * 1.6) * (span * 0.55)
					local py = 4.2 + 0.5 * math.sin(e * 4.2)
					local dir = math.cos(e * 1.6) >= 0 and -0.45 or 0.45
					her(CFrame.new(up(guardCenter, py) + V(px, 0, 0)) * A(0, dir, 0), 2.3 * fadeIn * (1 - gone), { arms = 0.6, flap = 34 })
					fly(function(i: number, seed: number)
						local u = ((seed + e * 0.22) % 1)
						local x = (u - 0.5) * 2 * span
						local y = 1.8 + 2.4 * math.abs(math.sin(u * 9 + e * 3 + i))
						return up(guardCenter, y) + V(x, 0, math.sin(u * 12 + i) * 0.9), 0.95
					end, fadeIn * (1 - gone))
				end, clear)
			end)
		end
	end

	function kinds.windarrow(at, _, d) -- R
		if SkillShow.Active then
			return
		end
		local a: Vector3 = up(at, 3)
		local b: Vector3 = d.To and up(d.To, 5) or a + V(0, 0, -28)
		local dir = (b - a).Magnitude > 0.5 and (b - a).Unit or V(0, 0, -1)
		staged(0.75, function(bag)
			local w = P.paints(bag)
			local bolt, fly = P.arrow(bag), P.leaves(bag, 12, 0.7)
			local road, turns = P.ribbon(w, 24), { P.ribbon(w, 26), P.ribbon(w, 26) }
			local struck = false
			return function(k, e)
				local x, gone = math.min(1, e / 0.26), fade(k, 0.45)
				local tip = a:Lerp(b, x)
				bolt(e < 0.32 and CFrame.lookAt(tip, tip + dir) or AWAY, 12, 1.2, e * 13)
				road(function(u: number): Vector3 return a:Lerp(b, u) - V(0, 1.6, 0) end, V(0, 1, 0), d.Width or 4, 0, x, gone)
				for i, q in turns do
					local f, face = P.coil(P.across(tip, dir), 1.8, 0, -math.min(18, (tip - a).Magnitude + 2), 0.8, 2.6, e * 22 + i * math.pi)
					q(f, face, 1.1, 0, 1, gone)
				end
				fly(P.around(tip, 1, 4, 3, e), 1 - gone)
				if x >= 1 and not struck then
					struck = true
					P.spark(b, 6)
					P.gust(P.across(b, dir), 10, 0.36)
					FX.Burst(b, "spark", 10, WHITE, MINT, 30, 1, 0.35)
					FX.Shake(1.6)
				end
			end
		end)
		FX.Sound("swing", 0.6, 1.5)
		FX.Sound("wind", 1.2, 1.2, 0.7)
	end
end

-- The Green Spark Heir's strikes: the same shapes, painted instead of lit. He is known by his skill colours,
-- so every other hero keeps the kinds above exactly as they are.
do
	local EDGE, GREEN, MINT, DUST = Color3.fromHex("0A1614"), Color3.fromHex("2DE191"), Color3.fromHex("C4FFE2"), Color3.fromHex("DDE8E2")
	local PULL, FLICK, PUNCH = Color3.fromHex("23C391"), Color3.fromHex("55F5AF"), Color3.fromHex("32EB9B")
	local TENDRIL = Color3.fromHex("1A1024"):Lerp(PULL, 0.4) -- what HeroPowers sends for the tendrils (its own ink)
	local function same(a: Color3, b: Color3): boolean
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
	end
	local function hoop(cf: CFrame, r0: number, r1: number, color: Color3, t: number)
		FX.Ring(cf, r0 * 1.07, r1 * 1.07, EDGE, t * 1.1).Material = Enum.Material.SmoothPlastic
		FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t).Material = Enum.Material.SmoothPlastic
	end
	local function strip(a: Vector3, b: Vector3, w: number, color: Color3, t: number)
		local p = FX.Box(CFrame.new(a), V(1, 1, 1), color, 0)
		p.Material = Enum.Material.SmoothPlastic
		span(p, a, b, w, w * 0.5)
		FX.Fade(p, t, { Size = V(0.04, 0.04, p.Size.Z) }, "Quad", "In")
	end
	local function across(a: Vector3, b: Vector3, k: number): CFrame -- a hoop standing across the lane
		return CFrame.lookAt(a:Lerp(b, k), b + V(0, 0, 0.001)) * A(math.pi / 2, 0, 0)
	end
	-- rings and dust running down the lane
	local function lane(at: Vector3, to: Vector3, n: number, r0: number, r1: number, lines: number, first: number?)
		local a, b = up(at, 3), up(to, 4.5)
		for i = first or 0, n do
			task.delay(i * 0.035, function()
				hoop(across(a, b, i / n), r0, r0 + (r1 - r0) * (0.4 + 0.6 * i / n), i % 3 == 0 and WHITE or i % 3 == 1 and GREEN or MINT, 0.36)
				FX.Puffs(up(a:Lerp(b, i / n), 0.6), 3, r1 * 0.9, 1.3, DUST, 0.6, 2)
			end)
		end
		a = a:Lerp(b, (first or 0) / n)
		for i = 1, lines do
			local x = (i - (lines + 1) / 2) * r1 * 0.3
			strip(a + V(x * 0.4, math.abs(x) * 0.2, 0), b + V(x, math.abs(x) * 0.25, 0), 0.34, i % 2 == 0 and MINT or WHITE, 0.32)
		end
	end
	local heir: { [string]: (Vector3, Color3, any) -> () } = {}
	function heir.bolt(at, _, d) -- a tendril snaps tight
		if not SkillShow.Active then -- in his cutscene the real tendrils are on screen
			strip(up(at, 2.6), up(d.To, 1.8), 0.62, GREEN, 0.2)
			strip(up(at, 2.75), up(d.To, 1.95), 0.5, EDGE, 0.24)
		end
		hoop(CFrame.new(up(d.To, 0.5)), 3.4, 1, GREEN, 0.26)
		FX.Sound("swing", 1.2 + rng:NextNumber(0, 0.4), 0.4)
		FX.Shake(0.25)
	end
	function heir.boom(at, color, d) -- and everything they hold is crushed together
		local r = d.Radius or 6
		hoop(CFrame.new(up(at, 0.4)), 1, r * 1.1, color, 0.42)
		hoop(CFrame.new(up(at, 0.7)), 0.8, r * 0.75, MINT, 0.34)
		celStar(up(at, 3), r * 0.9, WHITE)
		FX.Puffs(up(at, 1), 7, r * 0.8, 1.5, DUST, 0.6, 3)
		FX.Burst(up(at, 1.5), "spark", 14, WHITE, color, 36, 1.1, 0.4)
		FX.Rubble(up(at, 0.2), 6, r * 0.9, INK:Lerp(color, 0.3))
		FX.Sound("blast", 1.1, 0.8)
		FX.Shake(0.9)
	end
	function heir.echo(at, _, d)
		lane(at, d.To, 4, 1, 3 + d.Width, 3)
		FX.Sound("tick", 0.7, 1.5)
		FX.Sound("energyBlast", 1.1, 0.7)
		FX.Shake(0.9)
	end
	function heir.breaker(at, color, d)
		local r = d.Radius
		for i = 1, 3 do
			task.delay((i - 1) * 0.07, hoop, CFrame.new(up(at, 0.4 + i * 0.3)), 1, r * (0.7 + i * 0.25), i == 2 and color or WHITE, 0.4 + i * 0.1)
		end
		for i = 1, 9 do -- slabs of the street jump
			local a = i / 9 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
			local dir = V(math.cos(a), 0, math.sin(a))
			local p = FX.Box(CFrame.new(up(at, 0) + dir * 3), V(1.1, 0.6, 0.9), INK:Lerp(color, 0.25), 0)
			p.Material = Enum.Material.Slate
			play(0.7, function(k)
				p.CFrame = CFrame.new(up(at, math.sin(k * math.pi) * 3.2 - 0.4) + dir * (5 + k * r * 0.55)) * A(k * 7 + i, k * 5, i)
			end, function()
				p:Destroy()
			end)
		end
		FX.Burst(up(at, 1.5), "spark", 14, WHITE, color, 60, 1.4, 0.45)
		FX.Puffs(up(at, 0.4), 6, r * 1.4, 0.8, DUST, 0.7, 0.8)
		FX.Sound("rock", 0.7, 1.4)
		FX.Shake(2.4)
	end
	function heir.gale(at, _, d)
		lane(at, d.To, 6, 2, d.Width, 5, 2) -- not over the punch itself
		FX.Sound("wind", 1.3, 1.6, 0.6)
		FX.Sound("sub", 1, 1)
		FX.Shake(1.4)
	end
	function heir.nova(at, color, d) -- the wind hits the boss and has nowhere left to go
		local r = d.Radius
		for i = 1, 3 do
			hoop(CFrame.new(up(at, 0.3 + i * 0.4)), 1, r * (0.6 + i * 0.25), i == 2 and WHITE or color, 0.35 + i * 0.12)
		end
		celStar(up(at, 8) + V(0, 0, 3), r * 0.8, MINT)
		local src = Kit:WaitForChild("IceSpike") :: BasePart
		for i = 1, 14 do -- a crown of painted shards, blown outwards
			local dir = A(0, i / 14 * math.pi * 2, 0) * A(-0.35 - (i % 3) * 0.3, 0, 0)
			local p = src:Clone()
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
			p.Material, p.Transparency = Enum.Material.SmoothPlastic, 0
			p.Color = i % 3 == 0 and WHITE or i % 3 == 1 and color or MINT
			p.Parent = FX.Folder
			local base, len = CFrame.new(up(at, 2)) * dir, r * (0.7 + (i % 3) * 0.2)
			play(0.5, function(k)
				local e = 1 - (1 - k) ^ 3
				local w = 1.8 * (1 - k * k) + 0.05
				p.Size = V(w, math.max(0.1, len * math.min(1, e * 1.6)), w)
				p.CFrame = base * CFrame.new(0, 0, -(2 + e * r * 0.75)) * A(-math.pi / 2, 0, 0)
			end, function()
				p:Destroy()
			end)
		end
		FX.Burst(up(at, 2), "spark", 34, WHITE, color, 30 + r * 2, 1.7, 0.6)
		FX.Puffs(up(at, 1), 9, r * 0.9, 1.3 + r * 0.06, DUST, 0.9, 4)
		FX.Rubble(up(at, 0.2), 10, r * 0.9, INK:Lerp(color, 0.3))
		FX.Sound("blastBig", 1.15 - r * 0.02, 1.5)
		FX.Shake(0.8 + r * 0.07)
	end
	for kind, fn in heir do
		local shared = kinds[kind]
		kinds[kind] = function(at, color, d)
			local his = same(color, PULL) or same(color, FLICK) or same(color, PUNCH) or same(color, TENDRIL);
			(his and fn or shared)(at, color, d)
		end
	end
end


-- The Roaring Wall Breaker's strikes, painted: gold bolt, hardened crystal, colossus feet. His colours are his alone,
-- so the kinds he shares with other heroes branch on them.
do
	local EDGE, GOLD, PALE = Color3.fromHex("1A0F0A"), Color3.fromHex("F5D64A"), Color3.fromHex("FFF6CF")
	local TAN, BONE, SPLIT = Color3.fromHex("C9A27E"), Color3.fromHex("E8DFD0"), Color3.fromHex("2A1C16")
	local FLESH, SHADE, SINEW = Color3.fromHex("D8B39A"), Color3.fromHex("BC917A"), Color3.fromHex("9E3B33")
	local STEAM, DUST, ROAD = Color3.fromHex("FFFAEE"), Color3.fromHex("D8C8B4"), Color3.fromHex("4A4650")
	local function same(a: Color3, b: Color3): boolean
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
	end
	local function hoop(cf: CFrame, r0: number, r1: number, color: Color3, t: number)
		FX.Ring(cf, r0 * 1.07, r1 * 1.07, EDGE, t * 1.1).Material = Enum.Material.SmoothPlastic
		FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t).Material = Enum.Material.SmoothPlastic
	end
	local function solid(m: Instance, shape: string, color: Color3): BasePart
		local p: any
		if shape == "spike" then
			p = Kit:WaitForChild("IceSpike"):Clone()
		else
			p = Instance.new("Part")
			if shape == "ball" then
				local s = Instance.new("SpecialMesh")
				s.MeshType, s.Parent = Enum.MeshType.Sphere, p
			elseif shape == "disc" then
				p.Shape = Enum.PartType.Cylinder
			end
		end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Transparency, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, 0, CFrame.new(0, -120, 0), m
		return p
	end
	local function group(life: number, ink: boolean): Model -- goes, with everything in it, when it is over
		local m = Instance.new("Model")
		m.Name, m.Parent = "WallFX", FX.Folder
		if ink then
			local hl = Instance.new("Highlight")
			hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = 1, EDGE, 0, Enum.HighlightDepthMode.Occluded, m
		end
		Debris:AddItem(m, life)
		return m
	end
	local function chunks(at: Vector3, n: number, power: number, color: Color3)
		local m = group(0.8, false)
		for i = 1, n do
			local a, z = i / n * math.pi * 2 + rng:NextNumber(-0.4, 0.4), rng:NextNumber(0.4, 0.9)
			local v, spin = V(math.cos(a) * power, power * rng:NextNumber(1, 1.7), math.sin(a) * power) * rng:NextNumber(0.6, 1), rng:NextNumber(4, 10)
			local p = solid(m, "box", i % 3 == 0 and color:Lerp(EDGE, 0.5) or color)
			play(0.75, function(k, t)
				p.Size = V(z, z * 0.7, z * 1.2) * math.clamp((1 - k) * 4, 0.05, 1)
				p.CFrame = CFrame.new(at + V(v.X * t, math.max(0.2, v.Y * t - 36 * t * t), v.Z * t)) * A(t * spin, t * spin * 0.6, i)
			end)
		end
	end
	local wall: { [string]: (Vector3, Color3, any) -> () } = {}

	function wall.sky(at, color, d) -- the bolt that makes him big
		local r = d.Radius
		hoop(CFrame.new(up(at, 0.4)), 1, r * 1.15, color, 0.45)
		hoop(CFrame.new(up(at, 0.7)), 0.8, r * 0.8, PALE, 0.36)
		if not SkillShow.Active then -- in his cutscene the real one is on screen
			local m = group(0.5, true)
			local top, last = up(at, 44), up(at, 44)
			for i = 1, 8 do
				local nxt = top:Lerp(up(at, 0.3), i / 8) + (i < 8 and V((i % 2 == 0 and 1 or -1) * rng:NextNumber(0.8, 2.4), 0, 0) or Vector3.zero)
				for layer, w in { 1.7, 0.7 } do
					local p = solid(m, "box", layer == 1 and GOLD or PALE)
					local cf, len = CFrame.lookAt((last + nxt) / 2, nxt, V(0, 0, 1)), (nxt - last).Magnitude + w * 0.7
					play(0.42, function(k)
						local z = w * (1 - k * k) + 0.02
						p.Size, p.CFrame = V(z, 0.14, len), cf * CFrame.new(0, layer * 0.15, 0)
					end)
				end
				last = nxt
			end
		end
		FX.Puffs(up(at, 0.8), 9, r, 1.7, STEAM, 0.75, 3)
		FX.Burst(up(at, 1), "spark", 14, PALE, color, 40, 1.2, 0.4)
		chunks(up(at, 0.2), 7, 11, ROAD)
		FX.Sound("thunder", 1.2, 1)
		FX.Shake(1)
	end

	-- crystal that stands up out of the street, holds, and sinks again
	local function shards(m: Model, at: Vector3, n: number, spread: number, tall: number, wait0: number, hold: number)
		for i = 1, n do
			local a = i / n * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
			local d = V(math.cos(a), 0, math.sin(a))
			local h, w = tall * rng:NextNumber(0.6, 1.1), rng:NextNumber(0.6, 0.95)
			local p = solid(m, "spike", i % 2 == 0 and BONE or TAN)
			local cf = CFrame.lookAt(up(at, 0) + d * spread, up(at, 0) + d * spread + d * 0.55 + V(0, 1, 0)) * A(-math.pi / 2, i, 0)
			play(wait0 + hold + 0.32, function(_, t)
				local e = math.clamp((t - wait0) / 0.12, 0, 1)
				local gone = math.clamp((t - wait0 - hold) / 0.3, 0, 1)
				local z = h * (1 - (1 - e) ^ 3 + 0.3 * math.sin(e * math.pi)) * (1 - gone * gone)
				p.Size = V(w, math.max(0.05, z * 1.6), w)
				p.CFrame = z > 0.03 and cf * CFrame.new(0, z * 0.15, 0) or CFrame.new(0, -120, 0)
			end)
		end
	end
	function wall.ring(at, color, d) -- the ball takes on its shell
		hoop(CFrame.new(up(at, 0.45)), 1, d.Radius * 1.1, color, 0.42)
		hoop(CFrame.new(up(at, 0.75)), 0.6, d.Radius * 0.75, BONE, 0.34)
		shards(group(1, true), at, 8, d.Radius * 0.42, 2.6, 0, 0.3)
		FX.Sound("ice", 0.8, 0.8)
		FX.Shake(0.5)
	end
	function wall.crack(at, color, d) -- it jumps to the next block of the row
		local a, b = up(d.To, 0), up(at, 0)
		local flat, ink = group(1.25, false), group(1.25, true)
		local n = math.clamp(math.floor((b - a).Magnitude / 2.2), 3, 8)
		local last = a
		for i = 1, n do
			local nxt = a:Lerp(b, i / n) + V(0, 0, i < n and (i % 2 == 0 and 1 or -1) * rng:NextNumber(0.4, 1.1) or 0)
			local from, w = last, d.Width * (1.15 - 0.6 * i / n)
			local rim, gap = solid(flat, "box", color), solid(flat, "box", SPLIT)
			play(1.2, function(_, t)
				local k, thin = math.clamp((t - i * 0.022) / 0.05, 0, 1), 1 - math.clamp((t - 0.75) / 0.4, 0, 1)
				if k > 0 then
					local to = from:Lerp(nxt, math.max(k, 0.05))
					span(rim, from + V(0, 0.12, 0), to + V(0, 0.12, 0), (w + 0.55) * thin + 0.02, 0.08)
					span(gap, from + V(0, 0.17, 0), to + V(0, 0.17, 0), w * thin + 0.02, 0.08)
				end
			end)
			if i % 2 == 0 then
				shards(ink, nxt, 2, 0.5, 1.7, i * 0.022, 0.45)
			end
			last = nxt
		end
		shards(ink, b, 5, 1.5, 3, n * 0.022, 0.4)
		FX.Puffs(b + V(0, 0.8, 0), 4, 3.4, 1.1, DUST, 0.5, 2.4)
		FX.Sound("ice", 0.9 + rng:NextNumber(0, 0.2), 0.7)
		FX.Sound("rock", 1, 0.8)
		FX.Shake(0.8)
	end

	function wall.stomp(at, color, d) -- one footfall of the march: a print in the asphalt, a rim of dust, steam
		local r = d.Radius or 7
		local walking = SkillShow.Active -- the colossi themselves are on screen
		local flat = group(1.45, false)
		local prints = {}
		-- sole, heel and five toes, pointing at the boss
		for i, q in { { 0, -0.6, 1.7, 2.3 }, { 0, 1.35, 1.3, 1.3 }, { -1.05, -2.35, 0.5, 0.6 }, { -0.5, -2.7, 0.52, 0.65 }, { 0.02, -2.8, 0.55, 0.7 }, { 0.55, -2.7, 0.55, 0.7 }, { 1.1, -2.3, 0.7, 0.85 } } do
			for layer = 1, 2 do
				prints[#prints + 1] = { p = solid(flat, "ball", layer == 1 and FLESH:Lerp(SPLIT, 0.45) or SPLIT), x = q[1], z = q[2], w = q[3] + (layer == 1 and 0.4 or 0), l = q[4] + (layer == 1 and 0.4 or 0), y = 0.04 + layer * 0.05 + i * 0.002 }
			end
		end
		for i = 1, 11 do -- the rim of the crater: slabs of street tipped up round it, sinking back
			local a = i / 11 * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
			local size = V(rng:NextNumber(1.5, 2.3), 0.5, rng:NextNumber(1, 1.5))
			local slab = solid(flat, "box", i % 3 == 0 and ROAD:Lerp(DUST, 0.35) or ROAD)
			local cf = CFrame.new(up(at, 0) + V(math.cos(a) * 3.3, 0, math.sin(a) * 4.9)) * A(0, -a - math.pi / 2, 0) * A(-0.5, 0, 0)
			play(1.4, function(_, t)
				local rise, gone = math.clamp(t / 0.08, 0, 1), math.clamp((t - 0.85) / 0.5, 0, 1)
				slab.Size = size * (1 - gone * 0.9)
				slab.CFrame = cf + V(0, 0.35 * rise + 0.5 * math.sin(math.clamp(t / 0.25, 0, 1) * math.pi) - gone * 0.7, 0)
			end)
		end
		play(1.4, function(_, t)
			local k = 1.0 * (1 - math.clamp((t - 0.95) / 0.4, 0, 1))
			for _, q in prints do
				q.p.Size = V(q.w * k + 0.02, 0.09, q.l * k + 0.02) * V(1.6, 1, 1.6)
				q.p.CFrame = CFrame.new(up(at, q.y) + V(q.x, 0, q.z) * 1.35)
			end
		end)
		if not walking then -- the last of the row: a leg comes down out of the steam and is steam again
			local leg = group(0.62, true)
			local parts = {
				{ solid(leg, "ball", FLESH), V(2.6, 1.7, 4.8), V(0, 0.7, -0.8) }, { solid(leg, "ball", SINEW), V(2.1, 8.6, 2.3), V(0, 4.8, 0.7) },
				{ solid(leg, "ball", FLESH), V(1.3, 8, 1.2), V(0, 5, -0.4) }, { solid(leg, "ball", SHADE), V(2, 2, 2), V(0, 9, 0.2) },
			}
			play(0.58, function(_, t)
				local fall, gone = 1 - math.clamp(t / 0.07, 0, 1), math.clamp((t - 0.22) / 0.34, 0, 1)
				local thin = 1 - gone * gone
				for _, q in parts do
					q[1].Size = q[2] * V(thin, 1, thin) + V(0.02, 0, 0.02)
					q[1].CFrame = CFrame.new(up(at, 0) + q[3] + V(0, fall * 7, 0))
				end
			end)
			FX.Puffs(up(at, 5), 5, 4, 1.7, STEAM, 0.6, 3)
		end
		hoop(CFrame.new(up(at, 0.35)), 1.5, r * 1.15, color, 0.42)
		FX.Puffs(up(at, 0.6), 6, r * 0.9, 1.3, DUST, 0.65, 1.8)
		chunks(up(at, 0.2), 6, 11, ROAD)
		FX.Sound("land", 0.55, 1.1)
		FX.Shake(0.9)
	end
	local HIS = { sky = GOLD, ring = TAN, crack = TAN, stomp = FLESH }
	for kind, fn in wall do
		local shared = kinds[kind]
		kinds[kind] = function(at, color, d)
			local draw = same(color, HIS[kind]) and fn or shared
			draw(at, color, d)
		end
	end
end

-- The Green Spiky Angler's strikes, painted: rock is a gold fist down the lane, scissors a crossed cut, paper a dome.
-- His skill colours are his alone, so the kinds he shares with other heroes branch on them.
do
	local ROCK, SCISSORS, PAPER = Color3.fromHex("FFB02E"), Color3.fromHex("FFC65A"), Color3.fromHex("FFD98A")
	local EDGE, RIM, EMBER, PALE = Color3.fromHex("1C1206"), Color3.fromHex("8A4A08"), Color3.fromHex("E8781A"), Color3.fromHex("FFE9B8")
	local DUST, ROAD, SPLIT = Color3.fromHex("DCCBAE"), Color3.fromHex("4A4650"), Color3.fromHex("1A120C")
	local AWAY = CFrame.new(0, -120, 0)
	local function same(a: Color3, b: Color3): boolean
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
	end
	local function hoop(cf: CFrame, r0: number, r1: number, color: Color3, t: number)
		FX.Ring(cf, r0 * 1.07, r1 * 1.07, EDGE, t * 1.1).Material = Enum.Material.SmoothPlastic
		FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t).Material = Enum.Material.SmoothPlastic
	end
	local function group(life: number, ink: boolean): Model -- goes, with everything in it, when it is over
		local m = Instance.new("Model")
		m.Name, m.Parent = "AnglerFX", FX.Folder
		if ink then
			local hl = Instance.new("Highlight")
			hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = 1, RIM, 0, Enum.HighlightDepthMode.Occluded, m
		end
		Debris:AddItem(m, life)
		return m
	end
	local MESH: { [string]: string } = { spike = "IceSpike", flame = "FX_Flame", fist = "GiantFist" }
	local function solid(m: Instance, shape: string, color: Color3, tr: number?): BasePart
		local p: any
		if MESH[shape] then
			p = Kit:WaitForChild(MESH[shape]):Clone()
			if p:IsA("MeshPart") then
				p.TextureID = ""
			end
		else
			p = Instance.new("Part")
			if shape == "ball" then
				local s = Instance.new("SpecialMesh")
				s.MeshType, s.Parent = Enum.MeshType.Sphere, p
			end
		end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Transparency, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, tr or 0, AWAY, m
		return p
	end
	local function across(a: Vector3, b: Vector3, k: number): CFrame -- a hoop standing across the lane
		return CFrame.lookAt(a:Lerp(b, k), b + V(0, 0, 0.001) + (b - a).Unit) * A(-math.pi / 2, 0, 0)
	end
	local function chunks(at: Vector3, n: number, power: number)
		local m = group(0.8, false)
		for i = 1, n do
			local a, z = i / n * math.pi * 2 + rng:NextNumber(-0.4, 0.4), rng:NextNumber(0.4, 0.9)
			local v, spin = V(math.cos(a) * power, power * rng:NextNumber(1, 1.7), math.sin(a) * power) * rng:NextNumber(0.6, 1), rng:NextNumber(4, 10)
			local p = solid(m, "box", i % 3 == 0 and ROAD:Lerp(EDGE, 0.5) or ROAD)
			play(0.75, function(k, t)
				p.Size = V(z, z * 0.7, z * 1.2) * math.clamp((1 - k) * 4, 0.05, 1)
				p.CFrame = CFrame.new(at + V(v.X * t, math.max(0.2, v.Y * t - 36 * t * t), v.Z * t)) * A(t * spin, t * spin * 0.6, i)
			end)
		end
	end
	local rock: { [string]: (Vector3, Color3, any) -> () } = {}

	function rock.boom(at, color, d) -- the ball takes the punch
		local r = d.Radius or 6
		hoop(CFrame.new(up(at, 0.4)), 1, r * 1.15, color, 0.42)
		hoop(CFrame.new(up(at, 0.7)), 0.8, r * 0.75, PALE, 0.34)
		celStar(up(at, 3), r * 0.8, WHITE)
		FX.Puffs(up(at, 0.8), 7, r * 0.9, 1.4, DUST, 0.55, 2)
		FX.Burst(up(at, 2), "spark", 14, WHITE, color, 36, 1.1, 0.4)
		chunks(up(at, 0.2), 6, 10)
		FX.Sound("blast", 1.1, 0.8)
		FX.Shake(0.9)
	end
	function rock.gale(at, color, d) -- and the fist keeps going
		local a, b = up(at, 3.2), up(d.To, 5)
		local far = (b - a).Magnitude
		local cf = CFrame.lookAt(a, b)
		local fistInk = group(0.62, true)
		local base = (Kit:WaitForChild("GiantFist") :: BasePart).Size
		local size = d.Width * 0.95 / math.max(base.X, base.Y)
		for i, c in { color, EMBER:Lerp(color, 0.4), EMBER } do -- the blow and two afterimages dragging behind it
			local p = solid(fistInk, "fist", c, (i - 1) * 0.25)
			play(0.55, function(_, t)
				local k = math.clamp((t - (i - 1) * 0.03) / 0.26, 0, 1)
				local thin = 1 - math.clamp((t - 0.24) / 0.2, 0, 1) ^ 2
				p.Size = base * size * (1.05 - i * 0.12) * thin + V(0.02, 0.02, 0.02)
				p.CFrame = thin > 0.03 and k > 0 and cf * CFrame.new(0, 0, -far * (0.2 + 0.8 * k)) * FX.FLIP or AWAY
			end)
		end
		for i = 1, 3 do -- the trail: long blades of air
			local p = solid(fistInk, "spike", i == 2 and PALE or color)
			play(0.55, function(_, t)
				local k = math.clamp(t / 0.28, 0, 1)
				local thin = 1 - math.clamp((t - 0.16) / 0.3, 0, 1)
				local len = far * (0.12 + 0.88 * k)
				p.Size = V(1 * thin + 0.02, len, 0.7 * thin + 0.02)
				p.CFrame = thin > 0.03 and cf * CFrame.new((i - 2) * d.Width * 0.32, i == 2 and 0.8 or -0.4, -len * 0.5) * A(math.pi / 2, 0, 0) or AWAY
			end)
		end
		for i = 1, 6 do
			task.delay(i * 0.04, function()
				hoop(across(a, b, i / 6.5), d.Width * 0.35, d.Width * (0.7 + i * 0.07), i % 3 == 0 and WHITE or i % 3 == 1 and color or PALE, 0.36)
				FX.Puffs(up(a:Lerp(b, i / 6.5), 0.6), 3, d.Width * 0.9, 1.3, DUST, 0.55, 2)
			end)
		end
		FX.Sound("wind", 1.3, 1.6, 0.6)
		FX.Sound("sub", 1, 1)
		FX.Shake(1.4)
	end

	function rock.cut(at, color, d) -- one blade of the scissors: a tall gold lens with a white heart, and the slit it leaves
		local a, b = up(at, 2.2), up(d.To, 2.2)
		local cf, half = CFrame.lookAt((a + b) / 2, b), (b - a).Magnitude * 0.56
		local ink, flat = group(0.6, true), group(1.05, false)
		for _, l in { { RIM:Lerp(color, 0.55), 1.15, 2.9, 1 }, { color, 1.35, 2, 0.95 }, { WHITE, 1.55, 0.9, 0.88 } } do
			for way = -1, 1, 2 do
				local p = solid(ink, "spike", l[1] :: Color3)
				play(0.5, function(_, t)
					local grow = math.clamp(t / 0.09 - (way == -1 and 0 or 0.5), 0, 1)
					local thin = 1 - math.clamp((t - 0.17) / 0.28, 0, 1) ^ 1.5
					local len = half * (l[4] :: number) * grow
					p.Size = V((l[2] :: number) * d.Width * 0.4 * thin + 0.02, math.max(len, 0.05), (l[3] :: number) * thin + 0.02)
					p.CFrame = len > 0.1 and thin > 0.03 and cf * A(way * math.pi / 2, 0, 0) * CFrame.new(0, len * 0.42, 0) or AWAY
				end)
			end
		end
		local rim, gap = solid(flat, "box", color), solid(flat, "box", SPLIT)
		play(1, function(_, t)
			local grow, thin = math.clamp(t / 0.1, 0.05, 1), 1 - math.clamp((t - 0.55) / 0.42, 0, 1)
			local p, q = up(a, 0.1), up(a, 0.1):Lerp(up(b, 0.1), grow)
			span(rim, p, q, 0.95 * thin + 0.02, 0.06)
			span(gap, p + V(0, 0.05, 0), q + V(0, 0.05, 0), 0.5 * thin + 0.02, 0.06)
		end)
		celStar(up(cf.Position, 3.6), 4, WHITE)
		FX.Burst(up(cf.Position, 2.4), "spark", 12, WHITE, color, 34, 1, 0.35)
		for i = 0, 2 do
			FX.Puffs(up(a:Lerp(b, i / 2), 0.5), 2, 2.6, 1, DUST, 0.45, 1.6)
		end
		FX.Sound("slash", 1 + rng:NextNumber(0, 0.3), 1.1)
		FX.Shake(0.8)
	end

	function rock.beam(at, color, d) -- paper leaves the hand
		FX.Sound("energyBlast", 0.8, 1)
		FX.Shake(1.4)
		if SkillShow.Active then -- in his cutscene the real ball is on screen
			return
		end
		local a, b = up(at, 3.5), up(d.To, 7)
		local ink = group(0.32, true)
		for _, l in { { ROCK, 0.6, 1 }, { color, 0.35, 0.84 }, { WHITE, 0, 0.6 } } do
			local p = solid(ink, "ball", l[1] :: Color3, l[2] :: number)
			play(0.25, function(k)
				p.Size, p.CFrame = Vector3.one * d.Width * (1 + 0.5 * k) * (l[3] :: number), CFrame.new(a:Lerp(b, k))
			end)
		end
		for i = 1, 5 do
			task.delay(i * 0.04, hoop, across(a, b, i / 5.5), d.Width * 0.5, d.Width * (1 + i * 0.12), i % 2 == 0 and WHITE or ROCK, 0.36)
		end
	end
	function rock.nova(at, color, d) -- and covers everything
		local r = d.Radius
		local ink = group(1.02, true)
		-- shells that open one inside the other: ember, amber, gold, white
		for i, l in { { EMBER, 0.45, 1 }, { ROCK, 0.3, 0.84 }, { color, 0.12, 0.66 }, { Color3.fromHex("FFFBEA"), 0, 0.46 } } do
			local p = solid(ink, "ball", l[1] :: Color3, l[2] :: number)
			play(0.95, function(_, t)
				local grow = 1 - (1 - math.clamp((t - (i - 1) * 0.025) / 0.3, 0, 1)) ^ 4
				local gone = math.clamp((t - 0.78 + i * 0.1) / 0.26, 0, 1) -- the heart goes out first
				local z = 2 * r * (l[3] :: number) * (grow + 0.06 * math.clamp(t / 0.9, 0, 1)) * (1 - gone * gone * (i == 1 and 0 or 0.6))
				p.Size = Vector3.one * math.max(z, 0.05)
				p.Transparency = (l[2] :: number) + (1 - (l[2] :: number)) * gone
				p.CFrame = z > 0.1 and CFrame.new(up(at, 1.5)) or AWAY
			end)
		end
		local fb = (Kit:WaitForChild("FX_Flame") :: BasePart).Size
		for i = 1, 12 do -- a crown of flames and shards thrown outwards
			local a = i / 12 * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
			local o = V(math.cos(a), 0, math.sin(a))
			local flame = i % 2 == 0
			local p = solid(ink, flame and "flame" or "spike", i % 3 == 0 and PALE or i % 3 == 1 and ROCK or EMBER)
			local tall = r * (flame and 0.85 or 1.05) * rng:NextNumber(0.8, 1.15)
			play(0.8, function(_, t)
				local e = 1 - (1 - math.clamp(t / 0.32, 0, 1)) ^ 3
				local thin = 1 - math.clamp((t - 0.38) / 0.38, 0, 1) ^ 1.5
				local h, w = tall * e * (0.4 + 0.6 * thin), r * (flame and 0.34 or 0.13) * thin
				p.Size = flame and V(w, h, w * 0.6) * fb * 0.5 + V(0.02, 0.02, 0.02) or V(w + 0.02, h + 0.05, w + 0.02)
				local dir = (o * (flame and 0.7 or 1.3) + V(0, 1, 0)).Unit
				p.CFrame = thin > 0.03 and CFrame.lookAt(up(at, 0.5) + o * r * (0.35 + 0.55 * e) + dir * h * 0.45, up(at, 0.5) + o * r * (0.35 + 0.55 * e) + dir * (h * 0.45 + 1)) * A(-math.pi / 2, 0, 0) or AWAY
			end)
		end
		for i = 1, 4 do
			task.delay((i - 1) * 0.07, hoop, CFrame.new(up(at, 0.3 + i * 0.35)), 2, r * (0.8 + i * 0.28), i % 2 == 0 and WHITE or i == 1 and EMBER or ROCK, 0.42 + i * 0.07)
		end
		hoop(CFrame.lookAt(up(at, 7), up(at, 7) + V(0, 0.35, 1)) * A(-math.pi / 2, 0, 0), 2, r * 1.35, PALE, 0.5)
		FX.Burst(up(at, 4), "spark", 34, WHITE, ROCK, 58, 1.8, 0.6)
		FX.Puffs(up(at, 1), 10, r * 1.25, 2.3, DUST, 0.95, 4)
		chunks(up(at, 0.3), 14, 19)
		FX.Flash(color, 0.3, 0.25)
		FX.Sound("blastBig", 0.8, 1.7)
		FX.Shake(2.2)
	end
	local HIS = { boom = ROCK, gale = ROCK, cut = SCISSORS, beam = PAPER, nova = PAPER }
	for kind, fn in rock do
		local shared = kinds[kind]
		kinds[kind] = function(at, color, d)
			local draw = same(color, HIS[kind]) and fn or shared
			draw(at, color, d)
		end
	end
end

-- The Silver Assassin's strikes, painted: three claw rips for Q, comic lightning for E and R.
-- The claw is his alone; bolts are shared, so that kind branches on his violet.
do
	local VIOLET, DEEP, PALE, STEEL = Color3.fromHex("A87CFF"), Color3.fromHex("5B2FC9"), Color3.fromHex("F1E9FF"), Color3.fromHex("C9CED6")
	local EDGE, SPLIT, DUST = Color3.fromHex("150C30"), Color3.fromHex("141826"), Color3.fromHex("C9D2E2")
	local AWAY = CFrame.new(0, -120, 0)
	local function group(life: number, ink: boolean): Model -- goes, with everything in it, when it is over
		local m = Instance.new("Model")
		m.Name, m.Parent = "SilverFX", FX.Folder
		if ink then
			local hl = Instance.new("Highlight")
			hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = 1, EDGE, 0, Enum.HighlightDepthMode.Occluded, m
		end
		Debris:AddItem(m, life)
		return m
	end
	local function solid(m: Instance, shape: string, color: Color3): BasePart
		local p: any = shape == "spike" and Kit:WaitForChild("IceSpike"):Clone() or Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Transparency, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, 0, AWAY, m
		return p
	end
	local function hoop(at: Vector3, r0: number, r1: number, color: Color3, t: number)
		FX.Ring(at, r0 * 1.07, r1 * 1.07, EDGE, t * 1.1).Material = Enum.Material.SmoothPlastic
		FX.Ring(at + V(0, 0.08, 0), r0, r1, color, t).Material = Enum.Material.SmoothPlastic
	end
	-- a flat jagged ribbon seen from above: shoots out from a to b, holds, then its tail catches up
	local function zigzag(m: Instance, a: Vector3, b: Vector3, n: number, amp: number, w: number, life: number)
		local dir = b - a
		local over = V(-dir.Z, 0, dir.X)
		over = over.Magnitude > 0.01 and over.Unit or V(1, 0, 0)
		local way = rng:NextNumber() < 0.5 and 1 or -1
		local last = a
		for i = 1, n do
			way = -way
			local nxt = i == n and b or a:Lerp(b, (i + rng:NextNumber(-0.2, 0.2)) / n) + over * way * amp * rng:NextNumber(0.6, 1.1)
			local from = last
			last = nxt
			for j, l in { { DEEP, 1 }, { VIOLET, 0.66 }, { WHITE, 0.3 } } do
				local p = solid(m, "box", l[1] :: Color3)
				local lift = V(0, j * 0.09, 0)
				play(life, function(_, t)
					local grow = math.clamp(t / 0.09 * n - (i - 1), 0, 1)
					local thin = 1 - math.clamp((t - 0.12 - i / n * 0.05) / (life - 0.2), 0, 1) ^ 1.4
					if grow <= 0 or thin < 0.04 then
						p.CFrame = AWAY
						return
					end
					local z = w * (l[2] :: number) * thin * (1.1 - 0.35 * i / n)
					span(p, from + lift, from:Lerp(nxt, grow) + lift, z, 0.08)
					p.Size += V(0, 0, z * 0.55)
				end)
			end
		end
	end

	function kinds.claw(at, _, d) -- รอยกรงเล็บสามเส้น (SilverAssassin Q)
		local r = d.Radius or 5
		local ink, flat = group(0.6, true), group(0.85, false)
		local cf = CFrame.new(up(at, 2.8)) * A(0, math.rad(38 + rng:NextNumber(-8, 8)), 0)
		for i = -1, 1 do
			local line = cf * CFrame.new(i * r * 0.34, 0, i * r * 0.16)
			local half = r * (i == 0 and 1.05 or 0.86)
			local layers = SkillShow.Active and {} or { { DEEP, 1, 1 }, { i == 0 and VIOLET or STEEL, 0.7, 0.92 }, { WHITE, 0.32, 0.8 } } -- his cutscene draws its own rips
			for j, l in layers :: { any } do
				for way = -1, 1, 2 do -- two blades end to end make one long lens
					local p = solid(ink, "spike", l[1] :: Color3)
					play(0.5, function(_, t)
						local grow = math.clamp((t - (i + 1) * 0.025) / 0.07 - (way == -1 and 0 or 0.6), 0, 1)
						local thin = 1 - math.clamp((t - 0.18) / 0.26, 0, 1) ^ 1.5
						local len = half * (l[3] :: number) * grow
						if len < 0.1 or thin < 0.04 then
							p.CFrame = AWAY
							return
						end
						p.Size = V(r * 0.21 * (l[2] :: number) * thin, len, 0.1)
						p.CFrame = line * CFrame.new(0, j * 0.1, 0) * A(way * math.pi / 2, 0, 0) * CFrame.new(0, len * 0.46, 0)
					end)
				end
			end
			-- and what it did to the street
			local gap = solid(flat, "box", SPLIT)
			local a, b = up(line * V(0, 0, half * 0.8), 0.1), up(line * V(0, 0, -half * 0.8), 0.1)
			play(0.8, function(_, t)
				span(gap, a, a:Lerp(b, math.clamp(t / 0.12, 0.05, 1)), 0.4 * (1 - math.clamp((t - 0.45) / 0.33, 0, 1)) + 0.02, 0.05)
			end)
			FX.Burst(line * V(0, 0, -half * 0.8), "spark", 5, WHITE, VIOLET, 24, 0.9, 0.3)
		end
		FX.Sound("slash", 1.9, 0.7)
		FX.Shake(0.35)
	end

	local shared = kinds.bolt
	function kinds.bolt(at, color, d)
		if d.Sky or not d.To or math.abs(color.R - VIOLET.R) + math.abs(color.G - VIOLET.G) + math.abs(color.B - VIOLET.B) > 0.02 then
			shared(at, color, d)
			return
		end
		local a, b = up(at, 2.6), up(d.To, 2.6)
		if (b - a).Magnitude < 0.5 then
			b = a - V(0, 0, 0.5)
		end
		local rush = d.Time ~= nil -- R homes in on something, E only shows which way he went
		local life = rush and 0.4 or 0.55
		local ink = group(life + 0.1, true)
		local corners = math.clamp(math.floor((b - a).Magnitude / 3), 3, 7)
		zigzag(ink, a, b, corners, rush and 1.5 or 1.9, rush and 1.25 or 1.1, life)
		if rush then
			celStar(up(d.To, 3.4), 4.2, WHITE)
			hoop(up(d.To, 0.5), 0.6, 4.6, VIOLET, 0.28)
			FX.Burst(up(d.To, 2.6), "spark", 7, WHITE, VIOLET, 28, 1, 0.3)
		else -- two thinner strands run alongside
			local dir = (b - a).Unit
			local over = V(-dir.Z, 0, dir.X)
			for x = -1, 1, 2 do
				zigzag(ink, a + over * x * 1.9, a:Lerp(b, 0.72) + over * x * 1.5, corners, 0.9, 0.55, life * 0.85)
			end
			hoop(up(at, 0.5), 1, 7.5, VIOLET, 0.36)
			hoop(up(at, 0.7), 0.6, 4.6, PALE, 0.28)
			FX.Puffs(up(at, 0.6), 5, 4.5, 1, DUST, 0.4, 1.4)
			FX.Burst(a, "spark", 10, WHITE, VIOLET, 30, 1, 0.35)
		end
		FX.Sound("zap", 1 + rng:NextNumber(0, 0.4), 0.7)
		FX.Shake(0.3)
	end
end

-- The Golden Sword Dancer in play: painted ribbons with an ink edge, no Neon anywhere. Only she uses these kinds.
do
	local GOLD, CREAM = Color3.fromHex("D9A23A"), Color3.fromHex("FFE9A8")
	local EDGE = Color3.fromHex("2A1B0C")
	local AWAY = CFrame.new(0, -120, 0)
	local LAYERS: { any } = { { EDGE, 1.28 }, { GOLD, 1 }, { CREAM, 0.66 }, { WHITE, 0.24 } }
	local function group(life: number): Model -- goes, with everything in it, when it is over
		local m = Instance.new("Model")
		m.Name, m.Parent = "GoldenFX", FX.Folder
		Debris:AddItem(m, life)
		return m
	end
	local function solid(m: Instance, color: Color3): Part
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, AWAY, m
		return p
	end
	local function hoop(at: Vector3, r0: number, r1: number, color: Color3, t: number)
		FX.Ring(at, r0 * 1.07, r1 * 1.07, EDGE, t * 1.1).Material = Enum.Material.SmoothPlastic
		FX.Ring(at + V(0, 0.08, 0), r0, r1, color, t).Material = Enum.Material.SmoothPlastic
	end
	-- a flat ribbon seen from above, along at(u) from tail to head, pointed at both ends
	local function ribbon(m: Instance, n: number, thin: boolean?): (((number) -> Vector3)?, number?, number?, number?) -> ()
		local rows: { { Part } } = {}
		for i = 1, n do
			rows[i] = {}
			for j, l in LAYERS do
				if not (thin and j == 4) then rows[i][j] = solid(m, l[1]) end
			end
		end
		return function(at: ((number) -> Vector3)?, tail: number?, head: number?, w: number?)
			if not at or not tail or not head or not w or head - tail < 0.004 or w < 0.03 then
				for _, r in rows do
					for _, p in r do p.CFrame = AWAY end
				end
				return
			end
			local prev = at(tail)
			for i, r in rows do
				local nxt = at(tail + (head - tail) * i / n)
				local z = w * math.max(0.08, math.sin(math.pi * (i - 0.5) / n) ^ 0.7)
				for j, p in r do
					local lift = V(0, j * 0.07, 0)
					span(p, prev + lift, nxt + lift, z * LAYERS[j][2], 0.06)
					p.Size += V(0, 0, z * 0.15)
				end
				prev = nxt
			end
		end
	end

	function kinds.arc(at, _, d) -- ฟันเป็นวงโค้ง 200 องศารอบบอล (Golden Sword Dancer Q)
		local r = d.Radius or 7
		local c = up(at, 2.2)
		local function edge(u: number): Vector3
			local a = math.rad(100 - 200 * u)
			return c + V(math.sin(a) * r, 0, -math.cos(a) * r)
		end
		if not SkillShow.Active then -- her cutscene draws its own crescent
			local draw = ribbon(group(0.6), 20)
			play(0.5, function(_, t)
				local gone = math.clamp((t - 0.2) / 0.26, 0, 1)
				draw(edge, gone * gone, math.clamp(t / 0.12, 0, 1), 2 * (1 - 0.6 * gone))
			end)
		end
		hoop(up(at, 0.5), r * 0.4, r * 1.1, CREAM, 0.34)
		for i = 0, 3 do
			FX.Burst(edge(0.2 + i * 0.2), "spark", 5, WHITE, CREAM, 22, 0.9, 0.32)
		end
		FX.Sound("slash", 1.5, 1.1)
		FX.Shake(0.6)
	end

	function kinds.lighttrail(at, _, d) -- เส้นแสงค้างแล้วตัดบล็อก (Golden Sword Dancer R)
		local a, b = up(at, 2.2), up(d.To or at, 2.2)
		local dir = b - a
		if dir.Magnitude < 0.3 then
			return
		end
		local hold = d.Hold or 1.5
		local draw = ribbon(group(hold + 0.4), 5)
		a, b = a - dir.Unit * 0.7, b + dir.Unit * 0.7 -- neighbours overlap, so the trail reads as one line
		local function line(u: number): Vector3
			return a:Lerp(b, u)
		end
		local snapped, still = false, false
		play(hold + 0.24, function(_, t)
			if t < hold - 0.12 then
				if still then
					return
				end
				still = t > 0.12
				draw(line, 0, math.clamp(t / 0.1, 0.05, 1), 0.95)
			elseif t < hold then -- pulled taut
				draw(line, 0, 1, 0.45)
			else -- and it cuts
				local k = (t - hold) / 0.24
				draw(line, k * k, 1, 2.3 * (1 - 0.7 * k))
				if not snapped then
					snapped = true
					FX.Burst((a + b) / 2, "spark", 8, WHITE, CREAM, 24, 1, 0.32)
					FX.Sound("slash", 1.7, 0.6)
				end
			end
		end)
	end

	function kinds.speedbuff(at, _, d) -- เส้นลมสีทองที่เท้าทั้งทีม (Golden Sword Dancer E)
		local life = tonumber(d.Duration) or 8
		local runners: { any } = {}
		for _, pl in game:GetService("Players"):GetPlayers() do
			local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root and math.abs(root.Position.Z - at.Z) < 14 then
				table.insert(runners, root)
			end
		end
		local function pulse(p: Vector3)
			hoop(up(p, 0.4), 0.8, 6.5, CREAM, 0.45)
			hoop(up(p, 0.6), 0.5, 4, GOLD, 0.36)
			FX.Burst(up(p, 1), "spark", 8, WHITE, CREAM, 18, 0.9, 0.4)
		end
		if #runners == 0 then
			pulse(at)
		end
		for i, root in runners do
			pulse(root.Position)
			local m = group(life + 0.2)
			local winds = { ribbon(m, 7, true), ribbon(m, 7, true) }
			play(life, function(_, t)
				local power = math.min(1, t / 0.2, (life - t) / 0.5)
				for j, draw in winds do
					if not root.Parent or power < 0.05 then
						draw()
						continue
					end
					local a0 = t * 9 + j * math.pi + i
					draw(function(u: number): Vector3
						local a = a0 + u * 2.3
						return up(root.Position, 0.35 + j * 0.3 + u * 0.5) + V(math.cos(a), 0, math.sin(a)) * (1.9 + u * 0.7)
					end, 0, power, 0.34 * power)
				end
			end)
		end
		FX.Sound("wind", 1.4, 1.1, 0.5)
		FX.Sound("tick", 1.6, 0.8)
	end
end

-- The Orange Gi Martial Artist in play: crimson tongues of flame, thin warp rings, the ball of wishes. No Neon anywhere.
-- His colours are his alone, so the kinds he shares with other heroes branch on them; wishesorb is only his.
do
	local SURGE, CORAL, DEEP, EMBER = Color3.fromHex("E0312B"), Color3.fromHex("FF6B57"), Color3.fromHex("7A1014"), Color3.fromHex("FFC9A6")
	local ICE, SKY, AZURE = Color3.fromHex("BFEFFF"), Color3.fromHex("8FE0F7"), Color3.fromHex("4FB9E6")
	local RED_INK, BLUE_INK, DUST = Color3.fromHex("2A0608"), Color3.fromHex("0E2038"), Color3.fromHex("DCE4EA")
	local AWAY = CFrame.new(0, -120, 0)
	local FLAME: { any } = { { RED_INK, 1.24 }, { SURGE, 0.98 }, { CORAL, 0.56 }, { EMBER, 0.2 } }
	local STROKE: { any } = { { BLUE_INK, 1.3 }, { SKY, 1 }, { WHITE, 0.5 } }
	local function same(a: Color3, b: Color3): boolean
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
	end
	local function group(life: number, ink: Color3?, bright: boolean?): Model -- goes, with everything in it, when it is over
		local m = Instance.new("Model")
		m.Name, m.Parent = "OrangeFX", FX.Folder
		if ink or bright then -- flat paint over the shading, and an outline if there is ink
			local hl = Instance.new("Highlight")
			hl.FillColor, hl.FillTransparency = bright and WHITE or SKY, bright and 0.35 or 0.7
			hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = ink or WHITE, ink and 0 or 1, Enum.HighlightDepthMode.Occluded, m
		end
		Debris:AddItem(m, life)
		return m
	end
	local function solid(m: Instance, color: Color3, ball: boolean?): Part
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		if ball then
			local s = Instance.new("SpecialMesh")
			s.MeshType, s.Parent = Enum.MeshType.Sphere, p
		end
		p.Material, p.Color, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, AWAY, m
		return p
	end
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number, ink: Color3?, mesh: string?)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		if ink then
			FX.Ring(cf, r0 * 1.07, r1 * 1.07, ink, t * 1.1, mesh).Material = Enum.Material.SmoothPlastic
		end
		FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t, mesh).Material = Enum.Material.SmoothPlastic
	end
	local function star(at: Vector3, size: number, color: Color3)
		local p = FX.Mesh("FX_Star", CFrame.new(at) * A(math.pi / 4, 0, 0), V(0.1, 1, 0.1) * size, color, 0)
		p.Material = Enum.Material.SmoothPlastic
		FX.Fade(p, 0.24, { Size = p.Size * V(10, 1, 10), CFrame = p.CFrame * A(0, 1.1, 0), Transparency = 0.1 }, "Quint")
	end
	-- a flat pointed stroke seen from above, through the points of at(0..1); lead < 1 keeps the belly near the start
	local function stroke(m: Instance, n: number, set: { any }): (((number) -> Vector3)?, number?, number?) -> ()
		local rows: { { Part } } = {}
		for i = 1, n do
			rows[i] = {}
			for j, l in set do rows[i][j] = solid(m, l[1]) end
		end
		return function(at: ((number) -> Vector3)?, w: number?, lead: number?)
			if not at or not w or w < 0.03 then
				for _, r in rows do
					for _, p in r do p.CFrame = AWAY end
				end
				return
			end
			local prev = at(0)
			for i, r in rows do
				local nxt = at(i / n)
				local z = w * math.max(0.06, math.sin(math.pi * ((i - 0.5) / n) ^ (lead or 1)) ^ 0.8)
				for j, p in r do
					local lift = V(0, j * 0.07, 0)
					span(p, prev + lift, nxt + lift, z * set[j][2], 0.06)
					p.Size += V(0, 0, z * 0.15)
				end
				prev = nxt
			end
		end
	end

	-- the ball of the surge burns for as long as the server keeps it transformed; the tongues stream away from where it goes
	local burning: { [Instance]: boolean } = {}
	local function burn(at: Vector3)
		local best: BasePart?, near = nil, math.huge
		for _, b in arena:WaitForChild("Balls"):GetChildren() do
			local d = b:IsA("BasePart") and (b.Position - at).Magnitude or math.huge
			if d < near then
				best, near = b :: BasePart, d
			end
		end
		local ball = best
		if not ball or near > 14 or burning[ball] then
			return
		end
		burning[ball] = true
		local m = Instance.new("Model")
		m.Name, m.Parent = "OrangeFX", FX.Folder
		local tongues = {}
		for i = 1, 11 do
			tongues[i] = stroke(m, 4, FLAME)
		end
		local t0, seen, power, sparkAt = os.clock(), false, 0, 0
		local pos, drift = ball.Position, Vector3.zero
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function(dt: number)
			local now = os.clock()
			local on = ball:IsDescendantOf(arena) and ball:GetAttribute("Mode") == "CrimsonPowerSurge"
			seen = seen or on
			local live = on or (not seen and now - t0 < 1)
			power += ((live and 1 or 0) - power) * math.min(1, dt * 12)
			if (not live and power < 0.05) or now - t0 > 30 then
				conn:Disconnect()
				burning[ball] = nil
				m:Destroy()
				return
			end
			if SkillShow.Active or CameraRig.Preview then -- a cutscene has the stage
				for _, draw in tongues do draw() end
				pos = ball.Position
				return
			end
			local want = ball.Position
			if (want - pos).Magnitude > 14 then
				pos = want
			end
			local nxt = pos:Lerp(want, 1 - math.exp(-dt * 22))
			local v = (nxt - pos) / math.max(dt, 1 / 240) * V(1, 0, 1)
			drift = drift:Lerp(v.Magnitude > 60 and v.Unit * 60 or v, math.min(1, dt * 9))
			pos = nxt
			local r = ball.Size.X / 2
			for i, draw in tongues do
				local a = i / #tongues * math.pi * 2 + now * 0.9
				local dir = V(math.cos(a), 0, math.sin(a))
				local side = V(-dir.Z, 0, dir.X)
				local lick = r * (0.95 + 0.3 * math.sin(now * 17 + i * 2.3)) * power
				draw(function(u: number): Vector3
					return V(pos.X, FLOOR + 0.45 + u * 0.6, pos.Z) + dir * (r * 1.0 + lick * u) - drift * (0.075 * u * u) + side * math.sin(u * 5 - now * 15 + i) * r * 0.2 * u
				end, r * 0.62 * power, 0.6)
			end
			if on and now > sparkAt then
				sparkAt = now + 0.09
				FX.Burst(pos, "spark", 3, EMBER, SURGE, 12, 0.9, 0.4)
			end
		end)
	end

	local own: { [string]: (Vector3, Color3, any) -> () } = {}
	function own.boom(at, _, d) -- Q: the surge goes off round the ball
		local r = d.Radius or 6
		burn(at)
		hoop(up(at, 0.4), 1, r * 1.5, SURGE, 0.42, RED_INK)
		hoop(up(at, 0.7), 0.8, r, CORAL, 0.34)
		if not SkillShow.Active then -- the scene has its own blaze
			local m = group(0.6)
			local licks = {}
			for i = 1, 9 do licks[i] = stroke(m, 5, FLAME) end
			play(0.45, function(k)
				local e = 1 - (1 - k) ^ 3
				for i, draw in licks do
					local a = i / 9 * math.pi * 2
					local dir = V(math.cos(a), 0, math.sin(a))
					draw(function(u: number): Vector3
						return up(at, 0.6 + u * 2) + dir * (r * 0.3 + r * (0.5 * e + 0.8 * u)) + V(-dir.Z, 0, dir.X) * math.sin(u * 5 - k * 12 + i) * 0.7 * u
					end, r * 0.36 * (1 - k * k), 0.6)
				end
			end)
		end
		star(up(at, 3), r * 0.7, EMBER)
		FX.Burst(up(at, 1.5), "spark", 14, EMBER, SURGE, 34, 1.1, 0.45)
		FX.Puffs(up(at, 0.6), 6, r, 1.2, Color3.fromHex("C9B4B0"), 0.5, 1.6)
		FX.Sound("fireBlast", 1.2, 0.8)
		FX.Shake(0.8)
	end
	function own.ring(at, _, d)
		hoop(up(at, 0.5), 1, d.Radius * 1.3, SURGE, 0.4)
		hoop(up(at, 0.8), 0.5, d.Radius * 0.9, EMBER, 0.32, nil, "FX_Ring")
	end
	function own.warp(at, _, d) -- E: level rings shut where the ball was and open where it is
		local a, b = up(at, 2.4), up(d.To or at, 2.4)
		local function here(p: Vector3, arrive: boolean)
			for i = 0, 2 do
				local r = 8 - i * 2.1
				hoop(p + V(0, i * 0.5, 0), arrive and 1 or r, arrive and r or 0.6, i % 2 == 0 and WHITE or ICE, 0.26 + i * 0.05, arrive and BLUE_INK or nil, "FX_Ring")
			end
			FX.Burst(p, "spark", 12, WHITE, SKY, 28, 0.9, 0.32)
		end
		here(a, false)
		here(b, true)
		star(b + V(0, 1, 0), 3.6, WHITE)
		if not SkillShow.Active then -- level strokes shoot apart where it vanished
			local m = group(0.4)
			local lines = {}
			for i = 1, 5 do lines[i] = stroke(m, 4, STROKE) end
			play(0.3, function(k)
				for i, draw in lines do
					local half = (3.4 - math.abs(i - 3)) * (0.8 + 1.6 * k)
					local o = a + V((i % 2 == 0 and 3 or -3) * k, 0.4, (i - 3) * 1.05)
					draw(function(u: number): Vector3 return o + V(half * (2 * u - 1), 0, 0) end, 0.75 * (1 - k * k))
				end
			end)
		end
		FX.Sound("pop", 1.3, 1)
		FX.Sound("zap", 1.7, 0.7)
		FX.Shake(0.7)
	end
	for kind, fn in own do
		local shared, his = kinds[kind], kind == "warp" and ICE or SURGE
		kinds[kind] = function(at, color, d)
			(same(color, his) and fn or shared)(at, color, d)
		end
	end

	function kinds.wishesorb(at, _, d) -- ลูกบอลคำอธิษฐาน (Orange Gi Martial Artist R)
		if SkillShow.Active then -- the scene rolls the real one up the street
			return
		end
		local r = (d.Width or 16) * 0.5
		local a, b = up(at, r), up(d.To or at, r)
		local shell, inner = group(1.4, BLUE_INK), group(1.4, nil, true)
		local skin, glow, core = solid(shell, SKY, true), solid(inner, ICE, true), solid(inner, WHITE, true)
		local plates = {}
		for i = 1, 30 do
			local y = 1 - 2 * (i - 0.5) / 30
			local w, q = math.sqrt(1 - y * y), i * 2.39996
			local dir = V(math.cos(q) * w, y, math.sin(q) * w)
			plates[i] = { p = solid(shell, i % 3 == 0 and AZURE or i % 3 == 1 and SKY or ICE), at = CFrame.lookAt(dir * 0.485, dir * 2) * A(0, 0, i) }
		end
		local function ball(p: Vector3, wide: number, high: number, roll: number)
			skin.Size, skin.CFrame = V(wide, high, wide), CFrame.new(p)
			-- the camera of a raid hangs high over the street: the heart looks up at it
			local look = CFrame.lookAt(p, p + V(0, 1, 0.55))
			glow.Size, glow.CFrame = V(wide * 0.56, wide * 0.56, high * 0.24), look * CFrame.new(0, 0, -0.415 * high)
			core.Size, core.CFrame = V(wide * 0.35, wide * 0.35, high * 0.1), look * CFrame.new(0, 0, -0.51 * high)
			for _, q in plates do
				q.p.Size = V(0.24, 0.24, 0.03) * wide
				q.p.CFrame = high == wide and CFrame.new(p) * A(-roll, 0.4, 0) * CFrame.new(q.at.Position * wide) * q.at.Rotation or AWAY
			end
		end
		FX.Sound("blast", 0.65, 1.35)
		FX.Shake(1.4)
		hoop(up(at, 0.4), 4, r * 2.2, ICE, 0.4, BLUE_INK)
		local puffAt = 0
		play(0.45, function(k, t)
			local p = a:Lerp(b, k)
			ball(p, r * 2, r * 2, k * (b - a).Magnitude / r)
			if t > puffAt then
				puffAt = t + 0.07
				FX.Puffs(up(p, 0.5), 5, r * 1.2, 1.5, DUST, 0.45, 2)
				hoop(up(p, 0.4), r * 0.6, r * 1.5, SKY, 0.3)
			end
		end, function()
			for i = 1, 3 do
				hoop(up(b, 0.3 + i * 0.15), 3, r * (1.8 + i * 0.5), i == 2 and WHITE or i == 1 and SKY or ICE, 0.36 + i * 0.08)
			end
			star(up(b, r + 2) + V(0, 0, r), r, WHITE)
			FX.Burst(b, "spark", 26, WHITE, SKY, 50, 1.7, 0.55)
			FX.Puffs(up(b, 0.5), 9, r * 1.8, 1.8, DUST, 0.6, 2.6)
			FX.Sound("energyBlast", 0.7, 1.4)
			FX.Shake(2.2)
			local floorAt = up(b, 0)
			play(0.5, function(k) -- swells to a dome, then sinks flat
				local swell, sink = 1 - (1 - math.min(1, k / 0.4)) ^ 3, math.clamp((k - 0.4) / 0.6, 0, 1) ^ 2
				ball(floorAt, r * (2 + 1.3 * swell), math.max(0.1, r * (2 + 1.1 * swell) * (1 - sink)), 0)
			end, function()
				shell:Destroy()
				inner:Destroy()
			end)
		end)
	end
end

-- The Proud Royal Prince in play: violet beams, ringed mines that sit on their blocks, the golden road. No Neon anywhere.
-- His colours are his alone, so the kinds he shares with other heroes branch on them; bigbang is only his.
do
	local VIOLET, ORCHID, GRAPE, LILAC = Color3.fromHex("9B4DFF"), Color3.fromHex("B06CFF"), Color3.fromHex("4B1F8C"), Color3.fromHex("E3CCFF")
	local GOLD, AMBER, CREAM = Color3.fromHex("FFD23A"), Color3.fromHex("F0A81E"), Color3.fromHex("FFF8CC")
	local VIOLET_INK, GOLD_INK, DUST = Color3.fromHex("1A0A36"), Color3.fromHex("3A2206"), Color3.fromHex("E6DCC4")
	local AWAY = CFrame.new(0, -120, 0)
	local function same(a: Color3, b: Color3): boolean
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
	end
	-- goes, with everything in it, when it is over; paint = flat colour over the shading
	local function group(life: number?, paint: Color3, fill: number, ink: Color3?): Model
		local m = Instance.new("Model")
		m.Name, m.Parent = "PrinceFX", FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.FillTransparency = paint, fill
		hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = ink or WHITE, ink and 0 or 1, Enum.HighlightDepthMode.Occluded, m
		if life then
			Debris:AddItem(m, life)
		end
		return m
	end
	local function solid(m: Instance, color: Color3, shape: string?): any
		local p: any
		if shape == "ring" or shape == "spike" then
			p = Kit:WaitForChild(shape == "ring" and "FX_Ring" or "IceSpike"):Clone()
		else
			p = Instance.new("Part")
			if shape == "ball" then
				local s = Instance.new("SpecialMesh")
				s.MeshType, s.Parent = Enum.MeshType.Sphere, p
			end
		end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Transparency, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, 0, AWAY, m
		return p
	end
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number, ink: Color3?, mesh: string?)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		if ink then
			FX.Ring(cf, r0 * 1.07, r1 * 1.07, ink, t * 1.1, mesh).Material = Enum.Material.SmoothPlastic
		end
		FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t, mesh).Material = Enum.Material.SmoothPlastic
	end
	-- a flat star of blades, seen from the raid camera
	local function star(at: Vector3, r: number, tones: { Color3 }, ink: Color3, t: number)
		local sets = {}
		for j, color in tones do
			local m = group(t + 0.1, color, 0.25, j == 1 and ink or nil)
			local blades = {}
			for i = 1, 12 do blades[i] = solid(m, color, "spike") end
			sets[j] = blades
		end
		play(t, function(k)
			local grow, thin = 1 - (1 - math.min(1, k / 0.35)) ^ 4, math.max(0.02, 1 - math.clamp((k - 0.3) / 0.7, 0, 1) ^ 2)
			for j, blades in sets do
				local s = r * ({ 1, 0.68, 0.4 })[j] * grow
				for i, p in blades do
					local len = s * (i % 2 == 0 and 0.62 or 1) * (0.7 + 0.3 * thin) + 0.02
					p.Size = V(s * 0.34 * thin + 0.02, len, 0.2)
					p.CFrame = CFrame.new(at + V(0, j * 0.3, 0)) * A(-math.pi / 2 + 0.35, 0, 0) * A(0, 0, i / 12 * math.pi * 2 + 0.3 * grow) * CFrame.new(0, len / 2, 0)
				end
			end
		end)
	end

	-- a mine rides on its block until the server sets it off or the block is gone
	local mines: { [any]: Vector3 } = {}
	local function blockAt(at: Vector3): BasePart?
		for _, b in arena:WaitForChild("Blocks"):GetChildren() do
			if b:IsA("BasePart") and ((b.Position - at) * V(1, 0, 1)).Magnitude < 1.2 and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
				return b
			end
		end
		return nil
	end
	function kinds.bigbang(at, _, d) -- ลูกพลังติดบล็อก Proud Royal Prince E
		local block = blockAt(at)
		local top = block and block.Position.Y + block.ExtentsSize.Y / 2 or FLOOR + 2
		local c = V(at.X, top + 1.15, at.Z)
		local shell, glow = group(nil, ORCHID, 0.4, VIOLET_INK), group(nil, WHITE, 0.15)
		local orbit = group(nil, LILAC, 0.35, VIOLET_INK)
		local skin, heart, glint = solid(shell, ORCHID, "ball"), solid(glow, LILAC, "ball"), solid(glow, WHITE, "ball")
		local rings = {}
		for i = 1, 2 do
			local r = solid(orbit, LILAC, "ring")
			rings[i] = { p = r, base = r.Size }
		end
		local key = shell
		mines[key] = c
		hoop(c - V(0, 0.9, 0), 6, 2, WHITE, 0.26, nil, "FX_Ring") -- locks on
		hoop(c - V(0, 0.9, 0), 0.8, 4.4, ORCHID, 0.36, VIOLET_INK, "FX_Ring")
		FX.Sound("void", 1.4, 0.7, 0.35)
		local t0, pulseAt = os.clock(), 1
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function()
			local t = os.clock() - t0
			local gone = mines[key] == nil or t > 45
			if block then
				gone = gone or not block:IsDescendantOf(arena) or (t > 0.6 and block:GetAttribute("PowerTint") == nil)
			else
				gone = gone or t > (d.Duration or 8)
			end
			if gone then
				conn:Disconnect()
				mines[key] = nil
				shell:Destroy()
				glow:Destroy()
				orbit:Destroy()
				return
			end
			if block then -- blocks may be shoved about
				c = V(block.Position.X, block.Position.Y + block.ExtentsSize.Y / 2 + 1.15, block.Position.Z)
				mines[key] = c
			end
			if SkillShow.Active and block and block.LocalTransparencyModifier > 0.5 then -- its block has stepped out of a close shot
				for _, p in { skin, heart, glint, rings[1].p, rings[2].p } do p.CFrame = AWAY end
				return
			end
			local beat = math.max(0, math.sin(t * 5)) ^ 6
			local w = 2.3 * (1 + 0.1 * beat)
			local lens = (Workspace.CurrentCamera :: Camera).CFrame.Position
			local look = CFrame.lookAt(c, lens)
			skin.Size, skin.CFrame = Vector3.one * w, CFrame.new(c)
			heart.Size, heart.CFrame = V(0.46 + 0.12 * beat, 0.46 + 0.12 * beat, 0.16) * w, look * CFrame.new(0, 0, -0.46 * w)
			glint.Size, glint.CFrame = V(0.18, 0.1, 0.08) * w, look * CFrame.new(-0.27 * w, 0.31 * w, -0.33 * w) * A(0, 0, 0.7)
			for i, r in rings do
				local z = w * (0.6 + 0.08 * i)
				r.p.Size = V(r.base.X * z, 0.22, r.base.Z * z)
				r.p.CFrame = CFrame.new(c) * A(0, t * (i == 1 and 2.4 or -1.9), 0) * A(0.5, 0, i == 1 and 0.5 or -0.75) * A(0, t * 6, 0)
			end
			if t > pulseAt and not SkillShow.Active then
				pulseAt = t + 1.25
				hoop(c - V(0, 0.9, 0), 1, 3.6, ORCHID, 0.4, nil, "FX_Ring")
			end
		end)
	end

	local own: { [string]: (Vector3, Color3, any) -> () } = {}
	function own.boom(at, _, d) -- a mine goes off, or the two beams meet
		for key, c in mines do
			if ((c - at) * V(1, 0, 1)).Magnitude < 1.2 then
				mines[key] = nil
			end
		end
		local r = d.Radius or 6
		star(up(at, 4), r * 1.15, { GRAPE, ORCHID, WHITE }, VIOLET_INK, 0.4)
		hoop(up(at, 0.4), 1, r * 1.35, VIOLET, 0.42, VIOLET_INK)
		hoop(up(at, 0.7), 0.8, r, LILAC, 0.34)
		FX.Puffs(up(at, 0.8), 6, r, 1.4, Color3.fromHex("C9B8E6"), 0.5, 2)
		FX.Burst(up(at, 2.5), "spark", 14, LILAC, VIOLET, 34, 1.2, 0.4)
		FX.Rubble(up(at, 0.2), 5, r * 0.9, Color3.fromHex("4A4650"))
		FX.Sound("blast", 1.15 + rng:NextNumber(0, 0.3), 0.8)
		FX.Shake(0.9)
	end
	function own.beam(at, color, d) -- flat bands with a pointed head: grape and violet, or gold in a violet rim as wide as the road
		local gold = same(color, GOLD)
		local w = d.Width
		local a, b = up(at, gold and 3 or 2.8), up(d.To, gold and 3 or 4)
		local ink = gold and GOLD_INK or VIOLET_INK
		local life = gold and 0.75 or 0.42
		local cf, len = CFrame.lookAt(a, b), (b - a).Magnitude
		local rims = group(life + 0.15, gold and GOLD or VIOLET, 0.7, ink)
		local cores = group(life + 0.15, WHITE, 0.25)
		local edge = gold and group(life + 0.15, VIOLET, 0.3, VIOLET_INK) or rims
		local bands = {}
		for j, l in gold and { { VIOLET, 1 }, { GOLD, 0.76 }, { CREAM, 0.5 }, { WHITE, 0.26 } } or { { GRAPE, 1 }, { VIOLET, 0.76 }, { LILAC, 0.44 }, { WHITE, 0.26 } } do
			local home = j == 1 and edge or j < 3 and rims or cores
			local color2 = l[1] :: Color3
			bands[j] = { body = solid(home, color2), tip = solid(home, color2), w = l[2] :: number }
		end
		play(life, function(k)
			local head = math.min(1, k / 0.25)
			local tail = math.clamp((k - 0.55) / 0.45, 0, 1) ^ 2
			local thin = (1 - 0.75 * tail) * (1 + 0.04 * math.sin(k * 60))
			local z0, z1 = len * tail, math.max(len * tail + 0.1, len * head)
			for j, q in bands do
				local wide = w * q.w * thin
				q.body.Size, q.body.CFrame = V(wide, 0.1, z1 - z0), cf * CFrame.new(0, j * 0.12, -(z0 + z1) / 2)
				-- a square on its corner makes the point
				q.tip.Size, q.tip.CFrame = V(wide * 0.707, 0.1, wide * 0.707), cf * CFrame.new(0, j * 0.12 - 0.01, -z1) * A(0, math.pi / 4, 0)
			end
		end)
		local n = gold and 6 or 3
		for i = 1, n do
			task.delay(0.03 * i, hoop, CFrame.new(a:Lerp(b, i / (n + 0.5))) * A(gold and 0 or math.pi / 2, 0, 0), w * 0.4, w * (gold and 0.95 or 1.5), i % 2 == 0 and (gold and CREAM or LILAC) or color, 0.32, ink, "FX_Ring")
			if gold then
				for x = -1, 1, 2 do FX.Puffs(up(a:Lerp(b, i / n) + V(x * w * 0.55, 0, 0), 0.6), 3, 5, 1.7, DUST, 0.55, 2.4) end
			end
		end
		if gold then
			star(up(b, 6), 10, { AMBER, GOLD, WHITE }, GOLD_INK, 0.55)
			FX.Burst(b, "spark", 15, WHITE, GOLD, 50, 1.6, 0.5)
		end
		FX.Sound("energyBlast", gold and 0.6 or 1.2, gold and 1.4 or 0.9)
		FX.Shake(gold and 2.4 or 0.9)
	end
	for kind, fn in own do
		local shared = kinds[kind]
		kinds[kind] = function(at, color, d)
			local mine = kind == "boom" and same(color, ORCHID) and (d.Radius == 5 or d.Radius == 7) -- a fusion booms in the same colour, at another size
			if mine then
				fn(at, color, d)
			elseif same(color, VIOLET) or (kind == "beam" and same(color, GOLD) and d.Width == 14) then
				if not SkillShow.Active then -- the scene draws the real ones
					fn(at, color, d)
				end
			else
				shared(at, color, d)
			end
		end
	end
end

-- The Crimson Hair Captain in play: pressure rings, curved crescent waves, the wide diagonal. No Neon anywhere.
-- pressure is only his; cut is shared with other heroes, so his version runs for his colours and widths alone.
do
	local CRIMSON, BLOOD, EDGE, BONE = Color3.fromHex("C4202A"), Color3.fromHex("7A0F14"), Color3.fromHex("1A0A0C"), Color3.fromHex("F1EEE6")
	local ROSE, DUST = Color3.fromHex("FF9A8C"), Color3.fromHex("CDBDB4")
	local AWAY = CFrame.new(0, -120, 0)
	local function same(a: Color3, b: Color3): boolean
		return math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) < 0.02
	end
	-- goes, with everything in it, when it is over; paint = flat colour over the shading
	local function group(life: number, paint: Color3, fill: number, ink: Color3?): Model
		local m = Instance.new("Model")
		m.Name, m.Parent = "CaptainFX", FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.FillTransparency = paint, fill
		hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = ink or WHITE, ink and 0 or 1, Enum.HighlightDepthMode.Occluded, m
		Debris:AddItem(m, life)
		return m
	end
	local function solid(m: Instance, color: Color3, spike: boolean?): any
		local p: any = spike and Kit:WaitForChild("IceSpike"):Clone() or Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Transparency, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, 0, AWAY, m
		return p
	end
	local function hoop(at: Vector3, r0: number, r1: number, color: Color3, t: number)
		FX.Ring(at, r0, r1, color, t).Material = Enum.Material.SmoothPlastic
	end
	-- a jagged bolt in flat layers, black outside, crimson, pale in the middle
	local function volt(rim: Model, heart: Model, a: Vector3, b: Vector3, w: number, wild: number, life: number)
		local n = 7
		local last = a
		for i = 1, n do
			local s = i % 2 == 0 and 1 or -1
			local nxt = i < n and a:Lerp(b, i / n) + V(s * rng:NextNumber(0.4, 1), rng:NextNumber(-0.3, 0.5), s * rng:NextNumber(0.4, 1)) * wild or b
			local cf, len = CFrame.lookAt((last + nxt) / 2, nxt), (nxt - last).Magnitude
			local z = w * (1.1 - 0.75 * i / n)
			for j, l in { { rim, EDGE, 1.25 }, { rim, CRIMSON, 0.75 }, { heart, ROSE, 0.26 } } do
				local p = solid(l[1] :: Model, l[2] :: Color3)
				play(life, function(k)
					local thin = z * (l[3] :: number) * (1 - k * k) + 0.02
					p.Size, p.CFrame = V(thin, 0.08, len + thin * 0.3), cf * CFrame.new(0, j * 0.1, 0)
				end)
			end
			last = nxt
		end
	end

	function kinds.pressure(at, _, d) -- แรงกดดันราชา (Crimson Hair Captain Q / R)
		if SkillShow.Active then -- the scene draws the real one
			return
		end
		local r = d.Radius or 36
		for i, l in { { 1, BLOOD, 0.65 }, { 0.8, EDGE, 0.58 }, { 0.6, CRIMSON, 0.5 }, { 0.34, BONE, 0.34 } } do
			hoop(up(at, 0.3 + i * 0.14), 2, r * (l[1] :: number), l[2] :: Color3, l[3] :: number)
		end
		local spikes = group(0.6, BLOOD, 0.8, EDGE)
		for i = 1, 22 do -- a crown of blades that runs outwards
			local a = i / 22 * math.pi * 2
			local dir, tall = V(math.sin(a), 0, math.cos(a)), rng:NextNumber(2.4, 4)
			local p = solid(spikes, i % 3 == 0 and EDGE or i % 3 == 1 and CRIMSON or BLOOD, true)
			play(0.5, function(k)
				local far = 2 + (r * 0.8 - 2) * (1 - (1 - k) ^ 2)
				local o = up(at, 0) + dir * far
				local h = tall * (1 - k * k) + 0.02
				p.Size = V(math.min(far * 0.36, h * 0.7) + 0.02, h, 0.4)
				p.CFrame = math.abs(o.X) < 36 and CFrame.lookAt(o, o + dir) * A(-0.75, 0, 0) * CFrame.new(0, h * 0.4, 0) or AWAY
			end)
		end
		local rim, heart = group(0.5, CRIMSON, 0.45, EDGE), group(0.5, ROSE, 0.1)
		for i = 1, 7 do
			local a = i / 7 * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
			volt(rim, heart, up(at, 1), up(at + V(math.cos(a), 0, math.sin(a)) * math.min(r * 0.6, 22), rng:NextNumber(1, 4)), 1, 1.3, 0.38)
		end
		FX.Puffs(up(at, 0.5), 9, math.min(r * 0.5, 14), 1.5, DUST, 0.55, 1.6)
		FX.Sound("sub", 0.7, 1.4)
		FX.Sound("thunder", 0.9, 0.9)
		FX.Shake(1.4)
	end

	local function cut(at: Vector3, d: any) -- flat bands: ink rim, crimson, a bone-white heart, pointed at the head
		local a, b = up(at, 3.2), up(d.To, 3.2)
		local cf, len = CFrame.lookAt(a, b), (b - a).Magnitude
		local life = 0.7
		local rim, heart = group(life + 0.1, CRIMSON, 0.4, EDGE), group(life + 0.1, BONE, 0.1)
		for j, l in { { rim, BLOOD, 1 }, { rim, CRIMSON, 0.82 }, { heart, BONE, 0.44 } } do
			local w = d.Width * (l[3] :: number)
			local bar, tip = solid(l[1] :: Model, l[2] :: Color3), solid(l[1] :: Model, l[2] :: Color3)
			play(life, function(k)
				local head = math.min(1, k / 0.25)
				local tail = math.clamp((k - 0.5) / 0.5, 0, 1) ^ 2
				local thin = w * (1 - 0.8 * math.clamp((k - 0.3) / 0.7, 0, 1) ^ 2) + 0.02
				local z0, z1 = len * tail, math.max(len * tail + 0.1, len * head)
				bar.Size, bar.CFrame = V(thin, 0.1, z1 - z0), cf * CFrame.new(0, j * 0.12, -(z0 + z1) / 2)
				-- a square on its corner makes the point
				tip.Size, tip.CFrame = V(thin * 0.707, 0.1, thin * 0.707), cf * CFrame.new(0, j * 0.12 - 0.01, -z1) * A(0, math.pi / 4, 0)
			end)
		end
		local vr, vh = group(0.6, CRIMSON, 0.45, EDGE), group(0.6, ROSE, 0.1)
		for i = 1, 6 do
			local at0 = a:Lerp(b, (i - 0.5) / 6)
			local out = cf.RightVector * (i % 2 == 0 and 1 or -1)
			volt(vr, vh, at0 + out * 4, at0 + out * 10 + cf.LookVector * 5 + V(0, i % 3 * 1.5, 0), 1, 1.3, 0.5)
			FX.Puffs(up(at0 + out * 5, 0.6), 4, 5, 1.8, DUST, 0.6, 2.6)
		end
		FX.Burst(a:Lerp(b, 0.6), "spark", 15, BONE, CRIMSON, 50, 1.6, 0.5)
		FX.Sound("cleave", 0.7, 1.6)
		FX.Shake(2.2)
	end
	-- the server walks each curve in four chords; the curve itself is what gets drawn: a crescent with a wake behind it
	local function wave(a: Vector3, c: Vector3, b: Vector3)
		local rim, heart = group(0.65, CRIMSON, 0.35, EDGE), group(0.65, BONE, 0.1)
		local function at(u: number): Vector3
			return up(a:Lerp(c, u):Lerp(c:Lerp(b, u), u), 3)
		end
		local TAIL, MOON = 14, 16
		local tail, moon = {}, {}
		for i = 1, TAIL do tail[i] = { solid(rim, CRIMSON), solid(heart, BONE) } end
		for i = 1, MOON do moon[i] = { solid(rim, CRIMSON), solid(heart, BONE) } end
		play(0.55, function(k)
			local head, gone = math.min(1, k / 0.72), math.clamp((k - 0.72) / 0.28, 0, 1)
			local from = math.max(0, head - 0.55) + 0.55 * gone
			local last = at(math.min(from, 1))
			for i, pair in tail do
				local nxt = at(math.min(1, from + (head - math.min(from, head)) * i / TAIL))
				local len = (nxt - last).Magnitude
				for j, p in pair do
					local w = 2.2 * (i / TAIL) ^ 0.8 * (j == 1 and 1 or 0.45) * (1 - gone)
					if len < 0.05 or w < 0.03 then
						p.CFrame = AWAY
					else
						p.Size, p.CFrame = V(w, 0.1, len * 1.15), CFrame.lookAt((last + nxt) / 2, nxt) + V(0, j * 0.1, 0)
					end
				end
				last = nxt
			end
			local cf = CFrame.lookAt(at(math.max(0, head - 0.02)), at(head) + V(0, 0, -0.001))
			local r = 4 + 1.6 * head
			for i, pair in moon do
				local u = (i - 0.5) / MOON
				local turn = -1.25 + 2.5 * u
				for j, p in pair do
					local w = 2.9 * math.sin(u * math.pi) ^ 0.75 * (1 - gone) + 0.03
					p.Size = V(r * 2.5 / MOON * 1.15, 0.12, w * (j == 1 and 1 or 0.5))
					p.CFrame = gone < 1 and cf * CFrame.new(0, 0.3 + j * 0.12, r) * A(0, -turn, 0) * CFrame.new(0, 0, w / 2 - r) or AWAY
				end
			end
		end)
		FX.Sound("slash", 0.95 + rng:NextNumber(0, 0.2), 1.1)
		FX.Shake(0.8)
		task.delay(0.4, function()
			hoop(up(b, 0.5), 1, 8, CRIMSON, 0.35)
			FX.Burst(up(b, 3), "spark", 10, BONE, CRIMSON, 30, 1.1, 0.35)
		end)
	end
	local chain: { Vector3 }, chainAt = {}, 0

	local shared = kinds.cut
	function kinds.cut(at, color, d)
		if (same(color, BONE) and d.Width == 2.6) or (same(color, CRIMSON) and d.Width == 10) then
			if SkillShow.Active then
				return
			end
			if d.Width == 10 then
				cut(at, d)
				return
			end
			local a, b = up(at, 0), up(d.To, 0)
			if #chain == 0 or os.clock() - chainAt > 0.3 or (chain[#chain] - a).Magnitude > 0.2 then
				chain = { a }
			end
			chainAt = os.clock()
			table.insert(chain, b)
			if #chain == 5 then
				local p0, mid, p1 = chain[1], chain[3], chain[5]
				chain = {}
				wave(p0, mid * 2 - (p0 + p1) / 2, p1)
			end
		else
			shared(at, color, d)
		end
	end
end

-- The Orange Spike Soul Reaper in play: indigo crescents with a sky-blue rim, and the shapes he leaves behind when he blinks.
-- No Neon anywhere; both kinds are only his, and during his own cutscene the scene draws the real ones.
do
	local ROYAL, SKY, INDIGO, EDGE = Color3.fromHex("2C4FC4"), Color3.fromHex("56C8FF"), Color3.fromHex("1B2A6B"), Color3.fromHex("0B1130")
	local FROST, PALE, ROBE = Color3.fromHex("C8EEFF"), Color3.fromHex("E8E8EE"), Color3.fromHex("1F2A4A")
	local DUST, BLUEDUST = Color3.fromHex("C2C6D2"), Color3.fromHex("3C4A78")
	local AWAY = CFrame.new(0, -120, 0)
	-- goes, with everything in it, when it is over; paint = flat colour over the shading
	local function group(life: number, paint: Color3, fill: number, ink: Color3?): Model
		local m = Instance.new("Model")
		m.Name, m.Parent = "ReaperFX", FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.FillTransparency = paint, fill
		hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = ink or WHITE, ink and 0 or 1, Enum.HighlightDepthMode.Occluded, m
		Debris:AddItem(m, life)
		return m
	end
	local function solid(m: Instance, color: Color3, spike: boolean?): any
		local p: any = spike and Kit:WaitForChild("IceSpike"):Clone() or Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Transparency, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, 0, AWAY, m
		return p
	end
	local function hoop(at: Vector3, r0: number, r1: number, color: Color3, t: number)
		FX.Ring(at, r0, r1, color, t).Material = Enum.Material.SmoothPlastic
	end
	-- a flat streak of wind, navy under white, that runs from a to b and thins out
	local function gust(m: Model, a: Vector3, b: Vector3, w: number, life: number)
		local cf, len = CFrame.lookAt(a, b + V(0, 0, 0.001)), (b - a).Magnitude
		for j, l in { { ROBE, 1 }, { PALE, 0.6 } } do
			local p = solid(m, l[1] :: Color3)
			play(life, function(k)
				local head, tail = math.min(1, k / 0.35), math.clamp((k - 0.3) / 0.7, 0, 1) ^ 1.5
				local long = math.max(len * (head - tail), 0.05)
				p.Size, p.CFrame = V(w * (l[2] :: number) * (1 - k * k) + 0.02, 0.08, long), cf * CFrame.new(0, j * 0.1, -len * tail - long / 2)
			end)
		end
	end

	function kinds.crescent(at, _, d) -- คลื่นเสี้ยวจันทร์ OrangeReaper Q/R
		if SkillShow.Active then
			return
		end
		local giant = d.Giant == true
		local y = giant and 4 or 2.8
		local a = up(at, y)
		local b = d.To and up(d.To, y) or (a + V(0, 0, -24))
		local way = CFrame.lookAt(a, b + V(0, 0, 0.001))
		local fly, fade = giant and 0.42 or 0.32, 0.18
		local rim, core, wind = group(fly + fade + 0.1, SKY, 0.4, EDGE), group(fly + fade + 0.1, INDIGO, 0.05), group(fly + fade + 0.1, PALE, 0.8, ROBE)
		local n = giant and 26 or 18
		local open = 1.2
		local r, w = (d.Width or 5) / 2 / math.sin(open), giant and 3.6 or 2.1 -- as wide from horn to horn as the lane it clears
		local list = {}
		for i = 1, n do
			list[i] = { solid(rim, SKY), solid(core, INDIGO), solid(rim, WHITE), i % 2 == 0 and solid(rim, i % 4 == 0 and INDIGO or SKY, true) or nil }
		end
		play(fly + fade, function(_, t)
			local go, gone = math.min(1, t / fly), math.clamp((t - fly) / fade, 0, 1)
			local cf = CFrame.new(a:Lerp(b, go ^ 1.15)) * way.Rotation * A(giant and 0.35 or 0.2, 0, 0)
			for i, q in list do
				local u = (i - 0.5) / n
				local belly = math.sin(u * math.pi)
				local wide, long = w * belly ^ 0.75 * (1 - gone) + 0.03, r * 2 * open / n * 1.14
				local o = cf * CFrame.new(0, 0, r) * A(0, open - 2 * open * u, 0) * CFrame.new(0, 0, -r)
				q[1].Size, q[1].CFrame = V(long, 0.4, wide), o * CFrame.new(0, 0, wide / 2)
				local deep = wide * 0.62 * math.max(belly - 0.2, 0.01)
				q[2].Size, q[2].CFrame = V(long, 0.52, deep), o * CFrame.new(0, 0, wide * 0.26 + deep / 2)
				q[3].Size, q[3].CFrame = V(long, 0.56, wide * 0.06), belly > 0.3 and o * CFrame.new(0, 0, wide * 0.15) or AWAY
				if q[4] then
					local len = wide * (0.8 + 0.5 * math.noise(i * 3.7, t * 9)) + 0.03
					q[4].Size, q[4].CFrame = V(long * 1.7, len, 0.3), o * CFrame.new(0, 0, wide * 0.9 + len / 2) * A(math.pi / 2, 0, 0)
				end
			end
		end)
		for s = -1, 1, 2 do
			gust(wind, a + way.RightVector * s * (d.Width or 5) * 0.42, b + way.RightVector * s * (d.Width or 5) * 0.42, giant and 0.8 or 0.45, fly + fade)
		end
		if giant then
			local gap = group(0.95, ROYAL, 0.85, EDGE)
			local last = up(at, 0.3)
			for i = 1, 9 do -- the road splits under it
				local nxt = up(at:Lerp(d.To or b, i / 9), 0.3) + way.RightVector * (i < 9 and (i % 2 == 0 and 0.8 or -0.8) or 0)
				local black, blue = solid(gap, EDGE), solid(gap, SKY)
				local from, to = last, nxt
				task.delay(fly * i / 9, function()
					play(0.5, function(k)
						span(black, from, to, 2.6 * (1 - k * k) + 0.02, 0.12)
						span(blue, from + V(0, 0.08, 0), to + V(0, 0.08, 0), 0.9 * (1 - k * k) + 0.02, 0.12)
					end)
					FX.Puffs(to + way.RightVector * (i % 2 == 0 and 4 or -4), 3, 4, 1.6, BLUEDUST, 0.55, 2.4)
				end)
				last = nxt
			end
		end
		FX.Sound("slash", giant and 0.65 or 1.1, giant and 1.4 or 1.0)
		FX.Shake(giant and 2.2 or 1.0)
		task.delay(fly, function()
			hoop(up(b, 0.4), 1, giant and 17 or 9, ROYAL, 0.4)
			hoop(up(b, 0.55), 1, giant and 12 or 6, EDGE, 0.36)
			FX.Burst(b, "spark", giant and 15 or 10, FROST, SKY, 40, 1.3, 0.38)
			FX.Puffs(up(b, 0.5), giant and 8 or 5, giant and 9 or 5, 1.5, giant and BLUEDUST or DUST, 0.5, 1.8)
		end)
	end

	function kinds.tripleBlink(at, _, d) -- ภาพติดตาก้าวพริบตา OrangeReaper E
		if SkillShow.Active then
			return
		end
		local a = up(at, 2.6)
		local b = d.To and up(d.To, 2.6) or (a + V(0, 0, -9))
		local life = 0.5
		-- the shape of him stays where he was: whichever hero ball is nearest is the one that blinked
		local near: Instance?, best = nil, 14
		for _, m in FX.Folder:GetChildren() do
			local o = m.Name == "OrbHero" and m:FindFirstChild("Body") :: BasePart?
			if o and (V(o.Position.X, 0, o.Position.Z) - V(at.X, 0, at.Z)).Magnitude < best then
				near, best = m, (V(o.Position.X, 0, o.Position.Z) - V(at.X, 0, at.Z)).Magnitude
			end
		end
		if near then
			local shape = group(life + 0.05, PALE, 0.7, EDGE)
			local hl = shape:FindFirstChildOfClass("Highlight") :: Highlight
			local o = ((near :: any).Body :: BasePart).Position
			local shift = V(at.X - o.X, 0, at.Z - o.Z)
			local list: { any } = {}
			for _, q in (near :: Instance):GetChildren() do
				if q:IsA("BasePart") and q.Transparency < 1 and q.Position.Y > -60 and not q.Name:match("^Flame") then
					local p = q:Clone()
					if p:IsA("MeshPart") then p.TextureID = "" end
					p.Material, p.Color, p.Transparency, p.CastShadow = Enum.Material.SmoothPlastic, (q.Name == "Body" or q.Name == "Hair" or q.Name:match("^Hand")) and PALE or ROBE, 0, false
					p.CFrame, p.Parent = q.CFrame + shift, shape
					table.insert(list, { p = p, cf = p.CFrame })
				end
			end
			local drift = a.Z == b.Z and V(0, 0.5, 0) or (a - b).Unit * 2.4
			play(life, function(k)
				local e = math.clamp((k - 0.35) / 0.65, 0, 1)
				hl.OutlineTransparency = e
				for _, q in list do
					q.p.Transparency, q.p.CFrame = 0.3 * math.min(1, k / 0.35) * (1 - e) + e, q.cf + drift * e * e
				end
			end)
		end
		local wind = group(0.4, PALE, 0.8, ROBE)
		for i = -1, 1 do
			local o = V(i * 1.1, i * 0.5, 0)
			gust(wind, a + o, b + o, i == 0 and 0.9 or 0.4, 0.32)
		end
		hoop(up(at, 0.4), 0.8, 5, PALE, 0.25)
		hoop(up(b, 0.4), 0.8, 6, ROBE, 0.28)
		FX.Puffs(up(b, 0.4), 4, 3.5, 0.9, DUST, 0.4, 1)
		FX.Sound("slash", 1.85, 0.75)
		FX.Shake(0.4)
	end
end

-- The Checkered Scar Swordsman in play: ripples of printed water, rings of sunfire and the wyrm that rides his ball.
-- No Neon anywhere; the three kinds are only his, and during his own cutscene the scene draws the real ones.
do
	local WATER, DEEP, FOAM, NAVY = Color3.fromHex("3FA9F5"), Color3.fromHex("1F5F99"), Color3.fromHex("F4F8FF"), Color3.fromHex("0E2A47")
	local ORANGE, GOLD, CREAM, BLOOD = Color3.fromHex("FF7A2A"), Color3.fromHex("FFC04A"), Color3.fromHex("FFF1B0"), Color3.fromHex("8A1C14")
	local CHAR = Color3.fromHex("2A1512")
	local AWAY = CFrame.new(0, -120, 0)
	local pi, sin, cos = math.pi, math.sin, math.cos
	-- goes, with everything in it, when it is over (life = nil: whoever made it cleans up); one ink line round all of it
	local function group(life: number?, ink: Color3, fill: Color3?): Model
		local m = Instance.new("Model")
		m.Name, m.Parent = "BladeFX", FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = fill or WHITE, fill and 0.6 or 1, ink, 0, Enum.HighlightDepthMode.Occluded, m
		if life then Debris:AddItem(m, life) end
		return m
	end
	local function solid(m: Instance, color: Color3, shape: string?): any
		local p: any = shape == "spike" and Kit:WaitForChild("IceSpike"):Clone() or Instance.new("Part")
		if shape == "ball" then
			local s = Instance.new("SpecialMesh")
			s.MeshType, s.Parent = Enum.MeshType.Sphere, p
		elseif shape == "disc" then
			p.Shape = Enum.PartType.Cylinder
		end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Transparency, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, 0, AWAY, m
		return p
	end
	local function hoop(at: Vector3, r0: number, r1: number, color: Color3, t: number)
		FX.Ring(at, r0, r1, color, t).Material = Enum.Material.SmoothPlastic
	end
	local function flame(q: any, at: Vector3, dir: Vector3, len: number, wide: number)
		if len < 0.06 then q.CFrame = AWAY return end
		local x = dir:Cross(V(0.01, 0.3, 1)).Unit
		q.Size, q.CFrame = V(wide, len, wide * 0.5), CFrame.fromMatrix(at + dir * len * 0.46, x, dir)
	end

	function kinds.water(at, _, d) -- คลื่นน้ำ CheckeredBlade Q
		if SkillShow.Active then
			return
		end
		local r = d.Radius or 4.5
		local c = up(at, 2.8)
		local life = 0.42
		local m = group(life + 0.05, NAVY, WATER)
		local n, a0 = 11, rng:NextNumber(0, pi * 2)
		local list, drops = {}, {}
		for arm = 0, 1 do -- two curls chasing each other round the ball
			for i = 1, n do table.insert(list, { arm = arm, u = i / n, a = solid(m, DEEP), b = solid(m, WATER), c = solid(m, FOAM) }) end
		end
		for i = 1, 8 do drops[i] = { p = solid(m, i % 3 == 0 and WATER or FOAM, "ball"), a = i / 8 * pi * 2 + rng:NextNumber(-0.3, 0.3), s = rng:NextNumber(0.4, 0.9) } end
		play(life, function(k)
			m.Parent = not SkillShow.Active and FX.Folder or nil -- never in the picture of somebody's cutscene
			local grow, thin = 1 - (1 - k) ^ 3, 1 - k * k
			for _, q in list do
				local a = a0 + q.arm * pi + q.u * 2.3 + grow * 1.8
				local rr = r * grow * (0.45 + 0.55 * q.u)
				local wide = r * 0.46 * math.sin(q.u ^ 1.3 * pi) ^ 0.7 * thin + 0.03
				local o = CFrame.new(c + V(sin(a) * rr, 0.5 * q.u, cos(a) * rr)) * A(0, a + 0.3, 0)
				local long = math.max(0.1, rr * 2.3 / n * 1.35)
				q.a.Size, q.a.CFrame = V(long, 0.2, wide), o
				q.b.Size, q.b.CFrame = V(long, 0.24, wide * 0.68), o * CFrame.new(0, 0.05, wide * 0.06)
				q.c.Size, q.c.CFrame = V(long, 0.3, wide * 0.24), o * CFrame.new(0, 0.08, wide * 0.42)
			end
			for _, q in drops do
				local far = r * (0.4 + 0.85 * grow)
				q.p.Size = V(1, 1, 1) * q.s * thin + V(0.02, 0.02, 0.02)
				q.p.CFrame = CFrame.new(c + V(sin(q.a) * far, 3.2 * sin(k * pi) * q.s, cos(q.a) * far))
			end
		end)
		hoop(up(at, 0.5), 0.8, r, FOAM, 0.34)
		FX.Sound("water", 1.25, 0.6)
	end

	function kinds.firering(at, _, d) -- วงไฟค้างพื้นที่ CheckeredBlade E
		if SkillShow.Active then
			return
		end
		local r, dur = d.Radius or 4.5, d.Duration or 0.6
		local c = up(at, 0.45)
		if dur < 0.6 then -- the half-second burn of a ring that already lies there
			hoop(c + V(0, 0.3, 0), r * 0.5, r * 1.12, GOLD, 0.35)
			FX.Burst(c + V(0, 0.8, 0), "spark", 6, CREAM, ORANGE, 14, 0.9, 0.4, V(0, 12, 0))
			FX.Sound("fireWhoosh", 1.3, 0.45)
			return
		end
		local life = dur + 0.25
		local m = group(life + 0.1, BLOOD, ORANGE)
		local mark = solid(m, BLOOD, "disc")
		mark.Transparency = 0.55
		local band, tongues = {}, {}
		local n = 22
		for i = 1, n do band[i] = { solid(m, ORANGE), solid(m, GOLD), solid(m, CREAM) } end
		for i = 1, 18 do tongues[i] = { solid(m, i % 3 == 0 and BLOOD or ORANGE, "spike"), solid(m, GOLD, "spike") } end
		play(life, function(_, t)
			m.Parent = not SkillShow.Active and FX.Folder or nil
			local size = (1 - (1 - math.min(1, t / 0.22)) ^ 3) * (1 - math.clamp((t - dur) / 0.24, 0, 1))
			if size < 0.02 then
				size = 0.02
			end
			local wide = r * 0.24 * size
			mark.Size, mark.CFrame = V(0.06, r * 1.7 * size, r * 1.7 * size), CFrame.new(up(at, 0.12)) * A(0, 0, pi / 2)
			for i, q in band do
				local a = i / n * pi * 2 + t * 1.6
				local o = CFrame.new(c) * A(0, a, 0) * CFrame.new(0, 0, r * 0.9 * size)
				local long = r * size * pi * 2 / n * 1.12
				q[1].Size, q[1].CFrame = V(long, 0.2, wide), o
				q[2].Size, q[2].CFrame = V(long, 0.26, wide * 0.62), o * CFrame.new(0, 0.05, 0)
				q[3].Size, q[3].CFrame = V(long, 0.32, wide * 0.24), o * CFrame.new(0, 0.1, 0)
			end
			for i, q in tongues do
				local a = i / 18 * pi * 2 + t * 1.6
				local o = V(sin(a), 0, cos(a))
				local dir = (o * 0.35 + V(0, 1, 0) + V(-cos(a), 0, sin(a)) * 0.7).Unit
				local len = r * 0.5 * size * (0.6 + 0.8 * math.abs(math.noise(i * 3.3, t * 5)))
				flame(q[1], c + o * r * 0.9 * size, dir, len, len * 0.5)
				flame(q[2], c + o * r * 0.94 * size + V(0, 0.1, 0.15), dir, len * 0.6, len * 0.3)
			end
		end)
		hoop(c, r * 0.3, r * 1.25, GOLD, 0.4)
		FX.Burst(c + V(0, 0.8, 0), "spark", 8, CREAM, ORANGE, 18, 0.9, 0.35, V(0, 10, 0))
		FX.Sound("blast", 1.4, 0.55)
	end

	-- the wyrm rides whichever hero ball it was called for, on the line that ball has just flown
	type Ride = { untilT: number }
	local rides: { [Instance]: Ride } = {}
	local function heroNear(at: Vector3): Instance?
		local near: Instance?, best = nil, 16
		for _, m in FX.Folder:GetChildren() do
			local o = m.Name == "OrbHero" and m:FindFirstChild("Body") :: BasePart?
			if o then
				local far = (V(o.Position.X, 0, o.Position.Z) - V(at.X, 0, at.Z)).Magnitude
				if far < best then near, best = m, far end
			end
		end
		return near
	end
	local function ride(hero: Instance, seconds: number)
		if rides[hero] then
			rides[hero].untilT = math.max(rides[hero].untilT, os.clock() + seconds)
			return
		end
		local me: Ride = { untilT = os.clock() + seconds }
		rides[hero] = me
		local m = group(nil, BLOOD, ORANGE)
		local N, GAP = 16, 0.95
		local segs, head = {}, {}
		for i = 1, N do segs[i] = { solid(m, ORANGE, "ball"), solid(m, GOLD, "ball"), solid(m, CREAM, "ball"), solid(m, i % 2 == 0 and BLOOD or ORANGE, "spike") } end
		local function piece(color: Color3, shape: string, size: Vector3, cf: CFrame)
			table.insert(head, { p = solid(m, color, shape), size = size, cf = cf })
		end
		piece(ORANGE, "ball", V(1.9, 1.4, 2.1), CFrame.new(0, 0.1, 0))
		piece(ORANGE, "ball", V(1.2, 0.8, 2.2), CFrame.new(0, 0, -1.25))
		piece(GOLD, "ball", V(0.8, 0.5, 2.3), CFrame.new(0, 0.34, -1.1))
		piece(ORANGE, "ball", V(1, 0.4, 1.9), CFrame.new(0, -0.5, -0.9) * A(-0.45, 0, 0))
		for s = -1, 1, 2 do
			piece(BLOOD, "ball", V(0.5, 0.6, 1), CFrame.new(s * 0.66, 0.48, -0.7))
			piece(WHITE, "ball", V(0.42, 0.42, 0.72), CFrame.new(s * 0.72, 0.62, -0.74))
			piece(CREAM, "spike", V(0.42, 2.5, 0.42), CFrame.new(s * 0.95, 1.1, 1.2) * A(1.05, 0, s * -0.3))
			piece(GOLD, "spike", V(0.7, 2, 0.4), CFrame.new(s * 1.1, 0, 0.9) * A(1.35, 0, s * -0.75))
		end
		local past: { Vector3 } = {}
		local size, last = 0, os.clock()
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function()
			local now = os.clock()
			local dt = math.min(now - last, 0.05)
			last = now
			local o = hero.Parent and hero:FindFirstChild("Body") :: BasePart?
			local on = o ~= nil and now < me.untilT and not SkillShow.Active
			size += ((on and 1 or 0) - size) * math.min(1, dt * 11)
			if not o or SkillShow.Active or (not on and size < 0.04) then
				conn:Disconnect()
				rides[hero] = nil
				m:Destroy()
				return
			end
			local at = o.Position
			if past[1] and (past[1] - at).Magnitude > 14 then table.clear(past) end -- a new ball, not a flight
			if not past[1] or (past[1] - at).Magnitude > 0.25 then
				table.insert(past, 1, at)
				if #past > 90 then table.remove(past) end
			end
			-- walk back along the flight, winding round it as it goes
			local pts, i, from = {}, 1, at
			for j = 0, N do
				local a = j * 0.62 - now * 9
				local wind = 2.9 * size
				local p = from
				pts[j + 1] = p + V(cos(a) * wind, sin(a) * wind * 0.45 + 1.2, sin(a) * wind)
				local left = GAP
				while left > 0 and past[i] do
					local step = (past[i] - from).Magnitude
					if step >= left then
						from = from:Lerp(past[i], left / step)
						left = 0
					else
						from, left, i = past[i], left - step, i + 1
					end
				end
			end
			for j, q in segs do
				local a, b = pts[j], pts[j + 1]
				local len = (b - a).Magnitude
				if len < 0.05 then for _, d in q do d.CFrame = AWAY end continue end
				local u = j / N
				local r = 0.95 * size * (0.8 + 0.3 * sin(math.min(1, u * 1.6) * pi)) * (1 - 0.8 * u * u)
				local cf = CFrame.lookAt((a + b) / 2, a, V(0, 1, 0.02))
				q[1].Size, q[1].CFrame = V(r * 2, r * 1.8, len * 1.9), cf
				q[2].Size, q[2].CFrame = V(r * 1.05, r * 0.6, len * 1.8), cf * CFrame.new(0, r * 0.78, 0)
				q[3].Size, q[3].CFrame = V(r * 0.36, r * 0.5, len * 1.7), cf * CFrame.new(0, r * 0.98, 0)
				local side = cf.RightVector * (j % 2 == 0 and 1 or -1)
				flame(q[4], (a + b) / 2 + side * r * 0.6, (side - cf.LookVector * 0.9 + V(0, 0.35, 0)).Unit, r * (1.7 + 0.8 * math.noise(j * 2.3, now * 7)), r)
			end
			local way = pts[1] - pts[2]
			local cf = CFrame.lookAt(pts[1], pts[1] + (way.Magnitude > 0.05 and way or V(0, 0, -1)))
			for _, q in head do
				local z = 1.35 * size
				q.p.Size, q.p.CFrame = q.size * z, cf * CFrame.new(q.cf.Position * z) * q.cf.Rotation
			end
		end)
	end
	function kinds.firedragon(at, _, d) -- มังกรไฟ CheckeredBlade R
		if SkillShow.Active then
			task.spawn(function() -- the scene shows its own; this one takes over the moment it ends
				local t0 = os.clock()
				while SkillShow.Active and os.clock() - t0 < 4 do task.wait() end
				task.wait()
				local hero = not SkillShow.Active and heroNear(at)
				if hero then ride(hero, 1) end
			end)
			return
		end
		local r = d.Radius or 6
		local hero = heroNear(at)
		if hero then ride(hero, 1) end
		hoop(up(at, 0.5), 1, r * 1.3, ORANGE, 0.42)
		hoop(up(at, 0.65), 0.8, r, GOLD, 0.36)
		local m = group(0.85, BLOOD)
		local mark, glow = solid(m, CHAR, "disc"), solid(m, ORANGE, "disc")
		local licks = {}
		for i = 1, 10 do licks[i] = solid(m, i % 2 == 0 and GOLD or ORANGE, "spike") end
		play(0.75, function(k)
			m.Parent = not SkillShow.Active and FX.Folder or nil
			local grow, thin = 1 - (1 - math.min(1, k * 4)) ^ 3, 1 - k * k
			local z = r * 1.1 * grow * thin + 0.05
			mark.Size, mark.CFrame = V(0.06, z, z), CFrame.new(up(at, 0.12)) * A(0, 0, pi / 2)
			glow.Size, glow.CFrame = V(0.06, z * 0.5, z * 0.5), CFrame.new(up(at, 0.18)) * A(0, 0, pi / 2)
			for i, q in licks do
				local a = i / 10 * pi * 2
				local o = V(sin(a), 0, cos(a))
				flame(q, up(at, 0.3) + o * r * 0.55 * grow, (o * 0.6 + V(0, 1, 0)).Unit, r * 0.6 * grow * (1 - math.min(1, k * 1.5)), r * 0.2)
			end
		end)
		FX.Burst(up(at, 2.2), "spark", 12, CREAM, ORANGE, 32, 1.3, 0.4)
		FX.Sound("fireBlast", 0.95, 1)
		FX.Shake(1.1)
	end
end

-- The Shouting Anti-Magic Boy in play: jagged black ink with a crimson rim, and black blades down the street.
-- No Neon anywhere; the kind is only his, and during his own cutscene the scene draws the real ones.
do
	local CRIMSON, BLAZE, EDGE = Color3.fromHex("8E1B1B"), Color3.fromHex("C4252B"), Color3.fromHex("141016")
	local QUILL, ROSE, DUST = Color3.fromHex("2A222E"), Color3.fromHex("F0655C"), Color3.fromHex("4A2A30")
	local AWAY = CFrame.new(0, -120, 0)
	local pi = math.pi
	-- goes, with everything in it, when it is over
	local function group(life: number, ink: Color3): Model
		local m = Instance.new("Model")
		m.Name, m.Parent = "GrimoireFX", FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = 1, ink, 0, Enum.HighlightDepthMode.Occluded, m
		Debris:AddItem(m, life)
		return m
	end
	local function solid(m: Instance, color: Color3, shape: string?): any
		local p: any = shape == "spike" and Kit:WaitForChild("IceSpike"):Clone() or Instance.new("Part")
		if shape == "wedge" then p.Shape = Enum.PartType.Wedge end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Transparency, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, 0, AWAY, m
		return p
	end
	local function hoop(at: Vector3, r0: number, r1: number, color: Color3, t: number)
		FX.Ring(at, r0, r1, color, t).Material = Enum.Material.SmoothPlastic
	end
	-- a black sword flies point first from a to b with the road splitting under it; w = the lane it clears
	local function charge(at: Vector3, to: Vector3, w: number, giant: boolean)
		local y = giant and 4 or 2.6
		local a, b = up(at, y), up(to, y)
		local way = CFrame.lookAt(a, b + V(0, 0, 0.001))
		local fly, fade = giant and 0.44 or 0.26, 0.14
		local steel, road = group(fly + fade + 0.1, BLAZE), group(fly + 0.6, CRIMSON)
		local long, wide = giant and 15 or 7, w * 0.62
		local tip = wide * 0.85
		local slab, ridge, guard, grip = solid(steel, EDGE), solid(steel, QUILL), solid(steel, QUILL), solid(steel, CRIMSON)
		local wedges, ribs = {}, {}
		for s = 0, 1 do wedges[s + 1] = solid(steel, EDGE, "wedge") end
		for i = 1, giant and 14 or 8 do ribs[i] = solid(steel, i % 3 == 0 and EDGE or i % 2 == 0 and CRIMSON or BLAZE, "spike") end
		play(fly + fade, function(_, t)
			local go, gone = math.min(1, t / fly) ^ 1.3, math.clamp((t - fly) / fade, 0, 1)
			local z = 1 - gone
			if z < 0.03 then steel.Parent = nil return end
			-- flat over the street, turning once on the way; `o` is the point of it
			local o = CFrame.new(a:Lerp(b, go)) * way.Rotation * A(0, 0, pi / 2 + go * (giant and pi * 2 or pi))
			local th = wide * 0.24 * z
			slab.Size, slab.CFrame = V(th, wide * z, (long - tip) * z), o * CFrame.new(0, 0, (tip + (long - tip) / 2) * z)
			ridge.Size, ridge.CFrame = V(th * 1.3, wide * 0.36 * z, (long - tip) * z), slab.CFrame
			for s, q in wedges do
				q.Size, q.CFrame = V(th, wide / 2 * z, tip * z), o * CFrame.new(0, (s == 1 and 0.25 or -0.25) * wide * z, tip / 2 * z) * A(0, 0, s == 1 and 0 or pi)
			end
			guard.Size, guard.CFrame = V(th * 1.8, wide * 1.6 * z, wide * 0.24 * z), o * CFrame.new(0, 0, long * z)
			grip.Size, grip.CFrame = V(th * 0.8, wide * 0.2 * z, long * 0.22 * z), o * CFrame.new(0, 0, long * 1.12 * z)
			for i, q in ribs do
				local s = i % 2 == 0 and 1 or -1
				local len = wide * (0.5 + 0.4 * math.abs(math.noise(i * 3.7, t * 9))) * z
				q.Size = V(wide * 0.3 * z, len, th * 0.6)
				q.CFrame = o * CFrame.new(0, s * (wide * 0.5 * z + len * 0.25), (tip + (long - tip) * i / #ribs) * z) * A(s > 0 and 0.8 or pi - 0.8, 0, 0) * A(0, pi / 2, 0)
			end
		end)
		local n = giant and 9 or 6
		local last = up(at, 0.3)
		for i = 1, n do
			local nxt = up(at:Lerp(to, i / n), 0.3) + way.RightVector * (i < n and (i % 2 == 0 and 0.7 or -0.7) or 0)
			local black, red = solid(road, EDGE), solid(road, CRIMSON)
			local from, till = last, nxt
			task.delay(fly * i / n, function()
				play(0.45, function(k)
					local thin = 1 - k * k
					span(black, from, till, (giant and 2.6 or 1.3) * thin + 0.02, 0.12)
					span(red, from + V(0, 0.08, 0), till + V(0, 0.08, 0), (giant and 0.9 or 0.45) * thin + 0.02, 0.12)
				end)
				if i % 2 == 1 then hoop(up(till, 0.4), 1, giant and 9 or 5, i % 4 == 1 and CRIMSON or EDGE, 0.3) end
				if giant then FX.Puffs(till + way.RightVector * (i % 2 == 0 and 4 or -4), 2, 4, 1.5, DUST, 0.5, 2.2) end
			end)
			last = nxt
		end
		FX.Sound("slash", giant and 0.6 or 1.05, giant and 1.4 or 1.0)
		FX.Shake(giant and 2.2 or 1.1)
		task.delay(fly, function()
			hoop(up(b, 0.4), 1, giant and 16 or 8, BLAZE, 0.38)
			hoop(up(b, 0.55), 1, giant and 11 or 5.5, EDGE, 0.34)
			FX.Burst(b, "spark", giant and 15 or 10, ROSE, CRIMSON, 42, 1.3, 0.38)
		end)
	end
	-- ink bursts out of the street: rings and a star of jagged splinters
	local function splash(at: Vector3, r: number, edged: boolean)
		hoop(up(at, 0.4), 1, r, CRIMSON, 0.42)
		hoop(up(at, 0.55), 0.8, r * 0.8, EDGE, 0.36)
		if edged then hoop(up(at, 0.7), r, r * 0.45, BLAZE, 0.3) end
		local m = group(0.55, BLAZE)
		local list = {}
		for i = 1, 12 do list[i] = solid(m, i % 3 == 0 and CRIMSON or i % 3 == 1 and EDGE or QUILL, "spike") end
		play(0.45, function(k)
			local grow, thin = 1 - (1 - math.min(1, k * 3.5)) ^ 3, 1 - k * k
			for i, q in list do
				local yaw = i / 12 * pi * 2
				local len = r * (i % 2 == 0 and 0.42 or 0.62) * grow * thin + 0.05
				q.Size = V(r * 0.15 * thin + 0.03, len, r * 0.1 * thin + 0.03)
				q.CFrame = CFrame.new(up(at, 0.4)) * A(0, yaw, 0) * CFrame.new(0, 0, -r * 0.4 * grow) * A(-0.95, 0, 0) * CFrame.new(0, len / 2, 0)
			end
		end)
		FX.Burst(up(at, 2.2), "spark", 12, ROSE, CRIMSON, 28, 1.1, 0.35)
		FX.Sound("slash", 0.85, 0.9)
	end
	function kinds.antimagic(at, _, d) -- พลังต้านเวท Shouting Anti-Magic Boy Q/E/R
		if SkillShow.Active then
			return
		end
		if d.To then
			charge(at, d.To, d.Width or 4, d.Giant == true)
		else
			splash(at, d.Radius or 6, d.Ring == true)
		end
	end
end

-- The Golden Night Lord in play: silver knives, violet fists, stopped time in yellow-green and the road roller.
-- No Neon anywhere. Knives and roller are the sculpted ones of his cutscene; kinds he shares with others branch on his violet.
do
	local GOLD, CREAM = Color3.fromHex("E8C24A"), Color3.fromHex("FFF4B8")
	local STEEL, SHEEN, EDGE = Color3.fromHex("C9CED6"), Color3.fromHex("F4F7FA"), Color3.fromHex("1A1610")
	local BILE, MOSS, DUST = Color3.fromHex("C9D64A"), Color3.fromHex("7C9C3E"), Color3.fromHex("D8CBA6")
	local Night = (FX :: any).GoldenNight
	local VIOLET, ARMOR, LILAC = Color3.fromHex("4B3A78"), Color3.fromHex("7A66B4"), Color3.fromHex("B7A8E0") -- his guardian
	local HIS = ARMOR:ToHex()
	local FIST = (Kit:WaitForChild("GiantFist") :: BasePart).Size
	-- goes, with everything in it, when it is over
	local function group(life: number): Model
		local m = Instance.new("Model")
		m.Name, m.Parent = "GoldenNightFX", FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = 1, EDGE, 0, Enum.HighlightDepthMode.Occluded, m
		Debris:AddItem(m, life)
		return m
	end
	local function hoop(where: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
		local cf = typeof(where) == "CFrame" and where or CFrame.new(where :: Vector3)
		if r1 < 14 and r0 < r1 then FX.Ring(cf, r0 * 1.07, r1 * 1.07, EDGE, t * 1.1).Material = Enum.Material.SmoothPlastic end
		FX.Ring(cf * CFrame.new(0, 0.08, 0), r0, r1, color, t).Material = Enum.Material.SmoothPlastic
	end
	local function sceneOver(limit: number) -- match time stands still until the cutscene lets go
		local from = os.clock()
		while SkillShow.Active and os.clock() - from < limit do task.wait() end
	end

	local function stick(at: Vector3, color: Color3)
		celStar(at + V(0, 0.8, 0.6), 2.2, SHEEN)
		hoop(at + V(0, 0.4, 0), 0.4, 3.4, color, 0.24)
		FX.Burst(at, "spark", 7, WHITE, color, 24, 0.8, 0.25)
		FX.Sound("steel", 1.3 + rng:NextNumber(0, 0.3), 0.6)
	end
	function kinds.knife(at, color, d) -- มีดเงิน Golden Night Lord Q / R
		local a = up(at, 2.8)
		local b = d.To and up(d.To, 2.6) or (a + V(0, 0, -10))
		local hold = d.Hold or 0
		if hold <= 0 and SkillShow.Active then
			stick(b, color) -- his own hand threw the ones on screen; only the blow is left
			return
		end
		if hold > 0 then sceneOver(2.5) end
		local fly = 0.18
		local m = group(hold + fly + 0.4)
		local draw = Night.sculpt(m, Night.knife())
		local tail, core = Night.solid(m, "spike", STEEL), Night.solid(m, "spike", SHEEN)
		local way = CFrame.lookAt(a, b + V(0, 0, 0.001)).Rotation
		local big = 2.1
		if hold > 0 then -- hangs in stopped time, dead still, then time takes it back
			hoop(a, 3, 0.6, SHEEN, 0.2)
			play(hold, function(_, t)
				draw(CFrame.new(a + V(0, 0.6, 0)) * way * A(0, 0, math.pi / 2), big * math.min(1, t / 0.12))
			end, function()
				draw()
				hoop(a, 0.5, 3, color, 0.2)
			end)
			return
		end
		local long = (b - a).Magnitude
		play(fly + 0.22, function(_, t)
			local k = math.min(1, t / fly)
			local thin = 1 - math.clamp((t - fly) / 0.22, 0, 1)
			local head = a:Lerp(b, k)
			draw(CFrame.new(head) * way * A(0, 0, math.pi / 2), big * math.max(thin, 0.03))
			for i, q in { tail, core } do
				local len = math.max(0.1, math.min(long * k, 8) * thin * (i == 1 and 1 or 0.7))
				local w = (i == 1 and 0.8 or 0.36) * thin + 0.02
				q.Size = V(w, len, w)
				q.CFrame = CFrame.new(head) * way * A(math.pi / 2, 0, 0) * CFrame.new(0, len / 2, 0)
			end
		end)
		task.delay(fly, stick, b, color)
		FX.Sound("slash", 1.7, 0.6)
	end

	function kinds.roadroller(at, _, _) -- รถบดถนน Golden Night Lord R
		local fall, stay, fold = 0.34, 0.6, 0.22
		local m = group(fall + stay + fold + 0.2)
		local draw = Night.sculpt(m, Night.roller())
		local boss = GameConfig.Boss.ShadowShogun.Position
		local land = up(boss, 0) + V(0, 0, 10)
		FX.Sound("wind", 0.6, 1.2)
		play(fall + stay + fold, function(_, t)
			local k = math.min(1, t / fall) ^ 2
			local down = math.clamp((t - fall) / 0.1, 0, 1)
			local rest = Night.rest(boss, 0.8 - 0.35 * down)
			draw((rest + V(0, 34 * (1 - k), 0)) * A(0.2 * (1 - k), 0, 0.2 * (1 - k)), 1 - math.clamp((t - fall - stay) / fold, 0, 1) ^ 2)
		end, function()
			draw()
			FX.Puffs(land + V(0, 2, 0), 9, 11, 2.2, GOLD, 0.45, 4)
		end)
		task.delay(fall, function()
			for i = 1, 3 do hoop(land + V(0, 0.2 + i * 0.12, 0), 2, 10 + i * 7, i == 2 and CREAM or GOLD, 0.4 + i * 0.07) end
			celStar(land + V(0, 7, 2), 9, CREAM)
			FX.Puffs(land + V(0, 0.8, 0), 11, 15, 2.2, DUST, 0.55, 3)
			FX.Burst(land + V(0, 3, 0), "spark", 15, CREAM, GOLD, 48, 1.6, 0.5)
			FX.Rubble(land + V(0, 0.2, 0), 9, 14, Color3.fromHex("5A5346"))
			FX.Sound("blastBig", 0.7, 1.4); FX.Sound("steel", 0.5, 1.4)
			FX.Shake(2.4)
		end)
	end

	-- one violet fist out of the air, two afterimages behind it
	local function guardianFist(at: Vector3, r: number)
		local boss = at.Z < GameConfig.Boss.ShadowShogun.Position.Z + 9
		local c = up(at, boss and rng:NextNumber(5, 11) or 2.4)
		local from = c + V(rng:NextNumber(-2, 2), rng:NextNumber(0.8, 2.2), 6.5)
		local dir = CFrame.lookAt(from, c)
		local m, fists = group(0.4), {}
		for i, color in { LILAC, ARMOR, VIOLET } do fists[i] = Night.solid(m, "fist", color) end
		local size = r * 0.38
		play(0.3, function(_, t)
			for i, q in fists do
				local k = math.clamp((t - (i - 1) * 0.022) / 0.075, 0, 1)
				local thin = 1 - math.clamp((t - 0.13 - (3 - i) * 0.02) / 0.13, 0, 1)
				local side = (i - 1) * 0.5 * (i % 2 == 0 and 1 or -1)
				q.CFrame = dir * CFrame.new(side, (i - 1) * 0.3, 1.1 * size - (6.2 - (i - 1) * 1.1) * k * k) * FX.FLIP
				q.Size = FIST * size * (1 - (i - 1) * 0.14) * V(thin, thin, 0.6 + 0.4 * thin) + V(0.02, 0.02, 0.02)
			end
		end)
		task.delay(0.07, function()
			local flat = dir.Rotation * A(-math.pi / 2, 0, 0) + c
			hoop(flat, 0.5, r * 1.05, LILAC, 0.22)
			hoop(flat * CFrame.new(0, 0.5, 0), 0.4, r * 0.7, ARMOR, 0.28)
			if not boss then hoop(up(at, 0.35), 0.6, r * 1.15, VIOLET, 0.3) end
			celStar(c + V(0, 0.6, 0.8), r * 0.75, WHITE)
			FX.Burst(c, "spark", 7, WHITE, ARMOR, 24, 0.8, 0.22)
			FX.Sound("punch", 1.2 + rng:NextNumber(0, 0.3), 0.65)
			FX.Shake(0.5)
		end)
	end
	local sharedPunch, sharedBoom, sharedStop = kinds.rushPunch, kinds.boom, kinds.timestop
	function kinds.rushPunch(at, color, d)
		if color:ToHex() == HIS then guardianFist(at, d.Radius or 3.8) else sharedPunch(at, color, d) end
	end
	function kinds.boom(at, color, d) -- the last blow of the barrage
		if color:ToHex() ~= HIS then
			sharedBoom(at, color, d)
			return
		end
		local r = d.Radius or 7
		for i = 1, 3 do hoop(up(at, 0.3 + i * 0.12), 1, r * (0.8 + i * 0.35), i == 2 and LILAC or ARMOR, 0.34 + i * 0.05) end
		celStar(up(at, 7) + V(0, 0, 3), r, LILAC)
		FX.Puffs(up(at, 1), 7, r, 1.6, ARMOR, 0.5, 3)
		FX.Burst(up(at, 6), "spark", 15, CREAM, GOLD, 40, 1.4, 0.45)
		FX.Rubble(up(at, 0.2), 5, r * 0.9, Color3.fromHex("5A5346"))
		FX.Sound("blast", 1.05, 0.9)
		FX.Shake(1.4)
	end

	local stops = 0
	function kinds.timestop(at, color, d) -- his stopped time: everything goes yellow-green
		if d.Tone ~= "gold" then
			sharedStop(at, color, d)
			return
		end
		local dur = d.Duration or 2.5
		stops += 1
		local mine = stops
		sceneOver(2.5)
		if mine ~= stops then return end
		local Lighting = game:GetService("Lighting")
		local old = Lighting:FindFirstChild("TimeStopFX")
		if old then old:Destroy() end
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name, cc.Parent = "TimeStopFX", Lighting
		Debris:AddItem(cc, dur + 0.4) -- gone on time whatever happens below
		FX.Tween(cc, 0.18, { TintColor = BILE:Lerp(WHITE, 0.4), Saturation = -0.4, Contrast = 0.22, Brightness = -0.03 }, "Quad")
		for i = 1, 3 do hoop(up(at, 0.4 + i * 0.12), 2, 18 + i * 11, i == 2 and CREAM or i == 1 and MOSS or GOLD, 0.4 + i * 0.08) end
		FX.Sound("void", 0.6, 1, 0.6)
		task.wait(dur)
		if cc.Parent then FX.Tween(cc, 0.2, { TintColor = WHITE, Saturation = 0, Contrast = 0, Brightness = 0 }, "Quad") end
		hoop(up(at, 0.6), 34, 2, GOLD, 0.35)
		FX.Sound("tick", 0.7, 1.4)
		FX.Sound("sub", 1.1, 0.8)
	end
end

-- The Sleepy Thunder Blade in play: a jagged comic bolt that hangs for a quarter of a second, then shatters into sparks.
-- No Neon anywhere; the kind is only his, and during his own cutscene the scene draws the real ones.
do
	local GOLD, AMBER, FLASH, BLACK = Color3.fromHex("FFE45C"), Color3.fromHex("F29A1F"), Color3.fromHex("FFFCE0"), Color3.fromHex("1A1410")
	local DUST = Color3.fromHex("D9CDB0")
	local AWAY = CFrame.new(0, -120, 0)
	local HANG, BREAK = 0.25, 0.2
	local function group(life: number, color: Color3, ink: Color3?): Model
		local m = Instance.new("Model")
		m.Name, m.Parent = "ThunderFX", FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = color, 0.15, ink or WHITE, ink and 0 or 1, Enum.HighlightDepthMode.Occluded, m
		Debris:AddItem(m, life)
		return m
	end
	local function solid(m: Instance, color: Color3, spike: boolean?): any
		local p: any = spike and Kit:WaitForChild("IceSpike"):Clone() or Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Transparency, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, 0, AWAY, m
		return p
	end
	local function hoop(at: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number, mesh: string?)
		FX.Ring(at, r0, r1, color, t, mesh).Material = Enum.Material.SmoothPlastic
	end
	-- `at` drawn flat over the street, seen from above
	local function lay(q: any, mid: Vector3, dir: Vector3, w: number, len: number)
		q.Size, q.CFrame = V(w, 0.16, len), CFrame.lookAt(mid, mid + dir)
	end
	function kinds.thunderdash(at, _, d) -- สายฟ้าพุ่งตรง SleepyThunder Q/E/R
		if SkillShow.Active then
			return
		end
		local a = up(at, 2.4)
		local b = d.To and up(d.To, 2.4) or a + V(0, 0, -14)
		local w = d.Width or 3
		local big = w >= 4
		if (b - a).Magnitude < 0.5 then
			b = a + V(0, 0, -0.5)
		end
		local way = (b - a).Unit
		local side = V(-way.Z, 0, way.X)
		local n = math.clamp(math.floor((b - a).Magnitude / 2.1), 3, 22)
		local life = HANG + BREAK
		local paints = { group(life + 0.1, AMBER, BLACK), group(life + 0.1, GOLD), group(life + 0.1, FLASH) }
		local rows, last = {}, a
		for i = 1, n do
			local p = a:Lerp(b, i / n) + (i < n and side * (i % 2 == 0 and 1 or -1) * w * rng:NextNumber(0.24, 0.5) or Vector3.zero)
			rows[i] = { a = last, b = p, turn = rng:NextNumber(-2.4, 2.4), up = rng:NextNumber(0, 4), solid(paints[1], AMBER), solid(paints[2], GOLD), solid(paints[3], FLASH), solid(paints[1], AMBER, true) }
			last = p
		end
		play(life, function(_, t)
			for _, m in paints do
				m.Parent = not SkillShow.Active and FX.Folder or nil -- never in the picture of somebody's cutscene
			end
			local head = math.min(1, t / 0.07) * n
			local gone = math.clamp((t - HANG) / BREAK, 0, 1)
			for i, q in rows do
				local k = math.clamp(head - i + 1, 0, 1)
				if k <= 0 or gone > 0.96 then
					for j = 1, 4 do q[j].CFrame = AWAY end
					continue
				end
				local dir = (q.b - q.a).Unit
				local len = (q.b - q.a).Magnitude * k * (1 - 0.7 * gone)
				local flip = i % 2 == 0 and 1 or -1
				local mid = q.a:Lerp(q.b, k / 2) + (side * flip * w * 0.9 + V(0, q.up, 0)) * gone
				dir = CFrame.Angles(0, q.turn * gone, 0):VectorToWorldSpace(dir)
				local z = w * 0.42 * (0.5 + 0.5 * math.sin((i - 0.5) / n * math.pi)) * (1 - 0.75 * gone) * (t < 0.12 and 1.35 or 1)
				lay(q[1], mid, dir, z, len + z * 0.5)
				lay(q[2], mid + V(0, 0.14, 0), dir, z * 0.68, len + z * 0.35)
				lay(q[3], mid + V(0, 0.28, 0), dir, z * 0.28, len)
				if k >= 1 and i < n and gone < 0.3 then -- every stroke shoots past its corner
					local long = z * 2.2
					q[4].Size, q[4].CFrame = V(z * 0.9, long, 0.16), CFrame.fromMatrix(q.b + dir * long * 0.4, dir:Cross(V(0, 1, 0)).Unit, dir)
				else
					q[4].CFrame = AWAY
				end
			end
		end)
		for i = 0, big and 3 or 1 do -- golden rings left along the way
			local o = a:Lerp(b, (i + 0.5) / (big and 4 or 2))
			hoop(CFrame.lookAt(o, o + way) * A(math.pi / 2, 0, 0), 0.8, w * 1.25, i % 2 == 0 and GOLD or FLASH, 0.3, "FX_Ring")
		end
		hoop(up(a, 0.4), 0.8, w * 1.6, AMBER, 0.28)
		hoop(up(b, 0.4), 0.8, w * (big and 2.8 or 2.1), GOLD, 0.32)
		FX.Puffs(up(a, 0.4), 4, w * 1.1, 0.9, DUST, 0.4, 1)
		FX.Burst(b, "spark", big and 15 or 10, FLASH, GOLD, 34, 1.1, 0.3)
		FX.Sound("zap", (big and 1.1 or 1.5) + rng:NextNumber(0, 0.2), 1)
		FX.Shake(big and 1.4 or 0.9)
		task.delay(HANG, function()
			if SkillShow.Active then
				return
			end
			for i = 1, 3 do
				FX.Burst(a:Lerp(b, i / 4), "spark", 6, FLASH, AMBER, 18, 0.9, 0.35)
			end
		end)
	end
end

-- The Spotted Hat Surgeon in play: thin pale rings on the road and see-through lavender. No Neon anywhere.
-- The shared kinds are only his in his own colours, and during a cutscene the scene draws the real ones.
do
	local ZONE, DEEP, GRID, SILVER, INKY = Color3.fromHex("B9A6F0"), Color3.fromHex("9F88E6"), Color3.fromHex("F3EEFF"), Color3.fromHex("DCE4EC"), Color3.fromHex("120C1E")
	local MINT = Color3.fromHex("5CEEA8")
	local DUST = Color3.fromHex("DDD6F0")
	local AWAY = CFrame.new(0, -120, 0)
	local TAU = math.pi * 2
	local function group(life: number, paint: Color3?, fill: number?, ink: Color3?): Model
		local m = Instance.new("Model")
		m.Name, m.Parent = "ZoneFX", FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = paint or WHITE, fill or 1, ink or WHITE, ink and 0 or 1, Enum.HighlightDepthMode.Occluded, m
		task.delay(life, m.Destroy, m) -- not Debris: it drops its oldest items early once 1000 are waiting
		return m
	end
	local function solid(m: Instance, color: Color3, tr: number?): Part
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.Transparency, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, tr or 0, AWAY, m
		return p
	end
	local function hoop(at: Vector3 | CFrame, r0: number, r1: number, color: Color3, t: number)
		FX.Ring(at, r0, r1, color, t, "FX_Ring").Material = Enum.Material.SmoothPlastic
	end
	local function strokes(m: Instance, n: number, color: Color3): { Part }
		local list = {}
		for i = 1, n do list[i] = solid(m, color) end
		return list
	end
	-- a line along f(u), as far as `to`
	local function draw(list: { Part }, f: (number) -> Vector3, w: number, to: number)
		if w < 0.02 or to < 0.01 then
			for _, p in list do p.CFrame = AWAY end
			return
		end
		local a = f(0)
		for i, p in list do
			local b = f(to * i / #list)
			span(p, a, b, w, 0.1)
			a = b
		end
	end
	local function ringPath(at: Vector3, r: number, turn: number): (number) -> Vector3
		return function(u) return at + V(math.cos(u * TAU + turn) * r, 0, math.sin(u * TAU + turn) * r) end
	end
	local function his(tint: string, fn: any, shared: any): any
		return function(at, c, d)
			if c:ToHex() == tint then fn(at, c, d) else shared(at, c, d) end
		end
	end

	-- a medical cross lying flat in cf
	local function plus(m: Instance, color: Color3): (CFrame, number, number) -> ()
		local a, b = solid(m, color), solid(m, color)
		return function(cf: CFrame, size: number, w: number)
			if size < 0.05 then
				a.CFrame, b.CFrame = AWAY, AWAY
				return
			end
			a.Size, b.Size = V(size, 0.16, w), V(w, 0.18, size)
			a.CFrame, b.CFrame = cf, cf
		end
	end

	kinds.warp = his("b9a6f0", function(at, _, d) -- Q: the ball he saves leaves in one straight streak, up to the boss
		if SkillShow.Active then
			return
		end
		local a, b = up(at, 0.5), up(d.To or at, 0.5)
		hoop(a, 6, 1, GRID, 0.24)
		hoop(a + V(0, 0.15, 0), 1, 8, MINT, 0.38)
		FX.Puffs(a, 4, 4, 0.8, DUST, 0.35, 1)
		if (b - a).Magnitude > 2 then
			hoop(b, 7, 1.5, GRID, 0.28)
			hoop(b + V(0, 0.15, 0), 1, 8.5, DEEP, 0.4)
			FX.Burst(b + V(0, 1.6, 0), "spark", 12, WHITE, ZONE, 30, 1.1, 0.34)
			local body, core, heal = group(0.6, ZONE, 0.1, INKY), group(0.6, WHITE, 0), group(0.6, MINT, 0.1, INKY)
			local outer, inner = strokes(body, 14, ZONE), strokes(core, 14, WHITE)
			local crosses = {}
			for i = 1, 4 do crosses[i] = plus(heal, MINT) end
			play(0.5, function(_, t)
				local head, tail = math.min(1, t / 0.08), math.clamp((t - 0.1) / 0.24, 0, 1) ^ 2
				for j, list in { outer, inner } do
					for i, p in list do
						local u0, u1 = tail + (head - tail) * (i - 1) / 14, tail + (head - tail) * i / 14
						local w = 2.4 * (i / 14) ^ 0.7 * (i == 14 and 0.55 or 1) * (1 - 0.6 * tail) * (j == 1 and 1 or 0.42)
						if head - tail < 0.02 then
							p.CFrame = AWAY
						else
							span(p, a:Lerp(b, u0) + V(0, 1.6 + j * 0.14, 0), a:Lerp(b, u1) + V(0, 1.6 + j * 0.14, 0), w, 0.3)
						end
					end
				end
				for i, q in crosses do -- what heals stays behind where it left
					local k, w = math.clamp(t / 0.5, 0, 1), i * TAU / 4 + 0.6
					q(CFrame.new(a + V(math.cos(w) * (2 + 3.5 * k), 1 + 3 * k, math.sin(w) * (2 + 3.5 * k))), 1.9 * math.sin(k * math.pi), 0.6)
				end
			end)
		end
		FX.Sound("pop", 1.3, 1)
		FX.Sound("zap", 1.7, 0.7)
		FX.Shake(0.6)
	end, kinds.warp)

	local rooms = 0
	local RINGS = { 0.3, 0.52, 0.92 }
	local HIGHER = { 0.44, 0.86, 1.2 } -- the level rings on the wall of the dome, as angles
	local TALL = 1.4
	function kinds.piercezone(at, _, d) -- E and R: his theatre stands round the boss for as long as it works
		local r, dur = d.Radius or 16, d.Duration or 6
		rooms += 1
		local mine = rooms
		local c = up(at, 0)
		-- see-through skin and floor, pale lines, and the seals: mint is what heals
		local m, lit, heal, lilac = group(dur + 0.5, nil, nil, GRID), group(dur + 0.5, GRID, 0.1), group(dur + 0.5, MINT, 0.08, INKY), group(dur + 0.5, ZONE, 0.1, INKY)
		local skin, plan = solid(m, ZONE, 0.86), solid(m, DEEP, 0.76)
		local round = Instance.new("SpecialMesh")
		round.MeshType, round.Parent = Enum.MeshType.Sphere, skin
		plan.Shape = Enum.PartType.Cylinder
		local rim, lines, wall = strokes(lit, 44, GRID), {}, {}
		for i = 1, #RINGS do lines[i] = strokes(lit, 32, i == 2 and GRID or ZONE) end
		for i = 1, #HIGHER do wall[i] = strokes(lit, 32, GRID) end
		local beatRing = strokes(heal, 36, MINT)
		local ticks, seals, badges = {}, {}, {}
		for i = 1, 12 do ticks[i] = strokes(lit, 1, GRID) end
		for i = 1, 8 do seals[i] = plus(i % 2 == 0 and lilac or heal, i % 2 == 0 and ZONE or MINT) end
		for i = 1, 6 do badges[i] = plus(i % 2 == 0 and lilac or heal, i % 2 == 0 and ZONE or MINT) end
		play(dur, function(_, t)
			local on = not SkillShow.Active and mine == rooms
			for _, q in { m, lit, heal, lilac } do
				q.Parent = on and FX.Folder or nil -- never in the picture of somebody's cutscene
			end
			if not on then
				return
			end
			local shut = math.clamp((t - dur + 0.35) / 0.35, 0, 1)
			local s = r * (1 - shut * shut)
			local z = s / 16
			-- a heart: two beats, then rest
			local b = (t * 1.35) % 1
			local beat = math.max(0, 1 - b * 6, 0.7 * (1 - math.abs(b - 0.26) * 9))
			skin.Size, skin.CFrame = V(s * 2, s * 2 * TALL, s * 2), CFrame.new(c)
			plan.Size, plan.CFrame = V(0.06, s * 2, s * 2), CFrame.new(c + V(0, 0.12, 0)) * A(0, 0, math.pi / 2)
			draw(rim, ringPath(c + V(0, 0.25, 0), s, 0), 0.46 + 0.14 * beat, 1)
			for i, q in lines do
				draw(q, ringPath(c + V(0, 0.2, 0), s * RINGS[i], t * (i % 2 == 0 and -0.6 or 0.6)), i == 3 and 0.24 or 0.16, 1)
			end
			for i, q in wall do
				draw(q, ringPath(c + V(0, math.sin(HIGHER[i]) * s * TALL, 0), s * math.cos(HIGHER[i]), 0), 0.17, 1)
			end
			draw(beatRing, ringPath(c + V(0, 0.3, 0), s * (0.1 + 0.9 * (1 - (1 - b) ^ 2)), 0), 0.6 * z * (1 - b), 1)
			for i, q in ticks do
				local w = t * 0.7 + i * TAU / 12
				local dir = V(math.cos(w), 0, math.sin(w))
				draw(q, function(u) return c + V(0, 0.27, 0) + dir * s * (0.95 + u * (i % 3 == 0 and 0.13 or 0.07)) end, i % 3 == 0 and 0.42 or 0.24, 1)
			end
			for i, q in seals do
				local w = t * 0.7 + (i + 0.5) * TAU / 8
				q(CFrame.new(c + V(math.cos(w) * s * 0.79, 0.36, math.sin(w) * s * 0.79)) * A(0, -w, 0), (i % 2 == 0 and 1.6 or 2.5) * z * (1 + 0.3 * beat), (i % 2 == 0 and 0.5 or 0.8) * z)
			end
			for i, q in badges do
				local w, high = i * TAU / 6 - t * 0.55, 0.5
				local dir = V(math.cos(w) * math.cos(high), math.sin(high) * TALL, math.sin(w) * math.cos(high))
				local o = c + dir * s * 1.01
				q(CFrame.lookAt(o, o + V(dir.X, dir.Y / TALL / TALL, dir.Z)) * A(math.pi / 2, 0, 0), 2.3 * z * (1 + 0.3 * beat), 0.7 * z)
			end
		end, function()
			for _, q in { m, lit, heal, lilac } do
				q:Destroy()
			end
		end)
		if not SkillShow.Active then
			hoop(c + V(0, 0.4, 0), 1, r, GRID, 0.4)
			hoop(c + V(0, 0.55, 0), 1, r * 0.8, MINT, 0.45)
			FX.Sound("void", 1.35, 0.9, 0.45)
		end
	end

	-- R: three great cuts across the street, the last one paler and level
	local shared = kinds.cut
	local function dissect(at, _, d)
		if SkillShow.Active then
			return
		end
		local a, b = up(at, 3), up(d.To, 3)
		local w = d.Width or 6
		local bow = V((b - a).Z, 0, -(b - a).X)
		bow = (bow.Magnitude > 0.01 and bow.Unit or Vector3.zero) * math.min(6, (b - a).Magnitude * 0.12)
		if bow.Z > 0 then bow = -bow end -- always bowed towards the boss
		local body, core = group(0.55, ZONE, 0.1, INKY), group(0.55, WHITE, 0)
		local outer, inside = strokes(body, 22, ZONE), strokes(core, 22, SILVER)
		local function f(u: number): Vector3
			return a:Lerp(b, u) + bow * math.sin(u * math.pi)
		end
		play(0.46, function(_, t)
			local head, thin = math.min(1, t / 0.07), (1 - math.clamp((t - 0.08) / 0.36, 0, 1)) ^ 1.6
			for j, list in { outer, inside } do
				for i, p in list do
					local wide = w * 0.5 * math.sin((i - 0.5) / 22 * math.pi) ^ 0.8 * thin * (j == 1 and 1 or 0.48)
					if i / 22 > head or wide < 0.03 then
						p.CFrame = AWAY
					else
						span(p, f((i - 1) / 22) + V(0, j * 0.14, 0), f(i / 22) + V(0, j * 0.14, 0), wide, 0.16)
					end
				end
			end
		end)
		for i = 1, 3 do
			FX.Burst(f(i / 4), "spark", 6, WHITE, ZONE, 24, 1, 0.3)
		end
		FX.Sound("slash", 0.9, 1.1)
		FX.Shake(0.9)
	end
	kinds.cut = his("9f88e6", dissect, his("c9baf5", dissect, shared))
end

-- The Spectacles Polearm Fighter in play: white strokes with a black border and spinning steel. No Neon anywhere.
-- The shared kinds are only hers in her own colours, and during a cutscene the scene draws the real ones.
do
	local SPARK, EDGE, SPINE, BLACK, DUST = Color3.fromHex("C8D0C0"), Color3.fromHex("E6E6EA"), Color3.fromHex("22242C"), Color3.fromHex("141418"), Color3.fromHex("D9DADF")
	local AWAY = CFrame.new(0, -120, 0)
	local TAU = math.pi * 2
	local function group(life: number, paint: Color3?, fill: number?): Model
		local m = Instance.new("Model")
		m.Name, m.Parent = "PolearmFX", FX.Folder
		local hl = Instance.new("Highlight")
		hl.FillColor, hl.FillTransparency, hl.OutlineColor, hl.OutlineTransparency, hl.DepthMode, hl.Parent = paint or WHITE, fill or 1, BLACK, 0, Enum.HighlightDepthMode.Occluded, m
		task.delay(life, m.Destroy, m)
		return m
	end
	local function solid(m: Instance, color: Color3): Part
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color, p.CFrame, p.Parent = Enum.Material.SmoothPlastic, color, AWAY, m
		return p
	end
	local function hoop(at: Vector3, r0: number, r1: number, color: Color3, t: number)
		FX.Ring(at, r0, r1, color, t, "FX_Ring").Material = Enum.Material.SmoothPlastic
	end
	-- strokes along f(u): the head runs out in the first third, then they thin away
	local function strokes(t: number, n: number, list: { { f: (number) -> Vector3, w: number } })
		local white, ink = group(t + 0.1, WHITE, 0.04), group(t + 0.1, BLACK, 0)
		local rows = {}
		for j in list do
			rows[j] = {}
			for i = 1, n do rows[j][i] = { solid(white, WHITE), solid(ink, BLACK) } end
		end
		play(t, function(k)
			local head, thin = math.min(1, k * 3.5), 1 - math.max(0, k - 0.3) / 0.7
			for j, s in list do
				local a = s.f(0)
				for i, r in rows[j] do
					local b = s.f(head * i / n)
					local w = s.w * math.sin(math.pi * ((i - 0.5) / n) ^ 1.5) * thin * thin
					if w < 0.04 then
						r[1].CFrame, r[2].CFrame = AWAY, AWAY
					else
						span(r[1], a, b, w, 0.16)
						span(r[2], a - V(0, 0.05, 0), b - V(0, 0.05, 0), w * 1.16 + 0.24, 0.08)
					end
					a = b
				end
			end
		end)
	end
	local function hers(tint: string, fn: any, shared: any): any
		return function(at, c, d)
			if c:ToHex() ~= tint then
				shared(at, c, d)
			elseif not SkillShow.Active then
				fn(at, c, d)
			end
		end
	end

	kinds.boom = hers("c8d0c0", function(at, _, d) -- Q: the staff comes down
		local r = d.Radius or 5
		hoop(up(at, 0.4), 1, r * 1.3, WHITE, 0.28)
		hoop(up(at, 0.3), 1, r * 1.6, BLACK, 0.34)
		FX.Burst(up(at, 1.5), "spark", 12, WHITE, SPARK, 34, 1, 0.35)
		FX.Puffs(up(at, 0.6), 5, r * 0.8, 1, DUST, 0.4, 1)
		FX.Sound("punch", 0.9, 0.9)
		FX.Sound("steel", 1.1, 0.8)
		FX.Shake(0.7)
	end, kinds.boom)
	kinds.gale = hers("c8d0c0", function(at, _, d) -- Q: crescents running at the thickest cluster
		local a, b = up(at, 1), up(d.To or at, 1)
		local way = b - a
		if way.Magnitude < 1 then
			return
		end
		local dir, len = way.Unit, way.Magnitude
		local side = V(-dir.Z, 0, dir.X)
		local w = (d.Width or 3.5) * 1.6
		local list = {}
		for i = 1, 3 do
			local far, half = len * (0.3 + i * 0.22), w * (0.6 + i * 0.25)
			list[i] = { w = 1.6 + i * 0.4, f = function(u: number): Vector3
				local t = (u - 0.5) * 2.4
				return a + dir * (far + math.cos(t) * half * 0.8) + side * math.sin(t) * half
			end }
		end
		for s = -1, 1, 2 do
			table.insert(list, { w = 1, f = function(u: number): Vector3 return a + dir * len * (0.08 + 0.85 * u) + side * s * w * 0.35 end })
		end
		strokes(0.5, 14, list)
		FX.Sound("swing", 0.8, 1.2)
		FX.Shake(0.9)
	end, kinds.gale)
	kinds.cut = hers("e6e6ea", function(at, _, d) -- E: kerb to kerb
		local a, b = up(at, 2.6), up(d.To, 2.6)
		strokes(0.45, 30, {
			{ w = (d.Width or 3.2) * 1.8, f = function(u) return b:Lerp(a, u) + V(0, 0, -2 * math.sin(u * math.pi)) end },
			{ w = 0.9, f = function(u) return b:Lerp(a, 0.08 + 0.84 * u) + V(0, 0, 2.4) end },
		})
		FX.Sound("cleave", 0.9, 1)
		FX.Sound("steel", 0.9, 0.7)
		FX.Shake(0.9)
	end, kinds.cut)
	kinds.ring = hers("a8746a", function(at, _, d) -- R: blades fly off where the wheel starts and where it glances off a kerb
		local r = d.Radius or 3.5
		local t = 0.22 + r * 0.02
		local n = r > 6 and 8 or 5
		local m = group(t + 0.1)
		local list = {}
		for i = 1, n do list[i] = { solid(m, EDGE), solid(m, WHITE), solid(m, SPINE) } end
		play(t, function(k, e)
			local out2, s = 1 - (1 - k) ^ 3, (1 - k * k) * (r > 6 and 1.1 or 0.8)
			for i, q in list do
				local cf = CFrame.new(up(at, 1.8)) * A(0, e * 16 + i / n * TAU, 0) * CFrame.new(r * (0.35 + 0.65 * out2), 0, 0) * A(0, 0.3, 0)
				q[1].Size, q[1].CFrame = V(0.8, 0.14, 2.2) * s, cf
				q[2].Size, q[2].CFrame = V(0.24, 0.17, 2.4) * s, cf * CFrame.new(0.42 * s, 0, 0)
				q[3].Size, q[3].CFrame = V(0.2, 0.22, 1.9) * s, cf * CFrame.new(-0.36 * s, 0, 0)
			end
		end)
		hoop(up(at, 0.4), 0.8, r, WHITE, t)
		FX.Burst(up(at, 1.6), "spark", 8, WHITE, SPARK, 28, 0.8, 0.28)
		FX.Sound("steel", 1.5 + rng:NextNumber(0, 0.4), 0.7)
		FX.Shake(r > 6 and 0.6 or 0.3)
	end, kinds.ring)
end

------------------------------------------------------------------ Curse Wardens: the Haunted Ring Swordsman
do
	local P = require(script.Parent:WaitForChild("HauntedProps"))
	local AWAY, TAU = P.AWAY, math.pi * 2
	local DOMAIN_SCENES: { [string]: boolean } = { SwordDomain = true, MimicCopy = true } -- his own pictures show the domain
	local function ease(k: number): number
		k = math.clamp(k, 0, 1)
		return 1 - (1 - k) ^ 3
	end

	-- Areas on the road: only the newest is drawn in full, the ones under it fade to 30%
	type Area = { list: { Instance }, was: { [Instance]: any } }
	local areas: { Area } = {}
	local function paintAreas()
		for i, a in areas do
			local k = i < #areas and 0.3 or 1
			for _, top in a.list do
				local all = top:GetDescendants()
				table.insert(all, top)
				for _, q: any in all do
					if q:IsA("BasePart") then
						q.LocalTransparencyModifier = 1 - k
					elseif q:IsA("Highlight") then
						a.was[q] = a.was[q] or { q.FillTransparency, q.OutlineTransparency }
						q.FillTransparency, q.OutlineTransparency = 1 - (1 - a.was[q][1]) * k, 1 - (1 - a.was[q][2]) * k
					elseif q:IsA("TextLabel") then
						q.TextTransparency = 1 - k
					end
				end
			end
		end
	end
	local function dropArea(a: Area)
		local i = table.find(areas, a)
		if i then
			table.remove(areas, i)
			paintAreas()
		end
	end
	local function newestArea(a: Area)
		local i = table.find(areas, a)
		if i then
			table.remove(areas, i)
		end
		table.insert(areas, a)
		paintAreas()
	end
	local function born(fn: () -> ()): { Instance } -- what fn puts on the stage
		local before: { [Instance]: boolean } = {}
		for _, q in FX.Folder:GetChildren() do before[q] = true end
		fn()
		local list = {}
		for _, q in FX.Folder:GetChildren() do
			if not before[q] then table.insert(list, q) end
		end
		return list
	end

	local copyGui = Instance.new("ScreenGui")
	copyGui.Name, copyGui.IgnoreGuiInset, copyGui.ResetOnSpawn, copyGui.DisplayOrder = "CopyBanners", true, false, 6
	copyGui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local lastBanner: Frame? = nil
	-- Q: a cursed ring closes round the ball, a glint, and the name of what is being copied
	local function copying(): boolean
		return SkillShow.Active and SkillShow.Skill ~= "MimicCopy"
	end
	function kinds.copycast(at, _, d)
		local quick = d.Sword == true
		local close = SkillShow.Active -- his own close shot: the ring stays in front of the lens, not round it
		local life = quick and 0.8 or 1.25
		local c = up(at, 2.6)
		local m = P.Group("CopyRings", P.CURSE, 0.55, P.LILAC)
		local rims = { P.Torus(m, 30, P.INK), P.Torus(m, 30, P.CURSE), P.Torus(m, 24, P.NIGHT) }
		local shut = quick and 0.18 or 0.35
		play(shut + 0.14, function(_, t)
			if copying() then -- the copied scene has begun: its picture is its own
				for _, q in rims do q() end
				return
			end
			local k = ease(t / shut)
			local gone = math.clamp((t - shut) / 0.14, 0, 1)
			local r = (close and 5.6 - 2.4 * k or 9.5 - 5.6 * k) + 5 * gone
			local w = 1 - gone
			if close then -- thin, one round the waist and one over the head: the face stays clear
				rims[1](CFrame.new(c - V(0, 2.1, 0)) * A(0.05, t * 9, 0), r, 0.3 * w)
				rims[2](CFrame.new(c + V(0, 3.4 - 0.5 * k, 0)) * A(-0.08, t * -12, 0.06), r * 0.8, 0.24 * w)
				return
			end
			rims[1](CFrame.new(c) * A(0.16, t * 9, 0), r, 1.05 * w)
			rims[2](CFrame.new(c + V(0, 0.5, 0)) * A(-0.14, t * -12, 0.1), r * 0.88, 0.5 * w)
			rims[3](CFrame.new(c) * A(0.5 + t * 3, 0, 0.5), r * 0.72, 0.42 * w)
		end, function()
			m:Destroy()
		end)
		P.Glint(c + V(2.2, 1.8, 0), quick and 3 or 4.6, 0.36)
		P.Hoop(up(at, 0.5), 7, 1.5, P.CURSE, shut + 0.1)

		-- on the screen, not in the world: in a close shot it would hang outside the picture
		local card = Instance.new("Frame")
		card.Name, card.AnchorPoint, card.Size = "CopyBanner", Vector2.new(0.5, 1), UDim2.fromOffset(60, 56)
		card.BackgroundColor3, card.BackgroundTransparency, card.BorderSizePixel, card.ClipsDescendants, card.Parent = P.INK, 0.1, 0, true, copyGui
		if lastBanner then lastBanner:Destroy() end
		lastBanner = card
		local edge = Instance.new("UIStroke")
		edge.Color, edge.Thickness, edge.Parent = P.LILAC, 2, card
		local round = Instance.new("UICorner")
		round.CornerRadius, round.Parent = UDim.new(0, 6), card
		local function word(text: string, y: number, h: number, color: Color3)
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency, l.Text, l.TextColor3, l.TextScaled = 1, text, color, true
			l.Position, l.Size, l.FontFace = UDim2.fromScale(0.04, y), UDim2.fromScale(0.92, h), Font.new("rbxasset://fonts/families/NotoSansJP.json", Enum.FontWeight.Bold)
			l.Parent = card
		end
		word("模倣・" .. tostring(d.Kanji or ""), 0.06, 0.5, WHITE)
		word(tostring(d.Name or ""), 0.58, 0.36, d.SkillColor or P.ICE)
		FX.Tween(card, 0.12, { Size = UDim2.fromOffset(280, 56) }, "Back")
		play(life, function(_, t)
			local cam = Workspace.CurrentCamera :: Camera
			local at2 = cam:WorldToViewportPoint(c + V(0, 4, 0))
			local see = cam.ViewportSize
			card.Position = copying() and UDim2.new(0.5, 0, 0.2, 0) or UDim2.fromOffset(math.clamp(at2.X, 160, math.max(160, see.X - 160)), math.clamp(at2.Y - 34, see.Y * 0.2, see.Y * 0.7))
			local left = math.clamp((life - t) / 0.14, 0, 1)
			if left < 1 then card.Size = UDim2.fromOffset(280, 56 * left) end
		end, function()
			card:Destroy()
		end)
		FX.Sound("void", quick and 1.9 or 1.5, 0.8, 0.35)
		FX.Sound("tick", 1.8, 0.9)
	end

	-- E: the domain. The server owns the swords; this only draws what it is told
	local WARDS = { "憑", "霊", "剣", "封", "呪", "写", "守", "環" }
	local domain: any = nil
	local function closeDomain(dm: any)
		if dm.closing then
			return
		end
		dm.closing = os.clock()
		if domain == dm then domain = nil end
	end
	local SWORD, SWORD_OUT = 2.6, 2.0 -- size, and how much of the blade's 2.65 stands clear of the street
	local function addSwords(dm: any, list: { any })
		for i, s in list do
			local m, ground = Instance.new("Model"), Instance.new("Model")
			m.Name, ground.Name, m.Parent, ground.Parent = "DomainSword", "Cracks", dm.model, m
			local g = P.Group("Blade", P.ICE, 0.6, P.INK)
			g.Parent = m
			-- stuck in the street, each a little out of true
			local lean = CFrame.Angles(0, rng:NextNumber(0, TAU), 0) * A(math.rad(rng:NextNumber(5, 12)), 0, 0) * A(0, rng:NextNumber(0, TAU), 0)
			dm.swords[s.Id] = { at = up(s.At, 0), model = m, ground = ground, draw = P.Sword(g), rim = P.Torus(ground, 18, P.LILAC), from = os.clock() + (i - 1) * 0.05, lean = lean }
		end
	end
	local function openDomain(at: Vector3, d: any)
		local model = Instance.new("Model")
		model.Name, model.Parent = "SwordDomain", FX.Folder
		local plane, lines = P.Group("DomainFloor", nil, 1), P.Group("DomainLines", P.LILAC, 0.25)
		plane.Parent, lines.Parent = model, model
		local dm: any = { model = model, swords = {}, born = os.clock(), left = (d.Duration or 20) + 1, practice = CameraRig.Preview }
		domain = dm
		dm.area = { list = { plane, lines }, was = {} }
		local c, r = up(at, 0), d.Radius or 28
		local disc = P.Solid(plane, "tube", P.NIGHT, 0.5)
		local outer, inner, heart = P.Torus(lines, 60, P.LILAC), P.Torus(lines, 60, P.CURSE), P.Torus(lines, 32, P.CURSE)
		local star, spokes, wards = {}, {}, {}
		for i = 1, 8 do star[i], spokes[i] = P.Solid(lines, "box", P.CURSE), P.Solid(lines, "box", P.LILAC) end
		for i, kanji in WARDS do
			local paper, band = P.Solid(plane, "box", P.PALE), P.Solid(plane, "box", P.CURSE)
			paper.Size, band.Size = V(2.7, 0.1, 4.2), V(3.1, 0.08, 4.6)
			local sg = Instance.new("SurfaceGui")
			sg.Face, sg.LightInfluence, sg.CanvasSize, sg.Parent = Enum.NormalId.Top, 0, Vector2.new(135, 210), paper
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency, l.Size, l.Text, l.TextScaled, l.TextColor3 = 1, UDim2.fromScale(1, 1), kanji, true, P.INK
			l.FontFace, l.Parent = Font.new("rbxasset://fonts/families/NotoSansJP.json", Enum.FontWeight.Bold), sg
			wards[i] = { paper = paper, band = band }
		end
		addSwords(dm, d.Swords or {})
		newestArea(dm.area)

		local shown = -1
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function(dt)
			local now = os.clock()
			local t = now - dm.born
			local mayShow = not SkillShow.Active or DOMAIN_SCENES[SkillShow.Skill or ""] == true
			model.Parent = mayShow and FX.Folder or nil
			if not SkillShow.Active then -- the server's clock stands still in a scene; it says "close" itself, this is the safety net
				dm.left -= dt
				if dm.left <= 0 or dm.practice ~= CameraRig.Preview then closeDomain(dm) end -- or the practice street was opened or shut
			end
			local shut = dm.closing and math.clamp((now - dm.closing) / 0.4, 0, 1) or 0
			if shut >= 1 then
				conn:Disconnect()
				dropArea(dm.area)
				model:Destroy()
				return
			end
			if not mayShow then
				return
			end
			local lens = CameraRig.Override -- in a close shot nothing hangs right in front of the lens
			local function near(q: Vector3): boolean
				return lens ~= nil and (lens.Position - q).Magnitude < 17
			end
			local size = r * ease(t / 0.45) * (1 - shut * shut)
			if math.abs(size - shown) > 0.01 then
				shown = size
				disc.Size, disc.CFrame = V(0.05, size * 2, size * 2), CFrame.new(c + V(0, 0.08, 0)) * A(0, 0, math.pi / 2)
				outer(CFrame.new(c + V(0, 0.2, 0)), size, 0.5)
				inner(CFrame.new(c + V(0, 0.18, 0)), size * 0.93, 0.2)
				heart(CFrame.new(c + V(0, 0.18, 0)), size * 0.36, 0.26)
			end
			for i = 1, 8 do
				local a = i / 8 * TAU + t * 0.12
				local b = a + TAU * 3 / 8
				local function rim(q: number, k: number): Vector3 return c + V(math.cos(q) * size * k, 0.19, math.sin(q) * size * k) end
				span(star[i], rim(a, 0.93), rim(b, 0.93), 0.2, 0.08)
				span(spokes[i], rim(a, 0.93), rim(a, 1.05), 0.6, 0.14)
				local o = a + TAU / 16
				local cf = CFrame.new(c + V(math.cos(o) * size * 0.84, 3 + math.sin(t * 2 + i) * 0.6, math.sin(o) * size * 0.84)) * A(0.35, math.sin(t * 1.3 + i) * 0.18, math.sin(t * 1.7 + i * 2) * 0.12)
				local shy = near(cf.Position)
				wards[i].paper.CFrame, wards[i].band.CFrame = shy and AWAY or cf, shy and AWAY or cf * CFrame.new(0, -0.06, 0)
			end
			for _, s in dm.swords do
				local since = now - s.from
				local k = math.clamp(since / 0.24, 0, 1)
				local hide = near(s.at)
				if since < 1 or shut > 0 or hide ~= s.hidden then -- once it is stuck it does not move again
					s.hidden = hide
					local size = SWORD * (1 - shut * shut)
					local shiver = k >= 1 and math.sin(since * 60) * 0.09 * math.exp(-(since - 0.24) * 7) or 0
					local tip = CFrame.new(s.at) * s.lean * A(shiver - math.pi / 2, 0, 0) -- -Z is the point: straight down
					s.draw(k > 0 and not hide and tip * CFrame.new(0, 0, SWORD_OUT * size + 30 * (1 - k * k)) or nil, size)
					s.rim(k >= 1 and not hide and CFrame.new(s.at + V(0, 0.22, 0)) or nil, 2 * ease((since - 0.24) / 0.2) * (1 - shut), 0.16)
				end
				if k >= 1 and not s.down then
					s.down = true
					P.Cracks(s.ground, s.at, 2.3)
					P.Hoop(s.at + V(0, 0.4, 0), 0.8, 4.6, P.ICE, 0.3)
					FX.Puffs(s.at + V(0, 0.5, 0), 3, 2.6, 0.7, Color3.fromHex("8C86A6"), 0.35, 1)
					FX.Sound("steel", 1.3 + rng:NextNumber(0, 0.4), 0.35)
				end
				if shut > 0.5 then s.ground.Parent = nil end
			end
		end)
		P.Hoop(c + V(0, 0.4, 0), 2, r, P.LILAC, 0.5)
		FX.Sound("void", 0.75, 1.1, 0.6)
		FX.Shake(0.8)
	end
	function kinds.sworddomain(at, _, d)
		if d.Op == "close" then
			if domain then closeDomain(domain) end
		elseif d.Op == "refresh" and domain then -- the same domain, wound up again
			domain.left = (d.Duration or 20) + 1
			addSwords(domain, d.Swords or {})
			newestArea(domain.area)
			P.Hoop(up(at, 0.4), 26, 4, P.LILAC, 0.4)
			P.Hoop(up(at, 0.5), 2, d.Radius or 28, P.ICE, 0.45)
			FX.Sound("void", 1.1, 0.9, 0.4)
		else
			if domain then closeDomain(domain) end
			openDomain(at, d)
		end
	end
	;(Remotes.GameStateUpdate :: RemoteEvent).OnClientEvent:Connect(function(p: any)
		if domain and not domain.practice and type(p) == "table" and p.State and p.State ~= "Playing" then
			closeDomain(domain)
		end
	end)
	function kinds.swordbreak(at, _, d)
		local s = domain and domain.swords[d.Id]
		if s then
			s.model:Destroy()
			domain.swords[d.Id] = nil
		end
		if SkillShow.Active then
			return
		end
		local c = up(at, 2.4)
		if d.Full then -- three are waiting already: only a sparkle
			P.Glint(c, 3, 0.35)
			FX.Sound("tick", 2.2, 0.7)
			return
		end
		local m = P.Group("SwordShards", P.ICE, 0.25, P.CURSE)
		local bits = {}
		for i = 1, 8 do
			local a = i / 8 * TAU + rng:NextNumber(-0.3, 0.3)
			bits[i] = { q = P.Solid(m, "spike", i % 3 == 0 and P.LILAC or P.ICE), v = V(math.cos(a) * 15, rng:NextNumber(5, 13), math.sin(a) * 15), s = rng:NextNumber(0.7, 1.2) }
		end
		play(0.42, function(k, t)
			for i, b in bits do
				b.q.Size = V(0.5, 1.9, 0.5) * b.s * math.max(0.03, 1 - k * k)
				b.q.CFrame = CFrame.new(c + b.v * t - V(0, 32 * t * t, 0)) * A(t * 14 + i, i, t * 9)
			end
		end, function()
			m:Destroy()
		end)
		P.Glint(c, 3.6, 0.3)
		P.Hoop(up(at, 0.5), 1, 5.5, P.LILAC, 0.32)
		FX.Sound("steel", 1.7, 0.9)
		FX.Sound("ice", 1.5, 0.7)
		FX.Shake(0.35)
	end

	-- R: his cutscene draws the beam; without one (a team cast, somebody else's picture) it is drawn here
	function kinds.cursebeam(at, _, d)
		if SkillShow.Active then
			return
		end
		local beam = P.Beam()
		local a, b = up(at, 6), up(d.To, 8)
		play(0.8, function(k, t)
			beam.Draw(a, b, ease(t / 0.08) * (1 - math.clamp((k - 0.6) / 0.4, 0, 1) ^ 2), t)
		end, function()
			beam.Destroy()
		end)
		FX.Sound("energyBlast", 0.7, 1.3)
		FX.Shake(2.4)
	end
	local spirits: { [number]: any } = {}
	function kinds.guardian(at, _, d) -- the spirit stays beside the boss and looks down the arena
		local id, dur = d.UserId or 0, d.Duration or 4.3
		if spirits[id] then spirits[id].ends = 0 end
		local me: any = { spirit = P.Spirit(), root = CFrame.new(up(at, 0)) * A(0, math.pi, 0), scale = 0.95, practice = CameraRig.Preview, ends = nil, hit = nil }
		spirits[id] = me
		local t, last = 0, os.clock()
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function()
			local now = os.clock()
			local dt = now - last
			last = now
			me.spirit.Model.Parent = not SkillShow.Active and FX.Folder or nil
			if SkillShow.Active then
				return
			end
			t += dt
			local over = me.ends == 0 or t >= dur
			if t >= dur + 0.4 or me.ends == 0 or me.practice ~= CameraRig.Preview then
				conn:Disconnect()
				me.spirit.Destroy()
				if spirits[id] == me then spirits[id] = nil end
				return
			end
			local rise = ease(t / 0.35) * (over and 1 - ease((t - dur) / 0.4) or 1)
			local pose: any = { rise = rise, jaw = 0.25, lean = 0.2 }
			if me.hit then
				local s = (now - me.hit.t) / 0.5 -- 0.24 up to the blow, then back
				if s < 1 then
					local target = me.root:PointToObjectSpace(me.hit.at) / me.scale
					local right = target.X >= 0
					local rest = V(right and 5.2 or -5.2, 5.4, -3.2)
					local over2 = rest + V(0, 9, 1)
					local p = s < 0.2 and rest:Lerp(over2, ease(s / 0.2)) or s < 0.4 and over2:Lerp(target, ((s - 0.2) / 0.2) ^ 2) or target:Lerp(rest, ease((s - 0.5) / 0.5))
					if right then pose.handR = p else pose.handL = p end
					pose.jaw, pose.spread, pose.lean = 0.9, 1, 0.2 + 0.25 * math.sin(math.clamp(s, 0, 1) * math.pi)
				end
			end
			me.spirit.Draw(me.root, me.scale, t, pose)
		end)
		P.Hoop(up(at, 0.4), 1, 11, P.CURSE, 0.5)
		FX.Puffs(up(at, 0.6), 6, 7, 1.8, Color3.fromHex("4A3A66"), 0.5, 2)
		FX.Sound("void", 0.75, 1, 0.5)
	end
	function kinds.guardslap(at, _, d)
		local me = spirits[d.UserId or 0]
		if me then me.hit = { at = up(at, 1.6), t = os.clock() - 0.12 } end
		task.delay(0.08, function()
			P.Hoop(up(at, 0.6), 1, 7, P.LILAC, 0.3)
			P.Hoop(up(at, 0.8), 0.6, 4.2, WHITE, 0.24)
			P.Glint(up(at, 3), 3.4, 0.26)
			FX.Puffs(up(at, 0.8), 5, 5, 1.2, Color3.fromHex("8C7FB0"), 0.4, 1.6)
			FX.Sound("punch", 0.7, 1)
			FX.Shake(0.8)
		end)
	end

	-- other heroes' areas that stay on the road take their place in the order
	local piercezone = kinds.piercezone
	function kinds.piercezone(at, color, d)
		local a: Area = { list = born(function() piercezone(at, color, d) end), was = {} }
		if #a.list == 0 then
			return
		end
		newestArea(a)
		task.delay((d.Duration or 6) + 0.05, dropArea, a)
	end

	-- a copied technique wears a breath of the curse
	local function cursed(q: Color3): Color3
		local _, _, v = q:ToHSV()
		return q:Lerp(v > 0.6 and P.ICE or P.CURSE, 0.3)
	end
	for kind, fn in table.clone(kinds) do
		kinds[kind] = function(at, color, d)
			if not d or not d.Mimic then
				fn(at, color, d)
				return
			end
			for _, top in born(function() fn(at, color, d) end) do
				local all = top:GetDescendants()
				table.insert(all, top)
				for _, q: any in all do
					if q:IsA("BasePart") and not (q:IsA("MeshPart") and q.TextureID ~= "") then
						q.Color = cursed(q.Color)
					elseif q:IsA("Highlight") then
						q.OutlineColor = q.OutlineColor:Lerp(P.CURSE, 0.35)
					end
				end
			end
		end
	end
end

-- What a hero pair's fusion leaves on the street (server: FusionSpecials). Painted with an ink edge, no Neon anywhere.
do
	local EDGE, BLACK = Color3.fromHex("140A1E"), Color3.fromHex("0B0712")
	local FLAME, HOOP = (Kit:WaitForChild("FX_Flame") :: BasePart).Size, (Kit:WaitForChild("FX_Ring") :: BasePart).Size
	local PAINT = Enum.Material.SmoothPlastic
	local function mesh(bag: { BasePart }, name: string, color: Color3, tr: number): BasePart
		local p = FX.Mesh(name, CFrame.new(0, -120, 0), 1, color, tr)
		p.Material, p.Name = PAINT, "FusionFX"
		table.insert(bag, p)
		return p
	end
	local function box(bag: { BasePart }, color: Color3, tr: number): Part
		local p = FX.Box(CFrame.new(0, -120, 0), V(1, 1, 1), color, tr)
		p.Material, p.Name = PAINT, "FusionFX"
		table.insert(bag, p)
		return p
	end

	-- The server says twice a second that it is still there. When it stops saying so (time is up, a cutscene holds
	-- the match, the match is over) the picture goes out by itself.
	local HOLD, OUT = 0.95, 0.35
	local seen: { [string]: number } = {}
	local function lasting(id: string, make: ({ BasePart }) -> ((number, number) -> ())) -- draw(strength 0..1, seconds)
		local known = seen[id] ~= nil
		seen[id] = os.clock()
		if known then
			return
		end
		local bag: { BasePart } = {}
		local draw = make(bag)
		local t0 = os.clock()
		local conn: RBXScriptConnection
		conn = RunService.RenderStepped:Connect(function()
			local now = os.clock()
			local gone = math.clamp((now - seen[id] - HOLD) / OUT, 0, 1)
			if gone >= 1 or CameraRig.Preview then
				conn:Disconnect()
				seen[id] = nil
				for _, p in bag do
					p:Destroy()
				end
				return
			end
			draw(math.min(1, (now - t0) / 0.3) * (1 - gone), now - t0)
		end)
	end
	-- a turning hoop on the ground, `r` wide
	local function hoop(p: BasePart, at: Vector3, r: number, turn: number)
		p.Size = HOOP * V(math.max(r, 0.05), 3, math.max(r, 0.05))
		p.CFrame = CFrame.new(at) * A(0, turn, 0)
	end

	function kinds.fusionLane(at, color, d) -- black flames along the way the arrow took
		lasting(d.Id, function(bag)
			local a: Vector3, b: Vector3 = up(at, 0.3), up(d.To, 0.3)
			local mid, len, w = (a + b) / 2, (b - a).Magnitude, d.Width
			local road = box(bag, BLACK, 0.3)
			local rims = { box(bag, color, 0.1), box(bag, color, 0.1) }
			local fires = {}
			for i = 1, 14 do
				local s = i % 2 == 0 and 1 or -1
				fires[i] = {
					at = a:Lerp(b, (i - 0.5) / 14) + V(s * w * rng:NextNumber(0.18, 0.42), 0, 0), h = rng:NextNumber(1.5, 2.6), beat = rng:NextNumber(0, 6),
					heart = mesh(bag, "FX_Flame", color:Lerp(EDGE, 0.25), 0.1), black = mesh(bag, "FX_Flame", BLACK, 0.12),
				}
			end
			return function(k, e)
				road.Size, road.CFrame = V(math.max(0.05, w * k), 0.12, len), CFrame.new(mid)
				for i, rim in rims do
					rim.Size, rim.CFrame = V(0.28, 0.16, len), CFrame.new(mid + V((i * 2 - 3) * w * k / 2, 0.04, 0))
				end
				for _, f in fires do
					local h = math.max(0.03, f.h * k * (1 + 0.18 * math.sin(e * 13 + f.beat)))
					f.black.Size = FLAME * V(0.95 * k + 0.02, h, 0.95 * k + 0.02)
					f.black.CFrame = CFrame.new(f.at + V(0, f.black.Size.Y * 0.48, 0)) * A(0, e * 5 + f.beat, 0)
					f.heart.Size = FLAME * V(0.5 * k + 0.02, h * 0.62, 0.5 * k + 0.02)
					f.heart.CFrame = CFrame.new(f.at + V(0, f.heart.Size.Y * 0.48, 0.75)) * A(0, -e * 6 + f.beat, 0)
				end
			end
		end)
	end

	function kinds.fusionField(at, _, d) -- two domains pushing at each other
		lasting(d.Id, function(bag)
			local c, r = up(at, 0.28), d.Radius
			local VIOLET, RED = Color3.fromHex("7A34D6"), Color3.fromHex("C4202E")
			local floor = box(bag, EDGE, 0.45)
			floor.Shape = Enum.PartType.Cylinder
			local ink, rim = mesh(bag, "FX_Shock", EDGE, 0), mesh(bag, "FX_Shock", Color3.fromHex("E0489A"), 0)
			local rings = { mesh(bag, "FX_Ring", VIOLET, 0.05), mesh(bag, "FX_Ring", RED, 0.05), mesh(bag, "FX_Ring", VIOLET, 0.25), mesh(bag, "FX_Ring", RED, 0.25) }
			return function(k, e)
				floor.Size, floor.CFrame = V(0.1, r * 2 * k + 0.05, r * 2 * k + 0.05), CFrame.new(c) * A(0, 0, math.pi / 2)
				hoop(ink, c + V(0, 0.05, 0), r * k * 1.03, 0)
				hoop(rim, c + V(0, 0.12, 0), r * k * 0.99, e)
				for i, q in rings do -- violet rolls in while red rolls out, over and over
					local u = (e * 0.7 + (i > 2 and 0.5 or 0)) % 1
					hoop(q, c + V(0, 0.16 + i * 0.03, 0), r * k * (i % 2 == 1 and 1 - u or u), e * (i % 2 == 1 and 3 or -3))
					q.Transparency = 0.1 + 0.8 * math.abs(u - 0.5) * 2 * 0.9
				end
			end
		end)
	end

	function kinds.fusionMark(at, color, d) -- the boss is open, or held back
		lasting(d.Id, function(bag)
			local c = up(at, 0.5) + V(0, 0, 4)
			local ink, rim = mesh(bag, "FX_Ring", EDGE, 0), mesh(bag, "FX_Ring", color, 0)
			return function(k, e)
				local r = d.Radius * k * (1 + 0.04 * math.sin(e * 6))
				hoop(ink, c, r * 1.06, -e * 2)
				hoop(rim, c + V(0, 0.1, 0), r, e * 2)
			end
		end)
	end

	function kinds.fusionDrill(at, color, d) -- nine blades went through here
		local a: Vector3, b: Vector3 = up(at, 0.4), up(d.To, 0.4)
		local cf, len = CFrame.new((a + b) / 2), (b - a).Magnitude
		for i, l in { { d.Width * 1.12, EDGE, 0 }, { d.Width, color, 0.08 }, { d.Width * 0.3, WHITE, 0 } } do
			local p = FX.Box(cf + V(0, i * 0.06, 0), V(l[1] :: number, 0.12, len), l[2] :: Color3, l[3] :: number)
			p.Material, p.Name = PAINT, "FusionFX"
			FX.Fade(p, 0.75 - i * 0.12, { Size = V(0.05, 0.12, len) }, "Quad", "In")
		end
		for i = 1, 5 do
			task.delay(i * 0.05, function()
				celRing(CFrame.new(up(a:Lerp(b, i / 5), 2.6)) * A(math.pi / 2, 0, 0), 1, d.Width * 0.75, i % 2 == 0 and WHITE or color, 0.32)
			end)
		end
		FX.Rubble(up(a:Lerp(b, 0.6), 0.2), 8, d.Width * 1.4, INK:Lerp(color, 0.25))
		FX.Sound("cleave", 0.8, 1.2)
		FX.Shake(1.2)
	end

	function kinds.fusionBlast(at, color, d)
		for i = 1, 3 do
			task.delay((i - 1) * 0.07, function()
				celRing(CFrame.new(up(at, 0.4 + i * 0.12)), 2, d.Radius * (1.08 - i * 0.16), i == 2 and WHITE or color, 0.4 + i * 0.06)
			end)
		end
		celStar(up(at, 4), d.Radius * 0.45, WHITE)
		FX.Puffs(up(at, 1), 8, d.Radius * 0.8, 2.4, INK:Lerp(color, 0.5), 0.7, 3)
		FX.Rubble(up(at, 0.2), 7, d.Radius * 0.7, INK:Lerp(color, 0.3))
		FX.Sound("punch", 0.7, 1.3)
		FX.Shake(1.6)
	end

	function kinds.fusionGlint(at, color, d) -- small and silent: a block changed places, a ball still carries something
		celRing(CFrame.new(up(at, 2.6)), 0.4, d.Radius, color, 0.4)
		celStar(up(at, 3.4), d.Radius * 0.35, color:Lerp(WHITE, 0.5))
	end

	function kinds.fusionCracks(at, color, d) -- the whole street gives way under one blow
		local c = up(at, 0.25)
		for i = 1, 14 do
			local a, from = i / 14 * math.pi * 2 + rng:NextNumber(-0.12, 0.12), c
			for step = 1, 5 do
				a += rng:NextNumber(-0.4, 0.4)
				local far = c + V(math.cos(a), 0, math.sin(a) * 0.72) * d.Radius * step / 5
				local mid, len, w, start = (from + far) / 2, (far - from).Magnitude, 0.95 - step * 0.14, from
				for j, l in { { 1.8, EDGE }, { 0.8, color } } do
					local p = FX.Box(CFrame.lookAt(start, far), V(0.05, 0.1, 0.05), l[2] :: Color3, 0)
					p.Material, p.Name = PAINT, "FusionFX"
					task.delay((step - 1) * 0.05, function()
						FX.Tween(p, 0.09, { Size = V(w * (l[1] :: number), 0.1, len + w), CFrame = CFrame.lookAt(mid + V(0, j * 0.05, 0), far + V(0, j * 0.05, 0)) })
					end)
					task.delay(0.9, function()
						FX.Fade(p, 0.6, { Size = V(0.05, 0.1, len) }, "Quad", "In")
					end)
				end
				from = far
			end
		end
		kinds.fusionBlast(at, color, { Radius = d.Radius * 0.8 })
	end

	function kinds.fusionHearth(at, color, d) -- a stove as wide as the street
		lasting(d.Id, function(bag)
			local c, r = up(at, 0.28), d.Radius
			local EMBER, PALE = Color3.fromHex("FF8A3C"), color:Lerp(WHITE, 0.55)
			local floor = box(bag, EDGE, 0.5)
			floor.Shape = Enum.PartType.Cylinder
			local ink, rim, coil = mesh(bag, "FX_Shock", EDGE, 0), mesh(bag, "FX_Shock", color, 0), mesh(bag, "FX_Ring", EMBER, 0.1)
			local fires = {}
			for i = 1, 20 do
				local a = i / 20 * math.pi * 2
				local wide = i % 4 == 0 and 0.45 or 0.95 -- most of them stand on the rim
				fires[i] = {
					at = c + V(math.cos(a), 0, math.sin(a)) * r * wide, h = rng:NextNumber(1.6, 2.8) * (wide < 0.9 and 0.7 or 1), beat = rng:NextNumber(0, 6),
					outer = mesh(bag, "FX_Flame", i % 5 == 0 and EMBER or color, 0.12), heart = mesh(bag, "FX_Flame", PALE, 0.05),
				}
			end
			return function(k, e)
				floor.Size, floor.CFrame = V(0.1, r * 2 * k + 0.05, r * 2 * k + 0.05), CFrame.new(c) * A(0, 0, math.pi / 2)
				hoop(ink, c + V(0, 0.05, 0), r * k * 1.04, -e)
				hoop(rim, c + V(0, 0.12, 0), r * k, e)
				hoop(coil, c + V(0, 0.16, 0), r * k * (0.62 + 0.03 * math.sin(e * 5)), -e * 2)
				for _, f in fires do
					local h = math.max(0.03, f.h * k * (1 + 0.2 * math.sin(e * 12 + f.beat)))
					f.outer.Size = FLAME * V(0.9 * k + 0.02, h, 0.9 * k + 0.02)
					f.outer.CFrame = CFrame.new(f.at + V(0, f.outer.Size.Y * 0.48, 0)) * A(0, e * 5 + f.beat, 0)
					f.heart.Size = FLAME * V(0.45 * k + 0.02, h * 0.6, 0.45 * k + 0.02)
					f.heart.CFrame = CFrame.new(f.at + V(0, f.heart.Size.Y * 0.48, 0.7)) * A(0, -e * 6 + f.beat, 0)
				end
			end
		end)
	end

	-- wave 3 and later: a module of its own, this script is close to the size limit
	require(script.Parent:WaitForChild("FusionStreet"))({
		kinds = kinds, seen = seen, lasting = lasting, hoop = hoop, mesh = mesh, box = box, play = play, up = up, celRing = celRing, celStar = celStar,
	})

	function kinds.fusionCheer(at, color, d) -- somebody got something out of it
		celRing(CFrame.new(up(at, 0.5)), 0.6, d.Radius, color, 0.45)
		celRing(CFrame.new(up(at, 1.2)), 0.4, d.Radius * 0.7, WHITE, 0.35)
		celStar(up(at, 3), d.Radius * 0.4, color:Lerp(WHITE, 0.4))
		FX.Sound("charge", 1.2, 0.6)
	end
end

-- A launch leaves the moment the match runs on, and the scene on this screen may close a frame or two later: it
-- waits for that instead of being taken for something that would stand in the picture (see HeroPowers, launch).
for kind, fn in table.clone(kinds) do
	kinds[kind] = function(at, color, d)
		if not (d and d.Launch and SkillShow.Active) then
			fn(at, color, d)
			return
		end
		task.spawn(function()
			local from = os.clock()
			while SkillShow.Active and os.clock() - from < 0.6 do task.wait() end
			if not SkillShow.Active then fn(at, color, d) end
		end)
	end
end

FX.Powers = kinds; -- the skill preview plays them directly
(Remotes.VFXEvent :: RemoteEvent).OnClientEvent:Connect(function(kind: any, d: any)
	if kind == "Power" and kinds[d.Kind] and not CameraRig.Preview then
		kinds[d.Kind](d.Position, d.Color, d)
	end
end)

-- sealed, frozen or rusted blocks wear the colour of the power that touched them
local blocks = arena:WaitForChild("Blocks")
local function watch(b: Instance)
	b:GetAttributeChangedSignal("PowerTint"):Connect(function()
		local color = b:GetAttribute("PowerTint")
		local h = b:FindFirstChild("PowerGlow") :: Highlight?
		if not color then
			if h then
				h:Destroy()
			end
			return
		end
		if not h then
			local n = Instance.new("Highlight")
			n.Name, n.DepthMode, n.FillTransparency, n.OutlineTransparency = "PowerGlow", Enum.HighlightDepthMode.Occluded, 0.45, 0
			n.Parent = b
			h = n
		end
		(h :: Highlight).FillColor, (h :: Highlight).OutlineColor = color, color
	end)
end
blocks.ChildAdded:Connect(watch)
for _, b in blocks:GetChildren() do
	watch(b)
end
