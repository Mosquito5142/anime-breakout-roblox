"""cs_push.py [push|mock|restore] : งาน CoopStarter
push    src -> Studio (Edit) สร้างโมดูลใหม่ให้ถ้ายังไม่มี แล้วเช็กว่าคอมไพล์ผ่าน
mock    PlayerDataManager ใน Edit ใช้สโตร์ในหน่วยความจำชั่วคราว เพลย์เทสต์จึงไม่แตะเซฟจริง  (ต้อง restore ก่อน save ทุกครั้ง)
restore คืน PlayerDataManager จาก src"""
import os,sys
R=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..')); sys.path.insert(0,R+'/tools/studiomcp')
import mcp_helper, pull_chunked as pc
S,V,C="ReplicatedStorage.Shared.","ServerScriptService.Server.","StarterPlayer.StarterPlayerScripts.Client."
F={"StarterGift":(S,"Shared",""),"Remotes":(S,"Shared",""),"PlayerDataManager":(V,"Server",""),"LobbyShow":(C,"Client",""),"LobbyDock":(C,"Client",""),"GachaPanel":(C,"Client",""),
 "AwakeningFX":(C,"Client",""),"MateGrey":(C,"Client",""),"BallView":(C,"Client",".client"),"PowerFX":(C,"Client",".client"),"VFXController":(C,"Client",".client"),"StarterPopup":(C,"Client",""),"HUDController":(C,"Client",".client"),"MatchExitAndFocus":(C,"Client",".client"),
 "MobileHud":(C,"Client",""),"FX":(C,"Client",""),"HitNote":(C,"Client",".client"),"ArenaController":(C,"Client",".client"),"SoundSettings":(C,"Client",".client"),"TeamHUD":(C,"Client",".client")}
T=mcp_helper.text_of
def push(m,names=None):
    lua=lambda c: T(m.tool("execute_luau",{"datamodel_type":"Edit","code":c},timeout=30))
    for k in names or F:
        b,d,x=F[k]
        lua(f'local p={pc.get_expr((b+k).rsplit(".",1)[0])} if not p:FindFirstChild("{k}") then local s=Instance.new("ModuleScript") s.Name="{k}" s.Parent=p end')
        pc.push_chunked(m,b+k,f"src/{d}/{k}{x}.luau"); print(" ",lua(f'local f,e=loadstring({pc.get_expr(b+k)}.Source) return f and "compiles" or e'))
def mock(m,save="nil",nopass=True):
    """save: ตาราง Luau ของเซฟเริ่มต้นที่ผู้เล่นทุกคนได้ (nil = ผู้เล่นใหม่)"""
    push(m,["PlayerDataManager"])
    code='''local s=game.ServerScriptService.Server.PlayerDataManager local src=s.Source local cut='local DataStoreService = game:GetService("DataStoreService")'
local i,j=string.find(src,cut,1,true) assert(i)
s.Source=string.sub(src,1,i-1)..[==[local disk: any, START: any = {}, '''+save+''' local DataStoreService: any = { GetDataStore = function() return { UpdateAsync = function(_, k, fn) local v = fn(disk[k] or START and table.clone(START)) if v ~= nil then disk[k] = v end return v end } end }]==]..string.sub(src,j+1)
if NOPASS then -- บัญชีทดสอบมีพาสอยู่แล้ว ปิดไว้ให้เหมือนผู้เล่นใหม่จริง
 s.Source=string.gsub(s.Source,"return MarketplaceService:UserOwnsGamePassAsync%(player.UserId, pass.PassId%)","return false") end
return tostring(string.find(s.Source,cut,1,true)==nil and loadstring(s.Source)~=nil)'''.replace('NOPASS',str(nopass).lower())
    r=T(m.tool("execute_luau",{"datamodel_type":"Edit","code":code},timeout=30)).strip(); assert r=="true",r; print("mock store in place")
if __name__=="__main__":
    m=mcp_helper.MCP(); m.init(); a=sys.argv[1] if len(sys.argv)>1 else "push"
    if a=="push": push(m,sys.argv[2:] or None)
    elif a=="mock": mock(m,*sys.argv[2:3])
    elif a=="restore": push(m,["PlayerDataManager"])
    m.close()
