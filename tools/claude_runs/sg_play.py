"""sg_play.py <tag> <keys> - plays SpottedSurgeon's skills in a solo match against Yomigura and records them.
Every frame of a scene and of the play after it counts Neon parts; what is left on the stage is logged afterwards."""
import os,sys,json,time,subprocess
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
tag=sys.argv[1]; keys=sys.argv[2]
out=R+"/tools/claude_runs/frames_SpottedSurgeonMythic_r1"; os.makedirs(out,exist_ok=True)
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(on):
    for _ in range(60):
        if ("Client" in state())==on: return
        time.sleep(.3)
def lua(c,dm="Client",to=60): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to)).strip()
if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False)
m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio()
print(lua('''if not game:IsLoaded() then game.Loaded:Wait() end
local Re=game.ReplicatedStorage:WaitForChild("Remotes") local F=workspace:WaitForChild("ClientVFX",20) _G.CS={} _G.Neon={} _G.Spans={}
_G.Left=function() local o={} for _,d in F:GetChildren() do o[d.Name]=(o[d.Name] or 0)+1 end return game.HttpService:JSONEncode(o) end
_G.Look=function() local best="" for _,d in F:GetDescendants() do if d:IsA("BasePart") and d.Material==Enum.Material.Neon and d.Transparency<1 then local t=d while t.Parent~=F do t=t.Parent end local k=t.Name.."#"..d.Color:ToHex() _G.Neon[k]=(_G.Neon[k] or 0)+1 end end end
local RS=game:GetService("RunService")
RS.RenderStepped:Connect(function(dt) local x=_G.CS[#_G.CS] if not x then return end local t=os.clock()-x[4] _G.F=(_G.F or 0)+1
 if t<x[2] then x[5]=(x[5] or 0)+1 x[6]=math.max(x[6] or 0,math.round(dt*1000)) end if _G.F%4==0 then _G.Look() end end)
Re.CutsceneEvent.OnClientEvent:Connect(function(d) _G.D=d table.insert(_G.CS,{d.SkillId,d.Duration,d.HitAt,os.clock()}) end)
local r=Re.EquipHero:InvokeServer("SpottedSurgeon") task.wait(.4) Re.QuickStartSolo:FireServer(1) task.wait(5) Re.TestEnergy:FireServer(true) return "equip "..tostring(r and r.Success).." idle "..(_G.Left())'''))
W={"Q":1.6,"E":1.8,"R":4.8}; res={}
m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30); t0=time.time()
for i,k in enumerate(keys):
    ago=lua(f'local Re=game.ReplicatedStorage.Remotes local n=#_G.CS Re.TestEnergy:FireServer(true) for i=1,60 do Re.TriggerUltimate:FireServer("{k}") for _=1,5 do task.wait(.05) if #_G.CS>n then break end end if #_G.CS>n then break end end local x=_G.CS[#_G.CS] return #_G.CS>n and tostring(os.clock()-x[4]) or "NO"')
    if "NO" in ago: print(k,"did not start",ago); continue
    s=time.time()-t0-float(ago); time.sleep(max(0,W[k]+(9.4 if k=="E" else 6.9 if k=="R" else 1.6)-float(ago)) if "short" not in sys.argv else W[k]+1.2)
    res[f"{k}{i}"]=s; print(k,"starts %.2f"%s,"left after:",lua("return _G.Left()"))
if "fx" in sys.argv:
    s=time.time()-t0; res["X"]=s
    print(lua('''local E=require(game.ReplicatedStorage.Shared.Remotes).VFXEvent local V=Vector3.new local h=Color3.fromHex
local function f(k,p,c,d) d.Kind=k d.Position=p d.Color=h(c) E:FireAllClients("Power",d) end
f("cut",V(-26,2,4),"9F88E6",{To=V(26,2,-24),Width=6}) task.wait(.18) f("cut",V(26,2,4),"9F88E6",{To=V(-26,2,-24),Width=6}) task.wait(.18) f("cut",V(-26,2,-8),"C9BAF5",{To=V(26,2,-8),Width=8})
task.wait(.7) f("warp",V(12,2,30),"B9A6F0",{To=V(4,2,-23)}) task.wait(.7) f("piercezone",V(0,2,-26),"C9BAF5",{Radius=16,Duration=1.2}) task.wait(1.7) return "fx fired"''',"Server"),"left",lua("return _G.Left()"))
v=T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=90))
con=T(m.tool("get_console_output")); BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","[skillshow]")
errs=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403"))]
print("cutscenes",lua("return game.HttpService:JSONEncode(_G.CS)")); print("neon frames",lua("return game.HttpService:JSONEncode(_G.Neon)"))
print("own left",lua('local n={} for _,d in workspace:GetDescendants() do if d.Name:sub(1,4)=="Zone" or d.Name:sub(1,4)=="Swap" then n[#n+1]=d.Name end end return #n.." "..table.concat(n,",").." gui "..tostring(game.Players.LocalPlayer.PlayerGui:FindFirstChild("ZoneCard"))'))
m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
print("script errors:",len(errs)); [print("  ERR",l[:300]) for l in errs[:8]]
vid=json.loads(v)["artifacts"]["video"]; json.dump({"video":vid,"marks":res},open(f"{out}/{tag}.json","w"))
ps=[]
for k,s in res.items():
    if k=="X": continue
    d,fps={"Q":(1.8,11),"E":(2.0,10),"R":(4.9,8)}[k[0]]
    ps.append(subprocess.Popen(["ffmpeg","-y","-v","error","-ss",f"{max(0,s):.2f}","-i",vid,"-t",str(d),"-vf",f"fps={fps},scale=480:-2,tile=4x{-(-int(d*fps)//4)}","-frames:v","1","-q:v","3",f"{out}/{tag}_{k}.jpg"]))
[p.wait() for p in ps]; print("sheets",tag,list(res))
