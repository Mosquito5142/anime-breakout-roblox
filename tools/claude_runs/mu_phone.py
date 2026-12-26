"""mu_phone.py : LV1 บนจอมือถือ: เลย์เอาต์ ปุ่มซ้าย/ขวาจริงด้วยการแตะ ปล่อยแล้วหยุด สตั้น และคืนจอยของ Roblox ในล็อบบี้"""
from mu_lib import *
r=Run(); m=r.m
def mouse(*a): m.tool("user_mouse_input",{"datamodel_type":"Client","actions":list(a)},timeout=30)
mv=lambda x,y:{"action":"moveTo","x":x,"y":y}
dn={"action":"mouseButtonDown","mouse_button":"left"}; up={"action":"mouseButtonUp","mouse_button":"left"}; w=lambda t:{"action":"wait","wait_time_ms":t}
X='local b=workspace.ClientVFX:FindFirstChild("LocalPaddle") return string.format("%.2f",b.PrimaryPart.Position.X)'
C='local z=game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.MatchHUD.MoveButtons local b=z.%s local p=b.AbsolutePosition+b.AbsoluteSize/2 return math.floor(p.X)..","..math.floor(p.Y)'
def at(n): x,y=map(int,r.lua(C%n).split(",")); return x+47,y # เครื่องมือเทสต์นับ x จากขอบกระจก (รอยบาก 47) และ y จากใต้แถบบน
TG='local t=game.Players.LocalPlayer.PlayerGui:FindFirstChild("TouchGui") return "TouchControlsEnabled "..tostring(game:GetService("GuiService").TouchControlsEnabled).." TouchGui.Enabled "..tostring(t and t.Enabled)'
try:
    r.play("iphone_14"); r.tap(400,150); print("lobby:",r.lua(TG))
    print(r.start(1)); time.sleep(1.5); print("match:",r.lua(TG)); print(r.lua(RECTS))
    L,R_=at("Left"),at("Right"); print("Left",L,"Right",R_)
    LOG='_G.log={} local P=workspace.ClientVFX.LocalPaddle _G.c=game:GetService("RunService").Heartbeat:Connect(function() _G.log[#_G.log+1]=P.PrimaryPart.Position.X end) return 1'
    END='_G.c:Disconnect() local l=_G.log local hi,lo=-1e9,1e9 for _,x in l do hi,lo=math.max(hi,x),math.min(lo,x) end return string.format("%.2f %.2f %.2f %.2f",l[1],lo,hi,l[#l])'
    def seq(*a): r.lua(LOG); mouse(*a); return tuple(map(float,r.lua(END).split()))
    ok=lambda b:"PASS" if b else "FAIL"
    a,lo,hi,z=seq(mv(*L),dn,w(250),up,w(700)); print(f"LEFT   X {a} -> {z}",ok(-20<z<a-2)); z1=z
    a,lo,hi,z=seq(w(500)); print(f"idle   X {a} -> {z}",ok(abs(a-z)<.01 and abs(a-z1)<.01))
    a,lo,hi,z=seq(mv(*R_),dn,w(500),up,w(700)); print(f"RIGHT  X {a} -> {z}",ok(a+2<z<20)); z1=z
    a,lo,hi,z=seq(w(500)); print(f"idle   X {a} -> {z}",ok(abs(a-z)<.01 and abs(a-z1)<.01))
    a,lo,hi,z=seq(mv(*R_),dn,w(200),mv(*L),w(300),up,w(300)); print(f"SLIDE right->left without lifting: X {a} peak {hi} end {z}",ok(hi>a+1 and z<hi-2))
    mouse(mv(*R_),dn,w(150)); r.shot("after_LV1_hold_right"); mouse(mv(*R_),up)
    print("two fingers:",r.lua("""local ok,e=pcall(function() local v=game:GetService("VirtualInputManager") v:SendTouchEvent(11,0,53,279) end) return tostring(ok).." "..tostring(e)"""))
    r.ask("energy",60); time.sleep(.4); r.shot("after_LV1_play")
    r.ask("stun",4); time.sleep(.3); x0=float(r.lua(X)); mouse(mv(*L),dn,w(500)); r.shot("after_LV1_stunned"); x1=float(r.lua(X)); mouse(mv(*L),up); print("STUNNED",x0,x1,"PASS" if abs(x0-x1)<.05 else "FAIL"); time.sleep(3.2)
    for a in ("TriggerDarkKatanaSlashWave","TriggerFallingMeteors","TriggerHeavyShadowLaser"):
        r.ask("do",a); time.sleep(.6); r.shot("after_LV1_"+a); time.sleep(1)
    # ออกจากแมตช์ขณะกดค้าง
    LIT='local z=game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.MatchHUD.MoveButtons return "L "..tostring(z.Left.BackgroundTransparency<.3).." R "..tostring(z.Right.BackgroundTransparency<.3)'
    print("before press:",r.lua(LIT)); mouse(mv(*L),dn); print("held:",r.lua(LIT)); r.leave(); print("left the match while holding:",r.lua(LIT)); mouse(mv(*L),up)
    print("back in lobby:",r.lua(TG),r.lua('return tostring(game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.MatchHUD.Visible)'))
    P='local p=game.Players.LocalPlayer.Character.HumanoidRootPart.Position return string.format("%.1f,%.1f,%.1f",p.X,p.Y,p.Z)'
    a=r.lua(P); mouse(mv(130,280),dn,w(150),mv(130,230),w(1000)); r.shot("after_lobby_joystick"); mouse(mv(130,230),up); print("lobby thumbstick walk",a,"->",r.lua(P))
    print("second match",r.start(1)); time.sleep(1.5); print(r.lua(TG),r.lua(LIT)); a,lo,hi,z=seq(w(600)); print("nobody presses: X",a,z,ok(abs(a-z)<.01)); a,lo,hi,z=seq(mv(*L),dn,w(200),up,w(200)); print("LEFT again",a,z,ok(z<a-2))
    r.errors()
finally: r.close()
