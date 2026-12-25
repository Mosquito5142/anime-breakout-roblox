# reads a texture out of Studio (read only) into a PNG
import os,sys,base64
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..'))
sys.path.insert(0,R+r'\tools\studiomcp')
import mcp_helper
from PIL import Image
OUT=R+r'\tools\claude_runs\originality_batch1\tex'
m=mcp_helper.MCP(); m.init()
for id_ in (106194625602876,79602501288371):
    W=512 if id_==106194625602876 else 1024
    img=Image.new("RGBA",(W,W)); px=img.load(); y=0
    while y<W:
        n=64
        code=f'''local e=game:GetService("AssetService"):CreateEditableImageAsync(Content.fromAssetId({id_}))
local b=e:ReadPixelsBuffer(Vector2.new(0,{y}),Vector2.new({W},{n})) e:Destroy()
local out={{}} local last=nil
for y=0,{n}-1 do local r={{}} local c,k=nil,0
 for x=0,{W}-1 do local v=buffer.readu32(b,(y*{W}+x)*4) if v==c then k+=1 else if c then r[#r+1]=c..","..k end c,k=v,1 end end
 r[#r+1]=c..","..k local s=table.concat(r," ") if s==last then out[#out+1]="=" else out[#out+1]=s last=s end end
return table.concat(out,"\\n")'''
        while True:
            c=code.replace("Vector2.new(%d,64)"%W,"Vector2.new(%d,%d)"%(W,n)).replace("for y=0,64-1","for y=0,%d-1"%n)
            t=mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c}))
            rows=t.strip().split("\n")
            try:
                assert len(rows)==n
                dec=[]
                for r in rows:
                    if r=="=": dec.append(dec[-1]); continue
                    L=[]
                    for q in r.split(" "):
                        a,b=q.split(","); L+= [int(a)]*int(b)
                    assert len(L)==W; dec.append(L)
                break
            except Exception as ex:
                n//=2
                if n==0: print("fail",y,t[:300]); sys.exit(1)
        for j,L in enumerate(dec):
            for x,v in enumerate(L): px[x,y+j]=(v&255,v>>8&255,v>>16&255,v>>24&255)
        y+=n
    img.save(f"{OUT}\\src_{id_}.png"); print(id_,"ok")
m.close()
