import os,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
sys.path.insert(0,R+r'\tools\studiomcp')
import mcp_helper, pull_chunked as pc
C="StarterPlayer.StarterPlayerScripts.Client."
CL="src/Client/"
F={C+k:CL+k+".luau" for k in ("HauntedProps","AnimeScenesHauntedSwordsman","AnimeScenes","OrbHero","SkillShow","SkillPreview","MimicLook")}
F[C+"BallView"]=CL+"BallView.client.luau"
F["ServerScriptService.Server.BreakoutEngine"]="src/Server/BreakoutEngine.luau"
F[C+"PowerFX"]=CL+"PowerFX.client.luau"
for k in ("HeroPowers","Roster"): F["ReplicatedStorage.Shared."+k]="src/Shared/"+k+".luau"
m=mcp_helper.MCP(); m.init()
want=[k for k in F if not sys.argv[1:] or k.split('.')[-1] in sys.argv[1:]]
print(mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":'local C=game.StarterPlayer.StarterPlayerScripts.Client for _,n in {"HauntedProps","AnimeScenesHauntedSwordsman","MimicLook"} do if not C:FindFirstChild(n) then local s=Instance.new("ModuleScript") s.Name=n s.Parent=C end end return "modules ready"'})))
for k in want: pc.push_chunked(m,k,F[k])
for k in want:
    print(k, mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":f'local f,e=loadstring(game.{k}.Source) return f and "compiles" or e'})))
m.close()
