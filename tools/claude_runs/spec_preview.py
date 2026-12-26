"""the practice street of the hero page: Surgeon E opens its dome there, and nothing of it follows back to the lobby"""
from spec_lib import *
import spec_lib
P=r'''local P=game.Players.LocalPlayer local r=game.ReplicatedStorage local F=workspace.ClientVFX local S=require(P.PlayerScripts.Client.LobbyShow) '''
q=lambda s:"[=====["+s+"]=====]"
PROBE='''local C=script.Parent:WaitForChild("Client") local S=require(C:WaitForChild("LobbyShow")) local F=workspace:WaitForChild("ClientVFX")
local b=Instance.new("BindableFunction") b.Name="SpecPrev" b.Parent=game.ReplicatedStorage local seen=0 local first,last
game:GetService("RunService").Heartbeat:Connect(function() if F:FindFirstChild("SurgeonDome") then seen+=1 first=first or os.clock() last=os.clock() end end)
b.OnInvoke=function(w) if w=="go" then task.spawn(function() S.PreviewSkill("SpottedSurgeon","E",function() end) end) elseif w=="stop" then S.Abort() end return {seen=seen,span=first and last-first or 0,now=F:FindFirstChild("SurgeonDome")~=nil,cam=workspace.CurrentCamera.CameraType.Name} end'''
ed=lambda c: lua(c,"Edit"); CL='local s=game.StarterPlayer.StarterPlayerScripts:FindFirstChild("SpecPrevTemp") if s then s:Destroy() end '
go=lambda w: json.loads(lua(f'return game.HttpService:JSONEncode(game.ReplicatedStorage:WaitForChild("SpecPrev",10):Invoke("{w}"))'))
if "Client" in state(): stop()
ed(CL+f'local s=Instance.new("LocalScript") s.Name="SpecPrevTemp" s.Source={q(PROBE)} s.Parent=game.StarterPlayer.StarterPlayerScripts')
start()
try:
    go("go"); 
    for i in range(24):
        time.sleep(.5); a=go("x")
        if a["now"]: break
    time.sleep(1); shot("preview_E"); a=go("x"); ck("the practice street shows the dome",a["now"],a)
    go("stop"); time.sleep(.6); a=go("x"); ck("gone with the preview, camera back",not a["now"] and a["cam"]=="Custom",a); shot("preview_closed"); e=errors(); ck("0 console errors",not e,e[:4])
finally: stop(); print(ed(CL+'return "clean"')); m.close()
print("FAILS",spec_lib.fails)
