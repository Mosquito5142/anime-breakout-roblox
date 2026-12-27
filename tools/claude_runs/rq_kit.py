"""rq_kit.py : makes ReplicatedStorage.Kit.SteamSkin (Edit): one SurfaceAppearance per skin texture. Existing Kit parts are not changed. Safe to run again."""
from cs_push import *
m=mcp_helper.MCP(); m.init()
print(T(m.tool("execute_luau",{"datamodel_type":"Edit","code":'''local w=workspace:FindFirstChild("__RQ") if w then w:Destroy() end local K=game.ReplicatedStorage.Kit local o=K:FindFirstChild("SteamSkin") if o then o:Destroy() end
local f=Instance.new("Folder") f.Name="SteamSkin" local out={}
for n,src in {Body="Sun_Body",Limb="Hand_Fair"} do local s=Instance.new("SurfaceAppearance") s.Name=n s.AlphaMode=Enum.AlphaMode.Overlay s.ColorMap=K[src].TextureID s.Color=Color3.new(1,.52,.62) s.Parent=f table.insert(out,n.." "..s.ColorMap) end
f.Parent=K return table.concat(out,"\\n")'''},timeout=30))); m.close()
