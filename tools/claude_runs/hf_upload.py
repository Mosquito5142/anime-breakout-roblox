"""hf_upload.py - อัปโหลด hairfix_raw/geo/*_tex.png เป็น Image (เจ้าของเดียวกับของเดิม) เก็บเลขลง hf_ids.json"""
import glob; from hf_lib import *
f=R+"/tools/claude_runs/hf_ids.json"; ids=json.load(open(f)) if os.path.exists(f) else {}
m=studio(); js=lambda t:json.loads(t[t.index("{"):]); ops={}; t0=time.time()
for p in sorted(glob.glob(RAW+"geo/*_tex.png")):
    n=os.path.basename(p)[:-8]
    if n in ids or (len(sys.argv)>1 and n not in sys.argv[1:]): continue
    t=T(m.tool("open_cloud_invoke",{"method":"POST","endpoint":"/assets/v1/assets","scopes":["asset:read","asset:write"],"body":json.dumps({"request":{"assetType":"Image","displayName":n.replace("_"," "),"description":"Hero ball art","creationContext":{"creator":{"userId":"4168570635"}}}}),"files":[{"name":"fileContent","path":os.path.normpath(p)}]},timeout=40))
    if "operationId" in t: ops[n]=js(t)["operationId"]
    else: print("FAIL",n,t[:400]); break
while ops and time.time()-t0<50:
    for n,o in list(ops.items()):
        r=js(T(m.tool("open_cloud_invoke",{"method":"GET","endpoint":"/assets/v1/operations/"+o,"scopes":["asset:read"]},timeout=20)))
        if r.get("done"): a=r["response"]; ids[n]=a["assetId"]; print(n,a["assetId"],a["moderationResult"]["moderationState"]); del ops[n]
    json.dump(ids,open(f,"w"),indent=1); time.sleep(.5)
print("left",ops,f"{time.time()-t0:.0f}s"); m.close()
