--!nonstrict
-- Touch buttons for shooting and reloading, bound to the same InputActions as the keyboard.

local Deps = require(script.Parent.Parent.Deps)
local Theme = require(script.Parent.Parent.Theme)
local useActionBinding = require(script.Parent.Parent.Hooks.useActionBinding)
local React = Deps.React
local e = React.createElement

local function ActionButton(props: { action: string, label: string, size: number, position: UDim2 })
	local ref = useActionBinding(props.action)

	return e("TextButton", {
		ref = ref,
		AnchorPoint = Vector2.new(1, 1),
		Position = props.position,
		Size = UDim2.fromOffset(props.size, props.size),
		BackgroundColor3 = Theme.colors.button,
		BackgroundTransparency = 0.3,
		AutoButtonColor = true,
		Text = props.label,
		TextColor3 = Theme.colors.buttonText,
		TextSize = Theme.textSize.button,
		FontFace = Theme.fontBold,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
	})
end

local function MobileControls()
	local mobile = Theme.mobile
	local bottom = -(Theme.padding + mobile.bottomOffset)

	return e("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, {
		Shoot = e(ActionButton, {
			action = "Shoot",
			label = "FIRE",
			size = mobile.shootSize,
			position = UDim2.new(1, -Theme.padding, 1, bottom),
		}),
		Reload = e(ActionButton, {
			action = "Reload",
			label = "R",
			size = mobile.reloadSize,
			position = UDim2.new(1, -(Theme.padding + mobile.shootSize + mobile.gap), 1, bottom),
		}),
	})
end

return MobileControls
