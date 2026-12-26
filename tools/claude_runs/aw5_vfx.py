"""aw5_vfx.py <hero> <key> [levels=0,3,6] [fps=10] : one skill on the practice street at several awakening levels, one Play session.
Frames: awakening_wave4/film/v_<hero>_<key>_A<l>_NNN.jpg and a sheet for each level; counts parts and Neon among them."""
import os,sys,time,json,subprocess
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
jobs=[a.split(":") for a in sys.argv[1].split(",")]; levels=[int(x) for x in (sys.argv[2] if len(sys.argv)>2 else "0,3,6").split(",")]; fps=int(sys.argv[3]) if len(sys.argv)>3 else 10
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(on):
    for _ in range(60):
        if ("Client" in state())==on: return
        time.sleep(.3)
def lua(c,dm="Client",to=60): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to)).strip()
if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False)
m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio()
lua('if not game:IsLoaded() then game.Loaded:Wait() end game.Players.LocalPlayer.PlayerGui:WaitForChild("LobbyShow",20) task.wait(3)')
SRC='''local C=game.Players.LocalPlayer.PlayerScripts.Client local L=require(C.LobbyShow) local AF=require(C.AwakeningFX)
local f=Instance.new("BindableFunction") f.Name="AwVfx" f.Parent=game.ReplicatedStorage local gui=game.Players.LocalPlayer.PlayerGui.LobbyShow
_G_AW={n=0,neon=0} game:GetService("RunService").Heartbeat:Connect(function() local n=0 for _,q in workspace.ClientVFX:GetDescendants() do if q:IsA("BasePart") and q:GetAttribute("AwakenFX") then n+=1 if q.Material==Enum.Material.Neon then _G_AW.neon+=1 end end end _G_AW.n=math.max(_G_AW.n,n) end)
f.OnInvoke=function(op,h,l,k) if op=="cast" then _G_AW.n=0 while not L.Profile do task.wait(.1) end L.Profile.Awaken[h]=l>0 and l or nil L.PreviewSkill(h,k,function() L.Abort() end)
 local b repeat task.wait() b=gui:FindFirstChild("PreviewBar",true) until b b.Visible=false local S=require(C.SkillShow) repeat task.wait() until S.Active return true else local r=_G_AW.n..","..tostring(_G_AW.neon) for _,d in gui:GetDescendants() do if d.Name=="Curtain" then end end L.Abort() task.wait(.6) return r end end'''
lua('local s=Instance.new("LocalScript") s.Source=[=['+SRC+']=] s.Parent=game.Players.LocalPlayer.PlayerScripts task.wait(.5)')
out=R+"/tools/claude_runs/awakening_wave4/film/"; os.makedirs(out,exist_ok=True); procs=[]
call=lambda a: lua(f'return game.ReplicatedStorage.AwVfx:Invoke({a})')
for h,k in jobs:
    secs=float(lua(f'return require(game.ReplicatedStorage.Shared.GameConfig).HeroById["{h}"].Skills["{k}"].CastTime'))+1.6
    for l in levels:
        n=f"v_{h}_{k}_A{l}"; ok=True; wake_studio()
        call(f'"cast","{h}",{l},"{k}"'); m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30); time.sleep(secs)
        v=json.loads(T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=60)))["artifacts"]["video"]
        print(n,ok,"parts,neon",call('"close"'),flush=True)
        for x in os.listdir(out):
            if x.startswith(n+"_"): os.remove(out+x)
        procs.append(subprocess.Popen(f'ffmpeg -y -v error -i "{v}" -vf "fps={fps},scale=\'min(1280,iw)\':-2" -q:v 3 "{out}{n}_%03d.jpg" && ffmpeg -y -v error -i "{out}{n}_%03d.jpg" -vf "scale=320:-2,tile=6x12" -frames:v 1 "{out}{n}-sheet.jpg"',shell=True))
[p.wait() for p in procs]
for h,k in jobs: # Studio draws nothing while another window is in front
    for l in levels:
        z=[os.path.getsize(out+x) for x in os.listdir(out) if x.startswith(f"v_{h}_{k}_A{l}_")]
        if sum(z)/max(1,len(z))<45000: print("BLANK FILM",h,k,l,sum(z)//max(1,len(z)))
con=T(m.tool("get_console_output")); BAD=("error","exception","attempt to","invalid argument","[skillshow]")
E=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("asset content","403","contentid","meshcontentprovider"))]
print("script errors",len(E)); [print("  ",l[:260]) for l in E[:8]]
m.tool("start_stop_play",{"is_start":False},timeout=40); m.close()
