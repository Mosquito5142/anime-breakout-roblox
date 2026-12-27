"""mn_sculpt.py [set...] : (re)build the Masked Book Ninja's sculpted shapes in the Kit from mn_sculpt.luau (Edit)"""
import sys,time; from cs_push import *
src=open("mn_sculpt.luau",encoding="utf-8").read(); m=mcp_helper.MCP(); m.init()
for s in sys.argv[1:] or ["kamui","star","head","body","armR","armL","wingR","wingL"]:
    t=time.time(); print(T(m.tool("execute_luau",{"datamodel_type":"Edit","code":src.replace("--SET--",s),"timeout":600},timeout=620)).strip()[:600],round(time.time()-t,1),"s",flush=True)
m.close()
