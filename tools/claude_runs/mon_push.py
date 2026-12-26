"""mon_push.py [diff] : monetization final, src -> Studio (Edit), creates what is missing and compiles it. `diff`: only shows what Studio has that src has not."""
import os,sys,difflib
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper, pull_chunked as pc
S,V,C="ReplicatedStorage.Shared.","ServerScriptService.Server.","StarterPlayer.StarterPlayerScripts.Client."
F={"BannerTarget":(S,"Shared",""),"Remotes":(S,"Shared",""),"ShopConfig":(S,"Shared",""),"PlayerDataManager":(V,"Server",""),"GachaPanel":(C,"Client",""),"LobbyShow":(C,"Client",""),
 "HUDController":(C,"Client",".client"),"ShopUI":(C,"Client",".client"),"InventoryUI":(C,"Client",".client"),"ScoreTag":(C,"Client",".client")}
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
lua=lambda c: T(m.tool("execute_luau",{"datamodel_type":"Edit","code":c},timeout=20))
args=sys.argv[1:]
if args==["diff"]:
    for k,(b,d,x) in F.items():
        if lua(f"return tostring({pc.get_expr(b+k)}~=nil)").strip()!="true": print(k,"is new"); continue
        pc.pull_chunked(m,b+k,f"tools/claude_runs/_pulled_{os.getpid()}.luau"); a=open(f"{R}/tools/claude_runs/_pulled_{os.getpid()}.luau",encoding="utf-8").read().splitlines(); n=open(f"{R}/src/{d}/{k}{x}.luau",encoding="utf-8").read().splitlines()
        [print("  ",l[:170]) for l in difflib.unified_diff(a,n,n=0,lineterm="") if l.startswith("-") and not l.startswith("---")]
    os.remove(f"{R}/tools/claude_runs/_pulled_{os.getpid()}.luau")
else:
    for k in args or F:
        b,d,x=F[k]
        lua(f'local p={pc.get_expr((b+k).rsplit(".",1)[0])} if not p:FindFirstChild("{k}") then local s=Instance.new("ModuleScript") s.Name="{k}" s.Parent=p end')
        pc.push_chunked(m,b+k,f"src/{d}/{k}{x}.luau"); print(" ",lua(f'local f,e=loadstring({pc.get_expr(b+k)}.Source) return f and "compiles" or e'))
m.close()
