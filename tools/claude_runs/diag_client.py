import os as _os; REPO_ROOT = _os.path.abspath(_os.path.join(_os.path.dirname(_os.path.abspath(__file__)), '..', '..'))  # repo root, works on any PC

import os, sys, json, time, base64
sys.path.insert(0, REPO_ROOT + r"\tools\studiomcp")
import mcp_helper

m = mcp_helper.MCP()
m.init()
time.sleep(2)

print("Starting play...")
r = m.tool("start_stop_play", {"is_start": True})
print("START:", mcp_helper.text_of(r)[:200])
time.sleep(4)

sc = m.tool("screen_capture", {"datamodel_type": "Client", "capture_id": "DiagClient_1"})
for c in sc.get("result", {}).get("content", []):
    if c.get("type") == "image":
        raw = base64.b64decode(c["data"])
        p = REPO_ROOT + r"\tools\claude_runs\diag_client.jpg"
        open(p, "wb").write(raw)
        print("Saved client capture:", p, len(raw), "bytes")
    elif c.get("type") == "text":
        print("CLIENT TEXT:", c["text"][:200])

# Also test video_capture briefly (2s)
vc1 = m.tool("video_capture", {"datamodel_type": "Client", "is_start": True})
print("VC START:", mcp_helper.text_of(vc1)[:300])
time.sleep(2.5)
vc2 = m.tool("video_capture", {"datamodel_type": "Client", "is_start": False})
print("VC STOP:", mcp_helper.text_of(vc2)[:600])

r2 = m.tool("start_stop_play", {"is_start": False})
print("STOP:", mcp_helper.text_of(r2)[:200])
m.close()

