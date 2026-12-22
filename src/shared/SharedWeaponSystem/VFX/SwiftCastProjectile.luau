--!nonstrict
-- Client side: draws a cosmetic projectile that follows the same path as the
-- server's SwiftCast projectile. It never deals damage. It stops where the
-- client's own raycast says it hit, which matches the server's except in rare
-- cases of lag, and it is removed when it expires.
--
-- Called through the VFX remote as (radius is 0 for a plain ray)
--   ("SwiftCastProjectile", origin, velocity, acceleration, maxTime, maxDistance, radius, owner)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedFolder = ReplicatedStorage:WaitForChild("SharedWeaponSystem")
local Packages = ReplicatedStorage.Packages

local SwiftCast = require(Packages.SwiftCast)
local ignoredByGuns = require(SharedFolder.Scripts.RayFilter)

local COLOR = Color3.fromRGB(255, 200, 80)
local DEFAULT_SIZE = 0.4
local TRAIL_SECONDS = 0.15

return function(
	origin: Vector3,
	velocity: Vector3,
	acceleration: Vector3,
	maxTime: number,
	maxDistance: number,
	radiusArg: number?,
	owner: Instance?
)
	-- 0 (or nil) means a plain ray; a positive radius means a sphere cast.
	local radius = if radiusArg and radiusArg > 0 then radiusArg else nil
	local size = if radius then math.max(radius * 2, 0.1) else DEFAULT_SIZE

	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Material = Enum.Material.Neon
	part.Color = COLOR
	part.Size = Vector3.one * size
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = CFrame.new(origin)

	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, size / 2, 0)
	top.Parent = part
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -size / 2, 0)
	bottom.Parent = part

	local trail = Instance.new("Trail")
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Lifetime = TRAIL_SECONDS
	trail.Color = ColorSequence.new(COLOR)
	trail.LightEmission = 1
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Parent = part

	part.Parent = workspace.Terrain

	local filter = table.clone(ignoredByGuns)
	if typeof(owner) == "Instance" then
		table.insert(filter, owner)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = filter

	SwiftCast.SpawnProjectile({
		Position = origin,
		Velocity = velocity,
		Acceleration = acceleration,
		MaxFlyTime = maxTime,
		MaxFlyDistance = maxDistance,
		RaycastParams = params,
		RaycastFunction = if radius then SwiftCast.RaycastFunctions.Spherecast else SwiftCast.RaycastFunctions.Raycast,
		SpherecastRadius = radius,
		ProjectilePart = part,
		OnDestroy = function()
			part:Destroy()
		end,
	})
end
