-- Guida vera dei veicoli a motore (Pickup, Camion, Gru): quando sei seduto al posto di guida
-- il veicolo non gira su sé stesso e non scatta da fermo. Accelera e frena piano, sterza solo mentre
-- si muove (la Gru, a cingoli, gira anche da ferma, ma lentamente) e va in retromarcia se tiri indietro.
-- I comandi restano quelli di sempre: WASD, levetta del telefono o del controller.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

-- Per livello di veicolo: accelerazione (frazione di velocità al secondo), sterzo (gradi al secondo),
-- sterzo da fermo (solo cingoli).
local HANDLING = {
	[3] = { accel = 1.5, turn = 110, turnStill = 0 }, -- Pickup
	[4] = { accel = 0.9, turn = 70, turnStill = 0 }, -- Camion
	[5] = { accel = 0.6, turn = 45, turnStill = 25 }, -- Gru (cingoli)
}
local BRAKE = 2.6
local REVERSE = 0.45

local heading: Vector3? = nil
local throttle = 0
local bound = false

local function flat(v: Vector3): Vector3
	local f = Vector3.new(v.X, 0, v.Z)
	return if f.Magnitude > 1e-4 then f.Unit else Vector3.zero
end

-- Ruota il vettore a verso target di al massimo maxAngle (radianti), sul piano orizzontale.
local function turnToward(from: Vector3, to: Vector3, maxAngle: number): Vector3
	local a = math.atan2(-from.X, -from.Z)
	local b = math.atan2(-to.X, -to.Z)
	local diff = (b - a + math.pi) % (2 * math.pi) - math.pi
	local angle = a + math.clamp(diff, -maxAngle, maxAngle)
	return Vector3.new(-math.sin(angle), 0, -math.cos(angle))
end

local function drive(dt: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	local handling = HANDLING[player:GetAttribute("Vehicle") or 0] or HANDLING[3]
	if not heading then
		heading = flat(root.CFrame.LookVector)
		throttle = 0
	end
	local dir = heading :: Vector3

	-- Quello che chiede il giocatore (già girato secondo la camera dai comandi di Roblox).
	local input = Vector3.new(humanoid.MoveDirection.X, 0, humanoid.MoveDirection.Z)
	local amount = math.min(input.Magnitude, 1)
	local wanted = 0
	local steerTo = dir
	if amount > 0.1 then
		local want = input.Unit
		if want:Dot(dir) > -0.35 then
			wanted = amount
			steerTo = want
		else
			-- Tiri indietro: retromarcia, e il muso gira dalla parte opposta.
			wanted = -amount * REVERSE
			steerTo = -want
		end
	end

	-- Accelera piano, frena più in fretta.
	local rate = if math.abs(wanted) > math.abs(throttle) and math.sign(wanted) ~= -math.sign(throttle) then handling.accel else BRAKE
	if throttle < wanted then
		throttle = math.min(wanted, throttle + rate * dt)
	else
		throttle = math.max(wanted, throttle - rate * dt)
	end

	-- Sterzo: proporzionale alla velocità (da fermo non si gira, tranne i cingoli).
	local turnRate = math.rad(handling.turnStill + handling.turn * math.min(1, math.abs(throttle) * 1.5))
	if amount > 0.1 then
		dir = turnToward(dir, steerTo, turnRate * dt)
	end
	heading = dir

	humanoid:Move(dir * throttle, false)
	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
end

local function refresh()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seated = humanoid ~= nil and humanoid:GetAttribute("BucoSeduto") == true
	if seated and not bound then
		bound = true
		heading = nil
		;(humanoid :: Humanoid).AutoRotate = false
		-- Subito dopo i comandi di Roblox, così possiamo correggere il movimento dello stesso fotogramma.
		RunService:BindToRenderStep("BucoGuida", Enum.RenderPriority.Input.Value + 1, drive)
	elseif not seated and bound then
		bound = false
		RunService:UnbindFromRenderStep("BucoGuida")
		if humanoid then
			humanoid.AutoRotate = true
		end
	end
end

local function watch(character: Model)
	bound = false
	pcall(function()
		RunService:UnbindFromRenderStep("BucoGuida")
	end)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if humanoid then
		humanoid:GetAttributeChangedSignal("BucoSeduto"):Connect(refresh)
		refresh()
	end
end

player.CharacterAdded:Connect(watch)
if player.Character then
	task.spawn(watch, player.Character)
end
