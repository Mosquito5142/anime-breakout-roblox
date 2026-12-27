"""bp1_unit.py : เทสต์กติกา Balance Phase 1 บนเอนจินจริงใน Edit (ไม่เข้า Play) ใช้ BalanceSim เป็นตัวโหลดโมดูล"""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bench_36_strategies as B
m=B.mcp_helper.MCP(); m.init()
src=open(os.path.join(B.ROOT,"tools","BalanceSim.luau"),encoding="utf-8").read().replace("\r\n","\n")
# ขอตัวเอนจินจำลองออกมาใช้ตรง ๆ
src=src.replace("local M = { counts = counts, Cfg = Cfg }","local M = { counts = counts, Cfg = Cfg, Engine = Engine, Rules = Rules, HP = req(RS.Shared.HeroPowers) }")
assert "HP = req" in src
CODE=r'''
local S=assert(loadstring(game.ServerStorage.SimTemp.Source))()
local Cfg,HP=S.Cfg,S.HP
local out,bad={},0
local function ok(n,v,d) if not v then bad+=1 end out[#out+1]=(v and "PASS " or "FAIL ")..n..(d and "  ["..tostring(d).."]" or "") end
local function mk(hero,lv)
	local rules=S.Rules.For(1,3) local pl={UserId=1,Name="bot"}
	local st={player=pl,seat=1,x=-25,z=Cfg.PADDLE_Z,width=2,depth=Cfg.PADDLE_DEPTH,energy=100,isDashing=false,dashIFramesUntil=0,dashCooldownUntil=0,slowUntil=0,stunUntil=0,style=Cfg.GachaPool.ById.SpiralOrb,heroId=hero,hero=Cfg.HeroById[hero],awakenLevel=lv}
	local e e=S.Engine.new({[pl]=st},{onBossDamaged=function() end,onPass=function() end,bossHP=function() return 1e6 end,onDefeat=function() e.running=false end},rules)
	e:Start() for i=1,30 do e:Step(1/60) end
	local b=e:GetPrimaryBall(pl) if not b then e:SpawnPrimaryBall(pl) b=e:GetPrimaryBall(pl) end
	return e,b,pl,st
end
local function run(e,sec,f) for i=1,math.floor(sec*60) do e:Step(1/60) if f and f() then return true end end end
-- ร่ายแล้วเดินเวลาจนฉากจบ (นาฬิกาแมตช์หยุดระหว่างฉาก) · hold: ตรึงบอลไว้
local function castAt(e,b,pl,st,key,x,z,vx,vz) b.x,b.z,b.vx,b.vz=x,z,vx,vz st.energy=100 local r=e:TriggerUltimate(pl,key) for i=1,900 do if not e:IsFrozen() then break end e:Step(1/60) end return r end
local function n(t) return t and #t or 0 end

-- 1.4 ม่านไม่ซ้อน
for _,q in {{"WindProdigy","_sylphSaves",0,1},{"WindProdigy","_sylphSaves",4,2},{"WindProdigy","_sylphSaves",6,2},{"MaskedNinja","_voidSaves",0,1},{"MaskedNinja","_voidSaves",6,1}} do
	local e,b,pl,st=mk(q[1],q[3]) local last,good=0,true
	for i=1,3 do castAt(e,b,pl,st,"E",0,0,0,-20) run(e,0.5) b.x,b.z,b.vx,b.vz=0,0,0,-20
		local s=e.powers[q[2]] good=good and n(s)==1 and s[1].left==q[4] and s[1].untilT>last last=s and s[1] and s[1].untilT or 0
		if q[4]==2 and i==1 and s and s[1] then s[1].left=1 end end -- ใช้ไปหนึ่งครั้งแล้วร่ายซ้ำ ต้องไม่เกินเพดาน
	ok(q[1].." E x3 A"..q[3].." one barrier, saves="..q[4]..", time refreshed",good,n(e.powers[q[2]]).." left "..tostring(e.powers[q[2]][1].left))
	e:Stop()
end
-- ม่านยังเซฟจริง ครั้งเดียว
for _,h in {"WindProdigy","MaskedNinja"} do
	local e,b,pl,st=mk(h,0) castAt(e,b,pl,st,"E",0,0,0,-20) run(e,0.6)
	e:ClearBallTransform(b) HP.EndStrike(b) b.x,b.z,b.vx,b.vz=10,36.5,0,28
	ok(h.." barrier saves the falling ball",run(e,0.6,function() return b.vz<0 end)==true) run(e,1.2)
	local hp=e.hearts HP.EndStrike(b) b.x,b.z,b.vx,b.vz=10,36.5,0,28 run(e,0.6) ok(h.." second fall is lost",e.hearts==hp-1) e:Stop()
end
-- 1.3 บอลเลยไม้: ทุกท่าของทุกฮีโร่ ยกเว้นสามท่าเซฟ
local saved,errs,tested={},{},0
for _,h in Cfg.Heroes do for _,k in {"Q","E","R"} do
	local id=h.Skills[k].Id
	if h.Id~="HauntedSwordsman" and id~="PositionSwap" and id~="TailwindRescue" and id~="SpiralVoidPull" then
		for _,lv in {0,6} do
			local e,b,pl,st=mk(h.Id,lv) local hp=e.hearts tested+=1
			local good,er=pcall(function() local r=castAt(e,b,pl,st,k,10,36.5,3,28) if not r then errs[#errs+1]=id.." not cast" end
				local up=b.vz<0 or b.z<=35 or b.strike~=nil run(e,1.5,function() up=up or (b.part.Parent and (b.vz<0 or b.z<=35)) return e.hearts<hp end)
				if up or e.hearts~=hp-1 then saved[#saved+1]=id.." A"..lv end end)
			if not good then errs[#errs+1]=id..": "..tostring(er) end e:Stop()
		end end end end
ok("past paddle: no normal skill saves ("..tested.." casts)",#saved==0,table.concat(saved,", ")) ok("past paddle: no errors",#errs==0,table.concat(errs," | "))
for _,q in {{"SpottedSurgeon","Q"},{"WindProdigy","E"},{"MaskedNinja","E"}} do
	local e,b,pl,st=mk(q[1],0) local hp=e.hearts castAt(e,b,pl,st,q[2],10,36.5,0,28) ok(q[1].." "..q[2].." still rescues",run(e,0.6,function() return b.z<30 end)==true and e.hearts==hp,b.z) e:Stop()
end
-- เฮาน์เต็ด: ท่าที่ลอกต้องยังออกจริงแม้ร่ายตอนบอลเลยไม้
do local got,falls=0,0
	for i=1,40 do local e,b,pl,st=mk("HauntedSwordsman",0) local old=e.PlayCopied local hit=false e.PlayCopied=function(...) hit=true return old(...) end
		local hp=e.hearts castAt(e,b,pl,st,"Q",10,36.5,0,28) run(e,2) got+=hit and 1 or 0 falls+=e.hearts<hp and 1 or 0 e:Stop() end
	ok("Haunted Q past paddle still casts its copy (40 casts)",got==40,got.." copies, "..falls.." balls still lost") end
-- 1.1 blinkAt + บอลลงหลังร่างจบ + โบนัสเวลา 0.3
do local e,b,pl,st=mk("RubberCaptain",0) castAt(e,b,pl,st,"Q",0,10,0,-28) run(e,0.3) ok("steam form is on",b.blinkAt~=nil and b.transformBehavior=="StretchPunchChain")
	e:ClearBallTransform(b) ok("blinkAt/To/Round cleared",b.blinkAt==nil and b.blinkTo==nil and b.blinkRound==nil) ok("a clear for a new cast keeps the direction",(function() b.vx,b.vz=0,-28 e:ClearBallTransform(b) return b.vz==-28 end)()) e:Stop() end
do local e,b,pl,st=mk("WallBreaker",0) local t0=e.clock:Now() castAt(e,b,pl,st,"E",0,10,0,-28) e:Stop()
	for _,q in {{"PinkBrawler","Q"},{"TriplePirate","E"},{"SilverAssassin","E"},{"CheckeredBlade","R"},{"SleepyThunder","R"},{"PolearmFighter","R"}} do
		local e,b,pl,st=mk(q[1],0) st.x,st.width=0,80 castAt(e,b,pl,st,q[2],0,0,0,-28) -- ไม้เต็มสนาม บอลไม่ตกก่อนร่างจบ
		local dur,forced=b.transformUntil-e.clock:Now(),nil
		run(e,12,function() if not b.part.Parent then return true end if not b.transformBehavior then forced=b.vz return true end end)
		ok(q[1].." "..q[2].." form ends downwards",forced~=nil and forced>0,forced) e:Stop() end end
do local b={strike=nil,transformUntil=10,x=0,z=0,vx=0,vz=-20,part=Instance.new("Part")} HP.BeginStrike({clock={Now=function() return 1 end},playerStates={}},b,{UserId=1},{Id="AssassinsClaw",Power=1},Color3.new()) ok("strike bonus 0.3",math.abs(b.transformUntil-10.3)<1e-6,b.transformUntil) end
-- 1.2 พลังงาน
do local e,b,pl,st=mk("SilverAssassin",0) local gm=e.rules.GaugeMult
	local function gain() st.energy=0 e.teamGauge=0 e:AddEnergy(pl,10) e:AddTeamGauge(4,pl) return st.energy,e.teamGauge end
	e:ClearBallTransform(b) HP.EndStrike(b) local a,g=gain()
	for _,f in {"AssassinsClaw","LightningReflex","CrimsonPowerSurge","RipplingWaterSlash","LightningGiantForm"} do b.transformBehavior=f local x,y=gain() ok("full gain in "..f,x==a and y==g,x) end
	for _,f in {"BandanaDashSlash","SwordTornado","PhantomNineBlades","StretchPunchChain","InflatedGiantForm"} do b.transformBehavior=f local x,y=gain() ok("25% in "..f,math.abs(x-a/4)<1e-6 and math.abs(y-g/4)<1e-6,x.."/"..a) end
	b.transformBehavior=nil
	for _,f in {"strike","wire","orbitLoop","figure8","thunderVertical","bladeDance","homingUntil"} do b[f]=f=="homingUntil" and 1e9 or {} local x,y=gain() b[f]=nil ok("25% with "..f,math.abs(x-a/4)<1e-6 and math.abs(y-g/4)<1e-6) end
	e:Stop() end
ok("TEST_MODE false",Cfg.TEST_MODE==false)
return table.concat(out,"\n").."\nFAILED "..bad.." OF "..#out
'''
try:
    old=open
    code=('local o=game.ServerStorage:FindFirstChild("SimTemp") if o then o:Destroy() end local s=Instance.new("ModuleScript") s.Name="SimTemp" s.Archivable=false s.Source=[=======['+"\n"+src+'\n]=======] s.Parent=game.ServerStorage return 1')
    if "--push" in sys.argv:
        B.PUSH_TARGETS=B.PUSH_TARGETS[:2]; B.push_scripts(m)
    B.lua(m,code,30); print(B.lua(m,CODE,200))
finally:
    print(B.remove_sim(m)); m.close()
