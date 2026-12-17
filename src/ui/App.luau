--!nonstrict
-- The root component. Add new screens and overlays here.

local Deps = require(script.Parent.Deps)
local Hud = require(script.Parent.Hud.Hud)
local MouseCursor = require(script.Parent.Hud.MouseCursor)
local useClientState = require(script.Parent.Hooks.useClientState)
local useDevice = require(script.Parent.Hooks.useDevice)
local React = Deps.React
local e = React.createElement

local function App()
	local equipped = useClientState("Equipped")
	local layout = useDevice()

	return e(React.Fragment, nil, {
		-- Always mounted, so it can restore the default cursor when the gun is put away.
		MouseCursor = e(MouseCursor),
		Hud = if equipped then e(Hud, { layout = layout }) else nil,
	})
end

return App
