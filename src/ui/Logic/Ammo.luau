--!strict
-- Pure ammo maths for the HUD. No Instances, so it is tested on the Luau CLI (tests/ui.luau).

local LOW_FRACTION = 0.25 -- at or below this share of a full magazine the bar warns

local Ammo = {}

function Ammo.text(ammo: number, maxAmmo: number): string
	return `{ammo}/{maxAmmo}`
end

-- How full the magazine is, from 0 to 1 (0 when there is no maximum yet).
function Ammo.fraction(ammo: number, maxAmmo: number): number
	if maxAmmo <= 0 then
		return 0
	end
	return math.clamp(ammo / maxAmmo, 0, 1)
end

function Ammo.isLow(ammo: number, maxAmmo: number): boolean
	return maxAmmo > 0 and ammo / maxAmmo <= LOW_FRACTION
end

return Ammo
