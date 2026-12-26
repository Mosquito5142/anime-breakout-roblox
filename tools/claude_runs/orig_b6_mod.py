"""orig_b6_mod.py - read only: moderation state of every batch 6 asset"""
import os,sys,json,re
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp'); import mcp_helper
ids=json.load(open(R+'/tools/claude_runs/originality_batch6/tex/ids.json')); m=mcp_helper.MCP(); m.init(); n=0
for k,i in ids.items():
    t=mcp_helper.text_of(m.tool("open_cloud_invoke",{"method":"GET","endpoint":"/assets/v1/assets/"+str(i),"scopes":["asset:read"]})); s=re.search(r'"moderationState":\s*"(\w+)"',t); s=s.group(1) if s else t[:120]; n+=s=="Approved"
    if s!="Approved": print(k,i,s)
print("approved",n,"of",len(ids)); m.close()
