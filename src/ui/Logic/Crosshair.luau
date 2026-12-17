--!strict
-- Where the crosshair sits on screen, as fractions of the screen. The offsets come from
-- Names.Crosshair, which InputController also uses, so the crosshair is always drawn
-- where touch and gamepad aiming actually points.

export type Offset = { x: number, y: number }
export type Offsets = { FirstPerson: Offset, ThirdPerson: Offset }

local Crosshair = {}

function Crosshair.position(firstPerson: boolean, offsets: Offsets): (number, number)
	local offset = if firstPerson then offsets.FirstPerson else offsets.ThirdPerson
	return offset.x, offset.y
end

return Crosshair
