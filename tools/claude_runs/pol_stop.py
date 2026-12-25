import os,sys,time
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','studiomcp'))
import mcp_helper
m=mcp_helper.MCP(); m.init(); print(mcp_helper.text_of(m.tool("start_stop_play",{"is_start":False},60))[:100])
for _ in range(30):
    if "Client" not in mcp_helper.text_of(m.tool("get_studio_state")): break
    time.sleep(.3)
m.close()
