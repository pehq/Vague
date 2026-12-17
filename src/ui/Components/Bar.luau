--!nonstrict
-- A rounded progress bar. `fraction` is 0 to 1.

local Deps = require(script.Parent.Parent.Deps)
local Theme = require(script.Parent.Parent.Theme)
local React = Deps.React
local e = React.createElement

export type Props = {
	fraction: number,
	fillColor: Color3,
	layoutOrder: number?,
	size: UDim2?,
}

local function Bar(props: Props)
	return e("Frame", {
		Size = props.size or UDim2.new(1, 0, 0, 8),
		LayoutOrder = props.layoutOrder,
		BackgroundColor3 = Theme.colors.barTrack,
		BorderSizePixel = 0,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Fill = e("Frame", {
			Size = UDim2.fromScale(math.clamp(props.fraction, 0, 1), 1),
			BackgroundColor3 = props.fillColor,
			BorderSizePixel = 0,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		}),
	})
end

return Bar
