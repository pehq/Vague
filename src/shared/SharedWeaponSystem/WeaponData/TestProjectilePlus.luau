--TEST: the older ProjectilePlus style (kept for comparison). Uses the PROJECTILE_ fields.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: ProjectilePlus",
	GUNTYPE = "ProjectilePlus",
	FIRETYPE = "Semi",
	FIRERATE = 120,
	LIFE_TIME = 10,
	PROJECTILE_RADIUS = 1,
	PROJECTILE_SPEED = 600,
	PROJECTILE_LAUNCH_POWER = 1,
})
