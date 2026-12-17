--!nonstrict
-- Everything shown while a gun is held. `layout` says which controls the player's
-- devices need (see Logic/Device).

local Deps = require(script.Parent.Parent.Deps)
local AmmoDisplay = require(script.Parent.AmmoDisplay)
local Crosshair = require(script.Parent.Crosshair)
local MobileControls = require(script.Parent.MobileControls)
local WeaponInfo = require(script.Parent.WeaponInfo)
local React = Deps.React
local e = React.createElement

local function Hud(props: { layout: { showMobileControls: boolean, showStaticCrosshair: boolean } })
	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		WeaponInfo = e(WeaponInfo),
		AmmoDisplay = e(AmmoDisplay),
		Crosshair = if props.layout.showStaticCrosshair then e(Crosshair) else nil,
		MobileControls = if props.layout.showMobileControls then e(MobileControls) else nil,
	})
end

return Hud
