--TEST: 100 shots per second: several shots per frame, ammo accounting, VFX volume.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: High Fire Rate",
	FIRETYPE = "Auto",
	FIRERATE = 8*60*60*60, --Shots per frame * frames * seconds * minutes
	SPREAD = 3,
	BULLETS = 100000000*60,
	MAX_BULLETS = 100000000*60,
	BODY_DAMAGE = Base.flatDamage(2),
})
