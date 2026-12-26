"""fusion2_match.py [unit] [specials] [hearth] [routes] [control] - runs only the named parts, all without a name. Play: unit tests of the pairs, then every Wave 2 special and its whole route on a live solo match."""
import os,sys,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
parts=sys.argv[1:] or ['unit','specials','hearth','routes','control']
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
 local want={820,800,880,780,840,840,800,780,800}
 ck("nine pairs",#F.Pairs==9 and F.WAVE==2)
 for i,p in F.Pairs do
  local a,b2=F.Pick({p.A,p.B}),F.Pick({p.B,p.A})
  ck(p.Id.." both ways "..a.Hits[1].Boss,F.PairOf(p.A,p.B)==p and F.PairOf(p.B,p.A)==p and a.Hits[1].Boss==want[i] and b2.Hits[1].Boss==want[i] and a.Id==p.Scene and G.HeroById[p.A] and G.HeroById[p.B] and a.PairScale==1)
 end
 ck("same hero none, stranger duo 600",F.PairOf("CrimsonCaptain","CrimsonCaptain")==nil and F.Pick({"SnowMaiden","FlameChef"}).Hits[1].Boss==600)
 ck("captain 3 partners",#F.PartnersOf("CrimsonCaptain")==3)
 local t=F.Pick({"CrimsonCaptain","SpottedSurgeon","TriplePirate"}) ck("three: best pair, half",t.Pair and t.Pair.Bonus==100 and t.PairScale==.5)
 F.WAVE=1 ck("wave gate",F.PairOf("FlameChef","BlazingBrother")==nil) F.WAVE=2
end
local function live(part)
 local e=engine if not e then ck("engine",false) return end
 local p=game.Players:GetPlayers()[1] local who={p,p}
 local P={} for _,x in F.Pairs do P[x.Id]=x end
 local sum,last=0,0 local dmg=e.callbacks.onBossDamaged e.callbacks.onBossDamaged=function(a) sum+=a last=a end
 local ai=e.bossAI
 local function kind(x) local c=G.BlockTypes[x.typeId] return c and c.Kind or x.typeId end
 local function slot(k) return e.fusionState and e.fusionState.bossDebuffs[k] end
 local function street() for _,x in FS.Standing(e) do x.destroyed=true x.part:Destroy() end table.clear(e.blocks) table.clear(e.powers) e:SpawnInitialLayout() end
 local function ballIn() e.hearts=e.maxHearts or e.hearts for i=1,150 do if e:GetPrimaryBall(p) and not e:IsFrozen() then return e:GetPrimaryBall(p) end task.wait(.1) end end
 local function fresh() ballIn() FS.Clear(e) street() sum=0 return ballIn() end
 local function one(k) for _,x in FS.Standing(e) do if kind(x)==k then return x end end end
 if part=="specials" then
 -- 5
 fresh() local now=e.clock:Now() FS.Apply(e,P.GoldenPressure,who,1)
 local all=true for _,x in FS.Standing(e) do all=all and near(x.crackedUntil-now,8) and x.part:GetAttribute("PowerTint")~=nil end
 ck("5 every block cracked 8 s",all) local n,a=one("Normal"),one("Armored")
 ck("5 ball +1, skills +0",FS.GetBallDamageBonus(e,n)==1 and FS.GetBossDamageMult(e,true)==1)
 e:DamageBlock(a,1,p,false) ck("5 armour gone with the first hit, hp "..a.hp,a.hp==1 and not a.destroyed) e:DamageBlock(a,1,p,false) ck("5 then it breaks",a.destroyed)
 ck("5 boss waits",FS.GetBossCadenceMult(e)==math.huge)
 local t0,at=ai.nextAttackTimer,e.clock:Now() while e.clock:Now()-at<1.2 do task.wait() end local t1=ai.nextAttackTimer
 while e.clock:Now()-at<2.2 do task.wait() end local t2=ai.nextAttackTimer
 ck(string.format("5 stagger: timer %.2f, after 1.2 s %.2f, after 2.2 s %.2f",t0,t1,t2),near(t0,t1,.001) and t2~=t1)
 for i=1,2 do e.fusionState.bossDebuffs={} FS.Apply(e,P.GoldenPressure,who,1) end ck("5 again in the phase: half stagger",near(slot("Stagger").untilT-e.clock:Now(),.75,.01))
 FS.OnBossPhaseChange(e) e.fusionState.bossDebuffs={} FS.Apply(e,P.GoldenPressure,who,1) ck("5 full after the phase",near(slot("Stagger").untilT-e.clock:Now(),1.5,.01))
 FS.Clear(e) local clean=true for _,x in FS.Standing(e) do clean=clean and x.crackedUntil==nil and x.part:GetAttribute("PowerTint")==nil end ck("5 cleared",clean)
 -- 6
 fresh() now=e.clock:Now() FS.Apply(e,P.TwinCaptains,who,1) a=one("Armored") ck("6 8 s",near(e.powers._conquerorUntil-now,8)) e:DamageBlock(a,1,p,false) ck("6 armour in one hit",a.destroyed)
 local block=e:CreateBlock("Stall",0,8) e:DamageBlock(block,1,p,false) ck("6 x2: 3 -> "..block.hp,block.hp==1)
 e.powers._conquerorUntil=e.clock:Now() task.wait(.2) n=one("Normal") ck("6 colour goes",n.part:GetAttribute("PowerTint")==nil)
 -- 7
 local ball=fresh() local before={} for _,x in FS.Standing(e) do before[x]={x.x,x.z} end local hp=0
 now=e.clock:Now() FS.Apply(e,P.OpRoomBlades,who,1) local down,moved,places=0,0,{} local double=false
 for _,x in FS.Standing(e) do local q=before[x] if q[2]~=x.z or q[1]~=x.x then moved+=1 if x.z>q[2] then down+=1 if kind(x)~="Energy" then hp+=1 end end end local key=math.round(x.x*10)..","..math.round(x.z*10) double=double or places[key]~=nil places[key]=true local c=x.part.Position-e.arenaOrigin if math.abs(c.X-x.x)+math.abs(c.Z-x.z)>.01 then double=true end end
 ck("7 swapped "..moved..", down "..down..", not energy "..hp,moved==12 and down==6 and hp==0) ck("7 nobody shares a place, parts follow",not double)
 ck("7 pierce 5 s",near(ball.fusionPierceUntil-now,5))
 street() ball=ballIn() ball.fusionPierceUntil=e.clock:Now()+5 local left=#FS.Standing(e) ball.x,ball.z,ball.vx,ball.vz=-3.2,3,0,-30 HP.EndStrike(ball) local minz=9 at=e.clock:Now()
 while e.clock:Now()-at<.6 do task.wait() minz=math.min(minz,ball.z) end ck(string.format("7 live ball goes through: z 3 -> %.1f, blocks -%d",minz,left-#FS.Standing(e)),minz<-8 and #FS.Standing(e)<=left-2)
 fresh() before={} for _,x in FS.Standing(e) do before[x]=x.z end FS.Apply(e,P.OpRoomBlades,who,.5) down=0 for _,x in FS.Standing(e) do if x.z>before[x] then down+=1 end end ck("7 half: "..down,down==3)
 end if part=="hearth" then local ball,a,now
 -- 8
 ball=fresh() a=e:CreateBlock("Armored",0,-10) now=e.clock:Now() FS.Apply(e,P.BlueFlameFeast,who,1) local z=e.fusionState.zones[1]
 ck("8 r14 10 s middle",z.size==14 and near(z.untilT-now,10) and z.x==0 and z.z==-10)
 local ah=a.hp FS.Step(e,now+1.01,0) ck("8 burns armour by 1: "..ah.."->"..a.hp,a.hp==ah-1)
 ball.fireBuffUntil,ball.fusionFireUntil=nil,nil ball.x,ball.z=0,-10 local tn=e.clock:Now() FS.Step(e,tn,0) ck("8 ball burns 4 s",near(ball.fireBuffUntil-tn,4,.05) and near(ball.fusionFireUntil-tn,4,.05)) ck("8 its +1",FS.GetBallDamageBonus(e,one("Normal"),ball)==1 and FS.GetBallDamageBonus(e,one("Normal"),{})==0)
 task.wait(1.5)
 end if part=="specials" then local ball,left,now
 -- 9
 ball=fresh() local arm=0 for _,x in FS.Standing(e) do if kind(x)=="Armored" then arm+=1 end end left=#FS.Standing(e) now=e.clock:Now() FS.Apply(e,P.RedDiagnosis,who,1) local arm2=0 for _,x in FS.Standing(e) do if kind(x)=="Armored" then arm2+=1 end end
 ck("9 armour "..arm.."->"..arm2.." of "..left.."->"..#FS.Standing(e),arm-arm2==6 and left-#FS.Standing(e)==6) ck("9 skills 1.2, balls 1",near(FS.GetBossDamageMult(e,true),1.2) and FS.GetBossDamageMult(e,false)==1 and near(slot("SkillVuln").untilT-now,8))
 local function strike() local bl=ballIn() last=0 HP.BeginStrike(e,bl,p,{Id="Test",Power=1},Color3.new(1,1,1)) for i=1,200 do if not bl.strike then break end task.wait() end return last end
 ck("9 a skill's strike 40 -> "..strike(),last==48)
 local sk=G.HeroById.BlindfoldMage.Skills.E local function blast() ballIn() sum=0 HP.Land(e,p,sk,sk.Color,0,-20,ballIn(),0) return sum end local s1=blast() FS.Clear(e) local s0=blast() ck("9 a skill's blast "..s0.." -> "..s1,s0>0 and near(s1/s0,1.2,.01))
 end if part=="routes" then
 -- the whole route: freeze, scene, damage, special
 local pick,want=F.Pick,nil F.Pick=function(ids) return want and pick(want) or pick(ids) end
 for i=5,9 do local q=F.Pairs[i] fresh() want={q.A,q.B} e.fusion:Play({p,p},1) local froze=e:IsFrozen() want=nil local got
  for k=1,130 do task.wait(.05) if sum>=500 then got=sum break end end
  ck("route "..q.Id.." boss "..tostring(got),froze and got==700+q.Bonus and e.fusionState and e.fusionState.phaseUsed[q.Id]) task.wait(2.2) end
 F.Pick=pick end e.callbacks.onBossDamaged=dmg FS.Clear(e) ck("still running",e.running)
end
b.OnInvoke=function(what) out={} local ok,err=xpcall(function() if what=="unit" then unit() else live(what) end end,debug.traceback) ck("no error "..(ok and "" or tostring(err)),ok) return table.concat(out,"\\n") end
'''
print("hook",lua('local s=Instance.new("Script") s.Name="FusionTest" s.Source=[=['+TEST+']=] s.Parent=game.ServerScriptService task.wait(1) return game.ServerScriptService.Server:FindFirstChild("FusionTestRun")~=nil',"Server"))
srv=lambda w: lua(f'return game.ServerScriptService.Server.FusionTestRun:Invoke("{w}")',"Server")
if "unit" in parts: print(srv("unit"))
lua('''local Re=game.ReplicatedStorage:WaitForChild("Remotes") Re.QuickStartSolo:FireServer(1) task.wait(7) return "started"''')
print("on the street before:",lua('local o={} for _,d in workspace.ClientVFX:GetChildren() do o[d.Name]=(o[d.Name] or 0)+1 end return game.HttpService:JSONEncode(o)'))
# Neon the scenes put on the stage while a fusion plays, seen from the client
lua('''_G.Neon={} _G.Scenes={} local Re=game.ReplicatedStorage.Remotes Re.CutsceneEvent.OnClientEvent:Connect(function(d) if not d.Fusion then return end local id=d.SkillId _G.Scenes[id]=(_G.Scenes[id] or 0)+1 local t0=os.clock() while os.clock()-t0<4.9 do task.wait() if os.clock()-t0>.15 then for _,q in workspace.ClientVFX:GetDescendants() do if q:IsA("BasePart") and q.Material==Enum.Material.Neon and q.Transparency<1 and q.Position.Y>-50 then local k=id..":"..q.Name _G.Neon[k]=(_G.Neon[k] or 0)+1 end end end end end)''')
for k in ("specials","hearth","routes"):
    if k in parts: print(srv(k))
if "control" in parts: print("control, solo F has Neon:",lua('local Re=game.ReplicatedStorage.Remotes for i=1,40 do Re.TestEnergy:FireServer(true) task.wait(.1) Re.TriggerTeamSync:FireServer() task.wait(.2) if _G.Scenes.Solo then break end end task.wait(4) local n=0 for k in _G.Neon do if k:find("^Solo") then n+=1 end end return n'))
print("scenes / neon seen:",lua('local H=game.HttpService return H:JSONEncode(_G.Scenes).." "..H:JSONEncode(_G.Neon)'))
print("left after 3 s:",lua('task.wait(3) local o={} for _,d in workspace.ClientVFX:GetChildren() do o[d.Name]=(o[d.Name] or 0)+1 end return game.HttpService:JSONEncode(o)'))
con=T(m.tool("get_console_output")); open(R+"/tools/claude_runs/fusion_wave4/console_regress2.txt","w",encoding="utf8").write(con)
BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[skillshow]")
errs=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403","contentid","meshcontentprovider"))]
print("script errors:",len(errs)); [print("  ERR",l[:260]) for l in errs[:12]]
m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
