--!strict
-- One bullet per shot, aimed at the player's target with the weapon's spread.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponTypes = require(ReplicatedStorage.SharedWeaponSystem.Scripts.WeaponTypes)
local Aim = require(script.Parent.Parent.Shot.Aim)

local Default: WeaponTypes.FiringStyle = {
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
				vfx = "Pewpews",
				group = 0, -- every bullet of this step shares one VFX call
			})
		end

		return shots
	end,
}

return Default
