--Pehq
--This used to package the system into one modulescript as a model.

local Packages = game:GetService("Packages")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")
--set up
local Vague = {}

local function load(folder, destination)
    for i, v in ipairs(folder:GetChildren()) do
        v.Parent = destination
    end
end

local function SetUp()
    Vague[script.shared.SharedWeaponSystem.Name] = script.shared.SharedWeaponSystem
    Vague[script.client.ClientWeaponSystem.Name] = script.client.ClientWeaponSystem
    Vague[script.server.ServerWeaponSystem.Name] = script.server.ServerWeaponSystem

    if ReplicatedStorage:FindFirstChild("Packages") then
        load(Packages, ReplicatedStorage:FindFirstChild("Packages"))
    else
        script.Packages.Parent = ReplicatedStorage 
    end

    if ServerScriptService:FindFirstChild("ServerPackages") then
        load(Packages, ServerScriptService:FindFirstChild("ServerPackages"))
    else
        script.Packages.Parent = ServerScriptService 
    end
    
    load(script.character, StarterPlayer.StarterCharacterScripts)
    script.shared.SharedWeaponSystem.Parent = ReplicatedStorage
    script.client.ClientWeaponSystem.Parent = StarterPlayer.StarterPlayerScripts
    script.server.ServerWeaponSystem.Parent = ServerScriptService
end

SetUp() --runs once it is required.

return Vague