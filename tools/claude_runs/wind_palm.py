"""pol_shot.py <tag> [hair ...] - stands WindProdigy on a plain local stage. No hair names: front, 3/4, side, back. Client only, nothing equipped or saved."""
import os,sys,base64,time,io
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
from PIL import Image
tag=sys.argv[1]; hairs=sys.argv[2:]
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
if "Client" not in T(m.tool("get_studio_state")):
    m.tool("start_stop_play",{"is_start":True},60)
    for _ in range(20):
        if "Client" in T(m.tool("get_studio_state")): break
        time.sleep(.5)
wake_studio()
code='''if not game:IsLoaded() then game.Loaded:Wait() end local P=game.Players.LocalPlayer P.PlayerScripts:WaitForChild("Client"):WaitForChild("OrbHero") workspace:WaitForChild("ClientVFX",10)
for _,g in P.PlayerGui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled=false end end
pcall(function() game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end)
local O=require(P.PlayerScripts:WaitForChild("Client").OrbHero)
for _,r in _G.Rigs or {} do r:Destroy() end _G.Rigs={}
local old=workspace:FindFirstChild("WindStage") if old then old:Destroy() end
local at=Vector3.new(0,900,0) local L=game.Lighting
for _,e in L:GetChildren() do if e:IsA("PostEffect") or e:IsA("Atmosphere") then e.Parent=nil end end
L.ClockTime=11 L.GeographicLatitude=60 L.Ambient=Color3.fromRGB(150,150,155) L.OutdoorAmbient=L.Ambient L.Brightness=1.6 L.ExposureCompensation=0 L.FogEnd=100000
local S=Instance.new("Model") S.Name="WindStage" S.Parent=workspace
local function box(s,c,h) local p=Instance.new("Part") p.Anchored=true p.Size=s p.CFrame=CFrame.new(at+c) p.Color=Color3.fromHex(h) p.Material=Enum.Material.SmoothPlastic p.Parent=S end
box(Vector3.new(120,1,60),Vector3.new(0,-.5,0),"8A93A6") box(Vector3.new(120,60,1),Vector3.new(0,20,14),"A9B2C4")
local H={%s} local n=#H>0 and #H or 4
for i=1,n do local r=O.new("WindProdigy") local p=r.pose p.scale=2
 if #H>0 then local h,y=table.unpack(H[i]:split("+")) local h2=true r.straight=h local e=r.parts.Hair e.part:Destroy() r.parts.Hair=nil r:_add("Hair",h.."_Hair") if h2 then r:_dye("Hair",Color3.fromHex("2E4A3A")) end local e2=r.parts.EyesOpen e2.part:Destroy() r.parts.EyesOpen=nil r.straight=y r:_add("EyesOpen",y.."_EyesOpen") if r.parts.Stow then r:_show("Stow",false) end end
 p.swords=0 p.lh=CFrame.new(-1.45,0.1,-0.9)*CFrame.Angles(({1.57,-1.57,0,0})[i],({0,0,1.57,0})[i],({0,0,0,3.14})[i])
 local yaw=#H>0 and 0.35 or 0
 p.cf=CFrame.new(at+Vector3.new(((n+1)/2-i)*5.6,O.STAND*2,0))*CFrame.Angles(0,yaw,0) r:Render() table.insert(_G.Rigs,r) end
return "ok"'''%",".join('"%s"'%h for h in hairs)
print(T(m.tool("execute_luau",{"datamodel_type":"Client","code":code}))[:400]); time.sleep(1.5)
r=m.tool("screen_capture",{"datamodel_type":"Client","capture_id":"pol_"+tag,"camera_position":[0,904.4,-13],"look_at_position":[0,903.6,0]})
img=[c for c in r["result"]["content"] if c.get("type")=="image"]
p=f"{R}/tools/claude_runs/frames_WindProdigy_r1/look_{tag}.jpg"
Image.open(io.BytesIO(base64.b64decode(img[0]["data"]))).convert("RGB").save(p,quality=92); print(p); m.close()
