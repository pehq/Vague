--!strict
-- Every name the weapon system shares between scripts lives here, so nothing
-- is typed as a loose string in a dozen files.
--
-- The remote and attribute names match the instances that already exist in the
-- place file, so introducing this module changes no assets.

return table.freeze({
	Tags = table.freeze({
		Gun = "PekuGun", -- put on every Tool that should behave as a gun
		Configured = "Configured", -- set by the server once a gun is ready
		NoDamage = "NoDamage", -- put on a character/humanoid that guns must ignore
		RollbackTarget = "RollbackTarget", -- put on an NPC character so shots are lag-compensated against it
											-- (player characters are always registered)
	}),

	-- Keys are what the code uses, values are the instance names.
	Remotes = table.freeze({
		Shoot = "Shoot",
		Reload = "Reload",
		Aim = "Mouse", -- the aim remote has always been called "Mouse"
		DamageIndicator = "DamageIndicator",
		VFX = "UnreliableVFX",
	}),

	-- Tool attributes that mirror server state to clients.
	Attributes = table.freeze({
		WeaponData = "WeaponData", -- set by the designer: the WeaponData module name
		Name = "Name",
		Description = "Description",
		Ammo = "Ammo",
		MaxAmmo = "MaxAmmo",
		Shooting = "Shooting",
		Reloading = "Reloading",
		Equipped = "Equipped",
	}),

	-- Where the crosshair sits on screen for touch and gamepad players, as a fraction of the
	-- screen. Shared so that where the UI draws it and where the input code aims never differ.
	Crosshair = table.freeze({
		FirstPerson = table.freeze({ x = 0.5, y = 0.5 }),
		ThirdPerson = table.freeze({ x = 0.5, y = 0.3 }),
	}),

	-- Shared limits used by both sides.
	MaxAimOriginDistance = 150, -- studs between a shooter and the camera origin they report
	AimRange = 1000, -- how far the server looks along the camera ray for what the crosshair is over
	MaxRewindSeconds = 1, -- how far back a client timestamp may point
})
