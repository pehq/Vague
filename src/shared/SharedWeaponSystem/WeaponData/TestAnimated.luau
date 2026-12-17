--TEST: the only test weapon WITH animations (the others use ""). Check, on a second client: idle starts on equip and stops on unequip; the shooting animation stops soon after you stop firing; a cancelled reload stops animating.
--The animations are the old placeholders; swap in real ones when you have them.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Animated",
	FIRETYPE = "Auto",
	ANIMATIONS = {
		Idle = "rbxassetid://139910156929242",
		Reload = "rbxassetid://111849297455299",
		Shoot = "rbxassetid://102081206061059",
	},
})
