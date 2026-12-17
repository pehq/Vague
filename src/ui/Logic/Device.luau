--!strict
-- Which on-screen controls to show for the player's input devices.

export type Layout = {
	showMobileControls: boolean,
	showStaticCrosshair: boolean,
}

local Device = {}

-- Touch players get the on-screen buttons. A drawn crosshair is needed whenever the
-- player is not aiming with a mouse (a mouse has its own cursor).
function Device.layout(touchEnabled: boolean, mouseEnabled: boolean, gamepadEnabled: boolean): Layout
	return {
		showMobileControls = touchEnabled,
		showStaticCrosshair = not (mouseEnabled and not gamepadEnabled),
	}
end

function Device.sameLayout(a: Layout, b: Layout): boolean
	return a.showMobileControls == b.showMobileControls and a.showStaticCrosshair == b.showStaticCrosshair
end

return Device
