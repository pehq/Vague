--!nonstrict
-- The only code on the client that sends weapon input to the server:
-- where the player is aiming, pulling and releasing the trigger, and reload.
--
-- The client reports its aim as the camera ray (a start position and a unit
-- direction) and never works out an end point. It does not raycast and does not
-- decide where a bullet goes; the server turns the ray into a shot, so that
-- aiming mechanics (spread, convergence, recoil) can live on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local SharedFolder = ReplicatedStorage:WaitForChild("SharedWeaponSystem")
local Packages = ReplicatedStorage.Packages

local Names = require(SharedFolder.Scripts.Names)
local RemoteAccess = require(SharedFolder.Scripts.RemoteAccess)
local Trove = require(Packages.Trove)
local ClientState = require(script.Parent.ClientState)

local ORIGIN_THRESHOLD = 0.01 -- studs the camera must move before a new sample is sent
local DIRECTION_THRESHOLD = 1e-4 -- change in the unit direction (about 0.006 degrees)
-- The server steps once per frame and a gun can fire several shots per step, so it wants
-- a fresh sample about every step. The server accepts a bit more than this.
local SEND_INTERVAL = 1 / 60

local InputController = {}

-- `controls` holds the InputActions (Shoot, Reload). Whether the camera is in first person
-- (from ClientState) decides where the crosshair sits for touch and gamepad aiming.
function InputController.start(controls: Instance): () -> ()
	local player = Players.LocalPlayer
	local camera = workspace.CurrentCamera

	local shoot = RemoteAccess.get(Names.Remotes.Shoot)
	local reload = RemoteAccess.get(Names.Remotes.Reload)
	local aim = RemoteAccess.get(Names.Remotes.Aim)

	local trove = Trove.new()

	-- The camera ray under the mouse (or the crosshair): its origin and unit direction.
	-- Returns nil if the player is not holding a tool.
	local function sampleAim(): (Vector3?, Vector3?)
		local character = player.Character
		if not character or not character.Parent or not character:FindFirstChildOfClass("Tool") then
			return nil, nil
		end

		local ray
		if UserInputService.MouseEnabled and not UserInputService.GamepadEnabled then
			local location = UserInputService:GetMouseLocation()
			ray = camera:ViewportPointToRay(location.X, location.Y)
		else
			local crosshair = if ClientState.get("FirstPerson") then Names.Crosshair.FirstPerson else Names.Crosshair.ThirdPerson
			local offset = Vector2.new(crosshair.x, crosshair.y)
			local point = camera.ViewportSize * offset
			ray = camera:ViewportPointToRay(point.X, point.Y)
		end

		return ray.Origin, ray.Direction.Unit
	end

	local lastOrigin, lastDirection = Vector3.zero, Vector3.zero
	local lastSentAt = 0
	trove:Connect(RunService.RenderStepped, function()
		local now = os.clock()
		if now - lastSentAt < SEND_INTERVAL then
			return
		end

		local origin, direction = sampleAim()
		if not origin then
			return
		end

		if (origin - lastOrigin).Magnitude < ORIGIN_THRESHOLD and (direction - lastDirection).Magnitude < DIRECTION_THRESHOLD then
			return -- the camera has not moved
		end

		lastOrigin, lastDirection = origin, direction
		lastSentAt = now
		aim:FireServer(origin, direction, workspace:GetServerTimeNow())
	end)

	trove:Connect(controls.Shoot.Pressed, function()
		-- Send a fresh sample with the click so the first shot goes where the player is pointing.
		local origin, direction = sampleAim()
		if origin then
			lastOrigin, lastDirection = origin, direction
			shoot:FireServer(true, origin, direction, workspace:GetServerTimeNow())
		else
			shoot:FireServer(true)
		end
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
