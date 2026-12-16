--!nonstrict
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
local Signal = require(SharedFolder.Packages.Signal)
local Trove = require(SharedFolder.Packages.Trove)
local FireController = require(script.Parent.FireController)
local ShotPipeline = require(script.Parent.ShotPipeline)

local Gun = {}
Gun.__index = Gun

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

	-- The latest aim point reported by the shooter, and the one before it.
	self.Aim = { current = Vector3.zero, last = Vector3.zero, time = nil :: number? }

	self._fire = FireController.new()
	self._reloadToken = 0
	self._reloadThread = nil :: thread?
	self._filter = RaycastParams.new()
	self._filter.FilterType = Enum.RaycastFilterType.Exclude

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
function Gun:GetFilter(): RaycastParams
	self._filter.FilterDescendantsInstances = if self.Character then { self.Character } else {}
	return self._filter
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

function Gun:IsEquipped(): boolean
	return self.Character ~= nil
end

function Gun:Equip(character: Model)
	if self.Character == character then
		return
	end

	self.Character = character
	self.StateChanged:Fire("Equipped", true)
	self.OnEquip:Fire(character)
end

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

-- Record where the shooter is aiming. `clientTime` is their workspace server
-- time when they aimed, kept for lag compensation.
function Gun:SetAim(position: Vector3, clientTime: number?)
	self.Aim.current = position
	self.Aim.time = clientTime or self.Aim.time
end

-- Pull (held = true) or release (held = false) the trigger. `startingAim`
-- snaps the aim so the first shot goes where the shooter was pointing at the click.
function Gun:SetTrigger(held: boolean, startingAim: Vector3?, clientTime: number?)
	if not self.Character or self.Reloading then
		return
	end

	if startingAim then
		self.Aim.last = startingAim
		self.Aim.current = startingAim
		self.Aim.time = clientTime or self.Aim.time
	end

	if held then
		local accepted, nextState = FireController.press(self._fire, self.Data, os.clock())
		if not accepted then
			return
		end
		self._fire = nextState
	else
		self._fire = FireController.release(self._fire, self.Data)
	end

	self:_syncShooting()
end

-- Stop firing right now.
function Gun:Cancel()
	self._fire = FireController.cancel(self._fire)
	self:_syncShooting()
end

-- Called every frame while the gun is firing (see GunService).
function Gun:Step(now: number)
	if not self.Character then
		return
	end

	-- RELOAD = false means the gun never runs out: ammo is neither limited nor spent.
	local limited = self.Data.RELOAD
	local shots, nextState = FireController.step(self._fire, self.Data, now, if limited then self.Ammo else math.huge)
	self._fire = nextState

	if shots > 0 then
		if limited then
			self:_setState("Ammo", self.Ammo - shots)
		end

		local results = ShotPipeline.run(self, shots)
		self.Aim.last = self.Aim.current
		self.Fired:Fire(shots, results)
	end

	self:_syncShooting()
end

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

function Gun:Destroy()
	self.Trove:Destroy()
	self.Character = nil
end

return Gun
