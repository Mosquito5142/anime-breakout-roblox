"""snow_view.py <tag> <lua file> ex ey ez lx ly lz [...more cams] - runs a stage script on the client and takes pictures of it. Client only."""
import os,sys,base64,time,io
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
from PIL import Image
tag,f=sys.argv[1:3]; n=[float(x) for x in sys.argv[3:]]
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
if os.environ.get("FRESH") and "Client" in T(m.tool("get_studio_state")): m.tool("start_stop_play",{"is_start":False},40); time.sleep(3)
if "Client" not in T(m.tool("get_studio_state")):
    m.tool("start_stop_play",{"is_start":True},60)
    for _ in range(40):
        if "Client" in T(m.tool("get_studio_state")): break
        time.sleep(.5)
wake_studio()
pre='''if not game:IsLoaded() then game.Loaded:Wait() end local P=game.Players.LocalPlayer local CL=P.PlayerScripts:WaitForChild("Client") workspace:WaitForChild("ClientVFX",10)
for _,g in P.PlayerGui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled=false end end pcall(function() game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end)
local O=require(CL:WaitForChild("OrbHero")) for _,r in _G.Rigs or {} do pcall(function() r:Destroy() end) end _G.Rigs={} for _,q in _G.Bag and _G.Bag.trash or {} do q:Destroy() end _G.Bag={trash={}}
local old=workspace:FindFirstChild("SnowStage") if old then old:Destroy() end
local L=game.Lighting for _,e in L:GetChildren() do if e:IsA("PostEffect") or e:IsA("Atmosphere") then e.Parent=nil end end
L.ClockTime=11 L.GeographicLatitude=60 L.Ambient=Color3.fromRGB(150,150,155) L.OutdoorAmbient=L.Ambient L.Brightness=1.6 L.ExposureCompensation=0 L.FogEnd=100000
local at=Vector3.new(0,900,0) local S=Instance.new("Model") S.Name="SnowStage" S.Parent=workspace
local function box(s,c,h) local p=Instance.new("Part") p.Anchored=true p.Size=s p.CFrame=CFrame.new(at+c) p.Color=Color3.fromHex(h) p.Material=Enum.Material.SmoothPlastic p.Parent=S end
box(Vector3.new(160,1,80),Vector3.new(0,-.5,0),"5A6072") box(Vector3.new(160,80,1),Vector3.new(0,20,26),"6C7890")
'''
print(T(m.tool("execute_luau",{"datamodel_type":"Client","code":pre+open(f,encoding="utf-8").read()}))[:900]); time.sleep(1.2)
ims=[]
for i in range(0,len(n),6):
    r=m.tool("screen_capture",{"datamodel_type":"Client","capture_id":f"sv{i}","camera_position":[n[i],900+n[i+1],n[i+2]],"look_at_position":[n[i+3],900+n[i+4],n[i+5]]})
    im=[c for c in r["result"]["content"] if c.get("type")=="image"]
    ims.append(Image.open(io.BytesIO(base64.b64decode(im[0]["data"]))).convert("RGB"))
w,h=ims[0].size; o=Image.new("RGB",(w*min(2,len(ims)),h*-(-len(ims)//2)))
for i,q in enumerate(ims): o.paste(q.resize((w,h)),(i%2*w,i//2*h))
o.thumbnail((1800,1800)); p=f"{R}/tools/claude_runs/frames_SnowMaiden_r1/view_{tag}.jpg"; o.save(p,quality=90); print(p); m.close()
