"""orig_b4_probe.py - read only: where the mouths and eyes sit, and the headband of the masked ninja (radius per latitude/longitude)"""
import os,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp'); import mcp_helper
m=mcp_helper.MCP(); m.init()
print(mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":'''local o={} local K=game.ReplicatedStorage.Kit
for _,n in {"Sun_MouthSmirk","Sun_MouthGrin","Sun_MouthOpen","Sun_MouthBlow","Orbit_EyesOpen","Sun_EyesOpen","Crane_EyesOpen","Lantern_EyesOpen"} do local p=K[n] local C=p:GetAttribute("C") o[#o+1]=("%s x %.2f y %.2f..%.2f z -%.2f..-%.2f"):format(n,p.Size.X,C.Y-p.Size.Y/2,C.Y+p.Size.Y/2,-C.Z-p.Size.Z/2,-C.Z+p.Size.Z/2) end
local p=K.MaskedNinja_Body:Clone() p.CanQuery=true p.CFrame=CFrame.new(3000,900,0)*CFrame.Angles(0,math.pi,0) p.Parent=workspace task.wait(.3)
local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={p} local mid=p.Position-p:GetAttribute("C")
for lat=54,-6,-4 do local s=("%4d:"):format(lat) for lon=0,350,10 do local a,b=math.rad(lat),math.rad(lon) local d=Vector3.new(math.cos(a)*math.sin(b),math.sin(a),-math.cos(a)*math.cos(b)) local h=workspace:Raycast(mid+d*3,-d*3,rp) local v=h and math.round((h.Position-mid).Magnitude*100)-100 or 0 s..=("%4d"):format(v) end o[#o+1]=s end p:Destroy() return table.concat(o,"\\n")'''}))); m.close()
