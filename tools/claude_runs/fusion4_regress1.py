"""fusion_match.py - Play: starts a solo match, plays Solo F, then lands every Wave 1 fusion on the live engine and checks its special."""
import os,sys,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(on):
    for _ in range(60):
        if ("Client" in state())==on: return
        time.sleep(.3)
def lua(c,dm="Client",to=90): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to))
if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False)
m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio()
# runs with the game's own scripts, so it gets the modules the match uses
print("hook",lua('''local V=game.ServerScriptService.Server local s=Instance.new("Script") s.Name="FusionTest" s.Source=[=[
local V=game.ServerScriptService.Server
local BE=require(V.BreakoutEngine) local new=BE.new
local FS=require(V.FusionSpecials) local TF=require(V.TeamFusion) local F=require(game.ReplicatedStorage.Shared.Fusion) local G=require(game.ReplicatedStorage.Shared.GameConfig)
local engine
BE.new=function(...) engine=new(...) return engine end
local b=Instance.new("BindableFunction") b.Name="FusionTestRun" b.Parent=V
b.OnInvoke=function(what)
 local e=engine if not e then return "no engine" end
 local out={} local function ck(n,c) table.insert(out,(c and "ok   " or "FAIL ")..n) end
 local function near(a,x) return math.abs(a-x)<1e-3 end
 local p=game.Players:GetPlayers()[1] local st=e.playerStates[p]
 if what=="state" then return string.format("running=%s frozen=%s gauge=%s balls=%d blocks=%d",tostring(e.running),tostring(e:IsFrozen()),tostring(e.teamGauge),#e.balls,#FS.Standing(e)) end
 local who={p,p}
 local hits=0 local cb=e.callbacks local real=cb.onBossDamaged
 local ok,err=pcall(function()
  local function slot(g,k) return e.fusionState and e.fusionState[g][k] end
  local function fresh() FS.Clear(e) if st.energy>50 then st.energy=20 end end
  for _,pair in table.move(F.Pairs,1,4,1,{}) do
   fresh() local P=pair.Special.Params local now=e.clock:Now()
   local before=#FS.Standing(e) local en=st.energy
   local move=F.Pick({pair.A,pair.B})
   local r=TF.Land(e.fusion,move,who,0)
   ck(pair.Id.." Land returns running, blocks "..before.."->"..#FS.Standing(e),r==true)
   if pair.Id=="NineSwordFist" then
    local s=slot("bossDebuffs","Vuln") ck("vuln .15 / 6 s",s and near(s.value,.15) and near(s.untilT-now,6)) ck("ball mult 1.15, skill 1",near(FS.GetBossDamageMult(e,false),1.15) and FS.GetBossDamageMult(e,true)==1)
    FS.Clear(e) FS.Apply(e,pair,who,1) FS.Apply(e,pair,who,1) FS.Clear(e)
    e.fusionState=nil FS.Apply(e,pair,who,1) local a=slot("bossDebuffs","Vuln").value e.fusionState.bossDebuffs={} FS.Apply(e,pair,who,1) local b2=slot("bossDebuffs","Vuln")
    e.fusionState.bossDebuffs={} FS.OnBossPhaseChange(e) FS.Apply(e,pair,who,1) local c=slot("bossDebuffs","Vuln").value
    ck("anti-abuse 1st "..a.." 2nd "..b2.value.." after phase "..c,near(a,.15) and near(b2.value,.075) and near(b2.untilT-e.clock:Now(),3) and near(c,.15))
    fresh() FS.Apply(e,pair,who,.5) ck("team scale .5",near(slot("bossDebuffs","Vuln").value,.075))
   elseif pair.Id=="FoxSpiritArrow" then
    local z=e.fusionState.zones[1] ck("lane w5 8 s",z and z.kind=="Lane" and z.size==5 and near(z.untilT-now,8)) ck("energy +15 or more: "..en.."->"..st.energy,st.energy>=en+15)
    local far=z.x>0 and z.x-15 or z.x+15
    ck("+1 inside, 0 outside",FS.GetBallDamageBonus(e,{x=z.x,z=0,halfW=1})==1 and FS.GetBallDamageBonus(e,{x=far,z=0,halfW=1})==0)
   elseif pair.Id=="DomainClash" then
    local z=e.fusionState.zones[1] ck("field r18 6 s",z and z.kind=="Field" and z.size==18 and near(z.untilT-now,6)) ck("cadence 1.333",near(FS.GetBossCadenceMult(e),4/3))
    local arm=0 for _,x in FS.Standing(e) do local c=G.BlockTypes[x.typeId] if (c and c.Kind or x.typeId)=="Armored" and (x.x-z.x)^2+(x.z-z.z)^2<=18^2 then arm+=1 end end ck("no armored left inside",arm==0)
   else
    ck("size 1.3 dmg 1.2",near(FS.GetTeamBallSizeMult(e),1.3) and near(FS.GetTeamBallDmgMult(e),1.2)) ck("cap 1.6 total with 1.5 boost",near(FS.GetTeamBallDmgMult(e,1.5)*1.5,1.6))
    FS.Step(e,now,0) local ball=e:GetPrimaryBall(p) ck("ball grew "..tostring(ball and ball.fusionSize),ball and near(ball.radius/ball.plainRadius,1.3))
    FS.Clear(e) ck("ball back",ball and near(ball.radius,ball.plainRadius))
   end
   task.wait(1.2)
  end
  FS.Clear(e) ck("state cleared",e.fusionState==nil)
  -- they run out by themselves
  FS.Apply(e,F.Pairs[3],who,1) task.wait(8) ck("field ends by itself (running "..tostring(e.running)..")",not e.running or #e.fusionState.zones==0 and FS.GetBossCadenceMult(e)==1)
 end)
 ck("no error "..tostring(err or ""),ok) return table.concat(out,"\\n")
end
]=] s.Parent=game.ServerScriptService task.wait(1) return V:FindFirstChild("FusionTestRun")~=nil''',"Server"))
srv=lambda w: lua(f'return game.ServerScriptService.Server.FusionTestRun:Invoke("{w}")',"Server")
print(lua('''local Re=game.ReplicatedStorage:WaitForChild("Remotes") _G.CS={} Re.CutsceneEvent.OnClientEvent:Connect(function(d) table.insert(_G.CS,{d.SkillId,d.Duration,d.Fusion and d.Fusion.Tier}) end)
Re.QuickStartSolo:FireServer(1) task.wait(7) Re.TestEnergy:FireServer(true) task.wait(.3) return "started"'''))
print(srv("state"))
print("solo F",lua('''local Re=game.ReplicatedStorage.Remotes local hp={} local n=#_G.CS for i=1,40 do Re.TestEnergy:FireServer(true) task.wait(.1) Re.TriggerTeamSync:FireServer() task.wait(.2) if #_G.CS>n then break end end task.wait(3.6) return game.HttpService:JSONEncode(_G.CS)'''))
print(srv("state")); lua('task.wait(1)')
print(srv("run")); print(srv("state"))
print("leftover FusionFX after 2 s:",lua('task.wait(2) local n=0 for _,d in workspace:GetDescendants() do if d.Name=="FusionFX" then n+=1 end end return n'))
con=T(m.tool("get_console_output")); open(R+"/tools/claude_runs/fusion_wave4/console_regress1.txt","w",encoding="utf8").write(con)
BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[skillshow]")
errs=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403"))]
print("script errors:",len(errs)); [print("  ERR",l[:260]) for l in errs[:12]]
m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
