-- Fisica dei veicoli a motore (Pickup, Camion, Gru): sospensioni a raggio, aderenza delle gomme,
-- motore e freni. Gira su chi "possiede" la fisica del veicolo: il client di chi guida, oppure il server
-- quando il veicolo è parcheggiato (freno a mano tirato, così resta fermo e appoggiato a terra).
--
-- Com'è fatto un veicolo (lo costruisce Models.vehicle):
--   PrimaryPart "Telaio": la scatola fisica, l'unica che pesa. Dentro: VectorForce "Spinta", Torque "Coppia".
--   Mozzi: parti con attributo "Raggio" (e "Sterzo", "Motrice"), saldate al telaio con una Weld "AsseRuota".
--     La C0 iniziale (attributo "Riposo") è la posizione della ruota appoggiata a terra senza carico.
--   Attributo "Guida" sul modello: id della riga di Config.DRIVE (Pickup, Camion, GruGigante).
-- Le ruote che girano e si abbassano le disegna ogni client per tutti (VehiclePhysics.animate).
local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.Config)

local VehiclePhysics = {}

local SPRING = 1.0 -- lunghezza della molla con il veicolo fermo (stud)
local SPRING_REST = 1.45 -- lunghezza della molla scarica: la differenza regge il peso
local DAMPING = 0.55 -- smorzamento (0 = rimbalza sempre, 1 = morbido senza rimbalzi)
local MU = 1.25 -- attrito massimo delle gomme rispetto al peso sulla ruota
local LATERAL_GRIP = 0.55 -- quanta parte della sbandata si toglie a ogni passo

type Wheel = {
	hub: BasePart,
	weld: Weld,
	rest: CFrame,
	radius: number,
	steer: boolean,
	driven: boolean,
	spin: number,
	length: number,
}
export type State = {
	model: Model,
	chassis: BasePart,
	force: VectorForce,
	torque: Torque,
	wheels: { Wheel },
	spec: any,
	params: RaycastParams,
	paramsAt: number,
	steerNow: number,
}

local states: { [Model]: State } = setmetatable({}, { __mode = "k" }) :: any

-- Cosa toccano i raggi delle ruote: il terreno e la mappa, non i veicoli, i personaggi o gli oggetti.
local function rayParams(model: Model): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { model }
	for _, name in { "Oggetti", "BucoVeicoli", "NelBuco", "Tesori", "Reperti", "GettoniOro" } do
		local folder = Workspace:FindFirstChild(name)
		if folder then
			table.insert(ignore, folder)
		end
	end
	local map = Workspace:FindFirstChild("Mappa")
	local stops = map and map:FindFirstChild("Fermaruote", true)
	if stops then
		table.insert(ignore, stops)
	end
	for _, player in game:GetService("Players"):GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = true
	return params
end

function VehiclePhysics.get(model: Model): State?
	local state = states[model]
	if state and state.chassis.Parent then
		return state
	end
	local chassis = model.PrimaryPart
	local force = chassis and chassis:FindFirstChild("Spinta")
	local torque = chassis and chassis:FindFirstChild("Coppia")
	local spec = Config.DRIVE[model:GetAttribute("Guida") or ""]
	if not chassis or not force or not torque or not spec then
		return nil
	end
	local wheels: { Wheel } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Raggio") then
			local weld = d:FindFirstChild("AsseRuota")
			local rest = d:GetAttribute("Riposo")
			if weld and weld:IsA("Weld") and typeof(rest) == "CFrame" then
				table.insert(wheels, {
					hub = d,
					weld = weld,
					rest = rest,
					radius = d:GetAttribute("Raggio"),
					steer = d:GetAttribute("Sterzo") == true,
					driven = d:GetAttribute("Motrice") == true,
					spin = 0,
					length = SPRING,
				})
			end
		end
	end
	if #wheels == 0 then
		return nil
	end
	state = {
		model = model,
		chassis = chassis,
		force = force :: VectorForce,
		torque = torque :: Torque,
		wheels = wheels,
		spec = spec,
		params = rayParams(model),
		paramsAt = os.clock(),
		steerNow = 0,
	}
	states[model] = state
	return state
end

-- Un passo di guida. throttle e steer da -1 a 1 (come VehicleSeat.ThrottleFloat e SteerFloat).
-- handbrake = freno a mano (veicolo parcheggiato).
function VehiclePhysics.step(state: State, dt: number, throttle: number, steer: number, handbrake: boolean)
	local chassis = state.chassis
	local spec = state.spec
	dt = math.clamp(dt, 1 / 240, 1 / 20)
	-- I personaggi cambiano (entrano, rinascono): ogni tanto rifacciamo la lista di cosa ignorare.
	if os.clock() - state.paramsAt > 2 then
		state.params = rayParams(state.model)
		state.paramsAt = os.clock()
	end
	local cf = chassis.CFrame
	local up = cf.UpVector
	local mass = chassis.AssemblyMass
	local com = chassis.AssemblyCenterOfMass
	local g = Workspace.Gravity
	local n = #state.wheels
	local perWheel = mass / n
	local k = mass * g / (n * (SPRING_REST - SPRING))
	local c = DAMPING * 2 * math.sqrt(k * perWheel)

	local velocity = chassis.AssemblyLinearVelocity
	local forwardSpeed = velocity:Dot(cf.LookVector)
	local speedRatio = math.clamp(math.abs(forwardSpeed) / spec.topSpeed, 0, 1)

	-- Sterzo morbido, meno angolo quando vai forte.
	local steerTarget = steer * math.rad(spec.steerAngle) * (1 - 0.55 * speedRatio)
	state.steerNow += (steerTarget - state.steerNow) * math.min(1, dt * 6)

	local driven = 0
	for _, wheel in state.wheels do
		if wheel.driven then
			driven += 1
		end
	end
	driven = math.max(driven, 1)

	local total = Vector3.zero
	local torque = Vector3.zero
	local grounded = 0
	for _, wheel in state.wheels do
		local mount = cf * (wheel.rest.Position + Vector3.new(0, SPRING, 0))
		local reach = SPRING_REST + wheel.radius
		local hit = Workspace:Raycast(mount, -up * (reach + 0.6), state.params)
		if not hit or hit.Distance > reach then
			wheel.length = SPRING_REST
			continue
		end
		grounded += 1
		local length = hit.Distance - wheel.radius
		wheel.length = math.max(length, 0)
		local contact = hit.Position
		local pointVelocity = chassis:GetVelocityAtPosition(contact)
		local compression = SPRING_REST - length
		local normalForce = math.max(0, k * compression - c * pointVelocity:Dot(up))
		local push = up * normalForce

		-- Direzione della ruota (sterzata se è una ruota che sterza).
		local wheelCF = cf.Rotation
		if wheel.steer then
			wheelCF *= CFrame.Angles(0, -state.steerNow, 0)
		end
		local fwd = wheelCF.LookVector
		local right = wheelCF.RightVector
		-- Sulle pendenze la gomma spinge lungo il terreno.
		fwd = (fwd - hit.Normal * fwd:Dot(hit.Normal)).Unit
		right = (right - hit.Normal * right:Dot(hit.Normal)).Unit

		-- I cingoli misurano la sbandata al centro: così l'aderenza non blocca la rotazione su sé stessi.
		local measured = if spec.tracks then velocity else pointVelocity
		local lateral = measured:Dot(right)
		local longitudinal = measured:Dot(fwd)
		local grip = -right * lateral * perWheel * LATERAL_GRIP / dt

		local drive = Vector3.zero
		if handbrake then
			drive = -fwd * longitudinal * perWheel * 0.8 / dt
		elseif wheel.driven and math.abs(throttle) > 0.05 then
			local target = if throttle > 0 then spec.topSpeed * throttle else spec.reverseSpeed * throttle
			local sameWay = math.sign(target) == math.sign(longitudinal) or math.abs(longitudinal) < 1
			local accel = if sameWay then spec.accel else spec.brake
			local wanted = math.clamp((target - longitudinal) / dt, -accel, accel)
			drive = fwd * wanted * mass / driven
		else
			-- Senza gas: il veicolo rallenta piano (attrito e freno motore).
			local decel = math.min(math.abs(longitudinal) / dt, spec.coast)
			drive = -fwd * math.sign(longitudinal) * decel * perWheel
		end

		local friction = grip + drive
		local limit = MU * normalForce + perWheel * 4
		if friction.Magnitude > limit then
			friction = friction.Unit * limit
		end
		local f = push + friction
		total += f
		torque += (contact - com):Cross(f)
	end

	-- Cingoli: girano su sé stessi, piano.
	local angular = chassis.AssemblyAngularVelocity
	if spec.tracks and grounded > 0 then
		local size = chassis.Size
		local inertia = mass * (size.X * size.X + size.Z * size.Z) / 12
		local wantYaw = -steer * math.rad(spec.turnRate) * (if throttle < -0.05 then -1 else 1)
		local yaw = angular:Dot(up)
		torque += up * (wantYaw - yaw) * inertia * 6
	end

	-- Stabilità: frena rollio e beccheggio e tiene il veicolo dritto (niente ribaltamenti assurdi).
	local tilt = angular - up * angular:Dot(up)
	local size = chassis.Size
	local inertiaTilt = mass * (size.X * size.X + size.Y * size.Y) / 12
	torque -= tilt * inertiaTilt * 3
	torque += up:Cross(Vector3.yAxis) * inertiaTilt * 40

	state.force.Force = total
	state.torque.Torque = torque
end

-- Spegne le spinte (quando il veicolo passa a un altro proprietario della fisica).
function VehiclePhysics.idle(state: State)
	state.force.Force = Vector3.zero
	state.torque.Torque = Vector3.zero
end

-- Ruote che seguono il terreno, sterzano e girano. Solo grafica: ogni client la fa per tutti i veicoli.
function VehiclePhysics.animate(model: Model, dt: number, steer: number)
	local state = VehiclePhysics.get(model)
	if not state then
		return
	end
	local chassis = state.chassis
	local cf = chassis.CFrame
	local up = cf.UpVector
	local forwardSpeed = chassis.AssemblyLinearVelocity:Dot(cf.LookVector)
	for _, wheel in state.wheels do
		local mount = cf * (wheel.rest.Position + Vector3.new(0, SPRING, 0))
		local reach = SPRING_REST + wheel.radius
		local hit = Workspace:Raycast(mount, -up * reach, state.params)
		local length = if hit then math.max(hit.Distance - wheel.radius, 0) else SPRING_REST
		wheel.length += (length - wheel.length) * math.min(1, dt * 20)
		wheel.spin = (wheel.spin - forwardSpeed * dt / math.max(wheel.radius, 0.3)) % (2 * math.pi)
		local turn = if wheel.steer then -steer * math.rad(state.spec.steerAngle) else 0
		local drop = wheel.length - SPRING
		wheel.weld.C0 = CFrame.new(wheel.rest.Position - Vector3.new(0, drop, 0)) * wheel.rest.Rotation * CFrame.Angles(0, turn, 0) * CFrame.Angles(wheel.spin, 0, 0)
	end
end

return VehiclePhysics
