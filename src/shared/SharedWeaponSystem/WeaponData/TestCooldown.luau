--TEST: spam-clicking. Only one pull per FIRE_COOLDOWN (1.5s) is accepted.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Cooldown",
	FIRETYPE = "Semi",
	FIRERATE = 600,
	FIRE_COOLDOWN = 1.5,
})
