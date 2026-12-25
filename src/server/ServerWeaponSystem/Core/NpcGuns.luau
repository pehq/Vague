--!nonstrict

--[=[
@class NpcGuns
Server API for equipping and controlling weapons on NPC characters.
]=]
-- Lets non-player characters use guns. It holds no AI: your NPC system decides
-- who to shoot and when. Make one object per NPC.
--
--   local NpcGuns = require(ServerScriptService.ServerWeaponSystem.Core.NpcGuns)
--   local shooter = NpcGuns.new(npc)
--   shooter:Equip(gunTool)
--   shooter:Fire(targetPosition)

local Players = game:GetService("Players")

local GunService = require(script.Parent.GunService)

local NpcGuns = {}
NpcGuns.__index = NpcGuns

-- The camera ray a player would report: from the NPC's head towards the target.
local function aimRay(npc: Model, target: Vector3): (Vector3?, Vector3?)
	local head = npc:FindFirstChild("Head") or npc:FindFirstChild("HumanoidRootPart")
	if not head or not head:IsA("BasePart") then
		return nil, nil
	end

	local offset = target - head.Position
	local length = offset.Magnitude
	if not (length > 1e-3 and length < math.huge) then -- also rejects NaN
		return nil, nil
	end
	return head.Position, offset / length
end

--[=[
Creates the gun controls for one NPC.
@param character Model -- A non-player Model with a Humanoid.
]=]
function NpcGuns.new(character: Model)
	assert(character:FindFirstChildOfClass("Humanoid"), "NpcGuns.new: the NPC needs a Humanoid")
	assert(not Players:GetPlayerFromCharacter(character), "NpcGuns.new: players cannot be NPCs")

	local self = setmetatable({}, NpcGuns)
	self.Character = character
	-- When each Semi or Burst gun may next be pulled, so an AI calling Fire every
	-- frame cannot shoot faster than FIRERATE.
	self._nextPull = setmetatable({}, { __mode = "k" })
	return self
end

function NpcGuns:_isAlive(): boolean
	local humanoid = self.Character and self.Character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0
end

--[=[
Returns the Gun the NPC is holding, or nil (none, or not set up yet).
]=]
function NpcGuns:GetGun(): any?
	return self.Character and GunService.getEquippedByCharacter(self.Character)
end

--[=[
Puts a gun Tool in the NPC's hands. The Gun is ready a moment later.
@param tool Tool -- Tool with the gun tag and WeaponData attribute.
]=]
function NpcGuns:Equip(tool: Tool): boolean
	if not self:_isAlive() then
		return false
	end
	self.Character:FindFirstChildOfClass("Humanoid"):EquipTool(tool)
	return true
end

--[=[
Updates where the NPC is aiming. Returns false if it has no usable gun.
@param target Vector3 -- World position to aim at.
]=]
function NpcGuns:Aim(target: Vector3): boolean
	local gun = self:GetGun()
	if not gun or not self:_isAlive() then
		return false
	end

	local origin, direction = aimRay(self.Character, target)
	if not origin then
		return false
	end
	gun:SetAim(origin, direction)
	return true
end

--[=[
Pulls the trigger. Auto guns fire until Stop, an empty magazine or death. Semi and
Burst guns fire once per call. Returns true if the gun is firing.
@param target Vector3 -- World position to aim at.
]=]
function NpcGuns:Fire(target: Vector3): boolean
	local gun = self:GetGun()
	if not gun or not self:_isAlive() then
		return false
	end

	local data = gun.Data
	if gun.Reloading or (data.RELOAD and gun.Ammo <= 0) then
		return false
	end

	local origin, direction = aimRay(self.Character, target)
	if not origin then
		return false
	end

	if gun.Shooting then
		gun:SetAim(origin, direction) -- already held: only the aim changes
		return true
	end

	local now = os.clock()
	if data.FIRETYPE ~= "Auto" and now < (self._nextPull[gun] or 0) then
		return false
	end

	gun:SetTrigger(true, origin, direction)

	if gun.Shooting and data.FIRETYPE ~= "Auto" then
		local shots = if data.FIRETYPE == "Burst" then (data.BURST_SHOTS or 3) else 1
		self._nextPull[gun] = now + shots * 60 / data.FIRERATE
	end
	return gun.Shooting
end

--[=[
Releases the trigger. A burst that has started still finishes.
]=]
function NpcGuns:Stop()
	local gun = self:GetGun()
	if gun then
		gun:SetTrigger(false)
	end
end

--[=[
Reloads the held gun. NPCs never reload on their own.
]=]
function NpcGuns:Reload()
	local gun = self:GetGun()
	if gun and self:_isAlive() then
		gun:Reload()
	end
end

--[=[
Stops firing at once and detaches this object from the NPC.
]=]
function NpcGuns:Destroy()
	local gun = self:GetGun()
	if gun then
		gun:Cancel()
	end
	self.Character = nil
end

return NpcGuns
