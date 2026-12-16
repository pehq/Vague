--TEST: GUNTYPE names a style that does not exist ("Laser"). It must fall back to Default.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Unknown Type",
	GUNTYPE = "Laser",
	FIRETYPE = "Auto",
})
