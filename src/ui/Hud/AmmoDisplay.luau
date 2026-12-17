--!nonstrict
-- Bottom right: "ammo/max" and a bar that turns red when the magazine is nearly empty.

local Deps = require(script.Parent.Parent.Deps)
local Theme = require(script.Parent.Parent.Theme)
local Ammo = require(script.Parent.Parent.Logic.Ammo)
local Bar = require(script.Parent.Parent.Components.Bar)
local useClientState = require(script.Parent.Parent.Hooks.useClientState)
local React = Deps.React
local e = React.createElement

local function AmmoDisplay()
	-- Both values are read, so a change to either one re-renders (the old UI only
	-- refreshed on Ammo and could show a stale maximum after switching guns).
	local ammo = useClientState("Ammo")
	local maxAmmo = useClientState("MaxAmmo")

	return e("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -Theme.padding, 1, -Theme.padding),
		Size = UDim2.fromOffset(120, 56),
		BackgroundTransparency = 1,
	}, {
		Layout = e("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Right,
			Padding = UDim.new(0, 6),
		}),
		Count = e("TextLabel", {
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 36),
			BackgroundTransparency = 1,
			Text = Ammo.text(ammo, maxAmmo),
			TextColor3 = Theme.colors.text,
			TextSize = Theme.textSize.ammo,
			FontFace = Theme.fontBold,
			TextStrokeColor3 = Color3.fromRGB(34, 34, 34),
			TextStrokeTransparency = 0,
			TextXAlignment = Enum.TextXAlignment.Right,
		}),
		Bar = e(Bar, {
			layoutOrder = 2,
			fraction = Ammo.fraction(ammo, maxAmmo),
			fillColor = if Ammo.isLow(ammo, maxAmmo) then Theme.colors.ammoLow else Theme.colors.ammoFill,
		}),
	})
end

return AmmoDisplay
