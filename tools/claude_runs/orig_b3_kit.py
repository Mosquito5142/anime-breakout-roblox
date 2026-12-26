"""orig_b3_kit.py - puts batch 3 into ReplicatedStorage.Kit: new TextureIDs / colours on the original meshes, the add-on meshes, and the
prodigy's body with the scar bump shaved flush. Can be run again: everything starts from the backup, which is never written."""
import os,sys,json,numpy as np
from scipy.spatial import cKDTree
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp'); import mcp_helper
D=R+'/tools/claude_runs/originality_batch3/tex/'; ids=json.load(open(D+'ids.json')); parts=json.load(open(D+'parts.json')); use=json.load(open(D+'tex_use.json'))
tex={h+"_"+n:ids[use[h].get(n,h)] for h in ("OrangeReaper","SpinningCaptain","SpikyAngler","HauntedSwordsman") for n in ("Body","Hair","EyesOpen","Foot","Sleeve","Gear","Stow","Blade")}
add={n:dict(id=ids[n],tex=ids[v["hero"]],C=v["C"],size=v["size"]) for n,v in parts.items()}
m=mcp_helper.MCP(); m.init(); run=lambda c:mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c}))
print(run('''local H=game:GetService("HttpService") local tex,add=H:JSONDecode([==['''+json.dumps(tex)+''']==]),H:JSONDecode([==['''+json.dumps(add)+''']==])
local Kit,BK=game.ReplicatedStorage.Kit,game.ServerStorage["Backup_2026-12-25_OriginalityBatch3"] local o={}
for n,id in tex do local p=Kit:FindFirstChild(n) if p then assert(p.MeshId==BK[n].MeshId and p.Size==BK[n].Size,n) p.TextureID="rbxassetid://"..id end end
Kit.FrostfireProdigy_Hair.Color=Color3.fromHex("BFE3F5") Kit.FrostfireProdigy_HairL.Color=Color3.fromHex("E89A3A") Kit.GoldenChampion_Hair.Color=Color3.fromHex("FFD23B")
for n,a in add do
 local old=Kit:FindFirstChild(n) if old then old:Destroy() end
 local got=game:GetObjects("rbxassetid://"..a.id)[1] local p=got:IsA("MeshPart") and got or got:FindFirstChildWhichIsA("MeshPart",true)
 for _,d in p:GetChildren() do d:Destroy() end
 p.Size=Vector3.new(a.size[1],a.size[2],a.size[3]) p.CFrame=BK.OrangeReaper_Body.CFrame p.Name,p.Material,p.Color,p.TextureID=n,Enum.Material.SmoothPlastic,Color3.new(1,1,1),"rbxassetid://"..a.tex
 p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,true
 p:SetAttribute("C",Vector3.new(a.C[1],a.C[2],a.C[3])) p.Parent=Kit if got~=p then got:Destroy() end
end
-- the scar: a red bump at lat -3..14, 15..38 degrees to his left. The kit is stored turned half round: his front is +Z, his left +X
local src=BK.FrostfireProdigy_Body local C=src:GetAttribute("C") local mid=src.CFrame*CFrame.new(-(Vector3.new(-C.X,C.Y,-C.Z)))
local skin=src.Color local a=math.rad(25) local dir=Vector3.new(math.sin(a),.09,math.cos(a)).Unit
local block=Instance.new("Part") block.Size=Vector3.new(.62,.62,.3) block.Color=skin block.Material=Enum.Material.SmoothPlastic block.CFrame=mid*CFrame.lookAt(dir*1.06,dir*2) block.Parent=workspace
local ball=Instance.new("Part") ball.Shape=Enum.PartType.Ball ball.Size=Vector3.one*1.985 ball.Color=skin ball.Material=Enum.Material.SmoothPlastic ball.CFrame=mid ball.Parent=workspace
local ok,e=pcall(function()
 local cutter=block:SubtractAsync({ball}) cutter.UsePartColor=false cutter.Parent=workspace
 local body=src:Clone() body.Parent=workspace local new=body:SubtractAsync({cutter}) body:Destroy() cutter:Destroy()
 o[#o+1]="body "..tostring(src.Size).." -> "..tostring(new.Size).." tris "..new.TriangleCount.." of "..src.TriangleCount.." moved "..tostring((new.Position-src.Position).Magnitude)
 new.Name=src.Name new.UsePartColor=false new.Color=src.Color new.Material=src.Material new.Anchored,new.CanCollide,new.CanTouch,new.CanQuery,new.CastShadow=src.Anchored,src.CanCollide,src.CanTouch,src.CanQuery,src.CastShadow
 for k,v in src:GetAttributes() do new:SetAttribute(k,v) end
 Kit.FrostfireProdigy_Body:Destroy() new.Parent=Kit end) block:Destroy() ball:Destroy() o[#o+1]="scar "..tostring(ok).." "..tostring(e)
game:GetService("ChangeHistoryService"):SetWaypoint("Originality batch 3 kit parts") return table.concat(o,"\\n")'''))
bad=0
for n in parts:
    t=run(f'''local e=game:GetService("AssetService"):CreateEditableMeshAsync(Content.fromUri(game.ReplicatedStorage.Kit["{n}"].MeshId)) local o={{}} for i,v in e:GetVertices() do if i%25==1 then local p=e:GetPosition(v) o[#o+1]=("%.4f,%.4f,%.4f"):format(p.X,p.Y,p.Z) end end e:Destroy() return table.concat(o," ")''')
    a=np.array([[float(x) for x in q.split(",")] for q in t.split()]); b=np.load(D+n+".npz")["f"][...,:3].reshape(-1,3); b=b-(b.min(0)+b.max(0))/2
    tr=cKDTree(b); e={k:tr.query(a*np.array(k))[0].max() for k in ((1,1,1),(-1,1,-1))}
    want=(-1,1,-1) if (n[:6] in("Golden","Frostf") or n.endswith("_Ring")) else (1,1,1); ok=e[want]<.01; bad+=not ok; print(n,"err %.4f"%e[want],"turned %.3f"%e[(-want[0],1,-want[2])],"ok" if ok else "BAD")
print("bad",bad); m.close()
