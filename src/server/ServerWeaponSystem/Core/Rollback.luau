--!nonstrict

--[=[
@class Rollback
Historical character hitbox registration and lag-compensated hit testing.
]=]
-- Lag compensation, using the RollbackHitbox library.
--
-- A player sees other players slightly in the past, so a shot that is aimed at what they see
-- would miss the server's current position of the target. This module keeps a short history of
-- every registered character's hitboxes, and `nearestHit` tests a shot against where each
-- character was when the shooter fired.
--
-- Which characters are registered:
--   * every player character, automatically;
--   * any NPC character tagged Names.Tags.RollbackTarget.
-- Registering attaches two hitbox parts (HitboxBody, HitboxHead) and switches off CanQuery on the
-- character's other parts, so ordinary raycasts only ever see those two hitboxes, at their
-- CURRENT position. That is why Resolve tests registered characters here instead (see
-- ShotContext.rollback) and why a hit on a hitbox part counts as a head or torso hit.
--
-- If the RollbackHitbox library is missing (for example the git submodule was not checked out)
-- this logs a warning and lag compensation stays off; the weapon system still works.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Names = require(ReplicatedStorage.SharedWeaponSystem.Scripts.Names)
local WeaponTypes = require(ReplicatedStorage.SharedWeaponSystem.Scripts.WeaponTypes)
local RollbackMath = require(script.Parent.Parent.Shot.RollbackMath)
local RollbackHitbox = require(ServerScriptService.ServerPackages.RollbackHitbox)

-- How far from a shot's ray a character's CURRENT position may be and still be tested: how far a
-- fast character can move during the longest rewind, plus a hitbox's size.
local BROAD_PHASE_MARGIN = 40

local Rollback = {}

local library = nil -- the RollbackHitbox module, nil until start() has loaded it
local enabled = false
local registered: { [Model]: boolean } = {}
local registeredList: { Model } = {} -- the same characters as an array, for raycast filters

local function rebuildList()
	registeredList = {}
	for character in registered do
		table.insert(registeredList, character)
	end
end

local function unregister(character: Model)
	if not registered[character] then
		return
	end

	registered[character] = nil
	rebuildList()

	library.UnregisterCharacter(character)
	library.RemoveHitboxes(character)
end

local function register(character: Model)
	if registered[character] then
		return
	end

	task.spawn(function()
		-- A character's parts arrive a moment after the model does.
		local root = character:WaitForChild("HumanoidRootPart", 10)
		local head = character:WaitForChild("Head", 10)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if not (root and head and humanoid) or not character:IsDescendantOf(workspace) or registered[character] then
			return
		end

		library.AttachHitboxes(character)
		library.RegisterCharacter(character)
		registered[character] = true
		rebuildList()

		-- A dead character, or one being removed, must not keep its history or hitboxes.
		humanoid.Died:Once(function()
			unregister(character)
		end)
		character.Destroying:Once(function()
			unregister(character)
		end)
	end)
end

-- Call once at startup, before any shots can be fired.
--[=[
Initializes lag-compensated hitboxes and registers player characters and tagged NPCs. Call once at startup.

]=]
function Rollback.start()
	local loaded, result = pcall(function()
		return RollbackHitbox
	end)
	if not loaded then
		warn(`[Vague] RollbackHitbox is not available, so lag compensation is OFF: {result}`)
		return
	end
	library = result
	enabled = true

	RunService.Heartbeat:Connect(function()
		library.RecordAll(workspace:GetServerTimeNow())
	end)

	local function watchPlayer(player: Player)
		player.CharacterAdded:Connect(register)
		if player.Character then
			register(player.Character)
		end
	end
	Players.PlayerAdded:Connect(watchPlayer)
	for _, player in Players:GetPlayers() do
		watchPlayer(player)
	end

	local function watchNpc(instance: Instance)
		if instance:IsA("Model") then
			register(instance)
		end
	end
	CollectionService:GetInstanceAddedSignal(Names.Tags.RollbackTarget):Connect(watchNpc)
	CollectionService:GetInstanceRemovedSignal(Names.Tags.RollbackTarget):Connect(function(instance)
		if instance:IsA("Model") then
			unregister(instance)
		end
	end)
	for _, instance in CollectionService:GetTagged(Names.Tags.RollbackTarget) do
		watchNpc(instance)
	end
end

--[=[
Returns whether lag compensation is currently enabled.

]=]
function Rollback.isEnabled(): boolean
	return enabled
end

-- Switch lag compensation off and on, for comparing the two while testing. Hitboxes stay
-- attached either way. Returns the new state (it stays false if the library never loaded).
--[=[
Enables or disables lag compensation when its dependency loaded; returns the resulting state.
@param value any -- New enabled state.
]=]
function Rollback.setEnabled(value: boolean): boolean
	enabled = library ~= nil and value
	return enabled
end

--[=[
Returns whether a character is currently registered for historical hitbox testing.
@param character any -- Character Model to inspect.
]=]
function Rollback.isRegistered(character: Model): boolean
	return registered[character] == true
end

-- The registered characters. Do not modify the returned table.
--[=[
Returns the current registered-character array. Treat the returned array as read-only.

]=]
function Rollback.registeredCharacters(): { Model }
	return registeredList
end

-- The nearest registered character (other than the shooter) that a ray passes through, as that
-- character was when the shooter fired, within `range` studs. `clientTime` is the shooter's own
-- clock at that moment (nil tests against current positions); `muzzleOffset` is the vector from
-- the shooter's root part to the muzzle.
function Rollback.nearestHit(
	shooter: Player,
	origin: Vector3,
	direction: Vector3,
	range: number,
	clientTime: number?,
	muzzleOffset: Vector3
): WeaponTypes.RollbackHit?
	if not enabled then
		return nil
	end

	local shooterCharacter = shooter.Character
	local best: WeaponTypes.RollbackHit? = nil

	for _, character in registeredList do
		if character == shooterCharacter then
			continue
		end

		local root = character:FindFirstChild("HumanoidRootPart")
		if not root or not root:IsA("BasePart") then
			continue
		end

		-- Skip characters nowhere near the ray before doing the real test.
		local position = root.Position
		if not RollbackMath.isNear(
			origin.X, origin.Y, origin.Z,
			direction.X, direction.Y, direction.Z,
			range,
			position.X, position.Y, position.Z,
			BROAD_PHASE_MARGIN
		) then
			continue
		end

		local valid, isHead, distance = library.ValidateHit(shooter, character, origin, direction, range, muzzleOffset, clientTime)
		if valid and distance and (best == nil or distance < best.distance) then
			local hitboxes = library.GetHitboxParts(character)
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if hitboxes and humanoid then
				best = {
					humanoid = humanoid,
					part = if isHead then hitboxes.head else hitboxes.body,
					isHead = isHead,
					distance = distance,
				}
			end
		end
	end

	return best
end

return Rollback
