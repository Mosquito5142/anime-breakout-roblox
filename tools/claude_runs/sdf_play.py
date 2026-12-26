"""sdf_play.py <tag> <Hero> <keys> [novideo] - solo match vs LV1 with the ball falling towards the player at every cast.
Logs the ball's path, boss damage and when each effect reached the client; records a video and cuts one sheet per skill."""
import os,sys,json,time,subprocess
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
tag,hero,keys=sys.argv[1:4]; video='novideo' not in sys.argv
out=R+"/tools/claude_runs/frames_SkillDeliveryFix_r1"; os.makedirs(out,exist_ok=True)
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(on):
    for _ in range(60):
        if ("Client" in state())==on: return
        time.sleep(.3)
def lua(c,dm="Client",to=90): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to))
if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False)
m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio()
print("hook",lua('''local V=game.ServerScriptService.Server local s=Instance.new("Script") s.Name="SDFTest" s.Source=[=[
local V=game.ServerScriptService.Server local BE=require(V.BreakoutEngine) local new,step=BE.new,BE.Step local engine
local log,dmg,t0,on={}, {}, 0,false
BE.new=function(...) engine=new(...) local cb=engine.callbacks local f=cb.onBossDamaged
 cb.onBossDamaged=function(a,...) if on then table.insert(dmg,{math.floor((os.clock()-t0)*100)/100,a}) end return f(a,...) end return engine end
local pin BE.Step=function(e,dt) if pin and e.running then if e:IsFrozen() then pin=nil else pin.x,pin.z,pin.vx,pin.vz=7,12,4,24 end end step(e,dt) e.hearts=e.maxHearts if on and e.running then local b for _,q in e.balls do if not q.isClone then b=q break end end
 if b then table.insert(log,{os.clock()-t0,b.x,b.z,b.vz,e:IsFrozen() and 1 or 0,b.strike and 1 or 0}) end end end
local f=Instance.new("BindableFunction") f.Name="SDFRun" f.Parent=V
f.OnInvoke=function(w)
 local e=engine if not e then return "no engine" end
 if w=="prep" then -- ball low, falling, off to one side
  local p=game.Players:GetPlayers()[1]
  for i=1,60 do if e:GetPrimaryBall(p) and not e:IsFrozen() then break end task.wait(.1) end
  local b=e:GetPrimaryBall(p) if not b then return "no ball" end
  local n=0 for _,q in e.blocks do if not q.destroyed then n+=1 end end
  if n<14 then for _,x in e.blocks do x.destroyed=true x.part:Destroy() end table.clear(e.blocks) e:SpawnInitialLayout() e:CreateBlock("Normal",b.x,26) end
  b.x,b.z,b.vx,b.vz=7,12,4,24 b.strike=nil pin=b log,dmg,t0,on={}, {}, os.clock(),true
  return "ok hearts "..e.hearts.." blocks "..n
 end
 on=false local o,last={},-1
 for _,q in log do if q[1]-last>=.08 then last=q[1] table.insert(o,q[5]==0 and string.format("%.2f:%s%s(%.0f,%.0f)%s",q[1],q[5]==1 and "F" or "",q[6]==1 and "S" or "",q[2],q[3],q[4]>0 and "v" or "^") or nil) end end
 local tot=0 for _,d in dmg do tot+=d[2] end
 return "PATH "..table.concat(o," ").."\\nBOSS total "..tot.." "..game.HttpService:JSONEncode(dmg)
end]=] s.Parent=game.ServerScriptService task.wait(1) return V:FindFirstChild("SDFRun")~=nil''',"Server"))
srv=lambda w: lua(f'return game.ServerScriptService.Server.SDFRun:Invoke("{w}")',"Server").strip()
print(lua('''if not game:IsLoaded() then game.Loaded:Wait() end
local Re=game.ReplicatedStorage:WaitForChild("Remotes") local F=workspace:WaitForChild("ClientVFX",20) _G.CS={} _G.FXL={}
Re.CutsceneEvent.OnClientEvent:Connect(function(d) table.insert(_G.CS,{d.SkillId,d.Duration,d.HitAt,os.clock()}) end)
Re.VFXEvent.OnClientEvent:Connect(function(k,d) local c=_G.CS[#_G.CS] if c and (k=="Power" or k=="SkillLaunch" or k=="SkillStrike") then table.insert(_G.FXL,string.format("%.2f:%s%s",os.clock()-c[4],k=="Power" and d.Kind or k,d.Launch and "*" or "")) end end)
local r=Re.EquipHero:InvokeServer("'''+hero+'''") task.wait(.4) Re.QuickStartSolo:FireServer(1) task.wait(6) Re.TestEnergy:FireServer(true) task.wait(1) return "equip "..tostring(r and r.Success).." "..tostring(r and r.EquippedHero)'''))
if video: m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30)
t0=time.time(); res={}
for k in keys:
    print("==",hero,k,srv("prep"))
    ago=lua(f'local Re=game.ReplicatedStorage.Remotes local n=#_G.CS _G.FXL={{}} for i=1,40 do Re.TestEnergy:FireServer(true) Re.TriggerUltimate:FireServer("{k}") for _=1,5 do task.wait(.04) if #_G.CS>n then break end end if #_G.CS>n then break end end local x=_G.CS[#_G.CS] return #_G.CS>n and (os.clock()-x[4]).." "..x[2] or "NO"').split()
    if ago[0]=="NO": print(k,"did not start"); continue
    s=time.time()-t0-float(ago[0]); dur=float(ago[1]); res[k]=(s,dur); time.sleep(max(0,dur+(5.6 if k=="R" else 2.2)-float(ago[0])))
    print("cast",dur,srv("stop")); print("FX",lua('return table.concat(_G.FXL," ")').strip()[:900])
print("leftovers",lua('''task.wait(1.5) local o,n={},0 for _,d in workspace.ClientVFX:GetChildren() do o[d.Name]=(o[d.Name] or 0)+1 end for _,d in workspace.ClientVFX:GetDescendants() do if d:IsA("BasePart") and d.Material==Enum.Material.Neon and d.Transparency<1 then n+=1 end end o.neon=n return game.HttpService:JSONEncode(o)''').strip())
vid=None
if video: vid=json.loads(T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=120)))["artifacts"]["video"]
con=T(m.tool("get_console_output")); m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[skillshow]","[mimic]")
errs=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403","contentid","meshcontentprovider"))]
print("script errors:",len(errs)); [print("  ERR",l[:240]) for l in errs[:10]]
if vid:
    json.dump({"video":vid,"marks":res},open(f"{out}/{tag}.json","w"))
    ps=[]
    for k,(s,d) in res.items():
        hit={"Q":1.2,"E":1.3,"R":3.4}[k]; a=max(0,s+hit-.3); L=d-hit+(5.0 if k=="R" else 1.6); n=24; fps=n/L
        ps.append(subprocess.Popen(["ffmpeg","-y","-v","error","-ss",f"{a:.2f}","-i",vid,"-t",f"{L:.2f}","-vf",f"fps={fps:.3f},scale=480:-2,tile=4x6","-frames:v","1","-q:v","3",f"{out}/{tag}_{k}.jpg"]))
    [q.wait() for q in ps]
    print("sheets",tag,list(res))
