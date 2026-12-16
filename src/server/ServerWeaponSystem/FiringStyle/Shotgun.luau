--!strict
-- Several pellets per shot. The first pellet is the "primary": it is never
-- affected by spread. The rest are the "secondary" pellets, which are.
--
-- Damage mode (data.SHOTGUN_DAMAGE_MODE):
--   "Divided"   (default) every pellet does BODY_DAMAGE / BULLETS_PER_SHOT, so a
--               full volley adds up to one BODY_DAMAGE, as the weapon data comments describe.
--   "PerPellet" every pellet does the full BODY_DAMAGE (the old behaviour).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponTypes = require(ReplicatedStorage.SharedWeaponSystem.Modules.WeaponTypes)
local SpreadDir = require(ReplicatedStorage.SharedWeaponSystem.Utils.SpreadDir)
local Aim = require(script.Parent.Parent.Shot.Aim)

local Shotgun: WeaponTypes.FiringStyle = {
	fire = function(ctx)
		local shots: { WeaponTypes.Shot } = {}
		local data = ctx.data

		local pellets = math.max(1, data.BULLETS_PER_SHOT or 1)
		local damageScale = if data.SHOTGUN_DAMAGE_MODE == "PerPellet" then 1 else 1 / pellets
		local primaryRange = data.PRIMARY_RANGE or data.RANGE
		local secondaryRange = data.SECONDARY_RANGE or data.RANGE
		local spread = data.SHOTGUN_SPREAD or data.SPREAD

		for volley = 1, ctx.shots do
			local target = Aim.target(ctx, volley)
			local aimDirection = Aim.direction(ctx.muzzle, target, 0)

			for pellet = 1, pellets do
				local primary = pellet == 1
				table.insert(shots, {
					origin = ctx.muzzle,
					direction = if primary then aimDirection else SpreadDir(aimDirection, spread),
					range = if primary then primaryRange else secondaryRange,
					damageScale = damageScale,
					radius = data.SPHERE_RAY_RADIUS,
					vfx = "ShotgunFire",
					group = volley, -- one VFX call per volley
				})
			end
		end

		return shots
	end,
}

return Shotgun
