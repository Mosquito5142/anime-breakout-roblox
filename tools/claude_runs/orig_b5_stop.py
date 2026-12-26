import os,sys,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp'); import mcp_helper
m=mcp_helper.MCP(); m.init()
if "Client" in mcp_helper.text_of(m.tool("get_studio_state")): m.tool("start_stop_play",{"is_start":False},40)
m.close()
