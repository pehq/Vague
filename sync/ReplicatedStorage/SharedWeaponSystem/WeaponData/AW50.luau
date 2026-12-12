return {
	NAME = "Accuracy International AW50",
	DESCRIPTION = "",
	TYPE = "Anti-Material Rifle",

	FIRERATE = 60,
	RANGE = 1500 * .28,
	FIRE_COOLDOWN = 2,
	FIRETYPE = "Semi",
	BURST_SHOTS = 3,
	
	SPREAD = 0.07,
	ACCURACY_MULTIPLIER = 2,
	KNOCKBACK_FORCE = 0, 

	CARTRIDGE = ".50 BMG",
	RELOAD = true,
	BULLETS = 5,
	MAX_BULLETS = 5,
	RELOAD_TIME = 3,

	BODY_DAMAGE = {
		[Enum.Limb.Unknown] = 20,
		[Enum.Limb.Head] = 99,
		[Enum.Limb.Torso] = 69,
		[Enum.Limb.RightArm] = 45,
		[Enum.Limb.LeftArm] = 45,
		[Enum.Limb.RightLeg] = 30,
		[Enum.Limb.LeftLeg] = 30,
	},

	RAYCAST_TYPE = "Ray",
	SPHERE_RAY_RADIUS = .5,
	
	GUNTYPE = "Default",

	BULLETS_PER_SHOT = 15,
	PRIMARY_RANGE = 55,
	SECONDARY_RANGE = 50,
	SHOTGUN_SPREAD = 4,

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