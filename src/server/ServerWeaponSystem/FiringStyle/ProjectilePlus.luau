--!nonstrict
-- Launches a travelling projectile with the ProjectilePlus library. The library
-- resolves the hit later, so this style returns no instant shots and reports
-- the hit through `ctx.damage` when it lands.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponTypes = require(ReplicatedStorage.SharedWeaponSystem.Modules.WeaponTypes)
local ProjectilePlus = require(ReplicatedStorage.SharedWeaponSystem.LocalDependencies.ProjectilePlus)
local Aim = require(script.Parent.Parent.Shot.Aim)

local ProjectileStyle: WeaponTypes.FiringStyle = {
	fire = function(ctx)
		local data = ctx.data

		-- The projectile outlives this call, so give it its own filter.
		local filter = RaycastParams.new()
		filter.FilterType = ctx.filter.FilterType
		filter.FilterDescendantsInstances = ctx.filter.FilterDescendantsInstances

		for index = 1, ctx.shots do
			local target = Aim.target(ctx, index)
			local direction = Aim.direction(ctx.muzzle, target, data.SPREAD)

			local projectile = ProjectilePlus.CreateProjectile(
				ctx.owner,
				"Laser",
				data.PROJECTILE_RADIUS,
				direction * data.PROJECTILE_LAUNCH_POWER,
				ctx.muzzle,
				data.LIFE_TIME,
				data.PROJECTILE_SPEED,
				filter
			)
			projectile.GravityEnabled = true

			-- The library does not report which limb was hit, so use the base damage.
			projectile.HitSomeone:Once(function(hit)
				local humanoid = hit:FindFirstChildOfClass("Humanoid")
				if humanoid then
					ctx.damage(humanoid, nil, Enum.Limb.Unknown, 1)
				end
			end)
		end

		return {}
	end,
}

return ProjectileStyle
