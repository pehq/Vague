--!nonstrict
-- Top left: the weapon's name and description.

local Deps = require(script.Parent.Parent.Deps)
local Theme = require(script.Parent.Parent.Theme)
local useClientState = require(script.Parent.Parent.Hooks.useClientState)
local React = Deps.React
local e = React.createElement

local function WeaponInfo()
	local name = useClientState("WeaponName")
	local description = useClientState("Description")

	return e("Frame", {
		Position = UDim2.fromOffset(Theme.padding, Theme.padding),
		Size = UDim2.fromOffset(320, 64),
		BackgroundTransparency = 1,
	}, {
		Layout = e("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 2),
		}),
		Name = e("TextLabel", {
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 28),
			BackgroundTransparency = 1,
			Text = name,
			TextColor3 = Theme.colors.text,
			TextSize = Theme.textSize.title,
			FontFace = Theme.fontBold,
			TextXAlignment = Enum.TextXAlignment.Left,
		}),
		Description = e("TextLabel", {
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 20),
			BackgroundTransparency = 1,
			Text = description,
			TextColor3 = Theme.colors.textDim,
			TextSize = Theme.textSize.body,
			FontFace = Theme.font,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}),
	})
end

return WeaponInfo
