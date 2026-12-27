"""bp3_unit.py : เทสต์กติกา Balance Phase 3 บนเอนจินจริงใน Edit (โมดูลชั่วคราวแยกชื่อ รันพร้อม bp1_unit ได้)"""
import os,sys
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bench_36_strategies as B
b1=open(os.path.join(B.ROOT,"tools/claude_runs/bp1_unit.py"),encoding="utf-8").read()
head=b1.split("CODE=r'''\n",1)[1].split("-- 1.4",1)[0].replace("SimTemp","SimTemp3") # ตัวช่วย mk/run/castAt ชุดเดียวกับ Phase 1
src=open(os.path.join(B.ROOT,"tools","BalanceSim.luau"),encoding="utf-8").read().replace("\r\n","\n")
src=src.replace("local M = { counts = counts, Cfg = Cfg }","local M = { counts = counts, Cfg = Cfg, Engine = Engine, Rules = Rules, HP = req(RS.Shared.HeroPowers) }"); assert "HP = req" in src
CODE=head+r'''
local BOX,BOZ=Cfg.Boss.ShadowShogun.Position.X,nil
local function floorAll(st) st.x,st.width=0,80 end -- ไม้เต็มสนาม บอลไม่ตกก่อนร่างจบ
local fine,err=xpcall(function()
-- 3.1/3.2 ฟันครบแล้วจบร่าง ลงหาไม้
for _,q in {{"TriplePirate",0,3},{"TriplePirate",2,4},{"MaskedNinja",0,3},{"MaskedNinja",2,4},{"MaskedNinja",6,4}} do
	local n=q[1].." Q A"..q[2] local good,maxT,most,ends=true,0,0,0
	for i=1,10 do local e,b,pl,st=mk(q[1],q[2]) floorAll(st) castAt(e,b,pl,st,"Q",0,10,3,-28)
		if i==1 then ok(n.." hits",b.transformHitsLeft==q[3],b.transformHitsLeft) end
		run(e,2,function() return not b.strike end) local t0=e.clock:Now() local left=b.transformHitsLeft
		local old=e.ClearBallTransform local vz e.ClearBallTransform=function(s,x,en) local hl=x.transformHitsLeft old(s,x,en) if x==b and en and not vz then vz=x.vz most=math.max(most,left-hl) if hl==0 then ends+=1 end end end
		run(e,6,function() return vz~=nil end) maxT=math.max(maxT,e.clock:Now()-t0) good=good and vz~=nil and vz>0 and b.transformBehavior==nil e:Stop() end
	ok(n.." form ends downwards within 3.2s (10 casts)",good and maxT<=3.2 and most<=q[3],string.format("longest %.2fs, %d ended by hit count, most %d",maxT,ends,most)) ok(n.." ends by hit count",ends>=5,ends)
end
do local e,b,pl,st=mk("TriplePirate",0) castAt(e,b,pl,st,"Q",0,10,0,-28) for _,k in e.blocks do k.destroyed=true end HP.EndStrike(b) b.x,b.z,b.vx,b.vz,b.steerAt,b.transformUntil=15,0,0,-30,0,1e9
	e:Step(1/60) ok("Bandana homing 3.5",b.vx<0 and math.abs(b.vx/math.sqrt(b.vx^2+b.vz^2))<0.06,b.vx) e:Stop() end
for _,k in {"E","R"} do local e,b,pl,st=mk("TriplePirate",0) castAt(e,b,pl,st,k,0,10,0,-28) for _,x in e.blocks do x.destroyed=true end HP.EndStrike(b)
	b.transformUntil=1e9 b.steerAt=0 b.x,b.z,b.vx,b.vz=15,0,0,30 e:Step(1/60) local down=b.vx b.steerAt=0 b.x,b.z,b.vx,b.vz=15,0,0,-30 e:Step(1/60) ok("TriplePirate "..k.." steers only on the way up",math.abs(down)<1e-6 and b.vx<0 and b.vx>-2,down.." / "..b.vx)
	local z0=20 b.x,b.z,b.vx,b.vz=0,0,0,30 st.x,st.width=-28,1 local hp=e.hearts run(e,3,function() return e.hearts<hp end) ok("TriplePirate "..k.." missed ball falls",e.hearts==hp-1) e:Stop() end
-- 3.3
for _,q in {{0,13},{3,16}} do local e,b,pl,st=mk("WindProdigy",q[1]) castAt(e,b,pl,st,"E",0,0,0,-20) local s=e.powers._sylphSaves
	ok("WindProdigy E A"..q[1].." "..q[2].."s, one barrier",#s==1 and math.abs(s[1].untilT-e.clock:Now()-q[2])<0.6 and s[1].left==1,s[1].untilT-e.clock:Now()) e:Stop() end
do local e,b,pl,st=mk("WindProdigy",0) castAt(e,b,pl,st,"R",0,10,0,-28) local d=b.transformUntil-e.clock:Now() ok("WindProdigy R 2.4s",d>1.6 and d<=2.75,d) run(e,2,function() return not b.strike end)
	ok("WindProdigy R drops after the boss",b.vz>0) local hp=e.hearts st.x,st.width=-28,1 for _,x in e.blocks do x.destroyed=true end b.vx=0 local up=run(e,3,function() return b.part.Parent and b.vz<0 end) ok("WindProdigy R falls free, no homing",up==nil and e.hearts==hp-1) e:Stop() end
-- 3.4
do local up,far,worst=0,0,0 for i=1,10 do local e,b,pl,st=mk("WallBreaker",0) floorAll(st) castAt(e,b,pl,st,"Q",0,10,0,-28) run(e,2,function() return not b.strike end)
	if i==1 then ok("WallBreaker Q falls with 25% energy",b.giantFall==true and b.vz>0 and HP.AutoFlight(b,e.clock:Now())) end
	local t0,z=e.clock:Now(),0 local turned=run(e,3,function() z=math.max(z,b.z) return b.vz<0 end) worst=math.max(worst,e.clock:Now()-t0) if turned and z>Cfg.PADDLE_Z-Cfg.PADDLE_DEPTH/2-b.radius-0.6 then far+=1 end
	run(e,0.05) if b.giantFall==nil and not HP.AutoFlight(b,e.clock:Now()) and b.transformBehavior=="LightningGiantForm" then up+=1 end e:Stop() end
	ok("WallBreaker giant reaches the paddle straight from the boss (10 casts)",far==10,string.format("%d, slowest %.2fs",far,worst)) ok("WallBreaker giant after the catch: normal play, full gain",up==10,up) end
-- 3.5
for _,q in {{"E",0},{"R",0},{"E",5},{"R",5}} do local n="SpinningCaptain "..q[1].." A"..q[2] local touched,wires,bossHits,gainBad,endVz,late,reach,early=0,0,0,0,nil,0,0,0
	for i=1,6 do local e,b,pl,st=mk("SpinningCaptain",q[2]) floorAll(st)
		local od,of=e.DamageBlock,e.FireMatch local count=false
		e.DamageBlock=function(s,...) if count then touched+=1 end return od(s,...) end
		e.FireMatch=function(s,ev,kind,d) if count and kind=="Power" and d.Kind=="wire" then wires+=1 end return of(s,ev,kind,d) end
		local cb=e.callbacks.onBossDamaged e.callbacks.onBossDamaged=function(...) if count then bossHits+=1 end return cb(...) end
		count=true castAt(e,b,pl,st,q[1],6,12,0,-28) if b.skipBlocks~=true then early+=1 end
		run(e,2,function() return not b.strike end) st.energy=0 local g=e.teamGauge e:AddEnergy(pl,10) local mult=st.style and st.style.EnergyGainMult or 1 if math.abs(st.energy-2.5*mult)>1e-6 then gainBad+=1 end
		run(e,9,function() return not b.transformBehavior end) count=false
		if not (b.vz>0) then late+=1 end local z=b.z run(e,3,function() z=math.max(z,b.z) return b.vz<0 end) if z>30 then reach+=1 end run(e,0.05) if b.skipBlocks~=nil then late+=100 end e:Stop() end
	ok(n.." skipBlocks on, no block touched (6 casts)",early==0 and touched==0,touched) ok(n.." ODM wires + boss slashes",wires>=12 and bossHits>=12,wires.." wires, "..bossHits.." boss hits") ok(n.." 0.25x energy",gainBad==0,gainBad)
	ok(n.." ends down, reaches the paddle, collides again",late==0 and reach==6,late.." / "..reach) end
do local e,b,pl,st=mk("SpinningCaptain",0) castAt(e,b,pl,st,"R",0,10,0,-28) b.vz=-20 castAt(e,b,pl,st,"Q",0,10,0,-28) ok("a new cast collides with blocks again",not b.skipBlocks) e:Stop() end
-- 3.6
for _,h in {"StarDelinquent","GoldenNightLord"} do local e,b,pl,st=mk(h,0) castAt(e,b,pl,st,"R",0,10,0,-28) local on=run(e,3,function() return e:IsTimeStopped() end) or e:IsTimeStopped()
	local function gain(p) st.energy=0 e.teamGauge=0 e:AddEnergy(p,10) e:AddTeamGauge(4,p) return st.energy,e.teamGauge end
	local a,g=gain(pl) local a2,g2=gain(nil) e.powers._timeStopUntil=0 HP.EndStrike(b) e:ClearBallTransform(b) b.homingUntil=nil local x,y=gain(pl) local x2,y2=gain(nil)
	ok(h.." R 5% energy and gauge while time is stopped",on==true and math.abs(a-x*0.05)<1e-6 and math.abs(g-y*0.05)<1e-6 and math.abs(a2-x2*0.05)<1e-6 and math.abs(g2-y2*0.05)<1e-6 and x>=9,a.."/"..x) e:Stop() end
-- 3.7
for _,q in {{"CheckeredBlade","figure8"},{"PolearmFighter","bladeDance"},{"SleepyThunder","thunderVertical"}} do local good,quarter,done=0,0,0
	for i=1,8 do local e,b,pl,st=mk(q[1],0) floorAll(st) castAt(e,b,pl,st,"R",0,10,0,-28) run(e,0.8) st.energy=0 e:AddEnergy(pl,10) if b[q[2]] and st.energy<=2.5*(st.style.EnergyGainMult or 1)+1e-6 then quarter+=1 end
		-- ทิศบอล ณ เฟรมที่เส้นทางจบ (วัดก่อนบอลขยับชนอะไรต่อ)
		local vz local drop=HP.DropToPaddle HP.DropToPaddle=function(x) drop(x) if x==b and not vz then vz=x.vz end end
		run(e,9,function() return b[q[2]]==nil end) HP.DropToPaddle=drop if b[q[2]]==nil then done+=1 end if vz and vz>0 then good+=1 end e:Stop() end
	ok(q[1].." R 25% energy on the path, then down to the paddle (8 casts)",good==8 and quarter==8 and done==8,good.." / "..quarter.." / "..done) end
ok("TEST_MODE false",Cfg.TEST_MODE==false)
end,function(x) return tostring(x).." "..debug.traceback() end) if not fine then ok("script ran to the end",false,err) end
return table.concat(out,"\n").."\nFAILED "..bad.." OF "..#out
'''
if "--src" in sys.argv: print(CODE); sys.exit()
m=B.mcp_helper.MCP(); m.init()
try:
    B.lua(m,'local s=Instance.new("ModuleScript") s.Name="SimTemp3" s.Archivable=false s.Source=[=======['+"\n"+src+'\n]=======] s.Parent=game.ServerStorage return 1',30); print(B.lua(m,CODE,90))
finally:
    print(B.lua(m,'local n=0 for _,s in game.ServerStorage:GetChildren() do if s.Name=="SimTemp3" then s:Destroy() n+=1 end end return "removed "..n',30)); m.close()
