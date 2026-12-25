--!strict

--[=[
@class Resolve
World and character hit resolution for a constructed shot.
]=]
-- Turns a Shot into what it hit: casts the ray (following ricochets) and works
-- out which humanoid and body part were struck.
--
-- Lag compensation happens here. For a shot fired by a player, the ray is cast against the
-- world (and any character that is not lag compensated) in the normal way, and ctx.rollback
-- tests it against the registered characters as they were when the shooter fired. A character
-- found that way counts only if it is nearer than the world hit, so walls still block shots.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WeaponTypes = require(ReplicatedStorage.SharedWeaponSystem.Scripts.WeaponTypes)
local SpreadDir = require(ReplicatedStorage.SharedWeaponSystem.Utils.SpreadDir)
local Cast = require(script.Parent.Cast)
local RollbackMath = require(script.Parent.RollbackMath)

type Shot = WeaponTypes.Shot
type ShotContext = WeaponTypes.ShotContext
type ShotResult = WeaponTypes.ShotResult
type HitInfo = WeaponTypes.HitInfo

local Resolve = {}

-- The two hitbox parts that RollbackHitbox puts on a character. A hit on one of them is a head
-- or a torso hit (their limb is not otherwise known).
local HITBOX_LIMBS: { [string]: Enum.Limb } = {
	HitboxHead = Enum.Limb.Head,
	HitboxBody = Enum.Limb.Torso,
}

-- Humanoid and limb belonging to a struck part, or nil if it is not part of a
-- humanoid's character. Accessories count as part of the character.
--[=[
Finds the Humanoid associated with a hit part, when one exists.
@param part any -- The part argument.
]=]
function Resolve.humanoidFromPart(part: BasePart): (Humanoid?, Enum.Limb?)
	local model = part:FindFirstAncestorOfClass("Model")
	if not model then
		return nil, nil
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil, nil
	end

	return humanoid, HITBOX_LIMBS[part.Name] or humanoid:GetLimb(part)
end

--[=[
Resolves a shot against world geometry and registered rollback targets, applying eligible damage.
@param ctx any -- Shot context supplied by the shot pipeline.
@param shot any -- Shot description to resolve.
]=]
function Resolve.resolve(ctx: ShotContext, shot: Shot): ShotResult
	local path: { Vector3 } = { shot.origin }
	local hits: { HitInfo } = {}

	local origin = shot.origin
	local direction = shot.direction
	local segments = shot.segments or 1

	local rollback = ctx.rollback

	for segment = 1, segments do
		if segment > 1 and shot.segmentSpread then
			direction = SpreadDir(direction, shot.segmentSpread)
		end

		-- Only the first segment can be lag compensated: a ricochet starts far from the shooter,
		-- which the rollback check would reject, so it tests current positions instead.
		local compensated = segment == 1 and rollback ~= nil
		local filter = if compensated then ctx.hitscanFilter else ctx.filter

		local result, endpoint = Cast.cast(ctx.data.RAYCAST_TYPE, origin, direction, shot.range, filter, shot.radius)
		local worldDistance = if result then (result.Position - origin).Magnitude else shot.range

		if segment == 1 and rollback then
			local found = rollback(origin, direction, worldDistance, shot.fireTime)
			if found and RollbackMath.characterFirst(found.distance, worldDistance) then
				local position = origin + direction * found.distance
				table.insert(path, position)
				table.insert(hits, {
					humanoid = found.humanoid,
					part = found.part,
					limb = if found.isHead then Enum.Limb.Head else Enum.Limb.Torso,
					position = position,
				})
				break -- the shot ends in the character: a rewound hitbox has no surface to ricochet off
			end
		end

		table.insert(path, endpoint)

		if not result then
			break -- hit nothing, so there is nothing to ricochet off
		end

		local humanoid, limb = Resolve.humanoidFromPart(result.Instance :: BasePart)
		if humanoid and limb then
			table.insert(hits, {
				humanoid = humanoid,
				part = result.Instance :: BasePart,
				limb = limb,
				position = result.Position,
			})
		end

		if segment < segments then
			-- Reflect the direction about the surface normal: r = v - 2(v.n)n
			direction = direction - 2 * direction:Dot(result.Normal) * result.Normal
			origin = result.Position
		end
	end

	return { shot = shot, path = path, hits = hits }
end

return Resolve
