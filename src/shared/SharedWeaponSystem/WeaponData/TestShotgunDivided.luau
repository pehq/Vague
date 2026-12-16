--TEST: 12 pellets with damage DIVIDED across them. A point-blank volley that lands every pellet does about 60 in total.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Shotgun (Divided)",
	GUNTYPE = "Shotgun",
	FIRETYPE = "Semi",
	FIRERATE = 120,
	BULLETS = 8,
	MAX_BULLETS = 8,
	BODY_DAMAGE = Base.flatDamage(60),
	BULLETS_PER_SHOT = 12,
	PRIMARY_RANGE = 60, --the first pellet: exact aim, no spread
	SECONDARY_RANGE = 50, --the other pellets: spread
	SHOTGUN_SPREAD = 5,
	SHOTGUN_DAMAGE_MODE = "Divided",
})
