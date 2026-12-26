"""sec2_dash.py : LV3 with the real client and real keys: the server has to follow every honest dash."""
import os,sys,time,json
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of; H=R+'/tools/claude_runs/'; fails=0; t00=time.time()
def state(): return T(m.tool("get_studio_state",timeout=30))
def wait(on):
    for _ in range(80):
        if ("Client" in state())==on: return
        time.sleep(.25)
def lua(c,dm="Client",to=120): return T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to)).strip()
def srv(w,v="nil"): return json.loads(lua(f'return game.HttpService:JSONEncode(game.ServerScriptService.Server.SecLive:Invoke("{w}",{v}))',"Server"))
def ck(n,c,why=""):
    global fails; fails+=not c; print(("ok   " if c else "FAIL ")+n+("" if c else f"  <- {why}"),flush=True)
if "Client" in state(): m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False)
m.tool("start_stop_play",{"is_start":True},timeout=60); wait(True); wake_studio()
add=lambda n,f: lua(f'local s=Instance.new("Script") s.Name="{n}" s.Source=[=====['+open(H+f,encoding='utf-8').read()+']=====] s.Parent=game.ServerScriptService return game.ServerScriptService.Server:WaitForChild("%s",8)~=nil'%n,"Server")
for n,f in (("SecLive","sec2_live.luau"),):
    src=open(H+f,encoding="utf-8").read(); print(n,lua('local f,e=loadstring([=====['+src+']=====]) return f and "compiles" or e',"Edit"),add(n,f))
try:
    P='local X=game.ReplicatedStorage.Remotes '
    lua(P+'X.RollHero:InvokeServer("Standard",1) task.wait(.5) X.QuickStartSolo:FireServer(3) task.wait(7.5)'); s=srv("state"); ck("LV3 raid runs, shield speed %.1f"%s["speed"],s["running"],s)
    both='local mine local G=require(game.ReplicatedStorage.Shared.GameConfig) for _,q in workspace.World.Arena.Effects:GetChildren() do if q.Name:find("EnergyPaddle_") then mine=q end end return tostring(mine.Position.X-G.ARENA_ORIGIN.X)'
    D=lambda k:{"action":"keyDown","key_code":k}; U=lambda k:{"action":"keyUp","key_code":k}; W=lambda n:{"action":"wait","wait_time_ms":n}
    def keys(a): T(m.tool("user_keyboard_input",{"datamodel_type":"Client","actions":a},timeout=30)); time.sleep(.45)
    keys([D("A"),W(1600),U("A")])
    for name,a in (("dash while running right",[D("D"),W(150),D("Space"),W(60),U("Space"),W(350),U("D")]),("run left",[D("A"),W(1200),U("A")]),("standing dash",[D("Space"),W(60),U("Space"),W(500)]),("dash left and right again",[D("D"),W(900),D("Space"),W(60),U("Space"),W(150),U("D"),D("A"),W(400),U("A")])):
        time.sleep(1.3); keys(a); c,v=float(lua(both)),srv("state")["x"]; ck(f"{name}: client {c:.1f} = server {v:.1f}",abs(c-v)<1,(c,v))
finally:
    con=T(m.tool("get_console_output")); BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","exhausted","[matchclock]","expected","serverscriptservice","could not start")
    E=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("asset content","403","contentid","meshcontentprovider"))]
    own=[l for l in E if " 9100" in l and ("store is down" in l or "RollHero failed" in l)]; E=[l for l in E if l not in own]; print("provoked by the tests on purpose",len(own))
    fails+=len(E); print("console errors",len(E)); [print("  ERR",l[:260]) for l in E[:14]]
    print("warnings from the game:",[l[:170] for l in con.splitlines() if "[PlayerDataManager]" in l or "[MatchManager]" in l][:8])
    m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False); m.close(); print("FAILS",fails,"in %.0f s"%(time.time()-t00))
