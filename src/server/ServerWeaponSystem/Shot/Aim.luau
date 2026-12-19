--!strict
-- Where a gun's bullets start and where they are pointed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Names = require(ReplicatedStorage.SharedWeaponSystem.Modules.Names)
local SpreadDir = require(ReplicatedStorage.SharedWeaponSystem.Utils.SpreadDir)
local WeaponTypes = require(ReplicatedStorage.SharedWeaponSystem.Modules.WeaponTypes)

local Aim = {}

-- The attachment bullets leave from, or nil if the tool has none.
function Aim.muzzleAttachments(tool: Tool): {Attachment?}
	local Atts = tool:QueryDescendants("Attachment.VagueMuzzle")
	
	return Atts
end

-- World position bullets leave from. Falls back to the Handle's position when
-- the tool has no attachment.
function Aim.muzzlePosition(tool: Tool, index: number): Vector3?
	if index == nil then index = 1 end

	local attachment = Aim.muzzleAttachments(tool) --array of attachments
	
	if attachment and #attachment ~= 0 then
		local indexedAttachment = attachment[index]
		if indexedAttachment then
			return indexedAttachment.WorldPosition
		end

		local firstAttachment = attachment[1] --fall back to the first attachment if the index is out of bounds
		if firstAttachment then
			return firstAttachment.WorldPosition
		end
	end

	local handle = tool:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		return handle.Position
	end

	return nil
end

-- Straight out of the handle, used before a shooter has reported any aim.
function Aim.fallbackDirection(tool: Tool): Vector3
	local handle = tool:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		return handle.CFrame.LookVector
	end
	return Vector3.new(0, 0, -1)
end

-- The point the shooter's crosshair is over: the first thing the camera ray hits,
-- or a far point along it. The search starts no earlier than the muzzle's depth
-- along the ray, so something between the camera and the gun (a wall behind the
-- shooter) cannot pull the aim backwards.
function Aim.convergencePoint(
	filter: RaycastParams,
	cameraOrigin: Vector3,
	cameraDirection: Vector3,
	muzzle: Vector3
): Vector3
	local depth = math.max(0, (muzzle - cameraOrigin):Dot(cameraDirection))
	local start = cameraOrigin + cameraDirection * depth

	local result = workspace:Raycast(start, cameraDirection * Names.AimRange, filter)
	if result then
		return result.Position
	end
	return start + cameraDirection * Names.AimRange
end

-- Where the `index`-th shot of a step starts and which way it goes: from the muzzle
-- as it was when that shot happened, towards what the shooter's camera ray was
-- pointing at the same moment, plus up to `spreadDegrees` of random spread.
-- The client only reports a camera origin and direction; the server decides
-- where the bullet goes. The third value is the shooter's own clock when the shot
-- was fired (nil if unknown), which a hitscan shot carries as `Shot.fireTime`.
function Aim.shot(ctx: WeaponTypes.ShotContext, index: number, spreadDegrees: number): (Vector3, Vector3, number?)
	local muzzle = ctx.muzzleAt(index)
	local cameraOrigin, cameraDirection = ctx.aimAt(index)
	local target = Aim.convergencePoint(ctx.aimFilter, cameraOrigin, cameraDirection, muzzle)
	return muzzle, Aim.direction(muzzle, target, spreadDegrees), ctx.fireTimeAt(index)
end

-- Unit direction from `origin` to `target`, with up to `spreadDegrees` of random spread.
function Aim.direction(origin: Vector3, target: Vector3, spreadDegrees: number): Vector3
	local offset = target - origin
	if offset.Magnitude < 1e-3 then
		return Vector3.new(0, 0, -1)
	end
	if spreadDegrees <= 0 then
		return offset.Unit
	end
	return SpreadDir(offset.Unit, spreadDegrees)
end

return Aim
