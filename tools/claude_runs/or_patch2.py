"""or_patch2.py : hooks: PowerFX and AwakeningFX hand his kinds to ReaperFX, Roster timings and blurbs"""
def edit(p,f):
    raw=open(p,encoding='utf-8',newline='').read(); crlf='\r\n' in raw; s=f(raw.replace('\r\n','\n'))
    open(p,'w',encoding='utf-8',newline='').write(s.replace('\n','\r\n') if crlf else s)
def power(s):
    a=s.index('-- The Orange Spike Soul Reaper in play: indigo crescents'); b=s.index('-- The Checkered Scar Swordsman in play')
    s=s[:a]+'''-- The Orange Spike Soul Reaper in play: his moons, and the shapes he leaves behind when he blinks. His scenes draw their own.
for kind, fn in { crescent = ReaperFX.Crescent, tripleBlink = ReaperFX.Blink } do
	kinds[kind] = function(at, color, d)
		if not SkillShow.Active then
			fn(at, color, d)
		end
	end
end

'''+s[b:]
    k='local MaskedVoidNetFX = require(script.Parent:WaitForChild("MaskedVoidNetFX"))\n'; assert k in s
    return s.replace(k,k+'local ReaperFX = require(script.Parent:WaitForChild("ReaperFX"))\n',1)
edit('../../src/Client/PowerFX.client.luau',power)
def awake(s):
    a=s.index('function kinds.awmoons('); b=s.index('function kinds.awsnow(')
    s=s[:a]+'kinds.awmoons = ReaperFX.Twins -- the moon breaks on the boss, one half goes left and one goes right\n\n'+s[b:]
    k='local OrangeFX = require(script.Parent:WaitForChild("OrangeFX"))\n'; assert k in s
    return s.replace(k,k+'local ReaperFX = require(script.Parent:WaitForChild("ReaperFX"))\n',1)
edit('../../src/Client/AwakeningFX.luau',awake)
def roster(s):
    for a,b in (('Cast = 1.6, Hit = 1.2, Color = "56C8FF", Blurb = "คลื่นดาบเสี้ยวจันทร์วิ่งตรงไปหาบอส"','Cast = 1.95, Hit = 1.45, Color = "56C8FF", Blurb = "คลื่นดาบเสี้ยวจันทร์วิ่งตรงไปหาบอส"'),
     ('Cast = 1.6, Hit = 1.2, Color = "E8E8EE", Blurb = "บอลวาร์ปไปข้างหน้าสามครั้ง ทิศเดิม"','Cast = 2.2, Hit = 1.7, Color = "E8E8EE", Blurb = "วาร์ปความเร็วแสงทิ้งเงาติดตา ฟันคลื่นดาบ 3 จังหวะพุ่งหาบอส"'),
     ('Cast = 4.9, Hit = 3.7, Color = "2C4FC4", Blurb = "คลื่นจันทร์เสี้ยวสีครามขอบฟ้าขนาดยักษ์ ผ่าถนนทั้งเส้น"','Cast = 5.9, Hit = 4.2, Color = "2C4FC4", Blurb = "สวมหน้ากากวิญญาณปลดปล่อยพลัง ฟาดคลื่นจันทร์เสี้ยวสีคราม-แดงยักษ์ผ่าถนน"')):
        assert a in s,a; s=s.replace(a,b)
    return s
edit('../../src/Shared/Roster.luau',roster)
