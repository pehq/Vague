--TEST: SwiftCast projectile that is a sphere cast (radius 1.5): hits near misses, and the cosmetic ball is bigger.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: SwiftCast Sphere",
	GUNTYPE = "SwiftCast",
	FIRETYPE = "Auto",
	FIRERATE = 240,
	RANGE = 600,
	RAYCAST_TYPE = "Sphere",
	SPHERE_RAY_RADIUS = 1.5,
	PROJECTILE_SPEED = 200,
	PROJECTILE_GRAVITY = 0,
	SPREAD = 0.5,
})
