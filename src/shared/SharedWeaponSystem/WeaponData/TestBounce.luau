--TEST: RayBounce: the shot ricochets off up to 5 surfaces. Stand in a corridor. Beams should follow every bounce.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Ray Bounce",
	GUNTYPE = "RayBounce",
	FIRETYPE = "Semi",
	FIRERATE = 120,
	SPREAD = 0,
	RANGE = 300,
	MAX_BOUNCES = 5,
})
