-- Pose e movimenti dei personaggi, calcolati da ogni client per tutti i giocatori (solo grafica):
--   "tieni"  braccia avanti a reggere l'oggetto (a piedi, con qualcosa in mano)
--   "spingi" mani sulle stanghe della Carriola
--   "guida"  seduto al posto di guida, mani sul volante (Pickup, Camion, Gru)
--   lancio   le braccia scattano da sopra la testa in avanti quando lanci qualcosa a mano
-- Le animazioni di Roblox restano (camminata, respiro): sopra ci mettiamo solo le parti che servono,
-- con un passaggio morbido. Fa anche girare le ruote dei veicoli in base alla velocità.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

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
		Hip = { x = 88 },
		Knee = { x = -84 },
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

		-- Posa di base, con passaggio morbido (anche quando la si toglie).
		local pose = characterPose(character)
		if pose then
			rig.lastPose = pose
		end
		local goal = if pose then 1 else 0
		rig.weight += (goal - rig.weight) * math.min(1, dt * BLEND_SPEED)
		local active = rig.lastPose and POSES[rig.lastPose]
		if active and rig.weight > 0.01 then
			for kind, jointPose in active do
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
