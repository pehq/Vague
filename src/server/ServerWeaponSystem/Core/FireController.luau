--!strict

--[=[
@class FireController
Pure firing-state machine for semi-automatic, automatic, and burst weapons.
]=]
-- Fire-rate scheduling and the Semi / Auto / Burst state machine.
--
-- Everything here is a pure function of (state, weapon data, time, ammo). There
-- are no Roblox services, instances or globals, so it can be unit tested outside
-- Studio. The functions never modify the state they are given; they return the
-- same table when nothing changed, or a new one when something did.

export type FireData = {
	FIRERATE: number, -- shots per minute
	FIRETYPE: string, -- "Auto" | "Semi" | "Burst"
	FIRE_COOLDOWN: number, -- minimum seconds between accepted trigger pulls
	BURST_SHOTS: number?,
}

export type FireState = {
	lastFired: number, -- the time the next shot is measured from
	lastTriggered: number, -- the time of the last accepted trigger pull
	burstRemaining: number, -- shots left in the current burst (Burst only)
	triggerHeld: boolean, -- true while a shot, burst or held trigger is active
}

local DEFAULT_BURST = 3

local FireController = {}

-- Seconds between two shots.
--[=[
Returns the interval between shots in seconds, derived from shots per minute.
@param data any -- Weapon configuration table or event payload, as appropriate to this API.
]=]
function FireController.interval(data: FireData): number
	return 60 / data.FIRERATE
end

--[=[
Creates the initial firing state.

]=]
function FireController.new(): FireState
	return {
		lastFired = 0,
		lastTriggered = -math.huge, -- the first pull is never blocked by the cooldown
		burstRemaining = 0,
		triggerHeld = false,
	}
end

-- The player pulled the trigger. Returns whether the pull was accepted and the
-- new state. A pull inside FIRE_COOLDOWN of the last accepted pull is ignored.
--[=[
Attempts to accept a trigger pull and returns the acceptance flag and resulting state.
@param state any -- Firing state to read and advance.
@param data any -- Weapon configuration table or event payload, as appropriate to this API.
@param now any -- Current time in seconds on the firing controller's clock.
]=]
function FireController.press(state: FireState, data: FireData, now: number): (boolean, FireState)
	if now - state.lastTriggered < data.FIRE_COOLDOWN then
		return false, state
	end

	local nextState = table.clone(state)
	nextState.lastTriggered = now
	nextState.lastFired = now - FireController.interval(data) -- the first shot is owed immediately
	nextState.triggerHeld = true
	nextState.burstRemaining = if data.FIRETYPE == "Burst" then (data.BURST_SHOTS or DEFAULT_BURST) else 0
	return true, nextState
end

-- The player let go of the trigger. A burst that has started always finishes,
-- so releasing during a burst changes nothing.
--[=[
Releases a trigger without interrupting a burst that is already in progress.
@param state any -- Firing state to read and advance.
@param data any -- Weapon configuration table or event payload, as appropriate to this API.
]=]
function FireController.release(state: FireState, data: FireData): FireState
	if not state.triggerHeld then
		return state
	end
	if data.FIRETYPE == "Burst" and state.burstRemaining > 0 then
		return state
	end

	local nextState = table.clone(state)
	nextState.triggerHeld = false
	return nextState
end

-- Stop firing immediately (reloading, unequipping, an error).
--[=[
Immediately clears the active trigger and any remaining burst.
@param state any -- Firing state to read and advance.
]=]
function FireController.cancel(state: FireState): FireState
	if not state.triggerHeld and state.burstRemaining == 0 then
		return state
	end

	local nextState = table.clone(state)
	nextState.triggerHeld = false
	nextState.burstRemaining = 0
	return nextState
end

-- When each of the `count` shots that `step` just returned actually happened.
-- Pass the state from BEFORE the step: shot k happened k intervals after
-- `state.lastFired`. All of them are at or before the time of the step. Shots
-- of one step can be several intervals apart, so callers use these times
-- (not the step's time) to position each shot.
--[=[
Returns the scheduled time of each shot produced by a step, oldest first.
@param state any -- Firing state to read and advance.
@param data any -- Weapon configuration table or event payload, as appropriate to this API.
@param count any -- Number of shots whose scheduled timestamps are requested.
]=]
function FireController.shotTimes(state: FireState, data: FireData, count: number): { number }
	local interval = FireController.interval(data)
	local times: { number } = table.create(count, 0)
	for k = 1, count do
		times[k] = state.lastFired + k * interval
	end
	return times
end

-- Advance time. Returns how many shots to fire right now (already limited by
-- `ammo` and, for bursts, by what is left of the burst) and the new state.
--[=[
Advances the firing state and returns the number of shots due, limited by ammunition.
@param state any -- Firing state to read and advance.
@param data any -- Weapon configuration table or event payload, as appropriate to this API.
@param now any -- Current time in seconds on the firing controller's clock.
@param ammo any -- Ammunition available to the current firing step.
]=]
function FireController.step(state: FireState, data: FireData, now: number, ammo: number): (number, FireState)
	if not state.triggerHeld then
		return 0, state
	end

	if ammo <= 0 then
		return 0, FireController.cancel(state)
	end

	local interval = FireController.interval(data)
	local fireType = data.FIRETYPE

	local owed: number
	if fireType == "Semi" then
		owed = 1 -- one shot per pull
	else
		owed = math.floor((now - state.lastFired) / interval)
	end

	if owed <= 0 then
		return 0, state
	end

	if fireType == "Burst" then
		owed = math.min(owed, state.burstRemaining)
	end
	owed = math.min(owed, ammo)

	local nextState = table.clone(state)
	-- Advance by whole intervals only, so the leftover fraction carries over and
	-- the long-run rate matches FIRERATE exactly.
	nextState.lastFired = state.lastFired + owed * interval

	if fireType == "Semi" then
		nextState.triggerHeld = false
	elseif fireType == "Burst" then
		nextState.burstRemaining = state.burstRemaining - owed
		if nextState.burstRemaining <= 0 then
			nextState.triggerHeld = false
		end
	end

	if owed >= ammo then -- the magazine is empty
		nextState.triggerHeld = false
		nextState.burstRemaining = 0
	end

	return owed, nextState
end

return FireController
