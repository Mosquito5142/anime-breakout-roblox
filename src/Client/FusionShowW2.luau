--!strict
-- Cutscenes of the fusions of wave 2: the Sea Rovers and their leaders. FusionShow hands over its kit and what all
-- fusion scenes share (`stage`), and merges what this returns.
-- No Neon in any of them: `painted` turns everything a scene puts on the stage into flat paint, whoever made it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CameraRig = require(script.Parent:WaitForChild("CameraRig"))
local FX = require(script.Parent:WaitForChild("FX"))
local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local FLOOR = GameConfig.ARENA_ORIGIN.Y
local BOSS = GameConfig.Boss.ShadowShogun.Position + Vector3.new(0, 8, 0)
local FIELD = Vector3.new(0, FLOOR, GameConfig.ARENA_ORIGIN.Z - 10) -- the middle of the block field
local V, A = Vector3.new, CFrame.Angles
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local hex = Color3.fromHex
local WHITE, INK, GOLD = Color3.new(1, 1, 1), hex("120C1E"), hex("FFC23C")
local CRIMSON, BLOOD, BONE = hex("C4202A"), hex("5E0C12"), hex("F1EEE6")
local VIOLET, LILAC = hex("9E86F0"), hex("DCD0FF")
local EMERALD, ORANGE, AZURE = hex("2ED1A0"), hex("FF7A2A"), hex("38A8F0")
local AWAY = CFrame.new(0, -120, 0)
local PAINT = Enum.Material.SmoothPlastic
local rng = FX.Rng

return function(kit: any, stage: any): { [string]: (any) -> () }
	local run, keep, body, reach = kit.run, kit.keep, kit.body, kit.reach
	local out, inn, smooth, lerp, seg = kit.out, kit.inn, kit.smooth, kit.lerp, kit.seg
	local prop, blaze, face, foot, every = kit.prop, kit.blaze, kit.face, kit.foot, kit.every
	local cam, who, stand, lunge, gather, finish, scatter = stage.cam, stage.who, stage.stand, stage.lunge, stage.gather, stage.finish, stage.scatter
	local scenes: { [string]: (any) -> () } = {}

	------------------------------------------------------------------ paint
	local function painted(scene: (any) -> ()): (any) -> ()
		return function(c)
			local lent: { [BasePart]: Enum.Material } = {} -- the heroes' own flames get their material back
			local function flat(d: Instance)
				if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
					d.Material = PAINT
				end
			end
			for _, a in c.crew do
				for _, d in a.rig.model:GetDescendants() do
					if d:IsA("BasePart") and d.Material == Enum.Material.Neon then
						lent[d] = d.Material
						d.Material = PAINT
					end
				end
			end
			for _, d in FX.Folder:GetDescendants() do
				flat(d)
			end
			local conn = FX.Folder.DescendantAdded:Connect(flat)
			local ok, err = pcall(scene, c)
			conn:Disconnect()
			for d, was in lent do
				d.Material = was
			end
			if not ok then
				error(err, 0)
			end
		end
	end
	local function box(c: any, color: Color3, tr: number?): BasePart
		return keep(c, FX.Box(AWAY, V(1, 1, 1), color, tr or 0))
	end
	local function span(p: BasePart, a: Vector3, b: Vector3, w: number, h: number?)
		local d = b - a
		if d.Magnitude < 0.05 then
			p.CFrame = AWAY
			return
		end
		p.Size, p.CFrame = V(w, h or w, d.Magnitude), CFrame.lookAt((a + b) / 2, b + V(0, 0, 0.001))
	end
	-- a hoop that stays: draw(cf, radius); lies flat in cf
	local function hoop(c: any, color: Color3, tr: number?, mesh: string?): (CFrame?, number?) -> ()
		local p = keep(c, FX.Mesh(mesh or "FX_Ring", AWAY, 1, color, tr or 0))
		local base = p.Size
		return function(cf: CFrame?, r: number?)
			if not cf or not r or r < 0.05 then
				p.CFrame = AWAY
			else
				p.Size, p.CFrame = base * V(r, 3, r), cf
			end
		end
	end
	-- a blade of paint through `at`, square to the lens: ink rim, colour, bone-white heart
	local function gash(c: any, color: Color3): (Vector3?, Vector3?, number?) -> ()
		local rows = { { box(c, INK), 1.5 }, { box(c, color), 1 }, { box(c, BONE), 0.4 } }
		return function(a: Vector3?, b: Vector3?, w: number?)
			for i, l in rows do
				if not a or not b or not w or w < 0.02 then
					(l[1] :: BasePart).CFrame = AWAY
				else
					local near = V(0, 0, i * 0.12)
					span(l[1] :: BasePart, a + near, b + near, 0.12, w * (l[2] :: number))
				end
			end
		end
	end
	-- cracks that run out from one blow over the whole field; draw(0..1)
	local function cracks(c: any, at: Vector3, far: number, color: Color3): (number) -> ()
		local rays = {}
		for i = 1, 16 do
			local a = i / 16 * 2 * pi + rng:NextNumber(-0.1, 0.1)
			local last, list = at, {}
			for step = 1, 5 do
				a += rng:NextNumber(-0.35, 0.35)
				local nxt = at + V(cos(a), 0, sin(a) * 0.75) * far * step / 5
				list[step] = { a = last, b = nxt, ink = box(c, INK), hot = box(c, color), w = 1.15 - step * 0.17 }
				last = nxt
			end
			rays[i] = list
		end
		return function(k: number)
			for _, list in rays do
				for step, q in list do
					local e = seg(k, (step - 1) / 5, step / 5)
					local tip = q.a:Lerp(q.b, e)
					span(q.ink, q.a, tip, q.w * 1.9, 0.1)
					span(q.hot, q.a + V(0, 0.07, 0), tip + V(0, 0.07, 0), q.w * 0.8, 0.1)
				end
			end
		end
	end
	-- pressure: a crown of hoops that rolls out over the street
	local function wave(at: Vector3, r: number, color: Color3)
		FX.Ring(at + V(0, 0.35, 0), 2, r * 1.04, INK, 0.62)
		FX.Ring(at + V(0, 0.5, 0), 2, r, color, 0.6)
		FX.Ring(at + V(0, 0.65, 0), 1, r * 0.7, BONE, 0.45, "FX_Ring")
	end
	local function hold(at: Vector3, dir: Vector3): CFrame -- a sword hand whose blade points along dir (body space)
		return CFrame.lookAt(at, at + dir, V(0, 1, 0.01))
	end
	-- everybody to their marks, whoever pressed first
	local function meet(c: any, a: any, spotA: Vector3, spotB: Vector3, yawA: number, yawB: number)
		if c.crew[1] == a then
			gather(c, 0.7, { spotA, spotB }, { yawA, yawB })
		else
			gather(c, 0.7, { spotB, spotA }, { yawB, yawA })
		end
	end
	-- the blocks on the street right now, armour first, spread from the boss towards the lens
	local function targets(n: number): { BasePart }
		local list: { BasePart } = {}
		for _, b in (Workspace :: any).World.Arena.Blocks:GetChildren() do
			if b:IsA("BasePart") and b.Position.Y > FLOOR - 5 and not (CameraRig.Preview and not b:GetAttribute("Practice")) then
				table.insert(list, b)
			end
		end
		local function hard(b: BasePart): boolean
			return b.Name:find("Armored") ~= nil or b:GetAttribute("Actor") == "StoneLantern" or b:GetAttribute("Actor") == "RuneStone"
		end
		table.sort(list, function(a, b)
			local ha, hb = hard(a), hard(b)
			if ha ~= hb then
				return ha
			elseif math.abs(a.Position.Z - b.Position.Z) > 0.1 then
				return a.Position.Z < b.Position.Z
			end
			return a.Position.X < b.Position.X
		end)
		return table.move(list, 1, math.min(n, #list), 1, {})
	end

	-- the hit beat of a scene: the lens hangs and a hoop of ink and colour opens round the spot. Goes before `finish`,
	-- so that its strength is the one that counts
	local function punch(at: Vector3, color: Color3, power: number)
		CameraRig.Hit(power)
		for i, l: any in { { INK, 13.8, 0.52 }, { color, 13, 0.5 }, { INK, 8.6, 0.42 }, { BONE, 8, 0.4 } } do
			FX.Ring(CFrame.new(at + V(0, 0, 2 + i * 0.2)) * A(pi / 2, 0, 0), 2, l[2], l[1], l[3], i <= 2 and "FX_Shock" or "FX_Ring")
		end
	end

	-- the paint box, for the waves after this one
	stage.painted, stage.box, stage.span, stage.hoop, stage.gash, stage.cracks, stage.wave, stage.hold, stage.meet, stage.punch = painted, box, span, hoop, gash, cracks, wave, hold, meet, punch

	------------------------------------------------------------------ GoldenChampion + CrimsonCaptain: two leaders, one smile
	scenes.GoldenPressure = painted(function(c)
		local st = c.pos
		local champ, captain = who(c, "GoldenChampion"), who(c, "CrimsonCaptain")
		local gp, cp = champ.pose, captain.pose
		local spotG, spotC = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		FX.Mood(hex("D8B478"), -0.1, 0.3)
		meet(c, champ, spotG, spotC, -pi / 2 - 0.6, pi / 2 + 0.6)
		run(c, 1.45, function(k) -- they look at each other, and neither stops smiling
			stand(champ)
			stand(captain)
			face(gp, "Open", "Grin")
			face(cp, k < 0.4 and "Shut" or "Open", "Smirk")
			gp.cf = body(spotG + V(k * 0.9, 0, 0), -pi / 2 - 0.55, gp.scale, 0, rad(-7 * smooth(k)))
			cp.cf = body(spotC - V(k * 0.9, 0, 0), pi / 2 + 0.55, cp.scale, 0, rad(-4 * smooth(k)))
			gp.rh, gp.lh = reach(1.12, -0.55, 0.1), reach(-1.12, -0.55, 0.1) -- fists on the hips
			if k > 0.62 and c.once("glint") then
				FX.Star(CFrame.new(gp.cf * (V(0.25, -0.25, -1.2) * gp.scale) + V(0, 0, 0.8)), 2.4, WHITE, 0.4)
				FX.Sound("tick", 1.4, 1.2)
			end
			cam(st + V(-1.5 + k * 3, 3.4, 13.5 - k * 3.2), st + V(0, 3.5, 0), 48, -3 + k * 3)
		end)
		local split = cracks(c, st + V(0, 0.15, 0), 15, CRIMSON)
		FX.Mood(hex("C46A5A"), -0.3, 0.2, -0.1)
		FX.Sound("sub", 0.6, 1.6)
		run(c, 2.4, function(k, dt, t) -- the pressure goes out, and the street feels it
			face(gp, "Open", "Grin")
			face(cp, "Open", "Smirk")
			gp.cf = body(spotG + V(0.9, 0, 0), pi + 0.35, gp.scale, 0, rad(5))
			cp.cf = body(spotC - V(0.9, 0, 0), pi - 0.35, cp.scale, 0, rad(5))
			local spread = out(k * 2)
			gp.rh, gp.lh = reach(1.12, -0.55, 0.1):Lerp(reach(1.5, 0.35, -0.3), spread), reach(-1.12, -0.55, 0.1):Lerp(reach(-1.5, 0.35, -0.3), spread)
			cp.rh = reach(1.28, -0.3, -0.25):Lerp(reach(1.35, -0.7, 0.3), spread)
			split(out(k * 1.4))
			if every(t, dt, 5) then
				wave(st, 24 + k * 12, math.floor(t * 5) % 2 == 0 and GOLD or CRIMSON)
				FX.Sound("boom", 0.5 + k * 0.2, 0.9)
				FX.Shake(0.6)
			end
			if every(t, dt, 13) then
				local a = rng:NextNumber(0, 2 * pi)
				local from = st + V(cos(a) * 5, 1 + k * 3, sin(a) * 4)
				FX.Bolt(from, from + V(cos(a) * 8, rng:NextNumber(1, 5), sin(a) * 5), k < 0.5 and CRIMSON or INK, 0.2, 2, 0.5)
				FX.Puffs(st + V(cos(a) * 9, 0.4, sin(a) * 7), 2, 3, 1.3, hex("CDBDB4"), 0.5, 2.5)
			end
			cam(st + V(sin(k * 1.2 - 0.6) * 5, 2 + k * 2, 14 + k * 3), st + V(0, 4.2, 0), 56, 4 - k * 8)
		end)
		local sky = V(0, FLOOR + 33, FIELD.Z + 12)
		local from = spotG + V(0.9, 1.645 * gp.scale, 0)
		FX.Ring(spotG + V(0.9, 0.4, 0), 1, 12, GOLD, 0.5)
		FX.Sound("jump", 0.5, 1.7)
		FX.Shake(1.1)
		run(c, 3.2, function(k, dt, t) -- up, until the street is small
			split(1 - k)
			stand(captain)
			face(cp, "Open", "Smirk")
			cp.cf = body(spotC - V(0.9, 0, 0), 0.35, cp.scale, 0, rad(10))
			stand(champ)
			face(gp, "Open", "Grin")
			local at = from:Lerp(sky, out(k, 2)) + V(0, 0, sin(k * pi) * 3)
			gp.cf = CFrame.new(at) * A(0, pi * (1 - smooth(seg(k, 0.4, 0.9))), 0) * A(rad(-12), 0, 0)
			local pull = smooth(seg(k, 0.45, 1))
			gp.rh, gp.lh = reach(0.9, 1.5, -0.3):Lerp(reach(1.45, 0.75, 0.9), pull), reach(-1.3, -0.4, 0.3):Lerp(reach(-0.7, 0.2, -1.4), pull)
			gp.fist = 1 + pull * 1.8
			if every(t, dt, 26) then
				FX.Ring(CFrame.new(at - V(0, 3, 0)), 2.5, 5, GOLD, 0.3, "FX_Ring")
			end
			cam(sky + V(5 - k * 3, -9 + k * 4, 15 - k * 2), at + V(0, 0.8, 0), 58, -8 + k * 6)
		end)
		local fist = prop(c, "GiantFist", GOLD, 0.12)
		local mark = FIELD + V(0, 0.2, 4)
		FX.SpeedLines(0.9, hex("FFE9B0"))
		FX.Sound("lunge", 0.4, 1.9)
		run(c, c.data.HitAt, function(k, dt, t) -- and down, with the pressure on top
			local f = inn(seg(k, 0.12, 1), 2)
			local at = sky:Lerp(mark + V(0, 3, 0), f)
			lunge(champ, at, mark - V(0, 6, 0))
			gp.fist, gp.fire = 2.4, 0
			cp.cf = body(spotC - V(0.9, 0, 0), 0.2, cp.scale, 0, rad(-6))
			cp.rh = reach(0.5, 0.35 - k * 0.5, -1.6)
			fist(CFrame.lookAt(at - V(0, 2.5, 0), at - V(0, 9, 0.01)) * FX.FLIP, 1.2 + f * 2)
			if every(t, dt, 18) then
				FX.Ring(CFrame.new(at), 3, 9 + f * 8, math.floor(t * 18) % 2 == 0 and GOLD or CRIMSON, 0.35, "FX_Ring")
				FX.Shake(0.4 + f * 0.2)
			end
			cam(V(-17 + k * 4, FLOOR + 9, 21 - k * 3), at:Lerp(mark, 0.35), 64, 5)
		end)
		fist(AWAY, 0.1)
		local ground = cracks(c, mark, 32, GOLD)
		wave(mark, 40, GOLD)
		FX.Rubble(mark, 14, 15, hex("4A4650"))
		FX.Puffs(mark + V(0, 0.8, 0), 12, 22, 3, hex("E8DCC8"), 0.9, 4)
		punch(V(0, FLOOR + 9, BOSS.Z + 10), GOLD, 1.1)
		finish(GOLD)
		scatter(c, function(k)
			ground(out(k * 2.6, 2) * (1 - inn(seg(k, 0.75, 1), 1)))
		end)
	end)

	------------------------------------------------------------------ RubberCaptain + CrimsonCaptain: back to back, then across each other
	scenes.TwinCaptains = painted(function(c)
		local st = c.pos
		local rubber, crimson = who(c, "RubberCaptain"), who(c, "CrimsonCaptain")
		local rp, cp = rubber.pose, crimson.pose
		local spotR, spotC = st - V(2.35, 0, 0), st + V(2.35, 0, 0)
		FX.Mood(hex("D09088"), -0.12, 0.3)
		meet(c, rubber, spotR, spotC, pi / 2 + 0.75, -pi / 2 - 0.75)
		wave(st, 14, CRIMSON)
		run(c, 1.4, function(k) -- back to back
			stand(rubber)
			stand(crimson)
			face(rp, k < 0.35 and "Shut" or "Open", "Grin")
			face(cp, k < 0.35 and "Shut" or "Open", "Smirk")
			rp.cf = body(spotR, pi / 2 + 0.75, rp.scale, 0, rad(5))
			cp.cf = body(spotC, -pi / 2 - 0.75, cp.scale, 0, rad(5))
			rp.rh, rp.lh = reach(0.35, -0.2, -1.2, 80), reach(-0.45, -0.3, -1.2, 80) -- fist in palm
			cam(st + V(3 - k * 6, 2.8, 12 - k * 2), st + V(0, 3.6, 0), 46, 4 - k * 6)
		end)
		local fist = prop(c, "GiantFist")
		local crown = { hoop(c, GOLD, 0.1), hoop(c, CRIMSON, 0) }
		run(c, 2.45, function(k, dt, t) -- one arm goes back a whole street, one sword comes out
			face(rp, "Open", "Open")
			face(cp, "Open", "Smirk")
			local wind = out(seg(k, 0, 0.7))
			rp.cf = body(spotR - V(wind, 0, 0), lerp(pi / 2 + 0.75, 0.45, smooth(k * 1.5)), rp.scale, 0, rad(9 * wind))
			cp.cf = body(spotC + V(wind, 0, 0), lerp(-pi / 2 - 0.75, -0.6, smooth(seg(k, 0.3, 0.9))), cp.scale, 0, rad(-6 * wind))
			rp.lh = reach(-0.6, 0.2, -1.35)
			local palm = st + V(-7 - wind * 9, 5 + wind * 3.5, 5 + wind * 2)
			local f = CFrame.lookAt(palm, BOSS)
			fist(f * FX.FLIP, 0.5 + wind * 1.9)
			rp.rh = CFrame.new(rp.cf:PointToObjectSpace((f * CFrame.new(0, 0, 1.6 * (0.5 + wind * 1.9))).Position) / rp.scale)
			rp.armWidth = 0.13 + wind * 0.13
			cp.swords = k > 0.3 and 1 or 0
			local up = smooth(seg(k, 0.3, 0.85))
			cp.rh = hold(V(-0.6, -0.6, -0.9), V(-1, -0.4, 0.3)):Lerp(hold(V(1.3, 0.9, -0.4), V(0.5, 1, 0.25)), up)
			if k > 0.3 and c.once("draw") then
				FX.Sound("draw", 0.7, 1.4)
				FX.Star(CFrame.new(crimson.rig:HandWorld().Position + V(0, 1, 1)), 3.4, BONE, 0.35)
			end
			crown[1](CFrame.new(st + V(0, 0.4, 0)) * A(0, t * 3, 0), 9 * wind + 0.6 * sin(t * 20))
			crown[2](CFrame.new(st + V(0, 0.6, 0)) * A(0, -t * 3, 0), 7 * wind)
			if every(t, dt, 11) then
				local a = rng:NextNumber(0, 2 * pi)
				FX.Bolt(st + V(cos(a) * 4, 1, sin(a) * 3), st + V(cos(a) * 10, 5, sin(a) * 5), CRIMSON, 0.18, 2, 0.45)
				FX.Shake(0.3 + k * 0.3)
			end
			cam(st + V(5 - k * 3, 5 + k * 2, 19), st + V(-2.5, 5.2, 0), 60, -5 + k * 5)
		end)
		crown[1]()
		crown[2]()
		-- the cross: his fist from the left, the other's blade from the right, both through one point
		local heart = V(0, FLOOR + 9, BOSS.Z + 12)
		local A1, B1 = heart + V(-23, 13, 9), heart + V(17, -10, -1)
		local A2, B2 = heart + V(23, 13, 9), heart + V(-17, -10, -1)
		local gold, red = gash(c, GOLD), gash(c, CRIMSON)
		FX.SpeedLines(0.9, hex("FFD8CC"))
		FX.Sound("lunge", 0.5, 1.9)
		run(c, 3.35, function(k, dt, t)
			local go = inn(k, 1.7)
			face(rp, "Open", "Open")
			face(cp, "Open", "Open")
			rp.cf = body(spotR - V(1, 0, 0), 0.45 - 0.9 * go, rp.scale, 0, rad(9 - 26 * go))
			local at = (st + V(-16, 8.5, 7)):Lerp(A1, go)
			local f = CFrame.lookAt(at, B1)
			fist(f * FX.FLIP, 2.4 + go)
			rp.rh, rp.armWidth = CFrame.new(rp.cf:PointToObjectSpace((f * CFrame.new(0, 0, 1.6 * (2.4 + go))).Position) / rp.scale), 0.28
			local fly = (spotC + V(1, 3.3, 0)):Lerp(A2, go)
			cp.swords = 1
			cp.cf = CFrame.lookAt(fly, B2) * A(rad(-16), 0, 0)
			cp.rh = hold(V(1.35, 0.6, 0.1), V(0.8, 0.5, 0.7))
			if every(t, dt, 28) then
				FX.Fade(FX.Ball(fly, 2.4, CRIMSON, 0.2), 0.3, { Size = V(0.1, 0.1, 0.1) })
				FX.Fade(FX.Ball(at, 3.4, GOLD, 0.2), 0.3, { Size = V(0.1, 0.1, 0.1) })
			end
			cam(st + V(0, 8, 21 - go * 7), st:Lerp(heart, 0.25 + go * 0.75) + V(0, 4 - go * 4, 0), 64, 3 - k * 3)
		end)
		run(c, c.data.HitAt, function(k, dt, t)
			local go = out(seg(k, 0, 0.32), 2)
			if c.once("cross") then
				FX.ImpactFrame(CRIMSON)
				FX.Star(CFrame.new(heart + V(0, 0, 2)), 10, WHITE, 0.4)
				FX.Sound("cleave", 0.6, 1.8)
				FX.Sound("boom", 0.7, 1.5)
				FX.Shake(1.25)
				for i, color in { GOLD, CRIMSON } do
					FX.Ring(CFrame.new(heart) * A(pi / 2, 0, 0), 2, 15 + i * 5, color, 0.6)
				end
			end
			local at = A1:Lerp(B1, go)
			local f = CFrame.lookAt(at, B1 + (B1 - A1))
			fist(k < 0.4 and f * FX.FLIP or AWAY, 3.4)
			rp.rh = k < 0.4 and CFrame.new(rp.cf:PointToObjectSpace((f * CFrame.new(0, 0, 5.4)).Position) / rp.scale) or reach(0.4, 0.3, -1.6)
			rp.armWidth = k < 0.4 and 0.28 or 0.13
			cp.cf = CFrame.lookAt(A2:Lerp(B2, go), B2 + (B2 - A2)) * A(0, 0, -0.6)
			cp.rh = hold(V(0.2, -0.2, -1.4), V(-0.8, -0.6, -0.5))
			local w = 2.6 * (1 - inn(seg(k, 0.45, 1), 2) * 0.8)
			gold(A1, A1:Lerp(B1, go), w)
			red(A2 + V(0, 0, 0.6), A2:Lerp(B2, go) + V(0, 0, 0.6), w)
			if k > 0.3 and every(t, dt, 9) then
				wave(V(0, FLOOR, heart.Z + 2), 22 + k * 20, math.floor(t * 9) % 2 == 0 and GOLD or CRIMSON)
				FX.Shake(0.5)
			end
			cam(V(sin(k * 2 - 1) * 5, FLOOR + 12, heart.Z + 32 - k * 3), heart - V(0, 1, 0), 60, -4 + k * 8)
		end)
		gold()
		red()
		fist(AWAY, 0.1)
		wave(FIELD, 44, CRIMSON)
		wave(FIELD + V(0, 0.4, 0), 32, GOLD)
		finish(CRIMSON)
		scatter(c)
	end)

	------------------------------------------------------------------ TriplePirate + SpottedSurgeon: the whole street on the table
	scenes.OpRoomBlades = painted(function(c)
		local st = c.pos
		local pirate, surgeon = who(c, "TriplePirate"), who(c, "SpottedSurgeon")
		local zp, sp = pirate.pose, surgeon.pose
		local spotZ, spotS = st - V(4.4, 0, 0), st + V(4.4, 0, 0)
		local green = pirate.hero.Color
		FX.Mood(hex("B4A8DC"), -0.15, 0.3)
		meet(c, pirate, spotZ, spotS, pi - 0.4, pi + 0.4)
		local core, skin = keep(c, FX.Ball(V(0, -120, 0), 1, LILAC, 0.1)), keep(c, FX.Ball(V(0, -120, 0), 1, VIOLET, 0.55))
		local rims = {}
		for i = 1, 5 do
			rims[i] = hoop(c, i == 1 and VIOLET or LILAC, i == 1 and 0 or 0.25)
		end
		local function room(at: Vector3, r: number, tr: number, t: number)
			skin.Size, skin.CFrame, skin.Transparency = V(2, 2, 2) * r, CFrame.new(at), tr
			for i, ring in rims do
				local lat = (i - 1) * rad(19)
				ring(CFrame.new(at + V(0, sin(lat) * r + 0.3, 0)) * A(0, t * (i % 2 == 0 and 2 or -2), 0), cos(lat) * r * 1.005)
			end
		end
		run(c, 1.5, function(k, dt, t) -- a small room in an open hand
			stand(pirate)
			stand(surgeon)
			face(zp, "Open", "Smirk")
			face(sp, k < 0.4 and "Shut" or "Open", "Smirk")
			zp.cf, sp.cf = body(spotZ, pi - 0.4, zp.scale), body(spotS, pi + 0.5, sp.scale, 0, rad(4))
			zp.swords, pirate.rig.bandana = math.min(3, math.floor(k * 4.5)), k > 0.5
			zp.rh, zp.lh = reach(1.4, 0.1, -0.6, 20, -30), reach(-1.4, 0.1, -0.6, 20, 30)
			sp.rh = reach(1.28, -0.3, -0.25):Lerp(reach(0.75, 0.15, -1.25, 80), out(k * 2))
			local palm = sp.cf * (V(0.75, 0.75, -1.35) * sp.scale)
			local r = 0.2 + out(k) * 1.2
			core.Size, core.CFrame = V(1, 1, 1) * r * 0.7, CFrame.new(palm)
			room(palm, r, 0.45, t * 2)
			for i = 1, 3 do
				if k > i / 4.5 and c.once("draw" .. i) then
					FX.Sound("draw", 0.9 + i * 0.12, 0.9)
				end
			end
			if every(t, dt, 10) then
				FX.Ring(CFrame.new(palm) * A(rng:NextNumber(0, 3), 0, rng:NextNumber(0, 3)), r, r * 2.2, LILAC, 0.3, "FX_Ring")
			end
			cam(st + V(3.5 - k * 2, 3.8, 12.5 - k * 2), st + V(1 - k, 3.7, 0), 48, 4 - k * 5)
		end)
		core.CFrame = AWAY
		local blocks = {}
		for i = 1, 6 do
			blocks[i] = prop(c, i % 2 == 1 and "Block_Energy" or "Block_Armored")
		end
		local heart = V(0, FLOOR, FIELD.Z - 3)
		-- six blocks hang in the room, three above three; swap: 0..1 how far they have traded places
		local function table6(up: number, swap: number, t: number)
			for i = 1, 6 do
				local col, high = (i - 1) // 2 - 1, i % 2 == 1
				local arc = smooth(swap) * pi
				local y = 10 + (high and 1 or -1) * cos(arc) * 3.6
				local z = heart.Z + 11 + (high and 1 or -1) * sin(arc) * 4
				blocks[i](CFrame.new(col * 9.5, FLOOR + y - (1 - up) * 14, z) * A(sin(t * 2 + i) * 0.12, arc * 2, cos(t * 2.3 + i) * 0.1), 1.15 * math.max(0.01, up))
			end
		end
		FX.Mood(hex("9A8CD8"), -0.25, 0.25)
		FX.Sound("sub", 0.9, 1.5)
		FX.Shake(1)
		run(c, 2.35, function(k, dt, t) -- and then it is as big as the street
			local e = out(k * 1.3)
			room((spotS + V(-1, 5, -2)):Lerp(heart, smooth(k * 1.6)), 2 + e * 22, 0.74, t)
			table6(out(seg(k, 0.35, 1)), 0, t)
			face(sp, "Open", "Open")
			face(zp, "Open", "Smirk")
			zp.cf, sp.cf = body(spotZ, 0.15, zp.scale, 0, rad(-14 * k)), body(spotS, 0.2, sp.scale, 0, rad(-6))
			sp.rh = reach(0.75, 0.15, -1.25, 80):Lerp(reach(0.9, 1.3, -0.9, 100), e)
			zp.rh, zp.lh = reach(-0.45, -0.1, -1.25, 0, 55), reach(0.45, -0.1, -1.25, 0, -55)
			if every(t, dt, 8) then
				FX.Ring(heart + V(0, 0.4, 0), 6, 26, LILAC, 0.5, "FX_Ring")
				FX.Sound("wind", 0.9 + k * 0.4, 0.6, 0.3)
			end
			cam(st + V(7 - k * 5, 8 + k * 5, 18 + k * 3), heart + V(0, 5 + k * 3, 12 - k * 8), 64, -4 + k * 4)
		end)
		local cuts = { gash(c, green), gash(c, VIOLET), gash(c, green) }
		local ways = {
			{ V(-19, 16, heart.Z + 17), V(17, 5, heart.Z + 14) },
			{ V(19, 16, heart.Z + 17), V(-17, 5, heart.Z + 14) },
			{ V(-21, 10, heart.Z + 17), V(21, 10, heart.Z + 14) },
		}
		FX.SpeedLines(0.6, LILAC)
		run(c, 3.35, function(k, _, t) -- three cuts, and he changes places with the surgeon between them
			room(heart, 24, 0.78, t)
			table6(1, 0, t)
			local n = math.min(3, 1 + math.floor(k * 3))
			for i, way in ways do
				local e = out(seg(k, (i - 1) / 3, (i - 1) / 3 + 0.22), 2)
				local a, b = way[1] + V(0, FLOOR, 0), way[2] + V(0, FLOOR, 0)
				cuts[i](e > 0 and a or nil, a:Lerp(b, e), 1.5 * (1 - 0.75 * seg(k, i / 3, i / 3 + 0.4)))
				if i == n then
					local s = i % 2 == 1 and pirate or surgeon
					local other = s == pirate and surgeon or pirate
					local p = s.pose
					face(p, "Open", "Open")
					p.swords = s == pirate and 3 or 1
					p.cf = CFrame.lookAt(a:Lerp(b, e) + V(0, 0, 1.5), b + (b - a) + V(0, 0, 1.5)) * A(rad(-12), 0, i == 2 and -0.5 or 0.5)
					p.rh, p.lh = reach(1.35, 0.1, -0.7, 0, -50), reach(-1.35, 0.1, -0.7, 0, 50)
					other.pose.cf = body(other == pirate and spotZ or spotS, 0, other.pose.scale, 0, rad(-10))
					if c.once("cut" .. i) then
						FX.Sound("slash", 0.8 + i * 0.12, 1.4)
						FX.Sound("tick", 0.8, 1)
						FX.Shake(1.2)
						FX.Star(CFrame.new(a), 4, LILAC, 0.3)
					end
				end
			end
			cam(V(5 - k * 10, FLOOR + 13, heart.Z + 38), V(0, FLOOR + 9.5, heart.Z + 11), 60, 5 - k * 10)
		end)
		run(c, c.data.HitAt, function(k, dt, t) -- a snap of the fingers: everything stands somewhere else
			room(heart, 24 * (1 - 0.86 * inn(seg(k, 0.62, 1), 2)), 0.72, t * 2)
			table6(1 - inn(seg(k, 0.7, 1), 2), seg(k, 0.12, 0.62), t)
			for _, q in cuts do
				q()
			end
			stand(pirate)
			stand(surgeon)
			face(zp, "Open", "Grin")
			face(sp, "Open", "Smirk")
			zp.swords, sp.swords = 3, 0
			zp.cf, sp.cf = body(spotS, 0.2, zp.scale), body(spotZ, -0.2, sp.scale)
			zp.rh, zp.lh = reach(1.4, -0.2, 0.3, 0, -140), reach(-1.4, -0.2, 0.3, 0, 140)
			sp.rh = reach(0.9, 1.3, -0.9, 100)
			if k > 0.12 and c.once("snap") then
				FX.Sound("tick", 0.6, 1.8)
				FX.ImpactFrame(VIOLET)
				FX.Ring(heart + V(0, 0.5, 0), 4, 30, VIOLET, 0.6)
				FX.Shake(1.1)
			end
			if every(t, dt, 9) then
				FX.Ring(CFrame.new(0, FLOOR + 10, heart.Z + 11) * A(pi / 2, 0, 0), 4, 15, LILAC, 0.35, "FX_Ring")
			end
			cam(V(-4 + k * 4, FLOOR + 12, heart.Z + 34 + k * 2), V(0, FLOOR + 9, heart.Z + 10), 62, -4 + k * 4)
		end)
		skin.CFrame = AWAY
		for i = 1, 6 do
			blocks[i](AWAY, 0.1)
		end
		for _, ring in rims do
			ring()
		end
		finish(VIOLET)
		scatter(c)
	end)

	------------------------------------------------------------------ FlameChef + BlazingBrother: dinner is served
	scenes.BlueFlameFeast = painted(function(c)
		local st = c.pos
		local chef, brother = who(c, "FlameChef"), who(c, "BlazingBrother")
		local fp, bp = chef.pose, brother.pose
		local spotF, spotB = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		FX.Mood(hex("D8A888"), -0.18, 0.3)
		meet(c, chef, spotF, spotB, pi - 0.4, pi + 0.4)
		run(c, 1.35, function(k, dt, t) -- a heel catches fire
			stand(chef)
			stand(brother)
			face(fp, k < 0.4 and "Shut" or "Open", "Smirk")
			face(bp, "Open", "Smirk")
			local up = out(seg(k, 0.15, 0.6))
			fp.cf, bp.cf = body(spotF, pi - 0.35, fp.scale, 0, rad(7 * up)), body(spotB, pi + 0.5, bp.scale)
			fp.rh, fp.lh = reach(1.0, -0.72, 0.12, 0, 0, 30), reach(-1.0, -0.72, 0.12, 0, 0, -30) -- hands in the pockets
			fp.kick, fp.flow, fp.fire = true, V(0, 1, 0), up * 1.4
			fp.rf = foot(0.42, -1.45, 0):Lerp(foot(1.15, -0.35, -0.75, 40), up)
			if k > 0.2 and c.once("lit") then
				FX.Sound("boom", 1.4, 1)
				FX.Ring(spotF + V(0, 0.3, 0), 1, 8, EMERALD, 0.45)
				FX.Shake(0.7)
			end
			if every(t, dt, 14) then
				FX.Burst(fp.cf * (fp.rf.Position * fp.scale), "spark", 4, BONE, EMERALD, 14, 0.9, 0.4, V(0, 10, 0))
			end
			cam(spotF + V(3.4 - k, 2.4, 10 - k * 1.5), spotF + V(1.2, 3.1, 0), 50, -6)
		end)
		run(c, 1.95, function(k, dt, t) -- a fist answers
			face(bp, "Open", "Grin")
			local up = out(seg(k, 0, 0.45))
			bp.cf = body(spotB, pi + 0.25, bp.scale, 0, rad(8 * up))
			bp.rh, bp.lh = reach(1.28, -0.3, -0.25):Lerp(reach(0.85, 1.55, -0.3), up), reach(-0.75, 1.1, -0.75, 30)
			bp.fire, bp.flow, bp.fist = up * 1.5, V(0, 1, 0), 1 + up * 0.5
			if c.once("lit2") then
				FX.Sound("boom", 1.1, 1.2)
				FX.Ring(spotB + V(0, 0.3, 0), 1, 9, ORANGE, 0.45)
				FX.Shake(0.9)
			end
			if every(t, dt, 14) then
				FX.Burst(brother.rig:HandWorld().Position, "spark", 5, hex("FFE27A"), ORANGE, 16, 1, 0.4, V(0, 10, 0))
			end
			cam(spotB + V(-3 + k, 2.8, 9.6 - k), spotB + V(-0.9, 3.9, 0), 50, 6)
		end)
		-- three laps round the middle of the field, each lap tighter, the two fires behind them become one
		local TRAIL = 22
		local tails = { {}, {} }
		for j = 1, 2 do
			for i = 1, TRAIL do
				local m = keep(c, FX.Mesh("FX_Flame", AWAY, 1, WHITE, 0.08))
				tails[j][i] = { m = m, base = m.Size }
			end
		end
		local centre = FIELD + V(0, 2.6, 4)
		local LAPS = 3 * 2 * pi
		local function lap(j: number, k: number): Vector3
			local a = (j - 1) * pi + pi / 2 + k * LAPS
			local r = lerp(17, 7, smooth(k))
			return centre + V(cos(a) * r, 0.6 + k * 2.5, sin(a) * r * 0.8)
		end
		FX.SpeedLines(0.5, hex("FFE0B8"))
		FX.Sound("lunge", 0.7, 1.4)
		FX.Mood(hex("90B8C8"), -0.25, 0.8)
		run(c, 3.4, function(k, dt, t)
			local ride = 0.75 * k + 0.25 * inn(k, 2)
			for j, a in { chef, brother } do
				local at, nxt = lap(j, ride), lap(j, math.min(1.02, ride + 0.02))
				local p = a.pose
				local own = j == 1 and EMERALD or ORANGE
				lunge(a, (a == chef and spotF or spotB):Lerp(at, out(k * 7)) + V(0, 3.2 * (1 - out(k * 7)), 0), nxt + (nxt - at) * 3)
				if a == chef then
					p.fist, p.kick, p.flow, p.boot = 1, true, V(0, 0.3, 1), 1.4
					p.rf = foot(0.35, -0.5, -1.35, 70)
					p.rh, p.lh = reach(1.2, -0.3, 0.6), reach(-1.2, -0.3, 0.6)
				end
				for i, f in tails[j] do
					local back = ride - i * 0.0125
					if back <= 0 then
						f.m.CFrame = AWAY
						continue
					end
					local s = (1 - i / (TRAIL + 1)) * (1 + 0.2 * sin(t * 22 + i * 1.7))
					f.m.Color = own:Lerp(AZURE, smooth(k * 1.25)):Lerp(WHITE, i % 4 == 0 and 0.35 or 0)
					f.m.Size = f.base * V(1.3 * s + 0.05, 2.5 * s + 0.05, 1.3 * s + 0.05)
					f.m.CFrame = CFrame.new(lap(j, back) + V(0, f.m.Size.Y * 0.3 - 1.5, 0)) * A(0, t * 6 + i, 0)
				end
			end
			if every(t, dt, 10) then
				FX.Ring(V(centre.X, FLOOR + 3, centre.Z), 4, 18 - k * 6, k < 0.5 and ORANGE or AZURE, 0.35, "FX_Ring")
				FX.Sound("wind", 0.8 + k * 0.7, 0.8, 0.3)
				FX.Shake(0.3 + k * 0.3)
			end
			cam(V(10 - k * 12, FLOOR + 20 - k * 4, centre.Z + 32 - k * 3), centre + V(0, 1 + k * 2, 0), 62, 6 - k * 10)
		end)
		for _, tail in tails do
			for _, f in tail do
				f.m.CFrame = AWAY
			end
		end
		local stove, hob = blaze(c, AZURE, hex("D8FFF2"), 0.02), blaze(c, EMERALD, AZURE, 0.12)
		local rims = { hoop(c, INK, 0, "FX_Shock"), hoop(c, EMERALD, 0, "FX_Shock"), hoop(c, ORANGE, 0.1) }
		local hearth = V(centre.X, FLOOR + 0.3, centre.Z)
		FX.ImpactFrame(AZURE)
		FX.Sound("boom", 0.6, 1.7)
		FX.Shake(1.25)
		local function burn(size: number, t: number)
			stove(hearth, 5.5 * size, 11 * size, t)
			hob(hearth, 8 * size, 5.5 * size, t * 0.8)
			for i, ring in rims do
				ring(CFrame.new(hearth + V(0, i * 0.08, 0)) * A(0, t * (i % 2 == 0 and 2 or -2), 0), (i == 1 and 14.6 or i == 2 and 14 or 10) * size)
			end
		end
		run(c, c.data.HitAt, function(k, dt, t) -- the stove is lit
			burn(out(k * 2, 2) * (1 + 0.25 * inn(k, 2)), t)
			for j, a in { chef, brother } do
				local s = j == 1 and -1 or 1
				stand(a)
				local p = a.pose
				face(p, "Open", "Open")
				p.cf = CFrame.lookAt(hearth + V(s * lerp(7, 4, k), 12 + sin(k * pi) * 5 + k * 3, 6), BOSS) * A(0, 0, s * -0.3)
				if a == chef then
					p.kick, p.fire, p.flow, p.boot = true, 2, V(0, 1, 0.3), 1.5
					p.rf = foot(0.5, 0.9 - k * 1.6, -1.4, 90)
				else
					p.fist, p.fire, p.flow = 1.9, 2, V(0, 1, 0.3)
					p.rh = reach(1.2, 1.3 - k * 1.2, -0.4 - k)
				end
			end
			if every(t, dt, 14) then
				local a = rng:NextNumber(0, 2 * pi)
				FX.Burst(hearth + V(cos(a) * 9, 2, sin(a) * 9), "spark", 6, BONE, AZURE, 24, 1.4, 0.5, V(0, 16, 0))
				FX.Shake(0.8)
			end
			cam(V(-7 + k * 5, FLOOR + 11 + k * 3, hearth.Z + 33 - k * 3), hearth + V(0, 8.5, 0), 62, -5 + k * 5)
		end)
		finish(EMERALD)
		scatter(c, function(k, t)
			burn(1.1 * (1 - 0.9 * inn(k, 2)), t)
		end)
	end)

	------------------------------------------------------------------ CrimsonCaptain + SpottedSurgeon: six marks, one cut
	scenes.RedDiagnosis = painted(function(c)
		local st = c.pos
		local captain, surgeon = who(c, "CrimsonCaptain"), who(c, "SpottedSurgeon")
		local cp, sp = captain.pose, surgeon.pose
		local spotC, spotS = st - V(4.2, 0, 0), st + V(4.2, 0, 0)
		local red = hex("D93B4E")
		FX.Mood(hex("C49AA8"), -0.18, 0.3)
		meet(c, captain, spotC, spotS, pi - 0.4, pi + 0.4)
		run(c, 1.45, function(k) -- two fingers find the weak spot
			stand(captain)
			stand(surgeon)
			face(sp, k < 0.35 and "Shut" or "Open", "Smirk")
			face(cp, "Open", "Smirk")
			cp.cf = body(spotC, pi - 0.5, cp.scale)
			local up = out(seg(k, 0.25, 0.65))
			sp.cf = body(spotS, pi + 0.3, sp.scale, 0, rad(4 * up))
			sp.point = k > 0.25
			sp.rh = reach(1.28, -0.3, -0.25):Lerp(reach(0.55, 0.2, -1.5), up)
			if k > 0.45 and c.once("aim") then
				local tip = surgeon.rig:HandWorld().Position + V(-0.3, 0, 1.4)
				FX.Star(CFrame.new(tip), 3, WHITE, 0.35)
				FX.Ring(CFrame.new(tip) * A(pi / 2, 0, 0), 0.4, 4.5, red, 0.5, "FX_Ring")
				FX.Sound("tick", 1.1, 1.6)
			end
			cam(spotS + V(-4.6 + k, 3.4, 10.2 - k * 2), spotS + V(-1.1, 3.4, 0), 48, 5 - k * 4)
		end)
		local marks = {}
		for i, b in targets(6) do
			local half = b.ExtentsSize.Y / 2
			marks[i] = {
				at = b.Position + V(0, half + 1.1, 0.4),
				rim = hoop(c, red), ink = hoop(c, INK), inner = hoop(c, BONE),
				bars = { box(c, red), box(c, red) },
			}
		end
		FX.Mood(hex("A07888"), -0.3, 0.2, -0.35)
		run(c, 2.45, function(k, dt, t) -- six times
			face(sp, "Open", "Smirk")
			sp.cf = body(spotS, 0.25, sp.scale, 0, rad(-5))
			sp.point, sp.rh = true, reach(0.35, 0.35, -1.6)
			cp.cf = body(spotC, -0.2, cp.scale, 0, rad(-4))
			for i, m in marks do
				local from = (i - 1) * 0.12
				local e = out(seg(k, from, from + 0.25))
				local tilt = CFrame.new(m.at) * A(rad(38), 0, 0) * A(0, t * 2 + i, 0)
				local r = lerp(7, 2.5, e) * (e > 0 and 1 or 0)
				m.ink(tilt, r * 1.09)
				m.rim(tilt * CFrame.new(0, 0.06, 0), r)
				m.inner(tilt * CFrame.new(0, 0.1, 0), r * 0.55)
				for j, q in m.bars do
					q.Size = e > 0 and V(r * 2.7, 0.14, 0.3) or V(0.05, 0.05, 0.05)
					q.CFrame = e > 0 and tilt * CFrame.new(0, 0.12, 0) * A(0, j * pi / 2, 0) or AWAY
				end
				if e > 0 and c.once("mark" .. i) then
					FX.Sound("tick", 1 + i * 0.12, 1.4)
					FX.Shake(0.35)
				end
			end
			if every(t, dt, 6) then
				FX.Ring(FIELD + V(0, 0.4, -4), 3, 28, BLOOD, 0.5, "FX_Ring")
			end
			cam(V(5 - k * 6, FLOOR + 17 + k * 2, 17 - k * 4), V(0, FLOOR + 1.5, FIELD.Z - 3), 60, 3 - k * 5)
		end)
		local sky = V(17, FLOOR + 25, FIELD.Z + 14)
		FX.Sound("jump", 0.7, 1.5)
		run(c, 3.2, function(k, dt, t) -- the captain is already in the air
			stand(captain)
			face(cp, k < 0.55 and "Shut" or "Open", "Smirk")
			local at = (spotC + V(0, 3.3, 0)):Lerp(sky, out(k, 2))
			cp.cf = CFrame.new(at) * A(0, lerp(0.2, pi + 0.45, smooth(k * 1.8)), 0) * A(rad(-6), 0, rad(-8))
			cp.swords = k > 0.4 and 1 or 0
			cp.rh = hold(V(-0.65, -0.6, -0.85), V(-1, -0.4, 0.3)):Lerp(hold(V(1.25, 0.95, -0.35), V(0.55, 1, 0.3)), smooth(seg(k, 0.4, 0.85)))
			if k > 0.42 and c.once("draw") then
				FX.Sound("draw", 0.6, 1.6)
				FX.Star(CFrame.new(captain.rig:HandWorld().Position + V(0, 0.6, 1.2)), 4, BONE, 0.4)
			end
			sp.cf = body(spotS, 0.25, sp.scale, 0, rad(-5))
			if every(t, dt, 16) then
				FX.Fade(FX.Ball(at, 2, CRIMSON, 0.15), 0.3, { Size = V(0.1, 0.1, 0.1) })
			end
			cam(sky + V(-3 + k, -3.5 + k * 1.5, 12.5 - k * 2), at + V(0, 0.6, 0), 54, -8 + k * 5)
		end)
		local blade = gash(c, red)
		local A1, B1 = V(24, FLOOR + 22, FIELD.Z + 11), V(-25, FLOOR + 2, FIELD.Z - 5)
		FX.SpeedLines(0.6, hex("FFD0D4"))
		run(c, c.data.HitAt, function(k, dt, t) -- one diagonal through all of them, then they fall apart together
			local go = out(seg(k, 0.1, 0.38), 2)
			face(cp, "Open", "Open")
			cp.swords = 1
			cp.cf = CFrame.lookAt(A1:Lerp(B1, go) + V(0, 1, 1.5), B1 + (B1 - A1)) * A(rad(-10), 0, 0.5)
			cp.rh = go < 0.05 and hold(V(1.3, 0.9, 0), V(0.6, 0.8, 0.6)) or hold(V(-0.4, -0.3, -1.3), V(-1, -0.5, -0.2))
			sp.cf = body(spotS, 0.2, sp.scale)
			face(sp, "Shut", "Smirk")
			blade(go > 0 and A1 or nil, A1:Lerp(B1, go), 3 * (1 - 0.92 * inn(seg(k, 0.4, 0.95), 2)))
			if k > 0.1 and c.once("cut") then
				FX.Sound("cleave", 0.6, 1.9)
				FX.Shake(1.3)
			end
			for i, m in marks do
				-- a hush, then every mark splits along the cut
				local gone = seg(k, 0.62, 0.95)
				local tilt = CFrame.new(m.at) * A(rad(38), 0, 0) * A(0, t * 2 * (1 - gone) + i, 0)
				local r = 2.5 * (1 + 0.5 * gone)
				m.ink(tilt, gone < 0.5 and r * 1.09 or 0)
				m.rim(tilt, gone < 0.5 and r or 0)
				m.inner(tilt, gone < 0.2 and r * 0.55 or 0)
				for j, q in m.bars do
					local s = j == 1 and -1 or 1
					q.Size, q.CFrame = V(6.5 * (1 - gone) + 0.05, 0.16, 0.42), CFrame.new(m.at + V(s * gone * 2.5, s * gone * 1.5, 1)) * A(0, 0, rad(24))
				end
				if gone > 0 and c.once("burst" .. i) then
					FX.Star(CFrame.new(m.at + V(0, 0.5, 1)), 5, BONE, 0.4)
					FX.Ring(CFrame.new(m.at), 1, 6, red, 0.45)
					FX.Rubble(m.at, 5, 5, hex("4A4650"))
				end
			end
			if k > 0.62 and c.once("all") then
				FX.ImpactFrame(red)
				FX.Sound("boom", 0.6, 1.8)
				FX.Shake(1.25)
			end
			cam(V(4 - k * 6, FLOOR + 17, 16 - k * 3), V(0, FLOOR + 4, FIELD.Z - 4), 62, 5 - k * 7)
		end)
		blade()
		for _, m in marks do
			m.ink()
			m.rim()
			m.inner()
			for _, q in m.bars do
				q.CFrame = AWAY
			end
		end
		finish(red)
		scatter(c)
	end)

	return scenes
end
