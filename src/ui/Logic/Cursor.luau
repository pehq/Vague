--!strict
-- The mouse cursor image for a mouse player holding a gun.

local GUN_CURSOR = "rbxasset://textures/GunCursor.png"
local RELOADING_CURSOR = "rbxasset://textures/GunWaitCursor.png"

local Cursor = {}

-- An empty string restores the default cursor.
function Cursor.icon(equipped: boolean, reloading: boolean): string
	if not equipped then
		return ""
	end
	return if reloading then RELOADING_CURSOR else GUN_CURSOR
end

return Cursor
