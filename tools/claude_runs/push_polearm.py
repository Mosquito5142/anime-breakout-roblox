import os,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
sys.path.insert(0,R+r'\tools\studiomcp')
import mcp_helper, pull_chunked as pc
C="StarterPlayer.StarterPlayerScripts.Client."
F={"AnimeScenesPolearmFighter":"src/Client/AnimeScenesPolearmFighter.luau","AnimeScenes":"src/Client/AnimeScenes.luau","OrbHero":"src/Client/OrbHero.luau","PowerFX":"src/Client/PowerFX.client.luau"}
m=mcp_helper.MCP(); m.init()
want=sys.argv[1:] or list(F)
print(mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":'local C=game.StarterPlayer.StarterPlayerScripts.Client if not C:FindFirstChild("AnimeScenesPolearmFighter") then local s=Instance.new("ModuleScript") s.Name="AnimeScenesPolearmFighter" s.Parent=C return "created" end return "exists"'})))
for k in want: pc.push_chunked(m,C+k,F[k])
for k in want:
    print(k, mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":f'local f,e=loadstring(game.StarterPlayer.StarterPlayerScripts.Client.{k}.Source) return f and "compiles" or e'})))
m.close()
