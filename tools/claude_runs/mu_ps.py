from mu_lib import *
r=Run()
try:
    r.play("iphone_14"); r.tap(360,150); time.sleep(1)
    print(r.lua('local o={} for _,d in game.Players.LocalPlayer.PlayerScripts:GetDescendants() do if not d:FindFirstAncestor("Client") then o[#o+1]=d.ClassName.." "..d:GetFullName():sub(24) end end return table.concat(o,"\\n")'))
    print(r.lua('local o={} for _,d in game:GetService("StarterPlayer"):GetDescendants() do if d.Name=="PlayerModule" or d.Name=="PlayerScriptsLoader" then o[#o+1]=d:GetFullName() end end for _,d in game:GetDescendants() do if d:IsA("LuaSourceContainer") and pcall(function() return d.Source end) and d.Source:find("TouchControlsEnabled",1,true) then o[#o+1]=d:GetFullName() for l in d.Source:gmatch("[^\\n]*TouchControlsEnabled[^\\n]*") do o[#o+1]="    "..l end end end return table.concat(o,"\\n")'))
    print(r.lua('local g=game.Players.LocalPlayer.PlayerGui.TouchGui game:GetService("GuiService").TouchControlsEnabled=false task.wait(.5) local a=tostring(g.Enabled) game:GetService("GuiService").TouchControlsEnabled=true task.wait(.5) local o={} for _,d in g:GetDescendants() do if d:IsA("GuiObject") then o[#o+1]=d.Name.." "..tostring(d.Visible) end end return a.." -> "..tostring(g.Enabled).." "..table.concat(o,",")'))
finally: r.close()
