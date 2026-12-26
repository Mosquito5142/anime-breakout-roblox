import time; from sync_check import *
m=mcp_helper.MCP(); m.init()
def lua(c,t=60): return mcp_helper.text_of(m.tool("execute_luau",{"datamodel_type":"Edit","code":c,"timeout":t},timeout=t+20))
src=open(R+"/tools/BalanceSim.luau",encoding="utf-8").read().replace("\r\n","\n")
try:
    print(lua('assert(not game.ServerStorage:FindFirstChild("SimTemp"),"SimTemp is already there") local s=Instance.new("ModuleScript") s.Name="SimTemp" s.Archivable=false s.Source=[=======[\n'+src+']=======] s.Parent=game.ServerStorage return "sim in"'))
    for st in (2,3,3,3):
        t=time.time(); print("LV",st,lua(f'local S=assert(loadstring(game.ServerStorage.SimTemp.Source))() local ok,r=pcall(S.play,"HauntedSwordsman",{{react=.4,blur=7,slip=1.5,dodge=0}},{{"Q"}},{st},nil,200) task.wait() local o={{}} for k,v in S.counts do o[#o+1]=k.."="..v end table.sort(o) return tostring(ok).." "..(ok and game.HttpService:JSONEncode(r) or tostring(r)).." | "..table.concat(o," ")'),"%.0fs"%(time.time()-t),flush=True)
finally: print(lua('local s=game.ServerStorage:FindFirstChild("SimTemp") if s then s:Destroy() end return "sim out"')); m.close()
