"""bp2_unit.py : เทสต์กติกา Balance Phase 2 บนเอนจินจริงใน Edit (โมดูลชั่วคราวแยกชื่อ รันพร้อม bp1_unit ได้)"""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bench_36_strategies as B
b1=open(os.path.join(B.ROOT,"tools/claude_runs/bp1_unit.py"),encoding="utf-8").read()
head=b1.split("CODE=r'''\n",1)[1].split("-- 1.4",1)[0].replace("SimTemp","SimTemp2") # ตัวช่วย mk/run/castAt ชุดเดียวกับ Phase 1
src=open(os.path.join(B.ROOT,"tools","BalanceSim.luau"),encoding="utf-8").read().replace("\r\n","\n")
src=src.replace("local M = { counts = counts, Cfg = Cfg }","local M = { counts = counts, Cfg = Cfg, Engine = Engine, Rules = Rules, HP = req(RS.Shared.HeroPowers) }"); assert "HP = req" in src
CODE=head+r'''
local fine,err=xpcall(function()
-- 2.2 ฮีล
for _,q in {{0,30},{5,24}} do
	local e,b,pl,st=mk("SpottedSurgeon",q[1]) castAt(e,b,pl,st,"E",0,0,0,-20)
	local h=e.powers._surgeonHeal
	h.gain=1 h.charge=0 e.hearts=e.maxHearts HP.AddHealCharge(e,50,false) ok("A"..q[1].." no charge with full hearts",h.charge==0,h.charge)
	e.hearts=1 e.maxHearts=9 HP.AddHealCharge(e,1,false) ok("A"..q[1].." target 360 alone",h.target==360 and h.charge==1,h.target)
	e.playerStates[{UserId=2,Name="ally"}]=table.clone(st) HP.AddHealCharge(e,1,false) ok("A"..q[1].." target +120 per ally",h.target==480,h.target)
	for k in e.playerStates do if k~=pl then e.playerStates[k]=nil end end
	HP.AddHealCharge(e,9999,false) ok("A"..q[1].." first heal",e.hearts==2 and h.used==1,e.hearts.." used "..tostring(h.used).." charge "..h.charge.."/"..h.target.." run "..tostring(e.running).." next "..tostring(h.nextHealAt).." now "..e.clock:Now())
	local g=HP.HealGauge(e) ok("A"..q[1].." cooldown "..q[2].."s",math.abs(h.lockedUntil-e.clock:Now()-q[2])<1e-6 and g.RestMax==q[2],g.Rest)
	HP.AddHealCharge(e,9999,false) ok("A"..q[1].." nothing charges in cooldown",h.charge==0 and e.hearts==2)
	for i=1,6 do h.lockedUntil,h.nextHealAt=0,0 HP.AddHealCharge(e,9999,false) end
	ok("A"..q[1].." hard cap 3 heals",e.hearts==4 and h.used==3 and h.charge==0,h.used) h.lockedUntil=0 ok("A"..q[1].." gauge leaves the screen",HP.HealGauge(e)==nil) e:Stop()
end
-- 2.1 วาร์ปและดิ่งลงของ Q/E
for _,q in {{"Q","StretchPunchChain"},{"E","InflatedGiantForm"}} do
	local e,b,pl,st=mk("RubberCaptain",0) castAt(e,b,pl,st,q[1],0,10,0,-28) run(e,2,function() return b.transformBehavior and not b.strike end)
	ok(q[1].." form on, blinks",b.transformBehavior==q[2] and HP.BlinkReach(b,b.blinkAt-0.01,40)==0)
	if q[1]=="E" then ok("E keeps giant radius x2.4",math.abs(b.radius-b.baseRadius*2.4)<1e-6,b.radius) end
	-- วัดขาลงล้วน ๆ: ไม่มีบล็อกขวาง ไม้หลบไปมุม
	for _,k in e.blocks do k.destroyed=true end
	b.transformUntil=e.clock:Now()+20 st.x,st.width=-28,1
	b.x,b.z,b.vx,b.vz,b.blinkAt,b.blinkDive,b.blinkTo=10,-5,0,30,0,true,nil
	local hp,z0,t,still,longest,jumps,near,up=e.hearts,b.z,0,0,0,0,0,false local line=Cfg.PADDLE_Z-Cfg.PADDLE_DEPTH/2-b.radius
	local want=math.min(b.speed+e.pace,e.rules.BallMax)*b.transformSpeedMult
	while b.part.Parent and t<4 do local z=b.z e:Step(1/60) t+=1/60 if not b.part.Parent then break end
		if b.z-z<0.01 then still+=1/60 longest=math.max(longest,still) if b.z>line-0.5 then near+=1 end else still=0 end if b.z-z>2.5 then jumps+=1 end if b.vz<0 then up=true end end
	ok(q[1].." descends at full form speed",(Cfg.LOSE_Z-z0)/t>want*0.8,string.format("%.1f studs/s, form %.1f",(Cfg.LOSE_Z-z0)/t,want))
	ok(q[1].." blinks on the way, no 0.16s pause",jumps>=3 and longest<0.13 and near==0,string.format("%d jumps, longest stand %.3f, stands at paddle %d",jumps,longest,near))
	ok(q[1].." missed ball costs a heart",not up and e.hearts==hp-1,e.hearts.."/"..hp) e:Stop()
	-- รับทัน: กลับขึ้นไปต่อยบอสอีก
	local e,b,pl,st=mk("RubberCaptain",0) castAt(e,b,pl,st,q[1],0,10,0,-28) run(e,2,function() return b.transformBehavior and not b.strike end)
	b.transformUntil=e.clock:Now()+20 b.x,b.z,b.vx,b.vz,b.blinkAt,b.blinkDive=0,10,0,30,0,true st.x,st.width=0,20
	local caught=run(e,2,function() return b.vz<0 and b.z>20 end) b.lastBossHitAt=0 local hit=run(e,4,function() return b.lastBossHitAt>0 end)
	ok(q[1].." caught ball goes back to the boss",caught==true and hit==true)
	ok(q[1].." then dives again",run(e,3,function() return b.blinkDive and b.vz>0 end)==true)
	e:ClearBallTransform(b) ok(q[1].." blink state cleared",b.blinkAt==nil and b.blinkTo==nil and b.blinkRound==nil and b.blinkDive==nil and HP.BlinkReach(b,0,30)==nil) e:Stop()
end
-- เล่นจริงทั้งร่าง: ไม้ไม่ขยับต้องมีบอลตก
for _,k in {"Q","E"} do local falls=0 for i=1,8 do local e,b,pl,st=mk("RubberCaptain",0) st.x,st.width=-28,1 local hp=e.hearts castAt(e,b,pl,st,k,0,10,0,-28) run(e,6) falls+=e.hearts<hp and 1 or 0 e:Stop() end ok(k.." with no catcher falls (8 casts)",falls>=6,falls) end
-- 2.3 บัฟเสี่ยงสูง
for _,q in {{"SilverAssassin","Q"},{"SilverAssassin","E"},{"PinkBrawler","Q"},{"CheckeredBlade","Q"},{"OrangeFighter","Q"},{"AntiMagicBoy","Q"},{"SpikyAngler","Q"},{"PolearmFighter","Q"},{"GoldenDancer","R"}} do
	local n=q[1].." "..q[2] local e,b,pl,st=mk(q[1],0) castAt(e,b,pl,st,q[2],0,0,0,-28) run(e,3,function() return b.transformBehavior and not b.strike end)
	for _,k in e.blocks do k.destroyed=true end b.wavePath=nil b.transformUntil=e.clock:Now()+20
	local function sp(vz) b.x,b.z,b.vx,b.vz=0,0,0,vz e:Step(1/60) return math.sqrt(b.vx^2+b.vz^2) end
	local up,down=sp(-30),sp(30) local cap=e.rules.BallMax*1.15
	ok(n.." flag, falls 25% faster",b.highRiskBuff==true and math.abs(down-math.max(up,math.min(up*1.25,cap)))<0.2,string.format("%.1f -> %.1f",up,down))
	local rings,old=0,e.FireMatch e.FireMatch=function(s,ev,kind,d) if kind=="Power" and d.Catch then rings+=1 end return old(s,ev,kind,d) end
	b.catchBoostMult=nil st.x,st.width=0,20 b.x,b.z,b.vx,b.vz=0,28,0,30 run(e,1,function() return b.vz<0 end)
	ok(n.." catch gives 1.45 and one ring",b.catchBoostMult==1.45 and rings==1,rings)
	local function boss(mult) local got b.style=table.clone(b.style) b.style.CritChance=0 b.catchBoostMult=mult b.lastBossHitAt=0 b.x,b.z,b.vx,b.vz,b.steerAt=0,Cfg.BOSS_Z+Cfg.Boss.ShadowShogun.HitboxSize.Z/2+b.radius+0.2,0,-30,math.huge
		local cb=e.callbacks.onBossDamaged e.callbacks.onBossDamaged=function(d) got=got or d end run(e,0.3,function() return got end) e.callbacks.onBossDamaged=cb return got or 0 end
	local p,x=boss(nil),boss(1.45) ok(n.." boss damage +45%",p>8 and math.abs(x-p*1.45)<=1.3,p.." -> "..x)
	e:ClearBallTransform(b) ok(n.." cleared",b.highRiskBuff==nil and b.catchBoostMult==nil and math.abs(sp(30)-sp(-30))<0.2) e:Stop()
end
do -- บล็อก: เฉลี่ยจากการชนจริงหลายครั้ง
	local e,b,pl,st=mk("AntiMagicBoy",0) castAt(e,b,pl,st,"Q",0,0,0,-28) run(e,3,function() return b.transformBehavior and not b.strike end) b.antiMagicUntil=nil b.transformUntil=1e9
	local t for _,k in e.blocks do if not t and not k.destroyed then t=k else k.destroyed=true end end
	t.typeId="Normal" t.ward=nil t.x,t.z=0,5 b.style=table.clone(b.style) b.style.BlockDmgMult=1
	local function avg(mult) local sum,N=0,1500 for i=1,N do t.hp=100 b.catchBoostMult=mult b.x,b.z,b.vx,b.vz=0,5+t.halfD+b.radius+0.1,0,-30 e:Step(1/60) sum+=100-t.hp end return sum/N end
	local p,x=avg(nil),avg(1.45) ok("block damage +45% (1500 hits)",p>=1 and math.abs(x/p-1.45)<0.06,string.format("%.2f -> %.2f",p,x)) e:Stop()
end
ok("TEST_MODE false",Cfg.TEST_MODE==false)
end,function(x) return tostring(x).." "..debug.traceback() end) if not fine then ok("script ran to the end",false,err) end
return table.concat(out,"\n").."\nFAILED "..bad.." OF "..#out
'''
if "--src" in sys.argv: print(CODE); sys.exit()
m=B.mcp_helper.MCP(); m.init()
try:
    B.lua(m,'local s=Instance.new("ModuleScript") s.Name="SimTemp2" s.Archivable=false s.Source=[=======['+"\n"+src+'\n]=======] s.Parent=game.ServerStorage return 1',30); print(B.lua(m,CODE,90))
finally:
    print(B.lua(m,'local n=0 for _,s in game.ServerStorage:GetChildren() do if s.Name=="SimTemp2" then s:Destroy() n+=1 end end return "removed "..n',30)); m.close()
