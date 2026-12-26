"""orig_b4_eyes.py - the chef's eyes with auburn brows: reads the Orbit eye texture (read only) and re-hues only its blond pixels -> tex/FlameChef_eyes.png"""
import os,sys,base64,numpy as np,cv2
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp'); import mcp_helper
D=R+'/tools/claude_runs/originality_batch4/tex/'; m=mcp_helper.MCP(); m.init(); run=lambda c:mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c})).strip()
E='local p=game.ReplicatedStorage.Kit.Orbit_EyesOpen local e=game:GetService("AssetService"):CreateEditableImageAsync(Content.fromUri(p.TextureID)) '
info=run(E+'local s=e.Size e:Destroy() return s.X..","..s.Y..","..p.ClassName..","..p.TextureID..","..p.Color:ToHex()'); print(info); W,H=map(int,info.split(",")[:2]); n=max(1,60000//(W*4)); L=[]
for y in range(0,H,n): k=min(n,H-y); L.append(np.frombuffer(base64.b64decode(run(E+f'local b=e:ReadPixelsBuffer(Vector2.new(0,{y}),Vector2.new({W},{k})) e:Destroy() return buffer.tostring(game:GetService("EncodingService"):Base64Encode(b))')),np.uint8).reshape(k,W,4))
m.close(); a=np.concatenate(L)[...,[2,1,0,3]].copy(); cv2.imwrite(D+"src_Orbit_eyes.png",a); hsv=cv2.cvtColor(a[...,:3],cv2.COLOR_BGR2HSV).astype(int)
k=(hsv[...,0]>12)&(hsv[...,0]<34)&(hsv[...,1]>70)&(hsv[...,2]>90); k[:320]=False; k[384:]=False; k[:,:192]=False; print("blond pixels",k.sum(),"of",W*H,"mean",a[k][:,:3].mean(0)[::-1])
v=hsv[...,2]/255.; new=np.array([0x26,0x40,0x78])[None,None]*np.clip(v[...,None]*1.1,0,1.15); a[...,:3]=np.where(k[...,None],np.clip(new,0,255),a[...,:3]); cv2.imwrite(D+"FlameChef_eyes.png",a)
bg=lambda x:(x[...,:3]*(x[...,3:]/255.)+190*(1-x[...,3:]/255.)).astype(np.uint8); cv2.imwrite(D+"_eyes.jpg",np.hstack([bg(cv2.imread(D+f,cv2.IMREAD_UNCHANGED)) for f in ("src_Orbit_eyes.png","FlameChef_eyes.png")]))
