--!nonstrict

--[=[
@class NpcGuns
Server API for equipping and controlling weapons on NPC characters.
]=]
-- Server API that lets non-player characters use guns. It holds no AI: your NPC
-- system decides who to shoot and when, and calls these functions.
--
--   local NpcGuns = require(ServerScriptService.ServerWeaponSystem.NpcGuns)
--
--   NpcGuns.equip(npc, gunTool)      -- the gun is ready a moment later
--   NpcGuns.fire(npc, position)      -- pull the trigger, aiming at a world position
--   NpcGuns.aim(npc, position)       -- keep tracking while the trigger is held
--   NpcGuns.stop(npc)                -- release the trigger
--   NpcGuns.reload(npc)              -- NPCs never reload on their own
--   NpcGuns.get(npc)                 -- the Gun: Ammo, Reloading, signals (read only)
--
-- `npc` is a Model in workspace with a Humanoid. `gunTool` is a Tool set up like a
-- player's gun (the gun tag and the WeaponData attribute).

local Players = game:GetService("Players")

local GunService = require(script.Parent.Core.GunService)

local NpcGuns = {}

-- When each Semi or Burst gun may next be pulled. A player is limited by their
-- finger and the remote rate limit; an AI calling fire() every frame is not.
local nextPull = setmetatable({}, { __mode = "k" })

local function livingHumanoid(npc: Model): Humanoid?
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 and not Players:GetPlayerFromCharacter(npc) then
		return humanoid
	end
	return nil
end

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

-- The gun the NPC is holding, or nil (none, or not set up yet).
--[=[
Returns the gun currently associated with an NPC, or `nil` when it has none.
@param npc any -- NPC character Model controlled by the server AI.
]=]
function NpcGuns.get(npc: Model): any?
	return GunService.getEquippedByCharacter(npc)
end

-- Puts `tool` in the NPC's hands. Returns false if the NPC cannot hold it.
--[=[
Equips a configured weapon Tool on an NPC and associates it with the server weapon system.
@param npc any -- NPC character Model controlled by the server AI.
@param tool any -- Weapon Tool containing the muzzle attachments.
]=]
function NpcGuns.equip(npc: Model, tool: Tool): boolean
	local humanoid = livingHumanoid(npc)
	if not humanoid then
		return false
	end
	humanoid:EquipTool(tool)
	return true
end

-- Updates where the NPC is aiming. Returns false if it has no usable gun.
--[=[
Updates the NPC's aim toward a world-space target position.
@param npc any -- NPC character Model controlled by the server AI.
@param target any -- World-space position the NPC should aim toward.
]=]
function NpcGuns.aim(npc: Model, target: Vector3): boolean
	local gun = NpcGuns.get(npc)
	if not gun or not livingHumanoid(npc) then
		return false
	end

	local origin, direction = aimRay(npc, target)
	if not origin then
		return false
	end
	gun:SetAim(origin, direction)
	return true
end

-- Pulls the trigger. An Auto gun keeps firing until stop(), an empty magazine or
-- death. Semi and Burst guns fire once per call. Returns true if the gun is firing.
--[=[
Starts firing toward a world-space target position. The NPC must already have a gun equipped.
@param npc any -- NPC character Model controlled by the server AI.
@param target any -- World-space position the NPC should aim toward.
]=]
function NpcGuns.fire(npc: Model, target: Vector3): boolean
	local gun = NpcGuns.get(npc)
	if not gun or not livingHumanoid(npc) then
		return false
	end

	local data = gun.Data
	if gun.Reloading or (data.RELOAD and gun.Ammo <= 0) then
		return false
	end

	local origin, direction = aimRay(npc, target)
	if not origin then
		return false
	end

	if gun.Shooting then
		gun:SetAim(origin, direction) -- already held: only the aim changes
		return true
	end

	local now = os.clock()
	if data.FIRETYPE ~= "Auto" and now < (nextPull[gun] or 0) then
		return false
	end

	gun:SetTrigger(true, origin, direction)

	if gun.Shooting and data.FIRETYPE ~= "Auto" then
		local shots = if data.FIRETYPE == "Burst" then (data.BURST_SHOTS or 3) else 1
		nextPull[gun] = now + shots * 60 / data.FIRERATE
	end
	return gun.Shooting
end

-- Releases the trigger. A burst that has started still finishes.
--[=[
Releases the NPC's trigger and stops continuous firing.
@param npc any -- NPC character Model controlled by the server AI.
]=]
function NpcGuns.stop(npc: Model)
	local gun = NpcGuns.get(npc)
	if gun then
		gun:SetTrigger(false)
	end
end

--[=[
Requests a reload for the NPC's currently equipped gun.
@param npc any -- NPC character Model controlled by the server AI.
]=]
function NpcGuns.reload(npc: Model)
	local gun = NpcGuns.get(npc)
	if gun and livingHumanoid(npc) then
		gun:Reload()
	end
end

return NpcGuns
