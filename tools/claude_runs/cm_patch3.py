import re
def load(f): return open(f,encoding='utf-8',newline='').read()
def save(f,s): open(f,'w',encoding='utf-8',newline='').write(s)
def r(s,a,b):
    assert s.count(a)==1,(s.count(a),a[:70]); return s.replace(a,b)
f='src/Shared/HeroPowers.luau'; s=load(f); crlf='\r\n' in s; s=s.replace('\r\n','\n')
# rows as it was before round 1
s=r(s,"-- struck: called with every block of a row that is hit and still stands\n","")
s=r(s,"fn: ((number, number) -> ())?, struck: ((any) -> ())?)\n	for i = 1, 8 do\n		later(c, (i - 1) * step","fn: ((number, number) -> ())?)\n	for i = 1, 8 do\n		later(c, (i - 1) * step")
s=r(s,'''			local met = {}
			where(c, dmg, function(b)
				local inRow = abs(b.z - z) <= half
				if inRow and struck then
					table.insert(met, b)
				end
				return inRow
			end)
			for _, b in met do
				if struck and c.e.running and not b.destroyed then
					struck(b)
				end
			end
''','''			where(c, dmg, function(b)
				return abs(b.z - z) <= half
			end)
''')
a=s.index("-- What the wave leaves alight burns"); b=s.index("-- the nine-tailed fox in its armor charges")
s=s[:a]+'''-- The wave runs down one lane, from the ball to the boss. What it passes burns there for BURN_TICKS beats: a block that
-- still stands (a point each beat), or the road where one stood. On each beat a flame lights the nearest block this fire
-- has not had yet, but the whole fire only BURN_BEAT of them a beat and BURN_MOST in all, no more than BURN_STEPS blocks
-- away from the lane, and nothing after BURN_SPREAD seconds. So it creeps outwards and always leaves the edges standing.
-- Client/CrimsonFX draws the flames: on every block with the attribute MoonBurn, and on the road for each "moonember".
local LANE_HALF = 6.5 -- of the lane, from its middle
local BURN_TICKS, BURN_GAP, BURN_REACH, BURN_SPREAD = 4, 0.85, 6.5, 4
local BURN_BEAT, BURN_MOST, BURN_STEPS = 3, 10, 2
local function addFlame(e: any, fire: any, x: number, z: number, steps: number, b: any?): any
	local flame = { b = b, x = x, z = z, at = e.clock:Now() + BURN_GAP, left = BURN_TICKS, steps = steps, fire = fire }
	e.powers._moonFlames = e.powers._moonFlames or {}
	table.insert(e.powers._moonFlames, flame)
	return flame
end
local function catchFire(e: any, b: any, fire: any, steps: number)
	b.moonFire = fire
	b.moonBurn = addFlame(e, fire, b.x, b.z, steps, b)
	if b.part and b.part.Parent then
		b.part:SetAttribute("MoonBurn", true)
	end
end
local function spreadFire(e: any, flame: any, now: number)
	local fire = flame.fire
	if now >= fire.untilT or flame.steps >= BURN_STEPS or fire.lit >= BURN_MOST then
		return
	end
	if now >= fire.beatAt then
		fire.beatAt, fire.beatLeft = now + BURN_GAP * 0.95, BURN_BEAT
	elseif fire.beatLeft <= 0 then
		return
	end
	local best, bd = nil, BURN_REACH * BURN_REACH
	for _, o in ipairs(e.blocks) do
		local d = (o.x - flame.x) ^ 2 + (o.z - flame.z) ^ 2
		if d <= bd and not o.destroyed and not o.moonBurn and o.moonFire ~= fire then
			best, bd = o, d
		end
	end
	if best then
		fire.beatLeft -= 1
		fire.lit += 1
		catchFire(e, best, fire, flame.steps + 1)
	end
end
local function stepMoonFire(e: any, now: number)
	local flames = e.powers._moonFlames
	e.powers._moonFlames = nil -- whoever still burns signs in again
	for _, flame in flames do
		local b = flame.b
		if b and (b.destroyed or b.moonBurn ~= flame) then
			continue
		elseif b then
			flame.x, flame.z = b.x, b.z
		end
		local beat = now >= flame.at
		if beat then
			flame.at += BURN_GAP
			flame.left -= 1
			spreadFire(e, flame, now)
		end
		if flame.left > 0 then
			e.powers._moonFlames = e.powers._moonFlames or {}
			table.insert(e.powers._moonFlames, flame)
		elseif b then
			b.moonBurn = nil
			if b.part and b.part.Parent then
				b.part:SetAttribute("MoonBurn", nil)
			end
		end
		if beat and b then
			e:DamageBlock(b, 1, flame.fire.c.pl, true)
			if not e.running then
				return
			end
		end
	end
end
function cast.GreatFireWave(c)
	local bx, bz = along(c, 1)
	fx(c, "moonwave", c.x0, c.z0, { To = world(c, bx, bz), Time = 0.72, Wide = LANE_HALF * 2 })
	local fire = lasting(c, "moonfire", BURN_SPREAD)
	fire.lit, fire.beatAt, fire.beatLeft = 0, 0, 0
	local dx, dz = bx - c.x0, bz - c.z0
	local long = math.sqrt(dx * dx + dz * dz)
	dx, dz = dx / long, dz / long
	local met = {}
	for i = 1, 8 do
		later(c, (i - 1) * 0.09, function()
			local hit = {}
			for _, b in ipairs(c.e.blocks) do
				local x, z = b.x - c.x0, b.z - c.z0
				local ahead = x * dx + z * dz
				if not b.destroyed and not met[b] and ahead >= 0 and ahead <= long * i / 8 and abs(x * dz - z * dx) <= LANE_HALF then
					met[b] = true
					table.insert(hit, b)
				end
			end
			for _, b in hit do
				if b.destroyed then -- a bomb beside it was quicker
					continue
				end
				c.e:DamageBlock(b, 1, c.pl, true)
				if not c.e.running then
					return
				elseif b.destroyed then
					addFlame(c.e, fire, b.x, b.z, 0)
					fx(c, "moonember", b.x, b.z, { Time = BURN_TICKS * BURN_GAP })
				else
					catchFire(c.e, b, fire, 0)
				end
			end
		end)
	end
	boss(c, 65 * c.pow)
end
'''+s[b:]
s=r(s,"if e.powers._moonBurning then","if e.powers._moonFlames then")
save(f,s.replace('\n','\r\n') if crlf else s)

f='src/Client/CrimsonFX.luau'; s=load(f)
s=re.sub(r"clamp\(\(wide - 18\) / 6, 0, 1\)","clamp((wide - 9) / 3, 0, 1)",s)
s=r(s,"20 + 26 * math.min(1, e * 2), 9 *","d.Wide * (0.7 + 0.3 * math.min(1, e * 3)), 9 *")
s=r(s,"V(FX.Rng:NextNumber(-18, 18), 4, 0)","V(FX.Rng:NextNumber(-0.5, 0.5) * d.Wide, 4, 0)")
s=r(s,"-- Q without a scene, as a team sees it. d.To = where it breaks, d.Time = seconds to get there","-- Q without a scene, as a team sees it. d.To = where it breaks, d.Time = seconds to get there, d.Wide = the lane it hits")
s=r(s,"local function mind(b: Instance)",'''-- Q: the road goes on burning where a block stood in the lane
function CrimsonFX.Ember(at: Vector3, _: Color3, d: any)
	local spot = Instance.new("Part")
	spot.Name, spot.Transparency, spot.Material = "MoonEmber", 1, MATTE
	spot.Anchored, spot.CanCollide, spot.CanTouch, spot.CanQuery, spot.CastShadow = true, false, false, false, false
	spot.Size, spot.CFrame = V(4.6, 1, 2), CFrame.new(at.X, FLOOR + 0.2, at.Z)
	spot.Parent = FX.Folder
	setAlight(spot)
	task.delay(d.Time, function()
		putOut(spot)
		spot:Destroy()
	end)
end
local function mind(b: Instance)''')
save(f,s)
f='src/Client/PowerFX.client.luau'; s=load(f)
s=r(s,"kinds.moonwave = CrimsonFX.Wave","kinds.moonwave = CrimsonFX.Wave\nkinds.moonember = CrimsonFX.Ember".replace('\n','\r\n' if '\r\n' in s else '\n')); save(f,s)
f='src/Shared/Roster.luau'; s=load(f); s=r(s,"พ่นคลื่นเพลิงยักษ์กวาดถนน ติดไฟเผาไหม้และลามไปยังบล็อกข้างเคียง","พ่นคลื่นเพลิงเป็นทางตรงเข้าหาบอส ทิ้งไฟเผาไหม้ที่ค่อยๆ ลามไปยังบล็อกข้างเคียง"); save(f,s)
f='src/Client/AnimeScenesCrimsonMoon.luau'; s=load(f)
s=r(s,"wall(CFrame.new(G + V(0, 0, -5 - 9 * go)), 8 + 12 * go, 8.5 * go, t)","wall(CFrame.new(G + V(0, 0, -5 - 9 * go)), 6 + 4 * go, 8.5 * go, t)")
s=r(s,"local wide = lerp(20, 52, math.min(1, seg(k, 0.1, 0.6)))","local wide = lerp(10, 13, seg(k, 0.1, 0.4)) -- LANE_HALF * 2 in HeroPowers: it burns what it covers")
s=r(s,"lerp(11, 23, seg(k, 0.1, 0.5))","lerp(9, 15, seg(k, 0.1, 0.5))")
s=r(s,"V(26 * fade + 0.05, 0.08","V(13 * fade + 0.05, 0.08")
save(f,s)
