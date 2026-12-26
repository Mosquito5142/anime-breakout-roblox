# batch 6: reads the six hero atlases (PNG) and every part's triangles + UVs (npz) out of Studio, read only
import os,sys,numpy as np
from PIL import Image
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper,subprocess
def unz(z): return subprocess.run(['node','-e','const c=[];process.stdin.on("data",d=>c.push(d)).on("end",()=>process.stdout.write(require("zlib").zstdDecompressSync(Buffer.concat(c))))'],input=z,capture_output=True,check=True).stdout # this Python has no zstd, node does
D=R+'/tools/claude_runs/originality_batch6/tex/'
TEX=dict(ShadowSovereign=79746040168773,PolearmFighter=98426453603295,WindProdigy=84164512816046,SnowMaiden=119054344026497,GoldenDancer=133719455108673,ShadowSummoner=0)
m=mcp_helper.MCP(); m.init(); run=lambda c:mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c}))
W=1024
def pull(id_):
    a=np.zeros((W,W),'<u4'); y=0; n=64
    while y<W:
        n=min(n,W-y)
        t=run(f'''local e=game:GetService("AssetService"):CreateEditableImageAsync(Content.fromAssetId({id_}))
local b=e:ReadPixelsBuffer(Vector2.new(0,{y}),Vector2.new({W},{n})) e:Destroy()
local z=game:GetService("EncodingService"):CompressBuffer(b,Enum.CompressionAlgorithm.Zstd,19)
return buffer.tostring(game:GetService("EncodingService"):Base64Encode(z))''').strip()
        try:
            import base64; z=base64.b64decode(t,validate=True)
            raw=unz(z)
            a[y:y+n]=np.frombuffer(raw,'<u4').reshape(n,W); y+=n
        except Exception as ex:
            n//=2
            if n<1: raise SystemExit("fail %s %s"%(ex,t[:300]))
    return Image.fromarray(a.view('u1').reshape(W,W,4),"RGBA")
def mesh(part):
    import base64
    dec=lambda z,n:unz(z)
    out=[];i=0;N=None
    while N is None or i<N:
        t=run(f'''local p=game.ServerStorage["Backup_2026-12-25_OriginalityBatch6"]["{part}"]
local e=game:GetService("AssetService"):CreateEditableMeshAsync(Content.fromUri(p.MeshId)) local F=e:GetFaces() table.sort(F)
local a,b={i},math.min(#F,{i}+2500) local B=buffer.create((b-a)*60) local o=0
for i=a+1,b do local v=e:GetFaceVertices(F[i]) local u=e:GetFaceUVs(F[i])
 for k=1,3 do local q=e:GetPosition(v[k]) local w=e:GetUV(u[k]) for _,x in {{q.X,q.Y,q.Z,w.X,w.Y}} do buffer.writef32(B,o,x) o+=4 end end end
local n=#F local s=e:GetSize() e:Destroy() local E=game:GetService("EncodingService")
return n..";"..s.X..","..s.Y..","..s.Z..";"..buffer.tostring(E:Base64Encode(E:CompressBuffer(B,Enum.CompressionAlgorithm.Zstd,9)))''').strip()
        try: a,s,z=t.split(";")
        except ValueError: raise SystemExit(part+t[:300])
        N=int(a); k=min(N-i,2500); out.append(np.frombuffer(dec(base64.b64decode(z),k*60),'<f4').reshape(k,3,5)); i+=k
    return np.concatenate(out)
parts=run('local o={} for _,p in game.ServerStorage["Backup_2026-12-25_OriginalityBatch6"]:GetChildren() do o[#o+1]=("%s|%s"):format(p.Name,tostring(p:GetAttribute("C"))) end return table.concat(o,"\\n")').split("\n")
me=sys.argv[1]
for h,i in ({me:TEX[me]} if TEX[me] else {}).items():
    if not os.path.exists(D+f"src_{h}.png"): pull(i).save(D+f"src_{h}.png"); print(h,"ok",flush=True)
for q in parts:
    n,c=q.strip().split("|")
    if not n.startswith(me+"_") or (n.endswith("_Body") and not TEX[me]): continue
    if not os.path.exists(D+n+".npz"): f=mesh(n); np.savez_compressed(D+n+".npz",f=f,C=np.array([float(x) for x in c.split(",")])); print(n,f.shape,f[...,3:].min((0,1)),f[...,3:].max((0,1)),flush=True)
m.close()
