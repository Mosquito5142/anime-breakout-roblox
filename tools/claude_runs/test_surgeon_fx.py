# fires his in-play effects (and the shared ones in other heroes' colours) from the server, outside any cutscene
import os,sys,json,time,subprocess
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
sys.path.insert(0,R+r'\tools\studiomcp')
import mcp_helper
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def lua(code,dm): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":code},60))
m.tool("start_stop_play",{"is_start":True},60)
for _ in range(20):
    if "Client" in T(m.tool("get_studio_state",timeout=30)): break
    time.sleep(1)
time.sleep(1.5)
print(lua('local R=game.ReplicatedStorage.Remotes local e=R.EquipHero:InvokeServer("SpottedSurgeon") R.QuickStartSolo:FireServer(1) return tostring(e and e.Success)',"Client")); time.sleep(3)
m.tool("video_capture",{"datamodel_type":"Client","is_start":True},30)
print(lua('''local E=require(game.ReplicatedStorage.Shared.Remotes).VFXEvent local V=Vector3.new local h=Color3.fromHex
local function f(k,p,c,d) d.Kind=k d.Position=p d.Color=h(c) E:FireAllClients("Power",d) end
f("warp",V(12,2,18),"8FD3FF",{To=V(-10,2,-8)}) task.wait(.7)
f("piercezone",V(0,2,0),"A6DCFF",{Radius=16,Duration=2}) task.wait(.7)
f("cut",V(-30,2,4),"6FC4FF",{To=V(30,2,-10),Width=6}) task.wait(.7)
f("piercezone",V(0,2,0),"6FC4FF",{Radius=36,Duration=.8}) task.wait(1)
f("cut",V(-28,2,20),"C4202A",{To=V(28,2,-20),Width=10}) f("warp",V(8,2,18),"BFEFFF",{To=V(-8,2,8)}) task.wait(1.6) return "fired"''',"Server"))
print("ZoneFX left:",lua('local n,neon=0,0 for _,d in workspace.ClientVFX:GetDescendants() do if d.Name=="ZoneFX" then n+=1 end end return n',"Client"))
print(lua('''local r=nil for _,d in workspace.ClientVFX:GetChildren() do if d.Name=="OrbHero" and d:FindFirstChild("Gear") then r=d end end local o={}
if r then local b,e=r.Body,r.EyesOpen o[1]="face ahead of body: "..tostring(b.CFrame:PointToObjectSpace(e.Position)) end return table.concat(o)''',"Client"))
v=json.loads(T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},90)))["artifacts"]["video"]
con=T(m.tool("get_console_output",timeout=30)); print(con[-1200:])
m.tool("start_stop_play",{"is_start":False},60); m.close()
subprocess.run(["ffmpeg","-y","-v","error","-i",v,"-t","6","-vf","fps=5,scale=480:-2,tile=6x5","-frames:v","1","-q:v","3",os.path.join(R,"tools","claude_runs","frames_SpottedSurgeon_r1","powerfx.jpg")])
