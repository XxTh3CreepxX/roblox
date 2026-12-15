-- Veicoli veri, costruiti dal codice. Origine sul terreno, davanti = -Z.
--
-- Carriola: si spinge a piedi (è saldata al personaggio, senza peso). Attachment "Carico" nella vasca,
--   "ManoSx" e "ManoDx" sulle impugnature per le mani.
-- Pickup, Camion, Gru: veicoli con fisica (VehiclePhysics). Struttura:
--   "Telaio" (PrimaryPart): l'unica parte che pesa e urta il terreno. Tutto il resto è saldato e non pesa.
--   Mozzi delle ruote (attributo "Raggio") con Weld "AsseRuota": le ruote si abbassano, sterzano e girano.
--   VehicleSeat "PostoGuida" con il volante davanti ("ManoSx"/"ManoDx" per le mani).
--   Cassone: Attachment "Carico" dove si appoggia il carico. Camion: il cassone si ribalta (Weld "Ribaltabile").
--   Pickup: la sponda dietro si abbassa (Weld "Portellone").
--   Gru: braccio con Attachment "PuntaBraccio", fune vera (RopeConstraint "Fune" con argano) e "Gancio".
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Models = require(script.Parent.Models)

local block, cylinder, make = Models.block, Models.cylinder, Models.make
local UPRIGHT = Models.UPRIGHT
local C = Style.colors

local VehicleModels = {}

local TYRE = Color3.fromRGB(30, 30, 32)
local STEEL = Color3.fromRGB(165, 168, 172)
local DARK = Color3.fromRGB(38, 38, 42)
local GLASS = { Color = Color3.fromRGB(60, 80, 96), Material = Enum.Material.Glass, Transparency = 0.35, Reflectance = 0.25 }
local HEADLIGHT = Color3.fromRGB(255, 244, 214)
local TAILLIGHT = Color3.fromRGB(200, 30, 30)

local function glass(name: string, size: Vector3, parent: Instance, cf: CFrame): BasePart
	return block({ Name = name, Size = size, Color = GLASS.Color, Material = GLASS.Material, Transparency = GLASS.Transparency, Reflectance = GLASS.Reflectance }, parent, cf)
end

local function paint(name: string, size: Vector3, color: Color3, parent: Instance, cf: CFrame): BasePart
	return block({ Name = name, Size = size, Color = color, Material = Enum.Material.SmoothPlastic, Reflectance = 0.12 }, parent, cf)
end

local function solid(part: BasePart): BasePart
	part:SetAttribute("Solido", true)
	return part
end

local function tilting(part: BasePart): BasePart
	part:SetAttribute("Ribalta", true)
	return part
end

-- Ruota: mozzo invisibile (quello che si muove) con gomma, cerchione, coprimozzo e bulloni saldati sopra.
local function wheel(model: Model, name: string, position: Vector3, diameter: number, width: number, steer: boolean, driven: boolean, rim: Color3?)
	local hub = block({ Name = name, Size = Vector3.new(width, 0.4, 0.4), Transparency = 1 }, model, CFrame.new(position))
	hub:SetAttribute("Raggio", diameter / 2)
	hub:SetAttribute("Sterzo", steer)
	hub:SetAttribute("Motrice", driven)
	local outer = if position.X >= 0 then 1 else -1
	local function on(part: BasePart)
		part:SetAttribute("Mozzo", name)
	end
	on(cylinder({ Name = "Gomma", Size = Vector3.new(width, diameter, diameter), Color = TYRE, Material = Enum.Material.Rubber }, model, CFrame.new(position)))
	on(cylinder({ Name = "Spalla", Size = Vector3.new(width + 0.04, diameter * 0.78, diameter * 0.78), Color = Color3.fromRGB(44, 44, 46), Material = Enum.Material.Rubber }, model, CFrame.new(position)))
	on(cylinder({ Name = "Cerchione", Size = Vector3.new(width * 0.6, diameter * 0.6, diameter * 0.6), Color = rim or STEEL, Material = Enum.Material.Metal }, model, CFrame.new(position + Vector3.new(outer * width * 0.22, 0, 0))))
	on(cylinder({ Name = "Coprimozzo", Size = Vector3.new(width * 0.62, diameter * 0.18, diameter * 0.18), Color = DARK, Material = Enum.Material.Metal }, model, CFrame.new(position + Vector3.new(outer * width * 0.24, 0, 0))))
	for i = 1, 5 do
		local a = i / 5 * 2 * math.pi
		local r = diameter * 0.17
		on(block({ Name = "Bullone", Size = Vector3.new(0.1, diameter * 0.05, diameter * 0.05), Color = STEEL, Material = Enum.Material.Metal }, model,
			CFrame.new(position + Vector3.new(outer * (width * 0.53), math.cos(a) * r, math.sin(a) * r))))
	end
	return hub
end

-- Sedile di guida (VehicleSeat) con schienale, e volante con i punti per le mani.
local function driverSeat(model: Model, position: Vector3, wheelPosition: Vector3, color: Color3)
	local seat = make("VehicleSeat", {
		Name = "PostoGuida",
		Size = Vector3.new(2.2, 0.5, 2.1),
		Color = color,
		Material = Enum.Material.Fabric,
		MaxSpeed = 0,
		Torque = 0,
		TurnSpeed = 0,
		HeadsUpDisplay = false,
		TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth,
	}, model)
	seat.CFrame = CFrame.new(position)
	block({ Name = "Schienale", Size = Vector3.new(2.2, 2.6, 0.5), Color = color, Material = Enum.Material.Fabric }, model, CFrame.new(position + Vector3.new(0, 1.3, 1.1)) * CFrame.Angles(math.rad(-12), 0, 0))
	local tilt = CFrame.new(wheelPosition) * CFrame.Angles(math.rad(-55), 0, 0)
	local steering = cylinder({ Name = "Volante", Size = Vector3.new(0.18, 1.5, 1.5), Color = DARK, Material = Enum.Material.Plastic }, model, tilt * CFrame.Angles(0, math.rad(90), 0))
	block({ Name = "Piantone", Size = Vector3.new(0.18, 0.18, 1.4), Color = DARK }, model, tilt * CFrame.Angles(math.rad(90), 0, 0) * CFrame.new(0, 0, -0.7))
	for name, x in { ManoSx = -0.62, ManoDx = 0.62 } do
		local a = Instance.new("Attachment")
		a.Name = name
		a.CFrame = steering.CFrame:ToObjectSpace(tilt * CFrame.new(x, 0.15, 0))
		a.Parent = steering
	end
	return seat
end

local function headlight(model: Model, position: Vector3, size: Vector3)
	local lamp = block({ Name = "Faro", Size = size, Color = HEADLIGHT, Material = Enum.Material.Neon }, model, CFrame.new(position))
	make("SpotLight", { Face = Enum.NormalId.Front, Range = 48, Angle = 55, Brightness = 2.2, Color = HEADLIGHT, Shadows = true }, lamp)
end

local function taillight(model: Model, position: Vector3, size: Vector3)
	block({ Name = "Stop", Size = size, Color = TAILLIGHT, Material = Enum.Material.Neon }, model, CFrame.new(position))
end

local function point(model: Model, name: string, worldPosition: Vector3, mode: string?, area: Vector3?)
	local holder = model:FindFirstChild("PuntiTemp") :: BasePart?
	if not holder then
		holder = block({ Name = "PuntiTemp", Size = Vector3.new(0.2, 0.2, 0.2), Transparency = 1 }, model, CFrame.new())
	end
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = worldPosition
	if mode then
		a:SetAttribute("Modo", mode)
	end
	if area then
		a:SetAttribute("Area", area) -- grandezza dello spazio di carico (larghezza, altezza, lunghezza)
	end
	a.Parent = holder
	return a
end

-- Polvere dietro le ruote motrici: la accende il client quando il veicolo corre.
local function dust(chassis: BasePart, position: Vector3, width: number)
	local a = Instance.new("Attachment")
	a.Name = "Polvere"
	a.Position = chassis.CFrame:PointToObjectSpace(position)
	a.Parent = chassis
	make("ParticleEmitter", {
		Name = "Polvere",
		Enabled = false,
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(C.path),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, width * 0.5), NumberSequenceKeypoint.new(1, width * 2) }),
		Lifetime = NumberRange.new(0.7, 1.3),
		Rate = 22,
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(25, 25),
		EmissionDirection = Enum.NormalId.Back,
		LightInfluence = 1,
	}, a)
end

-- Monta tutto: telaio fisico, saldature, mozzi, cassone, spinte per VehiclePhysics.
local function assemble(model: Model, chassisSize: Vector3, chassisCenter: Vector3, density: number, hinge: Vector3?): BasePart
	local chassis = block({
		Name = "Telaio",
		Size = chassisSize,
		Transparency = 1,
		CustomPhysicalProperties = PhysicalProperties.new(density, 0.3, 0, 1, 1),
	}, model, CFrame.new(chassisCenter))
	model.PrimaryPart = chassis
	-- Il pivot del modello è sul terreno, al centro: PivotTo(posto a terra) lo appoggia giusto.
	chassis.PivotOffset = chassis.CFrame:Inverse()

	-- Punti (Attachment) creati in coordinate del mondo: passano sul telaio.
	local holder = model:FindFirstChild("PuntiTemp")
	local hubs: { [string]: BasePart } = {}
	local bed: BasePart? = nil
	local tailgate: BasePart? = nil
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Raggio") then
			hubs[d.Name] = d
		elseif d:IsA("BasePart") and d.Name == "Cassone" and d:GetAttribute("Ribalta") then
			bed = d
		elseif d:IsA("BasePart") and d.Name == "Portellone" then
			tailgate = d
		end
	end

	for _, d in model:GetDescendants() do
		if not d:IsA("BasePart") or d == chassis or d == holder then
			continue
		end
		d.Anchored = false
		if d:GetAttribute("Libero") then
			continue
		end
		d.Massless = true
		d.CanTouch = false
		d.CastShadow = true
		if not d:GetAttribute("Solido") then
			d.CanCollide = false
			d.CanQuery = d:IsA("VehicleSeat")
		end
		local hubName = d:GetAttribute("Mozzo")
		if hubName and hubs[hubName] then
			make("WeldConstraint", { Part0 = hubs[hubName], Part1 = d }, d)
		elseif d:GetAttribute("Raggio") then
			local c0 = chassis.CFrame:ToObjectSpace(d.CFrame)
			make("Weld", { Name = "AsseRuota", Part0 = chassis, Part1 = d, C0 = c0, C1 = CFrame.new() }, d)
			d:SetAttribute("Riposo", c0)
		elseif d == bed and hinge then
			local h = CFrame.new(hinge)
			local c0 = chassis.CFrame:ToObjectSpace(h)
			make("Weld", { Name = "Ribaltabile", Part0 = chassis, Part1 = d, C0 = c0, C1 = d.CFrame:ToObjectSpace(h) }, d)
			d:SetAttribute("Cerniera", c0)
		elseif d == tailgate then
			-- Cerniera in basso: la sponda si abbassa all'indietro.
			local h = d.CFrame * CFrame.new(0, -d.Size.Y / 2, 0)
			local c0 = chassis.CFrame:ToObjectSpace(h)
			make("Weld", { Name = "Portellone", Part0 = chassis, Part1 = d, C0 = c0, C1 = d.CFrame:ToObjectSpace(h) }, d)
			d:SetAttribute("Cerniera", c0)
		elseif bed and d:GetAttribute("Ribalta") then
			make("WeldConstraint", { Part0 = bed, Part1 = d }, d)
		else
			make("WeldConstraint", { Part0 = chassis, Part1 = d }, d)
		end
	end

	if holder then
		for _, a in holder:GetChildren() do
			if a:IsA("Attachment") then
				local world = a.Position
				-- Il carico sta sul cassone (che si ribalta), gli altri punti sul telaio.
				local target = if a.Name == "Carico" and bed then bed else chassis
				a.Position = target.CFrame:PointToObjectSpace(world)
				a.Parent = target
			end
		end
		holder:Destroy()
	end

	local center = Instance.new("Attachment")
	center.Name = "Centro"
	center.Parent = chassis
	make("VectorForce", { Name = "Spinta", Attachment0 = center, ApplyAtCenterOfMass = true, RelativeTo = Enum.ActuatorRelativeTo.World, Force = Vector3.zero }, chassis)
	make("Torque", { Name = "Coppia", Attachment0 = center, RelativeTo = Enum.ActuatorRelativeTo.World, Torque = Vector3.zero }, chassis)
	return chassis
end

local builders = {}

-- Carriola: vasca d'acciaio, telaio di tubi, ruota davanti, stanghe di legno con manopole.
builders.Carriola = function(model: Model)
	local tub = Color3.fromRGB(46, 110, 70)
	local dz = -1 -- sta davanti al giocatore, che la spinge dalle stanghe
	local tray = block({ Name = "Fondo", Size = Vector3.new(2.6, 0.2, 3), Position = Vector3.new(0, 1.9, -3.7 + dz), Color = tub, Material = Enum.Material.Metal }, model)
	for _, x in { -1, 1 } do
		block({ Name = "Sponda", Size = Vector3.new(0.15, 1.3, 3.4), Color = tub, Material = Enum.Material.Metal }, model, CFrame.new(x * 1.5, 2.5, -3.7 + dz) * CFrame.Angles(0, 0, math.rad(-x * 18)))
		cylinder({ Name = "Stanga", Size = Vector3.new(4.6, 0.22, 0.22), Color = Color3.fromRGB(150, 110, 70), Material = Enum.Material.Wood }, model, CFrame.new(x * 1, 1.95, -2.4 + dz) * CFrame.Angles(math.rad(-8), math.rad(90), 0))
		cylinder({ Name = "Manopola", Size = Vector3.new(0.8, 0.3, 0.3), Color = DARK, Material = Enum.Material.Rubber }, model, CFrame.new(x * 1, 2.25, -0.25 + dz) * CFrame.Angles(math.rad(-8), math.rad(90), 0))
		cylinder({ Name = "Gamba", Size = Vector3.new(1.6, 0.15, 0.15), Color = DARK, Material = Enum.Material.Metal }, model, CFrame.new(x * 1, 1.1, -2.6 + dz) * CFrame.Angles(0, 0, math.rad(90)))
		local a = Instance.new("Attachment")
		a.Name = if x < 0 then "ManoSx" else "ManoDx"
		a.Position = Vector3.new(x * 1, 2.25, -0.25 + dz) - tray.Position
		a.Parent = tray
	end
	block({ Name = "Sponda", Size = Vector3.new(3.2, 1.3, 0.15), Color = tub, Material = Enum.Material.Metal }, model, CFrame.new(0, 2.5, -5.5 + dz) * CFrame.Angles(math.rad(25), 0, 0))
	block({ Name = "Sponda", Size = Vector3.new(3.2, 1.3, 0.15), Color = tub, Material = Enum.Material.Metal }, model, CFrame.new(0, 2.5, -1.95 + dz) * CFrame.Angles(math.rad(-14), 0, 0))
	-- Ruota davanti (gira col movimento: attributo "Ruota" = raggio, la fa girare il client).
	local position = Vector3.new(0, 0.85, -5.4 + dz)
	for _, part in {
		cylinder({ Name = "Gomma", Size = Vector3.new(0.6, 1.7, 1.7), Color = TYRE, Material = Enum.Material.Rubber }, model, CFrame.new(position)),
		cylinder({ Name = "Cerchione", Size = Vector3.new(0.66, 0.9, 0.9), Color = Color3.fromRGB(200, 60, 50), Material = Enum.Material.Metal }, model, CFrame.new(position)),
		block({ Name = "Raggio", Size = Vector3.new(0.7, 0.8, 0.12), Color = DARK }, model, CFrame.new(position)),
	} do
		part:SetAttribute("Ruota", 0.85)
	end
	local a = Instance.new("Attachment")
	a.Name = "Carico"
	a.Position = Vector3.new(0, 0.15, 0)
	a:SetAttribute("Modo", "carriola")
	a:SetAttribute("Area", Vector3.new(2.4, 2.5, 3))
	a.Parent = tray
	model:SetAttribute("Posa", "spingi")
	model.WorldPivot = CFrame.new()
	return model
end

-- Pickup: cabina doppia, cassone con sponda che si abbassa, trazione integrale.
builders.Pickup = function(model: Model)
	local body = Color3.fromRGB(150, 28, 32)
	local W, L = 7, 15.6
	local rideY = 2.2
	-- Ruote: davanti sterzano, tutte e quattro spingono.
	for _, x in { -1, 1 } do
		wheel(model, if x < 0 then "RuotaAS" else "RuotaAD", Vector3.new(x * 3.15, 1.5, -5), 3, 1.2, true, true)
		wheel(model, if x < 0 then "RuotaPS" else "RuotaPD", Vector3.new(x * 3.15, 1.5, 4.6), 3, 1.2, false, true)
	end
	-- Scocca bassa e parafanghi.
	paint("Scocca", Vector3.new(W, 1.6, L), body, model, CFrame.new(0, rideY + 0.9, 0))
	block({ Name = "Sottoscocca", Size = Vector3.new(W - 0.6, 0.6, L - 1), Position = Vector3.new(0, rideY - 0.1, 0), Color = DARK, Material = Enum.Material.Metal }, model)
	for _, x in { -1, 1 } do
		for _, z in { -5, 4.6 } do
			paint("Parafango", Vector3.new(0.5, 0.5, 4), body, model, CFrame.new(x * 3.45, 3.25, z))
			block({ Name = "Passaruota", Size = Vector3.new(0.3, 1.6, 3.6), Position = Vector3.new(x * 3.4, 2.8, z), Color = DARK }, model)
		end
		block({ Name = "Pedana", Size = Vector3.new(0.6, 0.25, 4.6), Position = Vector3.new(x * 3.7, 2.1, -0.2), Color = DARK, Material = Enum.Material.DiamondPlate }, model)
		block({ Name = "Fuga", Size = Vector3.new(0.05, 1.5, 0.06), Position = Vector3.new(x * 3.52, 3.2, -0.6), Color = DARK }, model)
		block({ Name = "Maniglia", Size = Vector3.new(0.08, 0.15, 0.55), Position = Vector3.new(x * 3.53, 3.6, -1.1), Color = STEEL, Material = Enum.Material.Metal }, model)
	end
	-- Cofano, mascherina, paraurti, fari.
	paint("Cofano", Vector3.new(W, 0.9, 4.8), body, model, CFrame.new(0, 4.15, -5.4))
	block({ Name = "Mascherina", Size = Vector3.new(4.2, 1.4, 0.2), Position = Vector3.new(0, 3.6, -7.82), Color = DARK, Material = Enum.Material.DiamondPlate }, model)
	block({ Name = "Logo", Size = Vector3.new(0.8, 0.4, 0.1), Position = Vector3.new(0, 3.6, -7.95), Color = STEEL, Material = Enum.Material.Metal }, model)
	block({ Name = "Paraurti", Size = Vector3.new(W + 0.2, 0.7, 0.6), Position = Vector3.new(0, 2.3, -7.9), Color = STEEL, Material = Enum.Material.Metal }, model)
	block({ Name = "Paraurti", Size = Vector3.new(W + 0.2, 0.6, 0.5), Position = Vector3.new(0, 2.3, 7.95), Color = STEEL, Material = Enum.Material.Metal }, model)
	for _, x in { -1, 1 } do
		headlight(model, Vector3.new(x * 2.75, 3.75, -7.82), Vector3.new(1.1, 0.6, 0.15))
		taillight(model, Vector3.new(x * 3.35, 4.2, 7.82), Vector3.new(0.4, 1.1, 0.12))
		block({ Name = "Specchietto", Size = Vector3.new(0.6, 0.5, 0.25), Position = Vector3.new(x * 3.9, 5.3, -2.3), Color = DARK }, model)
	end
	-- Cabina: tetto, montanti, vetri.
	local cabFront, cabBack = -3, 2.2
	local cabLen = cabBack - cabFront
	local cabMid = (cabFront + cabBack) / 2
	paint("Tetto", Vector3.new(W - 0.4, 0.3, cabLen - 0.8), body, model, CFrame.new(0, 8.35, cabMid + 0.3))
	glass("Parabrezza", Vector3.new(W - 0.6, 3.9, 0.15), model, CFrame.new(0, 6.4, cabFront + 0.35) * CFrame.Angles(math.rad(-20), 0, 0))
	glass("Lunotto", Vector3.new(W - 0.6, 2.4, 0.15), model, CFrame.new(0, 6.8, cabBack - 0.1))
	for _, x in { -1, 1 } do
		glass("Finestrino", Vector3.new(0.12, 2.6, cabLen - 1.2), model, CFrame.new(x * (W / 2 - 0.25), 6.8, cabMid + 0.3))
		paint("Montante", Vector3.new(0.25, 4.1, 0.3), body, model, CFrame.new(x * (W / 2 - 0.25), 6.3, cabFront + 0.35) * CFrame.Angles(math.rad(-20), 0, 0))
		paint("Montante", Vector3.new(0.25, 2.7, 0.35), body, model, CFrame.new(x * (W / 2 - 0.25), 6.85, cabBack - 0.1))
		paint("Montante", Vector3.new(0.25, 2.7, 0.3), body, model, CFrame.new(x * (W / 2 - 0.25), 6.85, cabMid + 0.2))
	end
	block({ Name = "Cruscotto", Size = Vector3.new(W - 0.6, 1, 1.2), Position = Vector3.new(0, 4.6, cabFront + 0.6), Color = DARK }, model)
	driverSeat(model, Vector3.new(-1.5, 3.85, 0.4), Vector3.new(-1.5, 5.4, -1.35), DARK)
	block({ Name = "Sedile", Size = Vector3.new(2.2, 0.5, 2.1), Position = Vector3.new(1.5, 3.85, 0.4), Color = DARK, Material = Enum.Material.Fabric }, model)
	-- Cassone: fondo, sponde (fermano il carico), sponda dietro che si abbassa.
	local bedFront, bedBack = 2.4, 7.7
	local bedMid = (bedFront + bedBack) / 2
	solid(block({ Name = "FondoCassone", Size = Vector3.new(W - 0.8, 0.3, bedBack - bedFront), Position = Vector3.new(0, 3.75, bedMid), Color = DARK, Material = Enum.Material.DiamondPlate }, model))
	for _, x in { -1, 1 } do
		solid(paint("Sponda", Vector3.new(0.35, 1.8, bedBack - bedFront), body, model, CFrame.new(x * (W / 2 - 0.18), 4.6, bedMid)))
	end
	solid(paint("Paratia", Vector3.new(W, 1.8, 0.3), body, model, CFrame.new(0, 4.6, bedFront)))
	solid(paint("Portellone", Vector3.new(W - 0.7, 1.8, 0.3), body, model, CFrame.new(0, 4.6, bedBack - 0.1)))
	point(model, "Carico", Vector3.new(0, 3.9, bedMid), "cassone", Vector3.new(W - 1.2, 3, bedBack - bedFront - 0.6))
	local chassis = assemble(model, Vector3.new(6, 1.4, L - 1.6), Vector3.new(0, rideY + 0.6, 0), 1.2, nil)
	dust(chassis, Vector3.new(0, 0.6, 6.5), W)
	return model
end

-- Camion ribaltabile: cabina alta, tre assi, cassone che si alza per scaricare dietro.
builders.Camion = function(model: Model)
	local cab = Color3.fromRGB(232, 168, 32)
	local bedColor = Color3.fromRGB(176, 120, 30)
	local W = 8.4
	for _, x in { -1, 1 } do
		wheel(model, if x < 0 then "RuotaAS" else "RuotaAD", Vector3.new(x * 3.65, 2, -6.8), 4, 1.5, true, true, STEEL)
		wheel(model, if x < 0 then "RuotaPS" else "RuotaPD", Vector3.new(x * 3.65, 2, 4.4), 4, 1.5, false, true, DARK)
		wheel(model, if x < 0 then "RuotaQS" else "RuotaQD", Vector3.new(x * 3.65, 2, 8.8), 4, 1.5, false, true, DARK)
	end
	-- Longheroni, serbatoio, scarico, parafanghi.
	for _, x in { -1.9, 1.9 } do
		block({ Name = "Longherone", Size = Vector3.new(0.6, 1.1, 21), Position = Vector3.new(x, 3.3, 0.5), Color = DARK, Material = Enum.Material.Metal }, model)
	end
	cylinder({ Name = "Serbatoio", Size = Vector3.new(3, 1.5, 1.5), Color = STEEL, Material = Enum.Material.Metal }, model, CFrame.new(-3.4, 3.1, -2.2) * CFrame.Angles(0, math.rad(90), 0))
	cylinder({ Name = "Scarico", Size = Vector3.new(5.5, 0.5, 0.5), Color = STEEL, Material = Enum.Material.Metal }, model, CFrame.new(3.5, 9, -4.4) * UPRIGHT)
	for _, x in { -1, 1 } do
		block({ Name = "Parafango", Size = Vector3.new(1.8, 0.3, 3.4), Position = Vector3.new(x * 3.65, 4.3, -6.8), Color = DARK }, model)
		block({ Name = "Parafango", Size = Vector3.new(1.8, 0.3, 8.4), Position = Vector3.new(x * 3.65, 4.3, 6.6), Color = DARK }, model)
		block({ Name = "Gradino", Size = Vector3.new(0.8, 0.25, 1.6), Position = Vector3.new(x * 4.1, 2.6, -4.6), Color = DARK, Material = Enum.Material.DiamondPlate }, model)
	end
	-- Cabina.
	local front, back = -10.4, -3.9
	local mid = (front + back) / 2
	paint("Cabina", Vector3.new(W, 2.6, back - front), cab, model, CFrame.new(0, 4.9, mid))
	paint("Tetto", Vector3.new(W, 0.5, back - front - 0.4), cab, model, CFrame.new(0, 10.9, mid + 0.2))
	paint("Retro", Vector3.new(W, 4.7, 0.4), cab, model, CFrame.new(0, 8.4, back - 0.2))
	glass("Parabrezza", Vector3.new(W - 0.6, 3.4, 0.2), model, CFrame.new(0, 8.4, front + 0.25) * CFrame.Angles(math.rad(-6), 0, 0))
	for _, x in { -1, 1 } do
		glass("Finestrino", Vector3.new(0.15, 3, back - front - 2.4), model, CFrame.new(x * (W / 2 - 0.1), 8.5, mid + 0.8))
		paint("Montante", Vector3.new(0.35, 4.7, 0.4), cab, model, CFrame.new(x * (W / 2 - 0.2), 8.4, front + 0.25))
		paint("Montante", Vector3.new(0.35, 4.7, 0.5), cab, model, CFrame.new(x * (W / 2 - 0.2), 8.4, mid - 1.1))
		block({ Name = "Specchio", Size = Vector3.new(0.3, 1.6, 0.9), Position = Vector3.new(x * (W / 2 + 0.7), 8.2, front + 1.2), Color = DARK }, model)
		headlight(model, Vector3.new(x * 3.1, 4.6, front - 0.02), Vector3.new(1.3, 0.8, 0.15))
		taillight(model, Vector3.new(x * 3.6, 3.4, 10.8), Vector3.new(0.9, 0.5, 0.15))
	end
	block({ Name = "Mascherina", Size = Vector3.new(5, 2, 0.2), Position = Vector3.new(0, 5.3, front - 0.02), Color = DARK, Material = Enum.Material.DiamondPlate }, model)
	block({ Name = "Paraurti", Size = Vector3.new(W + 0.4, 0.9, 0.8), Position = Vector3.new(0, 3.2, front - 0.3), Color = DARK, Material = Enum.Material.Metal }, model)
	block({ Name = "Lampeggiante", Size = Vector3.new(0.7, 0.5, 0.7), Position = Vector3.new(0, 11.4, mid), Color = Color3.fromRGB(255, 140, 20), Material = Enum.Material.Neon }, model)
	block({ Name = "Cruscotto", Size = Vector3.new(W - 0.6, 1.2, 1.4), Position = Vector3.new(0, 6.7, front + 0.9), Color = DARK }, model)
	driverSeat(model, Vector3.new(-1.8, 6.4, -6.4), Vector3.new(-1.8, 7.8, -8.4), DARK)
	block({ Name = "Sedile", Size = Vector3.new(2.2, 0.5, 2.1), Position = Vector3.new(1.8, 6.4, -6.4), Color = DARK, Material = Enum.Material.Fabric }, model)
	-- Cassone ribaltabile (incernierato dietro, in basso).
	local bedFront, bedBack = -3.4, 10.6
	local bedMid = (bedFront + bedBack) / 2
	local floor = solid(tilting(block({ Name = "Cassone", Size = Vector3.new(W - 0.2, 0.4, bedBack - bedFront), Position = Vector3.new(0, 4.5, bedMid), Color = bedColor:Lerp(DARK, 0.3), Material = Enum.Material.DiamondPlate }, model)))
	for _, x in { -1, 1 } do
		solid(tilting(paint("Sponda", Vector3.new(0.35, 3, bedBack - bedFront), bedColor, model, CFrame.new(x * (W / 2 - 0.25), 6.2, bedMid))))
		for z = bedFront + 1.5, bedBack - 1, 2.6 do
			tilting(block({ Name = "Rinforzo", Size = Vector3.new(0.2, 3, 0.3), Position = Vector3.new(x * (W / 2 - 0.02), 6.2, z), Color = bedColor:Lerp(DARK, 0.25), Material = Enum.Material.Metal }, model))
		end
	end
	solid(tilting(paint("Testata", Vector3.new(W - 0.2, 4.2, 0.4), bedColor, model, CFrame.new(0, 6.8, bedFront + 0.2))))
	tilting(paint("Paracabina", Vector3.new(W - 0.6, 0.3, 1.8), bedColor, model, CFrame.new(0, 8.9, bedFront - 0.6)))
	point(model, "Carico", Vector3.new(0, 4.7, bedMid), "cassone", Vector3.new(W - 1, 4, bedBack - bedFront - 0.8))
	local _ = floor
	local chassis = assemble(model, Vector3.new(7, 1.6, 21.6), Vector3.new(0, 3.1, 0.4), 1.6, Vector3.new(0, 4.3, bedBack))
	dust(chassis, Vector3.new(0, 0.8, 10), W)
	return model
end

-- Gru cingolata: cingoli, torretta con cabina, contrappeso, traliccio e braccio, fune con argano e gancio.
builders.GruGigante = function(model: Model)
	local yellow = Color3.fromRGB(236, 176, 30)
	local mastTop = 34
	-- Cingoli: quattro "ruote" invisibili agli angoli (le spinte), rulli che girano, nastro scuro.
	for _, x in { -1, 1 } do
		local front = wheel(model, if x < 0 then "CingoloAS" else "CingoloAD", Vector3.new(x * 4.4, 1.4, -5.2), 2.8, 0.3, false, true)
		local rear = wheel(model, if x < 0 then "CingoloPS" else "CingoloPD", Vector3.new(x * 4.4, 1.4, 5.2), 2.8, 0.3, false, true)
		for _, d in model:GetChildren() do
			if d:IsA("BasePart") and (d:GetAttribute("Mozzo") == front.Name or d:GetAttribute("Mozzo") == rear.Name) then
				d.Transparency = 1
			end
		end
		block({ Name = "Nastro", Size = Vector3.new(2.6, 0.35, 13.6), Position = Vector3.new(x * 4.4, 2.75, 0), Color = TYRE, Material = Enum.Material.DiamondPlate }, model)
		block({ Name = "Nastro", Size = Vector3.new(2.6, 0.35, 13.6), Position = Vector3.new(x * 4.4, 0.15, 0), Color = TYRE, Material = Enum.Material.DiamondPlate }, model)
		block({ Name = "Fianco", Size = Vector3.new(0.3, 2.2, 11), Position = Vector3.new(x * 5.6, 1.45, 0), Color = yellow:Lerp(DARK, 0.4), Material = Enum.Material.Metal }, model)
		for _, z in { -6.8, 6.8 } do
			cylinder({ Name = "Ruota", Size = Vector3.new(2.5, 2.8, 2.8), Color = TYRE, Material = Enum.Material.DiamondPlate }, model, CFrame.new(x * 4.4, 1.45, z))
		end
		for i, z in { -5.2, -2.6, 0, 2.6, 5.2 } do
			local roller = cylinder({ Name = "Rullo", Size = Vector3.new(2.65, 1.6, 1.6), Color = STEEL, Material = Enum.Material.Metal }, model, CFrame.new(x * 4.4, 1.45, z))
			roller:SetAttribute("Mozzo", if i <= 3 then front.Name else rear.Name)
			local bolt = block({ Name = "Bullone", Size = Vector3.new(2.7, 1.2, 0.2), Color = DARK }, model, CFrame.new(x * 4.4, 1.45, z))
			bolt:SetAttribute("Mozzo", if i <= 3 then front.Name else rear.Name)
		end
	end
	-- Torretta, cabina, contrappeso.
	block({ Name = "Base", Size = Vector3.new(7, 1.4, 9), Position = Vector3.new(0, 3.5, 0), Color = DARK, Material = Enum.Material.Metal }, model)
	cylinder({ Name = "Ralla", Size = Vector3.new(0.6, 6.4, 6.4), Color = STEEL, Material = Enum.Material.Metal }, model, CFrame.new(0, 4.4, 1.5) * UPRIGHT)
	paint("Torretta", Vector3.new(7.6, 3.2, 9), yellow, model, CFrame.new(0, 6.3, 2.6))
	paint("Contrappeso", Vector3.new(7.4, 3.6, 2.6), Color3.fromRGB(60, 60, 64), model, CFrame.new(0, 6.6, 8.3))
	for i = -1, 1, 2 do
		block({ Name = "Strisce", Size = Vector3.new(0.7, 3.65, 2.65), Position = Vector3.new(i * 2.2, 6.6, 8.3), Color = yellow, Material = Enum.Material.SmoothPlastic }, model)
	end
	local cabZ = -0.4
	paint("Cabina", Vector3.new(4, 0.4, 4.2), yellow, model, CFrame.new(-1.8, 7.9, cabZ))
	glass("Vetro", Vector3.new(3.8, 4.2, 0.15), model, CFrame.new(-1.8, 10.1, cabZ - 2.05) * CFrame.Angles(math.rad(-8), 0, 0))
	glass("Vetro", Vector3.new(0.15, 4.2, 3.8), model, CFrame.new(-3.75, 10.1, cabZ))
	glass("Vetro", Vector3.new(0.15, 4.2, 3.8), model, CFrame.new(0.15, 10.1, cabZ))
	paint("Tetto", Vector3.new(4.2, 0.35, 4.6), yellow, model, CFrame.new(-1.8, 12.35, cabZ))
	paint("Retro", Vector3.new(4, 4.2, 0.3), yellow, model, CFrame.new(-1.8, 10.1, cabZ + 2.1))
	driverSeat(model, Vector3.new(-1.8, 8.6, cabZ + 0.4), Vector3.new(-1.8, 10, cabZ - 1.3), DARK)
	-- Traliccio: quattro montanti con traversi a zig-zag.
	for _, x in { -1.2, 1.2 } do
		for _, z in { 3.4, 5.8 } do
			paint("Traliccio", Vector3.new(0.5, mastTop - 7.6, 0.5), yellow, model, CFrame.new(x, (mastTop + 7.9) / 2, z))
		end
	end
	for y = 10, mastTop - 2, 3.5 do
		local tilt = if (y // 3.5) % 2 == 0 then 30 else -30
		block({ Name = "Traverso", Size = Vector3.new(2.8, 0.25, 0.25), Color = yellow, Material = Enum.Material.Metal }, model, CFrame.new(0, y, 3.4) * CFrame.Angles(0, 0, math.rad(tilt)))
		block({ Name = "Traverso", Size = Vector3.new(2.8, 0.25, 0.25), Color = yellow, Material = Enum.Material.Metal }, model, CFrame.new(0, y, 5.8) * CFrame.Angles(0, 0, math.rad(-tilt)))
	end
	-- Braccio in avanti e tiranti verso la cima del traliccio.
	for _, x in { -0.8, 0.8 } do
		paint("Braccio", Vector3.new(0.5, 0.5, 28), yellow, model, CFrame.new(x, mastTop, -7.4))
	end
	for z = 4, -20, -3 do
		block({ Name = "Traverso", Size = Vector3.new(1.6, 0.25, 0.25), Position = Vector3.new(0, mastTop, z), Color = yellow, Material = Enum.Material.Metal }, model)
		block({ Name = "Diagonale", Size = Vector3.new(0.2, 0.2, 3.2), Color = yellow, Material = Enum.Material.Metal }, model, CFrame.new(0, mastTop - 0.3, z - 1.5) * CFrame.Angles(math.rad(10), 0, 0))
	end
	block({ Name = "Cuspide", Size = Vector3.new(0.4, 6, 0.4), Position = Vector3.new(0, mastTop + 3, 4.6), Color = yellow, Material = Enum.Material.Metal }, model)
	local from = Vector3.new(0, mastTop + 6, 4.6)
	local to = Vector3.new(0, mastTop + 0.2, -20)
	block({ Name = "Tirante", Size = Vector3.new(0.15, 0.15, (to - from).Magnitude), Color = DARK }, model, CFrame.lookAt((from + to) / 2, to))
	cylinder({ Name = "Carrucola", Size = Vector3.new(0.5, 1.4, 1.4), Color = DARK, Material = Enum.Material.Metal }, model, CFrame.new(0, mastTop - 0.7, -20.2))
	block({ Name = "Lampeggiante", Size = Vector3.new(0.7, 0.7, 0.7), Position = Vector3.new(0, mastTop + 6.4, 4.6), Color = Color3.fromRGB(255, 60, 40), Material = Enum.Material.Neon }, model)
	for _, x in { -1, 1 } do
		headlight(model, Vector3.new(x * 2.6, 6.2, -1.9), Vector3.new(0.8, 0.6, 0.15))
	end
	point(model, "PuntaBraccio", Vector3.new(0, mastTop - 1.4, -20.2), "gancio")
	-- Gancio vero: è libero (non saldato), appeso alla fune con l'argano.
	local hookY = mastTop - 14
	local hook = block({ Name = "Gancio", Size = Vector3.new(1.3, 1.6, 1.3), Color = yellow, Material = Enum.Material.Metal, CanCollide = false, CanTouch = false, CanQuery = false,
		CustomPhysicalProperties = PhysicalProperties.new(3, 0.3, 0, 1, 1) }, model, CFrame.new(0, hookY, -20.2))
	hook:SetAttribute("Libero", true)
	local hookTip = block({ Name = "Uncino", Size = Vector3.new(0.35, 1.3, 1), Color = DARK, Material = Enum.Material.Metal, CanCollide = false, CanTouch = false, CanQuery = false, Massless = true }, model, CFrame.new(0, hookY - 1.3, -20.4))
	hookTip:SetAttribute("Libero", true)
	make("WeldConstraint", { Part0 = hook, Part1 = hookTip }, hookTip)
	local eye = make("Attachment", { Name = "Occhio", Position = Vector3.new(0, 0.8, 0) }, hook)
	make("Attachment", { Name = "Presa", Position = Vector3.new(0, -1.9, 0) }, hook)
	local chassis = assemble(model, Vector3.new(8, 2, 16.6), Vector3.new(0, 3.6, 0), 5, nil)
	local tip = chassis:FindFirstChild("PuntaBraccio") :: Attachment
	make("RopeConstraint", {
		Name = "Fune",
		Attachment0 = tip,
		Attachment1 = eye,
		Length = mastTop - 1.4 - hookY - 0.8,
		Visible = true,
		Thickness = 0.18,
		Color = BrickColor.new("Black"),
		WinchEnabled = true,
		WinchTarget = mastTop - 1.4 - hookY - 0.8,
		WinchSpeed = 9,
		WinchForce = 1e7,
		WinchResponsiveness = 40,
	}, chassis)
	dust(chassis, Vector3.new(0, 0.6, 7), 9)
	return model
end

-- Modello importato al posto della carrozzeria: si salda sopra il telaio e nasconde la nostra.
-- Ruote, sedile, cassone e fune restano i nostri (così la guida resta la stessa).
local function dressWith(model: Model, cosmetic: Model)
	local chassis = model.PrimaryPart :: BasePart
	local _, ours = model:GetBoundingBox()
	local _, theirs = cosmetic:GetBoundingBox()
	if theirs.Z > 0 then
		pcall(function()
			cosmetic:ScaleTo(cosmetic:GetScale() * ours.Z / theirs.Z)
		end)
	end
	-- Il centro del modello importato sopra il nostro, appoggiato a terra.
	local box, size = cosmetic:GetBoundingBox()
	local relative = cosmetic:GetPivot():ToObjectSpace(box)
	cosmetic:PivotTo(CFrame.new(0, size.Y / 2, 0) * relative:Inverse())
	for _, d in cosmetic:GetDescendants() do
		if d:IsA("Seat") or d:IsA("VehicleSeat") or d:IsA("Constraint") or d:IsA("JointInstance") or d:IsA("LuaSourceContainer") then
			d:Destroy()
		end
	end
	for _, d in cosmetic:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.Massless = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			make("WeldConstraint", { Part0 = chassis, Part1 = d }, d)
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and not d:GetAttribute("Raggio") and not d:GetAttribute("Mozzo") and not d:IsA("VehicleSeat")
			and d.Name ~= "Gancio" and d.Name ~= "Uncino" and d ~= chassis and not d:GetAttribute("Solido") then
			d.Transparency = 1
		end
	end
	cosmetic.Name = "Carrozzeria"
	cosmetic.Parent = model
end

-- Restituisce il veicolo (nil per le Mani), con l'origine sul terreno.
-- Un modello importato in ServerStorage.Modelli con lo stesso nome diventa la carrozzeria.
function VehicleModels.build(id: string): Model?
	local builder = builders[id]
	if not builder then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = id
	builder(model)
	if id ~= "Carriola" then
		model:SetAttribute("Guida", id)
		local cosmetic = Models.override(id)
		if cosmetic then
			dressWith(model, cosmetic)
		end
	else
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = false
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
				d.Massless = true
			end
		end
	end
	for level, vehicle in Config.VEHICLES do
		if vehicle.id == id then
			model:SetAttribute("Livello", level)
		end
	end
	return model
end

return VehicleModels
