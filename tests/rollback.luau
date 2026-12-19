-- Tests for the pure parts of the lag compensation: the broad-phase maths, hit ordering,
-- and the shooter-clock tracking in AimHistory.
-- Run from the repo root:  luau tests/rollback.luau
local RollbackMath = require("../src/server/ServerWeaponSystem/Shot/RollbackMath")
local AimHistory = require("../src/server/ServerWeaponSystem/Core/AimHistory")

local passed, failed = 0, 0
local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then passed += 1 print("  ok   " .. name) else failed += 1 print("  FAIL " .. name .. "\n       " .. tostring(err)) end
end
local function eq(a: any, b: any, label: string?)
	if a ~= b then error(`{label or "value"}: expected {tostring(b)}, got {tostring(a)}`, 2) end
end
local function near(a: number, b: number, tolerance: number?, label: string?)
	if math.abs(a - b) > (tolerance or 1e-9) then error(`{label or "value"}: expected {b}, got {a}`, 2) end
end

-- A ray from the origin along +X, 100 studs long, tested against points with a 10 stud margin.
local function isNear(px: number, py: number, pz: number, range: number?, margin: number?)
	return RollbackMath.isNear(0, 0, 0, 1, 0, 0, range or 100, px, py, pz, margin or 10)
end

print("RollbackMath.isNear")
test("a target on the ray is a candidate", function() eq(isNear(50, 0, 0), true) end)
test("a target just off the ray, within the margin, is a candidate", function()
	eq(isNear(50, 9, 0), true)
	eq(isNear(50, 0, -9), true)
	eq(isNear(50, 6, 6), true) -- diagonal: 8.49 away
end)
test("a target farther from the ray than the margin is skipped", function()
	eq(isNear(50, 11, 0), false)
	eq(isNear(50, 8, 8), false) -- diagonal: 11.3 away
end)
test("a target behind the shooter is skipped, but one just behind is kept (the margin covers movement)", function()
	eq(isNear(-50, 0, 0), false)
	eq(isNear(-5, 0, 0), true)
end)
test("a target beyond the range is skipped, but one just past the end is kept", function()
	eq(isNear(300, 0, 0), false)
	eq(isNear(105, 0, 0), true)
end)
test("works for a ray in any direction", function()
	-- along +Y
	eq(RollbackMath.isNear(0, 0, 0, 0, 1, 0, 100, 3, 40, 0, 10), true)
	eq(RollbackMath.isNear(0, 0, 0, 0, 1, 0, 100, 30, 40, 0, 10), false)
	-- along a diagonal, unit length
	local s = 1 / math.sqrt(2)
	eq(RollbackMath.isNear(0, 0, 0, s, 0, s, 100, 30, 0, 30, 10), true)
	eq(RollbackMath.isNear(0, 0, 0, s, 0, s, 100, 30, 30, 30, 10), false)
end)
test("the margin is the distance a character can be moved while rewound", function()
	-- Fast shooter at 60 studs/s rewound by 0.6 s can be 36 studs away from where it is drawn now.
	eq(RollbackMath.isNear(0, 0, 0, 1, 0, 0, 100, 50, 35, 0, 40), true)
	eq(RollbackMath.isNear(0, 0, 0, 1, 0, 0, 100, 50, 35, 0, 10), false)
end)

print("RollbackMath.characterFirst")
test("a character in front of the wall blocks the shot", function() eq(RollbackMath.characterFirst(20, 50), true) end)
test("a character behind the wall does not", function() eq(RollbackMath.characterFirst(60, 50), false) end)
test("equal distances go to the character", function() eq(RollbackMath.characterFirst(50, 50), true) end)
test("no character hit means the world decides", function() eq(RollbackMath.characterFirst(nil, 50), false) end)

print("AimHistory.ClientTimeAt")
local function vec3(x: number, y: number, z: number) return { X = x, Y = y, Z = z } end
local ORIGIN, DIR = vec3(0, 0, 0), vec3(1, 0, 0)
local function history() return AimHistory.new(vec3) end

test("no samples, no client time", function() eq(history():ClientTimeAt(1), nil) end)
test("samples without a client time give none", function()
	local h = history()
	h:Add(10, ORIGIN, DIR)
	eq(h:ClientTimeAt(10), nil)
end)
test("a shot at the moment of a sample gets that sample's client time", function()
	local h = history()
	h:Add(10, ORIGIN, DIR, 500)
	near(h:ClientTimeAt(10) :: number, 500)
end)
test("a shot after the newest sample advances the client clock by the same elapsed time", function()
	local h = history()
	h:Add(10, ORIGIN, DIR, 500)
	near(h:ClientTimeAt(10.04) :: number, 500.04)
end)
test("each shot uses the newest sample at or before it", function()
	local h = history()
	h:Add(10.00, ORIGIN, DIR, 500.00)
	h:Add(10.03, ORIGIN, DIR, 500.03)
	near(h:ClientTimeAt(10.01) :: number, 500.01, 1e-9, "before the second sample")
	near(h:ClientTimeAt(10.05) :: number, 500.05, 1e-9, "after the second sample")
end)
test("a shot before the oldest sample is still estimated from it", function()
	local h = history()
	h:Add(10, ORIGIN, DIR, 500)
	near(h:ClientTimeAt(9.99) :: number, 499.99, 1e-9)
end)
test("a sample at the same moment replaces the previous client time", function()
	local h = history()
	h:Add(10, ORIGIN, DIR, 500)
	h:Add(10, ORIGIN, DIR, 501)
	near(h:ClientTimeAt(10) :: number, 501)
end)
test("Reset forgets the client time too", function()
	local h = history()
	h:Add(10, ORIGIN, DIR, 500)
	h:Reset()
	eq(h:ClientTimeAt(10), nil)
end)

print(`\n{passed} passed, {failed} failed`)
if failed > 0 then error("rollback tests failed") end
