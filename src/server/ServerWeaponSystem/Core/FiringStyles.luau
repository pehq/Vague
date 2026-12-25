--!nonstrict

--[=[
@class FiringStyles
Registry for selecting the implementation used to construct a weapon's shots.
]=]
-- Registry of firing styles. A style is any ModuleScript inside the FiringStyle
-- folder, found by name: a weapon with GUNTYPE = "Shotgun" uses FiringStyle/Shotgun.
-- A style that fails to load is skipped with a warning instead of taking the
-- whole system down.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local SharedGunSys = ReplicatedStorage.SharedWeaponSystem
local WeaponTypes = require(SharedGunSys.Scripts.WeaponTypes)

local FiringStyles = {}

local styles: { [string]: WeaponTypes.FiringStyle } = {}
local DEFAULT = "Default"

for _, child in ServerScriptService.ServerWeaponSystem.FiringStyle:GetChildren() do
	if not child:IsA("ModuleScript") then
		continue
	end

	local ok, result = pcall(require, child)
	if ok then
		styles[child.Name] = result
	else
		warn(`[Vague] firing style "{child.Name}" failed to load and is disabled: {result}`)
	end
end

-- The style for a weapon's GUNTYPE. Unknown or missing types use Default.
--[=[
Returns the firing-style implementation registered for a weapon type, falling back according to the module's registry.
@param gunType any -- Configured firing-style identifier.
]=]
function FiringStyles.get(gunType: string?): WeaponTypes.FiringStyle
	return styles[gunType or DEFAULT] or styles[DEFAULT]
end

return FiringStyles
