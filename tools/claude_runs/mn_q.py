"""mn_q.py "<luau>" [Edit|Client|Server] : run a line in Studio and print what it returns"""
import sys
from cs_push import mcp_helper
m=mcp_helper.MCP(); m.init(); print(mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":sys.argv[2] if len(sys.argv)>2 else "Edit","code":sys.argv[1],"timeout":40},timeout=60))); m.close()
