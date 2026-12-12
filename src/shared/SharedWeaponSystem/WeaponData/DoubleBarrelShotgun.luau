return {
	NAME = "Double-barreled shotgun",
	DESCRIPTION = "",
	TYPE = "Shotgun",

	FIRERATE = 2 * 60,
	RANGE = 500,
	FIRE_COOLDOWN = 0.3,
	FIRETYPE = "Semi",
	BURST_SHOTS = 3,
	
	SPREAD = 0.07,
	ACCURACY_MULTIPLIER = 2,
	KNOCKBACK_FORCE = 0, 

	CARTRIDGE = "",
	RELOAD = true,
	BULLETS = 2,
	MAX_BULLETS = 2,
	RELOAD_TIME = 1,

	BODY_DAMAGE = {
		[Enum.Limb.Unknown] = 10 * 3,
		[Enum.Limb.Head] = 15 * 3,
		[Enum.Limb.Torso] = 10 * 3,
		[Enum.Limb.RightArm] = 9 * 3,
		[Enum.Limb.LeftArm] = 9 * 3,
		[Enum.Limb.RightLeg] = 7 * 3,
		[Enum.Limb.LeftLeg] = 7 * 3,
	},

	RAYCAST_TYPE = "Ray",
	SPHERE_RAY_RADIUS = .5,
	
	GUNTYPE = "Shotgun",

	BULLETS_PER_SHOT = 6,
	PRIMARY_RANGE = 36,
	SECONDARY_RANGE = 30,
	SHOTGUN_SPREAD = 5,

	--Laser
	LASER_SECOND_PERSISTENCE = 1,

	--RayBounce
	MAX_BOUNCES = 5,

	LIFE_TIME = 10,
	MAX_PROJECTILE = 1000,
	PROJECTILE_RADIUS = 1,
	PROJECTILE_SPEED = 600,
	PROJECTILE_LAUNCH_POWER = 1,
	
	PP_TYPE = "Bouncing",
	PP_TIMESCALE = 1, 
	PP_GRAVITY_ENABLED = false,
	PP_GRAVITY_FORCE = 1,
	PP_REFLECT_ENABLED = false,

	
	TRAITS = {
		EXPLOSIVE_SHOTS = false,
		INSTAKILL = false, 
		MLG = false, 
		SPLATTER = false, 
		RANDOM_DAMAGE = false, 
		LIFESTEAL = false 
	},

	ANIMATIONS = {
		Idle = "rbxassetid://139910156929242",
		Reload = "rbxassetid://111849297455299",
		Shoot = "rbxassetid://102081206061059"
	}
}