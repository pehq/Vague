--!nonstrict
-- Shared defaults for the Test* weapons, so each test weapon only shows what it
-- changes. Delete this file together with the Test* weapons when you no longer
-- need them. Real weapons should be written out in full like ExampleGun.

local DEFAULTS = {
	NAME = "Test Gun",
	DESCRIPTION = "",
	TYPE = "TEST",

	FIRERATE = 600, -- shots per minute
	RANGE = 500,
	FIRE_COOLDOWN = 0.2,
	FIRETYPE = "Auto",
	BURST_SHOTS = 3,
	SPREAD = 0.3,

	RELOAD = true,
	BULLETS = 30, -- ammo the gun starts with
	MAX_BULLETS = 30, -- ammo a reload refills to
	RELOAD_TIME = 2,

	RAYCAST_TYPE = "Ray",
	SPHERE_RAY_RADIUS = 0.5,
	GUNTYPE = "Default",

	-- Always all three entries, always strings: "" means no animation.
	--TODO: Animations are terrible right now, need to hire an animator for gun animations later.
	ANIMATIONS = { Idle = "", Reload = "", Shoot = "" },
	FIRST_PERSON_ANIMATIONS = {}, --Animations for the Viewmodel
	THIRD_PERSON_ANIMATIONS = {}, --Animations for the Roblox character, replicated on server.
	-- ANIMATIONS = {
	-- 	Idle = "rbxassetid://139910156929242",
	-- 	Reload = "rbxassetid://111849297455299",
	-- 	Shoot = "rbxassetid://102081206061059",
	-- },
}

local TestWeaponBase = {}

-- Damage per limb: unknown (also the fallback), head, torso, each arm, each leg.
function TestWeaponBase.damage(unknown: number, head: number, torso: number, arm: number, leg: number)
	return {
		[Enum.Limb.Unknown] = unknown,
		[Enum.Limb.Head] = head,
		[Enum.Limb.Torso] = torso,
		[Enum.Limb.RightArm] = arm,
		[Enum.Limb.LeftArm] = arm,
		[Enum.Limb.RightLeg] = leg,
		[Enum.Limb.LeftLeg] = leg,
	}
end

-- Same damage everywhere.
function TestWeaponBase.flatDamage(amount: number)
	return TestWeaponBase.damage(amount, amount, amount, amount, amount)
end

-- Builds a weapon: the defaults with `overrides` on top. Field types never change:
-- ANIMATIONS always has Idle, Reload and Shoot, and "" means "no animation".
function TestWeaponBase.new(overrides)
	local data = table.clone(DEFAULTS)
	data.ANIMATIONS = table.clone(DEFAULTS.ANIMATIONS)
	data.BODY_DAMAGE = TestWeaponBase.damage(10, 20, 10, 8, 6)

	for key, value in overrides do
		data[key] = value
	end
	return data
end

return TestWeaponBase
