"""or_mask.py [x y z] : (re)build the half-mask in the Kit from or_mask.luau and photograph it on the bench"""
import sys,base64; from cs_push import *
m=mcp_helper.MCP(); m.init()
print(T(m.tool("execute_luau",{"datamodel_type":"Edit","code":open("or_mask.luau",encoding="utf-8").read(),"timeout":60},timeout=80)))
for i,p in enumerate(([-3,401,-12],[-9,402,-8])):
    for c in m.tool("screen_capture",{"datamodel_type":"Edit","capture_id":"mask","camera_position":p,"look_at_position":[0,401,0]},timeout=40)["result"]["content"]:
        if c.get("type")=="image": open(f"orange_reaper_rework/_mask{i}.jpg","wb").write(base64.b64decode(c["data"]))
m.close()
