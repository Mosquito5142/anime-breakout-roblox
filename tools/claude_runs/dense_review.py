# usage: dense_review.py Hero tag [skills=QER] -> playtest and one contact sheet per skill, a frame every STEP seconds
import os,sys,json,time,subprocess
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
sys.path.insert(0,R+r'\tools\studiomcp')
import mcp_helper
HERO,TAG=sys.argv[1],sys.argv[2]; SK=sys.argv[3] if len(sys.argv)>3 else "QER"
OUT=os.path.join(R,"tools","claude_runs",f"frames_{HERO}_{TAG}"); os.makedirs(OUT,exist_ok=True)
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def lua(code,dm="Client",t=60): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":code},t))
print(T(m.tool("start_stop_play",{"is_start":True},60))[:100])
for _ in range(20):
    if "Client" in T(m.tool("get_studio_state",timeout=30)): break
    time.sleep(1)
time.sleep(1.5)
print(lua(f'''local R=game.ReplicatedStorage:WaitForChild("Remotes")
local e=R:WaitForChild("EquipHero"):InvokeServer("{HERO}") task.wait(.4)
R:WaitForChild("QuickStartSolo"):FireServer(1) task.wait(1.5) R:WaitForChild("TestEnergy"):FireServer(true)
return tostring(e and e.Success).." "..tostring(e and e.EquippedHero).." "..tostring(e and e.Message)'''))
time.sleep(2)
COUNT='''local t={} for _,d in workspace.ClientVFX:GetChildren() do t[d.Name]=(t[d.Name] or 0)+1 end local o={} for k,v in t do table.insert(o,k.."="..v) end table.sort(o) local n=0 for _,d in workspace.ClientVFX:GetDescendants() do if d:IsA("BasePart") then n+=1 end end return "parts="..n.." "..table.concat(o," ")'''
print("BEFORE",lua(COUNT))
jobs=[]
DUR={"Q":1.6,"E":1.8,"R":4.8}
for k in SK:
    m.tool("video_capture",{"datamodel_type":"Client","is_start":True},30); t0=time.time()
    lua(f'''game.ReplicatedStorage.Remotes.TriggerUltimate:FireServer("{k}") local a=os.clock() repeat task.wait() until workspace.ClientVFX:FindFirstChild("Ribbon") or os.clock()-a>3 return tostring(os.clock()-a)''')
    start=time.time()-t0
    time.sleep(DUR[k]+0.6)
    v=T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},90)); 
    vid=json.loads(v)["artifacts"]["video"]
    time.sleep(0.5)
    print(k,"start≈%.2f"%start,"AFTER",lua(COUNT))
    n=16 if k!="R" else 30; step=(DUR[k]+0.5)/n
    fs=max(0,start-0.1)
    jobs.append(subprocess.Popen(["ffmpeg","-y","-ss",f"{fs:.2f}","-i",vid,"-t",f"{DUR[k]+0.5:.2f}","-vf",f"fps={1/step:.3f},scale=480:-2,tile={'4x4' if k!='R' else '5x6'}","-frames:v","1","-q:v","3",os.path.join(OUT,f"{k}.jpg")],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL))
    jobs.append(subprocess.Popen(["ffmpeg","-y","-i",vid,"-c","copy",os.path.join(OUT,f"{k}.mp4")],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL))
time.sleep(5 if "E" in SK else 1)
for _ in range(4): print("END",lua(COUNT)); time.sleep(1.2)
con=T(m.tool("get_console_output",timeout=30))
bad=[l for l in con.splitlines() if any(x in l.lower() for x in("error","skillshow","stack","attempt","invalid","infinite yield","warn"))]
print("CONSOLE",len(con.splitlines()),"suspicious",len(bad)); print("\n".join(bad[:25]))
m.tool("start_stop_play",{"is_start":False},60); m.close()
for j in jobs: j.wait()
