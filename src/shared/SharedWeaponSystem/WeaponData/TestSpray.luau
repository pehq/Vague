--TEST: wide random spread (6 degrees). Hits should scatter around the aim point.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Spray",
	FIRETYPE = "Auto",
	FIRERATE = 900,
	SPREAD = 6,
	BULLETS = 60,
	MAX_BULLETS = 60,
})
