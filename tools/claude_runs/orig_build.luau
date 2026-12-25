-- originality pass, batch 1: small parts of the hero kit. Always starts from the untouched backup, so it can be run again.
-- Built in kit space: body radius 1, front = +Z.
local Kit = game.ReplicatedStorage.Kit
local BK = game.ServerStorage["Backup_2026-12-25_OriginalityBatch1"]
local O = Vector3.new(0, 500, 0)
local hex, V, A, rad = Color3.fromHex, Vector3.new, CFrame.Angles, math.rad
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
local function finish(p, name)
	local r = p.CFrame.Rotation
	assert((r.LookVector - V(0, 0, -1)).Magnitude < 1e-3 and (r.UpVector - V(0, 1, 0)).Magnitude < 1e-3, name .. " is turned")
	local d = p.Position - O
	p:SetAttribute("C", V(-d.X, d.Y, -d.Z))
	p.Name, p.Material, p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = name, Enum.Material.SmoothPlastic, true, false, false, false, true
	p.CFrame = CFrame.new(0, 0, 0)
	local old = Kit:FindFirstChild(name) if old then p.CastShadow, p.CFrame = old.CastShadow, old.CFrame old:Destroy() end
	p.Parent = Kit
	return ("%s size %s C %s tri %d"):format(name, tostring(p.Size), tostring(p:GetAttribute("C")), p.TriangleCount)
end
local FACE = { { -1.3, 1.3, 0.28, 1.4, -1.3, 1.3 }, { 0.13, 0.96, -0.52, 0.28, 0.1, 1.3 }, { -0.96, -0.13, -0.52, 0.28, 0.1, 1.3 }, { -1.3, 1.3, -1.4, -0.52, -1.3, 1.3 }, { -0.14, 0.14, -0.53, -0.22, 0.1, 1.3 }, { -0.97, 0.97, -0.53, -0.1, -1.3, 0.12 }, { -1.3, 1.3, -0.53, -0.3, -1.3, 1.3 } }
local out = {}
local function step(n, f) local ok, e = pcall(f) table.insert(out, ok and e or (n .. " FAILED " .. tostring(e))) end

step("fox", function() -- no whiskers and no metal plate; blue jacket, orange trim, long red scarf
	local skin = "FFD9B8"
	local b = shave(body("FoxRascal_Body"), skin, FACE)
	local coat = both(ball(1.045, "2D5BBE"), { box(-1.3, 1.3, -1.3, -0.62, -1.3, 1.3, "2D5BBE") })
	local tail = {}
	for i = 0, 3 do tail[i + 1] = part("Block", V(0.3 - i * 0.02, 0.36, 0.09), CFrame.new(0.42 + i * 0.09, -0.72 - i * 0.2, -0.93 - i * 0.12) * A(rad(28), 0, rad(18)), i == 3 and "8E1B2C" or "C4282F") end
	local t2 = { part("Block", V(0.24, 0.42, 0.08), CFrame.new(0.2, -0.78, -0.98) * A(rad(20), 0, rad(-6)), "A82029") }
	local gold = "FFC93A" -- hair under the locks: high over the brow, low in the neck, with a ragged fringe
	local cap = both(ball(1.03, gold), { part("Block", V(2.6, 2, 2.6), CFrame.new(0, 0.62, 0) * A(rad(-24), 0, 0) * CFrame.new(0, 1, 0), gold) })
	local locks = {}
	for i, x in { -0.62, -0.36, -0.08, 0.2, 0.46, 0.7 } do
		locks[i] = both(ball(1.045, gold), { part("Block", V(0.3, 0.3, 1.2), CFrame.new(x, 0.74 - 0.16 * math.abs(x) - (i % 2) * 0.07, 0.6) * A(0, 0, rad(45 + x * 20)), gold) })
	end
	b = add(b, { cap, table.unpack(locks) })
	return finish(add(b, { coat, disc(0.93, -0.72, -0.52, "C4282F"), disc(0.965, -0.68, -0.57, "D8343A"), disc(0.82, -0.80, -0.72, "FF8A1F"), tail[1], tail[2], tail[3], tail[4], t2[1] }), "FoxRascal_Body")
end)
step("tyrant", function() -- bare face with two curved crimson strokes on each cheek and an arc on the brow; black kimono, red hem
	local skin = "FFD9B8"
	local b = shave(body("CurseTyrant_Body"), skin, FACE)
	local coat = both(ball(1.04, "232027"), { box(-1.3, 1.3, -1.3, -0.48, -1.3, 1.3, "232027") })
	local red = "8E1424"
	local function arc(x, y, r, w, x0, x1, y0, y1) -- a piece of a circle painted on the ball
		local ring = sub(part("Cylinder", V(1.4, 2 * r, 2 * r), CFrame.new(x, y, 0.7) * A(0, rad(90), 0), red), { part("Cylinder", V(1.6, 2 * (r - w), 2 * (r - w)), CFrame.new(x, y, 0.7) * A(0, rad(90), 0), red) })
		return both(ring, { ball(1.008, red), box(x0, x1, y0, y1, 0.05, 1.3, red) })
	end
	local lines = {}
	for _, s in { 1, -1 } do
		local function at(x0, x1) return math.min(x0 * s, x1 * s), math.max(x0 * s, x1 * s) end
		local a0, a1 = at(0.42, 0.92)
		table.insert(lines, arc(0.62 * s, -0.02, 0.36, 0.05, a0, a1, -0.42, -0.24))
		table.insert(lines, arc(0.66 * s, 0.06, 0.34, 0.04, a0, a1, -0.27, -0.17))
	end
	return finish(add(b, { coat, disc(0.925, -0.54, -0.47, "B01E2A"), table.unpack(lines) }), "CurseTyrant_Body")
end)
step("hat", function() -- short sea-captain's cap: cream-white crown, teal band + gold trim, deep burgundy peak, gold/crimson emblem (distinct from StarDelinquent's navy cap)
	local seed = box(-0.3, 0.3, 0.8, 1.1, -0.3, 0.3, "EDE6D6") -- unturned, so the cap is too
	return finish(add(seed, { disc(1.0, 0.74, 1.12, "EDE6D6"), disc(1.16, 1.12, 1.34, "F5F0E4"), disc(1.06, 1.34, 1.46, "FAF6EE"), disc(1.025, 0.76, 0.92, "1F7A72"), disc(1.035, 0.89, 0.96, "D9A93A"),
		both(disc(1.02, 0.70, 0.77, "5A1A22", V(0, 0, 0.42)), { box(-1.1, 1.1, 0.6, 0.9, 0.35, 1.6, "5A1A22") }),
		part("Cylinder", V(0.12, 0.36, 0.36), CFrame.new(0, 1.03, 1.0) * A(0, rad(90), 0), "D9A93A"), part("Cylinder", V(0.14, 0.2, 0.2), CFrame.new(0, 1.03, 1.0) * A(0, rad(90), 0), "C4282F") }), "Sun_Hat")
end)
-- clean up r2-only trim parts if present
for _, stale in { "Sun_Trim", "OrangeFighter_Trim" } do
	local q = Kit:FindFirstChild(stale)
	if q then q:Destroy() end
end
step("patch", function() -- a patch over one eye on a slanted cord instead of the band round the head
	local function shell(r, c) return ball(r, c) end
	local cord = both(shell(1.045, "2B2E3A"), { part("Block", V(2.6, 0.1, 2.6), CFrame.new(0, 0.3, 0) * A(0, 0, rad(-16)), "2B2E3A") })
	local rim = both(shell(1.085, "D9A93A"), { part("Cylinder", V(1.4, 0.62, 0.62), CFrame.new(0.37, 0.18, 0.7) * A(0, rad(90), 0), "D9A93A") })
	local pad = both(shell(1.105, "2B3A67"), { part("Cylinder", V(1.4, 0.52, 0.52), CFrame.new(0.37, 0.18, 0.7) * A(0, rad(90), 0), "2B3A67") })
	local band = add(cord, { rim, pad })
	return finish(sub(band, { ball(0.985, "2B2E3A") }), "Void_Blindfold")
end)
bin:Destroy()

-- meshes: own textures, same MeshIds
local function tex(name, id) Kit[name].TextureID = "rbxassetid://" .. id end
for _, n in { "Sun_Body", "Sun5_Body", "Sun5_Hair" } do tex(n, 125931869795859) end
tex("Sun5_Cloud", 107330274738995)
tex("Sword_Hair", 78492598569825) tex("Sword_Bandana", 78492598569825) tex("Sword_Body", 103839935530034) tex("Sword_EyesOpen", @EYES@)
tex("Void_Body", 84200250777307) tex("Void_Hair", 84200250777307)
tex("OrangeFighter_Body", 78628323128968) tex("OrangeFighter_Hair", 78628323128968) tex("OrangeFighter_Foot", 70503509758336)
Kit.OrangeFighter_Sleeve.TextureID, Kit.OrangeFighter_Sleeve.Color = "", hex("F2F2F2")
-- his own three swords: one shape, black hilts, gold guards (the Katana_ parts are shared with other heroes)
for k, src in { R = "Katana_Red", L = "Katana_Green", M = "Katana_Red" } do
	local n = "Sword_Blade" .. k local old = Kit:FindFirstChild(n) if old then old:Destroy() end
	local q = BK[src]:Clone() q.Name, q.TextureID, q.Parent = n, "rbxassetid://104414126333390", Kit
end
-- hair
local function shape(name, src, s, y) local q, b = Kit[name], BK[src] local c = b:GetAttribute("C") q.Size = b.Size * s q:SetAttribute("C", V(c.X, c.Y + y, c.Z)) end
shape("FoxRascal_Hair", "FoxRascal_Hair", V(0.94, 0.7, 0.9), -0.01)
shape("Void_Hair", "Void_Hair", V(1.02, 0.91, 1.02), -0.05)
Kit.CurseTyrant_Hair.Color = hex("1C1C22")
local tips = Kit:FindFirstChild("CurseTyrant_HairL") if tips then tips:Destroy() end
tips = BK.CurseTyrant_Hair:Clone() tips.Name, tips.Color, tips.Parent = "CurseTyrant_HairL", hex("B01E2A"), Kit
shape("CurseTyrant_HairL", "CurseTyrant_Hair", V(0.95, 1.0, 0.95), 0.085)
-- shrine of the tyrant's R: black roofs, red trim instead of gold, the bone pieces in dark red
local shrine = game.ReplicatedStorage.BlenderWeapons.CursedShrine
for n, c in { ["2"] = "D2404C", ["3"] = "5A4E66", ["5"] = "C4202A" } do shrine:FindFirstChild("MalevolentShrine" .. n, true).Color = hex(c) end
game:GetService("ChangeHistoryService"):SetWaypoint("Originality batch 1 kit parts")
return table.concat(out, "\n")
