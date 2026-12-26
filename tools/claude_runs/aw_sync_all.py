"""aw_sync_all.py : read-only. Every script under Shared/Server/Client in Studio against src/ (line ends aside), and Neon in src."""
import os,sys,glob,json,zlib,re
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
print("state",T(m.tool("get_studio_state",timeout=30))[:200])
got=json.loads(T(m.tool("execute_luau",{"datamodel_type":"Edit","code":'''local out={}
for d,root in {Shared=game.ReplicatedStorage.Shared,Server=game.ServerScriptService.Server,Client=game.StarterPlayer.StarterPlayerScripts.Client} do
 for _,s in root:GetDescendants() do if s:IsA("LuaSourceContainer") then local x=string.gsub(s.Source,"\\r\\n","\\n") local b=buffer.fromstring(x) local a,c=1,0
  for i=0,#x-1 do a=(a+buffer.readu8(b,i))%65521 c=(c+a)%65521 end out[d.."/"..s.Name]=#x..":"..(c*65536+a) end end end
return game:GetService("HttpService"):JSONEncode(out)'''},timeout=100)))
src={}; neon=[]
for d in ("Shared","Server","Client"):
    for f in glob.glob(f"{R}/src/{d}/**/*.luau",recursive=True):
        b=open(f,"rb").read().replace(b"\r\n",b"\n"); n=re.sub(r"(\.client|\.server)?\.luau$","",os.path.basename(f)); src[d+"/"+n]=f"{len(b)}:{zlib.adler32(b)}"
        if b"Material.Neon" in b: neon.append(n)
print("same",sum(got.get(k)==v for k,v in src.items()),"of",len(src),"src /",len(got),"studio")
print("differ",[k for k in src if got.get(k)!=src[k]],"studio only",[k for k in got if k not in src]); print("files naming Material.Neon",neon)
m.close()
