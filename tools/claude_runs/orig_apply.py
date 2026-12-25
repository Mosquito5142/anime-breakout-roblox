import os,sys,json
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
ids=json.load(open(R+"/tools/claude_runs/originality_batch1/tex/ids.json"))
m=mcp_helper.MCP(); m.init(); c=open(R+"/tools/claude_runs/orig_build.luau",encoding="utf-8").read().replace("@EYES@",ids["TriplePirate_eyes"])
print(mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c}))); m.close()
