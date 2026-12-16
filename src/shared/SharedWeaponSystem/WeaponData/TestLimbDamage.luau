--TEST: a different damage per body part. Shoot a dummy and read its health drop: head 50, torso 25, arm 10, leg 5, anything else 1.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Limb Damage",
	FIRETYPE = "Semi",
	FIRERATE = 300,
	BODY_DAMAGE = Base.damage(1, 50, 25, 10, 5),
})
