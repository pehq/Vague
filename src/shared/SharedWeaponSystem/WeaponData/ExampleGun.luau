--Note: Not all options are finished.
return {
	NAME = "E.G.O.T.I.S.M",
	DESCRIPTION = "Example Gun Of Testing Instances, Situationally Murky",
	TYPE = "TEST",
	
	FIRERATE = 600, --Shots per minute
	RANGE = 1000, --In Studs, 1000 should be good... Shouldn't be set to infinity.
	FIRE_COOLDOWN = 0.2, --time after stopped firing until you can fire gun.
	FIRETYPE = "Auto", --"Auto", "Semi", "Burst". (Burst is a bit broken...)
	BURST_SHOTS = 3,
	----------------------------------------------
	--Helpful Formula for spread: 
	--d: Max distance from the hit position. --r: Range from the hit position to the character.
	--math.deg(math.atan(d/r))
	--                    d <-- Distance from the shot.
	--                    |
	--                    | 
	--@ -----range--------* <-- hit position
	---------------------------------------------
	SPREAD = 0.07, --In degrees, imagine this as a cone. 
	ACCURACY_MULTIPLIER = 2, --This value should be set higher for snipers. Not Used.
	KNOCKBACK_FORCE = 0, --The more bullets get shot, the higher this number will stack. Not Used.
	
	CARTRIDGE = "",
	RELOAD = true, -- Reloading mechanic, if off then bullets can fire infinitely.
	BULLETS = 30, --Bullets gun can hold before needing to reload.
	MAX_BULLETS = 60*10, --Max bullets a gun could have. math.huge is infinite Bullets.
	RELOAD_TIME = 1.78, --Time in seconds it takes to reload gun.
	
	BODY_DAMAGE = { --This format should work for R15, R6 and other rigs.
		[Enum.Limb.Unknown] = 10, --Your base damage.
		[Enum.Limb.Head] = 35, --Head damage.
		[Enum.Limb.Torso] = 13, --Torso damage.
		[Enum.Limb.RightArm] = 12, --Right arm.
		[Enum.Limb.LeftArm] = 11, --Left arm.
		[Enum.Limb.RightLeg] = 8, --Right leg.
		[Enum.Limb.LeftLeg] = 8, --Left leg.
	},
	
	
	--"Ray" is a simple line that's drawn from the start to target.
	--"Sphere" Same as before but it'll check if something is being collided with a 3d sphere. This makes aiming much more easier but tends to be more proccessing at high firerates (like around 240 per second.)
	RAYCAST_TYPE = "Ray",
	SPHERE_RAY_RADIUS = .5,
	--Gun types have their own code but will try to work with the value they are provided.
	--"Default" Fires a single shot every trigger.
	--"Shotgun" Fires multiple shots in a spread-like manner.
	--"RayBounce" Is the same as "Default" but the shots ricochet off of walls.
	--"Laser" Fires a continous laser.
	--"ProjectilePlus" Fires a projectile with the ProjectilePlus library (see the PP_ and PROJECTILE_ fields below).
	--"SwiftCast" Fires a projectile simulated on the server with SwiftCast, with a cosmetic copy drawn on every client.
	--            Uses PROJECTILE_SPEED, LIFE_TIME, RANGE, PROJECTILE_GRAVITY, SPREAD and RAYCAST_TYPE/SPHERE_RAY_RADIUS.
	GUNTYPE = "Shotgun",
	
	--Shotgun
	--The shotgun can fire multiple bullets from a single shot.
	--There will be 2 different bullets per shot, Primary and secondary.
	--Primary bulllets are unaffected by the accuracy and will always shoot at the target. Only 1 bullet are Primary.
	--Secondary bullets are all the other bullets that get shot, they are affected by the accuracy.
	--Damage will be divided per bullets from the shotun. A shotgun with 4 bullets will be 25% of the damage.
	BULLETS_PER_SHOT = 15, --One of these bullets will be primary, if there is only 1 then that will be primary.
	PRIMARY_RANGE = 55,
	SECONDARY_RANGE = 50, --In studs, range of the other bullets.
	SHOTGUN_SPREAD = 4,
	
	--Laser
	LASER_SECOND_PERSISTENCE = 1, --The amount of seconds a laser persists after the shot. 
	
	--RayBounce
	MAX_BOUNCES = 5,
	
	--Projectiles
	--Notes: Atm, projectiles use a dependency that is not very reliable. I am using it to see how simple it is to integrate other people's code with mines. In the future, a better projectile system.
	LIFE_TIME = 10, --for how long will the projectile be alive for.
	MAX_PROJECTILE = 1000, --The maximum amount of projectiles.
	PROJECTILE_RADIUS = 1, --Radius of the projectile
	PROJECTILE_SPEED = 600, --Speed of the projectile.
	PROJECTILE_LAUNCH_POWER = 1, --The Starting velocity.
	PROJECTILE_GRAVITY = 0, --SwiftCast only: fraction of workspace gravity applied. 0 is a straight line, 1 is a normal falling object.
	--Projectile+ constants --(I HATE THIS I HATE THIS I HATE THIS)
	PP_TYPE = "Bouncing", --options include "Basic", "Bouncing",  "Gravity", "Homing", "Catchers", "Hitscan"
	PP_TIMESCALE = 1, 
	PP_GRAVITY_ENABLED = false,
	PP_GRAVITY_FORCE = 1,
	PP_REFLECT_ENABLED = false,
	
	--Traits - mechanics that can toggled on and off. (needs a better name)
	TRAITS = {
		EXPLOSIVE_SHOTS = false, --Landing shots will spawn an explosion.
		INSTAKILL = false, --Instantly kills on a successful shot.
		MLG = false, --If the owner character turns around a full 360 degrees then quickly fires a successful shot, it will be considered an instakill and special sound effects will play.
		SPLATTER = false, --If the shot hits a part, it will be painted with a random brickcolor.
		RANDOM_DAMAGE = false, --A gun can do 1-100 extra damage. This is a form of russian roulette.
		LIFESTEAL = false --The owner gets health based on how much damage he does.
	},
	
	--Always give all three, as strings. Use "" for an animation you do not have.
	ANIMATIONS = {
		Idle = "rbxassetid://139910156929242",
		Reload = "rbxassetid://111849297455299",
		Shoot = "rbxassetid://102081206061059"
	}
}