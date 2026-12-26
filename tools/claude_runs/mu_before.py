from mu_lib import *
r=Run()
try:
    r.play("iphone_14"); r.tap(360,150)
    print(r.start(2)); r.tap(360,150); r.ask("energy",60); time.sleep(.5); r.shot("before_LV2_play"); print(r.lua(RECTS))
    print(r.lua('return tostring(game:GetService("UserInputService").PreferredInput)'))
    r.ask("visit",1); time.sleep(.9); r.shot("before_LV2_helper"); print(r.lua(RECTS+'')); print(r.lua('local c=game.Players.LocalPlayer.PlayerGui.AnimeBreakoutHUD.CutIn local o={} for _,d in c:GetChildren() do if d:IsA("TextLabel") then o[#o+1]=d.Text.." fits "..tostring(d.TextFits) end end return table.concat(o," | ")'))
    time.sleep(5); r.ask("rage"); time.sleep(1.6); r.shot("before_LV2_rage"); time.sleep(3); r.leave()
    print(r.start(3)); r.ask("visit",1); time.sleep(.9); r.shot("before_LV3_helper")
    print(r.lua('local pm=game.Players.LocalPlayer.PlayerScripts:FindFirstChild("PlayerModule") local o={} for _,d in pm:GetDescendants() do if d:IsA("ModuleScript") then o[#o+1]=d.Name end end return table.concat(o,",").." UIAS "..tostring(workspace:GetAttribute("x"))'))
    r.errors()
finally: r.close()
