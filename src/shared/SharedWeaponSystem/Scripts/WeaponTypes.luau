--!strict

--[=[
@class WeaponTypes
Shared Luau type definitions for weapon data, shots, firing contexts, and damage requests.
]=]
-- Luau types shared by the weapon system. Annotate a weapon module with
-- `local data: WeaponTypes.WeaponData = { ... }` and the type checker will catch
-- a misspelled field.

export type FireType = "Auto" | "Semi" | "Burst"

export type WeaponData = {
	NAME: string?,
	DESCRIPTION: string?,
	TYPE: string?,

	FIRERATE: number, -- shots per minute
	RANGE: number,
	FIRE_COOLDOWN: number,
	FIRETYPE: FireType,
	BURST_SHOTS: number?,
	SPREAD: number, -- degrees

	RELOAD: boolean,
	BULLETS: number, -- ammo the gun starts with
	MAX_BULLETS: number, -- ammo a reload refills to
	RELOAD_TIME: number,
	RELOAD_SOUND: string?, -- optional asset id played when a reload starts

	BODY_DAMAGE: { [Enum.Limb]: number },

	RAYCAST_TYPE: "Ray" | "Sphere",
	SPHERE_RAY_RADIUS: number?,
	GUNTYPE: string?,

	-- Shotgun
	BULLETS_PER_SHOT: number?,
	PRIMARY_RANGE: number?,
	SECONDARY_RANGE: number?,
	SHOTGUN_SPREAD: number?,
	SHOTGUN_DAMAGE_MODE: ("Divided" | "PerPellet")?, -- default "Divided"

	-- RayBounce
	MAX_BOUNCES: number?,

	-- Projectile
	LIFE_TIME: number?,
	PROJECTILE_RADIUS: number?,
	PROJECTILE_SPEED: number?,
	PROJECTILE_LAUNCH_POWER: number?,
	PROJECTILE_GRAVITY: number?, -- SwiftCast: fraction of workspace gravity, 0 = straight line

	-- Animation asset ids. Always present, always strings: use "" for "no animation".
	ANIMATIONS: { Idle: string, Reload: string, Shoot: string },
}

-- One bullet (or pellet, or beam) that a firing style wants fired.
export type Shot = {
	origin: Vector3,
	direction: Vector3, -- unit vector
	range: number,
	damageScale: number, -- 1 for a normal bullet, 1/pellets for a divided shotgun
	radius: number?, -- used when the weapon's RAYCAST_TYPE is "Sphere"
	segments: number?, -- 1 + number of ricochets; defaults to 1
	segmentSpread: number?, -- degrees of spread added to every ricochet segment
	vfx: string, -- "Pewpews" | "ShotgunFire" | "MultiBeam"
	group: number?, -- shots with the same vfx and group share one VFX call
	fireTime: number?, -- the shooter's own clock (workspace server time) when this shot was fired
}

export type HitInfo = {
	humanoid: Humanoid,
	part: BasePart,
	limb: Enum.Limb,
	position: Vector3,
}

-- A character found by the lag-compensated test.
export type RollbackHit = {
	humanoid: Humanoid,
	part: BasePart, -- the head or body hitbox
	isHead: boolean,
	distance: number, -- studs along the ray
}

export type ShotResult = {
	shot: Shot,
	path: { Vector3 }, -- origin, then the end of each segment
	hits: { HitInfo },
}

-- Everything a firing style may read. Styles never write to the gun.
export type ShotContext = {
	data: WeaponData,
	tool: Tool,
	owner: Model, -- the character holding the gun
	shooter: Player?, -- the player holding it, nil for an NPC
	shots: number, -- how many shots are owed this step
	times: { number }, -- when each of those shots happened (os.clock time), oldest first
	now: number, -- the time of this step; every entry of `times` is at or before it
	-- Where the muzzle was, and where the shooter's camera ray pointed (origin, unit
	-- direction), at the moment of shot `index`. Always use these rather than a
	-- single position per step: at high fire rates several shots land in one step.
	muzzleAt: (index: number) -> Vector3,
	aimAt: (index: number) -> (Vector3, Vector3),
	filter: RaycastParams, -- everything except the shooter, at its current position
	hitscanFilter: RaycastParams, -- like filter, but also skips the characters that `rollback` handles
	aimFilter: RaycastParams, -- what the aim ray can hit (also skips the shared RayFilter list)
	fireTimeAt: (index: number) -> number?, -- the shooter's clock when shot `index` was fired
	-- Lag-compensated test against registered characters, or nil when lag compensation is
	-- off or the shooter is not a player. Returns the nearest character the ray passes
	-- through at the position the shooter saw them, within `range`.
	rollback: ((origin: Vector3, direction: Vector3, range: number, fireTime: number?) -> RollbackHit?)?,
	-- Escape hatches for styles that resolve their own hits (projectiles):
	damage: (humanoid: Humanoid, part: BasePart?, limb: Enum.Limb?, scale: number) -> (),
	vfx: (name: string, ...any) -> (), -- sends a VFX call to every client
}

export type FiringStyle = {
	fire: (ctx: ShotContext) -> { Shot },
}

export type DamageRequest = {
	victim: Humanoid,
	amount: number,
	attacker: Model?,
	part: BasePart?,
}

return {}
