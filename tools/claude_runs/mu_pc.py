"""mu_pc.py before|after : จอคอม HUD ต้องเหมือนโค้ดเดิมทุกพิกเซล ไม่มีปุ่มซ้าย/ขวา และ A/D กับลูกศรยังเดินได้ (before = ใส่โค้ดจาก git HEAD ชั่วคราว)"""
from mu_lib import *
import subprocess,tempfile,shutil
import pull_chunked as pc
which=sys.argv[1]; r=Run(); m=r.m
FILES=[("HUDController",".client"),("ArenaController",".client"),("MatchExitAndFocus",".client"),("SoundSettings",".client"),("TeamHUD",".client"),("HitNote",".client"),("FX",""),("LobbyShow","")]
def key(*a): m.tool("user_keyboard_input",{"datamodel_type":"Client","actions":list(a)},timeout=30)
X='return string.format("%.2f",workspace.ClientVFX.LocalPaddle.PrimaryPart.Position.X)'
try:
    if which=="before":
        d=R+"/tools/claude_runs/_head"; os.makedirs(d,exist_ok=True)
        for f,x in FILES:
            open(f"{d}/{f}.luau","wb").write(subprocess.check_output(["git","show",f"HEAD:src/Client/{f}{x}.luau"],cwd=R))
            pc.push_chunked(m,f"StarterPlayer.StarterPlayerScripts.Client.{f}",f"tools/claude_runs/_head/{f}.luau")
    r.play(None); print(r.start(1)); time.sleep(1.2); r.ask("energy",60)
    r.lua('local h=game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.MatchHUD _G.f=game:GetService("RunService").RenderStepped:Connect(function() for _,n in {"ComboBadge","SurgeonHealBadge","StunnedBadge"} do h:FindFirstChild(n,true).Visible=true end end) task.wait(.5) return 1')
    rects=[l for l in r.lua(RECTS).splitlines() if not l.startswith(("TouchGui","Letterbox"))]
    json.dump(rects,open(O+f"pc_rects_{which}.json","w")); r.lua('_G.f:Disconnect() local h=game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.MatchHUD h:FindFirstChild("ComboBadge",true).Visible=false h.SurgeonHealBadge.Visible=false h.StunnedBadge.Visible=false return 1')
    r.shot(f"pc_{which}_play")
    if which=="after":
        print(r.lua('return "move buttons visible on PC: "..tostring(game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.MatchHUD.MoveButtons.Visible)'))
        for k,sign in (("A",-1),("D",1),("Left",-1),("Right",1)):
            x0=float(r.lua(X)); key({"action":"keyDown","key_code":k},{"action":"wait","wait_time_ms":250},{"action":"keyUp","key_code":k}); time.sleep(.2); x1=float(r.lua(X)); print("key",k,x0,"->",x1,"PASS" if (x1-x0)*sign>1 else "FAIL")
        a=json.load(open(O+"pc_rects_before.json")); d=[(p,q) for p,q in zip(a,rects) if p!=q]
        print("pieces",len(a),len(rects),"different from the old HUD:",d)
        r.leave(); print(r.start(2)); time.sleep(1.2); r.ask("visit",1); time.sleep(1.3); r.shot("pc_after_LV2_helper"); time.sleep(3)
    r.errors()
finally:
    if which=="before":
        try: r.stop()
        finally: cs_push.push(m,[f for f,_ in FILES]); shutil.rmtree(R+"/tools/claude_runs/_head",ignore_errors=True)
    r.close()
