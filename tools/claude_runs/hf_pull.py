"""hf_pull.py <k> <n> - อ่าน mesh+UV+normal และเท็กซ์เจอร์ของ <Hero>_Hair/_Body จาก Kit (อ่านอย่างเดียว) แบ่งงานเป็น n ส่วน"""
import base64,subprocess,numpy as np
from hf_lib import *
G=RAW+"geo/"
def unz(z): return subprocess.run(['node','-e','const c=[];process.stdin.on("data",d=>c.push(d)).on("end",()=>process.stdout.write(require("zlib").zstdDecompressSync(Buffer.concat(c))))'],input=z,capture_output=True,check=True).stdout
def mesh(m,name):
    out=[];i=0;N=None
    while N is None or i<N:
        t=lua(m,f'''local p=game.ReplicatedStorage.Kit["{name}"] local e=game:GetService("AssetService"):CreateEditableMeshAsync(Content.fromUri(p.MeshId)) local F=e:GetFaces() table.sort(F)
local a,b={i},math.min(#F,{i}+2000) local B=buffer.create((b-a)*96) local o=0
for i=a+1,b do local v=e:GetFaceVertices(F[i]) local u=e:GetFaceUVs(F[i]) local g=e:GetFaceNormals(F[i])
 for k=1,3 do local q=e:GetPosition(v[k]) local w=e:GetUV(u[k]) local r=e:GetNormal(g[k]) for _,x in {{q.X,q.Y,q.Z,w.X,w.Y,r.X,r.Y,r.Z}} do buffer.writef32(B,o,x) o+=4 end end end
local n=#F e:Destroy() local E=game:GetService("EncodingService") return n..";"..buffer.tostring(E:Base64Encode(E:CompressBuffer(B,Enum.CompressionAlgorithm.Zstd,9)))''').strip()
        a,z=t.split(";") if ";" in t[:12] else (None,t)
        if a is None: raise SystemExit(name+" "+t[:300])
        N=int(a); k=min(N-i,2000); out.append(np.frombuffer(unz(base64.b64decode(z)),'<f4').reshape(k,3,8)); i+=k
    return np.concatenate(out)
def tex(m,i,W=1024):
    a=np.zeros((W,W),'<u4'); y=0; n=128
    while y<W:
        n=min(n,W-y)
        t=lua(m,f'''local e=game:GetService("AssetService"):CreateEditableImageAsync(Content.fromAssetId({i})) if e.Size.X~={W} then return "SIZE "..tostring(e.Size) end local b=e:ReadPixelsBuffer(Vector2.new(0,{y}),Vector2.new({W},{n})) e:Destroy() local E=game:GetService("EncodingService") return buffer.tostring(E:Base64Encode(E:CompressBuffer(b,Enum.CompressionAlgorithm.Zstd,19)))''').strip()
        if t.startswith("SIZE"): raise SystemExit(t)
        try: a[y:y+n]=np.frombuffer(unz(base64.b64decode(t,validate=True)),'<u4').reshape(n,W); y+=n
        except Exception:
            n//=2
            if n<4: raise SystemExit("tex fail "+t[:200])
    return Image.fromarray(a.view('u1').reshape(W,W,4).copy(),"RGBA")
if __name__=="__main__":
    k,n=int(sys.argv[1]),int(sys.argv[2]); names=sys.argv[3:]; m=studio()
    for h in names[k::n]:
        P=h if "_" in h else h+"_Hair"
        t0=time.time(); info=json.loads(lua(m,f'local p=game.ReplicatedStorage.Kit["{P}"] local c=p:GetAttribute("C") return game.HttpService:JSONEncode({{size={{p.Size.X,p.Size.Y,p.Size.Z}},c={{c.X,c.Y,c.Z}},tex=p.TextureID,mesh=p.MeshId}})'))
        f=G+P
        if not os.path.exists(f+".npz"): np.savez_compressed(f+".npz",f=mesh(m,P),size=info["size"],C=info["c"])
        i=info["tex"].split("/")[-1].split("=")[-1]
        if i and not os.path.exists(G+i+".png"):
            W=int(float(lua(m,f'local e=game:GetService("AssetService"):CreateEditableImageAsync(Content.fromAssetId({i})) local w=e.Size.X e:Destroy() return w'))); tex(m,i,W).save(G+i+".png")
        json.dump(info,open(f+".json","w")); print(h,np.load(f+".npz")["f"].shape,i,f"{time.time()-t0:.0f}s",flush=True)
    m.close()
