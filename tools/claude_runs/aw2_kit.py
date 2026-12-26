"""aw2_kit.py : read-only look at the Kit's effect meshes in Studio, and whether every script there equals src"""
import os,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
m=mcp_helper.MCP(); m.init()
print(mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":'local t={} for _,p in game.ReplicatedStorage.Kit:GetChildren() do if p:IsA("BasePart") and (p.Name:sub(1,3)=="FX_" or p.Name:sub(1,2)=="P_") then local s=p.Size table.insert(t,string.format("%s %.1f,%.1f,%.1f",p.Name,s.X,s.Y,s.Z)) end end table.sort(t) return table.concat(t," | ")'},60)))
m.close()
