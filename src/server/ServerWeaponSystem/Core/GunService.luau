--!nonstrict

--[=[
@class GunService
Server-side registry and lifecycle service for player and NPC weapon Tools.
]=]
-- Finds every gun, owns the Gun objects, and steps the ones that are firing.
--
-- A gun is any Tool tagged with Names.Tags.Gun that sits in a player's Backpack
-- or in a character. Because discovery goes through CollectionService, tools
-- added later, or by other scripts, are picked up without any per-player
-- Backpack/StarterGear wiring.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SharedFolder = ReplicatedStorage:WaitForChild("SharedWeaponSystem")
local Names = require(SharedFolder.Scripts.Names)
local WeaponCache = require(SharedFolder.Scripts.WeaponDataCache)
local validateWeaponData = require(SharedFolder.Utils.validateWeaponData)
local Gun = require(script.Parent.Gun)
local Presentation = require(script.Parent.Presentation)
local TelemetryHooks = require(script.Parent.TelemetryHooks)

local GunService = {}

local guns: { [Tool]: any } = {} -- every configured gun, by tool
local equipped: { [Model]: any } = {} -- the gun each character is holding
local firing: { [any]: boolean } = {} -- guns that are firing right now
local pending: { [Tool]: RBXScriptConnection } = {} -- tagged tools not yet in a player's hands
local aims: { [Player]: { origin: Vector3, direction: Vector3, time: number? } } = {}

-- A character is a Model with a Humanoid (players and NPCs alike).
local function asCharacter(instance: Instance?): Model?
	if instance and instance:IsA("Model") and instance:FindFirstChildOfClass("Humanoid") then
		return instance
	end
	return nil
end

local function isUsable(tool: Tool): boolean
	local parent = tool.Parent
	if not parent then
		return false
	end
	if parent:IsA("Backpack") then
		return parent.Parent ~= nil and parent.Parent:IsA("Player")
	end
	return asCharacter(parent) ~= nil
end

local function onEquipped(gun)
	local character = asCharacter(gun.Tool.Parent)
	if not character then
		return
	end

	equipped[character] = gun
	gun:Equip(character)

	-- Use the last aim the player reported before they equipped.
	local player = Players:GetPlayerFromCharacter(character)
	local aim = player and aims[player]
	if aim then
		gun:SetAim(aim.origin, aim.direction, aim.time)
	end
end

local function onUnequipped(gun)
	local character = gun.Character
	if character and equipped[character] == gun then
		equipped[character] = nil
	end
	firing[gun] = nil
	gun:Unequip()
end

local function remove(gun)
	onUnequipped(gun)
	guns[gun.Tool] = nil
	gun:Destroy()
end

local function configure(tool: Tool)
	if guns[tool] then
		return
	end

	local dataName = tool:GetAttribute(Names.Attributes.WeaponData)
	if typeof(dataName) ~= "string" then
		warn(`[Vague] {tool:GetFullName()} has no "{Names.Attributes.WeaponData}" attribute; it will not work as a gun`)
		return
	end

	local loaded, data = pcall(WeaponCache.Get, dataName)
	if not loaded then
		warn(`[Vague] {tool:GetFullName()}: {data}`)
		return
	end

	local problems = validateWeaponData(data)
	if #problems > 0 then
		warn(`[Vague] weapon data "{dataName}" is invalid: {table.concat(problems, "; ")}`)
		return
	end

	local gun = Gun.new(tool, dataName, data)
	guns[tool] = gun

	Presentation.attach(gun)
	TelemetryHooks.Attach(gun)

	local trove = gun.Trove
	trove:Connect(tool.Equipped, function()
		onEquipped(gun)
	end)
	trove:Connect(tool.Unequipped, function()
		onUnequipped(gun)
	end)
	trove:Connect(tool.AncestryChanged, function()
		-- Covers a tool leaving its holder without an Unequipped event.
		if gun.Character and tool.Parent ~= gun.Character then
			onUnequipped(gun)
		end
	end)
	trove:Connect(tool.Destroying, function()
		remove(gun)
	end)
	trove:Connect(gun.TriggerChanged, function(held)
		firing[gun] = if held then true else nil
	end)

	tool:AddTag(Names.Tags.Configured) -- clients wait for this before reading attributes

	-- The tool may already be in a character's hands (the player spawned with it).
	if asCharacter(tool.Parent) then
		onEquipped(gun)
	end
end

local function onTagged(tool: Instance)
	if not tool:IsA("Tool") or guns[tool] or pending[tool] then
		return
	end

	if isUsable(tool) then
		configure(tool)
		return
	end

	-- Not in anyone's Backpack or character yet (e.g. sitting in StarterPack or
	-- ServerStorage). Wait until it moves somewhere usable.
	local connection
	connection = tool.AncestryChanged:Connect(function()
		if isUsable(tool) then
			connection:Disconnect()
			pending[tool] = nil
			configure(tool)
		elseif not tool:IsDescendantOf(game) then
			connection:Disconnect()
			pending[tool] = nil
		end
	end)
	pending[tool] = connection
end

-- The gun the player is holding, or nil.
--[=[
Returns the weapon instance currently equipped by a player, or `nil`.
@param player any -- Player whose equipped weapon is being queried or controlled.
]=]
function GunService.getEquipped(player: Player): any?
	local character = player.Character
	return character and equipped[character]
end

-- The gun any character (player or NPC) is holding, or nil.
--[=[
Returns the weapon instance equipped by a player or NPC character, or `nil`.
@param character any -- Character Model to inspect.
]=]
function GunService.getEquippedByCharacter(character: Model): any?
	return equipped[character]
end

-- Remember where a player is aiming (their camera's origin and unit direction), and
-- pass it to the gun they are holding.
--[=[
Records the player's camera aim and forwards it to their equipped gun.
@param player any -- Player whose equipped weapon is being queried or controlled.
@param origin any -- World-space origin of the aim ray.
@param direction any -- Unit direction vector of the aim ray.
@param clientTime any -- Optional client/server-synchronized timestamp used for lag compensation.
]=]
function GunService.setAim(player: Player, origin: Vector3, direction: Vector3, clientTime: number?)
	aims[player] = { origin = origin, direction = direction, time = clientTime }

	local gun = GunService.getEquipped(player)
	if gun then
		gun:SetAim(origin, direction, clientTime)
	end
end

-- `origin` and `direction` are the aim at the click (both or neither).
--[=[
Presses or releases the player's trigger. Supply both aim values to associate the trigger event with that aim sample.
@param player any -- Player whose equipped weapon is being queried or controlled.
@param held any -- Whether the trigger is currently held.
@param origin any -- World-space origin of the aim ray.
@param direction any -- Unit direction vector of the aim ray.
@param clientTime any -- Optional client/server-synchronized timestamp used for lag compensation.
]=]
function GunService.shoot(player: Player, held: boolean, origin: Vector3?, direction: Vector3?, clientTime: number?)
	if origin and direction then
		aims[player] = { origin = origin, direction = direction, time = clientTime }
	end

	local gun = GunService.getEquipped(player)
	if gun then
		gun:SetTrigger(held, origin, direction, clientTime)
	end
end

--[=[
Requests a reload for the player's currently equipped gun.
@param player any -- Player whose equipped weapon is being queried or controlled.
]=]
function GunService.reload(player: Player)
	local gun = GunService.getEquipped(player)
	if gun then
		gun:Reload()
	end
end

--[=[
Starts weapon discovery and the server firing update loop. Call once during server startup.

]=]
function GunService.start()
	CollectionService:GetInstanceAddedSignal(Names.Tags.Gun):Connect(onTagged)
	for _, tool in CollectionService:GetTagged(Names.Tags.Gun) do
		task.spawn(onTagged, tool)
	end

	Players.PlayerRemoving:Connect(function(player)
		aims[player] = nil
	end)

	-- Only guns that are actually firing are visited each frame.
	RunService.Heartbeat:Connect(function(dt)
		if next(firing) == nil then
			return
		end

		local now = os.clock()
		for gun in firing do
			local ok, err = pcall(gun.Step, gun, dt, now)
			if not ok then
				warn(`[Vague] {gun.Tool:GetFullName()} errored while firing and was stopped: {err}`)
				gun:Cancel()
			end
		end
	end)
end

return GunService
