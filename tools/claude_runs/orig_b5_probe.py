"""orig_b5_probe.py - read only: feet, hands, mouths, body colours, gauntlet size, and how proud the two old Union bodies are"""
import os,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp'); import mcp_helper
m=mcp_helper.MCP(); m.init()
print(mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":'''local o={} local K=game.ReplicatedStorage.Kit
for _,p in K:GetChildren() do if p.Name:find("^Foot_") or p.Name:find("^Hand_") or p.Name:find("^Point_") or p.Name:find("^Sun_Mouth") or p.Name=="Bronze_EyesOpen" or p.Name=="Lantern_EyesOpen" or p.Name:find("^Marlow_") then local s=p:FindFirstChildOfClass("SurfaceAppearance") o[#o+1]=("%s %s size %s C %s col %s tex %s id %s SA %s"):format(p.Name,p.ClassName,tostring(p.Size),tostring(p:GetAttribute("C")),p.Color:ToHex(),p:IsA("MeshPart") and p.TextureID or "-",p:IsA("MeshPart") and p.MeshId or "-",tostring(s)) end end
local W=workspace local a=Instance.new("Model") a.Name="_probe5" a.Parent=W
for i,n in {"GreenHeir_Body","BlastHothead_Body"} do local p=K[n]:Clone() p.CanQuery=true p.Anchored=true p.CFrame=CFrame.new(3000+i*20,900,0)*CFrame.Angles(0,math.pi,0) p.Parent=a end task.wait(.4)
for i,p in a:GetChildren() do local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={p} local mid=p.Position-p:GetAttribute("C") o[#o+1]=p.Name
for lat=60,-66,-6 do local s=("%4d:"):format(lat) for lon=0,350,10 do local x,y=math.rad(lat),math.rad(lon) local d=Vector3.new(math.cos(x)*math.sin(y),math.sin(x),-math.cos(x)*math.cos(y)) local h=workspace:Raycast(mid+d*3,-d*3,rp) s..=("%4d"):format(h and math.round((h.Position-mid).Magnitude*100)-100 or 0) end o[#o+1]=s end end
a:Destroy() return table.concat(o,"\\n")'''}))); m.close()
