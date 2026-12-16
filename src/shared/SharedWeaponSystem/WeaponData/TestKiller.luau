--TEST: 100 damage per hit. Kills in one shot: Killed signal, respawn, friendly fire on and off, NoDamage-tagged targets.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Killer",
	FIRETYPE = "Semi",
	FIRERATE = 120,
	BULLETS = 10,
	MAX_BULLETS = 10,
	BODY_DAMAGE = Base.flatDamage(100),
})
