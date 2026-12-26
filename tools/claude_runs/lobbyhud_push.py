"""lobbyhud_push.py <src file>.. : src -> Studio (Edit) for these scripts; creates missing ModuleScripts; compiles each."""
import os,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper, pull_chunked as pc
B={"Shared":"ReplicatedStorage.Shared","Server":"ServerScriptService.Server","Client":"StarterPlayer.StarterPlayerScripts.Client"}
m=mcp_helper.MCP(); m.init(); lua=lambda c: mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c},timeout=30))
for a in sys.argv[1:]:
    d,f=a.split("/"); k=f.split(".")[0]
    lua(f'local p={pc.get_expr(B[d])} if not p:FindFirstChild("{k}") then local s=Instance.new("ModuleScript") s.Name="{k}" s.Parent=p end')
    pc.push_chunked(m,f"{B[d]}.{k}",f"src/{d}/{f}"); print(" ",a,lua(f'local f,e=loadstring({pc.get_expr(B[d]+"."+k)}.Source) return f and "compiles" or e'))
m.close()
