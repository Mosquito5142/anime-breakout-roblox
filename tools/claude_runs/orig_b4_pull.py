# batch 4: these heroes have no atlas; reads every MeshPart's triangles + UVs (npz) out of Studio, read only
import os,sys,numpy as np
from PIL import Image
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper
D=R+'/tools/claude_runs/originality_batch4/tex/'
m=mcp_helper.MCP(); m.init(); run=lambda c:mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c}))
W=1024
def mesh(part):
    import base64
    out=[];i=0;N=None
    while N is None or i<N:
        t=run(f'''local p=game.ServerStorage["Backup_2026-12-25_OriginalityBatch4"]["{part}"]
local e=game:GetService("AssetService"):CreateEditableMeshAsync(Content.fromUri(p.MeshId)) local F=e:GetFaces() table.sort(F)
local a,b={i},math.min(#F,{i}+900) local B=buffer.create((b-a)*60) local o=0
for i=a+1,b do local v=e:GetFaceVertices(F[i]) local u=e:GetFaceUVs(F[i])
 for k=1,3 do local q=e:GetPosition(v[k]) local w=e:GetUV(u[k]) for _,x in {{q.X,q.Y,q.Z,w.X,w.Y}} do buffer.writef32(B,o,x) o+=4 end end end
local n=#F local s=e:GetSize() e:Destroy() local E=game:GetService("EncodingService")
return n..";"..s.X..","..s.Y..","..s.Z..";"..buffer.tostring(E:Base64Encode(B))''').strip()
        try: a,s,z=t.split(";")
        except ValueError: raise SystemExit(part+t[:300])
        N=int(a); k=min(N-i,900); out.append(np.frombuffer(base64.b64decode(z),'<f4').reshape(k,3,5)); i+=k
    return np.concatenate(out)
parts=run('local o={} for _,p in game.ServerStorage["Backup_2026-12-25_OriginalityBatch4"]:GetChildren() do o[#o+1]=("%s|%s"):format(p.Name,tostring(p:GetAttribute("C"))) end return table.concat(o,"\\n")').split("\n")
for q in parts:
    n,c=q.strip().split("|")
    if n.endswith("_Body") or os.path.exists(D+"src_"+n+".npz"): continue
    f=mesh(n); np.savez_compressed(D+"src_"+n+".npz",f=f,C=np.array([float(x) for x in c.split(",")])); print(n,f.shape,f[...,:3].min((0,1)),f[...,:3].max((0,1)),f[...,3:].min((0,1)),f[...,3:].max((0,1)),flush=True)
m.close()
