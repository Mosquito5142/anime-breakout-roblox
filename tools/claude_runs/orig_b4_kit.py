"""orig_b4_kit.py - puts batch 4 into ReplicatedStorage.Kit: hair colours, the outfit meshes, the re-coloured hat / hair / fan, and the old Union
bodies with their collars, beads, belts and headband cut flush to the ball. Can be run again: everything starts from the backup, which is never written."""
import os,sys,json,numpy as np
from scipy.spatial import cKDTree
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp'); import mcp_helper
D=R+'/tools/claude_runs/originality_batch4/tex/'; ids=json.load(open(D+'ids.json')); parts=json.load(open(D+'parts.json'))
add={n:dict(id=ids[n],tex=ids[v["hero"]],C=v["C"],size=v["size"]) for n,v in parts.items()}
for n in ("FlameChef_Hair","BlazingBrother_Hat","CrimsonMoon_Hair","CrimsonMoon_Gunbai"): add[n]["same"]=True
hair=dict(MaskedNinja="9C95B5",CrimsonAvenger="1C2B5A",PinkBrawler="F07F92")
m=mcp_helper.MCP(); m.init(); run=lambda c:mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c}))
print(run('''local H=game:GetService("HttpService") local add,hair=H:JSONDecode([==['''+json.dumps(add)+''']==]),H:JSONDecode([==['''+json.dumps(hair)+''']==])
local eyes='''+ids["FlameChef_eyes"]+''' local Kit,BK=game.ReplicatedStorage.Kit,game.ServerStorage["Backup_2026-12-25_OriginalityBatch4"] local o={}
for h,c in hair do local p=Kit[h.."_Hair"] assert(p.MeshId==BK[p.Name].MeshId) p.Color=Color3.fromHex(c) end
do local e=Kit:FindFirstChild("FlameChef_EyesOpen") if e then e:Destroy() end e=Kit.Orbit_EyesOpen:Clone() e.Name="FlameChef_EyesOpen" e.TextureID="rbxassetid://"..eyes e.Parent=Kit end
for n,a in add do
 local got=game:GetObjects("rbxassetid://"..a.id)[1] local p=got:IsA("MeshPart") and got or got:FindFirstChildWhichIsA("MeshPart",true)
 for _,d in p:GetChildren() do d:Destroy() end
 local C=Vector3.new(a.C[1],a.C[2],a.C[3]) p.Size=Vector3.new(a.size[1],a.size[2],a.size[3])
 if a.same then local b=BK[n] assert((b.Size-p.Size).Magnitude<.01 and (b:GetAttribute("C")-C).Magnitude<.01,n.." moved") p.Size,C=b.Size,b:GetAttribute("C") end
 p.CFrame=BK.FlameChef_Body.CFrame p.Name,p.Material,p.Color,p.TextureID=n,Enum.Material.SmoothPlastic,Color3.new(1,1,1),"rbxassetid://"..a.tex
 p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=true,false,false,false,true
 p:SetAttribute("C",C) local old=Kit:FindFirstChild(n) if old then old:Destroy() end p.Parent=Kit if got~=p then got:Destroy() end
end
-- the kit is stored turned half round; the ball sits at -C. Everything prouder than the ball goes, below "top", but the ears stay
for _,h in {"FlameChef","BlazingBrother","MaskedNinja","CrimsonAvenger","CrimsonMoon","PinkBrawler"} do
 local src=BK[h.."_Body"] local C=src:GetAttribute("C") local at=CFrame.new(0,600,0) local top=h=="MaskedNinja" and 1.4 or h=="BlazingBrother" and -.28 or -.05
 local tmp={} local function piece(size,off,ball) local p=Instance.new("Part") if ball then p.Shape=Enum.PartType.Ball end p.Size=size p.Anchored=true p.Color=src.Color p.Material=Enum.Material.SmoothPlastic p.CFrame=at*CFrame.new(off) p.Parent=workspace tmp[#tmp+1]=p return p end
 local ok,e=pcall(function()
  local block=piece(Vector3.new(3,top+1.4,3),Vector3.new(0,(top-1.4)/2,0))
  local cutter=block:SubtractAsync({piece(Vector3.one*1.985,Vector3.zero,true),piece(Vector3.one*.57,Vector3.new(.88,0,0),true),piece(Vector3.one*.57,Vector3.new(-.88,0,0),true)}) cutter.UsePartColor=false cutter.Parent=workspace tmp[#tmp+1]=cutter
  local body=src:Clone() body.CFrame=at*CFrame.new(-C.X,C.Y,-C.Z) body.Parent=workspace tmp[#tmp+1]=body
  local new=body:SubtractAsync({cutter}) local p=at:PointToObjectSpace(new.Position)
  o[#o+1]=h.." body "..tostring(src.Size).." -> "..tostring(new.Size).." tris "..src.TriangleCount.." -> "..new.TriangleCount
  new.Name=src.Name new.UsePartColor=false new.Color=src.Color new.Material=src.Material new.Anchored,new.CanCollide,new.CanTouch,new.CanQuery,new.CastShadow=true,src.CanCollide,src.CanTouch,src.CanQuery,src.CastShadow
  for k,v in src:GetAttributes() do new:SetAttribute(k,v) end new:SetAttribute("C",Vector3.new(-p.X,p.Y,-p.Z)) new.CFrame=src.CFrame
  Kit[src.Name]:Destroy() new.Parent=Kit end)
 for _,p in tmp do p:Destroy() end if not ok then o[#o+1]=h.." FAILED "..tostring(e) end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Originality batch 4 kit parts") return table.concat(o,"\\n")'''))
t=run('''local o={} for _,n in game:GetService("HttpService"):JSONDecode([==['''+json.dumps(list(parts))+''']==]) do local e=game:GetService("AssetService"):CreateEditableMeshAsync(Content.fromUri(game.ReplicatedStorage.Kit[n].MeshId)) local s={} local V=e:GetVertices() local step=math.max(1,math.floor(#V/60)) for i=1,#V,step do local p=e:GetPosition(V[i]) s[#s+1]=("%.4f,%.4f,%.4f"):format(p.X,p.Y,p.Z) end e:Destroy() o[#o+1]=n.."|"..table.concat(s," ") end return table.concat(o,"\\n")''')
bad=0
for l in t.strip().split("\n"):
    n,q=l.split("|"); a=np.array([[float(x) for x in v.split(",")] for v in q.split()]); b=np.load(D+n+".npz")["f"][...,:3].reshape(-1,3); b=b-(b.min(0)+b.max(0))/2
    tr=cKDTree(b); e={k:tr.query(a*np.array(k))[0].max() for k in ((1,1,1),(-1,1,-1))}; ok=e[(-1,1,-1)]<.01; bad+=not ok; print(n,"err %.4f"%e[(-1,1,-1)],"turned %.3f"%e[(1,1,1)],"ok" if ok else "BAD")
print("bad",bad); m.close()
