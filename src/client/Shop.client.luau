-- Negozio upgrade: un pulsante a sinistra apre un pannello con gli upgrade.
-- Il client mostra soltanto: prezzi e monete li controlla il server.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalizationService = game:GetService("LocalizationService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Texts = require(Shared:WaitForChild("Texts"))
local Upgrades = require(Shared:WaitForChild("Upgrades"))
local buyRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("BuyUpgrade") :: RemoteFunction

local player = Players.LocalPlayer

local ok, locale = pcall(function()
	return LocalizationService.RobloxLocaleId
end)
local T = if ok and string.sub(locale, 1, 2) == "it" then Texts.it else Texts.en

local DARK = Color3.fromRGB(20, 20, 30)
local ACCENT = Color3.fromRGB(80, 200, 255)
local GREEN = Color3.fromRGB(60, 170, 90)
local GREY = Color3.fromRGB(90, 90, 100)

local function round(gui: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = gui
end

local function text(class: string, props: { [string]: any }, parent: Instance): any
	local t = Instance.new(class)
	t.BackgroundTransparency = 1
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	for key, value in props do
		(t :: any)[key] = value
	end
	t.Parent = parent
	return t
end

local gui = Instance.new("ScreenGui")
gui.Name = "ShopUI"
gui.ResetOnSpawn = false

-- Pulsante che apre il negozio
local openButton = text("TextButton", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 10, 0.5, 0),
	Size = UDim2.fromOffset(130, 44),
	BackgroundTransparency = 0.2,
	BackgroundColor3 = DARK,
	TextColor3 = ACCENT,
	Text = T.shop_button,
}, gui)
round(openButton, 8)

-- Pannello
local ROW_HEIGHT = 90
local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(460, 70 + #Upgrades.list * (ROW_HEIGHT + 10) + 30)
panel.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
panel.BackgroundTransparency = 0.1
panel.Visible = false
panel.Parent = gui
round(panel, 10)

-- Su schermi piccoli (telefono) il pannello si rimpicciolisce.
local scale = Instance.new("UIScale")
scale.Parent = panel
local function fitToScreen()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local view = camera.ViewportSize
	scale.Scale = math.min(1, (view.X - 20) / panel.Size.X.Offset, (view.Y - 80) / panel.Size.Y.Offset)
end

text("TextLabel", { Position = UDim2.fromOffset(15, 12), Size = UDim2.new(1, -130, 0, 36), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = ACCENT, Text = T.shop_title }, panel)

local closeButton = text("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 12),
	Size = UDim2.fromOffset(100, 36),
	BackgroundTransparency = 0,
	BackgroundColor3 = GREY,
	Text = T.shop_close,
}, panel)
round(closeButton, 6)

local status = text("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -6),
	Size = UDim2.new(1, -30, 0, 22),
	TextColor3 = Color3.fromRGB(255, 220, 120),
	Text = "",
}, panel)

local rows: { [string]: { level: TextLabel, buy: TextButton } } = {}
local busy = false

local function coins(): number
	local stats = player:FindFirstChild("leaderstats")
	local value = stats and stats:FindFirstChild("Coins") :: IntValue?
	return if value then value.Value else 0
end

local function refresh()
	for id, row in rows do
		local level = player:GetAttribute(Upgrades.attribute(id)) or 0
		local max = Upgrades.maxLevel(id)
		local price = Upgrades.nextPrice(id, level)
		row.level.Text = string.format(T.shop_level, level, max)
		if price then
			row.buy.Text = string.format(T.shop_buy, price)
			row.buy.BackgroundColor3 = if coins() >= price then GREEN else GREY
			row.buy.AutoButtonColor = true
		else
			row.buy.Text = T.shop_max
			row.buy.BackgroundColor3 = GREY
			row.buy.AutoButtonColor = false
		end
	end
end

local statusToken = 0
local function showStatus(key: string)
	statusToken += 1
	local token = statusToken
	status.Text = T[key] or ""
	task.delay(2.5, function()
		if token == statusToken then
			status.Text = ""
		end
	end)
end

for index, upgrade in Upgrades.list do
	local id = upgrade.id
	local row = Instance.new("Frame")
	row.Position = UDim2.fromOffset(15, 60 + (index - 1) * (ROW_HEIGHT + 10))
	row.Size = UDim2.new(1, -30, 0, ROW_HEIGHT)
	row.BackgroundColor3 = DARK
	row.Parent = panel
	round(row, 8)

	text("TextLabel", { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(0.6, -12, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, Text = T["up_" .. id] }, row)
	text("TextLabel", { Position = UDim2.fromOffset(12, 38), Size = UDim2.new(0.6, -12, 0, 40), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, Font = Enum.Font.Gotham, TextColor3 = Color3.fromRGB(200, 200, 210), Text = T["up_" .. id .. "_desc"] }, row)
	local levelLabel = text("TextLabel", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.new(0.4, -12, 0, 24), Font = Enum.Font.Gotham, Text = "" }, row)
	local buy = text("TextButton", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -10), Size = UDim2.new(0.4, -12, 0, 38), BackgroundTransparency = 0, BackgroundColor3 = GREY, Text = "" }, row)
	round(buy, 6)

	rows[id] = { level = levelLabel, buy = buy }

	buy.Activated:Connect(function()
		if busy then
			return
		end
		busy = true
		local success, result, key = pcall(function()
			return buyRemote:InvokeServer(id)
		end)
		busy = false
		showStatus(if success and typeof(key) == "string" then key else "shop_error")
		refresh()
	end)

	player:GetAttributeChangedSignal(Upgrades.attribute(id)):Connect(refresh)
end

openButton.Activated:Connect(function()
	panel.Visible = not panel.Visible
	if panel.Visible then
		fitToScreen()
		refresh()
	end
end)
closeButton.Activated:Connect(function()
	panel.Visible = false
end)

-- Aggiorna i colori dei pulsanti quando cambiano le monete.
task.spawn(function()
	local stats = player:WaitForChild("leaderstats")
	local value = stats:WaitForChild("Coins") :: IntValue
	value.Changed:Connect(function()
		if panel.Visible then
			refresh()
		end
	end)
end)

gui.Parent = player:WaitForChild("PlayerGui")
refresh()
