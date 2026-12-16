--TEST: 100 shots per second: several shots per frame, ammo accounting, VFX volume.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: High Fire Rate",
	FIRETYPE = "Auto",
	FIRERATE = 6000,
	SPREAD = 1,
	BULLETS = 600,
	MAX_BULLETS = 600,
	BODY_DAMAGE = Base.flatDamage(2),
})
