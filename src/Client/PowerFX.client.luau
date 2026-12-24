--!strict
-- In-play visuals for the roster powers (server: HeroPowers). One entry per visual kind.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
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
			elseif d.Mesh ~= "P_Nue" then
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
function kinds.blackflash(at, color, d) -- space distorts: ink-black lightning with a red edge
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
