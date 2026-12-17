--!nonstrict
-- Everything the UI needs from outside src/ui, resolved in one place. If ClientState,
-- Names or the packages move, this is the only file that has to change.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packages = ReplicatedStorage:WaitForChild("Packages")
local Shared = ReplicatedStorage:WaitForChild("SharedWeaponSystem")
local ClientWeaponSystem = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("ClientWeaponSystem")

return {
	React = require(Packages:WaitForChild("React")),
	ReactRoblox = require(Packages:WaitForChild("ReactRoblox")),

	-- What the UI shows: the state of the gun the player is holding, with change signals.
	ClientState = require(ClientWeaponSystem:WaitForChild("Modules"):WaitForChild("ClientState")),
	Names = require(Shared:WaitForChild("Modules"):WaitForChild("Names")),

	-- The InputActions (Shoot, Reload) that the on-screen touch buttons are bound to.
	controls = ClientWeaponSystem:WaitForChild("Controls"),
}
