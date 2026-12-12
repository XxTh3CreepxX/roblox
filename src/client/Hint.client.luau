-- Messaggio di aiuto in basso, in italiano o in inglese secondo la lingua del giocatore.
local Players = game:GetService("Players")
local LocalizationService = game:GetService("LocalizationService")

local player = Players.LocalPlayer

local texts = {
	it = "Clicca o tocca l'auto per lavarla",
	en = "Click or tap the car to wash it",
}

local ok, locale = pcall(function()
	return LocalizationService.RobloxLocaleId
end)
local lang = if ok and string.sub(locale, 1, 2) == "it" then "it" else "en"

local gui = Instance.new("ScreenGui")
gui.Name = "Hint"
gui.ResetOnSpawn = false

local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 1)
label.Position = UDim2.new(0.5, 0, 1, -20)
label.Size = UDim2.fromOffset(420, 40)
label.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
label.BackgroundTransparency = 0.3
label.TextColor3 = Color3.new(1, 1, 1)
label.Font = Enum.Font.GothamBold
label.TextScaled = true
label.Text = texts[lang]
label.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = label

gui.Parent = player:WaitForChild("PlayerGui")
