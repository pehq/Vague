--!nonstrict
-- One firing step: ask the firing style what to shoot, work out what each shot
-- hit, and apply damage. Returns the results so presentation can draw them.
--
--   FiringStyle.fire -> Resolve.resolve -> Damage.Apply

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponTypes = require(ReplicatedStorage.SharedWeaponSystem.Scripts.WeaponTypes)
local Aim = require(script.Parent.Parent.Shot.Aim)
local Resolve = require(script.Parent.Parent.Shot.Resolve)
local Damage = require(script.Parent.Damage)
local FiringStyles = require(script.Parent.FiringStyles)
local Presentation = require(script.Parent.Presentation)
local Rollback = require(script.Parent.Rollback)
local Telemetry = require(script.Parent.Telemetry)

type ShotContext = WeaponTypes.ShotContext
type ShotResult = WeaponTypes.ShotResult

local ShotPipeline = {}

-- Longest gap between two firing steps over which the muzzle is interpolated.
local MAX_MUZZLE_GAP = 0.25

-- `gun` is a Gun (see Gun.luau). `times` is when each shot owed this step happened
-- (see FireController.shotTimes) and `now` is the time of the step.
-- `previousMuzzle` is the muzzle position at the previous step ({ time, position }, or nil)
-- and `muzzleNow` is where it is now; shots in between are placed along that path.
function ShotPipeline.run(gun, times: { number }, now: number, previousMuzzle, muzzleNow: Vector3?): { ShotResult }
	local owner = gun.Character
	if not owner or not muzzleNow then
		return {}
	end

	local data = gun.Data
	local history = gun.AimHistory
	local straightAhead = Aim.fallbackDirection(gun.Tool)

	local function muzzleAt(index: number): Vector3
		if previousMuzzle and now > previousMuzzle.time and now - previousMuzzle.time <= MAX_MUZZLE_GAP then
			local fraction = math.clamp((times[index] - previousMuzzle.time) / (now - previousMuzzle.time), 0, 1)
			return previousMuzzle.position:Lerp(muzzleNow, fraction)
		end
		return muzzleNow
	end

	local function aimAt(index: number): (Vector3, Vector3)
		local origin, direction = history:At(times[index])
		if origin then
			return origin, direction
		end
		return muzzleNow, straightAhead -- no aim reported yet: shoot straight ahead
	end

	-- Lag compensation applies to shots fired by players, while it is switched on.
	local shooter = Players:GetPlayerFromCharacter(owner)
	local compensated = shooter ~= nil and Rollback.isEnabled()
	local rollback = nil
	if shooter and compensated then
		local root = owner:FindFirstChild("HumanoidRootPart")
		local muzzleOffset = if root and root:IsA("BasePart") then muzzleNow - root.Position else Vector3.zero
		rollback = function(origin: Vector3, direction: Vector3, range: number, fireTime: number?)
			return Rollback.nearestHit(shooter, origin, direction, range, fireTime, muzzleOffset)
		end
	end

	local ctx: ShotContext = {
		data = data,
		tool = gun.Tool,
		owner = owner,
		shooter = shooter,
		shots = #times,
		times = times,
		now = now,
		muzzleAt = muzzleAt,
		aimAt = aimAt,
		filter = gun:GetFilter(),
		hitscanFilter = if compensated then gun:GetHitscanFilter(Rollback.registeredCharacters()) else gun:GetFilter(),
		aimFilter = gun:GetAimFilter(),
		fireTimeAt = function(index: number)
			return history:ClientTimeAt(times[index])
		end,
		rollback = rollback,
		damage = function(humanoid, part, limb, scale)
			local perLimb = data.BODY_DAMAGE[limb or Enum.Limb.Unknown]
			local amount = (perLimb or data.BODY_DAMAGE[Enum.Limb.Unknown]) * scale

			local healthBefore = humanoid.Health
			-- A ShotEmitter credits its owner; a held gun credits its holder.
			local attacker = if gun.GetAttacker then gun:GetAttacker() else owner

			local applied = Damage.Apply({
				victim = humanoid,
				amount = amount,
				attacker = attacker,
				part = part
			})

			if not applied then
				return
			end

			local shooter = Players:GetPlayerFromCharacter(attacker)
			local target = humanoid.Parent
			local targetPlayer = if target then
				Players:GetPlayerFromCharacter(target) else nil

			Telemetry.Log("weapon_hit", {
				player_id = if shooter then shooter.UserId else nil,
				target_player_id = if targetPlayer then targetPlayer.UserId else nil,

				weapon_id = gun.DataName,

				damage = healthBefore - humanoid.Health,
				hit_part = if part then part.Name else nil,

				remaining_health = humanoid.Health,
			})

			if healthBefore > 0 and humanoid.Health <= 0 then
				Telemetry.Log("weapon_kill", {
					player_id = if shooter then shooter.UserId else nil,
					target_player_id = if targetPlayer then targetPlayer.UserId else nil,
					weapon_id = gun.DataName,
				})
			end
		end,
		vfx = Presentation.broadcast,
	}

	local results: { ShotResult } = {}
	for _, shot in FiringStyles.get(data.GUNTYPE).fire(ctx) do
		local result = Resolve.resolve(ctx, shot)
		for _, hit in result.hits do
			ctx.damage(hit.humanoid, hit.part, hit.limb, shot.damageScale)
		end
		table.insert(results, result)
	end

	return results
end

return ShotPipeline
