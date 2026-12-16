--TEST: RELOAD = false means infinite ammo. The ammo count never drops and R does nothing.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: No Reload",
	FIRETYPE = "Auto",
	RELOAD = false,
	BULLETS = 10,
	MAX_BULLETS = 10,
})
