-- Costruisce dal codice un garage semplice e un'auto, così il prototipo
-- funziona senza modelli esterni. Più avanti si possono sostituire con
-- modelli fatti in Studio: basta che l'auto si chiami "Car" e abbia una parte "Body".
local Workspace = game:GetService("Workspace")

local Garage = {}

local function part(props: { [string]: any }, parent: Instance): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

local function buildGarage(): Model
	local garage = Instance.new("Model")
	garage.Name = "Garage"

	local concrete = Color3.fromRGB(150, 150, 155)
	local wall = Color3.fromRGB(70, 90, 120)

	part({ Name = "Floor", Size = Vector3.new(30, 1, 40), Position = Vector3.new(0, 0, 0), Color = concrete, Material = Enum.Material.Concrete }, garage)
	part({ Name = "WallLeft", Size = Vector3.new(1, 14, 40), Position = Vector3.new(-15, 7.5, 0), Color = wall }, garage)
	part({ Name = "WallRight", Size = Vector3.new(1, 14, 40), Position = Vector3.new(15, 7.5, 0), Color = wall }, garage)
	part({ Name = "WallBack", Size = Vector3.new(30, 14, 1), Position = Vector3.new(0, 7.5, -20), Color = wall }, garage)
	part({ Name = "Roof", Size = Vector3.new(31, 1, 41), Position = Vector3.new(0, 15, 0), Color = wall }, garage)

	local lamp = part({ Name = "Lamp", Size = Vector3.new(6, 0.4, 2), Position = Vector3.new(0, 14.3, 0), Color = Color3.new(1, 1, 0.9), Material = Enum.Material.Neon }, garage)
	local light = Instance.new("PointLight")
	light.Range = 40
	light.Brightness = 2
	light.Parent = lamp

	local sign = part({ Name = "Sign", Size = Vector3.new(16, 3, 0.5), Position = Vector3.new(0, 17.5, 20), Color = Color3.fromRGB(20, 20, 30) }, garage)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.Parent = sign
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "MIDNIGHT CAR WASH"
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.TextColor3 = Color3.fromRGB(80, 200, 255)
	label.Parent = gui

	garage.Parent = Workspace
	return garage
end

local function buildCar(position: Vector3, color: Color3, hasPlate: boolean): Model
	local car = Instance.new("Model")
	car.Name = "Car"

	local body = part({ Name = "Body", Size = Vector3.new(7, 2.5, 14), Position = position + Vector3.new(0, 2.25, 0), Color = color, Material = Enum.Material.SmoothPlastic }, car)
	part({ Name = "Cabin", Size = Vector3.new(6, 2.2, 7), Position = position + Vector3.new(0, 4.6, -1), Color = Color3.fromRGB(40, 50, 60), Material = Enum.Material.Glass, Transparency = 0.3 }, car)

	for _, offset in { Vector3.new(-3.6, 1, 4.5), Vector3.new(3.6, 1, 4.5), Vector3.new(-3.6, 1, -4.5), Vector3.new(3.6, 1, -4.5) } do
		part({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 2.4, 2.4), Position = position + offset, Color = Color3.fromRGB(25, 25, 25) }, car)
	end

	-- Targhe davanti e dietro. L'auto senza targa è il cliente notturno da non lavare.
	if hasPlate then
		local plateText = string.format("MCW %03d", math.random(0, 999))
		for _, info in { { z = 7.05, face = Enum.NormalId.Front }, { z = -7.05, face = Enum.NormalId.Back } } do
			local plate = part({ Name = "Plate", Size = Vector3.new(2.6, 0.8, 0.1), Position = position + Vector3.new(0, 1.6, info.z), Color = Color3.new(1, 1, 1) }, car)
			local gui = Instance.new("SurfaceGui")
			gui.Face = info.face
			gui.Parent = plate
			local label = Instance.new("TextLabel")
			label.Size = UDim2.fromScale(1, 1)
			label.BackgroundTransparency = 1
			label.Text = plateText
			label.TextScaled = true
			label.Font = Enum.Font.GothamBold
			label.TextColor3 = Color3.new(0, 0, 0)
			label.Parent = gui
		end
	end

	car:SetAttribute("HasPlate", hasPlate)
	car.PrimaryPart = body
	return car
end

-- Crea il garage (se non esiste già un modello "Garage" fatto in Studio)
-- e restituisce una funzione che genera una nuova auto sporca, con o senza targa.
function Garage.setup(): ((Color3, boolean) -> Model)
	if not Workspace:FindFirstChild("Garage") then
		buildGarage()
	end

	local spawnPosition = Vector3.new(0, 0.5, 0)

	return function(color: Color3, hasPlate: boolean): Model
		local car = buildCar(spawnPosition, color, hasPlate)
		car.Parent = Workspace
		return car
	end
end

return Garage
