# compares every script of this repo with Studio, byte for byte (read only)
import os,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
sys.path.insert(0,R+r'\tools\studiomcp')
import mcp_helper
def paths():
    for d,p in (("Shared","ReplicatedStorage.Shared"),("Server","ServerScriptService.Server"),("Client","StarterPlayer.StarterPlayerScripts.Client")):
        for f in sorted(os.listdir(os.path.join(R,"src",d))):
            if f.endswith(".luau"): yield p+"."+f.split(".")[0],os.path.join(R,"src",d,f)
if __name__=="__main__":
    m=mcp_helper.MCP(); m.init(); bad=0
    for sp,fp in paths():
        a=sp.split("."); e='game:GetService("%s")'%a[0]+"".join(':FindFirstChild("%s")'%x for x in a[1:])
        src=open(fp,encoding="utf-8").read().replace("\r\n","\n").encode()
        # same rolling hash on both sides
        h=0
        for b in src: h=(h*31+b)%4294967291
        t=mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":f'local s={e} if not s then return "MISSING" end local x=string.gsub(s.Source,"\\r\\n","\\n") local h=0 for i=1,#x do h=(h*31+string.byte(x,i))%4294967291 end return #x..":"..h'})).strip()
        if t!=f"{len(src)}:{h}": bad+=1; print("DIFF",sp,"studio",t,"src",f"{len(src)}:{h}")
    print("different:",bad); m.close()
