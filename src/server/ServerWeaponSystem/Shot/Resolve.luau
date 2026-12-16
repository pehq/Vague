--!strict
-- Turns a Shot into what it hit: casts the ray (following ricochets) and works
-- out which humanoid and body part were struck.
--
-- This is the single place a lag-compensation module such as RollbackHitbox
-- would plug in: replace `Cast.cast` for a segment with a validated hit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local WeaponTypes = require(ReplicatedStorage.SharedWeaponSystem.Modules.WeaponTypes)
local SpreadDir = require(ReplicatedStorage.SharedWeaponSystem.Utils.SpreadDir)
local Cast = require(script.Parent.Cast)
local RollbackHitbox = require(ServerScriptService.ServerWeaponSystem.ServerDependencies.RollbackHitbox)

type Shot = WeaponTypes.Shot
type ShotContext = WeaponTypes.ShotContext
type ShotResult = WeaponTypes.ShotResult
type HitInfo = WeaponTypes.HitInfo

local Resolve = {}

-- Humanoid and limb belonging to a struck part, or nil if it is not part of a
-- humanoid's character. Accessories count as part of the character.
function Resolve.humanoidFromPart(part: BasePart): (Humanoid?, Enum.Limb?)
	local model = part:FindFirstAncestorOfClass("Model")
	if not model then
		return nil, nil
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil, nil
	end

	return humanoid, humanoid:GetLimb(part)
end

function Resolve.resolve(ctx: ShotContext, shot: Shot): ShotResult
	local path: { Vector3 } = { shot.origin }
	local hits: { HitInfo } = {}

	local origin = shot.origin
	local direction = shot.direction
	local segments = shot.segments or 1

	for segment = 1, segments do
		if segment > 1 and shot.segmentSpread then
			direction = SpreadDir(direction, shot.segmentSpread)
		end

		local result, endpoint = Cast.cast(ctx.data.RAYCAST_TYPE, origin, direction, shot.range, ctx.filter, shot.radius)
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
