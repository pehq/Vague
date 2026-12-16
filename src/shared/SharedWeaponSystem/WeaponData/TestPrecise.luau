--TEST: zero spread, long range. Every shot must land exactly on the aim point.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Precise",
	FIRETYPE = "Semi",
	FIRERATE = 300,
	SPREAD = 0,
	RANGE = 1000,
})
