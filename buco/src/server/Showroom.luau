-- Negozio in 3D: una vetrina accanto alla piazzetta con i veicoli veri esposti su pedane, e le copie
-- dei modelli che il client usa nelle anteprime 3D del negozio (ViewportFrame).
-- Le scritte sopra i veicoli (nome, prezzo, "Tuo") le aggiorna il client nella lingua del giocatore.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.Config)
local Style = require(ReplicatedStorage.Shared.Style)
local Models = require(script.Parent.Models)
local VehicleModels = require(script.Parent.VehicleModels)

local C = Style.colors
local make = Models.make
local Showroom = {}

-- Zona occupata dalla vetrina (gli oggetti da buttare non compaiono qui).
local ORIGIN = Vector3.new(Config.SPAWN_POSITION.X + 30, 0, Config.SPAWN_POSITION.Z + 36)
Showroom.zoneMin = Vector3.new(ORIGIN.X - 8, 0, ORIGIN.Z - 30)
Showroom.zoneMax = Vector3.new(ORIGIN.X + 72, 0, ORIGIN.Z + 14)

function Showroom.inZone(p: Vector3, margin: number): boolean
	return p.X > Showroom.zoneMin.X - margin and p.X < Showroom.zoneMax.X + margin
		and p.Z > Showroom.zoneMin.Z - margin and p.Z < Showroom.zoneMax.Z + margin
end

-- Solo da guardare: niente fisica, niente sedili, niente luci dei fari.
local function strip(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Constraint") or d:IsA("VectorForce") or d:IsA("Torque") or d:IsA("ProximityPrompt") or d:IsA("SpotLight") then
			d:Destroy()
		elseif d:IsA("VehicleSeat") then
			d.Disabled = true
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			if d.Name == "Polvere" then
				d:Destroy()
			end
		end
	end
end

-- Copie per le anteprime del negozio (livello 1 = Mani: un sasso, quello che porti a mano).
local function buildPreviews()
	local folder = Instance.new("Folder")
	folder.Name = "BucoAnteprime"
	for level, vehicle in Config.VEHICLES do
		local model = VehicleModels.build(vehicle.id)
		if not model then
			model = Models.object(Config.TIERS[1])
		end
		strip(model)
		model.Name = tostring(level)
		model.Parent = folder
	end
	folder.Parent = ReplicatedStorage
end

function Showroom.build()
	buildPreviews()

	local room = Instance.new("Model")
	room.Name = "Vetrina"
	-- Selciato della vetrina e un vialetto che la collega alla piazzetta.
	local size = Showroom.zoneMax - Showroom.zoneMin
	local center = (Showroom.zoneMin + Showroom.zoneMax) / 2
	make("Part", { Name = "Selciato", Anchored = true, Size = Vector3.new(size.X, 0.4, size.Z), Position = Vector3.new(center.X, 0.2, center.Z), Color = C.stone, Material = Enum.Material.Cobblestone }, room)

	local x = ORIGIN.X
	for level, vehicle in Config.VEHICLES do
		if level > 1 then
			local model = VehicleModels.build(vehicle.id)
			if model then
				strip(model)
				model.Name = vehicle.id
				local _, box = model:GetBoundingBox()
				local width = box.X
				x += width / 2
				-- Pedana sotto il veicolo, con bordo dorato.
				local pad = make("Part", { Name = "Pedana", Anchored = true, Size = Vector3.new(width + 3, 0.6, math.min(box.Z, 18) + 3), Position = Vector3.new(x, 0.5, ORIGIN.Z), Color = C.inkSoft, Material = Enum.Material.Marble }, room)
				make("Part", { Name = "Bordo", Anchored = true, CanCollide = false, Size = Vector3.new(width + 3.4, 0.3, math.min(box.Z, 18) + 3.4), Position = Vector3.new(x, 0.3, ORIGIN.Z), Color = C.gold, Material = Enum.Material.Metal }, room)
				model:PivotTo(CFrame.new(x, 0.8, ORIGIN.Z))
				model.Parent = room
				-- Faretto che illumina il veicolo dall'alto.
				local lamp = make("Attachment", { Position = Vector3.new(0, 14, 0) }, pad)
				make("PointLight", { Color = Color3.fromRGB(255, 230, 190), Range = 22, Brightness = 1.4, Shadows = true }, lamp)
				-- Cartello con nome e prezzo (il testo lo scrive il client).
				local sign = make("Part", { Name = "Cartello", Anchored = true, Size = Vector3.new(5, 2.4, 0.3), Position = Vector3.new(x, 1.6, ORIGIN.Z - math.min(box.Z, 18) / 2 - 3), Color = C.ink }, room)
				make("Part", { Name = "Palo", Anchored = true, Size = Vector3.new(0.3, 1.2, 0.3), Position = Vector3.new(x, 0.6, ORIGIN.Z - math.min(box.Z, 18) / 2 - 3), Color = C.ink }, room)
				local gui = make("SurfaceGui", { Name = "Prezzo", Face = Enum.NormalId.Front, LightInfluence = 0, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 50 }, sign)
				gui:SetAttribute("VehicleLevel", level)
				make("TextLabel", { Name = "Testo", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = vehicle.id, TextScaled = true, Font = Style.font, TextColor3 = C.gold }, gui)
				-- Avvicinandoti al cartello puoi aprire il negozio e comprarlo.
				local prompt = make("ProximityPrompt", { Name = "Negozio", ActionText = "Shop", ObjectText = vehicle.id, KeyboardKeyCode = Enum.KeyCode.E, HoldDuration = 0, MaxActivationDistance = 10, RequiresLineOfSight = false }, sign)
				prompt:SetAttribute("Shop", true)
				x += width / 2 + 6
			end
		end
	end
	room.Parent = Workspace:FindFirstChild("Mappa") or Workspace
end

return Showroom
