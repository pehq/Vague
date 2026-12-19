--!nonstrict
-- A short history of where a shooter was aiming, so every shot can use the aim
-- at the moment that shot actually happened.
--
-- The server runs once per frame, but at a high fire rate several shots belong
-- to one frame, and the shooter's camera moves between them. Using one aim for
-- the whole frame makes those shots land on the same point. Instead the
-- shooter's aim samples (a camera origin and a unit direction, with the time
-- each arrived) are kept, and `At(time)` gives the aim at any time:
--
--   * between two samples: interpolated;
--   * a little after the newest sample (shots that happened since it arrived):
--     the last movement is continued, for at most MAX_EXTRAPOLATION seconds;
--   * long after the newest sample, or with no usable pair: the newest sample
--     is held, because a shooter who has stopped aiming sends nothing.
--
-- It does plain number maths on `.X .Y .Z` and builds vectors through an
-- injectable constructor, so it is testable outside Roblox (tests/aim.luau).

export type Vec = { X: number, Y: number, Z: number }
export type Sample = { time: number, origin: Vec, direction: Vec, clientTime: number? }

local MAX_SAMPLES = 4
local MAX_EXTRAPOLATION = 0.08 -- seconds past the newest sample that motion is continued
local MAX_PAIR_SPAN = 0.25 -- the two newest samples must be this close in time to give a usable velocity

local AimHistory = {}
AimHistory.__index = AimHistory

local function defaultVec3(x: number, y: number, z: number)
	return Vector3.new(x, y, z)
end

-- `vec3` builds a vector from three numbers; it defaults to Vector3.new.
function AimHistory.new(vec3: ((number, number, number) -> Vec)?)
	return setmetatable({
		_samples = {} :: { Sample },
		_vec3 = vec3 or defaultVec3,
	}, AimHistory)
end

function AimHistory:_unit(x: number, y: number, z: number, fallback: Vec): Vec
	local length = math.sqrt(x * x + y * y + z * z)
	if length < 1e-6 then
		return fallback
	end
	return self._vec3(x / length, y / length, z / length)
end

-- a + (b - a) * f, for f outside 0..1 too (extrapolation). The direction is
-- renormalised afterwards, which is accurate for the small angles between samples.
function AimHistory:_blend(a: Sample, b: Sample, f: number): (Vec, Vec)
	local origin = self._vec3(
		a.origin.X + (b.origin.X - a.origin.X) * f,
		a.origin.Y + (b.origin.Y - a.origin.Y) * f,
		a.origin.Z + (b.origin.Z - a.origin.Z) * f
	)
	local direction = self:_unit(
		a.direction.X + (b.direction.X - a.direction.X) * f,
		a.direction.Y + (b.direction.Y - a.direction.Y) * f,
		a.direction.Z + (b.direction.Z - a.direction.Z) * f,
		b.direction
	)
	return origin, direction
end

-- Records an aim sample taken at `time` (use the time it arrived). `clientTime` is the
-- shooter's own clock (workspace server time) when they aimed, used for lag compensation.
function AimHistory:Add(time: number, origin: Vec, direction: Vec, clientTime: number?)
	local samples = self._samples
	local unit = self:_unit(direction.X, direction.Y, direction.Z, direction)

	local newest = samples[#samples]
	if newest and time <= newest.time then
		-- Same moment (or a clock hiccup): keep the order, take the newer data.
		newest.origin = origin
		newest.direction = unit
		newest.clientTime = clientTime or newest.clientTime
		return
	end

	table.insert(samples, { time = time, origin = origin, direction = unit, clientTime = clientTime })
	while #samples > MAX_SAMPLES do
		table.remove(samples, 1)
	end
end

-- Forget everything, e.g. when the trigger is pulled and the aim is re-synced.
function AimHistory:Reset()
	table.clear(self._samples)
end

-- The shooter's own clock at server time `time`: taken from the newest sample at or
-- before it and advanced by the time since. Both clocks tick at the same rate, so this
-- also covers shots that happened after the newest sample arrived. Nil if no sample
-- carried a client time.
function AimHistory:ClientTimeAt(time: number): number?
	local samples = self._samples
	local chosen = samples[1]
	for i = 1, #samples do
		if samples[i].time <= time then
			chosen = samples[i]
		else
			break
		end
	end

	if not chosen or chosen.clientTime == nil then
		return nil
	end
	return chosen.clientTime + (time - chosen.time)
end

function AimHistory:IsEmpty(): boolean
	return #self._samples == 0
end

-- The camera origin and unit direction at `time`, or nil if nothing was recorded.
function AimHistory:At(time: number): (Vec?, Vec?)
	local samples = self._samples
	local count = #samples
	if count == 0 then
		return nil, nil
	end

	local oldest = samples[1]
	local newest = samples[count]

	if count == 1 or time <= oldest.time then
		return oldest.origin, oldest.direction
	end

	if time <= newest.time then
		for i = 1, count - 1 do
			local a, b = samples[i], samples[i + 1]
			if time <= b.time then
				return self:_blend(a, b, (time - a.time) / (b.time - a.time))
			end
		end
	end

	-- After the newest sample: carry on the last movement for a moment.
	local elapsed = time - newest.time
	local previous = samples[count - 1]
	local span = newest.time - previous.time
	if elapsed > MAX_EXTRAPOLATION or span > MAX_PAIR_SPAN then
		return newest.origin, newest.direction
	end
	return self:_blend(previous, newest, 1 + elapsed / span)
end

return AimHistory
