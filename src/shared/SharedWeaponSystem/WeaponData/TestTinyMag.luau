--TEST: a 3-round magazine and a 5 second reload. Empty magazine stops firing; unequip mid-reload cancels without refilling; reloading twice quickly must not stack.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Tiny Magazine",
	FIRETYPE = "Auto",
	BULLETS = 3,
	MAX_BULLETS = 3,
	RELOAD_TIME = 5,
})
