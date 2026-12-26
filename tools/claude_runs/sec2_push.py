"""sec2_push.py : the scripts of red-team pass 2, src -> Studio (Edit), and compiles them."""
import os,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper, pull_chunked as pc
S,V="ReplicatedStorage.Shared.","ServerScriptService.Server."
F={"PlayerDataManager":(V,"Server"),"MatchManager":(V,"Server"),"BossAI":(V,"Server"),"RaidServers":(V,"Server"),"MatchClock":(S,"Shared"),"HeroPowers":(S,"Shared")}
m=mcp_helper.MCP(); m.init()
for k in sys.argv[1:] or F:
    b,d=F[k]; pc.push_chunked(m,b+k,f"src/{d}/{k}.luau")
    print(" ",mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":f'local f,e=loadstring({pc.get_expr(b+k)}.Source) return f and "compiles" or e'})))
m.close()
