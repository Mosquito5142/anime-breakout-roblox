-- originality pass, batch 1, round 2: small parts of the hero kit. Always starts from the untouched backup, so it can be run again.
-- Built in kit space: body radius 1, front = +Z.
local Kit = game.ReplicatedStorage.Kit
local BK = game.ServerStorage["Backup_2026-12-25_OriginalityBatch1"]
local O = Vector3.new(0, 500, 0)
local hex, V, A, rad = Color3.fromHex, Vector3.new, CFrame.Angles, math.rad
-- everything goes back to the original first
for _, b in BK:GetChildren() do
	if b:IsA("BasePart") then local k = Kit:FindFirstChild(b.Name) if k then k:Destroy() end b:Clone().Parent = Kit end
end
for _, n in { "CurseTyrant_HairL", "Sword_BladeR", "Sword_BladeL", "Sword_BladeM", "Sun_Trim", "OrangeFighter_Trim" } do local k = Kit:FindFirstChild(n) if k then k:Destroy() end end
local bin = Instance.new("Folder") bin.Name = "OrigBuild" bin.Parent = workspace
local function part(shape, size, cf, color)
	local p = Instance.new("Part") p.Anchored = true p.Shape = Enum.PartType[shape] p.Size = size
	p.CFrame = CFrame.new(O) * cf p.Color = hex(color) p.Material = Enum.Material.SmoothPlastic p.TopSurface = 0 p.BottomSurface = 0 p.Parent = bin return p
end
local function box(x0, x1, y0, y1, z0, z1, c) return part("Block", V(x1 - x0, y1 - y0, z1 - z0), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), c) end
local function ball(r, c, at) return part("Ball", V(2 * r, 2 * r, 2 * r), CFrame.new(at or V(0, 0, 0)), c) end
local function disc(r, y0, y1, c, at) return part("Cylinder", V(y1 - y0, 2 * r, 2 * r), CFrame.new((at or V(0, 0, 0)) + V(0, (y0 + y1) / 2, 0)) * A(0, 0, rad(90)), c) end -- standing on Y
local function done(r, ...) for _, x in { ... } do if typeof(x) == "table" then for _, q in x do q:Destroy() end else x:Destroy() end end r.UsePartColor = false r.Parent = bin return r end
local function sub(a, t) return done(a:SubtractAsync(t), a, t) end
local function add(a, t) return done(a:UnionAsync(t), a, t) end
local function both(a, t) return done(a:IntersectAsync(t), a, t) end
local function body(name)
	local b = BK[name]:Clone() local c = b:GetAttribute("C")
	b.CFrame = CFrame.new(O + V(-c.X, c.Y, -c.Z)) b.Anchored = true b.Parent = bin return b
end
-- shave everything that stands on the ball inside these boxes, back to bare skin
local function shave(b, skin, boxes)
	local neg = {}
	for i, q in boxes do neg[i] = sub(box(q[1], q[2], q[3], q[4], q[5], q[6], skin), { ball(0.9995, skin) }) end
	return sub(b, neg)
end
local function finish(p, name, straight) -- straight = a hero whose own meshes look down -Z
	local r = p.CFrame.Rotation
	assert((r.LookVector - V(0, 0, -1)).Magnitude < 1e-3 and (r.UpVector - V(0, 1, 0)).Magnitude < 1e-3, name .. " is turned")
	local d = p.Position - O
	p:SetAttribute("C", straight and d or V(-d.X, d.Y, -d.Z))
	p.Name, p.Material, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = name, Enum.Material.SmoothPlastic, true, false, false, false, true
	p.CFrame = CFrame.new(0, 0, 0)
	local old = Kit:FindFirstChild(name) if old then p.CastShadow, p.CFrame = old.CastShadow, old.CFrame old:Destroy() end
	p.Parent = Kit
	return ("%s size %s C %s tri %d"):format(name, tostring(p.Size), tostring(p:GetAttribute("C")), p.TriangleCount)
end
local SIDES = { 1, -1 }
local FACE = { { 0.13, 0.96, -0.52, 0.28, 0.1, 1.3 }, { -0.96, -0.13, -0.52, 0.28, 0.1, 1.3 }, { -0.14, 0.14, -0.53, -0.22, 0.1, 1.3 }, { -0.97, 0.97, -0.53, -0.1, -1.3, 0.12 }, { -1.3, 1.3, -0.53, -0.3, -1.3, 1.3 }, { -1.3, 1.3, 0.28, 1.4, -1.3, 1.3 }, { -1.3, 1.3, -1.4, -0.52, -1.3, 1.3 } }
local out = {}
local function step(n, f) local ok, e = pcall(f) table.insert(out, ok and e or (n .. " FAILED " .. tostring(e))) end
-- a band of the ball between two heights, r = how far it stands out
local function belt(r, y0, y1, c) return both(ball(r, c), { box(-1.3, 1.3, y0, y1, -1.3, 1.3, c) }) end
-- a piece of a circle painted on the ball, on the side of the face
local function arc(x, y, r, w, x0, x1, y0, y1, c)
	local ring = sub(part("Cylinder", V(1.4, 2 * r, 2 * r), CFrame.new(x, y, 0.7) * A(0, rad(90), 0), c), { part("Cylinder", V(1.6, 2 * (r - w), 2 * (r - w)), CFrame.new(x, y, 0.7) * A(0, rad(90), 0), c) })
	return both(ring, { ball(1.008, c), box(x0, x1, y0, y1, 0.05, 1.3, c) })
end

step("fox", function() -- amber suit with a black yoke and a blue line, plain cloth headband with a knot, two thin whiskers a side
	local b = shave(body("FoxRascal_Body"), "FFD9B8", FACE)
	local more = { belt(1.04, -1.3, -0.58, "F9A01E"), belt(1.055, -0.66, -0.52, "1E2230"), belt(1.06, -0.70, -0.655, "2F6FD0"), belt(1.035, 0.42, 0.62, "2A3F86") }
	for i, s in SIDES do
		table.insert(more, part("Block", V(0.13, 0.4, 0.05), CFrame.new(0.1 * s, 0.33, -1.02) * A(rad(-12), 0, rad(24 * s)), "24366F"))
		for j, y in { -0.1, -0.24 } do
			table.insert(more, both(ball(1.006, "7A4A32"), { part("Block", V(0.26, 0.022, 0.8), CFrame.new(0.74 * s, y, 0.7) * A(0, 0, rad((j == 1 and 9 or -4) * s)), "7A4A32") }))
		end
	end
	table.insert(more, part("Block", V(0.2, 0.16, 0.12), CFrame.new(0, 0.52, -1.02), "2A3F86"))
	return finish(add(b, more), "FoxRascal_Body")
end)
step("tyrant", function() -- curved marks of our own; dark plum kimono, ivory collar, crimson sash, a row of small diamonds
	local b = shave(body("CurseTyrant_Body"), "FFD9B8", FACE)
	local ink, more = "2A1420", { belt(1.04, -1.3, -0.52, "332A3C"), belt(1.055, -0.57, -0.49, "EDE4D4"), belt(1.055, -0.80, -0.70, "9C2436") }
	for _, s in SIDES do
		local function at(x0, x1) return math.min(x0 * s, x1 * s), math.max(x0 * s, x1 * s) end
		local a0, a1 = at(0.45, 0.95)
		table.insert(more, arc(0.64 * s, 0.0, 0.36, 0.05, a0, a1, -0.42, -0.22, ink))
		table.insert(more, arc(0.68 * s, 0.08, 0.34, 0.04, a0, a1, -0.25, -0.14, ink))
		local c0, c1 = at(0.02, 0.4)
		table.insert(more, arc(0.2 * s, 0.86, 0.17, 0.045, c0, c1, 0.6, 0.84, ink)) -- two hooks over the brow
	end
	for i = 0, 13 do
		local a = i / 14 * 2 * math.pi
		table.insert(more, both(ball(1.05, "8A5A78"), { part("Block", V(0.075, 0.075, 0.6), CFrame.new(0, 0, 0) * A(0, a, 0) * CFrame.new(0, -0.635, 0.75) * A(0, 0, rad(45)), "8A5A78") }))
	end
	return finish(add(b, more), "CurseTyrant_Body")
end)
step("bandage", function() -- the dark cloth over both eyes is three turns of bandage with silver edges
	local more, seed = {}, nil
	for i, q in { { 0.33, -5, 1.075, "2A3145" }, { 0.13, 4, 1.09, "323B52" }, { -0.05, -3, 1.075, "262C3E" } } do
		local cf = CFrame.new(0, q[1], 0) * A(0, 0, rad(q[2]))
		local e = both(ball(q[3], "C9D1DC"), { part("Block", V(2.6, 0.25, 2.6), cf, "C9D1DC") })
		local w = both(ball(q[3] + 0.012, q[4]), { part("Block", V(2.6, 0.195, 2.6), cf, q[4]) })
		if seed then table.insert(more, e) else seed = e end
		table.insert(more, w)
	end
	table.insert(more, both(ball(1.062, "20263A"), { box(-1.3, 1.3, -0.12, 0.42, -1.3, 1.3, "20263A") })) -- no skin between the turns
	local all = add(seed, more)
	return finish(sub(all, { ball(1.0, "262C3E"), box(-1.3, 1.3, -1.3, 1.3, -1.4, -0.25, "262C3E") }), "Void_Blindfold")
end)
step("captain trim", function() -- short blue trouser legs with a pale cuff stripe
	local seed = box(-0.3, 0.3, -0.86, -0.78, -0.2, 0.2, "2F6FB8")
	local more = {}
	for _, s in SIDES do
		table.insert(more, disc(0.255, -1.02, -0.72, "2F6FB8", V(0.42 * s, 0, 0)))
		table.insert(more, disc(0.27, -1.0, -0.94, "F2EAD2", V(0.42 * s, 0, 0)))
	end
	return finish(add(seed, more), "Sun_Trim")
end)
step("fighter trim", function() -- a plain two-tone diamond instead of the round crest
	local dir = V(-0.4, -0.645, -0.66)
	local at = CFrame.lookAt(dir * 1.09, dir * 2) -- on the cloth, looking out
	local seed = box(-0.42, -0.38, -0.66, -0.62, -0.66, -0.62, "FFF1C9")
	local spark = {}
	table.insert(spark, part("Block", V(0.17, 0.17, 0.1), at * A(0, 0, rad(45)), "FFF1C9"))
	table.insert(spark, part("Block", V(0.085, 0.085, 0.12), at * A(0, 0, rad(45)), "1D4A73"))
	return finish(add(seed, spark), "OrangeFighter_Trim", true)
end)
bin:Destroy()

-- meshes keep their MeshIds, only the texture is ours; what is not named here is the original
local ids = game:GetService("HttpService"):JSONDecode([[@IDS@]])
local function tex(name, id) Kit[name].TextureID = "rbxassetid://" .. ids[id .. "_r2"] end
tex("Sun_Body", "RubberCaptain_body") tex("Sun5_Body", "RubberCaptain_body") tex("Sun_Hat", "RubberCaptain_hat") tex("Sun5_Cloud", "RubberCaptain_cloud")
tex("Sword_Body", "TriplePirate_body") tex("Sword_Bandana", "TriplePirate_bandana") tex("Sword_EyesOpen", "TriplePirate_eyes")
tex("Void_Body", "BlindfoldMage_body")
tex("OrangeFighter_Body", "OrangeFighter") tex("OrangeFighter_Foot", "OrangeFighter") tex("OrangeFighter_Sleeve", "OrangeFighter")
for k, src in { R = "Katana_Red", L = "Katana_Green", M = "Katana_White" } do -- his own swords; the Katana_ parts are shared with other heroes
	local q = BK[src]:Clone() q.Name, q.Parent = "Sword_Blade" .. k, Kit
	tex(q.Name, "TriplePirate_blade")
end
Kit.CurseTyrant_Hair.Color = hex("F2808C")
local shrine = game.ReplicatedStorage.BlenderWeapons.CursedShrine
for n, c in { ["2"] = "DCCBA8", ["3"] = "B5401C", ["5"] = "9FB0BE" } do shrine:FindFirstChild("MalevolentShrine" .. n, true).Color = hex(c) end
game:GetService("ChangeHistoryService"):SetWaypoint("Originality batch 1 round 2 kit parts")
return table.concat(out, "\n")
