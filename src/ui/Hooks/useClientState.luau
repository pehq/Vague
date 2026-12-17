--!nonstrict
-- Reads one value from ClientState and re-renders the component when it changes.
--
--   local ammo = useClientState("Ammo")
--
-- Keys: Equipped, Ammo, MaxAmmo, Reloading, Shooting, WeaponData, WeaponName,
-- Description, FirstPerson.

local Deps = require(script.Parent.Parent.Deps)
local React = Deps.React
local ClientState = Deps.ClientState

local function useClientState(key: string)
	local value, setValue = React.useState(function()
		return ClientState.get(key)
	end)

	React.useEffect(function()
		-- It may have changed between the first render and this effect running.
		setValue(ClientState.get(key))

		local connection = ClientState.Changed:Connect(function(changedKey, newValue)
			if changedKey == key then
				setValue(newValue)
			end
		end)

		return function()
			connection:Disconnect()
		end
	end, { key })

	return value
end

return useClientState
