"""mu_sizes.py : ชิ้นของ HUD ในแมตช์ต้องไม่ทับกันและไม่ล้นจอ ในมือถือหลายขนาด (เปิดทุกชิ้นพร้อมกัน) + ปล่อยนิ้วแล้วไม่ค้าง"""
from mu_lib import *
r=Run(); m=r.m
FORCE='local h=game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.MatchHUD if _G.f then _G.f:Disconnect() end _G.f=game:GetService("RunService").RenderStepped:Connect(function() for _,n in {"ComboBadge","SurgeonHealBadge","StunnedBadge","TeamCards"} do h:FindFirstChild(n,true).Visible=true end for i,c in h.TeamCards:GetChildren() do if c:IsA("Frame") then c.Visible=c.LayoutOrder<4 end end end) require(game.Players.LocalPlayer.PlayerScripts.Client.MobileHud) task.wait(.6) '
def check(name):
    out=r.lua(FORCE+RECTS); B=[]
    for l in out.splitlines():
        p=l.split()
        if len(p)==3 and "x" in p[2] and p[0] not in("Casts","TouchGuard","LetterboxTop","LetterboxBottom","CutIn"): x,y=map(int,p[1].split(",")); w,h=map(int,p[2].split("x")); B.append((p[0],x,y,w,h))
    vp=r.lua('local v=workspace.CurrentCamera.ViewportSize return math.floor(v.X)..","..math.floor(v.Y)'); W,H=map(int,vp.split(","))
    hit=[(a[0],b[0]) for i,a in enumerate(B) for b in B[i+1:] if a[1]<b[1]+b[3] and b[1]<a[1]+a[3] and a[2]<b[2]+b[4] and b[2]<a[2]+a[4]]
    off=[b for b in B if b[1]<0 or b[2]<0 or b[1]+b[3]>W or b[2]+b[4]>H]
    print(name,vp,len(B),"pieces, overlaps",hit,"off screen",off); 
    if hit or off or name=="iphone_14": print(out)
try:
    r.play("iphone_14"); r.tap(400,150); r.start(1); time.sleep(1)
    dirs='return tostring(require(game.Players.LocalPlayer.PlayerScripts.Client.MobileHud).Direction())'
    a=lambda *s:T(m.tool("user_mouse_input",{"datamodel_type":"Client","actions":list(s)},timeout=30))
    p={"action":"moveTo","x":100,"y":279}
    a(p,{"action":"mouseButtonDown","mouse_button":"left"}); print("held",r.lua(dirs))
    print("bare mouse-up:",a({"action":"mouseButtonUp","mouse_button":"left"})[:160],"->",r.lua(dirs))
    print("mouse-up with position:",a(p,{"action":"mouseButtonUp","mouse_button":"left"})[:160],"->",r.lua(dirs))
    for d in ("iphone_14","iphone_7","iphone_16_pro_max","samsung_galaxy_s22_ultra"):
        r.device(d); check(d)
    r.shot("after_small_all_pieces")
    print(r.lua('local v=game:GetService("StudioDeviceSimulatorService") return "ok"','Edit')); r.lua('game:GetService("StudioDeviceSimulatorService"):SetOrientationAsync(Enum.ScreenOrientation.Portrait) return 1',"Edit"); check("portrait"); r.shot("after_portrait")
    r.lua('game:GetService("StudioDeviceSimulatorService"):SetOrientationAsync(Enum.ScreenOrientation.LandscapeLeft) return 1',"Edit")
    r.errors()
finally: r.close()
