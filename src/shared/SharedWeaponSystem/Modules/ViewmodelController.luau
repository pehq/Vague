--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ApplyHumanoidDescViewmodel = require(
	ReplicatedStorage:WaitForChild("SharedWeaponSystem")
		:WaitForChild("Utils")
		:WaitForChild("ApplyHumanoidDescViewmodel")
)

local ViewmodelController = {}

local localPlayer = Players.LocalPlayer
local camera = workspace.CurrentCamera

local VIEWMODEL_TEMPLATE: Model = ReplicatedStorage.SharedWeaponSystem:WaitForChild("Models"):WaitForChild("Viewmodel")

-- Simple 3D spring for procedural motion
local function createSpring(stiffness: number, damping: number)
	return {
		pos = Vector3.zero,
		vel = Vector3.zero,
		target = Vector3.zero,
		k = stiffness,
		d = damping,
	}
end

local function stepSpring(s: { pos: Vector3, vel: Vector3, target: Vector3, k: number, d: number }, dt: number): Vector3
	local force = (s.target - s.pos) * s.k - s.vel * s.d
	s.vel += force * dt
	s.pos += s.vel * dt
	return s.pos
end

-- Active state
local activeViewmodel: Model? = nil
local activeWeaponModel: Model? = nil
local activeTool: Tool? = nil
local renderConn: RBXScriptConnection? = nil
local hiddenParts: { [BasePart]: number } = {}

-- Procedural springs
local recoilPosSpring = createSpring(180, 18)   -- pushback / climb
local recoilRotSpring = createSpring(200, 16)   -- pitch / yaw / roll kick
local swaySpring = createSpring(120, 16)        -- mouse look lag
local equipSpring = createSpring(95, 14)        -- raise from bottom on equip
local reloadSpring = createSpring(75, 12)       -- dip/twist during reload

-- Timers & state
local idleTime = 0
local bobTime = 0
local bobCFrame = CFrame.new()
local tiltZ = 0
local isReloading = false

-- Tuning
local BASE_OFFSET = CFrame.new(0, -1.5, -0.5)
local SWAY_AMOUNT = 0.0025
local SWAY_MAX = 0.12
local TILT_AMOUNT = 0.045
local BOB_SPEED = 8
local BOB_AMOUNT = 0.06
local BREATH_SPEED = 1.6
local BREATH_AMOUNT = 0.015

local function sanitizePart(part: BasePart)
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	part.CastShadow = false
end

local function sanitizeViewmodel(model: Model)
	for _, desc in model:GetDescendants() do
		if desc:IsA("BasePart") then
			sanitizePart(desc)
		end
	end

	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if root and root:IsA("BasePart") then
		root.Anchored = true
		model.PrimaryPart = root
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		humanoid.PlatformStand = true
		humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Physics, false)
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Freefall, false)
	end
end

local function attachToolModel(vm: Model, tool: Tool?)
	if activeWeaponModel then
		activeWeaponModel:Destroy()
		activeWeaponModel = nil
	end

	if not tool then
		return
	end

	local sourceHandle = tool:FindFirstChild("Handle")
	if not (sourceHandle and sourceHandle:IsA("BasePart")) then
		warn("[ViewmodelController] Tool is missing a Handle:", tool.Name)
		return
	end

	-- Support both R6 ("Right Arm") and R15 ("RightHand")
	local rightArm = vm:FindFirstChild("RightHand") or vm:FindFirstChild("Right Arm")
	if not (rightArm and rightArm:IsA("BasePart")) then
		warn("[ViewmodelController] Could not find RightHand or Right Arm on viewmodel!")
		return
	end

	local weaponModel = Instance.new("Model")
	weaponModel.Name = "ViewmodelWeapon"

	-- Map original instances to cloned instances so Weld/WeldConstraint/Motor6D refs stay intact
	local cloneMap: { [Instance]: Instance } = {}

	-- First pass: clone all children (except scripts & touch transmitters)
	for _, child in tool:GetChildren() do
		if not (child:IsA("LuaSourceContainer") or child:IsA("TouchTransmitter")) then
			local cloned = child:Clone()
			cloneMap[child] = cloned

			-- Remove any nested scripts/touch transmitters inside cloned hierarchy
			for _, desc in cloned:GetDescendants() do
				if desc:IsA("LuaSourceContainer") or desc:IsA("TouchTransmitter") then
					desc:Destroy()
				end
			end

			cloned.Parent = weaponModel
		end
	end

	local clonedHandle = cloneMap[sourceHandle] :: BasePart?
	if not clonedHandle then
		weaponModel:Destroy()
		return
	end

	-- Second pass: sanitize parts, unanchor them, and remap any cross-part joints
	for _, desc in weaponModel:GetDescendants() do
		if desc:IsA("BasePart") then
			sanitizePart(desc)
			desc.Anchored = false
		elseif desc:IsA("JointInstance") or desc:IsA("WeldConstraint") then
			local p0 = desc.Part0
			local p1 = desc.Part1
			if p0 and cloneMap[p0] then
				desc.Part0 = cloneMap[p0] :: BasePart
			end
			if p1 and cloneMap[p1] then
				desc.Part1 = cloneMap[p1] :: BasePart
			end
		end
	end

	weaponModel.PrimaryPart = clonedHandle
	weaponModel.Parent = vm

	-- Remove any old WeaponGrip joint if re-attaching after HumanoidDescription swap
	local existingGrip = rightArm:FindFirstChild("WeaponGrip")
	if existingGrip then
		existingGrip:Destroy()
	end

	local grip = Instance.new("Motor6D")
	grip.Name = "WeaponGrip"
	grip.Part0 = rightArm
	grip.Part1 = clonedHandle

	local rightGripAttachment = rightArm:FindFirstChild("RightGripAttachment")
	if rightGripAttachment and rightGripAttachment:IsA("Attachment") then
		grip.C0 = rightGripAttachment.CFrame
	else
		grip.C0 = CFrame.new(0, -1, 0) * CFrame.Angles(-math.pi / 2, 0, 0)
	end
	grip.C1 = tool.Grip
	grip.Parent = rightArm

	activeWeaponModel = weaponModel
end

local function getPlayerDescription(): HumanoidDescription?
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local ok, desc = pcall(function()
			return humanoid:GetAppliedDescription()
		end)
		if ok and desc then
			return desc
		end
	end

	local ok, desc = pcall(function()
		return Players:GetHumanoidDescriptionFromUserIdAsync(localPlayer.UserId)
	end)
	return if ok then desc else nil
end

local function applyPlayerAppearance(vm: Model)
	task.spawn(function()
		local hd = getPlayerDescription()
		if not hd or activeViewmodel ~= vm or not vm.Parent then
			return
		end

		local ok, err = pcall(ApplyHumanoidDescViewmodel, vm, hd)
		hd:Destroy()

		if not ok then
			warn("[ViewmodelController] Failed to apply HumanoidDescription:", err)
			return
		end

		if activeViewmodel == vm and vm.Parent then
			sanitizeViewmodel(vm)
			-- Re-attach tool model in case ApplyDescriptionAsync replaced RightArm/RightHand
			attachToolModel(vm, activeTool)
		end
	end)
end

local function setCharacterArmsHidden(hidden: boolean)
	local character = localPlayer.Character
	if not character then
		return
	end

	if hidden then
		for _, part in character:GetDescendants() do
			if part:IsA("BasePart") then
				local name = part.Name
				if
					name == "Left Arm"
					or name == "Right Arm"
					or name == "LeftUpperArm"
					or name == "LeftLowerArm"
					or name == "LeftHand"
					or name == "RightUpperArm"
					or name == "RightLowerArm"
					or name == "RightHand"
				then
					hiddenParts[part] = part.LocalTransparencyModifier
					part.LocalTransparencyModifier = 1
				end
			end
		end
	else
		for part, prev in hiddenParts do
			if part.Parent then
				part.LocalTransparencyModifier = prev
			end
		end
		table.clear(hiddenParts)
	end
end

local function update(dt: number)
	if not activeViewmodel then
		return
	end

	dt = math.min(dt, 1 / 20)

	-- 1. Idle breathing
	idleTime += dt * BREATH_SPEED
	local breathCFrame = CFrame.new(
		math.cos(idleTime * 0.5) * (BREATH_AMOUNT * 0.5),
		math.sin(idleTime) * BREATH_AMOUNT,
		0
	)

	-- 2. Mouse sway
	local mouseDelta = UserInputService:GetMouseDelta()
	swaySpring.target = Vector3.new(
		math.clamp(-mouseDelta.Y * SWAY_AMOUNT, -SWAY_MAX, SWAY_MAX),
		math.clamp(-mouseDelta.X * SWAY_AMOUNT, -SWAY_MAX, SWAY_MAX),
		0
	)
	local sway = stepSpring(swaySpring, dt)
	local swayCFrame = CFrame.Angles(sway.X, sway.Y, 0)

	-- 3. Walk bob + strafe tilt
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local speed = 0
	local targetTilt = 0

	if humanoid and root and humanoid.MoveDirection.Magnitude > 0 then
		local vel = root.AssemblyLinearVelocity
		speed = Vector3.new(vel.X, 0, vel.Z).Magnitude

		local rightVel = camera.CFrame.RightVector:Dot(Vector3.new(vel.X, 0, vel.Z))
		targetTilt = math.clamp(-rightVel / 16, -1, 1) * TILT_AMOUNT
	end

	tiltZ += (targetTilt - tiltZ) * (1 - math.exp(-10 * dt))

	if speed > 0.5 then
		bobTime += dt * BOB_SPEED * math.clamp(speed / 16, 0.5, 1.5)
		local bobX = math.cos(bobTime * 0.5) * BOB_AMOUNT
		local bobY = math.abs(math.sin(bobTime)) * BOB_AMOUNT
		bobCFrame = bobCFrame:Lerp(CFrame.new(bobX, -bobY, 0), 1 - math.exp(-10 * dt))
	else
		bobCFrame = bobCFrame:Lerp(CFrame.new(), 1 - math.exp(-10 * dt))
	end

	-- 4. Equip raise
	local equip = stepSpring(equipSpring, dt)
	local equipCFrame = CFrame.new(0, equip.Y, 0) * CFrame.Angles(equip.X, 0, 0)

	-- 5. Procedural reload dip & twist
	reloadSpring.target = if isReloading then Vector3.new(-0.35, -0.45, 0.1) else Vector3.zero
	local reload = stepSpring(reloadSpring, dt)
	local reloadCFrame = CFrame.new(reload.Z, reload.Y, 0) * CFrame.Angles(reload.X, 0, -reload.X * 0.8)

	-- 6. Recoil kick & recovery
	local rPos = stepSpring(recoilPosSpring, dt)
	local rRot = stepSpring(recoilRotSpring, dt)
	local recoilCFrame = CFrame.new(rPos) * CFrame.Angles(rRot.X, rRot.Y, rRot.Z)

	local finalCFrame = camera.CFrame
		* BASE_OFFSET
		* equipCFrame
		* reloadCFrame
		* breathCFrame
		* bobCFrame
		* swayCFrame
		* CFrame.Angles(0, 0, tiltZ)
		* recoilCFrame

	activeViewmodel:PivotTo(finalCFrame)
end

-- Public API

function ViewmodelController.Equip(tool: Tool?)
	if activeViewmodel then
		ViewmodelController.Unequip()
	end

	activeTool = tool

	local clone = VIEWMODEL_TEMPLATE:Clone()
	sanitizeViewmodel(clone)
	clone.Parent = camera
	activeViewmodel = clone

	attachToolModel(clone, tool)
	applyPlayerAppearance(clone)
	setCharacterArmsHidden(true)

	-- Reset state & trigger procedural equip raise
	idleTime = 0
	bobTime = 0
	bobCFrame = CFrame.new()
	tiltZ = 0
	isReloading = false

	equipSpring.pos = Vector3.new(-0.6, -1.2, 0)
	equipSpring.vel = Vector3.zero
	equipSpring.target = Vector3.zero

	recoilPosSpring.pos = Vector3.zero
	recoilPosSpring.vel = Vector3.zero
	recoilRotSpring.pos = Vector3.zero
	recoilRotSpring.vel = Vector3.zero
	swaySpring.pos = Vector3.zero
	swaySpring.vel = Vector3.zero
	reloadSpring.pos = Vector3.zero
	reloadSpring.vel = Vector3.zero

	renderConn = RunService.RenderStepped:Connect(update)
end

function ViewmodelController.Unequip()
	if renderConn then
		renderConn:Disconnect()
		renderConn = nil
	end

	isReloading = false
	activeTool = nil

	if activeWeaponModel then
		activeWeaponModel:Destroy()
		activeWeaponModel = nil
	end

	if activeViewmodel then
		activeViewmodel:Destroy()
		activeViewmodel = nil
	end

	setCharacterArmsHidden(false)
end

function ViewmodelController.KickRecoil(pitchDeg: number?, yawDeg: number?, pushback: number?)
	local pitch = math.rad(pitchDeg or 4)
	local yaw = math.rad((math.random() - 0.5) * 2 * (yawDeg or 1.5))
	local roll = math.rad((math.random() - 0.5) * 2 * 1.2)
	local back = pushback or 0.22

	recoilPosSpring.vel += Vector3.new(0, 0.4, back * 18)
	recoilRotSpring.vel += Vector3.new(pitch * 18, yaw * 14, roll * 12)
end

function ViewmodelController.SetReloading(reloading: boolean)
	isReloading = reloading
end

function ViewmodelController.GetViewmodel(): Model?
	return activeViewmodel
end

return ViewmodelController