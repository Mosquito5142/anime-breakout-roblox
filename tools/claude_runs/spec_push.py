"""pushes every script of this task to Studio, creating missing ones with the right class, then compiles them"""
import os,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper, pull_chunked as pc
B={"Shared":"ReplicatedStorage.Shared","Server":"ServerScriptService.Server","Client":"StarterPlayer.StarterPlayerScripts.Client"}
ALL="Shared/Remotes.luau Shared/HeroPowers.luau Server/BreakoutEngine.luau Server/MatchManager.luau Client/SurgeonDome.luau Client/CombatHud.luau Client/SkillArt.luau Client/HudIcons.luau Client/Spectate.client.luau Client/PowerFX.client.luau Client/HUDController.client.luau Client/ArenaController.client.luau Client/TestTools.client.luau Client/TeamHUD.client.luau Client/StageKit.luau Client/LobbyLife.client.luau".split()
m=mcp_helper.MCP(); m.init(); lua=lambda c: mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c},timeout=30)).strip()
for a in sys.argv[1:] or ALL:
    d,f=a.split("/"); k=f.split(".")[0]; cls="LocalScript" if ".client." in f else "ModuleScript"
    lua(f'local p={pc.get_expr(B[d])} if not p:FindFirstChild("{k}") then local s=Instance.new("{cls}") s.Name="{k}" s.Parent=p end')
    pc.push_chunked(m,f"{B[d]}.{k}",f"src/{d}/{f}"); print("  ",a,lua(f'local s={pc.get_expr(B[d]+"."+k)} local f,e=loadstring(s.Source) return s.ClassName.." "..(f and "compiles" or e)'))
m.close()
