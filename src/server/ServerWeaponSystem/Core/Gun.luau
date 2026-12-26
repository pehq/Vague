--!nonstrict

--[=[
@class Gun
Stateful server-side controller for one equipped weapon Tool.
]=]
-- One gun: its ammo, trigger and reload state, and what it announces.
--
-- A Gun owns its state; nothing else writes it. It decides *when* to fire (with
-- FireController) and hands the actual shooting to ShotPipeline. It never
-- touches animations, sounds or tool attributes: Presentation listens to the
-- signals below and does that.
--
-- Signals (all RbxUtil Signals):
--   StateChanged  (key: string, value: any)          Ammo, Reloading, Shooting, Equipped
--   TriggerChanged(held: boolean)                    the gun started or stopped firing
--   Fired         (shots: number, results)           after every firing step
--   ReloadStarted (duration: number)
--   ReloadEnded   (completed: boolean)               false if the reload was cancelled
--   OnEquip       (character: Model)
--   OnUnequip     ()

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedFolder = ReplicatedStorage:WaitForChild("SharedWeaponSystem")
local Packages = ReplicatedStorage.Packages

local Signal = require(Packages.Signal)
local Trove = require(Packages.Trove)
local AimHistory = require(script.Parent.AimHistory)
local FireController = require(script.Parent.FireController)
local ShotPipeline = require(script.Parent.ShotPipeline)
local Aim = require(script.Parent.Parent.Shot.Aim)
local ignoredByGuns = require(SharedFolder.Scripts.RayFilter)

local Gun = {}
Gun.__index = Gun

--[=[
Creates a server-side gun controller for a Tool and its validated weapon data.
@param tool Tool -- Weapon Tool containing the muzzle attachments.
@param dataName string -- Name of the weapon data module.
@param data any -- Validated weapon configuration table.
]=]
function Gun.new(tool: Tool, dataName: string, data)
	local self = setmetatable({}, Gun)

	self.Tool = tool
	self.DataName = dataName
	self.Data = data
	self.Character = nil :: Model? -- the character holding the gun, nil when not equipped

	self.Ammo = data.BULLETS
	self.MaxAmmo = data.MAX_BULLETS
	self.Reloading = false
	self.Shooting = false

	-- Where the shooter has been aiming (camera origin + direction samples), so each
	-- shot can use the aim at the moment it happened. Each sample also carries the
	-- shooter's own clock, which lag compensation uses to rewind the targets.
	self.AimHistory = AimHistory.new()

	self._fire = FireController.new()
	self._reloadToken = 0 
	self._reloadThread = nil :: thread?
	self._muzzle = nil :: { time: number, position: Vector3 }? -- muzzle position at the previous step
	self._muzzleIndex = 1 -- which attachment to use for the next shot, 1-based
	self._muzzleCount = #Aim.muzzleAttachments(self.Tool)
	self._filter = RaycastParams.new()
	self._filter.FilterType = Enum.RaycastFilterType.Exclude
	self._aimFilter = RaycastParams.new()
	self._aimFilter.FilterType = Enum.RaycastFilterType.Exclude
	self._hitscanFilter = RaycastParams.new()
	self._hitscanFilter.FilterType = Enum.RaycastFilterType.Exclude

	-- Everything that must be cleaned up when the gun goes away.
	self.Trove = Trove.new()
	self.StateChanged = self.Trove:Add(Signal.new())
	self.TriggerChanged = self.Trove:Add(Signal.new())
	self.Fired = self.Trove:Add(Signal.new())
	self.ReloadStarted = self.Trove:Add(Signal.new())
	self.ReloadEnded = self.Trove:Add(Signal.new())
	self.OnEquip = self.Trove:Add(Signal.new())
	self.OnUnequip = self.Trove:Add(Signal.new())
	self.Trove:Add(function()
		self:_cancelReloadThread()
	end)

	return self
end

-- The raycast filter for this gun, excluding whoever holds it.
--[=[
Returns raycast parameters that exclude the gun's current holder.

]=]
function Gun:GetFilter(): RaycastParams
	self._filter.FilterDescendantsInstances = if self.Character then { self.Character } else {}
	return self._filter
end

-- Like GetFilter, but it also skips `characters`: the ones whose hits are decided by lag
-- compensation instead of by the raycast (see Rollback).
--[=[
Returns raycast parameters that exclude the holder and the supplied lag-compensated characters.
@param characters any -- The characters argument.
]=]
function Gun:GetHitscanFilter(characters: { Instance }): RaycastParams
	local list = table.clone(characters)
	if self.Character then
		table.insert(list, self.Character)
	end
	self._hitscanFilter.FilterDescendantsInstances = list
	return self._hitscanFilter
end

-- The raycast filter for the aim ray: like GetFilter, and it also skips the
-- shared RayFilter list (things guns should not aim at).
--[=[
Returns raycast parameters for aim sampling, excluding the holder and shared ray-filter instances.

]=]
function Gun:GetAimFilter(): RaycastParams
	local list = table.clone(ignoredByGuns)
	if self.Character then
		table.insert(list, self.Character)
	end
	self._aimFilter.FilterDescendantsInstances = list
	return self._aimFilter
end

function Gun:_setState(key: string, value: any)
	if self[key] == value then
		return
	end
	self[key] = value
	self.StateChanged:Fire(key, value)
end

-- Keeps `Shooting` and the TriggerChanged signal in step with the fire state.
function Gun:_syncShooting()
	local held = self._fire.triggerHeld
	if held ~= self.Shooting then
		self.Shooting = held
		self.StateChanged:Fire("Shooting", held)
		self.TriggerChanged:Fire(held)
	end
end

function Gun:_cancelReloadThread()
	local thread = self._reloadThread
	self._reloadThread = nil
	if thread and coroutine.status(thread) == "suspended" then
		pcall(task.cancel, thread)
	end
end

--[=[
Returns whether this gun currently has a character holder.

]=]
function Gun:IsEquipped(): boolean
	return self.Character ~= nil
end

--[=[
Associates the gun with the character that equipped its Tool.
@param character any -- Character Model to inspect.
]=]
function Gun:Equip(character: Model)
	if self.Character == character then
		return
	end

	self.Character = character
	self.StateChanged:Fire("Equipped", true)
	self.OnEquip:Fire(character)
end

--[=[
Stops firing and reload activity, then clears the gun's character.

]=]
function Gun:Unequip()
	if not self.Character then
		return
	end

	self:Cancel()
	self:_cancelReload()
	self.Character = nil
	self.StateChanged:Fire("Equipped", false)
	self.OnUnequip:Fire()
end

-- Record where the shooter is aiming: the camera's origin and unit direction.
-- `clientTime` is their workspace server time when they aimed, used for lag
-- compensation. The sample is stamped with the time it arrived.
--[=[
Adds a camera-origin and direction sample to the gun's aim history.
@param origin any -- World-space origin of the aim ray.
@param direction any -- Unit direction vector of the aim ray.
@param clientTime any -- Optional client/server-synchronized timestamp used for lag compensation.
]=]
function Gun:SetAim(origin: Vector3, direction: Vector3, clientTime: number?)
	self.AimHistory:Add(os.clock(), origin, direction, clientTime)
end

-- Pull (held = true) or release (held = false) the trigger. A pull may carry the
-- aim at the click (`origin` + `direction`), which replaces the aim history so
-- the first shot goes exactly where the shooter was pointing.
--[=[
Updates trigger state and optionally supplies the aim sample captured at the trigger event.
@param held any -- Whether the trigger is currently held.
@param origin any -- World-space origin of the aim ray.
@param direction any -- Unit direction vector of the aim ray.
@param clientTime any -- Optional client/server-synchronized timestamp used for lag compensation.
]=]
function Gun:SetTrigger(held: boolean, origin: Vector3?, direction: Vector3?, clientTime: number?)
	if not self.Character or self.Reloading then
		return
	end

	local now = os.clock()

	if origin and direction then
		self.AimHistory:Reset()
		self.AimHistory:Add(now, origin, direction, clientTime)
	end

	if held then
		local accepted, nextState = FireController.press(self._fire, self.Data, now)
		if not accepted then
			return
		end
		self._fire = nextState
		self._muzzle = nil -- a new burst of fire has no previous step to interpolate from
	else
		self._fire = FireController.release(self._fire, self.Data)
	end

	self:_syncShooting()
end

-- Stop firing right now.
--[=[
Immediately cancels the current firing state.

]=]
function Gun:Cancel()
	self._fire = FireController.cancel(self._fire)
	self:_syncShooting()
end

-- Called every frame while the gun is firing (see GunService).
--[=[
Advances firing by one server update and resolves any shots that became due.
@param dt any -- The dt argument.
@param now any -- Current time in seconds on the firing controller's clock.
]=]
function Gun:Step(dt: number, now: number)
	if not self.Character then
		return
	end

	-- A dead shooter stops firing, even though the tool is still in their hands.
	local humanoid = self.Character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		self:Cancel()
		return
	end

	local data = self.Data

	-- RELOAD = false means the gun never runs out: ammo is neither limited nor spent.
	local limited = data.RELOAD
	local before = self._fire
	local shots, after = FireController.step(before, data, now, if limited then self.Ammo else math.huge)
	self._fire = after

	local muzzleNow = Aim.muzzlePosition(self.Tool, self._muzzleIndex)
	local previousMuzzle = self._muzzle
	self._muzzle = if muzzleNow then { time = now, position = muzzleNow } else nil

	if shots > 0 then
		self._firedMuzzleIndex = self._muzzleIndex -- the tracers must start where the bullets did
		if limited then
			self:_setState("Ammo", self.Ammo - shots)
		end

		if self._muzzleCount > 0 then
		    self._muzzleIndex = ((self._muzzleIndex - 1 + shots) % self._muzzleCount) + 1
		end

		-- Each shot is placed at the moment it really happened, which at a high fire
		-- rate is not the moment of this step (several shots can fall in one frame).
		local times = FireController.shotTimes(before, data, shots)
		local results = ShotPipeline.run(self, times, now, previousMuzzle, muzzleNow)
		self.Fired:Fire(shots, results)
	end

	self:_syncShooting()
end

--[=[
Starts a timed reload when the gun is equipped, reload-enabled, and not already full or reloading.

]=]
function Gun:Reload()
	local data = self.Data
	if not self.Character or not data.RELOAD or self.Reloading then
		return
	end
	if self.Ammo >= self.MaxAmmo then
		return
	end

	self:Cancel() -- stop shooting
	self._reloadToken += 1
	local token = self._reloadToken

	self:_setState("Reloading", true)
	self.ReloadStarted:Fire(data.RELOAD_TIME)

	self._reloadThread = task.delay(data.RELOAD_TIME, function()
		-- A newer reload, or an unequip, bumps the token and makes this a no-op.
		if token ~= self._reloadToken then
			return
		end
		self._reloadThread = nil
		self:_setState("Ammo", self.MaxAmmo)
		self:_setState("Reloading", false)
		self.ReloadEnded:Fire(true)
	end)
end

function Gun:_cancelReload()
	if not self.Reloading then
		return
	end

	self._reloadToken += 1 -- invalidates the pending callback
	self:_cancelReloadThread()
	self:_setState("Reloading", false)
	self.ReloadEnded:Fire(false)
end

--[=[
Destroys the gun's owned resources and clears its character reference.

]=]
function Gun:Destroy()
	self.Trove:Destroy()
	self.Character = nil
end

return Gun
