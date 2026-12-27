"""of_patch.py : gameplay part of the OrangeFighter rework (run once)"""
import re
def sub(path,pairs):
    s=open(path,encoding='utf-8',newline='').read(); crlf='\r\n' in s; s=s.replace('\r\n','\n')
    for a,b in pairs:
        assert s.count(a)==1,(path,s.count(a),a[:70]); s=s.replace(a,b)
    open(path,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if crlf else s)
sub('src/Shared/Roster.luau',[
 ('Cast = 1.6, Hit = 1.2, Color = "E0312B", Blurb = "บอลแดง เร็วขึ้นและชนแรงขึ้น"','Cast = 1.8, Hit = 1.2, Color = "E0312B", Blurb = "เปิดออร่าแดงเพลิง + ยิงหมัดพลัง 5 นัดกวาดบล็อก ร่างเร็วและแรงขึ้น"'),
 ('Cast = 1.7, Hit = 1.2, Color = "BFEFFF", Blurb = "บอลหายตัวไปโผล่หน้าบอส"','Cast = 2.2, Hit = 1.05, Color = "BFEFFF", Blurb = "ชาร์จลำแสงแล้ววาร์ปโผล่จ่อหน้าบอส ยิงคลื่นพลังเผาขนกวาดบล็อกรอบหน้าบอส"'),
 ('Name = "Gathered Wishes Orb", Kanji = "橙衣武道家", Cast = 5.2,','Name = "Gathered Wishes Orb", Kanji = "橙衣武道家", Cast = 5.85,'),
])
sub('src/Shared/HeroPowers.luau',[
('''function cast.CrimsonPowerSurge(c)
	-- เร่งพลังสีแดง: แปลงบอลเป็นสีแดง 5 วิ ความเร็ว x1.6 ดาเมจ x1.5 (ไม่ทะลุ)
''','''local FISTS, FIST_DMG, FIST_BOSS = 5, 3, 12 -- a fist without a block to go for hits the boss for FIST_BOSS * pow
local FIST_FLY, FIST_GAP = 0.2, 0.06 -- seconds in the air, and between two impacts
-- the five blocks nearest to the ball, one fist each. They go for them the moment the match runs on
local function crimsonFists(c: C)
	local list = live(c)
	local bx, bz = c.ball.x, c.ball.z
	table.sort(list, function(a, b)
		return (a.x - bx) ^ 2 + (a.z - bz) ^ 2 < (b.x - bx) ^ 2 + (b.z - bz) ^ 2
	end)
	local points = {}
	for i = 1, FISTS do
		local b = list[i]
		points[i] = b and world(c, b.x, b.z) or BOSS + Vector3.new((i - 3) * 2.2, 7 + i % 2 * 2, HALF.Z)
		c.e.clock:After(FIST_FLY + (i - 1) * FIST_GAP, function()
			if not c.e.running then
				return
			elseif not b then
				boss(c, FIST_BOSS * c.pow)
			elseif not b.destroyed then
				hit(c, b, FIST_DMG)
			end
		end)
	end
	fx(c, "crimsonfists", bx, bz, { Points = points, Time = FIST_FLY, Gap = FIST_GAP, Launch = true })
end

function cast.CrimsonPowerSurge(c)
	-- เร่งพลังสีแดง: แปลงบอลเป็นสีแดง 5 วิ ความเร็ว x1.6 ดาเมจ x1.5 (ไม่ทะลุ) + หมัดพลัง 5 นัดใส่บล็อกใกล้บอล
'''),
('''	launch(c, "ring", { Radius = 8, Color = Color3.fromHex("E0312B") })
end

function cast.BlinkStep(c)
	-- เคลื่อนย้ายพริบตา: หายจากจุดเดิมไปโผล่หน้าบอส ชนบอส 90*pow + บล็อกรัศมี 5 โดน 3
''','''	launch(c, "ring", { Radius = 8, Color = Color3.fromHex("E0312B") })
	holdStrike(c, FIST_FLY + (FISTS - 1) * FIST_GAP) -- the ball flies after its fists, or it would break their blocks first
	release(c, function()
		crimsonFists(c)
	end)
end

local CANNON_HALF, CANNON_BACK = 2.4, 4 -- half the width of the beam, and how far behind the ball it starts
function cast.BlinkStep(c)
	-- ชาร์จแล้ววาร์ปไปจ่อหน้าบอส ยิงลำแสง: บอส 90*pow + กวาดบล็อกในรัศมี BlinkRadius และในแนวลำแสงสั้นๆ
'''),
('''	fx(c, "warp", c.ball.x, c.ball.z, { To = world(c, ax, az), Color = Color3.fromHex("BFEFFF") })
	c.ball.x = math.clamp(ax,''','''	local r = aw(c).BlinkRadius or 5
	fx(c, "warpcannon", c.ball.x, c.ball.z, { To = world(c, ax, az), Radius = r, Color = Color3.fromHex("BFEFFF") })
	c.ball.x = math.clamp(ax,'''),
('''	local r = aw(c).BlinkRadius or 5
	sweep(c, 3, function(b)
		return (b.x - ax) ^ 2 + (b.z - az) ^ 2 <= r * r
	end)
''','''	sweep(c, 99, function(b)
		return (b.x - ax) ^ 2 + (b.z - az) ^ 2 <= r * r or b.z <= az + CANNON_BACK and abs(b.x - ax) <= CANNON_HALF + BODY
	end)
'''),
('''	later(c, 0.45, function()
		ult(c, teamMult)
	end)
end

------------------------------------------------------------------ Sea Rovers: Crimson''','''	later(c, 0.95, function() -- he holds against it for a moment, then it goes off: see the scene
		ult(c, teamMult)
	end)
end

------------------------------------------------------------------ Sea Rovers: Crimson'''),
])
sub('src/Client/AwakeningFX.luau',[
('local SteamForm = require(script.Parent:WaitForChild("SteamForm"))\n','local SteamForm = require(script.Parent:WaitForChild("SteamForm"))\nlocal OrangeFX = require(script.Parent:WaitForChild("OrangeFX"))\n'),
('function kinds.awburn(_, color, d)','''function kinds.crimsonfists(at, _, d) -- his Q lets go: five fists, five blocks
	if not SkillShow.Active then
		OrangeFX.Fists(at, d)
	end
end
function kinds.warpcannon(at, _, d) -- his E without a scene, as a team sees it
	if not SkillShow.Active then
		(FX :: any).Powers.warp(at, d.Color, d)
		OrangeFX.Cannon(d.To)
	end
end
function kinds.awburn(_, color, d)'''),
])
