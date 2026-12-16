--TEST: no ANIMATIONS table at all. Everything must still work, with no errors.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: No Animations",
	FIRETYPE = "Auto",
	ANIMATIONS = false,
})
