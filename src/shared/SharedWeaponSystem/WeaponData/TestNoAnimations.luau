--TEST: every animation is "" (none), written out explicitly. Everything must still work, with no errors.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: No Animations",
	FIRETYPE = "Auto",
	ANIMATIONS = { Idle = "", Reload = "", Shoot = "" }, --"" means no animation
})
