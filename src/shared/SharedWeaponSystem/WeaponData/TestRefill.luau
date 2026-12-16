--TEST: starts with 5 rounds (BULLETS) and a reload refills to 30 (MAX_BULLETS).
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Refill",
	FIRETYPE = "Auto",
	BULLETS = 5,
	MAX_BULLETS = 30,
	RELOAD_TIME = 2,
})
