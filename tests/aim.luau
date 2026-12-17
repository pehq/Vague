-- Tests for AimHistory (time-accurate aim for every shot) and FireController.shotTimes.
-- Run from the repo root:  luau tests/aim.luau
local AimHistory = require("../src/server/ServerWeaponSystem/Core/AimHistory")
local FireController = require("../src/server/ServerWeaponSystem/Core/FireController")

-- Vectors are plain tables here; AimHistory only reads .X .Y .Z and builds vectors through vec3.
local function vec3(x: number, y: number, z: number) return { X = x, Y = y, Z = z } end
local function history() return AimHistory.new(vec3) end

local passed, failed = 0, 0
local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then passed += 1 print("  ok   " .. name) else failed += 1 print("  FAIL " .. name .. "\n       " .. tostring(err)) end
end
local function near(a: number, b: number, tolerance: number?, label: string?)
	if math.abs(a - b) > (tolerance or 1e-6) then error(`{label or "value"}: expected {b}, got {a}`, 2) end
end
local function eq(a: any, b: any, label: string?)
	if a ~= b then error(`{label or "value"}: expected {tostring(b)}, got {tostring(a)}`, 2) end
end
local function length(v: any) return math.sqrt(v.X * v.X + v.Y * v.Y + v.Z * v.Z) end
local function angle(a: any, b: any) -- radians between two unit vectors
	return math.acos(math.clamp(a.X * b.X + a.Y * b.Y + a.Z * b.Z, -1, 1))
end

local ORIGIN = vec3(0, 5, 0)
local function dir(theta: number) return vec3(math.cos(theta), math.sin(theta), 0) end

print("AimHistory")

test("with no samples there is no aim", function()
	local o, d = history():At(1)
	eq(o, nil) eq(d, nil)
end)

test("a single sample is held for any time", function()
	local h = history()
	h:Add(10, ORIGIN, dir(0.3))
	for _, t in { 0, 10, 10.05, 99 } do
		local _, d = h:At(t)
		near(angle(d :: any, dir(0.3)), 0, 1e-9, `t={t}`)
	end
end)

test("between two samples the aim is interpolated", function()
	local h = history()
	h:Add(0, vec3(0, 0, 0), dir(0))
	h:Add(1, vec3(10, 0, 0), dir(0.2))
	local o, d = h:At(0.5)
	near((o :: any).X, 5, 1e-9, "origin")
	near(angle(d :: any, dir(0.1)), 0, 1e-3, "direction is halfway")
	near(length(d), 1, 1e-9, "stays a unit vector")
end)

test("before the oldest sample the oldest is used", function()
	local h = history()
	h:Add(5, ORIGIN, dir(0.1))
	h:Add(6, ORIGIN, dir(0.2))
	local _, d = h:At(1)
	near(angle(d :: any, dir(0.1)), 0, 1e-9)
end)

test("shortly after the newest sample the last movement is continued", function()
	local h = history()
	h:Add(0, ORIGIN, dir(0.00))
	h:Add(0.05, ORIGIN, dir(0.05)) -- turning at 1 rad/s
	local _, d = h:At(0.08) -- 30 ms after the newest sample
	near(angle(d :: any, dir(0.08)), 0, 2e-3)
end)

test("long after the newest sample the aim is held, not extrapolated (the shooter stopped)", function()
	local h = history()
	h:Add(0, ORIGIN, dir(0.00))
	h:Add(0.05, ORIGIN, dir(0.05))
	local _, d = h:At(2)
	near(angle(d :: any, dir(0.05)), 0, 1e-9)
end)

test("two samples too far apart give no usable velocity, so the newest is held", function()
	local h = history()
	h:Add(0, ORIGIN, dir(0.0))
	h:Add(5, ORIGIN, dir(1.0))
	local _, d = h:At(5.05)
	near(angle(d :: any, dir(1.0)), 0, 1e-9)
end)

test("a sample at the same time replaces the previous one instead of breaking the order", function()
	local h = history()
	h:Add(1, ORIGIN, dir(0.1))
	h:Add(1, ORIGIN, dir(0.4))
	local _, d = h:At(1)
	near(angle(d :: any, dir(0.4)), 0, 1e-9)
end)

test("non-unit directions are normalised when added", function()
	local h = history()
	h:Add(0, ORIGIN, vec3(5, 0, 0))
	local _, d = h:At(0)
	near(length(d), 1, 1e-9)
end)

test("Reset forgets everything", function()
	local h = history()
	h:Add(0, ORIGIN, dir(0))
	h:Reset()
	eq(h:IsEmpty(), true)
	eq((h:At(0)), nil)
end)

test("only the most recent samples are kept", function()
	local h = history()
	for i = 1, 20 do h:Add(i, ORIGIN, dir(i * 0.01)) end
	local _, d = h:At(0) -- the oldest kept sample is much later than t=0
	assert(angle(d :: any, dir(0.01)) > 0.1, "old samples were discarded")
end)

print("Shots between frames (the high fire rate problem)")

-- A camera sweeping at `omega` rad/s. Aim samples arrive every `sampleEvery` seconds,
-- the server steps at 60 Hz, and the gun fires `rate` shots per second. For every
-- shot, compare the aim a gun would use against the true aim at that instant.
local function sweep(omega: number, sampleEvery: number, rate: number)
	local h = history()
	local stepDt, interval = 1 / 60, 1 / rate
	local nextSample = 0
	local holdError, historyError = 0, 0
	local duplicatesHold, duplicatesHistory, shotCount = 0, 0, 0
	local lastHold, lastHistory

	local shotTime = interval
	for step = 1, 120 do
		local now = step * stepDt
		while nextSample <= now do -- samples that have arrived by now
			h:Add(nextSample, ORIGIN, dir(omega * nextSample))
			nextSample += sampleEvery
		end
		local newest = math.floor(now / sampleEvery) * sampleEvery
		local held = dir(omega * newest) -- the old behaviour: one aim for the whole step

		while shotTime <= now + 1e-9 do
			local truth = dir(omega * shotTime)
			local _, estimated = h:At(shotTime)
			holdError = math.max(holdError, angle(held, truth))
			historyError = math.max(historyError, angle(estimated :: any, truth))
			if lastHold and angle(lastHold, held) < 1e-9 then duplicatesHold += 1 end
			if lastHistory and angle(lastHistory, estimated :: any) < 1e-9 then duplicatesHistory += 1 end
			lastHold, lastHistory = held, estimated
			shotCount += 1
			shotTime += interval
		end
	end
	return { holdError = holdError, historyError = historyError, duplicatesHold = duplicatesHold, duplicatesHistory = duplicatesHistory, shots = shotCount }
end

test("100 shots/s while sweeping the camera: shots no longer clump on the same point", function()
	local r = sweep(2, 1 / 30, 100)
	print(`       {r.shots} shots; identical-to-previous: held aim {r.duplicatesHold}, with AimHistory {r.duplicatesHistory}`)
	assert(r.duplicatesHold > 20, "sanity: holding one aim per step does clump shots")
	eq(r.duplicatesHistory, 0, "no two consecutive shots share a direction")
end)

test("100 shots/s: each shot is much closer to where the camera really was", function()
	for _, sampleEvery in { 1 / 30, 1 / 60 } do
		local r = sweep(2, sampleEvery, 100)
		print(`       samples every {string.format("%.1f", sampleEvery * 1000)} ms: worst error held {string.format("%.2f", math.deg(r.holdError))} deg, AimHistory {string.format("%.2f", math.deg(r.historyError))} deg`)
		assert(r.historyError < r.holdError * 0.5, "AimHistory should at least halve the worst error")
	end
end)

test("a stationary camera keeps every shot exactly on target", function()
	local r = sweep(0, 1 / 60, 100)
	near(r.historyError, 0, 1e-9)
end)

print("FireController.shotTimes")

local data = { FIRERATE = 600, FIRETYPE = "Auto", FIRE_COOLDOWN = 0.2 }

test("shot k happened k intervals after the previous lastFired", function()
	local _, s = FireController.press(FireController.new(), data, 10)
	local shots, _next = FireController.step(s, data, 10.35, 100)
	local times = FireController.shotTimes(s, data, shots)
	eq(#times, shots)
	near(times[1], s.lastFired + 0.1, 1e-9)
	for i = 2, #times do near(times[i] - times[i - 1], 0.1, 1e-9, "spacing") end
end)

test("every shot time is at or before the step that fired it", function()
	local _, s = FireController.press(FireController.new(), data, 0)
	for _, now in { 0.001, 0.3, 0.55, 1.0 } do
		local shots = FireController.step(s, data, now, 100)
		local times = FireController.shotTimes(s, data, shots)
		for _, t in times do assert(t <= now + 1e-9, `shot at {t} is after the step at {now}`) end
	end
end)

test("a semi-auto shot is stamped with the moment of the click", function()
	local semi = { FIRERATE = 600, FIRETYPE = "Semi", FIRE_COOLDOWN = 0 }
	local _, s = FireController.press(FireController.new(), semi, 42)
	local shots = FireController.step(s, semi, 42.016, 10)
	near(FireController.shotTimes(s, semi, shots)[1], 42, 1e-9)
end)

print(`\n{passed} passed, {failed} failed`)
if failed > 0 then error("aim tests failed") end
