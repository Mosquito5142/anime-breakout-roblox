"""hf_apply.py - สำรอง Kit เดิมลง ServerStorage.Backup_2026-12-26_HairFix แล้วใส่ TextureID ผมชุดใหม่จาก hf_ids.json"""
from hf_lib import *
def apply(m):
    ids=json.load(open(R+"/tools/claude_runs/hf_ids.json")); l=",".join(f'["{k}"]="rbxassetid://{v}"' for k,v in ids.items())
    return lua(m,'''local L={%s} local B=game.ServerStorage:FindFirstChild("Backup_2026-12-26_HairFix") if not B then B=Instance.new("Folder") B.Name="Backup_2026-12-26_HairFix" B.Parent=game.ServerStorage end
local n=0 for k,t in L do local p=game.ReplicatedStorage.Kit:FindFirstChild(k) if not p then return "missing "..k end if not B:FindFirstChild(k) then p:Clone().Parent=B end p.TextureID=t n+=1 end return "applied "..n.." backup "..#B:GetChildren()'''%l)
if __name__=="__main__":
    m=studio(); print(apply(m)); m.close()
