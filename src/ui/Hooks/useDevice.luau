--!nonstrict
-- Which on-screen controls to show (see Logic/Device). Re-checked whenever the player
-- switches input device, instead of polling every frame.

local UserInputService = game:GetService("UserInputService")

local Deps = require(script.Parent.Parent.Deps)
local Device = require(script.Parent.Parent.Logic.Device)
local React = Deps.React

local function read()
	return Device.layout(UserInputService.TouchEnabled, UserInputService.MouseEnabled, UserInputService.GamepadEnabled)
end

local function useDevice()
	local layout, setLayout = React.useState(read)

	React.useEffect(function()
		local connection = UserInputService.LastInputTypeChanged:Connect(function()
			local nextLayout = read()
			setLayout(function(previous)
				-- Returning the same table skips a re-render when nothing changed.
				return if Device.sameLayout(previous, nextLayout) then previous else nextLayout
			end)
		end)

		return function()
			connection:Disconnect()
		end
	end, {})

	return layout
end

return useDevice
