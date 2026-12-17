--!nonstrict
-- The on-screen crosshair for touch and gamepad players. It slides between the first
-- and third person positions, and turns red briefly when you hit something.

local TweenService = game:GetService("TweenService")

local Deps = require(script.Parent.Parent.Deps)
local Theme = require(script.Parent.Parent.Theme)
local CrosshairLogic = require(script.Parent.Parent.Logic.Crosshair)
local useClientState = require(script.Parent.Parent.Hooks.useClientState)
local useHit = require(script.Parent.Parent.Hooks.useHit)
local React = Deps.React
local Names = Deps.Names
local e = React.createElement

local function positionFor(firstPerson: boolean): UDim2
	local x, y = CrosshairLogic.position(firstPerson, Names.Crosshair)
	return UDim2.fromScale(x, y)
end

local function Crosshair()
	local firstPerson = useClientState("FirstPerson")
	local hit = useHit(Theme.hitFlashSeconds)

	-- The position is animated with a tween, so React only sets it once (the initial value
	-- never changes between renders, so React never overwrites the tween).
	local frame = React.useRef(nil)
	local initialPosition = React.useRef(nil)
	if initialPosition.current == nil then
		initialPosition.current = positionFor(firstPerson)
	end

	React.useEffect(function()
		local instance = frame.current
		if not instance then
			return nil
		end

		local tween = TweenService:Create(
			instance,
			TweenInfo.new(Theme.crosshair.moveSeconds, Enum.EasingStyle.Sine),
			{ Position = positionFor(firstPerson) }
		)
		tween:Play()

		return function()
			tween:Cancel()
		end
	end, { firstPerson })

	return e("Frame", {
		ref = frame,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = initialPosition.current,
		Size = UDim2.fromOffset(Theme.crosshair.size, Theme.crosshair.size),
		BackgroundTransparency = 1,
	}, {
		Corner = e("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Ring = e("UIStroke", {
			Thickness = Theme.crosshair.thickness,
			Color = if hit then Theme.colors.crosshairHit else Theme.colors.crosshair,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
	})
end

return Crosshair
