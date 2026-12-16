--TEST: one shot per click. Holding the button must not repeat.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Semi",
	FIRETYPE = "Semi",
	FIRERATE = 600,
})
