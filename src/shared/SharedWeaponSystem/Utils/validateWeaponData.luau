--!strict

--[=[
@class validateWeaponData
Validation function for weapon configuration tables.
]=]
-- Checks a weapon data table once, when a gun is first set up, and returns a
-- list of problems. An empty list means the data is usable.

local FIRE_TYPES = { Auto = true, Semi = true, Burst = true }
local RAYCAST_TYPES = { Ray = true, Sphere = true }

local function validateWeaponData(data: any): { string }
	if typeof(data) ~= "table" then
		return { "weapon data must be a table" }
	end

	local problems: { string } = {}

	local function number(field: string, minimum: number?)
		local value = data[field]
		if typeof(value) ~= "number" or value ~= value then
			table.insert(problems, `{field} must be a number`)
		elseif minimum ~= nil and value < minimum then
			table.insert(problems, `{field} must be at least {minimum}`)
		end
	end

	number("FIRERATE", 1)
	number("RANGE", 1)
	number("FIRE_COOLDOWN", 0)
	number("SPREAD", 0)
	number("BULLETS", 0)
	number("MAX_BULLETS", 1)

	if not FIRE_TYPES[data.FIRETYPE] then
		table.insert(problems, 'FIRETYPE must be "Auto", "Semi" or "Burst"')
	end
	if not RAYCAST_TYPES[data.RAYCAST_TYPE] then
		table.insert(problems, 'RAYCAST_TYPE must be "Ray" or "Sphere"')
	end

	if data.RELOAD then
		number("RELOAD_TIME", 0)
	end

	local damage = data.BODY_DAMAGE
	if typeof(damage) ~= "table" or typeof(damage[Enum.Limb.Unknown]) ~= "number" then
		table.insert(problems, "BODY_DAMAGE must be a table with an Enum.Limb.Unknown entry")
	end

	-- ANIMATIONS always has the same shape; an empty string means "no animation".
	local animations = data.ANIMATIONS
	if typeof(animations) ~= "table" then
		table.insert(problems, 'ANIMATIONS must be a table (use "" for an animation you do not have)')
	else
		for _, name in { "Idle", "Reload", "Shoot" } do
			if typeof(animations[name]) ~= "string" then
				table.insert(problems, `ANIMATIONS.{name} must be a string (use "" for none)`)
			end
		end
	end

	if data.GUNTYPE == "Shotgun" then
		number("BULLETS_PER_SHOT", 1)
		number("SHOTGUN_SPREAD", 0)
	elseif data.GUNTYPE == "RayBounce" then
		number("MAX_BOUNCES", 1)
	elseif data.GUNTYPE == "SwiftCast" then
		number("PROJECTILE_SPEED", 1)
	end

	return problems
end

return validateWeaponData
