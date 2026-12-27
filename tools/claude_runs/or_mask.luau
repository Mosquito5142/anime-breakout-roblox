-- or_mask.luau : sculpts the Orange Spike Soul Reaper's spirit half-mask into ReplicatedStorage.Kit (Edit, run once).
-- Unit = head radius, front = -Z, the mask covers his left side (-X). Built at 4x, stored at 1x like the rest of the Kit.
local K, Z = game.ReplicatedStorage.Kit, 8
local V = Vector3.new
local function ball(r) local p = Instance.new("Part") p.Shape = Enum.PartType.Ball p.Size = Vector3.one * r * 2 * Z p.CFrame = CFrame.new() p.Anchored = true p.Material = Enum.Material.SmoothPlastic p.Parent = workspace return p end
-- a wall seen from the front: everything on the right-hand side of the line a -> b (x, y), or a bar along it of width w
local function wall(a, b, w)
	local p = Instance.new("Part") p.Anchored = true
	local d = V(b[1] - a[1], b[2] - a[2], 0) local n = V(d.Y, -d.X, 0).Unit
	local mid = V((a[1] + b[1]) / 2, (a[2] + b[2]) / 2, -0.75)
	p.Size = V(w and d.Magnitude or 6, w or 6, 1.5) * Z
	p.CFrame = CFrame.fromMatrix((mid + n * (w and 0 or 3)) * Z, d.Unit, n) p.Parent = workspace
	return p
end
local function wedge(tip, foot, w) -- a stripe that starts w wide at foot and runs out into a point at tip
	local t, f = V(tip[1], tip[2], 0), V(foot[1], foot[2], 0)
	local d, n = (t - f), nil n = V(d.Y, -d.X, 0).Unit
	local parts = {}
	for s = -1, 1, 2 do
		local q = Instance.new("WedgePart") q.Anchored = true q.Size = V(1.5, w / 2, d.Magnitude) * Z -- slopes from full height at +Z down to nothing at -Z
		q.CFrame = CFrame.fromMatrix(((t + f) / 2 + n * s * w / 4 + V(0, 0, -0.75)) * Z, (n * s):Cross(-d.Unit), n * s, -d.Unit) q.Parent = workspace
		parts[#parts + 1] = q
	end
	return parts
end
local bin = {}
local function sub(a, list) local r = a:SubtractAsync(list) r.Parent = workspace a:Destroy() for _, q in list do q:Destroy() end return r end
local OUT = { -- the outline, clockwise as he is looked at from inside his own head: whatever lies outside these lines goes
	{ { 0.02, 1.2 }, { 0.09, 0.30 } }, { { 0.09, 0.30 }, { -0.03, -0.22 } }, { { -0.03, -0.22 }, { -0.24, -0.78 } }, { { -0.24, -0.78 }, { -0.98, -0.16 } } }
local EYE = { { -0.66, 0.19 }, { -0.10, -0.03 } }
local function carve(shell, more)
	local cut = {}
	for i, l in OUT do -- keep the side that holds the cheek
		local p = wall(l[1], l[2])
		if p.CFrame:PointToObjectSpace(V(-0.4, 0.1, -0.75) * Z).Magnitude < p.Size.Y / 2 then p.CFrame *= CFrame.Angles(math.pi, 0, 0) end
		local a, b = V(l[1][1], l[1][2], 0), V(l[2][1], l[2][2], 0)
		local n = V(b.Y - a.Y, a.X - b.X, 0).Unit if n:Dot(V(-0.4, 0.1, 0) - (a + b) / 2) > 0 then n = -n end
		p.CFrame = CFrame.fromMatrix(((a + b) / 2 + n * 3 + V(0, 0, -0.75)) * Z, (b - a).Unit, n)
		cut[#cut + 1] = p
	end
	local back = Instance.new("Part") back.Anchored = true back.Size = V(3, 3, 3) * Z back.CFrame = CFrame.new(V(0, 0, 1.5 - 0.22) * Z) back.Parent = workspace
	cut[#cut + 1] = back
	-- the eye: a hard slit that falls towards the nose, open to a point at both ends
	cut[#cut + 1] = wall(EYE[1], EYE[2], 0.27)
	for _, q in wedge({ -0.86, 0.30 }, { -0.64, 0.182 }, 0.27) do cut[#cut + 1] = q end
	for _, q in more or {} do cut[#cut + 1] = q end
	return sub(shell, cut)
end
local bone = carve(sub(ball(1.115), { ball(1.03) }), { wall({ -0.46, -0.52 }, { -0.30, -0.36 }, 0.022), wall({ -0.60, -0.42 }, { -0.42, -0.27 }, 0.022) })
local stripes = {}
for _, s in { { { -0.24, 1.0 }, { -0.10, 0.20 }, 0.15 }, { { -0.60, 0.92 }, { -0.31, 0.30 }, 0.17 }, { { -0.93, 0.66 }, { -0.55, 0.38 }, 0.17 }, { { -0.22, -0.74 }, { -0.14, -0.10 }, 0.13 }, { { -0.55, -0.50 }, { -0.34, -0.10 }, 0.17 }, { { -0.88, -0.20 }, { -0.60, 0.00 }, 0.14 } } do
	for _, q in wedge(s[1], s[2], s[3]) do stripes[#stripes + 1] = q end
end
local shell = carve(sub(ball(1.128), { ball(1.06) }))
local marks = shell:IntersectAsync(stripes) marks.Parent = workspace shell:Destroy() for _, q in stripes do q:Destroy() end
for name, u in { ReaperMask_Bone = bone, ReaperMask_Marks = marks } do
	local old = K:FindFirstChild(name) if old then old:Destroy() end
	u.Name, u.UsePartColor, u.SmoothingAngle, u.Material = name, true, 40, Enum.Material.SmoothPlastic
	u.Color = name == "ReaperMask_Bone" and Color3.fromHex("F4F1E8") or Color3.fromHex("B3101F")
	u:SetAttribute("C", u.Position / Z)
	u.Size /= Z
	u.CFrame = CFrame.new() u.Anchored, u.CanCollide, u.CanTouch, u.CanQuery, u.CastShadow = true, false, false, false, false
	u.CollisionFidelity, u.RenderFidelity = Enum.CollisionFidelity.Box, Enum.RenderFidelity.Precise
	u.Parent = K
end
-- what it looks like on him
local m = workspace:FindFirstChild("ReaperMaskBench")
if m then
	for _, q in m:GetChildren() do if q.Name:match("^ReaperMask") then q:Destroy() end end
	for _, n in { "ReaperMask_Bone", "ReaperMask_Marks" } do local q = K[n]:Clone() q.Size *= 4 q.CFrame = CFrame.new(V(0, 400, 0) + K[n]:GetAttribute("C") * 4) q.Parent = m end
end
return tostring(K.ReaperMask_Bone.Size) .. " " .. tostring(K.ReaperMask_Bone:GetAttribute("C")) .. " | " .. tostring(K.ReaperMask_Marks.Size)
