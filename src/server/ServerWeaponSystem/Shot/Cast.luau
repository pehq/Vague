--!strict
-- Ray and sphere casts. Returns the hit (if any) and the end point of the cast.

local Cast = {}

function Cast.cast(
	kind: string,
	origin: Vector3,
	direction: Vector3,
	range: number,
	filter: RaycastParams,
	radius: number?
): (RaycastResult?, Vector3)
	local result: RaycastResult?
	if kind == "Sphere" then
		result = workspace:Spherecast(origin, radius or 0.5, direction * range, filter)
	else
		result = workspace:Raycast(origin, direction * range, filter)
	end

	local endpoint = if result then result.Position else origin + direction * range
	return result, endpoint
end

return Cast
