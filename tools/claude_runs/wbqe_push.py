"""wbqe_push.py : the three scripts of the WallBreaker Q/E rework, src -> Studio (Edit), compile-checked"""
from cs_push import *
F["Roster"]=(S,"Shared",""); F["HeroPowers"]=(S,"Shared",""); F["AnimeScenesWallBreaker"]=(C,"Client","")
m=mcp_helper.MCP(); m.init(); push(m,sys.argv[1:] or ["Roster","HeroPowers","AnimeScenesWallBreaker"]); m.close()
