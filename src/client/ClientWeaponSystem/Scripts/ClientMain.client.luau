--!nonstrict
-- Entry point for the client side of the weapon system. It only wires the
-- modules together; see Modules/.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SharedFolder = ReplicatedStorage:WaitForChild("SharedWeaponSystem")
local Packages = ReplicatedStorage.Packages

local Names = require(SharedFolder.Modules.Names)
local RemoteAccess = require(SharedFolder.Modules.RemoteAccess)
local Trove = require(Packages.Trove)

local ClientWeaponSystem = script.Parent.Parent
local ClientState = require(ClientWeaponSystem.Modules.ClientState)
local GuiValuesAdapter = require(ClientWeaponSystem.Modules.GuiValuesAdapter)
local InputController = require(ClientWeaponSystem.Modules.InputController)
local ViewmodelController = require(SharedFolder.Modules.ViewmodelController)

local player = Players.LocalPlayer
local guiValues = ClientWeaponSystem:WaitForChild("GuiValues")
local controls = ClientWeaponSystem:WaitForChild("Controls")

GuiValuesAdapter.start(guiValues, ClientState)
InputController.start(controls)

-- Track currently equipped gun and sync the viewmodel with ClientState.
local currentTool: Tool? = nil

local function syncViewmodel()
	local shouldShow = ClientState.get("Equipped") and ClientState.get("FirstPerson")
	if not shouldShow then
		ViewmodelController.Unequip()
		return
	end

	ViewmodelController.Equip(currentTool)
end

ClientState.Changed:Connect(function(key, value)
	if key == "Equipped" or key == "FirstPerson" then
		syncViewmodel()
	elseif key == "Shooting" and value == true then
		ViewmodelController.KickRecoil()
	elseif key == "Reloading" then
		ViewmodelController.SetReloading(value == true)
	end
end)

-- Follow whichever gun the character is holding.
local characterTrove = Trove.new()

local function isGun(instance: Instance): boolean
	return instance:IsA("Tool") and CollectionService:HasTag(instance, Names.Tags.Gun)
end

local function watchCharacter(character: Model)
	characterTrove:Clean()

	local held: Tool? = nil
	local function setHeld(tool: Tool?)
		held = tool
		currentTool = tool
		ClientState.bindTool(tool)
	end

	characterTrove:Connect(character.ChildAdded, function(child)
		if isGun(child) then
			setHeld(child)
		end
	end)
	characterTrove:Connect(character.ChildRemoved, function(child)
		if child == held then
			setHeld(nil)
		end
	end)
	characterTrove:Add(function()
		setHeld(nil)
	end)

	for _, child in character:GetChildren() do
		if isGun(child) then
			setHeld(child)
			break
		end
	end
end

player.CharacterAdded:Connect(watchCharacter)
player.CharacterRemoving:Connect(function()
	characterTrove:Clean()
end)
if player.Character then
	watchCharacter(player.Character)
end

RemoteAccess.get(Names.Remotes.DamageIndicator).OnClientEvent:Connect(function(...)
	ClientState.Hit:Fire(...)
end)