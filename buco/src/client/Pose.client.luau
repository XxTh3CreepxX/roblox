-- Pose e movimenti dei personaggi, calcolati da ogni client per tutti i giocatori (solo grafica):
--   mani vere (IK, avatar R15): le mani vanno davvero sui lati dell'oggetto che porti, sulle manopole
--     della Carriola e sul volante quando guidi. Gomiti verso il basso e in fuori, come una persona.
--   "tieni"  il busto si inclina un po' all'indietro per il peso (con R6: braccia avanti)
--   "spingi" busto in avanti sulla Carriola
--   lancio   le braccia scattano da sopra la testa in avanti quando lanci qualcosa a mano
-- Le animazioni di Roblox restano (camminata, respiro, seduto): sopra ci mettiamo solo quello che serve.
-- Fa anche girare le ruote: quelle dei veicoli seguono il terreno (sospensioni) e sterzano.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local VehiclePhysics = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("VehiclePhysics"))

local rad = math.rad

-- Angoli in gradi: x = in avanti, z = verso l'interno (per il braccio sinistro si inverte).
type JointPose = { x: number, z: number? }
local POSES: { [string]: { [string]: JointPose } } = {
	tieni = {
		Shoulder = { x = 58, z = 14 },
		Elbow = { x = 38 },
		Waist = { x = 6 },
	},
	spingi = {
		Shoulder = { x = 32, z = 4 },
		Elbow = { x = 12 },
		Waist = { x = -6 },
	},
	guida = {
		Shoulder = { x = 48, z = 10 },
		Elbow = { x = 34 },
	},
}

local THROW_TIME = 0.38
local BLEND_SPEED = 7 -- quanto in fretta si passa da una posa all'altra

type Rig = {
	r15: boolean,
	joints: { [string]: { Motor6D } }, -- per tipo: Shoulder, Elbow, Hip, Knee, Waist
	sides: { [Motor6D]: number }, -- +1 destra, -1 sinistra
	weight: number,
	pose: string?,
	lastPose: string?,
}

local rigs: { [Model]: Rig } = {}

local function findMotor(character: Model, partName: string, motorName: string): Motor6D?
	local part = character:FindFirstChild(partName)
	local motor = part and part:FindFirstChild(motorName)
	return if motor and motor:IsA("Motor6D") then motor else nil
end

local function buildRig(character: Model): Rig?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end
	local rig: Rig = { r15 = humanoid.RigType == Enum.HumanoidRigType.R15, joints = {}, sides = {}, weight = 0, pose = nil, lastPose = nil }
	local function add(kind: string, motor: Motor6D?, side: number)
		if motor then
			rig.joints[kind] = rig.joints[kind] or {}
			table.insert(rig.joints[kind], motor)
			rig.sides[motor] = side
		end
	end
	if rig.r15 then
		add("Shoulder", findMotor(character, "RightUpperArm", "RightShoulder"), 1)
		add("Shoulder", findMotor(character, "LeftUpperArm", "LeftShoulder"), -1)
		add("Elbow", findMotor(character, "RightLowerArm", "RightElbow"), 1)
		add("Elbow", findMotor(character, "LeftLowerArm", "LeftElbow"), -1)
		add("Hip", findMotor(character, "RightUpperLeg", "RightHip"), 1)
		add("Hip", findMotor(character, "LeftUpperLeg", "LeftHip"), -1)
		add("Knee", findMotor(character, "RightLowerLeg", "RightKnee"), 1)
		add("Knee", findMotor(character, "LeftLowerLeg", "LeftKnee"), -1)
		add("Waist", findMotor(character, "UpperTorso", "Waist"), 1)
	else
		add("Shoulder", findMotor(character, "Torso", "Right Shoulder"), 1)
		add("Shoulder", findMotor(character, "Torso", "Left Shoulder"), -1)
		add("Hip", findMotor(character, "Torso", "Right Hip"), 1)
		add("Hip", findMotor(character, "Torso", "Left Hip"), -1)
	end
	if not rig.joints.Shoulder then
		return nil
	end
	return rig
end

-- Rotazione di un giunto per la posa. R15: asse X in avanti. R6: i giunti girano sull'asse Z,
-- con il verso opposto per il lato sinistro.
local function jointCFrame(rig: Rig, motor: Motor6D, pose: JointPose): CFrame
	local side = rig.sides[motor] or 1
	if rig.r15 then
		return CFrame.Angles(rad(pose.x), 0, rad(-(pose.z or 0) * side))
	end
	return CFrame.Angles(0, 0, rad(pose.x) * side)
end

local function characterPose(character: Model): string?
	local pose = character:GetAttribute("BucoPosa")
	if pose == "guida" or pose == "spingi" then
		return pose
	end
	if character:GetAttribute("BucoInMano") then
		return "tieni"
	end
	return nil
end

-- Ruote: angolo accumulato per ogni saldatura, partendo dalla posizione data dal server.
local wheelBase: { [Weld]: CFrame } = {}
local wheelAngle: { [Weld]: number } = {}

local function spinWheels(character: Model, root: BasePart, dt: number)
	local vehicle = character:FindFirstChild("BucoVeicolo")
	if not vehicle then
		return
	end
	local forward = root.AssemblyLinearVelocity:Dot(root.CFrame.LookVector)
	for _, part in vehicle:GetChildren() do
		local radius = part:GetAttribute("Ruota")
		local weld = radius and part:FindFirstChild("AsseRuota")
		if weld and weld:IsA("Weld") then
			if not wheelBase[weld] then
				wheelBase[weld] = weld.C0
				wheelAngle[weld] = 0
				weld.Destroying:Once(function()
					wheelBase[weld] = nil
					wheelAngle[weld] = nil
				end)
			end
			-- Avanti (-Z) la ruota gira all'indietro sull'asse X.
			local angle = (wheelAngle[weld] - forward * dt / math.max(radius, 0.2)) % (2 * math.pi)
			wheelAngle[weld] = angle
			weld.C0 = wheelBase[weld] * CFrame.Angles(angle, 0, 0)
		end
	end
end

-- Mani vere (IK) ----------------------------------------------------------------------------------

type HandIK = { left: IKControl, right: IKControl, poleL: Attachment, poleR: Attachment }
local hands: { [Model]: HandIK } = {}

local function makeHands(character: Model): HandIK?
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local torso = character:FindFirstChild("UpperTorso")
	if not humanoid or not torso then
		return nil
	end
	local function pole(name: string, x: number): Attachment
		local a = Instance.new("Attachment")
		a.Name = name
		a.Position = Vector3.new(x, -1.4, 1.2) -- gomiti in basso, in fuori e un po' indietro
		a.Parent = torso
		return a
	end
	local function ik(side: string, poleAttachment: Attachment): IKControl?
		local upper = character:FindFirstChild(side .. "UpperArm")
		local hand = character:FindFirstChild(side .. "Hand")
		if not upper or not hand then
			return nil
		end
		local control = Instance.new("IKControl")
		control.Name = "BucoMano" .. side
		control.Type = Enum.IKControlType.Position
		control.ChainRoot = upper
		control.EndEffector = hand
		control.Pole = poleAttachment
		control.SmoothTime = 0.06
		control.Priority = 5
		control.Enabled = false
		control.Parent = humanoid
		return control
	end
	local poleL = pole("BucoGomitoSx", -2.2)
	local poleR = pole("BucoGomitoDx", 2.2)
	local left = ik("Left", poleL)
	local right = ik("Right", poleR)
	if not left or not right then
		return nil
	end
	local h = { left = left, right = right, poleL = poleL, poleR = poleR }
	character.Destroying:Once(function()
		hands[character] = nil
	end)
	return h
end

-- Dove vanno le mani adesso: oggetto in braccio, volante, manopole della Carriola. nil = mani libere.
local function handTargets(character: Model): (Attachment?, Attachment?)
	local link = character:FindFirstChild("BucoPresa")
	local held = link and link:IsA("ObjectValue") and link.Value
	if held then
		return held:FindFirstChild("PresaSx") :: Attachment?, held:FindFirstChild("PresaDx") :: Attachment?
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if seat and seat.Name == "PostoGuida" and seat.Parent then
		local wheel = seat.Parent:FindFirstChild("Volante")
		if wheel then
			return wheel:FindFirstChild("ManoSx") :: Attachment?, wheel:FindFirstChild("ManoDx") :: Attachment?
		end
	end
	local carriola = character:FindFirstChild("BucoVeicolo")
	local tray = carriola and carriola:FindFirstChild("Fondo")
	if tray then
		return tray:FindFirstChild("ManoSx") :: Attachment?, tray:FindFirstChild("ManoDx") :: Attachment?
	end
	return nil, nil
end

-- Accende le mani IK se servono. Restituisce true se le braccia le sta muovendo l'IK.
local function updateHands(character: Model, rig: Rig): boolean
	if not rig.r15 then
		return false
	end
	local left, right = handTargets(character)
	local h = hands[character]
	if not left or not right then
		if h then
			h.left.Enabled = false
			h.right.Enabled = false
		end
		return false
	end
	if not h then
		h = makeHands(character)
		if not h then
			return false
		end
		hands[character] = h
	end
	local handIK = h :: HandIK
	handIK.left.Target = left
	handIK.right.Target = right
	handIK.left.Enabled = true
	handIK.right.Enabled = true
	return true
end

-- Ruote dei veicoli a motore e polvere ------------------------------------------------------------

local function animateVehicles(dt: number)
	local folder = Workspace:FindFirstChild("BucoVeicoli")
	if not folder then
		return
	end
	for _, model in folder:GetChildren() do
		if not model:IsA("Model") or not model.PrimaryPart then
			continue
		end
		local seat = model:FindFirstChild("PostoGuida")
		local steer = if seat and seat:IsA("VehicleSeat") then seat.SteerFloat else 0
		VehiclePhysics.animate(model, dt, steer)
		local chassis = model.PrimaryPart :: BasePart
		local moving = chassis.AssemblyLinearVelocity.Magnitude > 10
		for _, d in chassis:GetChildren() do
			if d:IsA("Attachment") and d.Name == "Polvere" then
				local emitter = d:FindFirstChildOfClass("ParticleEmitter")
				if emitter then
					emitter.Enabled = moving
				end
			end
		end
	end
end

local function step(dt: number)
	local now = Workspace:GetServerTimeNow()
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not character or not root then
			continue
		end
		local rig = rigs[character]
		if rig == nil then
			rig = buildRig(character)
			if not rig then
				continue
			end
			rigs[character] = rig
			character.Destroying:Once(function()
				rigs[character] = nil
			end)
		end

		spinWheels(character, root, dt)
		local ik = updateHands(character, rig)

		-- Posa di base, con passaggio morbido (anche quando la si toglie).
		local pose = characterPose(character)
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if pose == "guida" and (ik or (humanoid and humanoid.Sit)) and rig.r15 then
			pose = nil -- seduto: gambe dall'animazione di Roblox, mani dall'IK
		end
		if pose then
			rig.lastPose = pose
		end
		local goal = if pose then 1 else 0
		rig.weight += (goal - rig.weight) * math.min(1, dt * BLEND_SPEED)
		local active = rig.lastPose and POSES[rig.lastPose]
		if active and rig.weight > 0.01 then
			for kind, jointPose in active do
				-- Con le mani IK le braccia sono già al posto giusto: qui solo il busto.
				if ik and kind ~= "Waist" then
					continue
				end
				local motors = rig.joints[kind]
				if motors then
					for _, motor in motors do
						motor.Transform = motor.Transform:Lerp(jointCFrame(rig, motor, jointPose), rig.weight)
					end
				end
			end
		end

		-- Lancio a mano: le braccia partono da sopra la testa e scattano in avanti.
		local thrownAt = character:GetAttribute("BucoLancio")
		local t = if thrownAt then (now - thrownAt) / THROW_TIME else 2
		if t >= 0 and t < 1 and rig.joints.Shoulder then
			local eased = 1 - (1 - t) ^ 2
			local fade = if t > 0.7 then (1 - t) / 0.3 else 1
			for _, motor in rig.joints.Shoulder do
				local swing = { x = 165 - 125 * eased, z = 6 }
				motor.Transform = motor.Transform:Lerp(jointCFrame(rig, motor, swing), fade)
			end
			for _, motor in rig.joints.Elbow or {} do
				motor.Transform = motor.Transform:Lerp(jointCFrame(rig, motor, { x = 25 * (1 - eased) }), fade)
			end
		end
	end
end

-- Dopo le animazioni di Roblox e prima della fisica: così le nostre pose vincono su quelle.
RunService.Stepped:Connect(function(_time, dt)
	step(dt)
end)
RunService.RenderStepped:Connect(animateVehicles)
