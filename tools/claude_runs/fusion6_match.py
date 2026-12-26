"""fusion6_match.py [unit] [snow] [dance] [wall] [whirl] [reel] [duet] [all] [routes] [look] - runs only the named parts (default: all). Live solo match, Wave 6 specials. Waves 1-5: fusion4_regress1/2, fusion5_match."""
import os,re,sys,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
parts=sys.argv[1:] or ['unit','snow','dance','wall','whirl','reel','duet','all','routes','look']
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of; os.makedirs(R+'/tools/claude_runs/fusion_wave6',exist_ok=True)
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
 local want={820,800,880,780,840,840,800,780,800,820,900,800,860,820,840,780,800,820,820,880,920,820,840,860,840,820,840,820,800,820}
 ck("30 pairs, wave 6",#F.Pairs==30 and F.WAVE==6) local bad=0
 for i,p in F.Pairs do
  local a,b2=F.Pick({p.A,p.B}),F.Pick({p.B,p.A})
  local good=F.PairOf(p.A,p.B)==p and F.PairOf(p.B,p.A)==p and a.Hits[1].Boss==want[i] and b2.Hits[1].Boss==want[i] and want[i]==700+p.Bonus and a.Id==p.Scene and b2.Id==p.Scene and G.HeroById[p.A] and G.HeroById[p.B] and a.PairScale==1 and b2.PairScale==1
  if not good then bad+=1 end ck(i.." "..p.Id.." both ways "..a.Hits[1].Boss,good)
 end
 ck("all 30 exact",bad==0) local n,least,solo=0,99,true for id,h in G.HeroById do n+=1 local k=#F.PartnersOf(id) least=math.min(least,k) if k<1 then ck("no partner: "..id,false) end local s=F.Pick({id}) local t=0 for _,x in s.Hits do t+=x.Boss or 0 end if t~=350 then solo=false ck("solo "..id.." "..t,false) end end
 ck(n.." heroes, each has at least "..least.." partner(s)",n==36 and least>=1) ck("solo 350 for all",solo)
 local function total(ids) local s=F.Pick(ids) local t=0 for _,x in s.Hits do t+=x.Boss or 0 end return t,s end
 ck("stranger duo 600",total({"SnowMaiden","FlameChef"})==600 and F.PairOf("SnowMaiden","FlameChef")==nil) ck("same hero twice: no pair",F.PairOf("SnowMaiden","SnowMaiden")==nil)
 local t3,s3=total({"SnowMaiden","FlameChef","RubberCaptain"}) local t4=total({"SnowMaiden","FlameChef","RubberCaptain","WallBreaker"}) ck("team 3 / 4: "..t3.." / "..t4,t3==800 and t4==1000)
 local _,q=total({"OrangeReaper","SnowMaiden","GoldenDancer"}) ck("team of three: best pair "..q.Pair.Id.." half",q.Pair.Id=="EclipseSnow" and q.PairScale==.5)
 F.WAVE=5 ck("wave gate",F.PairOf("OrangeReaper","SnowMaiden")==nil and F.PairOf("StarDelinquent","ShadowSovereign")~=nil) F.WAVE=6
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
 local function calm() for _,x in e.balls do if not x.fusionLeader and (x.z>31 or x.z<24) then put(x,28,28,0,-.1) end end end
 local function hold(s) local t=now() while now()-t<s do calm() task.wait() end end
 local st=e.playerStates[p]
 if part=="snow" then
  local ball=fresh() noBlocks() put(ball,28,28,0,-.1) local bl=e:CreateBlock("Stall",0,0) bl.hp=50 local t=now()
  FS.Apply(e,P.EclipseSnow,who,1) local s=e.fusionState.snow ck("25 8 s, pace "..FS.GetProjectilePace(e),near(s.untilT-t,8) and near(FS.GetProjectilePace(e),.7) and FS.GetBallDamageBonus(e,bl,ball)==1 and #hits==0)
  put(ball,0,8,0,-30) for i=1,60 do task.wait() if bl.hp<50 then break end end local with=50-bl.hp put(ball,28,28,0,-.1) FS.Clear(e) bl.hp=50 wait(.4) put(ball,0,8,0,-30) for i=1,60 do task.wait() if bl.hp<50 then break end end local plain=50-bl.hp put(ball,28,28,0,-.1) ck("25 live ball: "..plain.." -> "..with,with==plain+1)
  -- a rock and a wave, each timed without and with snow
  FS.GetBossCadenceMult=cad ai.nextAttackTimer=99 for _,l in {"slashWaves","meteors"} do for i=#ai[l],1,-1 do if ai[l][i].part then ai[l][i].part:Destroy() end table.remove(ai[l],i) end end
  local function speed() ai.nextAttackTimer=99 ai:TriggerFallingMeteors() local mt=ai.meteors[#ai.meteors] ai:TriggerDarkKatanaSlashWave() local w=ai.slashWaves[#ai.slashWaves] local e0,z0,t0=mt.elapsed,w.z,now() hold(.4) local dt=now()-t0 local a,b=(mt.elapsed-e0)/dt,(w.z-z0)/dt/w.speed for _,l in {"slashWaves","meteors"} do for i=#ai[l],1,-1 do if ai[l][i].part then ai[l][i].part:Destroy() end table.remove(ai[l],i) end end return a,b end
  local a1,b1=speed() FS.Apply(e,P.EclipseSnow,who,1) wait(.05) local a2,b2=speed() ck(string.format("25 rock x%.3f -> x%.3f, wave x%.3f -> x%.3f",a1,a2,b1,b2),near(a1,1,.06) and near(b1,1,.06) and near(a2/a1,.7,.04) and near(b2/b1,.7,.04)) FS.GetBossCadenceMult=function() return math.huge end
  FS.Clear(e) t=now() FS.Apply(e,P.EclipseSnow,who,.5) ck("25 half: 4 s, as strong",near(e.fusionState.snow.untilT-t,4) and near(FS.GetProjectilePace(e),.7)) while e.fusionState.snow and now()-t<6 do calm() task.wait() end ck(string.format("25 over at %.2f s, pace %g",now()-t,FS.GetProjectilePace(e)),near(now()-t,4,.1) and FS.GetProjectilePace(e)==1 and FS.GetBallDamageBonus(e,bl,ballIn())==0)
 elseif part=="dance" then
  local ball=fresh() noBlocks() put(ball,28,28,0,-.1) local rowA,rowB={},{} for i=1,5 do local q=e:CreateBlock("Stall",-12+i*4-0,-20) q.hp=60 table.insert(rowA,q) end for i=1,3 do local q=e:CreateBlock("Stall",-9+i*6,-15.5) q.hp=60 table.insert(rowB,q) end
  local log={} local db=e.DamageBlock e.DamageBlock=function(s2,bk,d,o,sk) table.insert(log,{t=now(),b=bk,d=d}) return db(s2,bk,d,o,sk) end st.energy=0 local t=now() FS.Apply(e,P.GoldenEclipse,who,1) while now()-t<1.6 do calm() task.wait() end
  local okA,okB=true,true for _,q in rowA do okA=okA and q.hp==57 end for _,q in rowB do okB=okB and q.hp==60 end local own=5*2 ck("26 first cut: fullest row -3, the other one untouched, energy "..st.energy.." of which the blocks' own "..own,okA and okB and near(st.energy,10+own,.5) and #hits==0)
  for i=1,4 do rowA[i].destroyed=true rowA[i].part:Destroy() end while now()-t<3.1 do calm() task.wait() end ck("26 then the other row: "..rowB[1].hp.."/"..rowA[5].hp,rowB[1].hp==57 and rowA[5].hp==57) while e.fusionState.dance and now()-t<11 do calm() task.wait() end hold(.3) e.DamageBlock=nil
  local ts,seen={},{} for _,l in log do local k=string.format("%.1f",l.t-t) if not seen[k] then seen[k]=true table.insert(ts,k) end end ck("26 cuts at "..table.concat(ts," "),#ts==6)
  FS.OnBossPhaseChange(e) t=now() FS.Apply(e,P.GoldenEclipse,who,.5) ck("26 half: 4.5 s, same 3 / 2",near(e.fusionState.dance.untilT-t,4.5) and e.fusionState.dance.dmg==3 and e.fusionState.dance.energy==2) FS.Apply(e,P.GoldenEclipse,who,1) ck("26 again: one dance, longer",near(e.fusionState.dance.untilT-t,4.5,.1) or near(e.fusionState.dance.untilT-t,9,.1)) noBlocks() e.fusionState.dance.nextAt=now() hold(.1) ck("26 empty street is fine",e.running)
 elseif part=="wall" then
  local ball=fresh() noBlocks() local h,t=e.hearts,now() FS.Apply(e,P.ColossusSpin,who,1) ck("27 10 s, 100 to come",near(e.fusionState.wall.untilT-t,10) and e.fusionState.wall.slam==100 and #hits==0)
  local function side() return st.x>0 and -24 or 24 end local n,top,flat=0,0,true
  for r=1,6 do local bl=ballIn() put(bl,side(),36.6,r==6 and 40 or 3,r==6 and 4 or 30) for i=1,60 do task.wait() top=math.max(top,bl.z) if bl.vz<0 then break end end if bl.vz<0 then n+=1 end flat=flat and -bl.vz>=.59*math.sqrt(bl.vx^2+bl.vz^2) end
  ck(string.format("27 %d of 6 came back, deepest z %.2f, hearts %d, never flat",n,top,e.hearts),n==6 and top<=38.1 and e.hearts==h and flat)
  FS.Apply(e,P.SpiritParade,who,1) local g=e.fusionState.guard.left local bl=ballIn() put(bl,side(),36.6,0,30) for i=1,60 do task.wait() if bl.vz<0 then break end end ck("27 the wheel's saves are not used up: "..e.fusionState.guard.left,e.fusionState.guard.left==g)
  FS.Apply(e,P.TwinSpiral,who,1) local cl=clones()[1] put(cl,side(),36.6,0,30) for i=1,60 do task.wait() if cl.vz<0 then break end end ck("27 copies too",cl.vz<0 and cl.part.Parent~=nil) for _,x in clones() do x.expiresAt=0 end table.clear(hits)
  while e.fusionState.wall and now()-t<12 do put(ballIn(),28,28,0,-.1) task.wait() end local t1=now()-t for i=1,60 do if count(100)>0 then break end put(ballIn(),28,28,0,-.1) task.wait() end ck(string.format("27 gets up at %.2f s, blow at %.2f: %d x 100, nothing else %s",t1,now()-t,count(100),tostring(#hits==1)),near(t1,10,.1) and count(100)==1 and #hits==1)
  FS.Clear(e) wait(1.1) h=e.hearts bl=ballIn() put(bl,side(),36.6,0,30) for i=1,60 do task.wait() if e.hearts<h then break end end ck("27 and then a ball falls again: "..h.." -> "..e.hearts,e.hearts==h-1)
  ballIn() t=now() FS.Apply(e,P.ColossusSpin,who,.5) ck("27 half: 5 s, 50",near(e.fusionState.wall.untilT-t,5) and e.fusionState.wall.slam==50) table.clear(hits) while now()-t<5.6 do put(ballIn(),28,28,0,-.1) task.wait() end ck("27 half blow "..count(50),count(50)==1)
  FS.Apply(e,P.ColossusSpin,who,1) FS.Clear(e) table.clear(hits) wait(.6) ck("27 Clear: no blow",#hits==0 and not FS.IsWalled(e))
 elseif part=="whirl" then
  local ball=fresh() noBlocks() put(ball,28,28,0,-.1) local t=now() local far,inn=e:CreateBlock("Stall",26,20),nil local function gain() local q=e:CreateBlock("Stall",26,20) st.energy=0 e:DamageBlock(q,99,p,true) return st.energy end local g1=gain() FS.Apply(e,P.FlameWheel,who,1) local z=e.fusionState.zones[1] ck("28 r14 at 0,-10 for 5 s",z.size==14 and z.x==0 and z.z==-10 and near(z.untilT-t,5)) local g2=gain() ck("28 a block anywhere: energy "..g1.." -> "..g2,g1>0 and near(g2,2*g1,.6))
  -- up through it, off to the side: it bends to the boss, keeps its speed
  far.destroyed=true far.part:Destroy() put(ball,-6,-1,-14,-26) local s0=math.sqrt(ball.vx^2+ball.vz^2) local a0=math.deg(math.atan2(ball.vx,-ball.vz)) wait(.25) local a1,s1=math.deg(math.atan2(ball.vx,-ball.vz)),math.sqrt(ball.vx^2+ball.vz^2) ck(string.format("28 rising ball %.0f -> %.0f deg, speed %.1f -> %.1f",a0,a1,s0,s1),a1>a0+15 and a1<60 and ball.vz<0)
  put(ball,6,-18,5,30) local v0=ball.vx/ball.vz wait(.2) ck(string.format("28 falling ball straight %.3f %.3f",v0,ball.vx/ball.vz),near(v0,ball.vx/ball.vz,.02))
  -- nobody goes round in there
  local worst=0 for k=0,11 do z.untilT=now()+9 local a=k/12*math.pi*2 put(ball,math.cos(a)*9,-10+math.sin(a)*9,math.cos(a*3+1)*30,math.sin(a*3+1)*30) local t0=now() while (ball.x^2+(ball.z+10)^2<196) and now()-t0<4 do task.wait() end worst=math.max(worst,now()-t0) end ck(string.format("28 twelve ways in, longest stay %.2f s",worst),worst<2.6)
  put(ball,28,28,0,-.1) z.untilT=now()+.2 hold(.4) ck("28 dry again: x"..FS.GetEnergyDropMult(e),#e.fusionState.zones==0 and FS.GetEnergyDropMult(e)==1) FS.OnBossPhaseChange(e) t=now() FS.Apply(e,P.FlameWheel,who,.5) ck("28 half: 2.5 s, still x2",near(e.fusionState.zones[1].untilT-t,2.5) and FS.GetEnergyDropMult(e)==2) FS.Apply(e,P.FlameWheel,who,1) ck("28 again: one pool",#e.fusionState.zones==1)
 elseif part=="reel" then
  local ball=fresh() noBlocks() put(ball,28,28,0,-.1) local rnd=e local t=now() FS.Apply(e,P.LightningReel,who,1) local r=e.fusionState.reel ck("29 10 orbs, 8 s, half the blocks",r.left==10 and near(r.untilT-t,8) and r.chance==.5 and r.energy==6)
  local function brk(x,z) local q=e:CreateBlock("Stall",x,z) e:DamageBlock(q,99,p,true) end for i=1,200 do brk(-20,-20) end local m=e.fusionState.motes local w=(200-0) ck("29 200 blocks broken, never more than 10: "..#m..", left "..r.left,#m==10 and r.left==0)
  st.energy=0 hold(1.7) ck("29 nobody came: still "..#m.." at 1.7 s, energy "..st.energy,#m==10 and st.energy<1) hold(.5) ck("29 wound in at 2 s: energy "..st.energy,#m==0 and near(st.energy,60,1.5))
  -- the share, over many throws
  local got=0 for i=1,600 do r.left=5 brk(-20,-20) got+=#e.fusionState.motes table.clear(e.fusionState.motes) end ck("29 share of 600: "..got/600,near(got/600,.5,.07))
  local function one(x,z) r.left=1 r.chance=1 brk(x,z) r.chance=.5 return e.fusionState.motes[1] end
  local q=one(0,0) st.energy=0 hold(.35) local z1=q.z put(ball,q.x,q.z,0,-.1) wait(.05) ck(string.format("29 falls (z %.1f), a ball takes it: energy %g",z1,st.energy),z1>2 and near(st.energy,6,.5) and #e.fusionState.motes==0) put(ball,28,28,0,-.1)
  q=one(st.x,30) st.energy=0 hold(.3) ck("29 the shield takes it: "..st.energy,near(st.energy,6,.5) and #e.fusionState.motes==0)
  -- armour
  FS.Clear(e) wait(.05) local ar=e:CreateBlock("Armored",0,-6) ar.hp=9 put(ball,0,4,0,-30) for i=1,60 do task.wait() if ball.vz>0 then break end end ck("29 without: bounces, armour "..ar.hp,ball.vz>0 and not ar.destroyed) FS.OnBossPhaseChange(e) FS.Apply(e,P.LightningReel,who,1) local wd=e:CreateBlock("Armored",0,-14) e:SetWard(wd,true) put(ball,0,4,0,-30) for i=1,60 do task.wait() if ball.z<-17 or ball.vz>0 then break end end ck("29 with: through armour "..tostring(ar.destroyed)..", flies on vz "..math.floor(ball.vz)..", ward gone "..tostring(not wd.ward),ar.destroyed and ball.vz<0 and not wd.ward)
  noBlocks() local so=e:CreateBlock("Stall",0,-6) so.hp=9 put(ball,0,4,0,-30) for i=1,60 do task.wait() if ball.vz>0 then break end end ck("29 a plain block still turns it",ball.vz>0 and so.hp<9) put(ball,28,28,0,-.1) FS.Clear(e) ck("29 Clear",ball.fusionArmorUntil==nil) t=now() FS.Apply(e,P.LightningReel,who,.5) ck("29 half: "..e.fusionState.reel.left.." orbs, 4 s",e.fusionState.reel.left==5 and near(e.fusionState.reel.untilT-t,4))
  e.fusionState.reel.chance=1 brk(-20,-20) e.fusionState.reel.untilT=now() hold(.2) ck("29 an orb outlives the reel",e.fusionState.reel==nil and #e.fusionState.motes==1) hold(2) ck("29 and comes in",#e.fusionState.motes==0)
 elseif part=="duet" then
  local ball=fresh() noBlocks() put(ball,0,20,10,-24) local h,t=e.hearts,now() FS.Apply(e,P.ShadowLightDuet,who,1) local c=clones() local s=c[1] ck("30 one for each (one player here): "..#c..", 8 s, no gauge",#c==1 and s.isClone and s.noTeamGauge and near(s.expiresAt-t,8) and s.fusionBlockDmg==1)
  local path={} local worst,far=0,0 local t0=now() while now()-t0<1.5 do task.wait() table.insert(path,{t=now(),x=ball.x,z=ball.z}) if now()-t0>.4 then local best=99 for _,q in path do best=math.min(best,math.sqrt((q.x-s.x)^2+(q.z-s.z)^2)) end worst=math.max(worst,best) far=math.max(far,math.sqrt((ball.x-s.x)^2+(ball.z-s.z)^2)) end if ball.z>31 then put(ball,ball.x,28,ball.vx,-math.abs(ball.vz)) table.clear(path) t0=math.min(t0,now()) end end ck(string.format("30 stays on its path (off by %.2f), up to %.1f behind",worst,far),worst<1.2 and far>2)
  -- one block, ball flies past it at the edge so that only the reach of the shadow and the ball's own hit count
  put(ball,0,8,0,-30) hold(0) local bl=e:CreateBlock("Stall",0,-4) bl.hp=60 e.teamGauge=0 local log={} local db=e.DamageBlock e.DamageBlock=function(s2,bk,d,o,sk) table.insert(log,{d=d,mute=s2.gaugeMuted,g=s2.teamGauge}) local r=db(s2,bk,d,o,sk) log[#log].g2=s2.teamGauge return r end
  t0=now() while now()-t0<.9 do task.wait() if ball.vz>0 and ball.z>6 then put(ball,28,20,0,-.1) end end e.DamageBlock=nil local mine,its,silent,dmg1=0,0,true,true for _,l in log do if l.mute then its+=1 silent=silent and l.g==l.g2 dmg1=dmg1 and l.d==1 else mine+=1 end end ck("30 ball hits "..mine..", shadow hits "..its.." for 1, gauge still",mine>=1 and its>=1 and silent and dmg1)
  -- a finisher by the shadow fills nothing
  noBlocks() table.clear(hits) e.teamGauge=0 bl=e:CreateBlock("Stall",10,10) bl.hp=1 put(ball,28,24,0,-.1) s.fusionTrack={{t=now()-9,x=10,z=10,vx=0,vz=-1},{t=now()+9,x=10,z=10,vx=0,vz=-1}} for i=1,10 do if bl.destroyed then break end task.wait() end ck("30 breaks a block, gauge "..e.teamGauge,bl.destroyed and e.teamGauge==0) s.fusionTrack={}
  ck("30 never hits the boss",#hits==0) FS.OnBossPhaseChange(e) local u=s.expiresAt FS.Apply(e,P.ShadowLightDuet,who,1) ck("30 again: still one, longer",#clones()==1 and s.expiresAt>u)
  h=e.hearts s.expiresAt=now()+3 put(ball,(st.x>0 and -26 or 26),38,0,40) for i=1,90 do task.wait() if e.hearts<h then break end end ck("30 ball lost: hearts "..h.." -> "..e.hearts..", one only",e.hearts==h-1) wait(.3) ck("30 its shadow is on its own or gone, hearts "..e.hearts,s.fusionLeader==nil and e.hearts==h-1)
  if s.part.Parent then put(s,20,38,0,40) wait(.3) ck("30 falls: gone, hearts "..e.hearts,s.part.Parent==nil and e.hearts==h-1) end
  ball=ballIn() for _,x in clones() do x.expiresAt=0 end wait(.1) FS.OnBossPhaseChange(e) put(ball,0,20,10,-24) t=now() FS.Apply(e,P.ShadowLightDuet,who,.5) ck("30 half: 4 s",#clones()==1 and near(clones()[1].expiresAt-t,4)) while #clones()>0 and now()-t<6 do task.wait() local q=ballIn() if q.z>31 or q.z<0 then put(q,0,20,10,-24) end end ck(string.format("30 gone at %.2f s",now()-t),near(now()-t,4,.1))
  FS.Apply(e,P.ShadowLightDuet,who,1) FS.Clear(e) wait(.1) ck("30 Clear takes it",#clones()==0)
 elseif part=="all" then
  local ball=fresh() for _,x in F.Pairs do FS.Apply(e,x,who,1) end wait(3) ck("all 30 at once run",e.running) FS.Clear(e)
 elseif part=="routes" then
  local pick,want=F.Pick,nil F.Pick=function(ids) return want and pick(want) or pick(ids) end
  for i=25,30 do local q=F.Pairs[i] fresh() want={q.A,q.B} e.fusion:Play({p,p},1) local froze=e:IsFrozen() want=nil local got
   for k=1,130 do task.wait(.05) if table.find(hits,700+q.Bonus) then got=700+q.Bonus break end end
   ck("route "..q.Id.." boss "..tostring(got),froze and got==700+q.Bonus and e.fusionState and e.fusionState.phaseUsed[q.Id]) FS.Clear(e) task.wait(1.6) end
  F.Pick=pick
 elseif part=="look" then
  local ball=fresh() put(ball,0,28,4,-22) task.spawn(function() local t=now() while e.running and now()-t<24 do local bl=e:GetPrimaryBall(p) if bl and now()-t<12 and bl.z>31 then put(bl,bl.x,29,bl.vx,-math.abs(bl.vz)) end task.wait() end FS.GetBossCadenceMult=cad end)
  local function at(s,id) task.delay(s,function() FS.OnBossPhaseChange(e) FS.Apply(e,P[id],who,1) end) end at(.5,"ShadowLightDuet") at(.8,"EclipseSnow") at(4.5,"GoldenEclipse") at(8.5,"FlameWheel") at(9.5,"LightningReel") at(12.2,"ColossusSpin")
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
    for k in ("snow","dance","wall","whirl","reel","duet","all","routes"):
        if k in parts: t=time.time(); print("==",k); print(srv(k),"\n   (%.0f s)"%(time.time()-t),flush=True)
    print("scenes / neon seen:",lua('local H=game.HttpService return H:JSONEncode(_G.Scenes).." "..H:JSONEncode(_G.Neon)'))
    if "look" in parts:
        print(srv("look")); m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30); time.sleep(24)
        import json,subprocess
        v=json.loads(T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=60)))["artifacts"]["video"]
        subprocess.run(["ffmpeg","-y","-v","error","-i",v,"-vf","fps=2,scale=1280:-2","-start_number","0","-q:v","3",f"{R}/tools/claude_runs/fusion_wave6/street_%02d.jpg"])
        print("clear",lua('return tostring(game.ServerScriptService~=nil)')); time.sleep(1)
    print("street after:",lua('task.wait(3) '+LEFT))
    print(lua('local o={} for _,d in workspace.ClientVFX:GetChildren() do if d.Name=="Part" then table.insert(o,string.format("%s %s %s tr %.2f",tostring(d.Size),tostring(d.Position),d.Color:ToHex(),d.Transparency)) end end return table.concat(o,"\\n")'))
con=T(m.tool("get_console_output")); open(R+"/tools/claude_runs/fusion_wave6/console_match_"+"_".join(parts)+".txt","w",encoding="utf8").write(con)
BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[skillshow]")
errs=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403","contentid","meshcontentprovider"))]
print("script errors:",len(errs)); [print("  ERR",l[:260]) for l in errs[:12]]
m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
