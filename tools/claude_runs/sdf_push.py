"""sdf_push.py [names] - pushes the scripts of SkillDeliveryFix from src to Studio (Edit) and compiles them."""
import os,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper, pull_chunked as pc
S,V,C="ReplicatedStorage.Shared.","ServerScriptService.Server.","StarterPlayer.StarterPlayerScripts.Client."
F={"HeroPowers":(S,"Shared","luau"),"Roster":(S,"Shared","luau"),"BreakoutEngine":(V,"Server","luau"),"SkillPreview":(C,"Client","luau"),
"PowerFX":(C,"Client","client.luau"),"AnimeScenesPolearmFighter":(C,"Client","luau")}
m=mcp_helper.MCP(); m.init(); lua=lambda c:mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c}))
for k in sys.argv[1:] or F:
    b,d,x=F[k]; pc.push_chunked(m,b+k,f"src/{d}/{k}.{x}")
    print(" ",lua(f'local f,e=loadstring({pc.get_expr(b+k)}.Source) return f and "compiles" or e'))
m.close()
