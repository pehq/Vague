--!nonstrict
-- The client's view of the gun it is holding, in one place.
--
-- Anything that needs the ammo count, reload state and so on reads it here or
-- listens to the signals, instead of polling tool attributes every frame:
--   ClientState.Changed (key: string, value: any, previous: any)
--   ClientState.Hit     (damage: number, health: number, maxHealth: number, part: BasePart?)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = ReplicatedStorage.Packages

local Signal = require(Packages.Signal)
local Trove = require(Packages.Trove)
local ViewmodelController = require(ReplicatedStorage.SharedWeaponSystem.Modules.ViewmodelController)

local ClientState = {}
ClientState.Changed = Signal.new()
ClientState.Hit = Signal.new()

local values = {
	Equipped = false,
	Ammo = 0,
	MaxAmmo = 0,
	Reloading = false,
	Shooting = false,
	WeaponData = "",
	WeaponName = "",
	Description = "",
	FirstPerson = false, -- set by FirstPerson.client.luau
}

-- Tool attribute -> key in `values`.
local ATTRIBUTE_TO_KEY = {
	Ammo = "Ammo",
	MaxAmmo = "MaxAmmo",
	Reloading = "Reloading",
	Shooting = "Shooting",
	WeaponData = "WeaponData",
	Name = "WeaponName",
	Description = "Description",
}

local toolTrove = Trove.new()

local function set(key: string, value: any)
	local previous = values[key]
	if previous == value then
		return
	end
	values[key] = value
	ClientState.Changed:Fire(key, value, previous)
end

function ClientState.get(key: string): any
	return values[key]
end

-- Whether the camera is in first person. Only FirstPerson.client.luau calls this.
function ClientState.setFirstPerson(value: boolean)
	set("FirstPerson", value)
end

-- Follow a tool's attributes. Pass nil when the player is not holding a gun.
function ClientState.bindTool(tool: Tool?)
	toolTrove:Clean()

	if not tool then
		set("Equipped", false)
		set("Shooting", false)
		set("Reloading", false)
		return
	end

	
	set("Equipped", true)
	
	for attribute, key in ATTRIBUTE_TO_KEY do
		local function update()
			local value = tool:GetAttribute(attribute)
			if value ~= nil then -- an attribute may not have replicated yet
				set(key, value)
			end
		end
		
		toolTrove:Connect(tool:GetAttributeChangedSignal(attribute), update)
		update()
	end
end

return ClientState
