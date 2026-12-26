"""orig_b4_test.py <Hero> ... - a fresh play session per hero: Q, E, R with video, console errors, cast/hit times, R camera samples, and the parts made
during R that still exist 9 s after it (control: the same kind of window with no skill). Same json/frames as orig_b4_play.py -> play_after"""
import os,sys,json,time,subprocess
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper; from review_hero_v2_wake import wake_studio
out=R+"/tools/claude_runs/originality_batch4/play_after"; os.makedirs(out,exist_ok=True); m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
state=lambda:T(m.tool("get_studio_state",timeout=30)); lua=lambda c:T(m.tool("execute_luau",{"datamodel_type":"Client","code":c},timeout=60))
BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield")
def errs(): return [l for l in T(m.tool("get_console_output")).splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("datastore","asset content","403"))]
ps=[]
for H in sys.argv[1:]: # a match keeps the hero it started with, so every hero gets a fresh session
    m.tool("start_stop_play",{"is_start":True},timeout=60)
    for _ in range(40):
        if "Client" in state(): break
        time.sleep(.4)
    time.sleep(4); wake_studio()
    lua('''local Re=game.ReplicatedStorage:WaitForChild("Remotes") _G.CS={} _G.Track={}
Re.CutsceneEvent.OnClientEvent:Connect(function(d) local t0=os.clock() table.insert(_G.CS,{d.SkillId or d.Skill or d.Id or "?",d.Duration,d.HitAt,t0})
 if #_G.CS==3 then task.spawn(function() local n=0 while os.clock()-t0<(d.Duration or 5)+0.3 do local t=os.clock()-t0
  if t>=n*0.25 then local c=workspace.CurrentCamera table.insert(_G.Track,{math.round(t*100)/100,math.round(c.CFrame.X*10)/10,math.round(c.CFrame.Y*10)/10,math.round(c.CFrame.Z*10)/10,math.round(c.FieldOfView)}) n+=1 end task.wait() end end) end end)
local FX=require(game.Players.LocalPlayer.PlayerScripts.Client.FX)
_G.Watch=function() local b={} local cs={} for _,w in {FX.Folder,workspace,workspace.CurrentCamera} do cs[#cs+1]=w.ChildAdded:Connect(function(q) b[#b+1]=q end) end return b,cs end
_G.Left=function(b) local n,o={},{} for _,q in b do if q.Parent then n[q.Name]=(n[q.Name] or 0)+1 end end for k,v in n do o[#o+1]=k.." "..v end return #b.." made, left: "..(#o>0 and table.concat(o,", ") or "none") end''')
    eq=lua(f'''local Re=game.ReplicatedStorage.Remotes table.clear(_G.CS) table.clear(_G.Track) local r=Re.EquipHero:InvokeServer("{H}") task.wait(.4) Re.QuickStartSolo:FireServer(1) task.wait(3)
local b,c=_G.Watch() task.wait(1.5) for _,x in c do x:Disconnect() end _G.Idle=b Re.TestEnergy:FireServer(true) return tostring(r and r.Success)..":"..tostring(r and r.EquippedHero)''').strip()
    m.tool("video_capture",{"datamodel_type":"Client","is_start":True},timeout=30); t0=time.time(); marks={}
    for k,w in (("Q",2.8),("E",3.0),("R",6.4)):
        lua(('_G.Made,_G.Conn=_G.Watch() ' if k=="R" else '')+f'local n=#_G.CS for i=1,16 do game.ReplicatedStorage.Remotes.TriggerUltimate:FireServer("{k}") task.wait(.25) if #_G.CS>n then break end end return #_G.CS'); marks[k]=time.time()-t0; time.sleep(w)
    lua('for _,x in _G.Conn do x:Disconnect() end'); v=T(m.tool("video_capture",{"datamodel_type":"Client","is_start":False},timeout=90)); t1=time.time()
    info=lua('return game.HttpService:JSONEncode({cs=_G.CS,track=_G.Track})')
    try: vid=json.loads(v)["artifacts"]["video"]
    except Exception: vid=None; print("no video",v[:200])
    if vid: ps+=[subprocess.Popen(["ffmpeg","-y","-v","error","-ss",f"{t:.2f}","-i",vid,"-frames:v","1","-vf","scale='min(1280,iw)':-2","-q:v","3",f"{out}/{H}_{n}.jpg"]) for n,t in [("Q",marks["Q"]+.9),("E",marks["E"]+.9)]+[("R%d"%i,marks["R"]+.2+i*.75) for i in range(7)]]
    time.sleep(max(0,9-(time.time()-t1))); left=lua('return "R: ".._G.Left(_G.Made).." | no skill: ".._G.Left(_G.Idle)').strip()
    new=[l for l in errs() if "PlayerModule" not in l and "Stack Begin" not in l]; old=json.load(open(f"{out}/../play_before/{H}.json")); same=[c[:3] for c in json.loads(old["info"])["cs"]]==[c[:3] for c in json.loads(info)["cs"]]
    json.dump({"equip":eq,"marks":marks,"info":info,"errors":new,"video":vid,"left":left},open(f"{out}/{H}.json","w")); print(H,eq,"SAME SKILLS AND TIMES" if same else "WRONG SKILLS","new errors",len(new),new[:3],"|",[c[:3] for c in json.loads(info)["cs"]],"|",left,flush=True)
    m.tool("start_stop_play",{"is_start":False},timeout=40)
    while "Client" in state(): time.sleep(.4)
    time.sleep(1)
[p.wait() for p in ps]; m.close()
