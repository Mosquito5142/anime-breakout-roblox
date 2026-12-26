"""orig_b6_upload.py <name> ... - uploads tex/<name>.png as new Image assets (Open Cloud through Studio), ids go to tex/ids.json"""
import os,sys,json,time
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
D=os.path.join(R,"tools","claude_runs","originality_batch6","tex"); f=os.path.join(D,"ids.json"); ids=json.load(open(f)) if os.path.exists(f) else {}
m=mcp_helper.MCP(); m.init(); T=mcp_helper.text_of
def js(t): return json.loads(t[t.index("{"):])
ops={}
for n in sys.argv[1:]:
    if n in ids: continue
    t=T(m.tool("open_cloud_invoke",{"method":"POST","endpoint":"/assets/v1/assets","scopes":["asset:read","asset:write"],
      "body":json.dumps({"request":{"assetType":"Model" if os.path.exists(os.path.join(D,n+".glb")) else "Image","displayName":n.replace("_"," ")+"","description":"Hero ball art","creationContext":{"creator":{"userId":"4168570635"}}}}),
      "files":[{"name":"fileContent","path":os.path.join(D,n+(".glb" if os.path.exists(os.path.join(D,n+".glb")) else ".png"))}]}))
    if "operationId" in t: ops[n]=js(t)["operationId"]
    else: print("FAIL",n,t[:500])
for _ in range(60):
    for n,o in list(ops.items()):
        r=js(T(m.tool("open_cloud_invoke",{"method":"GET","endpoint":"/assets/v1/operations/"+o,"scopes":["asset:read"]})))
        if r.get("done"): a=r["response"]; ids[n]=a["assetId"]; print(n,a["assetId"],a["moderationResult"]["moderationState"]); del ops[n]
    if not ops: break
    time.sleep(1)
json.dump(ids,open(f,"w"),indent=1); print("left",list(ops)); m.close()
