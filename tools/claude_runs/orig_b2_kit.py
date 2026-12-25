"""orig_b2_kit.py - puts batch 2 into ReplicatedStorage.Kit: new TextureIDs on the original meshes and the add-on meshes. Can be run again."""
import os,sys,json,base64,numpy as np,zstandard
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp'); import mcp_helper
D=R+'/tools/claude_runs/originality_batch2/tex/'; ids=json.load(open(D+'ids.json')); parts=json.load(open(D+'parts.json'))
tex={}
for h in ("RoyalPrince","CheckeredBlade","CrimsonCaptain","SpottedSurgeon","StarDelinquent","GoldenNightLord"):
    for n in ("Body","Hair","EyesOpen","Foot","Sleeve","Gear","Stow","Blade"): tex[h+"_"+n]=ids[h]
for n in ("Blade","Stow","Gear","Foot"): tex["CheckeredBlade_"+n]=ids["CheckeredBlade_steel"]
for n in ("Blade","Stow","Gear"): tex["SpottedSurgeon_"+n]=ids["SpottedSurgeon_gear"]
tex["SpottedSurgeon_Hair"]=ids["SpottedSurgeon_cap"]; tex["SpottedSurgeon_Sleeve"]=ids["SpottedSurgeon_gear"]
add={n:dict(id=ids[n],tex=ids[v["hero"]],C=v["C"],size=v["size"]) for n,v in parts.items()}
m=mcp_helper.MCP(); m.init(); run=lambda c:mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c}))
print(run('''local H=game:GetService("HttpService") local tex,add=H:JSONDecode([==['''+json.dumps(tex)+''']==]),H:JSONDecode([==['''+json.dumps(add)+''']==])
local Kit,BK=game.ReplicatedStorage.Kit,game.ServerStorage["Backup_2026-12-25_OriginalityBatch2"] local o={}
for n,id in tex do local p=Kit:FindFirstChild(n) if p then assert(p.MeshId==BK[n].MeshId and p.Size==BK[n].Size,n) p.TextureID="rbxassetid://"..id end end
for n,a in add do
 local old=Kit:FindFirstChild(n) if old then old:Destroy() end
 local got=game:GetObjects("rbxassetid://"..a.id)[1] local p=got:IsA("MeshPart") and got or got:FindFirstChildWhichIsA("MeshPart",true)
 for _,d in p:GetChildren() do d:Destroy() end
 local s=Vector3.new(a.size[1],a.size[2],a.size[3]) o[#o+1]=n.." imported "..tostring(p.Size).." want "..tostring(s).." rot "..tostring(p.CFrame.Rotation==CFrame.identity)
 p.Size=s p.CFrame=BK.RoyalPrince_Body.CFrame p.Name,p.Material,p.Color,p.TextureID=n,Enum.Material.SmoothPlastic,Color3.new(1,1,1),"rbxassetid://"..a.tex
 p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,true
 p:SetAttribute("C",Vector3.new(a.C[1],a.C[2],a.C[3])) p.Parent=Kit if got~=p then got:Destroy() end
end game:GetService("ChangeHistoryService"):SetWaypoint("Originality batch 2 kit parts") return table.concat(o,"\\n")'''))
bad=0
for n in parts:
    t=run(f'''local e=game:GetService("AssetService"):CreateEditableMeshAsync(Content.fromUri(game.ReplicatedStorage.Kit["{n}"].MeshId)) local o={{}} for i,v in e:GetVertices() do if i%9==1 then local p=e:GetPosition(v) o[#o+1]=("%.4f,%.4f,%.4f"):format(p.X,p.Y,p.Z) end end
local f=e:GetFaces()[1] local u=e:GetUV(e:GetFaceUVs(f)[1]) e:Destroy() return table.concat(o," ").."|"..u.X..","..u.Y''')
    p,u=t.strip().split("|"); a=np.array([[float(x) for x in q.split(",")] for q in p.split()]); f=np.load(D+n+".npz")["f"]; b=f[...,:3].reshape(-1,3); b=b-(b.min(0)+b.max(0))/2; a=a*(np.ptp(b,0).max()/max(np.ptp(a,0).max(),1e-6) if abs(np.ptp(a,0).max()/np.ptp(b,0).max()-1)>.2 else 1)
    T={k:np.array([np.linalg.norm(b-q*np.array(k),axis=1).min() for q in a]).max() for k in ((1,1,1),(-1,1,-1),(-1,1,1),(1,1,-1))}; print({k:round(float(v),4) for k,v in T.items()}); d=T[(1,1,1)]; ok=d<.01; bad+=not ok; print(n,"vertices",len(a),"worst distance %.4f"%d,"uv",u,"" if ok else "BAD")
print("bad:",bad); m.close()
