import os as _os; REPO_ROOT = _os.path.abspath(_os.path.join(_os.path.dirname(_os.path.abspath(__file__)), '..', '..'))  # repo root, works on any PC

import os, sys, json
sys.path.insert(0, REPO_ROOT + r"\tools\studiomcp")
import mcp_helper

m = mcp_helper.MCP()
m.init()
tools = m.call("tools/list", {}, 30)
print("TOOLS:", [t["name"] for t in tools["result"]["tools"]])
for t in tools["result"]["tools"]:
    if any(k in t["name"] for k in ("capture", "video", "screen", "play", "save", "console")):
        print("  TOOL:", t["name"], json.dumps(t.get("inputSchema", {}).get("properties", {}), ensure_ascii=False))

luau = '''
local s = settings().Rendering
local kit = game:GetService("ReplicatedStorage"):FindFirstChild("Kit")
local parts = {SpinningCaptain={}, StarDelinquent={}, ShadowSovereign={}}
if kit then
  for _, c in ipairs(kit:GetChildren()) do
    for k, tbl in pairs(parts) do
      if string.sub(c.Name, 1, #k + 1) == k .. "_" then
        table.insert(tbl, c.Name)
      end
    end
  end
end
return string.format("Gfx=%s Q=%s EQ=%s | SC=%s | SD=%s | SS=%s",
  tostring(s.GraphicsMode), tostring(s.QualityLevel), tostring(s.EditQualityLevel),
  table.concat(parts.SpinningCaptain, ","),
  table.concat(parts.StarDelinquent, ","),
  table.concat(parts.ShadowSovereign, ","))
'''
r = m.tool("execute_luau", {"datamodel_type": "Edit", "code": luau})
print("STUDIO_STATE:", mcp_helper.text_of(r))
m.close()

