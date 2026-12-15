-- Effetti visivi sul client (solo grafica, niente regole di gioco):
-- camera che si allarga con il veicolo, anelli del buco che "respirano", colori più freddi quando
-- ti affacci sul buco, oggetto inghiottito, numeri che volano, festa quando uno strato si riempie,
-- suoni d'ambiente e musica (se in Config.SOUNDS c'è un ID).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Style = require(Shared:WaitForChild("Style"))
local remotes = ReplicatedStorage:WaitForChild("BucoRemotes")
local notifyRemote = remotes:WaitForChild("Notify") :: RemoteEvent

local player = Players.LocalPlayer
local C = Style.colors

local folder = Instance.new("Folder")
folder.Name = "EffettiLocali"
folder.Parent = Workspace

local function tween(object: Instance, seconds: number, props: { [string]: any }, style: Enum.EasingStyle?, direction: Enum.EasingDirection?): Tween
	local t = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function ghost(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = folder
	return p
end

local function sound(name: string, volume: number?, looped: boolean?): Sound?
	local id = Config.SOUNDS[name]
	if not id or id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume or 0.5
	s.Looped = looped == true
	s.Parent = SoundService
	s:Play()
	if not s.Looped then
		s.Ended:Once(function()
			s:Destroy()
		end)
	end
	return s
end

-- Camera ------------------------------------------------------------------------------

local function camera(): Camera
	return Workspace.CurrentCamera
end

camera().FieldOfView = Style.cameraFov

-- Porta la camera alla distanza giusta per il veicolo (Mani vicina, Gru lontana).
local function zoomForVehicle()
	-- Al volante la camera si allontana in base al veicolo; a piedi (anche con la Carriola) resta vicina.
	local active = player:GetAttribute("VeicoloAttivo") or 1
	local level = if player:GetAttribute("BucoAlVolante") then active elseif active == 2 then 2 else 1
	local distance = Style.cameraZoom[level] or Style.cameraZoom[1]
	player.CameraMinZoomDistance = distance
	task.wait(0.15)
	player.CameraMinZoomDistance = 0.5
end

player:GetAttributeChangedSignal("VeicoloAttivo"):Connect(zoomForVehicle)
player:GetAttributeChangedSignal("BucoAlVolante"):Connect(zoomForVehicle)
player.CharacterAdded:Connect(function()
	task.wait(0.5)
	camera().FieldOfView = Style.cameraFov
	zoomForVehicle()
end)
if player.Character then
	task.spawn(zoomForVehicle)
end

-- Piccolo "colpo" di FOV quando lanci: dà la sensazione di forza.
local fovKick = 0
player:GetAttributeChangedSignal("Carrying"):Connect(function()
	if player:GetAttribute("Carrying") == nil then
		fovKick = 6
		sound("throw", 0.6)
	end
end)

-- Il buco: anelli e atmosfera ------------------------------------------------------------

local abyss = Instance.new("ColorCorrectionEffect")
abyss.Name = "AbissoLocale"
abyss.Parent = Lighting
local flash = Instance.new("ColorCorrectionEffect")
flash.Name = "LampoLocale"
flash.Parent = Lighting

local rings: { { part: BasePart, base: number, index: number } } = {}
task.spawn(function()
	local map = Workspace:WaitForChild("Mappa", 30)
	local hole = map and map:WaitForChild("Buco", 30)
	local folderRings = hole and hole:WaitForChild("AnelliBuco", 30)
	if not folderRings then
		return
	end
	task.wait(1)
	for _, part in folderRings:GetChildren() do
		if part:IsA("BasePart") then
			table.insert(rings, { part = part, base = part.Transparency, index = part:GetAttribute("Index") or 1 })
		end
	end
end)

local ambient = sound("ambient", 0, true)
local music = sound("music", 0.25, true)
local _ = music

local clock = 0
RunService.RenderStepped:Connect(function(dt)
	clock += dt
	-- Onda di luce che scende lungo gli anelli.
	for _, ring in rings do
		local wave = 0.5 + 0.5 * math.sin(clock * 2.2 - ring.index * 0.9)
		ring.part.Transparency = math.clamp(ring.base + (1 - wave) * 0.45, 0, 0.95)
	end

	-- Vicino al buco i colori si raffreddano e il vento si fa sentire.
	local cam = camera()
	local focus = cam.Focus.Position
	local d = Vector2.new(focus.X, focus.Z).Magnitude
	local near = math.clamp((Config.HOLE_SIZE * 0.9 - d) / (Config.HOLE_SIZE * 0.5), 0, 1)
	abyss.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(205, 190, 255), near * 0.7)
	abyss.Saturation = -0.15 * near
	abyss.Contrast = 0.1 * near
	if ambient then
		ambient.Volume = 0.1 + near * 0.6
	end

	fovKick = math.max(0, fovKick - dt * 20)
	cam.FieldOfView = Style.cameraFov + fovKick
end)

-- Oggetto inghiottito: onda luminosa sul bordo e spruzzo viola che risale.
local SCALE = { 1, 1.4, 2, 3, 4.5 }

local function swallow(position: Vector3, tier: number)
	local s = SCALE[tier] or 1
	local wave = ghost({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 3, 3), CFrame = CFrame.new(position.X, 0.9, position.Z) * CFrame.Angles(0, 0, math.rad(90)), Color = C.ring, Transparency = 0.15 })
	local final = math.min(14 * s, 60)
	tween(wave, 0.7, { Size = Vector3.new(0.2, final, final), Transparency = 1 })
	task.delay(0.75, wave.Destroy, wave)

	local holder = ghost({ Size = Vector3.new(4, 1, 4), Position = Vector3.new(position.X, -8, position.Z), Transparency = 1 })
	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(C.ringDeep, C.ring)
	emitter.LightEmission = 1
	emitter.Size = NumberSequence.new(1.2 * math.sqrt(s), 0)
	emitter.Lifetime = NumberRange.new(0.6, 1.1)
	emitter.Speed = NumberRange.new(25, 45)
	emitter.SpreadAngle = Vector2.new(25, 25)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, -50, 0)
	emitter.Enabled = false
	emitter.Parent = holder
	emitter:Emit(math.floor(25 * s))
	task.delay(1.5, holder.Destroy, holder)
	sound("swallow", 0.5)
end

-- Numeri che salgono dal buco: "+8 m" e le monete. Li vede solo chi ha lanciato.
local function popup(meters: number, coins: number)
	local anchor = ghost({ Size = Vector3.one, Transparency = 1, Position = Vector3.new((math.random() - 0.5) * 16, 8, (math.random() - 0.5) * 16) })
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(12, 6)
	gui.LightInfluence = 0
	gui.AlwaysOnTop = true
	gui.MaxDistance = 600
	gui.Parent = anchor
	local function line(text: string, color: Color3, y: number)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 0.5)
		l.Position = UDim2.fromScale(0, y)
		l.Font = Style.font
		l.TextScaled = true
		l.Text = text
		l.TextColor3 = color
		local stroke = Instance.new("UIStroke")
		stroke.Thickness = 4
		stroke.Color = C.ink
		stroke.Parent = l
		l.Parent = gui
		tween(l, 1.4, { TextTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(stroke, 1.4, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	end
	line(string.format("+%d m", meters), C.ring, 0)
	line(string.format("+%d 🪙", coins), C.gold, 0.5)
	tween(anchor, 1.4, { Position = anchor.Position + Vector3.new(0, 14, 0) })
	task.delay(1.5, anchor.Destroy, anchor)
	sound("coins", 0.4)
end

-- Strato riempito: anello di luce che risale dal fondo, lampo, coriandoli.
local CONFETTI = { C.coral, C.gold, C.mint, C.sky, C.cream, C.plum }

local function layerParty()
	local H = Config.HOLE_SIZE
	local parts = {}
	for _, s in { 1, -1 } do
		table.insert(parts, ghost({ Size = Vector3.new(H, 1, 1), Position = Vector3.new(0, -100, s * H / 2), Color = C.goldLight }))
		table.insert(parts, ghost({ Size = Vector3.new(1, 1, H), Position = Vector3.new(s * H / 2, -100, 0), Color = C.goldLight }))
	end
	for _, p in parts do
		tween(p, 1.1, { Position = Vector3.new(p.Position.X, 1.5, p.Position.Z) }, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
	end
	task.delay(1.1, function()
		for _, p in parts do
			tween(p, 0.6, { Transparency = 1, Size = p.Size * Vector3.new(1.4, 4, 1.4), Position = p.Position * Vector3.new(1.4, 1, 1.4) })
			task.delay(0.65, p.Destroy, p)
		end
		flash.Brightness = 0.35
		flash.Saturation = 0.3
		tween(flash, 0.9, { Brightness = 0, Saturation = 0 })
		local holder = ghost({ Size = Vector3.new(H, 1, H), Position = Vector3.new(0, 2, 0), Transparency = 1 })
		for _, color in CONFETTI do
			local e = Instance.new("ParticleEmitter")
			e.Color = ColorSequence.new(color)
			e.Size = NumberSequence.new(0.7)
			e.Lifetime = NumberRange.new(2.5, 3.5)
			e.Speed = NumberRange.new(45, 75)
			e.SpreadAngle = Vector2.new(35, 35)
			e.EmissionDirection = Enum.NormalId.Top
			e.Acceleration = Vector3.new(0, -35, 0)
			e.Drag = 0.6
			e.RotSpeed = NumberRange.new(-300, 300)
			e.Rotation = NumberRange.new(0, 360)
			e.LightInfluence = 0.3
			e.Enabled = false
			e.Parent = holder
			e:Emit(60)
		end
		task.delay(4, holder.Destroy, holder)
	end)
	sound("layer", 0.7)
end

notifyRemote.OnClientEvent:Connect(function(key: string, a: any, b: any)
	if key == "swallow" and typeof(a) == "Vector3" then
		swallow(a, tonumber(b) or 1)
	elseif key == "filled" then
		popup(tonumber(a) or 0, tonumber(b) or 0)
	elseif key == "layer_done" then
		layerParty()
	elseif key == "bought" or key == "force_bought" then
		sound("buy", 0.6)
	end
end)
