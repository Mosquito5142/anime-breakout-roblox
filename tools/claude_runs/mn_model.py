"""mn_model.py out "how" ex ey ez lx ly lz [ex.. ...] : the winged titan alone in Edit at (0,2,10), seen from e to l (relative). Removed again."""
import sys,base64,time; from cs_push import *
from review_hero_v2_wake import wake_studio
F["WingedTitanRig"]=(C,"Client","")
m=mcp_helper.MCP(); m.init(); push(m,["WingedTitanRig"]) if sys.argv[1]!="-" else 0
lua=lambda c: T(m.tool("execute_luau",{"datamodel_type":"Edit","code":c},timeout=60)).strip()
print(lua('''local o=workspace:FindFirstChild("MnTemp") if o then o:Destroy() end local d=Instance.new("Folder") d.Name="MnTemp" d.Archivable=false d.Parent=workspace
local s=game.StarterPlayer.StarterPlayerScripts.Client.WingedTitanRig:Clone() local x=require(s).new(d) s:Destroy() x:Pose(CFrame.new(0,2,10),1,.6,%s) local n,t=0,0 for _,q in d:GetDescendants() do if q:IsA("BasePart") then n+=1 end end return n.." parts"'''%sys.argv[2]))
wake_studio(); time.sleep(1.2); a=[float(x) for x in sys.argv[3:]]
from PIL import Image; import io
P=[]
for i in range(0,len(a),6):
    e=a[i:i+6]; r=m.tool("screen_capture",{"datamodel_type":"Edit","capture_id":f"m{i}","camera_position":[e[0],e[1]+2,e[2]+10],"look_at_position":[e[3],e[4]+2,e[5]+10]},timeout=60)
    P+=[Image.open(io.BytesIO(base64.b64decode(c["data"]))).convert("RGB") for c in r["result"]["content"] if c.get("type")=="image"]
lua('workspace.MnTemp:Destroy()'); m.close()
w=900; P=[p.resize((w,p.height*w//p.width)) for p in P]; h=P[0].height; o=Image.new("RGB",(w*2,h*((len(P)+1)//2)))
for i,p in enumerate(P): o.paste(p,(i%2*w,i//2*h))
o.save(f"masked_ninja_polish/{sys.argv[1]}.jpg",quality=88)
