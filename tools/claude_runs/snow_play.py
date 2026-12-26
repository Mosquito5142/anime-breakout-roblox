"""wind_play.py <tag> <keys> [fx] - plays the given skills of SnowMaiden (memory only) and records them.
Logs what is left in ClientVFX after each scene. 'fx' also fires her in-play effects from the server, outside any cutscene."""
import os,sys,json,time,subprocess
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
tag=sys.argv[1]; keys=sys.argv[2]; fx='fx' in sys.argv[3:]
out=R+"/tools/claude_runs/frames_SnowMaiden_r1"; os.makedirs(out,exist_ok=True)
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(on):
    for _ in range(60):
        if ("Client" in state())==on: return
        time.sleep(.3)
def lua(c,dm="Client",to=60): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to))
if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False)
m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio()
print(lua('''if not game:IsLoaded() then game.Loaded:Wait() end
local Re=game.ReplicatedStorage:WaitForChild("Remotes") local F=workspace:WaitForChild("ClientVFX",20) _G.CS={}
_G.Left=function() local o,neon={},0 for _,d in F:GetDescendants() do if d:IsA("BasePart") then if d.Material==Enum.Material.Neon then neon+=1 end
 local top=d while top.Parent~=F do top=top.Parent end o[top.Name]=(o[top.Name] or 0)+1 end end return game.HttpService:JSONEncode({parts=o,neon=neon}) end
Re.CutsceneEvent.OnClientEvent:Connect(function(d) _G.D=d table.insert(_G.CS,{d.SkillId,d.Duration,d.HitAt,os.clock()}) end)
local r=Re.EquipHero:InvokeServer("SnowMaiden") task.wait(.4) Re.QuickStartSolo:FireServer(1) task.wait(2) Re.TestEnergy:FireServer(true) return "equip "..tostring(r and r.Success).." idle "..(_G.Left())'''))
W={"Q":1.6,"E":1.8,"R":4.6}; res={}
m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30); t0=time.time()
for i,k in enumerate(keys):
    # returns as soon as the scene has begun, with how long ago that was
    ago=lua(f'local Re=game.ReplicatedStorage.Remotes local n=#_G.CS Re.TestEnergy:FireServer(true) for i=1,60 do Re.TriggerUltimate:FireServer("{k}") for _=1,5 do task.wait(.05) if #_G.CS>n then break end end if #_G.CS>n then break end end local x=_G.CS[#_G.CS] return #_G.CS>n and tostring(os.clock()-x[4]) or "NO"')
    if "NO" in ago: print(k,"did not start"); continue
    s=time.time()-t0-float(ago.strip()); time.sleep(max(0,W[k]+.75-float(ago.strip())))
    res[f"{k}{i}"]=s; print(k,"starts %.2f"%s,"left after:",lua("return _G.Left()").strip())
if 'near' in sys.argv[3:]:
    s=time.time()-t0; res["Qnear"]=s
    print("near",lua('''local C=game.Players.LocalPlayer.PlayerScripts.Client local S,O=require(C.SkillShow),require(C.OrbHero)
while S.Active do task.wait() end local d=table.clone(_G.D) d.BallPosition=Vector3.new(6,2,-20) d.Elapsed=0 local r=O.new("SnowMaiden") r.pose.scale=2 local t=os.clock() S.Play(d,r) r:Destroy() return "played "..(os.clock()-t)''').strip())
if fx:
    s=time.time()-t0; res["fx"]=s
    print(lua('''local E=require(game.ReplicatedStorage.Shared.Remotes).VFXEvent local V=Vector3.new local h=Color3.fromHex
local function f(k,p,c,d) d.Kind=k d.Position=p d.Color=h(c) E:FireAllClients("Power",d) end
f("icering",V(4,2,14),"DDF4FF",{Radius=9}) task.wait(1.4) f("icewave",V(-6,2,24),"C4ECFF",{To=V(0,2,-34),Width=4}) task.wait(1.5) f("icefield",V(0,2,0),"EEF9FF",{Radius=36}) task.wait(1.8) return "fx fired"''',"Server")); print("fx left:",lua('local n=0 for _,d in workspace.ClientVFX:GetChildren() do if d.Name:sub(1,4)=="Snow" then n+=1 end end return n'))
time.sleep(1.5); print("settled:",lua("return _G.Left()").strip())
print("own parts left / rig restored:",lua("""local n=0
for _,d in workspace:GetDescendants() do if d.Name:sub(1,4)=="Snow" then n+=1 end end local o={"own="..n}
for _,r in workspace.ClientVFX:GetChildren() do if r.Name=="OrbHero" and r:FindFirstChild("Gear") then for _,k in {"Body","Hair","Gear"} do local q=r:FindFirstChild(k) o[#o+1]=k..":"..(q and q.Transparency or "none") end end end return table.concat(o," ")""").strip())
v=T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=90))
con=T(m.tool("get_console_output")); BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[skillshow]")
errs=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403"))]
print("cutscenes",lua("return game.HttpService:JSONEncode(_G.CS)").strip()); m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
print("script errors:",len(errs)); [print("  ERR",l[:260]) for l in errs[:8]]
vid=json.loads(v)["artifacts"]["video"]; json.dump({"video":vid,"marks":res},open(f"{out}/{tag}.json","w"))
ps=[]
for k,s in res.items():
    d,fps={"Q":(1.7,12),"E":(1.9,9),"R":(4.7,8.5),"f":(5,7)}[k[0]]
    ps.append(subprocess.Popen(["ffmpeg","-y","-v","error","-ss",f"{max(0,s):.2f}","-i",vid,"-t",str(d),"-vf",f"fps={fps},scale=480:-2,tile=4x{-(-int(d*fps)//4)}","-frames:v","1","-q:v","3",f"{out}/{tag}_{k}.jpg"]))
[p.wait() for p in ps]; print("sheets",tag,list(res))
