from hf_lib import *
ids=json.load(open(sys.argv[1] if len(sys.argv)>1 else "hf_ids.json")); m=studio()
c='''local C=game:GetService("ContentProvider") local o={} local n={} for _,x in game.ReplicatedStorage.Kit:GetDescendants() do if x:IsA("MeshPart") and x.TextureID~="" then n[x.TextureID]=n[x.TextureID] or x.Name end end
local bad={} local by={} for id,nm in n do local s=C:GetAssetFetchStatus(id).Name by[s]=(by[s] or 0)+1 if s~="Success" then table.insert(bad,nm.."="..s.." "..id) end end return game.HttpService:JSONEncode({by,bad})'''
for dm in sys.argv[2:] or ["Client","Edit"]: print(dm,T(m.tool("execute_luau",{"datamodel_type":dm,"code":c},timeout=20))[:3500])
m.close()
