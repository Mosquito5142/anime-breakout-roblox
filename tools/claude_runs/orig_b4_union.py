"""orig_b4_union.py - shows the two old Union bodies on their own (front, side, back, below) in edit mode; read only: clones are removed again"""
import os,sys,base64,io,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper; from PIL import Image; from review_hero_v2_wake import wake_studio
wake_studio(); m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
run=lambda c:T(m.tool("execute_luau",{"datamodel_type":"Client","code":c},timeout=40))
if "Client" not in T(m.tool("get_studio_state")):
    m.tool("start_stop_play",{"is_start":True},60)
    for _ in range(30):
        if "Client" in T(m.tool("get_studio_state")): break
        time.sleep(.5)
    time.sleep(8)
print(run('''for _,g in game.Players.LocalPlayer.PlayerGui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled=false end end
local L=game.Lighting for _,e in L:GetChildren() do if e:IsA("PostEffect") or e:IsA("Atmosphere") then e.Parent=nil end end L.Ambient=Color3.fromRGB(150,150,155) L.OutdoorAmbient=L.Ambient L.Brightness=1.6 L.FogEnd=1e5 L.ClockTime=11
local S=Instance.new("Model") S.Name="UnionLook" S.Parent=workspace local FLIP=CFrame.Angles(0,math.pi,0)
for j,n in {"FlameChef_Body","BlazingBrother_Body","MaskedNinja_Body","CrimsonAvenger_Body","CrimsonMoon_Body","PinkBrawler_Body"} do for i,r in {CFrame.new(),CFrame.Angles(0,math.pi/2,0),CFrame.Angles(0,math.pi,0),CFrame.Angles(math.rad(50),0,0),CFrame.Angles(0,math.pi/4,0)} do local p=game.ReplicatedStorage.Kit[n]:Clone() p.Size*=2 p.CFrame=CFrame.new(-(i-3)*4.6,900+(6-j)*4.6,0)*r*FLIP p.Parent=S end end return "ok"'''))
time.sleep(1)
r=m.tool('screen_capture',{"datamodel_type":"Client","capture_id":"u","camera_position":[0,911.5,-30],"look_at_position":[0,911.5,0]},timeout=30)
Image.open(io.BytesIO(base64.b64decode([c for c in r["result"]["content"] if c.get("type")=="image"][0]["data"]))).convert("RGB").save(R+'/tools/claude_runs/originality_batch4/tex/_union.jpg',quality=92)
# radius map of the suit: distance to the surface along rays from outside, per latitude at front/side/back
open(R+'/tools/claude_runs/originality_batch4/tex/_radius.txt','w').write(run('''local o={} for _,n in {"FlameChef_Body","BlazingBrother_Body","MaskedNinja_Body","CrimsonAvenger_Body","CrimsonMoon_Body","PinkBrawler_Body"} do local p=game.ReplicatedStorage.Kit[n]:Clone() p.CanQuery=true p.CanCollide=true p.CFrame=CFrame.new(300,900,0)*CFrame.Angles(0,math.pi,0) p.Parent=workspace task.wait(.2)
local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={p} local C=p:GetAttribute("C") local mid=p.Position-C
for lat=12,-90,-3 do local s=lat..":" for lon=0,355,5 do local a,b=math.rad(lat),math.rad(lon) local d=Vector3.new(math.cos(a)*math.sin(b),math.sin(a),-math.cos(a)*math.cos(b)) local h=workspace:Raycast(mid+d*3,-d*3,rp) s..=(" %.3f"):format(h and (h.Position-mid).Magnitude or 0) end o[#o+1]=s end o[#o+1]="--" p:Destroy() end return table.concat(o,"\\n")'''))
m.tool("start_stop_play",{"is_start":False},40); m.close()
