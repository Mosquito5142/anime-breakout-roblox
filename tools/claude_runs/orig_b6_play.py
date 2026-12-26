"""orig_b6_play.py <suffix> <Hero> ... - plays Q, E and R of each hero, counts console errors, samples the R camera, saves frames.
Heroes come from TEST_MODE (memory only); DataStore access is off in this Studio."""
import os,sys,json,time,subprocess
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
suf=sys.argv[1]; heroes=sys.argv[2:]; out=R+"/tools/claude_runs/originality_batch6/play_"+suf; os.makedirs(out,exist_ok=True)
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(word,on=True):
    for _ in range(40):
        if (word in state())==on: return
        time.sleep(.4)
def lua(c,to=60): return T(m.tool("execute_luau",{"datamodel_type":"Client","code":c},timeout=to))
BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield")
for H in heroes:
    t00=time.time()
    if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=40); wait("Client",False); time.sleep(1)
    m.tool("start_stop_play",{"is_start":True},timeout=60); wait("Client"); time.sleep(3); wake_studio()
    eq=lua(f'''local Re=game.ReplicatedStorage:WaitForChild("Remotes")
_G.CS={{}} _G.Track={{}}
Re.CutsceneEvent.OnClientEvent:Connect(function(d) local t0=os.clock() table.insert(_G.CS,{{d.SkillId or d.Skill or d.Id or "?",d.Duration,d.HitAt,t0}})
 if #_G.CS==3 then task.spawn(function() local n=0 while os.clock()-t0<(d.Duration or 5)+0.3 do
  local t=os.clock()-t0 if t>=n*0.25 then local c=workspace.CurrentCamera table.insert(_G.Track,{{math.round(t*100)/100,math.round(c.CFrame.X*10)/10,math.round(c.CFrame.Y*10)/10,math.round(c.CFrame.Z*10)/10,math.round(c.FieldOfView)}}) n+=1 end task.wait() end end) end end)
local r=Re.EquipHero:InvokeServer("{H}") task.wait(.4) Re.QuickStartSolo:FireServer(1) task.wait(1.5) Re.TestEnergy:FireServer(true) return tostring(r and r.Success)..":"..tostring(r and r.EquippedHero)''')
    time.sleep(2.5); m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30); t0=time.time(); marks={}
    for i,(k,w) in enumerate((("Q",2.8),("E",3.0),("R",6.4))):
        lua(f'local n=#_G.CS for i=1,16 do game.ReplicatedStorage.Remotes.TriggerUltimate:FireServer("{k}") task.wait(.25) if #_G.CS>n then break end end return #_G.CS')
        marks[k]=time.time()-t0; time.sleep(w)
    v=T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=90))
    info=lua('return game.HttpService:JSONEncode({cs=_G.CS,track=_G.Track})')
    con=T(m.tool("get_console_output")); errs=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403"))]
    m.tool("start_stop_play",{"is_start":False},timeout=40)
    try: vid=json.loads(v)["artifacts"]["video"]
    except Exception: vid=None; print("no video",v[:200])
    json.dump({"equip":eq,"marks":marks,"info":info,"errors":errs,"video":vid},open(f"{out}/{H}.json","w"))
    ps=[]
    if vid:
        for n,t in [("Q",marks["Q"]+.9),("E",marks["E"]+.9)]+[("R%d"%i,marks["R"]+.2+i*.75) for i in range(7)]:
            ps.append(subprocess.Popen(["ffmpeg","-y","-v","error","-ss",f"{t:.2f}","-i",vid,"-frames:v","1","-vf","scale='min(1280,iw)':-2","-q:v","3",f"{out}/{H}_{n}.jpg"]))
        [p.wait() for p in ps]
    print(f"{H} equip={eq} errors={len(errs)} cutscenes={info[:260]} took={time.time()-t00:.0f}s",flush=True)
    for l in errs[:6]: print("  ERR",l[:220],flush=True)
m.close()
