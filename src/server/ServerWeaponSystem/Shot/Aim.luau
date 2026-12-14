--!strict
-- Where a gun's bullets start and where they are pointed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SpreadDir = require(ReplicatedStorage.SharedWeaponSystem.Utils.SpreadDir)

local Aim = {}

-- The attachment bullets leave from, or nil if the tool has none.
function Aim.muzzleAttachment(tool: Tool): Attachment?
	local handle = tool:FindFirstChild("Handle")
	return handle and handle:FindFirstChildOfClass("Attachment")
end

-- World position bullets leave from. Falls back to the Handle's position when
-- the tool has no attachment.
function Aim.muzzlePosition(tool: Tool): Vector3?
	local attachment = Aim.muzzleAttachment(tool)
	if attachment then
		return attachment.WorldPosition
	end

	local handle = tool:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		return handle.Position
	end

	return nil
end

-- A point far in front of the handle, used before a player has reported any aim.
function Aim.fallbackTarget(tool: Tool, muzzle: Vector3): Vector3
	local handle = tool:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		return muzzle + handle.CFrame.LookVector * 100
	end
	return muzzle + Vector3.new(0, 0, -100)
end

-- Aim point for the `index`-th of the context's `shots` shots. Shots fired in
-- the same step are spread evenly between the previous and the current aim.
function Aim.target(ctx: { aimFrom: Vector3, aimTo: Vector3, shots: number }, index: number): Vector3
	return ctx.aimFrom:Lerp(ctx.aimTo, index / ctx.shots)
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
