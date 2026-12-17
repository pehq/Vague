--!nonstrict
-- Sets the system mouse cursor while a gun is held (and a "waiting" cursor while
-- reloading). It draws nothing; it only owns the cursor image, and puts the default back
-- when the gun is put away or the UI is removed.

local UserInputService = game:GetService("UserInputService")

local Deps = require(script.Parent.Parent.Deps)
local Cursor = require(script.Parent.Parent.Logic.Cursor)
local useClientState = require(script.Parent.Parent.Hooks.useClientState)
local React = Deps.React

local function MouseCursor()
	local equipped = useClientState("Equipped")
	local reloading = useClientState("Reloading")
	local icon = Cursor.icon(equipped, reloading)

	React.useEffect(function()
		UserInputService.MouseIcon = icon
		return function()
			UserInputService.MouseIcon = ""
		end
	end, { icon })

	return nil
end

return MouseCursor
