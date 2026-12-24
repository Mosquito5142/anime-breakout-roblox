--!strict
-- Lighting looks, applied per client by WorldController (and by the Edit-mode builder for previews).
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local hex = Color3.fromHex

local SceneLook = {}

SceneLook.Presets = {
	-- Station plaza, blue hour: people are still going home.
	Lobby = {
		Lighting = { ClockTime = 18.15, Brightness = 1.6, Ambient = hex("6A6288"), OutdoorAmbient = hex("8078A8"), ColorShift_Top = hex("FF9E7A"), ExposureCompensation = 0.12 },
		Atmosphere = { Density = 0.30, Offset = 0.2, Color = hex("D79AA8"), Decay = hex("4A3A78"), Glare = 0.2, Haze = 1.6 },
		Grade = { Saturation = 0.10, Contrast = 0.08, TintColor = hex("FFF3EE") },
		Bloom = { Intensity = 0.45, Size = 20, Threshold = 1.3 },
	},
	-- Inside the curtain: sealed night, only signs and street lamps left.
	Arena = {
		Lighting = { ClockTime = 0.4, Brightness = 1.3, Ambient = hex("57527A"), OutdoorAmbient = hex("645E92"), ColorShift_Top = hex("8FA0FF"), ExposureCompensation = 0.05 },
		Atmosphere = { Density = 0.22, Offset = 0.1, Color = hex("6A5A98"), Decay = hex("2A1D48"), Glare = 0, Haze = 1.0 },
		Grade = { Saturation = 0.12, Contrast = 0.14, TintColor = hex("F4F0FF") },
		Bloom = { Intensity = 0.32, Size = 18, Threshold = 1.35 },
	},
	-- Stage 2, the lantern street: moonlight above, warm windows below.
	Arena2 = {
		Lighting = { ClockTime = 0.4, Brightness = 1.9, Ambient = hex("857D94"), OutdoorAmbient = hex("938BA8"), ColorShift_Top = hex("D8D6F0"), ExposureCompensation = 0.12 },
		Atmosphere = { Density = 0.24, Offset = 0.1, Color = hex("8A84A8"), Decay = hex("2E2C58"), Glare = 0, Haze = 1.1 },
		Grade = { Saturation = 0.08, Contrast = 0.1, TintColor = hex("FFF4E6") },
		Bloom = { Intensity = 0.32, Size = 18, Threshold = 1.4 },
	},
	-- Stage 3, the throne hall: cold moonlight through a missing roof, green fire along the walls.
	Arena3 = {
		Lighting = { ClockTime = 0.4, Brightness = 2.1, Ambient = hex("96939C"), OutdoorAmbient = hex("A2A0AA"), ColorShift_Top = hex("E6E8F0"), ExposureCompensation = 0.14 },
		Atmosphere = { Density = 0.22, Offset = 0.1, Color = hex("8FA39C"), Decay = hex("26423A"), Glare = 0, Haze = 1.2 },
		Grade = { Saturation = 0.08, Contrast = 0.1, TintColor = hex("FAFFFB") },
		Bloom = { Intensity = 0.32, Size = 18, Threshold = 1.4 },
	},
}

function SceneLook.Apply(name: string, seconds: number?)
	local preset = (SceneLook.Presets :: any)[name]
	for target, props in preset do
		local inst: Instance? = if target == "Lighting" then Lighting else Lighting:FindFirstChild(target)
		if inst then
			if seconds and seconds > 0 then
				TweenService:Create(inst, TweenInfo.new(seconds), props):Play()
			else
				for k, v in props do
					(inst :: any)[k] = v
				end
			end
		end
	end
end

return SceneLook
