-- mn_sculpt.luau : sculpts the Masked Book Ninja's shapes into ReplicatedStorage.Kit (Edit, run by mn_sculpt.py, one SET at a time).
-- Every shape is a skin of thin triangles melted into one union. Drawn in studs, melted at Z times the size, stored at 1x.
-- The attribute At of a part says where it sits in the space of its joint; the front is -Z.
local SET = "--SET--"
local K = game.ReplicatedStorage.Kit
local V = Vector3.new
local sin, cos, pi, abs, max, min = math.sin, math.cos, math.pi, math.abs, math.max, math.min
local Z = 4
local bench = workspace:FindFirstChild("MnBench") or Instance.new("Folder")
bench.Name, bench.Archivable, bench.Parent = "MnBench", false, workspace
local tris = 0

local function wedge(list, cf, size)
	local w = Instance.new("WedgePart")
	w.Anchored, w.CanCollide, w.Material = true, false, Enum.Material.SmoothPlastic
	w.Size, w.CFrame = V(max(size.X, 0.05), max(size.Y, 0.05), max(size.Z, 0.05)), cf
	w.Parent = bench
	list[#list + 1] = w
end
local function tri(list, a, b, c, th)
	a, b, c = a * Z, b * Z, c * Z
	local ab, ac, bc = b - a, c - a, c - b
	local x, y, z = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if x > y and x > z then c, a = a, c elseif y > z and y > x then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local n = ac:Cross(ab)
	if n.Magnitude < 0.02 then return end
	local right = n.Unit
	local up, back = bc:Cross(right).Unit, bc.Unit
	local h = abs(ab:Dot(up))
	local t = (th or 0.07) * Z
	wedge(list, CFrame.fromMatrix((a + b) / 2, right, up, back), V(t, h, abs(ab:Dot(back))))
	wedge(list, CFrame.fromMatrix((a + c) / 2, -right, up, -back), V(t, h, abs(ac:Dot(back))))
	tris += 1
end
local function quad(list, a, b, c, d, th) tri(list, a, b, c, th) tri(list, a, c, d, th) end
local function bez(a, b, c, u) return a:Lerp(b, u):Lerp(b:Lerp(c, u), u) end

-- melts a list of parts in lumps, then the lumps together
local function melt(list)
	local lumps = {}
	for i = 1, #list, 90 do
		local first = list[i]
		local rest = {}
		for j = i + 1, min(i + 89, #list) do rest[#rest + 1] = list[j] end
		local u = #rest > 0 and first:UnionAsync(rest, Enum.CollisionFidelity.Box) or first
		u.Parent = bench
		lumps[#lumps + 1] = u
		task.wait()
	end
	local u = lumps[1]
	if #lumps > 1 then
		local rest = table.move(lumps, 2, #lumps, 1, {})
		u = lumps[1]:UnionAsync(rest, Enum.CollisionFidelity.Box)
		u.Parent = bench
		for _, q in lumps do q:Destroy() end
	end
	for _, q in list do if q ~= u then q:Destroy() end end
	return u
end
local function store(name, list, color, smooth)
	local u = melt(list)
	local old = K:FindFirstChild(name) if old then old:Destroy() end
	u.Name, u.Color = name, Color3.fromHex(color)
	if u:IsA("UnionOperation") then u.UsePartColor, u.SmoothingAngle, u.RenderFidelity = true, smooth or 30, Enum.RenderFidelity.Precise end
	u.Material, u.CanCollide, u.CanTouch, u.CanQuery, u.CastShadow, u.Anchored = Enum.Material.SmoothPlastic, false, false, false, false, true
	local cf = u.CFrame
	u:SetAttribute("At", CFrame.new(cf.Position / Z) * cf.Rotation)
	u.Size /= Z
	u.CFrame = CFrame.new()
	u.Parent = K
	task.wait()
end

-- a pointed leaf along a curve. at(u) = its spine, wide(u) = half width, side = where its width lies, ridge = how high its middle stands
local function leaf(list, n, at, wide, side, ridge, flat)
	local rows = {}
	for i = 0, n do
		local u = i / n
		local p = at(u)
		local d = (at(min(1, u + 0.01)) - at(max(0, u - 0.01))).Unit
		local s = side - d * side:Dot(d) s = s.Unit
		local up = s:Cross(d).Unit
		local w = max(wide(u), 0.012)
		local h = flat and ridge or ridge * w
		rows[i] = { p - s * w, p + up * h, p + s * w, p - up * h * 0.8 }
	end
	for i = 1, n do
		local a, b = rows[i - 1], rows[i]
		for k = 1, 4 do local m = k % 4 + 1 quad(list, a[k], a[m], b[m], b[k]) end
	end
	local e, f = rows[0], rows[n]
	quad(list, e[1], e[2], e[3], e[4]) quad(list, f[1], f[2], f[3], f[4])
end
-- a round limb: rings = { { centre, rx, rz } ... }, each ring lies across the way to the next one; ref = where rz points
local function limb(list, rings, ref, sides, capped)
	sides = sides or 10
	local pts = {}
	for i, r in rings do
		local a, b = rings[max(1, i - 1)][1], rings[min(#rings, i + 1)][1]
		local d = (b - a).Unit
		local f = (ref - d * ref:Dot(d)).Unit
		local s = d:Cross(f).Unit
		pts[i] = {}
		for k = 1, sides do
			local t = (k - 0.5) / sides * pi * 2
			pts[i][k] = r[1] + s * cos(t) * r[2] + f * sin(t) * r[3]
		end
	end
	for i = 2, #rings do
		for k = 1, sides do local m = k % sides + 1 quad(list, pts[i - 1][k], pts[i - 1][m], pts[i][m], pts[i][k]) end
	end
	if capped ~= false then
		for _, i in { 1, #rings } do for k = 1, sides do tri(list, rings[i][1], pts[i][k], pts[i][k % sides + 1]) end end
	end
end
-- a drawn line: thin flat strip through points, lying on a face with the normal `up`
local function stroke(list, pts, w, up)
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		local d = b - a
		if d.Magnitude > 0.01 then
			local s = d:Cross(up).Unit * w / 2
			local k0, k1 = (i == 2) and 0.25 or 1, (i == #pts) and 0.25 or 1
			quad(list, a - s * k0, a + s * k0, b + s * k1, b - s * k1, 0.09)
		end
	end
end
-- a plate with a body: outline seen from outside (any planar-ish polygon, fan from its middle), set back `deep` along -n
local function plate(list, pts, n, deep)
	local mid = Vector3.zero
	for _, p in pts do mid += p / #pts end
	mid += n * 0.12
	for i, p in pts do
		local q = pts[i % #pts + 1]
		tri(list, mid, p, q)
		quad(list, p, q, q - n * deep, p - n * deep)
	end
end
local function both(f) f(1) f(-1) end

local AZURE, PALE, DEEP, INK, RED, STEEL, EDGE = "45B6F8", "B8EEFF", "1F74CF", "0A1836", "FF2A3C", "262833", "6C7488"

------------------------------------------------------------------ the spiral: unit radius 1, lies in X-Z, sucks in when turned by -Y
if SET == "kamui" then
	Z = 40
	local function arm(list, a0, r0, r1, k, w0, n, taper, y)
		local prev
		for i = 0, n do
			local s = i / n
			local r = r0 * (r1 / r0) ^ s
			local a = a0 + k * math.log(r / r0)
			local w = w0 * (s < taper and 1 or max(0, 1 - ((s - taper) / (1 - taper)) ^ 1.3))
			local p = { V(cos(a - w) * r, y or 0, sin(a - w) * r), V(cos(a + w) * r, y or 0, sin(a + w) * r) }
			if prev then quad(list, prev[1], prev[2], p[2], p[1], 0.012) end
			prev = p
		end
	end
	local N, SW = 9, 1.15
	local jit = { 0, 0.07, -0.05, 0.04, -0.08, 0.06, -0.03, 0.08, -0.06 }
	local white, black, hair, dark = {}, {}, {}, {}
	for i = 1, N do
		local a = i / N * pi * 2
		local far = ({ 1, 0.86, 0.96, 0.8, 1.02, 0.9, 0.98, 0.84, 0.94 })[i]
		arm(white, a, 0.13, far, SW, pi / N * 0.47, 16, 0.35)
		arm(black, a + pi / N, 0.13, far * 1.04, SW, pi / N * 0.62, 16, 0.42)
		-- hair strokes: loose lines of the brush that leave the edge
		arm(hair, a + 0.12, 0.42, 1.16 + jit[i], SW, 0.035, 12, 0.2)
		arm(hair, a + 0.34, 0.3, 0.92 + jit[i], SW, 0.03, 12, 0.2)
		arm(dark, a + 0.23, 0.24, 0.88 - jit[i], SW, 0.026, 12, 0.2)
		arm(dark, a - 0.08, 0.5, 1.2 - jit[i], SW, 0.03, 12, 0.2)
	end
	store("NinjaVoid_White", white, "F6F7FC") store("NinjaVoid_Black", black, "08070C")
	store("NinjaVoid_Hair", hair, "F6F7FC") store("NinjaVoid_Dark", dark, "08070C")
end

------------------------------------------------------------------ the shuriken: radius 1, lies in X-Y, four hooked blades round a ring
if SET == "star" then
	Z = 20
	local steel, edge = {}, {}
	local T = 0.05
	local function P(r, a, z) return V(cos(a) * r, sin(a) * r, z) end
	for i = 0, 3 do
		local a0 = i * pi / 2
		-- the spine leaves the hub straight and then sweeps round into a hook
		local n = 12
		local prev
		for j = 0, n do
			local u = j / n
			local r = 0.24 + 0.72 * sin(min(1, u * 1.25) * pi / 2) + 0.03 * u
			local a = a0 + 1.42 * u ^ 1.7
			local w = u < 0.4 and 0.17 + 0.05 * u / 0.4 or 0.22 * (1 - ((u - 0.4) / 0.6) ^ 1.7)
			local d = V(-sin(a), cos(a), 0):Lerp(V(cos(a), sin(a), 0), max(0, 1 - u * 1.9)).Unit
			local s = V(-d.Y, d.X, 0)
			local c = P(r, a, 0)
			local row = { c + s * max(w, 0.008), c - s * max(w, 0.008) * 0.9 }
			if prev then
				for _, z in { -1, 1 } do -- bevelled: a ridge near the inner edge
					local f = V(0, 0, z * T)
					quad(steel, prev[1], prev[3] + f, row[3 - 2] and (c + s * 0.0) + f, row[1], 0.012)
					quad(steel, prev[3] + f, prev[2], row[2], c + f, 0.012)
				end
				local o = V(0, 0, -T * 0.55)
				for _, z in { -1, 1 } do -- the ground edge along the outside
					local g = V(0, 0, z * T * 0.62)
					quad(edge, prev[2]:Lerp(prev[3], 0.02) + g, prev[2]:Lerp(prev[3], 0.22) + g, row[2]:Lerp(c, 0.22) + g, row[2]:Lerp(c, 0.02) + g, 0.012)
				end
			end
			prev = { row[1], row[2], c }
		end
		-- a second, short tooth between the blades
		local m = {}
		leaf(steel, 6, function(u) return P(0.26 + 0.42 * u, a0 + 0.88 + 0.62 * u * u, 0) end, function(u) return 0.17 * (1 - u) ^ 0.7 end, V(-sin(a0 + 0.95), cos(a0 + 0.95), 0), 0.3)
	end
	for k = 1, 16 do
		local a, b = k / 16 * pi * 2, (k + 1) / 16 * pi * 2
		for _, z in { -1, 1 } do
			quad(steel, P(0.13, a, z * 0.07), P(0.33, a, z * 0.05), P(0.33, b, z * 0.05), P(0.13, b, z * 0.07), 0.012)
			quad(edge, P(0.13, a, z * 0.078), P(0.18, a, z * 0.076), P(0.18, b, z * 0.076), P(0.13, b, z * 0.078), 0.012)
		end
		quad(steel, P(0.13, a, -0.07), P(0.13, b, -0.07), P(0.13, b, 0.07), P(0.13, a, 0.07), 0.012)
		quad(steel, P(0.33, a, -0.05), P(0.33, b, -0.05), P(0.33, b, 0.05), P(0.33, a, 0.05), 0.012)
	end
	store("MnStar_Steel", steel, STEEL, 20) store("MnStar_Edge", edge, EDGE, 20)
end

------------------------------------------------------------------ the head: the origin is between its eyes
if SET == "head" then
	local mask, azure, dark, red, gem, deep = {}, {}, {}, {}, {}, {}
	local ink = {}
	both(function(s)
		local function p(x, y, z) return V(x * s, y, z) end
		-- nose ridge, sharp as a beak
		local n0, n1, n2 = p(0, 1.15, -3.35), p(0, -1.05, -4.15), p(0, -1.6, -3.6)
		local s0, s1 = p(0.5, 0.95, -3.0), p(0.72, -1.35, -3.15)
		tri(mask, n0, s0, s1) tri(mask, n0, s1, n1) tri(mask, n1, s1, n2)
		-- cheekbones under the eyes, swept back to the ears
		local c0, c1, c2 = p(0.72, 0.42, -2.95), p(2.75, 1.0, -2.0), p(2.95, -0.25, -1.75)
		local c3 = p(1.75, -0.85, -2.75)
		tri(mask, s0, c0, s1) quad(mask, c0, c1, c2, c3) tri(mask, c0, c3, s1)
		-- the hollow of the cheek: dark, runs down to the corner of the mouth
		local h1, h2 = p(2.3, -2.2, -1.75), p(1.05, -2.75, -2.65)
		quad(dark, s1, c3, h1, h2) tri(dark, c3, c2, h1)
		-- the jaw: a long tapered plate, and the chin
		local j1, j2, k0, k1 = p(2.55, -1.9, -1.55), p(1.5, -4.05, -2.3), p(0, -4.75, -3.05), p(0.85, -4.5, -2.85)
		local m0, m1 = p(0, -2.15, -3.55), p(1.0, -2.45, -3.0)
		quad(mask, c2, j1, h1, c3 + p(0.6, -0.1, 0.1)) quad(mask, h1, j1, j2, h2)
		quad(mask, m0, m1, k1, k0) tri(mask, m1, h2, j2) tri(mask, m1, j2, k1)
		tri(mask, n2, s1, m1) tri(mask, n2, m1, m0)
		quad(mask, k0, k1, p(0.7, -4.4, -1.4), p(0, -4.6, -1.4)) quad(mask, k1, j2, p(1.4, -3.9, -1), p(0.7, -4.4, -1.4))
		-- the pits of the eyes
		quad(dark, p(0.35, 1.75, -2.75), p(3.3, 2.7, -1.6), p(2.85, 0.95, -1.85), p(0.55, 0.4, -2.85), 0.3)
		-- the eyes: slanted slivers, high at the outside
		leaf(red, 7, function(u) return bez(p(0.85, 0.72, -3.08), p(1.7, 0.95, -2.85), p(2.62, 1.78, -2.2), u) end, function(u) return 0.31 * sin(pi * min(1, u * 0.86 + 0.14)) ^ 0.7 end, V(0.3 * s, -1, 0), 0.5)
		-- the brow crest: one long horned sweep from the gem to above the temples
		local crest = function(u) return bez(p(0, 1.95, -3.75), p(3.6, 1.7, -3.1), p(5.9, 7.6, -0.6), u) end
		leaf(mask, 14, crest, function(u) return 0.82 * (1 - u) ^ 0.7 + 0.02 end, V(0, 1, -0.15), 0.42)
		leaf(deep, 12, function(u) return crest(u * 0.8) + p(0.05, 0.75 - 0.2 * u, 0.4) end, function(u) return 0.7 * (1 - u) ^ 0.7 + 0.02 end, V(0, 1, 0), 0.3)
		-- the helm: long cheek guards that frame the face
		plate(azure, { p(3.0, 2.9, -1.7), p(4.05, 2.7, -0.4), p(4.25, -1.2, -0.3), p(3.3, -4.6, -1.0), p(2.75, -2.1, -1.65), p(3.05, 0.2, -1.8) }, V(0.55 * s, 0, -0.83), 0.7)
		plate(deep, { p(4.0, 2.4, -0.2), p(5.0, 1.6, 1.0), p(5.1, -2.4, 1.0), p(4.1, -5.2, 0.2), p(3.9, -1.2, -0.2) }, V(0.75 * s, 0, -0.65), 0.7)
		stroke(ink, { p(3.35, 2.2, -1.72), p(3.55, -0.6, -1.6), p(3.2, -3.6, -1.42) }, 0.1, V(0.55 * s, 0, -0.83))
		-- lines on the mask
		stroke(ink, { p(0.52, 0.9, -3.12), p(0.78, -1.3, -3.28), p(1.08, -2.4, -3.1) }, 0.09, V(0.4 * s, 0, -0.9))
		stroke(ink, { p(1.02, -2.5, -3.1), p(0.9, -4.3, -2.98) }, 0.09, V(0.3 * s, 0, -0.95))
		stroke(ink, { p(0, -2.18, -3.68), p(1.0, -2.5, -3.12) }, 0.09, V(0, 0, -1))
		-- locks of flame down behind the helm
		for i, l in { { 4.4, 1.2, 1.2, 7.6, 3.0, 2.2, 8.6, 8.4, 2.0, 1.15 }, { 3.6, 3.0, 0.6, 6.8, 6.4, 1.4, 6.4, 11.6, 1.2, 1.3 }, { 4.6, -0.6, 1.8, 7.4, -0.4, 3, 9.2, 3.6, 3, 0.9 } } do
			leaf(i == 2 and azure or deep, 9, function(u) return bez(p(l[1], l[2], l[3]), p(l[4], l[5], l[6]), p(l[7], l[8], l[9]), u) end, function(u) return l[10] * (1 - u ^ 1.6) * (0.75 + 0.5 * sin(u * pi)) end, V(1, -0.4 * s, 0), 0.45)
		end
	end)
	-- the crown of flame: three rows, each lock bends in the wind
	local rows = {
		{ azure, 0.9, 2.3, 0, 7, 1.28, 1 }, { deep, 2.4, 3.0, 0.5, 6, 1.35, 1.12 }, { azure, 3.7, 2.8, 0, 5, 1.6, 1.3 } }
	for r, row in rows do
		for i = 1, row[5] do
			local k = (i - (row[5] + 1) / 2) / ((row[5] - 1) / 2) -- -1 .. 1
			local foot = V(k * 3.3, 2.6 + row[2] * 0.35 - abs(k) * 0.3, -2.5 + r * 0.95 + k * k * 1.7)
			local tall = (6.6 - 2.5 * k * k + ({ 0, 1.0, -0.5, 0.7, -0.8, 0.9, 0.1 })[i]) * row[7]
			local bend = (i % 2 == 0 and 1 or -1) * 0.75
			local tip = foot + V(k * 2.6 + bend * 0.5, tall, 0.9 + r * 0.45)
			local mid = foot + V(k * 3.3 - bend * 1.5, tall * 0.55, -0.55 + r * 0.2)
			leaf(row[1], 10, function(u) return bez(foot, mid, tip, u) end, function(u) return row[6] * (1 - u ^ 1.5) * (0.62 + 0.62 * sin(min(1, u * 1.35) * pi)) end, V(1, 0, 0.25 * k), 0.5)
			if r ~= 2 then stroke(ink, { bez(foot, mid, tip, 0.18) + V(0, 0, -0.68), bez(foot, mid, tip, 0.42) + V(0.1, 0, -0.72), bez(foot, mid, tip, 0.68) + V(0, 0, -0.45) }, 0.13, V(0, 0, -1)) end
		end
	end
	limb(azure, { { V(0, -3.4, 0.9), 2.6, 1.9 }, { V(0, 0, 0.7), 3.7, 2.3 }, { V(0, 3.2, 0.7), 3.6, 2.6 }, { V(0, 4.8, 0.8), 2, 1.5 } }, V(0, 0, 1), 12)
	-- the gem on the brow: a pentagon standing on its point, a diamond inside
	local g = V(0, 2.55, -4.1)
	local five, four = {}, {}
	for i = 1, 5 do local a = -pi / 2 + i * pi * 2 / 5 five[i] = g + V(cos(a) * 1.22, sin(a) * 1.32, 0) end
	for i = 1, 4 do local a = i * pi / 2 four[i] = g + V(cos(a) * 0.55, sin(a) * 0.86, -0.3) end
	local rim = {}
	for i = 1, 5 do local a = -pi / 2 + i * pi * 2 / 5 rim[i] = g + V(cos(a) * 1.55, sin(a) * 1.68, 0.18) end
	plate(gem, five, V(0, 0, -1), 0.4) plate(deep, rim, V(0, 0, -1), 0.4)
	local diamond = {} plate(diamond, four, V(0, 0, -1), 0.3)
	local dot = {} for k = 1, 10 do dot[k] = V(cos(k / 10 * pi * 2) * 0.34, -3.35 + sin(k / 10 * pi * 2) * 0.34, -3.42) end
	plate(dark, dot, V(0, 0, -1), 0.3)
	store("AzTitan_HeadMask", mask, PALE, 24) store("AzTitan_HeadAzure", azure, AZURE, 40) store("AzTitan_HeadDeep", deep, DEEP, 40)
	store("AzTitan_HeadDark", dark, INK) store("AzTitan_HeadEye", red, RED, 60) store("AzTitan_HeadGem", gem, "E9FBFF")
	store("AzTitan_HeadStone", diamond, "2F7BFF") store("AzTitan_HeadInk", ink, INK)
end

------------------------------------------------------------------ the body: the origin is on the ground under it, the head sits at (0, 21, -1)
if SET == "body" then
	local azure, pale, deep, ink = {}, {}, {}, {}
	limb(deep, { { V(0, -3, 0.4), 5.2, 3.6 }, { V(0, 4, 0.3), 5.6, 3.8 }, { V(0, 9.5, 0), 8.2, 4.6 }, { V(0, 13.2, 0.1), 8.8, 4.4 }, { V(0, 15.6, 0.5), 5.6, 3.4 }, { V(0, 17.6, 0.2), 2.9, 2.5 }, { V(0, 20, -0.2), 2.5, 2.2 } }, V(0, 0, 1), 16)
	both(function(s)
		local function p(x, y, z) return V(x * s, y, z) end
		-- layered breast plates
		plate(azure, { p(0.25, 14.8, -4.1), p(3.2, 16.3, -3.5), p(7.4, 15.2, -3.5), p(7.9, 11.4, -4.6), p(4.2, 9.2, -5.4), p(0.25, 9.9, -5.4) }, V(0.12 * s, 0.05, -1).Unit, 0.8)
		plate(azure, { p(0.25, 9.2, -5.1), p(4.2, 8.6, -5.0), p(7.2, 10.0, -4.2), p(6.4, 6.2, -4.3), p(3.4, 4.6, -4.7), p(0.25, 5.2, -4.9) }, V(0.12 * s, -0.05, -1).Unit, 0.8)
		plate(azure, { p(0.25, 4.7, -4.6), p(3.3, 4.1, -4.4), p(6.0, 5.5, -3.7), p(5.6, 1.4, -3.7), p(0.25, 0.2, -4.4) }, V(0.12 * s, -0.05, -1).Unit, 0.8)
		-- a high collar, open at the throat
		plate(pale, { p(0.9, 14.6, -4.6), p(1.9, 14.6, -4.6), p(5.0, 18.8, -2.4), p(5.3, 20.6, -1.0), p(3.9, 20.0, -2.0), p(2.9, 18.0, -3.3) }, V(-0.3 * s, 0.25, -0.9).Unit, 0.6)
		stroke(ink, { p(3.4, 15.8, -4.5), p(4.5, 12.6, -5.6), p(4.1, 9.7, -6.1) }, 0.16, V(0, 0, -1))
		stroke(ink, { p(3.2, 8.3, -5.7), p(3.5, 6.8, -5.7), p(3.4, 5.1, -5.35) }, 0.16, V(0, 0, -1))
		-- the shoulder guards: three great bent leaves, each under the one above
		for i = 0, 2 do
			local L, T = pale, azure
			local top, tall = 22.6 - i * 5.1, 6.1
			local cols = 6
			local function at(c, h) -- c 0 (at the neck) .. 1 (outside), h 0 top .. 1 bottom
				local bow = sin(c * pi)
				local x = 5.6 + i * 0.75 + c * 7.6 + h * 1.5
				local y = top - h * tall + 0.9 * bow - c * 2.4
				local z = -0.4 - 1.9 * bow - 0.5 * i + c * 1.6 - h * 0.5
				return p(x, y, z)
			end
			for c = 1, cols do
				local a, b = (c - 1) / cols, c / cols
				quad(T, at(a, 0.12), at(b, 0.12), at(b, 1), at(a, 1), 0.42)
				quad(L, at(a, 0) + V(0, 0.15, -0.35), at(b, 0) + V(0, 0.15, -0.35), at(b, 0.15) + V(0, 0, -0.35), at(a, 0.15) + V(0, 0, -0.35), 0.5)
				quad(L, at(a, 0.96) + V(0, 0, -0.16), at(b, 0.96) + V(0, 0, -0.16), at(b, 1.0) + V(0, 0, -0.16), at(a, 1.0) + V(0, 0, -0.16), 0.3)
			end
			local face, F = V(0.1 * s, 0.1, -1), V(0, 0, -0.62)
			for _, c in { 0.34, 0.68 } do stroke(ink, { at(c, 0.17) + F, at(c, 0.55) + F, at(c, 0.93) + F }, 0.15, face) end
			stroke(ink, { at(0.03, 0.55) + F, at(0.34, 0.6) + F }, 0.14, face)
			stroke(ink, { at(0.68, 0.42) + F, at(0.97, 0.47) + F }, 0.14, face)
		end
	end)
	store("AzTitan_BodyAzure", azure, AZURE, 35) store("AzTitan_BodyPale", pale, PALE, 35) store("AzTitan_BodyDeep", deep, DEEP, 60) store("AzTitan_BodyInk", ink, INK)
end

------------------------------------------------------------------ an arm: Upper from the shoulder down -Y (length 8), Fore from the elbow along +Y to the
-- wrist (length 12.5) with the hand closed round the rim of a star. s = 1 the right one
if SET == "armR" or SET == "armL" then
	local s = SET == "armR" and 1 or -1
	local side = s == 1 and "R" or "L"
	local L = 1.45
	local function p(x, y, z) return V(x * s, y, z) end
	local up, upDeep = {}, {}
	limb(up, { { p(0, 0.9, 0), 1.8, 1.8 }, { p(0, -0.6, 0), 2.35, 2.3 }, { p(0, -3.5, 0), 2.1, 2.1 }, { p(0, -6.4, 0), 1.75, 1.8 }, { p(0, -8, 0), 1.6, 1.7 } }, V(0, 0, 1), 12)
	limb(upDeep, { { p(0, -4.6, 0), 2.3, 2.3 }, { p(0, -5.1, 0), 2.45, 2.45 }, { p(0, -5.7, 0), 2.3, 2.3 } }, V(0, 0, 1), 12)
	store("AzTitan_Upper" .. side, up, AZURE, 60) store("AzTitan_UpperBand" .. side, upDeep, PALE, 40)

	local fore, cuff, hand, ink = {}, {}, {}, {}
	p = function(x, y, z) return V(x * s, y < 0 and y or y < 11 and y * L or y + 11 * (L - 1), z) end
	-- the forearm under its sleeve of plate
	limb(fore, { { p(0, -1.6, 0), 1.2, 1.2 }, { p(0, -0.6, 0), 2.1, 2.0 }, { p(0, 1.6, 0), 2.45, 2.25 }, { p(0, 5.0, 0), 2.25, 2.05 }, { p(0, 8.4, 0), 1.75, 1.65 }, { p(0, 9.2, 0), 1.6, 1.5 } }, V(0, 0, 1), 14)
	-- elbow cop
	limb(cuff, { { p(0, 0.5, 0), 2.1, 2.0 }, { p(0, 0.7, 0), 2.55, 2.4 }, { p(0, 1.15, 0), 2.65, 2.5 }, { p(0, 1.35, 0), 2.2, 2.1 } }, V(0, 0, 1), 14, false)
	-- the flared gauntlet: opens towards the hand, bright rim
	limb(fore, { { p(0, 7.4, 0), 1.9, 1.8 }, { p(0, 9.0, 0), 2.15, 2.0 }, { p(0, 10.8, -0.1), 2.75, 2.45 } }, V(0, 0, 1), 14, false)
	limb(cuff, { { p(0, 10.4, -0.1), 2.62, 2.36 }, { p(0, 10.75, -0.1), 2.95, 2.65 }, { p(0, 11.35, -0.1), 2.95, 2.65 }, { p(0, 11.5, -0.1), 2.4, 2.15 } }, V(0, 0, 1), 14, false)
	limb(cuff, { { p(0, 6.9, 0), 2.0, 1.9 }, { p(0, 7.15, 0), 2.3, 2.15 }, { p(0, 7.6, 0), 2.3, 2.15 }, { p(0, 7.8, 0), 2.0, 1.9 } }, V(0, 0, 1), 14, false)
	-- an oval shield on its back, drawn with a double line
	local oval, inner = {}, {}
	for k = 1, 14 do local a = k / 14 * pi * 2
		oval[k] = p(cos(a) * 1.25, 4.4 + sin(a) * 2.1, -2.55 - 0.2 * cos(a) ^ 2 * -1 + (abs(cos(a)) ^ 2) * 0.55)
		inner[k] = p(cos(a) * 0.85, 4.4 + sin(a) * 1.55, -2.78 + (abs(cos(a)) ^ 2) * 0.3)
	end
	plate(cuff, oval, V(0, 0, -1), 0.5)
	inner[15] = inner[1] stroke(ink, inner, 0.13, V(0, 0, -1))
	for _, x in { -0.8, 0.8 } do stroke(ink, { p(x * 1.3, 8.0, -1.85), p(x * 1.55, 9.2, -2.12), p(x * 1.75, 10.3, -2.42) }, 0.17, V(0, 0, -1)) end
	stroke(ink, { p(-1.7, 6.2, -1.7), p(-1.2, 5.2, -2.1), p(-1.5, 2.6, -2.1), p(-1.9, 1.7, -1.8) }, 0.16, V(0, 0, -1))
	stroke(ink, { p(1.7, 6.2, -1.7), p(1.4, 5.0, -2.0), p(1.6, 3.4, -2.0) }, 0.16, V(0, 0, -1))
	-- the hand: a palm, four fingers over the steel, and the thumb behind it
	limb(hand, { { p(0, 11.0, 0), 1.15, 0.95 }, { p(0, 12.3, 0), 1.6, 1.0 }, { p(0, 13.8, 0), 1.85, 0.95 }, { p(0, 14.7, 0.1), 1.65, 0.75 } }, V(0, 0, 1), 12)
	for i = 0, 3 do
		local x = -1.35 + i * 0.9
		local long = ({ 1.5, 1.9, 1.95, 1.6 })[i + 1]
		local r = 0.47
		local a, b, c, d = p(x, 14.3, -0.25), p(x * 1.05, 15.3 + long * 0.25, -1.05), p(x * 1.02, 14.9 + long * 0.1, -2.15), p(x * 0.95, 13.6, -2.3)
		limb(hand, { { a, r, r }, { a:Lerp(b, 0.6), r, r }, { b, r * 1.08, r * 1.08 }, { b:Lerp(c, 0.55), r * 0.98, r * 0.98 }, { c, r, r }, { c:Lerp(d, 0.6), r * 0.88, r * 0.88 }, { d, r * 0.55, r * 0.55 } }, V(1, 0, 0.01), 8)
		if i > 0 then stroke(ink, { p(x - 0.45, 12.9, -1.2), p(x - 0.45, 14.2, -1.18), p(x - 0.45, 15.5, -1.75), p(x - 0.45, 15.35, -2.75), p(x - 0.45, 14.2, -2.98), p(x - 0.45, 13.75, -2.95) }, 0.15, V(0, 0.4, -1)) end
		stroke(ink, { p(x - 0.26, 13.75, -2.98), p(x, 13.5, -3), p(x + 0.26, 13.75, -2.98) }, 0.12, V(0, 0, -1))
	end
	local t0, t1, t2 = p(-1.2, 12.2, -0.4), p(-2.5, 13.2, -1.1), p(-1.6, 14.0, -2.3)
	limb(hand, { { t0, 0.6, 0.6 }, { t0:Lerp(t1, 0.6), 0.62, 0.62 }, { t1, 0.55, 0.55 }, { t1:Lerp(t2, 0.6), 0.5, 0.5 }, { t2, 0.28, 0.28 } }, V(0, 0, 1), 8)
	store("AzTitan_Fore" .. side, fore, AZURE, 60) store("AzTitan_Cuff" .. side, cuff, PALE, 45) store("AzTitan_Hand" .. side, hand, "7CCBFA", 60) store("AzTitan_ForeInk" .. side, ink, INK)
end

------------------------------------------------------------------ a wing: the origin is where it leaves the back, s = 1 to the right
if SET == "wingR" or SET == "wingL" then
	local s = SET == "wingR" and 1 or -1
	local side = s == 1 and "R" or "L"
	local function p(x, y, z) return V(x * s, y, z) end
	local azure, pale, deep, ink = {}, {}, {}, {}
	local bone = function(u) return bez(p(0, 0, 0), p(9, 15, 2.2), p(21, 17.5, 1.6), u) end
	local function feather(list, foot, tip, sag, w, z, line)
		local mid = foot:Lerp(tip, 0.5) + sag
		local d = (tip - foot).Unit
		local across = d:Cross(V(0, 0, 1)).Unit
		leaf(list, 9, function(u) return bez(foot, mid, tip, u) + V(0, 0, z) end, function(u) return w * (u < 0.72 and 0.62 + 0.38 * sin(u / 0.72 * pi / 2) or (1 - ((u - 0.72) / 0.28) ^ 1.9) + 0.02) end, across, 0.16, true)
		if line then stroke(ink, { bez(foot, mid, tip, 0.25) + V(0, 0, z - 0.24), bez(foot, mid, tip, 0.6) + V(0, 0, z - 0.24), bez(foot, mid, tip, 0.93) + V(0, 0, z - 0.2) }, 0.17, V(0, 0, -1)) end
	end
	-- long flight feathers: from straight down at the body to up and out at the tip of the wing
	for i = 0, 9 do
		local k = i / 9
		local foot = bone(0.1 + 0.88 * k)
		local a = math.rad(-82 + 128 * k ^ 1.15)
		local long = 11 + 6.5 * sin(k * pi * 0.75)
		feather(i % 2 == 0 and azure or deep, foot, foot + p(cos(a) * long, sin(a) * long, 0.6), p(1.3 * (1 - k), 1.6 * k + 0.3, 0), 1.75 - 0.25 * k, 1.1 + (i % 2) * 0.35, true)
	end
	for i = 0, 8 do -- the coverts over them
		local k = i / 8
		local foot = bone(0.06 + 0.86 * k)
		local a = math.rad(-86 + 116 * k)
		local long = 6.6 + 2.6 * sin(k * pi)
		feather(i % 2 == 0 and pale or azure, foot, foot + p(cos(a) * long, sin(a) * long, 0), p(0.6, 0.5, 0), 1.45, 0.1 + (i % 2) * 0.32, i % 2 == 0)
	end
	for i = 0, 8 do -- and the small ones
		local k = i / 8
		local foot = bone(0.03 + 0.88 * k)
		local a = math.rad(-88 + 100 * k)
		local long = 3.7 + 0.9 * sin(k * pi)
		feather(i % 2 == 0 and azure or deep, foot, foot + p(cos(a) * long, sin(a) * long, 0), p(0.3, 0.3, 0), 1.3, -0.75 + (i % 2) * 0.3)
	end
	-- the armoured edge of the wing
	leaf(pale, 14, function(u) return bone(u) + V(0, 0.25, -0.9) end, function(u) return 1.25 * (1 - u) ^ 0.45 + 0.05 end, V(-0.6 * s, 1, 0), 0.5)
	store("AzTitan_WingAzure" .. side, azure, AZURE, 25) store("AzTitan_WingPale" .. side, pale, PALE, 25) store("AzTitan_WingDeep" .. side, deep, DEEP, 25) store("AzTitan_WingInk" .. side, ink, INK)
end
bench:Destroy()
return SET .. " triangles drawn " .. tris
