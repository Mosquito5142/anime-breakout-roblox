"""orig_b6_probe.py - read only: how proud the old Union body of the Shadow Beast Summoner is, latitude by longitude"""
import os,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp'); import mcp_helper
m=mcp_helper.MCP(); m.init()
print(mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":'''local o={} local p=game.ServerStorage["Backup_2026-12-25_OriginalityBatch6"].ShadowSummoner_Body:Clone() p.CanQuery=true p.CanCollide=true p.Anchored=true p.CFrame=CFrame.new(3000,900,0)*CFrame.Angles(0,math.pi,0) p.Parent=workspace task.wait(.5)
local rp=RaycastParams.new() rp.FilterType=Enum.RaycastFilterType.Include rp.FilterDescendantsInstances={p} local mid=p.Position-p:GetAttribute("C")*Vector3.new(1,1,1)
for lat=60,-84,-6 do local s=("%4d:"):format(lat) for lon=0,350,10 do local x,y=math.rad(lat),math.rad(lon) local d=Vector3.new(math.cos(x)*math.sin(y),math.sin(x),-math.cos(x)*math.cos(y)) local h=workspace:Raycast(mid+d*3,-d*3,rp) s..=("%4d"):format(h and math.round((h.Position-mid).Magnitude*100)-100 or 0) end o[#o+1]=s end p:Destroy() return table.concat(o,"\\n")'''}))); m.close()
