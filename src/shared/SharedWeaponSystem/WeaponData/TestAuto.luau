--TEST: fires continuously while held, at 10 shots per second.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Auto",
	FIRETYPE = "Auto",
	FIRERATE = 600,
})
