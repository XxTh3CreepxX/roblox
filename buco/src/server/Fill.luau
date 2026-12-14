-- Il buco si riempie davvero: sul fondo c'è un cumulo di terra e detriti che sale man mano che lo strato
-- si riempie. Gli oggetti che cadono nel buco ci atterrano sopra, restano lì qualche secondo e poi
-- affondano lentamente nel cumulo. Quando lo strato è pieno il cumulo crolla nel vuoto (il buco è senza
-- fondo) e si ricomincia dal basso con lo strato successivo.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)

local C = Style.colors
local Fill = {}

local H = Config.HOLE_SIZE
local BOTTOM = Config.FILL_BOTTOM
local TOP = Config.FILL_TOP
local RISE_SPEED = 4 -- stud al secondo mentre sale
local COLLAPSE_SPEED = 45 -- stud al secondo quando crolla
local MAX_RESTING = 40 -- oggetti al massimo appoggiati sul cumulo (i più vecchi affondano prima)

local mound: Model? = nil
local currentY = BOTTOM
local progressNow = 0
local collapsingUntil = 0
local veils: { { part: BasePart, depth: number, base: number } } = {}

local resting = Instance.new("Folder")
resting.Name = "NelBuco"
resting.Parent = Workspace
local order: { Model } = {}

local function make(className: string, props: { [string]: any }, parent: Instance?): any
	local p = Instance.new(className)
	if p:IsA("BasePart") then
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	end
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

-- Costruisce il cumulo (una volta). La cima del cumulo è a quota 0 nel modello: si sposta con PivotTo.
local function build()
	local model = Instance.new("Model")
	model.Name = "Riempimento"
	local inner = H - 1.2
	local base = make("Part", {
		Name = "Terra",
		Anchored = true,
		Size = Vector3.new(inner, 6, inner),
		Position = Vector3.new(0, -3, 0),
		Color = C.dirt:Lerp(Color3.new(0, 0, 0), 0.35),
		Material = Enum.Material.Ground,
	}, model)
	model.PrimaryPart = base
	-- Un po' di luce sul cumulo, altrimenti in fondo al buco non si vedrebbe niente.
	make("PointLight", { Color = C.ringDeep:Lerp(Color3.new(1, 1, 1), 0.3), Range = 40, Brightness = 1.2, Shadows = false }, make("Attachment", { Position = Vector3.new(0, 14, 0) }, base))
	-- Detriti sulla superficie: sassi, travi, lamiere. Solo grafica: gli oggetti atterrano sulla terra.
	for _ = 1, 46 do
		local x = (math.random() - 0.5) * (inner - 4)
		local z = (math.random() - 0.5) * (inner - 4)
		local kind = math.random()
		local props
		if kind < 0.6 then
			local s = 1 + math.random() * 2.6
			props = { Name = "Detrito", Size = Vector3.new(s, s * 0.7, s * 1.1), Color = (if math.random() < 0.5 then C.rock else C.rockDark):Lerp(Color3.new(0, 0, 0), 0.3), Material = Enum.Material.Slate }
		elseif kind < 0.85 then
			props = { Name = "Trave", Size = Vector3.new(0.6, 0.5, 3 + math.random() * 4), Color = C.woodDark:Lerp(Color3.new(0, 0, 0), 0.3), Material = Enum.Material.Wood }
		else
			props = { Name = "Lamiera", Size = Vector3.new(2 + math.random() * 2, 0.15, 1.5 + math.random() * 2), Color = C.stone:Lerp(Color3.new(0, 0, 0), 0.45), Material = Enum.Material.CorrodedMetal }
		end
		props.Anchored = true
		props.CanCollide = false
		props.CanQuery = false
		props.CanTouch = false
		local part = make("Part", props, model)
		part.CFrame = CFrame.new(x, part.Size.Y * 0.2, z) * CFrame.Angles(math.rad(math.random(-25, 25)), math.rad(math.random(0, 179)), math.rad(math.random(-25, 25)))
	end
	-- Polvere che si alza dal cumulo quando crolla.
	make("ParticleEmitter", {
		Name = "Crollo",
		Enabled = false,
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(C.dirt, C.abyssGlow),
		Size = NumberSequence.new(6, 18),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(1.5, 2.5),
		Rate = 80,
		Speed = NumberRange.new(10, 25),
		SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top,
	}, base)
	model:PivotTo(CFrame.new(0, currentY, 0))
	local hole = Workspace:FindFirstChild("Mappa") and Workspace.Mappa:FindFirstChild("Buco")
	model.Parent = hole or Workspace
	mound = model

	-- I veli di buio sotto la cima del cumulo non servono più: li spegniamo man mano.
	if hole then
		for _, d in hole:GetChildren() do
			if d:IsA("BasePart") and d.Name == "Buio" then
				table.insert(veils, { part = d, depth = d.Position.Y, base = d.Transparency })
			end
		end
	end
end

local function refreshVeils()
	for _, veil in veils do
		veil.part.Transparency = if veil.depth < currentY + 2 then 1 else veil.base
	end
end

function Fill.init()
	build()
	RunService.Heartbeat:Connect(function(dt)
		local collapsing = os.clock() < collapsingUntil
		local targetY = if collapsing then BOTTOM else BOTTOM + (TOP - BOTTOM) * progressNow
		if not mound or math.abs(currentY - targetY) < 0.01 then
			return
		end
		local speed = if collapsing then COLLAPSE_SPEED else RISE_SPEED
		local step = speed * dt
		if currentY < targetY then
			currentY = math.min(targetY, currentY + step)
		else
			currentY = math.max(targetY, currentY - step)
		end
		mound:PivotTo(CFrame.new(0, currentY, 0))
		refreshVeils()
	end)
end

-- progress: 0 = strato appena iniziato (cumulo in fondo), 1 = strato pieno (cumulo in cima).
-- Durante il crollo il cumulo scende comunque fino in fondo, poi riparte da qui.
function Fill.setProgress(progress: number)
	progressNow = math.clamp(progress, 0, 1)
end

-- Un oggetto che ha passato la quota "riempito": resta nel buco, atterra sul cumulo e affonda piano.
function Fill.absorb(model: Model)
	local prompt = model:FindFirstChildWhichIsA("ProximityPrompt", true)
	if prompt then
		prompt:Destroy()
	end
	model:SetAttribute("NelBuco", true)
	model.Parent = resting
	table.insert(order, model)
	while #order > MAX_RESTING do
		local oldest = table.remove(order, 1)
		if oldest and oldest.Parent then
			oldest:Destroy()
		end
	end
	task.delay(5, function()
		if not model.Parent then
			return
		end
		-- Affonda nel cumulo: si ferma, scende della sua altezza e sparisce.
		local _, size = model:GetBoundingBox()
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
			end
		end
		local start = model:GetPivot()
		local value = Instance.new("CFrameValue")
		value.Value = start
		value.Changed:Connect(function(cf)
			if model.Parent then
				model:PivotTo(cf)
			end
		end)
		local tween = TweenService:Create(value, TweenInfo.new(7, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = start - Vector3.new(0, size.Y + 1, 0) })
		tween:Play()
		tween.Completed:Wait()
		value:Destroy()
		local index = table.find(order, model)
		if index then
			table.remove(order, index)
		end
		model:Destroy()
	end)
end

-- Strato pieno: il cumulo crolla nel vuoto con tutto quello che c'è sopra.
function Fill.collapse()
	collapsingUntil = os.clock() + 3
	local base = mound and mound.PrimaryPart
	local dust = base and base:FindFirstChild("Crollo") :: ParticleEmitter?
	if dust then
		dust.Enabled = true
		task.delay(1.5, function()
			dust.Enabled = false
		end)
	end
	for _, model in order do
		if model.Parent then
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = false
					d.CanCollide = false
				end
			end
			task.delay(2.5, function()
				if model.Parent then
					model:Destroy()
				end
			end)
		end
	end
	table.clear(order)
end

return Fill
