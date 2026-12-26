"""aw5_close.py : the A6 aura of the eight Wave 4 heroes in play on the practice street, lens close to the ball. ~40 s"""
import os,sys,time,json,base64
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(on):
    for _ in range(60):
        if ("Client" in state())==on: return
        time.sleep(.3)
def lua(c,to=60): return T(m.tool("execute_luau",{"datamodel_type":"Client","code":c},timeout=to)).strip()
if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False)
m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio()
print(lua('''if not game:IsLoaded() then game.Loaded:Wait() end task.wait(3)
local s=Instance.new("LocalScript") s.Source=[=[local C=game.Players.LocalPlayer.PlayerScripts.Client
local O=require(C.OrbHero) local AF=require(C.AwakeningFX) local FX=require(C.FX) local G=require(game.ReplicatedStorage.Shared.GameConfig)
for _,g in game.Players.LocalPlayer.PlayerGui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled=false end end
local o=G.ARENA_ORIGIN local list={}
for i,h in {"CheckeredBlade","SleepyThunder","OrangeFighter","RoyalPrince","AntiMagicBoy","WindProdigy","StarDelinquent","GoldenNightLord"} do local rig=O.new(h) rig.model.Parent=FX.Folder
 local p=Instance.new("Part") p:SetAttribute("Hero",h) p:SetAttribute("Awaken",6) list[i]={rig=rig,p=p,x=(i-4.5)*6.4} end
game:GetService("RunService"):BindToRenderStep("zz",3000,function(dt) local t=os.clock() local cam=workspace.CurrentCamera cam.CameraType=Enum.CameraType.Scriptable cam.FieldOfView=50 cam.CFrame=CFrame.lookAt(o+Vector3.new(0,20,42),o+Vector3.new(0,1.5,14))
 for i,q in list do local at=o+Vector3.new(q.x,0,14+math.sin(t*2+i)*2.5) q.rig:Animate(dt,at,1.35,"") AF.Follow(q.p,at+Vector3.new(0,1.6,0),1.35,true) end end)]=]
s.Parent=game.Players.LocalPlayer.PlayerScripts task.wait(2) return "ok"'''))
import subprocess
m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30); time.sleep(2.2)
v=json.loads(T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=60)))["artifacts"]["video"]
out=R+"/tools/claude_runs/awakening_wave4/"
subprocess.run(["ffmpeg","-y","-v","error","-i",v,"-vf","fps=1,scale='min(1280,iw)':-2,tile=1x2","-frames:v","1","-q:v","2",out+"signs_in_play.jpg"])
print([l[:200] for l in T(m.tool("get_console_output")).splitlines() if "attempt" in l or "error" in l.lower()][:5])
m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
