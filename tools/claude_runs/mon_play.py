"""mon_play.py start|data|console|stop : Play session for the monetization tests. Never touches a playtest somebody else runs."""
import os,sys,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of; H=R+'/tools/claude_runs/'
state=lambda: T(m.tool("get_studio_state",timeout=20))
def wait(on):
    for _ in range(60):
        if ("Client" in state())==on: return True
        time.sleep(.3)
lua=lambda c,dm="Client",to=55: T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=to)).strip()
for a in sys.argv[1:]:
    if a=="start":
        if "Client" in state(): print("ALREADY PLAYING - not mine"); sys.exit(1)
        m.tool("start_stop_play",{"is_start":True},timeout=40); print("playing",wait(True))
    elif a=="data":
        print(lua(open(H+"mon_copy.luau",encoding="utf-8").read(),"Server"))
        lua('local s=Instance.new("Script") s.Name="MonData" s.Source=[=====[local f=Instance.new("BindableFunction") f.Name="MonRun" f.OnInvoke=function() local ok,r=pcall(function() '+open(H+"mon_data.luau",encoding="utf-8").read()+'\nend) return tostring(r) end f.Parent=game.ServerScriptService.Server]=====] s.Parent=game.ServerScriptService task.wait(.5) return 1',"Server")
        print(lua('return game.ServerScriptService.Server:WaitForChild("MonRun",5):Invoke()',"Server"))
    elif a=="console":
        c=T(m.tool("get_console_output",timeout=20)); BAD=("error","exception","stack begin","attempt to","invalid argument","infinite yield","exhausted","expected")
        for l in c.splitlines():
            if "[PlayerDataManager]" in l or any(b in l.lower() for b in BAD): print("  ",l[:230])
        print("console lines",len(c.splitlines()))
    elif a=="stop": m.tool("start_stop_play",{"is_start":False},timeout=40); print("stopped",wait(False))
m.close()
