import cs_push
from cs_push import mcp_helper
m=mcp_helper.MCP(); m.init()
print(mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":'''local d=Instance.new("Folder") d.Name="FoxTemp" d.Parent=workspace
local s=game.StarterPlayer.StarterPlayerScripts.Client.SpiritFoxRig:Clone() local r=require(s) s:Destroy() local x=r.new(d) x:Pose(CFrame.new(0,302,0),1.3,1.3,{jaw=1})
local o={} for i,q in x.pieces do if i<6 then table.insert(o,tostring(q.p.Position).." "..tostring(q.p.Size).." "..tostring(q.p.Parent)) end end task.wait(.3) table.insert(o,"later "..tostring(x.pieces[1].p.Position)) d:Destroy()
local L=game.Lighting table.insert(o,"fog "..L.FogEnd.." "..tostring(L:FindFirstChildOfClass("Atmosphere")).." cam "..tostring(workspace.CurrentCamera.CFrame.Position).." destroyY "..workspace.FallenPartsDestroyHeight) return table.concat(o,"\\n")'''},timeout=60))); m.close()
