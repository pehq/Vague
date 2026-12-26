--!nonstrict

--[=[
@class ShotEmitter
Fires a weapon's shots from anything: turrets, traps, vehicles, abilities.
]=]
-- No Tool or Humanoid is needed. One Fire() call is one shot of the weapon data
-- (a shotgun still sends all its pellets). There is no ammo, reload or fire rate:
-- the caller decides when to shoot.
--
--   local ShotEmitter = require(ServerScriptService.ServerWeaponSystem.Core.ShotEmitter)
--   local emitter = ShotEmitter.new(turretModel, "TestAuto")
--   emitter:Fire(targetPosition)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedFolder = ReplicatedStorage:WaitForChild("SharedWeaponSystem")
local WeaponCache = require(SharedFolder.Scripts.WeaponDataCache)
local ignoredByGuns = require(SharedFolder.Scripts.RayFilter)
local validateWeaponData = require(SharedFolder.Utils.validateWeaponData)
local AimHistory = require(script.Parent.AimHistory)
local Presentation = require(script.Parent.Presentation)
local ShotPipeline = require(script.Parent.ShotPipeline)

local ShotEmitter = {}
ShotEmitter.__index = ShotEmitter

local function excluding(list: { Instance }): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = list
	return params
end

--[=[
@param source Instance -- What is shooting. Its own shots pass through it. Needs at
least one Attachment inside it tagged VagueMuzzle; several are used in turn.
@param weaponDataName string -- Name of a module in WeaponData.
@param owner Player? -- Gets the credit, and friendly fire applies as if they shot.
]=]
function ShotEmitter.new(source: Instance, weaponDataName: string, owner: Player?)
	local data = WeaponCache.Get(weaponDataName)
	local problems = validateWeaponData(data)
	assert(#problems == 0, `weapon data "{weaponDataName}" is invalid: {table.concat(problems, "; ")}`)

	local muzzles = source:QueryDescendants("Attachment.VagueMuzzle")
	assert(#muzzles > 0, `{source:GetFullName()} has no Attachment tagged VagueMuzzle`)

	local self = setmetatable({}, ShotEmitter)
	self.Source = source
	self.Data = data
	self.DataName = weaponDataName
	self.Owner = owner
	self._muzzles = muzzles
	self._muzzleIndex = 1

	-- The rest is what ShotPipeline reads from a gun.
	self.Character = source
	self.Tool = source
	self.AimHistory = AimHistory.new()
	return self
end

function ShotEmitter:GetFilter(): RaycastParams
	return excluding({ self.Source })
end

function ShotEmitter:GetAimFilter(): RaycastParams
	local list = table.clone(ignoredByGuns)
	table.insert(list, self.Source)
	return excluding(list)
end

-- Who damage is credited to.
function ShotEmitter:GetAttacker(): Instance
	local character = self.Owner and self.Owner.Character
	return character or self.Source
end

--[=[
Fires one shot at a world position. Returns false if nothing was fired.
@param target Vector3
]=]
function ShotEmitter:Fire(target: Vector3): boolean
	local muzzle = self.Source and self._muzzles[self._muzzleIndex]
	if not muzzle or not muzzle:IsDescendantOf(workspace) then
		return false
	end

	local origin = muzzle.WorldPosition
	local offset = target - origin
	local length = offset.Magnitude
	if not (length > 1e-3 and length < math.huge) then -- also rejects NaN
		return false
	end

	local now = os.clock()
	self.AimHistory:Reset()
	self.AimHistory:Add(now, origin, offset / length)
	local results = ShotPipeline.run(self, { now }, now, nil, origin)

	local sound = muzzle.Parent:FindFirstChildOfClass("Sound")
	if sound and not sound.Looped then
		Presentation.playShotSound(sound)
	end
	Presentation.sendVfx(muzzle, results)

	self._muzzleIndex = self._muzzleIndex % #self._muzzles + 1
	return true
end

--[=[
Stops this emitter from firing. Projectiles already in flight carry on.
]=]
function ShotEmitter:Destroy()
	self.Source = nil
end

return ShotEmitter
