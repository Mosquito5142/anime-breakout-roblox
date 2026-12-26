"""fusion4_match.py [unit] [burst] [freeze] [waltz] [river] [clones] [balls] [stands] [routes] [look] - runs only the named parts (default: all). Live solo match, Wave 4 specials (clones, balls, stands: Wave 3 again)."""
import os,re,sys,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
parts=sys.argv[1:] or ['unit','burst','freeze','waltz','river','routes','look']
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(on):
    for _ in range(60):
        if ("Client" in state())==on: return
        time.sleep(.3)
def lua(c,dm="Client",to=150): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to))
if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False)
m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio()
TEST='''
local V=game.ServerScriptService.Server
local BE=require(V.BreakoutEngine) local new=BE.new
local FS=require(V.FusionSpecials) local HP=require(game.ReplicatedStorage.Shared.HeroPowers) local F=require(game.ReplicatedStorage.Shared.Fusion) local G=require(game.ReplicatedStorage.Shared.GameConfig)
local engine
BE.new=function(...) engine=new(...) return engine end
local b=Instance.new("BindableFunction") b.Name="FusionTestRun" b.Parent=V
local out={} local function ck(n,c) table.insert(out,(c and "ok   " or "FAIL ")..n) end
local function near(a,x,t) return a~=nil and math.abs(a-x)<(t or 1e-3) end
local function unit()
 local want={820,800,880,780,840,840,800,780,800,820,900,800,860,820,840,780,800,820,820}
 ck("19 pairs, wave 4",#F.Pairs==19 and F.WAVE==4)
 for i,p in F.Pairs do
  local a,b2=F.Pick({p.A,p.B}),F.Pick({p.B,p.A})
  ck(i.." "..p.Id.." both ways "..a.Hits[1].Boss,F.PairOf(p.A,p.B)==p and F.PairOf(p.B,p.A)==p and a.Hits[1].Boss==want[i] and b2.Hits[1].Boss==want[i] and a.Id==p.Scene and b2.Id==p.Scene and G.HeroById[p.A] and G.HeroById[p.B] and a.PairScale==1 and b2.PairScale==1)
 end
 ck("same hero none, stranger duo 600",F.PairOf("BlindfoldMage","BlindfoldMage")==nil and F.Pick({"SnowMaiden","FlameChef"}).Hits[1].Boss==600)
 local t=F.Pick({"BlindfoldMage","PinkBrawler","HauntedSwordsman"}) ck("team of three: best pair "..t.Pair.Id..", half",t.Pair.Id=="RingCovenant" and t.PairScale==.5)
 F.WAVE=3 ck("wave gate",F.PairOf("GreenHeir","BlastHothead")==nil and F.PairOf("MaskedNinja","FoxRascal")~=nil) F.WAVE=4 local t2=F.Pick({"GreenHeir","BlastHothead","FrostfireProdigy"}) ck("academy team of three: "..t2.Pair.Id.." half",t2.Pair.Id=="FlashFreeze" and t2.PairScale==.5)
end
local function live(part)
 local e=engine if not e then ck("engine",false) return end
 local p=game.Players:GetPlayers()[1] local who={p,p}
 local P={} for _,x in F.Pairs do P[x.Id]=x end
 local sum,hits=0,{} local dmg=e.callbacks.onBossDamaged e.callbacks.onBossDamaged=function(a) sum+=a table.insert(hits,a) end
 local ai=e.bossAI local cad=FS.GetBossCadenceMult
 FS.GetBossCadenceMult=function() return math.huge end -- his attacks would disturb the numbers
 local function count(v) local n=0 for _,a in hits do if a==v then n+=1 end end return n end
 local function street() for _,x in FS.Standing(e) do x.destroyed=true x.part:Destroy() end table.clear(e.blocks) table.clear(e.powers) e:SpawnInitialLayout() end
 local function noBlocks() for _,x in FS.Standing(e) do x.destroyed=true x.part:Destroy() end table.clear(e.blocks) end
 local function ballIn() e.hearts=e.maxHearts or e.hearts for i=1,200 do if e:GetPrimaryBall(p) and not e:IsFrozen() then return e:GetPrimaryBall(p) end task.wait(.05) end end
 local function clones() local l={} for _,x in e.balls do if x.isClone then table.insert(l,x) end end return l end
 local function fresh() ballIn() FS.Clear(e) for _,x in clones() do x.expiresAt=0 end street() for i=1,40 do if #clones()==0 then break end task.wait() end sum=0 table.clear(hits) return ballIn() end
 local function now() return e.clock:Now() end
 local function wait(s) local t=now() while now()-t<s do task.wait() end end
 local function put(bl,x,z,vx,vz) bl.x,bl.z,bl.vx,bl.vz=x,z,vx,vz HP.EndStrike(bl) end
 if part=="burst" then
  local ball=fresh() noBlocks() put(ball,-28,30,0,-.1) local booms={} local fx0=FS.Fx
  -- a lone block far away, and a cluster with armour in it
  local arm,c1,c2,lone=e:CreateBlock("Armored",0,-10),e:CreateBlock("Stall",6,-10),e:CreateBlock("Stall",-6,-10),e:CreateBlock("Stall",24,-26) c1.hp,c2.hp,lone.hp=50,50,50
  local out7=e:CreateBlock("Stall",7.6,-10) out7.hp=50 local log={} local db=e.DamageBlock e.DamageBlock=function(s2,bk,d,o,sk) table.insert(log,{t=now(),b=bk,d=d}) return db(s2,bk,d,o,sk) end
  local t=now() FS.Apply(e,P.GaleBlast,who,1) wait(.8) e.DamageBlock=nil
  local ts,seen={},{} for _,l in log do local k=string.format("%.2f",l.t-t) if not seen[k] then seen[k]=true table.insert(ts,k) end end
  ck("16 armour first and at once: "..tostring(log[1] and log[1].d),log[1]~=nil and arm.destroyed) local only3=true for _,l in log do only3=only3 and (l.b==arm and l.d==999 or l.b~=arm and l.d==3) end ck("16 others 3 each",only3)
  ck("16 blasts at "..table.concat(ts," "),#ts==5) ck("16 cluster 50 -> "..c1.hp.."/"..c2.hp..", lone "..lone.hp,c1.hp<50 and c2.hp<50 and (50-c1.hp)%3==0) ck("16 boss untouched",#hits==0)
  local function boomCount(scale,again) noBlocks() for i=-3,3 do local q=e:CreateBlock("Stall",i*8,-10) q.hp=90 end local n,last=0,nil e.DamageBlock=function(s2,bk,d,o,sk) if sk and last~=now() then last=now() n+=1 end return db(s2,bk,d,o,sk) end FS.Apply(e,P.GaleBlast,who,scale) wait(.8) e.DamageBlock=nil return n end
  local a=boomCount(1) ck("16 again in the phase: "..a,a==3) FS.OnBossPhaseChange(e) a=boomCount(1) ck("16 new phase: "..a,a==5) FS.OnBossPhaseChange(e) a=boomCount(.5) ck("16 half: "..a,a==3)
  noBlocks() FS.OnBossPhaseChange(e) FS.Apply(e,P.GaleBlast,who,1) wait(.7) ck("16 empty street is fine",e.running)
  local wd=e:CreateBlock("Armored",0,-10) e:SetWard(wd,true) FS.OnBossPhaseChange(e) FS.Apply(e,P.GaleBlast,who,1) wait(.1) ck("16 warded armour breaks at the first blast",wd.destroyed)
 elseif part=="freeze" then
  local ball=fresh() noBlocks() put(ball,28,30,0,-.1) local L1,L2,R1=e:CreateBlock("Armored",-10,-10),e:CreateBlock("Stall",-20,-10),e:CreateBlock("Stall",10,-10) L2.hp=50 local rh=R1.hp
  local t=now() FS.Apply(e,P.FlashFreeze,who,1) local ice=e.fusionState.ices[1] ck("17 left half (2:1), 4 s, tint",ice.side==-1 and near(ice.untilT-t,4) and L1.part:GetAttribute("PowerTint")~=nil and L2.part:GetAttribute("PowerTint")~=nil and R1.part:GetAttribute("PowerTint")==nil)
  ck("17 summon debuff 8 s, mult "..FS.GetSummonCadenceMult(e),FS.GetSummonCadenceMult(e)==2 and near(e.fusionState.bossDebuffs.Summon.untilT-t,8))
  while now()-t<3.9 do put(ball,28,30,0,-.1) task.wait() end ck("17 still whole at 3.9 s",not L1.destroyed and not L2.destroyed) while not (L1.destroyed and L2.destroyed) and now()-t<5 do task.wait() end ck(string.format("17 both gone at %.2f s, right one untouched, boss hits %d",now()-t,#hits),near(now()-t,4,.1) and L1.destroyed and L2.destroyed and R1.hp==rh and #hits==0)
  while now()-t<8.1 do put(ball,28,30,0,-.1) task.wait() end ck("17 summons normal after 8 s: "..FS.GetSummonCadenceMult(e),FS.GetSummonCadenceMult(e)==1)
  fresh() noBlocks() e:CreateBlock("Stall",10,-10) e:CreateBlock("Stall",-10,-10) t=now() FS.Apply(e,P.FlashFreeze,who,.5) local i2=e.fusionState.ices[1] ck("17 tie goes left; half: 2 s / 4 s",i2.side==-1 and near(i2.untilT-t,2) and near(e.fusionState.bossDebuffs.Summon.untilT-t,4)) local fb=i2.blocks[1]
  FS.Clear(e) ck("17 Clear takes the tint off",fb.part:GetAttribute("PowerTint")==nil and not fb.destroyed and fb.fusionIced==nil)
  noBlocks() for i=1,3 do e:CreateBlock("Stall",10,-20+i*8) end e:CreateBlock("Stall",-10,-10) FS.Apply(e,P.FlashFreeze,who,1) ck("17 right half when it is fuller",e.fusionState.ices[1].side==1) FS.Clear(e)
  noBlocks() FS.Apply(e,P.FlashFreeze,who,1) ck("17 empty street: only the boss slows",#e.fusionState.ices==0 and FS.GetSummonCadenceMult(e)==2)
  -- LV1 cars: every second attack, held back every fourth
  local B=require(V.BossAI) local thrown=0 local fake={attackIndex=0,carsDue=0,phase=1,engine=e,ThrowCars=function() thrown+=1 end}
  local function sixteen() thrown=0 fake.carsDue=0 for i=1,16 do if i%2==0 then fake.carsDue+=1/FS.GetSummonCadenceMult(e) end if fake.carsDue>=1 then fake.carsDue=0 fake:ThrowCars() end end return thrown end
  ck("17 car rule in 16 attacks: slowed "..sixteen(),thrown==4) FS.Clear(e) ck("17 car rule normal "..sixteen(),thrown==8)
  -- the real timers of LV2/LV3 (HoldSummons itself, on a stand-in body)
  local S,Ve=require(V.Shirogane),require(V.Verdan) for n,C in {Shirogane=S,Verdan=Ve} do local b0={engine=e,nextVisitAt=10,nextSummonAt=20,lastSummonAt=5} FS.OnBossPhaseChange(e) C.HoldSummons(b0,1) local same=b0.nextVisitAt==10 and b0.nextSummonAt==20 FS.Apply(e,P.FlashFreeze,who,1) for i=1,60 do C.HoldSummons(b0,1/60) end ck(string.format("17 %s timers after 1 s slowed: +%.2f +%.2f +%.2f",n,b0.nextVisitAt-10,b0.nextSummonAt-20,b0.lastSummonAt-5),same and near(b0.nextVisitAt,10.5) and near(b0.nextSummonAt,20.5) and near(b0.lastSummonAt,5.5)) FS.Clear(e) end
 elseif part=="waltz" then
  local ball=fresh() local all=FS.Standing(e) local n0=#all put(ball,28,32,0,-.1) local pred={} for _,b2 in all do for i=1,36 do local x,z=F.Waltz((i-.5)/36) local dx,dz=math.max(0,math.abs(b2.x-x)-b2.halfW),math.max(0,math.abs(b2.z-z)-b2.halfD) if dx*dx+dz*dz<=6.25 then pred[b2]=true break end end end
  local want=0 for _ in pred do want+=1 end local t=now() FS.Apply(e,P.ZeroFlameWaltz,who,1) local zs=e.fusionState.zones ck("18 two lanes x "..zs[1].x.."/"..zs[2].x..", width 5, 6 s",#zs==2 and zs[1].x==-12 and zs[2].x==12 and zs[1].size==5 and near(zs[1].untilT-t,6)) wait(1.1)
  local ok2,gone=true,0 for _,b2 in all do if b2.destroyed then gone+=1 end if pred[b2] and not b2.destroyed then ok2=false end end ck("18 on the path "..want.." of "..n0..", broken "..gone..", boss hits "..#hits,ok2 and gone==want and want>5 and #hits==0)
  noBlocks() ball=ballIn() put(ball,0,20,0,-1) wait(.7) put(ball,0,20,0,-1) wait(.05) local slow=math.sqrt(ball.vx^2+ball.vz^2) put(ball,12,20,0,-1) wait(.05) local fast=math.sqrt(ball.vx^2+ball.vz^2) ck(string.format("18 lane speed %.1f -> %.1f (x%.3f)",slow,fast,fast/slow),near(fast/slow,1.25,.03) or near(fast,e.rules.BallMax*1.25,.05))
  FS.OnBossPhaseChange(e) local u0=e.fusionState.zones[1].untilT FS.Apply(e,P.ZeroFlameWaltz,who,1) ck("18 again: still two lanes, longer",#e.fusionState.zones==2 and e.fusionState.zones[1].untilT>u0) 
  t=now() local u1=e.fusionState.zones[1].untilT while e.fusionState.zones[1] and now()-t<8 do local q=ballIn() put(q,0,20,0,-1) task.wait() end ck(string.format("18 lanes go in time (%.2f)",now()-u1),near(now(),u1,.15))
  fresh() all=FS.Standing(e) t=now() FS.Apply(e,P.ZeroFlameWaltz,who,.5) ck("18 half: 3 s",near(e.fusionState.zones[1].untilT-t,3)) wait(.8) local l,r2=0,0 for _,b2 in all do if b2.destroyed then if b2.x<-6 then l+=1 elseif b2.x>6 then r2+=1 end end end ck("18 half: right loop only, broken left "..l.." right "..r2,l==0 and r2>0)
 elseif part=="river" then
  local ball=fresh() noBlocks() local bs={} for i=1,5 do bs[i]=e:CreateBlock("Stall",-24+i*3*2,-28) bs[i].hp=60 end put(ball,-28,28,0,-.1) local t=now() FS.Apply(e,P.ThunderWaterWyrm,who,1) local z=e.fusionState.zones[1] ck("19 river, width 5, 8 s",z.kind=="River" and z.size==5 and near(z.untilT-t,8))
  local log={} local db=e.DamageBlock e.DamageBlock=function(s2,bk,d,o,sk) table.insert(log,{t=now(),b=bk,d=d}) return db(s2,bk,d,o,sk) end
  wait(.6) ck("19 dry ball: nothing",#log==0) t=now() while now()-t<1.0 do put(ball,F.River(10),10,0,-.1) task.wait() end put(ball,-28,28,0,-.1) e.DamageBlock=nil
  local rounds,cnt={},{} for _,l in log do local k=string.format("%.2f",l.t-t) if not cnt[k] then cnt[k]=0 table.insert(rounds,k) end cnt[k]+=l.d end local three=true for _,v in cnt do three=three and v==3 end ck("19 in 1 s: bolts at "..table.concat(rounds," ")..", 3 x 1 each",#rounds==3 and three) ck("19 boss untouched",#hits==0)
  local nearest=true local ds={} for _,b2 in bs do table.insert(ds,{b=b2,d=(b2.x-F.River(10))^2+(b2.z-10)^2}) end table.sort(ds,function(a,b2) return a.d<b2.d end) for i,q in ds do nearest=nearest and ((i<=3)==(q.b.hp<60)) end ck("19 the three nearest",nearest)
  ck("19 width: 2 in, 4 out at a bend",(function() local m0,s0=F.River(0) local w=2.5*math.sqrt(1+s0*s0) local function hit(x) ball.fusionWetAt=nil put(ball,x,0,0,-.001) local h0=0 for _,b2 in bs do h0+=b2.hp end FS.Step(e,now(),0) local h1=0 for _,b2 in bs do h1+=b2.hp end return h1<h0 end return hit(m0+w-.3) and not hit(m0+w+.5) end)()) put(ball,-28,28,0,-.1)
  local u1=z.untilT while e.fusionState.zones[1] and now()<u1+1 do put(ballIn(),-28,28,0,-.1) task.wait() end ck(string.format("19 dries up in time (%.2f)",now()-u1),near(now(),u1,.15))
  FS.Clear(e) t=now() FS.Apply(e,P.ThunderWaterWyrm,who,.5) z=e.fusionState.zones[1] ck("19 half: "..z.zap.bolts.." bolts, 4 s",z.zap.bolts==2 and near(z.untilT-t,4)) FS.Apply(e,P.ThunderWaterWyrm,who,1) ck("19 again: one river",#e.fusionState.zones==1)
  FS.Clear(e) ck("cleared",e.fusionState==nil) fresh() for _,id in {"GaleBlast","FlashFreeze","ZeroFlameWaltz","ThunderWaterWyrm","CrimsonMoonfall","FoxSpiritArrow"} do FS.Apply(e,P[id],who,1) end wait(1.2) ck("all at once run",e.running) FS.Clear(e)
 elseif part=="clones" then
  fresh() local h=e.hearts local t=now() FS.Apply(e,P.TwinSpiral,who,1) local c=clones()
  ck("10 two clones, 8 s",#c==2 and near(c[1].expiresAt-t,8) and near(c[2].expiresAt-t,8) and c[1].isClone)
  ck("10 always 1 to a block",c[1].fusionBlockDmg==1 and c[2].fusionBlockDmg==1)
  -- a real hit: a thick block above one clone
  noBlocks() local bl=e:CreateBlock("Stall",0,0) local hp=bl.hp local one=c[1] c[2].expiresAt=0 local mine=ballIn() put(mine,24,20,0,5)
  put(one,0,8,0,-30) for i=1,60 do task.wait() if bl.hp<hp then break end end ck("10 clone hits a block: "..hp.." -> "..bl.hp,bl.hp==hp-1)
  -- lost clone
  h=e.hearts put(one,28,G.LOSE_Z-.5,0,30) wait(.3) local gone=true for _,x in e.balls do gone=gone and x~=one end ck("10 clone falls: gone, hearts "..h.." -> "..e.hearts,gone and e.hearts==h)
  fresh() FS.Apply(e,P.TwinSpiral,who,1) h=e.hearts for _,x in clones() do e.fusionState=e.fusionState put(x,0,8,.1,-1) end local mybl=ballIn() put(mybl,0,0,5,-20)
  local t0=now() while #clones()>0 and now()-t0<9 do task.wait() for _,x in clones() do if x.z>30 then put(x,0,8,.1,-1) end end local q=e:GetPrimaryBall(p) if q and q.z>30 then put(q,0,0,5,-20) end end ck(string.format("10 clones end by themselves after %.2f s, hearts the same",now()-t0),near(now()-t0,8,.15) and e.hearts==h)
  fresh() FS.Apply(e,P.TwinSpiral,who,.5) ck("10 half: "..#clones(),#clones()==1) fresh() FS.Apply(e,P.TwinSpiral,who,1) for _,x in clones() do x.expiresAt=0 end wait(.1) FS.Apply(e,P.TwinSpiral,who,1) ck("10 again in the phase: "..#clones(),#clones()==1)
  FS.OnBossPhaseChange(e) for _,x in clones() do x.expiresAt=0 end wait(.1) FS.Apply(e,P.TwinSpiral,who,1) ck("10 new phase: "..#clones(),#clones()==2)
  for _,x in clones() do x.expiresAt=0 end
 elseif part=="balls" then
  -- 11
  local ball=fresh() noBlocks() local inb,outb=e:CreateBlock("Stall",0,-10),e:CreateBlock("Stall",24,-10) local h1,h2=inb.hp,outb.hp put(ball,-26,20,0,.1)
  local t=now() FS.Apply(e,P.CrimsonMoonfall,who,1) local z=e.fusionState.zones[1]
  ck("11 r12 7 s at 0,-10",z.size==12 and near(z.untilT-t,7) and z.x==0 and z.z==-10)
  FS.Step(e,t+1.01,0) ck("11 tick 1: in "..h1.."->"..inb.hp..", out "..h2.."->"..outb.hp,inb.hp==h1-1 and outb.hp==h2)
  local tough=e:CreateBlock("Stall",4,-14) tough.hp=50 z.tickAt=now()+1 local t1=now() while now()<z.untilT and now()-t1<8 do task.wait() if ball.z>10 or ball.z<2 then put(ball,-26,8,0,.1) end end wait(.1) ck("11 ticks until the end: 50 -> "..tough.hp..", zone gone",tough.hp<=45 and tough.hp>=43 and #e.fusionState.zones==0)
  noBlocks() FS.Clear(e) ball=ballIn() put(ball,-26,20,0,-1) wait(.1) local slow=math.sqrt(ball.vx^2+ball.vz^2) FS.Apply(e,P.CrimsonMoonfall,who,1) put(ball,0,-6,0,-1) wait(.1) local fast=math.sqrt(ball.vx^2+ball.vz^2)
  ck(string.format("11 speed %.1f -> %.1f (x%.2f), limit %.1f",slow,fast,fast/slow,e.rules.BallMax*1.25),fast<=e.rules.BallMax*1.25+.01 and (near(fast/slow,1.3,.03) or near(fast,e.rules.BallMax*1.25,.05)))
  put(ball,-26,20,0,-1) wait(.75) local back=math.sqrt(ball.vx^2+ball.vz^2) ck(string.format("11 then normal again %.1f",back),near(back/slow,1,.05))
  local sp=ball.speed ball.speed=e.rules.BallMax put(ball,0,-6,0,-1) wait(.1) fast=math.sqrt(ball.vx^2+ball.vz^2) ck(string.format("11 a ball at full speed stays under the limit: %.1f",fast),fast<=e.rules.BallMax*1.25+.01) ball.speed=sp
  -- 12
  ball=fresh() noBlocks() t=now() FS.Apply(e,P.PerfectLesson,who,1) local q=e.fusionState.echo ck("12 8 echoes of 60, 8 s",q.left==8 and q.dmg==60 and near(q.untilT-t,8))
  table.clear(hits) put(ball,0,-20,0,-30) for i=1,120 do task.wait() if #hits>0 then break end end local first=hits[1] local n0=count(60) for i=1,60 do task.wait() if count(60)>0 then break end end
  ck("12 live hit "..tostring(first)..", then the echo: "..count(60).." x 60, left "..(e.fusionState.echo and e.fusionState.echo.left or 0),first~=nil and n0==0 and count(60)==1 and q.left==7)
  FS.Clear(e) ball=ballIn() put(ball,-26,20,0,-1) FS.Apply(e,P.PerfectLesson,who,1) wait(.5) table.clear(hits) for i=1,12 do FS.OnBossHit(e,ball,Vector3.new(0,5,-40)) end put(ball,-26,20,0,-1) wait(.5) ck("12 twelve hits give "..count(60),count(60)==4 or count(60)==8)
  FS.Clear(e) FS.Apply(e,P.PerfectLesson,who,.5) q=e.fusionState.echo ck("12 half: "..q.left.." x "..q.dmg,q.left==4 and q.dmg==30)
  -- 14
  ball=fresh() noBlocks() local h=e.hearts local L=G.LOSE_Z t=now() FS.Apply(e,P.SpiritParade,who,1) local g=e.fusionState.guard ck("14 2 saves, 10 s",g.left==2 and near(g.untilT-t,10))
  local function drop() local bl=ballIn() put(bl,(e.playerStates[p].x>0 and -26 or 26),36.4,0,30) local top=0 for i=1,60 do task.wait() if bl.vz<0 then break end end return bl end
  local d1=drop() ck(string.format("14 caught: vz %.1f z %.1f, left %d",d1.vz,d1.z,g.left),d1.vz<0 and d1.z<=36.6 and g.left==1 and e.hearts==h and e:GetPrimaryBall(p)==d1)
  put(d1,-26,37.5,0,30) ck("14 the same ball at once again: not caught",FS.CheckSave(e,d1)==false and g.left==1) put(d1,0,10,0,-20) wait(1.05)
  local d2=drop() ck("14 second save, left "..g.left,d2.vz<0 and g.left==0 and e.hearts==h) wait(1.1)
  local d3=ballIn() put(d3,(e.playerStates[p].x>0 and -26 or 26),36.4,0,30) for i=1,60 do task.wait() if e.hearts<h then break end end ck("14 third time it falls: hearts "..h.." -> "..e.hearts,e.hearts==h-1)
  fresh() FS.Apply(e,P.SpiritParade,who,.5) ck("14 half: "..e.fusionState.guard.left,e.fusionState.guard.left==1)
  fresh() FS.Apply(e,P.TwinSpiral,who,1) FS.Apply(e,P.SpiritParade,who,1) local cl=clones()[1] put(cl,28,36.4,0,30) wait(.4) ck("14 a clone does not use one up",e.fusionState.guard.left==2) for _,x in clones() do x.expiresAt=0 end
 elseif part=="stands" then
  local ball=fresh() noBlocks() put(ball,0,30,0,-.1) local t=now() local st=e.playerStates[p] FS.Apply(e,P.RingCovenant,who,1) local s=e.fusionState.stands.Sword local n=0 for _ in s.spots do n+=1 end
  ck("13 "..n.." swords, 12 s, reach 4",n==6 and near(s.untilT-t,12) and s.reach==4)
  st.energy=20 table.clear(hits) local tr=ball.transformBehavior put(ball,-8,13.5,0,-30) for i=1,60 do task.wait() if s.spots[1]==nil then break end end n=0 for _ in s.spots do n+=1 end
  ck("13 live ball takes one: "..n.." left, boss "..count(50).." x 50, energy 20 -> "..st.energy..", no skill",n==5 and count(50)==1 and st.energy>=30 and st.energy<31 and ball.transformBehavior==tr)
  put(ball,0,-4,0,-1) wait(.3) ck("13 far from all: still "..count(50),count(50)==1)
  for i=2,6 do local q=s.spots[i] if q then put(ball,q.x,q.z,0,-1) for k=1,30 do task.wait() if not s.spots[i] then break end end end end wait(.1) ck("13 all six: "..count(50).." x 50, stand gone",count(50)==6 and e.fusionState.stands.Sword==nil)
  FS.Clear(e) ball=ballIn() put(ball,0,30,0,-.1) FS.Apply(e,P.RingCovenant,who,.5) s=e.fusionState.stands.Sword n=0 for _ in s.spots do n+=1 end st.energy=20 table.clear(hits) put(ball,s.spots[1].x,s.spots[1].z+3,0,-1) for k=1,30 do task.wait() if not s.spots[1] then break end end ck("13 half: "..n.." swords, "..count(25).." x 25, energy "..st.energy,n==3 and count(25)==1 and near(st.energy,25,1))
  -- 15
  ball=fresh() noBlocks() put(ball,0,25,0,-.1) t=now() FS.Apply(e,P.RicochetCross,who,1) s=e.fusionState.stands.Mark n=0 for _ in s.spots do n+=1 end ck("15 "..n.." marks, 8 s, reach 5",n==4 and near(s.untilT-t,8) and s.reach==5)
  local q=s.spots[1] local a,c=e:CreateBlock("Stall",q.x-5.93,q.z+1),e:CreateBlock("Stall",q.x+11,q.z-6) a.hp,c.hp=40,40 table.clear(hits) st.energy=20 local log={} local db=e.DamageBlock e.DamageBlock=function(s2,bk,d,o,sk) if bk==a then table.insert(log,string.format("%.2f:%s%s",now(),tostring(d),sk and "f" or "ball")) end return db(s2,bk,d,o,sk) end
  local t0=now() while now()-t0<1.0 do put(ball,q.x,q.z+1,0,-.1) task.wait() end put(ball,0,25,0,-.1) e.DamageBlock=nil ck("15 log halfW "..a.halfW.." ball r "..ball.radius.." "..table.concat(log," ",1,math.min(8,#log)),#log==3 and not table.concat(log):find("ball")) ck("15 1.0 s on a mark, every 0.4 s: 40 -> "..a.hp..", outside r6 "..c.hp..", boss hits "..#hits,a.hp==37 and c.hp==40 and #hits==0)
  ck("15 mark stays",s.spots[1]~=nil) wait(.5) local ah=a.hp put(ball,q.x,q.z+5.6,0,-.001) FS.Step(e,now(),0) ck("15 5.6 away: nothing",a.hp==ah) put(ball,0,25,0,-.1)
  t0=now() while e.fusionState.stands.Mark and now()-t0<9 do task.wait() if ball.z<10 or ball.z>30 then put(ball,0,25,0,-.1) end end ck(string.format("15 marks go at %.2f s",now()-t),near(now()-t,8,.15))
  FS.Clear(e) FS.Apply(e,P.RicochetCross,who,.5) n=0 for _ in e.fusionState.stands.Mark.spots do n+=1 end ck("15 half: "..n,n==2)
  FS.Clear(e) ck("cleared",e.fusionState==nil) for _,id in {"CrimsonMoonfall","PerfectLesson","RingCovenant","SpiritParade","RicochetCross"} do FS.Apply(e,P[id],who,1) end wait(.6) ck("all at once run",e.running and e.fusionState.echo~=nil and e.fusionState.guard~=nil)
  FS.Clear(e)
 elseif part=="routes" then
  local pick,want=F.Pick,nil F.Pick=function(ids) return want and pick(want) or pick(ids) end
  for i=16,19 do local q=F.Pairs[i] fresh() want={q.A,q.B} e.fusion:Play({p,p},1) local froze=e:IsFrozen() want=nil local got
   for k=1,130 do task.wait(.05) if table.find(hits,700+q.Bonus) then got=700+q.Bonus break end end
   ck("route "..q.Id.." boss "..tostring(got),froze and got==700+q.Bonus and e.fusionState and e.fusionState.phaseUsed[q.Id]) task.wait(1.6) end
  F.Pick=pick
 elseif part=="look" then
  local ball=fresh() put(ball,0,28,0,-.1) for _,id in {"FlashFreeze","ThunderWaterWyrm","ZeroFlameWaltz","GaleBlast"} do FS.Apply(e,P[id],who,1) end
  task.spawn(function() local t=now() while now()-t<4 do local bl=e:GetPrimaryBall(p) if bl and bl.z>30 then put(bl,0,28,3,-20) end task.wait() end FS.GetBossCadenceMult=cad end)
  ck("on",true) e.callbacks.onBossDamaged=dmg return
 end
 e.callbacks.onBossDamaged=dmg FS.GetBossCadenceMult=cad FS.Clear(e) ck("still running",e.running)
end
b.OnInvoke=function(what) out={} local ok,err=xpcall(function() if what=="unit" then unit() else live(what) end end,debug.traceback) ck("no error "..(ok and "" or tostring(err)),ok) return table.concat(out,"\\n") end
'''
print("hook",lua('local s=Instance.new("Script") s.Name="FusionTest" s.Source=[=['+TEST+']=] s.Parent=game.ServerScriptService task.wait(1) return game.ServerScriptService.Server:FindFirstChild("FusionTestRun")~=nil',"Server"))
srv=lambda w: lua(f'return game.ServerScriptService.Server.FusionTestRun:Invoke("{w}")',"Server")
if "unit" in parts: print(srv("unit"))
if parts!=["unit"]:
    lua('''local Re=game.ReplicatedStorage:WaitForChild("Remotes") Re.QuickStartSolo:FireServer(1) task.wait(7) return "started"''')
    LEFT='local o={} for _,d in workspace.ClientVFX:GetChildren() do o[d.Name]=(o[d.Name] or 0)+1 end return game.HttpService:JSONEncode(o)'
    print("street before:",lua(LEFT))
    lua('''_G.Neon={} _G.Scenes={} game.ReplicatedStorage.Remotes.CutsceneEvent.OnClientEvent:Connect(function(d) if not d.Fusion then return end local id=d.SkillId _G.Scenes[id]=(_G.Scenes[id] or 0)+1 local t0=os.clock() while os.clock()-t0<4.9 do task.wait() if os.clock()-t0>.15 then for _,q in workspace.ClientVFX:GetDescendants() do if q:IsA("BasePart") and q.Material==Enum.Material.Neon and q.Transparency<1 and q.Position.Y>-50 then local k=id..":"..q.Name _G.Neon[k]=(_G.Neon[k] or 0)+1 end end end end end)''')
    for k in ("burst","freeze","waltz","river","clones","balls","stands","routes"):
        if k in parts: t=time.time(); print("==",k); print(srv(k),"\n   (%.0f s)"%(time.time()-t),flush=True)
    print("scenes / neon seen:",lua('local H=game.HttpService return H:JSONEncode(_G.Scenes).." "..H:JSONEncode(_G.Neon)'))
    if "look" in parts:
        print(srv("look")); m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30); time.sleep(4)
        import json,subprocess
        v=json.loads(T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=60)))["artifacts"]["video"]
        for i,s in enumerate((.25,.6,1.0,2.2,3.4)): subprocess.run(["ffmpeg","-y","-v","error","-ss",str(s),"-i",v,"-frames:v","1","-q:v","3",f"{R}/tools/claude_runs/fusion_wave4/street_{i}.jpg"])
        print("clear",lua('return tostring(game.ServerScriptService~=nil)')); time.sleep(12)
    print("street after:",lua('task.wait(3) '+LEFT))
    print(lua('local o={} for _,d in workspace.ClientVFX:GetChildren() do if d.Name=="Part" then table.insert(o,string.format("%s %s %s tr %.2f",tostring(d.Size),tostring(d.Position),d.Color:ToHex(),d.Transparency)) end end return table.concat(o,"\\n")'))
con=T(m.tool("get_console_output")); open(R+"/tools/claude_runs/fusion_wave4/console_match_"+"_".join(parts)+".txt","w",encoding="utf8").write(con)
BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[skillshow]")
errs=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403","contentid","meshcontentprovider"))]
print("script errors:",len(errs)); [print("  ERR",l[:260]) for l in errs[:12]]
m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
