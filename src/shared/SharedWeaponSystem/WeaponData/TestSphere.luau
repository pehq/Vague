--TEST: sphere-cast hits (radius 2). Shots that pass close to a target still hit it.
local Base = require(script.Parent.Parent.Utils.TestWeaponBase)

return Base.new({
	NAME = "Test: Sphere Cast",
	FIRETYPE = "Auto",
	SPREAD = 0,
	RAYCAST_TYPE = "Sphere",
	SPHERE_RAY_RADIUS = 2,
})
