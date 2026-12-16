-- Plain-Luau tests for the pure modules (no Roblox needed).
-- Run from the repo root:  luau tests/run.luau
local FireController = require("../src/server/ServerWeaponSystem/Core/FireController")
local DamageRules = require("../src/server/ServerWeaponSystem/Core/DamageRules")

local passed, failed = 0, 0
local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then
		passed += 1
		print("  ok   " .. name)
	else
		failed += 1
		print("  FAIL " .. name .. "\n       " .. tostring(err))
	end
end
local function eq(actual: any, expected: any, label: string?)
	if actual ~= expected then
		error(`{label or "value"}: expected {tostring(expected)}, got {tostring(actual)}`, 2)
	end
end

local function data(fireType: string, rate: number?, burst: number?)
	return { FIRERATE = rate or 600, FIRETYPE = fireType, FIRE_COOLDOWN = 0.2, BURST_SHOTS = burst }
end

-- Run the controller for `seconds`, ticking every `dt`, and return total shots fired.
local function simulate(state, d, startTime: number, seconds: number, dt: number, ammo: number)
	local total, time = 0, startTime
	while time <= startTime + seconds do
		local shots, nextState = FireController.step(state, d, time, ammo - total)
		state = nextState
		total += shots
		time += dt
	end
	return total, state
end

print("FireController")

test("interval is 60 / FIRERATE", function()
	eq(FireController.interval(data("Auto", 600)), 0.1)
end)

test("a pull inside FIRE_COOLDOWN is rejected", function()
	local d = data("Auto")
	local ok1, s1 = FireController.press(FireController.new(), d, 10)
	eq(ok1, true)
	local ok2, s2 = FireController.press(s1, d, 10.1)
	eq(ok2, false)
	eq(s2, s1, "state unchanged")
	local ok3 = FireController.press(s1, d, 10.25)
	eq(ok3, true)
end)

test("the first pull is never blocked, even at time 0", function()
	eq((FireController.press(FireController.new(), data("Auto"), 0)), true)
end)

test("the first shot is owed immediately on the next step", function()
	local d = data("Auto")
	local _, s = FireController.press(FireController.new(), d, 5)
	local shots = FireController.step(s, d, 5.001, 30)
	eq(shots, 1)
end)

test("Auto fires at FIRERATE over time", function()
	local d = data("Auto", 600) -- 10 shots/second
	local _, s = FireController.press(FireController.new(), d, 0)
	local total = simulate(s, d, 0, 1.0, 1 / 60, 1000)
	-- 1 immediate shot + 10/second for one second, give or take the last frame
	assert(total >= 10 and total <= 11, `expected 10-11 shots, got {total}`)
end)

test("Auto catches up after a long frame without losing shots", function()
	local d = data("Auto", 600)
	local _, s = FireController.press(FireController.new(), d, 0)
	local shots, s2 = FireController.step(s, d, 0.55, 1000)
	eq(shots, 6) -- (0.55 - (-0.1)) / 0.1 = 6.5 -> 6, remainder carried
	local shots2 = FireController.step(s2, d, 0.62, 1000) -- not exactly on the boundary: float division can land just under 1
	eq(shots2, 1) -- the carried half interval completes
end)

test("Semi fires exactly one shot per pull", function()
	local d = data("Semi")
	local _, s = FireController.press(FireController.new(), d, 0)
	local shots, s2 = FireController.step(s, d, 0.01, 30)
	eq(shots, 1)
	eq(s2.triggerHeld, false, "trigger released after the shot")
	eq((FireController.step(s2, d, 5, 30)), 0, "no more shots until the next pull")
end)

test("Burst fires BURST_SHOTS then stops", function()
	local d = data("Burst", 600, 3)
	local _, s = FireController.press(FireController.new(), d, 0)
	local total, final = simulate(s, d, 0, 2.0, 1 / 60, 100)
	eq(total, 3)
	eq(final.triggerHeld, false)
	eq(final.burstRemaining, 0)
end)

test("Burst defaults to 3 shots when BURST_SHOTS is missing", function()
	local d = data("Burst", 600, nil)
	local _, s = FireController.press(FireController.new(), d, 0)
	eq(s.burstRemaining, 3)
end)

test("releasing the trigger mid-burst does not cut the burst short", function()
	local d = data("Burst", 600, 3)
	local _, s = FireController.press(FireController.new(), d, 0)
	local _, s1 = FireController.step(s, d, 0.001, 100) -- first shot
	local released = FireController.release(s1, d)
	eq(released.triggerHeld, true)
	local total = simulate(released, d, 0.1, 1.0, 1 / 60, 100)
	eq(total, 2, "the remaining two shots still fire")
end)

test("releasing an Auto trigger stops firing", function()
	local d = data("Auto")
	local _, s = FireController.press(FireController.new(), d, 0)
	local released = FireController.release(s, d)
	eq(released.triggerHeld, false)
	eq((FireController.step(released, d, 5, 30)), 0)
end)

test("ammo limits the shots and empties the trigger", function()
	local d = data("Auto", 600)
	local _, s = FireController.press(FireController.new(), d, 0)
	local shots, s2 = FireController.step(s, d, 1.0, 3) -- 11 owed, 3 in the magazine
	eq(shots, 3)
	eq(s2.triggerHeld, false)
end)

test("infinite ammo (math.huge) is never limited or emptied", function()
	local d = data("Auto", 600)
	local _, s = FireController.press(FireController.new(), d, 0)
	local shots, s2 = FireController.step(s, d, 1.0, math.huge)
	eq(shots, 11)
	eq(s2.triggerHeld, true, "still firing")
end)

test("an empty magazine fires nothing and releases the trigger", function()
	local d = data("Auto")
	local _, s = FireController.press(FireController.new(), d, 0)
	local shots, s2 = FireController.step(s, d, 1, 0)
	eq(shots, 0)
	eq(s2.triggerHeld, false)
end)

test("cancel stops everything, including a burst", function()
	local d = data("Burst", 600, 3)
	local _, s = FireController.press(FireController.new(), d, 0)
	local cancelled = FireController.cancel(s)
	eq(cancelled.triggerHeld, false)
	eq(cancelled.burstRemaining, 0)
end)

test("functions do not mutate the state they are given", function()
	local d = data("Auto")
	local _, s = FireController.press(FireController.new(), d, 0)
	local before = table.clone(s)
	FireController.step(s, d, 1, 10)
	FireController.release(s, d)
	FireController.cancel(s)
	for key, value in before do
		eq((s :: any)[key], value, key)
	end
end)

print("DamageRules")

local red, blue = {}, {}
local function player(team: any, neutral: boolean?) return { Team = team, Neutral = neutral or false } end

test("different teams can damage each other", function()
	eq(DamageRules.canDamage(player(red), player(blue), false), true)
end)

test("teammates cannot damage each other with friendly fire off", function()
	eq(DamageRules.canDamage(player(red), player(red), false), false)
end)

test("teammates can damage each other with friendly fire on", function()
	eq(DamageRules.canDamage(player(red), player(red), true), true)
end)

test("neutral players are nobody's teammate", function()
	eq(DamageRules.canDamage(player(nil, true), player(nil, true), false), true)
	eq(DamageRules.canDamage(player(red), player(nil, true), false), true)
end)

test("NPCs (no player) can always be damaged and can always damage", function()
	eq(DamageRules.canDamage(nil, player(red), false), true)
	eq(DamageRules.canDamage(player(red), nil, false), true)
end)

test("amounts must be positive, finite numbers", function()
	eq(DamageRules.isValidAmount(10), true)
	eq(DamageRules.isValidAmount(0), false)
	eq(DamageRules.isValidAmount(-5), false)
	eq(DamageRules.isValidAmount(math.huge), false)
	eq(DamageRules.isValidAmount(0 / 0), false)
	eq(DamageRules.isValidAmount("10"), false)
	eq(DamageRules.isValidAmount(nil), false)
end)

print(`\n{passed} passed, {failed} failed`)
if failed > 0 then
	error("tests failed")
end
