--!nonstrict
-- Every color, font and size the UI uses. Change the look here, not in components.

local Theme = {
	colors = {
		text = Color3.fromRGB(255, 255, 255),
		textDim = Color3.fromRGB(190, 190, 200),
		barTrack = Color3.fromRGB(30, 30, 36),
		ammoFill = Color3.fromRGB(240, 240, 245),
		ammoLow = Color3.fromRGB(255, 90, 80),
		crosshair = Color3.fromRGB(255, 255, 255),
		crosshairHit = Color3.fromRGB(255, 50, 50),
		button = Color3.fromRGB(20, 20, 26),
		buttonText = Color3.fromRGB(255, 255, 255),
	},

	font = Font.fromEnum(Enum.Font.GothamMedium),
	fontBold = Font.fromEnum(Enum.Font.GothamBold),

	textSize = {
		body = 16,
		title = 24,
		ammo = 30,
		button = 20,
	},

	padding = 24, -- distance from the screen edges, in pixels

	hitFlashSeconds = 0.2, -- how long the crosshair turns red after a hit

	crosshair = {
		size = 14, -- pixels
		thickness = 2,
		moveSeconds = 0.1, -- how fast it slides between first and third person positions
	},

	mobile = {
		shootSize = 96,
		reloadSize = 64,
		gap = 16,
		bottomOffset = 120, -- keeps the buttons above the ammo display
	},
}

return Theme
