-- Temporary, in the game's own VM: every frame, is the dome in the picture, and is a cutscene playing?
local F = workspace:WaitForChild("ClientVFX")
local S = require(script.Parent:WaitForChild("Client"):WaitForChild("SkillShow"))
local seen, b = {}, Instance.new("BindableFunction")
b.Name, b.Parent = "SpecSeen", game.ReplicatedStorage
b.OnInvoke = function(w) if w == "clear" then seen = {} end return seen end
game:GetService("RunService").Heartbeat:Connect(function()
	local d = F:FindFirstChild("SurgeonDome")
	seen[#seen + 1] = { workspace:GetServerTimeNow(), d ~= nil, S.Active == true, d and d:FindFirstChild("Lines") and d.Lines:FindFirstChildWhichIsA("BasePart") and d.Lines:GetChildren()[2].Color:ToHex() or "" }
end)
