--!nonstrict
-- The only code on the client that sends weapon input to the server:
-- the aim point, pulling and releasing the trigger, and reload.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local SharedFolder = ReplicatedStorage:WaitForChild("SharedWeaponSystem")
local Names = require(SharedFolder.Modules.Names)
local RemoteAccess = require(SharedFolder.Modules.RemoteAccess)
local Trove = require(SharedFolder.Packages.Trove)
local ignoredByGuns = require(SharedFolder.Modules.RayFilter)

local AIM_RANGE = 1000
local MOVE_THRESHOLD = 0.01 -- studs the aim must move before it is sent again
local SEND_INTERVAL = 1 / 30 -- the server accepts more, but this is plenty

local InputController = {}

-- `controls` holds the InputActions (Shoot, Reload). `guiValues` provides
-- FirstPerson, which decides where the crosshair sits for gamepad aiming.
function InputController.start(controls: Instance, guiValues: Instance): () -> ()
	local player = Players.LocalPlayer
	local camera = workspace.CurrentCamera

	local shoot = RemoteAccess.get(Names.Remotes.Shoot)
	local reload = RemoteAccess.get(Names.Remotes.Reload)
	local aim = RemoteAccess.get(Names.Remotes.Aim)

	local trove = Trove.new()

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	local function updateFilter()
		local list = table.clone(ignoredByGuns)
		if player.Character then
			table.insert(list, player.Character)
		end
		params.FilterDescendantsInstances = list
	end
	trove:Connect(player.CharacterAdded, updateFilter)
	updateFilter()

	-- World position under the mouse (or crosshair), or nil if the player is not holding a tool.
	local function sampleAim(): Vector3?
		local character = player.Character
		if not character or not character.Parent or not character:FindFirstChildOfClass("Tool") then
			return nil
		end

		local ray
		if UserInputService.MouseEnabled and not UserInputService.GamepadEnabled then
			local location = UserInputService:GetMouseLocation()
			ray = camera:ViewportPointToRay(location.X, location.Y)
		else
			local firstPerson = guiValues:FindFirstChild("FirstPerson")
			local offset = if firstPerson and firstPerson.Value then Vector2.new(0.5, 0.5) else Vector2.new(0.5, 0.3)
			local point = camera.ViewportSize * offset
			ray = camera:ViewportPointToRay(point.X, point.Y)
		end

		local result = workspace:Raycast(ray.Origin, ray.Direction * AIM_RANGE, params)
		return if result then result.Position else ray.Origin + ray.Direction * AIM_RANGE
	end

	local lastSent = Vector3.zero
	local lastSentAt = 0
	trove:Connect(RunService.RenderStepped, function()
		local now = os.clock()
		if now - lastSentAt < SEND_INTERVAL then
			return
		end

		local position = sampleAim()
		if not position or (position - lastSent).Magnitude < MOVE_THRESHOLD then
			return
		end

		lastSent = position
		lastSentAt = now
		aim:FireServer(position, workspace:GetServerTimeNow())
	end)

	trove:Connect(controls.Shoot.Pressed, function()
		-- Send a fresh aim with the click so the first shot goes where the player is pointing.
		local position = sampleAim() or lastSent
		lastSent = position
		shoot:FireServer(true, position, workspace:GetServerTimeNow())
	end)
	trove:Connect(controls.Shoot.Released, function()
		shoot:FireServer(false)
	end)
	trove:Connect(controls.Reload.Pressed, function()
		reload:FireServer(true)
	end)

	return function()
		trove:Destroy()
	end
end

return InputController
