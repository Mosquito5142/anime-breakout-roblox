import os as _os; REPO_ROOT = _os.path.abspath(_os.path.join(_os.path.dirname(_os.path.abspath(__file__)), '..', '..'))  # repo root, works on any PC

import os, sys, json, time, base64
sys.path.insert(0, REPO_ROOT + r"\tools\studiomcp")
import mcp_helper

m = mcp_helper.MCP()
m.init()
time.sleep(2)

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

# Test screen_capture in Edit mode
sc = m.tool("screen_capture", {"datamodel_type": "Edit", "capture_id": "DiagEdit_1"})
res = sc.get("result", {})
content = res.get("content", [])
print("EDIT_CAPTURE_CONTENT_TYPES:", [(c.get("type"), c.get("mimeType"), len(c.get("data", c.get("text", "")))) for c in content])
for i, c in enumerate(content):
    if c.get("type") == "image":
        raw = base64.b64decode(c["data"])
        p = REPO_ROOT + r"\tools\claude_runs\diag_edit.png"
        open(p, "wb").write(raw)
        print("Saved", p, len(raw), "bytes")
    elif c.get("type") == "text":
        print("TEXT:", c["text"][:300])

m.close()

