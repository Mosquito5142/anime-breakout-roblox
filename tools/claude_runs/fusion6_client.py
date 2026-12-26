"""fusion6_client.py - Wave 6 client side: the colossus (HauntedProps), street effects (FusionStreet), helpers shared by the scene modules. Run once."""
import os
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))+'/src/Client/'
def rep(f,a,b):
    s=open(R+f,encoding='utf8',newline='').read(); crlf='\r\n' in s; s=s.replace('\r\n','\n')
    assert s.count(a)==1,(f,s.count(a),a[:60]); s=s.replace(a,b); open(R+f,'w',encoding='utf8',newline='').write(s.replace('\n','\r\n') if crlf else s)
def tail(f,end,new):
    s=open(R+f,encoding='utf8',newline='').read(); crlf='\r\n' in s; s=s.replace('\r\n','\n').rstrip('\n')
    assert s.endswith(end),f; s=s[:-len(end)]+new+end+'\n'; open(R+f,'w',encoding='utf8',newline='').write(s.replace('\n','\r\n') if crlf else s)
rep('FusionShowW3.luau','	------------------------------------------------------------------ MaskedNinja + FoxRascal','	stage.double, stage.pool = double, pool -- for the waves after this one\n\n	------------------------------------------------------------------ MaskedNinja + FoxRascal')
rep('FusionShowW5.luau','	------------------------------------------------------------------ OrangeFighter + RoyalPrince','	stage.sun, stage.ray, stage.flecks = sun, ray, flecks -- for the wave after this one\n\n	------------------------------------------------------------------ OrangeFighter + RoyalPrince')
tail('HauntedProps.luau','return P','''------------------------------------------------------------------ the wall that walks (ColossusSpin): about 13 studs, faces -Z
-- cf = the ground between his feet. Hands are places in cf, at scale 1. sit 0..1: down on the road, legs in front of him.
export type ColossusPose = { r: Vector3?, l: Vector3?, lean: number?, sit: number?, turn: number?, jaw: number?, step: number? }
function P.Colossus(m: Instance): (CFrame?, number?, ColossusPose?) -> ()
	local SKIN, SINEW, SCAR, TEETH, HAIR, EYE = hex("C9A27E"), hex("A8744E"), hex("8A4A38"), hex("F1E8D6"), hex("2A1C16"), hex("FFD040")
	local set: { any } = {}
	local function add(joint: string, shape: string, color: Color3, size: Vector3, at: CFrame)
		table.insert(set, { q = P.Solid(m, shape, color), joint = joint, size = size, at = at })
	end
	add("hips", "ball", SINEW, V(3.4, 2.4, 2.4), CFrame.identity)
	add("hips", "ball", SKIN, V(3.2, 3.6, 2.3), CFrame.new(0, 1.5, 0))
	add("chest", "ball", SKIN, V(5.6, 3.8, 3.2), CFrame.new(0, 0.5, 0))
	add("chest", "ball", SINEW, V(4.6, 3.2, 1.6), CFrame.new(0, 0.7, 1.05))
	for x = -1, 1, 2 do
		add("chest", "ball", SKIN:Lerp(TEETH, 0.18), V(2.5, 1.7, 1.2), CFrame.new(x * 1.15, 0.75, -1.25) * A(0, x * -0.25, x * 0.12))
		add("chest", "ball", SINEW, V(2.3, 2, 2.2), CFrame.new(x * 2.7, 1.25, 0))
		add("chest", "tube", SCAR, V(1.7, 0.2, 0.24), CFrame.new(x * 1.2, -0.35, -1.5) * A(0, x * -0.3, x * 0.2))
		add("chest", "box", SCAR, V(0.22, 2.4, 0.2), CFrame.new(x * 0.95, 0.6, 1.78) * A(0, 0, x * 0.35))
		for i = 0, 2 do
			add("hips", "ball", SKIN:Lerp(TEETH, 0.12), V(1.15, 0.8, 0.7), CFrame.new(x * 0.62, 0.7 + i * 0.75, -1.02))
		end
		add("head", "ball", HAIR, V(0.72, 0.5, 0.3), CFrame.new(x * 0.48, 0.42, -1.02) * A(0, x * -0.3, x * 0.3))
		add("head", "ball", EYE, V(0.42, 0.26, 0.24), CFrame.new(x * 0.48, 0.4, -1.14) * A(0, x * -0.3, x * 0.3))
		add("head", "ball", SINEW, V(0.5, 0.8, 0.6), CFrame.new(x * 1.12, 0.2, 0))
	end
	add("chest", "tube", SINEW, V(1.6, 1.5, 1.5), CFrame.new(0, 2.3, -0.1) * A(0, 0, pi / 2))
	add("head", "ball", SKIN, V(2.3, 2.5, 2.4), CFrame.new(0, 0.35, 0))
	add("head", "box", HAIR, V(1.5, 0.55, 0.3), CFrame.new(0, -0.32, -1.0))
	add("head", "box", TEETH, V(1.35, 0.2, 0.3), CFrame.new(0, -0.17, -1.08))
	add("jaw", "ball", SKIN, V(1.7, 0.85, 1.4), CFrame.new(0, -0.25, -0.45))
	add("jaw", "box", TEETH, V(1.25, 0.2, 0.3), CFrame.new(0, 0.07, -1.0))
	for i = 1, 13 do -- a head of hair that never saw a comb
		local a = i * 2.4
		local far = 0.25 + (i % 4) * 0.24
		local way = V(cos(a) * far, 1.05 - far * 0.45, sin(a) * far + 0.25).Unit
		add("head", "spike", HAIR, V(0.95, 1.7, 0.95), CFrame.lookAt(V(0, 0.45, 0.1) + way * 1.25, V(0, 0.45, 0.1) + way * 3) * A(-pi / 2, 0, 0))
	end
	local arms, legs = {}, {}
	for i = 1, 2 do
		arms[i] = { up = P.Solid(m, "tube", SKIN), fore = P.Solid(m, "tube", SINEW), knot = P.Solid(m, "ball", SKIN), palm = P.Solid(m, "ball", SKIN), knuckles = P.Solid(m, "ball", SKIN:Lerp(TEETH, 0.25)), band = P.Solid(m, "tube", SCAR) }
		legs[i] = { up = P.Solid(m, "tube", SKIN), fore = P.Solid(m, "tube", SINEW), knot = P.Solid(m, "ball", SKIN), sole = P.Solid(m, "ball", SINEW) }
	end
	return function(cf: CFrame?, scale: number?, pose: ColossusPose?)
		local s = scale or 1
		if not cf or s < 0.02 then
			for _, e in set do e.q.CFrame = AWAY end
			for _, list in { arms, legs } do
				for _, limb in list do
					for _, q in limb :: any do q.CFrame = AWAY end
				end
			end
			return
		end
		local o: ColossusPose = pose or {}
		local sit, lean, step = o.sit or 0, o.lean or 0, o.step or 0
		local hips = cf * CFrame.new(0, (5 - 3.6 * sit) * s, 0) * A(-lean * 0.5, 0, 0)
		local chest = hips * CFrame.new(0, 3.4 * s, 0) * A(-lean * 0.5, 0, 0)
		local head = chest * CFrame.new(0, 3.3 * s, -0.25 * s) * A(lean * 0.6, o.turn or 0, 0)
		local joints: { [string]: CFrame } = { hips = hips, chest = chest, head = head, jaw = head * CFrame.new(0, -0.55 * s, 0) * A(-0.7 * (o.jaw or 0), 0, 0) }
		for _, e in set do
			e.q.Size, e.q.CFrame = e.size * s, joints[e.joint] * CFrame.new(e.at.Position * s) * e.at.Rotation
		end
		local function bend(limb: any, a: Vector3, b: Vector3, out: Vector3, w: number)
			local mid = (a + b) / 2 + out * math.sqrt(math.max(0, (3.1 * s) ^ 2 - ((b - a).Magnitude / 2) ^ 2))
			P.Tube(limb.up, a, mid, w * s)
			P.Tube(limb.fore, mid, b, w * 0.86 * s)
			limb.knot.Size, limb.knot.CFrame = V(1, 1, 1) * w * 1.12 * s, CFrame.new(mid)
			return mid
		end
		for i, x in { 1, -1 } do
			local a = arms[i]
			local hand = cf * (((i == 1 and o.r or o.l) or V(x * 3.6, 4.4, -0.8)) * s)
			local mid = bend(a, chest * (V(x * 2.9, 1.1, 0) * s), hand, cf:VectorToWorldSpace(V(x * 0.75, -0.6, 0.3).Unit), 1.45)
			local way = CFrame.lookAt(hand, hand + (hand - mid) + V(0, 0, 0.0001))
			a.palm.Size, a.palm.CFrame = V(1.9, 1.75, 1.9) * s, way
			a.knuckles.Size, a.knuckles.CFrame = V(1.8, 1.2, 0.9) * s, way * CFrame.new(0, 0.15 * s, -0.7 * s)
			a.band.Size, a.band.CFrame = V(0.4, 1.5, 1.5) * s, CFrame.new(mid:Lerp(hand, 0.72)) * way.Rotation * A(0, pi / 2, 0)
			local l = legs[i]
			local stride = sin(step + (i == 1 and 0 or pi)) * (step ~= 0 and 1 or 0)
			local foot = cf * ((V(x * 1.35, 0.55 + math.max(0, stride) * 0.8, stride * 1.5 - 0.2)):Lerp(V(x * 2.9, 0.6, -4.2), sit) * s)
			bend(l, hips * (V(x * 1.1, -0.4, 0) * s), foot, cf:VectorToWorldSpace(V(x * 0.25, 0.25, -0.9):Lerp(V(x * 0.3, 0.9, -0.1), sit).Unit), 1.75)
			l.sole.Size, l.sole.CFrame = V(1.7, 1.1, 2.6) * s, CFrame.new(foot) * cf.Rotation * CFrame.new(0, 0, -0.45 * s)
		end
	end
end

''')
tail('FusionStreet.luau','end','''
	------------------------------------------------------------------ wave 6
	local SNOW, MOONLESS, DUST = Color3.fromHex("EAF6FF"), Color3.fromHex("0A0A18"), Color3.fromHex("D8C8B4")
	-- a crescent of black light: draw(cf, radius, half its opening, width). It lies flat in cf, its back towards cf's front
	local function crescent(bag: { BasePart }, color: Color3): (CFrame, number, number, number) -> ()
		local rows, N = {}, 12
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
			for i, l: any in { { 1.12, color }, { 1.05, BONE }, { 1, MOONLESS } } do
				local q = box(bag, l[2], 0)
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
				flakes[i] = { a = box(bag, i % 4 == 0 and color or SNOW, 0), b = box(bag, SNOW, 0), x = rng:NextNumber(-0.5, 0.5) * w, z = rng:NextNumber(-0.5, 0.5) * depth, beat = rng:NextNumber(0, 1), s = rng:NextNumber(0.45, 0.95) }
			end
			return function(k, e)
				for i, l in moon do
					local r = 15 * l.w * k + 0.03
					l.q.Size, l.q.CFrame = V(0.08, r, r), CFrame.new(c + V(0, i * 0.03, 16)) * A(0, 0, math.pi / 2)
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
		local INDIGO = Color3.fromHex("3A3F9E")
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
				add("tube", color, V(half * 0.62, 2.7, 2.7), CFrame.new(x * half * 0.7, 1.3, 0) * A(0, 0, x * 0.03))
				add("tube", SINEW, V(half * 0.4, 2.3, 2.3), CFrame.new(x * half * 0.3, 1.25, -0.1))
				add("ball", PALE, V(half * 0.4, 1.4, 1.5), CFrame.new(x * half * 0.66, 2.2, 0))
				add("tube", Color3.fromHex("8A4A38"), V(0.7, 2.75, 2.75), CFrame.new(x * half * 0.42, 1.3, 0))
				add("ball", color, V(3.6, 2.8, 3), CFrame.new(x * 2.3, 1.4, -0.2)) -- fist against fist
				for i = 1, 3 do
					add("ball", PALE, V(1, 0.9, 1), CFrame.new(x * (1 + i * 0.85), 2.4, -1.05))
				end
				add("ball", color, V(4.4, 3.4, 3.8), CFrame.new(x * half * 0.98, 1.5, 0.8)) -- an elbow at each kerb
			end
			for i = -4, 4 do -- the top of his head over them
				add("spike", HAIR, V(1.5, 2.6, 1.3), CFrame.new(i * 0.72, 2.3 - math.abs(i) * 0.2, 3.1) * A(-0.45, 0, -i * 0.16))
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
''')
s=open(R+'../../tools/claude_runs/fusion_push.py',encoding='utf8').read()
s=s.replace('"FusionShowW5":(C,"Client","luau"),','"FusionShowW5":(C,"Client","luau"),"FusionShowW6":(C,"Client","luau"),').replace('FusionShowW5=C,FusionStreet','FusionShowW5=C,FusionShowW6=C,FusionStreet')
open(R+'../../tools/claude_runs/fusion_push.py','w',encoding='utf8').write(s)
