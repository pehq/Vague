--!nonstrict
-- Plays a gun's animations on the holder and, just as important, STOPS them.
--
-- Animations played on the server are replicated to every client. Destroying a
-- track does not reliably stop it on the other clients, and an animation asset
-- that is set to loop keeps playing there until the server says otherwise. So
-- every track is stopped explicitly:
--   * Idle    stops when the gun is unequipped.
--   * Shoot   stops once the last shot's animation has finished after the trigger
--             is released (a single semi-auto shot still plays out fully).
--   * Reload  stops when a reload is cancelled.
-- `Destroy` stops everything before it destroys the tracks.

export type Deps = {
	clock: () -> number,
	delay: (seconds: number, callback: () -> ()) -> thread,
	cancel: (thread: thread) -> (),
	newAnimation: () -> Animation,
}

local GunAnimator = {}
GunAnimator.__index = GunAnimator

-- The Roblox functions the animator needs, looked up when an animator is
-- created. Tests pass fakes instead (see tests/animator.luau).
local function robloxDeps(): Deps
	return {
		clock = os.clock,
		delay = task.delay,
		cancel = task.cancel,
		newAnimation = function()
			return Instance.new("Animation")
		end,
	}
end

-- Shortest time a shot animation is kept alive. Used when the track's length is
-- not known yet (a track reports Length 0 until its asset has loaded).
local MIN_SHOT_SECONDS = 0.15

-- `animator` is the holder's Animator. `animations` maps "Idle" / "Shoot" /
-- "Reload" to animation asset ids; an empty string (or a missing entry) means
-- the gun has no such animation.
function GunAnimator.new(
	animator: Animator,
	animations: { Idle: string?, Shoot: string?, Reload: string? },
	deps: Deps?
)
	local self = setmetatable({}, GunAnimator)

	self._deps = deps or robloxDeps()

	self._tracks = {} :: { [string]: AnimationTrack }
	self._instances = {} :: { Animation }
	self._shotEndsAt = 0
	self._stopThread = nil :: thread?
	self._destroyed = false

	for _, name in { "Idle", "Shoot", "Reload" } do
		local assetId = animations[name]
		if assetId and assetId ~= "" then
			local animation = self._deps.newAnimation()
			animation.AnimationId = assetId
			table.insert(self._instances, animation)
			self._tracks[name] = animator:LoadAnimation(animation)
		end
	end

	if self._tracks.Idle then
		self._tracks.Idle.Looped = true
	end
	if self._tracks.Shoot then
		self._tracks.Shoot.Looped = false
	end
	if self._tracks.Reload then
		self._tracks.Reload.Looped = false
	end

	return self
end

function GunAnimator:_cancelPendingStop()
	local thread = self._stopThread
	self._stopThread = nil
	if thread and coroutine.status(thread) == "suspended" then
		pcall(self._deps.cancel, thread)
	end
end

function GunAnimator:StartIdle()
	local track = self._tracks.Idle
	if track and not self._destroyed then
		track:Play()
	end
end

-- A shot was fired. Restarts the shoot animation and keeps it alive.
function GunAnimator:PlayShot()
	local track = self._tracks.Shoot
	if not track or self._destroyed then
		return
	end

	self:_cancelPendingStop()
	track:Play()
	self._shotEndsAt = self._deps.clock() + math.max(track.Length, MIN_SHOT_SECONDS)
end

-- The gun stopped firing. Lets the last shot's animation finish, then stops it.
function GunAnimator:ReleaseTrigger()
	local track = self._tracks.Shoot
	if not track or self._destroyed then
		return
	end

	self:_cancelPendingStop()

	local remaining = self._shotEndsAt - self._deps.clock()
	if remaining <= 0 then
		track:Stop()
		return
	end

	self._stopThread = self._deps.delay(remaining, function()
		self._stopThread = nil
		if not self._destroyed then
			track:Stop()
		end
	end)
end

-- Plays the reload animation stretched to last `duration` seconds.
function GunAnimator:PlayReload(duration: number)
	local track = self._tracks.Reload
	if not track or self._destroyed then
		return
	end

	local speed = 1
	if track.Length > 0 and duration > 0 then
		speed = track.Length / duration
	end
	track:Play(0, 1, speed)
end

function GunAnimator:StopReload()
	local track = self._tracks.Reload
	if track then
		track:Stop()
	end
end

-- Stops every track at once, without fading.
function GunAnimator:StopAll()
	self:_cancelPendingStop()
	for _, track in self._tracks do
		track:Stop(0)
	end
end

function GunAnimator:Destroy()
	if self._destroyed then
		return
	end

	self:StopAll() -- must happen before the tracks are destroyed
	self._destroyed = true

	for _, track in self._tracks do
		pcall(track.Destroy, track)
	end
	for _, animation in self._instances do
		animation:Destroy()
	end
	table.clear(self._tracks)
	table.clear(self._instances)
end

return GunAnimator
