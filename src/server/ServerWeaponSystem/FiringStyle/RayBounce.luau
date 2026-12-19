--!strict
-- A ray that ricochets off whatever it hits, up to MAX_BOUNCES segments.
-- Like the sharpshooter revolver from ULTRAKILL.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponTypes = require(ReplicatedStorage.SharedWeaponSystem.Modules.WeaponTypes)
local Aim = require(script.Parent.Parent.Shot.Aim)

local RayBounce: WeaponTypes.FiringStyle = {
	fire = function(ctx)
		local shots: { WeaponTypes.Shot } = {}
		local data = ctx.data

		for index = 1, ctx.shots do
			local origin, direction, fireTime = Aim.shot(ctx, index, data.SPREAD)
			table.insert(shots, {
				origin = origin,
				direction = direction,
				fireTime = fireTime,
				range = data.RANGE,
				damageScale = 1,
				radius = data.SPHERE_RAY_RADIUS,
				segments = math.max(1, data.MAX_BOUNCES or 1),
				segmentSpread = data.SPREAD,
				vfx = "MultiBeam", -- every ricochet draws its own beam
			})
		end

		return shots
	end,
}

return RayBounce
