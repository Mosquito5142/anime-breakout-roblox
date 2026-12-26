--!strict
-- What the hero pairs from wave 3 on leave on the street (server: FusionSpecials). PowerFX hands over its kit and gets
-- its `kinds` filled in. Painted with an ink edge, no Neon anywhere.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local FX = require(script.Parent:WaitForChild("FX"))
local Haunted = require(script.Parent:WaitForChild("HauntedProps"))
local Fusion = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Fusion"))
local ORIGIN = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig")).ARENA_ORIGIN
local FLAME = (ReplicatedStorage:WaitForChild("Kit"):WaitForChild("FX_Flame") :: BasePart).Size
local V, A = Vector3.new, CFrame.Angles
local WHITE, EDGE, BLACK = Color3.new(1, 1, 1), Color3.fromHex("140A1E"), Color3.fromHex("0B0712")
local rng = FX.Rng

return function(kit: any)
	local kinds, seen, lasting = kit.kinds, kit.seen, kit.lasting
	local hoop, mesh, box, play, up, celRing, celStar = kit.hoop, kit.mesh, kit.box, kit.play, kit.up, kit.celRing, kit.celStar
	local BONE = Color3.fromHex("F1EEE6")
	-- a stroke of paint on the ground or in the air: ink edge, colour, bone-white heart. draw(a, b, w)
	local function stroke(bag: { BasePart }, color: Color3): (Vector3, Vector3, number) -> ()
		local rows = { { box(bag, EDGE, 0), 1.55 }, { box(bag, color, 0), 1 }, { box(bag, BONE, 0), 0.34 } }
		return function(a, b, w)
			for i, l in rows do
				local p, mid = l[1] :: BasePart, V(0, i * 0.05, 0)
				p.Size = V(math.max(0.03, w * (l[2] :: number)), 0.08, (b - a).Magnitude * (1.04 - i * 0.04) + 0.05)
				p.CFrame = CFrame.lookAt((a + b) / 2 + mid, b + mid)
			end
		end
	end
	local function flash(life: number, make: ({ BasePart }) -> ((number) -> ())) -- draw(0..1), then gone
		local bag: { BasePart } = {}
		local draw = make(bag)
		play(life, function(k)
			draw(k)
		end, function()
			for _, p in bag do
				p:Destroy()
			end
		end)
	end

	function kinds.fusionClone(at: Vector3, color: Color3, d: any) -- a copy steps out of the smoke
		FX.Puffs(up(at, 2), 6, 4, 1.5, WHITE, 0.5, 2)
		celRing(CFrame.new(up(at, 0.5)), 0.6, d.Radius, color, 0.45)
		celStar(up(at, 3), 2.4, WHITE)
		FX.Sound("land", 1.5, 0.9)
	end

	function kinds.fusionCrater(at: Vector3, color: Color3, d: any) -- where the moon came down
		lasting(d.Id, function(bag)
			local c, r = up(at, 0.26), d.Radius
			local ASH, EMBER, HOT = Color3.fromHex("2A1016"), Color3.fromHex("FF7A2A"), Color3.fromHex("FFD9A0")
			local bowls = { box(bag, ASH, 0.15), box(bag, color:Lerp(EDGE, 0.55), 0.1), box(bag, EMBER, 0.15) }
			for _, q in bowls do
				(q :: Part).Shape = Enum.PartType.Cylinder
			end
			local ink, rim = mesh(bag, "FX_Shock", EDGE, 0), mesh(bag, "FX_Shock", color, 0)
			local stones, fires, rays = {}, {}, {}
			for i = 1, 16 do -- a wall of broken road round it
				local a = i / 16 * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
				local q = box(bag, i % 3 == 0 and Color3.fromHex("5A4148") or Color3.fromHex("3B2A32"), 0)
				q.Size = V(rng:NextNumber(1.6, 3), rng:NextNumber(0.8, 1.7), rng:NextNumber(1, 1.7))
				stones[i] = { q = q, cf = CFrame.new(c + V(math.cos(a), 0, math.sin(a)) * r) * A(0, -a + math.pi / 2, 0) * A(rng:NextNumber(0.3, 0.7), 0, rng:NextNumber(-0.2, 0.2)) }
			end
			for i = 1, 8 do
				local a = i / 8 * math.pi * 2 + 0.3
				rays[i] = { draw = stroke(bag, EMBER), dir = V(math.cos(a), 0, math.sin(a)) }
			end
			for i = 1, 10 do
				local a, far = i / 10 * math.pi * 2, i % 2 == 0 and 0.72 or 0.42
				fires[i] = {
					at = c + V(math.cos(a), 0, math.sin(a)) * r * far, h = rng:NextNumber(1.1, 1.9), beat = rng:NextNumber(0, 6),
					outer = mesh(bag, "FX_Flame", i % 3 == 0 and EMBER or color, 0.1), heart = mesh(bag, "FX_Flame", HOT, 0.05),
				}
			end
			return function(k, e)
				for i, q in bowls do
					local w = r * 2 * ({ 1, 0.72, 0.3 + 0.03 * math.sin(e * 5) })[i] * k + 0.05
					q.Size, q.CFrame = V(0.08, w, w), CFrame.new(c + V(0, i * 0.04, 0)) * A(0, 0, math.pi / 2)
				end
				hoop(ink, c + V(0, 0.16, 0), r * k * 1.05, 0.2)
				hoop(rim, c + V(0, 0.22, 0), r * k * 0.97, 0.2)
				for _, s in stones do
					s.q.CFrame = s.cf - V(0, (1 - k) * 2.4, 0)
				end
				for _, q in rays do
					q.draw(c + q.dir * r * 0.18 + V(0, 0.18, 0), c + q.dir * r * (0.2 + 0.65 * k) + V(0, 0.18, 0), 0.34 * k)
				end
				for _, f in fires do
					local h = math.max(0.03, f.h * k * (1 + 0.22 * math.sin(e * 12 + f.beat)))
					f.outer.Size = FLAME * V(0.75 * k + 0.02, h, 0.75 * k + 0.02)
					f.outer.CFrame = CFrame.new(f.at + V(0, f.outer.Size.Y * 0.48, 0)) * A(0, e * 5 + f.beat, 0)
					f.heart.Size = FLAME * V(0.38 * k + 0.02, h * 0.6, 0.38 * k + 0.02)
					f.heart.CFrame = CFrame.new(f.at + V(0, f.heart.Size.Y * 0.48, 0.6)) * A(0, -e * 6 + f.beat, 0)
				end
			end
		end)
	end

	function kinds.fusionEcho(at: Vector3, color: Color3, d: any) -- the same fist once more, black this time
		local c = up(at, 8)
		flash(0.34, function(bag)
			local arms = {}
			for i = 1, 6 do
				local a = i / 6 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
				arms[i] = { ink = box(bag, BLACK, 0), hot = box(bag, color, 0), way = V(math.cos(a), math.sin(a), 0), bend = rng:NextNumber(-0.7, 0.7) }
			end
			return function(k)
				local far, w = d.Radius * (0.4 + 0.6 * (1 - (1 - k) ^ 3)), 1 - k
				for i, q in arms do
					local a, b = c + q.way * far * 0.25 + V(0, 0, 4), c + (q.way + V(q.bend * -q.way.Y, q.bend * q.way.X, 0)) * far + V(0, 0, 4)
					local cf, len = CFrame.lookAt((a + b) / 2, b), (b - a).Magnitude
					q.ink.Size, q.ink.CFrame = V(1.1 * w + 0.02, 1.1 * w + 0.02, len), cf
					q.hot.Size, q.hot.CFrame = V(0.42 * w + 0.02, 0.42 * w + 0.02, len * 1.05), cf + V(0, 0, 0.6)
				end
			end
		end)
		celRing(CFrame.new(c + V(0, 0, 3)) * A(math.pi / 2, 0, 0), 1, d.Radius, color, 0.32)
		celStar(c + V(0, 0, 5), d.Radius * 0.55, BLACK)
		celStar(c + V(0, 0, 5.6), d.Radius * 0.36, color:Lerp(WHITE, 0.6))
		FX.Sound("punch", 0.75, 1.1)
		FX.Shake(0.7)
	end

	function kinds.fusionSword(at: Vector3, color: Color3, d: any) -- one of the covenant's swords, waiting for a ball
		lasting(d.Id, function(bag)
			local m = Instance.new("Model")
			m.Name, m.Parent = "FusionFX", FX.Folder
			table.insert(bag, m :: any)
			local draw = Haunted.Sword(m)
			local ink, rim = mesh(bag, "FX_Ring", EDGE, 0), mesh(bag, "FX_Ring", color, 0)
			local c = up(at, 0.3)
			local lean = A(0, rng:NextNumber(0, 6), 0) * A(0.14, 0, 0)
			return function(k, e)
				local drop = math.max(0, 1 - e / 0.22)
				draw(CFrame.new(c + V(0, 5.4 + 24 * drop - 5 * (1 - k) * (e > 0.4 and 1 or 0), 0)) * lean * A(-math.pi / 2, 0, 0), 2.5)
				local r = 2.6 * k * (1 + 0.07 * math.sin(e * 5))
				hoop(ink, c, r * 1.12, -e * 1.5)
				hoop(rim, c + V(0, 0.08, 0), r, e * 1.5)
			end
		end)
	end
	local function out(id: string) -- used up: its picture does not wait
		if seen[id] then
			seen[id] = -math.huge
		end
	end
	function kinds.fusionSwordCut(at: Vector3, color: Color3, d: any) -- picked up: it leaves for the boss
		out(d.Id)
		local a, b: Vector3 = up(at, 3), up(d.To, 9) + V(0, 0, 6)
		flash(0.4, function(bag)
			local m = Instance.new("Model")
			m.Name, m.Parent = "FusionFX", FX.Folder
			table.insert(bag, m :: any)
			local draw, slash = Haunted.Sword(m), stroke(bag, color)
			return function(k)
				local go = math.min(1, k / 0.45)
				local tip = a:Lerp(b, go * go)
				draw(k < 0.45 and CFrame.lookAt(tip, b + V(0, 0, -0.01)) or nil, 2.6)
				local w = k < 0.45 and 0 or 1.5 * (1 - (k - 0.45) / 0.55)
				slash(b + V(-8, 5, 0), b + V(8, -5, 0), w)
			end
		end)
		celRing(CFrame.new(up(at, 0.6)), 0.6, 6, color, 0.35)
		celStar(up(at, 3.4), 2.6, BONE)
		FX.Sound("steel", 1.3, 0.9)
		task.delay(0.18, FX.Sound, "slash", 1, 1)
	end

	function kinds.fusionSlashMark(at: Vector3, color: Color3, d: any) -- a cut that has not closed
		lasting(d.Id, function(bag)
			local c = up(at, 0.32)
			local one, two = stroke(bag, color), stroke(bag, color)
			local ring = mesh(bag, "FX_Ring", color, 0.35)
			return function(k, e)
				local w, l = 0.75 * k * (1 + 0.14 * math.sin(e * 9)), 4.4 * k
				one(c + V(-l, 0, -l * 0.7), c + V(l, 0, l * 0.7), w)
				two(c + V(l, 0.05, -l * 0.7), c + V(-l, 0.05, l * 0.7), w)
				hoop(ring, c, 4.9 * k, e)
			end
		end)
	end
	function kinds.fusionCross(at: Vector3, color: Color3, d: any) -- and what comes out of it
		local c = up(at, 3.2)
		flash(0.3, function(bag)
			local one, two = stroke(bag, color), stroke(bag, color)
			return function(k)
				local l, w = d.Radius * (0.7 + 0.5 * k), 1.2 * (1 - k * k)
				one(c + V(-l, 0, -l * 0.8), c + V(l, 0, l * 0.8), w)
				two(c + V(l, 0.1, -l * 0.8), c + V(-l, 0.1, l * 0.8), w)
			end
		end)
		celRing(CFrame.new(up(at, 0.6)), 1, d.Radius, color, 0.3)
		FX.Sound("slash", 1.1 + rng:NextNumber(0, 0.3), 0.9)
		FX.Shake(0.3)
	end

	local function wheelAt(bag: { BasePart }, color: Color3): (Vector3, number, number) -> () -- eight spokes, lying flat
		local ink, rim, hub = mesh(bag, "FX_Ring", EDGE, 0), mesh(bag, "FX_Ring", color, 0), mesh(bag, "FX_Ring", BONE, 0)
		local spokes, knobs = {}, {}
		for i = 1, 4 do
			spokes[i] = stroke(bag, color)
		end
		for i = 1, 8 do
			knobs[i] = box(bag, i % 2 == 0 and BONE or color, 0)
		end
		return function(c, r, turn)
			hoop(ink, c, r * 1.05, turn)
			hoop(rim, c + V(0, 0.1, 0), r * 0.97, turn)
			hoop(hub, c + V(0, 0.34, 0), r * 0.3, -turn)
			for i, draw in spokes do
				local a = turn + i / 4 * math.pi
				local way = V(math.cos(a), 0, math.sin(a)) * r * 0.98
				draw(c - way + V(0, 0.12, 0), c + way + V(0, 0.12, 0), 0.075 * r)
			end
			for i, q in knobs do
				local a = turn + i / 8 * math.pi * 2
				q.Size = V(0.2, 0.09, 0.2) * r
				q.CFrame = CFrame.new(c + V(math.cos(a), 0.05, math.sin(a)) * r * 1.08) * A(0, -a + math.pi / 4, 0)
			end
		end
	end
	function kinds.fusionWheel(at: Vector3, color: Color3, d: any) -- the guardian behind the shields: a line that will not let a ball through
		lasting(d.Id, function(bag)
			local c, half = up(at, 0.35), d.Width / 2
			local line, wheel = stroke(bag, color), wheelAt(bag, color)
			return function(k, e)
				line(c - V(half * k, 0, 0), c + V(half * k, 0, 0), 0.4 * k)
				local step = math.floor(e / 0.6) + math.min(1, (e % 0.6) / 0.14) -- it clicks round, an eighth at a time
				wheel(c + V(0, 0.2, 0), 3.4 * k, step * math.pi / 4)
			end
		end)
	end
	function kinds.fusionWheelSave(at: Vector3, color: Color3, d: any)
		if d.Last then
			out("GuardWheel")
		end
		flash(0.55, function(bag)
			local wheel = wheelAt(bag, color)
			return function(k)
				wheel(up(at, 1), d.Radius * (0.35 + 0.65 * (1 - (1 - k) ^ 3)) * (1 - math.max(0, k - 0.7) / 0.3), k * math.pi)
			end
		end)
		celRing(CFrame.new(up(at, 0.6)), 1, d.Radius * 1.2, color, 0.45)
		celStar(up(at, 4), d.Radius * 0.4, WHITE)
		FX.Sound("tick", 0.6, 1.8)
		FX.Sound("steel", 0.8, 1)
		FX.Shake(0.8)
	end

	------------------------------------------------------------------ wave 4
	local ICE, DEEP = Color3.fromHex("CFF1FF"), Color3.fromHex("5FA9D8")
	local EMBER, HOT = Color3.fromHex("FF7A2A"), Color3.fromHex("FFE2A8")
	-- a crooked stroke with an ink edge; draw(k) 0..1, it thins out
	local function jag(bag: { BasePart }, a: Vector3, b: Vector3, color: Color3, w: number, bend: number): (number) -> ()
		local n = math.clamp(math.floor((b - a).Magnitude / 3.2), 2, 7)
		local at, parts = { a }, {}
		for i = 1, n do
			at[i + 1] = i == n and b or a:Lerp(b, i / n) + V(rng:NextNumber(-bend, bend), rng:NextNumber(-bend, bend) * 0.5, rng:NextNumber(-bend, bend))
			parts[i] = { box(bag, EDGE, 0), box(bag, color, 0), box(bag, BONE, 0) }
		end
		return function(k)
			local thick = w * (1 - k * k)
			for i, row in parts do
				local p, q = at[i], at[i + 1]
				for j, l in row do
					local t = math.max(0.02, thick * (j == 1 and 1.9 or j == 2 and 1.05 or 0.4))
					l.Size, l.CFrame = V(t, t, (q - p).Magnitude + thick * 0.5), CFrame.lookAt((p + q) / 2, q + V(0, 0, 0.001)) + V(0, j * 0.32, 0)
				end
			end
		end
	end

	function kinds.fusionBoom(at: Vector3, color: Color3, d: any) -- one link of the chain
		local c, r = up(at, 2), d.Radius
		flash(0.42, function(bag)
			local balls = {}
			for i, l: any in { { 1.1, EDGE }, { 1, color }, { 0.72, HOT }, { 0.4, WHITE } } do
				local q = box(bag, l[2], 0)
				q.Shape = Enum.PartType.Ball
				balls[i] = { q = q, w = l[1] }
			end
			return function(k)
				local open = 1 - (1 - k) ^ 4
				for i, l in balls do -- each shell a little higher, the lens looks down on it; the rim goes first, the white last
					local w = r * 1.35 * l.w * open * (1 - math.clamp((k - 0.28 - i * 0.09) / 0.36, 0, 1) ^ 2)
					l.q.Size, l.q.CFrame = V(1, 1, 1) * math.max(0.05, w), CFrame.new(c + V(0, (i - 1) * r * 0.13, (i - 1) * r * 0.07))
				end
			end
		end)
		celRing(CFrame.new(up(at, 0.5)), 1, r * 1.08, EDGE, 0.4)
		celRing(CFrame.new(up(at, 0.62)), 1, r, color, 0.42)
		celStar(up(at, 6), r * 0.75, HOT)
		FX.Puffs(up(at, 1), 6, r * 0.9, 1.9, Color3.fromHex("5B4640"), 0.7, 4)
		FX.Rubble(up(at, 0.2), 5, r, Color3.fromHex("4A3A36"))
		FX.Sound("blast", 0.9 + rng:NextNumber(0, 0.35), 1)
		FX.Shake(0.9)
	end

	function kinds.fusionFrost(at: Vector3, color: Color3, d: any) -- half the field holds its breath
		lasting(d.Id, function(bag)
			local c, w, depth = up(at, 0.24), d.Width, 25
			local rim, plate = box(bag, DEEP, 0.1), box(bag, ICE, 0.35)
			local lines, spikes = {}, {}
			for i = 1, 7 do -- the cracks every sheet of ice has
				local a = rng:NextNumber(0, math.pi * 2)
				local p = c + V(rng:NextNumber(-0.38, 0.38) * w, 0.14, rng:NextNumber(-0.38, 0.38) * depth)
				local q = p + V(math.cos(a), 0, math.sin(a)) * rng:NextNumber(4, 9)
				lines[i] = { q = box(bag, WHITE, 0.1), a = p, b = V(math.clamp(q.X, c.X - w / 2 + 0.6, c.X + w / 2 - 0.6), p.Y, math.clamp(q.Z, c.Z - depth / 2 + 0.6, c.Z + depth / 2 - 0.6)) }
			end
			for i = 1, 18 do -- a crown of ice along the edge
				local u = (i - 0.5) / 18
				local long = i % 2 == 0
				local p = long and c + V((u - 0.5) * w, 0, depth / 2) or c + V(d.Side * w * 0.485, 0, (u - 0.5) * depth)
				local q = Instance.new("WedgePart")
				q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery, q.CastShadow = true, false, false, false, false
				q.Material, q.Color, q.Name, q.Parent = Enum.Material.SmoothPlastic, i % 3 == 0 and color or ICE, "FusionFX", FX.Folder
				table.insert(bag, q)
				spikes[i] = { q = q, cf = CFrame.new(p) * A(0, rng:NextNumber(0, 6), 0) * A(rng:NextNumber(-0.25, 0.25), 0, rng:NextNumber(-0.25, 0.25)), h = rng:NextNumber(1.6, 3.4) }
			end
			return function(k, e)
				local beat = 1 + 0.012 * math.sin(e * 9)
				rim.Size, rim.CFrame = V(w * k * beat, 0.08, (depth + 0.9) * k * beat), CFrame.new(c)
				plate.Size, plate.CFrame = V((w - 0.9) * k, 0.1, depth * k), CFrame.new(c + V(0, 0.06, 0))
				for _, l in lines do
					local b = l.a:Lerp(l.b, k)
					l.q.Size, l.q.CFrame = V(0.22 * k + 0.02, 0.06, (b - l.a).Magnitude + 0.05), CFrame.lookAt((l.a + b) / 2, b + V(0, 0, 0.001))
				end
				for _, s in spikes do
					local h = s.h * k + 0.05
					s.q.Size, s.q.CFrame = V(0.9 * k + 0.03, h, 1.1 * k + 0.03), s.cf * CFrame.new(0, h * 0.45, 0)
				end
			end
		end)
	end
	function kinds.fusionShatter(at: Vector3, color: Color3, d: any) -- and lets go
		out(d.Id)
		local spots: { Vector3 } = d.At
		flash(0.75, function(bag)
			local list = {}
			for _, p in spots do
				for i = 1, 5 do
					local a = rng:NextNumber(0, math.pi * 2)
					table.insert(list, {
						q = box(bag, i % 3 == 0 and WHITE or i % 3 == 1 and ICE or color, 0), from = up(p, 1.4), way = V(math.cos(a), 0, math.sin(a)) * rng:NextNumber(2.5, 7),
						high = rng:NextNumber(3, 8), size = V(rng:NextNumber(0.5, 1.2), rng:NextNumber(0.25, 0.5), rng:NextNumber(1, 2.4)), spin = rng:NextNumber(4, 11), turn = a,
					})
				end
			end
			return function(k)
				for _, s in list do
					s.q.Size = s.size * math.max(0.03, 1 - k ^ 3)
					s.q.CFrame = CFrame.new(s.from + s.way * (1 - (1 - k) ^ 2) + V(0, s.high * 4 * k * (1 - k) - k * 1.2, 0)) * A(s.spin * k, s.turn, s.spin * k * 0.7)
				end
			end
		end)
		celRing(CFrame.new(up(at, 0.5)), 2, d.Radius * 1.5, WHITE, 0.45)
		celRing(CFrame.new(up(at, 0.7)), 1, d.Radius * 1.25, color, 0.55)
		celRing(CFrame.new(up(at, 0.9)), 1, d.Radius * 0.8, EMBER, 0.4) -- the heat that did it
		celStar(up(at, 7), 9, WHITE)
		FX.Sound("ice", 0.7, 1.7)
		FX.Sound("blast", 0.8, 1.2)
		FX.Shake(1.6)
	end

	function kinds.fusionIceLane(at: Vector3, color: Color3, d: any) -- a slide from the shields up to the boss
		lasting(d.Id, function(bag)
			local a: Vector3, b: Vector3 = up(at, 0.26), up(d.To, 0.26)
			local mid, len, w = (a + b) / 2, (b - a).Magnitude, d.Width
			local ink, sheet, shine = box(bag, DEEP, 0.05), box(bag, ICE, 0.25), box(bag, WHITE, 0.2)
			local arrows = {}
			for i = 1, 9 do
				arrows[i] = { box(bag, color, 0), box(bag, color, 0) }
			end
			return function(k, e)
				ink.Size, ink.CFrame = V(w * 1.1 * k + 0.03, 0.08, len), CFrame.new(mid)
				sheet.Size, sheet.CFrame = V(w * k + 0.03, 0.1, len), CFrame.new(mid + V(0, 0.05, 0))
				shine.Size, shine.CFrame = V(w * 0.1 * k + 0.02, 0.1, len), CFrame.new(mid + V(-w * 0.32 * k, 0.09, 0))
				for i, pairOf in arrows do -- they run the way it speeds a ball up
					local u = ((i - 1) / 9 + e * 0.32) % 1
					local p = a:Lerp(b, u) + V(0, 0.16, 0)
					local s = k * math.min(1, u * 8, (1 - u) * 8)
					for j, q in pairOf do
						local side = j == 1 and -1 or 1
						q.Size, q.CFrame = V(0.45 * s + 0.02, 0.08, w * 0.42 * s + 0.02), CFrame.new(p + V(side * w * 0.14 * s, 0, 0)) * A(0, side * 0.75, 0)
					end
				end
			end
		end)
	end
	function kinds.fusionWaltz(_: Vector3, _: Color3, d: any) -- ice and fire, once round the figure eight
		flash(d.Time + 0.5, function(bag)
			local N, ribbons = 26, {}
			for i, color in { DEEP, EMBER } do
				local list = {}
				for j = 1, N do
					list[j] = stroke(bag, i == 1 and (j % 2 == 0 and ICE or color) or (j % 2 == 0 and HOT or color))
				end
				local ball = box(bag, i == 1 and ICE or EMBER, 0)
				ball.Shape = Enum.PartType.Ball
				ribbons[i] = { list = list, ball = ball }
			end
			local function on(u: number, i: number): Vector3 -- they lean to either side of the line and cross on it
				local x, z = Fusion.Waltz(u)
				local x2, z2 = Fusion.Waltz(u + 0.004)
				local go = V(x2 - x, 0, z2 - z).Unit
				local lean = math.sin(u * math.pi * 14) * d.Width * 0.38 * (i == 1 and 1 or -1)
				return V(ORIGIN.X + x + go.Z * lean, ORIGIN.Y + 3.4, ORIGIN.Z + z - go.X * lean)
			end
			return function(k)
				local t = k * (d.Time + 0.5)
				local head = d.Share * math.min(1, t / d.Time)
				local tail = d.Share * math.clamp((t - 0.32) / (d.Time + 0.1), 0, 1)
				for i, r in ribbons do
					for j, draw in r.list do
						local a, b = tail + (head - tail) * (j - 1) / N, tail + (head - tail) * j / N
						draw(on(a, i), on(b, i), head - tail < 0.002 and 0.02 or (0.35 + 1.15 * j / N) * (1 - k ^ 6))
					end
					local size = 3 * (t < d.Time and 1 or math.max(0.02, 1 - (t - d.Time) / 0.2))
					r.ball.Size, r.ball.CFrame = V(size, size, size), CFrame.new(on(head, i))
				end
			end
		end)
		FX.Sound("ice", 1, 1)
		FX.Sound("fireWhoosh", 0.9, 1.1)
		FX.Shake(0.5)
	end

	function kinds.fusionRiver(_: Vector3, color: Color3, d: any) -- the way the wyrm took is still wet
		lasting(d.Id, function(bag)
			local N, reach = 30, Fusion.RIVER_REACH
			local NAVY, FOAM, GOLD = Color3.fromHex("123A5C"), Color3.fromHex("E6F8FA"), Color3.fromHex("FFE45C")
			local function mid(z: number, side: number): Vector3 -- `side`: how far to its right, in studs
				local x, slope = Fusion.River(z)
				local n = V(1, 0, -slope).Unit
				return V(ORIGIN.X + x, ORIGIN.Y + 0.24, ORIGIN.Z + z) + n * side
			end
			local bed, waves, sparks = {}, {}, {}
			for i = 1, N do
				local a, b = reach - (i - 1) / N * 2 * reach, reach - i / N * 2 * reach
				local p, q = mid(a, 0), mid(b, 0)
				bed[i] = { ink = box(bag, NAVY, 0), water = box(bag, i % 2 == 0 and color or color:Lerp(NAVY, 0.12), 0.08), cf = CFrame.lookAt((p + q) / 2, q), len = (q - p).Magnitude * 1.16, at = i / N }
			end
			for i = 1, 16 do
				waves[i] = { q = box(bag, i % 4 == 0 and color:Lerp(FOAM, 0.5) or FOAM, 0), side = (i % 4 - 1.5) * d.Width * 0.27, at = i / 16 + rng:NextNumber(-0.02, 0.02) }
			end
			for i = 1, 6 do
				sparks[i] = { one = box(bag, GOLD, 0), two = box(bag, GOLD, 0), at = i / 6, beat = i * 0.37 }
			end
			return function(k, e)
				local shown = math.min(1, e / 0.45)
				for _, l in bed do
					local w = d.Width * k * math.clamp((shown - l.at) * 6 + 1, 0, 1)
					l.ink.Size, l.ink.CFrame = V(w * 1.16 + 0.03, 0.08, l.len), l.cf
					l.water.Size, l.water.CFrame = V(w + 0.03, 0.1, l.len), l.cf + V(0, 0.05, 0)
				end
				for _, l in waves do -- foam runs up it
					local u = (l.at + e * 0.16) % 1
					local z = reach - u * 2 * reach
					local p, q = mid(z, l.side), mid(z - 1.5, l.side + 0.25 * math.sin(e * 6 + l.at * 40))
					local s = k * math.min(1, u * 9, (1 - u) * 9) * (u < shown and 1 or 0)
					l.q.Size, l.q.CFrame = V(0.26 * s + 0.02, 0.08, (q - p).Magnitude * s + 0.02), CFrame.lookAt((p + q) / 2, q) + V(0, 0.13, 0)
				end
				for _, l in sparks do -- and it is charged
					local on = (e * 2.2 + l.beat) % 1 < 0.3 and k or 0
					local z = reach - ((l.at + math.floor(e * 2.2 + l.beat) * 0.29) % 1) * 2 * reach
					local p, q, r = mid(z, -1.7), mid(z - 1.3, 0.5), mid(z - 0.6, 1.8)
					l.one.Size, l.one.CFrame = V(0.36, 0.1, (q - p).Magnitude) * on + V(0.02, 0.02, 0.02), CFrame.lookAt((p + q) / 2, q) + V(0, 0.2, 0)
					l.two.Size, l.two.CFrame = V(0.28, 0.1, (r - q).Magnitude) * on + V(0.02, 0.02, 0.02), CFrame.lookAt((q + r) / 2, r) + V(0, 0.2, 0)
				end
			end
		end)
	end
	function kinds.fusionBolt(at: Vector3, color: Color3, d: any) -- out of a wet ball into a block
		local GOLD = Color3.fromHex("FFE45C")
		local a, b = up(at, 3), up(d.To, 2.8)
		flash(0.3, function(bag)
			return jag(bag, a, b, GOLD, 0.62, 1.3)
		end)
		celStar(up(d.To, 4), 2.6, GOLD)
		celRing(CFrame.new(up(d.To, 2.9)), 0.4, 3.2, color, 0.3)
		if d.First then
			celRing(CFrame.new(up(at, 0.6)), 0.6, 4.6, color, 0.35)
			FX.Sound("zap", 1.1 + rng:NextNumber(0, 0.35), 0.9)
			FX.Shake(0.3)
		end
	end
	------------------------------------------------------------------ wave 5
	-- a model of HauntedProps in the bag; `ink` = the outline round it
	local function group(bag: { BasePart }, name: string, ink: Color3?): Model
		local m = Haunted.Group(name, nil, 1, ink)
		table.insert(bag, m :: any)
		return m
	end
	local function orb(bag: { BasePart }, color: Color3): (Vector3, number) -> () -- ink, colour, a hot heart towards the lens
		local list = {}
		for i, l: any in { { 1.16, EDGE }, { 1, color }, { 0.68, HOT }, { 0.36, WHITE } } do
			local q = box(bag, l[2], 0)
			q.Shape = Enum.PartType.Ball
			list[i] = { q = q, w = l[1] }
		end
		return function(at, w)
			for i, l in list do
				local s = math.max(0.03, w * l.w)
				l.q.Size, l.q.CFrame = V(s, s, s), CFrame.new(at + V(0, (i - 1) * 0.16, (i - 1) * 0.08) * w)
			end
		end
	end

	function kinds.fusionWishOrb(at: Vector3, color: Color3, d: any) -- the wish hangs over the street until somebody decides
		lasting(d.Id, function(bag)
			local ball = orb(bag, color)
			local ink, rim = mesh(bag, "FX_Ring", EDGE, 0), mesh(bag, "FX_Ring", color, 0)
			local motes = {}
			for i = 1, 8 do
				motes[i] = box(bag, i % 2 == 0 and WHITE or color, 0)
			end
			return function(k, e)
				local c = up(at, 5 + 0.4 * math.sin(e * 3))
				ball(c, 3.4 * k * (1 + 0.06 * math.sin(e * 9)))
				hoop(ink, up(at, 0.3), 4.6 * k, e)
				hoop(rim, up(at, 0.38), 4.3 * k, e)
				for i, q in motes do -- what everybody gives runs into it
					local u = (e * 0.8 + i / 8) % 1
					local a = i / 8 * math.pi * 2 + u * 2
					local s = 0.55 * k * math.sin(u * math.pi)
					q.Size = V(s, s, s) + V(0.02, 0.02, 0.02)
					q.CFrame = CFrame.new(c + V(math.cos(a), -0.3, math.sin(a)) * 7 * (1 - u)) * A(u * 5, a, 0)
				end
			end
		end)
	end
	function kinds.fusionWish(at: Vector3, color: Color3, d: any) -- granted
		out(d.Id)
		local tone = d.Heart and Color3.fromHex("FF6B7E") or color
		flash(0.7, function(bag)
			local ball, column, core = orb(bag, tone), box(bag, tone, 0.1), box(bag, WHITE, 0.1)
			return function(k)
				local w = 3.4 * (1 + 1.3 * k) * (1 - k ^ 3)
				ball(up(at, 5 + k * 9), w)
				local thin = math.max(0.02, 2.6 * (1 - k))
				column.Size, column.CFrame = V(thin, 26 * k + 0.05, thin), CFrame.new(up(at, 13 * k))
				core.Size, core.CFrame = V(thin * 0.45, 26 * k + 0.05, thin * 1.05), column.CFrame
			end
		end)
		celRing(CFrame.new(up(at, 0.5)), 1, 13, tone, 0.6)
		celStar(up(at, 7), 6, WHITE)
		FX.Sound("chime", 1, 1.4)
		FX.Sound("charge", 1.3, 0.8)
	end

	function kinds.fusionNova(at: Vector3, color: Color3, d: any) -- two stars, one sky
		local r, SUN = d.Radius, Color3.fromHex("FFC22E")
		flash(0.85, function(bag)
			local one, two, both = orb(bag, color), orb(bag, SUN), orb(bag, color:Lerp(SUN, 0.5))
			local ink, rim, inner = mesh(bag, "FX_Shock", EDGE, 0), mesh(bag, "FX_Shock", color, 0), mesh(bag, "FX_Shock", SUN, 0)
			local rays = {}
			for i = 1, 14 do
				local a = i / 14 * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
				rays[i] = { draw = stroke(bag, i % 2 == 0 and color or SUN), way = V(math.cos(a), 0, math.sin(a)), far = rng:NextNumber(0.6, 1) }
			end
			return function(k)
				local meet = math.min(1, k / 0.22)
				local a, c = k * 26, up(at, 4)
				local side = V(math.cos(a), 0, math.sin(a)) * 7 * (1 - meet)
				one(c + side, meet < 1 and 3.4 or 0)
				two(c - side, meet < 1 and 3.4 or 0)
				local go = math.clamp((k - 0.2) / 0.8, 0, 1)
				local open = 1 - (1 - go) ^ 3
				both(c, go > 0 and 9 * open * (1 - go ^ 3) + 0.03 or 0)
				hoop(ink, up(at, 0.5), r * open * 1.04, 0)
				hoop(rim, up(at, 0.65), r * open, 0)
				hoop(inner, up(at, 0.8), r * open * 0.72, 0)
				for _, q in rays do
					q.draw(up(at, 0.9) + q.way * r * q.far * open * open, up(at, 0.9) + q.way * r * q.far * open, 1.1 * (1 - go))
				end
			end
		end)
		task.delay(0.18, function()
			celStar(up(at, 7), 11, WHITE)
			FX.Puffs(up(at, 1), 10, r * 0.6, 2, Color3.fromHex("E8D8CC"), 0.7, 3)
			FX.Sound("boom", 0.7, 1.6)
			FX.Sound("energyBlast", 0.8, 1.2)
			FX.Shake(1.6)
		end)
	end

	function kinds.fusionStrip(at: Vector3, color: Color3, d: any) -- the storm pulls the armour off, the black blade does the rest
		local STEEL, spots = Color3.fromHex("AEB6C8"), d.At :: { Vector3 }
		flash(0.9, function(bag)
			local plates, winds = {}, {}
			for _, p in spots do
				for i = 1, 4 do
					local a = i / 4 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
					table.insert(plates, { ink = box(bag, EDGE, 0), q = box(bag, i % 2 == 0 and STEEL or STEEL:Lerp(EDGE, 0.25), 0), from = up(p, 1.6), way = V(math.cos(a), 0, math.sin(a)), turn = a, high = rng:NextNumber(4, 8) })
				end
			end
			for i = 1, 3 do
				winds[i] = { ink = mesh(bag, "FX_Swirl", EDGE, 0), q = mesh(bag, "FX_Swirl", i == 2 and WHITE or color, 0) }
			end
			local base = winds[1].q.Size / math.max(winds[1].q.Size.X, 0.01)
			local cut = { box(bag, EDGE, 0), box(bag, BLACK, 0), box(bag, color, 0) }
			return function(k)
				for _, s in plates do
					local cf = CFrame.new(s.from + s.way * 6 * (1 - (1 - k) ^ 2) + V(0, s.high * 4 * k * (1 - k) - 1.4 * k, 0)) * A(k * 9, s.turn, k * 7)
					local w = math.max(0.02, 1 - k ^ 4)
					s.q.Size, s.q.CFrame = V(2.3, 0.3, 1.5) * w, cf
					s.ink.Size, s.ink.CFrame = V(2.6, 0.22, 1.8) * w, cf
				end
				for i, s in winds do
					local r = d.Radius * 1.3 * (1 - 0.7 * k) * (0.5 + i * 0.22) * math.min(1, (1 - k) * 4)
					s.q.Size, s.q.CFrame = base * V(1, 0.3, 1) * r + V(0.02, 0.02, 0.02), CFrame.new(up(at, 0.6 + i * 0.5)) * A(0, -k * 9 - i * 2, 0)
					s.ink.Size, s.ink.CFrame = s.q.Size * V(1.04, 0.6, 1.04), s.q.CFrame - V(0, 0.2, 0)
				end
				local go = math.clamp((k - 0.35) / 0.3, 0, 1) -- one cut from the top left to the bottom right
				local w = k < 0.35 and 0 or 2.4 * (1 - math.clamp((k - 0.6) / 0.4, 0, 1))
				local a, b = up(at, 5) + V(-24, 0, -13), up(at, 5) + V(24, 0, 13)
				local tip = a:Lerp(b, go)
				for i, q in cut do
					q.Size = V(math.max(0.02, w * ({ 1.5, 1.05, 0.28 })[i]), 0.1, (tip - a).Magnitude + 0.05)
					q.CFrame = CFrame.lookAt((a + tip) / 2, b) + V(0, i * 0.1, 0)
				end
			end
		end)
		for _, p in spots do
			celStar(up(p, 4), 3.4, color)
		end
		FX.Sound("wind", 0.8, 1.5, 1)
		task.delay(0.3, function()
			FX.Sound("cleave", 0.8, 1.3)
			FX.Sound("steel", 0.7, 1.2)
			FX.Shake(1.4)
		end)
	end
	function kinds.fusionGale(at: Vector3, color: Color3, d: any) -- wind behind the shields: it runs from one edge to the other
		lasting(d.Id, function(bag)
			local c, half, N = up(at, 0.35), d.Width / 2, 20
			local rows = {}
			for i = 1, 3 do
				rows[i] = {}
				for j = 1, N do
					rows[i][j] = { box(bag, EDGE, 0), box(bag, i == 2 and BONE or color, 0) }
				end
			end
			return function(k, e)
				for i, row in rows do
					local function on(x: number): Vector3
						return c + V(x, 0.1 * i, (i - 2) * 0.95 + 0.75 * math.sin(x * 0.42 - e * 7 + i * 1.7))
					end
					for j, l in row do
						local a, b = on(half * (2 * (j - 1) / N - 1) * k), on(half * (2 * j / N - 1) * k)
						local gust = 0.24 + 0.26 * math.max(0, math.sin(j * 0.9 - e * 9 + i * 2)) -- it thickens where it blows
						for n, q in l do
							q.Size, q.CFrame = V(gust * k * (n == 1 and 1.8 or 1) + 0.02, 0.08, (b - a).Magnitude * 1.12 + 0.02), CFrame.lookAt((a + b) / 2, b + V(0.001, 0, 0)) + V(0, n * 0.05, 0)
						end
					end
				end
			end
		end)
	end
	function kinds.fusionGaleSave(at: Vector3, color: Color3, d: any)
		if d.Last then
			out("GuardGale")
		end
		flash(0.6, function(bag)
			local list = {}
			for i = 1, 4 do
				list[i] = { ink = mesh(bag, "FX_Swirl", EDGE, 0), q = mesh(bag, "FX_Swirl", i % 2 == 0 and BONE or color, 0) }
			end
			local base = list[1].q.Size / math.max(list[1].q.Size.X, 0.01)
			return function(k)
				for i, l in list do -- a whirl that lifts it back up the street
					local r = d.Radius * (0.5 + 0.34 * i) * math.sin(math.min(1, k * 1.15) * math.pi)
					l.q.Size = base * V(1, 0.4, 1) * math.max(0.03, r)
					l.q.CFrame = CFrame.new(up(at, 0.6 + i * 1.1) - V(0, 0, k * 5 * i / 2)) * A(0, -k * 14 - i, 0)
					l.ink.Size, l.ink.CFrame = l.q.Size * V(1.08, 0.6, 1.08), l.q.CFrame - V(0, 0.16, 0)
				end
			end
		end)
		celRing(CFrame.new(up(at, 0.6)), 1, d.Radius * 1.2, color, 0.45)
		celStar(up(at, 5), d.Radius * 0.4, WHITE)
		FX.Sound("wind", 1.3, 1.6, 0.8)
		FX.Sound("jump", 0.9, 1)
		FX.Shake(0.7)
	end

	function kinds.fusionStop(at: Vector3, color: Color3, d: any) -- the clock on the street stands still
		if seen[d.Id] == nil then
			celRing(CFrame.new(up(at, 0.6)), d.Radius * 1.6, 2, color, 0.4)
			celStar(up(at, 5), 8, WHITE)
			FX.Sound("tick", 0.45, 2)
			FX.Shake(0.9)
		end
		lasting(d.Id, function(bag)
			local draw = Haunted.Clock(group(bag, "FusionClock"), color, Color3.fromHex("FFD23A"))
			local dust = {}
			for i = 1, 12 do -- what was flying about hangs in the air
				dust[i] = { q = box(bag, i % 3 == 0 and WHITE or color, 0), at = up(at, 0) + V(rng:NextNumber(-25, 25), rng:NextNumber(2, 6), rng:NextNumber(-13, 18)), cf = A(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), s = rng:NextNumber(0.35, 0.7) }
			end
			return function(k, e)
				-- it runs out, tries to go on, cannot
				local turn = 5.2 + 1.2 * math.min(1, e / 0.35) + 0.05 * (math.floor(e * 2) % 2 == 0 and math.exp(-(e * 2 % 1) * 9) or 0)
				draw(CFrame.new(up(at, 0.3)), d.Radius * k, turn)
				for _, p in dust do
					p.q.Size, p.q.CFrame = V(p.s, p.s, 0.1) * k + V(0.02, 0.02, 0.02), CFrame.new(p.at) * p.cf
				end
			end
		end)
	end
	function kinds.fusionStopHit(at: Vector3, color: Color3) -- the fist is already there, the blow is not
		celStar(up(at, 3.4), 2.4, color)
		celRing(CFrame.new(up(at, 2.8)), 3.6, 1, WHITE, 0.25)
		FX.Sound("tick", 1.5 + rng:NextNumber(0, 0.4), 0.8)
	end
	function kinds.fusionResume(at: Vector3, color: Color3, d: any) -- and all of it arrives at once
		out(d.Id)
		flash(0.5, function(bag)
			local draw = Haunted.Clock(group(bag, "FusionClock"), color, Color3.fromHex("FFD23A"))
			return function(k)
				draw(CFrame.new(up(at, 0.3)), d.Radius * (1 + 0.35 * k) * (1 - k ^ 3), 6.4 + k * k * 30)
			end
		end)
		celRing(CFrame.new(up(at, 0.7)), 2, d.Radius * 1.7, color, 0.5)
		for _, p in d.At do
			celStar(up(p, 4.5), 5, Color3.fromHex("FFD23A"))
			celRing(CFrame.new(up(p, 2.6)), 0.6, 5, WHITE, 0.3)
			FX.Rubble(up(p, 1), 2, 6, Color3.fromHex("4A4660"))
		end
		FX.Sound("tick", 0.8, 1.6)
		if #d.At > 0 then
			FX.Sound("punch", 0.7, 1.6)
			FX.Sound("boom", 0.9, 1.2)
			FX.Shake(1.5)
		end
	end

	function kinds.fusionSoldier(at: Vector3, color: Color3, d: any) -- on guard until a ball comes by
		if seen[d.Id] == nil then
			FX.Puffs(up(at, 1), 6, 4, 1.6, Color3.fromHex("2A1A4C"), 0.6, 3)
			FX.Sound("sub", 1.2, 0.7)
		end
		lasting(d.Id, function(bag)
			local draw = Haunted.Soldier(group(bag, "FusionSoldier", color))
			local pool, rim, ink = box(bag, BLACK, 0.1), mesh(bag, "FX_Ring", color, 0), mesh(bag, "FX_Ring", EDGE, 0)
			pool.Shape = Enum.PartType.Cylinder
			local wisps = {}
			for i = 1, 5 do
				wisps[i] = mesh(bag, "FX_Flame", i % 2 == 0 and color or Color3.fromHex("2A1A4C"), 0)
			end
			return function(k, e)
				local rise = math.min(1, e / 0.35)
				local c = up(at, 0.24)
				pool.Size, pool.CFrame = V(0.08, 6.4 * k, 6.4 * k) + V(0, 0.03, 0.03), CFrame.new(c) * A(0, 0, math.pi / 2)
				hoop(ink, c + V(0, 0.06, 0), 3.7 * k, 0)
				hoop(rim, c + V(0, 0.12, 0), 3.4 * k * (1 + 0.05 * math.sin(e * 5)), e)
				draw(CFrame.new(c - V(0, 6.5 * (1 - rise * k), 0)), 1.12, e, 0)
				for i, q in wisps do
					local a = i / 5 * math.pi * 2 + e * 0.8
					q.Size = FLAME * V(0.5, 0.7 + 0.25 * math.sin(e * 9 + i * 2), 0.5) * math.max(0.03, k)
					q.CFrame = CFrame.new(c + V(math.cos(a) * 2.8, q.Size.Y * 0.48, math.sin(a) * 2.8)) * A(0, e * 4 + i, 0)
				end
			end
		end)
	end
	function kinds.fusionSoldierRush(at: Vector3, color: Color3, d: any) -- there he goes
		out(d.Id)
		local a: Vector3, b: Vector3 = up(at, 0.4), up(d.To, 5) + V(0, 0, 7)
		flash(0.62, function(bag)
			local draw, trail, cut = Haunted.Soldier(group(bag, "FusionSoldier", color)), stroke(bag, color), stroke(bag, color)
			return function(k)
				local go = math.min(1, k / 0.6)
				local spot = a:Lerp(b, go ^ 1.6)
				draw(k < 0.6 and CFrame.lookAt(spot, V(b.X, spot.Y, b.Z - 0.01)) or nil, 1.12, k * 0.62, 1)
				trail(a:Lerp(b, math.max(0, go ^ 1.6 - 0.35)) + V(0, 2.4, 0), spot + V(0, 2.4, 0), 1 * (1 - k))
				local w = k < 0.6 and 0 or 1.7 * (1 - (k - 0.6) / 0.4)
				cut(b + V(-7, 6, 0), b + V(7, -2, 0), w)
			end
		end)
		task.delay(0.36, function()
			celStar(b + V(0, 2, 1), 6, WHITE)
			FX.Puffs(b, 5, 6, 1.8, Color3.fromHex("2A1A4C"), 0.6, 3)
			FX.Sound("slash", 0.8, 1.1)
			FX.Sound("punch", 0.9, 0.9)
			FX.Shake(0.7)
		end)
		celRing(CFrame.new(up(at, 0.6)), 0.6, 6, color, 0.35)
		FX.Puffs(up(at, 1), 5, 4, 1.4, Color3.fromHex("2A1A4C"), 0.5, 2)
		FX.Sound("lunge", 1.1, 0.9)
	end

	------------------------------------------------------------------ wave 6
	local SNOW, MOONLESS, DUST = Color3.fromHex("EAF6FF"), Color3.fromHex("0A0A18"), Color3.fromHex("D8C8B4")
	-- a crescent of black light: draw(cf, radius, half its opening, width). It lies flat in cf, its back towards cf's front
	local function crescent(bag: { BasePart }, color: Color3): (CFrame, number, number, number) -> ()
		local rows, N = {}, 22
		for i = 1, N do
			rows[i] = { box(bag, color, 0), box(bag, MOONLESS, 0), box(bag, BONE, 0) }
		end
		return function(cf, r, open, w)
			for i, row in rows do
				local a, b = open * (2 * (i - 1) / N - 1), open * (2 * i / N - 1)
				local thick = w * math.sin((i - 0.5) / N * math.pi)
				for j, q in row do
					local rr = j == 3 and r + thick * 0.42 or r
					local p, z = cf * V(math.sin(a) * rr, j * 0.07, -math.cos(a) * rr), cf * V(math.sin(b) * rr, j * 0.07, -math.cos(b) * rr)
					q.Size = V(math.max(0.02, thick * ({ 1.4, 1, 0.16 })[j]), 0.09, (z - p).Magnitude * 1.12 + 0.02)
					q.CFrame = CFrame.lookAt((p + z) / 2, z, cf.UpVector)
				end
			end
		end
	end

	function kinds.fusionSnow(at: Vector3, color: Color3, d: any) -- a dark moon on the road, and it snows
		if seen[d.Id] == nil then
			flash(1, function(bag)
				local draw = crescent(bag, color)
				return function(k) -- the black wave that brings it, from the shields to the boss
					draw(CFrame.new(up(at, 3.2) + V(0, 0, 34 - 66 * k)), 13 + 12 * k, 1.15, 4.6 * math.sin(math.min(1, k * 1.05) * math.pi))
				end
			end)
			FX.Sound("ice", 0.8, 1.3)
			FX.Sound("cleave", 0.7, 1.1)
			FX.Shake(0.8)
		end
		lasting(d.Id, function(bag)
			local c, w, depth = up(at, 0.24), d.Width, d.Depth
			local moon = {}
			for i, l: any in { { 1.08, color, 0.25 }, { 1, SNOW, 0.3 }, { 0.86, color:Lerp(MOONLESS, 0.72), 0.12 } } do -- not black: it must not look like a hole
				local q = box(bag, l[2], l[3])
				q.Shape = Enum.PartType.Cylinder
				moon[i] = { q = q, w = l[1] }
			end
			local drifts, flakes = {}, {}
			for i = 1, 22 do -- drifts along both kerbs
				local side = i % 2 == 0 and 1 or -1
				local q = box(bag, i % 3 == 0 and color:Lerp(SNOW, 0.6) or SNOW, 0)
				q.Shape = Enum.PartType.Ball
				drifts[i] = { q = q, at = c + V(side * (w / 2 - 0.3), -0.7, (i / 22 - 0.5) * depth * 0.92), s = rng:NextNumber(2.4, 4.2) }
			end
			for i = 1, 54 do
				flakes[i] = { a = box(bag, i % 4 == 0 and color or SNOW, 0), b = box(bag, SNOW, 0), x = rng:NextNumber(-0.5, 0.5) * w, z = rng:NextNumber(-0.5, 0.5) * depth, beat = rng:NextNumber(0, 1), s = rng:NextNumber(0.9, 1.7) }
			end
			return function(k, e)
				for i, l in moon do
					local r = 13 * l.w * k + 0.03
					l.q.Size, l.q.CFrame = V(0.08, r, r), CFrame.new(c + V(i == 3 and 0.75 or 0, i * 0.03, i == 3 and 15.4 or 16)) * A(0, 0, math.pi / 2)
				end
				for _, l in drifts do
					l.q.Size, l.q.CFrame = V(1, 1, 1) * (l.s * k + 0.03), CFrame.new(l.at)
				end
				for _, f in flakes do -- slow: nothing falls fast in here
					local u = (e * 0.17 + f.beat) % 1
					local s = f.s * k * math.min(1, (1 - u) * 8, u * 8) + 0.02
					local cf = CFrame.new(c + V(f.x + math.sin(e * 1.3 + f.beat * 9) * 1.4, 15 * (1 - u), f.z)) * A(-0.5, e + f.beat * 6, 0)
					f.a.Size, f.a.CFrame = V(s, s * 0.22, s * 0.22), cf
					f.b.Size, f.b.CFrame = V(s * 0.22, s, s * 0.22), cf
				end
			end
		end)
	end

	function kinds.fusionDance(at: Vector3, color: Color3, d: any) -- one step of the dance: a line of light along the whole row
		local a, b: Vector3 = up(d.From, 3.6), up(d.To, 3.6)
		if rng:NextNumber() < 0.5 then
			a, b = b, a
		end
		local INDIGO = Color3.fromHex("6672B8")
		flash(0.5, function(bag)
			local wide, thin = stroke(bag, INDIGO), stroke(bag, color)
			local moons = { crescent(bag, color), crescent(bag, INDIGO) }
			return function(k)
				local go = math.min(1, k / 0.4)
				local head = a:Lerp(b, go)
				local w = 1 - math.clamp((k - 0.4) / 0.6, 0, 1) ^ 2
				wide(a + V(0, 0, 0.8), head + V(0, 0, 0.8), 1.7 * w)
				thin(a + V(0, 0.4, 0), head + V(0, 0.4, 0), 1.15 * w)
				for i, draw in moons do -- the blade itself, turning as it goes
					draw(CFrame.new(head + V(0, 0.6 + i * 0.2, 0)) * A(0, k * 16 + i * math.pi, 0), 3.4, 1.2, go < 1 and 1.5 or 0)
				end
			end
		end)
		for i = 1, 5 do
			local p = a:Lerp(b, (i - 0.5) / 5)
			task.delay(i * 0.035, celStar, p + V(0, 1, 0), 3, i % 2 == 0 and WHITE or color)
		end
		FX.Sound("slash", 1.2 + rng:NextNumber(0, 0.3), 1)
		FX.Sound("chime", 1.1, 0.6)
		FX.Shake(0.4)
	end

	function kinds.fusionWall(at: Vector3, color: Color3, d: any) -- he sits behind the shields, both arms along the line
		if seen[d.Id] == nil then
			FX.Puffs(up(at, 0.6), 12, d.Width * 0.8, 2.6, DUST, 0.8, 3)
			FX.Rubble(up(at, 0.3), 8, 14, Color3.fromHex("85796A"))
			FX.Sound("rock", 0.6, 1.6)
			FX.Sound("boom", 0.7, 1.2)
			FX.Shake(1.4)
		end
		lasting(d.Id, function(bag)
			local m = group(bag, "FusionColossus", EDGE)
			local SINEW, PALE, HAIR = Color3.fromHex("A8744E"), color:Lerp(WHITE, 0.25), Color3.fromHex("2A1C16")
			local c, half = up(at, 0) + V(0, 0, 1.5), d.Width / 2
			local set = {}
			local function add(shape: string, tone: Color3, size: Vector3, cf: CFrame)
				table.insert(set, { q = Haunted.Solid(m, shape, tone), size = size, cf = cf })
			end
			for x = -1, 1, 2 do
				add("tube", color, V(half * 0.62, 3.3, 3.3), CFrame.new(x * half * 0.7, 1.3, 0) * A(0, 0, x * 0.03))
				add("tube", SINEW, V(half * 0.4, 2.3, 2.3), CFrame.new(x * half * 0.3, 1.25, -0.1))
				add("ball", PALE, V(half * 0.5, 2.6, 3), CFrame.new(x * half * 0.68, 2.2, -0.2)) -- the swell of the muscle
				add("box", SINEW, V(half * 0.4, 0.2, 0.22), CFrame.new(x * half * 0.68, 3.5, 0.35) * A(0, x * 0.06, 0))
				add("tube", Color3.fromHex("8A4A38"), V(0.7, 2.75, 2.75), CFrame.new(x * half * 0.42, 1.3, 0))
				add("ball", color, V(5.6, 4, 4.4), CFrame.new(x * 3.1, 1.9, -0.2)) -- fist against fist
				for i = 1, 3 do
					add("ball", PALE, V(1.5, 1.5, 2.2), CFrame.new(x * (0.2 + i * 1.4), 3.1, -1.5))
					add("box", SINEW, V(0.16, 0.5, 1.9), CFrame.new(x * (0.9 + i * 1.4), 3.7, -1.4))
				end
				add("ball", color, V(4.4, 3.4, 3.8), CFrame.new(x * half * 0.98, 1.5, 0.8)) -- an elbow at each kerb
			end
			for i = -4, 4 do -- the top of his head over them
				add("spike", HAIR, V(1.9, 3.2, 1.5), CFrame.new(i * 0.95, 3.9 - math.abs(i) * 0.25, 2.5) * A(-0.45, 0, -i * 0.16))
			end
			add("ball", HAIR, V(6.4, 3.4, 4), CFrame.new(0, 1, 4))
			for x = -1, 1, 2 do
				add("ball", Color3.fromHex("FFD040"), V(1.1, 0.55, 0.5), CFrame.new(x * 1.15, 3, 2.2) * A(-0.6, 0, x * 0.35))
			end
			return function(k, e)
				local rise = 1 - (1 - math.min(1, e / 0.3)) ^ 3
				local breath = 0.08 * math.sin(e * 2.4)
				for _, l in set do
					l.q.Size, l.q.CFrame = l.size, CFrame.new(c + V(0, breath - 5 * (1 - rise * k), 0)) * l.cf
				end
			end
		end)
	end
	function kinds.fusionWallHit(at: Vector3, color: Color3, d: any) -- stone hard: it goes straight back
		local c = up(at, 2.6)
		flash(0.32, function(bag)
			local rays = {}
			for i = 1, 5 do
				local a = (i - 3) * 0.5
				rays[i] = { draw = stroke(bag, i % 2 == 0 and BONE or color), way = V(math.sin(a), 0, -math.cos(a)) }
			end
			return function(k)
				for _, q in rays do
					q.draw(c + q.way * d.Radius * k * 0.7, c + q.way * d.Radius * (0.25 + 0.75 * math.sqrt(k)), 0.7 * (1 - k))
				end
			end
		end)
		celRing(CFrame.new(up(at, 0.6)), 1, d.Radius, color, 0.35)
		celStar(up(at, 4), 4, WHITE)
		FX.Rubble(c, 4, 7, Color3.fromHex("85796A"))
		FX.Puffs(c, 4, 4, 1.4, DUST, 0.5, 2)
		FX.Sound("rock", 1.2, 1)
		FX.Sound("thump", 0.9, 1.2)
		FX.Shake(0.6)
	end
	function kinds.fusionSlam(at: Vector3, color: Color3, d: any) -- up he gets, and his fist comes down on the boss
		out(d.Id)
		local a, b: Vector3 = up(at, 3), up(d.To, 5) + V(0, 0, 6)
		local hit = d.Time / 0.8
		flash(0.8, function(bag)
			local m = group(bag, "FusionFist", EDGE)
			local set, PALE, SINEW = {}, color:Lerp(WHITE, 0.25), Color3.fromHex("A8744E")
			local function add(shape: string, tone: Color3, size: Vector3, cf: CFrame)
				table.insert(set, { q = Haunted.Solid(m, shape, tone), size = size, cf = cf })
			end
			add("ball", color, V(6.4, 5.6, 6), CFrame.identity)
			for i = 1, 4 do
				add("ball", PALE, V(1.7, 2, 2.4), CFrame.new((i - 2.5) * 1.5, 0.9, -2.4))
				add("ball", color, V(1.6, 1.7, 2), CFrame.new((i - 2.5) * 1.5, -0.8, -2.6))
			end
			add("tube", SINEW, V(9, 4, 4), CFrame.new(0, 0, 6) * A(0, math.pi / 2, 0))
			add("tube", Color3.fromHex("8A4A38"), V(1.2, 4.3, 4.3), CFrame.new(0, 0, 4) * A(0, math.pi / 2, 0))
			return function(k)
				local go = math.min(1, k / hit)
				local p = a:Lerp(b, go ^ 1.5) + V(0, math.sin(go * math.pi) * 14, 0)
				local s = (0.8 + 0.7 * go) * (1 - math.clamp((k - 0.75) / 0.25, 0, 1)) + 0.01
				local cf = CFrame.lookAt(p, b + V(0, -6 * go, -3)) * A(0, 0, go * 0.4)
				for _, l in set do
					l.q.Size, l.q.CFrame = l.size * s, cf * CFrame.new(l.cf.Position * s) * l.cf.Rotation
				end
			end
		end)
		FX.Puffs(up(at, 0.6), 10, 40, 2.4, DUST, 0.7, 4)
		FX.Sound("lunge", 0.6, 1.4)
		task.delay(d.Time, function()
			celRing(CFrame.new(up(d.To, 0.6) + V(0, 0, 6)), 2, 20, color, 0.45)
			celStar(b + V(0, 3, 3), 12, BONE)
			FX.Rubble(up(d.To, 1) + V(0, 0, 8), 10, 14, Color3.fromHex("85796A"))
			FX.Puffs(up(d.To, 1) + V(0, 0, 8), 8, 14, 2.6, DUST, 0.8, 4)
			FX.Sound("punch", 0.55, 1.8)
			FX.Sound("boom", 0.7, 1.4)
			FX.Shake(1.8)
		end)
	end

	function kinds.fusionWhirl(at: Vector3, color: Color3, d: any) -- a whirlpool with fire on its rim
		if seen[d.Id] == nil then
			celRing(CFrame.new(up(at, 0.6)), d.Radius * 1.5, 3, color, 0.45)
			FX.Sound("water", 0.7, 1.6)
			FX.Sound("fireWhoosh", 0.8, 1)
			FX.Shake(0.8)
		end
		lasting(d.Id, function(bag)
			local c, r = up(at, 0.24), d.Radius
			local DARK, FOAM, FIRE = Color3.fromHex("14505A"), Color3.fromHex("DDFBF2"), Color3.fromHex("FF7A2A")
			local bowls = {}
			for i, l: any in { { 1.05, EDGE }, { 1, color }, { 0.74, color:Lerp(DARK, 0.5) }, { 0.45, DARK }, { 0.16, EDGE } } do
				local q = box(bag, l[2], 0)
				q.Shape = Enum.PartType.Cylinder
				bowls[i] = { q = q, w = l[1] }
			end
			local arms, fires = {}, {}
			for i = 1, 4 do
				arms[i] = {}
				for j = 1, 9 do
					arms[i][j] = box(bag, i % 2 == 0 and FOAM or color:Lerp(WHITE, 0.45), 0)
				end
			end
			for i = 1, 14 do
				fires[i] = { outer = mesh(bag, "FX_Flame", i % 2 == 0 and FIRE or Color3.fromHex("E8481E"), 0), heart = mesh(bag, "FX_Flame", HOT, 0), a = i / 14 * math.pi * 2 }
			end
			return function(k, e)
				for i, l in bowls do
					local w = r * 2 * l.w * k + 0.03
					l.q.Size, l.q.CFrame = V(0.08, w, w), CFrame.new(c + V(0, i * 0.035, 0)) * A(0, 0, math.pi / 2)
				end
				for i, arm in arms do
					local function on(u: number): Vector3 -- from the rim down into the middle
						local a, far = i / 4 * math.pi * 2 - e * 4.2 - u * 3.6, r * 0.96 * (1 - u * 0.88) * k
						return c + V(math.cos(a) * far, 0.26, math.sin(a) * far)
					end
					for j, q in arm do
						local p, z = on((j - 1) / #arm), on(j / #arm)
						q.Size = V((0.95 - j * 0.075) * k + 0.02, 0.09, (z - p).Magnitude * 1.12 + 0.02)
						q.CFrame = CFrame.lookAt((p + z) / 2, z + V(0, 0, 0.0001))
					end
				end
				for _, f in fires do
					local a = f.a - e * 1.7
					local h = (1.5 + 0.4 * math.sin(e * 12 + f.a * 5)) * k + 0.03
					local p = c + V(math.cos(a), 0, math.sin(a)) * r * 1.02 * k
					f.outer.Size = FLAME * V(0.7 * k + 0.02, h, 0.7 * k + 0.02)
					f.outer.CFrame = CFrame.new(p + V(0, f.outer.Size.Y * 0.48, 0)) * A(0, e * 5 + f.a, 0)
					f.heart.Size = FLAME * V(0.36 * k + 0.02, h * 0.6, 0.36 * k + 0.02)
					f.heart.CFrame = CFrame.new(p + V(0, f.heart.Size.Y * 0.48, 0.55)) * A(0, -e * 6, 0)
				end
			end
		end)
	end

	function kinds.fusionMote(at: Vector3, color: Color3, d: any) -- energy, for whoever gets there first
		if seen[d.Id] == nil then
			celStar(up(at, 3), 2.4, WHITE)
			FX.Sound("pop", 1.3, 0.7)
		end
		lasting(d.Id, function(bag)
			local ball = orb(bag, color)
			local ink, rim = mesh(bag, "FX_Ring", EDGE, 0), mesh(bag, "FX_Ring", color, 0)
			local floorZ = ORIGIN.Z + 34
			return function(k, e)
				local c = up(at, 2.2 + 0.35 * math.sin(e * 6))
				c = V(c.X, c.Y, math.min(c.Z + d.Fall * e, math.max(floorZ, c.Z)))
				ball(c, 2 * k)
				hoop(ink, up(c, 0.35), 1.75 * k, e * 3)
				hoop(rim, up(c, 0.43), 1.55 * k, -e * 3)
			end
		end)
	end
	function kinds.fusionMoteTaken(at: Vector3, color: Color3, d: any) -- the line pulls it in
		out(d.Id)
		celRing(CFrame.new(up(at, 1.4)), 0.4, 3.4, color, 0.3)
		celStar(up(at, 3), 2.6, WHITE)
		FX.Sound("chime", 1.4 + rng:NextNumber(0, 0.3), 0.7)
		if d.To then
			local a, b: Vector3 = up(at, 2.2), up(d.To, 2.2)
			flash(0.3, function(bag)
				local ball, line = orb(bag, color), stroke(bag, color)
				return function(k)
					local p = a:Lerp(b, k * k)
					ball(p, 1.8 * (1 - k * 0.5))
					line(p, b, 0.3 * (1 - k))
				end
			end)
		end
	end

	function kinds.fusionShade(at: Vector3, color: Color3, d: any) -- a ball and its shadow come apart
		celRing(CFrame.new(up(at, 0.5)), 0.6, d.Radius, MOONLESS, 0.5)
		celRing(CFrame.new(up(at, 0.7)), 0.4, d.Radius * 0.8, color, 0.4)
		FX.Puffs(up(at, 1.6), 7, 4, 1.6, Color3.fromHex("2A1A4C"), 0.55, 3)
		celStar(up(at, 3.4), 3, Color3.fromHex("FFD75A"))
		FX.Sound("void", 1.3, 0.8)
		FX.Sound("chime", 0.8, 0.8)
	end
end
