--!nonstrict
-- A travelling projectile simulated on the server with SwiftCast.
--
-- The server runs an instance-less projectile (no part, cheap) and applies
-- damage when it hits. Clients are told to draw a matching cosmetic projectile
-- through the VFX remote (VFX/SwiftCastProjectile). This style returns no
-- instant shots, because the projectile resolves its own hit later.
--
-- Weapon data (GUNTYPE = "SwiftCast"):
--   PROJECTILE_SPEED    studs per second                              (required)
--   LIFE_TIME           seconds before the projectile expires         (default 5)
--   RANGE               studs it may travel before expiring
--   PROJECTILE_GRAVITY  fraction of workspace gravity applied, 0 = a straight line (default 0)
--   RAYCAST_TYPE        "Ray" or "Sphere"; a Sphere uses SPHERE_RAY_RADIUS
--   SPREAD              degrees of random spread, as for every other style

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedFolder = ReplicatedStorage:WaitForChild("SharedWeaponSystem")
local Packages = ReplicatedStorage.Packages

local SwiftCast = require(Packages.SwiftCast)
local WeaponTypes = require(SharedFolder.Modules.WeaponTypes)
local Aim = require(script.Parent.Parent.Shot.Aim)
local Resolve = require(script.Parent.Parent.Shot.Resolve)

local DEFAULT_LIFE_TIME = 5

local SwiftCastStyle: WeaponTypes.FiringStyle = {
	fire = function(ctx)
		local data = ctx.data

		local speed = data.PROJECTILE_SPEED or 300
		local maxTime = data.LIFE_TIME or DEFAULT_LIFE_TIME
		local maxDistance = data.RANGE
		local acceleration = Vector3.new(0, -workspace.Gravity * (data.PROJECTILE_GRAVITY or 0), 0)

		local useSphere = data.RAYCAST_TYPE == "Sphere"
		local radius = if useSphere then (data.SPHERE_RAY_RADIUS or 0.5) else nil

		for index = 1, ctx.shots do
			local origin, direction = Aim.shot(ctx, index, data.SPREAD)
			local velocity = direction * speed

			-- The projectile outlives this call, so it gets its own filter.
			local filter = RaycastParams.new()
			filter.FilterType = ctx.filter.FilterType
			filter.FilterDescendantsInstances = ctx.filter.FilterDescendantsInstances

			local projectile = SwiftCast.SpawnProjectile({
				Position = origin,
				Velocity = velocity,
				Acceleration = acceleration,
				MaxFlyTime = maxTime,
				MaxFlyDistance = maxDistance,
				RaycastParams = filter,
				RaycastFunction = if useSphere then SwiftCast.RaycastFunctions.Spherecast else SwiftCast.RaycastFunctions.Raycast,
				SpherecastRadius = radius,
				OnHit = function(_projectile, result)
					local part = result.Instance
					if not part:IsA("BasePart") then
						return
					end

					local humanoid, limb = Resolve.humanoidFromPart(part)
					if humanoid then
						ctx.damage(humanoid, part, limb, 1)
					end
				end,
			})

			-- The shot happened `elapsed` seconds before this step. Catch the projectile up, so
			-- several shots in one frame are spread along their path instead of all starting
			-- at the muzzle. Hits during the catch-up are detected as usual.
			local elapsed = ctx.now - ctx.times[index]
			if elapsed > 0 then
				SwiftCast.StepProjectile(projectile, elapsed)
			end

			-- radius is sent as 0 for a plain ray: a nil in the middle of remote arguments is easy to lose.
			ctx.vfx("SwiftCastProjectile", origin, velocity, acceleration, maxTime, maxDistance, radius or 0, ctx.owner)
		end

		return {}
	end,
}

return SwiftCastStyle
