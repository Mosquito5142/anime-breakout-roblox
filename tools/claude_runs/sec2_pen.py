"""sec2_pen.py : red-team pass 2 in one Play session. Economy attacks on copies with pretend stores (no real save is touched),
then attacks through the real remotes in a real solo raid, then an ordinary summon, equip, paddle, dash, Q E R."""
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
print(lua(open(H+"sec2_copies.luau",encoding="utf-8").read(),"Server"))
for n,f in (("SecData","sec2_data.luau"),("SecLive","sec2_live.luau")):
    src=open(H+f,encoding="utf-8").read(); print(n,lua('local f,e=loadstring([=====['+src+']=====]) return f and "compiles" or e',"Edit"),add(n,f))
try:
    print("-- live, %.0f s"%(time.time()-t00))
    P='local X=game.ReplicatedStorage.Remotes '
    def J(c):
        a=lua(P+c)
        try: return json.loads(a)
        except Exception: print("ANSWER",a[:300]); raise
    r=J('''local a=X.RollHero:InvokeServer("Standard",1) task.wait(.6) local g=X.RollGacha:InvokeServer(1) local e=X.EquipHero:InvokeServer("FlameChef") local s=X.EquipBallStyle:InvokeServer("VoidSpiralStar") local p=X.GetProfile:InvokeServer()
return game.HttpService:JSONEncode({a.Success,g.Success,e.Success,s.Success,p.EquippedHero=="FlameChef",p.Receipts==nil})'''); ck("ordinary: summon, orb roll, equip hero and orb, profile",all(r),r)
    n=J('local n,left=0,60 for i=1,60 do task.spawn(function() if X.GetProfile:InvokeServer() then n+=1 end left-=1 end) end while left>0 do task.wait() end return "["..n.."]"')[0]; ck(f"profile flood: {n} of 60 answered (a normal start had used about {40-n} of 40)",8<n<60,n)
    lua('game.Players.LocalPlayer:SetAttribute("SecSpoof",true)'); s=srv("state")
    ck("attribute set by the client never reaches the server",s.get("pass") is None,s); ck("characters do not collide with each other, but with the floor",s["group"]=="PlayerBodies" and not s["solid"] and s["floor"],s)
    lua(P+'''local junk={0/0,math.huge,-1,0,1.5,99,"1",string.rep("x",5e4),{},{{{}}},true,Vector3.zero}
for _,n in {"QuickStartSolo","LeaveQueue","SetCircleSize","SetCircleStage","FusionVote","TriggerTeamSync","TriggerDash","TriggerUltimate","PaddleInput","SetAudio","TestEnergy"} do for _,j in junk do X[n]:FireServer(j,j) end X[n]:FireServer() end
for _,n in {"GameStateUpdate","VFXEvent","BossAttackWarning","CutsceneEvent","Notice"} do for i=1,400 do X[n]:FireServer(i) end end task.wait(.5)''')
    ck("junk through every event in the lobby starts no match",not srv("state")["running"])
    time.sleep(1.6); lua(P+'X.QuickStartSolo:FireServer(1) task.wait(7)'); s=srv("state"); ck("ordinary: solo raid starts",s["running"] and not s["frozen"],s)
    # --- paddle: first the game's own client with a real key, then without it (it streams its own place 30 times a second)
    both='local mine,o=nil,game.ReplicatedStorage.Shared local G=require(o.GameConfig) for _,q in workspace.World.Arena.Effects:GetChildren() do if q.Name:find("EnergyPaddle_") then mine=q end end return tostring(mine.Position.X-G.ARENA_ORIGIN.X)'
    for key in ("D","A"):
        T(m.tool("user_keyboard_input",{"datamodel_type":"Client","actions":[{"action":"keyDown","key_code":key},{"action":"wait","wait_time_ms":1100},{"action":"keyUp","key_code":key}]},timeout=30)); time.sleep(.5)
        c,v=float(lua(both)),srv("state")["x"]; ck(f"ordinary: holding {key} moves the shield, client {c:.1f} = server {v:.1f}",abs(c-v)<1 and (v>5 if key=="D" else v<5),(c,v))
    print("own controller off:",lua('local a=game.Players.LocalPlayer.PlayerScripts.Client.ArenaController a.Enabled=false task.wait(.3) return tostring(a.Enabled)'))
    lua(P+'task.spawn(function() local t=os.clock() while os.clock()-t<2.5 do for i=1,5 do X.PaddleInput:FireServer(24,true) end task.wait() end end)'); r=srv("race","0.5"); v=srv("state")["speed"]; lim=v*1.6*(r["took"]+.05); time.sleep(2.2)
    ck(f"teleport and speed: {r['far']:.1f} of 48 studs in {r['took']:.2f} s, honest most {v*1.5*r['took']:.1f}, limit {lim:.1f}",0<r["far"]<=lim,r)
    x0=srv("state")["x"]; lua(P+'for _,j in {0/0,math.huge,-math.huge,"5",{},true} do X.PaddleInput:FireServer(j,j) end X.PaddleInput:FireServer() task.wait(.2)'); x1=srv("state")["x"]; ck("NaN, inf and nonsense do not move the shield",abs(x1)<=24.01 and x1==x1,(x0,x1))
    srv("x","-15"); r=J('''local v=24*1.5 local x,t0=-15,os.clock() while x<15 do x=math.min(15,-15+(os.clock()-t0)*v) X.PaddleInput:FireServer(x,false) task.wait(1/30) end task.wait(.1) return "[1]"'''); b=srv("state"); ck("ordinary: fastest honest drag is followed exactly",abs(b["x"]-15)<1.2,b["x"])
    # --- the endless dash
    lua(P+'X.TriggerDash:FireServer(1) task.wait(.05)'); i=srv("state"); ck("ordinary: a dash works",i["iframes"]>-1.0,i)
    lua(P+'for i=1,25 do X.PaddleInput:FireServer(0,nil) X.PaddleInput:FireServer(0,"yes") task.wait(.03) end'); s=srv("state"); ck("dash state ends by itself",s["isDashing"] is False and s["iframes"]<0,s)
    ck("no invulnerability after the dash: the boss hits",srv("hit")["stunned"])
    e0=srv("state"); lua(P+'X.PaddleInput:FireServer(-20,true) task.wait(.1) X.PaddleInput:FireServer(-20,true) task.wait(.1)'); ck("stunned: the shield stands still",srv("state")["x"]==e0["x"])
    srv("energy","100"); srv("gauge","100"); srv("stun","1.5"); lua(P+'X.TriggerUltimate:FireServer("R") X.TriggerTeamSync:FireServer() task.wait(.3)'); s=srv("state"); ck("stunned: neither R nor F",s["energy"]==100 and s["gauge"]==100 and not s["frozen"],s)
    time.sleep(1.5); srv("energy","0"); srv("gauge","0"); lua(P+'for _,k in {"Q","E","R","GatheredStarOrb","__index",{},1} do X.TriggerUltimate:FireServer(k) task.wait(.15) end X.TriggerTeamSync:FireServer() task.wait(.2)'); s=srv("state"); ck("no energy: no technique",not s["frozen"],s)
    lua(P+'for i=1,30 do X.QuickStartSolo:FireServer(1) X.LeaveQueue:FireServer() X.FusionVote:FireServer("Heart") X.SetCircleStage:FireServer(3) end task.wait(.3)'); ck("lobby buttons during a raid do nothing",srv("state")["running"])
    # --- release settings
    srv("test","false"); lua(P+'X.TestEnergy:FireServer(true) task.wait(.4)'); s=srv("state"); srv("test","true"); ck("TEST_MODE off: TestEnergy is dead",s["energy"]<60 and s["gauge"]<60,s)
    # --- ordinary play
    for k,w in (("Q",4.5),("E",4.5),("R",7)):
        srv("energy","100"); h=srv("state")["hp"]; lua(P+f'X.TriggerUltimate:FireServer("{k}") task.wait(.25)'); f=srv("state"); time.sleep(w); g=srv("state"); ck(f"ordinary: {k} plays and hurts the boss ({h} -> {g['hp']})",f["frozen"] and (g["hp"] or 0)<h,(f,g))
    d=lua('return game.ServerScriptService.Server.SecData:Invoke()',"Server"); print(d); fails+=d.count("FAIL") + (0 if "ok " in d else 1)
finally:
    con=T(m.tool("get_console_output")); BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","exhausted","[matchclock]","expected","serverscriptservice","could not start")
    E=[l for l in con.splitlines() if any(b in l.lower() for b in BAD) and not any(x in l.lower() for x in("asset content","403","contentid","meshcontentprovider"))]
    own=[l for l in E if " 9100" in l and ("store is down" in l or "RollHero failed" in l)]; E=[l for l in E if l not in own]; print("provoked by the tests on purpose",len(own))
    fails+=len(E); print("console errors",len(E)); [print("  ERR",l[:260]) for l in E[:14]]
    print("warnings from the game:",[l[:170] for l in con.splitlines() if "[PlayerDataManager]" in l or "[MatchManager]" in l][:8])
    m.tool("start_stop_play",{"is_start":False},timeout=40); wait(False); m.close(); print("FAILS",fails,"in %.0f s"%(time.time()-t00))
