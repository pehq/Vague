--!nonstrict
-- Entry point for the server side of the weapon system. This script only wires
-- the modules together; the logic lives in Core/.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local SystemFolder = script.Parent.Parent
local SharedFolder = ReplicatedStorage:WaitForChild("SharedWeaponSystem")

local Core = SystemFolder.Core
local Damage = require(Core.Damage)
local Presentation = require(Core.Presentation)
local GunService = require(Core.GunService)
local Net = require(Core.Net)
local RollbackHitbox = require(ServerScriptService.ServerPackages.RollbackHitbox)

-- Friendly fire is a switch in the place file: SharedWeaponSystem.Configuration.FriendlyFire.
Damage.configure({
	friendlyFire = function()
		local configuration = SharedFolder:FindFirstChild("Configuration")
		local value = configuration and configuration:FindFirstChild("FriendlyFire")
		return value ~= nil and value.Value == true
	end,
})

-- Compatibility: other scripts may still fire the old Bindables.Damage event.
-- Remove this once nothing does.
local bindables = SystemFolder:FindFirstChild("Bindables")
local legacyDamage = bindables and bindables:FindFirstChild("Damage")
if legacyDamage and legacyDamage:IsA("BindableEvent") then
	legacyDamage.Event:Connect(function(victim, amount, attacker, part)
		Damage.Apply({ victim = victim, amount = amount, attacker = attacker, part = part })
	end)
end

--Rollback hitbox setup
Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function(character)
        character:WaitForChild("HumanoidRootPart")
        character:WaitForChild("Head")

        RollbackHitbox.AttachHitboxes(character)
        RollbackHitbox.RegisterCharacter(character)

        character:WaitForChild("Humanoid").Died:Once(function()
            RollbackHitbox.UnregisterCharacter(character)
            RollbackHitbox.RemoveHitboxes(character)
        end)
    end)
end)

RunService.Heartbeat:Connect(function()
    RollbackHitbox.RecordAll(workspace:GetServerTimeNow())
end)

Presentation.start()
GunService.start()
Net.start(GunService)
