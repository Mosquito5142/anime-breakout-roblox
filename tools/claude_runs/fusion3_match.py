"""fusion3_match.py [unit] [clones] [balls] [stands] [routes] [look] - runs only the named parts (default: all). Live solo match, Wave 3 specials."""
import os,re,sys,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
parts=sys.argv[1:] or ['unit','clones','balls','stands','routes','look']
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
 local want={820,800,880,780,840,840,800,780,800,820,900,800,860,820,840}
 ck("15 pairs, wave 3",#F.Pairs==15 and F.WAVE==3)
 for i,p in F.Pairs do
  local a,b2=F.Pick({p.A,p.B}),F.Pick({p.B,p.A})
  ck(i.." "..p.Id.." both ways "..a.Hits[1].Boss,F.PairOf(p.A,p.B)==p and F.PairOf(p.B,p.A)==p and a.Hits[1].Boss==want[i] and b2.Hits[1].Boss==want[i] and a.Id==p.Scene and b2.Id==p.Scene and G.HeroById[p.A] and G.HeroById[p.B] and a.PairScale==1 and b2.PairScale==1)
 end
 ck("same hero none, stranger duo 600",F.PairOf("BlindfoldMage","BlindfoldMage")==nil and F.Pick({"SnowMaiden","FlameChef"}).Hits[1].Boss==600)
 local t=F.Pick({"BlindfoldMage","PinkBrawler","HauntedSwordsman"}) ck("team of three: best pair "..t.Pair.Id..", half",t.Pair.Id=="RingCovenant" and t.PairScale==.5)
 F.WAVE=2 ck("wave gate",F.PairOf("MaskedNinja","FoxRascal")==nil and F.PairOf("FlameChef","BlazingBrother")~=nil) F.WAVE=3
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
 if part=="clones" then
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
  for i=10,15 do local q=F.Pairs[i] fresh() want={q.A,q.B} e.fusion:Play({p,p},1) local froze=e:IsFrozen() want=nil local got
   for k=1,130 do task.wait(.05) if table.find(hits,700+q.Bonus) then got=700+q.Bonus break end end
   ck("route "..q.Id.." boss "..tostring(got),froze and got==700+q.Bonus and e.fusionState and e.fusionState.phaseUsed[q.Id]) task.wait(1.6) end
  F.Pick=pick
 elseif part=="look" then
  local ball=fresh() put(ball,0,28,0,-.1) for _,id in {"CrimsonMoonfall","RingCovenant","SpiritParade","RicochetCross","PerfectLesson","TwinSpiral"} do FS.Apply(e,P[id],who,1) end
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
    for k in ("clones","balls","stands","routes"):
        if k in parts: t=time.time(); print("==",k); print(srv(k),"\n   (%.0f s)"%(time.time()-t),flush=True)
    print("scenes / neon seen:",lua('local H=game.HttpService return H:JSONEncode(_G.Scenes).." "..H:JSONEncode(_G.Neon)'))
    if "look" in parts:
        print(srv("look")); m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30); time.sleep(4)
        import json,subprocess
        v=json.loads(T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=60)))["artifacts"]["video"]
        for i,s in enumerate((.6,2.2)): subprocess.run(["ffmpeg","-y","-v","error","-ss",str(s),"-i",v,"-frames:v","1","-q:v","3",f"{R}/tools/claude_runs/fusion_wave3/street_{i}.jpg"])
        print("clear",lua('return tostring(game.ServerScriptService~=nil)')); time.sleep(12)
    print("street after:",lua('task.wait(3) '+LEFT))
    print(lua('local o={} for _,d in workspace.ClientVFX:GetChildren() do if d.Name=="Part" then table.insert(o,string.format("%s %s %s tr %.2f",tostring(d.Size),tostring(d.Position),d.Color:ToHex(),d.Transparency)) end end return table.concat(o,"\\n")'))
con=T(m.tool("get_console_output")); open(R+"/tools/claude_runs/fusion_wave3/console_match_"+"_".join(parts)+".txt","w",encoding="utf8").write(con)
BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[skillshow]")
errs=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403","contentid","meshcontentprovider"))]
print("script errors:",len(errs)); [print("  ERR",l[:260]) for l in errs[:12]]
m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
