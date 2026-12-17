--!nonstrict
-- True for `seconds` after each hit the player lands. Repeated hits extend the time.

local Deps = require(script.Parent.Parent.Deps)
local React = Deps.React
local ClientState = Deps.ClientState

local function cancel(thread: thread?)
	if thread and coroutine.status(thread) == "suspended" then
		pcall(task.cancel, thread)
	end
end

local function useHit(seconds: number): boolean
	local active, setActive = React.useState(false)

	React.useEffect(function()
		local pending: thread? = nil

		local connection = ClientState.Hit:Connect(function()
			setActive(true)
			cancel(pending)
			pending = task.delay(seconds, function()
				pending = nil
				setActive(false)
			end)
		end)

		return function()
			connection:Disconnect()
			cancel(pending)
		end
	end, { seconds })

	return active
end

return useHit
