"""python aw1_push.py [check] name ... : Awakening scripts, src -> Studio, compile-checked; then compares (line ends aside)"""
import os, sys, glob, zlib
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(REPO, "tools", "studiomcp"))
import mcp_helper
ROOT={"Shared":'game:GetService("ReplicatedStorage").Shared',"Server":'game:GetService("ServerScriptService").Server',"Client":'game:GetService("StarterPlayer").StarterPlayerScripts.Client'}
m = mcp_helper.MCP(); m.init()
def ex(code): return mcp_helper.text_of(m.tool("execute_luau", {"datamodel_type": "Edit", "code": code}, 90)).strip()
args=sys.argv[1:]; check=args and args[0]=="check"; args=args[1:] if check else args
for n in args:
    f=[p for d in ROOT for p in glob.glob(f"{REPO}/src/{d}/{n}.*luau")+glob.glob(f"{REPO}/src/{d}/{n}.luau")][0].replace("\\","/")
    d=f.split("/")[-2]; src=open(f,"rb").read().decode("utf-8").replace("\r\n","\n")
    loc=f'local dir={ROOT[d]} local s=dir:FindFirstChild("{n}") '
    if not check:
        parts=[src[i:i+60000] for i in range(0,len(src),60000)]
        lit="..".join("[=======[\n"+p+"]=======]" for p in parts)
        print(n,ex(loc+f'local new={lit} local f,e=loadstring(new) if not f then return "COMPILE "..tostring(e) end if not s then s=Instance.new("ModuleScript") s.Name="{n}" s.Parent=dir end if string.gsub(s.Source,"\\r\\n","\\n")~=new then game:GetService("ScriptEditorService"):UpdateSourceAsync(s,function() return new end) end return #s.Source')[:400],end=" ")
    b=src.encode(); want=f"{len(b)}:{zlib.adler32(b)}"
    got=ex(loc+'local x=string.gsub(s.Source,"\\r\\n","\\n") local a,b=1,0 for i=1,#x do a=(a+string.byte(x,i))%65521 b=(b+a)%65521 end return #x..":"..(b*65536+a).." cr="..select(2,string.gsub(s.Source,"\\r",""))')
    print(n,"OK" if want in got else "DIFF "+want,got[:100])
m.close()
