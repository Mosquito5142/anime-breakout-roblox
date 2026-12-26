"""orig_b6_shot.py <suffix> <Hero> ... - stands each hero on a plain local stage (front, 3/4, back) and saves the frame.
Play mode only, client only: nothing is equipped and nothing is saved."""
import os,sys,base64,json,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
from review_hero_v2_wake import wake_studio
wake_studio()
suf=sys.argv[1]; heroes=sys.argv[2:]; out=R+"/tools/claude_runs/originality_batch6"; os.makedirs(out,exist_ok=True)
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
if "Client" not in T(m.tool("get_studio_state")):
    m.tool("start_stop_play",{"is_start":True},60)
    for _ in range(20):
        if "Client" in T(m.tool("get_studio_state")): break
        time.sleep(.5)
    time.sleep(9)
for h in heroes:
    form=real=h
    code='''local P=game.Players.LocalPlayer
for _,g in P.PlayerGui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled=false end end
pcall(function() game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end)
local C=P.PlayerScripts:WaitForChild("Client") local O=require(C.OrbHero)
local old=workspace:FindFirstChild("OrigStage") if old then old:Destroy() end
_G.OrigRigs=_G.OrigRigs or {} for _,r in _G.OrigRigs do pcall(function() r:Destroy() end) end table.clear(_G.OrigRigs)
for _,d in workspace:GetDescendants() do if d.Name=="OrbHero" and d:GetAttribute("Orig") then d:Destroy() end end
local at=Vector3.new(0,900,0)
local L=game.Lighting for _,e in L:GetChildren() do if e:IsA("PostEffect") or e:IsA("Atmosphere") then e.Parent=nil end end
for _,e in workspace.CurrentCamera:GetChildren() do if e:IsA("PostEffect") then e.Enabled=false end end
if not _G.Sun then local b=-2 for t=6,18,.5 do for g=-90,90,10 do L.ClockTime,L.GeographicLatitude=t,g local d=L:GetSunDirection():Dot(Vector3.new(-.35,.62,-.70)) if d>b then b=d _G.Sun={t,g} end end end end if _G.OrigLight then _G.OrigLight:Disconnect() end _G.OrigLight=game:GetService("RunService").RenderStepped:Connect(function() L.ClockTime,L.GeographicLatitude=_G.Sun[1],_G.Sun[2] L.Ambient=Color3.fromRGB(150,150,155) L.OutdoorAmbient=Color3.fromRGB(150,150,155) L.Brightness=1.6 L.ExposureCompensation=0 L.ColorShift_Top=Color3.new() L.ColorShift_Bottom=Color3.new() L.FogEnd=100000 L.GlobalShadows=true end)
local S=Instance.new("Model") S.Name="OrigStage" S.Parent=workspace
local function box(s,c,h) local p=Instance.new("Part") p.Anchored=true p.Size=s p.CFrame=CFrame.new(at+c) p.Color=Color3.fromHex(h) p.Material=Enum.Material.SmoothPlastic p.Parent=S end
box(Vector3.new(80,1,60),Vector3.new(0,-.5,0),"8A93A6") box(Vector3.new(80,50,1),Vector3.new(0,20,14),"A9B2C4")
local first={} for _,p in game.ReplicatedStorage.Kit:GetChildren() do if p.Name:sub(1,#"%s"+1)=="%s_" or p.Name:find("_Glove$") then first[#first+1]=p:Clone() end end local done=false task.spawn(function() game:GetService("ContentProvider"):PreloadAsync(first) done=true end) local t0=os.clock() while not done and os.clock()-t0<5 do task.wait(.1) end
for i,yaw in {0.0,0.75,math.pi} do
 local r=O.new("%s") if "%s"~="%s" then r:SetForm("%s") end r.model:SetAttribute("Orig",true)
 local p=r.pose p.scale=2 p.cf=CFrame.new(at+Vector3.new((2-i)*7,O.STAND*2,0))*CFrame.Angles(0,yaw,0)
 r:Render()
 table.insert(_G.OrigRigs,r)
end return "ok preload "..tostring(done)'''%(real,real,real,form,real,form)
    print(h,T(m.tool("execute_luau",{"datamodel_type":"Client","code":code},timeout=30))[:300],flush=True); time.sleep(1.2)
    r=m.tool("screen_capture",{"datamodel_type":"Client","capture_id":"orig_"+h,"camera_position":[0,905,-11.8],"look_at_position":[0,903.7,0]},timeout=30)
    img=[c for c in r["result"]["content"] if c.get("type")=="image"]
    if not img: print("no image",T(r)[:300]); continue
    p=f"{out}/{h}_{suf}.jpg"
    from PIL import Image; import io
    Image.open(io.BytesIO(base64.b64decode(img[0]["data"]))).convert("RGB").save(p,quality=92); print(p)
m.close()
