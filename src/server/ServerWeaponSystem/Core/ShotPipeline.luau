--!nonstrict
-- One firing step: ask the firing style what to shoot, work out what each shot
-- hit, and apply damage. Returns the results so presentation can draw them.
--
--   FiringStyle.fire -> Resolve.resolve -> Damage.Apply

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponTypes = require(ReplicatedStorage.SharedWeaponSystem.Modules.WeaponTypes)
local Aim = require(script.Parent.Parent.Shot.Aim)
local Resolve = require(script.Parent.Parent.Shot.Resolve)
local Damage = require(script.Parent.Damage)
local FiringStyles = require(script.Parent.FiringStyles)
local Presentation = require(script.Parent.Presentation)

type ShotContext = WeaponTypes.ShotContext
type ShotResult = WeaponTypes.ShotResult

local ShotPipeline = {}

-- `gun` is a Gun (see Gun.luau). `shots` is how many shots are owed this step.
function ShotPipeline.run(gun, shots: number): { ShotResult }
	local owner = gun.Character
	local muzzle = Aim.muzzlePosition(gun.Tool)
	if not owner or not muzzle then
		return {}
	end

	local data = gun.Data
	local aim = gun.Aim

	-- Until the player has reported an aim point, shoot straight ahead.
	local aimTo = aim.current
	local aimFrom = aim.last
	if aim.time == nil and aimTo == Vector3.zero then
		aimTo = Aim.fallbackTarget(gun.Tool, muzzle)
		aimFrom = aimTo
	end

	local ctx: ShotContext = {
		data = data,
		tool = gun.Tool,
		owner = owner,
		shots = shots,
		muzzle = muzzle,
		aimFrom = aimFrom,
		aimTo = aimTo,
		filter = gun:GetFilter(),
		fireTime = aim.time,
		damage = function(humanoid, part, limb, scale)
			local perLimb = data.BODY_DAMAGE[limb or Enum.Limb.Unknown]
			local amount = (perLimb or data.BODY_DAMAGE[Enum.Limb.Unknown]) * scale
			Damage.Apply({ victim = humanoid, amount = amount, attacker = owner, part = part })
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
