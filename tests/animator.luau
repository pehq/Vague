-- Regression tests for GunAnimator: animations must be STOPPED, not just destroyed.
-- Run from the repo root:  luau tests/animator.luau
local GunAnimator = require("../src/server/ServerWeaponSystem/Core/GunAnimator")

-- ---- fake time + scheduler ------------------------------------------------
local now = 1000
local scheduled = {}
local deps = {
	clock = function() return now end,
	delay = function(seconds: number, callback: () -> ())
		local thread = coroutine.create(callback)
		table.insert(scheduled, { due = now + seconds, thread = thread })
		return thread
	end,
	cancel = function(thread: thread)
		for i = #scheduled, 1, -1 do
			if scheduled[i].thread == thread then table.remove(scheduled, i) end
		end
		coroutine.close(thread)
	end,
	newAnimation = function()
		return { AnimationId = "", Destroy = function() end } :: any -- the code under test sets AnimationId
	end,
}
local function advance(seconds: number)
	local target = now + seconds
	while true do
		table.sort(scheduled, function(a, b) return a.due < b.due end)
		local nextItem = scheduled[1]
		if not nextItem or nextItem.due > target then break end
		table.remove(scheduled, 1)
		now = math.max(now, nextItem.due)
		assert(coroutine.resume(nextItem.thread))
	end
	now = target
end

-- ---- fake tracks that record what is done to them -------------------------
local log: { string } = {}
local tracks: { [string]: any } = {}
local LENGTHS = { Idle = 2, Shoot = 0.5, Reload = 3 }
local animator = {
	LoadAnimation = function(_self, animation: any)
		local name = animation.AnimationId
		local track = { Length = LENGTHS[name], Playing = false, Destroyed = false }
		function track.Play(self) self.Playing = true table.insert(log, name .. ":Play") end
		function track.Stop(self)
			if self.Destroyed then error("Stop called on a destroyed track: " .. name) end
			self.Playing = false
			table.insert(log, name .. ":Stop")
		end
		function track.Destroy(self) self.Destroyed = true self.Playing = false table.insert(log, name .. ":Destroy") end
		tracks[name] = track
		return track
	end,
}
local passed, failed = 0, 0
local function test(name: string, fn: () -> ())
	local ok, err = pcall(fn)
	if ok then passed += 1 print("  ok   " .. name) else failed += 1 print("  FAIL " .. name .. "\n       " .. tostring(err)) end
end
local function eq(a: any, b: any, label: string?)
	if a ~= b then error(`{label or "value"}: expected {tostring(b)}, got {tostring(a)}`, 2) end
end
local function new(animations: any?)
	log, tracks, scheduled = {}, {}, {}
	return GunAnimator.new(animator :: any, animations or { Idle = "Idle", Shoot = "Shoot", Reload = "Reload" }, deps)
end

print("GunAnimator")

test("idle is STOPPED before it is destroyed on unequip", function()
	local a = new()
	a:StartIdle()
	assert(tracks.Idle.Playing)
	a:Destroy()
	eq(tracks.Idle.Playing, false, "idle must not be left playing")
	local stop, destroy
	for i, event in log do
		if event == "Idle:Stop" then stop = i end
		if event == "Idle:Destroy" then destroy = i end
	end
	assert(stop and destroy and stop < destroy, "Stop must come before Destroy: " .. table.concat(log, ","))
end)

test("a single semi-auto shot plays out, then the shoot animation is stopped", function()
	local a = new()
	a:PlayShot()
	a:ReleaseTrigger()
	eq(tracks.Shoot.Playing, true, "still playing right after the shot")
	advance(0.3)
	eq(tracks.Shoot.Playing, true, "still playing mid-animation")
	advance(0.3)
	eq(tracks.Shoot.Playing, false, "stopped after the animation length")
end)

test("after sustained fire the shoot animation stops once the trigger is released", function()
	local a = new()
	for _ = 1, 20 do a:PlayShot() advance(0.1) end
	a:ReleaseTrigger()
	advance(1)
	eq(tracks.Shoot.Playing, false, "must not keep animating for other players")
end)

test("releasing long after the last shot stops it immediately", function()
	local a = new()
	a:PlayShot()
	advance(5)
	a:ReleaseTrigger()
	eq(tracks.Shoot.Playing, false)
end)

test("firing again before the pending stop cancels that stop", function()
	local a = new()
	a:PlayShot()
	a:ReleaseTrigger()
	advance(0.3)
	a:PlayShot()
	advance(0.4) -- the old stop would have fired here
	eq(tracks.Shoot.Playing, true, "a stale stop must not cut the new shot")
	a:ReleaseTrigger()
	advance(1)
	eq(tracks.Shoot.Playing, false)
end)

test("a track whose length is not loaded yet still gets a minimum duration", function()
	local a = new()
	tracks.Shoot.Length = 0
	a:PlayShot()
	a:ReleaseTrigger()
	advance(0.05)
	eq(tracks.Shoot.Playing, true)
	advance(0.2)
	eq(tracks.Shoot.Playing, false)
end)

test("cancelling a reload stops its animation", function()
	local a = new()
	a:PlayReload(2)
	eq(tracks.Reload.Playing, true)
	a:StopReload()
	eq(tracks.Reload.Playing, false)
end)

test("destroy stops everything, and a cancelled pending stop never touches a destroyed track", function()
	local a = new()
	a:StartIdle()
	a:PlayShot()
	a:PlayReload(2)
	a:ReleaseTrigger()
	a:Destroy()
	for name, track in tracks do eq(track.Playing, false, name) end
	advance(5)
end)

test("guns with missing animations do not error", function()
	local a = new({ Idle = "Idle" })
	a:StartIdle()
	a:PlayShot()
	a:ReleaseTrigger()
	a:PlayReload(2)
	a:StopReload()
	a:Destroy()
end)

test('an empty string means "no animation": nothing is loaded and nothing errors', function()
	local a = new({ Idle = "", Shoot = "", Reload = "" })
	eq(next(tracks), nil, "no track is loaded for empty ids")
	a:StartIdle()
	a:PlayShot()
	a:ReleaseTrigger()
	a:PlayReload(2)
	a:StopReload()
	a:Destroy()
end)

test("a mix of real and empty animations loads only the real ones", function()
	local a = new({ Idle = "Idle", Shoot = "", Reload = "Reload" })
	assert(tracks.Idle and tracks.Reload, "real animations load")
	eq(tracks.Shoot, nil, "the empty one does not")
	a:PlayShot() -- must be a no-op, not an error
	a:Destroy()
end)

test("destroy is safe to call twice", function()
	local a = new()
	a:Destroy()
	a:Destroy()
end)

print(`\n{passed} passed, {failed} failed`)
if failed > 0 then error("animator tests failed") end
