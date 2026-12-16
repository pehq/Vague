--TEST: 3-shot bursts. Releasing mid-burst must still finish it. Pulls within FIRE_COOLDOWN of the last accepted pull are ignored.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Burst",
	FIRETYPE = "Burst",
	BURST_SHOTS = 3,
	FIRERATE = 900,
	FIRE_COOLDOWN = 0.5,
})
