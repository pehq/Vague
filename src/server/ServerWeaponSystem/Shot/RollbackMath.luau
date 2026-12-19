--!strict
-- The small pieces of maths around lag compensation. Plain numbers only, so they are
-- tested on the Luau CLI (tests/rollback.luau).

local RollbackMath = {}

-- A cheap pre-check before the real (and costlier) lag-compensated test: could this ray
-- plausibly pass near the point (px, py, pz)? The ray starts at (ox, oy, oz), points along
-- the UNIT vector (dx, dy, dz) and is `range` studs long. `margin` is how far from the ray
-- the point may be: use the distance a character could have moved while being rewound,
-- plus the size of a hitbox.
function RollbackMath.isNear(
	ox: number, oy: number, oz: number,
	dx: number, dy: number, dz: number,
	range: number,
	px: number, py: number, pz: number,
	margin: number
): boolean
	local tx, ty, tz = px - ox, py - oy, pz - oz

	-- Distance along the ray of the closest point to the target.
	local along = tx * dx + ty * dy + tz * dz
	if along < -margin or along > range + margin then
		return false
	end

	-- Distance from the ray itself.
	local cx, cy, cz = tx - dx * along, ty - dy * along, tz - dz * along
	return cx * cx + cy * cy + cz * cz <= margin * margin
end

-- A character found by the lag-compensated test blocks the shot only if it is at least
-- as near as whatever the world raycast hit (or nothing was hit, so `worldDistance` is
-- the full range of the ray).
function RollbackMath.characterFirst(characterDistance: number?, worldDistance: number): boolean
	return characterDistance ~= nil and characterDistance <= worldDistance
end

return RollbackMath
