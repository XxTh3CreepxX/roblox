-- Ciclo giorno e notte. La fase corrente e la sua fine sono attributi su
-- ReplicatedStorage, così il client mostra il timer senza altri messaggi.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)

local DayNight = {}

local changed = Instance.new("BindableEvent")
DayNight.Changed = changed.Event -- (fase: "Day" | "Night")

local phase = "Day"

function DayNight.getPhase(): string
	return phase
end

local function apply(newPhase: string): number
	phase = newPhase
	local length = if newPhase == "Day" then Config.DAY_LENGTH else Config.NIGHT_LENGTH
	ReplicatedStorage:SetAttribute("Phase", newPhase)
	ReplicatedStorage:SetAttribute("PhaseEndsAt", Workspace:GetServerTimeNow() + length)

	if newPhase == "Day" then
		Lighting.ClockTime = 14
		Lighting.Brightness = 2
		Lighting.Ambient = Color3.fromRGB(110, 110, 110)
		Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
	else
		Lighting.ClockTime = 0
		Lighting.Brightness = 0.3
		Lighting.Ambient = Color3.fromRGB(15, 15, 30)
		Lighting.OutdoorAmbient = Color3.fromRGB(20, 20, 40)
	end

	changed:Fire(newPhase)
	return length
end

function DayNight.start()
	task.spawn(function()
		if Config.START_AT_NIGHT then
			task.wait(apply("Night"))
		end
		while true do
			task.wait(apply("Day"))
			task.wait(apply("Night"))
		end
	end)
end

return DayNight
