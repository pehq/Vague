--TEST: SwiftCast, straight line at 250 studs/s. Server damage plus a cosmetic projectile on every client.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: SwiftCast",
	GUNTYPE = "SwiftCast",
	FIRETYPE = "Auto",
	FIRERATE = 300,
	RANGE = 600,
	PROJECTILE_SPEED = 250,
	PROJECTILE_GRAVITY = 0,
	LIFE_TIME = 5,
})
