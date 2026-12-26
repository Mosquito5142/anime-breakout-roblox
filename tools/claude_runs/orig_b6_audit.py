"""orig_b6_audit.py - read only: Studio is in Edit, no Neon in the batch 6 kit parts, every backup still there, nothing of ours left in Workspace"""
import os,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp'); import mcp_helper
m=mcp_helper.MCP(); m.init(); print(mcp_helper.text_of(m.tool("get_studio_state"))[:120])
print(mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":'''local o={} for _,b in game.ServerStorage:GetChildren() do if b.Name:find("Originality") then o[#o+1]=b.Name.." "..#b:GetChildren() end end
local n,k=0,0 for _,h in {"ShadowSovereign","ShadowSummoner","PolearmFighter","WindProdigy","SnowMaiden","GoldenDancer"} do for _,p in game.ReplicatedStorage.Kit:GetChildren() do if p.Name:sub(1,#h+1)==h.."_" then k+=1 if p.Material==Enum.Material.Neon then n+=1 end end end end
o[#o+1]="kit parts "..k.." neon "..n for _,p in workspace:GetChildren() do o[#o+1]="WS "..p.Name end return table.concat(o,"\\n")'''}))); m.close()
