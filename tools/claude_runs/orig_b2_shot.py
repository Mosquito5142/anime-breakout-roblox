"""orig_b2_shot.py <suffix> <Hero> ... - stands each hero on a plain local stage (front, 3/4, back) and saves the frame.
Play mode only, client only: nothing is equipped and nothing is saved."""
import os,sys,base64,json,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
suf=sys.argv[1]; heroes=sys.argv[2:]; out=R+"/tools/claude_runs/originality_batch2"; os.makedirs(out,exist_ok=True)
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
if "Client" not in T(m.tool("get_studio_state")):
    m.tool("start_stop_play",{"is_start":True},60)
    for _ in range(20):
        if "Client" in T(m.tool("get_studio_state")): break
        time.sleep(.5)
    time.sleep(9)
for h in heroes:
    form,real,old=h,h,'true' if suf=='before' else 'false'
    code='''local P=game.Players.LocalPlayer
for _,g in P.PlayerGui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled=false end end
pcall(function() game.StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end)
local C=P.PlayerScripts:WaitForChild("Client") local O=require(C.OrbHero)
local old=workspace:FindFirstChild("OrigStage") if old then old:Destroy() end
_G.OrigRigs=_G.OrigRigs or {} for _,r in _G.OrigRigs do pcall(function() r:Destroy() end) end table.clear(_G.OrigRigs)
for _,d in workspace:GetDescendants() do if d.Name=="OrbHero" and d:GetAttribute("Orig") then d:Destroy() end end
local OLD={RoyalPrince={"1E2A5A","1E2A5A",111872835159100},CheckeredBlade={"1E6B4F","1F2A2A",112800605565645},CrimsonCaptain={"EBBB92","2B2B30",131558727598100},SpottedSurgeon={"E3B72A","26304A",112875905878361},StarDelinquent={"232C4A","1D243C",93801165559516},GoldenNightLord={"E0A030","D9822B",110112043167457}}
if %s then local K=game.ReplicatedStorage.Kit for h,o in OLD do for _,p in K:GetChildren() do if p.Name:sub(1,#h+1)==h.."_" then if p.Name:find("_Hat$") or p.Name:find("_Trim$") then p.Parent=nil else p.TextureID="rbxassetid://"..o[3] end end end end
 for _,n in {"Hand","Point"} do local g=K:FindFirstChild(n.."_Glove") if g then g.Parent=nil local q=K[n.."_Fair"]:Clone() q.Name=n.."_Glove" q.Parent=K end end end
local at=Vector3.new(0,900,0)
local L=game.Lighting for _,e in L:GetChildren() do if e:IsA("PostEffect") or e:IsA("Atmosphere") then e.Parent=nil end end
for _,e in workspace.CurrentCamera:GetChildren() do if e:IsA("PostEffect") then e.Enabled=false end end
L.ClockTime=11 L.GeographicLatitude=60 L.Ambient=Color3.fromRGB(150,150,155) L.OutdoorAmbient=Color3.fromRGB(150,150,155) L.Brightness=1.6 L.ExposureCompensation=0 L.ColorShift_Top=Color3.new() L.ColorShift_Bottom=Color3.new() L.FogEnd=100000
local S=Instance.new("Model") S.Name="OrigStage" S.Parent=workspace
local function box(s,c,h) local p=Instance.new("Part") p.Anchored=true p.Size=s p.CFrame=CFrame.new(at+c) p.Color=Color3.fromHex(h) p.Material=Enum.Material.SmoothPlastic p.Parent=S end
box(Vector3.new(80,1,60),Vector3.new(0,-.5,0),"8A93A6") box(Vector3.new(80,50,1),Vector3.new(0,20,14),"A9B2C4")
local first={} for _,p in game.ReplicatedStorage.Kit:GetChildren() do if p.Name:sub(1,#"%s"+1)=="%s_" or p.Name:find("_Glove$") then first[#first+1]=p:Clone() end end game:GetService("ContentProvider"):PreloadAsync(first)
for i,yaw in {0.0,0.75,math.pi} do
 local r=O.new("%s") if "%s"~="%s" then r:SetForm("%s") end r.model:SetAttribute("Orig",true)
 local p=r.pose p.scale=2 p.cf=CFrame.new(at+Vector3.new((2-i)*7,O.STAND*2,0))*CFrame.Angles(0,yaw,0)
 if "%s"=="TriplePirate" and i~=1 then p.swords=3 r.bandana=true end
 r:Render() if %s then local L=OLD["%s"] for _,k in {"ArmR","ArmL"} do if r.parts[k] then r.parts[k].part.Color=Color3.fromHex(L[1]) end end for _,k in {"LegR","LegL"} do r.parts[k].part.Color=Color3.fromHex(L[2]) end end
 table.insert(_G.OrigRigs,r)
end return "ok"'''%(old,real,real,real,form,real,form,real,old,real)
    print(h,T(m.tool("execute_luau",{"datamodel_type":"Client","code":code}))[:300]); time.sleep(1.2)
    r=m.tool("screen_capture",{"datamodel_type":"Client","capture_id":"orig_"+h,"camera_position":[0,905,-11.8],"look_at_position":[0,903.7,0]})
    img=[c for c in r["result"]["content"] if c.get("type")=="image"]
    if not img: print("no image",T(r)[:300]); continue
    p=f"{out}/{h}_{suf}.jpg"
    from PIL import Image; import io
    Image.open(io.BytesIO(base64.b64decode(img[0]["data"]))).convert("RGB").save(p,quality=92); print(p)
m.close()
