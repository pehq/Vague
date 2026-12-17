--!nonstrict
-- Binds an on-screen button to one of the InputActions in Controls (for example "Shoot"),
-- so tapping the button does exactly what the keyboard or gamepad input does.
--
--   local ref = useActionBinding("Shoot")
--   return e("TextButton", { ref = ref, ... })
--
-- The InputBinding is destroyed when the button goes away, so nothing piles up under
-- Controls (the old setup script added a new binding on every respawn).

local Deps = require(script.Parent.Parent.Deps)
local React = Deps.React

local function useActionBinding(actionName: string)
	local ref = React.useRef(nil)

	React.useEffect(function()
		local button = ref.current
		local action = Deps.controls:FindFirstChild(actionName)
		if not button or not action then
			warn(`[VagueUI] cannot bind a button to Controls.{actionName}`)
			return nil
		end

		local binding = Instance.new("InputBinding")
		binding.UIButton = button
		binding.Parent = action

		return function()
			binding:Destroy()
		end
	end, { actionName })

	return ref
end

return useActionBinding
