--TEST: SwiftCast with gravity: a slow lobbed shot (120 studs/s, 25% gravity). Aim above the target.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: SwiftCast Arc",
	GUNTYPE = "SwiftCast",
	FIRETYPE = "Semi",
	FIRERATE = 120,
	RANGE = 800,
	PROJECTILE_SPEED = 120,
	PROJECTILE_GRAVITY = 0.25,
	LIFE_TIME = 8,
})
