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
  local function street() for _,x in FS.Standing(e) do x.destroyed=true x.part:Destroy() end table.clear(e.blocks) e:SpawnInitialLayout() e:CreateBlock("Armored",0,-4) e:CreateBlock("Armored",e:GetPrimaryBall(p) and e:GetPrimaryBall(p).x or 0,4) end
  local function kinds() local n,arm=0,0 for _,x in FS.Standing(e) do n+=1 local c=G.BlockTypes[x.typeId] if (c and c.Kind or x.typeId)=="Armored" then arm+=1 end end return n,arm end
  local function ballIn() for i=1,100 do if e:GetPrimaryBall(p) and not e:IsFrozen() then return end e.hearts=e.maxHearts task.wait(.1) end end
  -- the special alone, on a full street
  for _,pair in F.Pairs do
   ballIn() FS.Clear(e) street() local n,arm=kinds() FS.Apply(e,pair,who,1) local n2,arm2=kinds()
   table.insert(out,string.format("     %s special: blocks %d->%d armored %d->%d",pair.Id,n,n2,arm,arm2))
   if pair.Id=="NineSwordFist" or pair.Id=="DomainClash" then ck("breaks armored",arm2<arm and n2>0) end
   if pair.Id=="DomainClash" then local hp=0 for _,x in FS.Standing(e) do hp+=x.hp end FS.Step(e,e.clock:Now()+1.01,0) local h2=0 for _,x in FS.Standing(e) do h2+=x.hp end ck("field ticks: hp "..hp.."->"..h2,h2<hp) end
  end
  -- the whole route: freeze, scene, damage, special
  local pick,want=F.Pick,nil F.Pick=function(ids) return want and pick(want) or pick(ids) end
  local sum=0 local dmg=e.callbacks.onBossDamaged e.callbacks.onBossDamaged=function(a,...) sum+=a end
  for _,ids in {{"RubberCaptain","TriplePirate",820},{"FoxRascal","CrimsonAvenger",800},{"BlindfoldMage","CurseTyrant",880},{"GreenHeir","GoldenChampion",780},{"RubberCaptain","FoxRascal",600}} do
   ballIn() FS.Clear(e) street() want={ids[1],ids[2]} sum=0 e.fusion:Play({p,p},1) local froze=e:IsFrozen() want=nil local at4
   for i=1,100 do task.wait(.05) if sum>=500 and not at4 then at4=sum break end end task.wait(.05)
   ck(ids[1].."+"..ids[2].." boss "..tostring(at4),froze and at4==ids[3] and (F.PairOf(ids[1],ids[2])~=nil)==(e.fusionState~=nil and next(e.fusionState.phaseUsed)~=nil))
   task.wait(1)
  end
  F.Pick=pick e.callbacks.onBossDamaged=dmg FS.Clear(e)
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
con=T(m.tool("get_console_output")); open(R+"/tools/claude_runs/fusion_wave1/console_match_full.txt","w",encoding="utf8").write(con)
BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[skillshow]")
errs=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403","contentid","meshcontentprovider"))]
print("script errors:",len(errs)); [print("  ERR",l[:260]) for l in errs[:12]]
m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
