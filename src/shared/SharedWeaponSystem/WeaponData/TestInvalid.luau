--TEST: deliberately broken data. The server must log "weapon data "TestInvalid" is invalid: ..." and the tool must NOT behave as a gun.
--This file does not use TestWeaponBase on purpose.
return {
	NAME = "Test: Invalid",
	FIRERATE = "fast", --not a number
	FIRETYPE = "Full", --not Auto/Semi/Burst
	--RANGE, FIRE_COOLDOWN, SPREAD, BULLETS, MAX_BULLETS are missing
	RAYCAST_TYPE = "Laser", --not Ray/Sphere
	BODY_DAMAGE = {}, --no Enum.Limb.Unknown entry
}
