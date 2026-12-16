--TEST: 12 pellets, each doing FULL damage (the old behaviour). A point-blank volley can do up to 120.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Shotgun (Per Pellet)",
	GUNTYPE = "Shotgun",
	FIRETYPE = "Semi",
	FIRERATE = 120,
	BULLETS = 8,
	MAX_BULLETS = 8,
	BODY_DAMAGE = Base.flatDamage(10),
	BULLETS_PER_SHOT = 12,
	PRIMARY_RANGE = 60,
	SECONDARY_RANGE = 50,
	SHOTGUN_SPREAD = 5,
	SHOTGUN_DAMAGE_MODE = "PerPellet",
})
